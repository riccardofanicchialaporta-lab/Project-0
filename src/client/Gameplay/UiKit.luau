--!nonstrict
-- D-122, D-123: the look of the big menus (docs/look_v7): bright windows with a white rim and a thick
-- dark outline, chunky buttons, stickers, and pictures that are real 3D pets and eggs.
-- Only drawing: it knows nothing about the game's state.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Here = script.Parent
local Sounds = require(Here:WaitForChild("Sounds"))
local Looks = Here:WaitForChild("Looks")
local PetKit = require(Looks:WaitForChild("PetKit"))
local PetLooks = require(Looks:WaitForChild("PetLooks"))
local EggLooks = require(Looks:WaitForChild("EggLooks"))

local M = {}
local rgb = Color3.fromRGB
M.INK = rgb(24, 12, 40)
M.WHITE = Color3.new(1, 1, 1)
M.GREEN, M.BLUE, M.RED, M.GOLD, M.GREY = rgb(58, 190, 62), rgb(58, 138, 244), rgb(255, 64, 88), rgb(255, 184, 46), rgb(112, 112, 128)
M.BIG = Font.new("rbxasset://fonts/families/BuilderExtended.json", Enum.FontWeight.ExtraBold)
M.BODY = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)
M.RAYS, M.GLOW, M.PAWS = "rbxassetid://114860366098923", "rbxassetid://90327563459576", "rbxassetid://93109299172727"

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

-- White words with a dark edge. big = the wide title font.
function M.Text(parent: Instance, text: string, size: number, props: any?, big: boolean?): TextLabel
	local l = new("TextLabel", { BackgroundTransparency = 1, TextColor3 = M.WHITE, FontFace = if big then M.BIG else M.BODY, TextSize = size, Text = text, Size = UDim2.new(1, 0, 0, size + 8), TextXAlignment = Enum.TextXAlignment.Left }, nil)
	new("UIStroke", { Color = M.INK, Thickness = math.clamp(size / 9, 1.6, 6), LineJoinMode = Enum.LineJoinMode.Round }, l)
	for k, v in pairs(props or {}) do
		l[k] = v
	end
	l.Parent = parent
	return l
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

-- A chunky glossy button. icon: "coin" | "robux" | nil
function M.Button(parent: Instance, text: string, color: Color3, props: any?, onClick: (() -> ())?, icon: string?): TextButton
	local b = new("TextButton", { BackgroundColor3 = M.INK, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(200, 60) }, nil)
	for k, v in pairs(props or {}) do
		b[k] = v
	end
	M.Round(b, 18)
	local face = new("Frame", { Name = "Face", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -12), BackgroundColor3 = color }, b)
	M.Round(face, 14)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, M.WHITE), ColorSequenceKeypoint.new(0.48, rgb(238, 238, 244)), ColorSequenceKeypoint.new(0.5, rgb(212, 212, 222)), ColorSequenceKeypoint.new(1, rgb(196, 196, 208)) }) }, face)
	local shine = new("Frame", { Position = UDim2.new(0, 10, 0, 4), Size = UDim2.new(1, -20, 0.34, 0), BackgroundColor3 = M.WHITE, BackgroundTransparency = 0.72 }, face)
	M.Round(shine, 9)
	local row = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, face)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	local h = b.Size.Y.Offset
	if icon then
		M.Coin(row, math.max(18, h * 0.46), icon)
	end
	local l = M.Text(row, text, math.clamp(math.floor(h * 0.42), 15, 34), { Name = "Label", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, TextXAlignment = Enum.TextXAlignment.Center }, true)
	local fit = new("UIScale", {}, l)
	local function squeeze() -- long words get smaller, never cut
		local room = face.AbsoluteSize.X * 0.92 - (if icon then face.AbsoluteSize.Y * 0.8 else 0)
		local want = l.TextBounds.X * (face.AbsoluteSize.X / math.max(1, face.Size.X.Offset + b.Size.X.Offset))
		if b.Size.X.Scale == 0 and l.TextBounds.X > 0 then
			fit.Scale = math.clamp((b.Size.X.Offset - 26 - (if icon then h * 0.6 else 0)) / l.TextBounds.X, 0.4, 1)
		elseif room > 0 and want > 0 then
			fit.Scale = 1
		end
	end
	l:GetPropertyChangedSignal("TextBounds"):Connect(squeeze)
	b.Parent = parent
	squeeze()
	M.Lively(b)
	if onClick then
		b.Activated:Connect(function()
			Sounds.Play("click")
			onClick()
		end)
	end
	return b
end

