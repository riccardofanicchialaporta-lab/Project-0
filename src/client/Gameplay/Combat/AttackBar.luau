--!nonstrict
-- The attacks of the pet that is with you: three slots and its ultimate, at the bottom centre (on a phone
-- four thumb buttons beside HIT). Each shows a small picture of what it does in the pet's own colours, its key,
-- its name, and while it rests a dark part that shrinks and the seconds. Slot 4 is the pet itself: a ring
-- around it fills up in a fight and breathes slowly when the ultimate is ready.
-- Only drawing: CombatInput binds the buttons, the server decides (CombatState attackReadyAt and bond).
--   M.Init(screen) -> its four buttons        M.Render(v)       M.Place(touch, scale, spots?)
--   M.Picture(parent, attackId, props?)       the same picture for a menu
--   M.Always = true                           shows it outside a fight too, when a pet is with you
-- While it shows, the player attribute "AttackBar" is true on this device.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Combat = script.Parent
local UiKit = require(Combat.Parent:WaitForChild("UiKit"))
local Props = require(Combat:WaitForChild("FxProps"))
local PetActs = require(Combat:WaitForChild("PetMoveLooks"))
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config"))

local M = { Always = false }
local player = Players.LocalPlayer
local new, Text = UiKit.New, UiKit.Text
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local C = Config.Combat
M.SLOT, M.GAP, M.TOUCH = 66, 8, 54
M.WIDTH = 4 * M.SLOT + 3 * M.GAP
M.FOOT = 24 -- the names under the slots

----------------------------------------------------------------------------------------------
-- The pictures
----------------------------------------------------------------------------------------------
local function fang(c)
	return { { V(0.9, 0.5, 0.6), CF(0, 0.5, 0), c.d }, { V(0.6, 0.8, 0.5), CF(), c.l }, { V(0.3, 0.6, 0.35), CF(0, -0.6, 0), c.l } }
end
local function plate(c)
	return { { V(1.5, 2, 0.3), CF(), c.m }, { V(1.1, 1.5, 0.36), CF(), c.l }, { V(0.5, 0.5, 0.42), A(0, 0, 0.785), c.g, Enum.Material.Neon } }
end
local function arrow(c)
	return { { V(1.3, 0.35, 0.3), CF(0, 0.32, 0) * A(0, 0, -0.7), c.g, Enum.Material.Neon }, { V(1.3, 0.35, 0.3), CF(0, -0.32, 0) * A(0, 0, 0.7), c.g, Enum.Material.Neon } }
end
local OWN = { fang = fang, plate = plate, arrow = arrow }
local LIE = { print = true, web = true, glyph = true, slab = true, pebble = true } -- made lying down: these stand up here

-- What a kind looks like. add(prop, where, size): every prop is about 2 studs at size 1; "x" is the attack's
-- own. The picture shows about 5 studs, seen from the front.
local function around(add, n, r, size, lean)
	for i = 1, n do
		local w = i / n * 2 * math.pi
		add("x", CF(math.sin(w) * r, math.cos(w) * r, 0) * A(0, 0, if lean then -w else 0), size)
	end
