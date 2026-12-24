--!nonstrict
-- D-122, D-123: the big window with three tabs (the user's approved "seventh look").
--   Eggs   the 12 eggs. Point at one: it wobbles, opens, and shows its rarest pet and the chance.
--   Pets   your own pets, and the list of every egg (black shapes for pets not found yet).
--   Season the 30 levels of the season (SeasonPage).
--   Shop   packs, looks, pets (cards that turn through them) and the fifth pet slot (ShopPage).
-- Display only: the server checks every hatch, purchase and pet action.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local Here = script.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local Remotes = Shared:WaitForChild("Remotes")
local PetAction = Remotes:WaitForChild("PetAction") :: RemoteEvent
local StoreRemote = Remotes:WaitForChild("Store") :: RemoteEvent
local UiKit = require(Here:WaitForChild("UiKit"))
local PetAttacks = require(Shared:WaitForChild("PetAttacks")) :: any
local Sounds = require(Here:WaitForChild("Sounds"))
local ClientSettings = require(Here:WaitForChild("ClientSettings"))
local Icons = require(Here:WaitForChild("Icons")) :: any
local EggLooks = require(Here:WaitForChild("Looks"):WaitForChild("EggLooks"))
local ShopPage = require(Here:WaitForChild("ShopPage")) :: any
local SeasonPage = require(Here:WaitForChild("SeasonPage")) :: any
local ShopMoments = require(Here:WaitForChild("ShopMoments"))

local player = Players.LocalPlayer
local M = {}
local new, Text, Button, Card = UiKit.New, UiKit.Text, UiKit.Button, UiKit.Card
local rgb, WHITE, INK = Color3.fromRGB, UiKit.WHITE, UiKit.INK

local ctx: any = nil
local state: any = nil
local gui: ScreenGui
local root: Frame
local window: Frame
local floor: Frame -- the coloured inside
local pageHolder: Frame
local foot: Frame
local footScale: UIScale
local purseScale: UIScale
local purse: TextLabel
local tabs: { [string]: TextButton } = {}
local scale: UIScale
local HEAD = 76 -- the coloured strip with the pages, the Coins and the X
local W, H, SMALL = 1400, 880, false
local tab = "Eggs"
local view = "mine" -- in Pets: "mine" or an egg id
local picked: any = nil -- in Pets: a pet id or a species
local picking: string? = nil -- in Shop: "FighterRare", "HarvesterEpic", ...
local TABS = {
	{ id = "Eggs", color = rgb(255, 98, 56), floor = rgb(255, 160, 44) },
	{ id = "Pets", color = rgb(36, 196, 92), floor = rgb(52, 128, 246) },
	{ id = "Season", color = rgb(16, 178, 170), floor = rgb(24, 146, 164) },
	{ id = "Shop", color = rgb(152, 92, 250), floor = rgb(142, 70, 240) },
}
-- the window takes the colour of the egg you point at
local EGG_COLOR = {
	MeadowEgg = rgb(116, 196, 62), DuskEgg = rgb(255, 104, 74), ThicketEgg = rgb(38, 168, 92), TideEgg = rgb(28, 160, 236), StormEgg = rgb(92, 116, 214), FrostEgg = rgb(92, 196, 250),
	CinderEgg = rgb(248, 84, 36), HollowEgg = rgb(128, 94, 214), CrystalEgg = rgb(226, 100, 226), RuinEgg = rgb(232, 176, 60), EclipseEgg = rgb(255, 136, 32), MoonfallEgg = rgb(96, 120, 244),
}

local live: { [any]: (number, number) -> () } = {} -- run every frame while the window is open
local refresh: { [any]: () -> () } = {} -- run after each state
local built = ""

local function low(): boolean
	return ClientSettings.Get("lowEffects") == true
end
local function flood(c: Color3)
	UiKit.Tween(floor, 0.35, { BackgroundColor3 = c })
end
local function petName(id: string): string
	local def = Config.GetPet(id)
	return if def then def.name else id
end
local function eggName(id: string): string
	return (string.gsub(Config.Eggs[id].name, " Egg$", ""))
end
local function found(id: string): boolean
	local g = state and type(state.social) == "table" and state.social.guide
	return type(g) == "table" and type(g.pets) == "table" and g.pets[id] ~= nil and g.pets[id] ~= false
end
local function level(): number
	return tonumber(state and state.level) or 0
end
local function coins(): number
	return tonumber(state and state.coins) or 0
end
local function charge(): number
	return tonumber(player:GetAttribute("FightLuck")) or 0
end
local function luck(): number
	return Config.LuckOf(level(), charge())
end
local function percent(p: number): string
	if p >= 9.95 then
		return string.format("%.0f%%", p)
	end
	if p < 0.995 then -- small chances with two decimals: 0.05% must not read as 0.1%
		return string.format("%.2f%%", p)
	end
	return (string.gsub(string.format("%.1f%%", p), "%.0%%", "%%"))
end
local function wipe()
	table.clear(live)
	table.clear(refresh)
	UiKit.ClearQueue()
	pageHolder:ClearAllChildren()
	for _, c in ipairs(foot:GetChildren()) do
		if c ~= footScale then
			c:Destroy()
		end
	end
end
local function scroller(parent: Instance, props: any): ScrollingFrame
	local s = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 12, ScrollBarImageColor3 = WHITE, ScrollBarImageTransparency = 0.15, CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.WhenScrollable }, nil)
	for k, v in pairs(props) do
		s[k] = v
	end
	s.Parent = parent
	return s
end
-- a picture only exists while its cell can be seen (a full collection has 300 pets)
local function whenSeen(cell: GuiObject, list: ScrollingFrame, show: () -> (), hide: () -> ())
	local on = false
	local function look()
		if not cell.Parent then
			return
		end
		local a, size = cell.AbsolutePosition, cell.AbsoluteSize
		local b, room = list.AbsolutePosition, list.AbsoluteSize
		local seen = a.X + size.X > b.X - 60 and a.X < b.X + room.X + 60 and a.Y + size.Y > b.Y - 60 and a.Y < b.Y + room.Y + 60 and size.X > 0
		if seen ~= on then
			on = seen;
			(if seen then show else hide)()
		end
	end
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(look)
	cell:GetPropertyChangedSignal("AbsolutePosition"):Connect(look)
	task.defer(look)
	task.delay(0.2, look)
end

------------------------------------------------------------------------------------------
-- The bottom line: the Fight Luck bar and the collection
------------------------------------------------------------------------------------------
local function buildFoot()
	local barW = if SMALL then 380 else 470
	local luckBox = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, barW + 90, 1, 0) }, foot)
	Icons.Make(luckBox, "luck", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 34, 0.5, 0), Size = UDim2.fromOffset(62, 62) })
	local title = Text(luckBox, "", 28, { Position = UDim2.fromOffset(76, 0), TextColor3 = rgb(255, 224, 96), Size = UDim2.new(0, barW, 0, 32) }, true)
	local back = new("Frame", { Position = UDim2.fromOffset(76, 36), Size = UDim2.fromOffset(barW, 30), BackgroundColor3 = INK }, luckBox)
	UiKit.Round(back, 15)
	local inner = new("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1 }, back)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = rgb(255, 130, 40) }, inner)
	UiKit.Round(fill, 11)
	new("UIGradient", { Color = ColorSequence.new(rgb(255, 255, 255), rgb(255, 230, 120)) }, fill)
	local words = Text(back, "", 18, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
	local function show()
		local c, now, top = charge(), luck(), Config.MaxLuck(level())
		title.Text = string.format("Egg luck x%.1f", now)
		words.Text = if c >= Config.FightLuck.full then "Full! Open an egg now" else string.format("Fight to fill it. Full bar: x%.1f", top)
		UiKit.Tween(fill, 0.4, { Size = UDim2.fromScale(math.clamp(c / Config.FightLuck.full, 0, 1), 1) })
	end
	show()
	refresh.luck = show
	local total, have = 0, 0
	local count = new("Frame", { Visible = not (tab == "Pets" and view == "mine"), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 8), Size = UDim2.fromOffset(if SMALL then 260 else 440, 54), BackgroundColor3 = INK }, foot)
	UiKit.Round(count, 27)
	local cin = new("Frame", { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundTransparency = 1 }, count)
	local cfill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = UiKit.GOLD }, cin)
	UiKit.Round(cfill, 20)
	local cwords = Text(count, "", 22, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 }, true)
	refresh.count = function()
		total, have = 0, 0
		for id in pairs(Config.Pets) do
			total += 1
			have += if found(id) then 1 else 0
		end
		cwords.Text = string.format("%d of %d pets", have, total)
		cfill.Size = UDim2.fromScale(math.max(0.07, have / math.max(1, total)), 1)
	end
	refresh.count()
end

------------------------------------------------------------------------------------------
-- Eggs
------------------------------------------------------------------------------------------
local focus: any = nil -- the egg card under the mouse, finger or controller
local eggCards: { any } = {}
local function setFocus(card: any?)
	if focus == card then
		return
	end
	if focus then
		focus.Rest()
	end
	focus = card
	for _, c in ipairs(eggCards) do
		c.Dim(card ~= nil and c ~= card)
	end
	if card then
		card.Wake()
		flood(EGG_COLOR[card.id])
	else
		flood(TABS[1].floor)
	end
end

