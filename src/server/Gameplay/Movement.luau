--!strict
-- Movement rules on top of Roblox's Character Controller Library (D-094: Avatar Settings >
-- Movement > Classic Movement). The library gives every character Sprint (Shift, 1.5x) and
-- Crouch (Ctrl). Those are not designed for Nightgarden yet, and Sprint would cancel the
-- slow-down of a thief carrying a crop, so the server turns them off on every spawn.
-- With the old Humanoid movement there is no AbilityManagerActor and this does nothing.
local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)

local Movement = {}

local SETUP_TIMEOUT = 15

local function disable(abilities: Instance, name: string)
	local ability = abilities:WaitForChild(name, SETUP_TIMEOUT)
	local state = ability and ability:WaitForChild("SyncedState", SETUP_TIMEOUT)
	if not state then
		return
	end
	-- the library fills in its own defaults while it starts, so keep it off if it flips back
	local function keepOff()
		if state:GetAttribute("Enabled") ~= false then
			state:SetAttribute("Enabled", false)
		end
	end
	state:GetAttributeChangedSignal("Enabled"):Connect(keepOff)
	keepOff()
end

local function setup(character: Model)
	local actor = character:WaitForChild("AbilityManagerActor", SETUP_TIMEOUT)
	local abilities = actor and actor:WaitForChild("Abilities", SETUP_TIMEOUT)
	if not abilities then
		return
	end
	for _, name in ipairs(Config.Movement.disabledAbilities) do
		task.spawn(disable, abilities, name)
	end
end

local function watch(player: Player)
	player.CharacterAdded:Connect(setup)
	if player.Character then
		task.spawn(setup, player.Character)
	end
end

function Movement.Start()
	Players.PlayerAdded:Connect(watch)
	for _, player in ipairs(Players:GetPlayers()) do
		watch(player)
	end
end

return Movement
