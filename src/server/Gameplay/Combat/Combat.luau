--!strict
-- Stage 13: the one combat controller (COMBAT_DESIGN.md sections 3 to 7 and 9). It runs every
-- fight outside the hub: chases, the Wilds and the test yard. Duels and the Arena will add
-- their own rules around it later; the fighting itself stays here.
--
-- The server decides everything: who can be hit, whether a hit lands, damage, cooldowns, the
-- Bond bar, knockdowns and who lost. A device only sends button presses (remote "Combat") and
-- where it faces. A hit lands `windup` seconds after the press, and range is checked then.
--
-- Fairness limits (COMBAT_DESIGN 4), each in one place:
--   helpless: a limit in a row         helpless()
--   one combo at most 45 damage        takeDamage() + release()
--   up again after 1 s                 knockDown() + getUp()
--   Perfect Guard, block, guard break  Combat.DealHit()
--   no hit during a dodge              Combat.DealHit() (Movement.IsInvulnerable)
--   Breakout                           tryBreakout()
--
-- A fighter is a player, a training dummy or a Guardian at home (Guardians.luau); all use the same code. Health is kept here for
-- the session (it is not saved: a player who rejoins starts at full health).
-- Timers: one Heartbeat runs everything (a short list of due times, and a step 10 times a second).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")

local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(ReplicatedStorage.Shared.Gameplay.Config)
local Net = require(Gameplay.Net)
local Movement = require(Gameplay.Movement)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local Steal = require(Gameplay.Stealing.Steal)
local Log = require(Gameplay.Log)
local Zones = require(script.Parent.Zones)
local HitTimer = require(script.Parent.HitTimer)
local TestYard = require(script.Parent.TestYard)
local Dummies = require(script.Parent.Dummies)
local Bots = require(script.Parent.Bots)
local BattlePet = require(script.Parent.BattlePet)
local PetMoves = require(script.Parent.PetMoves)
local Guardians = require(script.Parent.Guardians)
local Duels = require(script.Parent.Duels)
local Arena = require(script.Parent.Arena)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Pets = require(Gameplay.Pets.Pets)
local WorkerEffects = require(Gameplay.Pets.WorkerEffects)
local FightLuck = require(Gameplay.Pets.FightLuck)
local Traits = require(Gameplay.Progression.Traits)

local Combat = {}

local C = Config.Combat
local LAST: number = C.comboLength -- the last hit of the combo: the ending. ("fourth" in older names means this one)
local F = C.fairness
local B = C.block
local STEP_SECONDS = 0.1
local QUEUE_SECONDS = 0.7 -- a buffered press older than this is forgotten
local ACTIONS: { [string]: boolean } = { strike = true, strikeUp = true, blockStart = true, blockEnd = true, attack1 = true, attack2 = true, attack3 = true, ultimate = true, breakout = true }

type Attack = {
	kind: string, -- "strike" | "finisher" | "uppercut" | "downslam" | "slam" | "meteor" | "dash"
	step: number, -- which hit of the combo this is (1 to 4)
	damage: number,
	dir: Vector3,
	windup: number,
	reach: number?, -- dummies; players use their class
	flare: boolean?, -- Flare: a block does not stop this one
	bloom: boolean?, -- Full Bloom: the fourth press came at the right moment
	flown: boolean?, -- the air ball has already flown to a target beyond punch reach
}

