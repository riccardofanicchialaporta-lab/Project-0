--!nonstrict
-- D-146: the look of every menu (user, 2026-12-25: "that's the style I want our UI"). Plates in full colour
-- with a thick dark edge, a bright inner rim, a soft leaf pattern and a shine; big round words with a dark
-- outline; drawn icons and pets (Art) that stand out of their frames; quiet things are navy blue.
-- Only drawing: it knows nothing about the game's state.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Here = script.Parent
local Sounds = require(Here:WaitForChild("Sounds"))
local ClientSettings = require(Here:WaitForChild("ClientSettings")) :: any
local Art = require(Here:WaitForChild("Art")) :: any

local M = {}
local rgb = Color3.fromRGB
M.INK = rgb(21, 12, 34) -- outlines, wells
M.DARK = rgb(34, 41, 84) -- the inside of a window
M.CARD = rgb(54, 64, 124) -- a card or row on it
M.LINE = rgb(111, 134, 232) -- a thin light edge
M.WHITE = Color3.new(1, 1, 1)
M.SOFT = rgb(190, 200, 238) -- less important words
M.GREEN, M.BLUE, M.RED, M.GOLD, M.GREY = rgb(112, 232, 60), rgb(66, 168, 255), rgb(248, 72, 92), rgb(255, 208, 56), rgb(72, 84, 152)
M.PURPLE = rgb(168, 98, 250)
M.BIG = Font.new("rbxasset://fonts/families/FredokaOne.json")
M.BODY = M.BIG
M.RAYS, M.GLOW, M.PAWS = "rbxassetid://114860366098923", "rbxassetid://90327563459576", "rbxassetid://93109299172727"
M.STAR = "rbxassetid://126487899328735"
M.Art = Art

function M.New(class: string, props: { [string]: any }, parent: Instance?): any
	local i = Instance.new(class)
	for k, v in pairs(props) do
		i[k] = v
	end
	i.Parent = parent
	return i
end
local new = M.New

function M.Round(o: Instance, r: number)
	new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

function M.Tween(o: Instance, t: number, goal: any, style: any?, dir: any?): Tween
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end

------------------------------------------------------------------------------------------
-- Plates: full colour from light (top) to deep (bottom)
------------------------------------------------------------------------------------------
local PLATES = { -- hue, top, bottom, rim
	{ 0.975, rgb(255, 122, 128), rgb(238, 24, 56), rgb(255, 196, 198) }, { 0.06, rgb(255, 178, 84), rgb(248, 92, 20), rgb(255, 226, 180) },
	{ 0.135, rgb(255, 224, 74), rgb(255, 150, 12), rgb(255, 246, 181) }, { 0.31, rgb(164, 255, 74), rgb(34, 197, 47), rgb(230, 255, 176) },
	{ 0.47, rgb(110, 244, 214), rgb(16, 166, 158), rgb(208, 255, 244) }, { 0.585, rgb(102, 220, 255), rgb(31, 125, 255), rgb(201, 243, 255) },
	{ 0.755, rgb(212, 142, 255), rgb(122, 46, 236), rgb(238, 210, 255) }, { 0.9, rgb(255, 154, 214), rgb(232, 48, 140), rgb(255, 214, 238) },
}
local QUIET = { 0, rgb(62, 74, 142), rgb(32, 38, 88), rgb(122, 142, 240) } -- navy: everything that is not the point
local PALE = { 0, rgb(200, 207, 222), rgb(116, 126, 152), rgb(243, 246, 252) } -- Common pets, stone
local function pair(c: Color3): any
	local h, s, v = c:ToHSV()
	if s < 0.24 and v > 0.5 then
		return PALE
	elseif s < 0.24 or v < 0.24 or (h > 0.55 and h < 0.74 and v < 0.64) then
		return QUIET
	end
	local best, gap = PLATES[1], 9
	for _, p in ipairs(PLATES) do
		local d = math.abs(p[1] - h)
		d = math.min(d, 1 - d)
		if d < gap then
			best, gap = p, d
		end
	end
	return best
end
function M.Pair(c: Color3): (Color3, Color3, Color3)
	local p = pair(c)
	return p[2], p[3], p[4]
end

-- Gives a frame or button the colours of a plate. Whoever sets BackgroundColor3 later recolours the plate.
function M.Paint(f: any, color: Color3)
	local known = f:FindFirstChild("Paint")
	local g = known or new("UIGradient", { Name = "Paint", Rotation = 90 }, f)
	local function set(c: Color3)
		local p = pair(c)
		g.Color = ColorSequence.new(p[2], p[3])
		local rim = f:FindFirstChild("PaintRim")
		if rim then
			rim.Color = p[4]
		end
		f.BackgroundColor3 = M.WHITE
	end
	set(color)
	if not known then
		f:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
			if f.BackgroundColor3 ~= M.WHITE then
				set(f.BackgroundColor3)
			end
		end)
	end
end

