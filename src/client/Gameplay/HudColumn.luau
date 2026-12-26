--!nonstrict
-- The purse corner (made new on 2026-12-26: user): plates in full colour with their picture standing out at the left.
-- The next step, the Level bar (tap: Level and powers), the Egg Luck bar that fights fill (tap: the eggs), the Coins.
-- At the bottom left; on a phone at the top left, away from the thumbstick (D-136).
-- Only drawing. GameplayClient gives it the state.
local Players = game:GetService("Players")

local Here = script.Parent
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local UiKit = require(Here:WaitForChild("UiKit"))
local Icons = require(Here:WaitForChild("Icons")) :: any
local Sounds = require(Here:WaitForChild("Sounds"))
local ClientSettings = require(Here:WaitForChild("ClientSettings")) :: any

local M = {}
local player = Players.LocalPlayer
local new, Text = UiKit.New, UiKit.Text
local rgb = Color3.fromRGB
local INK, WHITE = UiKit.INK, UiKit.WHITE
M.WIDTH = 236

local ctx: any
local column: any
local goal: Frame
local goalText: TextLabel
local goalIcon: any
local coin: any
local coinText: TextLabel
local coinScale: UIScale
local level: any
local luck: any
local boost: any
local shownCoins: number? = nil
local coinRun = 0
local purse: Frame
local meters: Frame -- Level and Luck: under each other, on a phone side by side
local isLow = false

local function pop(scale: UIScale, big: number)
	scale.Scale = big
	UiKit.Tween(scale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- as wide as its words (a plate cannot size itself: its pattern would follow the padding)
local function fitTo(frame: GuiObject, label: TextLabel, extra: () -> number)
	local function fit()
		local s = math.max(0.01, column.AbsoluteSize.X / math.max(1, column.Size.X.Offset))
		frame.Size = UDim2.new(0, math.floor(label.AbsoluteSize.X / s + extra() + 0.5), 0, frame.Size.Y.Offset)
	end
	label:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	task.defer(fit)
	return fit
end

-- a bright bar with its badge standing out at the left; the whole row is a button
local function meter(parent: Instance, name: string, order: number, icon: string, fillColor: Color3): any
	local row = new("TextButton", { Name = name, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, nil)
	local fill = UiKit.Bar(row, fillColor, { Position = UDim2.fromOffset(17, 5), Size = UDim2.new(1, -17, 0, 36) })
	local back = fill.Parent.Parent
	new("UIStroke", { Color = UiKit.LINE, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, BorderStrokePosition = Enum.BorderStrokePosition.Inner }, fill.Parent)
	local words = Text(back, "", 19, { Position = UDim2.fromOffset(22, 0), Size = UDim2.new(1, -26, 1, 0), TextXAlignment = Enum.TextXAlignment.Center }, true)
	local badge = Icons.Make(row, icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(20, 23), Size = UDim2.fromOffset(62, 62) })
	local mark = Text(badge, "", 22, { Position = UDim2.fromScale(0, 0.04), Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center }, true)
	row.Parent = parent
	return { row = row, fill = fill, back = back, words = words, badge = badge, mark = mark, scale = new("UIScale", {}, badge) }
end

local lastCharge: number? = nil
local function drawLuck()
	local full = Config.FightLuck.full
	local c = tonumber(player:GetAttribute("FightLuck")) or 0
	local lv = tonumber(player:GetAttribute("Level")) or 1
	luck.words.Text = if c >= full then "Open egg!" else string.format(if isLow then "Luck x%.1f" else "x%.1f", Config.LuckOf(lv, c))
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
		while player:GetAttribute("InFight") == true do
			task.wait(0.3)
		end
		task.wait(if lastCharge == nil then 0 else 0.5)
		waiting = false
		drawLuck()
	end)
end

