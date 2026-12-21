--!strict
-- Stage 24A (D-113): the small menu in the top-left corner. The user asked for few buttons on
-- screen and the small controls (go home, shop, Arena and so on) in the top left. Our own look:
-- round moonlit tiles with a picture and one word; the key shows in a corner on a computer.
-- It sits just under Roblox's own top bar (the ScreenGui keeps the top-bar inset), so it never
-- covers the Roblox menu, the phone thumbstick or the jump button.
--   * at most 8 tiles in the row; rarely used ones are in the "More" list under it
--   * hover, long-press or controller selection shows a short tip (a few words)
--   * a dot marks a tile with something to claim; "More" gets the dot of what it hides
--   * controller: D-pad up (outside a fight) puts the selection on the first tile
-- Display only: every tile calls a function given by its owner (GameplayClient or Panels).
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local M = {}

M.TILE = 54 -- width; height is TILE + 4. Still 44 px on a small phone (HUD scale 0.82).
M.GAP = 6
M.MAX_IN_ROW = 8

export type Def = {
	id: string,
	icon: string,
	label: string,
	tip: string,
	key: Enum.KeyCode?,
	more: boolean?, -- in the More list instead of the row
	order: number,
	onClick: () -> (),
}

type Item = {
	def: Def,
	button: TextButton,
	dot: Frame,
	keyBadge: TextLabel?,
	caption: TextLabel,
	shown: boolean,
	hot: boolean,
	tipText: string,
}

local MOON = Color3.fromRGB(226, 232, 255)
local TILE_BG = Color3.fromRGB(28, 32, 58)
local TILE_STROKE = Color3.fromRGB(120, 130, 210)
local HOT = Color3.fromRGB(255, 196, 70)

local items: { [string]: Item } = {}
local ordered: { Item } = {}
local row: Frame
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
	local i = Instance.new(className)
	for k, v in pairs(props) do
		(i :: any)[k] = v
	end
	if parent then
		i.Parent = parent
	end
	return i
end

