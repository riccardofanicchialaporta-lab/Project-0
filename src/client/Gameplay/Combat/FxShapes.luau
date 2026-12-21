--!strict
-- The shapes of a hit (D-100), all from small fixed pools:
--   Star     a hard star that pops and spins for a few frames      (UI on a billboard)
--   Ring     a shock ring on the ground, a wall or in the air       (UI on a flat part)
--   Burst    the same ring turned to the camera: what a hit leaves
--   Crack    cracks in the ground or a wall                         (UI on a flat part)
--   Moon     a full moon that flashes up behind the fighters        (UI on a billboard)
--   Arc      a crescent that sweeps around                          (two curved beams)
--   Sparks, Glow, Dust   particles                                  (built-in soft textures)
--   Number, Flash        damage text, a lit-up body
-- The sharp shapes are drawn here because Roblox's built-in pictures are soft dots. When
-- CombatAssets has a picture for a shape, the picture is used instead.
local TweenService = game:GetService("TweenService")

local Assets = require(script.Parent:WaitForChild("FxAssets")) :: any
local World = require(script.Parent:WaitForChild("FxWorld")) :: any
local ClientSettings = require(script.Parent.Parent:WaitForChild("ClientSettings"))

local FxShapes = {}

local WHITE = Color3.new(1, 1, 1)
local MAX_DISTANCE = 160
local RING_EDGE = 118 -- pixels from the middle to the outer edge of a ring (its picture is 256 wide)

type Star = { att: Attachment, gui: BillboardGui, spin: Frame, rays: { GuiObject }, core: GuiObject?, stamp: number }
type Ring = { part: Part, guis: { SurfaceGui }, strokes: { UIStroke }, images: { ImageLabel }, stamp: number }
type Crack = { part: Part, gui: SurfaceGui, group: CanvasGroup, lines: { GuiObject }, stamp: number }
type Moon = { att: Attachment, gui: BillboardGui, disc: GuiObject, scale: UIScale, stamp: number }
type Rig = { att: Attachment, sparks: ParticleEmitter, glow: ParticleEmitter, dust: ParticleEmitter }
type Number = { att: Attachment, gui: BillboardGui, label: TextLabel, scale: UIScale, stamp: number }
type Flash = { highlight: Highlight, stamp: number }
type Arc = {
	part: Part,
	beams: { Beam },
	active: boolean,
	startedAt: number,
	seconds: number,
	base: CFrame,
	from: number,
	to: number,
	follow: BasePart?,
}

local built = 0 -- the world generation the pools belong to
local stars: { Star } = {}
local rings: { Ring } = {}
local cracks: { Crack } = {}
local moons: { Moon } = {}
local rigs: { Rig } = {}
local numbers: { Number } = {}
local NUMBER_NEAR = 3 -- studs the damage text sits in front of the body
local flashes: { Flash } = {}
local arcs: { Arc } = {}
local turns: { [string]: number } = {}

----------------------------------------------------------------------------------------------
-- Building the pools
----------------------------------------------------------------------------------------------
local function attachment(name: string, parent: Instance): Attachment
	local att = Instance.new("Attachment")
	att.Name = name
	att.Parent = parent
	return att
end

local function billboard(name: string, att: Attachment, parent: Instance): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Size = UDim2.fromScale(1, 1) -- studs
	gui.LightInfluence = 0
	gui.MaxDistance = MAX_DISTANCE
	gui.Adornee = att
	gui.Enabled = false
	gui.ResetOnSpawn = false
	gui.Parent = parent
	return gui
end

local function round(parent: Instance, size: number): Frame
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(size, size)
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = WHITE
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = frame
	frame.Parent = parent
	return frame
end

local function picture(parent: Instance, id: string): ImageLabel
	local image = Instance.new("ImageLabel")
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 1
	image.Image = id
	image.Parent = parent
	return image
end

