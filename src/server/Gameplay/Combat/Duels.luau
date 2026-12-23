--!strict
-- Stage 15 (COMBAT_DESIGN 6, D-084): the raid duel. When a thief has taken a crop, its owner may
-- press "Fight 1v1" for a few seconds. Both are moved to a small closed ground. The winner gets
-- the crop. 75 seconds, then overtime: the walls close in and at the end both lose health, so
-- there is always a winner. Nobody can help, and leaving the game counts as losing.
--
-- The crop stays in Steal's one list all the time (marked "in a duel"), so it is always in
-- exactly one place. Combat still decides every hit; here are only the rules around the fight.
-- Both start with full health and rested pets, and leave with the lower of their health before and
-- after, so a duel is never a free heal.
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Net = require(Gameplay.Net)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Steal = require(Gameplay.Stealing.Steal)
local Analytics = require(Gameplay.Analytics)
local Log = require(Gameplay.Log)
local Badges = require(Gameplay.Social.Badges)
local DuelGrounds = require(script.Parent.DuelGrounds)
local FightLuck = require(Gameplay.Pets.FightLuck)

local Duels = {}

local C = Config.Combat
local D = Config.Duel

export type Result = { ok: boolean, code: string, message: string }
local function result(ok: boolean, code: string, message: string): Result
	return { ok = ok, code = code, message = message }
end

type Offer = { id: number, thief: Player, owner: Player, untilTime: number }
type Side = { player: Player, side: number, character: Model?, health: number, gone: boolean, home: CFrame?, fought: boolean }
export type Duel = {
	slot: number,
	owner: Side,
	thief: Side,
	ground: DuelGrounds.Ground,
	phase: string, -- "intro" | "fight" | "over" | "home"
	live: boolean, -- hits count (Combat.canHit)
	moved: boolean,
	moveAt: number,
	liveAt: number,
	overtimeAt: number,
	closedAt: number,
	endAt: number,
	ownerWon: boolean?,
}

local offers: { [Player]: Offer } = {} -- key: the owner
local duels: { [number]: Duel } = {} -- key: slot
local inDuel: { [Player]: Duel } = {}
local lastPair: { [string]: number } = {} -- the same two players: one duel every pairSeconds
local nextId = 0
local nextLayout = math.random(1, DuelGrounds.Count)

local function shared(t: number): number
	return workspace:GetServerTimeNow() + (t - os.clock())
end

local function pairKey(a: Player, b: Player): string
	return math.min(a.UserId, b.UserId) .. ":" .. math.max(a.UserId, b.UserId)
end

function Duels.Of(player: Player): Duel?
	return inDuel[player]
end

-- Is this owner being asked right now? (Then the Arena does not call them.)
function Duels.HasOffer(player: Player): boolean
	return offers[player] ~= nil
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function alive(player: Player): boolean
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	return player.Parent ~= nil and rootOf(player) ~= nil and hum ~= nil and hum.Health > 0
end

local function freeSlot(): number?
	for slot = 1, D.maxAtOnce do
		if not duels[slot] then
			return slot
		end
	end
	return nil
end

------------------------------------------------------------------------------------------
-- The offer
------------------------------------------------------------------------------------------
local function withdraw(owner: Player)
	if offers[owner] then
		offers[owner] = nil
		if owner.Parent then
			Net.Duel:FireClient(owner, { kind = "offerGone" })
		end
	end
end

-- Steal.OnTheft: "taken" makes an offer, "over" (delivered, dropped) takes it back.
function Duels.OnTheft(stage: string, thief: Player, owner: Player)
	if stage == "over" then
		local offer = offers[owner]
		if offer and offer.thief == thief then
			withdraw(owner)
		end
		return
	end
	if stage ~= "taken" or thief == owner or inDuel[owner] or inDuel[thief] or owner:GetAttribute("InDuel") then
		return
	end
	local profile = Bridge.GetWritable(owner)
	local now = os.clock()
	if not profile or profile.settings.duelOffers == false or (lastPair[pairKey(owner, thief)] or 0) > now or not freeSlot() then
		return
	end
	local label = Steal.CarriedLabel(thief)
	if not label then
		return
	end
	nextId += 1
	offers[owner] = { id = nextId, thief = thief, owner = owner, untilTime = now + D.offerSeconds }
	local first = profile.settings.lessons.duelOffer ~= true
	if first then
		profile.settings.lessons.duelOffer = true
		Bridge.MarkDirty(owner)
	end
	Net.Duel:FireClient(owner, {
		kind = "offer",
		id = nextId,
		thief = Steal.ShownName(thief),
		crop = label,
		untilTime = shared(now + D.offerSeconds),
		seconds = D.offerSeconds,
		first = first,
	})