-- a few coins fly from the middle of the screen into the purse
local lastRain = 0
local function rain(gain: number)
	if gain < 20 or os.clock() - lastRain < 1.2 or player:GetAttribute("InFight") == true or ClientSettings.Get("lowEffects") == true or not column.Visible then
		return
	end
	lastRain = os.clock()
	local gui = column:FindFirstAncestorWhichIsA("ScreenGui")
	local s = column.AbsoluteSize.X / math.max(1, column.Size.X.Offset)
	local to = (coin.AbsolutePosition - gui.AbsolutePosition) / s
	local mid = gui.AbsoluteSize / s * Vector2.new(0.5, 0.55)
	for i = 1, math.clamp(math.floor(math.log10(gain) * 3), 4, 10) do
		local c = UiKit.Coin(nil :: any, 32)
		local a = math.random() * 2 * math.pi
		c.ZIndex, c.AnchorPoint = 20, Vector2.zero
		c:SetAttribute("Skinned", true)
		c.Position = UDim2.fromOffset(mid.X, mid.Y)
		c.Parent = gui
		UiKit.Tween(c, 0.22, { Position = UDim2.fromOffset(mid.X + math.cos(a) * 60, mid.Y + math.sin(a) * 44) })
		task.delay(0.22 + i * 0.04, function()
			UiKit.Tween(c, 0.4, { Position = UDim2.fromOffset(to.X + 4, to.Y + 4) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
			c:Destroy()
			pop(coinScale, 1.2)
		end)
	end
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
		rain(n - from)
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

-- c = { commas, mmss, openEggs(), openLevel() }
function M.Build(frame: Frame, c: any)
	ctx = c
	column = frame
	local panel = new("Frame", { Name = "Panel", LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Active = true }, column) -- Active: a click here is not a punch
	panel:SetAttribute("Skip", true)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, panel)

	purse = new("Frame", { Name = "Coins", LayoutOrder = 1, Size = UDim2.fromOffset(150, 54), BackgroundColor3 = WHITE }, panel)
	UiKit.Round(purse, 18)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(126, 72, 22), rgb(66, 32, 14)) }, purse)
	new("UIStroke", { Color = INK, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, purse)
	new("UIStroke", { Color = UiKit.GOLD, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, BorderStrokePosition = Enum.BorderStrokePosition.Inner }, purse)
	coin = UiKit.Coin(purse, 76)
	coin.AnchorPoint, coin.Position, coin.Rotation = Vector2.new(0.5, 0.5), UDim2.new(0, 26, 0.5, 0), -10
	coinScale = new("UIScale", {}, coin)
	coinText = Text(purse, "0", 38, { Position = UDim2.fromOffset(68, 0), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = rgb(255, 232, 92) }, true)
	fitTo(purse, coinText, function()
		return if isLow then 70 else 90
	end)

	meters = new("Frame", { Name = "Meters", LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, panel)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, meters)
	level = meter(meters, "Level", 2, "star", UiKit.BLUE)
	level.row.Activated:Connect(function()
		Sounds.Play("click")
		ctx.openLevel()
	end)
	luck = meter(meters, "Luck", 3, "luck", UiKit.GREEN)
	luck.row.Activated:Connect(function()
		Sounds.Play("click")
		ctx.openEggs()
	end)
	task.spawn(function() -- a full bar keeps asking to be used
		while column.Parent do
			if luck.full and column.Visible then
				pop(luck.scale, 1.22)
				luck.fill.BackgroundColor3 = UiKit.GOLD
				task.delay(0.6, function()
					luck.fill.BackgroundColor3 = UiKit.GREEN
				end)
			end
			task.wait(2.4)
		end
	end)

	-- the Welcome Boost, only while it runs
	boost = new("Frame", { Name = "Boost", LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Visible = false }, panel)
	Icons.Make(boost, "bolt", { Position = UDim2.fromOffset(0, -5), Size = UDim2.fromOffset(34, 34) })
	boost = { row = boost, words = Text(boost, "", 18, { Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -38, 1, 0), TextColor3 = rgb(255, 232, 110) }, true) }

	-- the next step: a picture and a few words on a quiet dark strip
	goal = new("Frame", { Name = "Goal", LayoutOrder = 5, Size = UDim2.fromOffset(200, 50) }, panel)
	UiKit.Plate(goal, UiKit.PURPLE, 17, 4)
	goalIcon = Icons.Make(goal, "sprout", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 26, 0.5, -3), Size = UDim2.fromOffset(66, 66), Rotation = -8 })
	goalText = Text(goal, "", 23, { Position = UDim2.fromOffset(64, 0), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X }, true)
	fitTo(goal, goalText, function()
		return if isLow then 54 else 82
	end)

	player:GetAttributeChangedSignal("FightLuck"):Connect(luckChanged)
	player:GetAttributeChangedSignal("Level"):Connect(luckChanged)
	drawLuck()
end

