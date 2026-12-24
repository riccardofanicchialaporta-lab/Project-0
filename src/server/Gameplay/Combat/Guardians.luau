--!strict
-- Stage 14 (D-099): Guardians at home, and the owner's three answers to a raid.
--
-- When somebody starts to grab a crop, the owner's Guardian fights them like a bot: it hunts
-- the thief on the farm, bites, and uses its own pet move. A hit breaks a grab that is going
-- on. Alone it wins one theft in 17 (pet Level 1) to one in 4 (Level 15, D-135); it buys time. The owner is told at once and
-- may press:
--   Defend  go home (a teleport, once per raid) and fight the thief in person
--   Roar    the thieves near the Guardian are slowed and lose their grip
--   Haste   the Guardian is faster for a few seconds
--
-- A Guardian in a fight is a fighter like a player (Combat.luau: health, hits, block, stun).
-- It can only hit, and be hit by, the thieves of its own farm. One Guardian fights at a time;
-- the next one steps in when the first is beaten. All numbers: Config.Steal.guardian.
-- It works only while the owner is in the game. A farm with its Ward up has no raid at all.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Net = require(Gameplay.Net)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local FarmLand = require(game:GetService("ReplicatedStorage").Shared.Gameplay.FarmLand)
local Pets = require(Gameplay.Pets.Pets)
local Steal = require(Gameplay.Stealing.Steal)
local Traits = require(Gameplay.Progression.Traits)
local FightLuck = require(Gameplay.Pets.FightLuck)
local Log = require(Gameplay.Log)
local BattlePet = require(script.Parent.BattlePet)

local Guardians = {}

local C = Config.Combat
local G = Config.Steal.guardian

export type Result = { ok: boolean, code: string, message: string }
local function result(ok: boolean, code: string, message: string): Result
	return { ok = ok, code = code, message = message }
end

type Guard = {
	raid: any,
	owner: Player,
	petId: string,
	name: string,
	damage: number,
	winChance: number,
	pouncing: boolean,
	pounceSpeed: number, -- set when the pounce starts: faster from far away
	seen: { thief: Player, at: number, position: Vector3 }?, -- where its thief was at the last step
	fighter: any?,
	nextBiteAt: number,
	nextAttackAt: number,
	pushTo: Vector3?,
	pushUntil: number,
	liftAt: number, -- a launch: when it started,
	liftSpeed: number, -- ... its upward speed
	liftAir: number, -- ... and how long it is in the air (0: no launch)
	shown: string,
}
type Raid = {
	plotId: number,
	owner: Player,
	centre: Vector3,
	floorY: number,
	thieves: { [Player]: number }, -- when each last did something here
	pounce: { [Player]: number }, -- D-135, for the crop each carries: nil not rolled, 0 no, else pounces from this moment
	quietSince: number, -- 0 while there is a thief
	guard: Guard?,
	nextGuardAt: number,
	hasteUntil: number,
	defended: boolean, -- the teleport home was used
	sent: string,
	sentAt: number,
}

local raids: { [Player]: Raid } = {} -- key: the owner
local rests: { [Player]: { [string]: number } } = {} -- owner -> pet id -> back on guard at
local buttons: { [Player]: { roar: number, haste: number } } = {} -- ready again at; outlives a raid
-- The Guardians standing on the farm while they do not fight (looks only), one post each.
type Idle = { petId: string, plotId: number, post: number }
local idles: { [Player]: { [string]: Idle } } = {}
local POSTS = { 22, -22, 38, -38, 54 } -- studs to the side of the path, in front of the beds
local nextIdleAt = 0
local testChance: number? = nil -- Studio tests only: instead of a Guardian's own winChance

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function field(plotId: number): BasePart?
	local lot = FarmPlots.GetLot(plotId)
	local starter = lot and lot:FindFirstChild("Starter_60x60", true)
	return if starter and starter:IsA("BasePart") then starter else nil
end

local function onFarm(raid: Raid, position: Vector3): boolean
	local stage = (raid :: any).stage
	if stage then
		return stage.inside(position)
	end
	return FarmLand.Outside(FarmPlots.GetLot(raid.plotId), position) <= G.leash
