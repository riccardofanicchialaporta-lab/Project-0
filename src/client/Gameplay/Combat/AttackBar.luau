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
local Art = require(Combat.Parent:WaitForChild("Art"))
local Vfx = require(Combat:WaitForChild("Vfx"))
local PetActs = require(Combat:WaitForChild("PetMoveLooks"))
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config"))

local M = { Always = false }
local player = Players.LocalPlayer
local new, Text = UiKit.New, UiKit.Text
local C = Config.Combat
M.SLOT, M.BIG, M.GAP, M.TOUCH = 68, 88, 8, 54 -- (the ultimate is bigger)
M.WIDTH = 3 * M.SLOT + M.BIG + 3 * M.GAP
M.FOOT = 24 -- the names under the slots

-- A picture of an attack (drawn, tools/art). .Show(id) puts another one in the same place.
function M.Picture(parent: Instance, id: string?, props: any?): any
	local image = Art.Make(parent, nil, props or { Size = UDim2.fromScale(1, 1) })
	image.Name = "Picture"
	local pic = { frame = image, id = nil }
	function pic.Show(want: string)
		if pic.id ~= want then
			pic.id = want
			local a = C.petMoves[want]
			Art.Put(image, if a then Art.Attack(a.pet, a.slot) else nil)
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
		-- what turns behind it, and the word above it, when it is ready
		s.rays = new("ImageLabel", { Name = "Rays", BackgroundTransparency = 1, Image = Vfx.SWIRL, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.75, 1.75), ImageTransparency = 0.15, Visible = false, ZIndex = -1 }, b)
		s.word = Text(b, "READY!", 17, { Name = "Ready", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.fromOffset(90, 20), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = UiKit.GOLD, Visible = false, ZIndex = 8 }, true)
		s.pic = UiKit.Picture(s.face, { Position = UDim2.fromOffset(4, 6), Size = UDim2.new(1, -8, 1, -8) })
		s.ring = ring(b, 3, UDim.new(0, 12))
	else
		s.pic = M.Picture(s.face, nil, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -4, 1, -4) })
	end
	s.cover = new("Frame", { Name = "Cover", Size = UDim2.fromScale(1, 0), BackgroundColor3 = UiKit.INK, BackgroundTransparency = 0.28, BorderSizePixel = 0, Visible = false, ZIndex = 5 }, s.face)
	s.coverCorner = new("UICorner", { CornerRadius = UDim.new(0, 10) }, s.cover)
	s.secs = Text(b, "", 22, { Name = "Seconds", Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 6 }, true)
	s.key = Text(b, tostring(i), 18, { Name = "Key", Position = UDim2.fromOffset(-5, -6), Size = UDim2.fromOffset(24, 24), AutomaticSize = Enum.AutomaticSize.X, TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0, BackgroundColor3 = UiKit.INK, ZIndex = 7 }, true)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, s.key)
	s.name = Text(b, "", 13, { Name = "Title", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset((if i == 4 then M.BIG else M.SLOT) + M.GAP - 2, M.FOOT), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top, LineHeight = 0.86 })
	return s
end

function M.Init(screen: Instance): { GuiButton }
	bar = new("Frame", { Name = "AttackBar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(M.WIDTH, M.BIG + M.FOOT), BackgroundTransparency = 1, Visible = false, ZIndex = 3 }, screen)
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
		bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -8), UDim2.fromOffset(M.WIDTH, M.BIG + M.FOOT)
	end
	for i, s in slots do
		if touch and spots then
			s.button.Position = UDim2.fromOffset(spots[i].X, spots[i].Y)
		else
			local big = i == 4
			s.button.Position = UDim2.fromOffset((i - 1) * (M.SLOT + M.GAP) + (if big then M.BIG else M.SLOT) / 2, M.BIG - (if big then M.BIG else M.SLOT) / 2)
		end
		if touch ~= wasTouch then
			local size = if touch then M.TOUCH elseif i == 4 then M.BIG else M.SLOT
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

local function edgeOf(s: any, color: Color3)
	local rim = s.face:FindFirstChild("PaintRim")
	if rim then
		rim.Color, rim.Thickness, rim.Transparency = color, 3, 0
	end
end
local breath: Tween? = nil
local turning: Tween? = nil
local function breathe(on: boolean)
	local s = slots[4]
	if on == (breath ~= nil) then
		return
	end
	if breath then
		breath:Cancel()
		breath = nil
		s.ring.strokes[1].Transparency, s.ring.strokes[2].Transparency = 0, 0
		s.rays.Visible, s.word.Visible = false, false
		if turning then
			turning:Cancel()
			turning = nil
		end
		UiKit.Paint(s.face, s.plate or UiKit.CARD)
		edgeOf(s, s.rim or UiKit.WHITE)
		s.glow.BackgroundTransparency = 1
	end
	if on then
		UiKit.Tween(s.scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		s.scale.Scale = 1.12
		UiKit.Paint(s.face, UiKit.GOLD)
		s.rays.Visible, s.word.Visible = true, not wasTouch
		s.rays.Rotation = 0
		turning = TweenService:Create(s.rays, TweenInfo.new(2.4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 });
		(turning :: Tween):Play()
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
		local h, sat = color:ToHSV()
		for i, s in slots do -- dark, so the picture shines; the edge has the pet's colour, the ultimate a dark shade of it
			s.plate = if i == 4 then Color3.fromHSV(h, math.clamp(sat, 0.2, 0.7), 0.42) else UiKit.CARD
			s.rim = color
			UiKit.Paint(s.face, s.plate)
			edgeOf(s, color)
		end
		slots[4].rays.ImageColor3 = color
		for i = 1, 3 do
			local a = C.petMoves[def.attacks[i]]
			slots[i].pic.Show(a.id)
			slots[i].name.Text = a.name
			slots[i].total, slots[i].last = 0, 0
			slots[i].cover.Visible, slots[i].secs.Visible = false, false -- the old pet's rest is not the new one's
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
