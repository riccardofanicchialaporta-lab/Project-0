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
	local size = math.clamp(math.floor(h * 0.42), 15, 34)
	if b.Size.X.Offset > 0 then -- long words get smaller, never cut (a letter is about 0.7 of the text size wide)
		local room = b.Size.X.Offset - 30 - (if icon then h * 0.46 + 10 else 0)
		size = math.clamp(math.floor(room / (math.max(1, utf8.len(text) or #text) * 0.64)), 11, size)
	end
	M.Text(row, text, size, { Name = "Label", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, TextXAlignment = Enum.TextXAlignment.Center }, true)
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
-- One look for every panel (D-124): Window dresses a frame, Skin dresses what is put in it.
------------------------------------------------------------------------------------------
function M.Window(frame: Frame, color: Color3): Frame
	for _, c in ipairs(frame:GetChildren()) do
		if c:IsA("UICorner") or c:IsA("UIStroke") then
			c:Destroy()
		end
	end
	frame.BackgroundColor3, frame.BackgroundTransparency = M.INK, 0
	M.Round(frame, 22)
	frame:SetAttribute("Plain", true)
	local z = frame.ZIndex
	local rim = new("Frame", { Name = "Rim", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -13), BackgroundColor3 = M.WHITE, ZIndex = z }, nil)
	rim:SetAttribute("Plain", true)
	M.Round(rim, 19)
	local floor = new("Frame", { Name = "Floor", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundColor3 = color, ZIndex = z }, rim)
	floor:SetAttribute("Plain", true)
	M.Round(floor, 16)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(M.WHITE, rgb(172, 168, 190)) }, floor)
	local paws = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = M.PAWS, ImageTransparency = 0.91, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(170, 170), ZIndex = z }, floor)
	M.Round(paws, 16)
	rim.Parent = frame
	return floor
end

-- dull colours become bright ones; greys become one grey; white stays white
function M.Vivid(c: Color3): Color3
	local h, s, v = c:ToHSV()
	if s < 0.3 then
		return if v > 0.75 then c else M.GREY
	end
	return Color3.fromHSV(h, math.max(s, 0.64), math.max(v, 0.8))
end