end

local function restLeft(owner: Player, petId: string): number
	local r = rests[owner]
	return math.max(0, (r and r[petId] or 0) - os.clock())
end

-- The next Guardian of this owner that can fight: (pet id, pet, definition).
local function onDuty(owner: Player): (string?, Bridge.Pet?, Config.CombatPet?)
	local profile = Bridge.Get(owner)
	if not profile then
		return nil, nil, nil
	end
	for _, id in ipairs(Pets.Guardians(profile.pets)) do
		if restLeft(owner, id) <= 0 then
			local pet = profile.pets.owned[id]
			return id, pet, C.pets[pet.species]
		end
	end
	return nil, nil, nil
end

-- Where a Guardian waits: in front of the field, looking out.
local function postOf(plotId: number, post: number?): CFrame?
	local starter = field(plotId)
	if not starter then
		return nil
	end
	local x = POSTS[post or 1] or POSTS[1]
	local at = (starter.CFrame * CFrame.new(x, 0, -24)).Position
	local out = (starter.CFrame * CFrame.new(x, 0, -60)).Position
	local y = starter.Position.Y + starter.Size.Y / 2 + 0.9 * G.sizeScale
	return CFrame.lookAt(Vector3.new(at.X, y, at.Z), Vector3.new(out.X, y, out.Z))
end

local function clearIdle(owner: Player, petId: string?)
	local mine = idles[owner]
	for id, idle in pairs(mine or {}) do
		if not petId or id == petId then
			(mine :: any)[id] = nil
			BattlePet.Set(idle, nil, nil)
		end
	end
	if mine and next(mine) == nil then
		idles[owner] = nil
	end
end

------------------------------------------------------------------------------------------
-- What others ask
------------------------------------------------------------------------------------------
-- Is `thief` raiding this owner's farm right now, with both of them there? Then they may
-- fight each other (Combat.canHit).
function Guardians.Raiding(thief: Player, owner: Player): boolean
	local raid = raids[owner]
	if not raid or not raid.thieves[thief] then
		return false
	end
	local a, b = rootOf(thief), rootOf(owner)
	return a ~= nil and b ~= nil and onFarm(raid, a.Position) and onFarm(raid, b.Position)
end

-- May these two hit each other, when at least one is a Guardian? Only a Guardian and a thief
-- of its own farm, on that farm.
function Guardians.CanFight(a: any, b: any): boolean
	local guard: Guard? = a.guardian or b.guardian
	local player: Player? = a.player or b.player
	if not guard or not player then
		return false
	end
	local raid: Raid = guard.raid
	local root = rootOf(player)
	return raid.thieves[player] ~= nil and root ~= nil and onFarm(raid, root.Position)
end

-- The thief hit the Guardian or was hit: they are not "doing nothing".
function Guardians.Touch(guard: Guard, thief: Player)
	local raid: Raid = guard.raid
	if raid.thieves[thief] then
		raid.thieves[thief] = os.clock()
	end
end

------------------------------------------------------------------------------------------
-- The Guardian itself
------------------------------------------------------------------------------------------
local function removeGuard(core: any, raid: Raid)
	local guard = raid.guard
	if guard then
		raid.guard = nil
		if guard.fighter then
			core.Remove(guard.fighter)
		end
		BattlePet.Set(guard, nil, nil)
	end
end

