--!strict
-- Shift lock (user, 2026-12-19, D-097): Shift turns it on and off.
-- While on: (i) the mouse stays in the middle of the screen, (ii) the camera sits a little to the
-- right, (iii) the character always faces where the camera looks.
-- Roblox's own shift lock is switched off (StarterPlayer.EnableMouseLockOption = false), so it
-- works for every player, whatever their Roblox settings say, and never toggles twice.
-- Start it once from GameplayClient:  require(script.Parent:WaitForChild("ShiftLock")).Start()
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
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
	local character, hum, root = parts()
	if not character or not hum or not root then
		return
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	hum.CameraOffset = OFFSET
	local camera = workspace.CurrentCamera
	local look = camera and camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if not look or look.Magnitude < 0.01 or root.Anchored or character:GetAttribute("Downed") == true then
		return
	end
	look = look.Unit
	local manager = character:FindFirstChildOfClass("ControllerManager")
	if manager then
		manager.FacingDirection = look -- the Character Controller Library turns the body
	else
		hum.AutoRotate = false
		root.CFrame = CFrame.lookAt(root.Position, root.Position + look)
	end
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
		if hum then
			hum.CameraOffset = Vector3.zero
			hum.AutoRotate = true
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
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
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