local function eggCard(list: ScrollingFrame, id: string, order: number, w: number, h: number)
	local egg = Config.Eggs[id]
	local rarest = egg.odds[1]
	for _, o in ipairs(egg.odds) do
		if o.weight <= rarest.weight then
			rarest = o
		end
	end
	local best = Config.GetPet(rarest.pet)
	local color = EGG_COLOR[id]
	local b, inside, rim = Card(list, color, { LayoutOrder = order, Size = UDim2.fromOffset(w, h), Name = id, ClipsDescendants = false })
	inside.BackgroundColor3 = color:Lerp(INK, 0.55)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(110, 110, 130)) }, inside)
	local rays = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, h * 1.25, 0, h * 1.25), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageColor3 = color:Lerp(WHITE, 0.4), ImageTransparency = 0.72 }, inside)
	local top0, less = if SMALL then 22 else h * 0.13, if SMALL then 96 else h * 0.27
	local pic = UiKit.Picture(inside, { Position = UDim2.new(0, 0, 0, top0), Size = UDim2.new(1, 0, 1, -less), ZIndex = 2 })
	pic.Aim(0.35, 1.14, 0.9)
	local petPic = UiKit.Picture(inside, { Position = UDim2.new(0, 0, 0, top0), Size = UDim2.new(1, 0, 1, -less), ZIndex = 3, Visible = false })
	petPic.Aim(0.45, 0.98, 0.6)
	local title = Text(inside, eggName(id), 34, { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -24, 0, 40), ZIndex = 5 }, true)
	title.TextScaled = true
	new("UITextSizeConstraint", { MaxTextSize = if SMALL then 27 else 34 }, title)
	local sub = Text(inside, "", if SMALL then 18 else 21, { Position = UDim2.fromOffset(15, if SMALL then 42 else 50), Size = UDim2.new(1, -24, 0, 26), ZIndex = 5 })
	local chance = Text(inside, "", if SMALL then 46 else 66, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -112), Size = UDim2.new(1, 0, 0, 70), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6, Visible = false }, true)
	local chanceSub = Text(inside, "", 19, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -90), Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6, Visible = false })
	-- one dot for every pet of this egg: lit when you have found it
	local dots = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -74), Size = UDim2.new(1, -28, 0, 10), BackgroundTransparency = 1, ZIndex = 6 }, inside)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), HorizontalFlex = Enum.UIFlexAlignment.Fill, SortOrder = Enum.SortOrder.LayoutOrder }, dots)
	local lights = {}
	for i, o in ipairs(egg.odds) do
		local d = new("Frame", { LayoutOrder = i, Size = UDim2.new(0, 10, 1, 0), BackgroundColor3 = INK, ZIndex = 6 }, dots)
		UiKit.Round(d, 5)
		lights[o.pet] = d
	end
	local veil = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 1, ZIndex = 9 }, rim)
	UiKit.Round(veil, 21)
	local sticker: Frame? = nil
	local buy: TextButton? = nil
	local kind = ""

	local card: any = { id = id, button = b, since = 0 }
	local function state_()
		local n = 0
		for pet, d in pairs(lights) do
			local has = found(pet)
			n += if has then 1 else 0
			d.BackgroundColor3 = if has then rgb(255, 214, 70) else INK
		end
		local missing = #egg.odds - n
		local text = if n == 0 then "" elseif missing == 0 then "All found" else string.format("%d missing", missing)
		if sticker then
			sticker:Destroy()
			sticker = nil
		end
		if text ~= "" then
			sticker = UiKit.Sticker(b:FindFirstChild("Body") :: any, text, if missing == 0 then UiKit.GOLD else UiKit.RED, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 8, 0, -12) })
		end
		local levelOk, coinsOk = level() >= egg.level, coins() >= egg.price
		local now = tostring(levelOk) .. tostring(coinsOk)
		if now ~= kind then
			kind = now
			if buy then
				buy:Destroy()
			end
			buy = Button(inside, if levelOk then ctx.commas(egg.price) else "Level " .. egg.level, if levelOk and coinsOk then UiKit.GREEN else UiKit.GREY, { Name = "Hatch", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.fromOffset(w - 40, 62), ZIndex = 7 }, function()
				if levelOk and coinsOk then
					Sounds.Play("cash")
				end
				PetAction:FireServer("hatch", id) -- a grey button still asks: the server says what is missing
			end, if levelOk then "coin" else nil)
			for _, i in ipairs(buy:GetDescendants()) do
				if i:IsA("GuiObject") then
					i.ZIndex = 8
				end
			end
		end
		if focus ~= card then
			title.Text = eggName(id)
			sub.Text = "Up to " .. best.rarity
			sub.TextColor3 = ctx.rarityColor(best.rarity):Lerp(WHITE, 0.25)
		end
	end
	card.Refresh = state_
	-- the parts of the shell that fly off when it opens
	local top: { { p: BasePart, at: CFrame, dir: Vector3 } } = {}
	local model: Model? = nil
	pic.onModel = function(m: Model)
		model = m
		table.clear(top)
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then
				local r = p:GetAttribute("Ring")
				if (r and r >= 5) or (not r and p.Position.Y > 6.1) then
					table.insert(top, { p = p, at = m:GetPivot():ToObjectSpace(p.CFrame), dir = Vector3.new(p.Position.X * 0.9, 3 + p.Position.Y * 0.35, p.Position.Z * 0.9) })
				end
			end
		end
	end
	whenSeen(b, list, function()
		pic.Show("egg", id, { level = if low() then 1 else 2, done = pic.onModel })
	end, function()
		pic.Clear()
		petPic.Clear()
		model = nil
		table.clear(top)
	end)
	local opened = false
	function card.Wake()
		card.since = os.clock()
		opened = false
		petPic.Show("pet", rarest.pet, { level = if low() then 1 else 2 })
		UiKit.Tween(UiKit.ScaleOf(b), 0.18, { Scale = 1.05 }, Enum.EasingStyle.Back)
		b.ZIndex = 5
		live[card] = function(_, t)
			local on = os.clock() - card.since
			rays.Rotation = t * 16 % 360
			if not model then
				return
			end
			if on < 0.6 then -- it wobbles, harder and harder
				local a = math.sin(on * 34) * 0.05 * (1 + on * 5)
				model:PivotTo(CFrame.Angles(0, 0, a) * CFrame.new(0, math.abs(math.sin(on * 17)) * 0.35 * on, 0))
				if not card.knock or on - card.knock > 0.18 or on < card.knock then
					card.knock = on
					Sounds.Play("crack2", 1.3 + on, 0.12 + on * 0.2)
				end
				return
			end
			if not opened then -- and opens
				opened = true
				model:PivotTo(CFrame.identity)
				Sounds.Play("crack1", 1.1, 0.5)
				Sounds.Play("sparkle", 1.2, 0.3)
				petPic.frame.Visible = true
				rays.ImageTransparency = 0.35
				title.Text = best.name
				sub.Text = best.rarity
				sub.TextColor3 = ctx.rarityColor(best.rarity):Lerp(WHITE, 0.15)
				local now = luck()
				local real = 0
				for _, o in ipairs(Config.EggOddsWithLuck(egg, now)) do
					if o.pet == rarest.pet then
						real = o.chance * 100
					end
				end
				chance.Text = percent(real)
				chanceSub.Text = if now > 1 then string.format("with your x%.1f luck", now) else "chance to hatch"
				chance.Visible, chanceSub.Visible = true, true
				local s = chance:FindFirstChildOfClass("UIScale") or new("UIScale", {}, chance)
				s.Scale = 2
				UiKit.Tween(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			end
			local fly = math.min(1, (on - 0.6) / 0.45)
			for _, x in ipairs(top) do
				if fly < 1 then
					x.p.CFrame = model:GetPivot() * (x.at + x.dir * fly * 1.6) * CFrame.Angles(fly * x.dir.X, 0, fly * x.dir.Z)
					x.p.Transparency = fly
				elseif x.p.Transparency < 1 then
					x.p.Transparency = 1
				end
			end
			local rise = 1 - (1 - math.min(1, (on - 0.6) / 0.5)) ^ 3
			petPic.Pose(t, if on < 2.4 then 0.8 else 0.25, CFrame.new(0, -2.6 + rise * 4.1, 0) * CFrame.Angles(0, math.sin(on * 1.2) * 0.35, 0))
		end
	end
	function card.Rest()
		live[card] = nil
		b.ZIndex = 1
		UiKit.Tween(UiKit.ScaleOf(b), 0.15, { Scale = 1 })
		rays.ImageTransparency = 0.72
		chance.Visible, chanceSub.Visible, petPic.frame.Visible = false, false, false
		if model then
			model:PivotTo(CFrame.identity)
			for _, x in ipairs(top) do
				x.p.Transparency = 0
				x.p.CFrame = model:GetPivot() * x.at
			end
		end
		title.Text = eggName(id)
		sub.Text = "Up to " .. best.rarity
		sub.TextColor3 = ctx.rarityColor(best.rarity):Lerp(WHITE, 0.25)
	end
	function card.Dim(on: boolean)
		UiKit.Tween(veil, 0.2, { BackgroundTransparency = if on then 0.45 else 1 })
	end
	b.MouseEnter:Connect(function()
		if ctx.preferredInput() ~= "Touch" then
			setFocus(card)
		end
	end)
	b.MouseLeave:Connect(function()
		if focus == card and ctx.preferredInput() ~= "Touch" then
			setFocus(nil)
		end
	end)
	b.SelectionGained:Connect(function()
		setFocus(card)
	end)
	b.Activated:Connect(function() -- a finger has no hover: a tap opens the egg, one more closes it
		if ctx.preferredInput() == "Touch" then
			setFocus(if focus == card then nil else card)
		end
	end)
	state_()
	return card
end

-- every chance, before anyone pays (Coins)
local function chances()
	local old = root:FindFirstChild("Chances")
	if old then
		old:Destroy()
		return
	end
	local now = luck()
	local back = new("TextButton", { Name = "Chances", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.35, Text = "", AutoButtonColor = false, ZIndex = 30 }, root)
	local box = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(780, math.min(H - 60, 700)), BackgroundColor3 = rgb(62, 42, 112), ZIndex = 31 }, back)
	new("UIScale", { Scale = scale.Scale }, box)
	UiKit.Round(box, 26)
	new("UIStroke", { Thickness = 6, Color = WHITE }, box)
	Text(box, "Chances", 36, { Position = UDim2.fromOffset(28, 16), ZIndex = 32 }, true)
	Text(box, string.format("Your luck now: x%.1f. Luck comes from fighting and is never sold.", now), 21, { Position = UDim2.fromOffset(28, 62), ZIndex = 32 })
	local list = scroller(box, { Position = UDim2.fromOffset(28, 104), Size = UDim2.new(1, -46, 1, -126), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 32 })
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local n = 0
	local function line(a: string, c: Color3?, big: boolean?)
		n += 1
		Text(list, a, if big then 25 else 20, { LayoutOrder = n, Size = UDim2.new(1, -16, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextColor3 = c or WHITE, ZIndex = 33 }, big)
	end
	local kind = Config.Punches.tiers[Config.PunchTier(level())].name
	local many = Config.PunchCount(charge())
	line(string.format("Your punches: %d x %s. Each one has a %s chance to be a Lucky Punch (+%.1f luck).", many, kind, percent(Config.LuckyChance(level()) * 100), Config.Punches.luckyLuck), rgb(255, 226, 96))
	line("Special looks (any egg)", UiKit.GOLD, true)
	for _, o in ipairs(Config.VariantOdds(now)) do
		local v = Config.GetVariant(o.id)
		if o.id ~= "Normal" then
			line(string.format("%s  %s   +%d%% farm work", v.name, percent(o.chance * 100):gsub("^0%.00%%$", "under 0.01%%"), math.floor(v.boost * 100 + 0.5)), v.color)
		end
	end
	line(string.format("Huge  %s   +%d%% farm work", percent(Config.HugeChance(now) * 100), math.floor(Config.PetVariants.huge.boost * 100 + 0.5)))
	line(string.format("In a fight all of this counts at most +%d%%.", math.floor(Config.PetVariants.fightCap * 100 + 0.5)))
	for _, id in ipairs(Config.EggOrder) do
		line(Config.Eggs[id].name, EGG_COLOR[id]:Lerp(WHITE, 0.3), true)
		local words = {}
		for _, o in ipairs(Config.EggOddsWithLuck(Config.Eggs[id], now)) do
			table.insert(words, petName(o.pet) .. " " .. percent(o.chance * 100))
		end
		line(table.concat(words, "  ·  "))
	end
	local x = Button(box, "X", UiKit.RED, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 14, 0, -14), Size = UDim2.fromOffset(66, 66), ZIndex = 34 }, function()
		back:Destroy()
	end)
	for _, i in ipairs(x:GetDescendants()) do
		if i:IsA("GuiObject") then
			i.ZIndex = 35
		end
	end
	back.Activated:Connect(function()
		back:Destroy()
	end)
	if ctx.preferredInput() == "Gamepad" then
		GuiService.SelectedObject = x
	end