function M.Coin(parent: Instance, size: number, kind: string?): Frame
	local robux = kind == "robux"
	local c = new("Frame", { Size = UDim2.fromOffset(size, size), BackgroundColor3 = if robux then rgb(230, 240, 230) else rgb(255, 190, 40), LayoutOrder = 1, Rotation = if robux then 45 else 0 }, parent)
	new("UICorner", { CornerRadius = UDim.new(if robux then 0.24 else 0.5, 0) }, c)
	new("UIStroke", { Color = M.INK, Thickness = math.max(2, size / 11) }, c)
	if robux then
		local hole = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.36, 0.36), BackgroundColor3 = rgb(40, 130, 60) }, c)
		M.Round(hole, 2)
	else
		local hi = new("Frame", { Position = UDim2.fromScale(0.2, 0.14), Size = UDim2.fromScale(0.44, 0.44), BackgroundColor3 = rgb(255, 240, 170) }, c)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, hi)
	end
	return c
end

-- A dark-edged card with a coloured frame. Returns the button and the inside.
function M.Card(parent: Instance, color: Color3, props: any?): (TextButton, Frame, Frame)
	local b = new("TextButton", { BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, nil)
	for k, v in pairs(props or {}) do
		b[k] = v
	end
	local body = new("Frame", { Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = M.INK }, b)
	M.Round(body, 26)
	local rim = new("Frame", { Name = "Rim", Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -20), BackgroundColor3 = color }, body)
	M.Round(rim, 21)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(M.WHITE, rgb(205, 205, 216)) }, rim)
	local inside = new("Frame", { Name = "Inside", Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundColor3 = rgb(34, 22, 58), ClipsDescendants = true }, rim)
	M.Round(inside, 16)
	b.Parent = parent
	return b, inside, rim
end

function M.Sticker(parent: Instance, text: string, color: Color3, props: any?): Frame
	local f = new("Frame", { BackgroundColor3 = color, Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, Rotation = 5, ZIndex = 6 }, nil)
	for k, v in pairs(props or {}) do
		f[k] = v
	end
	M.Round(f, 12)
	new("UIStroke", { Color = M.INK, Thickness = 5 }, f)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, f)
	M.Text(f, text, 21, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 7 }, true)
	f.Parent = parent
	return f
end

------------------------------------------------------------------------------------------
-- 3D pictures. Models are built a few per frame, so opening a menu never freezes the game.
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
function M.ClearQueue()
	table.clear(queue)
end

export type Picture = { frame: ViewportFrame, camera: Camera, model: Model?, wanted: string?, Show: any, Pose: any, Clear: any }
-- kind "pet" or "egg". opts = { level, angle, variant, black, zoom, done }
function M.Picture(parent: Instance, props: any?): any
	local v = new("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = rgb(150, 150, 165), LightColor = rgb(255, 250, 240), LightDirection = Vector3.new(-0.5, -0.9, -0.8) }, nil)
	for k, x in pairs(props or {}) do
		v[k] = x
	end
	local camera = new("Camera", { FieldOfView = 26 }, v)
	v.CurrentCamera = camera
	v.Parent = parent
	local pic: any = { frame = v, camera = camera, model = nil, wanted = nil, angle = 0.5, mood = 0 }
	function pic.Aim(angle: number, zoom: number?, lift: number?)
		pic.aimed = { angle, zoom, lift }
		local size = v.AbsoluteSize
		local shape = if size.Y > 1 then size.X / size.Y else 1
		local d = 28 / (zoom or 1) * math.clamp(0.84 / math.max(shape, 0.1), 1, 1.42) -- a narrow picture steps back
		camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(angle) * d, 7 + (lift or 0), math.cos(angle) * d), Vector3.new(0, 4.9 + (lift or 0), 0))
	end
	pic.Aim(0.5)
	v:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		pic.Aim(table.unpack(pic.aimed, 1, 3))
	end)
	function pic.Clear()
		pic.wanted = nil
		if pic.model then
			pic.model:Destroy()
			pic.model = nil
		end
	end
	function pic.Show(kind: string, id: string, opts: any?)
		opts = opts or {}
		local key = table.concat({ kind, id, tostring(opts.level), tostring(opts.variant), tostring(opts.black) }, "/")
		if pic.wanted == key then
			return
		end
		pic.wanted = key
		if opts.angle or opts.zoom then
			pic.Aim(opts.angle or 0.5, opts.zoom, opts.lift)
		end
		later(function()
			if pic.wanted ~= key or not v.Parent then
				return
			end
			local m = if kind == "egg" then EggLooks.Build(id, opts.level or 1) else PetLooks.Build(id, opts.level or 1, opts.variant)
			if opts.black then
				PetKit.Shadow(m)
			end
			if pic.model then
				pic.model:Destroy()
			end
			m.Parent = v
			pic.model, pic.kind = m, kind
			if kind == "pet" then
				PetKit.Pose(m, CFrame.identity, 0, 0)
			else
				m:PivotTo(CFrame.identity) -- standing on the ground
			end
			if opts.done then
				opts.done(m)
			end
		end)
	end
	function pic.Pose(t: number, mood: number?, at: CFrame?)
		if pic.model and pic.kind == "pet" then
			PetKit.Pose(pic.model, at or CFrame.identity, t, mood or 0)
		end
	end
	return pic
end

return M