local SHINE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(0.551, 0.84), NumberSequenceKeypoint.new(0.68, 0.84), NumberSequenceKeypoint.new(0.681, 1),
	NumberSequenceKeypoint.new(0.72, 1), NumberSequenceKeypoint.new(0.721, 0.88), NumberSequenceKeypoint.new(0.76, 0.88), NumberSequenceKeypoint.new(0.761, 1), NumberSequenceKeypoint.new(1, 1),
})
-- The leaf pattern and the slanted light on a plate. They never catch a click.
function M.Decor(f: any, r: number, soft: boolean?, noShine: boolean?)
	local leaves = new("ImageLabel", { Name = "Leaves", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = Art.LEAF, ImageTransparency = if soft then 0.95 else 0.86, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(46, 46), ZIndex = f.ZIndex }, nil)
	leaves:SetAttribute("Plain", true)
	M.Round(leaves, r)
	leaves.Parent = f
	if not noShine then
		local shine = new("Frame", { Name = "Shine", BackgroundColor3 = M.WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = f.ZIndex }, nil)
		shine:SetAttribute("Plain", true)
		M.Round(shine, r)
		new("UIGradient", { Rotation = 18, Transparency = SHINE }, shine)
		shine.Parent = f
	end
end
local function rim(f: Instance, thickness: number)
	new("UIStroke", { Name = "PaintRim", Color = M.WHITE, Thickness = thickness, Transparency = 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, BorderStrokePosition = Enum.BorderStrokePosition.Inner }, f)