end

local function pageEggs()
	table.clear(eggCards)
	focus = nil
	local h = pageHolder.Size.Y.Offset - 8
	local room = pageHolder.Size.X.Offset
	local gap = 14
	local w = math.floor((room - gap * 3 - 10) / 4)
	w = math.clamp(w, 230, 330)
	local list = scroller(pageHolder, { Name = "Eggs", Position = UDim2.fromOffset(-16, -26), Size = UDim2.new(1, 32, 1, 40), ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X })
	new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 26), PaddingTop = UDim.new(0, 28) }, list)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	for i, id in ipairs(Config.EggOrder) do
		local c = eggCard(list, id, i, w, h - 12)
		table.insert(eggCards, c)
		refresh[c] = c.Refresh
	end
	-- the mouse wheel moves the row sideways
	list.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			list.CanvasPosition += Vector2.new(-input.Position.Z * 160 * scale.Scale, 0)
		end
	end)
	local q = Button(foot, "Chances", rgb(120, 84, 230), { Position = UDim2.fromOffset(if SMALL then 480 else 590, 6), Size = UDim2.fromOffset(170, if SMALL then 68 else 58) }, chances)
	q.Name = "ChancesButton"
	ctx.lesson("luck") -- "Fight first. Better pets!"
end

------------------------------------------------------------------------------------------
-- The big card on the right: one pet, what it does, what you can do with it
------------------------------------------------------------------------------------------
-- spec = { species, black, variant, huge, title, tag, lines = { {text, color} }, buttons = { {text, color, fn, icon, small} } }
local detail: any = nil
local function showDetail(parent: Frame, w: number, h: number, spec: any)
	local def = Config.GetPet(spec.species)
	local color = if spec.black then rgb(90, 84, 120) else ctx.rarityColor(def.rarity)
	if not detail or detail.parent ~= parent then
		parent:ClearAllChildren()
		local b, inside, rim = Card(parent, color, { Size = UDim2.fromOffset(w, h), Active = false, Selectable = false })
		local rays = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(w * 1.5, w * 1.5), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageTransparency = 0.6 }, inside)
		-- on a phone the picture is at the left and the words at the right
		local pic = UiKit.Picture(inside, { Size = if SMALL then UDim2.new(0.4, 0, 1, -76) else UDim2.new(1, 0, 0, h * 0.38), Position = UDim2.fromOffset(0, 6), ZIndex = 2 })
		detail = { parent = parent, rim = rim, inside = inside, rays = rays, pic = pic, jump = 0 }
	end
	local d = detail
	d.rim.BackgroundColor3 = color
	d.inside.BackgroundColor3 = color:Lerp(INK, 0.66)
	d.rays.ImageColor3 = color:Lerp(WHITE, 0.3)
	d.pic.Show("pet", spec.species, { level = if low() then 1 else 2, variant = spec.variant, black = spec.black, angle = 0.55, zoom = if spec.huge then 1.12 else 1 })
	if d.key ~= spec.key then
		d.key = spec.key
		d.jump = os.clock()
	end
	live.detail = function(_, t)
		d.rays.Rotation = t * 10 % 360
		d.pic.Pose(t, if os.clock() - d.jump < 1.6 then 0.9 else 0.15, CFrame.Angles(0, math.sin(t * 0.8) * 0.25, 0))
	end
	if d.words then
		d.words:Destroy()
	end
	local words = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4 }, d.inside)
	d.words = words
	if spec.tag then
		Text(words, spec.tag, if SMALL then 26 else 36, { Position = UDim2.new(0, 0, 0, if SMALL then 2 else 10), Size = UDim2.new(1, -16, 0, 42), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = color:Lerp(WHITE, 0.2), ZIndex = 5 }, true)
	end
	local buttons = spec.buttons or {}
	local bh = if SMALL then 50 else 56
	local y = h - 24
	-- small buttons share a row; the big one is last, at the bottom
	local small = {}
	for _, x in ipairs(buttons) do
		if x.small or SMALL then
			table.insert(small, x)
		end
	end
	local big = {}
	for _, x in ipairs(buttons) do
		if not x.small and not SMALL then
			table.insert(big, x)
		end
	end
	local half = #big == 2 and spec.pair == true -- two places to choose from stand side by side
	for i = #big, 1, -1 do
		local x = big[i]
		local w2 = if half then (w - 44) / 2 else w - 36
		Button(words, x.text, x.color, { Name = x.name or "Action", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(18 + (if half and i == 2 then w2 + 8 else 0), y), Size = UDim2.fromOffset(w2, bh + 6), ZIndex = 6 }, x.fn, x.icon)
		if not half or i == 1 then
			y -= bh + 12
		end
	end
	if #small > 0 then
		local each = (w - 36 - (#small - 1) * 8) / #small
		local least = 99 -- buttons side by side have words of one size
		local made = {}
		for i, x in ipairs(small) do
			made[i] = Button(words, x.text, x.color, { Name = x.name or "Small", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(18 + (i - 1) * (each + 8), y), Size = UDim2.fromOffset(each, if SMALL then 62 else bh - 4), ZIndex = 6 }, x.fn, x.icon)
			least = math.min(least, (made[i]:FindFirstChild("Label", true) :: any).TextSize)
		end
		for _, b in ipairs(made) do
			(b:FindFirstChild("Label", true) :: any).TextSize = least
		end
		y -= if SMALL then 66 else bh + 4
	end
	local topAt = if SMALL then 28 else h * 0.385
	local box = scroller(words, { Position = if SMALL then UDim2.new(0.4, 6, 0, topAt) else UDim2.fromOffset(16, topAt), Size = UDim2.new(if SMALL then 0.6 else 1, if SMALL then -14 else -26, 0, math.max(60, y - topAt - 4)), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ZIndex = 5 })
	new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, box)
	Text(box, spec.title, if SMALL then 23 else 31, { LayoutOrder = 1, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, ZIndex = 6 }, true)
	for i, l in ipairs(spec.lines or {}) do
		if l.key then -- an attack: its key, name, what it does, how long it rests
			local high = if SMALL then 27 else 42
			local row = new("Frame", { Name = "Attack" .. l.key, LayoutOrder = i + 1, Size = UDim2.new(1, -10, 0, high), BackgroundTransparency = 1, ZIndex = 6 }, box)
			local side2 = if SMALL then 22 else 32
			local badge = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(side2, side2), BackgroundColor3 = if l[2] then UiKit.GOLD else UiKit.INK, ZIndex = 6 }, row)
			UiKit.Round(badge, 7)
			Text(badge, l.key, if SMALL then 15 else 20, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 7 }, true)
			Text(row, l[1], if SMALL then 16 else 19, { Position = UDim2.fromOffset(side2 + 8, 0), Size = UDim2.new(1, -side2 - 64, if SMALL then 1 else 0, if SMALL then 0 else 23), TextColor3 = l[2] or WHITE, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 })
			Text(row, l.right, if SMALL then 13 else 15, { Size = UDim2.new(1, 0, if SMALL then 1 else 0, if SMALL then 0 else 23), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = UiKit.SOFT, ZIndex = 6 })
			if not SMALL then
				Text(row, l.says, 15, { Position = UDim2.fromOffset(side2 + 8, 21), Size = UDim2.new(1, -side2 - 8, 0, 19), TextColor3 = UiKit.SOFT, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 })
			end
			continue
		end
		Text(box, l[1], if SMALL then 17 else l[3] or 20, { LayoutOrder = i + 1, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextColor3 = l[2] or WHITE, ZIndex = 6 })
	end
end

