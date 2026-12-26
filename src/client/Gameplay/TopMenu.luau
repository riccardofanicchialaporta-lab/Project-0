--!strict
-- D-146: the few buttons that are always on screen, as coloured plates with a drawn picture that stands out.
--   * the places (Farm, Plaza, Arena) and "More" are small round plates in Roblox's own top row
--   * Shop, Bag and Pets are three big plates: at the left middle, on a phone beside the Coins
--   * everything else is a row in the More list
--   * hover, long-press or controller selection shows a short tip (a few words)
--   * a red dot marks what has something to claim; "More" gets the dot of what it hides
--   * controller: D-pad up (outside a fight) puts the selection on the first button
-- Display only: every button calls a function given by its owner (GameplayClient or Panels).
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local UiKit = require(script.Parent:WaitForChild("UiKit")) :: any
local Icons = require(script.Parent:WaitForChild("Icons")) :: any

local M = {}

M.ROUND = 44 -- a round icon in the top row (still a full thumb on a phone)
M.TILE = 72 -- a side tile
M.GAP = 10
M.STEP = 16 -- between the side tiles: their pictures stand out at the top

export type Def = {
	id: string,
	icon: string,
	label: string,
	tip: string,
	key: Enum.KeyCode?,
	more: boolean?, -- in the More list
	side: boolean?, -- one of the tiles at the left
	order: number,
	onClick: () -> (),
}

type Item = {
	def: Def,
	button: TextButton,
	dot: Frame,
	keyBadge: TextLabel?,
	caption: TextLabel?,
	shown: boolean,
	hot: boolean,
	tipText: string,
}

local INK, WHITE = UiKit.INK :: Color3, UiKit.WHITE :: Color3
local RIM = INK
local PLATE: { [string]: Color3 } = { shop = UiKit.GREEN, bag = UiKit.BLUE, pets = UiKit.PURPLE, farm = UiKit.GOLD, spawn = Color3.fromRGB(80, 220, 200), arena = UiKit.RED, more = UiKit.GREY }
local HOT = UiKit.GOLD :: Color3

local items: { [string]: Item } = {}
local ordered: { Item } = {}
local topHolder: Frame -- stands in Roblox's top row; the buttons slide inside it
local row: Frame
local sideHolder: Frame
local side: Frame
local moreList: Frame
local moreButton: TextButton
local moreDot: Frame
local tip: TextLabel
local keysShown = true
local preferredInput: () -> string = function()
	return "KeyboardAndMouse"
end
local onOpenMore: (() -> ())? = nil

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	return UiKit.New(className, props, parent)
end