local function callGuard(core: any, raid: Raid, now: number)
	local petId, pet, def = onDuty(raid.owner)
	local post = postOf(raid.plotId)
	if not petId or not pet or not def or not post then
		return
	end
	local cls = C.classes[def.class]
	local health = cls.petHealth * (1 + G.healthPerLevel * (pet.level - 1))
	if pet.level >= Config.PetMerge.maxLevel and pet.choice == 3 then
		health *= G.biggerHealth
	end
	local boost = Pets.Boost(pet, "fight") -- D-111: a variant guards better, capped for fights
	health *= 1 + boost
	local guard: Guard = {
		raid = raid,
		owner = raid.owner,
		petId = petId,
		name = Config.PetTitle(def.name, pet.variant, pet.huge),
		damage = G.bite.damage * (1 + G.damagePerLevel * (pet.level - 1)) * (1 + boost),
		winChance = G.winChance + G.winPerLevel * (pet.level - 1),
		pouncing = false,
		pounceSpeed = G.pounce.speed,
		fighter = nil,
		nextBiteAt = now + 0.6,
		nextAttackAt = now + G.firstAttackSeconds,
		pushTo = nil,
		pushUntil = 0,
		liftAt = 0,
		liftSpeed = 0,
		liftAir = 0,
		shown = "",
	}
	clearIdle(raid.owner, petId)
	BattlePet.Set(guard, def, nil, post, G.sizeScale, pet.variant, pet.huge)
	local model = BattlePet.Body(guard)
	if not model then
		return
	end
	model:SetAttribute("GuardOf", raid.owner.UserId)
	CollectionService:AddTag(model, "CombatGuardian")
	guard.fighter = core.AddGuardian(model, guard, def, math.floor(health + 0.5))
	guard.fighter.petBoost = boost -- its pet move counts the capped variant boost too (D-111)
	raid.guard = guard
	core.Fx({ kind = "petMove", attacker = model, position = post.Position, move = "Guardian!" })
end

-- Combat.DealHit took its last health.
-- How long a beaten Guardian rests: Level 15 choice 2 halves it, and the owner's Loyal Guard
-- trait (Stage 22) takes off 1 to 3 seconds.
function Guardians.RestSeconds(owner: Player, pet: any): number
	local rest = G.restSeconds
	if pet and pet.level >= Config.PetMerge.maxLevel and pet.choice == 2 then
		rest /= 2
	end
	return math.max(1, rest - Traits.Value(owner, "LoyalGuard"))
end

function Guardians.Beaten(core: any, f: any, by: Player?)
	local guard: Guard = f.guardian
	local raid: Raid = guard.raid
	if raid.guard ~= guard then
		return
	end
	if (raid :: any).stage then -- the rival's lesson: just gone
		local _, b = BattlePet.Body(guard)
		core.Fx({ kind = "knockdown", attacker = by, target = f.inst, position = b and b.Position or nil, finisher = true, move = "defeat" })
		removeGuard(core, raid)
		return
	end
	local now = os.clock()
	local profile = Bridge.Get(raid.owner)
	local pet = profile and profile.pets.owned[guard.petId]
	local rest = Guardians.RestSeconds(raid.owner, pet)
	local mine = rests[raid.owner] or {}
	rests[raid.owner] = mine
	mine[guard.petId] = now + rest
	raid.nextGuardAt = now + 3
	local _, body = BattlePet.Body(guard)
	core.Fx({ kind = "knockdown", attacker = by, target = f.inst, position = body and body.Position or nil, finisher = true, move = "defeat" })
	removeGuard(core, raid)
	if by then
		Net.Tell(by, "You beat " .. guard.name .. "! Grab the crop, fast!", "success")
		FightLuck.Guardian(by, if profile then profile.progression.level else 1)
	end
	Net.Tell(raid.owner, string.format("%s is beaten and rests for %d s. Your farm needs you!", guard.name, math.ceil(rest)))
	Log.Info("Guardians", "guardian of %d beaten by %d", raid.owner.UserId, by and by.UserId or 0)
end

-- A knockback: it slides away over the ground.
function Guardians.Push(f: any, dir: Vector3, studs: number)
	local guard: Guard = f.guardian
	local _, body = BattlePet.Body(guard)
	if body then
		guard.pushTo = body.Position + dir * studs
		guard.pushUntil = os.clock() + 0.35
		guard.liftAir = 0
	end
end

