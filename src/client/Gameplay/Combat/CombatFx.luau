--!strict
-- Combat effects on the player's device (COMBAT_DESIGN.md sections 4, 5.5 and 7; D-100).
-- Looks and sounds only: the server decides every hit and tells us with the CombatFx remote.
--   * your own wind-up shows at once (Fx.LocalWindup), before the server answers;
--   * your own hit shows at once too: when the wind-up ends FxPredict does the server's reach and
--     cone test here, and the impact plays. The server's answer then only adds the number and
--     the launch. Never guessed: damage, launches, K.O.;
--   * every hit has layers that grow from strike 1 to the endings to Full Bloom and the K.O.;
--   * every attack by someone else shows its wind-up, with a screen-edge warning when the
--     attacker is off-screen.
-- This file decides WHAT is shown and when. The pieces are made by:
--   FxShapes (star, ring, crack, moon, sparks, numbers)   FxDebris (splinters, petals, rocks)
--   FxBody (limb trails, glow, afterimages)               FxFrames (impact frames)
--   FxAirBall (the ball and the palm push of the last hit)
--   CombatCamera (push, sway, push-in)                   CharacterAnims (clips)
--   FightReacts (how a body answers a hit)               BodyPose.Slow (the slow moment of a hit)
-- Everything comes from fixed pools, and nothing runs per frame between fights.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Moves = require(script.Parent:WaitForChild("FightMoves"))
local AirBall = require(script.Parent:WaitForChild("FxAirBall")) :: any
local Assets = require(script.Parent:WaitForChild("FxAssets")) :: any
local Body = require(script.Parent:WaitForChild("FxBody")) :: any
local Cam = require(script.Parent:WaitForChild("CombatCamera")) :: any
local Debris = require(script.Parent:WaitForChild("FxDebris")) :: any
local Dummies = require(script.Parent:WaitForChild("FxDummies")) :: any
local Frames = require(script.Parent:WaitForChild("FxFrames")) :: any
local Predict = require(script.Parent:WaitForChild("FxPredict")) :: any
local Reacts = require(script.Parent:WaitForChild("FightReacts"))
local Vfx = require(script.Parent:WaitForChild("Vfx"))
local Cutscene = require(script.Parent:WaitForChild("Cutscene"))
local Shapes = require(script.Parent:WaitForChild("FxShapes")) :: any
local World = require(script.Parent:WaitForChild("FxWorld")) :: any
local PetActs = require(script.Parent:WaitForChild("PetMoveLooks")) :: any
local Ults = require(script.Parent:WaitForChild("UltLooks")) :: any
local BodyPose = require(script.Parent.Parent:WaitForChild("BodyPose")) :: any
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config")) :: any

local player = Players.LocalPlayer
local C: any = Config.Combat or {}

local Fx = {}

-- The fighting animations (D-098); loaded lazily and optional.
local animsModule: any = nil
local function anims(): any
	if animsModule == nil then
		local module = script.Parent.Parent:FindFirstChild("CharacterAnims")
		local ok, loaded = pcall(function()
			return if module then (require :: any)(module) else nil
		end)
		animsModule = if ok and loaded then loaded else false
	end
	return if animsModule then animsModule else nil
end

export type Target = { who: Instance, model: Model, root: BasePart }
export type Options = {
	onWarn: ((position: Vector3, seconds: number) -> ())?, -- an attack is coming from off-screen
	onFlash: ((color: Color3, strength: number) -> ())?, -- a short screen flash
	-- "gotHit" | "hitLanded" | "blocked" | "downed" | "involved" | "missed" (my strike hit nothing)
	-- | "broken" (my combo was stopped: I was hit, or met a Perfect Guard)
	onEvent: ((name: string) -> ())?,
	petColor: ((petId: string) -> Color3?)?, -- the Battle Pet's colour (Config.Combat.pets)
	petTier: ((petId: string) -> number?)?, -- its rarity, 1 (Common) to 6 (Mythic): richer looks only
	ultimateWindup: ((petId: string) -> number?)?, -- that pet's ultimate wind-up seconds
	moveName: ((id: string) -> string?)?, -- "AshStep" -> "Ash Step"
	targets: (() -> { Target })?, -- who could be hit by me right now (for the instant hits)
	class: (() -> string)?, -- my fighting class
	OnBloomWindow: ((on: boolean) -> ())?, -- the last press would be a Full Bloom now
}

-- Wind-up seconds (COMBAT_DESIGN 4 and 5.3), used when nobody says how long it takes.
Fx.Timing = { strike = 0.2, finisher = 0.25, slam = 0.45, dash = 0.2, ultimate = 0.7 }

local MAX_DISTANCE = 160 -- studs from the camera; further effects are not drawn
local WHITE = Color3.new(1, 1, 1)
local MOON = Color3.fromRGB(215, 230, 255) -- no fighting pet: plain moonlight
local STRAW = Color3.fromRGB(235, 205, 120) -- training dummies
local HURT = Color3.fromRGB(255, 110, 110)
local GOLD = Color3.fromRGB(255, 220, 110)
local GUARD = Color3.fromRGB(150, 200, 255)
local GLASS = Color3.fromRGB(190, 240, 255)
local BROKEN = Color3.fromRGB(255, 190, 90)
local UP = Vector3.yAxis

local BLOOM: any = C.bloom or { from = 0.42, to = 0.62 }
local LAST: number = C.comboLength or 6 -- the last hit of the combo; BEFORE: the one before it (the bloom cue)
local BEFORE = LAST - 1
local LIMB_OF_STEP = { "rightHand", "leftHand", "rightFoot", "leftFoot", "leftFoot" }
local ENDINGS: { [string]: boolean } = { finisher = true, uppercut = true, downslam = true }
local HEAVY: { [string]: boolean } = { finisher = true, uppercut = true, downslam = true, slam = true, meteor = true }
-- Seconds both bodies move slowly after a hit, and how slowly. Nothing stops dead.
type Stop = { seconds: number, speed: number }
local STOP: { [string]: Stop } = {
	strike = { seconds = 0.085, speed = 0.05 },
	ending = { seconds = 0.14, speed = 0.05 },
	bloom = { seconds = 0.17, speed = 0.1 },
	perfect = { seconds = 0.13, speed = 0.12 },
	wall = { seconds = 0.09, speed = 0.15 },
	block = { seconds = 0.04, speed = 0.3 },
	ko = { seconds = 0.28, speed = 0.15 },
}
local THROW_SECONDS = 0.035 -- the body that is hit is thrown first; only then it slows down too
local CLIPS_FROM = 0.08 -- shorter moments leave the clips alone
local AIR_STUN: number = C.airBall and C.airBall.stunSeconds or 0.8
local GUARD_STUN: number = C.block and C.block.perfectStagger or 0.6
local BREAK_STUN: number = C.block and C.block.brokenSeconds or 1

