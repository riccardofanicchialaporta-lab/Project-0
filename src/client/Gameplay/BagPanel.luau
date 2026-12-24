--!nonstrict
-- The bag. On top your seeds: tap one to take it in your hand (D-137). Below your crops as pictures: the
-- look (Golden, Frozen ...), the size, how many and what one is worth. Tap a crop to keep it: "Sell all"
-- never sells what you keep. The button sells at the Sell stall on the plaza, else it brings you there.
-- Display only: the server checks and sells (Economy.SellAll).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Here = script.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local Remotes = Shared:WaitForChild("Remotes")
local UiKit = require(Here:WaitForChild("UiKit")) :: any
local Icons = require(Here:WaitForChild("Icons")) :: any
local Sounds = require(Here:WaitForChild("Sounds")) :: any
local SeedBar = require(Here:WaitForChild("SeedBar")) :: any

local M = {}
local new, Text, rgb, INK, WHITE = UiKit.New, UiKit.Text, Color3.fromRGB, UiKit.INK, UiKit.WHITE
local ZOOM = { Small = 0.95, Normal = 1.12, Large = 1.25, Giant = 1.36, Colossal = 1.45 }
local GOLDEN = rgb(255, 226, 120)
local ctx: any
local panel: Frame
local list: ScrollingFrame
local seedGrid: Frame
local seedNote: TextLabel
local grid: Frame
local cropNote: TextLabel
local total: TextLabel
local button: TextButton
local seedCards: { [string]: any } = {}
local cards: { [string]: any } = {}
local items: { any } = {}
local atMarket = false

local function nearMarket(): boolean
	local c = Players.LocalPlayer.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local map = workspace:FindFirstChild("NightgardenMap")
	local square = map and map:FindFirstChild("MarketSquare")
	for _, name in ipairs({ "SellingMarket_West", "SellingMarket_East" }) do -- the map has one of them
		local stall = square and square:FindFirstChild(name)
		local pad = stall and stall:FindFirstChild("ServicePoint_Reserved")
		if root and pad and (pad.Position - root.Position).Magnitude < 14 then
			return true
		end
	end
	return false
end

-- A quiet card with a thin edge: { button, face, edge, pic, count }
local function base(name: string, parent: Instance, color: Color3): any
	local b = new("TextButton", { Name = name, Text = "", AutoButtonColor = false, BackgroundTransparency = 1 }, nil)
	local body = new("Frame", { Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK }, b)
	UiKit.Round(body, 12)
	local face = new("Frame", { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundColor3 = UiKit.CARD:Lerp(color, 0.22) }, body)
	UiKit.Round(face, 10)
	local edge = new("UIStroke", { Color = UiKit.LINE, Thickness = 1 }, face)
	local pic = UiKit.CropPicture(face, { Position = UDim2.fromOffset(6, 12), Size = UDim2.new(1, -12, 1, -36) })
	local count = Text(face, "", 17, { Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, -7, 0, 20), TextXAlignment = Enum.TextXAlignment.Right }, true)
	UiKit.Lively(b, 1.04)
	b.Parent = parent
	return { button = b, body = body, face = face, edge = edge, pic = pic, count = count }
end

local function label(face: Instance, text: string, y: number, color: Color3?)
	local l = Text(face, text, 14, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 5, 1, y), Size = UDim2.new(1, -10, 0, 17), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = color or WHITE })
	new("UITextSizeConstraint", { MaxTextSize = 14 }, l)
end

local function seedCard(cropId: string, order: number): any
	local out = base("Seed_" .. cropId, seedGrid, SeedBar.Color(cropId))
	out.button.LayoutOrder = order
	out.pic.Show(cropId, nil, { zoom = 1.45 })
	label(out.face, Config.Crops[cropId].displayName, -3)
	out.button.Activated:Connect(function()
		if SeedBar.Held() ~= cropId then
			SeedBar.Take(cropId)
		end
		panel.Visible = false
	end)
	return out
end