end
local ARRANGE = {
	bite = function(add)
		for i = -1, 1 do
			add("fang", CF(i * 1.15, 1.35 - math.abs(i) * 0.25, 0), 0.75)
			add("fang", CF(i * 1.15, -1.35 + math.abs(i) * 0.25, 0) * A(0, 0, math.pi), 0.75)
		end
		add("x", CF(0, 0, 0.6), 0.5)
	end,
	claw = function(add, a)
		add("claw", CF(-0.2, 0.1, 0), 1.75)
		if a.prop ~= "claw" then
			add("x", CF(1.35, -1.25, 0.5), 0.75)
		end
	end,
	peck = function(add, a)
		for i = 1, math.min(3, a.beats) do
			add("x", CF((i - (math.min(3, a.beats) + 1) / 2) * 1.35, 0.3 - i * 0.25, 0) * A(0, 0, 0.5), 1.05)
		end
		add("arrow", CF(1.4, -1.5, 0.5) * A(0, 0, -0.8), 0.6)
	end,
	spin = function(add)
		around(add, 6, 1.55, 0.62, true)
	end,
	roar = function(add)
		for q = 1, 3 do
			add("x", CF(-1.7 + q * 0.95, -0.9 + q * 0.5, 0), 0.4 + q * 0.2)
		end
	end,
	pounce = function(add)
		add("print", CF(0, 0.85, 0.3), 1)
		add("x", CF(-1, -1.05, 0), 0.75)
		add("x", CF(1, -1.05, 0), 0.75)
	end,
	charge = function(add, a)
		add("arrow", CF(1.45, 0, 0), 0.85)
		add("arrow", CF(0.75, 0, 0), 0.85)
		add("x", CF(-0.85, 0, 0) * A(0, 0, -0.5), if a.beats > 1 then 0.85 else 1.1)
	end,
	line = function(add)
		for i = 1, 4 do
			add("x", CF(-2.4 + i * 0.95, -1.1 + i * 0.42, -i * 0.3), 0.45 + i * 0.11)
		end
	end,
	burrow = function(add)
		add("slab", CF(0, -1.25, 0) * A(-1.1, 0, 0), 1.25)
		add("x", CF(0, 0.45, 0), 1.2)
	end,
	dive = function(add)
		add("x", CF(0, 0.75, 0.3) * A(0, 0, math.pi), 1.05)
		add("arrow", CF(0, -1.5, 0) * A(0, 0, -math.pi / 2), 0.95)
	end,
	rain = function(add)
		add("x", CF(-1.35, 0.9, 0), 0.75)
		add("x", CF(0.1, -0.2, 0), 0.85)
		add("x", CF(1.4, 0.6, 0), 0.7)
		add("x", CF(1, -1.5, 0), 0.6)
	end,
	spit = function(add, a)
		local n = math.min(3, a.shots)
		for i = 1, n do
			local w = (i - (n + 1) / 2) * 0.62
			add("x", CF(math.cos(w) * 1.1, math.sin(w) * 1.6, 0) * A(0, 0, w - 0.4), if n == 1 then 1.25 else 0.75)
		end
		add("arrow", CF(-1.4, 0, 0) * (if a.back then A(0, 0, math.pi) else CF()), 0.7)
	end,
	ring = function(add)
		around(add, 7, 1.7, 0.5, false)
		add("x", CF(), 0.7)
	end,
	orbit = function(add)
		around(add, 4, 1.45, 0.8, false)
	end,
	cloud = function(add)
		add("x", CF(-0.95, -0.4, 0), 1)
		add("x", CF(0.95, -0.3, 0), 1)
		add("x", CF(0, 0.55, -0.4), 1.1)
	end,
	hold = function(add)
		add("x", CF(-1.2, 0, 0) * A(0, 0, -0.45), 1.2)
		add("x", CF(1.2, 0, 0) * A(0, 0, 0.45), 1.2)
	end,
	pull = function(add)
		add("x", CF(1.15, 0.7, 0) * A(0, 0, -0.6), 0.95)
		add("arrow", CF(-0.35, -0.3, 0) * A(0, 0, math.pi + 0.55), 0.8)
		add("arrow", CF(-1.15, -0.8, 0) * A(0, 0, math.pi + 0.55), 0.8)
	end,
	ram = function(add)
		add("x", CF(-0.9, 0, 0), 1.25)
		add("plate", CF(1.25, 0, 0) * A(0, 0, 0.3), 1)
	end,
	shockwave = function(add)
		add("print", CF(0, 0.5, 0.3), 1.1)
		for i = -1, 1 do
			add("x", CF(i * 1.5, -1.3 + math.abs(i) * 0.2, 0), 0.6)
		end
	end,
	upheaval = function(add)
		add("slab", CF(-0.95, -1, 0) * A(-1.1, 0, 0.5), 0.9)
		add("slab", CF(0.95, -1, 0) * A(-1.1, 0, -0.5), 0.9)
		add("x", CF(0, 0.6, 0), 1.15)
	end,
	trap = function(add)
		for i = -1, 1 do
			add("fang", CF(i * 1.2, -1.1, 0) * A(0, 0, math.pi), 0.8)
		end
		add("x", CF(0, 0.65, 0), 1.05)
	end,
	interrupt = function(add)
		add("note", CF(0, 0, -0.3), 2.1)
		add("x", CF(0, 0, 0.3), 0.8)
	end,
	guard = function(add)
		add("plate", CF(), 1.75)
		add("x", CF(1.1, -1.15, 0.6), 0.7)
	end,
	barrier = function(add)
		for i = -1, 1 do
			add("plate", CF(i * 1.45, 0.1, 0), 1.25)
		end
		add("x", CF(0, -1.35, 0.6), 0.6)
	end,
	retreat = function(add)
		add("x", CF(0.7, -0.1, 0), 1.35)
		add("arrow", CF(-1.4, 0, 0.3) * A(0, 0, math.pi), 0.95)
	end,
	slip = function(add)
		add("print", CF(-1.05, -0.95, 0), 0.8)
		add("print", CF(1.05, 0.95, 0), 0.8)
		add("arrow", CF(0, 0, 0.2) * A(0, 0, 0.75), 0.75)
	end,
	ambush = function(add)
		add("claw", CF(-0.75, 0.1, 0), 1.3)
		add("claw", CF(0.95, 0.1, 0) * A(0, math.pi, 0), 1.3)
	end,
	leap = function(add)
		add("print", CF(-0.5, -0.9, 0), 0.9)
		add("x", CF(1.25, -0.9, 0), 0.7)
		add("arrow", CF(0, 0.75, 0) * A(0, 0, math.pi / 2), 0.95)
		add("arrow", CF(0, 1.45, 0) * A(0, 0, math.pi / 2), 0.95)
	end,
	buff = function(add)
		add("star", CF(0, 0, -0.5), 1.75)
		add("x", CF(0, 0, 0.6), 0.95)
	end,
	fade = function(add)
		add("x", CF(-0.7, 0.35, 0), 0.95)
		add("print", CF(0.85, -0.55, 0.2), 0.95)
	end,
	mark = function(add)
		add("note", CF(0, 0, -0.3), 1.95)
		add("x", CF(0, 0, 0.4), 1.15)
	end,
}