-- The HUD draws by global ZIndex, so a button and everything in it get their own level.
local function lift(object: GuiObject, z: number)
	object.ZIndex = z
	for _, d in ipairs(object:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex = z + 1
		end
	end
end

local function hudScale(): number
	return math.max(0.01, row.AbsoluteSize.Y / math.max(1, row.Size.Y.Offset))
end

local tipRun = 0
local function showTip(b: GuiObject?, text: string?)
	tipRun += 1
	if not tip then
		return
	end
	if not b or not text or not b.Visible then
		tip.Visible = false
		return
	end
	local gui = tip.Parent :: ScreenGui
	local s = hudScale()
	local at = (b.AbsolutePosition - gui.AbsolutePosition) / s
	local size = b.AbsoluteSize / s
	tip.Text = text
	if b:IsDescendantOf(side) then -- beside a tile, under a round icon
		tip.AnchorPoint = Vector2.new(0, 0.5)
		tip.Position = UDim2.fromOffset(at.X + size.X + 10, at.Y + size.Y / 2)
	else
		tip.AnchorPoint = Vector2.new(0, 0)
		tip.Position = UDim2.fromOffset(at.X, at.Y + size.Y + 8)
	end
	tip.Visible = true
end
local function tipOf(item: Item): string
	local key = item.def.key
	return item.tipText .. (if key and keysShown then "  [" .. key.Name .. "]" else "")
end

local function tips(b: GuiButton, text: () -> string)
	b.MouseEnter:Connect(function()
		showTip(b, text())
	end)
	b.MouseLeave:Connect(function()
		showTip(nil)
	end)
	b.SelectionGained:Connect(function()
		showTip(b, text())
	end)
	b.SelectionLost:Connect(function()
		showTip(nil)
	end)
	b.TouchLongPress:Connect(function(_, state)
		if state == Enum.UserInputState.Begin then
			showTip(b, text())
			local run = tipRun
			task.delay(2, function()
				if run == tipRun then
					showTip(nil)
				end
			end)
		end
	end)
end

-- the picture grows a little under the mouse
local function lively(b: GuiButton)
	local icon = b:FindFirstChild("Icon")
	local grow = UiKit.New("UIScale", {}, icon)
	local function over(on: boolean)
		UiKit.Tween(grow, 0.16, { Scale = if on then 1.16 else 1 }, Enum.EasingStyle.Back)
	end
	b.MouseEnter:Connect(function()
		over(true)
	end)
	b.MouseLeave:Connect(function()
		over(false)
	end)
	b.SelectionGained:Connect(function()
		over(true)
	end)
	b.SelectionLost:Connect(function()
		over(false)
	end)
end

local function addDot(b: GuiObject, at: UDim2, size: number): Frame
	return UiKit.Dot(b, { AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Size = UDim2.fromOffset(size, size), Visible = false })
end

local function roundIcon(id: string, order: number, parent: Instance): TextButton
	local b = make("TextButton", {
		Name = "Btn_" .. id,
		LayoutOrder = order,
		Size = UDim2.fromOffset(M.ROUND, M.ROUND),
		BackgroundColor3 = INK,
		AutoButtonColor = false,
		Text = "",
		Active = true, -- a click on the menu is not a punch
		Selectable = true,
	}, parent)
	UiKit.Round(b, M.ROUND / 2)
	local face = make("Frame", { Name = "Face", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -7) }, b)
	UiKit.Plate(face, PLATE[id] or UiKit.GREY, 100)
	make("UIStroke", { Name = "Edge", Thickness = 0, Color = HOT, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	return b
end

local function build(def: Def): Item
	local picture = if def.id == "spawn" then "plaza" elseif Icons.Has(def.id) then def.id else def.icon
	local b: TextButton
	local dot: Frame
	local caption: TextLabel? = nil
	local keyBadge: TextLabel? = nil
	local z = 5
	if def.more then
		z = 7
		b = make("TextButton", { Name = "Btn_" .. def.id, LayoutOrder = def.order, Size = UDim2.fromOffset(200, 46), BackgroundColor3 = UiKit.CARD, AutoButtonColor = false, Text = "", Active = true, Selectable = true }, moreList)
		UiKit.Plate(b, UiKit.CARD, 12)
		make("UIStroke", { Name = "Edge", Thickness = 3, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		Icons.Make(b, picture, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(27, 21), Size = UDim2.fromOffset(50, 50) })
		caption = UiKit.Text(b, def.label, 18, { Name = "Caption", Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -84, 1, 0) }, true)
		if def.key then
			keyBadge = UiKit.Text(b, def.key.Name, 14, { Name = "Key", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 20, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = UiKit.SOFT })
		end
		dot = addDot(b, UDim2.new(1, -4, 0, 4), 22)
	elseif def.side then
		b = make("TextButton", { Name = "Btn_" .. def.id, LayoutOrder = def.order, Size = UDim2.fromOffset(M.TILE, M.TILE), BackgroundColor3 = INK, AutoButtonColor = false, Text = "", Active = true, Selectable = true }, side)
		UiKit.Round(b, 19)
		local face = make("Frame", { Name = "Face", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -9) }, b)
		UiKit.Plate(face, PLATE[def.id] or UiKit.GREY, 16)
		make("UIStroke", { Name = "Edge", Thickness = 0, Color = RIM, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		Icons.Make(b, picture, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.fromOffset(66, 66) })
		caption = UiKit.Text(b, def.label, 19, { Name = "Caption", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), Size = UDim2.new(1, 20, 0, 22), TextXAlignment = Enum.TextXAlignment.Center }, true)
		dot = addDot(b, UDim2.new(1, -2, 0, 0), 26)
	else
		b = roundIcon(def.id, def.order, row)
		Icons.Make(b, picture, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(0.82, 0.82) })
		dot = addDot(b, UDim2.new(1, -4, 0, 5), 20)
	end
	lift(b, z)
	lively(b)
	local item: Item = { def = def, button = b, dot = dot, keyBadge = keyBadge, caption = caption, shown = true, hot = false, tipText = def.tip }
	b.Activated:Connect(function()
		M.Press(def.id)
	end)
	if not def.more then
		tips(b, function(): string
			return tipOf(item)
		end)
	end
	return item
