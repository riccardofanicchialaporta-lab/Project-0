--!nonstrict
-- The left side of the main screen, as small as it can be: Coins, the Level bar (tap: Level and
-- powers), the Egg Luck bar that fights fill (tap: the eggs), and one line with the next step.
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
M.WIDTH = 210

local ctx: any
local column: any
local goal: Frame
local goalText: TextLabel
local goalIcon: any
local coin: Frame
local coinText: TextLabel
local coinScale: UIScale
local level: any
local luck: any
local boost: any
local shownCoins: number? = nil
local coinRun = 0

local function pop(scale: UIScale, big: number)
	scale.Scale = big
	UiKit.Tween(scale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- a round badge with a thin bar behind it; the whole row is a button
local function meter(parent: Instance, name: string, order: number, badgeColor: Color3, fillColor: Color3): any
	local row = new("TextButton", { Name = name, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, nil)
	local back = new("Frame", { Position = UDim2.fromOffset(18, 8), Size = UDim2.new(1, -18, 0, 18), BackgroundColor3 = INK }, row)
	UiKit.Round(back, 9)
	local inner = new("Frame", { Position = UDim2.fromOffset(14, 3), Size = UDim2.new(1, -17, 1, -6), BackgroundTransparency = 1 }, back)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = fillColor }, inner)
	UiKit.Round(fill, 6)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(196, 196, 214)) }, fill)
	local words = Text(back, "", 14, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -17, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, FontFace = UiKit.HEAVY })
	local badge = new("Frame", { Size = UDim2.fromOffset(34, 34), BackgroundColor3 = badgeColor }, row)
	UiKit.Round(badge, 17)
	new("UIStroke", { Color = INK, Thickness = 3 }, badge)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(206, 200, 216)) }, badge)
	local mark = Text(badge, "", 17, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center }, true)
	row.Parent = parent
	return { row = row, fill = fill, words = words, badge = badge, mark = mark, scale = new("UIScale", {}, badge) }
end

local lastCharge: number? = nil
local function drawLuck()
	local full = Config.FightLuck.full
	local c = tonumber(player:GetAttribute("FightLuck")) or 0
	local lv = tonumber(player:GetAttribute("Level")) or 1
	luck.words.Text = if c >= full then "Open an egg!" else string.format("Luck x%.1f", Config.LuckOf(lv, c))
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
	local gui = column.Parent
	local s = column.AbsoluteSize.X / math.max(1, column.Size.X.Offset)
	local to = (coin.AbsolutePosition - gui.AbsolutePosition) / s
	local mid = gui.AbsoluteSize / s * Vector2.new(0.5, 0.55)
	for i = 1, math.clamp(math.floor(math.log10(gain) * 3), 4, 10) do
		local c = UiKit.Coin(nil :: any, 24)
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
	new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, panel)

	local purse = new("Frame", { Name = "Coins", LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, panel)
	coin = UiKit.Coin(purse, 32)
	coin.Position = UDim2.fromOffset(1, 1)
	coinScale = new("UIScale", {}, coin)
	coinText = Text(purse, "0", 26, { Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -42, 1, 0), TextColor3 = rgb(255, 222, 84) }, true)

	level = meter(panel, "Level", 2, rgb(255, 186, 48), rgb(74, 186, 255))
	level.row.Activated:Connect(function()
		Sounds.Play("click")
		ctx.openLevel()
	end)
	luck = meter(panel, "Luck", 3, rgb(255, 255, 255), rgb(255, 146, 44))
	Icons.Make(luck.badge, "luck", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(30, 30) })
	luck.row.Activated:Connect(function()
		Sounds.Play("click")
		ctx.openEggs()
	end)
	task.spawn(function() -- a full bar keeps asking to be used
		while column.Parent do
			if luck.full and column.Visible then
				pop(luck.scale, 1.22)
				UiKit.Tween(luck.fill, 0.35, { BackgroundColor3 = rgb(255, 226, 70) })
				task.delay(0.5, function()
					UiKit.Tween(luck.fill, 0.5, { BackgroundColor3 = rgb(255, 146, 44) })
				end)
			end
			task.wait(2.4)
		end
	end)

	-- the Welcome Boost, only while it runs
	boost = new("Frame", { Name = "Boost", LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Visible = false }, panel)
	Icons.Make(boost, "bolt", { Position = UDim2.fromOffset(5, 0), Size = UDim2.fromOffset(24, 24) })
	boost = { row = boost, words = Text(boost, "", 16, { Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -38, 1, 0), TextColor3 = rgb(214, 160, 255), FontFace = UiKit.HEAVY }) }

	-- the next step: a picture and a few words, no box
	goal = new("Frame", { Name = "Goal", LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 40), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, panel)
	goalIcon = Icons.Make(goal, "sprout", { Position = UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(36, 36) })
	goalText = Text(goal, "", 17, { Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -40, 0, 40), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, FontFace = UiKit.HEAVY })

	player:GetAttributeChangedSignal("FightLuck"):Connect(luckChanged)
	player:GetAttributeChangedSignal("Level"):Connect(luckChanged)
	drawLuck()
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
		goalIcon.Size = UDim2.fromOffset(48, 48)
		UiKit.Tween(goalIcon, 0.4, { Size = UDim2.fromOffset(36, 36) }, Enum.EasingStyle.Back)
	end
	showCoins(tonumber(s.coins) or 0)

	local lv = tonumber(s.level) or 1
	level.mark.Text = tostring(lv)
	if s.maxLevel then
		level.words.Text = "MAX"
		level.fill.Size = UDim2.fromScale(1, 1)
	else
		level.words.Text = string.format("%s / %s", ctx.commas(s.xp or 0), ctx.commas(s.xpToNext or 0))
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
