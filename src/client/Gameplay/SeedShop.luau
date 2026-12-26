--!nonstrict
-- The Seed Shop window, with the real crops from the field as pictures. One card per crop: how long it
-- grows, what it sells for, how many are left, buy 1 or more. (The seeds you hold: SeedBar.)
-- Display only: the server checks every purchase (Economy.BuySeeds).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local Here = script.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local Remotes = Shared:WaitForChild("Remotes")
local BuyRemote = Remotes:WaitForChild("BuySeeds") :: RemoteEvent
local UiKit = require(Here:WaitForChild("UiKit")) :: any
local Icons = require(Here:WaitForChild("Icons")) :: any
local Sounds = require(Here:WaitForChild("Sounds")) :: any
local SeedBar = require(Here:WaitForChild("SeedBar")) :: any
local FightScreen = require(Here:WaitForChild("Combat"):WaitForChild("FightScreen")) :: any

local M = {}
local player = Players.LocalPlayer
local new, Text, rgb, INK, WHITE = UiKit.New, UiKit.Text, Color3.fromRGB, UiKit.INK, UiKit.WHITE
local ctx: any = nil
local state: any = {}

local function mmss(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end
function M.GrowText(seconds: number): string
	if seconds < 100 then
		return string.format("%d sec", seconds)
	elseif seconds < 3600 then
		return string.format("%d min", math.floor(seconds / 60 + 0.5))
	end
	return (string.gsub(string.format("%.1f h", seconds / 3600), "%.0 h", " h"))
end
M.Color = SeedBar.Color

local function lovedBy(cropId: string): boolean
	for _, pet in ipairs(state.pets or {}) do
		if pet.equipped and pet.role == "Worker" and pet.crop == cropId then
			return true
		end
	end
	return false
end

------------------------------------------------------------------------------------------
-- The shop
------------------------------------------------------------------------------------------
local CARD_W, CARD_H = 206, 336
local pop: any = nil
local timer: TextLabel
local purse: TextLabel
local purseScale: UIScale
local list: ScrollingFrame
local cards: { [string]: any } = {}
local pending: { [string]: { had: number, at: number } } = {}

local function floatUp(parent: Instance, text: string, color: Color3)
	local l = Text(parent, text, 34, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.new(1, 0, 0, 44), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = color, ZIndex = 9, TextWrapped = true }, true)
	UiKit.Tween(l, 0.9, { Position = UDim2.fromScale(0.5, 0.16) })
	task.delay(0.65, function()
		UiKit.Tween(l, 0.25, { TextTransparency = 1 })
		local edge = l:FindFirstChildOfClass("UIStroke")
		if edge then
			UiKit.Tween(edge, 0.25, { Transparency = 1 })
		end
	end)
	task.delay(1, function()
		l:Destroy()
	end)
end

local function no(card: any, words: string)
	Sounds.Play("click", 0.7)
	floatUp(card.inside, words, rgb(255, 120, 120))
	local s = card.shake
	for i, x in ipairs({ 7, -7, 5, -5, 0 }) do
		task.delay(i * 0.045, function()
			UiKit.Tween(s, 0.045, { Position = UDim2.new(0.5, x, 0.5, 0) })
		end)
	end
end

local function buy(card: any, amount: number)
	local id, crop = card.id, Config.Crops[card.id]
	if card.kind == "locked" then
		no(card, "Level " .. crop.level)
		return
	elseif card.kind == "out" then
		no(card, "Sold out")
		return
	elseif card.kind == "wait" then
		return -- the first lesson: only the lit crop
	end
	local missing = crop.seedPrice * amount - (state.coins or 0)
	if missing > 0 then
		no(card, ctx.commas(missing) .. " more Coins")
		return
	end
	pending[id] = { had = (state.seeds or {})[id] or 0, at = os.clock() }
	BuyRemote:FireServer(id, amount)
end

local function priceButton(card: any, name: string, x: number, w: number, y: number): any
	local b = new("TextButton", { Name = name, Text = "", AutoButtonColor = false, Position = UDim2.new(0, x, 1, y), Size = UDim2.fromOffset(w, 62), BackgroundColor3 = INK, ZIndex = 6 }, card.inside)
	UiKit.Round(b, 16)
	local face = new("Frame", { Name = "Face", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -10), ZIndex = 6 }, b)
	UiKit.Plate(face, UiKit.GREEN, 13)
	local count = Text(face, "", 17, { Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 7 })
	local line = new("Frame", { Position = UDim2.fromOffset(0, 21), Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, ZIndex = 7 }, face)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, line)
	local coin = UiKit.Coin(line, 26)
	coin.ZIndex = 7
	for _, c in ipairs(coin:GetDescendants()) do
		if c:IsA("GuiObject") then
			c.ZIndex = 8
		end
	end
	local price = Text(line, "", 19, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, ZIndex = 7 }, true)
	UiKit.Lively(b, 1.05)
	local out = { button = b, face = face, count = count, price = price, amount = 1 }
	b.Activated:Connect(function()
		buy(card, out.amount)
	end)
	return out