end

------------------------------------------------------------------------------------------
-- Start
------------------------------------------------------------------------------------------
local function card(core: any, player: Player, name: string): { [string]: any }
	local f = core.Fighters()[player]
	local pet = f and f.pet and C.pets[f.pet]
	return {
		userId = player.UserId,
		name = name,
		class = f and f.class or "Balanced",
		pet = pet and pet.name or nil,
		rarity = pet and pet.rarity or nil,
	}
end

local function anchor(side: Side, on: boolean)
	local root = rootOf(side.player)
	if root and side.player.Character == side.character then
		root.Anchored = on
	end
end

local function start(core: any, offer: Offer, slot: number)
	local now = os.clock()
	local owner, thief = offer.owner, offer.thief
	lastPair[pairKey(owner, thief)] = now + D.pairSeconds
	nextLayout = nextLayout % DuelGrounds.Count + 1
	local ground = DuelGrounds.Build(slot, nextLayout, { owner, thief })
	local liveAt = now + D.fadeSeconds + D.settleSeconds + D.countdownSeconds
	local duel: Duel = {
		slot = slot,
		owner = { player = owner, side = 1, character = owner.Character, health = 0, gone = false, fought = false },
		thief = { player = thief, side = -1, character = thief.Character, health = 0, gone = false, fought = false },
		ground = ground,
		phase = "intro",
		live = false,
		moved = false,
		moveAt = now + D.fadeSeconds,
		liveAt = liveAt,
		overtimeAt = liveAt + D.fightSeconds,
		closedAt = liveAt + D.fightSeconds + D.closeSeconds,
		endAt = math.huge,
		ownerWon = nil,
	}
	duels[slot] = duel
	inDuel[owner], inDuel[thief] = duel, duel
	local thiefName = Steal.ShownName(thief)
	local crop = Steal.CarriedLabel(thief) or "crop"
	Steal.BeginDuel(thief, D.longestSeconds)
	for _, side in ipairs({ duel.owner, duel.thief }) do
		side.player:SetAttribute("InDuel", true)
		side.health = core.EnterDuel(side.player, duel) -- full health, rested pet, empty Bond bar
		-- Held still from now until the countdown is over: while a device moves its own character, it
		-- could send the old place once more after the move.
		anchor(side, true)
		local at = DuelGrounds.Start(ground, side.side).Position
		task.spawn(function()
			pcall(function()
				side.player:RequestStreamAroundAsync(at, 2)
			end)
		end)
	end
	local ownerCard, thiefCard = card(core, owner, owner.DisplayName), card(core, thief, thiefName)
	for _, side in ipairs({ duel.owner, duel.thief }) do
		local isOwner = side == duel.owner
		side.player:SetAttribute("DuelFoe", (if isOwner then thief else owner).UserId)
		Net.Duel:FireClient(side.player, {
			kind = "start",
			owner = isOwner,
			me = if isOwner then ownerCard else thiefCard,
			foe = if isOwner then thiefCard else ownerCard,
			crop = crop,
			at = DuelGrounds.Start(ground, side.side),
			ground = ground.name,
			moveAt = shared(duel.moveAt),
			liveAt = shared(duel.liveAt),
			overtimeAt = shared(duel.overtimeAt),
			closedAt = shared(duel.closedAt),
		})
	end
	Log.Info("Duels", "%d against %d over %s", owner.UserId, thief.UserId, crop)
	Analytics.Event(owner, "DuelStarted", 1, "Ground - " .. ground.name)
end

-- The owner's answer. Only a button name and the offer's number come from the client.
function Duels.Act(core: any, owner: Player, what: string, id: any): Result
	if (what ~= "accept" and what ~= "decline") or not Net.IsInt(id, 1, 2 ^ 31) then
		return result(false, "bad_request", "")
	end
	if not Net.Allow(owner, "duel") then
		return result(false, "rate_limited", "")
	end
	local offer = offers[owner]
	if not offer or offer.id ~= id then
		return result(false, "gone", if what == "accept" then "Too late for a duel. Chase the thief!" else "")
	end
	if what == "decline" then
		offers[owner] = nil
		return result(true, "declined", "")
	end
	local thief = offer.thief
	if os.clock() > offer.untilTime + D.graceSeconds or not Steal.IsCarrying(thief) then
		withdraw(owner)
		return result(false, "gone", "Too late for a duel. Chase the thief!")
	end
	if not alive(owner) or not alive(thief) then
		return result(false, "no_character", "")
	end
	if inDuel[owner] or inDuel[thief] or owner:GetAttribute("BotCourt") or thief:GetAttribute("BotCourt") then
		return result(false, "busy", "The last duel is not over yet. Try again in a moment.")
	end
	if Steal.IsCarrying(owner) then
		return result(false, "carrying", "You carry a stolen crop. Take it home first.")
	end
	local blocked = core.DuelBlock(owner, thief) or core.DuelBlock(thief, owner)
	if blocked then
		return result(false, "busy", blocked)
	end
	local slot = freeSlot()
	if not slot then
		return result(false, "full", "All duel grounds are busy. Chase the thief!")
	end
	offers[owner] = nil
	start(core, offer, slot)
	return result(true, "duel", "")
