--!nonstrict
-- D-130: the wooden sign at the next wild field of your own farm: its price and Level, a button to press
-- (mouse, finger) and a prompt (hold E / X). Only you see it. The server checks and takes the Coins
-- (Expansion.BuyNext); FarmView shows the field opening.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local FarmLand = require(Shared:WaitForChild("FarmLand")) :: any
local UiKit = require(script.Parent:WaitForChild("UiKit")) :: any
local Sounds = require(script.Parent:WaitForChild("Sounds")) :: any

local M = {}
local player = Players.LocalPlayer
local rgb, new, Text = Color3.fromRGB, UiKit.New, UiKit.Text
local WOOD, DARK = rgb(176, 116, 66), rgb(112, 70, 42)
local sign: any = nil
local home: CFrame? = nil

local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, props: any?): Part
	local p = new("Part", { Size = size, CFrame = cf, Color = color, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Material = Enum.Material.SmoothPlastic, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, nil)
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function build(buy: () -> ())
	local m = new("Model", { Name = "FieldSign" }, nil)
	local s = CFrame.new()
	for _, x in ipairs({ -4.6, 4.6 }) do
		part(m, Vector3.new(0.9, 9, 0.9), s * CFrame.new(x, 4.5, 0.1), DARK)
		part(m, Vector3.new(1.2, 0.5, 1.2), s * CFrame.new(x, 9.1, 0.1), rgb(120, 220, 90))
	end
	part(m, Vector3.new(10.2, 6.4, 0.5), s * CFrame.new(0, 5.3, 0), WOOD)
	for _, y in ipairs({ 2.2, 8.4 }) do
		part(m, Vector3.new(10.4, 0.45, 0.8), s * CFrame.new(0, y, 0), DARK)
	end
	local face = part(m, Vector3.new(9.2, 5.6, 0.1), s * CFrame.new(0, 5.3, -0.28), rgb(96, 58, 36), { CanQuery = true })
	local gui = new("SurfaceGui", { Name = "FieldSign", Adornee = face, Face = Enum.NormalId.Front, LightInfluence = 0.15, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(552, 336), MaxDistance = 150, ResetOnSpawn = false, Active = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	local out: any = { model = m, gui = gui }
	out.title = Text(gui, "", 50, { Position = UDim2.fromOffset(10, 14), Size = UDim2.new(1, -20, 0, 64), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = rgb(150, 255, 110) }, true)
	out.gain = Text(gui, "", 38, { Position = UDim2.fromOffset(10, 84), Size = UDim2.new(1, -20, 0, 48), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center })
	local b = new("TextButton", { Name = "Buy", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(410, 144), BackgroundColor3 = UiKit.INK }, gui)
	UiKit.Round(b, 22)
	out.face = new("Frame", { Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -14), BackgroundColor3 = UiKit.GREEN }, b)
	UiKit.Round(out.face, 18)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(214, 214, 222)) }, out.face)
	local line = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, out.face)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 16), SortOrder = Enum.SortOrder.LayoutOrder }, line)
	out.coin = UiKit.Coin(line, 62)
	out.price = Text(line, "", 60, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2 }, true)
	UiKit.Lively(b, 1.05)
	b.Activated:Connect(buy)
	local spot = part(m, Vector3.one, s * CFrame.new(0, 4.5, -4.5), rgb(255, 255, 255), { Transparency = 1 })
	out.prompt = new("ProximityPrompt", { Name = "OpenField", ActionText = "Open the field", HoldDuration = 0.45, MaxActivationDistance = 11, RequiresLineOfSight = false }, spot)
	out.prompt.Triggered:Connect(buy)
	m.WorldPivot = CFrame.new()
	return out
end

local state: any = {}
local remote: RemoteEvent
local function buy()
	local e = state.nextExpansion
	if e then
		if state.level < e.level or state.coins < e.coins then
			Sounds.Play("click", 0.7)
		end
		remote:FireServer(e.tier) -- says why not, too
	end
end

local function lotOf(): Instance?
	local map = Workspace:FindFirstChild("NightgardenMap")
	local d = map and map:FindFirstChild("CropFarmDistrict")
	local id = player:GetAttribute("CropPlotId")
	for _, lot in ipairs(d and d:GetChildren() or {}) do
		if id ~= nil and lot:GetAttribute("PlotId") == id then
			return lot
		end
	end
	return nil
end

function M.Refresh()
	local e, lot = state.nextExpansion, lotOf()
	if not e or not lot or not FarmLand.Frame(lot) then
		if sign then
			sign.model.Parent = nil
			sign.gui.Enabled = false
		end
		return
	end
	sign = sign or build(buy)
	local x, z = FarmLand.BedCentre(e.bed)
	local side = if x < 0 then -1 else 1
	-- beside the path at the front corner of the field, turned to whoever comes from the gate
	home = FarmLand.World(lot, side * 12.6, z - 9, -FarmLand.top + 0.1) * CFrame.Angles(0, side * math.rad(38), 0)
	sign.model:PivotTo(home)
	sign.model.Parent = Workspace.CurrentCamera
	sign.gui.Enabled = true
	local levelOk, coinsOk = state.level >= e.level, state.coins >= e.coins
	sign.title.Text = "OPEN " .. string.upper(e.name)
	sign.gain.Text = if levelOk then string.format("+%d plants", e.addedTiles) else "Needs Level " .. e.level
	sign.gain.TextColor3 = if levelOk then rgb(255, 255, 255) else rgb(255, 196, 90)
	sign.price.Text = Config.Commas(e.coins)
	sign.face.BackgroundColor3 = if not levelOk then rgb(120, 124, 148) elseif coinsOk then rgb(58, 200, 84) else rgb(214, 70, 72)
	sign.prompt.ObjectText = if levelOk then Config.Commas(e.coins) .. " Coins" else "Needs Level " .. e.level
	sign.can = levelOk and coinsOk
end

function M.Start()
	local remotes = Shared:WaitForChild("Remotes")
	remote = remotes:WaitForChild("Land") :: RemoteEvent
	local last = ""
	remotes:WaitForChild("State").OnClientEvent:Connect(function(s)
		if type(s) == "table" then
			state = { level = s.level or 1, coins = s.coins or 0, nextExpansion = s.nextExpansion }
			local e = s.nextExpansion
			local key = string.format("%s|%s|%s|%s", tostring(e and e.tier), tostring(e and state.level >= e.level), tostring(e and state.coins >= e.coins), tostring(player:GetAttribute("CropPlotId")))
			if key ~= last then
				M.Refresh()
				if sign or not e then -- not shown yet (the farm is still loading): try again with the next state
					last = key
				end
			end
		end
	end)
	-- a sign you can pay jumps a little, so you see it
	RunService.Heartbeat:Connect(function()
		if sign and home and sign.can and sign.model.Parent then
			local beat = os.clock() % 2.4
			local up = if beat < 0.35 then math.sin(beat / 0.35 * math.pi) * 0.9 else 0
			if up > 0 or sign.up then
				sign.model:PivotTo(home * CFrame.new(0, up, 0))
				sign.up = up > 0
			end
		end
	end)
end

return M
