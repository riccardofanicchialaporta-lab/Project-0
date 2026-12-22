--!nonstrict
-- D-124: the left side of the main screen: the next step, Coins, the Level bar, the Egg Luck bar
-- that fights fill (D-123), and small stickers for seeds and the Welcome Boost.
-- Only drawing. GameplayClient gives it the state.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local M = {}
local player = Players.LocalPlayer
local new, Text = UiKit.New, UiKit.Text
local rgb = Color3.fromRGB
local INK, WHITE = UiKit.INK, UiKit.WHITE

local ctx: any
local column: any
local goal: Frame
local goalText: TextLabel
local coinText: TextLabel
local coinScale: UIScale
local level: any
local luck: any
local chips: { [string]: any } = {}
local shownCoins: number? = nil
local coinRun = 0

local function pop(scale: UIScale, big: number)
	scale.Scale = big
	UiKit.Tween(scale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- a round badge with a bar behind it
local function meter(parent: Instance, order: number, badgeColor: Color3, fillColor: Color3, class: string): any
	local row = new(class, { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 }, nil)
	if class == "TextButton" then
		row.Text, row.AutoButtonColor = "", false
	end
	local back = new("Frame", { Position = UDim2.new(0, 20, 0, 7), Size = UDim2.new(1, -20, 0, 26), BackgroundColor3 = INK }, row)
	UiKit.Round(back, 13)
	local inner = new("Frame", { Position = UDim2.fromOffset(16, 4), Size = UDim2.new(1, -20, 1, -8), BackgroundTransparency = 1 }, back)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = fillColor }, inner)
	UiKit.Round(fill, 9)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(196, 196, 214)) }, fill)
	local words = Text(back, "", 16, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -16, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, FontFace = UiKit.HEAVY })
	local badge = new("Frame", { Size = UDim2.fromOffset(40, 40), BackgroundColor3 = badgeColor }, row)
	UiKit.Round(badge, 20)
	new("UIStroke", { Color = INK, Thickness = 3.5 }, badge)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(206, 200, 216)) }, badge)
	local mark = Text(badge, "", 19, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center }, true)
	row.Parent = parent
	return { row = row, fill = fill, words = words, badge = badge, mark = mark, scale = new("UIScale", {}, badge) }
end

local function chip(id: string, order: number, color: Color3, parent: Instance)
	local f = new("Frame", { Name = id, LayoutOrder = order, Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = color, Visible = false }, nil)
	UiKit.Round(f, 10)
	new("UIStroke", { Color = INK, Thickness = 3 }, f)
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, f)
	local l = Text(f, "", 16, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, FontFace = UiKit.HEAVY })
	f.Parent = parent
	chips[id] = { frame = f, label = l }
end
local function setChip(id: string, text: string?)
	local c = chips[id]
	c.frame.Visible = text ~= nil
	c.label.Text = text or ""
end

local lastCharge: number? = nil
local function drawLuck()
	local full = Config.FightLuck.full
	local c = tonumber(player:GetAttribute("FightLuck")) or 0
	local lv = tonumber(player:GetAttribute("Level")) or 1
	luck.words.Text = if c >= full then string.format("LUCK x%.1f  Open an egg!", Config.MaxLuck(lv)) else string.format("Egg luck x%.1f  Fight for more!", Config.LuckOf(lv, c))
	local before = lastCharge
	lastCharge = c
	UiKit.Tween(luck.fill, if before == nil then 0 else 0.9, { Size = UDim2.fromScale(math.clamp(c / full, 0, 1), 1) })
	luck.full = c >= full
	if before and c > before then
		pop(luck.scale, 1.5)
		Sounds.Play(if c >= full then "happy" else "sparkle", if c >= full then 1 else 0.9 + c / full * 0.5, if c >= full then 0.5 else 0.35)
	end
end
-- the bar moves when it can be seen: after the fight
local waiting = false
local function luckChanged()
	if waiting then
		return
	end
	waiting = true
	task.spawn(function()
		while player:GetAttribute("InFight") == true or not luck.row.Visible do
			task.wait(0.3)
			if not luck.row.Visible and player:GetAttribute("InFight") ~= true then
				break
			end
		end
		task.wait(if lastCharge == nil then 0 else 0.5)
		waiting = false
		drawLuck()
	end)
end

local function showCoins(n: number)
	local from = shownCoins
	shownCoins = n
	coinRun += 1
	local run = coinRun
	if from == nil or from == n then
		coinText.Text = ctx.commas(n)
		return
	end
	if n > from then
		pop(coinScale, 1.18)
	end
	task.spawn(function() -- the number runs to its new value
		local start = os.clock()
		while run == coinRun do
			local a = math.min(1, (os.clock() - start) / 0.6)
			coinText.Text = ctx.commas(math.floor(from + (n - from) * (1 - (1 - a) ^ 3) + 0.5))
			if a >= 1 then
				return
			end
			task.wait()
		end
	end)
