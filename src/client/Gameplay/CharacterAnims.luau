--!strict
-- Fighting and move animations (D-098, D-100). Looks only.
--   Anims.Play(name)          on your own character, the moment you act (COMBAT_DESIGN 9). Roblox
--                             copies tracks on your own character to everyone else.
--   Anims.PlayOn(model, name) on another character or a dummy, on this screen only: a body you
--                             hit reacts at once, before the server has answered.
--   Anims.Freeze(models, s)   the slow moment of a heavy hit. Fight clips only: never input, never
--                             the walking legs, and never a dead stop. (Poses: BodyPose.Slow)
-- Ids come from ReplicatedStorage.NightgardenAnimationIds (set by the server module
-- CharacterAnimations). A clip without an id uses the one it stands in for (FALLBACK), and if
-- that is missing too it is skipped, so nothing breaks without them.
-- Attack clips are played so fast that the fist lands exactly when the wind-up ends (HIT_POINT).
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local Anims = {}

type Info = { seconds: number, priority: Enum.AnimationPriority, loop: boolean? }
-- scale: the share of their speed the clips have now; shown: the share they were last given
type Frozen = { tracks: { [AnimationTrack]: number }, untilTime: number, factor: number, scale: number, shown: number }

local P = Enum.AnimationPriority
-- name -> seconds it should last, and how strongly it wins over other animations
local PLAY: { [string]: Info } = {
	Punch1 = { seconds = 0.45, priority = P.Action },
	Punch2 = { seconds = 0.45, priority = P.Action },
	Punch3 = { seconds = 0.45, priority = P.Action },
	Finisher = { seconds = 0.55, priority = P.Action },
	Uppercut = { seconds = 0.55, priority = P.Action },
	Downslam = { seconds = 0.6, priority = P.Action },
	Meteor = { seconds = 0.45, priority = P.Action },
	Slam = { seconds = 0.8, priority = P.Action },
	DashStrike = { seconds = 0.45, priority = P.Action },
	Ultimate = { seconds = 1.0, priority = P.Action },
	Block = { seconds = 1.0, priority = P.Action2, loop = true },
	BlockHit = { seconds = 0.25, priority = P.Action3 },
	PerfectGuard = { seconds = 0.4, priority = P.Action3 },
	GetHit = { seconds = 0.4, priority = P.Action3 },
	Stagger = { seconds = 0.6, priority = P.Action3 },
	Launched = { seconds = 0.8, priority = P.Action4, loop = true },
	KnockedDown = { seconds = 1.2, priority = P.Action4 },
	GetUp = { seconds = 0.6, priority = P.Action4 },
	Victory = { seconds = 1.6, priority = P.Action },
	Dodge = { seconds = 0.3, priority = P.Action },
	-- dummies only: they have no Animate script. Players keep their normal standing and walking in a
	-- fight, there is no fighting stance (D-106).
	StandIdle = { seconds = 1.0, priority = P.Idle, loop = true },
}
-- These share the numbers above until they have their own.
PLAY.Finisher_Balanced = PLAY.Finisher
PLAY.Finisher_Fast = PLAY.Finisher
PLAY.Finisher_Heavy = PLAY.Finisher
PLAY.Finisher_Reach = PLAY.Finisher
PLAY.HitLeft = PLAY.GetHit
PLAY.HitRight = PLAY.GetHit
PLAY.HitBody = PLAY.GetHit
PLAY.RisenUp = PLAY.Launched
PLAY.WallSplat = PLAY.Stagger

-- The clip that stands in for one we do not have (yet). Followed until one has an id.
local FALLBACK: { [string]: string } = {
	Finisher_Balanced = "Finisher",
	Finisher_Fast = "Finisher",
	Finisher_Heavy = "Finisher",
	Finisher_Reach = "Finisher",
	Uppercut = "Finisher",
	Downslam = "Slam",
	Meteor = "Downslam",
	HitLeft = "GetHit",
	HitRight = "GetHit",
	HitBody = "GetHit",
	Stagger = "HitBody",
	WallSplat = "HitBody",
	RisenUp = "Launched",
	Launched = "KnockedDown",
}

-- The share of an attack clip that has passed when it lands.
local HIT_POINT: { [string]: number } = { slam = 0.56, downslam = 0.5 }
local DEFAULT_HIT_POINT = 0.45
-- A limp body (attribute "Ragdoll") falls by itself: these must not fight with it.
local FALLING: { [string]: boolean } = { Launched = true, RisenUp = true, KnockedDown = true, WallSplat = true }
local HOLD_AT = 0.95 -- KnockedDown stops on this share of the clip and lies still