-- a cell of the grid. item = { key, species, variant, black, name, tag, mark, color }
local function cell(list: ScrollingFrame, item: any, order: number, size: number, onPick: () -> (), parent: Instance?): any
	local b, inside, rim = Card(parent or list, item.color, { LayoutOrder = order, Name = "Cell_" .. tostring(item.key), Size = UDim2.fromOffset(size, size) })
	inside.BackgroundColor3 = item.color:Lerp(INK, 0.62)
	local pic = UiKit.Picture(inside, { Size = UDim2.new(1, 0, 1, -14), ZIndex = 2 })
	pic.Aim(0.6, 1.02, 0.3)
	local name = Text(inside, item.name, if SMALL then 15 else 19, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -4), Size = UDim2.new(1, -14, 0, 24), ZIndex = 4, TextTruncate = Enum.TextTruncate.AtEnd })
	if item.tag then
		Text(inside, item.tag, if SMALL then 16 else 23, { Position = UDim2.fromOffset(0, if SMALL then 0 else 4), Size = UDim2.new(1, -8, 0, 28), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4 }, true)
	end
	for i, id in ipairs(item.icons or {}) do -- where it is, and a lock
		Icons.Make(inside, id, { Position = UDim2.fromOffset(5, 5 + (i - 1) * (if SMALL then 24 else 32)), Size = UDim2.fromOffset(if SMALL then 24 else 32, if SMALL then 24 else 32), ZIndex = 4 })
	end
	if item.mark then
		Text(inside, item.mark, if SMALL then 16 else 24, { Position = UDim2.fromOffset(7, if SMALL then 0 else 4), Size = UDim2.new(0, 60, 0, 28), ZIndex = 4 })
	end
	UiKit.Lively(b, 1.05, function(on)
		b.ZIndex = if on then 3 else 1
		live[b] = if on
			then function(_, t)
				pic.Pose(t, 0.9)
			end
			else nil
		if not on then
			pic.Pose(0, 0)
		end
	end)
	b.Activated:Connect(function()
		Sounds.Play("click")
		onPick()
	end)
	whenSeen(b, list, function()
		pic.Show("pet", item.species, { level = 1, variant = item.variant, black = item.black })
	end, pic.Clear)
	return { button = b, rim = rim, color = item.color, name = name }
end

------------------------------------------------------------------------------------------
-- Pets
------------------------------------------------------------------------------------------
local RANK: { [string]: number } = {}
for i, r in ipairs(Config.PetRarities) do
	RANK[r.id] = i
end
local JOB = { Worker = "Helps on the farm", Guardian = "Guards your farm and fights", Raider = "Fights and raids", Harvester = "Picks your crops for you" }
local HARVEST = {
	working = "Working: pulling your ripe crops.", idle = "Out: waiting for ripe crops.", left = "Out: the ripe crops left are yours to pull.",
	bagFull = "Paused: your bag is full. Sell at the Market!", off = "Paused: your farm is not ready.",
}
-- what a pet of this kind does, in short lines
local function about(def: any, pet: any?): { any }
	local lines = { { string.format("%s  ·  %s", def.rarity, JOB[def.role] or def.role), ctx.rarityColor(def.rarity):Lerp(WHITE, 0.25) } }
	local own = PetAttacks.of[def.id]
	local move = own ~= nil
	local ultimate = def.ultimate and Config.Combat.ultimates[def.ultimate]
	for i, id in ipairs(own or {}) do -- its three attacks, under the keys that call them
		local a = PetAttacks.list[id]
		table.insert(lines, { a.name, key = tostring(i), says = a.says, right = string.format("%d s", a.cooldown) })
	end
	if ultimate then
		table.insert(lines, { ultimate.name, UiKit.GOLD, key = "4", says = ultimate.surprise or "Its ultimate", right = "Ultimate" })
	end
	local special = Config.WorkerSpecials[def.id]
	if special then
		table.insert(lines, { special.text .. ".", UiKit.GOLD })
	end
	if def.harvest then
		table.insert(lines, { string.format("Pulls %s. %s.", def.harvest.pace, def.harvest.special) })
	elseif not move and pet then
		local bonus = Config.PetMerge and Config.PetMerge.levelBonus or 0
		local value = pet.value * (1 + bonus * ((tonumber(pet.level) or 1) - 1)) * (1 + (tonumber(pet.farmBoost) or 0))
		table.insert(lines, { string.format("+%d%% %s", math.floor(value * 100 + 0.5), Config.WorkerEffectNames[pet.effect] or tostring(pet.effect)), rgb(150, 255, 140) })
		if pet.crop and pet.crop ~= "" then
			table.insert(lines, { string.format("Loves %s: x%.1f", pet.crop, Config.WorkerFavoriteMult), rgb(255, 170, 200) })
		end
	elseif not move then
		table.insert(lines, { Config.WorkerEffectNames[def.effect] or "" })
	end
	return lines
end

local function petSpec(pet: any): any
	local def = Config.GetPet(pet.species)
	local id = pet.id
	local lv = tonumber(pet.level) or 1
	local lines = about(def, pet)
	local farm, fight = tonumber(pet.farmBoost) or 0, tonumber(pet.fightBoost) or 0
	if farm > 0 then
		table.insert(lines, { string.format("Lucky pet: +%d%% farm, +%d%% fight", math.floor(farm * 100 + 0.5), math.floor(fight * 100 + 0.5)), rgb(255, 236, 130) })
	end
	if pet.role == "Harvester" and pet.equipped then
		table.insert(lines, { HARVEST[type(state.harvester) == "table" and tostring(state.harvester.state) or ""] or HARVEST.idle })
	end
	local rest = math.ceil((tonumber(pet.restUntil) or 0) - workspace:GetServerTimeNow())
	if rest > 0 then
		table.insert(lines, { string.format("Rests after a failed raid (%d min)", math.ceil(rest / 60)), rgb(190, 210, 255) })
	end
	local buttons = {}
	local merge = type(pet.merge) == "table" and pet.merge or nil
	if merge and not merge.maxed then
		local need, have, cost = tonumber(merge.need) or 0, tonumber(merge.have) or 0, tonumber(merge.cost) or 0
		local ok = have >= need and coins() >= cost
		table.insert(lines, { string.format("Level %d: %s Coins and %d spare %s (you have %d)", lv + 1, ctx.commas(cost), need, if need == 1 then "copy" else "copies", have), if ok then rgb(150, 255, 140) else rgb(214, 208, 232), 18 })
		table.insert(buttons, { name = "Merge", small = true, text = "Level up", color = if ok then UiKit.GOLD else UiKit.GREY, fn = function()
			PetAction:FireServer("merge", id) -- grey still asks: the server says what is missing
		end })
	elseif merge then
		local options = type(pet.choices) == "table" and pet.choices or {}
		local chosen = tonumber(pet.choice) or 0
		if options[chosen] then
			table.insert(lines, { "Level 15 power: " .. tostring(options[chosen]), UiKit.GOLD })
		elseif #options > 0 then
			table.insert(lines, { "Level 15! Pick its power. It stays forever.", UiKit.GOLD })
			table.insert(buttons, { name = "Choose", small = true, text = "Choose", color = UiKit.GOLD, fn = function()
				ctx.togglePanel(nil)
				ctx.openChoice({ id = id, name = pet.name, choices = options })
			end })
		end
	end
	table.insert(buttons, { name = "Lock", small = true, text = if pet.locked then "Unlock" else "Lock", color = UiKit.GREY, fn = function()
		PetAction:FireServer("lock", id)
	end })
	-- the two places: a Guardian may stand in both, a Raider only goes with you, the others stay on the farm
	local place = pet.place
	if place then
		table.insert(buttons, { name = "Store", small = def.role == "Guardian", text = "Put away", color = UiKit.GREY, fn = function()
			PetAction:FireServer("place", id, "store")
		end })
	end
	if def.move and place ~= "with" then
		table.insert(buttons, { name = "With", text = if def.role == "Guardian" and place == nil then "With me" else "Take with me", color = if def.role == "Raider" then UiKit.GREEN else UiKit.BLUE, fn = function()
			M.Send(id, "with")
		end })
	end
	if def.role ~= "Raider" and place ~= "farm" then
		table.insert(buttons, { name = "Farm", text = if def.role == "Guardian" and place == nil then "On my farm" else "Put on my farm", color = UiKit.GREEN, fn = function()
			M.Send(id, "farm")
		end })
	end
	return { pair = place == nil, key = id, species = pet.species, variant = pet.variant, huge = pet.huge, title = if type(pet.title) == "string" then pet.title else pet.name, tag = "Lv " .. lv, lines = lines, buttons = buttons }
end

local function bestOwned(species: string): (any, number)
	local best, n = nil, 0
	for _, p in ipairs(state.pets or {}) do
		if p.species == species then
			n += 1
			if not best or (p.equipped and not best.equipped) or (p.equipped == best.equipped and (tonumber(p.level) or 1) > (tonumber(best.level) or 1)) then
				best = p
			end
		end
	end
	return best, n
end