end

-- c = { commas, mmss, openEggs() }
function M.Build(frame: Frame, c: any)
	ctx = c
	column = frame
	local panel = new("Frame", { Name = "Panel", LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Active = true }, column) -- Active: a click here is not a punch
	panel:SetAttribute("Skip", true)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, panel)

	goal = new("Frame", { Name = "Goal", LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = rgb(70, 104, 246) }, panel)
	UiKit.Round(goal, 14)
	new("UIStroke", { Color = INK, Thickness = 3.5 }, goal)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(200, 198, 216)) }, goal)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, goal)
	goalText = Text(goal, "", 18, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, FontFace = UiKit.HEAVY })

	local purse = new("Frame", { Name = "Coins", LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 }, panel)
	local coin = UiKit.Coin(purse, 38)
	coin.Position = UDim2.fromOffset(1, 1)
	coinScale = new("UIScale", {}, coin)
	coinText = Text(purse, "0", 30, { Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -50, 1, 0), TextColor3 = rgb(255, 222, 84) }, true)

	level = meter(panel, 3, rgb(255, 186, 48), rgb(74, 186, 255), "Frame")
	level.row.Name = "Level"
	luck = meter(panel, 4, rgb(214, 150, 255), rgb(255, 146, 44), "TextButton")
	luck.row.Name = "Luck"
	luck.mark.Text, luck.mark.TextSize = "🍀", 22
	luck.row.Activated:Connect(function()
		Sounds.Play("click")
		ctx.openEggs()
	end)
	task.spawn(function() -- a full bar keeps asking to be used
		while column.Parent do
			if luck.full and column.Visible then
				pop(luck.scale, 1.25)
				UiKit.Tween(luck.fill, 0.35, { BackgroundColor3 = rgb(255, 226, 70) })
				task.delay(0.5, function()
					UiKit.Tween(luck.fill, 0.5, { BackgroundColor3 = rgb(255, 146, 44) })
				end)
			end
			task.wait(1.4)
		end
	end)

	local row = new("Frame", { Name = "Chips", LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, panel)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	new("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 3) }, row)
	chip("seeds", 1, rgb(72, 190, 84), row)
	chip("boost", 2, rgb(172, 84, 246), row)
	chip("grow", 3, rgb(255, 150, 40), row)
	chip("next", 4, rgb(54, 60, 92), row)

	player:GetAttributeChangedSignal("FightLuck"):Connect(luckChanged)
	player:GetAttributeChangedSignal("Level"):Connect(luckChanged)
	drawLuck()
end

local lastLevel: number? = nil
-- view = { goal, tutorial, canGrow, nextText }
function M.State(s: any, view: any)
	goalText.Text = view.goal
	goal.Visible = not view.tutorial -- one instruction at a time
	showCoins(tonumber(s.coins) or 0)

	local kinds, total, name = 0, 0, ""
	for crop, n in pairs(s.seeds or {}) do
		if n > 0 then
			kinds += 1
			total += n
			name = crop
		end
	end
	setChip("seeds", if kinds == 0 then "🌱 No seeds" elseif kinds == 1 then string.format("🌱 %d %s", total, name) else string.format("🌱 %d seeds", total))

	local lv = tonumber(s.level) or 1
	level.mark.Text = tostring(lv)
	if s.maxLevel then
		level.words.Text = "MAX LEVEL"
		level.fill.Size = UDim2.fromScale(1, 1)
	else
		level.words.Text = string.format("%s / %s XP", ctx.commas(s.xp or 0), ctx.commas(s.xpToNext or 0))
		UiKit.Tween(level.fill, 0.5, { Size = UDim2.fromScale(math.clamp((s.xp or 0) / math.max(1, s.xpToNext or 1), 0, 1), 1) })
	end
	if lastLevel and lv > lastLevel then
		pop(level.scale, 1.9)
	end
	lastLevel = lv

	-- a small screen keeps the thumbstick free
	local small = column.Parent.AbsoluteSize.Y < 420
	luck.row.Visible = not view.tutorial
	local boost = s.boostRemaining or 0
	setChip("boost", if boost > 0 and not view.tutorial then "⚡ 2x boost " .. ctx.mmss(boost) else nil)
	setChip("grow", if view.canGrow and not view.tutorial then "🏡 Your farm can grow!" else nil)
	setChip("next", if view.nextText and not view.tutorial and not small then view.nextText else nil)
end

return M