-- Strong keys on purpose: a weak key would forget a body that is still there, and every track
-- made again counts against Roblox's limit per Animator. An entry goes when its Animator does.
local cache: { [Animator]: { [string]: AnimationTrack } } = {}
local frozen: { [Animator]: Frozen } = {}
local animations: { [string]: Animation } = {}
local downed = false
local downToken = 0

local function idFor(name: string): string?
	local holder = ReplicatedStorage:FindFirstChild("NightgardenAnimationIds")
	local id = holder and holder:GetAttribute(name)
	return if type(id) == "string" and id ~= "" then id else nil
end

-- The clip that will really play for `name`, or nil when there is none at all.
local function clipFor(name: string): string?
	local current: string? = name
	for _ = 1, 4 do
		if not current then
			return nil
		end
		if idFor(current) then
			return current
		end
		current = FALLBACK[current]
	end
	return nil
end

local function animatorOf(model: Model?): Animator?
	if not model then
		return nil
	end
	local holder: Instance? = model:FindFirstChildOfClass("Humanoid") or model:FindFirstChildOfClass("AnimationController")
	return if holder then holder:FindFirstChildOfClass("Animator") else nil
end

local function animationFor(clip: string, id: string): Animation
	local animation = animations[clip]
	if not animation or animation.AnimationId ~= id then
		animation = Instance.new("Animation")
		animation.Name = clip
		animation.AnimationId = id
		animations[clip] = animation
	end
	return animation
end

local function tracksOf(animator: Animator): { [string]: AnimationTrack }
	local tracks = cache[animator]
	if not tracks then
		tracks = {}
		cache[animator] = tracks
		animator.Destroying:Once(function()
			cache[animator] = nil
			frozen[animator] = nil
		end)
	end
	return tracks
end

local function track(model: Model?, name: string): AnimationTrack?
	local animator = animatorOf(model)
	local clip = clipFor(name)
	local id = clip and idFor(clip)
	local info = PLAY[name]
	if not animator or not clip or not id or not info then
		return nil
	end
	local tracks = tracksOf(animator)
	local t = tracks[clip]
	if not t then
		local ok, loaded = pcall(function()
			return animator:LoadAnimation(animationFor(clip, id))
		end)
		if not ok or not loaded then
			return nil
		end
		t = loaded
		tracks[clip] = t
	end
	-- one clip can stand in for several names: set what this name needs each time
	t.Priority = info.priority
	t.Looped = info.loop == true and clip == name
	return t
end

-- Changes a speed without breaking a pause that is going on: then it counts when the pause ends.
local function setSpeed(animator: Animator?, t: AnimationTrack, speed: number)
	local pause = animator and frozen[animator]
	if pause and pause.tracks[t] then
		pause.tracks[t] = speed
		t:AdjustSpeed(speed * pause.shown)
	else
		t:AdjustSpeed(speed)
	end
end

local function play(model: Model?, name: string, fade: number?, seconds: number?): boolean
	if name == "BlockHit" and model then
		model:SetAttribute("GuardHit", os.clock()) -- Gait drives the raised arms back
		return true
	end
	local info = PLAY[name]
	local t = track(model, name)
	if not info or not t then
		return false
	end
	local animator = animatorOf(model)
	local pause = animator and frozen[animator]
	if pause then
		pause.tracks[t] = nil -- starts fresh
	end
	local length = if t.Length > 0 then t.Length else 1
	t:Play(fade or 0.08, 1, if info.loop then 1 else length / (seconds or info.seconds))
	return true
end

local function stop(model: Model?, name: string, fade: number?)
	local animator = animatorOf(model)
	local tracks = animator and cache[animator]
	local clip = clipFor(name)
	local t = if tracks and clip then tracks[clip] else nil
	if t and t.IsPlaying then
		t:Stop(fade or 0.15)
	end
end

local function limp(model: Model?): boolean
	return model ~= nil and model:GetAttribute("Ragdoll") == true
end

-- Fall, then lie still on the last frame while `stillDown` says so.
local function fallAndHold(model: Model?, stillDown: () -> boolean)
	if limp(model) then
		return
	end
	play(model, "KnockedDown", 0.05)
	local t = track(model, "KnockedDown")
	if t then
		task.delay(PLAY.KnockedDown.seconds * HOLD_AT, function()
			if t.IsPlaying and stillDown() then
				setSpeed(animatorOf(model), t, 0)
			end
		end)
	end
end

----------------------------------------------------------------------------------------------
-- Others and dummies (this screen only)
----------------------------------------------------------------------------------------------
-- Safe to call with anything; never errors. Returns whether something plays.
function Anims.PlayOn(model: Model?, name: string, fade: number?, seconds: number?): boolean
	if not model or not PLAY[name] or (FALLING[name] and limp(model)) then
		return false
	end
	return play(model, name, fade, seconds)
end