end

local function buildCard(cropId: string, order: number)
	local crop = Config.Crops[cropId]
	local color = M.Color(cropId)
	-- a plain frame, not a button: a button around the buy buttons would take their clicks
	local made, inside, rim = UiKit.Card(list, color)
	local b = new("Frame", { Name = cropId, LayoutOrder = order, Size = UDim2.fromOffset(CARD_W, CARD_H), BackgroundTransparency = 1 }, nil)
	made:FindFirstChild("Body").Parent = b
	made:Destroy()
	b.Parent = list
	local card: any = { id = cropId, button = b, inside = inside, rim = rim, shake = b:FindFirstChild("Body"), kind = "" }
	card.rays = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 128), Size = UDim2.fromOffset(350, 350), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageTransparency = 0.78 }, inside)
	local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 212), Size = UDim2.fromOffset(CARD_W - 26, 176), BackgroundTransparency = 1, ZIndex = 2 }, inside)
	card.bounce = new("UIScale", {}, holder)
	card.pic = UiKit.CropPicture(holder, { ZIndex = 2 })
	local name = Text(inside, crop.displayName, 25, { Position = UDim2.fromOffset(10, 7), Size = UDim2.new(1, -20, 0, 32), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 }, true)
	new("UITextSizeConstraint", { MaxTextSize = 28 }, name)
	UiKit.Sparkles(inside, { { 0.12, 0.3, 22 }, { 0.88, 0.45, 26 } })
	-- how long it grows and what one plant sells for
	local facts = new("Frame", { Position = UDim2.new(0, 8, 1, -104), Size = UDim2.new(1, -16, 0, 30), BackgroundColor3 = INK, BackgroundTransparency = 0.35, ZIndex = 4 }, inside)
	UiKit.Round(facts, 10)
	Icons.Make(facts, "clock", { Position = UDim2.fromOffset(4, 1), Size = UDim2.fromOffset(28, 28), ZIndex = 5 })
	Text(facts, M.GrowText(crop.growSeconds), 17, { Position = UDim2.fromOffset(34, 0), Size = UDim2.new(0.5, -34, 1, 0), ZIndex = 5 })
	Icons.Make(facts, "coin", { Position = UDim2.new(0.5, 2, 0, 1), Size = UDim2.fromOffset(28, 28), ZIndex = 5 })
	local sale = Text(facts, ctx.commas(crop.sellPrice * Config.PlantUnits(crop)), 17, { Position = UDim2.new(0.5, 33, 0, 0), Size = UDim2.new(0.5, -36, 1, 0), TextColor3 = rgb(255, 226, 96), ZIndex = 5 })
	sale.TextScaled = true
	new("UITextSizeConstraint", { MaxTextSize = 17 }, sale)
	if crop.picks then -- D-152: a plant that stays
		local tag = new("Frame", { Name = "Stays", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -106), Size = UDim2.fromOffset(CARD_W - 40, 24), BackgroundColor3 = UiKit.GREEN, ZIndex = 5 }, inside)
		UiKit.Round(tag, 12)
		new("UIStroke", { Thickness = 2.5, Color = INK }, tag)
		Text(tag, "Grows back! " .. crop.picks .. " fruits", 16, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6 }, true)
	end
	if crop.growSeconds >= 600 then -- D-156: a long one: you need not stay for it
		local tag = new("Frame", { Name = "Offline", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if crop.picks then -134 else -106), Size = UDim2.fromOffset(CARD_W - 40, 24), BackgroundColor3 = UiKit.BLUE, ZIndex = 5 }, inside)
		UiKit.Round(tag, 12)
		new("UIStroke", { Thickness = 2.5, Color = INK }, tag)
		Text(tag, "Grows offline too!", 16, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6 }, true)
	end
	card.have = Text(inside, "", 20, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 42), Size = UDim2.fromOffset(90, 26), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5 }, true)
	card.heart = Icons.Make(inside, "heart", { Position = UDim2.fromOffset(8, 40), Size = UDim2.fromOffset(34, 34), ZIndex = 5, Visible = false })
	card.one = priceButton(card, "Buy1", 6, 88, -68)
	card.more = priceButton(card, "BuyMore", 98, 84, -68)
	card.words = Text(inside, "", 26, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(1, -16, 0, 50), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true, ZIndex = 6, Visible = false }, true)
	card.sign = Icons.Make(inside, "lock", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 118), Size = UDim2.fromOffset(74, 74), ZIndex = 6, Visible = false })
	b.InputBegan:Connect(function(input) -- a tap on a locked or empty card says why
		if (card.kind == "locked" or card.kind == "out") and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			buy(card, 1)
		end
	end)
	cards[cropId] = card