-- Thrown by a combo's ending (Combat's Flight): the same, with a hop. It stays a walked body.
function Guardians.Launch(f: any, flight: any)
	local guard: Guard = f.guardian
	local _, body = BattlePet.Body(guard)
	if not body then
		return
	end
	local raid: Raid = guard.raid
	local now = os.clock()
	local goal = body.Position + flight.dir * flight.studs
	guard.pushTo = goal
	guard.pushUntil = now + math.max(0.35, flight.air)
	guard.liftAt, guard.liftSpeed, guard.liftAir = now, flight.up, if flight.up > 0 then flight.air else 0
	local top = if flight.up > 0 then flight.up * flight.up / (2 * workspace.Gravity) else 0
	BattlePet.Walk(guard, Vector3.new(goal.X, raid.floorY + 0.9 * G.sizeScale + top, goal.Z), nil, 60) -- at once, not at the next step
end

-- Shows health over its head.
function Guardians.Show(f: any)
	local guard: Guard = f.guardian
	local _, _, label = BattlePet.Body(guard)
	local text = string.format("%s  %d / %d", guard.name, math.ceil(f.health), f.maxHealth)
	if label and guard.shown ~= text then
		guard.shown = text
		label.Text = text
	end
end

-- The thief it goes for: one who carries a crop first, then the nearest. Never off the farm.
local function pickThief(raid: Raid, from: Vector3): (Player?, BasePart?)
	local best: Player? = nil
	local bestRoot: BasePart? = nil
	local bestScore = math.huge
	for thief in pairs(raid.thieves) do
		local root = rootOf(thief)
		if root and onFarm(raid, root.Position) and thief:GetAttribute("Downed") ~= true then
			local score = flat(root.Position - from).Magnitude - (if Steal.IsCarrying(thief) then 1000 else 0)
			if score < bestScore then
				best, bestRoot, bestScore = thief, root, score
			end
		end
	end
	return best, bestRoot
end

-- D-135: does the Guardian win this crop back? One roll for each stolen crop, whoever is on guard.
local function pounces(core: any, raid: Raid, guard: Guard, thief: Player, now: number): boolean
	if not Steal.IsCarrying(thief) then
		return false
	end
	local at = raid.pounce[thief]
	if not at then
		at = if math.random() < (testChance or guard.winChance) then now + G.pounce.after[1] + math.random() * (G.pounce.after[2] - G.pounce.after[1]) else 0
		raid.pounce[thief] = at
	end
	return at > 0 and now >= at
end

-- A hit of the Guardian landed on this thief (Combat.DealHit). True: it wins the crop back.
function Guardians.Wins(guard: Guard, thief: Player): boolean
	local raid: Raid = guard.raid
	local at = raid.pounce[thief]
	if not at or at <= 0 or not guard.pouncing then
		return false
	end
	raid.pounce[thief] = 0
	return true
end