local function block(v: Instance, d, cf: CFrame, k: number)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Shape = d[6] or Enum.PartType.Block
	p.Size, p.Color, p.Material = d[1] * k, d[3], if d[4] == Enum.Material.Neon then d[4] else Enum.Material.SmoothPlastic
	p.CFrame = cf * CF(d[2].Position * k) * d[2].Rotation
	p.Parent = v
end

local function draw(v: ViewportFrame, id: string)
	for _, o in v:GetChildren() do
		if o:IsA("BasePart") then
			o:Destroy()
		end
	end
	local a = C.petMoves[id]
	local arrange = a and ARRANGE[a.kind]
	if not arrange then
		return
	end
	local c = PetActs.Colors(a.pet)
	arrange(function(name: string, cf: CFrame, size: number)
		if name == "x" then
			name = a.prop
		end
		local list = (OWN[name] or Props[name])(c, a.slot)
		if LIE[name] then
			cf *= A(math.pi / 2 - 0.25, 0, 0)
		end
		local low, high = V(1, 1, 1) * 99, V(1, 1, 1) * -99
		for _, d in list do
			local s = d[1] / 2
			local r, u, l = d[2].RightVector * s.X, d[2].UpVector * s.Y, d[2].LookVector * s.Z
			local e = V(math.abs(r.X) + math.abs(u.X) + math.abs(l.X), math.abs(r.Y) + math.abs(u.Y) + math.abs(l.Y), math.abs(r.Z) + math.abs(u.Z) + math.abs(l.Z))
			low, high = low:Min(d[2].Position - e), high:Max(d[2].Position + e)
		end
		local span = high - low
		local k = size * 2 / math.max(span.X, span.Y, span.Z)
		local middle = cf * CF((low + high) * -0.5 * k)
		for _, d in list do
			block(v, d, middle, k)
		end
	end, a)
end

-- A picture of an attack. .Show(id) draws another one in the same place.
function M.Picture(parent: Instance, id: string?, props: any?): any
	local v = new("ViewportFrame", { Name = "Picture", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(165, 165, 178), LightColor = Color3.fromRGB(255, 250, 240), LightDirection = V(-0.5, -0.9, -0.8) }, nil)
	for k, x in pairs(props or {}) do
		v[k] = x
	end
	v.CurrentCamera = new("Camera", { FieldOfView = 24, CFrame = CFrame.lookAt(V(1.4, 2.1, 11.2), V(0, 0, 0)) }, v)
	v.Parent = parent
	local pic = { frame = v, id = nil }
	function pic.Show(want: string)
		if pic.id ~= want then
			pic.id = want
			draw(v, want)
		end
	end
	if id then
		pic.Show(id)
	end
	return pic
end

----------------------------------------------------------------------------------------------
-- The slots
----------------------------------------------------------------------------------------------
local bar: Frame
local slots = {}
local shownPet = nil
local wasTouch = nil