end

local function refreshDots()
	local hiddenHot = false
	for _, item in ipairs(ordered) do
		item.dot.Visible = item.hot and item.shown
		if item.def.more and item.hot and item.shown then
			hiddenHot = true
		end
	end
	if moreDot then
		moreDot.Visible = hiddenHot
	end
end

local function refreshShown()
	local anyMore, many = false, 0
	for _, item in ipairs(ordered) do
		item.button.Visible = item.shown
		if item.def.more and item.shown then
			anyMore = true
			many += 1
		end
		if item.keyBadge then
			item.keyBadge.Visible = keysShown
		end
	end
	if moreList then -- two columns, one while there is a single button (a width of its own: a grid cannot find it by itself)
		moreList.Size = UDim2.fromOffset(if many > 1 then 440 else 228, 0)
	end
	if moreButton then
		moreButton.Visible = anyMore
		if not anyMore and moreList then
			moreList.Visible = false
		end
	end
	refreshDots()
end

-- Is this a low screen (a phone on its side)?
function M.Low(): boolean
	local gui = topHolder.Parent :: ScreenGui
	return gui.AbsoluteSize.Y < 480
end

-- Where the buttons stand on this screen. Roblox says how much of its top row is free.
local function place()
	local gui = topHolder.Parent :: ScreenGui
	local s = hudScale()
	local free = GuiService.TopbarInset
	local high = if free.Height > 0 then free.Height else 58
	local left = math.max(free.Min.X - gui.AbsolutePosition.X, 0) + 6
	-- a round button is 44 real pixels at least, also where the HUD is drawn smaller
	local r = math.max(M.ROUND, math.ceil(M.ROUND / s))
	for _, b in ipairs(row:GetChildren()) do
		if b:IsA("GuiButton") then
			b.Size = UDim2.fromOffset(r, r);
			(b:FindFirstChildOfClass("UICorner") :: UICorner).CornerRadius = UDim.new(0.5, 0)
		end
	end
	topHolder.Position = UDim2.fromOffset(left / s, -(high / 2) / s - r / 2)
	topHolder.Size = UDim2.fromOffset(4 * r + 3 * M.GAP, r)
	moreList.Position = UDim2.fromOffset(left / s, 8)
	local list = side:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	if M.Low() then
		list.FillDirection = Enum.FillDirection.Horizontal
		sideHolder.AnchorPoint = Vector2.zero
		list.Padding = UDim.new(0, M.GAP)
		sideHolder.Position = UDim2.fromOffset(262, 14)
		sideHolder.Size = UDim2.fromOffset(3 * M.TILE + 2 * M.GAP, M.TILE)
	else
		list.FillDirection = Enum.FillDirection.Vertical
		sideHolder.AnchorPoint = Vector2.new(0, 0.5)
		list.Padding = UDim.new(0, M.STEP)
		-- left middle, but always above the Coins, Level and Luck in the corner
		local tall = gui.AbsoluteSize.Y / s
		sideHolder.Position = UDim2.fromOffset(14, math.max(math.min(tall * 0.42, tall - 372), 144))
		sideHolder.Size = UDim2.fromOffset(M.TILE, 3 * M.TILE + 2 * M.STEP)
	end
