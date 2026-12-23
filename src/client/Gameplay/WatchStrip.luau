--!strict
-- A thin strip on top while you stand at an Arena court and watch others fight: who fights, the score, the
-- time, and a button to leave. The server writes those words on the court (Combat/Arena); this only shows them.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiKit = require(script.Parent:WaitForChild("UiKit")) :: any
local Remotes = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Remotes")

local M = {}
local player = Players.LocalPlayer
local new = UiKit.New
local NEAR = 34 -- studs from the court's wall

local strip: any = nil
local function build()
	local gui = new("ScreenGui", { Name = "NG_WatchStrip", ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 5 }, player:WaitForChild("PlayerGui"))
	local bar = new("Frame", { Name = "Strip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 54), Size = UDim2.fromOffset(470, 46), BackgroundColor3 = Color3.fromRGB(38, 30, 66), BackgroundTransparency = 0.12, Visible = false }, gui)
	UiKit.Round(bar, 10)
	new("UIStroke", { Color = UiKit.WHITE, Thickness = 2, Transparency = 0.2 }, bar)
	local scale = new("UIScale", {}, bar)
	local names = UiKit.Text(bar, "", 18, { Position = UDim2.fromOffset(14, 2), Size = UDim2.new(1, -130, 0, 24), TextScaled = true })
	new("UITextSizeConstraint", { MaxTextSize = 18 }, names) -- two long names get smaller, never cut
	local info = UiKit.Text(bar, "", 14, { Position = UDim2.fromOffset(14, 24), Size = UDim2.new(1, -130, 0, 18), TextColor3 = UiKit.GOLD })
	UiKit.Button(bar, "Leave", UiKit.BLUE, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(96, 34) }, function()
		(Remotes:WaitForChild("Travel") :: RemoteEvent):FireServer("spawn")
	end)
	strip = { bar = bar, scale = scale, names = names, info = info }
end

local function court(): Instance?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or player:GetAttribute("InDuel") == true or player:GetAttribute("InFight") == true then
		return nil
	end
	local best, bestAway = nil :: Instance?, math.huge
	for _, model in ipairs(CollectionService:GetTagged("ArenaFight")) do
		local floor = model:IsA("Model") and model.PrimaryPart
		if floor and model:IsDescendantOf(workspace) and model:GetAttribute("NameA") then
			local at = floor.CFrame:PointToObjectSpace(root.Position)
			local away = math.max(math.abs(at.X) - floor.Size.X / 2, math.abs(at.Z) - floor.Size.Z / 2)
			if away < NEAR and away < bestAway and math.abs(at.Y) < 60 then
				best, bestAway = model, away
			end
		end
	end
	return best
end

local function refresh()
	local model = if workspace:FindFirstChild("NG_HatchScene") then nil else court()
	if not model then
		if strip then
			strip.bar.Visible = false
		end
		return
	end
	if not strip then
		build()
	end
	local camera = workspace.CurrentCamera
	strip.scale.Scale = math.clamp((if camera then camera.ViewportSize.X else 900) / 1000, 0.7, 1)
	-- under the row of menu buttons, whatever size it has on this screen
	local hud = player.PlayerGui:FindFirstChild("GameplayHUD")
	local menu = hud and hud:FindFirstChild("TopMenu")
	local under = if menu and menu:IsA("GuiObject") and menu.Visible then menu.AbsolutePosition.Y + menu.AbsoluteSize.Y + 8 else 54
	strip.bar.Position = UDim2.new(0.5, 0, 0, math.max(54, under))
	strip.names.Text = string.format("%s vs %s", tostring(model:GetAttribute("NameA")), tostring(model:GetAttribute("NameB")))
	strip.info.Text = string.format("Watching   %d : %d   %s", tonumber(model:GetAttribute("WinsA")) or 0, tonumber(model:GetAttribute("WinsB")) or 0, tostring(model:GetAttribute("Clock") or ""))
	strip.bar.Visible = true
end

function M.Start()
	task.spawn(function()
		while true do
			local ok, err = pcall(refresh)
			if not ok then
				warn("[WatchStrip] " .. tostring(err))
				task.wait(5)
			end
			task.wait(0.5)
		end
	end)
end

return M