local function think(core: any, raid: Raid, guard: Guard, now: number)
	local f = guard.fighter
	local _, body = BattlePet.Body(guard)
	if not f or not body then
		removeGuard(core, raid)
		return
	end
	local pos = body.Position
	local y = raid.floorY + 0.9 * G.sizeScale
	local pushTo = guard.pushTo
	if pushTo and now < guard.pushUntil then
		-- in the first half of a launch it is pulled to the top of the arc, then down again
		local rising = guard.liftAir > 0 and now - guard.liftAt < guard.liftAir / 2
		local top = if rising then guard.liftSpeed * guard.liftSpeed / (2 * workspace.Gravity) else 0
		BattlePet.Walk(guard, Vector3.new(pushTo.X, y + top, pushTo.Z), nil, 60)
		return
	end
	guard.pushTo = nil
	guard.liftAir = 0
	if not core.Ready(f, now) then
		BattlePet.Walk(guard, Vector3.new(pos.X, if f.down then raid.floorY + 0.5 else y, pos.Z), nil, 8)
		return
	end
	local thief, target = pickThief(raid, pos)
	if not thief or not target then
		local stage = (raid :: any).stage
		local post = if stage then stage.post else postOf(raid.plotId)
		if post then
			BattlePet.Walk(guard, post.Position, post.LookVector, 14)
		end
		return
	end
	local across = flat(target.Position - pos)
	local distance = across.Magnitude
	local dir = if distance > 0.2 then across.Unit else flat(body.CFrame.LookVector).Unit
	local hasted = now < raid.hasteUntil
	local pouncing = pounces(core, raid, guard, thief, now)
	if pouncing and not guard.pouncing then
		if f.pending then
			pouncing = false -- the bite that is on its way ends first: the thief always sees the warning
		else
			guard.nextBiteAt = now + 0.1
			guard.pounceSpeed = math.clamp(distance / G.pounce.arrive + 25, G.pounce.speed, G.pounce.topSpeed) -- (25: the thief runs on meanwhile)
			core.Fx({ kind = "petMove", attacker = BattlePet.Body(guard), position = pos, move = "Pounce!" })
		end
	end
	guard.pouncing = pouncing
	local speed = if pouncing then (if f.pending then G.pounce.windupSpeed else guard.pounceSpeed) elseif f.pending then G.windupSpeed else G.speed
	if hasted then
		speed *= G.haste.speedRatio
	end
	if now < f.slowUntil then
		speed *= f.slowRatio
	end
	local goal = if distance > G.stopAt then target.Position - dir * G.stopAt else pos
	local seen = guard.seen
	if pouncing and seen and seen.thief == thief and now > seen.at then
		-- it runs to where the thief will be, or it would stay just out of reach of a running one
		local run = flat(target.Position - seen.position) / (now - seen.at)
		if run.Magnitude > 45 then
			run = run.Unit * 45 -- (a teleport is no run)
		end
		goal = target.Position - dir * G.stopAt + run * G.pounce.lead
	end
	guard.seen = { thief = thief, at = now, position = target.Position }
	BattlePet.Walk(guard, Vector3.new(goal.X, y, goal.Z), dir, speed)
	if f.pending then
		return
	end
	-- its own three attacks: they hurt and hold the thief up, but only the pounce wins the crop back (Guardians.Wins)
	local attack = if now >= guard.nextAttackAt and not pouncing then core.PetChoice(f, distance) else nil
	if attack and core.PetAttack(f, attack.slot, dir) then
		guard.nextAttackAt = now + math.max(G.attackEverySeconds, attack.busy + 1)
		guard.nextBiteAt = math.max(guard.nextBiteAt, now + attack.windup + 0.4)
	elseif now >= guard.nextBiteAt and distance <= G.bite.reach - 1.5 then -- (it runs about 6 studs behind a walking thief)
		guard.nextBiteAt = now + (if pouncing then G.pounce.everySeconds else G.bite.everySeconds * (if hasted then G.haste.biteRatio else 1))
		core.DummyAttack(f, "strike", dir, G.bite.windup * (if hasted then 0.7 else 1), guard.damage, G.bite.reach)
	end
end

------------------------------------------------------------------------------------------
-- A raid begins, goes on and ends
------------------------------------------------------------------------------------------
-- Steal.OnTheft: "hold" (started to grab), "taken" (carries a crop), "over" (delivered, dropped).
function Guardians.OnTheft(stage: string, thief: Player, owner: Player, plotId: number)
	local raid = raids[owner]
	if raid then
		raid.pounce[thief] = nil -- each stolen crop has its own roll
	end
	if stage == "over" then
		if raid and raid.thieves[thief] then
			raid.thieves[thief] = os.clock()
			raid.sent = ""
		end
		return
	end
	if not raid or raid.plotId ~= plotId then
		local starter = field(plotId)
		if not starter then
			return
		end
		raid = {
			plotId = plotId,
			owner = owner,
			centre = starter.Position,
			floorY = starter.Position.Y + starter.Size.Y / 2,
			thieves = {},
			pounce = {},
			quietSince = 0,
			guard = nil,
			nextGuardAt = 0,
			hasteUntil = 0,
			defended = false,
			sent = "",
			sentAt = 0,
		}
		raids[owner] = raid
	end
	local r = raid :: Raid
	r.thieves[thief] = os.clock()
	r.quietSince = 0
	r.sent = ""
end

local function shared(t: number): number
	return if t <= os.clock() then 0 else workspace:GetServerTimeNow() + (t - os.clock())
end

