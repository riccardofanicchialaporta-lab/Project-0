--!nonstrict
-- Your crops as pictures: the look (Golden, Frozen ...), the size, how many and what one is worth.
-- Tap a crop to keep it: "Sell all" never sells what you keep. Sell from here when you stand at the
-- Market, else the button takes you there. Display only: the server checks and sells (Economy.SellAll).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Here = script.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local Remotes = Shared:WaitForChild("Remotes")
local UiKit = require(Here:WaitForChild("UiKit")) :: any
local Icons = require(Here:WaitForChild("Icons")) :: any
local Sounds = require(Here:WaitForChild("Sounds")) :: any
local SeedShop = require(Here:WaitForChild("SeedShop")) :: any

local M = {}
local new, Text, rgb, INK, WHITE = UiKit.New, UiKit.Text, Color3.fromRGB, UiKit.INK, UiKit.WHITE
local ZOOM = { Small = 0.95, Normal = 1.12, Large = 1.25, Giant = 1.36, Colossal = 1.45 }
local ctx: any
local panel: Frame
local list: ScrollingFrame
local grid: Frame
local empty: Frame
local total: TextLabel
local button: TextButton
local cards: { [string]: any } = {}
local items: { any } = {}
local atMarket = false

local function nearMarket(): boolean
	local c = Players.LocalPlayer.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local map = workspace:FindFirstChild("NightgardenMap")
	local square = map and map:FindFirstChild("MarketSquare")
	for _, name in ipairs({ "SellingMarket_West", "SellingMarket_East" }) do
		local stall = square and square:FindFirstChild(name)
		local pad = stall and stall:FindFirstChild("ServicePoint_Reserved")
		if root and pad and (pad.Position - root.Position).Magnitude < 14 then
			return true
		end
	end
	return false
end

local function card(item: any): any
	local color = SeedShop.Color(item.crop)
	local mutation = Config.GetMutation(item.mutation)
	local b = new("TextButton", { Name = item.key, Text = "", AutoButtonColor = false, BackgroundTransparency = 1 }, nil)
	local body = new("Frame", { Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK }, b)
	UiKit.Round(body, 18)
	local face = new("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -12), BackgroundColor3 = if mutation then mutation.tint:Lerp(INK, 0.15) else color:Lerp(INK, 0.3) }, body)
	UiKit.Round(face, 14)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(150, 150, 172)) }, face)
	local pic = UiKit.CropPicture(face, { Position = UDim2.fromOffset(6, 16), Size = UDim2.new(1, -12, 1, -44) })
	pic.Show(item.crop, if mutation then item.mutation else nil, { zoom = ZOOM[item.size] })
	local out: any = { button = b }
	out.count = Text(face, "", 19, { Position = UDim2.new(0, 0, 0, 2), Size = UDim2.new(1, -7, 0, 22), TextXAlignment = Enum.TextXAlignment.Right }, true)
	local words = {}
	if mutation then
		table.insert(words, item.mutation)
	end
	if item.size ~= "Normal" then
		table.insert(words, item.size)
	end
	local title = Text(face, if #words > 0 then table.concat(words, " ") else Config.Crops[item.crop].displayName, 15, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -20), Size = UDim2.new(1, -12, 0, 18), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = if mutation then rgb(255, 236, 130) else WHITE })
	new("UITextSizeConstraint", { MaxTextSize = 15 }, title)
	local line = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1 }, face)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, line)
	UiKit.Coin(line, 14)
	Text(line, ctx.commas(item.unitValue), 16, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2 }, true)
	out.rim = new("UIStroke", { Color = rgb(255, 92, 120), Thickness = 0 }, body)
	out.heart = Icons.Make(body, "heart", { Position = UDim2.fromOffset(-4, -4), Size = UDim2.fromOffset(36, 36), Visible = false })
	UiKit.Lively(b, 1.05)
	b.Activated:Connect(function()
		Sounds.Play("pop", if out.kept then 0.9 else 1.3, 0.3)
		Remotes.ToggleFavorite:FireServer(item.key)
	end)
	b.Parent = grid
	return out
end

local function draw()
	if not panel.Visible then
		return
	end
	local seen, worth = {}, 0
	for i, item in ipairs(items) do
		seen[item.key] = true
		local c = cards[item.key]
		if not c then
			c = card(item)
			cards[item.key] = c
		end
		c.kept = item.favorite == true
		c.button.LayoutOrder = i
		c.count.Text = "x" .. ctx.commas(item.count)
		c.heart.Visible = c.kept
		c.rim.Thickness = if c.kept then 4 else 0
		if not c.kept then
			worth += item.unitValue * item.count
		end
	end
	for key, c in pairs(cards) do
		if not seen[key] then
			c.button:Destroy()
			cards[key] = nil
		end
	end
	empty.Visible = #items == 0
	total.Text = ctx.commas(worth)
	local label = button:FindFirstChild("Label", true)
	local face = button:FindFirstChild("Face")
	label.Text = if atMarket then "Sell all" else "Go sell"
	face.BackgroundColor3 = if worth > 0 then UiKit.GREEN else UiKit.GREY
	button:SetAttribute("Can", worth > 0)
end

-- c = { sidePanel, commas }
function M.Init(c: any): Frame
	ctx = c
	panel, list = ctx.sidePanel("Inventory", "Your crops", nil, 430)
	list.Size -= UDim2.fromOffset(0, 66)
	local holder = new("Frame", { Name = "Grid", LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, list)
	holder:SetAttribute("Skip", true)
	grid = holder
	new("UIGridLayout", { CellSize = UDim2.fromOffset(110, 132), CellPadding = UDim2.fromOffset(8, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	empty = new("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 170), BackgroundTransparency = 1 }, list)
	empty:SetAttribute("Skip", true)
	Icons.Make(empty, "sprout", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(100, 100) })
	Text(empty, "Pull ripe crops on your farm!", 22, { Position = UDim2.fromOffset(0, 122), TextXAlignment = Enum.TextXAlignment.Center })
	local foot = new("Frame", { Name = "Foot", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -20), Size = UDim2.new(1, -36, 0, 58), BackgroundTransparency = 1 }, panel)
	foot:SetAttribute("Skip", true)
	UiKit.Coin(foot, 36).Position = UDim2.fromOffset(4, 11)
	total = Text(foot, "0", 28, { Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -240, 1, 0) }, true)
	local tip = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -196, 0, 0), Size = UDim2.fromOffset(150, 58), BackgroundTransparency = 1 }, foot)
	Icons.Make(tip, "heart", { Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(34, 34) })
	Text(tip, "Tap a crop\nto keep it", 16, { Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -40, 1, 0) })
	button = UiKit.Button(foot, "Sell all", UiKit.GREEN, { Name = "Sell", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(184, 58) }, function()
		if not button:GetAttribute("Can") then
			return
		end
		if atMarket then
			Remotes.SellAll:FireServer()
		else
			Remotes.Travel:FireServer("market")
		end
	end)
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		atMarket = nearMarket()
		draw()
	end)
	task.spawn(function()
		while panel.Parent do
			task.wait(0.5)
			if panel.Visible then
				local now = nearMarket()
				if now ~= atMarket then
					atMarket = now
					draw()
				end
			end
		end
	end)
	return panel
end

function M.OnState(list_: { any })
	items = list_
	draw()
end

return M