-- the grid in the middle and the big card on the right, for any list of pets
local function gridAndCard(left: number, items: { any }, current: any, specOf: (any) -> any?, empty: string?, top: number?): (ScrollingFrame, any)
	local h, room = pageHolder.Size.Y.Offset, pageHolder.Size.X.Offset
	local dw = math.floor(if SMALL then math.clamp(room * 0.48, 380, 480) else math.clamp(room * 0.3, 300, 390))
	local gw = room - left - dw - 22
	local columns = math.max(2, math.floor(gw / (if SMALL then 150 else 215)))
	local size = math.floor((gw - 16 - (columns - 1) * 8) / columns)
	local list = scroller(pageHolder, { Name = "Grid", Position = UDim2.fromOffset(left, -8 + (top or 0)), Size = UDim2.fromOffset(gw, h + 8 - (top or 0)), AutomaticCanvasSize = Enum.AutomaticSize.Y })
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 4), PaddingBottom = UDim.new(0, 10) }, list)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(size, size), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local side = new("Frame", { Name = "Detail", BackgroundTransparency = 1, Position = UDim2.fromOffset(room - dw, 0), Size = UDim2.fromOffset(dw, h) }, pageHolder)
	detail = nil
	local cells = {}
	local function choose(item: any)
		for k, c in pairs(cells) do
			c.rim.BackgroundColor3 = if k == item.key then WHITE else c.color
		end
		local spec = specOf(item)
		if spec then
			showDetail(side, dw, h, spec)
		end
	end
	local start = nil
	for i, item in ipairs(items) do
		cells[item.key] = cell(list, item, i, size, function()
			picked = item.key
			choose(item)
		end)
		if item.key == current then
			start = item
		end
	end
	start = start or items[1]
	if start then
		picked = start.key
		choose(start)
	elseif empty then
		local note = Text(pageHolder, empty, 28, { Position = UDim2.fromOffset(left + 20, 40), Size = UDim2.fromOffset(gw + dw - 40, 200), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, true)
		note.Name = "Empty"
	end
	return list, cells
end

------------------------------------------------------------------------------------------
-- Your own pets (D-138): on top the two places, "With you" (1) and "Your farm" (4, a fifth for Robux);
-- below them the four kinds, each under its own name.
------------------------------------------------------------------------------------------
local KINDS = {
	{ id = "Guardian", name = "Guardians", says = "Guard your farm, or fight beside you" },
	{ id = "Worker", name = "Workers", says = "Make your farm better" },
	{ id = "Harvester", name = "Harvesters", says = "Pull your ripe crops" },
	{ id = "Raider", name = "Raiders", says = "Fight beside you" },
}
local only, findText = "all", ""
local swapping: { id: string, where: string }? = nil -- a pet waits for a place: tap the one that makes room

-- Sends a pet to a place. Full: with you is one place, so they swap at once; on the farm you point at one.
function M.Send(id: string, where: string)
	local places = type(state.petPlaces) == "table" and state.petPlaces or {}
	if where == "with" then
		local now = nil
		for _, p in ipairs(state.pets or {}) do
			if p.place == "with" then
				now = p.id
			end
		end
		PetAction:FireServer("place", id, "with", now)
	elseif (places.farm or 0) >= (places.farmMax or 4) then
		swapping = { id = id, where = where }
		M.Render(true)
	else
		PetAction:FireServer("place", id, "farm")
	end
end

-- one of the places on top. pet nil = empty; locked = the fifth one, not owned yet
local function slot(parent: Instance, order: number, size: number, pet: any?, locked: boolean, onTap: () -> ()): any
	local def = pet and Config.GetPet(pet.species)
	local color = if def then ctx.rarityColor(def.rarity) else UiKit.LINE
	local b, inside, rim = Card(parent, color, { Name = if pet then "Slot_" .. pet.id elseif locked then "Slot_Buy" else "Slot_Empty" .. order, LayoutOrder = order, Size = UDim2.fromOffset(size, size) })
	inside.BackgroundColor3 = if def then color:Lerp(INK, 0.62) else UiKit.INK
	if pet and def then
		local pic = UiKit.Picture(inside, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
		pic.Aim(0.6, 1.05, 0.3)
		pic.Show("pet", pet.species, { level = 1, variant = pet.variant })
		Text(inside, "Lv " .. (tonumber(pet.level) or 1), if SMALL then 14 else 17, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 7, 1, -2), Size = UDim2.new(1, -8, 0, 22), ZIndex = 4 }, true)
	elseif locked then
		local slotPass = Config.Shop.passes.FifthPetSlot
		Text(inside, "+1", if SMALL then 24 else 32, { Position = UDim2.fromScale(0, 0.1), Size = UDim2.fromScale(1, 0.46), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = UiKit.GOLD, ZIndex = 3 }, true)
		local row = new("Frame", { Position = UDim2.fromScale(0, 0.58), Size = UDim2.fromScale(1, 0.32), BackgroundTransparency = 1, ZIndex = 3 }, inside)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, row)
		UiKit.Coin(row, if SMALL then 12 else 16, "robux").ZIndex = 3
		Text(row, tostring(slotPass.robux), if SMALL then 15 else 19, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, ZIndex = 3 }, true)
	else
		Text(inside, "+", if SMALL then 32 else 44, { Size = UDim2.fromScale(1, 0.94), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = UiKit.GREY, ZIndex = 3 }, true)
	end
	UiKit.Lively(b, 1.05)
	b.Activated:Connect(function()
		Sounds.Play("click")
		onTap()
	end)
	return rim
end

local function pageMine()
	local room, h = pageHolder.Size.X.Offset, pageHolder.Size.Y.Offset
	local dw = math.floor(if SMALL then math.clamp(room * 0.42, 340, 440) else math.clamp(room * 0.3, 300, 380))
	local left = room - dw - 16
	local pets = state.pets or {}
	local places = type(state.petPlaces) == "table" and state.petPlaces or {}
	local farmMax = tonumber(places.farmMax) or 4
	local byId: { [string]: any }, onFarm, with = {}, {}, nil
	for _, p in ipairs(pets) do
		byId[p.id] = p
		if p.place == "farm" then
			table.insert(onFarm, p)
		elseif p.place == "with" then
			with = p
		end
	end
	if swapping and not byId[swapping.id] then
		swapping = nil
	end
	local side = new("Frame", { Name = "Detail", BackgroundTransparency = 1, Position = UDim2.fromOffset(room - dw, 0), Size = UDim2.fromOffset(dw, h) }, pageHolder)
	detail = nil
	local cells: { [string]: any } = {}
	local function choose(id: string)
		picked = id
		for k, c in pairs(cells) do
			c.rim.BackgroundColor3 = if k == id then WHITE else c.color
		end
		if byId[id] then
			showDetail(side, dw, h, petSpec(byId[id]))
		end
	end

	-- the places
	local head = if SMALL then 22 else 32
	local size = math.min(if SMALL then 72 else 112, math.floor((left - 5 * 8 - 26) / 6))
	local function box(name: string, x: number, count: string, n: number): Frame
		Text(pageHolder, name, if SMALL then 17 else 23, { Position = UDim2.fromOffset(x, -4), Size = UDim2.fromOffset(0, head), AutomaticSize = Enum.AutomaticSize.X }, true)
		Text(pageHolder, count, if SMALL then 16 else 20, { Position = UDim2.fromOffset(x, -4), Size = UDim2.fromOffset(n * size + (n - 1) * 8, head), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = UiKit.SOFT }, true)
		local f = new("Frame", { Name = "Place", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, head), Size = UDim2.fromOffset(n * size + (n - 1) * 8, size) }, pageHolder)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, f)
		return f
	end
	local function want(kind: string)
		only = kind
		M.Render(true)
	end
	local a = box(if SMALL then "You" else "With you", 0, (if with then "1" else "0") .. "/1", 1)
	slot(a, 1, size, with, false, function()
		if with then
			choose(with.id)
		else
			want("Raider")
		end
	end)
	new("Frame", { Position = UDim2.fromOffset(size + 12, 4), Size = UDim2.fromOffset(2, size + head - 6), BackgroundColor3 = UiKit.LINE, BorderSizePixel = 0 }, pageHolder)
	local b = box(if swapping then "Who makes room?" else "Your farm", size + 26, string.format("%d/%d", #onFarm, farmMax), 5)
	for i = 1, math.max(5, farmMax) do
		local pet = onFarm[i]
		local locked = i > farmMax
		local rim = slot(b, i, size, pet, locked, function()
			if swapping and pet then
				PetAction:FireServer("place", swapping.id, "farm", pet.id)
				swapping = nil
				M.Render(true)
			elseif pet then
				choose(pet.id)
			elseif locked then
				StoreRemote:FireServer("buy", "FifthPetSlot") -- not on sale yet: the server says so
			else
				want("Worker")
			end
		end)
		if swapping and pet then
			live[rim] = function(_, t)
				rim.BackgroundColor3 = UiKit.GOLD:Lerp(WHITE, 0.5 + 0.5 * math.sin(t * 7))
			end
		end
	end

	-- the collection, by kind
	local top = head + size + (if SMALL then 8 else 14)
	local list = scroller(pageHolder, { Name = "Grid", Position = UDim2.fromOffset(0, top), Size = UDim2.fromOffset(left, h - top + 6), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 7 })
	new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingTop = UDim.new(0, 4) }, list)
	new("UIListLayout", { Padding = UDim.new(0, if SMALL then 6 else 10), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local gw = left - 18
	local columns = math.max(3, math.floor(gw / (if SMALL then 104 else 150)))
	local cs = math.floor((gw - (columns - 1) * 8) / columns)
	local sections: { [string]: { frame: Frame, head: Frame, items: { any } } } = {}
	for i, k in ipairs(KINDS) do
		local items = {}
		for _, p in ipairs(pets) do
			local def = Config.GetPet(p.species)
			if def and def.role == k.id then
				local icons = {}
				if p.place then
					table.insert(icons, if p.place == "with" then "fist" else "farm")
				end
				if p.locked then
					table.insert(icons, "lock")
				end
				table.insert(items, { key = p.id, species = p.species, variant = p.variant, name = if type(p.title) == "string" then p.title else p.name, tag = "Lv " .. (tonumber(p.level) or 1), icons = icons, color = ctx.rarityColor(def.rarity),
					words = string.lower(p.name .. " " .. def.name .. " " .. def.rarity .. " " .. def.crop),
					sort = (if p.place then 1000 else 0) + (RANK[def.rarity] or 0) * 50 + (tonumber(p.level) or 1) + (tonumber(p.farmBoost) or 0) * 10 })
			end
		end
		table.sort(items, function(x, y)
			if x.sort ~= y.sort then
				return x.sort > y.sort
			end
			return tostring(x.key) < tostring(y.key)
		end)
		local title = new("Frame", { Name = "Head_" .. k.id, LayoutOrder = i * 2, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if SMALL then 24 else 32) }, list)
		local t = Text(title, k.name, if SMALL then 18 else 24, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X }, true)
		new("UIPadding", { PaddingRight = UDim.new(0, 12) }, t)
		Text(title, k.says, if SMALL then 14 else 18, { Position = UDim2.fromOffset(if SMALL then 112 else 146, 1), Size = UDim2.new(1, -150, 1, 0), TextColor3 = UiKit.SOFT })
		local f = new("Frame", { Name = "Kind_" .. k.id, LayoutOrder = i * 2 + 1, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, list)
		new("UIGridLayout", { CellSize = UDim2.fromOffset(cs, cs), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, f)
		for n, item in ipairs(items) do
			cells[item.key] = cell(list, item, n, cs, function()
				choose(item.key)
			end, f)
		end
		if #items == 0 then
			local e = Button(f, "Get one", UiKit.GREY, { Name = "None" }, function()
				if k.id == "Harvester" then
					M.Toggle("Harvesters", true)
				else
					M.Go("Eggs")
				end
			end)
			e.LayoutOrder = 1
		end
		sections[k.id] = { frame = f, head = title, items = items }
	end
	local chips = {}
	local function apply()
		local text = string.lower(findText)
		for _, k in ipairs(KINDS) do
			local s = sections[k.id]
			local shown = 0
			for _, item in ipairs(s.items) do
				local ok = text == "" or string.find(item.words, text, 1, true) ~= nil
				cells[item.key].button.Visible = ok
				shown += if ok then 1 else 0
			end
			local none = s.frame:FindFirstChild("None") :: GuiObject?
			if none then
				none.Visible = text == ""
				shown += if text == "" then 1 else 0
			end
			local on = (only == "all" or only == k.id) and shown > 0
			s.frame.Visible, s.head.Visible = on, on
		end
		for id, face in pairs(chips) do
			face.BackgroundColor3 = if id == only then UiKit.BLUE else UiKit.GREY
		end
	end

	-- the bottom line: show one kind, find, the index, and the one big button
	local x = 0
	for _, c in ipairs({ { "all", "All", 76 }, { "Guardian", "Guardians", 142 }, { "Worker", "Workers", 126 }, { "Harvester", "Harvesters", 148 }, { "Raider", "Raiders", 118 } }) do
		local chip = Button(foot, c[2], UiKit.GREY, { Name = "Only_" .. c[1], Position = UDim2.fromOffset(x, 8), Size = UDim2.fromOffset(c[3], 54) }, function()
			only = c[1]
			list.CanvasPosition = Vector2.zero
			apply()
		end)
		chips[c[1]] = chip:FindFirstChild("Face")
		x += c[3] + 8
	end
	local wide = foot.Size.X.Offset
	Button(foot, "Equip best", UiKit.GREEN, { Name = "Best", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 4), Size = UDim2.fromOffset(200, 62) }, function()
		swapping = nil
		PetAction:FireServer("best", "fight")
		task.delay(0.35, function()
			PetAction:FireServer("best", "farm")
		end)
	end)
	Button(foot, "Index", UiKit.PURPLE, { Name = "Index", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -208, 0, 8), Size = UDim2.fromOffset(104, 54) }, function()
		view, picked = Config.EggOrder[1], nil
		M.Render(true)
	end)
	local free = wide - x - 208 - 112
	if state.fighterOffer and free >= 150 then
		Button(foot, "Free fighter!", UiKit.GOLD, { Name = "FreeFighter", Position = UDim2.fromOffset(x, 8), Size = UDim2.fromOffset(math.min(free, 190), 54) }, function()
			ctx.togglePanel(nil)
			ctx.openFighterChoice()
		end)
	elseif free >= 150 and #pets >= 8 then
		local back = new("Frame", { Position = UDim2.fromOffset(x, 10), Size = UDim2.fromOffset(math.min(free, 230), 50), BackgroundColor3 = INK }, foot)
		UiKit.Round(back, 11)
		local find = new("TextBox", { Name = "Find", BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -24, 1, 0), Text = findText, PlaceholderText = "Find a pet", PlaceholderColor3 = UiKit.SOFT, TextColor3 = WHITE, TextSize = 19, FontFace = UiKit.HEAVY, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ClipsDescendants = true }, back)
		find:GetPropertyChangedSignal("Text"):Connect(function()
			findText = string.sub(find.Text, 1, 30)
			apply()
		end)
	else
		findText = ""
	end
	apply()

	if swapping then
		choose(swapping.id)
	elseif picked and byId[picked] then
		choose(picked)
	elseif with then
		choose(with.id)
	elseif onFarm[1] then
		choose(onFarm[1].id)
	elseif pets[1] then
		choose(pets[1].id)
	else
		local b2, inside = Card(side, UiKit.LINE, { Size = UDim2.fromOffset(dw, h), Active = false, Selectable = false })
		b2.Name = "Empty"
		Text(inside, "No pets yet", if SMALL then 26 else 34, { Position = UDim2.fromScale(0, 0.3), TextXAlignment = Enum.TextXAlignment.Center }, true)
		Button(inside, "Open an egg", UiKit.GREEN, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(220, 60) }, function()
			M.Go("Eggs")
		end)
	end