local function buildStar(i: number, anchor: Part): Star
	local att = attachment("Star" .. i, anchor)
	local gui = billboard("Star" .. i, att, anchor)
	gui.StudsOffset = Vector3.new(0, 0, 2.2) -- in front of the body, not inside it
	gui.Brightness = 3
	local spin = Instance.new("Frame")
	spin.Name = "Spin"
	spin.AnchorPoint = Vector2.new(0.5, 0.5)
	spin.Position = UDim2.fromScale(0.5, 0.5)
	spin.Size = UDim2.fromScale(1, 1)
	spin.BackgroundTransparency = 1
	spin.Parent = gui
	local rays: { GuiObject } = {}
	local core: GuiObject? = nil
	local own = Assets.Own("star")
	if own then
		table.insert(rays, picture(spin, own))
	else
		-- four thin bars through the middle, fading out to both ends: an eight-pointed star
		for r = 0, 3 do
			local long = r % 2 == 0
			local bar = Instance.new("Frame")
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Position = UDim2.fromScale(0.5, 0.5)
			bar.Size = UDim2.fromScale(if long then 1 else 0.62, if long then 0.085 else 0.06)
			bar.Rotation = r * 45
			bar.BorderSizePixel = 0
			bar.BackgroundColor3 = WHITE
			local fade = Instance.new("UIGradient")
			fade.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.3, 0.25),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(0.7, 0.25),
				NumberSequenceKeypoint.new(1, 1),
			})
			fade.Parent = bar
			bar.Parent = spin
			table.insert(rays, bar)
		end
		core = round(spin, 0.24)
	end
	return { att = att, gui = gui, spin = spin, rays = rays, core = core, stamp = 0 }
end

local function surface(part: Part, face: Enum.NormalId, pixels: number): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = face.Name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize -- stretches with the part, so growing costs nothing
	gui.CanvasSize = Vector2.new(pixels, pixels)
	gui.MaxDistance = MAX_DISTANCE
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = part
	return gui
end

local function buildRing(i: number, parent: Instance): Ring
	local part = World.Part("Ring" .. i, parent)
	part.Size = Vector3.new(1, 0.05, 1)
	local own = Assets.Own("ring")
	local slot: Ring = { part = part, guis = {}, strokes = {}, images = {}, stamp = 0 }
	for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
		local gui = surface(part, face, 256)
		gui.LightInfluence = 0
		gui.Brightness = 2.5
		if own then
			table.insert(slot.images, picture(gui, own))
		else
			local circle = round(gui, 0.84)
			circle.BackgroundTransparency = 1
			local stroke = Instance.new("UIStroke")
			stroke.Color = WHITE
			stroke.Thickness = 10
			stroke.Parent = circle
			table.insert(slot.strokes, stroke)
		end
		table.insert(slot.guis, gui)
	end
	return slot
end

-- One set of cracks: crooked lines from the middle, thinner toward the end, some with a branch.
local function buildCrack(i: number, parent: Instance): Crack
	local part = World.Part("Crack" .. i, parent)
	part.Size = Vector3.new(1, 0.05, 1)
	local gui = surface(part, Enum.NormalId.Top, 512)
	gui.LightInfluence = 1
	local group = Instance.new("CanvasGroup")
	group.Size = UDim2.fromScale(1, 1)
	group.BackgroundTransparency = 1
	group.Parent = gui
	local lines: { GuiObject } = {}
	local own = Assets.Own("crack")
	if own then
		table.insert(lines, picture(group, own))
	else
		local random = Random.new(i * 97)
		local function line(from: Vector2, to: Vector2, width: number)
			local middle = (from + to) / 2
			local across = to - from
			local bar = Instance.new("Frame")
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Position = UDim2.fromOffset(middle.X, middle.Y)
			bar.Size = UDim2.fromOffset(across.Magnitude + width * 0.6, width)
			bar.Rotation = math.deg(math.atan2(across.Y, across.X))
			bar.BorderSizePixel = 0
			bar.Parent = group
			table.insert(lines, bar)
		end
		local rays = 8
		for r = 1, rays do
			local angle = (r + random:NextNumber(-0.3, 0.3)) / rays * 2 * math.pi
			local at = Vector2.new(256, 256)
			local reach = random:NextNumber(0.7, 1) * 245
			for s = 1, 3 do
				local turn = angle + random:NextNumber(-0.45, 0.45)
				local to = at + Vector2.new(math.cos(turn), math.sin(turn)) * (reach / 3)
				line(at, to, ({ 15, 9, 4 })[s])
				if s == 2 and r % 2 == 0 then
					local side = angle + random:NextNumber(0.7, 1) * (if random:NextNumber() < 0.5 then -1 else 1)
					line(at, at + Vector2.new(math.cos(side), math.sin(side)) * (reach / 4), 5)
				end
				at = to
			end
		end
	end
	return { part = part, gui = gui, group = group, lines = lines, stamp = 0 }
