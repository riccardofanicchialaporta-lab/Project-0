--!strict
-- Stage 9D (SUCCESS_PLAN A6, A7): simple stealing, the Ward and protection.
-- A thief holds Steal on another online player's ripe crop (both Level 5+), carries it home
-- slowly, and keeps it on reaching their own farm. Being hit makes them drop it, and it goes
-- straight back to the owner's farm. Stage 13 (COMBAT_DESIGN 6.3): the combat controller
-- decides every hit and tells this module through Steal.OnHit; the thief drops the crop on a
-- fourth hit, a Slam, a guard break, losing the fight, or 30 damage since picking it up.
-- The crop moves in single server steps with no yields: it is always in exactly one place
-- (the owner's tile, a carrier, or a bag), so leaving, lag or spam cannot copy or lose it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Clock = require(Gameplay.Data.Clock)
local Net = require(Gameplay.Net)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local FarmLand = require(game:GetService("ReplicatedStorage").Shared.Gameplay.FarmLand)
local Crops = require(Gameplay.Farming.Crops)
local Economy = require(Gameplay.Economy.Economy)
local Social = require(Gameplay.Social.Social)
local FarmRoles = require(Gameplay.Social.FarmRoles)
local WorkerEffects = require(Gameplay.Pets.WorkerEffects)
local Pets = require(Gameplay.Pets.Pets)
local RaidRest = require(Gameplay.Pets.RaidRest)
local Progression = require(Gameplay.Progression.Progression)
local Traits = require(Gameplay.Progression.Traits)
local Analytics = require(Gameplay.Analytics)
local Log = require(Gameplay.Log)
local Badges = require(Gameplay.Social.Badges)

local Steal = {}
local S = Config.Steal
-- Stage 13 hooks, set by GameplayService (the combat controller requires this module, so this
-- module cannot require it back). While they are not set, the Stage 9D behaviour is used:
-- one hit drops the crop, and this module sets the carrier's walk speed itself.
Steal.IsSettled = nil :: ((player: Player) -> boolean)? -- Movement: false while a jump across the map is being checked or put back
Steal.CombatStrike = nil :: ((attacker: Player) -> ())? -- Steal.Strike is passed on to the combat controller
-- Stage 14: told when a grab begins ("hold"), a crop is taken ("taken") and the carry ends ("over").
Steal.OnTheft = nil :: ((stage: string, thief: Player, owner: Player, plotId: number) -> ())?
Steal.RefreshSpeed = nil :: ((player: Player) -> ())? -- the combat controller owns walk speed (pace, carrying)
local STEAL_RANGE = 14 -- studs from the crop, checked by the server (the prompt reaches 10)
local HOLD_STALE_SECONDS = 3 -- a hold that began longer ago than needed + this doesn't count

export type Result = { ok: boolean, code: string, message: string }
local function fail(code: string, message: string): Result
	return { ok = false, code = code, message = message }
end

type Carry = {
	owner: Player,
	plotId: number,
	tileIndex: number,
	crop: string,
	size: string,
	mutation: string,
	quantity: number,
	plantedAt: number,
	readyAt: number,
	x: number?, -- where it stood (D-130)
	z: number?,
	slot: number?, -- D-152: its place on a plant that stays
	stays: boolean?, -- that plant still stands
	part: BasePart?,
	speed: number,
	pace: number, -- speed while carrying it, as a share of the normal speed (walking and running)
	duel: boolean?, -- its owner and the thief fight for it now (Combat/Duels)
	damage: number, -- damage taken since picking the crop up (Stage 13: 30 makes them drop it)
	startedAt: number, -- os.clock() when picked up (a carry has a time limit)
	character: Model?, -- the body that picked the crop up: a new body drops it
	test: boolean?, -- Studio tests: nobody's crop, so nothing is delivered or given back
}
local carrying: { [Player]: Carry } = {}
local brokenAt: { [Player]: number } = {} -- when a hit broke this player's grab
local holdStart: { [Player]: { plotId: number, tile: number, t: number } } = {}
-- wardUntil: the free shield. paidUntil: a bought one (D-147), whose seconds live in the owner's save.
local plots: { [number]: { ownerId: number, wardUntil: number, wardReadyAt: number, paidUntil: number, protectedUntil: number, steals: number, keptAt: number? } } = {}
local function upUntil(st: any): number
	return math.max(st.wardUntil, st.paidUntil)
end
-- Ward timing belongs to the OWNER, not the lot: it is kept by UserId while this server
-- lives, so leaving and coming back does not reset the Ward or its recharge. Not saved.
local wardByUser: { [number]: { wardUntil: number, wardReadyAt: number } } = {}
local pairCooldown: { [string]: number } = {} -- "thief:owner" -> time the thief may steal there again
local knockdowns: { [string]: number } = {} -- "attacker:target" -> time credit is given again
local lastAlert: { [Player]: number } = {}
local bannedUntil: { [number]: number } = {} -- user id -> a thief beaten in a duel cannot steal until then
local hiddenUntil: { [number]: number } = {} -- user id -> the alerts do not name this raider until then
local hideReadyAt: { [number]: number } = {}

local function plotState(plotId: number)
	local owner = FarmPlots.OwnerOf(plotId)
	local ownerId = owner and owner.UserId or 0
	local p = plots[plotId]
	if not p or p.ownerId ~= ownerId then
		-- a new owner for this lot (or the same one, back again): their own Ward timing
		local kept = wardByUser[ownerId]
		local now = os.clock()
		if kept and kept.wardReadyAt <= now then
			wardByUser[ownerId] = nil
			kept = nil
		end
		p = { ownerId = ownerId, wardUntil = kept and kept.wardUntil or 0, wardReadyAt = kept and kept.wardReadyAt or 0, paidUntil = 0, protectedUntil = 0, steals = 0 }
		plots[plotId] = p
		local lot = FarmPlots.GetLot(plotId)
		if lot then
			lot:SetAttribute("WardUntil", if p.wardUntil > now then workspace:GetServerTimeNow() + (p.wardUntil - now) else nil)
		end
	end
	return p
end

local function levelOf(player: Player): number
	local profile = Bridge.Get(player)
	return profile and profile.progression.level or 0
end

local function root(player: Player): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- D-130: a farm is a fenced field now, so "at home" is inside its fence (with `room` studs more).
local function onFarm(plotId: number, at: Vector3, room: number?): boolean
	return FarmLand.Outside(FarmPlots.GetLot(plotId), at) <= (room or 0)
end

-- Out over the nearest side of the fence.
local function putOutside(plotId: number, r: BasePart)
	local spot = FarmLand.PushOut(FarmPlots.GetLot(plotId), r.Position, 8)
	if spot then
		r.CFrame = CFrame.new(spot)
	end
end

-- Whole numbers in range only (rejects NaN, infinity, fractions and other types).
local function tileOk(plotId: any, tileIndex: any): boolean
	return type(plotId) == "number"
		and plotId == math.floor(plotId)
		and plotId >= 1
		and plotId <= 1000
		and type(tileIndex) == "number"
		and tileIndex == math.floor(tileIndex)
		and tileIndex >= 1
		and tileIndex <= #Config.TileLayout
end

-- With a stolen crop in hand. (Not during a duel over it: then the hands are free.)
function Steal.IsCarrying(player: Player): boolean
	local c = carrying[player]
	return c ~= nil and not c.duel
end

-- How fast this player is with a stolen crop, as a share of the normal speed (D-102: 30% slower,
-- walking and running; Level 15 Raider choice 1: 5% faster than that).
function Steal.CarryPace(player: Player): number
	local c = carrying[player]
	return if c then c.pace else S.carrySpeedRatio
end

local function paceOf(thief: Player): number
	-- Stage 22: the Strong Back trait makes a carrier a little faster (never in a duel: no carry there)
	return S.carrySpeedRatio * (if WorkerEffects.Perks(thief).raider1 then S.raiderCarry else 1) * (1 + Traits.Value(thief, "StrongBack"))
end

-- The pace a carry by this thief would have (tests and the Level panel).
function Steal.CarryPaceFor(thief: Player): number
	return paceOf(thief)
end

-- "Giant Moonlit Emberroot": the crop this player carries, for messages.
function Steal.CarriedLabel(thief: Player): string?
	local c = carrying[thief]
	if not c then
		return nil
	end
	local words = {}
	if c.size ~= "Normal" then
		table.insert(words, c.size)
	end
	if c.mutation ~= "None" then
		table.insert(words, c.mutation)
	end
	table.insert(words, c.crop)
	return table.concat(words, " ")
end

------------------------------------------------------------------------------------------
-- Stage 15: the raider's name (D-007, D-008) and Raid Recovery (D-032)
------------------------------------------------------------------------------------------
-- The pet that fights beside this player (not one that rests).
local function battlePet(player: Player): (string?, any)
	local id, _, def = Pets.With(player)
	return id, def
end

-- How alerts name this raider. The log always keeps the real player.
function Steal.IsHidden(thief: Player): boolean
	return (hiddenUntil[thief.UserId] or 0) > os.clock()
end

function Steal.ShownName(thief: Player): string
	return if Steal.IsHidden(thief) then "An unknown raider" else thief.DisplayName
end

-- A raid begins: a Phantom Fox hides the name for this raid, then not again for a while.
local function hideName(thief: Player)
	local now = os.clock()
	if (hideReadyAt[thief.UserId] or 0) > now then
		return
	end
	local _, def = battlePet(thief)
	if def and S.hiddenPets[def.id] then
		local seconds = S.holdSeconds + S.maxCarrySeconds + 10
		hiddenUntil[thief.UserId] = now + seconds
		hideReadyAt[thief.UserId] = now + S.hiddenCooldown
		thief:SetAttribute("UnknownRaider", true) -- other devices do not name them either
		task.delay(seconds, function()
			if (hiddenUntil[thief.UserId] or 0) <= os.clock() then
				thief:SetAttribute("UnknownRaider", nil)
			end
		end)
	end
end

-- The raid failed: the Raider pet that helped rests. Returns its name.
local function tirePet(thief: Player): string?
	local id, def = battlePet(thief)
	if id and def and def.role == "Raider" then
		RaidRest.Start(thief, id, S.raidRecoverySeconds)
		Net.MarkStateDirty(thief)
		return def.name
	end
	return nil
end

local function theft(stage: string, thief: Player, c: Carry)
	if Steal.OnTheft then
		Steal.OnTheft(stage, thief, c.owner, c.plotId)
	end
end

-- The player was hit while grabbing a crop: they must hold again (Stage 14).
function Steal.BreakHold(thief: Player)
	if holdStart[thief] then
		holdStart[thief] = nil
		brokenAt[thief] = os.clock()
	end
end

-- Is a thief holding on this crop right now? (Stage 16: a Harvester leaves it alone, so a
-- Harvester is never an automatic anti-theft tool. The owner can still pull it by hand.)
function Steal.IsHeld(plotId: number, tileIndex: number): boolean
	local now = os.clock()
	for _, h in pairs(holdStart) do
		if h.plotId == plotId and h.tile == tileIndex and now - h.t <= S.holdSeconds + 1 + HOLD_STALE_SECONDS then
			return true
		end
	end
	return false
end

function Steal.IsWarded(plotId: number): boolean
	return upUntil(plotState(plotId)) > os.clock()
end

function Steal.IsProtected(plotId: number): boolean
	return plotState(plotId).protectedUntil > os.clock()
end

-- Seconds a thief's own powers take off a grab: Level 15 Raider choice 2 and the Light Fingers
-- trait (Stage 22). A grab never gets shorter than Config.TraitCards.minStealHold this way.
function Steal.GrabFaster(thief: Player): number
	return (if WorkerEffects.Perks(thief).raider2 then S.raiderGrabFaster else 0) + Traits.Value(thief, "LightFingers")
end

-- Seconds of hold the steal needs. Level 15 powers of the owner's pets make it longer (size 2:
-- Giant crops +1 s; Guardian 1: +0.5 s), one of the thief's shorter (Raider 2: -0.3 s).
function Steal.HoldSeconds(owner: Player, size: string, thief: Player?): number
	local hold = S.holdSeconds
	local perks = WorkerEffects.Perks(owner)
	if (size == "Giant" or size == "Colossal") and perks.size2 then
		hold += 1
	end
	if perks.guardian1 then
		hold += S.guardianHoldLonger
	end
	if thief then
		local faster = Steal.GrabFaster(thief)
		if faster > 0 then
			hold = math.max(math.min(hold, Config.TraitCards.minStealHold), hold - faster)
		end
	end
	return hold