local options: Options = {}
local ready = false
local interrupts = 0 -- goes up when my own attack is stopped; older wind-ups then show no impact
local lastLocalWindup = -math.huge
local lastLocalImpact = -math.huge
local launched: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any -- forgotten is fine

-- Full Bloom cue (see startCue)
local cueToken = 0
local cueOpen = false
local cueLanded = false
local cueAt = 0 -- os.clock of the press before the last; 0: no cue running

----------------------------------------------------------------------------------------------
-- Small helpers
----------------------------------------------------------------------------------------------
local function petOf(who: any): string?
	local pet = World.Attribute(who, "BattlePet")
	return if type(pet) == "string" and pet ~= "" then pet else nil
end

-- The glow colour is the colour of the fighter's Battle Pet.
local function colorFor(who: any): Color3
	local pet = petOf(who)
	local lookup = options.petColor
	local known = if pet and lookup then lookup(pet) else nil
	if known then
		return known
	end
	return if typeof(who) == "Instance" and not who:IsA("Player") then STRAW else MOON
end

-- A better pet makes the same hit look richer (COMBAT_DESIGN 5.2). Never longer, never wider.
local function richness(who: any): number
	local pet = petOf(who)
	local lookup = options.petTier
	local tier = if pet and lookup then lookup(pet) else nil
	return if tier then 0.85 + 0.1 * math.clamp(tier, 1, 6) else 0.85
end

local function classOf(who: any): string
	local lookup = options.class
	if who == player and lookup then
		return lookup()
	end
	local class = World.Attribute(who, "CombatClass")
	return if type(class) == "string" then class else "Balanced"
end

local function isBad(v: Vector3): boolean
	return v.X ~= v.X or v.Y ~= v.Y or v.Z ~= v.Z
end

local function vector(v: any): Vector3?
	return if typeof(v) == "Vector3" and not isBad(v) and v.Magnitude < 1e5 then v else nil
end

local function number(v: any): number?
	return if type(v) == "number" and v == v and math.abs(v) < 1e6 then v else nil
end

local function event(name: string)
	local handler = options.onEvent
	if handler then
		handler(name)
	end
end

local function unitOr(v: Vector3, fallback: Vector3): Vector3
	return if v.Magnitude > 0.05 then v.Unit else fallback
end

-- What kind of move is it, and which step of the combo.
local function classify(move: any, kind: string, finisher: boolean): (string, number)
	local text = if type(move) == "string" then string.lower(move) else ""
	if C.petMoves and type(move) == "string" and C.petMoves[move] then
		return "pet", 0
	elseif kind == "ultimate" or string.sub(text, 1, 3) == "ult" then
		return "ultimate", 0
	elseif ENDINGS[text] then
		return text, LAST
	elseif text == "slam" or text == "meteor" or text == "dash" then
		return text, 1
	elseif text == "pethit" or text == "spirit" then
		return "extra", 0
	end
	local step = tonumber((string.match(text, "^strike(%d)")))
	if step then
		return "strike", math.clamp(step, 1, BEFORE)
	end
	return if finisher then "finisher" else "strike", if finisher then LAST else 1
end

-- Early looks are matched by this: the server may have chosen another ending than we did.
local function claimKey(move: string): string
	return if ENDINGS[move] then "ending" else move
end

local function moveLabel(move: any, fallback: string): string
	if type(move) == "string" and #move > 0 and #move <= 28 then
		local lookup = options.moveName
		local name = lookup and lookup(move)
		return if type(name) == "string" and #name > 0 and #name <= 28 then name else move
	end
	return fallback
end

local function ultimateSecondsFor(who: any): number?
	local lookup = options.ultimateWindup
	local pet = petOf(who)
	return if lookup and pet then lookup(pet) else nil
end

----------------------------------------------------------------------------------------------
-- Full Bloom: the fist teaches the timing
-- When the hit before the last lands a ring of light starts to close on your fist. It is closed, with a
-- flash and a sound, exactly `bloom.from` after that press: hit then.
----------------------------------------------------------------------------------------------
local function setCueOpen(on: boolean)
	if cueOpen ~= on then
		cueOpen = on
		local handler = options.OnBloomWindow
		if handler then
			handler(on)
		end
	end
end

local function endCue()
	cueToken += 1
	cueAt = 0
	cueLanded = false
	Body.StopRing()
	setCueOpen(false)
end

local function startCue()
	endCue()
	local token = cueToken
	cueAt = os.clock()
	task.delay(BLOOM.from, function()
		local character = player.Character
		if token ~= cueToken then
			return
		elseif not cueLanded or not character then
			endCue()
			return
		end
		local fist: BasePart? = World.LimbOf(character, "rightHand") or World.RootOf(character)
		if fist then
			local color = colorFor(player)
			Shapes.Star(fist.Position, color, 4.5, 0.16)
			Shapes.Glow(fist.Position, WHITE, 3)
			Body.Glow(character, "rightHand", color, BLOOM.to - BLOOM.from, 3)
			Assets.Sound("bloomReady", fist.Position)
		end
		setCueOpen(true)
		task.delay(BLOOM.to - BLOOM.from, function()
			if token == cueToken then
				endCue()
			end
		end)
	end)
end