-- What the owner's screen shows. Sent when it changes, and at most every 0.2 s.
local function tellOwner(raid: Raid, now: number)
	local names, carrying = {}, false
	for thief in pairs(raid.thieves) do
		table.insert(names, Steal.ShownName(thief))
		carrying = carrying or Steal.IsCarrying(thief)
	end
	table.sort(names)
	local guard = raid.guard
	local f = guard and guard.fighter
	local profile = Bridge.Get(raid.owner)
	local list = if profile then Pets.Guardians(profile.pets) else {}
	local status, restUntil = "none", 0
	if guard and f then
		status = "fighting"
	elseif #list > 0 then
		status = "resting"
		local r = rests[raid.owner]
		restUntil = math.huge
		for _, id in ipairs(list) do
			restUntil = math.min(restUntil, r and r[id] or 0)
		end
	end
	local b = buttons[raid.owner] or { roar = 0, haste = 0 }
	local signature = table.concat({
		table.concat(names, ","),
		tostring(carrying),
		status,
		f and tostring(math.ceil(f.health)) or "",
		string.format("%.1f/%.1f/%.1f", b.roar, b.haste, restUntil),
		tostring(raid.defended),
	}, "|")
	if signature == raid.sent or now - raid.sentAt < 0.2 then
		return
	end
	raid.sent, raid.sentAt = signature, now
	Net.Raid:FireClient(raid.owner, {
		on = true,
		thieves = names,
		carrying = carrying,
		guardian = guard and guard.name or nil,
		status = status, -- "fighting" | "resting" | "none"
		health = f and math.ceil(f.health) or 0,
		maxHealth = f and f.maxHealth or 0,
		restUntil = shared(restUntil),
		roarReadyAt = shared(b.roar),
		hasteReadyAt = shared(b.haste),
		defended = raid.defended,
	})
end

local function endRaid(core: any, owner: Player)
	local raid = raids[owner]
	if raid then
		raids[owner] = nil
		removeGuard(core, raid)
		if owner.Parent then
			Net.Raid:FireClient(owner, { on = false })
		end
	end
end

local function stepRaid(core: any, owner: Player, raid: Raid, now: number)
	for thief, last in pairs(raid.thieves) do
		local root = rootOf(thief)
		local carrying = Steal.IsCarrying(thief)
		if not thief.Parent or not root or (not carrying and (now - last > G.forgetSeconds or not onFarm(raid, root.Position))) then
			raid.thieves[thief] = nil
			raid.pounce[thief] = nil
		end
	end
	if next(raid.thieves) == nil then
		if raid.quietSince == 0 then
			raid.quietSince = now
		elseif now - raid.quietSince > G.graceSeconds then
			endRaid(core, owner)
			return
		end
	else
		raid.quietSince = 0
	end
	if not raid.guard and now >= raid.nextGuardAt and pickThief(raid, raid.centre) then
		raid.nextGuardAt = now + 1
		callGuard(core, raid, now)
	end
	local guard = raid.guard
	if guard then
		think(core, raid, guard, now)
	end
	tellOwner(raid, now)
end

-- Ten times a second, from Combat's loop.
function Guardians.Step(core: any, now: number)
	for owner, raid in pairs(raids) do
		stepRaid(core, owner, raid, now)
	end
	if now < nextIdleAt then
		return
	end
	-- once a second: the Guardians that stand on each farm (not the one that fights or rests)
	nextIdleAt = now + 1
	for _, owner in ipairs(Players:GetPlayers()) do
		local plotId = FarmPlots.PlotOf(owner)
		local profile = Bridge.Get(owner)
		local want: { [string]: number } = {}
		if plotId and profile then
			local raid = raids[owner]
			local fighting = raid and raid.guard and raid.guard.petId
			for i, id in ipairs(Pets.Guardians(profile.pets)) do
				if id ~= fighting and restLeft(owner, id) <= 0 then
					want[id] = i
				end
			end
		end
		for id, idle in pairs(idles[owner] or {}) do
			if want[id] ~= idle.post or idle.plotId ~= plotId then
				clearIdle(owner, id)
			end
		end
		for id, i in pairs(want) do
			local post = postOf(plotId :: number, i)
			local pet = (profile :: Bridge.Profile).pets.owned[id]
			local def = C.pets[pet.species]
			local mine = idles[owner] or {}
			if post and def and not mine[id] then
				local made: Idle = { petId = id, plotId = plotId :: number, post = i }
				mine[id] = made
				idles[owner] = mine
				BattlePet.Set(made, def, nil, post, G.sizeScale, pet.variant, pet.huge)
				local _, _, label = BattlePet.Body(made)
				if label then
					label.Text = Config.PetTitle(def.name, pet.variant, pet.huge) .. " (on guard)"
				end
			end
		end
	end