function Anims.StopOn(model: Model?, name: string, fade: number?)
	stop(model, name, fade)
end

-- Lies down and stays down while the model's attribute "Pose" is "down".
function Anims.DownOn(model: Model)
	fallAndHold(model, function()
		return model:GetAttribute("Pose") == "down"
	end)
end

----------------------------------------------------------------------------------------------
-- The pause on a hit
----------------------------------------------------------------------------------------------
local SLOWEST = 0.1 -- a body never stands dead still
local SLOW_EASE, WAKE_EASE = 70, 26 -- how fast it slows down, and comes back (per second)
local SPEED_STEP = 0.08 -- smaller changes wait: every change on my own body travels to everybody
local slowing: RBXScriptConnection? = nil

local function give(pause: Frozen, scale: number)
	pause.shown = scale
	for t, speed in pairs(pause.tracks) do
		pcall(function()
			t:AdjustSpeed(speed * scale)
		end)
	end
end

local function stepSlow(dt: number)
	local now = os.clock()
	for animator, pause in pairs(frozen) do
		local on = now < pause.untilTime
		local goal = if on then pause.factor else 1
		pause.scale += (goal - pause.scale) * (1 - math.exp(-(if on then SLOW_EASE else WAKE_EASE) * dt))
		if not on and pause.scale > 0.96 then
			frozen[animator] = nil
			give(pause, 1)
		elseif math.abs(pause.scale - pause.shown) > SPEED_STEP then
			give(pause, pause.scale)
		end
	end
	local c = slowing
	if c and not next(frozen) then
		c:Disconnect()
		slowing = nil
	end
end

-- Slows the fight clips of these bodies down softly for a moment; factor: the share of their speed.
-- Pauses that overlap count as one: the real speeds are remembered once and always come back.
function Anims.Freeze(models: { Model? }, seconds: number, factor: number?)
	for _, model in pairs(models) do
		local animator = animatorOf(model)
		if animator then
			tracksOf(animator) -- so the entry is cleaned up with the body
			local pause: Frozen = frozen[animator] or { tracks = {}, untilTime = 0, factor = SLOWEST, scale = 1, shown = 1 }
			pcall(function()
				for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
					local priority = t.Priority.Value
					local fight = priority >= P.Action.Value and priority < P.Core.Value
					if fight and not pause.tracks[t] and t.Speed ~= 0 then
						pause.tracks[t] = t.Speed
						if pause.shown < 1 then
							t:AdjustSpeed(t.Speed * pause.shown)
						end
					end
				end
			end)
			if next(pause.tracks) then
				frozen[animator] = pause
				pause.factor = math.max(SLOWEST, factor or SLOWEST)
				pause.untilTime = math.max(pause.untilTime, os.clock() + seconds)
				if not slowing then
					slowing = RunService.Heartbeat:Connect(stepSlow)
				end
			end
		end
	end
end

----------------------------------------------------------------------------------------------
-- Your own character
----------------------------------------------------------------------------------------------
-- Plays `name` once (or looped, for Block). Safe to call with anything; never errors.
function Anims.Play(name: string, fade: number?, seconds: number?)
	local model = player.Character
	if FALLING[name] and limp(model) then
		return
	end
	play(model, name, fade, seconds)
end

function Anims.Stop(name: string, fade: number?)
	stop(player.Character, name, fade)
end

-- The body was hit: the attack clip it was playing lets go (the server has cancelled the attack).
local ATTACKS = { "Uppercut", "Downslam", "Meteor", "Slam", "DashStrike", "Ultimate" }
function Anims.StopAttacks(model: Model?)
	for _, name in ipairs(ATTACKS) do
		stop(model, name, 0.12)
	end
end

-- Which clip an attack uses, and how long it must last to land after `windup` seconds.
local function attackClip(kind: string, comboStep: number, class: string?): string
	if kind == "uppercut" then
		return "Uppercut"
	elseif kind == "downslam" then
		return "Downslam"
	elseif kind == "meteor" then
		return "Meteor"
	elseif kind == "slam" then
		return "Slam"
	elseif kind == "dash" then
		return "DashStrike"
	elseif kind == "ultimate" then
		return "Ultimate"
	elseif kind == "finisher" or comboStep >= 4 then
		local own = "Finisher_" .. (class or "")
		return if PLAY[own] then own else "Finisher"
	end
	return "Punch" .. tostring(math.clamp(comboStep, 1, 3))
end

local function attackSeconds(kind: string, windup: number?): number?
	if not windup or kind == "ultimate" then
		return nil -- the clip's own length
	end
	return math.clamp(windup / (HIT_POINT[kind] or DEFAULT_HIT_POINT), 0.3, 2.2)
end