-- The hit before the last landed (seen here first, or told by the server).
local function cueHit()
	if cueAt == 0 or cueLanded then
		return
	end
	cueLanded = true
	local left = cueAt + BLOOM.from - os.clock()
	local character = player.Character
	if character and left > 0.06 then
		Body.CloseRing(character, colorFor(player), left)
	end
end

-- My attack was stopped: no impact, no cue, nothing left to match.
local function interrupted()
	interrupts += 1
	endCue()
	Predict.Clear()
	AirBall.Cancel(player.Character)
end

----------------------------------------------------------------------------------------------
-- Wind-ups (your own at once; other fighters' when the server says so)
----------------------------------------------------------------------------------------------
local function limbsFor(move: string, step: number): { string }
	if move == "strike" then
		return { LIMB_OF_STEP[math.clamp(step, 1, #LIMB_OF_STEP)] }
	elseif move == "uppercut" or move == "dash" then
		return { "rightHand" }
	elseif move == "slam" or move == "meteor" then
		return { "rightFoot", "rightHand" }
	end
	return { "rightHand", "leftHand" }
end

local function showWindup(who: any, model: Model, move: string, step: number, seconds: number, bloom: boolean, dir: Vector3?)
	local root = World.RootOf(model)
	if not root then
		return
	end
	local color = colorFor(who)
	local rich = richness(who)
	local heavy = HEAVY[move] == true
	if move == "pet" then
		Body.Glow(model, "leftHand", color, seconds, 2)
		Assets.Sound("swingHeavy", root.Position, 1.2)
		return
	elseif move == "ultimate" then
		Body.Glow(model, "rightHand", color, seconds, 4)
		Body.Glow(model, "leftHand", color, seconds, 4)
		Assets.Sound("ultCharge", root.Position)
		return
	end
	local strength = if bloom then 4 elseif heavy then 2.5 else 1
	for _, key in ipairs(limbsFor(move, step)) do
		Body.Glow(model, key, color, seconds, strength * rich)
		local width, lasts = (if heavy then 1.4 else 1.15) * (0.75 + 0.25 * rich), if heavy then 0.32 else 0.28
		if move == "finisher" then
			-- only the push draws a streak: the hands come down from the kick first, across the face
			task.delay(seconds * 0.55, Body.LimbTrail, model, key, color, seconds * 0.45 + 0.1, width, lasts)
		else
			-- a wide streak of air, only while the fist really whips forward (with the follow-through)
			task.delay(seconds * 0.45, Body.LimbTrail, model, key, color, seconds * 0.55 + 0.12, width * 1.5, lasts * 0.8)
		end
	end
	if move == "strike" then
		Moves.Play(model, step, seconds)
	elseif move == "dash" then
		Moves.Dash(model, seconds)
	elseif Moves.Big(model, move, seconds) then
		-- (uppercut, slam, down slam, meteor)
	elseif move == "finisher" then
		AirBall.Throw(model, dir, seconds, color, bloom, classOf(who))
	end
	if move == "slam" then
		-- where it will land: the only warning a Slam gives
		local ground = World.GroundUnder(model, root.Position)
		Shapes.Ring(ground.position, ground.normal, color, 10, 2.5, seconds)
	end
	if heavy then
		Assets.Sound("swingHeavy", root.Position, if move == "meteor" then 1.3 else 1)
	else
		Assets.Sound("swing", root.Position, 1, math.max(step, 1) - 1)
	end
end

----------------------------------------------------------------------------------------------
-- The impact itself. The same look is used early (our own punch) and for the server's word.
----------------------------------------------------------------------------------------------
type Impact = {
	who: any, -- the attacker as the server names it
	attacker: Model?,
	target: Model?,
	at: Vector3, -- middle of the body that is hit
	dir: Vector3, -- flat, from the attacker to the target
	move: string,
	step: number,
	heavy: boolean,
	mine: boolean,
	onMe: boolean,
	stun: number?, -- seconds, when the server says so
	launched: boolean?, -- the body flies off
}

-- The body that is hit answers at once. Our poses do not travel over the network, so every device
-- plays them for every body, once per hit: early for my own punch, else when the server says so.
local function react(model: Model?, kind: string, dir: Vector3, seconds: number?)
	if Reacts.Play(model, kind, dir, seconds) then
		local A = anims()
		if A then
			A.StopAttacks(model)
		end
	end
end

local function reactionOf(i: Impact): (string, number?)
	if i.move == "uppercut" then
		return "Up", nil
	elseif i.move == "downslam" or i.move == "slam" or i.move == "meteor" then
		return "Down", nil
	elseif i.move == "finisher" and not i.launched then
		return "Stagger", i.stun or AIR_STUN
	elseif i.heavy or i.move ~= "strike" then
		return "Body", nil
	end
	return "Hit" .. math.clamp(i.step, 1, 5), nil
end

-- A clip, not a pose. Other players' bodies play their own on their own device, which Roblox
-- copies to us.
local function clipOn(model: Model?, name: string)
	local A = anims()
	if not A or not model then
		return
	end
	if model == player.Character then
		A.GotHit(name)
	elseif not Players:GetPlayerFromCharacter(model) then
		A.PlayOn(model, name, 0.03)
	end
end

-- The moment of contact: both bodies go on, but very slowly. Looks only: input and the server's
-- times never wait for it.
local function slow(i: Impact, stop: Stop)
	local attacker, target = i.attacker, i.target
	if BodyPose.Slow then
		if attacker then
			BodyPose.Slow(attacker, stop.seconds, stop.speed)
		end
		if target then
			task.delay(THROW_SECONDS, function()
				if target.Parent then
					BodyPose.Slow(target, stop.seconds, stop.speed)
				end
			end)
		end
	end
	local A = anims()
	if A and stop.seconds >= CLIPS_FROM then
		A.Freeze({ attacker, target }, stop.seconds, stop.speed)
	end
end

-- The layer a Full Bloom puts on top of its ending.
local function showBloom(i: Impact)
	local color = colorFor(i.who)
	local rich = richness(i.who)
	local ground = World.GroundUnder(i.target, i.at)
	Shapes.Moon(i.at + Vector3.new(0, 1.5, 0), 11, 0.45)
	Shapes.Star(i.at, color, 10, 0.22)
	Debris.Petals(i.at, UP, color, 28 * rich, 34, 100)
	Shapes.Burst(i.at, WHITE, 2, 13.5, 0.4, 44)
	if ground.found and i.at.Y - ground.position.Y < 8 then
		Shapes.Ring(ground.position, ground.normal, color, 3, 24, 0.45, 18)
		Shapes.Crack(ground.position, ground.normal, 14, 1.8, color)
	end
	Assets.Sound("bloom", i.at)
	if i.mine or i.onMe then
		slow(i, STOP.bloom)
		Frames.Play(i.attacker, i.target, color)
		Cam.Kick(i.dir, 0.75)
		Cam.Shake(0.5)
		Cam.Fov(3)
	end
end

local function showEnding(i: Impact, color: Color3, rich: number, point: Vector3)
	local move = i.move
	local class = classOf(i.who)
	local fromAbove = move == "downslam" or move == "slam" or move == "meteor"
	local ground = World.GroundUnder(i.target, i.at)
	local near = ground.found and i.at.Y - ground.position.Y < 8
	local way = if move == "uppercut" then (UP * 2 + i.dir).Unit elseif fromAbove then UP else (i.dir * 2 + UP).Unit

	Shapes.Star(point, color, 5.5, 0.17)
	Shapes.Glow(point, color, 3.2) -- smaller: a bigger glow hid the target
	Debris.Needles(point, way, color, 14, 70, 3.2, if fromAbove then 85 else 50)
	Shapes.Sparks(point, way, color, 20 * rich, 60, 0.9, 50)
	Debris.Petals(point, way, color, 12 * rich, 26, 60)
	if move == "uppercut" or fromAbove then
		Shapes.Ring(point, UP, WHITE, 1.5, 10, 0.32, 40)
	else
		Shapes.Burst(point, color:Lerp(WHITE, 0.7), 1.5, 8, 0.34, 40)
	end

	if near then
		local size = if fromAbove then 1.35 elseif move == "uppercut" then 0.75 elseif class == "Heavy" then 1.2 else 1
		Shapes.Ring(ground.position, ground.normal, color, 2, 14 * size, 0.4, 26)
		Shapes.Dust(ground.position, ground.normal, ground.color, 12 * size, 26, 4.5 * size, 80)
		Shapes.Crack(ground.position, ground.normal, 9 * size, 1.5)
		Debris.Rocks(ground.position, if fromAbove then UP else way, ground.color, ground.material, 7 * size, 38, 40, ground.position.Y)
		if move ~= "uppercut" then
			Debris.Crater(ground.position, 2.6 * size, ground.color, ground.material, 8 * size, 1.4)
		end
	end
	-- a crescent shows the way the body went
	local root = World.RootOf(i.attacker)
	if root then
		local here = CFrame.lookAlong(root.Position + Vector3.new(0, 0.5, 0), i.dir)
		if move == "uppercut" then
			Shapes.Arc(here * CFrame.Angles(0, 0, math.rad(90)), 4.5, 1.3, color, math.rad(110), 0.26)
		elseif fromAbove then
			Shapes.Arc(here * CFrame.Angles(0, 0, math.rad(-90)), 4.5, 1.3, color, math.rad(110), 0.24)
		end
	end
	Assets.Sound(if move == "uppercut" then "uppercut" elseif fromAbove then "downslam" else "finisher", i.at)
end

-- The punch pushes off the ground: dust behind the attacker's back foot.
local function pushOff(i: Impact, size: number)
	local root = World.RootOf(i.attacker)
	if root and i.attacker then
		local ground = World.GroundUnder(i.attacker, root.Position)
		if ground.found and root.Position.Y - ground.position.Y < 5 then
			Shapes.Dust(ground.position - i.dir * 1.3, (UP * 0.7 - i.dir).Unit, ground.color, 3 + 2 * size, 9 + 3 * size, 1 + 0.4 * size, 32)
		end
	end
end

local function showHit(i: Impact, early: boolean)
	local color = colorFor(i.who)
	local rich = richness(i.who)
	local height = if i.move == "strike" and i.step == BEFORE - 1 then 0.3 else 0.8
	local point = i.at - i.dir * 0.9 + Vector3.new(0, height, 0) -- where the fist meets the body
	-- a light glint on the body, never a white-out (it read as a blink, D-107 film)
	Shapes.Flash(i.target, if i.onMe then HURT else WHITE, if i.heavy then 0.16 else 0.1, if i.onMe then 0.5 elseif i.heavy then 0.42 else 0.26)
	if i.move == "finisher" then
		AirBall.Burst(i.attacker, point)
	end
	if i.heavy then
		showEnding(i, color, rich, point)
		pushOff(i, 3)
	else
		-- each hit a little bigger than the one before: s goes from 1 to 3 over the combo
		local s = 1 + 2 * (math.clamp(i.step, 1, BEFORE) - 1) / (BEFORE - 1)
		Shapes.Star(point, color, 1.5 + 0.35 * s, 0.09 + 0.01 * s)
		-- the push goes through the body: a ring across the line of the punch, and streaks out behind it
		Shapes.Ring(point + i.dir * 0.4, i.dir, WHITE, 0.8, 3 + 0.7 * s, 0.2, 26)
		Debris.Needles(i.at + i.dir * 1.1 + Vector3.new(0, height, 0), i.dir, WHITE, 2 + s, 62, 2.2 + 0.5 * s, 16)
		pushOff(i, s)
		Shapes.Glow(point, color, 0.9 + 0.25 * s) -- small: hits come fast now (D-108)
		-- a bright burst that opens into a clean ring: what the eye follows until the next hit
		Shapes.Burst(point, color:Lerp(WHITE, 0.55), 1, 2.3 + 0.4 * s, 0.22 + 0.015 * s, 16 + 2 * s)
		Debris.Needles(point, i.dir, color, 3 + 2 * s, 50, 1.6 + 0.4 * s, 48)
		Shapes.Sparks(point, i.dir, color, (5 + 3 * s) * rich, 46, 0.6, 45)
		Debris.Petals(point, (i.dir + UP * 0.6).Unit, color, (1 + 2 * s) * rich, 17, 50)
		Assets.Sound("hit" .. math.round(s), i.at, 1, math.round(s) - 1)
	end
	local kind, seconds = reactionOf(i)
	react(i.target, kind, i.dir, seconds)
	-- the slow moment is for everybody who watches; the camera moves only for the two who fight
	slow(i, if i.heavy then STOP.ending else STOP.strike)
	if i.mine or i.onMe then
		if i.heavy then
			local down = i.move == "downslam" or i.move == "slam" or i.move == "meteor"
			Cam.Kick(if i.move == "uppercut" then (UP * 2 + i.dir).Unit elseif down then -UP else i.dir, 0.45)
			Cam.Shake(0.4)
			Cam.Fov(3)
		else
			-- ordinary hits: a short push along the punch that swings back, and a blink closer; little sway
			Cam.Kick(i.dir, 0.16 + 0.03 * i.step)
			Cam.Fov(-0.8 - 0.2 * i.step)
			Cam.Shake(if i.onMe then 0.22 else 0.12)
		end
	end
end

local function showBlock(i: Impact)
	local point = i.at - i.dir * 1.4 + Vector3.new(0, 0.6, 0)
	if i.move == "finisher" then
		AirBall.Burst(i.attacker, point)
	end
	Shapes.Ring(point, -i.dir, GUARD, 1.5, 5, 0.24, 24)
	Shapes.Sparks(point, -i.dir, GUARD, 9, 34, 0.5, 65)
	Debris.Needles(point, -i.dir, GUARD, 4, 36, 1.4, 70)
	Assets.Sound("block", i.at)
	local A = anims()
	if A and i.onMe then
		A.Play("BlockHit", 0.03)
	elseif A then
		A.PlayOn(i.target, "BlockHit", 0.03)
	end
	if i.mine or i.onMe then
		slow(i, STOP.block)
		Cam.Kick(i.dir, 0.12)
	end
end

----------------------------------------------------------------------------------------------
-- A body that flies and lands
----------------------------------------------------------------------------------------------
local function landing(model: Model, loud: boolean)
	local root = World.RootOf(model)
	if not root then
		return
	end
	local ground = World.GroundUnder(model, root.Position)
	if not ground.found or root.Position.Y - ground.position.Y > 7 then
		return
	end
	Shapes.Dust(ground.position, ground.normal, ground.color, if loud then 9 else 6, 18, 3.6, 82)
	Shapes.Ring(ground.position, ground.normal, Color3.fromRGB(225, 218, 200), 1.5, if loud then 9 else 6, 0.28, 10)
	if loud then
		Debris.Rocks(ground.position, UP, ground.color, ground.material, 4, 24, 55, ground.position.Y)
	end
	Assets.Sound("land", root.Position)
	if model == player.Character then
		Cam.Shake(0.28)
	end
end

local function fly(model: Model, color: Color3, launch: any)
	local seconds = math.clamp(number(launch.seconds) or 0.4, 0.05, 2)
	local wallAt = number(launch.wallAt)
	local at = os.clock()
	launched[model] = at
	Reacts.Stop(model, 0.15) -- the flight takes over from the reaction
	Body.Fly(model, color, seconds + 0.3)
	local A = anims()
	if A and launch.kind ~= "down" then
		-- A limp body falls by itself (CharacterAnims leaves it alone), and a dummy's flight is
		-- drawn by the server ("Pose").
		local clip = if launch.kind == "up" then "RisenUp" else "Launched"
		if model == player.Character then
			A.Play(clip, 0.05)
		elseif not Players:GetPlayerFromCharacter(model) and model:GetAttribute("Pose") == nil then
			A.PlayOn(model, clip, 0.05)
		end
	end
	if not wallAt or wallAt > seconds then
		task.delay(seconds, function()
			if launched[model] == at and model.Parent then
				landing(model, true)
			end
		end)
	end
end

----------------------------------------------------------------------------------------------
-- API
----------------------------------------------------------------------------------------------
function Fx.Init(o: Options?)
	options = o or {}
	local _, anchor = World.Get()
	Assets.SetHolder(anchor)
	Shapes.Prepare()
	Debris.Prepare()
	Body.Prepare()
	Assets.Preload()
	Vfx.Preload()
	ready = true
	local A = anims()
	if A then
		A.Preload()
		Dummies.Start(A)
	end
end

-- The pools live in one folder in the workspace; if something removed it, make them again.
local function prepared(): boolean
	if ready then
		local _, anchor = World.Get()
		Assets.SetHolder(anchor)
	end
	return ready
end

-- The switch in the fight HUD: camera movement and impact frames together.
function Fx.SetShake(on: boolean)
	Cam.SetEnabled(on)
	Frames.SetEnabled(on)
end

function Fx.ColorFor(who: any): Color3
	return colorFor(who)
end

-- Your own attack, the moment you press (before the server answers).
--   move      "strike" | "finisher" | "uppercut" | "downslam" | "slam" | "meteor" | "dash"
--   seconds   from now until it lands (the wind-up, plus the wait for the punch before it)
--   aim       flat direction of the attack
--   bloom     this press came inside the Full Bloom window
function Fx.LocalWindup(move: string, comboStep: number, seconds: number?, aim: Vector3?, bloom: boolean?)
	local character = player.Character
	local root = World.RootOf(character)
	if not character or not root or not prepared() then
		return
	end
	local T: any = Fx.Timing
	local wait = math.clamp(number(seconds) or T[move] or T.strike, 0.02, 1.5)
	local now = os.clock()
	lastLocalWindup = now
	lastLocalImpact = now + wait
	showWindup(player, character, move, comboStep, wait, bloom == true, aim)
	local A = anims()
	if A then
		A.Attack(move, comboStep, classOf(player), wait)
	end
	if move == "strike" and comboStep == BEFORE then
		startCue()
	else
		endCue()
	end

	local mine = interrupts
	task.delay(wait, function()
		if mine ~= interrupts or player.Character ~= character or not root.Parent then
			return -- stopped, or a new body
		end
		local find = options.targets
		if not find then
			return
		end
		local way = aim or unitOr(World.Flat(root.CFrame.LookVector), -Vector3.zAxis)
		local guess = Predict.Find(find(), way, classOf(player), move)
		if not guess then
			return -- nobody there: the server will say "miss"
		end
		local target: Target = guess.target
		local impact: Impact = {
			who = player,
			attacker = character,
			target = target.model,
			at = target.root.Position,
			dir = unitOr(World.Flat(target.root.Position - root.Position), way),
			move = move,
			step = comboStep,
			heavy = HEAVY[move] == true,
			mine = true,
			onMe = false,
		}
		if guess.look == "block" then
			Predict.Shown(target.model, claimKey(move), "block")
			showBlock(impact)
		else
			Predict.Shown(target.model, claimKey(move), if bloom then "bloom" else "hit")
			showHit(impact, true)
			if bloom then
				showBloom(impact)
			end
		end
		if move == "strike" and comboStep == BEFORE then
			cueHit()
		end
	end)
end

-- Your own block, the moment you press.
function Fx.LocalBlock(on: boolean)
	local A = anims()
	if A then
		A.Block(on)
	end
	local character = player.Character
	if not character or not on then
		return
	end
	Body.Glow(character, "rightHand", GUARD, 0.25, 1)
	Body.Glow(character, "leftHand", GUARD, 0.25, 1)
end

-- I jumped out of a dash, or the server refused it: its punch does not come.
function Fx.LocalDrop()
	interrupted()
	Moves.Stop(player.Character)
end

-- New character: stop what belonged to the old one.
function Fx.Reset()
	interrupted()
	Cam.Reset()
	Frames.Reset()
	lastLocalWindup = -math.huge
	lastLocalImpact = -math.huge
end

local function onWindup(fx: any, attacker: Model?, aRoot: BasePart?, mine: boolean, onMe: boolean)
	if not attacker or not aRoot then
		return
	end
	local move, step = classify(fx.move, "windup", false)
	local T: any = Fx.Timing
	local seconds = math.clamp(number(fx.duration) or T[move] or T.strike, 0.05, 3)
	if move == "ultimate" then
		seconds = math.max(seconds, T.ultimate, ultimateSecondsFor(fx.attacker) or 0)
	end
	local A = anims()
	if mine then
		local strike = move ~= "ultimate" and move ~= "pet"
		if strike and os.clock() - lastLocalWindup < 0.7 then
			return -- already shown the moment the button was pressed
		end
		if A and move ~= "pet" then
			A.Attack(move, step, classOf(fx.attacker), seconds)
		end
	elseif A and move ~= "pet" and not Players:GetPlayerFromCharacter(attacker) then
		A.AttackOn(attacker, move, step, classOf(fx.attacker), seconds) -- dummies have no device of their own
	end
	showWindup(fx.attacker, attacker, move, step, seconds, fx.bloom == true, vector(fx.direction))
	if move == "pet" then
		PetActs.Windup(fx, seconds)
	elseif move == "ultimate" then
		-- the pet becomes its ultimate: the real one is away until it is over
		local id = string.match(tostring(fx.move), "^ult:(.+)$")
		local ult = id and C.ultimates and C.ultimates[id]
		if ult then
			PetActs.Hide(fx.attacker, ult.windup + ult.show + 0.15)
			Ults.Windup(id, fx.attacker, aRoot.Position, vector(fx.direction))
			local my = World.RootOf(player.Character)
			if mine or (player:GetAttribute("InFight") == true and my and (my.Position - aRoot.Position).Magnitude < 50) then
				Cutscene.Banner(id, mine)
			end
		end
	end

	-- nothing hits from off-screen without a warning
	local myRoot = World.RootOf(player.Character)
	local camera = workspace.CurrentCamera
	local warnPlayer = options.onWarn
	if not mine and myRoot and camera and warnPlayer then
		local distance = (aRoot.Position - myRoot.Position).Magnitude
		if distance <= 45 and (onMe or (fx.target == nil and distance <= 16)) then
			local _, onScreen = camera:WorldToViewportPoint(aRoot.Position)
			if not onScreen then
				warnPlayer(aRoot.Position, seconds)
				Assets.Sound("warn", nil)
			end
		end
	end
end

-- The K.O.: a slow finish, the moon, and a slow push-in for the two who fought.
local function onDefeat(i: Impact)
	local color = colorFor(i.who)
	Shapes.Moon(i.at + Vector3.new(0, 1.5, 0), 13, 0.8)
	Shapes.Star(i.at, WHITE, 10, 0.18)
	Debris.Petals(i.at, UP, color, 26, 30, 90)
	Assets.Sound("ko", i.at)
	if i.mine or i.onMe then
		slow(i, STOP.ko)
		Cam.PushIn(9, 1.5)
		Cam.Shake(0.5)
	else
		Shapes.Number(i.at + Vector3.new(0, 1, 0), "K.O.!", GOLD, 44, 1.4) -- the two fighters see it on their HUD
	end
	local A = anims()
	if A and i.mine then
		task.delay(0.7, function()
			if player:GetAttribute("Downed") ~= true and os.clock() - lastLocalWindup > 0.6 then
				A.Play("Victory", 0.15)
			end
		end)
	end
end

local function onPerfect(i: Impact)
	local point = i.at - i.dir * 1.4 + Vector3.new(0, 0.6, 0)
	AirBall.Burst(i.attacker, point)
	Shapes.Flash(i.target, GLASS, 0.2, 0.7)
	Shapes.Star(point, GLASS, 7, 0.2)
	Shapes.Burst(point, GLASS, 1.5, 9.5, 0.34, 40)
	Debris.Needles(point, -i.dir, GLASS, 12, 60, 2.4, 75)
	Shapes.Sparks(point, -i.dir, GLASS, 18, 50, 0.7, 75)
	Shapes.Number(i.at, "PERFECT!", Color3.fromRGB(170, 235, 255), 32, 0.9)
	Assets.Sound("perfect", i.at)
	local A = anims()
	if A and i.onMe then
		A.Play("PerfectGuard", 0.03)
	elseif A and i.target and not Players:GetPlayerFromCharacter(i.target) then
		A.PlayOn(i.target, "PerfectGuard", 0.03)
	end
	react(i.attacker, "Stagger", -i.dir, GUARD_STUN)
	slow(i, STOP.perfect)
	if i.mine or i.onMe then
		Cam.Kick(-i.dir, 0.25)
		Cam.Fov(-2)
	end
	local screenFlash = options.onFlash
	if i.onMe and screenFlash then
		screenFlash(GLASS, 0.2)
	end
	if i.mine then
		interrupted()
		event("broken")
	end
end

local function onGuardBreak(i: Impact)
	local point = i.at - i.dir * 1.2
	Shapes.Flash(i.target, BROKEN, 0.2, 0.8)
	Shapes.Star(point, BROKEN, 7, 0.18)
	-- the guard itself bursts into pieces
	Debris.Rocks(point, (UP - i.dir).Unit, GUARD, Enum.Material.Glass, 10, 34, 70, nil)
	Debris.Needles(point, -i.dir, BROKEN, 10, 52, 2.2, 80)
	Shapes.Burst(point, BROKEN, 1.5, 9, 0.32, 40)
	Shapes.Number(i.at, "GUARD BREAK!", BROKEN, 28, 1)
	Assets.Sound("guardBreak", i.at)
	react(i.target, "Stagger", i.dir, BREAK_STUN)
	slow(i, STOP.ending)
	if i.mine or i.onMe then
		Cam.Kick(i.dir, 0.35)
		Cam.Shake(0.4)
	end
	if i.onMe then
		interrupted()
		event("broken")
	end
end

local function onWall(fx: any, i: Impact, at: Vector3, damage: number?)
	local color = colorFor(i.who)
	local normal = unitOr(vector(fx.normal) or -i.dir, -i.dir)
	local hit: RaycastResult? = World.Ray(at + normal * 1.5, normal * -3, i.target)
	local below = World.GroundUnder(i.target, at + normal)
	local surface = if hit then World.Surface(hit) else below
	Shapes.Crack(at, normal, 8, 1.8)
	Shapes.Star(at + normal * 0.5, color, 7, 0.17)
	Shapes.Ring(at, normal, WHITE, 1.5, 11, 0.34, 34)
	Shapes.Dust(at, normal, surface.color, 12, 24, 4, 75)
	Debris.Rocks(at, (normal * 2 + UP).Unit, surface.color, surface.material, 9, 34, 50, below.position.Y)
	Debris.Petals(at, normal, color, 8, 22, 70)
	if damage and damage > 0 then -- 0: they were beaten already
		Shapes.Number(at + normal, tostring(damage), if i.onMe then HURT else GOLD, 34, 0.9)
	end
	Assets.Sound("wall", at)
	Reacts.Stop(i.target, 0.08)
	clipOn(i.target, "WallSplat")
	slow(i, STOP.wall)
	if i.target then
		launched[i.target] = os.clock() -- its landing is this crash: no second one
	end
	if i.mine or i.onMe then
		Cam.Kick(-normal, 0.4)
		Cam.Shake(0.55)
	end
end

local function onHit(fx: any, i: Impact, damage: number?)
	local color = colorFor(i.who)
	if i.move == "extra" then
		-- the pet's light hit or the spirit's strike, right after an ending: small, no pause
		if damage and damage > 0 then
			Shapes.Number(i.at, tostring(damage), if i.onMe then HURT else color, 22, 0.8)
		end
		if fx.move == "petHit" then
			PetActs.Hit(i.who, i.target, i.at)
		else
			Debris.Petals(i.at, UP, color, 4, 18, 80)
		end
		return
	end
	AirBall.Cancel(i.target) -- whatever they were about to throw is stopped
	local bloom = fx.bloom == true
	local shown = if i.mine then Predict.Claim(i.target, claimKey(i.move)) else nil
	if shown ~= "hit" and shown ~= "bloom" then
		showHit(i, false)
	end
	if bloom and shown ~= "bloom" then
		showBloom(i)
	end
	if damage then
		local size = if bloom then 52 elseif i.heavy then 42 else 24 + 3 * math.clamp(i.step, 0, 3)
		local shade = if i.onMe then HURT elseif bloom then color elseif i.heavy then GOLD else WHITE
		Shapes.Number(i.at, tostring(damage), shade, size, if i.heavy then 1 else 0.7)
	end
	local stunned = number(fx.stun)
	if stunned then
		Shapes.Number(i.at + Vector3.new(0, 1.5, 0), "STUNNED!", GLASS, 26, math.clamp(stunned, 0.3, 2))
	end
	if type(fx.launch) == "table" and i.target then
		fly(i.target, color, fx.launch)
	end
	if i.onMe then
		interrupted() -- being hit stops my own attack
		local screenFlash = options.onFlash
		if screenFlash then
			screenFlash(HURT, if i.heavy then 0.3 else 0.18)
		end
		event("gotHit")
		event("broken")
	elseif i.mine then
		if i.move == "strike" and i.step == BEFORE then
			cueHit()
		end
		event("hitLanded")
	end
end

-- The server's CombatFx message (combat contract).
function Fx.OnServer(fx: any)
	if type(fx) ~= "table" or type(fx.kind) ~= "string" or not prepared() then
		return
	end
	local kind: string = fx.kind
	local attacker: Model? = World.ModelOf(fx.attacker)
	local target: Model? = World.ModelOf(fx.target)
	local aRoot: BasePart? = World.RootOf(attacker)
	local tRoot: BasePart? = World.RootOf(target)
	local position = vector(fx.position)
	if not position then
		local byAttacker = kind == "windup" or kind == "miss" or kind == "petMove"
		local part = if byAttacker then aRoot or tRoot else tRoot or aRoot
		position = if part then part.Position else nil
	end
	local myCharacter = player.Character
	local mine = attacker ~= nil and attacker == myCharacter
	local onMe = target ~= nil and target == myCharacter
	local camera = workspace.CurrentCamera
	if not position or not camera or (Cutscene.Eye() - position).Magnitude > MAX_DISTANCE then
		return
	end
	local at: Vector3 = position
	if kind == "scene" then -- a rare ultimate begins: the fight stands still
		Cutscene.On(fx)
		return
	end
	if kind == "look" then -- where and when a part of a pet move or an ultimate happens
		if not Ults.On(fx) then
			PetActs.On(fx)
		end
		return
	end
	local color = colorFor(fx.attacker)
	local finisher = fx.finisher == true
	local move, step = classify(fx.move, kind, finisher)
	local damage: number? = number(fx.damage)
	if damage then
		damage = math.clamp(math.floor(damage + 0.5), 0, 999)
	end
	local screenFlash = options.onFlash
	-- (a punch in the air is no fight: it must not open the fight bars)
	if onMe or (mine and kind ~= "windup" and kind ~= "miss") then
		event("involved")
	end

	if kind == "windup" then
		onWindup(fx, attacker, aRoot, mine, onMe)
		return
	end

	local look = if aRoot then unitOr(World.Flat(aRoot.CFrame.LookVector), -Vector3.zAxis) else -Vector3.zAxis
	local impact: Impact = {
		who = fx.attacker,
		attacker = attacker,
		target = target,
		-- on our screen the body may be a step away from where the server saw it: hit the body
		at = if tRoot and (tRoot.Position - at).Magnitude < 14 then tRoot.Position else at,
		dir = if aRoot and tRoot then unitOr(World.Flat(tRoot.Position - aRoot.Position), look) else look,
		move = move,
		step = step,
		heavy = HEAVY[move] == true or finisher,
		mine = mine,
		onMe = onMe,
		stun = number(fx.stun),
		launched = type(fx.launch) == "table",
	}

	if kind == "hit" then
		onHit(fx, impact, damage)
	elseif kind == "block" then
		local shown = if mine then Predict.Claim(target, claimKey(move)) else nil
		if shown ~= "block" then
			showBlock(impact)
		end
		Shapes.Number(impact.at, if damage and damage > 0 then tostring(damage) else "Block", Color3.fromRGB(190, 200, 215), 20, 0.6)
		if mine then
			if move == "strike" and step == BEFORE then
				cueHit() -- a blocked hit before the last still carries the combo on
			end
			event("blocked")
		end
	elseif kind == "perfect" then
		onPerfect(impact)
	elseif kind == "guardBreak" then
		onGuardBreak(impact)
	elseif kind == "wall" then
		onWall(fx, impact, at, damage)
	elseif kind == "knockdown" then
		if fx.move == "defeat" then
			onDefeat(impact)
		end
		Reacts.Stop(target, 0.1)
		if target and os.clock() - (launched[target] or -math.huge) > 0.25 then
			landing(target, false) -- knocked down where they stand
		end
		if onMe then
			interrupted()
			local A = anims()
			if A then
				A.Down()
			end
			event("broken")
			event("downed")
		end
	elseif kind == "getup" then
		Shapes.Dust(at - Vector3.new(0, 2, 0), UP, Color3.fromRGB(200, 195, 185), 5, 9, 2.4, 80)
		Assets.Sound("getup", at)
		local A = if onMe then anims() else nil
		if A then
			A.Up()
		end
	elseif kind == "petMove" then
		local def = C.petMoves[fx.move]
		-- (the same attack again: its second stamp, somebody in the trap, the glow that goes into the punch)
		local again = def ~= nil and ((fx.beat or 1) > 1 or (def.kind == "trap" and fx.target ~= nil) or (def.kind == "buff" and fx.duration == nil))
		if not PetActs.Move(fx) then
			local ground = World.GroundUnder(attacker, at)
			Shapes.Ring(ground.position, ground.normal, color, 2, 10, 0.35, 16)
			Shapes.Sparks(at, nil, color, 16, 30, 0.6)
		end
		if not again then
			-- the quick first attack comes often: it needs no name in the air
			if not def or def.slot > 1 then
				Shapes.Number(at, if def then def.name else moveLabel(fx.move, ""), color, if def and def.slot == 2 then 20 else 24, 0.9)
			end
			Assets.Sound("petMove", at)
		end
	elseif kind == "ultimate" then
		-- UltLooks and FxSurprises draw what happens; here only its name, its sound and one small shake
		Shapes.Number(at + Vector3.new(0, 3, 0), moveLabel(fx.move, "ULTIMATE!"), color:Lerp(WHITE, 0.25), 34, 1.4)
		if damage and damage > 0 then
			Shapes.Number(at, tostring(damage), if onMe then HURT else GOLD, 40, 1)
		end
		Assets.Sound("ultimate", at)
		local element = Ults.Element((string.gsub(tostring(fx.move), "^ult:", "")))
		if element then
			Assets.Sound(element, at)
		end
		if target and (mine or onMe) then
			slow(impact, STOP.ending)
		end
		local myRoot = World.RootOf(myCharacter)
		if myRoot and (myRoot.Position - at).Magnitude <= 40 then
			Cam.Shake(0.35) -- the camera shakes, but it is never taken away
		end
		if onMe then
			if screenFlash then
				screenFlash(HURT, 0.35)
			end
			event("gotHit")
		end
	elseif kind == "miss" and mine then
		if player:GetAttribute("InFight") == true then -- punching the air for fun needs no word
			Shapes.Number(at, "miss", Color3.fromRGB(170, 175, 185), 18, 0.5)
		end
		-- my punch hit nothing (not: a pet move, or an ultimate that somebody jumped over)
		local other = move == "pet" or move == "ultimate" or fx.move == "jumped" or fx.move == "immune"
		if not other and os.clock() - lastLocalImpact < 0.6 then
			if move ~= "strike" then
				Predict.Clear()
				endCue()
			elseif step == BEFORE then
				endCue() -- the earlier hits at nobody carry the combo on: a cue that runs belongs to a later press
			end
			event("missed")
		end
	end
end

return Fx