end

local function buildMoon(i: number, anchor: Part): Moon
	local att = attachment("Moon" .. i, anchor)
	local gui = billboard("Moon" .. i, att, anchor)
	gui.StudsOffset = Vector3.new(0, 1, -4) -- behind the fighters: it lights them, never hides them
	gui.Brightness = 2
	local own = Assets.Own("moon")
	local disc: GuiObject
	if own then
		disc = picture(gui, own)
	else
		disc = round(gui, 0.8)
		local rim = Instance.new("UIStroke")
		rim.Color = WHITE
		rim.Thickness = 3
		rim.Transparency = 0.3
		rim.Parent = disc
		for _, crater in ipairs({ Vector3.new(0.32, 0.36, 0.2), Vector3.new(0.64, 0.6, 0.26), Vector3.new(0.58, 0.24, 0.12) }) do
			local spot = round(disc, crater.Z)
			spot.Position = UDim2.fromScale(crater.X, crater.Y)
			spot.BackgroundColor3 = Color3.fromRGB(190, 205, 235)
			spot.BackgroundTransparency = 0.4
		end
	end
	local scale = Instance.new("UIScale")
	scale.Parent = disc
	return { att = att, gui = gui, disc = disc, scale = scale, stamp = 0 }
end

local function buildRig(i: number, anchor: Part): Rig
	local att = attachment("Burst" .. i, anchor)
	local function emitter(name: string, texture: string): ParticleEmitter
		local e = Instance.new("ParticleEmitter")
		e.Name = name
		e.Texture = Assets.Texture(texture)
		e.Rate = 0
		e.EmissionDirection = Enum.NormalId.Top
		e.Parent = att
		return e
	end
	-- long thin sparks that fly along their own direction
	local sparks = emitter("Sparks", "streak")
	sparks.Orientation = Enum.ParticleOrientation.VelocityParallel
	sparks.Squash = NumberSequence.new(2.4, 2.9)
	sparks.Lifetime = NumberRange.new(0.12, 0.3)
	sparks.Drag = 5
	sparks.LightEmission = 1
	sparks.Brightness = 4
	sparks.ZOffset = 1
	sparks.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.7, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	local glow = emitter("Glow", "glow")
	glow.Lifetime = NumberRange.new(0.12, 0.18)
	glow.Speed = NumberRange.new(0)
	glow.LightEmission = 1
	glow.Brightness = 2
	glow.ZOffset = 1.5
	glow.Transparency = NumberSequence.new(0.1, 1)
	local dust = emitter("Dust", "smoke")
	dust.Lifetime = NumberRange.new(0.45, 0.95)
	dust.SpreadAngle = Vector2.new(80, 80)
	dust.Drag = 5 -- shoots out, then hangs
	dust.Acceleration = Vector3.new(0, 3, 0)
	dust.Rotation = NumberRange.new(0, 360)
	dust.RotSpeed = NumberRange.new(-60, 60)
	dust.LightInfluence = 1
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(0.4, 0.65),
		NumberSequenceKeypoint.new(1, 1),
	})
	return { att = att, sparks = sparks, glow = glow, dust = dust }
end

local function buildNumber(i: number, anchor: Part): Number
	local att = attachment("Number" .. i, anchor)
	local gui = billboard("Number" .. i, att, anchor)
	gui.Size = UDim2.fromOffset(260, 60)
	-- not AlwaysOnTop (some screens do not draw those): pulled toward the camera instead
	gui.Brightness = 2
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextSize = 26
	label.TextColor3 = WHITE
	label.TextStrokeTransparency = 0.2
	label.Text = ""
	label.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = label
	return { att = att, gui = gui, label = label, scale = scale, stamp = 0 }
end