local DRAWN: { [string]: boolean } = { strike = true, finisher = true, dash = true, uppercut = true, slam = true, downslam = true, meteor = true }

-- An attack wind-up: kind is "strike" | "finisher" | "uppercut" | "downslam" | "meteor" | "slam"
-- | "dash" | "ultimate".
-- (all of them but the ultimate are drawn by Combat/FightMoves, on every screen)
function Anims.Attack(kind: string, comboStep: number, class: string?, windup: number?)
	if not downed and not DRAWN[kind] then
		Anims.Play(attackClip(kind, comboStep, class), 0.05, attackSeconds(kind, windup))
	end
end

-- The same for a dummy on this screen.
function Anims.AttackOn(model: Model, kind: string, comboStep: number, class: string?, windup: number?)
	if DRAWN[kind] then
		return
	end
	Anims.PlayOn(model, attackClip(kind, comboStep, class), 0.08, attackSeconds(kind, windup))
end

function Anims.Block(on: boolean)
	-- the raised arms are drawn by Gait, for others from the player's "Blocking"
	local model = player.Character
	if model then
		model:SetAttribute("Guarding", if on and not downed then true else nil)
	end
end

-- name: "HitLeft" | "HitRight" | "HitBody" | "Stagger" | ... (nothing given: the plain one).
function Anims.GotHit(name: string?)
	if not downed then
		Anims.Play(name or "GetHit", 0.03)
	end
end

-- Knocked down: fall, then lie still on the last frame until getting up.
function Anims.Down()
	downed = true
	downToken += 1
	local token = downToken
	Anims.Block(false)
	fallAndHold(player.Character, function()
		return downed and downToken == token
	end)
end

function Anims.Up()
	downed = false
	Anims.Stop("KnockedDown", 0.1)
	Anims.Stop("Launched", 0.1)
	Anims.Play("GetUp", 0.1)
end

-- Loads the clips early, so the first punch of the game is not late.
function Anims.Preload()
	task.spawn(function()
		ReplicatedStorage:WaitForChild("NightgardenAnimationIds", 20)
		local list: { Instance } = {}
		for name in pairs(PLAY) do
			local id = idFor(name)
			if id then
				table.insert(list, animationFor(name, id))
			end
		end
		pcall(function()
			ContentProvider:PreloadAsync(list :: any)
		end)
	end)
end

function Anims.Reset()
	downed = false
	downToken += 1
	-- forget bodies that are gone, in case one left without being destroyed
	for animator, tracks in pairs(cache) do
		if not animator:IsDescendantOf(game) then
			for _, t in pairs(tracks) do
				t:Stop(0)
			end
			cache[animator] = nil
			frozen[animator] = nil
		end
	end
end

-- The message of a knockdown can arrive just before the body goes limp: then the falling clip has
-- already started and must let go.
local function watchLimp(character: Model)
	character:GetAttributeChangedSignal("Ragdoll"):Connect(function()
		if limp(character) then
			stop(character, "KnockedDown", 0)
			stop(character, "Launched", 0)
		end
	end)
end

-- Walking about with the new Roblox movement (D-094): its base animation graph plays the walk,
-- run, jump, climb and swim clips and ignores the ids the server puts in "Animate" (they arrive
-- after it has read them). The graph takes each clip as a parameter, so we set ours on it from
-- this player's own device; Roblox copies the graph to everyone else. Fall stays Roblox's (D-101).
local GRAPH: { [string]: string } = {
	Idle1 = "Idle",
	Idle2 = "Idle", -- the graph's rare second idle: ours too, so the stand never switches look
	Walk = "Walk",
	Run = "Run",
	Jump = "Jump",
	Climb = "Climb",
	Swim = "Swim",
	SwimIdle = "SwimIdle",
}

local function useOurWalk(t: AnimationTrack)
	local isGraph = pcall(function()
		return t:GetParameter("Walk")
	end)
	if not isGraph then
		return
	end
	for parameter, name in pairs(GRAPH) do
		local id = idFor(name)
		if id then
			pcall(function()
				t:SetParameter(parameter, id)
			end)
		end
	end
end

local function watchWalk(character: Model)
	task.spawn(function()
		ReplicatedStorage:WaitForChild("NightgardenAnimationIds", 20)
		local humanoid = character:WaitForChild("Humanoid", 10)
		local animator = humanoid and humanoid:WaitForChild("Animator", 10)
		if not (animator and animator:IsA("Animator")) then
			return
		end
		animator.AnimationPlayed:Connect(useOurWalk)
		for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
			useOurWalk(t)
		end
	end)
end

player.CharacterAdded:Connect(function(character)
	Anims.Reset()
	watchLimp(character)
	watchWalk(character)
end)
if player.Character then
	watchLimp(player.Character)
	watchWalk(player.Character)
end

return Anims
