--!strict
-- Fighting and move animations on the player's own character (D-098). Looks only.
-- Played on this device the moment the player acts (COMBAT_DESIGN 9: the client plays its own
-- animation at once); Roblox copies tracks on your own character to everyone else.
-- Ids come from ReplicatedStorage.NightgardenAnimationIds (set by the server module
-- CharacterAnimations). A missing id is simply skipped, so nothing breaks without them.
-- Each clip is 1 s long (KnockedDown 2 s); we play it faster so it lasts as long as the move.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local Anims = {}

-- name -> seconds it should last, and how strongly it wins over other animations
local PLAY: { [string]: { seconds: number, priority: Enum.AnimationPriority, loop: boolean? } } = {
	Punch1 = { seconds = 0.45, priority = Enum.AnimationPriority.Action },
	Punch2 = { seconds = 0.45, priority = Enum.AnimationPriority.Action },
	Punch3 = { seconds = 0.45, priority = Enum.AnimationPriority.Action },
	Finisher = { seconds = 0.55, priority = Enum.AnimationPriority.Action },
	Slam = { seconds = 0.8, priority = Enum.AnimationPriority.Action },
	DashStrike = { seconds = 0.45, priority = Enum.AnimationPriority.Action },
	Ultimate = { seconds = 1.0, priority = Enum.AnimationPriority.Action },
	Block = { seconds = 1.0, priority = Enum.AnimationPriority.Action2, loop = true },
	PerfectGuard = { seconds = 0.4, priority = Enum.AnimationPriority.Action3 },
	GetHit = { seconds = 0.4, priority = Enum.AnimationPriority.Action3 },
	KnockedDown = { seconds = 1.2, priority = Enum.AnimationPriority.Action4 },
	GetUp = { seconds = 0.6, priority = Enum.AnimationPriority.Action4 },
	Dodge = { seconds = 0.3, priority = Enum.AnimationPriority.Action },
	Slide = { seconds = 0.7, priority = Enum.AnimationPriority.Action },
}

local animator: Animator? = nil
local tracks: { [string]: AnimationTrack } = {}
local downed = false

local function idFor(name: string): string?
	local holder = ReplicatedStorage:FindFirstChild("NightgardenAnimationIds")
	local id = holder and holder:GetAttribute(name)
	return if type(id) == "string" and id ~= "" then id else nil
end

local function currentAnimator(): Animator?
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local found = hum and hum:FindFirstChildOfClass("Animator")
	if found ~= animator then
		animator = found
		table.clear(tracks) -- a new character: old tracks belong to the old body
	end
	return animator
end

local function track(name: string): AnimationTrack?
	local a = currentAnimator()
	if not a then
		return nil
	end
	local t = tracks[name]
	if t then
		return t
	end
	local id = idFor(name)
	if not id then
		return nil
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local ok, loaded = pcall(function()
		return a:LoadAnimation(animation)
	end)
	if not ok or not loaded then
		return nil
	end
	local info = PLAY[name]
	if info then
		loaded.Priority = info.priority
		loaded.Looped = info.loop == true
	end
	tracks[name] = loaded
	return loaded
end

-- Plays `name` once (or looped, for Block). Safe to call with anything; never errors.
function Anims.Play(name: string, fade: number?)
	local info = PLAY[name]
	local t = track(name)
	if not info or not t then
		return
	end
	local length = if t.Length > 0 then t.Length else 1
	t:Play(fade or 0.08, 1, if info.loop then 1 else length / info.seconds)
end

function Anims.Stop(name: string, fade: number?)
	local t = tracks[name]
	if t and t.IsPlaying then
		t:Stop(fade or 0.15)
	end
end

-- An attack wind-up: kind is "strike" | "finisher" | "slam" | "dash" | "ultimate".
function Anims.Attack(kind: string, comboStep: number)
	if downed then
		return
	end
	if kind == "finisher" or comboStep >= 4 then
		Anims.Play("Finisher")
	elseif kind == "slam" then
		Anims.Play("Slam")
	elseif kind == "dash" then
		Anims.Play("DashStrike")
	elseif kind == "ultimate" then
		Anims.Play("Ultimate")
	else
		Anims.Play("Punch" .. tostring(math.clamp(comboStep, 1, 3)))
	end
end

function Anims.Block(on: boolean)
	if on and not downed then
		Anims.Play("Block", 0.06)
	else
		Anims.Stop("Block", 0.1)
	end
end

function Anims.GotHit()
	if not downed then
		Anims.Play("GetHit", 0.05)
	end
end

-- Knocked down: fall, then lie still on the last frame until getting up.
function Anims.Down()
	downed = true
	Anims.Stop("Block", 0.05)
	Anims.Play("KnockedDown", 0.05)
	local t = tracks.KnockedDown
	local info = PLAY.KnockedDown
	if t and info then
		task.delay(info.seconds * 0.95, function()
			if downed and t.IsPlaying then
				t:AdjustSpeed(0)
			end
		end)
	end
end

function Anims.Up()
	downed = false
	Anims.Stop("KnockedDown", 0.1)
	Anims.Play("GetUp", 0.1)
end

-- A movement move started: "Dodge" (on the ground) | "Slide". Flips keep their spin.
function Anims.Move(kind: string, air: boolean)
	if downed or air then
		return
	end
	if kind == "Dodge" or kind == "Slide" then
		Anims.Play(kind, 0.05)
	end
end

function Anims.Reset()
	downed = false
	for _, t in pairs(tracks) do
		t:Stop(0)
	end
	table.clear(tracks)
	animator = nil
end

player.CharacterAdded:Connect(function()
	Anims.Reset()
end)

return Anims
