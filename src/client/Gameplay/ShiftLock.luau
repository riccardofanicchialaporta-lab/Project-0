--!strict
-- Shift lock (user, 2026-12-19, D-097): Shift (controller: left trigger) turns it on and off.
-- While on: (i) the mouse stays in the middle of the screen, (ii) the camera sits a little to the
-- right, (iii) the character always faces where the camera looks (RotationType CameraRelative).
-- Roblox's own shift lock is switched off (StarterPlayer.EnableMouseLockOption = false), so it
-- works for every player, whatever their Roblox settings say, and never toggles twice.
-- Start it once from GameplayClient:  require(script.Parent:WaitForChild("ShiftLock")).Start()
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local settings = UserSettings():GetService("UserGameSettings")
local OFFSET = Vector3.new(1.75, 0, 0) -- studs the camera moves right, like Roblox's own
local STEP_NAME = "NightgardenShiftLock"

local ShiftLock = {}
local on = false

local function parts(): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return character, hum, if root and root:IsA("BasePart") then root else nil
end

local function step()
	local character, hum = parts()
	if not character or not hum then
		return
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	hum.CameraOffset = OFFSET
	-- The Character Controller Library (and a normal Humanoid) turn the body to face the camera
	-- while this is CameraRelative. Not while knocked down.
	settings.RotationType = if character:GetAttribute("Downed") == true
		then Enum.RotationType.MovementRelative
		else Enum.RotationType.CameraRelative
end

function ShiftLock.Set(value: boolean)
	if value == on then
		return
	end
	on = value
	local _, hum = parts()
	if on then
		-- after the camera has moved this frame
		RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value + 1, step)
	else
		RunService:UnbindFromRenderStep(STEP_NAME)
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		settings.RotationType = Enum.RotationType.MovementRelative
		if hum then
			hum.CameraOffset = Vector3.zero
		end
	end
	player:SetAttribute("ShiftLock", on) -- for tests and other client scripts
end

function ShiftLock.IsOn(): boolean
	return on
end

function ShiftLock.Start()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or UserInputService:GetFocusedTextBox() or GuiService.MenuIsOpen then
			return
		end
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift
			or input.KeyCode == Enum.KeyCode.ButtonL2 then -- (R3 is Roblox's own zoom)
			ShiftLock.Set(not on)
		end
	end)
	-- a new body starts with shift lock still on, if it was on
	player.CharacterAdded:Connect(function()
		if on then
			on = false
			ShiftLock.Set(true)
		end
	end)
end

return ShiftLock