-- How a hit throws the body (HitSpec.launch), and the same worked out for one target.
type Launch = { kind: string, studs: number?, rise: number?, up: number? } -- kind "back" | "up" | "down"
export type Flight = {
	kind: string,
	dir: Vector3, -- flat
	up: number, -- upward speed at the start (below 0: driven down)
	rise: number, -- kind "up": how high
	studs: number, -- how far it really goes (a wall or the yard's edge ends it)
	fullStuds: number, -- how far it would go without a wall; sets the speed
	airStuds: number, -- the part of fullStuds flown in the air; the rest is the skid
	air: number, -- seconds until it lands
	landY: number?, -- dummies: height of the ground where it ends
	wallAt: number?, -- seconds until it meets the wall
	wallPosition: Vector3?,
	normal: Vector3?,
}

-- Brace or Shelter is up (PetMoves "guard")
type Guard = { untilTime: number, hits: number, throwBack: number?, knockback: number?, move: string }

export type Fighter = {
	inst: Instance, -- the Player, or the dummy's Model (what CombatFx names)
	player: Player?,
	dummy: any?, -- Dummies.Dummy
	guardian: any?, -- Guardians.Guard (Stage 14)
	bot: any?, -- Bots.Bot: an Arena bot (D-127)
	power: number, -- times the damage of every strike (bots; 1 for everybody else)
	duel: any?, -- Duels.Duel while in a raid duel (Stage 15)
	class: string,
	pet: string?, -- the species that fights beside them
	petId: string?, -- the owned pet behind it; nil for a yard pick
	petLevel: number,
	petBoost: number, -- D-111: the pet's variant boost in a fight (at most Config.PetVariants.fightCap)
	petVariant: string,
	petHuge: boolean,
	picked: string?, -- "yard" or "test": a pick replaces the player's own pet and class
	color: Color3?, -- of the pet, for its effects
	guard: Guard?,
	flareUntil: number,
	slowUntil: number,
	slowRatio: number,
	hasteUntil: number,
	hasteRatio: number,
	health: number,
	maxHealth: number,
	baseSpeed: number,
	lastFightAt: number, -- last hit given or taken (pace, InCombat, Bond bar)
	regenAt: number,
	healFrom: number, -- when healing last ran (os.clock time); 0 = not healing
	-- attacking
	comboStep: number, -- hits already thrown in this combo (0 to LAST - 1)
	fourthShownUntil: number, -- the fourth hit just landed: CombatState shows 4 until the combo is over
	comboAt: number,
	busyUntil: number,
	strikeAt: number, -- the follow-through of a combo hit: no new Strike before this (a block is fine)
	pending: Attack?,
	queuedAt: number, -- a Strike pressed a moment too early (0: none)
	queuedAim: Vector3?,
	queuedUp: boolean, -- ... with Jump held
	-- Full Bloom: when Strike presses ARRIVED (an attack can start later than its press)
	pressAt: number, -- the latest press
	pressBefore: number, -- the one before it
	thirdPressAt: number, -- the press that started the hit before the last
	thirdStartAt: number, -- ... and when that hit started
	testGap: number?, -- Studio tests: the next fourth press counts as this long after the third
	lastEnding: string, -- the last ending that hit, for the tests ("uppercut", "finisher+bloom")
	wallsOff: boolean, -- Studio tests: this fighter's hits never end at a wall
	-- defending
	wantBlock: boolean, -- the Block button is held
	blocking: boolean,
	blockEndedAt: number,
	perfectUntil: number,
	blockHits: number,
	blockHitAt: number,
	-- helpless states
	stunUntil: number,
	down: boolean,
	downUntil: number,
	immuneUntil: number,
	frozenUntil: number, -- the cutscene of an ultimate: stands still, cannot act, cannot be hit
	helplessSince: number,
	helplessUntil: number,
	longestHelpless: number, -- measured, for the Stage 13 test
	chainDamage: number,
	chainHits: number, -- hits in this chain (for the combo counter)
	risenBy: any?, -- the fighter whose uppercut sent them up; may hit them once more (Meteor)
	risenUntil: number,
	launchId: number, -- counts launches, so an old wall timer knows it is over
	ragdolled: boolean,
	chainAt: number,
	lostUntil: number, -- above 0 while lying down after losing
	-- pet and bond
	attackReadyAt: { number }, -- the pet's three attacks
	petBusyUntil: number, -- the pet does one thing at a time
	petUse: any?, -- the attack that is going on (PetStrikes)
	petWaitId: number, -- counts presses that wait for the pet, so only the newest one counts
	petShare: number, -- times the damage of the pet's attacks (bots; 1 for everybody else)
	markMove: string?,
	flareMove: string?,
	breakoutReadyAt: number,
	bond: number,
	moonbondUntil: number, -- until then its ultimate is running
	-- who can be hit
	chaserUntil: number,
	struck: { [any]: number }, -- fighters I hit, and when (they may hit back)
	target: any?, -- the fighter I fought last (the pet stands beside them)
	targetAt: number,
	-- bookkeeping
	tokens: number,
	tokenAt: number,
	pickAt: number,
	dirty: boolean,
	pushedAt: number,
	pushedHealth: number,
	character: Model?,
	conn: RBXScriptConnection?,
}

local fighters: { [any]: Fighter } = {} -- key: the Player, or the dummy's Model
local timers: { { at: number, fn: () -> () } } = {}
local yard: TestYard.Info? = nil
local started = false
local lastTimerWarning = -math.huge

local resolveAttack: (f: Fighter, attack: Attack) -> ()
local settle: (f: Fighter, now: number) -> ()
local getUp: (f: Fighter, breakout: boolean) -> ()
local lose: (f: Fighter, attacker: Fighter?, now: number) -> ()
local ragdollModule: any = nil -- Combat/Ragdoll, if it is there (looks only)
local refresh: (f: Fighter) -> ()

------------------------------------------------------------------------------------------
-- Small helpers
------------------------------------------------------------------------------------------
local function after(delay: number, fn: () -> ())
	table.insert(timers, { at = os.clock() + math.max(delay, 0), fn = fn })
end

-- os.clock() time -> the clock every device shares (0 stays 0: "not set").
local function shared(t: number): number
	if t <= 0 then
		return 0
	end
	return workspace:GetServerTimeNow() + (t - os.clock())
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function unitFlat(v: Vector3, fallback: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	if f.Magnitude > 0.05 then
		return f.Unit
	end
	return fallback
end

local function round1(n: number): number
	return math.floor(n * 10 + 0.5) / 10
end

local function rootOf(f: Fighter): BasePart?
	local player = f.player
	if player then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			return root
		end
		return nil
	end
	local d = f.dummy
	if d and d.root.Parent then
		return d.root
	end
	if f.bot then
		return if f.bot.root.Parent then f.bot.root else nil
	end
	if f.guardian then
		local body = (f.inst :: Model).PrimaryPart
		return if body and body.Parent then body else nil
	end
	return nil
end

local function humanoidOf(f: Fighter): Humanoid?
	if f.bot then
		return f.bot.hum
	end
	local player = f.player
	local character = player and player.Character
	return character and character:FindFirstChildOfClass("Humanoid") or nil
end

local function carrying(f: Fighter): boolean
	local player = f.player
	return player ~= nil and Steal.IsCarrying(player)
end

-- Able to start something: standing, not stunned, not beaten.
local function ready(f: Fighter, now: number): boolean
	if f.lostUntil > 0 or f.down or now < f.stunUntil or now < f.frozenUntil or (f.duel and not f.duel.live) then
		return false
	end
	local player = f.player
	if player then
		local hum = humanoidOf(f)
		if not hum or hum.Health <= 0 then
			return false
		end
	end
	return rootOf(f) ~= nil
end

-- Limp body on or off (players only: a dummy's body is looked after by Dummies).
local function ragdoll(f: Fighter, on: boolean)
	local character = f.player and f.player.Character
	if not character or not ragdollModule or f.ragdolled == on then
		return
	end
	f.ragdolled = on
	pcall(if on then ragdollModule.Start else ragdollModule.Stop, character)
end

local function rarityBonus(f: Fighter): number
	local pet = f.pet and C.pets[f.pet]
	if not pet then
		return 0
	end
	-- rarity and pet level together never add more than maxBonus (COMBAT_DESIGN 5)
	-- in a duel only the rarity counts (5.2)
	return math.min(C.maxBonus, (C.rarityBonus :: any)[pet.rarity] + (if f.duel then 0 else C.levelBonus * (f.petLevel - 1)))
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

-- Are the fighter's feet more than `clear` studs above the ground? (Slam; jumping over a Pack)
local function airborne(f: Fighter, clear: number): boolean
	local player = f.player
	local root = rootOf(f)
	if not player or not root then
		return false
	end
	local hum = humanoidOf(f)
	local standing = root.Size.Y / 2 + (hum and hum.HipHeight or 2)
	rayParams.FilterDescendantsInstances = { player.Character :: Instance }
	return workspace:Raycast(root.Position, Vector3.new(0, -(standing + clear), 0), rayParams) == nil
end

local function sendFx(fx: { [string]: any })
	local pos: Vector3? = fx.position
	local range = C.fxRange
	for _, p in ipairs(Players:GetPlayers()) do
		local character = p.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not pos or (root and root:IsA("BasePart") and (root.Position - pos).Magnitude <= range) then
			Net.CombatFx:FireClient(p, fx)
		end
	end
end

local function setAttribute(inst: Instance, name: string, value: any)
	if inst:GetAttribute(name) ~= value then
		inst:SetAttribute(name, value)
	end
end

local function syncAttributes(f: Fighter, now: number)
	local inst = f.inst
	setAttribute(inst, "Health", math.ceil(f.health))
	setAttribute(inst, "MaxHealth", f.maxHealth)
	setAttribute(inst, "InCombat", f.duel ~= nil or now - f.lastFightAt < C.hudSeconds)
	setAttribute(inst, "CombatClass", f.class)
	setAttribute(inst, "BattlePet", f.pet)
	setAttribute(inst, "Downed", f.down or f.lostUntil > 0)
	setAttribute(inst, "Blocking", f.blocking)
	setAttribute(inst, "Stunned", now < f.stunUntil or (f.duel ~= nil and f.duel.phase == "intro"))
	local player = f.player
	if player then
		local root = rootOf(f)
		setAttribute(inst, "CombatSafe", if root and not f.duel and Zones.IsSafe(root.Position) then true else nil) -- punches hit nobody here
		local zone = root and Zones.Of(root.Position) or ""
		setAttribute(inst, "CombatZone", if zone == "yard" or zone == "wilds" then zone else nil)
		local cls = C.classes[f.class]
		setAttribute(inst, "DodgeCooldown", cls.dodgeCooldown or Config.Movement.dodge.cooldown)
	elseif f.dummy then
		Dummies.Show(f.dummy, f, now)
	elseif f.bot then
		Bots.Show(f)
	elseif f.guardian then
		Guardians.Show(f)
	end
end

local function stateOf(f: Fighter, now: number): { [string]: any }
	return {
		health = f.health,
		maxHealth = f.maxHealth,
		inCombat = f.duel ~= nil or now - f.lastFightAt < C.hudSeconds,
		blocking = f.blocking,
		downUntil = if f.lostUntil > 0 then shared(f.lostUntil) elseif f.down then shared(f.downUntil) else 0,
		immuneUntil = if f.immuneUntil > now then shared(f.immuneUntil) else 0,
		attackReadyAt = { shared(f.attackReadyAt[1]), shared(f.attackReadyAt[2]), shared(f.attackReadyAt[3]) },
		petBusyUntil = if f.petBusyUntil > now then shared(f.petBusyUntil) else 0,
		breakoutReadyAt = shared(f.breakoutReadyAt),
		bond = f.bond,
		moonbondUntil = if f.moonbondUntil > now then shared(f.moonbondUntil) else 0,
		ultimateReady = f.pet ~= nil and f.bond >= 0.999,
		class = f.class,
		pet = f.pet or "",
		comboStep = if now < f.fourthShownUntil then LAST else f.comboStep, -- hits done in this combo (0 to LAST)
		-- more than the contract asks for; a client may ignore these
		stunUntil = if f.stunUntil > now then shared(f.stunUntil) else 0,
		lost = f.lostUntil > 0,
	}
end

local function pushState(f: Fighter, now: number)
	local player = f.player
	if player then
		f.dirty = false
		f.pushedAt = now
		f.pushedHealth = f.health
		Net.CombatState:FireClient(player, stateOf(f, now))
	end
end

------------------------------------------------------------------------------------------
-- Walk speed. This module is the only one that sets it: pace after a hit, carrying a stolen
-- crop (Steal asks through Combat.RefreshSpeed), blocking, and standing still while helpless.
------------------------------------------------------------------------------------------
local function wantedSpeed(f: Fighter, now: number): number
	if f.lostUntil > 0 or f.down or now < f.stunUntil or (f.duel and f.duel.phase == "intro") then
		return 0
	end
	local speed = f.baseSpeed
	if f.player then -- players: fast in safe zones, normal elsewhere (D-097)
		local root = rootOf(f)
		local M = Config.Movement
		local running = f.player:GetAttribute("Sprinting") == true and not f.blocking
		if root and Zones.IsSafe(root.Position) then
			speed = if running then M.safeSprintSpeed else M.safeWalkSpeed
		else
			speed = if running then M.sprintSpeed else M.walkSpeed
		end
	end
	local carries = carrying(f)
	if carries then
		speed *= Steal.CarryPace(f.player :: Player) -- 30% slower, walking and running (D-102)
	end
	if now - f.lastFightAt < C.pace.holdSeconds then
		speed = math.min(speed, C.pace.fightSpeed)
	elseif f.player and not carries and not f.duel then
		speed *= 1 + Traits.Value(f.player, "QuickFeet") -- Stage 22: only outside fights
	end
	if carries then
		-- (no pet move makes a carrier faster)
	elseif now < f.hasteUntil then
		speed *= f.hasteRatio
	end
	if now < f.slowUntil then
		speed *= f.slowRatio
	end
	if f.blocking then
		speed *= C.pace.blockSpeedRatio
	end
	return speed
end

local function applySpeed(f: Fighter, now: number, easeSeconds: number)
	local hum = humanoidOf(f)
	if not hum then
		return
	end
	local want = wantedSpeed(f, now)
	local have = hum.WalkSpeed
	if have == want then
		return
	end
	-- ease between walking speeds; stopping and starting again are at once
	if easeSeconds > 0 and want > 0 and have > 0 then
		local step = C.pace.easePerSecond * easeSeconds
		want = have + math.clamp(want - have, -step, step)
	end
	hum.WalkSpeed = want
end

function Combat.RefreshSpeed(player: Player)
	local f = fighters[player]
	if f then
		applySpeed(f, os.clock(), 0)
	end
end

------------------------------------------------------------------------------------------
-- Who can be hit (COMBAT_DESIGN 6.5 and the Stage 13 contract)
------------------------------------------------------------------------------------------
-- Two who fight side by side (the Arena's 2v2): nothing one of them does hurts the other.
local function sameTeam(a: Fighter, t: Fighter): boolean
	local teams = a.duel and a.duel == t.duel and a.duel.teams
	return if teams then teams[a.inst] ~= nil and teams[a.inst] == teams[t.inst] else false
end

local function canHit(a: Fighter, t: Fighter, now: number): boolean
	if a == t or t.lostUntil > 0 then
		return false
	end
	local aRoot, tRoot = rootOf(a), rootOf(t)
	if not aRoot or not tRoot then
		return false
	end
	local aPos, tPos = aRoot.Position, tRoot.Position
	local aYard, tYard = Zones.InYard(aPos), Zones.InYard(tPos)
	local aPlayer, tPlayer = a.player, t.player
	if tPlayer then
		local hum = humanoidOf(t)
		if not hum or hum.Health <= 0 then
			return false
		end
	end
	if a.duel or t.duel then
		if a.duel and a.duel.lesson and not aPlayer and not tPlayer then
			return false -- the rival and his Guardians are friends
		end
		return a.duel == t.duel and a.duel.live and not sameTeam(a, t) -- a duel: those in it, and nobody from outside (D-084)
	end
	if a.guardian or t.guardian then
		return Guardians.CanFight(a, t) -- a Guardian and a thief on its own farm, nobody else
	end
	if not aPlayer or not tPlayer then
		return aYard and tYard -- dummies stand in the yard: hits to and from them stay inside it
	end
	if aYard or tYard then
		return aYard and tYard -- a hit never crosses the yard wall
	end
	if Zones.IsSafe(aPos) or Zones.IsSafe(tPos) then
		return false -- the hub is always safe
	end
	if Steal.IsCarrying(tPlayer) then
		return true -- a thief can be hit by anyone
	end
	-- During a chase nobody may hit the owner of the stolen crop. To keep that fair, the
	-- owner may only hit the people carrying a crop while it lasts.
	if Steal.IsRobbed(tPlayer) or Steal.IsRobbed(aPlayer) then
		return false
	end
	-- Stage 14: a raider and the owner who came home fight each other on the owner's farm
	if Guardians.Raiding(aPlayer, tPlayer) or Guardians.Raiding(tPlayer, aPlayer) then
		return true
	end
	if Zones.InWilds(aPos) and Zones.InWilds(tPos) then
		return true
	end
	if now < t.chaserUntil then
		return true -- they hit a thief in the last few seconds
	end
	local hitMe = t.struck[a]
	return hitMe ~= nil and now - hitMe < C.chase.retaliateSeconds -- they hit me: I may hit back
end

------------------------------------------------------------------------------------------
-- Fairness: helpless time and combo damage
------------------------------------------------------------------------------------------
-- Makes `f` helpless for up to `seconds`, never past the limit (maxHelplessSeconds). Returns when it ends.
-- When the limit is reached, the fighter is free at that moment and cannot be hit for a bit.
local function helpless(f: Fighter, seconds: number, now: number): number
	if now - f.helplessUntil > F.helplessGapSeconds then
		f.helplessSince = now -- they were free long enough: a new count starts
	end
	local limit = f.helplessSince + F.maxHelplessSeconds
	local untilTime = math.min(now + seconds, limit)
	if now + seconds >= limit then
		f.immuneUntil = math.max(f.immuneUntil, limit + F.releaseImmuneSeconds)
	end
	if untilTime > f.helplessUntil then
		f.helplessUntil = untilTime
	end
	f.longestHelpless = math.max(f.longestHelpless, f.helplessUntil - f.helplessSince)
	return untilTime
end

-- How long `f` could still be made helpless right now (changes nothing).
local function helplessRoom(f: Fighter, now: number): number
	if now - f.helplessUntil > F.helplessGapSeconds then
		return F.maxHelplessSeconds
	end
	return f.helplessSince + F.maxHelplessSeconds - now
end

-- Takes health, never more than the combo limit allows. Returns what was really taken and
-- whether the limit was reached (the target must then be released).
local function takeDamage(target: Fighter, amount: number, now: number): (number, boolean)
	if now - target.chainAt > F.comboWindowSeconds then
		target.chainDamage = 0
		target.chainHits = 0
	end
	local room = F.comboDamageCap - target.chainDamage
	local released = false
	if amount >= room then
		amount = math.max(room, 0)
		released = true
	end
	amount = round1(amount)
	if amount > 0 or released then
		target.chainAt = now
	end
	target.chainDamage += amount
	target.health = math.max(0, target.health - amount)
	return amount, released
end

-- Stops whatever the fighter was about to do.
local function interrupt(f: Fighter)
	f.pending = nil
	f.queuedAt = 0
	f.queuedAim = nil
	f.queuedUp = false
	f.comboStep = 0
	f.strikeAt = 0
end

local function dropBlock(f: Fighter, now: number)
	if f.blocking then
		f.blocking = false
		f.blockEndedAt = now
		f.perfectUntil = 0
	end
end

-- The combo limit was reached: free at once and safe for a moment.
local function release(f: Fighter, now: number)
	f.chainDamage = 0
	f.chainHits = 0
	f.immuneUntil = math.max(f.immuneUntil, now + F.releaseImmuneSeconds)
	f.stunUntil = math.min(f.stunUntil, now)
	f.helplessUntil = math.min(f.helplessUntil, now)
	if f.down then
		getUp(f, false)
	end
end

local function stun(f: Fighter, seconds: number, now: number)
	interrupt(f)
	dropBlock(f, now)
	local untilTime = helpless(f, seconds, now)
	if untilTime > f.stunUntil then
		f.stunUntil = untilTime
	end
	after(f.stunUntil - now + 0.01, function()
		refresh(f)
	end)
end

-- Gets `f` up when downUntil is over (checked again then: a wall or a Meteor may have moved it).
local function standUpLater(f: Fighter, now: number)
	after(f.downUntil - now, function()
		if f.down and os.clock() >= f.downUntil - 0.005 then
			getUp(f, false)
		end
	end)
end

-- Also for somebody already lying or flying (Meteor): never shorter than it was.
local function knockDown(f: Fighter, attacker: Fighter?, now: number, seconds: number?): boolean
	local untilTime = math.max(helpless(f, seconds or C.getUpSeconds, now), f.downUntil)
	if untilTime - now < 0.05 then
		return false -- the helpless limit is used up: they stay on their feet
	end
	interrupt(f)
	dropBlock(f, now)
	f.down = true
	f.downUntil = untilTime
	local root = rootOf(f)
	sendFx({ kind = "knockdown", attacker = attacker and attacker.inst or nil, target = f.inst, position = root and root.Position or nil })
	standUpLater(f, now)
	return true
end

getUp = function(f: Fighter, breakout: boolean)
	if fighters[f.inst] ~= f then
		return -- the player left while lying down
	end
	local now = os.clock()
	f.down = false
	f.downUntil = 0
	f.risenBy = nil
	f.helplessUntil = math.min(f.helplessUntil, now)
	ragdoll(f, false)
	if breakout then
		f.immuneUntil = math.max(f.immuneUntil, now + C.breakout.immuneSeconds)
		f.breakoutReadyAt = now + C.breakout.rechargeSeconds
	end
	local root = rootOf(f)
	sendFx({ kind = "getup", target = f.inst, position = root and root.Position or nil, move = if breakout then "breakout" else nil })
	refresh(f)
end

-- A push the hit player's own device applies (the server cannot push a player's character).
local function knock(f: Fighter, dir: Vector3, studs: number)
	local player = f.player
	if player then
		local room = studs + 6
		local now = os.clock()
		applySpeed(f, now, 0)
		Movement.Allow(player, room)
		Net.Knockback:FireClient(player, dir * (studs * C.knockback.speedPerStud) + Vector3.new(0, C.knockback.upSpeed, 0))
		if wantedSpeed(f, now) < 1 then
			-- Knocked down = walk speed 0. On its next step the movement check sees the speed drop
			-- and cuts the room it had just been given, so the push would be undone. The room is
			-- given once more after that step. (Cleaner: one line in Movement.Allow; see the report.)
			after(0.06, function()
				if fighters[player] == f then
					Movement.Allow(player, room)
				end
			end)
		end
	elseif f.dummy then
		Dummies.Push(f.dummy, dir, studs)
	elseif f.bot then
		Bots.Push(f.bot, dir, studs)
	elseif f.guardian then
		Guardians.Push(f, dir, studs)
	end
end

-- Walks slower / faster for a while (Stomp, Roar; Twin Leap).
local function slow(f: Fighter, seconds: number, ratio: number)
	f.slowUntil = os.clock() + seconds
	f.slowRatio = ratio
	refresh(f)
end
local function haste(f: Fighter, seconds: number, ratio: number)
	f.hasteUntil = os.clock() + seconds
	f.hasteRatio = ratio
	refresh(f)
end

local function push(f: Fighter, velocity: Vector3)
	local player = f.player
	if player then
		Movement.Allow(player, C.hit.pushStuds + 2)
		Net.Knockback:FireClient(player, velocity)
	elseif f.bot then
		Bots.Nudge(f.bot, velocity)
	end
end

local function addBond(f: Fighter, amount: number)
	if f.pet and f.moonbondUntil <= os.clock() and amount > 0 then
		f.bond = math.min(1, f.bond + amount)
		f.dirty = true
	end
end

-- Seconds before healing starts. Stage 22: the Second Wind trait makes it shorter, never in a
-- raid duel or the Arena (nobody heals there anyway).
local function regenDelay(f: Fighter): number
	if f.dummy then
		return C.dummies.restSeconds
	end
	if f.player and not f.duel then
		return math.max(1, C.regen.delaySeconds - Traits.Value(f.player, "SecondWind"))
	end
	return C.regen.delaySeconds
end

-- Both are in a fight now: pace, healing delay, who hit whom.
local function engage(attacker: Fighter?, target: Fighter, now: number)
	target.lastFightAt = now
	target.regenAt = now + regenDelay(target)
	target.dirty = true
	if attacker then
		attacker.lastFightAt = now
		attacker.regenAt = math.max(attacker.regenAt, now + regenDelay(attacker))
		attacker.struck[target] = now
		attacker.target = target
		attacker.targetAt = now
		attacker.dirty = true
		if attacker.player and target.player and attacker ~= target and not target.duel then
			HitTimer.Hit(attacker.player, rootOf(attacker), target.player, rootOf(target), now) -- 15 s in combat, both
		end
	end
end

------------------------------------------------------------------------------------------
-- Launches (D-100): a combo's ending throws the body. The flight is worked out once, when the hit
-- lands: how far, how long, and whether a wall is in the way. A player's own device then flies
-- its character, Dummies moves a dummy, Guardians a Guardian.
------------------------------------------------------------------------------------------
local mapParams = RaycastParams.new()
mapParams.FilterType = Enum.RaycastFilterType.Exclude
mapParams.RespectCanCollide = true

-- Only the map stops a body: not other fighters, pets or the parts of a pet move.
local function aimAtMap()
	local out: { Instance } = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(out, p.Character)
		end
	end
	for _, f in pairs(fighters) do
		if not f.player then
			table.insert(out, f.inst)
		end
	end
	for _, name in ipairs({ "CombatPets", "CombatEffects" }) do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(out, folder)
		end
	end
	mapParams.FilterDescendantsInstances = out
end

-- The nearest steep surface within `studs` of `from`: (distance, position, normal).
local function wallAhead(from: Vector3, dir: Vector3, studs: number): (number?, Vector3?, Vector3?)
	local best: number?, at: Vector3?, normal: Vector3? = nil, nil, nil
	for _, drop in ipairs({ 0, 1.2 }) do -- the middle of the body, and the legs (low walls)
		local hit = workspace:Raycast(from - Vector3.new(0, drop, 0), dir * studs, mapParams)
		if hit and math.abs(hit.Normal.Y) < 0.5 and (best == nil or hit.Distance < best) then
			best, at, normal = hit.Distance, hit.Position, hit.Normal
		end
	end
	return best, at, normal
end

local function standingHeight(f: Fighter, root: BasePart): number
	local hum = humanoidOf(f)
	return if hum then root.Size.Y / 2 + hum.HipHeight elseif f.dummy then Dummies.StandingHeight else root.Size.Y / 2
end

local function planFlight(f: Fighter, root: BasePart, dir: Vector3, how: Launch, strength: number, walls: boolean): Flight
	aimAtMap()
	local g = workspace.Gravity
	local K = C.knockback
	local from = root.Position
	local ground = workspace:Raycast(from, Vector3.new(0, -60, 0), mapParams)
	local height = if ground then math.max(0, ground.Distance - standingHeight(f, root)) else 0
	local up, rise, full = how.up or 0, 0, 0
	if how.kind == "up" then
		-- never higher than the movement check allows a player to be
		local top = if height > 2 then C.uppercut.airMaxHeight else C.uppercut.maxHeight
		rise = math.clamp((how.rise or 0) * strength, 0, math.max(2, top - height))
		up = math.sqrt(2 * g * rise)
	elseif how.kind == "back" then
		full = (how.studs or 0) * strength
	elseif height > 2 then
		up = -C.meteor.fallSpeed -- up in the air: driven into the ground
	else
		up = C.downslam.bounceUp -- on the ground already: a small bounce
	end
	local air = math.max(0.05, (up + math.sqrt(up * up + 2 * g * height)) / g)
	local flight: Flight = { kind = how.kind, dir = dir, up = up, rise = rise, studs = full, fullStuds = full, airStuds = full * K.airShare, air = air }
	if full > 0 then
		local distance: number?, at: Vector3?, normal: Vector3? = nil, nil, nil
		if walls then
			distance, at, normal = wallAhead(from, dir, full + C.wall.bodyStuds)
		end
		if distance then
			local stop = math.max(0, distance - C.wall.bodyStuds)
			flight.studs = stop
			flight.wallPosition, flight.normal = at, normal
			local skid = full - flight.airStuds
			if stop <= flight.airStuds then
				flight.wallAt = stop / flight.airStuds * air
			else -- it skids into the wall, slowing down
				flight.wallAt = air + K.skidSeconds * (1 - math.sqrt(math.max(0, 1 - (stop - flight.airStuds) / skid)))
			end
		end
		if f.dummy then
			-- a dummy never leaves the yard (the open door)
			local s = flight.studs
			while s > 0 and not Zones.InYard(from + dir * (s + 0.8)) do
				s = math.max(0, s - 1)
				flight.wallAt = nil
			end
			flight.studs = s
		end
	end
	if f.dummy then
		local under = workspace:Raycast(from + dir * flight.studs + Vector3.new(0, 1, 0), Vector3.new(0, -60, 0), mapParams)
		flight.landY = if under then under.Position.Y else nil
	end
	return flight
end

-- The body meets the wall: a little more damage and time on the ground, inside the same limits.
local function hitWall(f: Fighter, attacker: Fighter?, flight: Flight, id: number)
	if fighters[f.inst] ~= f or f.launchId ~= id or (not f.down and f.lostUntil <= 0) then
		return -- gone, launched again, or free already (Breakout, the combo limit)
	end
	local now = os.clock()
	local dealt, released = 0, false
	local alive = f.lostUntil <= 0
	if alive then
		dealt, released = takeDamage(f, C.wall.damage * (if now < f.moonbondUntil then C.moonbond.damageTakenRatio else 1), now)
		engage(if attacker and fighters[attacker.inst] == attacker then attacker else nil, f, now)
	end
	sendFx({
		kind = "wall",
		attacker = attacker and attacker.inst or nil,
		target = f.inst,
		position = flight.wallPosition,
		normal = flight.normal,
		damage = dealt,
		combo = f.chainHits,
		total = round1(f.chainDamage),
		health = f.health,
		maxHealth = f.maxHealth,
	})
	if not alive then
		return -- already beaten: the crash is only for the eyes
	end
	addBond(f, dealt * C.bond.perDamageTaken)
	if f.health <= 0 then
		lose(f, attacker, now)
	elseif released then
		release(f, now)
	else
		local untilTime = helpless(f, math.max(0, f.downUntil - now) + C.wall.helplessSeconds, now)
		if untilTime > f.downUntil then
			f.downUntil = untilTime
			standUpLater(f, now)
		end
	end
	refresh(f)
end

local function launch(f: Fighter, attacker: Fighter?, flight: Flight, now: number)
	f.launchId += 1
	local id = f.launchId
	local player = f.player
	local delay = flight.wallAt
	if player then
		applySpeed(f, now, 0)
		ragdoll(f, true) -- before the push: a loose body takes it as a whole
		Movement.Allow(player, flight.studs + 10)
		local speed = flight.airStuds / flight.air
		Net.Knockback:FireClient(player, flight.dir * speed + Vector3.new(0, flight.up, 0))
		if delay then
			delay += math.min(player:GetNetworkPing(), 0.15) -- their device starts the flight a moment later
		end
	elseif f.dummy then
		Dummies.Launch(f.dummy, flight, now)
	elseif f.bot then
		Bots.Launch(f.bot, flight)
	elseif f.guardian then
		Guardians.Launch(f, flight)
		return -- a Guardian stops at a wall, but takes nothing from it (its balance stays)
	end
	if delay then
		after(delay, function()
			hitWall(f, attacker, flight, id)
		end)
	end
end

-- Does the fighter's block face the place the hit comes from?
local function facesAttack(target: Fighter, root: BasePart, from: Vector3): boolean
	local toAttack = flat(from - root.Position)
	if toAttack.Magnitude < 0.5 then
		return true
	end
	local look = unitFlat(root.CFrame.LookVector, Vector3.zAxis)
	return look:Dot(toAttack.Unit) >= math.cos(math.rad(B.frontDegrees))
end

------------------------------------------------------------------------------------------
-- One hit. Every strike, pet move and ultimate ends here, so every rule is checked once.
------------------------------------------------------------------------------------------
export type HitSpec = {
	damage: number,
	move: string, -- shown by the client ("strike1", "finisher", "slam", "Grip", ...)
	from: Vector3, -- where the hit comes from (block direction, knockback direction)
	fourth: boolean?, -- a fourth hit (crop drop, Bond bar)
	slam: boolean?,
	unblockable: boolean?, -- breaks a block at once
	ignoreBlock: boolean?, -- a block does not stop it and is not broken by it (a hold)
	knockdown: boolean?,
	knockback: number?, -- studs
	stun: number?, -- seconds
	push: number?, -- small push speed; negative pulls
	extras: { { damage: number, move: string } }?, -- the pet's light hit, the spirit strike
	blockRatio: number?,
	noStagger: boolean?, -- a Perfect Guard does not stagger the attacker (things that run in)
	big: boolean?, -- finisher feedback on the client
	launch: Launch?, -- how the body flies, together with knockdown
	launchBeaten: boolean?, -- ... only when this hit wins the fight (the air ball stuns otherwise)
	downSeconds: number?, -- longer or shorter on the ground than C.getUpSeconds
	bloom: boolean?,
	meteor: boolean?, -- for a target the attacker's own uppercut sent up, and nobody else
}

-- Returns "hit" | "block" | "guardBreak" | "perfect" | "dodged" | "immune" | "none".
function Combat.DealHit(attacker: Fighter?, target: Fighter, spec: HitSpec): string
	local now = os.clock()
	local root = rootOf(target)
	-- Meteor: the one hit that may reach somebody who is helpless in the air
	local meteor = spec.meteor == true and attacker ~= nil and target.risenBy == attacker and now < target.risenUntil
	if not root or target.lostUntil > 0 or (target.down and not C.hitDowned and not meteor) or (spec.meteor and not meteor) then
		return "none"
	end
	if now < target.frozenUntil or (attacker and now < attacker.frozenUntil) then
		return "none" -- a cutscene: nobody in it can be hit, and nothing of theirs hits
	end
	target.risenBy = nil -- once per rise
	local aInst = attacker and attacker.inst or nil
	local pos = root.Position
	local tPlayer = target.player
	if tPlayer and Movement.IsInvulnerable(tPlayer) then
		sendFx({ kind = "miss", attacker = aInst, target = target.inst, position = pos, move = "dodged" })
		return "dodged"
	end
	-- (the helpless limit makes a target immune early, while it is still helpless: not for a Meteor)
	if now < target.immuneUntil and not meteor then
		sendFx({ kind = "miss", attacker = aInst, target = target.inst, position = pos, move = "immune" })
		return "immune"
	end
	if (target.duel or (attacker and attacker.duel)) and (not target.duel or not target.duel.live or (attacker and (attacker.duel ~= target.duel or (attacker ~= target and sameTeam(attacker, target))))) then
		return "none" -- a move that began before the duel, or is still going on after it
	end
	local away = unitFlat(pos - spec.from, unitFlat(-root.CFrame.LookVector, Vector3.zAxis))
	if not spec.unblockable and PetMoves.Walled(spec.from, pos) then
		sendFx({ kind = "block", attacker = aInst, target = target.inst, position = pos, damage = 0, move = "Wall" })
		return "block"
	end
	-- Brace and Shelter take the hit, from any side. A Slam or a Flare breaks them; a hold or
	-- a Ram goes past them.
	local guard = target.guard
	if guard and now < guard.untilTime and not spec.ignoreBlock then
		if spec.unblockable then
			target.guard = nil
		else
			guard.hits -= 1
			if guard.hits <= 0 then
				target.guard = nil
			end
			engage(attacker, target, now)
			refresh(target)
			if guard.throwBack and attacker and not spec.noStagger then
				sendFx({ kind = "perfect", attacker = aInst, target = target.inst, position = pos, damage = 0, move = guard.move })
				local back, freed = takeDamage(attacker, spec.damage * guard.throwBack, now)
				if back > 0 then
					sendFx({ kind = "hit", attacker = target.inst, target = aInst, position = spec.from, damage = back, finisher = true, move = guard.move })
				end
				if attacker.health <= 0 then
					lose(attacker, target, now)
				elseif freed then
					release(attacker, now)
				else
					stun(attacker, B.perfectStagger, now)
					knock(attacker, -away, guard.knockback or 10)
				end
				refresh(attacker)
				return "perfect"
			end
			sendFx({ kind = "block", attacker = aInst, target = target.inst, position = pos, damage = 0, move = guard.move })
			return "block"
		end
	end
	local reduce = if now < target.moonbondUntil then C.moonbond.damageTakenRatio else 1
	local guardBroken = false
	local total = 0
	local released = false
	local flight: Flight? = nil
	local blocked = target.blocking and not spec.ignoreBlock and not carrying(target) and facesAttack(target, root, spec.from)

	if blocked and not spec.unblockable then
		if now <= target.perfectUntil then
			-- Perfect Guard: no damage, and the attacker staggers
			target.perfectUntil = 0
			engage(attacker, target, now)
			addBond(target, C.bond.perfectGuard)
			if attacker and not spec.noStagger then
				stun(attacker, B.perfectStagger, now)
				refresh(attacker)
			end
			sendFx({ kind = "perfect", attacker = aInst, target = target.inst, position = pos, damage = 0, move = spec.move })
			return "perfect"
		end
		total, released = takeDamage(target, spec.damage * (spec.blockRatio or B.damageRatio) * reduce, now)
		if now - target.blockHitAt > B.countResetSeconds then
			target.blockHits = 0
		end
		target.blockHits += 1
		target.blockHitAt = now
		local cls = C.classes[target.class]
		guardBroken = target.blockHits >= (cls.blockBreakHits or B.breakHits)
		sendFx({ kind = "block", attacker = aInst, target = target.inst, position = pos, damage = total, move = spec.move })
	else
		guardBroken = blocked -- an unblockable hit on a block
		-- all damage first: whether the body flies depends on it, and the first message says so
		local shown: { { [string]: any } } = {}
		local function deal(amount: number, move: string, big: boolean)
			local dealt: number
			dealt, released = takeDamage(target, amount * reduce, now)
			total += dealt
			table.insert(shown, { kind = "hit", attacker = aInst, target = target.inst, position = pos, damage = dealt, finisher = big, move = move, total = round1(target.chainDamage), health = target.health, maxHealth = target.maxHealth })
		end
		deal(spec.damage, spec.move, spec.big == true)
		if spec.damage > 0 then
			target.chainHits += 1
		else
			table.clear(shown) -- a hold: nothing to show
		end
		for _, extra in ipairs(spec.extras or {}) do
			if released then
				break
			end
			deal(extra.damage, extra.move, false)
		end
		local beaten = target.health <= 0
		if spec.launch and not blocked and (beaten or (not spec.launchBeaten and not released and helplessRoom(target, now) >= 0.05)) then
			flight = planFlight(target, root, away, spec.launch, if spec.bloom then C.bloom.knockback else 1, attacker == nil or not attacker.wallsOff)
		end
		for i, fx in ipairs(shown) do
			fx.combo = target.chainHits
			if i == 1 then
				fx.bloom = spec.bloom
				if spec.launchBeaten and not beaten and not released and not blocked then
					fx.stun = spec.stun
				end
				if flight then
					fx.launch = { dir = flight.dir, studs = flight.studs, up = flight.up, kind = flight.kind, rise = flight.rise, seconds = flight.air, wallAt = flight.wallAt }
				end
			end
			sendFx(fx)
		end
	end

	engage(attacker, target, now)
	addBond(target, total * C.bond.perDamageTaken)
	if attacker and spec.fourth and not blocked then
		addBond(attacker, C.bond.fourthHit)
	end

	-- what the hit does to the target's body
	if flight and target.health <= 0 then
		launch(target, attacker, flight, now) -- knocked out: it still flies (lose() follows below)
	elseif released then
		release(target, now)
	elseif guardBroken then
		target.blockHits = 0
		sendFx({ kind = "guardBreak", attacker = aInst, target = target.inst, position = pos })
		stun(target, B.brokenSeconds, now)
	elseif not blocked then
		if spec.knockdown then
			if knockDown(target, attacker, now, spec.downSeconds) then
				if flight then
					if flight.kind == "up" and attacker then
						target.risenBy = attacker
						target.risenUntil = math.min(target.downUntil, now + flight.air + C.meteor.graceSeconds)
					end
					launch(target, attacker, flight, now)
				elseif spec.knockback then
					knock(target, away, spec.knockback)
				end
			end
		elseif spec.stun then
			stun(target, spec.stun, now)
			if spec.knockback then
				knock(target, away, spec.knockback) -- Ram: far, but still on their feet
			elseif spec.push then
				push(target, away * spec.push)
			end
		end
	end

	if attacker and tPlayer and attacker.guardian then
		Guardians.Touch(attacker.guardian, tPlayer)
	elseif attacker and attacker.player and target.guardian then
		Guardians.Touch(target.guardian, attacker.player)
	end
	if tPlayer and not blocked then
		Steal.BreakHold(tPlayer) -- hit while grabbing a crop: the grab starts again
	end

	-- the chase: a thief who is hit may drop the crop (Steal decides and moves it)
	if tPlayer and Steal.IsCarrying(tPlayer) then
		if attacker then
			attacker.chaserUntil = now + C.chase.chaserSeconds
		end
		local dropped = Steal.OnHit(tPlayer, attacker and attacker.player or nil, {
			damage = total,
			finisher = spec.fourth == true and not blocked,
			slam = spec.slam == true,
			guardBreak = guardBroken,
			defeated = target.health <= 0,
			-- a Guardian's pounce wins the crop back at once (D-135)
			snatch = attacker ~= nil and attacker.guardian ~= nil and not blocked and Guardians.Wins(attacker.guardian, tPlayer),
			by = if attacker and attacker.guardian then attacker.guardian.name else nil,
		})
		if dropped and attacker then
			addBond(attacker, C.bond.stopThief)
		end
	end

	-- D-123: a hit that lands fills the attacker's Fight Luck bar
	if attacker and attacker.player and not blocked and attacker ~= target and not (attacker.duel and attacker.duel.lesson) then
		FightLuck.Hit(attacker.player, target.health <= 0 and not target.bot, target.dummy ~= nil) -- (a beaten bot pays at the end of its fight)
	end

	if target.health <= 0 then
		lose(target, attacker, now)
	end
	refresh(target)
	if attacker then
		attacker.dirty = true
	end
	return if guardBroken then "guardBreak" elseif blocked then "block" else "hit"
end

------------------------------------------------------------------------------------------
-- Losing (COMBAT_DESIGN 6.7): lie down 3 s, stand up at your own farm with 30 health.
-- Nothing a player owns is lost. In the test yard a player stands up at the yard's door.
------------------------------------------------------------------------------------------
local function homeOf(player: Player): CFrame?
	local plotId = FarmPlots.PlotOf(player)
	local lot = plotId and FarmPlots.GetLot(plotId)
	local starter = lot and lot:FindFirstChild("Starter_60x60", true)
	if starter and starter:IsA("BasePart") then
		local at = (starter.CFrame * CFrame.new(0, 4, -24)).Position
		local toward = (starter.CFrame * CFrame.new(0, 4, 0)).Position
		return CFrame.lookAt(at, toward)
	end
	return nil
end

local function standUpAfterLoss(f: Fighter, inYard: boolean)
	if f.lostUntil <= 0 or f.duel then
		return
	end
	local now = os.clock()
	f.lostUntil = 0
	f.stunUntil = 0
	f.down = false
	f.helplessUntil = now
	f.chainDamage = 0
	f.chainHits = 0
	f.launchId += 1
	ragdoll(f, false)
	f.immuneUntil = now + C.loseSafeSeconds
	local d = f.dummy
	if d then
		f.health = f.maxHealth
		Dummies.Reset(d)
		refresh(f)
		return
	end
	local player = f.player :: Player
	if fighters[player] ~= f then
		return
	end
	local y = yard
	local to: CFrame? = nil
	if inYard and C.yard.loseStaysInYard and y then
		f.health = f.maxHealth
		to = y.door
	else
		f.health = C.loseHealth
		to = homeOf(player)
	end
	local character = player.Character
	if character and to then
		character:PivotTo(to)
	end
	local root = rootOf(f)
	sendFx({ kind = "getup", target = f.inst, position = root and root.Position or nil, move = "defeat" })
	refresh(f)
end

lose = function(f: Fighter, attacker: Fighter?, now: number)
	if f.lostUntil > 0 then
		return
	end
	if f.guardian then
		interrupt(f)
		f.lostUntil = now + 1 -- out of the fight; Guardians takes it away and lets it rest
		Guardians.Beaten(Combat, f, attacker and attacker.player or nil)
		return
	end
	f.guard = nil
	f.flareUntil = 0
	interrupt(f)
	dropBlock(f, now)
	f.wantBlock = false
	f.down = false
	f.risenBy = nil
	ragdoll(f, true)
	f.stunUntil = 0
	f.moonbondUntil = 0
	f.bond = 0
	local root = rootOf(f)
	local inYard = root ~= nil and Zones.InYard(root.Position)
	local duel = f.duel
	-- in a duel you lie there until Duels has shown the result and sends both home
	local seconds = if duel then Config.Duel.resultSeconds + 1 elseif f.dummy then C.dummies.downSeconds else C.loseDownSeconds
	local wholeSeconds = math.ceil(seconds)
	f.lostUntil = now + seconds
	sendFx({ kind = "knockdown", attacker = attacker and attacker.inst or nil, target = f.inst, position = root and root.Position or nil, finisher = true, move = "defeat" })
	if duel then
		return
	end
	local player = f.player
	if player then
		HitTimer.Clear(player)
	end
	if player and attacker and attacker.player and attacker ~= f and not inYard then
		FightLuck.Result(attacker.player, player, true, 1, 0, true) -- D-126: a knockout out in the world
	end
	if player then
		if inYard and C.yard.loseStaysInYard then
			Net.Tell(player, string.format("Knocked out! Back on your feet in %d seconds.", wholeSeconds))
		else
			Net.Tell(player, string.format("You lost the fight. You keep everything you own. Back at your farm in %d seconds.", wholeSeconds))
		end
		Log.Info("Combat", "%d lost a fight", player.UserId)
	end
	after(seconds, function()
		standUpAfterLoss(f, inYard)
	end)
end

------------------------------------------------------------------------------------------
-- Strike: the combo, the Slam and the Dash Strike
------------------------------------------------------------------------------------------
-- risen = true: only somebody this fighter's own uppercut sent up (Meteor).
-- ballFrom: an air ball (D-104). Beyond this distance it only hits close to its line; map walls stop it.
local function findTarget(f: Fighter, root: BasePart, dir: Vector3, reach: number, coneDegrees: number, vertical: number, now: number, risen: boolean?, ballFrom: number?): Fighter?
	local pos = root.Position
	local cosCone = math.cos(math.rad(coneDegrees))
	local mySpeed = flat(root.AssemblyLinearVelocity).Magnitude
	local best: Fighter? = nil
	local bestDistance = math.huge
	for _, t in pairs(fighters) do
		local tRoot = if t ~= f then rootOf(t) else nil
		local open = if risen then t.risenBy == f and now < t.risenUntil else C.hitDowned or not t.down
		if tRoot and open then
			local delta = tRoot.Position - pos
			local across = flat(delta)
			local distance = across.Magnitude
			-- reach is stretched by what either fighter moves in the lag allowance, and no more
			local speed = math.max(mySpeed, flat(tRoot.AssemblyLinearVelocity).Magnitude)
			local stretch = math.min(C.hit.lagStudsMax, speed * C.hit.lagSeconds)
			if distance <= reach + stretch and distance < bestDistance and math.abs(delta.Y) <= vertical then
				if (distance <= C.hit.closeRange or across.Unit:Dot(dir) >= cosCone) and canHit(f, t, now) then
					local clear = true
					if ballFrom then
						if distance > ballFrom and (across - dir * across:Dot(dir)).Magnitude > C.airBall.radius then
							clear = false
						elseif distance > C.hit.closeRange then
							aimAtMap()
							clear = workspace:Raycast(pos, delta, mapParams) == nil
						end
					end
					if clear then
						best, bestDistance = t, distance
					end
				end
			end
		end
	end
	return best
end

-- Full Bloom: does the last press come at the right moment? Counted from the start of the hit before
-- it, which the player sees on their own screen; network delay cancels out. The last press must be the very next press after the
-- one before: mashing never blooms, and a held button repeats too fast to reach the window.
local function blooms(f: Fighter, pressedAt: number): boolean
	local gap = f.testGap
	if gap then
		f.testGap = nil
	else
		if f.pressAt ~= pressedAt or f.pressBefore ~= f.thirdPressAt then
			return false
		end
		gap = pressedAt - f.thirdStartAt
	end
	return gap >= C.bloom.from and gap <= C.bloom.to
end

-- `pressedAt`: when the press arrived (a buffered press is older than `now`). `up`: Jump was held.
local function startAttack(f: Fighter, aim: Vector3?, now: number, pressedAt: number, up: boolean)
	local root = rootOf(f) :: BasePart
	local cls = C.classes[f.class]
	local look = unitFlat(root.CFrame.LookVector, Vector3.zAxis)
	local dir = look
	-- aim help: the device's direction counts only close to where the server sees it face
	if aim and aim:Dot(look) >= math.cos(math.rad(C.hit.aimHelpDegrees)) then
		dir = aim
	end
	if now - f.comboAt > C.comboResetSeconds then
		f.comboStep = 0
	end
	local step = f.comboStep + 1
	local player = f.player
	local attack: Attack
	local safe = player ~= nil and not f.duel and Zones.IsSafe(root.Position) -- the hub: only for show, hits nobody
	local inAir = airborne(f, 1.5)
	if inAir and findTarget(f, root, dir, cls.reach, C.hit.coneDegrees, C.hit.slamVerticalReach, now, true) then
		attack = { kind = "meteor", step = 1, damage = C.meteor.damage, dir = dir, windup = C.meteor.windup }
	elseif step >= LAST and up then
		-- before the air check: whoever holds Jump is often off the ground already
		attack = { kind = "uppercut", step = LAST, damage = C.uppercut.damage, dir = dir, windup = cls.swing }
	elseif inAir and step >= LAST then
		attack = { kind = "downslam", step = LAST, damage = C.downslam.damage, dir = dir, windup = C.downslam.windup }
	elseif inAir then
		attack = { kind = "slam", step = step, damage = C.slam.damage, dir = dir, windup = C.slam.windup }
	elseif step >= LAST then
		attack = { kind = "finisher", step = LAST, damage = C.fourthDamage, dir = dir, windup = cls.swing }
	else
		attack = { kind = "strike", step = step, damage = cls.hits[step], dir = dir, windup = if step == 1 then C.firstHitWindup else cls.swing }
		if step == LAST - 1 then
			f.thirdPressAt, f.thirdStartAt = pressedAt, now
		end
	end
	if attack.step == LAST and player and blooms(f, pressedAt) then
		attack.bloom = true
		attack.damage += C.bloom.damage
		attack.windup = math.min(attack.windup, C.bloom.windup)
	end
	if player and findTarget(f, root, dir, cls.reach + C.lunge.studs, C.hit.coneDegrees, C.hit.slamVerticalReach, now, attack.kind == "meteor") then
		-- the lunge: their device carries them to the target. Only with somebody in front, so that
		-- punching the air is not a way to run faster.
		Movement.Allow(player, C.lunge.studs + 1)
	end
	if now < f.flareUntil and not safe then
		-- Flare: this hit cannot be blocked, so everybody sees it coming a little longer
		attack.flare = true
		attack.windup += 0.2
		f.flareUntil = 0
		sendFx({ kind = "petMove", attacker = f.inst, position = root.Position, move = f.flareMove })
	end
	local marked: any = f
	if attack.step == LAST and type(marked.markUntil) == "number" and now < marked.markUntil and not safe then
		attack.damage += C.markBonus -- a pet's mark
		marked.markUntil = nil
		PetMoves.Look(Combat, f, f.markMove or "", "end", root.Position, 0) -- the sign over the head goes out
	end
	f.pending = attack
	f.busyUntil = now + attack.windup
	f.comboAt = now + attack.windup
	f.dirty = true
	sendFx({ kind = "windup", attacker = f.inst, position = root.Position, move = if attack.kind == "strike" then "strike" .. attack.step else attack.kind, direction = dir, duration = attack.windup, bloom = attack.bloom })
	after(attack.windup, function()
		if f.pending == attack then
			resolveAttack(f, attack)
		end
	end)
end

-- The server sees a fast body up to 0.2 seconds late, so with nobody in reach it looks again until the
-- body has caught up (`looks` more times). Hits the way the body faces by then.
local LOOK_AGAIN = 0.05
local function landDash(f: Fighter, attack: Attack, looks: number)
	local root = rootOf(f)
	if f.pending ~= attack then
		return
	elseif root then
		attack.dir = unitFlat(root.CFrame.LookVector, attack.dir)
		local now = os.clock()
		if looks > 0 and ready(f, now) and not findTarget(f, root, attack.dir, C.classes[f.class].reach, C.hit.coneDegrees, C.hit.verticalReach, now) then
			f.busyUntil = now + LOOK_AGAIN
			after(LOOK_AGAIN, function()
				landDash(f, attack, looks - 1)
			end)
			return
		end
	end
	resolveAttack(f, attack)
end

-- D-127: a dash forward ends in a punch. The dash was approved by Movement (cooldown, distance), so the
-- punch cannot come more often than the dash. Whoever is busy, blocking or carrying only dashes.
local function dashPunch(f: Fighter, now: number)
	local root = rootOf(f)
	if not root or not ready(f, now) or f.pending or f.blocking or carrying(f) or now < f.busyUntil then
		return
	end
	local attack: Attack = {
		kind = "dash",
		step = 1,
		damage = C.dashStrike.damage,
		dir = unitFlat(root.CFrame.LookVector, Vector3.zAxis),
		windup = C.dashStrike.windup,
	}
	f.comboStep = 0
	f.queuedAt = 0
	f.queuedAim = nil
	f.pending = attack
	f.busyUntil = now + attack.windup
	f.strikeAt = f.busyUntil
	f.dirty = true
	sendFx({ kind = "windup", attacker = f.inst, position = root.Position, move = "dash", direction = attack.dir, duration = attack.windup })
	after(attack.windup, function()
		landDash(f, attack, 4)
	end)
end

local function onMove(player: Player, kind: string, way: string)
	local f = fighters[player]
	if not f then
		return
	end
	local now = os.clock()
	if kind == "Dodge" and way == "F" then
		dashPunch(f, now)
	elseif kind == "DashJump" and f.pending and f.pending.kind == "dash" then
		f.pending = nil -- jumping out of the dash lets the punch go
		f.busyUntil = now
		f.strikeAt = now
		f.dirty = true
	end
end

-- After a combo hit the body swings through (D-107): the next Strike starts when that is over.
-- Blocking, dodging and pet moves need not wait for it.
local function followThrough(f: Fighter, cls: any, now: number)
	local wait = math.max(0, cls.interval - cls.swing)
	f.strikeAt = now + wait
	after(wait + 0.001, function()
		settle(f, os.clock()) -- a press that came a moment early
	end)
end

resolveAttack = function(f: Fighter, attack: Attack)
	local now = os.clock()
	f.pending = nil
	local root = rootOf(f)
	if not root or not ready(f, now) or carrying(f) then
		f.comboStep = 0
		return
	end
	local cls = C.classes[f.class]
	local kind = attack.kind
	local slam = kind == "slam"
	local meteor = kind == "meteor"
	local fromAbove = slam or meteor or kind == "downslam"
	local ball = kind == "finisher"
	local punchReach = attack.reach or cls.reach
	local target = findTarget(f, root, attack.dir, if ball then punchReach + C.airBall.reach else punchReach, C.hit.coneDegrees, if fromAbove then C.hit.slamVerticalReach else C.hit.verticalReach, now, meteor, if ball then punchReach else nil)
	local targetRoot = if ball and target and not attack.flown then rootOf(target) else nil
	if targetRoot then
		local late = (flat(targetRoot.Position - root.Position).Magnitude - punchReach) / C.airBall.speed
		if late > 0.01 then
			-- beyond punch reach: the ball needs a moment to get there, and they may still dodge it
			attack.flown = true
			f.pending = attack
			f.busyUntil = now + late
			after(late, function()
				if f.pending == attack then
					resolveAttack(f, attack)
				end
			end)
			return
		end
	end
	local missRecovery = if slam then C.slam.missRecovery elseif kind == "downslam" then C.downslam.missRecovery elseif attack.kind == "dash" then C.dashStrike.missRecovery else C.missRecovery
	if not target then
		-- hit nothing. The hits before the last carry the combo on (D-104); anything else leaves a short opening
		local goesOn = kind == "strike"
		f.comboStep = if goesOn then attack.step else 0
		f.comboAt = now
		f.busyUntil = now + (if goesOn then C.whiffRecovery else missRecovery)
		if goesOn then
			followThrough(f, cls, now)
		end
		f.dirty = true
		sendFx({ kind = "miss", attacker = f.inst, position = root.Position, move = if goesOn then "strike" .. attack.step else kind })
		after(f.busyUntil - now + 0.001, function()
			settle(f, os.clock()) -- a press that came a moment early
		end)
		return
	end
	local bonus = 1 + rarityBonus(f)
	local fourth = attack.step >= LAST
	local spec: HitSpec = {
		damage = attack.damage * bonus * f.power,
		move = if attack.kind == "strike" then "strike" .. attack.step else attack.kind,
		from = root.Position,
		fourth = fourth,
		bloom = attack.bloom,
	}
	if attack.kind == "strike" or attack.kind == "dash" then
		spec.stun = C.hitStunSeconds
		if attack.kind == "strike" then -- held until the next hit of the combo can land
			spec.stun = math.max(C.hitStunSeconds, if attack.step == LAST - 1 then C.bloom.hold else cls.interval + C.comboHold)
		end
		spec.push = if attack.step == 3 and cls.thirdHitPull then -C.hit.pullSpeed else C.hit.pushSpeed
	elseif attack.kind == "finisher" then
		spec.launch = { kind = "back", studs = C.fourthKnockback, up = C.fourthUp }
		spec.big = true
		if attack.bloom then
			spec.knockdown = true
		else -- the air ball: stunned on their feet (D-104). Helpless time counts toward the same limit
			spec.launchBeaten = true
			spec.stun = C.airBall.stunSeconds
			spec.knockback = C.airBall.pushStuds
		end
	elseif kind == "uppercut" then
		spec.knockdown = true
		spec.downSeconds = C.uppercut.downSeconds
		spec.launch = { kind = "up", rise = C.uppercut.rise }
		spec.big = true
	elseif kind == "downslam" or meteor then -- into the ground; like a Slam it breaks a block
		spec.slam = true
		spec.unblockable = true
		spec.knockdown = true
		spec.launch = { kind = "down" }
		spec.meteor = meteor
		spec.big = true
	else -- slam: down where they stand, and it breaks a block
		spec.slam = true
		spec.unblockable = true
		spec.knockdown = true
		spec.big = true
	end
	if attack.flare then
		spec.unblockable = true
	end
	if fourth and not f.dummy then
		local extras = {}
		if f.pet then
			table.insert(extras, { damage = C.petHitDamage * bonus, move = "petHit" })
		end
		spec.extras = extras
	end
	local result = Combat.DealHit(f, target, spec)
	if result == "perfect" then
		return -- staggered by a Perfect Guard (DealHit did it)
	end
	if result == "hit" and (fourth or meteor) then
		f.lastEnding = kind .. (if attack.bloom then "+bloom" else "")
		if attack.bloom then
			addBond(f, C.bloom.bond)
		end
	end
	if result == "dodged" then
		f.comboStep = 0
		f.busyUntil = now + missRecovery
	elseif attack.kind == "strike" then
		f.comboStep = attack.step
		f.comboAt = now
		f.busyUntil = now
		followThrough(f, cls, now)
	else
		f.comboStep = 0
		f.busyUntil = now + (if kind == "finisher"
			then C.finisherRecovery
			elseif kind == "uppercut" then C.uppercut.recovery
			elseif kind == "downslam" then C.downslam.recovery
			elseif meteor then C.meteor.recovery
			elseif slam then C.slam.recovery
			else C.dashStrike.recovery)
		if fourth then
			f.fourthShownUntil = f.busyUntil
			after(f.busyUntil - now + 0.01, function()
				f.dirty = true -- the combo is over: CombatState goes back to 0
			end)
		end
	end
	f.dirty = true
	settle(f, now)
end

local function tryStrike(f: Fighter, aim: Vector3?, now: number, up: boolean): boolean
	f.pressBefore, f.pressAt = f.pressAt, now -- every press counts, also one that does nothing
	if not ready(f, now) or f.blocking or carrying(f) then
		return false
	end
	-- (in the hub too: there canHit lets it hit nobody, so it is only for show)
	local free = math.max(f.busyUntil, f.strikeAt)
	if f.pending or now < free then
		-- pressed a moment early (or the button is held): remember it for when the hit before is done
		if f.pending or free - now <= C.rate.bufferSeconds then
			f.queuedAt = now
			f.queuedAim = aim
			f.queuedUp = up
			if not f.pending then
				after(free - now + 0.001, function()
					settle(f, os.clock())
				end)
			end
		end
		return false
	end
	startAttack(f, aim, now, now, up)
	return true
end

------------------------------------------------------------------------------------------
-- Block, Breakout, the pet's three attacks and its ultimate
------------------------------------------------------------------------------------------
local function startBlock(f: Fighter, now: number, fresh: boolean): boolean
	if f.blocking then
		return true
	end
	if not ready(f, now) or f.pending or now < f.busyUntil or carrying(f) then
		return false
	end
	f.blocking = true
	-- Perfect Guard: only for a press made while free, and not right after the last block
	f.perfectUntil = if fresh and now - f.blockEndedAt >= B.perfectRearm then now + B.perfectWindow else 0
	f.dirty = true
	return true
end

local function tryBreakout(f: Fighter, now: number): boolean
	if not f.down or f.lostUntil > 0 or now < f.breakoutReadyAt then
		return false
	end
	getUp(f, true)
	return true
end

local function facing(f: Fighter, aim: Vector3?): Vector3
	local root = rootOf(f) :: BasePart
	local look = unitFlat(root.CFrame.LookVector, Vector3.zAxis)
	if aim and aim:Dot(look) >= math.cos(math.rad(C.hit.aimHelpDegrees)) then
		return aim
	end
	return look
end

-- Attack 1, 2 or 3 of the pet that fights here, or nil.
local function attackOf(f: Fighter, slot: number): any
	local pet = f.pet and C.pets[f.pet]
	return if pet then C.petMoves[pet.attacks[slot]] else nil
end

-- Seconds until this attack is ready again. The Pet Bond trait makes it shorter, never in a raid duel or
-- the Arena.
local function attackCooldown(f: Fighter, a: any): number
	local cls = C.classes[f.class]
	local seconds = a.cooldown * (cls and cls.petCooldownRatio or 1)
	if f.player and not f.duel then
		seconds *= 1 - Traits.Value(f.player, "PetBond")
	end
	return seconds
end

-- Studio tests (Stage 22): this player's healing delay and the share of the pet's cooldowns right now.
function Combat.TraitTimes(player: Player): { regen: number, petMove: number }?
	local f = fighters[player]
	return if f then { regen = regenDelay(f), petMove = attackCooldown(f, { cooldown = 1 }) } else nil
end

-- One of the pet's three attacks. The pet does it, not its player: a punch, a combo or a block goes on.
-- Also while carrying a stolen crop, as the old pet moves (the ultimate not).
local function tryAttack(f: Fighter, slot: number, aim: Vector3?, now: number, waited: boolean?): boolean
	local a = attackOf(f, slot)
	if not a or not ready(f, now) or now < f.attackReadyAt[slot] or now < f.moonbondUntil then
		return false
	end
	local root = rootOf(f) :: BasePart
	if Zones.IsSafe(root.Position) then
		return false
	end
	if now < f.petBusyUntil then
		-- pressed a moment early: it comes as soon as the pet is free
		local wait = f.petBusyUntil - now
		if f.player and not waited and wait <= C.rate.bufferSeconds then
			f.petWaitId += 1
			local id = f.petWaitId
			after(wait + 0.01, function()
				if fighters[f.inst] == f and f.petWaitId == id then
					tryAttack(f, slot, aim, os.clock(), true)
				end
			end)
		end
		return false
	end
	f.attackReadyAt[slot] = now + attackCooldown(f, a)
	f.petBusyUntil = now + a.busy
	f.dirty = true
	PetMoves.Run(Combat, f, a, facing(f, aim))
	return true
end

-- The cutscene of an Epic, Legendary or Mythic ultimate (D-149): the owner and everybody who fights with them
-- stand still. Returns how long. None while somebody else's ultimate is running: nobody escapes one that way.
local function scene(f: Fighter, ult: any, rarity: string, aim: Vector3, now: number): number
	local seconds = C.scenes[rarity]
	local root = rootOf(f)
	if not seconds or not root then
		return 0
	end
	local cast: { Fighter } = { f }
	local nearest, best = nil, C.sceneReach
	for _, t in pairs(fighters) do
		local tRoot = if t ~= f and t.lostUntil <= 0 then rootOf(t) else nil
		local far = if tRoot then (tRoot.Position - root.Position).Magnitude else math.huge
		if tRoot and far <= C.sceneReach and ((f.duel ~= nil and t.duel == f.duel) or canHit(f, t, now)) then
			if now < t.moonbondUntil or now < t.frozenUntil then
				return 0
			end
			local fights = f.duel ~= nil or now - (t.struck[f] or -math.huge) < 8 or now - (f.struck[t] or -math.huge) < 8
			if fights then
				table.insert(cast, t)
			elseif far < best then
				nearest, best = t, far
			end
		end
	end
	if #cast == 1 and nearest then
		table.insert(cast, nearest)
	end
	local who = {}
	for _, t in cast do
		local tRoot = rootOf(t) :: BasePart
		t.frozenUntil = now + seconds
		if t ~= f then
			interrupt(t)
		end
		t.busyUntil = math.max(t.busyUntil, now + seconds)
		table.insert(who, t.inst)
		if not tRoot.Anchored then
			tRoot.Anchored = true
			local duel = t.duel
			after(seconds, function()
				-- (a match that ended meanwhile takes care of its own bodies)
				if tRoot.Parent and (t.player or t.duel == duel) then
					tRoot.Anchored = false
				end
			end)
		end
	end
	Combat.Fx({ kind = "scene", attacker = f.inst, position = root.Position, move = "ult:" .. ult.id, direction = aim, duration = seconds, cast = who, variant = f.petVariant })
	return seconds
end

-- Key 4: the ultimate, when the Bond bar is full.
local function tryUltimate(f: Fighter, aim: Vector3?, now: number, waited: boolean?): boolean
	local pet = f.pet and C.pets[f.pet]
	if not pet or f.bond < 0.999 or now < f.moonbondUntil or not ready(f, now) or carrying(f) then -- (ten times 0.1 is a hair under 1)
		return false
	end
	local root = rootOf(f) :: BasePart
	if Zones.IsSafe(root.Position) then
		return false
	end
	if f.pending or now < f.busyUntil then
		-- in the middle of a punch: right after it
		local wait = f.busyUntil - now
		if not waited and wait <= C.finisherRecovery then
			f.petWaitId += 1
			local id = f.petWaitId
			after(math.max(wait, 0) + 0.02, function()
				if fighters[f.inst] == f and f.petWaitId == id then
					tryUltimate(f, aim, os.clock(), true)
				end
			end)
		end
		return false
	end
	local ult = C.ultimates[pet.ultimate]
	local show = ult.windup + ult.show
	if f.petUse then
		f.petUse.stopped = true -- the pet leaves what it was doing
	end
	f.bond = 0
	dropBlock(f, now)
	interrupt(f)
	local way = facing(f, aim)
	local wait = scene(f, ult, pet.rarity, way, now)
	now += wait
	f.busyUntil = now + ult.windup + (if ult.kind == "Flurry" then ult.show else 0)
	f.moonbondUntil = now + show
	f.petBusyUntil = now + show
	for slot = 1, 3 do
		f.attackReadyAt[slot] = math.max(f.attackReadyAt[slot], now + show + C.moonbond.petRestSeconds)
	end
	f.dirty = true
	if wait > 0 then
		local duel, body = f.duel, rootOf(f)
		after(wait + 0.03, function()
			if fighters[f.inst] == f and f.lostUntil <= 0 and f.duel == duel and rootOf(f) == body then
				PetMoves.Ultimate(Combat, f, ult, way)
			end
		end)
	else
		PetMoves.Ultimate(Combat, f, ult, way)
	end
	return true
end

-- For Guardians and bots, which decide for themselves: an attack that is ready and makes sense at this
-- distance, or nil. Tricks for their own body only when somebody is about to hit them.
local OWN: { [string]: boolean } = { guard = true, barrier = true, interrupt = true, fade = true, retreat = true }
local NEVER: { [string]: boolean } = { leap = true, buff = true, mark = true } -- for a player's own punches
function Combat.PetChoice(f: Fighter, distance: number): any
	local now = os.clock()
	if now < f.petBusyUntil then
		return nil
	end
	local list = {}
	for slot = 1, 3 do
		local a = attackOf(f, slot)
		if a and now >= f.attackReadyAt[slot] and not NEVER[a.kind] then
			local fits = if OWN[a.kind] then distance <= 12 and Combat.Threatened(f) else distance <= a.reach - 1 and (a.kind ~= "slip" or distance > 6)
			if fits then
				table.insert(list, a)
			end
		end
	end
	return if #list > 0 then list[math.random(#list)] else nil
end
function Combat.PetAttack(f: Fighter, slot: number, dir: Vector3): boolean
	return tryAttack(f, slot, dir, os.clock())
end

-- Runs what was waiting for the fighter to be free: a buffered Strike, a held Block.
settle = function(f: Fighter, now: number)
	if f.queuedAt > 0 then
		if now - f.queuedAt > QUEUE_SECONDS then
			f.queuedAt = 0
			f.queuedAim = nil
		elseif not f.pending and now >= math.max(f.busyUntil, f.strikeAt) and ready(f, now) then
			local aim, pressedAt, up = f.queuedAim, f.queuedAt, f.queuedUp
			f.queuedAt = 0
			f.queuedAim = nil
			if not f.blocking and not carrying(f) then
				startAttack(f, aim, now, pressedAt, up)
			end
			return
		end
	end
	if f.wantBlock and not f.blocking then
		startBlock(f, now, false)
	end
end

refresh = function(f: Fighter)
	local now = os.clock()
	if fighters[f.inst] ~= f then
		return
	end
	settle(f, now)
	if f.player or f.bot then
		applySpeed(f, now, 0)
	end
	syncAttributes(f, now)
	f.dirty = true
end

------------------------------------------------------------------------------------------
-- Requests from a player's device
------------------------------------------------------------------------------------------
-- A direction from a client: a real, finite Vector3 of about length 1, flattened. Anything
-- else: (false) for a bad request, or (true, nil) when there is simply no direction.
local function cleanAim(aim: any): (boolean, Vector3?)
	if aim == nil then
		return true, nil
	end
	if typeof(aim) ~= "Vector3" then
		return false, nil
	end
	local x, y, z = aim.X, aim.Y, aim.Z
	if x ~= x or y ~= y or z ~= z then
		return false, nil
	end
	local length = aim.Magnitude
	if length ~= length or length < 0.5 or length > 1.5 then
		return false, nil
	end
	local across = Vector3.new(x, 0, z)
	if across.Magnitude < 0.1 then
		return true, nil
	end
	return true, across.Unit
end

-- One button press. Returns whether it did something. Never trusts the arguments.
function Combat.Act(player: Player, action: any, aim: any): boolean
	local f = fighters[player]
	if not f or type(action) ~= "string" or not ACTIONS[action] then
		return false
	end
	local okAim, direction = cleanAim(aim)
	if not okAim then
		return false
	end
	local now = os.clock()
	f.tokens = math.min(C.rate.burst, f.tokens + (now - f.tokenAt) * C.rate.perSecond)
	f.tokenAt = now
	if f.tokens < 1 then
		return false -- too many requests: dropped without an answer
	end
	f.tokens -= 1
	local did = false
	if action == "strike" or action == "strikeUp" then
		did = tryStrike(f, direction, now, action == "strikeUp")
	elseif action == "blockStart" then
		f.wantBlock = true
		did = startBlock(f, now, true)
		if did then
			applySpeed(f, now, 0)
			syncAttributes(f, now)
		end
	elseif action == "blockEnd" then
		f.wantBlock = false
		did = f.blocking
		dropBlock(f, now)
		applySpeed(f, now, 0)
		syncAttributes(f, now)
		f.dirty = true
	elseif action == "attack1" or action == "attack2" or action == "attack3" then
		did = tryAttack(f, if action == "attack1" then 1 elseif action == "attack2" then 2 else 3, direction, now)
	elseif action == "ultimate" then
		did = tryUltimate(f, direction, now)
	elseif action == "breakout" then
		did = tryBreakout(f, now)
	end
	return did
end

-- The pet that fights beside `f` (nil: none). The class comes with the pet (COMBAT_DESIGN 5.1).
-- D-111: `variant` and `huge` of the saved pet (a yard or test pick is Normal).
local function setPet(f: Fighter, species: string?, petId: string?, level: number, variant: string?, huge: boolean?)
	local pet = species and C.pets[species]
	f.pet = if pet then pet.id else nil
	f.petId = if pet then petId else nil
	f.petLevel = level
	f.petVariant = if pet and Config.GetVariant(variant) then variant :: string else "Normal"
	f.petHuge = pet ~= nil and huge == true
	f.petBoost = Config.PetBoost(f.petVariant, f.petHuge, "fight")
	f.color = pet and pet.color or nil
	f.class = if pet then pet.class else "Balanced"
	f.comboStep = 0
	f.bond = 0
	f.moonbondUntil = 0
	f.guard = nil
	f.flareUntil = 0
	if f.petUse then
		f.petUse.stopped = true
	end
	BattlePet.Set(f, pet, rootOf(f), nil, nil, f.petVariant, f.petHuge)
end

-- The pet that goes with the player (Pets.With: a borrowed one, else their own). It only changes outside a
-- fight; a loan may begin and end at any time. A pick at the yard's stand counts while they stay in the yard.
local function syncPet(f: Fighter, player: Player, now: number)
	local root = rootOf(f)
	if f.picked == "test" or not root or f.duel then
		return
	end
	if f.picked == "yard" then
		if Zones.InYard(root.Position) then
			return
		end
		f.picked = nil
		setPet(f, nil, nil, 1)
		f.petId = "" -- not a real id: the player's own pet is set just below
	end
	if not Bridge.Get(player) then
		return
	end
	local id, pet = Pets.With(player)
	if id == f.petId and (not pet or pet.species == f.pet) then
		if pet then
			f.petLevel = pet.level
		end
		return
	end
	local loan = id == Pets.LENT or f.petId == Pets.LENT
	if f.lostUntil > 0 or f.down or f.pending or now < f.moonbondUntil or (not loan and now - f.lastFightAt < C.hudSeconds) then
		return -- not in the middle of a fight
	end
	setPet(f, pet and pet.species or nil, id, pet and pet.level or 1, pet and pet.variant, pet and pet.huge)
	refresh(f)
end

-- Is the player in a fight? (Then they can't change their Battle Pet.)
function Combat.Busy(player: Player): boolean
	local f = fighters[player]
	return f ~= nil and (f.duel ~= nil or os.clock() - f.lastFightAt < C.hudSeconds or f.lostUntil > 0 or f.down or f.pending ~= nil)
end

-- The fighter stand in the test yard. Test picks are never saved and give no pet.
function Combat.Pick(player: Player, pick: string, pedestal: BasePart?)
	local f = fighters[player]
	if not f then
		return
	end
	local now = os.clock()
	if now - f.pickAt < C.rate.pickSeconds then
		return
	end
	f.pickAt = now
	if pedestal and not Net.IsNear(player, pedestal.Position, C.yard.standRange + 6) then
		Net.Tell(player, "Move closer to the fighter stand.")
		return
	end
	if now - f.lastFightAt < C.hudSeconds or f.lostUntil > 0 or f.down or f.pending ~= nil then
		Net.Tell(player, "You can't change this during a fight. Wait a few seconds.")
		return
	end
	if pick == "rest" then
		f.health = f.maxHealth
		Net.Tell(player, "Rested: full health.", "success")
	elseif string.sub(pick, 1, 6) == "class:" then
		local cls = C.classes[string.sub(pick, 7)]
		if not cls then
			return
		end
		f.picked = "yard"
		f.class = cls.id
		f.comboStep = 0
		Net.Tell(player, string.format("You fight as %s now: %d hits and a %s.", cls.id, #cls.hits, cls.fourthName), "success")
	elseif string.sub(pick, 1, 4) == "pet:" then
		local id = string.sub(pick, 5)
		if id == "next" then
			local at = f.pet and table.find(C.allPets, f.pet) or 0
			id = C.allPets[at % #C.allPets + 1]
		end
		local pet = C.pets[id]
		if id ~= "" and not pet then
			return
		end
		setPet(f, id, nil, 1)
		f.picked = "yard"
		f.attackReadyAt = { 0, 0, 0 }
		if pet then
			Net.Tell(player, string.format("%s fights with you now.", pet.name), "success")
		else
			Net.Tell(player, "You fight without a pet now.", "success")
		end
	else
		return
	end
	refresh(f)
end

------------------------------------------------------------------------------------------
-- What the other combat modules may use (they get this table; no require loop)
------------------------------------------------------------------------------------------
Combat.After = after
Combat.Fx = sendFx
Combat.Root = rootOf
Combat.CanHit = canHit
Combat.Airborne = airborne
Combat.AddBond = addBond
Combat.Knock = knock
Combat.RarityBonus = rarityBonus
-- D-111: what the pet itself does (pet moves, ultimates) counts its rarity bonus and its
-- variant boost (capped for fights). The player's own punches count the rarity only.
Combat.PetPower = function(f: Fighter): number
	return (1 + rarityBonus(f)) * (1 + (f.petBoost or 0)) * f.petShare
end
Combat.PetBoost = function(f: Fighter): number
	return f.petBoost or 0
end
Combat.Ready = ready
Combat.Push = push
Combat.Slow = slow
Combat.Haste = haste

-- Twin Leap: the dodge can be used again at once, on the server and on the player's device.
function Combat.RefillDodge(f: Fighter)
	if f.player then
		Movement.RefillDodge(f.player)
	end
end

-- Puts a player on their own farm (the Defend button). They cannot be hit for a moment.
function Combat.SendHome(player: Player): boolean
	local f = fighters[player]
	local character = player.Character
	local to = homeOf(player)
	if not f or not character or not to then
		return false
	end
	character:PivotTo(to)
	f.immuneUntil = math.max(f.immuneUntil, os.clock() + 1)
	refresh(f)
	return true
end

-- Why a player may not teleport right now (Travel), or nil.
function Combat.TravelBlock(player: Player): string?
	local f = fighters[player]
	if not f then
		return nil
	end
	local now = os.clock()
	local left = HitTimer.Left(player, now)
	if left > 0 then
		return string.format("You are in a fight! Wait %d s.", math.ceil(left))
	elseif f.duel then
		return "You can't teleport during a duel."
	elseif f.down or f.lostUntil > 0 then
		return "You can't teleport while knocked down."
	elseif now < f.stunUntil then
		return "You can't teleport while stunned."
	elseif now - f.lastFightAt < Config.Travel.fightSeconds then
		return "You can't teleport during a fight. Wait a few seconds."
	end
	return nil
end

------------------------------------------------------------------------------------------
-- Stage 15: raid duels (Combat/Duels holds the rules around the fight)
------------------------------------------------------------------------------------------
-- Why this player cannot go into a duel with `other` right now, or nil.
function Combat.DuelBlock(player: Player, other: Player): string?
	local f = fighters[player]
	if not f or f.duel then
		return "You can't start a duel right now."
	end
	local now = os.clock()
	if f.down or f.lostUntil > 0 or now < f.stunUntil then
		return "Knocked down! Press Fight again in a moment."
	end
	for _, t in pairs(fighters) do
		if t.player and t.player ~= other and t ~= f then
			-- in a fight with somebody else: no escape through a duel
			if now - (t.struck[f] or -math.huge) < Config.Travel.fightSeconds or now - (f.struck[t] or -math.huge) < Config.Travel.fightSeconds then
				return "Somebody is in another fight. Try again in a moment."
			end
		end
	end
	return nil
end

-- Whatever was going on is over: standing, free, and no old scores with anybody.
local function freshen(f: Fighter, now: number)
	interrupt(f)
	dropBlock(f, now)
	f.wantBlock = false
	f.busyUntil = 0
	f.down = false
	f.downUntil = 0
	f.lostUntil = 0
	f.stunUntil = 0
	f.helplessSince, f.helplessUntil = -math.huge, -math.huge
	f.chainDamage, f.chainHits = 0, 0
	f.blockHits = 0
	f.risenBy = nil
	f.launchId += 1
	f.guard = nil
	f.flareUntil, f.slowUntil, f.hasteUntil = 0, 0, 0
	f.immuneUntil = 0
	f.bond = 0
	f.moonbondUntil = 0
	f.attackReadyAt, f.petBusyUntil, f.breakoutReadyAt = { 0, 0, 0 }, 0, 0
	if f.petUse then
		f.petUse.stopped = true
	end
	f.chaserUntil = 0
	f.target = nil
	table.clear(f.struck)
	for _, t in pairs(fighters) do
		t.struck[f] = nil
		if t.target == f then
			t.target = nil
		end
	end
	ragdoll(f, false)
end

-- Into the duel: full health, rested pet. Returns the health they had before.
function Combat.EnterDuel(player: Player, duel: any): number
	local f = fighters[player]
	if not f then
		return C.maxHealth
	end
	local now = os.clock()
	local before = f.health
	freshen(f, now)
	if f.picked == "yard" then
		f.picked = nil -- a pick from the test yard's stand does not count here
		f.petId = ""
	end
	f.lastFightAt = -math.huge
	HitTimer.Clear(player) -- the duel takes over
	syncPet(f, player, now)
	f.duel = duel
	f.health = f.maxHealth
	refresh(f)
	return before
end

-- Stage 17: the next round of the same match starts like the first: full health, rested pet.
function Combat.DuelRound(player: Player)
	local f = fighters[player]
	if f and f.duel then
		freshen(f, os.clock())
		f.health = f.maxHealth
		refresh(f)
	end
end

-- The pet that fights beside this player now, or nil (Arena).
function Combat.PetOf(player: Player): string?
	local f = fighters[player]
	return if f and f.pet and f.petId ~= "" then f.petId else nil
end

-- Out of it: home (or to `place`), with the lower of the health before and after (D-084: never a free heal).
function Combat.LeaveDuel(player: Player, before: number, sendHome: boolean, place: CFrame?)
	local f = fighters[player]
	if not f then
		return
	end
	local now = os.clock()
	local after = if f.lostUntil > 0 then 0 else f.health
	freshen(f, now)
	f.duel = nil
	f.health = math.clamp(math.min(before, math.max(after, C.loseHealth)), 1, f.maxHealth)
	f.regenAt = now + C.regen.delaySeconds
	f.lastFightAt = -math.huge
	if sendHome then
		local character, to = player.Character, place or homeOf(player)
		if character and to then
			character:PivotTo(to)
		end
		f.immuneUntil = now + C.loseSafeSeconds
		sendFx({ kind = "getup", target = f.inst, move = "defeat" })
	end
	refresh(f)
end

-- Overtime: health runs out for both. Not a hit: no stun and no Bond.
function Combat.Drain(player: Player, amount: number)
	local f = fighters[player]
	if f and f.lostUntil <= 0 and amount > 0 then
		f.health = math.max(0, f.health - amount)
		f.dirty = true
		if f.health <= 0 then
			lose(f, nil, os.clock())
		end
	end
end

function Combat.Refresh(player: Player)
	local f = fighters[player]
	if f then
		refresh(f)
	end
end

function Combat.Fighters(): { [any]: Fighter }
	return fighters
end

-- The nearest fighter `f` may hit, in front of it (pet moves).
function Combat.FindTarget(f: Fighter, dir: Vector3, reach: number, coneDegrees: number): Fighter?
	local root = rootOf(f)
	if not root then
		return nil
	end
	return findTarget(f, root, dir, reach, coneDegrees, C.hit.verticalReach, os.clock())
end

-- Is somebody close by winding up an attack on `f`? (a "well-timed" pet move)
function Combat.Threatened(f: Fighter): boolean
	local root = rootOf(f)
	if not root then
		return false
	end
	local now = os.clock()
	for _, t in pairs(fighters) do
		local tRoot = if t ~= f and t.pending then rootOf(t) else nil
		if tRoot and (tRoot.Position - root.Position).Magnitude <= C.classes[t.class].reach + 6 and canHit(t, f, now) then
			return true
		end
	end
	return false
end

-- A training dummy swings (Dummies decides when). Same path as a player's attack.
function Combat.DummyAttack(f: Fighter, kind: string, dir: Vector3, windup: number, damage: number, reach: number): boolean
	local now = os.clock()
	local root = rootOf(f)
	if not root or not ready(f, now) or f.pending or now < f.busyUntil then
		return false
	end
	local attack: Attack = { kind = if kind == "slam" then "slam" else "strike", step = 1, damage = damage, dir = dir, windup = windup, reach = reach }
	f.pending = attack
	f.busyUntil = now + windup
	sendFx({ kind = "windup", attacker = f.inst, position = root.Position, move = if kind == "slam" then "slam" else "strike1", direction = dir, duration = windup })
	after(windup, function()
		if f.pending == attack then
			resolveAttack(f, attack)
			f.comboStep = 0 -- a dummy has no combo
		end
	end)
	return true
end

-- A dummy that blocks holds its guard whenever it can (no Perfect Guard for dummies).
function Combat.DummyBlock(f: Fighter, on: boolean)
	f.wantBlock = on
	if not on then
		dropBlock(f, os.clock())
	end
end

------------------------------------------------------------------------------------------
-- Fighters come and go
------------------------------------------------------------------------------------------
local function newFighter(inst: Instance, player: Player?, dummy: any?, maxHealth: number): Fighter
	return {
		inst = inst,
		player = player,
		dummy = dummy,
		guardian = nil,
		bot = nil,
		power = 1,
		duel = nil,
		class = "Balanced",
		pet = nil,
		petId = nil,
		petLevel = 1,
		petBoost = 0,
		petVariant = "Normal",
		petHuge = false,
		picked = nil,
		color = nil,
		guard = nil,
		flareUntil = 0,
		slowUntil = 0,
		slowRatio = 1,
		hasteUntil = 0,
		hasteRatio = 1,
		health = maxHealth,
		maxHealth = maxHealth,
		baseSpeed = StarterPlayer.CharacterWalkSpeed,
		lastFightAt = -math.huge,
		regenAt = 0,
		healFrom = 0,
		comboStep = 0,
		fourthShownUntil = 0,
		comboAt = -math.huge,
		busyUntil = 0,
		strikeAt = 0,
		pending = nil,
		queuedAt = 0,
		queuedAim = nil,
		queuedUp = false,
		pressAt = -math.huge,
		pressBefore = -math.huge,
		thirdPressAt = -math.huge,
		thirdStartAt = -math.huge,
		testGap = nil,
		lastEnding = "",
		wallsOff = false,
		wantBlock = false,
		blocking = false,
		blockEndedAt = -math.huge,
		perfectUntil = 0,
		blockHits = 0,
		blockHitAt = -math.huge,
		stunUntil = 0,
		down = false,
		downUntil = 0,
		immuneUntil = 0,
		frozenUntil = 0,
		helplessSince = -math.huge,
		helplessUntil = -math.huge,
		longestHelpless = 0,
		chainDamage = 0,
		chainHits = 0,
		risenBy = nil,
		risenUntil = 0,
		launchId = 0,
		ragdolled = false,
		chainAt = -math.huge,
		lostUntil = 0,
		attackReadyAt = { 0, 0, 0 },
		petBusyUntil = 0,
		petUse = nil,
		petWaitId = 0,
		petShare = 1,
		markMove = nil,
		flareMove = nil,
		breakoutReadyAt = 0,
		bond = 0,
		moonbondUntil = 0,
		chaserUntil = 0,
		struck = {},
		target = nil,
		targetAt = -math.huge,
		tokens = C.rate.burst,
		tokenAt = os.clock(),
		pickAt = -math.huge,
		dirty = true,
		pushedAt = -math.huge,
		pushedHealth = -1,
		character = nil,
		conn = nil,
	}
end

-- Stage 14: a Guardian joins a fight on its farm, and leaves it.
function Combat.AddGuardian(model: Model, guard: any, def: Config.CombatPet, health: number): Fighter
	local f = newFighter(model, nil, nil, health)
	f.guardian = guard
	f.class = def.class
	f.pet = def.id
	f.color = def.color
	fighters[model] = f
	syncAttributes(f, os.clock())
	return f
end

-- D-127: an Arena bot, inside its fight (`duel`) from the start.
-- pet: Config.BotPets, the pet that fights beside it, or nil
function Combat.AddBot(model: Model, bot: any, duel: any, def: any, pet: any?): Fighter
	local f = newFighter(model, nil, nil, def.health)
	f.bot = bot
	f.duel = duel
	f.power = def.power
	f.baseSpeed = def.speed
	f.color = def.color
	fighters[model] = f
	if pet then
		f.pet = pet.pet
		f.petShare = pet.share * def.power
		BattlePet.Set(f, C.pets[pet.pet], bot.root)
	end
	refresh(f)
	return f
end

-- A bot's Strike and dash: the same path as a player's.
function Combat.BotStrike(f: Fighter, dir: Vector3): boolean
	return tryStrike(f, dir, os.clock(), false)
end
function Combat.BotDash(f: Fighter)
	dashPunch(f, os.clock())
end
function Combat.RefreshFighter(f: Fighter)
	refresh(f)
end

function Combat.Remove(f: Fighter)
	if fighters[f.inst] == f then
		fighters[f.inst] = nil
	end
	if f.bot then
		BattlePet.Set(f, nil, nil)
	end
	for _, other in pairs(fighters) do
		other.struck[f] = nil
		if other.target == f then
			other.target = nil
		end
		if other.risenBy == f then
			other.risenBy = nil
		end
	end
end

-- A new body (spawn or respawn): health stays, whatever was going on in the old body ends.
local function bindCharacter(f: Fighter, character: Model)
	local now = os.clock()
	f.character = character
	if f.player then
		HitTimer.Clear(f.player)
	end
	interrupt(f)
	dropBlock(f, now)
	f.wantBlock = false
	f.down = false
	f.downUntil = 0
	f.risenBy = nil
	f.launchId += 1
	f.ragdolled = false -- the new body stands
	f.stunUntil = 0
	f.busyUntil = 0
	f.guard = nil
	f.flareUntil = 0
	local pet = f.pet and C.pets[f.pet]
	task.spawn(function()
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if fighters[f.inst] ~= f or f.character ~= character then
			return
		end
		if pet and root and root:IsA("BasePart") then
			BattlePet.Set(f, pet, root, nil, nil, f.petVariant, f.petHuge)
		end
		refresh(f)
	end)
end

-- By UserId, while this server lives: leaving a fight and coming back is not a free heal.
local lastHealth: { [number]: { health: number, at: number } } = {}

function Combat.Watch(player: Player)
	if fighters[player] or player.Parent == nil then
		return -- already watched, or they left while their data was loading
	end
	local f = newFighter(player, player, nil, C.maxHealth)
	-- health from before a rejoin counts (D-030), healed for the time away
	local kept = lastHealth[player.UserId]
	lastHealth[player.UserId] = nil
	if kept then
		local away = math.max(0, os.clock() - kept.at - C.regen.delaySeconds)
		f.health = math.clamp(kept.health + f.maxHealth * C.regen.fractionPerSecond * away, 1, f.maxHealth)
	end
	fighters[player] = f
	f.conn = player.CharacterAdded:Connect(function(character)
		bindCharacter(f, character)
	end)
	if player.Character then
		bindCharacter(f, player.Character)
	end
	syncAttributes(f, os.clock())
	pushState(f, os.clock())
end

function Combat.Forget(player: Player)
	local f = fighters[player]
	if not f then
		return
	end
	fighters[player] = nil
	HitTimer.Clear(player)
	if f.health < f.maxHealth then
		lastHealth[player.UserId] = { health = if f.lostUntil > 0 then C.loseHealth else f.health, at = os.clock() }
	end
	if f.conn then
		f.conn:Disconnect()
	end
	BattlePet.Set(f, nil, nil)
	Combat.Remove(f)
	Guardians.Forget(Combat, player)
end

------------------------------------------------------------------------------------------
-- The loop
------------------------------------------------------------------------------------------
local lastSweep = 0

local function slowStep(now: number, dt: number)
	for _, f in pairs(fighters) do
		-- healing: 4% a second, starting 8 s after the last hit; a dummy is simply whole again
		if f.health >= f.maxHealth or f.lostUntil > 0 or f.duel then -- (nobody heals in a duel)
			f.healFrom = now -- whole, or out of the fight: nothing to catch up on later
		end
		if f.lostUntil <= 0 and not f.duel and f.health < f.maxHealth and now >= f.regenAt then
			if f.dummy then
				f.health = f.maxHealth
				f.dirty = true
			else
				-- heal for the real time since healing last ran (or since it was allowed to
				-- start): a late tick loses nothing, so the rate stays 4% a second.
				-- The first, small step comes as soon as the 8 s are over, then one about every
				-- half second.
				local from = math.max(f.healFrom, f.regenAt)
				if f.healFrom < f.regenAt or now - from >= C.regen.stepSeconds then
					local elapsed = math.min(now - from, C.regen.stepSeconds * 4)
					if elapsed > 0 then
						f.health = math.min(f.maxHealth, f.health + f.maxHealth * C.regen.fractionPerSecond * elapsed)
						f.dirty = true
					end
					f.healFrom = now
				end
			end
		end
		if f.moonbondUntil > 0 and now >= f.moonbondUntil then
			f.moonbondUntil = 0
			f.dirty = true
		end
		if f.bond > 0 and now - f.lastFightAt > C.moonbond.emptyAfterSeconds then
			f.bond = 0
			f.dirty = true
		end
		if f.blocking and carrying(f) then
			dropBlock(f, now) -- picked a crop up while blocking: carriers cannot block
			f.dirty = true
		end
		settle(f, now)
		syncAttributes(f, now)
		local player = f.player
		if f.bot then
			applySpeed(f, now, 0)
			local root = f.pet and rootOf(f)
			if root then
				local foe = fighters[f.duel.player]
				local foeRoot = foe and rootOf(foe)
				BattlePet.Step(f, root, foeRoot and foeRoot.Position or nil, now)
			end
		end
		if player then
			syncPet(f, player, now)
			applySpeed(f, now, dt)
			local root = rootOf(f)
			HitTimer.Step(player, root, now, carrying(f) or Steal.IsRobbed(player))
			if f.pet and root then
				local target: Fighter? = f.target
				local targetRoot = if target and now - f.targetAt < C.pace.holdSeconds then rootOf(target) else nil
				BattlePet.Step(f, root, targetRoot and targetRoot.Position or nil, now)
			end
			if (f.dirty or f.health ~= f.pushedHealth) and now - f.pushedAt >= C.statePushSeconds then
				pushState(f, now)
			end
		end
	end
	Dummies.Think(Combat, now)
	Guardians.Step(Combat, now)
	Duels.Step(Combat, now, dt)
	Arena.Step(Combat, now, dt)
	Bots.Step(Combat, now)
	-- forget old "who hit whom" notes, so the lists stay short
	if now - lastSweep >= 15 then
		lastSweep = now
		for _, f in pairs(fighters) do
			for other, at in pairs(f.struck) do
				if now - at > 30 or fighters[other.inst] ~= other then
					f.struck[other] = nil
				end
			end
		end
		for userId, kept in pairs(lastHealth) do
			if now - kept.at > 120 then -- healed long ago
				lastHealth[userId] = nil
			end
		end
	end
end

local function setUpYard()
	local map = workspace:WaitForChild("NightgardenMap", 10) -- nil after 10 s: the numbers in Config are used
	Zones.Init(map)
	local okArena, errArena = pcall(Arena.Init, map)
	if not okArena then
		Log.Warn("Combat", "the Arena could not be set up: %s", tostring(errArena))
	end
	local info = TestYard.Build(map) -- yields while it looks for clear ground
	yard = info
	for _, pedestal in ipairs(info.pedestals) do
		pedestal.prompt.Triggered:Connect(function(player: Player)
			Combat.Pick(player, pedestal.pick, pedestal.part)
		end)
	end
	local list = C.dummies.list
	for i, spot in ipairs(info.dummySpots) do
		local def = list[i]
		if def then
			local d = Dummies.Create(info.model, def, spot)
			local f = newFighter(d.model, nil, d, C.dummies.health)
			d.fighter = f
			fighters[d.model] = f
			syncAttributes(f, os.clock())
		end
	end
end

function Combat.Start()
	if started then
		return
	end
	started = true
	local found = script.Parent:FindFirstChild("Ragdoll")
	if found and found:IsA("ModuleScript") then
		task.spawn(function()
			local ok, loaded = pcall(function()
				return (require :: any)(found)
			end)
			if ok and type(loaded) == "table" and loaded.Start and loaded.Stop then
				ragdollModule = loaded
			else
				Log.Warn("Combat", "Ragdoll did not load: fallen players stay stiff")
			end
		end)
	end
	Movement.OnMove = onMove
	Bots.Init()
	Steal.OnTheft = function(stage: string, thief: Player, owner: Player, plotId: number)
		Guardians.OnTheft(stage, thief, owner, plotId)
		Duels.OnTheft(stage, thief, owner)
		local f = fighters[thief]
		if stage == "taken" and f and WorkerEffects.Perks(thief).raider3 then
			f.attackReadyAt = { 0, 0, 0 } -- Level 15 Raider choice 3
			f.dirty = true
		end
	end
	task.spawn(function()
		local ok, err = pcall(setUpYard)
		if not ok then
			Log.Warn("Combat", "the test yard could not be built: %s", tostring(err))
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		local now = os.clock()
		local i = 1
		while i <= #timers do
			local t = timers[i]
			if t.at <= now then
				timers[i] = timers[#timers]
				timers[#timers] = nil
				local ok, err = pcall(t.fn)
				if not ok and now - lastTimerWarning >= 10 then
					lastTimerWarning = now
					Log.Warn("Combat", "a timed step failed: %s", tostring(err))
				end
			else
				i += 1
			end
		end
		PetMoves.Step(Combat, now)
		Dummies.Step(now)
		acc += dt
		if acc >= STEP_SECONDS then
			local ok, err = pcall(slowStep, now, acc)
			acc = 0
			if not ok and now - lastTimerWarning >= 10 then
				lastTimerWarning = now
				Log.Warn("Combat", "the combat step failed: %s", tostring(err))
			end
		end
	end)
end

------------------------------------------------------------------------------------------
-- Studio tests (GameplayTestHook). Never reachable from a client.
------------------------------------------------------------------------------------------
function Combat.Debug(player: Player): { [string]: any }?
	local f = fighters[player]
	if not f then
		return nil
	end
	local now = os.clock()
	local s = stateOf(f, now)
	s.timerLeft, s.timerHold = HitTimer.Left(player, now), HitTimer.Hold(player)
	s.longestHelpless = f.longestHelpless
	s.chainDamage = f.chainDamage
	s.blockHits = f.blockHits
	s.helpless = f.down or now < f.stunUntil
	s.guard = f.guard ~= nil
	s.flare = now < f.flareUntil
	s.slowed = now < f.slowUntil
	s.petId = f.petId
	s.petLevel = f.petLevel
	s.petBoost = f.petBoost
	s.petVariant = f.petVariant
	s.chainHits = f.chainHits
	s.risen = f.risenBy ~= nil and now < f.risenUntil
	s.canMeteor = false -- somebody is up in the air for this player to hit
	for _, t in pairs(fighters) do
		if t.risenBy == f and now < t.risenUntil then
			s.canMeteor = true
		end
	end
	local sinceThird = now - f.thirdStartAt
	s.bloomReady = f.comboStep == LAST - 1 and f.pressAt == f.thirdPressAt and sinceThird >= C.bloom.from and sinceThird <= C.bloom.to
	s.sinceThirdPress = math.min(sinceThird, 999)
	s.lastEnding = f.lastEnding
	s.ragdolled = f.ragdolled
	s.busy = f.pending ~= nil or now < math.max(f.busyUntil, f.strikeAt)
	return s
end

function Combat.YardInfo(): { [string]: any }?
	local y = yard
	if not y then
		return nil
	end
	return { center = y.cf.Position, sizeX = y.sizeX, sizeZ = y.sizeZ, door = y.door.Position, note = y.note, zones = Zones.Source() }
end

function Combat.SetForTests(player: Player, key: string, value: any): boolean
	local f = fighters[player]
	if not f or not RunService:IsStudio() then
		return false
	end
	if key == "health" and type(value) == "number" then
		f.health = math.clamp(value, 1, f.maxHealth)
	elseif key == "bond" and type(value) == "number" then
		f.bond = math.clamp(value, 0, 1)
	elseif key == "class" and C.classes[value] then
		f.picked = "test"
		f.class = value
	elseif key == "pet" then
		local class = f.class
		setPet(f, if C.pets[value] then value else nil, nil, 1)
		f.class = class -- a test sets the class by itself
		f.picked = "test"
	elseif key == "petLevel" and type(value) == "number" then
		f.petLevel = value
	elseif key == "petVariant" and type(value) == "table" then -- { variant, huge }
		f.petVariant = if Config.GetVariant(value[1]) then value[1] else "Normal"
		f.petHuge = value[2] == true
		f.petBoost = Config.PetBoost(f.petVariant, f.petHuge, "fight")
	elseif key == "own" then -- back to the player's own saved pet
		f.picked = nil
		f.petId = ""
		f.lastFightAt = -math.huge
	elseif key == "cooldowns" then
		f.attackReadyAt, f.petBusyUntil, f.breakoutReadyAt, f.busyUntil, f.strikeAt = { 0, 0, 0 }, 0, 0, 0, 0
	elseif key == "dummies" then -- every dummy whole, awake and at its spot
		for _, t in pairs(fighters) do
			if t.dummy then
				for k, v in pairs(newFighter(t.inst, nil, t.dummy, t.maxHealth) :: any) do
					(t :: any)[k] = v
				end
				t.pending, t.guard = nil, nil
				t.launchId += 1
				Dummies.Home(t.dummy)
				syncAttributes(t, os.clock())
			end
		end
	elseif key == "bloomGap" and (value == nil or type(value) == "number") then
		f.testGap = value -- the next fourth press counts as arriving this long after the third
	elseif key == "comboStep" and type(value) == "number" then -- hits already done: LAST - 1 = the next is an ending
		f.comboStep = math.clamp(math.floor(value), 0, LAST - 1)
		f.comboAt = os.clock()
	elseif key == "wallHits" then -- false: this player's launches pass walls by (no wall damage)
		f.wallsOff = value == false
	elseif key == "foughtAgo" and type(value) == "number" then -- seconds since the last hit
		f.lastFightAt = os.clock() - value
	else
		return false
	end
	refresh(f)
	return true
end

return Combat