end

-- a hand that shows a new player which button to press
local hand: any = nil

local function refresh()
	if not pop or not pop.root.Visible then
		return
	end
	local shop = state.shop or { items = {}, restockAt = 0 }
	local coins, level = state.coins or 0, state.level or 1
	timer.Text = mmss((shop.restockAt or 0) - workspace:GetServerTimeNow())
	purse.Text = ctx.commas(coins)
	local byCrop = {}
	for _, it in ipairs(shop.items or {}) do
		byCrop[it.crop] = it
	end
	local lesson = ctx.tutorialActive()
	for cropId, card in pairs(cards) do
		local crop, it = Config.Crops[cropId], byCrop[cropId]
		local kind = if level < crop.level then "locked" elseif lesson and cropId ~= Config.FirstCrop then "wait" elseif not it or not it.inStock then "out" else "open"
		local many = if it and it.left then math.min(5, it.left) else (if coins >= crop.seedPrice * 40 then 10 else 5)
		if kind ~= card.kind then
			card.kind = kind
			local dark = kind ~= "open"
			card.pic.image.ImageColor3 = if kind == "locked" then rgb(28, 22, 44) elseif dark then rgb(120, 116, 136) else WHITE
			card.rays.Visible = not dark
			card.rim.BackgroundColor3 = if dark then UiKit.GREY else M.Color(cropId)
			card.inside.BackgroundColor3 = card.rim.BackgroundColor3
			card.sign.Visible = kind == "locked" or kind == "out"
			Icons.Set(card.sign, if kind == "out" then "clock" else "lock")
			card.words.Visible = kind == "locked" or kind == "out"
			card.one.button.Visible, card.more.button.Visible = not card.words.Visible, not card.words.Visible
			if card.sticker then
				card.sticker:Destroy()
				card.sticker = nil
			end
		end
		card.pic.Show(cropId, nil, { zoom = 1.02 })
		if kind == "locked" then
			card.words.Text = "Level " .. crop.level
		elseif kind == "out" then
			card.words.Text = "Back in " .. timer.Text
		end
		local leftText = if kind == "open" and it.left then it.left .. " left" else ""
		if card.leftText ~= leftText or (leftText ~= "" and not card.sticker) then
			card.leftText = leftText
			if card.sticker then
				card.sticker:Destroy()
				card.sticker = nil
			end
			if leftText ~= "" then
				card.sticker = UiKit.Sticker(card.shake, leftText, UiKit.RED, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, 47), Size = UDim2.fromOffset(0, 30) })
			end
		end
		for _, b in ipairs({ card.one, card.more }) do
			local n = if b == card.one then 1 else many
			b.amount = n
			b.count.Text = "Buy " .. n
			b.price.Text = if crop.seedPrice * n >= 100000 then string.format("%dK", crop.seedPrice * n // 1000) else ctx.commas(crop.seedPrice * n)
			b.price.TextSize = if #b.price.Text > 5 then 14 else 19
			b.face.BackgroundColor3 = if kind == "open" and coins >= crop.seedPrice * n then UiKit.GREEN else UiKit.GREY
		end
		local wide = kind ~= "locked" and kind ~= "out" and many <= 1
		card.more.button.Visible = card.one.button.Visible and not wide
		card.one.button.Size = UDim2.fromOffset(if wide then 176 else 88, 62)
		local have = (state.seeds or {})[cropId] or 0
		card.have.Text = if have > 0 then "x" .. ctx.commas(have) else ""
		card.heart.Visible = kind ~= "locked" and lovedBy(cropId)
		-- the server said yes: the seeds are here
		local p = pending[cropId]
		if p and have > p.had then
			pending[cropId] = nil
			Sounds.Play("cash", 1 + math.random() * 0.1)
			floatUp(card.inside, "+" .. (have - p.had), rgb(170, 255, 130))
			card.bounce.Scale = 1.28
			UiKit.Tween(card.bounce, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
			purseScale.Scale = 1.15
			UiKit.Tween(purseScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		elseif p and os.clock() - p.at > 3 then
			pending[cropId] = nil
		end
	end
	hand.Visible = lesson
end

local function buildShop()
	pop = UiKit.Popup("SeedShop", 940, 500, UiKit.GREEN, 1.7)
	local w = pop.window
	Icons.Make(w, "seeds", { Position = UDim2.fromOffset(-30, -40), Size = UDim2.fromOffset(150, 150), Rotation = -8 })
	Text(w, "Seed Shop", 50, { Position = UDim2.fromOffset(124, 13), Size = UDim2.fromOffset(300, 60) }, true)
	local function pill(x: number, wide: number): Frame
		local f = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, x, 0, 20), Size = UDim2.fromOffset(wide, 46), BackgroundColor3 = INK, BackgroundTransparency = 0.25 }, w)
		UiKit.Round(f, 23)
		return f
	end
	local clock = pill(-268, 138)
	Icons.Make(clock, "clock", { Position = UDim2.fromOffset(-6, -5), Size = UDim2.fromOffset(56, 56) })
	timer = Text(clock, "", 28, { Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -50, 1, 0) }, true)
	local money = pill(-62, 194)
	purseScale = new("UIScale", {}, money)
	UiKit.Coin(money, 56).Position = UDim2.fromOffset(-6, -5)
	purse = Text(money, "0", 28, { Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -66, 1, 0), TextScaled = true }, true)
	new("UITextSizeConstraint", { MaxTextSize = 28 }, purse)
	UiKit.Button(w, "X", UiKit.RED, { Name = "Close", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -20, 0, 18), Size = UDim2.fromOffset(78, 84), ZIndex = 8 }, M.Close)
	list = new("ScrollingFrame", { Name = "List", Position = UDim2.fromOffset(18, 96), Size = UDim2.new(1, -36, 1, -122), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), ScrollBarThickness = 10, ScrollBarImageColor3 = WHITE }, w)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8) }, list)
	for i, id in ipairs(Config.CropOrder) do
		buildCard(id, i)
	end
	hand = Icons.Make(w, "hand", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(92, 400), Size = UDim2.fromOffset(74, 74), ZIndex = 12, Visible = false })
	pop.live.hand = function(_, t)
		if hand.Visible then
			hand.Position = UDim2.fromOffset(92, 392 + math.abs(math.sin(t * 4)) * 12)
		end
		for _, card in pairs(cards) do
			if card.kind == "open" then
				card.rays.Rotation = t * 9 % 360
			end
		end
	end
	-- a click beside the window closes it
	pop.root.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local at, size = w.AbsolutePosition, w.AbsoluteSize
			local p = input.Position
			if p.X < at.X or p.X > at.X + size.X or p.Y < at.Y or p.Y > at.Y + size.Y then
				M.Close()
			end
		end
	end)
	FightScreen.OnChange(function(fighting)
		if fighting then
			M.Close()
		end
	end)