local function card(item: any): any
	local mutation = Config.GetMutation(item.mutation)
	local out = base(item.key, grid, if mutation then mutation.tint else SeedBar.Color(item.crop))
	out.pic.Show(item.crop, if mutation then item.mutation else nil, { zoom = ZOOM[item.size] })
	local words = {}
	if mutation then
		table.insert(words, item.mutation)
	end
	if item.size ~= "Normal" then
		table.insert(words, item.size)
	end
	label(out.face, if #words > 0 then table.concat(words, " ") else Config.Crops[item.crop].displayName, -19, if mutation then GOLDEN else nil)
	local line = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(1, 0, 0, 17), BackgroundTransparency = 1 }, out.face)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, line)
	UiKit.Coin(line, 13)
	Text(line, ctx.commas(item.unitValue), 15, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2 }, true)
	out.heart = Icons.Make(out.body, "heart", { Position = UDim2.fromOffset(2, 0), Size = UDim2.fromOffset(28, 28), Visible = false })
	out.button.Activated:Connect(function()
		Sounds.Play("pop", if out.kept then 0.9 else 1.3, 0.3)
		Remotes.ToggleFavorite:FireServer(item.key)
	end)
	return out
end

local function draw()
	if not panel or not panel.Visible then
		return
	end
	-- seeds
	local seeds, held, any = SeedBar.Seeds(), SeedBar.Held(), false
	for i, id in ipairs(Config.CropOrder) do
		local n, c = seeds[id] or 0, seedCards[id]
		if n > 0 then
			any = true
			c = c or seedCard(id, i)
			seedCards[id] = c
			c.count.Text = "x" .. ctx.commas(n)
			c.edge.Color, c.edge.Thickness = if held == id then WHITE else UiKit.LINE, if held == id then 2 else 1
		end
		if c then
			c.button.Visible = n > 0
		end
	end
	seedNote.Text = if any then "Tap one to hold it" else "Buy some at the Seed Shop"
	-- crops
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
		c.edge.Color, c.edge.Thickness = if c.kept then UiKit.RED else UiKit.LINE, if c.kept then 2 else 1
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
	cropNote.Text = if #items > 0 then "Tap one to keep it" else "Pull ripe crops on your farm"
	total.Text = ctx.commas(worth)
	local words = button:FindFirstChild("Label", true)
	words.Text = if atMarket then "Sell all" else "Go sell"
	button:FindFirstChild("Face").BackgroundColor3 = if worth > 0 then UiKit.GREEN else UiKit.GREY
	button:SetAttribute("Can", worth > 0)
end

-- One part of the bag: a title with a few quiet words, and the cards under it.
local function section(order: number, title: string, cell: UDim2): (Frame, TextLabel)
	local head = new("Frame", { Name = title .. "Head", LayoutOrder = order, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1 }, list)
	head:SetAttribute("Skip", true)
	Text(head, title, 21, { Size = UDim2.new(0.4, 0, 1, 0) }, true)
	local note = Text(head, "", 15, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.6, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = UiKit.SOFT })
	local holder = new("Frame", { Name = title, LayoutOrder = order + 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, list)
	holder:SetAttribute("Skip", true)
	new("UIGridLayout", { CellSize = cell, CellPadding = UDim2.fromOffset(7, 7), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
	return holder, note
end

-- c = { sidePanel, commas }
function M.Init(c: any): Frame
	ctx = c
	panel, list = ctx.sidePanel("Inventory", "Bag", nil, 430)
	list.Size -= UDim2.fromOffset(0, 62)
	seedGrid, seedNote = section(1, "Seeds", UDim2.fromOffset(92, 92))
	grid, cropNote = section(3, "Crops", UDim2.fromOffset(104, 122))
	local foot = new("Frame", { Name = "Foot", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -14), Size = UDim2.new(1, -36, 0, 52), BackgroundTransparency = 1 }, panel)
	foot:SetAttribute("Skip", true)
	UiKit.Coin(foot, 30).Position = UDim2.fromOffset(4, 11)
	total = Text(foot, "0", 26, { Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -240, 1, 0) }, true)
	button = UiKit.Button(foot, "Sell all", UiKit.GREEN, { Name = "Sell", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(184, 52) }, function()
		if not button:GetAttribute("Can") then
			return
		end
		if atMarket then
			Remotes.SellAll:FireServer()
		else
			Remotes.Travel:FireServer("market")
		end
	end)
	SeedBar.OnChange(draw)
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