local xp: any = nil
local function drawLevel()
	if not xp then
		return
	elseif xp.max then
		level.words.Text = "MAX"
	elseif isLow then
		level.words.Text = string.format("%d%%", math.floor(math.clamp(xp.now / math.max(1, xp.need), 0, 1) * 100))
	else
		level.words.Text = string.format("%s / %s", ctx.commas(xp.now), ctx.commas(xp.need))
	end
end

-- low = a phone on its side: the corner stands at the top, so the Coins come first
function M.Place(low: boolean)
	isLow = low
	purse.LayoutOrder = if low then 0 else 9
	local list = meters:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	local all = purse.Parent :: Frame
	all.Size = UDim2.new(if low then 1 else 0, if low then 0 else 336, 0, 0);
	(all:FindFirstChildOfClass("UIListLayout") :: UIListLayout).Padding = UDim.new(0, if low then 6 else 14)
	list.FillDirection = Enum.FillDirection.Horizontal -- side by side: the corner stays under the three tiles
	list.Padding = UDim.new(0, if low then 14 else 12)
	for _, m in ipairs({ level, luck }) do -- on a phone short, but high enough for a thumb
		m.row.Size = if low then UDim2.new(0.5, -7, 0, 46) else UDim2.new(if m == level then 0.58 else 0.42, -6, 0, 46)
		m.back.Position, m.back.Size = UDim2.fromOffset(if low then 17 else 24, if low then 10 else 4), UDim2.new(1, if low then -17 else -24, 0, if low then 26 else 38)
		m.words.TextSize = if low then 15 elseif m == level then 21 else 19
		m.badge.Position, m.badge.Size = UDim2.fromOffset(if low then 17 else 26, 23), UDim2.fromOffset(if low then 46 else 66, if low then 46 else 66)
		m.mark.TextSize = if low then 16 else 24
	end
	purse.Size = UDim2.fromOffset(purse.Size.X.Offset, if low then 40 else 54)
	coin.Size, coin.Position = UDim2.fromOffset(if low then 54 else 76, if low then 54 else 76), UDim2.new(0, if low then 18 else 26, 0.5, 0)
	coinText.TextSize, coinText.Position = if low then 29 else 38, UDim2.fromOffset(if low then 50 else 68, 0)
	goal.Size = UDim2.fromOffset(goal.Size.X.Offset, if low then 34 else 50)
	goalIcon.Size, goalIcon.Position = UDim2.fromOffset(if low then 44 else 66, if low then 44 else 66), UDim2.new(0, if low then 18 else 26, 0.5, -2)
	goalText.TextSize, goalText.Position = if low then 16 else 23, UDim2.fromOffset(if low then 42 else 64, 0)
	drawLuck()
	drawLevel()
	goal.LayoutOrder = if low then 5 else 0
end

local lastLevel: number? = nil
local lastGoal = ""
-- view = { goal, icon, tutorial }
function M.State(s: any, view: any)
	goal.Visible = not view.tutorial and view.goal ~= "" -- one instruction at a time
	goalText.Text = view.goal
	if Icons.Has(view.icon) then
		Icons.Set(goalIcon, view.icon)
	end
	if view.icon ~= lastGoal then
		lastGoal = view.icon
		local side = if isLow then 44 else 66
		goalIcon.Size = UDim2.fromOffset(side * 1.5, side * 1.5)
		UiKit.Tween(goalIcon, 0.4, { Size = UDim2.fromOffset(side, side) }, Enum.EasingStyle.Back)
	end
	showCoins(tonumber(s.coins) or 0)

	local lv = tonumber(s.level) or 1
	level.mark.Text = tostring(lv)
	xp = { now = s.xp or 0, need = s.xpToNext or 0, max = s.maxLevel }
	drawLevel()
	if s.maxLevel then
		level.fill.Size = UDim2.fromScale(1, 1)
	else
		UiKit.Tween(level.fill, 0.5, { Size = UDim2.fromScale(math.clamp((s.xp or 0) / math.max(1, s.xpToNext or 1), 0, 1), 1) })
	end
	if lastLevel and lv > lastLevel then
		pop(level.scale, 1.9)
	end
	lastLevel = lv
	luck.row.Visible = not view.tutorial
	local left = s.boostRemaining or 0
	boost.row.Visible = left > 0 and not view.tutorial
	boost.words.Text = "2x crops " .. ctx.mmss(left)
end

return M