end

------------------------------------------------------------------------------------------
-- The end
------------------------------------------------------------------------------------------
-- Decides the duel once: the crop, the prizes and the two result screens. No yields.
local function finish(duel: Duel, ownerWon: boolean, why: string)
	if duel.phase == "over" or duel.phase == "home" then
		return
	end
	local now = os.clock()
	duel.phase = "over"
	duel.live = false
	duel.ownerWon = ownerWon
	duel.endAt = now + D.resultSeconds
	anchor(duel.owner, false) -- (it can end during the countdown)
	anchor(duel.thief, false)
	local owner, thief = duel.owner.player, duel.thief.player
	local out = Steal.EndDuel(thief, ownerWon)
	local xp: { [Player]: number } = {}
	if why ~= "both" and duel.owner.fought and duel.thief.fought then -- D-123, D-126: a real fight
		xp = FightLuck.Result(if ownerWon then owner else thief, if ownerWon then thief else owner, why == "left", if why == "ko" then 1 else 0)
	end
	if ownerWon and why == "ko" then
		Badges.Give(owner, "FirstDefence")
	end
	for _, side in ipairs({ duel.owner, duel.thief }) do
		if side.player.Parent and not side.gone then
			local isOwner = side == duel.owner
			Net.Duel:FireClient(side.player, {
				kind = "result",
				won = isOwner == ownerWon,
				owner = isOwner,
				why = why, -- "ko" | "left" | "both"
				crop = out.crop,
				coins = if isOwner then out.coins else 0,
				xp = xp[side.player] or 0,
				pet = if isOwner then nil else out.restingPet,
				backAt = shared(duel.endAt),
			})
		end
	end
	Log.Info("Duels", "%d against %d: the %s won (%s)", owner.UserId, thief.UserId, if ownerWon then "owner" else "thief", why)
	Analytics.Event(if ownerWon then owner else thief, "DuelEnded", 1, "Winner - " .. (if ownerWon then "owner" else "thief"), "Why - " .. why)
end

-- Both go home. They are held still there for a moment, because a device that still moves its own
-- character could send the old place once more; the ground stays until then, so nobody falls.
local function goHome(core: any, duel: Duel)
	duel.phase = "home"
	duel.endAt = os.clock() + D.homeSeconds
	for _, side in ipairs({ duel.owner, duel.thief }) do
		local player = side.player
		if not side.gone then
			if player.Parent then
				side.character = player.Character -- (a reset gave them a new body)
				anchor(side, true)
				player:SetAttribute("InDuel", nil)
				player:SetAttribute("DuelFoe", nil)
				core.LeaveDuel(player, side.health, true)
				Net.Duel:FireClient(player, { kind = "end" })
				local root = rootOf(player)
				side.home = root and root.CFrame or nil
			end
		end
	end
end

-- Free again, and the ground is removed.
local function close(duel: Duel)
	duels[duel.slot] = nil
	for _, side in ipairs({ duel.owner, duel.thief }) do
		if not side.gone then
			inDuel[side.player] = nil
			anchor(side, false)
		end
	end
	duel.ground.model:Destroy()
end

-- Out of the fight: knocked out, gone, or in another body (reset).
local function beaten(core: any, side: Side): boolean
	local player = side.player
	local f = core.Fighters()[player]
	return side.gone or not f or f.lostUntil > 0 or player.Character ~= side.character or not alive(player)
end

