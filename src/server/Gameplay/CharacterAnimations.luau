--!strict
-- Character animations, server side (D-098). Looks only: nothing here changes gameplay.
--   1. Works out one playable id per animation name (AnimationIds, or in Studio a preview of
--      the saved clip) and shares them in ReplicatedStorage.NightgardenAnimationIds (attributes).
--   2. Puts our walk/run/jump/... ids into every character's default "Animate" script, in
--      place of Roblox's defaults and the player's own avatar pack, so everyone moves alike.
-- Fighting animations are played by the client module CharacterAnims.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Gameplay = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Ids = require(Gameplay:WaitForChild("AnimationIds")) :: { [string]: string }

local CharacterAnimations = {}

-- Animate script value name -> our animation name
local ANIMATE: { [string]: string } = {
	idle = "Idle",
	walk = "Walk",
	run = "Run",
	jump = "Jump",
	fall = "Fall",
	climb = "Climb",
	swim = "Swim",
	swimidle = "SwimIdle",
}

local resolved: { [string]: string } = {}

local function resolve()
	local clips = ServerStorage:FindFirstChild("NightgardenAnimations")
	local studio = RunService:IsStudio()
	local provider = game:GetService("KeyframeSequenceProvider")
	for name, id in pairs(Ids) do
		if type(id) == "string" and string.match(id, "^rbxassetid://%d+$") then
			resolved[name] = id
		elseif studio and clips then
			local clip = clips:FindFirstChild(name)
			if clip and clip:IsA("KeyframeSequence") then
				local ok, temp = pcall(function()
					return provider:RegisterKeyframeSequence(clip)
				end)
				if ok and type(temp) == "string" then
					resolved[name] = temp -- Studio-only preview id
				end
			end
		end
	end
end

local function share()
	local holder = ReplicatedStorage:FindFirstChild("NightgardenAnimationIds")
	if not holder then
		holder = Instance.new("Configuration")
		holder.Name = "NightgardenAnimationIds"
		holder.Parent = ReplicatedStorage
	end
	for name, id in pairs(resolved) do
		holder:SetAttribute(name, id)
	end
end

local function applyAnimate(character: Model)
	local animate = character:WaitForChild("Animate", 10)
	if not animate then
		return
	end
	for valueName, ourName in pairs(ANIMATE) do
		local id = resolved[ourName]
		local holder = animate:FindFirstChild(valueName)
		if id and holder then
			local first: Animation? = nil
			for _, child in ipairs(holder:GetChildren()) do
				if child:IsA("Animation") then
					if first then
						child:Destroy() -- one animation per set: no random second idle
					else
						first = child
					end
				end
			end
			if first then
				first.AnimationId = id
			else
				local made = Instance.new("Animation")
				made.Name = "Animation1"
				made.AnimationId = id
				made.Parent = holder
			end
		end
	end
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character)
		applyAnimate(character)
	end)
	-- the avatar's own animation pack can arrive a moment later: put ours back on top
	player.CharacterAppearanceLoaded:Connect(function(character)
		applyAnimate(character)
	end)
	if player.Character then
		task.spawn(applyAnimate, player.Character)
	end
end

function CharacterAnimations.Start()
	resolve()
	share()
	Players.PlayerAdded:Connect(watch)
	for _, player in ipairs(Players:GetPlayers()) do
		watch(player)
	end
end

-- For tests: the id each name plays with now ("" if none).
function CharacterAnimations.Resolved(): { [string]: string }
	return table.clone(resolved)
end

return CharacterAnimations