end

-- Why `thief` can't steal from `owner` right now, or nil if they can. No changes.
function Steal.Blocker(thief: Player, owner: Player?, plotId: number): string?
	if not owner or owner == thief then
		return "You can't steal from your own farm."
	end
	if levelOf(thief) < S.minLevel then
		return string.format("Stealing starts at Level %d.", S.minLevel)
	end
	if levelOf(owner) < S.minLevel then
		return string.format("%s is new here (below Level %d) and can't be stolen from yet.", owner.DisplayName, S.minLevel)
	end
	if FarmRoles.RoleOf(owner, thief) then
		return "You help on this farm, so you can't steal from it."
	end
	if not FarmPlots.PlotOf(thief) then
		return "You need your own farm to bring a crop home."
	end
	if not Bridge.GetWritable(thief) then
		return "Your data isn't loaded, so you can't steal right now. Try rejoining."
	end
	if carrying[thief] then
		return "You're already carrying a crop. Take it home first."
	end
	local banned = (bannedUntil[thief.UserId] or 0) - os.clock()
	if banned > 0 then
		return string.format("You lost a duel. You can steal again in %d:%02d.", banned // 60, math.ceil(banned) % 60)
	end
	if owner:GetAttribute("InDuel") and owner:GetAttribute("BotFight") == nil then -- (a bot fight protects nobody: it could go on all day)
		return owner.DisplayName .. " is in a duel. The farm is safe until it ends."
	end
	if Steal.IsWarded(plotId) then
		return "This farm's Ward is up."
	end
	if Steal.IsProtected(plotId) then
		return "This farm is protected for a few minutes."
	end
	local key = thief.UserId .. ":" .. owner.UserId
	local wait = (pairCooldown[key] or 0) - os.clock()
	if wait > 0 then
		return string.format("You stole from this farm recently. Try again in %d:%02d.", wait // 60, math.ceil(wait) % 60)
	end
	return nil
end

------------------------------------------------------------------------------------------
-- Carry visuals and speed
------------------------------------------------------------------------------------------
local function setCarryLook(thief: Player, c: Carry?)
	local char = thief.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local head = char and char:FindFirstChild("Head") :: BasePart?
	if c then
		thief:SetAttribute("CarryingFrom", c.owner.UserId)
		c.character = char
		if Steal.RefreshSpeed then
			Steal.RefreshSpeed(thief) -- Stage 13: one place sets walk speed
		elseif hum then
			c.speed = hum.WalkSpeed
			hum.WalkSpeed *= c.pace
		end
		if head then
			-- the real plant over the thief's head (client FarmView draws it on this part)
			local size = Config.GetSize(c.size)
			local p = Instance.new("Part")
			p.Name = "StolenCrop"
			p.Size = Vector3.one * 2 * (size and size.scale or 1)
			p.Transparency = 1
			p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
			p.CFrame = head.CFrame * CFrame.new(0, 2.2, 0)
			p:AddTag("NG_CarriedCrop")
			p:SetAttribute("Crop", c.crop)
			p:SetAttribute("Scale", size and size.scale or 1)
			p:SetAttribute("Mutation", if c.mutation ~= "None" then c.mutation else nil)
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = head, p
			weld.Parent = p
			p.Parent = char
			c.part = p
		end
	else
		thief:SetAttribute("CarryingFrom", nil)
	end
end

local function clearCarry(thief: Player, c: Carry)
	carrying[thief] = nil
	if c.part then
		c.part:Destroy()
	end
	local char = thief.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if Steal.RefreshSpeed then
		Steal.RefreshSpeed(thief) -- carrying[thief] is already cleared: back to the normal pace
	elseif hum and c.speed > 0 and char == c.character then
		hum.WalkSpeed = c.speed
	end
	setCarryLook(thief, nil)
	Net.MarkStateDirty(thief) -- their screen shows "carrying"
end

-- Puts a carried crop back with its owner: on its tile as a ripe crop if the tile is free,
-- otherwise in the owner's bag. One step, no yields.
local function returnCrop(c: Carry): boolean
	if c.test then
		return true
	end
	local profile = Bridge.GetWritable(c.owner)
	if not profile then
		-- only when the owner's data stopped being writable after the steal (lost session):
		-- nothing of theirs is being saved any more, so there is nowhere to put it
		Log.Warn("steal", "could not return %s to %d: their data is not open", c.crop, c.owner.UserId)
		return false
	end
	Bridge.MarkDirty(c.owner)
	if c.slot and Crops.GiveBack(c.owner, c.tileIndex, c.crop, c, Clock.Now()) then
		Crops.RenderFarm(c.owner) -- the fruit hangs on its plant again
		Net.MarkStateDirty(c.owner)
		return true
	end
	-- back to its own place; with a new plant there, to the nearest free soil (else into the bag)
	local x, z = Crops.RoomFor(c.owner, c.tileIndex, c.x, c.z)
	local index = if profile.farming.tiles[tostring(c.tileIndex)] then Crops.FreeIndex(c.owner) else c.tileIndex
	if index and x and z and not c.stays then
		local now = Clock.Now()
		profile.farming.tiles[tostring(index)] = {
			crop = c.crop,
			plantedAt = math.min(c.plantedAt, now - 1),
			readyAt = math.min(c.readyAt, now),
			size = c.size,
			mutation = c.mutation,
			x = x,
			z = z,
			-- the last fruit of a plant that stays: the plant comes back with only this one
			slot = c.slot,
			left = if c.slot then 1 else nil,
			born = if c.slot then c.plantedAt else nil,
			adultAt = if c.slot then math.min(c.readyAt, now) else nil,
			more = if c.slot then {} else nil,
		}
		Bridge.MarkDirty(c.owner)
		Crops.RenderFarm(c.owner)
	else
		local crop = Config.Crops[c.crop]
		Economy.AddCrop(c.owner, c.crop, c.size, c.mutation, crop and crop.harvestQuantity or 1)
	end
	Net.MarkStateDirty(c.owner)
	return true
end

-- The carrier loses the crop and it goes straight home ("hit", "died", "left", "owner left").
local function drop(thief: Player, c: Carry, why: string)
	clearCarry(thief, c)
	returnCrop(c)
	theft("over", thief, c)
	if not c.duel and why ~= "owner left" and why ~= "shutdown" then
		local tired = tirePet(thief)
		if tired then
			Net.Tell(thief, string.format("%s is tired from the raid. It rests for %d minutes.", tired, S.raidRecoverySeconds // 60))
		end
	end
	Log.Info("steal", "%d dropped %s (%s)", thief.UserId, c.crop, why)
	Analytics.Event(thief, "StealDropped", 1, "Reason - " .. why, "Crop - " .. c.crop)
end

------------------------------------------------------------------------------------------
-- Stealing
------------------------------------------------------------------------------------------
-- Before the very first theft the thief reads one card about the duel (COMBAT_DESIGN 6).
local function knowsRules(thief: Player): boolean
	local profile = Bridge.Get(thief)
	return profile ~= nil and profile.settings.lessons.duelRules == true
end

-- The thief started holding Steal: remember when, and warn the owner (rate-limited).
function Steal.HoldBegan(thief: Player, plotId: any, tileIndex: any)
	holdStart[thief] = nil -- a new hold always starts the clock again
	if not tileOk(plotId, tileIndex) then
		return
	end
	local owner = FarmPlots.OwnerOf(plotId)
	if Steal.Blocker(thief, owner, plotId) then
		return -- Steal.Try gives the reason when the hold ends
	end
	local o = owner :: Player
	-- the hold only counts next to a crop that is really ripe (so nobody can start the
	-- clock from far away and then walk in)
	local part = FarmPlots.GetTile(plotId, tileIndex)
	local profile = Bridge.Get(o)
	local tile = profile and profile.farming.tiles[tostring(tileIndex)]
	if not part or not tile or Clock.Now() < tile.readyAt or not Net.IsNear(thief, part.Position, STEAL_RANGE) then
		return
	end
	if not knowsRules(thief) then
		Net.Duel:FireClient(thief, { kind = "rules" })
		return
	end
	holdStart[thief] = { plotId = plotId, tile = tileIndex, t = os.clock() }
	hideName(thief)
	if Steal.OnTheft then
		Steal.OnTheft("hold", thief, o, plotId)
	end
	if (lastAlert[o] or 0) + 8 < os.clock() then
		lastAlert[o] = os.clock()
		Net.Tell(o, string.format("%s is raiding your farm! Press Defend and fight them.", Steal.ShownName(thief)))
	end
end

function Steal.Try(thief: Player, plotId: any, tileIndex: any): Result
	if not tileOk(plotId, tileIndex) then
		return fail("bad_request", "That can't be stolen.")
	end
	if not Net.Allow(thief, "steal") then
		return fail("rate_limited", "Slow down a little.")
	end
	local owner = FarmPlots.OwnerOf(plotId)
	local blocked = Steal.Blocker(thief, owner, plotId)
	if blocked then
		return fail("blocked", blocked)
	end
	local o = owner :: Player
	local profile = Bridge.GetWritable(o)
	local part = FarmPlots.GetTile(plotId, tileIndex)
	if not profile or not part then
		return fail("no_tile", "That crop isn't there.")
	end
	if not Net.IsNear(thief, part.Position, STEAL_RANGE) then
		return fail("too_far", "Move closer to the crop.")
	end
	local key = tostring(tileIndex)
	local tile = profile.farming.tiles[key]
	if not tile or Clock.Now() < tile.readyAt then
		return fail("not_ripe", "Only ripe crops can be stolen.")
	end
	if not knowsRules(thief) then
		return fail("rules", "Read the card first, then grab again.")
	end
	-- the hold must really have lasted (the server times it, not the client)
	local h = holdStart[thief]
	holdStart[thief] = nil
	local need = Steal.HoldSeconds(o, tile.size, thief)
	if not h and os.clock() - (brokenAt[thief] or -math.huge) < need + 1 then
		return fail("hit", "You were hit and lost your grip. Fight back or dodge, then grab again!")
	end
	local held = h and os.clock() - h.t or 0
	if not h or h.plotId ~= plotId or h.tile ~= tileIndex or held < need - S.holdTolerance or held > need + HOLD_STALE_SECONDS then
		return fail("too_fast", "Hold Steal a little longer.")
	end

	-- apply: tile -> carrier (one step, no yields). The owner gets the seed back only when the
	-- thief really gets away (Steal.Tick), so a failed steal never creates a seed.
	local crop = Config.Crops[tile.crop]
	local quantity = crop and crop.harvestQuantity or 1
	if levelOf(o) * 2 < levelOf(thief) then
		quantity = math.max(1, quantity // 2) -- stealing from someone under half your level: half
	end
	local stays
	tile, stays = Crops.TakeFruit(o, key, Clock.Now()) -- the whole crop, or one fruit of a plant that stays
	Bridge.MarkDirty(o)
	Net.MarkStateDirty(o)
	Crops.RenderFarm(o)
	local c: Carry = {
		owner = o,
		plotId = plotId,
		tileIndex = tileIndex,
		crop = tile.crop,
		size = tile.size,
		mutation = tile.mutation,
		quantity = quantity,
		plantedAt = tile.plantedAt,
		readyAt = tile.readyAt,
		x = tile.x,
		z = tile.z,
		slot = tile.slot,
		stays = stays,
		part = nil,
		speed = 0,
		pace = paceOf(thief),
		damage = 0,
		startedAt = os.clock(),
		character = nil,
	}
	carrying[thief] = c
	setCarryLook(thief, c)
	pairCooldown[thief.UserId .. ":" .. o.UserId] = os.clock() + S.sameFarmCooldown
	local st = plotState(plotId)
	st.steals += 1
	if st.steals >= S.stealsBeforeProtection then
		st.steals = 0
		st.protectedUntil = os.clock() + S.protectionSeconds
	end
	theft("taken", thief, c)
	Log.Info("steal", "%d took %s from %d", thief.UserId, tile.crop, o.UserId)
	Analytics.Event(thief, "StealStarted", 1, "Crop - " .. tile.crop) -- Stage 24B: raids funnel start
	Net.Tell(o, string.format("%s stole your %s! Chase and hit them to send it home.", Steal.ShownName(thief), tile.crop))
	return { ok = true, code = "stolen", message = "Got it! Run to your own farm. The owner can challenge you!" }
end

-- A7: the same attacker gets credit only once in 10 minutes for the same target.
local function credit(attacker: Player, thief: Player)
	local key = attacker.UserId .. ":" .. thief.UserId
	if (knockdowns[key] or 0) <= os.clock() then
		knockdowns[key] = os.clock() + S.repeatKnockdownSeconds
		Badges.Give(attacker, "FirstDefence")
		if game.PrivateServerId == "" then
			Social.AddStat(attacker, "recovered", 1)
		end
	end
end

-- A hit made the thief drop the crop: it goes home, the attacker gets credit and everyone is
-- told. One step, no yields. `attacker` is nil when the owner's Guardian did it (`by`: its name).
local function stopThief(thief: Player, c: Carry, attacker: Player?, by: string?)
	drop(thief, c, if by then "guardian" else "hit")
	if by then
		Net.Tell(thief, by .. " made you drop the crop! It went back to its farm.")
		Net.Tell(c.owner, "Your " .. by .. " won the crop back!", "success")
		return
	end
	if not attacker then
		Net.Tell(thief, "You dropped the crop. It went back to its farm.")
		Net.Tell(c.owner, Steal.ShownName(thief) .. " dropped your crop. It is back on your farm!", "success")
		return
	end
	credit(attacker, thief)
	Net.Tell(thief, attacker.DisplayName .. " hit you! The crop went back to its farm.")
	if attacker ~= c.owner then
		Net.Tell(c.owner, attacker.DisplayName .. " stopped the thief. Your crop is back!", "success")
	end
	Net.Tell(attacker, "Hit! The crop went back to " .. c.owner.DisplayName .. "'s farm.", "success")
	Net.MarkStateDirty(attacker)
end

-- Stage 13 chase rule (COMBAT_DESIGN 6.3), called by the combat controller for every hit
-- that lands on a player carrying a stolen crop. The hit itself (range, damage, block,
-- dodge) was decided there; this only decides whether the crop is dropped, and moves it.
-- Drops on: a fourth hit, a Slam, a guard break, losing the fight, or dropDamage (30) taken
-- since the crop was picked up. Returns true if the crop was dropped.
export type HitInfo = { damage: number, finisher: boolean?, slam: boolean?, guardBreak: boolean?, defeated: boolean?, snatch: boolean?, by: string? }
function Steal.OnHit(target: Player, attacker: Player?, info: HitInfo): boolean
	local c = carrying[target]
	if not c or c.duel then
		return false
	end
	local damage = info.damage
	if type(damage) == "number" and damage == damage and damage > 0 then
		c.damage += damage * (if info.by then S.guardian.dropShare else 1)
	end
	if not (info.snatch or info.finisher or info.slam or info.guardBreak or info.defeated or c.damage >= Config.Combat.chase.dropDamage) then
		return false
	end
	stopThief(target, c, attacker, info.by)
	return true
end

-- Is a crop from this player's farm being carried away right now? (Stage 13: during a chase
-- nobody may hit the owner of the stolen crop.)
function Steal.IsRobbed(owner: Player): boolean
	for _, c in pairs(carrying) do
		if c.owner == owner then
			return true
		end
	end
	return false
end

-- The Strike button. Stage 13: it is the first hit of the combo, so it goes to the combat
-- controller, which finds the target, checks the range and calls Steal.OnHit. Without the
-- combat controller (Stage 9D), one hit on the nearest carrier makes them drop the crop.
function Steal.Strike(attacker: Player): Result?
	if Steal.CombatStrike then
		Steal.CombatStrike(attacker)
		return nil -- the fight shows what happened; a crop drop is told by stopThief
	end
	if not Net.Allow(attacker, "strike") then
		return nil
	end
	local a = root(attacker)
	local attackerHum = attacker.Character and attacker.Character:FindFirstChildOfClass("Humanoid")
	if not a or not attackerHum or attackerHum.Health <= 0 then
		return nil -- no body, or knocked out: no hit
	end
	local best, bestDist = nil, S.strikeRange
	for thief in pairs(carrying) do
		local t = root(thief)
		if thief ~= attacker and t then
			local d = (t.Position - a.Position).Magnitude
			if d <= bestDist then
				best, bestDist = thief, d
			end
		end
	end
	if not best then
		return nil
	end
	local thief = best :: Player
	local c = carrying[thief] :: Carry
	stopThief(thief, c, attacker)
	-- a small, readable knockback (about 10 studs). The thief's device runs their physics:
	-- setting the velocity here does nothing with the Character Controller Library.
	local t = root(thief)
	if t then
		local dir = (t.Position - a.Position) * Vector3.new(1, 0, 1)
		if dir.Magnitude > 0.1 then
			Net.Knockback:FireClient(thief, dir.Unit * 40 + Vector3.new(0, 25, 0))
		end
	end
	return nil -- stopThief told everyone
end

-- The bought shield (D-147): its seconds are in the save (store.shield) and run while the owner is here.
local function keepPaid(player: Player, st: any, now: number)
	if st.paidUntil > 0 then
		local profile = Bridge.GetWritable(player)
		if profile then
			profile.store.shield = math.max(0, st.paidUntil - now)
			if st.paidUntil <= now or now - (st.keptAt or 0) > 30 then
				st.keptAt = now
				Bridge.MarkDirty(player)
			end
		end
		if st.paidUntil <= now then
			st.paidUntil = 0
			Net.MarkStateDirty(player)
		end
	end
end
function Steal.StartPaid(player: Player)
	local plotId, profile = FarmPlots.PlotOf(player), Bridge.Get(player)
	local left = profile and profile.store.shield or 0
	if not plotId or left <= 0 then
		return
	end
	local st = plotState(plotId)
	st.paidUntil = os.clock() + left
	local lot = FarmPlots.GetLot(plotId)
	if lot then
		lot:SetAttribute("WardUntil", workspace:GetServerTimeNow() + upUntil(st) - os.clock())
	end
	Net.MarkStateDirty(player)
end

function Steal.RaiseWard(actor: Player): Result
	if not Net.Allow(actor, "ward") then
		return fail("rate_limited", "Slow down a little.")
	end
	-- Which farm: a farm the actor manages AND stands on comes first, then their own farm,
	-- then (only with no farm of their own) any farm they manage.
	local own = FarmPlots.PlotOf(actor)
	local plotId: number? = nil
	local owner: Player? = nil
	local r = root(actor)
	for _, p in ipairs(Players:GetPlayers()) do
		local pid = FarmPlots.PlotOf(p)
		if p ~= actor and pid and FarmRoles.Can(p, actor, "ward") then
			local onIt = r ~= nil and onFarm(pid, r.Position, 15)
			if onIt or not own then
				owner, plotId = p, pid
				if onIt then
					break
				end
			end
		end
	end
	if not plotId and own then
		owner, plotId = actor, own
	end
	if not plotId or not owner then
		return fail("no_farm", "You don't have a farm to protect.")
	end
	local st = plotState(plotId)
	local now = os.clock()
	if upUntil(st) > now then
		return fail("up", "Your Ward is already up.")
	end
	if st.wardReadyAt > now then
		local w = math.ceil(st.wardReadyAt - now)
		return fail("charging", string.format("The Ward is recharging: %d:%02d.", w // 60, w % 60))
	end
	local wardSeconds = S.wardSeconds + Traits.Value(owner, "LongWard") -- Stage 22: the owner's trait
	st.wardUntil = now + wardSeconds
	st.wardReadyAt = st.wardUntil + S.wardRechargeSeconds
	local lot = FarmPlots.GetLot(plotId)
	if lot then
		lot:SetAttribute("WardUntil", workspace:GetServerTimeNow() + wardSeconds)
	end
	Net.MarkStateDirty(owner)
	if owner ~= actor then
		Net.Tell(owner, actor.DisplayName .. " raised your Ward.", "success")
	end
	return { ok = true, code = "ward", message = string.format("Ward up for %d seconds. Nobody can enter your crops.", wardSeconds) }
end

-- Level 15 size power: this owner's Giant crops take 1 s longer to steal, so their Steal
-- prompts must be held that much longer too (the prompt fires when its own hold time is
-- over). Called every tick by the service; returns at once for owners without the power.
local longHold: { [Player]: boolean } = {}
function Steal.SyncPrompts(owner: Player)
	local perks = WorkerEffects.Perks(owner)
	local has = perks.size2 == true or perks.guardian1 == true
	if not has and not longHold[owner] then
		return
	end
	longHold[owner] = has or nil -- one more pass after the power is gone puts the prompts back
	local plotId = FarmPlots.PlotOf(owner)
	local profile = Bridge.Get(owner)
	if not plotId or not profile then
		return
	end
	for index = 1, #Config.TileLayout do
		local part = FarmPlots.GetTile(plotId, index)
		local prompt = part and part:FindFirstChild("StealPrompt")
		if prompt and prompt:IsA("ProximityPrompt") then
			local tile = profile.farming.tiles[tostring(index)]
			local want = tile and Steal.HoldSeconds(owner, tile.size) or S.holdSeconds
			if math.abs(prompt.HoldDuration - want) > 0.01 then
				prompt.HoldDuration = want
			end
		end
	end
end

-- The crop is the thief's now, and the owner gets the seed back (A6). One step, no yields. False:
-- the thief's data can't be changed any more, so the crop went home (it is never lost).
local function deliver(thief: Player, c: Carry): boolean
	clearCarry(thief, c)
	theft("over", thief, c)
	if c.test or not Economy.AddCrop(thief, c.crop, c.size, c.mutation, c.quantity) then
		returnCrop(c)
		return false
	end
	Social.AddStat(thief, "stolen", 1)
	Badges.Give(thief, "FirstSteal")
	local ownerProfile = Bridge.GetWritable(c.owner)
	if ownerProfile and not c.slot then -- (a plant that stays goes on growing fruit: no seed for one fruit)
		ownerProfile.farming.seeds[c.crop] = math.min((ownerProfile.farming.seeds[c.crop] or 0) + 1, Config.MaxSeeds)
		Bridge.MarkDirty(c.owner)
		Net.MarkStateDirty(c.owner)
	end
	Log.Info("steal", "%d delivered %s of %d", thief.UserId, c.crop, c.owner.UserId)
	Analytics.Event(thief, "StealDelivered", 1, "Crop - " .. c.crop, "Size - " .. c.size)
	return true
end

------------------------------------------------------------------------------------------
-- Stage 15: the crop during a raid duel (Combat/Duels)
------------------------------------------------------------------------------------------
-- The duel starts: the crop leaves the thief's hands but stays in `carrying`, so it is still in
-- exactly one place (leaving and shutdown send it home as always). The farm is protected.
function Steal.BeginDuel(thief: Player, longestSeconds: number)
	local c = carrying[thief]
	if not c or c.duel then
		return
	end
	c.duel = true
	if c.part then
		c.part:Destroy()
		c.part = nil
	end
	setCarryLook(thief, nil)
	theft("over", thief, c) -- the raid on the farm is over: the Guardian rests
	local st = plotState(c.plotId)
	st.protectedUntil = math.max(st.protectedUntil, os.clock() + longestSeconds)
	Net.MarkStateDirty(thief)
	Net.MarkStateDirty(c.owner)
end

-- A small prize for an owner who wins: a share of the crop's value, a few times a day. (XP: FightLuck.Result)
local function defenderPrize(c: Carry): number
	local profile = Bridge.GetWritable(c.owner)
	if not profile or c.test then
		return 0
	end
	local won = profile.social.duels
	local today = Social.Today()
	if won.day ~= today then
		won.day, won.wins = today, 0
	end
	Bridge.MarkDirty(c.owner)
	if won.wins >= Config.Duel.rewardsPerDay then
		return 0
	end
	won.wins += 1
	local crop = Config.Crops[c.crop]
	local value = Config.UnitValue(c.crop, c.size, c.mutation) * (crop and crop.harvestQuantity or 1)
	local coins = math.max(1, math.floor(value * Config.Duel.rewardShare))
	profile.economy.coins = math.min(profile.economy.coins + coins, Config.MaxCoins)
	Net.MarkStateDirty(c.owner)
	return coins
end

-- The duel is decided. Moves the crop once; calling it again does nothing.
export type DuelOutcome = { crop: string, coins: number, restingPet: string? }
function Steal.EndDuel(thief: Player, ownerWon: boolean): DuelOutcome
	local out: DuelOutcome = { crop = Steal.CarriedLabel(thief) or "crop", coins = 0, restingPet = nil }
	local c = carrying[thief]
	if not c or not c.duel then
		return out
	end
	if ownerWon then
		out.restingPet = tirePet(thief)
		drop(thief, c, "duel")
		bannedUntil[thief.UserId] = os.clock() + Config.Duel.thiefBanSeconds
		out.coins = defenderPrize(c)
		credit(c.owner, thief)
	else
		deliver(thief, c)
	end
	plotState(c.plotId).protectedUntil = os.clock() + Config.Duel.protectSeconds
	Net.MarkStateDirty(c.owner)
	return out
end

-- Every tick: deliveries, Ward pushback, and the Ward dome.
local lastSweep = 0
function Steal.Tick()
	local now = os.clock()
	for thief, c in pairs(carrying) do
		if c.duel then
			continue -- Combat/Duels decides where it goes
		end
		local home = FarmPlots.PlotOf(thief)
		local r = root(thief)
		local hum = thief.Character and thief.Character:FindFirstChildOfClass("Humanoid")
		if r and hum and hum.Health > 0 and thief.Character == c.character and now - c.startedAt > S.maxCarrySeconds then
			drop(thief, c, "too slow") -- a carry can't last forever: the crop goes home
			Net.Tell(thief, "Too slow! The crop went back to its farm.")
			Net.Tell(c.owner, "The thief was too slow. Your crop is back on your farm!", "success")
		elseif not r or not hum or hum.Health <= 0 or thief.Character ~= c.character then
			drop(thief, c, "died") -- died, respawned or lost the character: the crop goes home
			Net.Tell(thief, "You dropped the crop. It went back to its farm.")
			Net.Tell(c.owner, Steal.ShownName(thief) .. " dropped your crop. It is back on your farm!", "success")
		elseif home and not c.test and onFarm(home, r.Position) and (not Steal.IsSettled or Steal.IsSettled(thief)) then
			if deliver(thief, c) then
				Net.Tell(thief, string.format("You got away with %d %s!", c.quantity, c.crop), "success")
				local marked = not Steal.IsHidden(thief) -- a marked farm would name them
				Net.Tell(c.owner, string.format("%s got away with your %s. %sYou got the seed back.", Steal.ShownName(thief), c.crop, if marked then "Their farm is marked for 5 minutes: steal it back! " else ""))
				if marked then
					c.owner:SetAttribute("RevengePlot", home)
					c.owner:SetAttribute("RevengeUntil", workspace:GetServerTimeNow() + S.revengeSeconds)
				end
			else
				Net.Tell(thief, "Your data isn't loaded, so the crop went back to its farm.")
			end
		end
	end
	-- forget cooldowns that have run out, so these lists never grow without end
	if now - lastSweep >= 120 then
		lastSweep = now
		for key, untilTime in pairs(pairCooldown) do
			if untilTime <= now then
				pairCooldown[key] = nil
			end
		end
		for key, untilTime in pairs(knockdowns) do
			if untilTime <= now then
				knockdowns[key] = nil
			end
		end
		for _, list in ipairs({ bannedUntil, hiddenUntil, hideReadyAt }) do
			for userId, untilTime in pairs(list) do
				if untilTime <= now then
					list[userId] = nil
				end
			end
		end
		RaidRest.Sweep()
	end
	for plotId, st in pairs(plots) do
		local lot = FarmPlots.GetLot(plotId)
		local keeper = if st.paidUntil > 0 then FarmPlots.OwnerOf(plotId) else nil
		if keeper then
			keepPaid(keeper, st, now)
		end
		local up = upUntil(st) > now
		if lot then
			local dome = lot:FindFirstChild("WardDome") :: BasePart?
			if up and not dome then
				local centre = FarmLand.Centre(lot)
				if centre then
					local L = FarmLand.lot
					local d = Instance.new("Part") -- a wall of light around the whole farm
					d.Name = "WardDome"
					d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
					d.Size = Vector3.new(L.x1 - L.x0 + 4, 46, L.z1 - L.z0 + 4)
					local base = FarmLand.Base(lot) :: BasePart
					d.CFrame = base.CFrame.Rotation + centre + Vector3.new(0, 20, 0)
					d.Material = Enum.Material.ForceField
					d.Color = Color3.fromRGB(120, 200, 255)
					d.Transparency = 0.2
					d.Parent = lot
				end
			elseif up and dome then
				dome.Color = if st.paidUntil > now then Color3.fromRGB(255, 206, 92) else Color3.fromRGB(120, 200, 255)
			elseif not up and dome then
				dome:Destroy()
				lot:SetAttribute("WardUntil", nil)
			end
		end
		if up then
			local owner = FarmPlots.OwnerOf(plotId)
			if owner then
				for _, p in ipairs(Players:GetPlayers()) do
					local r = root(p)
					if r and not FarmRoles.Can(owner, p, "enter") and onFarm(plotId, r.Position) then
						putOutside(plotId, r)
						Net.Tell(p, "This farm's Ward is up. You can't enter for now.")
					end
				end
			end
		end
	end
	-- Stage 23: players sent away from a farm are kept off it
	for _, owner in ipairs(Players:GetPlayers()) do
		if FarmRoles.HasKicks(owner) then
			Steal.KeepOut(owner)
		end
	end
end

-- Stage 23 (A7): a player the owner or a Manager sent away is moved off the farm while it
-- lasts. Only visits: someone carrying a crop, or who could fairly steal here right now
-- (Ward down, Level 5+, no protection), may stay. Raising the Ward keeps everyone out.
function Steal.KeepOut(owner: Player)
	local plotId = FarmPlots.PlotOf(owner)
	if not plotId then
		return
	end
	for _, p in ipairs(Players:GetPlayers()) do
		local left = FarmRoles.KickedFor(owner, p)
		local r = root(p)
		if left > 0 and r and not carrying[p] and onFarm(plotId, r.Position) and Steal.Blocker(p, owner, plotId) ~= nil then
			putOutside(plotId, r)
			local secs = math.ceil(left)
			Net.Tell(p, string.format("%s's farm sent you away. Back in %d:%02d.", owner.DisplayName, secs // 60, secs % 60))
		end
	end
end

-- Stage 23: someone carrying a crop from a farm cannot join that farm's crew meanwhile.
FarmRoles.CarryingFrom = function(p: Player, owner: Player): boolean
	local c = carrying[p]
	return c ~= nil and c.owner == owner
end

-- For the owner's HUD and the sign.
function Steal.PlotInfo(plotId: number?): { [string]: any }
	if not plotId then
		return {}
	end
	local st = plotState(plotId)
	local now = os.clock()
	return {
		wardLeft = math.max(0, upUntil(st) - now),
		paid = st.paidUntil > now,
		wardReadyIn = math.max(0, st.wardReadyAt - now),
		protectedLeft = math.max(0, st.protectedUntil - now),
	}
end

-- A player leaves: anything they carry goes home; anything carried from their farm goes
-- back into their data BEFORE it is saved and released (call before Bridge.Release).
function Steal.Forget(player: Player)
	local c = carrying[player]
	if c then
		drop(player, c, "left")
		Net.Tell(c.owner, player.DisplayName .. " left the game. Your crop is back on your farm!", "success")
	end
	for thief, carried in pairs(carrying) do
		if carried.owner == player then
			drop(thief, carried, "owner left")
			Net.Tell(thief, player.DisplayName .. " left, so the crop went back.")
		end
	end
	holdStart[player] = nil
	brokenAt[player] = nil
	lastAlert[player] = nil
	longHold[player] = nil
	local plotId = FarmPlots.PlotOf(player)
	if plotId then
		-- a revenge mark pointing at this farm would point at its next owner: clear it
		for _, p in ipairs(Players:GetPlayers()) do
			if p:GetAttribute("RevengePlot") == plotId then
				p:SetAttribute("RevengePlot", nil)
				p:SetAttribute("RevengeUntil", nil)
			end
		end
		local st = plots[plotId]
		if st and st.ownerId == player.UserId then
			keepPaid(player, st, os.clock()) -- what is left of a bought shield waits for the next visit
		end
		if st and st.ownerId == player.UserId and st.wardReadyAt > os.clock() then
			wardByUser[player.UserId] = { wardUntil = st.wardUntil, wardReadyAt = st.wardReadyAt }
		end
		plots[plotId] = nil
		local lot = FarmPlots.GetLot(plotId)
		if lot then
			lot:SetAttribute("WardUntil", nil)
			local dome = lot:FindFirstChild("WardDome")
			if dome then
				dome:Destroy()
			end
		end
	end
end

-- A player has a farm (again): their kept Ward timing goes onto the new lot.
function Steal.Joined(player: Player)
	local now = os.clock()
	for userId, kept in pairs(wardByUser) do
		if kept.wardReadyAt <= now then
			wardByUser[userId] = nil -- recharge over: nothing left to remember (also for players who never came back)
		end
	end
	local plotId = FarmPlots.PlotOf(player)
	if plotId then
		plotState(plotId)
		Steal.StartPaid(player)
	end
end

-- Server shutdown: every crop in someone's hands goes home, so it is in its owner's data
-- when the last save is made.
function Steal.ReturnAll()
	for thief, c in pairs(carrying) do
		drop(thief, c, "shutdown")
	end
end

-- Studio tests only: one player is thief and owner at once (the real Steal.Try refuses that).
function Steal.IsHoldingForTests(player: Player): boolean
	return holdStart[player] ~= nil
end

function Steal.CarryForTests(player: Player, tileIndex: number): boolean
	local plotId = FarmPlots.PlotOf(player)
	if not RunService:IsStudio() or not plotId or carrying[player] then
		return false
	end
	if tileIndex == 0 then -- only a grab
		holdStart[player] = { plotId = plotId, tile = 1, t = os.clock() }
		return true
	end
	local c: Carry = {
		owner = player, plotId = plotId, tileIndex = tileIndex, crop = Config.FirstCrop, size = "Normal", mutation = "None",
		quantity = 1, plantedAt = 0, readyAt = 0, part = nil, speed = 0,
		pace = paceOf(player),
		damage = 0, startedAt = os.clock(), character = nil, test = true,
	}
	carrying[player] = c
	setCarryLook(player, c)
	theft("taken", player, c)
	return true
end

-- Studio tests only.
function Steal.ResetForTests()
	if RunService:IsStudio() then
		plots, pairCooldown, knockdowns, wardByUser = {}, {}, {}, {}
		bannedUntil, hiddenUntil, hideReadyAt = {}, {}, {}
		for thief, c in pairs(carrying) do
			if c.test then
				clearCarry(thief, c) -- the pretend crop of CarryForTests
			end
		end
	end
end

return Steal