end

function M.IsOpen(): boolean
	return pop ~= nil and pop.root.Visible
end

function M.Close()
	if M.IsOpen() then
		pop.root.Visible = false
		local s = GuiService.SelectedObject
		if s and s:IsDescendantOf(pop.root) then
			GuiService.SelectedObject = nil
		end
	end
end

function M.Open()
	if pop then
		pop.root.Visible = true
		refresh()
		if ctx.preferredInput() == "Gamepad" then
			GuiService.SelectedObject = cards[Config.FirstCrop].one.button
		end
	end
end

------------------------------------------------------------------------------------------
-- c = { gui, commas, tutorialActive, preferredInput, myLot, shopPad() }
function M.Init(c: any)
	ctx = c
	buildShop()
	SeedBar.Init({ gui = ctx.gui, preferredInput = ctx.preferredInput, myLot = ctx.myLot })
	task.spawn(function()
		while pop.root.Parent do
			if M.IsOpen() then
				refresh()
				local pad = ctx.shopPad()
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if pad and root and (root.Position - pad.Position).Magnitude > 40 then
					M.Close() -- walked away
				end
			end
			task.wait(0.5)
		end
	end)
end

function M.OnState(s: any)
	state = s
	SeedBar.OnState(s)
	refresh()
end

return M
