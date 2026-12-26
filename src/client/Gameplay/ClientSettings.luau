--!strict
-- Stage 24A (D-113): the player's settings as the server last sent them, for every client
-- module. The server saves and checks them (GameplayService SetSetting, PlayerDataBridge
-- normalizeSettings); this module only remembers them and applies the ones that live on
-- this device: sound volume (a SoundGroup) and bigger text (a UIScale factor).
--   ClientSettings.Get("reduceFlashing")       -> the value (or its default)
--   ClientSettings.Set("cameraShake", false)    -> shown at once, then sent to the server
--   ClientSettings.Changed:Connect(function(name, value) ... end)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local Remotes = Shared:WaitForChild("Remotes")
local SetSetting = Remotes:WaitForChild("SetSetting") :: RemoteEvent

local M = {}

-- Same names and defaults as the server (PlayerDataBridge normalizeSettings).
M.Defaults = {
	easyPull = false,
	lowEffects = false,
	duelOffers = true,
	farmInvites = true,
	keyGuide = true,
	cameraShake = true,
	reduceFlashing = false,
	largeText = false,
	soundVolume = Config.SettingsDefaultVolume.sound, -- 0 to Config.SettingsVolumeMax
	musicVolume = Config.SettingsDefaultVolume.music, -- (no music in the game yet: placeholder)
} :: { [string]: any }
M.VolumeMax = Config.SettingsVolumeMax
M.LargeTextScale = 1.15

local values: { [string]: any } = table.clone(M.Defaults)
local changed = Instance.new("BindableEvent")
M.Changed = changed.Event :: RBXScriptSignal

local effects = Instance.new("SoundGroup")
effects.Name = "NG_Effects"
effects.Parent = SoundService
local music = Instance.new("SoundGroup")
music.Name = "NG_Music"
music.Parent = SoundService
M.EffectsGroup = effects
M.MusicGroup = music

-- Studio only: with the attribute NGQuiet on Workspace a test makes no noise.
local quiet = game:GetService("RunService"):IsStudio() and workspace:GetAttribute("NGQuiet") == true
local function apply(name: string)
	if name == "soundVolume" then
		effects.Volume = if quiet then 0 else (values.soundVolume :: number) / M.VolumeMax
	elseif name == "musicVolume" then
		music.Volume = if quiet then 0 else (values.musicVolume :: number) / M.VolumeMax
	end
end
apply("soundVolume")
apply("musicVolume")

-- Every sound our scripts put in SoundService plays through the effects group.
local function claim(d: Instance)
	if d:IsA("Sound") and d.SoundGroup == nil then
		d.SoundGroup = effects
	end
end
for _, d in ipairs(SoundService:GetDescendants()) do
	claim(d)
end
SoundService.DescendantAdded:Connect(claim)

local function valid(name: string, value: any): boolean
	local default = M.Defaults[name]
	if default == nil or type(value) ~= type(default) then
		return false
	end
	if type(value) == "number" then
		return value == value and value >= 0 and value <= M.VolumeMax and math.floor(value) == value
	end
	return true
end

-- A phone or tablet (the player's fingers are the controls).
function M.Phone(): boolean
	return (game:GetService("UserInputService") :: any).PreferredInput == (Enum :: any).PreferredInput.Touch
end

-- D-155: PhoneMode turns "low effects" on by itself on a device that can't keep up. It is not saved, and
-- a player who switches it off in Settings keeps it off.
local auto, refused = false, false
function M.Auto()
	if not auto and not refused and values.lowEffects ~= true then
		auto = true
		changed:Fire("lowEffects", true)
	end
end

function M.Get(name: string): any
	if auto and name == "lowEffects" then
		return true
	end
	local v = values[name]
	if v == nil then
		return M.Defaults[name]
	end
	return v
end

local function put(name: string, value: any)
	if values[name] == value then
		return
	end
	values[name] = value
	apply(name)
	changed:Fire(name, value)
end

function M.Set(name: string, value: any)
	if not valid(name, value) then
		return
	end
	if name == "lowEffects" and value == false then
		refused = true
		if auto then
			auto = false
			changed:Fire(name, false)
		end
	end
	put(name, value)
	SetSetting:FireServer(name, value)
end

-- From each state snapshot (`s.settings`): the server's word wins.
function M.FromState(saved: any)
	if type(saved) ~= "table" then
		return
	end
	for name in pairs(M.Defaults) do
		if valid(name, saved[name]) then
			put(name, saved[name])
		end
	end
end

return M