-- A ring that fills clockwise from the top: two halves, each a circle cut by a turning line.
local function ring(parent: GuiObject, thick: number, corner: UDim): any
	local cut = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.499, 0), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(1, 1) })
	local r = { strokes = {}, turns = {}, corners = {} }
	for i = 0, 1 do
		local half = new("Frame", { Name = "Half" .. i, BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.new(if i == 0 then 0.5 else 0, if i == 0 then 0 else -thick - 1, 0, -thick - 1), Size = UDim2.new(0.5, thick + 1, 1, 2 * thick + 2), ZIndex = 8 }, parent)
		local full = new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(if i == 0 then -1 else 0, if i == 0 then thick + 1 else thick + 1, 0, thick + 1), Size = UDim2.new(2, -2 * thick - 2, 1, -2 * thick - 2) }, half)
		r.corners[i + 1] = new("UICorner", { CornerRadius = corner }, full)
		r.strokes[i + 1] = new("UIStroke", { Thickness = thick, Color = UiKit.WHITE }, full)
		r.turns[i + 1] = new("UIGradient", { Transparency = cut, Rotation = 0 }, r.strokes[i + 1])
	end
	function r.Set(k: number)
		r.turns[1].Rotation = math.min(k, 0.5) * 360
		r.turns[2].Rotation = 180 + math.max(0, k - 0.5) * 360
	end
	return r
end