local HEAVY = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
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
		if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
			return
		end
	end
	new("UIStroke", { Color = M.INK, Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function words(o: any, thickness: number)
	if string.find(o.Font.Name, "Gotham") then
		o.FontFace = HEAVY
		if not o.TextScaled then
			o.TextSize = math.floor(o.TextSize * 1.12 + 0.5)
		end
	end
	local _, _, v = o.TextColor3:ToHSV()
	if v < 0.4 or o.TextScaled then
		return
	end
	o.TextStrokeTransparency = 1
	local s = new("UIStroke", { Color = M.INK, Thickness = thickness, LineJoinMode = Enum.LineJoinMode.Round, Transparency = o.TextTransparency }, o)
	o:GetPropertyChangedSignal("TextTransparency"):Connect(function() -- words that fade take their edge along
		s.Transparency = o.TextTransparency
	end)
end
local function bright(o: any)
	o.BackgroundColor3 = M.Vivid(o.BackgroundColor3)
	o:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		local c = M.Vivid(o.BackgroundColor3)
		if c ~= o.BackgroundColor3 then
			o.BackgroundColor3 = c
		end
	end)
end
local function skin(o: Instance, root: Instance)
	if not o:IsDescendantOf(root) or o:GetAttribute("Skinned") or plain(o, root) then
		return
	end
	if o:IsA("TextButton") then
		o:SetAttribute("Skinned", true)
		if o.BackgroundTransparency < 0.95 then
			o.BackgroundTransparency = math.min(o.BackgroundTransparency, 0.05)
			bright(o)
			edge(o, 3)
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, M.WHITE), ColorSequenceKeypoint.new(0.48, rgb(240, 240, 246)), ColorSequenceKeypoint.new(0.52, rgb(214, 214, 224)), ColorSequenceKeypoint.new(1, rgb(200, 200, 212)) }) }, o)
			local round = o:FindFirstChildOfClass("UICorner")
			if round and round.CornerRadius.Offset < 12 then
				round.CornerRadius = UDim.new(0, 12)
			end
		end
		if o.Text ~= "" or not o:FindFirstChildOfClass("TextLabel") then
			words(o, 1.8)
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
			bright(o)
			edge(o, 3)
		end
		words(o, 1.5)
	elseif o:IsA("Frame") and o.BackgroundTransparency < 0.6 and o:FindFirstChildOfClass("UICorner") then
		o:SetAttribute("Skinned", true)
		edge(o, 2.5)
	end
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
	M.Window(window, color)
	local popScale = new("UIScale", {}, window)
	local function fit()
		fitScale.Scale = math.min(gui.AbsoluteSize.X / (w + 50), gui.AbsoluteSize.Y / (h + 70), biggest or 1.3)
	end
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	local pop = { root = root, window = window, live = {}, opened = nil :: any }
	local loop: RBXScriptConnection? = nil
	root:GetPropertyChangedSignal("Visible"):Connect(function()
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
M.Later = later -- runs f in one of the next frames, a few milliseconds of work a frame
function M.ClearQueue()
	table.clear(queue)
end

-- A crop as in the field (ReplicatedStorage.FarmArt), standing still: cheap enough for a whole page.
-- pic.Show("Emberroot", "Golden", { black = true, zoom = 1 }); the picture fits any shape of frame.
function M.CropPicture(parent: Instance, props: any?): any
	local v = new("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = rgb(158, 154, 166), LightColor = rgb(255, 248, 232), LightDirection = Vector3.new(-0.6, -0.9, -0.7) }, nil)
	for k, x in pairs(props or {}) do
		v[k] = x
	end
	local camera = new("Camera", { FieldOfView = 22 }, v)
	v.CurrentCamera = camera
	v.Parent = parent
	local pic: any = { frame = v, camera = camera, turn = 0.55, zoom = 1 }
	function pic.Aim()
		local box = pic.box
		if not box then
			return
		end
		local a = v.AbsoluteSize
		local shape = if a.Y > 1 then a.X / a.Y else 1
		local wide = math.max(box.size.X, box.size.Z)
		local need = math.max(box.size.Y * 1.02, wide * 1.04 / math.max(shape, 0.1))
		local d = need / (2 * math.tan(math.rad(11))) / pic.zoom + wide * 0.3
		camera.CFrame = CFrame.lookAt(box.at + Vector3.new(math.sin(pic.turn) * d, d * 0.2, math.cos(pic.turn) * d), box.at)
	end
	v:GetPropertyChangedSignal("AbsoluteSize"):Connect(pic.Aim)
	function pic.Show(crop: string, look: string?, opts: any?)
		opts = opts or {}
		local key = crop .. "/" .. tostring(look) .. "/" .. tostring(opts.black)
		pic.zoom = opts.zoom or 1
		if pic.wanted == key then
			pic.Aim()
			return
		end
		pic.wanted = key
		later(function()
			if pic.wanted ~= key or not v.Parent then
				return
			end
			local art = game:GetService("ReplicatedStorage"):FindFirstChild("FarmArt")
			local source = art and ((look and art:FindFirstChild(crop .. "_" .. look)) or art:FindFirstChild(crop))
			if not source then
				pic.wanted = nil -- the models are still on their way: the next Show tries again
				return
			end
			local m = source:Clone()
			if opts.black then
				PetKit.Shadow(m)
			end
			if pic.model then
				pic.model:Destroy()
			end
			m.Parent = v
			local cf, size = m:GetBoundingBox()
			pic.model, pic.box = m, { at = cf.Position, size = size }
			pic.Aim()
		end)
	end
	return pic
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