end

------------------------------------------------------------------------------------------
-- The owner's buttons. Only the button name comes from the client.
------------------------------------------------------------------------------------------
function Guardians.Act(core: any, owner: Player, what: string): Result
	if what ~= "defend" and what ~= "roar" and what ~= "haste" then
		return result(false, "bad_request", "")
	end
	if not Net.Allow(owner, "raid") then
		return result(false, "rate_limited", "")
	end
	local raid = raids[owner]
	if not raid or next(raid.thieves) == nil then
		return result(false, "no_raid", "Nobody is raiding your farm now.")
	end
	local now = os.clock()
	if what == "defend" then
		local root = rootOf(owner)
		local hum = owner.Character and owner.Character:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 then
			return result(false, "no_character", "")
		end
		if onFarm(raid, root.Position) then
			return result(true, "here", "You are home. Hit the thief!")
		end
		if raid.defended then
			return result(false, "used", "You already jumped home in this raid. Run!")
		end
		if Steal.IsCarrying(owner) then
			return result(false, "carrying", "You carry a stolen crop. Take it home first.")
		end
		local blocked = core.TravelBlock(owner)
		if blocked then
			return result(false, "busy", blocked)
		end
		if not core.SendHome(owner) then
			return result(false, "no_spot", "Your farm can't be reached right now.")
		end
		raid.defended = true
		raid.sent = ""
		Log.Info("Guardians", "%d came home to defend", owner.UserId)
		return result(true, "defend", "You are home. Hit the thief!")
	end
	local guard = raid.guard
	local f = guard and guard.fighter
	if not guard or not f then
		local profile = Bridge.Get(owner)
		if not profile or #Pets.Guardians(profile.pets) == 0 then
			return result(false, "no_guardian", "Put a Guardian on your farm first.")
		end
		return result(false, "resting", "Your Guardian is resting. Press Defend!")
	end
	local b = buttons[owner] or { roar = 0, haste = 0 }
	buttons[owner] = b
	local readyAt = if what == "roar" then b.roar else b.haste
	if now < readyAt then
		return result(false, "cooldown", string.format("%s is ready in %d s.", if what == "roar" then "Roar" else "Haste", math.ceil(readyAt - now)))
	end
	raid.sent = ""
	local model, body = BattlePet.Body(guard)
	if what == "haste" then
		b.haste = now + G.haste.cooldown
		raid.hasteUntil = now + G.haste.seconds
		guard.nextBiteAt = math.min(guard.nextBiteAt, now + 0.2)
		for thief, at in pairs(raid.pounce) do
			if at == 0 then
				raid.pounce[thief] = nil -- the owner's Haste gives one more roll for this crop
			end
		end
		core.Fx({ kind = "petMove", attacker = model, position = body and body.Position or nil, move = "Haste!" })
		return result(true, "haste", guard.name .. " is faster now!")
	end
	b.roar = now + G.roar.cooldown
	core.Fx({ kind = "petMove", attacker = model, position = body and body.Position or nil, move = "ROAR!" })
	local hit = 0
	for thief in pairs(raid.thieves) do
		local root = rootOf(thief)
		local t = core.Fighters()[thief]
		if root and t and body and onFarm(raid, root.Position) and flat(root.Position - body.Position).Magnitude <= G.roar.radius then
			core.Slow(t, G.roar.slowSeconds, G.roar.slowRatio)
			Steal.BreakHold(thief)
			Net.Tell(thief, guard.name .. " roars! You are slow for a moment.")
			hit += 1
		end
	end
	return result(true, "roar", if hit > 0 then guard.name .. " roared. The thief is slow!" else guard.name .. " roared, but the thief is too far.")