end
-- A finished plate on any frame: corner, colours, rim, pattern, light. edge = the dark outline (0: none).
function M.Plate(f: any, color: Color3, r: number, edge: number?, soft: boolean?)
	M.Round(f, r)
	f.BorderSizePixel = 0
	rim(f, if r > 14 then 3 else 2)
	M.Paint(f, color)
	M.Decor(f, r, soft)
	if edge and edge > 0 then
		new("UIStroke", { Name = "Edge", Color = M.INK, Thickness = edge, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	end
end

local SPLIT = ColorSequence.new({ ColorSequenceKeypoint.new(0, M.WHITE), ColorSequenceKeypoint.new(0.52, M.WHITE), ColorSequenceKeypoint.new(0.53, rgb(214, 218, 246)), ColorSequenceKeypoint.new(1, rgb(214, 218, 246)) })
-- Round words with a dark outline. big = a title or a button: a thicker outline and a paler lower half.
function M.Text(parent: Instance, text: string, size: number, props: any?, big: boolean?): TextLabel
	local l = new("TextLabel", { BackgroundTransparency = 1, TextColor3 = M.WHITE, FontFace = M.BIG, TextSize = if big then size else math.floor(size * 0.96 + 0.5), Text = text, Size = UDim2.new(1, 0, 0, size + 8), TextXAlignment = Enum.TextXAlignment.Left }, nil)
	new("UIStroke", { Color = M.INK, Thickness = if big then math.clamp(size * 0.105, 1.6, 7) else math.clamp(size * 0.085, 1.2, 3), LineJoinMode = Enum.LineJoinMode.Round }, l)
	for k, v in pairs(props or {}) do
		l[k] = v
	end
	if big and not l.TextWrapped then
		new("UIGradient", { Name = "Split", Rotation = 90, Color = SPLIT }, l)
	end
	l.Parent = parent
	return l
end

-- White stars that twinkle on something special. at = { { x, y, size }, ... } in parts of the parent.
function M.Sparkles(parent: any, at: { { number } })
	for i, p in ipairs(at) do
		local s = new("ImageLabel", { Name = "Sparkle", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromOffset(p[3], p[3]), Image = M.STAR, ImageTransparency = 0.4, ZIndex = parent.ZIndex + 2 }, parent)
		local grow = new("UIScale", { Scale = 0.55 }, s)
		local time = 0.9 + i % 3 * 0.25
		task.delay(i * 0.37 % 1.1, function()
			if s.Parent then
				TweenService:Create(grow, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.12 }):Play()
				TweenService:Create(s, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { ImageTransparency = 0, Rotation = 18 }):Play()
			end
		end)
	end
end

-- The part that grows: a card grows inside its place, so its neighbours stay where they are.
function M.ScaleOf(b: Instance): UIScale
	local body = b:FindFirstChild("Body") or b
	return body:FindFirstChildOfClass("UIScale") or new("UIScale", {}, body)
end

-- Grows a little under the mouse, a finger or the controller, and gives way when pressed.
function M.Lively(b: GuiButton, big: number?, onHover: ((boolean) -> ())?)
	local s = M.ScaleOf(b)
	local up = big or 1.06
	local over = false
	local function set(on: boolean)
		if over == on then
			return
		end
		over = on
		M.Tween(s, 0.16, { Scale = if on then up else 1 }, Enum.EasingStyle.Back)
		if on then
			Sounds.Play("hover", 1.5, 0.18)
		end
		if onHover then
			onHover(on)
		end
	end
	b.MouseEnter:Connect(function()
		set(true)
	end)
	b.MouseLeave:Connect(function()
		set(false)
	end)
	b.SelectionGained:Connect(function()
		set(true)
	end)
	b.SelectionLost:Connect(function()
		set(false)
	end)
	b.MouseButton1Down:Connect(function()
		M.Tween(s, 0.07, { Scale = 0.95 })
	end)
	b.MouseButton1Up:Connect(function()
		M.Tween(s, 0.18, { Scale = if over then up else 1 }, Enum.EasingStyle.Back)
	end)
end

-- A plate that gives way when pressed. icon: "coin" | "robux" | any icon of Art | nil
function M.Button(parent: Instance, text: string, color: Color3, props: any?, onClick: (() -> ())?, icon: string?): TextButton
	local b = new("TextButton", { BackgroundColor3 = M.INK, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(200, 60) }, nil)
	for k, v in pairs(props or {}) do
		b[k] = v
	end
	b:SetAttribute("Skip", true) -- it is dressed already
	local h = b.Size.Y.Offset
	if h <= 0 then
		h = 60
	end
	local e = if h >= 56 then 4 elseif h >= 40 then 3 else 2 -- the dark edge; below it is thicker
	local r = math.clamp(math.floor(h * 0.28), 8, 22)
	M.Round(b, r + e)
	local face = new("Frame", { Name = "Face", Position = UDim2.fromOffset(e, e), Size = UDim2.new(1, -2 * e, 1, -3 * e), ZIndex = b.ZIndex }, b)
	face:SetAttribute("Plain", true)
	M.Plate(face, color, r)
	b.MouseButton1Down:Connect(function()
		face.Position = UDim2.fromOffset(e, 1.7 * e)
	end)
	local function up()
		face.Position = UDim2.fromOffset(e, e)
	end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
	local row = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = b.ZIndex }, face)
	row:SetAttribute("Plain", true)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, if h >= 50 then 8 else 4), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	if text == "X" and not icon then
		text, icon = "", "x"
	end
	local pic = if text == "" then h * 0.66 else math.max(20, h * 0.62)
	if icon then
		M.Coin(row, pic, icon).ZIndex = b.ZIndex
	end
	local shown = string.upper(text)
	local size = math.clamp(math.floor(h * 0.42), 13, if string.find(text, "\u{E002}", 1, true) then 54 else 36) -- (a price may be big)
	if b.Size.X.Offset > 0 then -- long words get smaller, never cut (a letter is about 0.7 of the text size wide)
		local room = b.Size.X.Offset - 2 * e - 12 - (if icon then pic + 8 else 0)
		size = math.clamp(math.floor(room / (math.max(1, utf8.len(shown) or #shown) * 0.64)), 10, size)
	end
	if text ~= "" then
		M.Text(row, shown, size, { Name = "Label", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = b.ZIndex }, true)
	end
	b.Parent = parent
	M.Lively(b)
	if onClick then
		b.Activated:Connect(function()
			Sounds.Play("click")
			onClick()
		end)
	end
	return b
end

-- A price in Robux: always the same bright green pill. soon = not on sale yet: it says so on a small tag.
function M.Price(parent: Instance, robux: number, props: any, soon: boolean?, onClick: () -> ()): TextButton
	local b = M.Button(parent, "\u{E002} " .. tostring(robux), M.GREEN, props, onClick)
	if soon then
		local tag = M.Sticker(b, "SOON", M.GOLD, { Name = "Soon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -28, 0, 2), Rotation = 8, ZIndex = b.ZIndex + 2 })
		if b.Size.Y.Offset < 70 then -- small on a phone, so it covers no words
			new("UIScale", { Scale = 0.72 }, tag)
		end
	end
	return b
end

-- A bar in a dark well. Returns the coloured part: set its Size to (part, 1).
function M.Bar(parent: Instance, color: Color3, props: any?): Frame
	local back = new("Frame", { BackgroundColor3 = M.INK, Size = UDim2.fromOffset(200, 28) }, nil)
	for k, v in pairs(props or {}) do
		back[k] = v
	end
	back:SetAttribute("Skip", true)
	local round = math.floor(back.Size.Y.Offset / 2)
	M.Round(back, round)
	local well = new("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = rgb(44, 52, 104), ZIndex = back.ZIndex }, back)
	M.Round(well, round)
	local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), ZIndex = back.ZIndex }, well)
	M.Round(fill, round)
	M.Paint(fill, color)
	local light = new("Frame", { Position = UDim2.new(0, 5, 0.14, 0), Size = UDim2.new(1, -10, 0.24, 0), BackgroundColor3 = M.WHITE, BackgroundTransparency = 0.55, ZIndex = back.ZIndex }, fill)
	M.Round(light, round)
	back.Parent = parent
	return fill
end

-- The red dot: something waits here.
function M.Dot(parent: any, props: any?): Frame
	local d = new("Frame", { Name = "Dot", Size = UDim2.fromOffset(26, 26), ZIndex = parent.ZIndex + 3 }, nil)
	for k, v in pairs(props or {}) do
		d[k] = v
	end
	d:SetAttribute("Skip", true)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, d)
	rim(d, 2)
	M.Paint(d, M.RED)
	new("UIStroke", { Color = M.INK, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, d)
	M.Text(d, "!", math.floor(d.Size.Y.Offset * 0.72), { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = d.ZIndex }, true)
	d.Parent = parent
	return d
end

-- a drawn icon: the Coin when no name is given
function M.Coin(parent: Instance, size: number, kind: string?): ImageLabel
	return Art.Make(parent, Art.Icon(kind or "coin"), { Name = "Coin", Size = UDim2.fromOffset(size, size), LayoutOrder = 1 })
end

-- A tile: dark edge, bright frame, full colour inside. Returns the button, the inside and the frame.
function M.Card(parent: Instance, color: Color3, props: any?): (TextButton, Frame, Frame)
	local b = new("TextButton", { BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, nil)
	for k, v in pairs(props or {}) do
		b[k] = v
	end
	local body = new("Frame", { Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = M.INK }, b)
	M.Round(body, 20)
	local frame = new("Frame", { Name = "Rim", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -12) }, body)
	M.Round(frame, 17)
	-- its colour is the bright rim of the plate; pure white = chosen
	local mine: Color3? = nil
	local function light()
		local c = frame.BackgroundColor3
		if c ~= M.WHITE and c ~= mine then
			frame.BackgroundColor3 = pair(c)[4]
			mine = frame.BackgroundColor3
		end
	end
	frame.BackgroundColor3 = color
	light()
	frame:GetPropertyChangedSignal("BackgroundColor3"):Connect(light)
	local inside = new("Frame", { Name = "Inside", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), ClipsDescendants = true }, frame)
	M.Round(inside, 14)
	M.Paint(inside, color)
	M.Decor(inside, 14)
	b.Parent = parent
	return b, inside, frame
end
-- Marks a tile as the chosen one: a white frame outside its dark edge.
function M.Choose(b: any, on: boolean)
	local body = b:FindFirstChild("Body") or b
	local mark = body:FindFirstChild("Chosen")
	if on and not mark then
		new("UIStroke", { Name = "Chosen", Color = M.WHITE, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, body)
	elseif not on and mark then
		mark:Destroy()
	end
end

function M.Sticker(parent: Instance, text: string, color: Color3, props: any?): Frame
	local f = new("Frame", { Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, Rotation = 0, ZIndex = 6 }, nil)
	for k, v in pairs(props or {}) do
		f[k] = v
	end
	M.Round(f, 11)
	rim(f, 2)
	M.Paint(f, color)
	new("UIStroke", { Color = M.INK, Thickness = 3.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, f)
	M.Text(f, text, 18, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = f.ZIndex + 1 }, true)
	f.Parent = parent
	return f
end

------------------------------------------------------------------------------------------
-- One look for every panel (D-124): Window dresses a frame, Skin dresses what is put in it.
------------------------------------------------------------------------------------------
-- head: height of the coloured strip. Returns the coloured part: give it another colour and only the strip changes.
function M.Window(frame: Frame, color: Color3, head: number?): Frame
	for _, c in ipairs(frame:GetChildren()) do
		if c:IsA("UICorner") or c:IsA("UIStroke") then
			c:Destroy()
		end
	end
	local high = head or 58
	frame.BackgroundColor3, frame.BackgroundTransparency = M.INK, 0
	M.Round(frame, 26)
	frame:SetAttribute("Plain", true)
	new("UIStroke", { Color = M.INK, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
	local z = frame.ZIndex
	local function part(name: string, at: UDim2, size: UDim2, c: Color3, r: number, parent: Instance?): Frame
		local f = new("Frame", { Name = name, Position = at, Size = size, BackgroundColor3 = c, ZIndex = z, BorderSizePixel = 0 }, nil)
		f:SetAttribute("Plain", true)
		if r > 0 then
			M.Round(f, r)
		end
		f.Parent = parent
		return f
	end
	-- the navy inside
	local body = part("Inside", UDim2.fromOffset(5, 5), UDim2.new(1, -10, 1, -14), M.WHITE, 22)
	new("UIStroke", { Color = M.LINE, Thickness = 2.5, Transparency = 0.15, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, BorderStrokePosition = Enum.BorderStrokePosition.Inner }, body)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(46, 55, 108), rgb(24, 28, 64)) }, body)
	M.Decor(body, 22, true, true)
	-- the coloured strip: round above, straight below
	local strip = part("Head", UDim2.fromOffset(5, 5), UDim2.new(1, -10, 0, high), M.WHITE, 22)
	local low = part("HeadLow", UDim2.new(0, 5, 0, 5 + math.floor(high / 2)), UDim2.new(1, -10, 0, math.ceil(high / 2)), M.WHITE, 0)
	local line = part("HeadLine", UDim2.new(0, 5, 0, 5 + high - 1), UDim2.new(1, -10, 0, 5), M.INK, 0)
	local upper = new("UIGradient", { Name = "Paint", Rotation = 90 }, strip)
	local lower = new("UIGradient", { Rotation = 90 }, low)
	local half = math.floor(high / 2)
	local sides = { -- the rim goes on beside the straight half
		part("HeadLeft", UDim2.fromOffset(5, 5 + half), UDim2.fromOffset(3, high - half), M.WHITE, 0),
		part("HeadRight", UDim2.new(1, -8, 0, 5 + half), UDim2.fromOffset(3, high - half), M.WHITE, 0),
	}
	local edge = new("UIStroke", { Thickness = 3, Transparency = 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, BorderStrokePosition = Enum.BorderStrokePosition.Inner }, strip)
	local function paint(c: Color3)
		local p = pair(c)
		upper.Color = ColorSequence.new(p[2], p[3])
		lower.Color = ColorSequence.new(p[2]:Lerp(p[3], math.floor(high / 2) / high), p[3])
		edge.Color = p[4]
		sides[1].BackgroundColor3, sides[2].BackgroundColor3 = p[4], p[4]
		strip.BackgroundColor3 = M.WHITE
	end
	paint(color)
	strip:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		if strip.BackgroundColor3 ~= M.WHITE then
			paint(strip.BackgroundColor3)
		end
	end)
	body.Parent, strip.Parent, low.Parent = frame, frame, frame
	-- one pattern and light over both halves
	local cover = part("HeadCover", UDim2.fromOffset(5, 5), UDim2.new(1, -10, 0, high), M.WHITE, 22, frame)
	cover.BackgroundTransparency = 1
	M.Decor(cover, 22)
	sides[1].Parent, sides[2].Parent = frame, frame
	line.Parent = frame
	return strip
end

-- A colour of the palette for any colour (for fills and small things).
function M.Vivid(c: Color3): Color3
	local p = pair(c)
	return if p == QUIET then M.GREY elseif p == PALE then p[2] else p[2]:Lerp(p[3], 0.35)
end

local HEAVY = M.BIG
M.HEAVY = HEAVY
local function plain(o: Instance, root: Instance): boolean
	local x: Instance? = o
	while x and x ~= root do
		if x:GetAttribute("Skip") or (x == o and x:GetAttribute("Plain")) then
			return true
		end
		x = x.Parent
	end
	return false
end
local function edge(o: Instance, thickness: number)
	for _, c in ipairs(o:GetChildren()) do
		if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border and c.Name ~= "PaintRim" then
			c.Color = M.INK
			c.Thickness = math.max(c.Thickness, thickness)
			return
		end
	end
	new("UIStroke", { Color = M.INK, Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function words(o: any, big: boolean?)
	if o.FontFace ~= HEAVY then
		o.FontFace = HEAVY
		if not o.TextScaled then
			o.TextSize = math.floor(o.TextSize * (if big then 1.12 else 1.02) + 0.5)
		end
	end
	local _, _, v = o.TextColor3:ToHSV()
	if v < 0.4 then
		return
	end
	o.TextStrokeTransparency = 1
	if o:FindFirstChildOfClass("UIStroke") and o:FindFirstChildOfClass("UIStroke").ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
		return
	end
	local s = new("UIStroke", { Color = M.INK, Thickness = if o.TextScaled then 2 else math.clamp(o.TextSize * (if big then 0.105 else 0.085), 1.2, 4), LineJoinMode = Enum.LineJoinMode.Round, Transparency = o.TextTransparency }, o)
	o:GetPropertyChangedSignal("TextTransparency"):Connect(function() -- words that fade take their edge along
		if s.Parent == o then
			s.Transparency = o.TextTransparency
		end
	end)
end
-- A button's own words stand under its pattern: a label on top shows them instead, always the same.
local SAME = { "Text", "TextSize", "TextColor3", "FontFace", "TextWrapped", "TextScaled", "TextXAlignment", "TextYAlignment", "RichText", "ZIndex", "TextTruncate" }
local function mirror(o: any)
	local l = new("TextLabel", { Name = "Words", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, nil)
	l:SetAttribute("Skinned", true)
	words(o, true)
	for _, k in ipairs(SAME) do
		l[k] = o[k]
		o:GetPropertyChangedSignal(k):Connect(function()
			l[k] = o[k]
		end)
	end
	local old = o:FindFirstChildOfClass("UIStroke")
	for _, c in ipairs(o:GetChildren()) do
		if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
			old = c
			c.Parent = l
		end
	end
	new("UIGradient", { Rotation = 90, Color = SPLIT }, l)
	local function hide()
		if o.TextTransparency < 1 then
			l.TextTransparency = o.TextTransparency
			if old then
				old.Transparency = o.TextTransparency
			end
			o.TextTransparency = 1
		end
	end
	hide()
	o:GetPropertyChangedSignal("TextTransparency"):Connect(hide)
	l.Parent = o
end
local function skin(o: Instance, root: Instance)
	if not o:IsDescendantOf(root) or o:GetAttribute("Skinned") or plain(o, root) then
		return
	end
	if o:IsA("TextButton") then
		o:SetAttribute("Skinned", true)
		if o.BackgroundTransparency < 0.95 then
			o.BackgroundTransparency = 0
			local round = o:FindFirstChildOfClass("UICorner")
			local ball = round ~= nil and round.CornerRadius.Scale >= 0.5
			local r = if ball then 200 elseif round then math.clamp(round.CornerRadius.Offset, 9, 14) else 10
			if round and not ball then
				round.CornerRadius = UDim.new(0, r)
			end
			rim(o, 2)
			M.Paint(o, o.BackgroundColor3)
			M.Decor(o, r)
			edge(o, 3)
		end
		if o.Text ~= "" or not o:FindFirstChildOfClass("TextLabel") then
			if o.BackgroundTransparency < 0.95 then
				mirror(o)
			else
				words(o, true)
			end
		end
		o.MouseEnter:Connect(function()
			Sounds.Play("hover", 1.5, 0.15)
		end)
		o.Activated:Connect(function()
			Sounds.Play("click")
		end)
	elseif o:IsA("TextLabel") then
		o:SetAttribute("Skinned", true)
		if o.BackgroundTransparency < 0.6 and o:FindFirstChildOfClass("UICorner") then
			o.BackgroundTransparency = 0
			local bright = pair(o.BackgroundColor3)[4]
			o.BackgroundColor3 = M.Vivid(o.BackgroundColor3)
			rim(o, 2)
			o.PaintRim.Color = bright
			edge(o, 3)
		end
		words(o)
	elseif o:IsA("Frame") and o.BackgroundTransparency < 0.6 and o:FindFirstChildOfClass("UICorner") then
		o:SetAttribute("Skinned", true)
		local _, s, v = o.BackgroundColor3:ToHSV()
		if v < 0.75 or s > 0.3 then -- boxes inside a window are quiet cards, whatever colour they had
			o.BackgroundTransparency = 0
			rim(o, 2)
			M.Paint(o, M.CARD)
		end
		edge(o, 3)
	end
end
-- Dresses one raw button that stands on its own.
function M.Dress(o: TextButton)
	skin(o, o.Parent :: Instance)
end
-- Dresses everything inside root, now and later. An attribute "Skip" on a frame leaves all of it alone.
function M.Skin(root: Instance)
	root.DescendantAdded:Connect(function(o)
		if o:IsA("GuiObject") then
			task.defer(skin, o, root)
		end
	end)
	for _, o in ipairs(root:GetDescendants()) do
		if o:IsA("GuiObject") then
			skin(o, root)
		end
	end
end

-- The world behind an open window is soft. Every window asks under its own name.
local blurs: { [string]: boolean } = {}
local blur: BlurEffect? = nil
function M.Blur(who: string, on: boolean)
	blurs[who] = on or nil
	local soft = blur
	if not soft then
		soft = new("BlurEffect", { Name = "NG_MenuBlur", Size = 0, Enabled = false }, game:GetService("Lighting"))
		blur = soft
		soft:GetPropertyChangedSignal("Size"):Connect(function() -- costs nothing while no window is open
			soft.Enabled = soft.Size > 0.5
		end)
	end
	-- a blurred screen is heavy work for a weak phone: none with low effects (D-155)
	M.Tween(soft, 0.2, { Size = if next(blurs) and ClientSettings.Get("lowEffects") ~= true then 18 else 0 })
end

-- The whole screen, also behind a phone's notch: for dark backgrounds and flashes. The screen it is on
-- needs ClipToDeviceSafeArea = false. What stands in its middle stays in the middle.
M.FULL = { Position = UDim2.fromOffset(-160, -120), Size = UDim2.new(1, 320, 1, 240) }

-- A big window in the middle for one question. live: functions run every frame while it is open.
local popupGui: ScreenGui? = nil
function M.Popup(name: string, w: number, h: number, color: Color3, biggest: number?): any
	if not popupGui then
		popupGui = new("ScreenGui", { Name = "PopupGui", ResetOnSpawn = false, IgnoreGuiInset = true, ClipToDeviceSafeArea = false, DisplayOrder = 9, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"))
	end
	local gui = popupGui :: ScreenGui
	local root = new("Frame", { Name = name, Position = M.FULL.Position, Size = M.FULL.Size, BackgroundColor3 = M.INK, BackgroundTransparency = 0.5, Visible = false, Active = true }, gui)
	local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 10), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1 }, root)
	local fitScale = new("UIScale", {}, holder)
	local window = new("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, holder)
	M.Window(window, color, 78)
	local popScale = new("UIScale", {}, window)
	local function fit()
		fitScale.Scale = math.min(gui.AbsoluteSize.X / (w + 50), gui.AbsoluteSize.Y / (h + 70), biggest or 1.3)
	end
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	local pop = { root = root, window = window, live = {}, opened = nil :: any }
	local loop: RBXScriptConnection? = nil
	root:GetPropertyChangedSignal("Visible"):Connect(function()
		M.Blur(name, root.Visible)
		local any = false
		for _, r in ipairs(gui:GetChildren()) do
			any = any or (r:IsA("GuiObject") and r.Visible)
		end
		game:GetService("Players").LocalPlayer:SetAttribute("PopupOpen", any or nil)
		if root.Visible then
			popScale.Scale = 0.8
			M.Tween(popScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			Sounds.Play("pop", 1.1)
			if pop.opened then
				pop.opened()
			end
			loop = loop or RunService.RenderStepped:Connect(function(dt)
				for _, f in pairs(pop.live) do
					f(dt, os.clock())
				end
			end)
		elseif loop then
			loop:Disconnect()
			loop = nil
		end
	end)
	return pop
end

-- Is one of those big windows open, or a hatch, or a Mythic in the sky? What comes by itself waits for it, so
-- two never lie on each other.
function M.PopupUp(): boolean
	if workspace:FindFirstChild("NG_HatchScene") or workspace:FindFirstChild("NG_SkyMomentWorld") then
		return true
	end
	local menu = game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("PetMenuGui")
	if menu and menu:FindFirstChild("PetMenu") and menu.PetMenu.Visible then
		return true -- eggs, pets, season or shop are open
	end
	for _, root in ipairs(if popupGui then popupGui:GetChildren() else {}) do
		if root:IsA("GuiObject") and root.Visible then
			return true
		end
	end
	return false
end

------------------------------------------------------------------------------------------
-- Heavy little jobs run a few per frame, so opening a menu never freezes the game.
------------------------------------------------------------------------------------------
local queue: { () -> () } = {}
local working = false
local function later(f: () -> ())
	table.insert(queue, f)
	if working then
		return
	end
	working = true
	task.spawn(function()
		while #queue > 0 do
			local start = os.clock()
			while #queue > 0 and os.clock() - start < 0.005 do
				local ok, err = pcall(table.remove(queue, 1) :: any)
				if not ok then
					warn("[UiKit] picture: " .. tostring(err))
				end
			end
			RunService.Heartbeat:Wait()
		end
		working = false
	end)
end
M.Later = later -- runs f in one of the next frames, a few milliseconds of work a frame
function M.ClearQueue()
	table.clear(queue)
end

-- One drawn picture in a frame of any shape. It hops and sways when it is posed.
local function drawn(parent: Instance, props: any?): any
	local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, nil)
	for k, x in pairs(props or {}) do
		f[k] = x
	end
	f:SetAttribute("Plain", true)
	local img = Art.Make(f, nil, { Name = "Drawn", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.1, 1.1), ZIndex = f.ZIndex })
	f:GetPropertyChangedSignal("ZIndex"):Connect(function()
		img.ZIndex = f.ZIndex
	end)
	f.Parent = parent
	local pic: any = { frame = f, image = img, zoom = 1, wanted = nil }
	function pic.Aim(_: number?, zoom: number?)
		pic.zoom = zoom or pic.zoom
		img.Size = UDim2.fromScale(1.1 * pic.zoom, 1.1 * pic.zoom)
	end
	function pic.Clear()
		pic.wanted = nil
		Art.Put(img, nil)
	end
	function pic.Put(key: string, sprite: any, opts: any)
		if opts.zoom then
			pic.Aim(nil, opts.zoom)
		end
		if pic.wanted ~= key then
			pic.wanted = key
			Art.Put(img, sprite)
			img.ImageColor3 = if opts.black then rgb(26, 18, 48) else M.WHITE
		end
	end
	-- t = seconds, mood 0 = calm, 1 = happy (hops)
	function pic.Pose(t: number, mood: number?)
		local m = mood or 0
		local hop = if m > 0.5 then math.abs(math.sin(t * 5.2)) * 0.075 * m else math.sin(t * 1.9) * 0.018 * math.min(1, m * 8)
		img.Position = UDim2.fromScale(0.5, 0.5 - hop)
		img.Rotation = if m > 0.5 then math.sin(t * 5.2) * 4 * m else math.sin(t * 1.3) * 1.6 * math.min(1, m * 8)
	end
	return pic
end

-- true while the finger on this card swipes the carousel it stands in
function M.Swiped(card: Instance): boolean
	local x: Instance? = card
	while x and not x:GetAttribute("Carousel") do
		x = x.Parent
	end
	return x ~= nil and x:GetAttribute("Moved") == true
end
-- Big cards, one at a time: arrows, dots, a swipe, and it turns by itself until you touch it.
-- draw(frame, i) fills card i. keep = a table that remembers where it stood ({ at = 1 }). arrow = room at both sides.
function M.Carousel(parent: Instance, props: any, n: number, keep: any, draw: (Frame, number) -> (), seconds: number?): Frame
	local holder = new("Frame", { Name = "Carousel", BackgroundTransparency = 1, ClipsDescendants = true, Active = true }, nil)
	for k, v in pairs(props) do
		holder[k] = v
	end
	holder:SetAttribute("Carousel", true)
	local w, h = holder.Size.X.Offset, holder.Size.Y.Offset
	local small = h < 330
	local z = holder.ZIndex
	keep.at = math.clamp(keep.at or 1, 1, math.max(1, n))
	local now: Frame? = nil
	local dots: { Frame } = {}
	local touched, calm = false, os.clock()
	local function page(i: number): Frame
		local f = new("Frame", { Name = "Page" .. i, BackgroundTransparency = 1, Size = UDim2.fromOffset(w, h), ZIndex = z }, holder)
		draw(f, i)
		return f
	end
	local function go(to: number, way: number)
		if n < 2 then
			return
		end
		local old = now
		keep.at = (to - 1) % n + 1
		now = page(keep.at);
		(now :: Frame).Position = UDim2.fromOffset(w * way, 0)
		M.Tween(now :: Frame, 0.34, { Position = UDim2.new() }, Enum.EasingStyle.Quart)
		if old then
			M.Tween(old, 0.34, { Position = UDim2.fromOffset(-w * way, 0) }, Enum.EasingStyle.Quart)
			task.delay(0.36, function()
				old:Destroy()
			end)
		end
		for i, d in ipairs(dots) do
			d.BackgroundColor3 = if i == keep.at then M.WHITE else M.INK
			d.Size = UDim2.fromOffset(if i == keep.at then 34 else 16, 16)
		end
		calm = os.clock()
	end
	now = page(keep.at)
	if n > 1 then
		local aw, ah = if small then 60 else 72, if small then 84 else 120
		for _, s in ipairs({ -1, 1 }) do
			local b = M.Button(holder, "", M.GOLD, { Name = if s < 0 then "Left" else "Right", AnchorPoint = Vector2.new(if s < 0 then 0 else 1, 0.5), Size = UDim2.fromOffset(aw, ah), ZIndex = z + 6 }, function()
				touched = true
				go(keep.at + s, s)
			end)
			b.Position = UDim2.new(if s < 0 then 0 else 1, -s * 14, 0.5, 0)
			M.Text(b, if s < 0 then "<" else ">", if small then 44 else 64, { Size = UDim2.new(1, 0, 1, -8), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = z + 7 }, true)
		end
		local line = new("Frame", { Name = "Dots", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if small then -10 else -18), Size = UDim2.fromOffset(n * 24 + 18, 16), BackgroundTransparency = 1, ZIndex = z + 6 }, holder)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, line)
		for i = 1, n do
			local d = new("Frame", { LayoutOrder = i, Size = UDim2.fromOffset(if i == keep.at then 34 else 16, 16), BackgroundColor3 = if i == keep.at then M.WHITE else M.INK, ZIndex = z + 6 }, line)
			M.Round(d, 8)
			new("UIStroke", { Color = M.INK, Thickness = 3 }, d)
			dots[i] = d
		end
		-- a swipe with the finger (the cards are buttons and keep the touch, so the screen is asked)
		local input = game:GetService("UserInputService")
		local from: Vector3? = nil
		local began = input.TouchStarted:Connect(function(touch)
			local p, at, size = touch.Position, holder.AbsolutePosition, holder.AbsoluteSize
			from = if p.X > at.X and p.X < at.X + size.X and p.Y > at.Y and p.Y < at.Y + size.Y then p else nil
			calm = os.clock()
			holder:SetAttribute("Moved", nil)
		end)
		local moved = input.TouchMoved:Connect(function(touch) -- a finger that moved is a swipe, not a press on the card
			if from and math.abs(touch.Position.X - from.X) > 14 then
				holder:SetAttribute("Moved", true)
			end
		end)
		local ended = input.TouchEnded:Connect(function(touch)
			if from then
				local d = touch.Position - from
				from = nil
				if math.abs(d.X) > 40 and math.abs(d.X) > math.abs(d.Y) * 1.4 then
					touched = true
					go(keep.at + (if d.X < 0 then 1 else -1), if d.X < 0 then 1 else -1)
				end
			end
		end)
		holder.Destroying:Connect(function()
			began:Disconnect()
			moved:Disconnect()
			ended:Disconnect()
		end)
		local over = false
		holder.MouseEnter:Connect(function()
			over = true
		end)
		holder.MouseLeave:Connect(function()
			over = false
			calm = os.clock()
		end)
		task.defer(function()
			while holder.Parent and not touched do
				task.wait(0.5)
				local list = holder:FindFirstAncestorWhichIsA("ScrollingFrame")
				if list and holder.AbsolutePosition.Y > list.AbsolutePosition.Y + list.AbsoluteSize.Y * 0.5 then
					calm = os.clock() -- not in view yet: the first card waits
				end
				if holder.Parent and not touched and not over and os.clock() - calm > (seconds or 5) then
					go(keep.at + 1, 1)
				end
			end
		end)
	end
	holder.Parent = parent
	return holder
end

-- pic.Show("Emberroot", "Golden", { black = true, zoom = 1 })
function M.CropPicture(parent: Instance, props: any?): any
	local pic = drawn(parent, props)
	function pic.Show(crop: string, look: string?, opts: any?)
		opts = opts or {}
		pic.Put(crop .. "/" .. tostring(look) .. "/" .. tostring(opts.black), Art.Crop(crop, look), opts)
	end
	return pic
end

export type Picture = { frame: Frame, image: ImageLabel, wanted: string?, Show: any, Pose: any, Clear: any }
-- kind "pet" or "egg". opts = { variant, black, zoom }
function M.Picture(parent: Instance, props: any?): any
	local pic = drawn(parent, props)
	function pic.Show(kind: string, id: string, opts: any?)
		opts = opts or {}
		pic.Put(table.concat({ kind, id, tostring(opts.variant), tostring(opts.black) }, "/"), if kind == "egg" then Art.Egg(id) else Art.Pet(id, opts.variant), opts)
	end
	return pic
end

return M