end

-- `gui` is the HUD ScreenGui (top-bar inset kept), so (0, 0) is just under the Roblox top row.
function M.Init(gui: ScreenGui, input: () -> string)
	preferredInput = input
	topHolder = make("Frame", { Name = "TopRow", Size = UDim2.fromOffset(4 * (M.ROUND + M.GAP), M.ROUND), BackgroundTransparency = 1, ZIndex = 5 }, gui)
	row = make("Frame", { Name = "TopMenu", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 }, topHolder)
	row.Size = UDim2.new(1, 0, 0, M.ROUND)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, M.GAP), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	sideHolder = make("Frame", { Name = "SideRow", BackgroundTransparency = 1, ZIndex = 5 }, gui)
	side = make("Frame", { Name = "SideMenu", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 }, sideHolder)
	make("UIListLayout", { Padding = UDim.new(0, M.GAP), SortOrder = Enum.SortOrder.LayoutOrder }, side)

	tip = UiKit.Text(gui, "", 15, { Name = "Tip", Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = INK, BackgroundTransparency = 0.1, Visible = false, ZIndex = 9 })
	tip:SetAttribute("Skip", true)
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, tip)
	UiKit.Round(tip, 8)

	moreButton = roundIcon("more", 1000, row)
	local bars = make("Frame", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 17), BackgroundTransparency = 1 }, moreButton)
	for i = 0, 2 do
		local bar = make("Frame", { Position = UDim2.fromOffset(0, i * 6.5), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = WHITE }, bars)
		UiKit.Round(bar, 2)
		make("UIStroke", { Color = INK, Thickness = 1.5 }, bar)
	end
	moreDot = addDot(moreButton, UDim2.new(1, -4, 0, 5), 20)
	lift(moreButton, 5)
	lively(moreButton)

	moreList = make("Frame", { Name = "MoreList", Size = UDim2.fromOffset(440, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = UiKit.DARK, Visible = false, Active = true, ZIndex = 6 }, gui)
	for _, o in ipairs({ moreList, row, side } :: { Instance }) do
		o:SetAttribute("Skip", true)
	end
	UiKit.Round(moreList, 20)
	make("UIStroke", { Thickness = 5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, moreList)
	make("UIStroke", { Thickness = 2, Color = UiKit.LINE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, BorderStrokePosition = Enum.BorderStrokePosition.Inner }, moreList)
	make("UIPadding", { PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, moreList)
	-- two columns, so it stays short enough for a phone held sideways
	make("UIGridLayout", { CellSize = UDim2.fromOffset(200, 48), CellPadding = UDim2.fromOffset(12, 12), FillDirection = Enum.FillDirection.Horizontal, FillDirectionMaxCells = 2, SortOrder = Enum.SortOrder.LayoutOrder }, moreList)

	tips(moreButton, function(): string
		return "More"
	end)
	moreButton.Activated:Connect(function()
		M.Press("more")
	end)
	place()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	row:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
	refreshShown()
end

-- Adds one button. Returns it (for tests and focus).
function M.Add(def: Def): TextButton
	local item = build(def)
	items[def.id] = item
	table.insert(ordered, item)
	place()
	refreshShown()
	return item.button
end

-- What a tap on a button does ("more" opens the More list). Also used by the Studio UI test.
function M.Press(id: string): boolean
	showTip(nil)
	if id == "more" then
		M.ToggleMore()
		return true
	end
	local item = items[id]
	if not item or not item.shown then
		return false
	end
	if item.def.more and moreList.Visible then
		moreList.Visible = false
	end
	item.def.onClick()
	return true
end

function M.Button(id: string): TextButton?
	if id == "more" then
		return moreButton
	end
	local item = items[id]
	return item and item.button
end

function M.SetShown(id: string, shown: boolean)
	local item = items[id]
	if item and item.shown ~= shown then
		item.shown = shown
		refreshShown()
	end
end

function M.SetHot(id: string, hot: boolean, tipText: string?)
	local item = items[id]
	if not item then
		return
	end
	item.tipText = tipText or item.def.tip
	if item.hot ~= hot then
		item.hot = hot
		refreshDots()
	end
end

function M.SetDim(id: string, dim: boolean)
	local item = items[id]
	local icon = item and item.button:FindFirstChild("Icon") :: any
	if icon and icon:IsA("ImageLabel") then
		icon.ImageTransparency = if dim then 0.55 else 0
	elseif icon and icon:IsA("TextLabel") then
		icon.TextTransparency = if dim then 0.55 else 0
	end
end

-- a small lock on a button that needs a pass
function M.SetLock(id: string, on: boolean)
	local item = items[id]
	if not item then
		return
	end
	local lock = item.button:FindFirstChild("Lock") :: any
	if on and not lock then
		lock = Icons.Make(item.button, "lock", { Name = "Lock", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 4, 1, 4), Size = UDim2.fromScale(0.5, 0.5), ZIndex = 8 })
		lock.Name = "Lock"
	end
	if lock then
		lock.Visible = on
	end
end
function M.SetCaption(id: string, text: string)
	local item = items[id]
	if item and item.caption then
		item.caption.Text = text
	end
end

-- Keys show only with a keyboard in use.
function M.OnInput()
	keysShown = preferredInput() == "KeyboardAndMouse"
	refreshShown()
end

function M.ToggleMore(open: boolean?)
	local show = if open == nil then not moreList.Visible else open
	moreList.Visible = show and moreButton.Visible
	if moreList.Visible then
		if onOpenMore then
			onOpenMore()
		end
		if preferredInput() == "Gamepad" then
			for _, item in ipairs(ordered) do
				if item.def.more and item.shown then
					GuiService.SelectedObject = item.button
					break
				end
			end
		end
	else
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(moreList) then
			GuiService.SelectedObject = moreButton
		end
	end
end

function M.OnOpenMore(callback: () -> ())
	onOpenMore = callback
end

function M.MoreOpen(): boolean
	return moreList ~= nil and moreList.Visible
end

-- While a window is open only that window counts: the side tiles step back.
function M.Quiet(on: boolean)
	sideHolder.Visible = not on
end

-- Controller: put the selection on the first button shown.
function M.Focus()
	local first: GuiObject? = nil
	for _, item in ipairs(ordered) do
		if not item.def.more and item.shown and (not first or item.def.order < (first :: any).LayoutOrder) then
			first = item.button
		end
	end
	GuiService.SelectedObject = first or (if moreButton.Visible then moreButton else nil)
end

function M.Contains(object: Instance?): boolean
	return object ~= nil and (object:IsDescendantOf(row) or object:IsDescendantOf(side) or object:IsDescendantOf(moreList))
end

local function glow(button: GuiObject, seconds: number)
	local e = button:FindFirstChild("Edge") :: UIStroke?
	if not e or not button.Visible then
		return
	end
	local edge = e :: UIStroke
	local rest = if button.Parent == moreList then 3 else 0
	edge.Color = HOT
	edge.Thickness = 3
	local t = TweenService:Create(edge, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, math.max(1, math.floor(seconds / 1.2)), true), { Thickness = 7 })
	t:Play()
	t.Completed:Connect(function()
		edge.Thickness = rest
		edge.Color = if rest > 0 then RIM else HOT
	end)
end

-- All buttons glow for a few seconds (the "your buttons are here" lesson).
function M.Glow(seconds: number)
	for _, item in ipairs(ordered) do
		if item.shown and not item.def.more then
			glow(item.button, seconds)
		end
	end
end

-- One button glows for a few seconds, so a lesson can show where it is. One inside More makes
-- the More button glow instead.
function M.GlowOne(id: string, seconds: number)
	local item = items[id]
	if item then
		glow(if item.def.more then moreButton else item.button, seconds)
	end
end

-- For FightScreen.Slide: the top row, the More list and the side tiles.
function M.Frames(): (Frame, Frame, Frame)
	return row, moreList, side
end

return M