local function stepDuel(core: any, duel: Duel, now: number, dt: number)
	if duel.phase == "over" then
		if now >= duel.endAt then
			goHome(core, duel)
		end
		return
	end
	if duel.phase == "home" then
		for _, side in ipairs({ duel.owner, duel.thief }) do
			local root = rootOf(side.player)
			if not side.gone and side.home and root and side.player.Character == side.character and (root.Position - side.home.Position).Magnitude > 3 then
				root.Parent:PivotTo(side.home)
			end
		end
		if now >= duel.endAt then
			close(duel)
		end
		return
	end
	if duel.phase == "intro" then
		if not duel.moved and now >= duel.moveAt then
			duel.moved = true
		end
		if duel.moved then
			for _, side in ipairs({ duel.owner, duel.thief }) do
				local root, character = rootOf(side.player), side.character
				local place = DuelGrounds.Start(duel.ground, side.side)
				if root and character and not beaten(core, side) and (root.Position - place.Position).Magnitude > 3 then
					character:PivotTo(place)
				end
			end
		end
		if duel.moved and now >= duel.liveAt then
			duel.phase = "fight"
			duel.live = true
			for _, side in ipairs({ duel.owner, duel.thief }) do
				anchor(side, false)
				core.Refresh(side.player)
			end
		end
	elseif now >= duel.overtimeAt then
		if duel.ground.half > D.smallSize / 2 then
			DuelGrounds.Close(duel.ground, (now - duel.overtimeAt) / D.closeSeconds)
		end
		if now >= duel.closedAt then
			for _, side in ipairs({ duel.owner, duel.thief }) do
				core.Drain(side.player, D.drainPerSecond * dt)
			end
		end
	end
	if duel.phase == "fight" and now < duel.closedAt then -- who landed a hit (the closing ring is no hit)
		local fighters = core.Fighters()
		local fo, ft = fighters[duel.owner.player], fighters[duel.thief.player]
		duel.owner.fought = duel.owner.fought or (ft ~= nil and ft.health < ft.maxHealth)
		duel.thief.fought = duel.thief.fought or (fo ~= nil and fo.health < fo.maxHealth)
	end
	local ownerOut, thiefOut = beaten(core, duel.owner), beaten(core, duel.thief)
	if ownerOut or thiefOut then
		-- both at the same moment: the owner wins
		finish(duel, thiefOut, if ownerOut and thiefOut then "both" else "ko")
	elseif duel.phase == "fight" then
		for _, side in ipairs({ duel.owner, duel.thief }) do
			local root = rootOf(side.player)
			local back = root and DuelGrounds.Outside(duel.ground, root.Position)
			if root and back and side.character then
				side.character:PivotTo(CFrame.new(back) * root.CFrame.Rotation)
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end
	end
end

-- Ten times a second, from Combat's loop.
local lastSweep = 0
function Duels.Step(core: any, now: number, dt: number)
	for owner, offer in pairs(offers) do
		if now > offer.untilTime + D.graceSeconds then
			withdraw(owner)
		end
	end
	for _, duel in pairs(duels) do
		stepDuel(core, duel, now, dt)
	end
	if now - lastSweep >= 120 then
		lastSweep = now
		for key, untilTime in pairs(lastPair) do
			if untilTime <= now then
				lastPair[key] = nil
			end
		end
	end
end

-- A player leaves the game: that counts as losing. Call it before Steal.Forget, while the data
-- of both is still open.
function Duels.Forget(core: any, player: Player)
	offers[player] = nil
	for owner, offer in pairs(offers) do
		if offer.thief == player then
			withdraw(owner)
		end
	end
	local duel = inDuel[player]
	if not duel then
		return
	end
	local side = if duel.owner.player == player then duel.owner else duel.thief
	side.gone = true
	inDuel[player] = nil
	local decided = duel.phase == "over" or duel.phase == "home" -- a winner may leave: no penalty
	finish(duel, side == duel.thief, "left")
	player:SetAttribute("InDuel", nil)
	player:SetAttribute("DuelFoe", nil)
	core.LeaveDuel(player, if decided then side.health else math.min(side.health, C.loseHealth), false)
end

-- Studio tests only.
function Duels.Debug(player: Player): { [string]: any }
	local offer, duel = offers[player], inDuel[player]
	local n = 0
	for _ in pairs(duels) do
		n += 1
	end
	return {
		offer = offer and offer.id or nil,
		phase = duel and duel.phase or nil,
		live = duel and duel.live or false,
		half = duel and duel.ground.half or nil,
		props = duel and #duel.ground.props or nil,
		ground = duel and duel.ground.name or nil,
		centre = duel and duel.ground.centre or nil,
		count = n,
	}
end

-- Studio tests only: the fight clock of this player's duel jumps forward.
function Duels.SkipForTests(player: Player, seconds: number)
	local duel = inDuel[player]
	if duel then
		duel.overtimeAt -= seconds
		duel.closedAt -= seconds
	end
end

function Duels.ResetForTests()
	table.clear(lastPair)
end

return Duels