-- A crescent: two curved beams, wide where they meet and thin at the tips.
local function buildArc(i: number, parent: Instance): Arc
	local part = World.Part("Arc" .. i, parent)
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	-- a half circle of radius 1 around the part; Play scales it. Right vectors are the tangents.
	local a = attachment("A", part)
	a.CFrame = CFrame.fromMatrix(Vector3.new(-1, 0, 0), -Vector3.zAxis, Vector3.yAxis)
	local b = attachment("B", part)
	b.CFrame = CFrame.fromMatrix(Vector3.new(0, 0, -1), Vector3.xAxis, Vector3.yAxis)
	local c = attachment("C", part)
	c.CFrame = CFrame.fromMatrix(Vector3.new(1, 0, 0), Vector3.zAxis, Vector3.yAxis)
	local beams: { Beam } = {}
	for n, pair in ipairs({ { a, b }, { b, c } }) do
		local beam = Instance.new("Beam")
		beam.Name = "Beam" .. n
		beam.Attachment0 = pair[1]
		beam.Attachment1 = pair[2]
		beam.Segments = 12
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Brightness = 3
		beam.Enabled = false
		local own = Assets.Own("slash")
		if own then
			beam.Texture = own
		end
		beam.Parent = part
		table.insert(beams, beam)
	end
	return { part = part, beams = beams, active = false, startedAt = 0, seconds = 0.1, base = CFrame.identity, from = 0, to = 0, follow = nil }
end

local function ensure()
	local folder, anchor, generation = World.Get()
	if built == generation then
		return
	end
	built = generation
	stars, rings, cracks, moons, rigs, numbers, flashes, arcs = {}, {}, {}, {}, {}, {}, {}, {}
	table.clear(turns)
	for i = 1, 5 do
		table.insert(stars, buildStar(i, anchor))
	end
	for i = 1, 8 do
		table.insert(rings, buildRing(i, folder))
	end
	for i = 1, 4 do
		table.insert(cracks, buildCrack(i, folder))
	end
	for i = 1, 2 do
		table.insert(moons, buildMoon(i, anchor))
	end
	for i = 1, 10 do
		table.insert(rigs, buildRig(i, anchor))
	end
	for i = 1, 12 do
		table.insert(numbers, buildNumber(i, anchor))
	end
	for i = 1, 4 do
		table.insert(arcs, buildArc(i, folder))
	end
	for i = 1, 5 do
		local highlight = Instance.new("Highlight")
		highlight.Name = "Flash" .. i
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.OutlineTransparency = 1
		highlight.FillTransparency = 1
		highlight.Enabled = false
		highlight.Parent = folder
		table.insert(flashes, { highlight = highlight, stamp = 0 })
	end
end

local function nextIndex(name: string, count: number): number
	local i = (turns[name] or 0) % count + 1
	turns[name] = i
	return i
end

local function tween(object: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, direction: Enum.EasingDirection?, wait: number?)
	TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out, 0, false, wait or 0), goal):Play()
end

----------------------------------------------------------------------------------------------
-- The crescents move every frame
----------------------------------------------------------------------------------------------
local wakeArcs = World.Register(function(_dt: number, now: number): boolean
	local busy = false
	for _, arc in ipairs(arcs) do
		if arc.active then
			local t = (now - arc.startedAt) / arc.seconds
			local follow = arc.follow
			if t >= 1 or (follow and not follow.Parent) then
				arc.active = false
				arc.follow = nil
				for _, beam in ipairs(arc.beams) do
					beam.Enabled = false
				end
			else
				local eased = 1 - (1 - t) * (1 - t)
				local base = if follow then follow.CFrame * arc.base else arc.base
				arc.part.CFrame = base * CFrame.Angles(0, arc.from + (arc.to - arc.from) * eased, 0)
				local fade = NumberSequence.new(1 - math.min(1, t / 0.15) * (1 - t * t)) -- in quickly, out slowly
				for _, beam in ipairs(arc.beams) do
					beam.Transparency = fade
				end
				busy = true
			end
		end
	end
	return busy
end) :: () -> ()

----------------------------------------------------------------------------------------------
-- API
----------------------------------------------------------------------------------------------
-- Builds every pool now (at the start of the game, not at the first punch).
function FxShapes.Prepare()
	ensure()
end