local function round(parent: Instance, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
end

-- The HUD draws by global ZIndex, so a tile and everything in it get their own level (the
-- frame of the More list must not cover its own tiles, and the left column must not show
-- through them).
local function lift(object: GuiObject, z: number)
	object.ZIndex = z
	for _, d in ipairs(object:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex = z + 1
		end
	end
end

-- Where a row tile starts, in the row's own (unscaled) pixels.
local function xInRow(b: GuiObject): number
	local scale = row.AbsoluteSize.Y / math.max(1, row.Size.Y.Offset)
	return (b.AbsolutePosition.X - row.AbsolutePosition.X) / math.max(0.01, scale)
end

local function showTip(item: Item?)
	if not tip then
		return
	end
	if not item or not item.button.Visible then
		tip.Visible = false
		return
	end
	local b = item.button
	local key = item.def.key
	local keyText = if key and keysShown then "  [" .. key.Name .. "]" else ""
	tip.Text = item.tipText .. keyText
	tip.Position = UDim2.fromOffset(xInRow(b), M.TILE + 8)
	tip.Visible = true
end

local function tile(def: Def, parent: Instance, wide: boolean): Item
	local w = if wide then 190 else M.TILE
	local h = if wide then 46 else M.TILE + 4
	local b = make("TextButton", {
		Name = "Btn_" .. def.id,
		LayoutOrder = def.order,
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = TILE_BG,
		BackgroundTransparency = 0.15,
		AutoButtonColor = true,
		Text = "",
		Active = true, -- a click on the menu is not a punch
		Selectable = true,
	}, parent)
	round(b, 12)
	make("UIStroke", { Name = "Edge", Thickness = 2, Color = TILE_STROKE, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	local icon = make("TextLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		TextScaled = true,
		Text = def.icon,
		Position = if wide then UDim2.fromOffset(8, 7) else UDim2.fromOffset(10, 4),
		Size = if wide then UDim2.fromOffset(32, 32) else UDim2.fromOffset(M.TILE - 20, M.TILE - 22),
	}, b)
	local caption = make("TextLabel", {
		Name = "Caption",
		BackgroundTransparency = 1,
		TextColor3 = MOON,
		Font = Enum.Font.GothamBold,
		TextSize = if wide then 16 else 11,
		TextXAlignment = if wide then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
		Text = def.label,
		Position = if wide then UDim2.fromOffset(48, 0) else UDim2.new(0, 0, 1, -18),
		Size = if wide then UDim2.new(1, -86, 1, 0) else UDim2.new(1, 0, 0, 16),
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, b)
	local keyBadge: TextLabel? = nil
	if def.key then
		keyBadge = make("TextLabel", {
			Name = "Key",
			AnchorPoint = Vector2.new(1, 0),
			Position = if wide then UDim2.new(1, -8, 0.5, -10) else UDim2.new(1, -2, 0, 2),
			Size = UDim2.fromOffset(if wide then 26 else 15, if wide then 20 else 15),
			BackgroundColor3 = MOON,
			BackgroundTransparency = 0.1,
			TextColor3 = Color3.fromRGB(24, 26, 46),
			Font = Enum.Font.GothamBold,
			TextSize = if wide then 13 else 10,
			Text = def.key.Name,
		}, b)
		round(keyBadge :: TextLabel, 4)
	end
	local dot = make("Frame", {
		Name = "Dot",
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = HOT,
		Visible = false,
	}, b)
	round(dot, 6)
	lift(b, if wide then 7 else 5)
	local item: Item = { def = def, button = b, dot = dot, keyBadge = keyBadge, caption = caption, shown = true, hot = false, tipText = def.tip }
	b.Activated:Connect(function()
		M.Press(def.id)
	end)
	if not wide then
		b.MouseEnter:Connect(function()
			showTip(item)
		end)
		b.MouseLeave:Connect(function()
			if tip and tip.Visible then
				tip.Visible = false
			end
		end)
		b.SelectionGained:Connect(function()
			showTip(item)
		end)
		b.SelectionLost:Connect(function()
			showTip(nil)
		end)
		b.TouchLongPress:Connect(function(_, state)
			if state == Enum.UserInputState.Begin then
				showTip(item)
				task.delay(2, function()
					if tip and tip.Text:sub(1, #item.tipText) == item.tipText then
						tip.Visible = false
					end
				end)
			end
		end)
	end
	return item
end

local function refreshDots()
	local hiddenHot = false
	for _, item in ipairs(ordered) do
		item.dot.Visible = item.hot and item.shown
		local edge = item.button:FindFirstChild("Edge") :: UIStroke?
		if edge then
			edge.Color = if item.hot then HOT else TILE_STROKE
			edge.Transparency = if item.hot then 0 else 0.35
		end
		if item.def.more and item.hot and item.shown then
			hiddenHot = true
		end
	end
	if moreDot then
		moreDot.Visible = hiddenHot
	end
end

local function refreshShown()
	local anyMore = false
	for _, item in ipairs(ordered) do
		item.button.Visible = item.shown
		if item.def.more and item.shown then
			anyMore = true
		end
		if item.keyBadge then
			item.keyBadge.Visible = keysShown
		end
	end
	if moreButton then
		moreButton.Visible = anyMore
		if not anyMore and moreList then
			moreList.Visible = false
		end
	end
	refreshDots()
end

-- Builds the row. `gui` is the HUD ScreenGui (top-bar inset kept), so (0, 0) is just under
-- the Roblox top bar.
function M.Init(gui: ScreenGui, input: () -> string)
	preferredInput = input
	row = make("Frame", {
		Name = "TopMenu",
		Position = UDim2.fromOffset(10, 8),
		Size = UDim2.fromOffset(0, M.TILE + 4),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, gui)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, M.GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	-- the tip is placed from the row's corner: it lives in a holder at the row's spot
	local holder = make("Frame", { Name = "TipHolder", Position = row.Position, Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1, ZIndex = 8 }, gui)
	tip = make("TextLabel", {
		Name = "Tip",
		Size = UDim2.fromOffset(0, 26),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Color3.fromRGB(14, 16, 32),
		BackgroundTransparency = 0.1,
		TextColor3 = MOON,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		Visible = false,
		ZIndex = 8,
	}, holder)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, tip)
	round(tip, 6)

	moreButton = make("TextButton", {
		Name = "Btn_more",
		LayoutOrder = 1000,
		Size = UDim2.fromOffset(M.TILE, M.TILE + 4),
		BackgroundColor3 = TILE_BG,
		BackgroundTransparency = 0.15,
		Text = "",
		Selectable = true,
	}, row)
	round(moreButton, 12)
	make("UIStroke", { Name = "Edge", Thickness = 2, Color = TILE_STROKE, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, moreButton)
	make("TextLabel", { Name = "Icon", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 2), Size = UDim2.fromOffset(M.TILE - 20, M.TILE - 20), Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = MOON, Text = "•••" }, moreButton)
	make("TextLabel", { Name = "Caption", BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, -18), Size = UDim2.new(1, 0, 0, 16), TextColor3 = MOON, Font = Enum.Font.GothamBold, TextSize = 11, Text = "More" }, moreButton)
	moreDot = make("Frame", { Name = "Dot", Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = HOT, Visible = false }, moreButton)
	round(moreDot, 6)
	lift(moreButton, 5)
	lift(tip, 9)

	moreList = make("Frame", {
		Name = "MoreList",
		Position = UDim2.fromOffset(10, M.TILE + 4 + 8 + 4),
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Color3.fromRGB(16, 18, 36),
		BackgroundTransparency = 0.08,
		Visible = false,
		Active = true,
		ZIndex = 6,
	}, gui)
	round(moreList, 12)
	make("UIStroke", { Thickness = 2, Color = TILE_STROKE, Transparency = 0.3 }, moreList)
	make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, moreList)
	-- two columns, so it stays short enough for a phone held sideways
	make("UIGridLayout", {
		CellSize = UDim2.fromOffset(190, 46),
		CellPadding = UDim2.fromOffset(6, 6),
		FillDirection = Enum.FillDirection.Horizontal,
		FillDirectionMaxCells = 2,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, moreList)

	local function hover()
		if tip then
			tip.Text = "More buttons"
			tip.Position = UDim2.fromOffset(xInRow(moreButton), M.TILE + 8)
			tip.Visible = not moreList.Visible
		end
	end
	moreButton.MouseEnter:Connect(hover)
	moreButton.SelectionGained:Connect(hover)
	moreButton.MouseLeave:Connect(function()
		tip.Visible = false
	end)
	moreButton.Activated:Connect(function()
		M.Press("more")
	end)
	refreshShown()
end

-- Adds one tile. Returns its button (for tests and focus).
function M.Add(def: Def): TextButton
	local item = tile(def, if def.more then moreList else row, def.more == true)
	items[def.id] = item
	table.insert(ordered, item)
	refreshShown()
	return item.button
end

-- What a tap on a tile does ("more" is the More tile). Also used by the Studio UI test.
function M.Press(id: string): boolean
	if id == "more" then
		tip.Visible = false
		M.ToggleMore()
		return true
	end
	local item = items[id]
	if not item or not item.shown then
		return false
	end
	showTip(nil)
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
	if item then
		item.button.BackgroundTransparency = if dim then 0.55 else 0.15
		local icon = item.button:FindFirstChild("Icon") :: TextLabel?
		if icon then
			icon.TextTransparency = if dim then 0.45 else 0
		end
	end
end

function M.SetCaption(id: string, text: string)
	local item = items[id]
	if item then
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

-- Controller: put the selection on the first tile shown.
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
	return object ~= nil and (object:IsDescendantOf(row) or object:IsDescendantOf(moreList))
end

-- The whole row glows for a few seconds (the "your buttons are up here" lesson).
function M.Glow(seconds: number)
	for _, item in ipairs(ordered) do
		local edge = item.button:FindFirstChild("Edge") :: UIStroke?
		if edge and item.shown and not item.def.more then
			edge.Color = HOT
			edge.Transparency = 0
			edge.Thickness = 3
			local t = TweenService:Create(edge, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, math.max(1, math.floor(seconds / 1.2)), true), { Thickness = 5 })
			t:Play()
			t.Completed:Connect(function()
				edge.Thickness = 2
				refreshDots()
			end)
		end
	end
end

-- One tile glows for a few seconds, so a lesson can show where its button is. A tile inside
-- More makes the More tile glow instead.
function M.GlowOne(id: string, seconds: number)
	local item = items[id]
	if not item then
		return
	end
	local button: GuiObject = if item.def.more then moreButton else item.button
	local edge = button:FindFirstChild("Edge") :: UIStroke?
	if not edge or not button.Visible then
		return
	end
	edge.Color = HOT
	edge.Transparency = 0
	edge.Thickness = 3
	local t = TweenService:Create(edge, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, math.max(1, math.floor(seconds / 1.2)), true), { Thickness = 5 })
	t:Play()
	t.Completed:Connect(function()
		edge.Thickness = 2
		edge.Color = TILE_STROKE
		edge.Transparency = 0.35
		refreshDots() -- a tile with something to claim keeps its warm edge
	end)
end

-- For FightScreen.Slide: the row and the More list.
function M.Frames(): (Frame, Frame)
	return row, moreList
end

return M