end

-- "Index": every pet of every egg, found or not
local petScroll = 0
local function pagePets()
	if view == "mine" then
		pageMine()
		return
	end
	local h = pageHolder.Size.Y.Offset
	local lw = if SMALL then 176 else 236
	local list = scroller(pageHolder, { Name = "Groups", Position = UDim2.fromOffset(-6, -8), Size = UDim2.fromOffset(lw, h + 8), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 8 })
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }, list)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	list.CanvasPosition = Vector2.new(0, petScroll)
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		petScroll = list.CanvasPosition.Y
	end)
	local pets = state.pets or {}
	local function group(id: string, name: string, under: string, order: number, color: Color3)
		local on = view == id
		local b, inside = Card(list, if on then rgb(255, 214, 70) else color, { Name = "Group_" .. id, LayoutOrder = order, Size = UDim2.fromOffset(lw - 22, if SMALL then 104 else 132) })
		inside.BackgroundColor3 = color:Lerp(INK, 0.4)
		local pic = UiKit.Picture(inside, { Position = UDim2.fromScale(0.36, 0), Size = UDim2.new(0.7, 0, 1, 10), ZIndex = 2 })
		pic.Aim(0.4, 1.08)
		local first = pets[1]
		whenSeen(b, list, function()
			if Config.Eggs[id] then
				pic.Show("egg", id, { level = 1 })
			elseif first then
				pic.Show("pet", first.species, { level = 1, variant = first.variant })
			end
		end, pic.Clear)
		Text(inside, name, 25, { Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -12, 0, 30), ZIndex = 4 }, true)
		Text(inside, under, 22, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -5), Size = UDim2.new(1, -12, 0, 28), ZIndex = 4 }, true)
		UiKit.Lively(b, 1.04)
		b.Activated:Connect(function()
			Sounds.Play("click")
			view, picked = id, nil
			M.Render(true)
		end)
	end
	group("mine", "My pets", "Back", 0, UiKit.GREEN)
	for i, id in ipairs(Config.EggOrder) do
		local n = 0
		for _, o in ipairs(Config.Eggs[id].odds) do
			n += if found(o.pet) then 1 else 0
		end
		group(id, eggName(id), string.format("%d/%d", n, #Config.Eggs[id].odds), i, EGG_COLOR[id])
	end

	do
		local items = {}
		local now = luck()
		for _, o in ipairs(Config.EggOddsWithLuck(Config.Eggs[view], now)) do
			local def = Config.GetPet(o.pet)
			local has = found(o.pet)
			table.insert(items, { key = o.pet, species = o.pet, black = not has, name = if has then def.name else "???", tag = percent(o.chance * 100), color = ctx.rarityColor(def.rarity) })
		end
		gridAndCard(lw + 6, items, picked, function(item)
			local def = Config.GetPet(item.species)
			local mine, n = bestOwned(item.species)
			if mine then
				local spec = petSpec(mine)
				if n > 1 then
					table.insert(spec.lines, 2, { string.format("You have %d", n) })
				end
				return spec
			end
			return {
				key = item.species, species = item.species, black = item.black, title = item.name, tag = item.tag,
				lines = if item.black then { { def.rarity, ctx.rarityColor(def.rarity) }, { "Not found yet. It hatches from the " .. Config.Eggs[view].name .. "." } } else about(def),
				buttons = { { text = "See the egg", color = UiKit.GREEN, fn = function()
					M.Go("Eggs")
				end } },
			}
		end)
	end
end

------------------------------------------------------------------------------------------
-- Shop (Robux and Harvesters). Always exactly what you pick: nothing here is random.
------------------------------------------------------------------------------------------
local function store(): any
	return type(state.store) == "table" and state.store or {}
end
local function available(key: string): boolean
	local s = store()
	return type(s.available) == "table" and s.available[key] == true
end
local function owned(species: string): boolean
	local s = store()
	if type(s.fighters) == "table" and s.fighters[species] == true then
		return true
	end
	local def = Config.GetPet(species)
	if def.role ~= "Harvester" then
		return false -- a hatched copy does not stop you from buying one
	end
	return (bestOwned(species)) ~= nil
end
local groups: { [string]: { string } } = {}
for id, def in pairs(Config.Pets) do
	local key = if def.role == "Harvester" then "Harvester" .. def.rarity elseif def.role ~= "Worker" then "Fighter" .. def.rarity else nil
	if key and Config.Shop.products[key] then
		groups[key] = groups[key] or {}
		table.insert(groups[key], id)
	end
end
for _, list in pairs(groups) do
	table.sort(list)
end

-- "Any Epic": the card turns through all of them; faster, and hopping, while you point at it
local function turner(parent: Instance, key: string, title: string, order: number, w: number, h: number, price: string, icon: string?)
	local rarity = Config.Shop.products[key].rarity
	local color = ctx.rarityColor(rarity)
	local list = groups[key] or {}
	local b, inside = Card(parent, color, { Name = key, LayoutOrder = order, Size = UDim2.fromOffset(w, h) })
	inside.BackgroundColor3 = color:Lerp(INK, 0.5)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(120, 120, 140)) }, inside)
	local rays = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(h * 1.3, h * 1.3), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageColor3 = color:Lerp(WHITE, 0.4), ImageTransparency = 0.7 }, inside)
	local a = UiKit.Picture(inside, { Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -138), ZIndex = 2 })
	local c = UiKit.Picture(inside, { Position = UDim2.new(1, 0, 0, 40), Size = UDim2.new(1, 0, 1, -138), ZIndex = 2 })
	Text(inside, title, 25, { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -16, 0, 30), ZIndex = 4, TextScaled = true }, true)
	local name = Text(inside, "", 19, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -74), Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 })
	local pips = Text(inside, "", 16, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 40), Size = UDim2.fromOffset(80, 20), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4 })
	local at = 1
	local over = false
	local nextTurn = os.clock() + 2 + order * 0.35
	local function show(pic: any, i: number)
		pic.Show("pet", list[i], { level = 1, angle = 0.55 })
		name.Text = petName(list[i])
		pips.Text = string.format("%d/%d", i, #list)
	end
	local function turn()
		if #list < 2 then
			return
		end
		at = at % #list + 1
		show(c, at)
		c.frame.Position = UDim2.new(1, 0, 0, 40)
		UiKit.Tween(a.frame, 0.35, { Position = UDim2.new(-1, 0, 0, 40) }, Enum.EasingStyle.Quart)
		UiKit.Tween(c.frame, 0.35, { Position = UDim2.new(0, 0, 0, 40) }, Enum.EasingStyle.Back)
		a, c = c, a
		if over then
			Sounds.Play("hover", 1.2 + at / #list * 0.6, 0.15)
		end
	end
	local open = function()
		picking, picked = key, list[at]
		M.Render(true)
	end
	Button(inside, price, UiKit.GREEN, { Name = "Pick", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.fromOffset(w - 40, 60), ZIndex = 5 }, open, icon)
	b.Activated:Connect(function()
		Sounds.Play("click")
		open()
	end)
	UiKit.Lively(b, 1.05, function(on)
		over = on
		b.ZIndex = if on then 4 else 1
		nextTurn = os.clock() + (if on then 0.9 else 3)
		rays.ImageTransparency = if on then 0.4 else 0.7
	end)
	local tick = 0
	live[b] = function(dt, t)
		if not b.Parent then
			live[b] = nil
			return
		end
		if os.clock() > nextTurn then
			nextTurn = os.clock() + (if over then 1.25 else 3.4)
			if over or not low() then
				turn()
			end
		end
		tick += dt
		if over or (tick > 0.07 and not low()) then -- calm ones move less often: cheaper
			tick = 0
			a.Pose(t + order, if over then 1 else 0.1, CFrame.Angles(0, math.sin(t * 1.4 + order) * 0.3, 0))
			if over then
				rays.Rotation = t * 26 % 360
			end
		end
	end
	return function()
		show(a, at)
	end
end

-- the cheapest paid pick that may become a pet of this price
local function pickFor(robux: number): (string?, number)
	local best, price = nil, math.huge
	for key, n in pairs(store().credits or {}) do
		local p = Config.Shop.products[key]
		if p and (p.kind == "fighter" or p.kind == "harvester") and n > 0 and p.robux >= robux and p.robux < price then
			best, price = key, p.robux
		end
	end
	return best, price
end
local pickSure = 0
local function buyButtons(key: string, species: string, need: number, robux: number): { any }
	if level() < need then
		return { { text = if owned(species) then "Owned" else "Level " .. need, color = UiKit.GREY } }
	end
	local list = {}
	local pick, worth = pickFor(robux)
	if pick then -- already paid: this pet, also a second one, or anything cheaper (D-119)
		local plain = worth == robux and not owned(species)
		table.insert(list, { name = "Pick", text = if plain then "Take it (paid)" elseif owned(species) then "Second one (paid)" else "Use my pick", color = UiKit.GOLD, fn = function()
			if not plain and os.clock() - pickSure > 5 then
				pickSure = os.clock() -- a dearer pick or a second copy: ask once more
				local b = detail and detail.words and detail.words:FindFirstChild("Pick")
				local l = b and b:FindFirstChild("Label", true)
				if l then
					l.Text = "Sure?"
				end
				return
			end
			pickSure = 0
			StoreRemote:FireServer("usePick", pick, species)
		end })
		if plain then
			return list
		end
	end
	if owned(species) then
		table.insert(list, { text = "Owned", color = UiKit.GREY })
	else
		local sells = available(key)
		table.insert(list, { text = if sells then tostring(robux) else robux .. "  Soon", color = if sells then UiKit.GREEN else UiKit.GREY, icon = "robux", fn = function()
			StoreRemote:FireServer("buy", key, species) -- not on sale: the server says so
		end })
	end
	return list
end

local function pagePick(key: string)
	local product = Config.Shop.products[key]
	local items = {}
	for _, id in ipairs(groups[key] or {}) do
		local def = Config.GetPet(id)
		table.insert(items, { key = id, species = id, name = def.name, mark = if owned(id) then "✓" else nil, color = ctx.rarityColor(def.rarity) })
	end
	local sureAt = 0
	gridAndCard(0, items, picked, function(item)
		local def = Config.GetPet(item.species)
		local lines = about(def)
		local buttons = {}
		if def.role == "Harvester" then
			local price = Config.HarvesterPrices[def.rarity]
			table.insert(lines, { string.format("One Harvester works at a time, while you play. It stops at %d crops in your bag.", Config.Harvester.bagLimit), nil, 18 })
			local levelOk, coinsOk = level() >= price.level, coins() >= price.coins
			if not owned(item.species) then
				sureAt = 0
				table.insert(buttons, { name = "Coins", text = ctx.commas(price.coins), icon = "coin", color = if levelOk and coinsOk then UiKit.GOLD else UiKit.GREY, fn = function()
					if levelOk and coinsOk and os.clock() - sureAt > 5 then
						sureAt = os.clock() -- the price is large: ask once more
						local b = detail and detail.words and detail.words:FindFirstChild("Coins")
						local l = b and b:FindFirstChild("Label", true)
						if l then
							l.Text = "Sure?"
						end
						return
					end
					sureAt = 0
					PetAction:FireServer("buyHarvester", item.species)
				end })
			end
			for _, x in ipairs(buyButtons(key, item.species, price.level, product.robux)) do
				table.insert(buttons, x)
			end
		else
			local need = Config.FighterBuyLevel(item.species)
			for _, eggId in ipairs(Config.EggOrder) do
				for _, o in ipairs(Config.Eggs[eggId].odds) do
					if o.pet == item.species then
						table.insert(lines, { string.format("Also hatches from the %s.", Config.Eggs[eggId].name), rgb(180, 255, 170), 18 })
					end
				end
			end
			for _, x in ipairs(buyButtons(key, item.species, need, product.robux)) do
				table.insert(buttons, x)
			end
		end
		return { key = item.species, species = item.species, title = def.name, lines = lines, buttons = buttons }
	end)
	local back = Button(foot, "Back", UiKit.BLUE, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(190, 62) }, function()
		picking, picked = nil, nil
		M.Render(true)
	end)
	back.Name = "Back"
end

-- the Pets part of the shop, inside the list of ShopPage
local function petShop(list: ScrollingFrame, w: number)
	Text(list, "Pick your fighter", 34, { LayoutOrder = 2 }, true)
	Text(list, "You choose the pet. No luck needed. Every one can also be hatched with Coins.", 21, { LayoutOrder = 3, TextColor3 = rgb(200, 255, 170) })
	local columns = if w < 1000 then 3 else 4
	local cw = math.floor((w - (columns - 1) * 12) / columns)
	local function gridRow(order: number): Frame
		local f = new("Frame", { LayoutOrder = order, BackgroundTransparency = 1, Size = UDim2.fromOffset(w, 0), AutomaticSize = Enum.AutomaticSize.Y }, list)
		new("UIGridLayout", { CellSize = UDim2.fromOffset(cw, 340), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, f)
		return f
	end
	local fighters = gridRow(4)
	local starts = {}
	for i, r in ipairs(Config.PetRarities) do
		local key = "Fighter" .. r.id
		if groups[key] then
			table.insert(starts, turner(fighters, key, "Any " .. r.id, i, cw, 340, tostring(Config.Shop.products[key].robux), "robux"))
		end
	end
	-- the fifth pet slot, in the same row
	local slot = Config.Shop.passes.FifthPetSlot
	local five, fin = Card(fighters, UiKit.GOLD, { Name = "FifthPet", LayoutOrder = 20, Size = UDim2.fromOffset(cw, 340), Selectable = false })
	fin.BackgroundColor3 = rgb(140, 84, 20)
	Text(fin, "Fifth pet", 27, { Position = UDim2.fromOffset(12, 8), ZIndex = 3 }, true)
	Text(fin, "+1", 100, { Position = UDim2.new(0, 0, 0, 60), Size = UDim2.new(1, 0, 0, 110), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = rgb(255, 226, 90), ZIndex = 3 }, true)
	Text(fin, "One more pet on your farm. Forever.", 21, { Position = UDim2.new(0, 10, 0, 176), Size = UDim2.new(1, -20, 0, 54), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
	local has, sells = store().slot, available("FifthPetSlot")
	Button(fin, if has then "Owned" elseif sells then tostring(slot.robux) else slot.robux .. "  Soon", if has or not sells then UiKit.GREY else UiKit.GREEN, { Name = "Buy", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.fromOffset(cw - 40, 60), ZIndex = 5 }, function()
		if sells and not has then
			StoreRemote:FireServer("buy", "FifthPetSlot")
		end
	end, if has then nil else "robux")

	Text(list, "Harvesters pull your crops", 34, { LayoutOrder = 5, Name = "HarvesterTitle" }, true)
	local harvesters = gridRow(6)
	for i, r in ipairs(Config.PetRarities) do
		local key = "Harvester" .. r.id
		if groups[key] then
			table.insert(starts, turner(harvesters, key, r.id, i, cw, 340, ctx.commas(Config.HarvesterPrices[r.id].coins), "coin"))
		end
	end
	for _, f in ipairs(starts) do
		f()
	end
end

-- what the Shop and Season pages borrow from this window
local function lend(): any
	return {
		page = pageHolder, foot = foot, small = SMALL, live = live, refresh = refresh,
		state = function() return state end, store = store, level = level, low = low, available = available,
		scroller = scroller, whenSeen = whenSeen, later = UiKit.Later,
		scale = function() return scale.Scale end,
		render = M.Render,
		go = function(id: string, keepLook: boolean?)
			if not keepLook then
				ShopPage.Open(nil, nil)
			end
			M.Go(id)
		end,
		close = function() ctx.togglePanel(nil) end,
		pets = petShop,
	}
end

------------------------------------------------------------------------------------------
-- The window
------------------------------------------------------------------------------------------
local function signature(): string
	local parts = { tab, view, tostring(picking), tostring(W), tostring(H) }
	local function add(...: any)
		for _, v in ipairs({ ... }) do
			table.insert(parts, tostring(v))
		end
	end
	if tab == "Eggs" then
		return table.concat(parts, "|") -- the cards refresh by themselves
	end
	add(state.equippedCount, state.petSlots, state.fighterOffer)
	for _, p in ipairs(state.pets or {}) do
		local m = type(p.merge) == "table" and p.merge or {}
		add(p.id, p.title, p.place, p.equipped, p.locked, p.level, p.choice, (tonumber(p.restUntil) or 0) > 0, m.have, coins() >= (tonumber(m.cost) or 0))
	end
	if tab == "Pets" then
		add(luck(), type(state.harvester) == "table" and state.harvester.state)
		return table.concat(parts, "|")
	elseif tab == "Season" then
		return tab .. tostring(W) .. tostring(H) .. SeasonPage.Signature(state)
	end
	add(ShopPage.Signature(state))
	local s = store()
	add(s.slot, level())
	local extra = {}
	for _, name in ipairs({ "available", "credits", "fighters" }) do
		for k, v in pairs(s[name] or {}) do
			table.insert(extra, name .. k .. tostring(v))
		end
	end
	if picking then
		for _, p in pairs(Config.HarvesterPrices) do
			table.insert(extra, tostring(coins() >= p.coins))
		end
	end
	table.sort(extra)
	return table.concat(parts, "|") .. table.concat(extra, "|")
end

function M.Render(force: boolean?)
	if not state or not root or not root.Visible then
		return
	end
	purse.Text = ctx.commas(coins())
	local sign = signature()
	if not force and sign == built then
		for _, f in pairs(refresh) do
			f()
		end
		return
	end
	built = sign
	local grid = pageHolder:FindFirstChild("Grid")
	local keep = grid and not force and (grid :: ScrollingFrame).CanvasPosition
	wipe()
	foot.Visible = true
	for _, t in ipairs(TABS) do
		local b = tabs[t.id]
		local on = t.id == tab
		UiKit.Tween(b, 0.15, { BackgroundTransparency = if on then 0.35 else 1 });
		(b:FindFirstChild("Label") :: TextLabel).TextTransparency = if on then 0 else 0.12
	end
	if tab == "Eggs" then
		flood(TABS[1].floor)
		buildFoot()
		pageEggs()
	elseif tab == "Pets" then
		flood(if view == "mine" then TABS[2].floor else EGG_COLOR[view]:Lerp(rgb(40, 90, 200), 0.25))
		if view ~= "mine" then
			buildFoot()
		end
		pagePets()
	elseif tab == "Season" then
		flood(TABS[3].floor)
		SeasonPage.Render(lend())
	else
		flood(TABS[4].floor)
		if picking then
			pagePick(picking)
		else
			ShopPage.Render(lend())
		end
	end
	local again = pageHolder:FindFirstChild("Grid")
	if keep and again then
		task.defer(function()
			(again :: ScrollingFrame).CanvasPosition = keep
		end)
	end
end

function M.Go(id: string)
	tab, picking, picked = id, nil, nil
	M.Render(true)
	if id == "Shop" then
		StoreRemote:FireServer("open")
		ctx.lesson("shop")
	end
end

local function fit()
	local size = gui.AbsoluteSize
	SMALL = size.Y < 560
	local base = if SMALL then 530 else 1010
	local s = math.min(size.Y / base, size.X / (if SMALL then 960 else 1480))
	scale.Scale = s
	W = math.floor(math.clamp(size.X / s - (if SMALL then 90 else 90), 820, 1360))
	H = math.floor(math.clamp(size.Y / s - (if SMALL then 24 else 130), 420, 860))
	window.Size = UDim2.fromOffset(W, H)
	pageHolder.Position = UDim2.fromOffset(24, HEAD + 16)
	pageHolder.Size = UDim2.fromOffset(W - 48, H - HEAD - 16 - (if SMALL then 80 else 96))
	foot.Position = UDim2.new(0, 24, 1, if SMALL then -68 else -82)
	-- the pages are words on the coloured strip; the open one stands on a dark plate
	local x = 14
	for _, t in ipairs(TABS) do
		local b = tabs[t.id]
		b.Size = UDim2.fromOffset(if SMALL then 122 else 150, 54)
		b.Position = UDim2.fromOffset(x, 11)
		x += if SMALL then 128 else 158
	end
	purseScale.Scale = if SMALL then 0.86 else 1;
	(window.Parent :: Frame).Position = UDim2.new(0.5, 0, 0.5, if SMALL then 2 else 14)
	footScale.Scale = if SMALL then 0.84 else 1
	foot.Size = UDim2.new(0, (W - 48) / footScale.Scale, 0, 70)
	if root.Visible then
		M.Render(true)
	end
end

local loop: RBXScriptConnection? = nil
local function onVisible()
	if root.Visible then
		if loop then
			return
		end
		loop = RunService.RenderStepped:Connect(function(dt)
			if not gui.Enabled then
				return
			end
			local t = os.clock()
			for _, f in pairs(live) do
				f(dt, t)
			end
		end)
		local pop = window:FindFirstChildOfClass("UIScale") :: UIScale
		pop.Scale = 0.86
		UiKit.Tween(pop, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
		Sounds.Play("pop", 1.1)
		built = ""
		M.Render(true)
	elseif loop then
		loop:Disconnect()
		loop = nil
		focus = nil
		wipe()
		local c = root:FindFirstChild("Chances")
		if c then
			c:Destroy()
		end
	end
end

-- which: "Eggs" | "Pets" | "Shop" | "Harvesters". open nil = switch.
function M.Toggle(which: string, open: boolean?)
	local id = if which == "Harvesters" then "Shop" else which
	if root.Visible and tab == id and open ~= true then
		ctx.togglePanel(nil)
		return
	end
	tab, picking, picked = id, nil, nil
	if id == "Pets" then
		view = "mine"
		only, findText, swapping = "all", "", nil
	end
	if which == "Harvesters" then
		ShopPage.Open("Pets", nil)
	elseif id == "Shop" and not root.Visible then
		ShopPage.Open("Packs", nil)
	elseif id == "Season" then
		SeasonPage.Reset()
	end
	if root.Visible then
		M.Render(true)
	else
		ctx.togglePanel(root, true)
	end
	if which == "Harvesters" then
		task.delay(0.35, function()
			local list = pageHolder:FindFirstChild("ShopList") :: ScrollingFrame?
			local title = list and list:FindFirstChild("HarvesterTitle") :: GuiObject?
			if list and title then
				list.CanvasPosition = Vector2.new(0, title.AbsolutePosition.Y - list.AbsolutePosition.Y + list.CanvasPosition.Y - 8)
			end
		end)
	end
	if id == "Shop" then
		StoreRemote:FireServer("open")
		ctx.lesson("shop") -- the first time: "You can earn it all by playing!"
	end
end

function M.OnState(s: any)
	state = s
	if ctx.hot then
		local ready = SeasonPage.Ready(s.season) > 0
		ctx.hot("shop", ready)
		local dot = tabs.Season and tabs.Season:FindFirstChild("Dot") :: GuiObject?
		if dot then
			dot.Visible = ready
		end
	end
	M.Render()
end

function M.Tab(): string
	return tab
end

-- ctx = { togglePanel, register(frame), rarityColor, commas, lesson, preferredInput, openChoice, openFighterChoice }
function M.Init(c: any)
	ctx = c
	ShopMoments.Init()
	gui = new("ScreenGui", { Name = "PetMenuGui", ResetOnSpawn = false, IgnoreGuiInset = true, ClipToDeviceSafeArea = false, DisplayOrder = 8, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	root = new("Frame", { Name = "PetMenu", Position = UiKit.FULL.Position, Size = UiKit.FULL.Size, BackgroundColor3 = INK, BackgroundTransparency = 0.6, Visible = false }, gui)
	local holder = new("Frame", { Name = "Holder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 14), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1 }, root)
	scale = new("UIScale", {}, holder)
	window = new("Frame", { Name = "Window", Active = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = INK }, holder)
	new("UIScale", {}, window)
	floor = UiKit.Window(window, TABS[1].floor, HEAD)
	pageHolder = new("Frame", { Name = "Page", BackgroundTransparency = 1, ZIndex = 2 }, window)
	foot = new("Frame", { Name = "Foot", BackgroundTransparency = 1, ZIndex = 2 }, window)
	footScale = new("UIScale", {}, foot)
	for _, t in ipairs(TABS) do
		local b = new("TextButton", { Name = "Tab_" .. t.id, BackgroundColor3 = INK, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(150, 54), ZIndex = 5 }, window)
		UiKit.Round(b, 12)
		Text(b, t.id, 28, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6 }, true)
		UiKit.Lively(b, 1.05)
		b.Activated:Connect(function()
			Sounds.Play("click")
			M.Go(t.id)
		end)
		if t.id == "Season" then -- a season gift waits (the Shop button has the same dot)
			local dot = new("Frame", { Name = "Dot", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 4), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = UiKit.RED, Visible = false, ZIndex = 7 }, b)
			UiKit.Round(dot, 8)
			new("UIStroke", { Color = INK, Thickness = 2 }, dot)
		end
		tabs[t.id] = b
	end
	local bag = new("Frame", { Name = "Purse", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -92, 0, 10), Size = UDim2.fromOffset(0, 56), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, ZIndex = 5 }, window)
	purseScale = new("UIScale", {}, bag)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, bag)
	UiKit.Coin(bag, 34)
	purse = Text(bag, "0", 32, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2 }, true)
	-- "Close" sits on the outer frame: the controller code of the panels looks for it there
	local close = Button(window, "X", UiKit.RED, { Name = "CloseButton", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(58, 56), ZIndex = 6 }, function()
		ctx.togglePanel(nil)
	end)
	M.Close = close
	ctx.register(root)
	root:GetPropertyChangedSignal("Visible"):Connect(onVisible)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	player:GetAttributeChangedSignal("FightLuck"):Connect(function()
		if refresh.luck then
			refresh.luck()
		end
	end)
	fit()
end

return M