end

-- A player leaves: their farm's raid ends, and they are no thief any more.
function Guardians.Forget(core: any, player: Player)
	endRaid(core, player)
	clearIdle(player)
	rests[player] = nil
	buttons[player] = nil
	for _, raid in pairs(raids) do
		raid.thieves[player] = nil
		raid.pounce[player] = nil
	end
end

-- The rival's lesson (Tutorial/RivalLesson): a guard of a farm that is nobody's. The same body and thinking as
-- every Guardian; it never wins the crop back and does not rest. One call makes one guard.
-- o = { player, species, post: CFrame, floorY, inside: (Vector3) -> boolean, health, damage, duel }
function Guardians.Stage(core: any, o: any): any
	local def = C.pets[o.species]
	local now = os.clock()
	local raid: any = {
		plotId = 0, owner = o.player, centre = o.post.Position, floorY = o.floorY, thieves = {}, pounce = { [o.player] = 0 }, quietSince = 0,
		guard = nil, nextGuardAt = 0, hasteUntil = 0, defended = false, sent = "", sentAt = 0, stage = o,
	}
	local guard: any = {
		raid = raid, owner = o.player, petId = "", name = def.name, damage = o.damage, winChance = 0, pouncing = false, pounceSpeed = G.pounce.speed,
		fighter = nil, nextBiteAt = now, nextAttackAt = now, pushTo = nil, pushUntil = 0, liftAt = 0, liftSpeed = 0, liftAir = 0, shown = "",
	}
	BattlePet.Set(guard, def, nil, o.post, G.sizeScale, "Normal", false)
	local model = BattlePet.Body(guard)
	if model then
		model:SetAttribute("GuardOf", 0)
		model:SetAttribute("LessonFor", o.player.UserId)
		CollectionService:AddTag(model, "LessonOnly")
		CollectionService:AddTag(model, "CombatGuardian")
		guard.fighter = core.AddGuardian(model, guard, def, o.health)
		guard.fighter.duel = o.duel
		raid.guard = guard
	end
	return raid
end
function Guardians.StageWake(core: any, raid: any, on: boolean)
	local was = raid.thieves[raid.owner] ~= nil
	raid.thieves[raid.owner] = if on then os.clock() else nil
	local guard = raid.guard
	if on and not was and guard then
		local now = os.clock()
		guard.nextBiteAt, guard.nextAttackAt = now + 0.6, now + G.firstAttackSeconds
		local model, body = BattlePet.Body(guard)
		core.Fx({ kind = "petMove", attacker = model, position = body and body.Position or nil, move = "Guardian!" })
	end
end
function Guardians.StageStep(core: any, raid: any, now: number)
	if raid.guard then
		think(core, raid, raid.guard, now)
	end
end
function Guardians.StageEnd(core: any, raid: any)
	removeGuard(core, raid)
end

-- Studio tests only (GameplayTestHook): what the server knows about this owner's raid.
function Guardians.Debug(owner: Player): { [string]: any }?
	local raid = raids[owner]
	if not raid then
		return nil
	end
	local guard = raid.guard
	local f = guard and guard.fighter
	local body: BasePart? = nil
	if guard then
		local _, b = BattlePet.Body(guard)
		body = b
	end
	local n = 0
	for _ in pairs(raid.thieves) do
		n += 1
	end
	return {
		thieves = n,
		pet = guard and guard.petId,
		name = guard and guard.name,
		health = f and f.health,
		maxHealth = f and f.maxHealth,
		damage = guard and guard.damage,
		winChance = guard and guard.winChance,
		petBoost = f and f.petBoost,
		size = body and body.Size,
		position = body and body.Position,
		defended = raid.defended,
	}
end

function Guardians.ChanceForTests(chance: number?)
	testChance = chance
end

function Guardians.ResetForTests(core: any, owner: Player)
	endRaid(core, owner)
	rests[owner] = nil
	buttons[owner] = nil
end

return Guardians
