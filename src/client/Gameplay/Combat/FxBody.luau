--!strict
-- Effects that belong to a body (D-100): the trail and the glow on the hand or foot that
-- strikes, the Moonbond aura, the closing ring of light on the fist (Full Bloom), and the
-- afterimages and skid dust of somebody who is flying.
-- Lights are made once per limb and go away with the character. Ribbons and afterimages are
-- fixed pools.
local TweenService = game:GetService("TweenService")

local Shapes = require(script.Parent:WaitForChild("FxShapes")) :: any
local World = require(script.Parent:WaitForChild("FxWorld")) :: any
local Assets = require(script.Parent:WaitForChild("FxAssets")) :: any

local FxBody = {}

local WHITE = Color3.new(1, 1, 1)
local GHOSTS = 8
local GHOST_PARTS = { "Head", "UpperTorso", "Torso", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg" }
local GHOST_SECONDS = 0.28
local GHOST_GAP = 0.05
local SKID_GAP = 0.07
local MAX_FLIGHTS = 4
local FLIGHT_SECONDS = 1.5
local RIBBONS = 6
local RIBBON_POINTS = 12
local RIBBON_GAP = 0.8 -- studs between two points
local RIBBON_SLOW = 12 -- studs per second: slower than this shows nothing ...
local RIBBON_RANGE = 26 -- ... and this much faster shows all of it

type Ghost = { parts: { Part }, bornAt: number, active: boolean }
type Flight = { model: Model, root: BasePart, color: Color3, startedAt: number, skidAt: number, skidded: boolean, limit: number, lastAt: Vector3, lastTime: number }
type RibbonPoint = { at: Vector3, bornAt: number, strong: number }
type Ribbon = {
	atts: { Attachment },
	inner: { Beam },
	outer: { Beam },
	points: { RibbonPoint }, -- oldest first
	active: boolean,
	soft: boolean,
	part: BasePart?, -- the limb it follows
	face: BasePart?,
	width: number,
	lasts: number,
	startedAt: number,
	untilTime: number,
	lastAt: Vector3,
	lastTime: number,
	speed: number,
}
type Closing = { att: Attachment, gui: BillboardGui, stroke: UIStroke, scale: UIScale, stamp: number }

local built = 0
local ghosts: { Ghost } = {}
local ghostIndex = 1
local flights: { Flight } = {}
local closing: Closing? = nil
local ribbons: { Ribbon } = {}
local ribbonIndex = 1
local buildRibbon: (i: number, anchor: Part) -> Ribbon

local function ensure()
	local folder, anchor, generation = World.Get()
	if built == generation then
		return
	end
	built = generation
	ghosts = {}
	ghostIndex = 1
	for i = 1, GHOSTS do
		local parts: { Part } = {}
		for n = 1, 6 do
			local part = World.Part("Ghost" .. i .. "_" .. n, folder)
			part.Material = Enum.Material.Neon
			table.insert(parts, part)
		end
		table.insert(ghosts, { parts = parts, bornAt = 0, active = false })
	end
	ribbons = {}
	ribbonIndex = 1
	for i = 1, RIBBONS do
		table.insert(ribbons, buildRibbon(i, anchor))
	end
	local att = Instance.new("Attachment")
	att.Name = "BloomRing"
	att.Parent = anchor
	local gui = Instance.new("BillboardGui")
	gui.Name = "BloomRing"
	gui.Size = UDim2.fromScale(5, 5)
	gui.StudsOffset = Vector3.new(0, 0, 1.5)
	gui.LightInfluence = 0
	gui.Brightness = 3
	gui.Enabled = false
	gui.ResetOnSpawn = false
	gui.Parent = anchor
	local circle = Instance.new("Frame")
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = UDim2.fromScale(0.5, 0.5)
	circle.Size = UDim2.fromScale(0.94, 0.94)
	circle.BackgroundTransparency = 1
	circle.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = circle
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = circle
	local scale = Instance.new("UIScale")
	scale.Parent = circle
	closing = { att = att, gui = gui, stroke = stroke, scale = scale, stamp = 0 }
end

function FxBody.Prepare()
	ensure()
end

----------------------------------------------------------------------------------------------
-- The limb that strikes
----------------------------------------------------------------------------------------------
-- A ribbon of light behind the hand or foot. A Trail only knows where the limb was on each frame, so
-- a fast kick becomes a few straight pieces. Here the same points are joined with curves, so the
-- ribbon is round at any frame rate. It shows only where the limb is fast, stays away from the
-- face, gets thinner with age and fades. A new swing takes a new ribbon; the old one fades out.
local function ribbonBeam(name: string, from: Attachment, to: Attachment, parent: Instance): Beam
	local beam = Instance.new("Beam")
	beam.Name = name
	beam.Attachment0 = from
	beam.Attachment1 = to
	beam.Segments = 6
	beam.FaceCamera = true
	beam.LightEmission = 0.7
	beam.LightInfluence = 0
	beam.Brightness = 1.6
	beam.Enabled = false
	beam.Parent = parent
	return beam
end

function buildRibbon(i: number, anchor: Part): Ribbon
	local atts: { Attachment } = {}
	for n = 1, RIBBON_POINTS do
		local att = Instance.new("Attachment")
		att.Name = "Ribbon" .. i .. "_" .. n
		att.Parent = anchor
		table.insert(atts, att)
	end
	local inner: { Beam } = {}
	local outer: { Beam } = {}
	for n = 1, RIBBON_POINTS - 1 do
		table.insert(outer, ribbonBeam("RibbonWide", atts[n], atts[n + 1], anchor))
		table.insert(inner, ribbonBeam("RibbonCore", atts[n], atts[n + 1], anchor))
	end
	return {
		atts = atts, inner = inner, outer = outer, points = {}, active = false, soft = true,
		part = nil, face = nil, width = 1, lasts = 0.28, startedAt = 0, untilTime = 0,
		lastAt = Vector3.zero, lastTime = 0, speed = 0,
	}
end

local function hideRibbon(r: Ribbon)
	r.active = false
	r.part = nil
	r.face = nil
	table.clear(r.points)
	for n = 1, RIBBON_POINTS - 1 do
		r.inner[n].Enabled = false
		r.outer[n].Enabled = false
	end
end

local function tipOf(part: BasePart): Vector3
	return (part.CFrame * CFrame.new(0, -part.Size.Y * 0.25, 0)).Position
end

local function followLimb(r: Ribbon, part: BasePart, now: number)
	local at = tipOf(part)
	local passed = now - r.lastTime
	if passed > 1e-4 then
		local speed = (at - r.lastAt).Magnitude / passed
		r.speed += (speed - r.speed) * (1 - math.exp(-40 * passed))
		r.lastAt, r.lastTime = at, now
	end
	local strong = math.clamp((r.speed - RIBBON_SLOW) / RIBBON_RANGE, 0, 1)
	local face = r.face
	if face and face.Parent then
		strong *= math.clamp(((at - face.Position).Magnitude - 0.9) / 1.1, 0, 1)
	end
	strong *= math.clamp((now - r.startedAt) / 0.05, 0, 1)
	-- the last point is always the limb itself; it is left behind when it is far enough on
	local points = r.points
	local before = points[#points - 1]
	if not before or (at - before.at).Magnitude >= RIBBON_GAP then
		table.insert(points, { at = at, bornAt = now, strong = strong })
		if #points == 1 then
			table.insert(points, { at = at, bornAt = now, strong = strong })
		end
	end
	local tip = points[#points]
	tip.at, tip.bornAt, tip.strong = at, now, strong
end

local function alongX(at: Vector3, way: Vector3): CFrame
	local up = if math.abs(way.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	local z = way:Cross(up).Unit
	return CFrame.fromMatrix(at, way, z:Cross(way), z)
end

local function drawRibbon(r: Ribbon, now: number)
	local points = r.points
	local count = #points
	local tip = points[count]
	local widths: { number } = {}
	local alphas: { number } = {}
	for n, point in ipairs(points) do
		local left = math.clamp(1 - (now - point.bornAt) / r.lasts, 0, 1)
		-- thin at the tail, and narrower again where it meets the limb
		widths[n] = r.width * math.sqrt(left) * (0.45 + 0.55 * math.min(1, (tip.at - point.at).Magnitude / 1.4))
		alphas[n] = if n == 1 then 0 else point.strong * left ^ 1.3
		local a, b = points[math.max(1, n - 1)], points[math.min(count, n + 1)]
		local way = b.at - a.at
		r.atts[n].CFrame = alongX(point.at, if way.Magnitude > 1e-3 then way.Unit else Vector3.xAxis)
	end
	for n = 1, RIBBON_POINTS - 1 do
		local inner, outer = r.inner[n], r.outer[n]
		local on = n < count and math.max(alphas[n], alphas[n + 1]) > 0.01
		if on then
			local curve = (points[n + 1].at - points[n].at).Magnitude / 3
			on = curve > 0.01
			inner.CurveSize0, inner.CurveSize1 = curve, curve
			inner.Width0, inner.Width1 = widths[n] * 0.5, widths[n + 1] * 0.5
			inner.Transparency = NumberSequence.new(1 - 0.6 * alphas[n], 1 - 0.6 * alphas[n + 1])
			if r.soft then
				outer.CurveSize0, outer.CurveSize1 = curve, curve
				outer.Width0, outer.Width1 = widths[n], widths[n + 1]
				outer.Transparency = NumberSequence.new(1 - 0.35 * alphas[n], 1 - 0.35 * alphas[n + 1])
			end
		end
		inner.Enabled = on
		outer.Enabled = on and r.soft
	end
end

local wakeRibbons = World.Register(function(_dt: number, now: number): boolean
	local busy = false
	for _, r in ipairs(ribbons) do
		if r.active then
			local part = r.part
			local points = r.points
			local following = part ~= nil and part.Parent ~= nil and now < r.untilTime
			if following and part then
				followLimb(r, part, now)
			end
			while #points > RIBBON_POINTS or (#points > 2 and now - points[2].bornAt > r.lasts) do
				table.remove(points, 1)
			end
			if following or (#points >= 2 and now - points[#points].bornAt < r.lasts) then
				drawRibbon(r, now)
				busy = true
			else
				hideRibbon(r)
			end
		end
	end
	return busy
end) :: () -> ()

-- The path of the hand or foot, drawn for `seconds`; each bit of it fades over `lasts`.
function FxBody.LimbTrail(model: Model, key: string, color: Color3, seconds: number, width: number, lasts: number)
	local part = World.LimbOf(model, key)
	if not part then
		return
	end
	ensure()
	local now = os.clock()
	for _, r in ipairs(ribbons) do
		if r.active and r.part == part then
			r.part = nil -- the swing before: only fades now
		end
	end
	local r = ribbons[ribbonIndex]
	ribbonIndex = ribbonIndex % #ribbons + 1
	hideRibbon(r)
	local head = model:FindFirstChild("Head")
	r.part = part
	r.face = if head and head:IsA("BasePart") then head else nil
	r.width = width
	r.lasts = math.max(lasts, 0.05)
	r.startedAt = now
	r.untilTime = now + seconds
	r.lastAt, r.lastTime, r.speed = tipOf(part), now, 0
	r.soft = Assets.Count(2) > 1 -- phones draw the core only
	local core, wide = ColorSequence.new(color:Lerp(WHITE, 0.55)), ColorSequence.new(color:Lerp(WHITE, 0.15))
	for n = 1, RIBBON_POINTS - 1 do
		r.inner[n].Color = core
		r.outer[n].Color = wide
	end
	r.active = true
	wakeRibbons()
end

-- Sparks and a light on the limb for the length of a wind-up.
function FxBody.Glow(model: Model, key: string, color: Color3, seconds: number, strength: number)
	local part = World.LimbOf(model, key) or World.RootOf(model)
	if not part then
		return
	end
	local att = part:FindFirstChild("CombatGlow") :: Attachment?
	if not att then
		local made = Instance.new("Attachment")
		made.Name = "CombatGlow"
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "Sparks"
		emitter.Texture = Assets.Texture("glow")
		emitter.Rate = 0
		emitter.Lifetime = NumberRange.new(0.12, 0.25)
		emitter.Speed = NumberRange.new(1, 4)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Transparency = NumberSequence.new(0.1, 1)
		emitter.LightEmission = 1
		emitter.LockedToPart = true
		emitter.Parent = made
		local light = Instance.new("PointLight")
		light.Name = "Light"
		light.Range = 9
		light.Enabled = false
		light.Parent = made
		made.Parent = part
		att = made
	end
	local a = att :: Attachment
	local emitter = a:FindFirstChild("Sparks")
	local light = a:FindFirstChild("Light")
	if emitter and emitter:IsA("ParticleEmitter") then
		emitter.Color = ColorSequence.new(color)
		emitter.Size = NumberSequence.new(0.6 + 0.35 * strength, 0)
		emitter:Emit(Assets.Count(5 + 4 * strength))
	end
	if light and light:IsA("PointLight") then
		light.Color = color
		if not light.Enabled then
			light.Brightness = 0
			light.Enabled = true
		end
		TweenService:Create(light, TweenInfo.new(0.06), { Brightness = 0.4 + 0.35 * strength }):Play()
		local stamp = os.clock()
		a:SetAttribute("Stamp", stamp)
		task.delay(seconds + 0.02, function()
			if a.Parent and a:GetAttribute("Stamp") == stamp then
				TweenService:Create(light, TweenInfo.new(0.16), { Brightness = 0 }):Play()
				task.wait(0.18)
				if a.Parent and a:GetAttribute("Stamp") == stamp then
					light.Enabled = false
				end
			end
		end)
	end
end

-- The Moonbond spirit glow around a fighter. seconds = 0 ends it.
function FxBody.Aura(model: Model, color: Color3, seconds: number)
	local root = World.RootOf(model)
	if not root then
		return
	end
	local att = root:FindFirstChild("MoonAura") :: Attachment?
	if not att then
		if seconds <= 0 then
			return
		end
		local made = Instance.new("Attachment")
		made.Name = "MoonAura"
		local newEmitter = Instance.new("ParticleEmitter")
		newEmitter.Name = "Sparks"
		newEmitter.Texture = Assets.Texture("glow")
		newEmitter.Rate = Assets.Count(18)
		newEmitter.Lifetime = NumberRange.new(0.8, 1.2)
		newEmitter.Speed = NumberRange.new(2, 4)
		newEmitter.SpreadAngle = Vector2.new(180, 180)
		newEmitter.Acceleration = Vector3.new(0, 4, 0)
		newEmitter.Size = NumberSequence.new(1.3, 0)
		newEmitter.Transparency = NumberSequence.new(0.2, 1)
		newEmitter.LightEmission = 1
		newEmitter.Enabled = false
		newEmitter.Parent = made
		local newLight = Instance.new("PointLight")
		newLight.Name = "Light"
		newLight.Range = 16
		newLight.Brightness = 2
		newLight.Enabled = false
		newLight.Parent = made
		made.Parent = root
		att = made
	end
	local a = att :: Attachment
	local emitter: any = a:FindFirstChild("Sparks")
	local light: any = a:FindFirstChild("Light")
	local function set(on: boolean)
		if emitter then
			emitter.Enabled = on
		end
		if light then
			light.Enabled = on
		end
	end
	if emitter then
		emitter.Color = ColorSequence.new(color)
	end
	if light then
		light.Color = color
	end
	set(seconds > 0)
	local stamp = os.clock()
	a:SetAttribute("Stamp", stamp)
	if seconds > 0 then
		task.delay(seconds, function()
			if a.Parent and a:GetAttribute("Stamp") == stamp then
				set(false)
			end
		end)
	end
end

----------------------------------------------------------------------------------------------
-- Full Bloom: a ring of light closes on the fist; when it is closed, hit
----------------------------------------------------------------------------------------------
function FxBody.CloseRing(model: Model, color: Color3, seconds: number)
	local part = World.LimbOf(model, "rightHand") or World.RootOf(model)
	if not part then
		return
	end
	ensure()
	local slot = closing
	if not slot then
		return
	end
	slot.stamp += 1
	local stamp = slot.stamp
	slot.gui.Adornee = part
	slot.stroke.Color = color:Lerp(WHITE, 0.4)
	slot.stroke.Transparency = 0.7
	slot.scale.Scale = 1
	slot.gui.Enabled = true
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Linear)
	TweenService:Create(slot.scale, info, { Scale = 0.14 }):Play()
	TweenService:Create(slot.stroke, info, { Transparency = 0 }):Play()
	task.delay(seconds, function()
		if slot.stamp == stamp then
			slot.gui.Enabled = false
			slot.gui.Adornee = nil
		end
	end)
end

function FxBody.StopRing()
	local slot = closing
	if slot then
		slot.stamp += 1
		slot.gui.Enabled = false
		slot.gui.Adornee = nil
	end
end

----------------------------------------------------------------------------------------------
-- Flying bodies
----------------------------------------------------------------------------------------------
local function dropGhost(flight: Flight, now: number)
	local ghost = ghosts[ghostIndex]
	ghostIndex = ghostIndex % #ghosts + 1
	ghost.active = true
	ghost.bornAt = now
	local n = 0
	for _, name in ipairs(GHOST_PARTS) do
		local source = flight.model:FindFirstChild(name)
		if source and source:IsA("BasePart") and n < #ghost.parts then
			n += 1
			local part = ghost.parts[n]
			part.Size = source.Size * 0.9
			part.CFrame = source.CFrame
			part.Color = flight.color
			part.Transparency = 0.6
		end
	end
	if n == 0 then -- not a person: one shape in the size of the body
		n = 1
		local part = ghost.parts[1]
		part.Size = flight.root.Size * 0.9
		part.CFrame = flight.root.CFrame
		part.Color = flight.color
		part.Transparency = 0.6
	end
	for i = n + 1, #ghost.parts do
		ghost.parts[i].Transparency = 1
	end
end

local function stepFlight(flight: Flight, now: number): boolean
	local age = now - flight.startedAt
	local root = flight.root
	if age > flight.limit or not root.Parent then
		return false
	end
	-- dummies are moved by tweens and have no velocity: measure the way instead
	local at = root.Position
	local passed = now - flight.lastTime
	if passed < GHOST_GAP then
		return true
	end
	local velocity = (at - flight.lastAt) / passed
	flight.lastAt, flight.lastTime = at, now
	local speed = velocity.Magnitude
	if speed < 5 then
		return age < 0.35 -- has not started yet, or lies still
	end
	if speed > 14 then
		dropGhost(flight, now)
	end
	local across = World.Flat(velocity)
	if age > 0.12 and across.Magnitude > 8 and now - flight.skidAt >= SKID_GAP then
		flight.skidAt = now
		local ground = World.GroundUnder(flight.model, at)
		if ground.found and at.Y - ground.position.Y < 2.6 then
			Shapes.Dust(ground.position + Vector3.new(0, 0.3, 0), (across.Unit * -1 + Vector3.yAxis), ground.color, 3, 10, 2.4, 25)
			if not flight.skidded then
				flight.skidded = true
				Assets.Sound("skid", at)
			end
		end
	end
	return true
end

local wake = World.Register(function(_dt: number, now: number): boolean
	local busy = false
	for i = #flights, 1, -1 do
		local flight = flights[i]
		if stepFlight(flight, now) then
			busy = true
		else
			table.remove(flights, i)
		end
	end
	for _, ghost in ipairs(ghosts) do
		if ghost.active then
			local t = (now - ghost.bornAt) / GHOST_SECONDS
			if t >= 1 then
				ghost.active = false
			else
				busy = true
			end
			for _, part in ipairs(ghost.parts) do
				if part.Transparency < 1 then
					part.Transparency = if t >= 1 then 1 else 0.6 + 0.4 * t
				end
			end
		end
	end
	return busy
end) :: () -> ()

-- Somebody was launched: afterimages while fast, dust while sliding. Ends by itself.
function FxBody.Fly(model: Model, color: Color3, seconds: number?)
	local root = World.RootOf(model)
	if not root then
		return
	end
	ensure()
	for i = #flights, 1, -1 do
		if flights[i].model == model then
			table.remove(flights, i)
		end
	end
	if #flights >= MAX_FLIGHTS then
		table.remove(flights, 1)
	end
	local now = os.clock()
	table.insert(flights, {
		model = model,
		root = root,
		color = color,
		startedAt = now,
		lastAt = root.Position,
		lastTime = now,
		skidAt = 0,
		skidded = false,
		limit = math.min((seconds or 1) + 0.5, FLIGHT_SECONDS),
	})
	wake()
end

return FxBody