local function makeSlot(i: number): any
	local b = new("TextButton", { Name = if i == 4 then "Ultimate" else "Attack" .. i, Text = "", AutoButtonColor = false, Active = true, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(M.SLOT, M.SLOT), BackgroundColor3 = UiKit.INK }, bar)
	local s = { button = b, total = 0, last = 0 }
	s.corners = { new("UICorner", { CornerRadius = UDim.new(0, 12) }, b) }
	s.scale = new("UIScale", { Scale = 1 }, b)
	s.face = new("Frame", { Name = "Face", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -8), ClipsDescendants = true }, b)
	UiKit.Plate(s.face, UiKit.CARD, 10)
	for _, c in s.face:GetDescendants() do
		if c:IsA("UICorner") then
			table.insert(s.corners, c)
		end
	end
	s.glow = new("Frame", { Name = "Glow", Size = UDim2.fromScale(1, 1), BackgroundColor3 = UiKit.WHITE, BackgroundTransparency = 1, BorderSizePixel = 0 }, s.face)
	table.insert(s.corners, new("UICorner", { CornerRadius = UDim.new(0, 10) }, s.glow))
	s.edge = new("UIStroke", { Name = "Ring", Color = UiKit.INK, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	if i == 4 then
		s.pic = UiKit.Picture(s.face, { Position = UDim2.fromOffset(4, 6), Size = UDim2.new(1, -8, 1, -8) })
		s.ring = ring(b, 3, UDim.new(0, 12))
	else
		s.pic = M.Picture(s.face, nil, { Position = UDim2.fromOffset(6, 8), Size = UDim2.new(1, -12, 1, -12) })
	end
	s.cover = new("Frame", { Name = "Cover", Size = UDim2.fromScale(1, 0), BackgroundColor3 = UiKit.INK, BackgroundTransparency = 0.28, BorderSizePixel = 0, Visible = false, ZIndex = 5 }, s.face)
	s.coverCorner = new("UICorner", { CornerRadius = UDim.new(0, 10) }, s.cover)
	s.secs = Text(b, "", 22, { Name = "Seconds", Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 6 }, true)
	s.key = Text(b, tostring(i), 18, { Name = "Key", Position = UDim2.fromOffset(6, 2), Size = UDim2.fromOffset(44, 18), ZIndex = 7 }, true)
	s.name = Text(b, "", 13, { Name = "Title", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(M.SLOT + M.GAP - 2, M.FOOT), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top, LineHeight = 0.86 })
	return s
end

function M.Init(screen: Instance): { GuiButton }
	bar = new("Frame", { Name = "AttackBar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(M.WIDTH, M.SLOT + M.FOOT), BackgroundTransparency = 1, Visible = false, ZIndex = 3 }, screen)
	bar:SetAttribute("Skip", true)
	M.scale = new("UIScale", { Scale = 1 }, bar)
	local out = {}
	for i = 1, 4 do
		slots[i] = makeSlot(i)
		out[i] = slots[i].button
	end
	M.Place(false, 1)
	return out
end

-- touch: `spots` are the middles of the four round buttons, in the pixels of the screen gui.
function M.Place(touch: boolean, scale: number, spots: { Vector2 }?)
	M.scale.Scale = scale
	if touch and spots then
		bar.AnchorPoint, bar.Position, bar.Size = Vector2.zero, UDim2.new(), UDim2.fromScale(1, 1)
	else
		bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -8), UDim2.fromOffset(M.WIDTH, M.SLOT + M.FOOT)
	end
	for i, s in slots do
		if touch and spots then
			s.button.Position = UDim2.fromOffset(spots[i].X, spots[i].Y)
		else
			s.button.Position = UDim2.fromOffset((i - 0.5) * M.SLOT + (i - 1) * M.GAP, M.SLOT / 2)
		end
		if touch ~= wasTouch then
			local size = if touch then M.TOUCH else M.SLOT
			s.button.Size = UDim2.fromOffset(size, size)
			local round = if touch then UDim.new(1, 0) else UDim.new(0, 12)
			s.corners[1].CornerRadius = round
			for k = 2, #s.corners do
				s.corners[k].CornerRadius = if touch then round else UDim.new(0, 10)
			end
			s.coverCorner.CornerRadius = if touch then round else UDim.new(0, 10)
			if s.ring then
				for _, corner in s.ring.corners do
					corner.CornerRadius = round
				end
			end
			s.key.Visible, s.name.Visible = not touch, not touch
			s.secs.TextSize = if touch then 20 else 22
		end
	end
	wasTouch = touch
end

local breath: Tween? = nil
local function breathe(on: boolean)
	local s = slots[4]
	if on == (breath ~= nil) then
		return
	end
	if breath then
		breath:Cancel()
		breath = nil
		s.ring.strokes[1].Transparency, s.ring.strokes[2].Transparency = 0, 0
		s.face.BackgroundColor3 = UiKit.CARD
		s.glow.BackgroundTransparency = 1
	end
	if on then
		UiKit.Tween(s.scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		s.scale.Scale = 1.12
		s.face.BackgroundColor3 = UiKit.GOLD
		breath = TweenService:Create(s.glow, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.6 });
		(breath :: Tween):Play()
	end
end

-- A key that does nothing yet: the slot dips a little.
function M.Nudge(i: number)
	local s = slots[i]
	if s and bar.Visible then
		s.scale.Scale = 0.93
		UiKit.Tween(s.scale, 0.18, { Scale = 1 })
	end
end
function M.Button(i: number): GuiButton?
	return slots[i] and slots[i].button
end

-- v = { show, pet (its id), keys (4 words), waits (3: seconds), charge (0 to 1), ready, blocked (hands full) }
function M.Render(v: any)
	local def = C.pets[v.pet]
	local on = def ~= nil and (v.show or M.Always)
	if bar.Visible ~= on then
		bar.Visible = on
		player:SetAttribute("AttackBar", if on then true else nil)
		if not on then
			breathe(false)
		end
	end
	if not on then
		return
	end
	if shownPet ~= v.pet then
		shownPet = v.pet
		breathe(false)
		local color = PetActs.Colors(v.pet).g
		for i = 1, 3 do
			local a = C.petMoves[def.attacks[i]]
			slots[i].pic.Show(a.id)
			slots[i].name.Text = a.name
			slots[i].total, slots[i].last = 0, 0
		end
		local s = slots[4]
		s.color = color
		s.pic.Show("pet", v.pet, { zoom = 1.25 })
		s.name.Text = C.ultimates[def.ultimate].name
		for _, stroke in s.ring.strokes do
			stroke.Color = color:Lerp(UiKit.WHITE, 0.25)
		end
	end
	for i, s in slots do
		if v.keys[i] and s.key.Text ~= v.keys[i] then
			s.key.Text = v.keys[i]
		end
		local wait = if i < 4 then v.waits[i] else 0
		if wait > 0.05 then
			if wait > s.last + 0.1 or s.total <= 0 then
				s.total = wait -- a new rest has begun: that is the full length
			end
			s.last = wait
			s.cover.Visible, s.secs.Visible = true, true
			s.cover.Size = UDim2.fromScale(1, if wasTouch then 1 else math.clamp(wait / math.max(s.total, 0.05), 0, 1)) -- (a round button: dark as a whole)
			local words = if wait >= 9.95 then string.format("%d", math.ceil(wait)) else string.format("%.1f", wait)
			if s.secs.Text ~= words then
				s.secs.Text = words
			end
		elseif s.total > 0 then
			s.total, s.last = 0, 0
			s.cover.Visible, s.secs.Visible = false, false
			s.scale.Scale = 1.1 -- ready again
			UiKit.Tween(s.scale, 0.2, { Scale = 1 })
		end
	end
	local s = slots[4]
	s.ring.Set(math.clamp(v.charge, 0, 1))
	s.face.BackgroundTransparency = if v.blocked then 0.5 else 0
	breathe(v.ready and not v.blocked)
end

return M