function FxShapes.Star(position: Vector3, color: Color3, studs: number, seconds: number)
	ensure()
	local slot = stars[nextIndex("star", #stars)]
	slot.stamp += 1
	local stamp = slot.stamp
	slot.att.WorldPosition = position
	for _, ray in ipairs(slot.rays) do
		if ray:IsA("ImageLabel") then
			ray.ImageColor3 = color:Lerp(WHITE, 0.6)
		else
			ray.BackgroundColor3 = color:Lerp(WHITE, 0.6)
		end
	end
	local turn = math.random(0, 89)
	slot.spin.Rotation = turn
	slot.gui.Size = UDim2.fromScale(studs, studs) -- full size on the very first frame: that is the crack
	slot.gui.Enabled = true
	tween(slot.spin, seconds, { Rotation = turn + 40 })
	tween(slot.gui, seconds, { Size = UDim2.fromScale(studs * 0.4, studs * 0.4) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	-- it melts away instead of going out
	for _, ray in ipairs(slot.rays) do
		if ray:IsA("ImageLabel") then
			ray.ImageTransparency = 0
			tween(ray, seconds, { ImageTransparency = 1 }, nil, Enum.EasingDirection.In)
		else
			ray.BackgroundTransparency = 0
			tween(ray, seconds, { BackgroundTransparency = 1 }, nil, Enum.EasingDirection.In)
		end
	end
	local core = slot.core
	if core then
		core.BackgroundTransparency = 0
		tween(core, seconds, { BackgroundTransparency = 1 }, nil, Enum.EasingDirection.In)
	end
	task.delay(seconds, function()
		if slot.stamp == stamp then
			slot.gui.Enabled = false
		end
	end)
end

-- A ring flat on `normal` (up: the ground; the hit direction: a ring in the air).
-- Growing = "it landed": starts thick, shoots out, gets thin and fades as it slows down.
-- Shrinking = "it lands here".
function FxShapes.Ring(position: Vector3, normal: Vector3, color: Color3, from: number, to: number, seconds: number, thick: number?)
	ensure()
	local slot = rings[nextIndex("ring", #rings)]
	slot.stamp += 1
	local stamp = slot.stamp
	local growing = to >= from
	slot.part.CFrame = World.Along(position + normal * 0.12, normal)
	slot.part.Size = Vector3.new(from, 0.05, from)
	for _, gui in ipairs(slot.guis) do
		gui.Enabled = true
	end
	local style = if growing then Enum.EasingStyle.Cubic else Enum.EasingStyle.Linear
	local wide = thick or 20
	tween(slot.part, seconds, { Size = Vector3.new(to, 0.05, to) }, style)
	for _, stroke in ipairs(slot.strokes) do
		stroke.Color = color
		local circle = stroke.Parent
		if growing then
			-- the outer edge keeps its place in the picture; the line gets thin toward the inside
			stroke.Thickness = wide
			stroke.Transparency = 0.05
			tween(stroke, seconds, { Thickness = 1.5 })
			-- (Out on the thickness, In on the fade: two tweens, each on its own property)
			tween(stroke, seconds, { Transparency = 1 }, nil, Enum.EasingDirection.In)
			if circle and circle:IsA("GuiObject") then
				local start = math.max(0.1, (RING_EDGE - wide) / 128)
				circle.Size = UDim2.fromScale(start, start)
				tween(circle, seconds, { Size = UDim2.fromScale((RING_EDGE - 1.5) / 128, (RING_EDGE - 1.5) / 128) })
			end
		else
			stroke.Thickness = 6
			stroke.Transparency = 1
			if circle and circle:IsA("GuiObject") then
				circle.Size = UDim2.fromScale(0.84, 0.84)
				tween(circle, 0.01, { Size = UDim2.fromScale(0.84, 0.84) }) -- ends a growing ring that still runs here
			end
			tween(stroke, seconds, { Thickness = 12, Transparency = 0 })
		end
	end
	for _, image in ipairs(slot.images) do
		image.ImageColor3 = color
		image.ImageTransparency = if growing then 0 else 0.3
		tween(image, seconds, { ImageTransparency = if growing then 1 else 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	task.delay(seconds, function()
		if slot.stamp == stamp then
			for _, gui in ipairs(slot.guis) do
				gui.Enabled = false
			end
		end
	end)
end

-- The ring of a hit: thick and bright at first, then a clean thin circle, turned to the camera.
function FxShapes.Burst(position: Vector3, color: Color3, from: number, to: number, seconds: number, thick: number?)
	local camera = workspace.CurrentCamera
	local toCamera = if camera then camera.CFrame.Position - position else Vector3.yAxis
	FxShapes.Ring(position, if toCamera.Magnitude > 0.1 then toCamera.Unit else Vector3.yAxis, color, from, to, seconds, thick)
end

-- glow: the lines light up in this colour first (Full Bloom), then go dark.
function FxShapes.Crack(position: Vector3, normal: Vector3, studs: number, seconds: number, glow: Color3?)
	ensure()
	local slot = cracks[nextIndex("crack", #cracks)]
	slot.stamp += 1
	local stamp = slot.stamp
	slot.part.CFrame = World.Along(position + normal * 0.06, normal) * CFrame.Angles(0, math.random() * 2 * math.pi, 0)
	slot.part.Size = Vector3.new(studs * 0.5, 0.05, studs * 0.5)
	slot.group.GroupTransparency = 0.05
	slot.gui.LightInfluence = if glow then 0 else 1
	slot.gui.Enabled = true
	local dark = Color3.fromRGB(28, 22, 20)
	for _, line in ipairs(slot.lines) do
		if line:IsA("ImageLabel") then
			line.ImageColor3 = if glow then glow else dark
		else
			line.BackgroundColor3 = if glow then glow else dark
		end
		if glow then
			tween(line, 0.5, if line:IsA("ImageLabel") then { ImageColor3 = dark } else { BackgroundColor3 = dark }, nil, nil, 0.15)
		end
	end
	tween(slot.part, 0.09, { Size = Vector3.new(studs, 0.05, studs) })
	tween(slot.group, seconds * 0.4, { GroupTransparency = 1 }, nil, Enum.EasingDirection.In, seconds * 0.6)
	task.delay(seconds, function()
		if slot.stamp == stamp then
			slot.gui.Enabled = false
		end
	end)
end

function FxShapes.Moon(position: Vector3, studs: number, seconds: number)
	ensure()
	local slot = moons[nextIndex("moon", #moons)]
	slot.stamp += 1
	local stamp = slot.stamp
	slot.att.WorldPosition = position
	slot.gui.Size = UDim2.fromScale(studs, studs)
	slot.scale.Scale = 0.55
	local disc: any = slot.disc
	local image = disc:IsA("ImageLabel")
	if image then
		disc.ImageTransparency = 0.05
	else
		disc.BackgroundColor3 = Color3.fromRGB(236, 241, 255)
		disc.BackgroundTransparency = 0.08
	end
	slot.gui.Enabled = true
	tween(slot.scale, seconds * 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	-- started later, not with a delay: a second tween on the same property ends the first one
	task.delay(seconds * 0.6, function()
		if slot.stamp == stamp then
			tween(slot.scale, seconds * 0.4, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
	task.delay(seconds, function()
		if slot.stamp == stamp then
			slot.gui.Enabled = false
		end
	end)
end

-- A crescent that sweeps `sweep` radians. base: where (its flat plane is X and Z, the middle of
-- the crescent points forward). follow: moves with this part, then base is relative to it.
function FxShapes.Arc(base: CFrame, radius: number, width: number, color: Color3, sweep: number, seconds: number, follow: BasePart?)
	ensure()
	local arc = arcs[nextIndex("arc", #arcs)]
	arc.startedAt = os.clock()
	arc.seconds = math.max(seconds, 0.05)
	arc.base = base
	arc.from, arc.to = -sweep / 2, sweep / 2
	arc.follow = follow
	arc.active = true
	local curve = radius * 0.5523 -- turns a Bezier curve into a quarter circle
	for n, beam in ipairs(arc.beams) do
		local a0, a1 = beam.Attachment0, beam.Attachment1
		if a0 and a1 then
			a0.Position = a0.Position.Unit * radius
			a1.Position = a1.Position.Unit * radius
		end
		beam.CurveSize0 = curve
		beam.CurveSize1 = curve
		beam.Width0 = if n == 1 then 0 else width
		beam.Width1 = if n == 1 then width else 0
		beam.Color = ColorSequence.new(color:Lerp(WHITE, 0.35))
		beam.Transparency = NumberSequence.new(1)
		beam.Enabled = true
	end
	arc.part.CFrame = (if follow then follow.CFrame * base else base) * CFrame.Angles(0, arc.from, 0)
	wakeArcs()
end

local function rigAt(position: Vector3, direction: Vector3?): Rig
	ensure()
	local rig = rigs[nextIndex("rig", #rigs)]
	rig.att.WorldCFrame = World.Along(position, direction or Vector3.yAxis)
	return rig
end

-- direction = nil: to all sides.
function FxShapes.Sparks(position: Vector3, direction: Vector3?, color: Color3, count: number, speed: number, size: number, spread: number?)
	local rig = rigAt(position, direction)
	local e = rig.sparks
	local angle = if direction then (spread or 45) else 180
	e.SpreadAngle = Vector2.new(angle, angle)
	e.Color = ColorSequence.new(WHITE, color)
	e.Speed = NumberRange.new(speed * 0.45, speed)
	e.Size = NumberSequence.new(size, 0)
	e:Emit(Assets.Count(count))
end

function FxShapes.Glow(position: Vector3, color: Color3, size: number)
	local e = rigAt(position).glow
	e.Color = ColorSequence.new(color)
	local full = math.min(size, 10)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, full * 0.7),
		NumberSequenceKeypoint.new(0.25, full),
		NumberSequenceKeypoint.new(1, full * 0.6),
	})
	e:Emit(2)
end

function FxShapes.Dust(position: Vector3, direction: Vector3?, color: Color3, count: number, speed: number, size: number, spread: number?)
	local e = rigAt(position, direction).dust
	local angle = spread or 80
	e.SpreadAngle = Vector2.new(angle, angle)
	e.Color = ColorSequence.new(color:Lerp(Color3.fromRGB(225, 220, 210), 0.45))
	e.Speed = NumberRange.new(speed * 0.4, speed)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.35),
		NumberSequenceKeypoint.new(0.25, size * 0.8),
		NumberSequenceKeypoint.new(1, size),
	})
	e:Emit(Assets.Count(count))
end

function FxShapes.Number(position: Vector3, text: string, color: Color3, size: number, seconds: number)
	ensure()
	local slot = numbers[nextIndex("number", #numbers)]
	slot.stamp += 1
	local stamp = slot.stamp
	slot.att.WorldPosition = position + Vector3.new((math.random() - 0.5) * 2, 2.2 + math.random() * 0.6, (math.random() - 0.5) * 2)
	slot.label.Text = text
	slot.label.TextColor3 = color
	slot.label.TextSize = size
	slot.label.TextTransparency = 0
	slot.label.TextStrokeTransparency = 0.2
	slot.label.Rotation = math.random(-7, 7)
	slot.gui.StudsOffset = Vector3.new(0, 0, NUMBER_NEAR)
	slot.scale.Scale = 1.7 -- slams in, then settles
	slot.gui.Enabled = true
	tween(slot.scale, 0.12, { Scale = 1 })
	tween(slot.gui, seconds, { StudsOffset = Vector3.new(0, 2.4, NUMBER_NEAR) })
	tween(slot.label, seconds * 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 }, nil, Enum.EasingDirection.In, seconds * 0.6)
	task.delay(seconds + 0.02, function()
		if slot.stamp == stamp then
			slot.gui.Enabled = false
		end
	end)
end

function FxShapes.Flash(model: Model?, color: Color3, seconds: number, strength: number?)
	if not model then
		return
	end
	ensure()
	local slot = flashes[nextIndex("flash", #flashes)]
	slot.stamp += 1
	local stamp = slot.stamp
	local h = slot.highlight
	h.Adornee = model
	h.FillColor = color
	-- "Fewer flashes" (Stage 24A): hit glints are much softer
	h.FillTransparency = 1 - (strength or 0.8) * (if ClientSettings.Get("reduceFlashing") then 0.35 else 1)
	h.Enabled = true
	tween(h, seconds, { FillTransparency = 1 }, nil, Enum.EasingDirection.In)
	task.delay(seconds, function()
		if slot.stamp == stamp then
			h.Enabled = false
			h.Adornee = nil
		end
	end)
end

return FxShapes
