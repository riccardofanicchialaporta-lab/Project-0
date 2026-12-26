--!nonstrict
-- The drawn effects of pet attacks and ultimates (user, 2026-12-25): our own cartoon pictures (tools/art,
-- fire, smoke, lightning, cracks, ...) as particles, marks on the ground, pillars of light, one flash of
-- light and colour. The blocks of FxStage show WHERE it hits; this shows how hard.
-- The rarer the pet, the more happens (tier 1 Common to 6 Mythic); tier 1 is already a proper hit.
--   Vfx.Impact(look, at, radius)     something lands          Vfx.Charge(look, root, seconds)   power gathers
--   Vfx.Travel(look, cf, distance, speed, wait, half)         something runs along the ground
--   Vfx.Slash(look, cf, size)        one cut                  Vfx.Cone(look, cf, range, half)   a roar
--   look = Vfx.Look(element, colours, tier, power?)           colours { m, l, d, g }
-- Only pictures: nothing here decides anything. "Low effects", phones and "Fewer flashes" are respected.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Combat = script.Parent
local World = require(Combat:WaitForChild("FxWorld"))
local Stage = require(Combat:WaitForChild("FxStage"))
local Cam = require(Combat:WaitForChild("CombatCamera"))
local Settings = require(Combat.Parent:WaitForChild("ClientSettings"))

local M = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local UP, WHITE = Vector3.yAxis, Color3.new(1, 1, 1)
local pi, sin, cos, sqrt, max, min, clamp = math.pi, math.sin, math.cos, math.sqrt, math.max, math.min, math.clamp
local rgb = Color3.fromRGB
local few = Stage.Few
local rng = Random.new()
local function between(a: number, b: number): number
	return a + (b - a) * rng:NextNumber()
end

-- id, frames in a row, how it plays: "once" over its life, "still" one picture by chance, "flick" quickly round
M.Sheets = {
	fire = { "76229746204331", 4, "once" }, smoke = { "137125507911233", 4, "once" }, burst = { "80510809810367", 4, "once" },
	bolt = { "125948032100073", 4, "flick" }, slash = { "74142320966380", 4, "once" }, ring = { "121836075507471", 4, "once" },
	splash = { "93127742709545", 4, "once" }, rock = { "112721777777623", 2, "still" }, ice = { "77061335340100", 2, "still" },
	leaf = { "108321628866347", 2, "still" }, ember = { "109432628579333", 2, "still" }, glint = { "73601072281470", 1, "still" },
	streak = { "102524324738178", 1, "still" }, swirl = { "71837727794609", 1, "still" },
}
local CRACK, CIRCLES, BEAM = "rbxassetid://106481505427053", "rbxassetid://121798544414887", "rbxassetid://105784209080313"
M.SWIRL = "rbxassetid://71837727794609"
M.LINES = "rbxassetid://102223132036564" -- speed lines for a screen, 2 x 2
M.CIRCLES = CIRCLES
local EMBLEM = { paw = Vector2.new(0, 0), moon = Vector2.new(0.5, 0), flower = Vector2.new(0, 0.5), bolt = Vector2.new(0.5, 0.5) }

M.EMBLEM = EMBLEM

----------------------------------------------------------------------------------------------
-- Particles from a pool: a part with one emitter, rented for as long as its particles live
----------------------------------------------------------------------------------------------
local pools: { [string]: { any } } = {}
local rented: { any } = {}
local generation = 0
local made = 0
local MOST = 150
local LAYOUT = { [1] = Enum.ParticleFlipbookLayout.None, [2] = Enum.ParticleFlipbookLayout.Grid2x2, [4] = Enum.ParticleFlipbookLayout.Grid4x4 }

local function fresh(): Folder
	local folder, _, now = World.Get()
	if now ~= generation then
		generation, made = now, 0
		table.clear(pools)
		table.clear(rented)
	end
	return folder
end
local function carrier(kind: string, make: (Part) -> any): any
	local folder = fresh()
	local pool = pools[kind]
	if not pool then
		pool = {}
		pools[kind] = pool
	end
	local c = table.remove(pool)
	if c then
		return c
	end
	if made >= MOST then
		return nil
	end
	made += 1
	local p = World.Part("Vfx_" .. kind, folder)
	c = { kind = kind, part = p }
	c.it = make(p)
	return c
end
local function emitterOf(sheet: string)
	return function(p: Part)
		local s = M.Sheets[sheet]
		local e = Instance.new("ParticleEmitter")
		e.Enabled = false
		e.Texture = "rbxassetid://" .. s[1]
		e.FlipbookLayout = LAYOUT[s[2]]
		if s[3] == "once" then
			e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		elseif s[3] == "flick" then
			e.FlipbookMode = Enum.ParticleFlipbookMode.Random
			e.FlipbookFramerate = NumberRange.new(18)
			e.FlipbookStartRandom = true
			e.FlipbookBlendFrames = false
		elseif s[2] > 1 then
			e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
			e.FlipbookFramerate = NumberRange.new(0)
			e.FlipbookStartRandom = true
			e.FlipbookBlendFrames = false
		end
		e.LightInfluence = 0
		e.Parent = p
		return e
	end
end
local function range(v: any, spread: number?): NumberRange
	if type(v) == "table" then
		return NumberRange.new(v[1], v[2])
	end
	local s = spread or 0
	return NumberRange.new(v * (1 - s), v * (1 + s))
end
local function sizes(v: any): NumberSequence
	if type(v) == "number" then
		return NumberSequence.new(v)
	end
	local keys = {}
	for i, k in v do
		keys[i] = NumberSequenceKeypoint.new((i - 1) / (#v - 1), k, 0)
	end
	return NumberSequence.new(keys)
end
local FADE = { -- how it goes away
	late = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1) }),
	soft = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.4, 0.35), NumberSequenceKeypoint.new(1, 1) }),
	come = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) }),
	none = NumberSequence.new(0),
}
local STRAIGHT, FACE = Enum.ParticleOrientation.FacingCameraWorldUp, Enum.ParticleOrientation.FacingCamera
local FLAT, ALONG = Enum.ParticleOrientation.VelocityPerpendicular, Enum.ParticleOrientation.VelocityParallel

-- cf: the particles fly along its up side. o: n, color, to, size, life, speed, spread, pull (gravity), drag, turn,
-- spin, flat / along / up, light, fade, box (size of the place), ball + inward, rate + seconds (goes on), high
function M.Emit(sheet: string, cf: CFrame, o: any): any
	local c = carrier(sheet, emitterOf(sheet))
	if not c then
		return nil
	end
	local e = c.it
	local life = o.life or 0.5
	local longest = if type(life) == "table" then life[2] else life
	c.part.Size = o.box or V(0.2, 0.2, 0.2)
	c.part.CFrame = cf
	e.Color = if o.to then ColorSequence.new(o.color, o.to) else ColorSequence.new(o.color or WHITE)
	e.Size = sizes(o.size or 3)
	e.Transparency = FADE[o.fade or "late"]
	e.Lifetime = range(life)
	e.Speed = range(o.speed or 0.01, if o.speed and type(o.speed) == "number" then 0.35 else 0)
	e.SpreadAngle = Vector2.new(o.spread or 0, o.spread or 0)
	e.Acceleration = V(0, o.pull or 0, 0)
	e.Drag = o.drag or 0
	e.Rotation = if o.turn then NumberRange.new(o.turn) else NumberRange.new(0, if o.up or o.along then 0 else 360)
	e.RotSpeed = if o.spin then NumberRange.new(-o.spin, o.spin) else NumberRange.new(0)
	e.Orientation = if o.flat then FLAT elseif o.along then ALONG elseif o.up then STRAIGHT else FACE
	e.LightEmission = (o.light or 0) * 0.22 -- solid colours: our grounds are pale, light on light is only white
	e.Brightness = o.bright or 1
	e.ZOffset = o.near or 0
	e.Squash = NumberSequence.new(o.squash or 0)
	e.Shape = if o.ball then Enum.ParticleEmitterShape.Sphere elseif o.disc then Enum.ParticleEmitterShape.Cylinder else Enum.ParticleEmitterShape.Box
	e.ShapeStyle = if o.ball and o.inward then Enum.ParticleEmitterShapeStyle.Surface else Enum.ParticleEmitterShapeStyle.Volume
	e.ShapeInOut = if o.inward then Enum.ParticleEmitterShapeInOut.Inward else Enum.ParticleEmitterShapeInOut.Outward
	local n = o.n or 1
	if n > 2 then
		n = few(n)
	end
	c.untilT = os.clock() + (o.seconds or 0) + longest + 0.1
	c.stopAt = nil
	if o.rate then
		e.Rate = max(4, o.rate * few(10) / 10)
		e.Enabled = true
		c.stopAt = os.clock() + o.seconds
	else
		e:Emit(n)
	end
	table.insert(rented, c)
	M.Wake()
	return c
end

----------------------------------------------------------------------------------------------
-- Marks on the ground, pillars, light
----------------------------------------------------------------------------------------------
local tweens: { any } = {} -- { from, seconds, step(k), done }
local function run(seconds: number, step: (number) -> (), done: (() -> ())?)
	table.insert(tweens, { from = os.clock(), seconds = seconds, step = step, done = done })
	M.Wake()
end
local delayed: { any } = {}
function M.After(seconds: number, fn: () -> ())
	if seconds <= 0 then
		fn()
	else
		table.insert(delayed, { at = os.clock() + seconds, fn = fn })
		M.Wake()
	end
end
local function give(c: any)
	c.part.CFrame = CF(0, 5000, 0)
	if c.part.Parent then
		table.insert(pools[c.kind], c)
	end
end

local lift = 0
-- a picture that lies on the ground. o: color, seconds, grow (from what part of its size), spin (turns a second), cell, fade
function M.Mark(picture: string, at: Vector3, radius: number, o: any)
	local c = carrier("mark", function(p)
		local d = Instance.new("Decal")
		d.Face = Enum.NormalId.Top
		d.Parent = p
		return d
	end)
	if not c then
		return
	end
	local ground = World.GroundUnder(nil, at + V(0, 2.5, 0))
	lift = (lift + 1) % 8
	local y = (if ground.found and math.abs(ground.position.Y - at.Y) < 5 then ground.position.Y else at.Y) + 0.1 + lift * 0.012
	local d = c.it
	d.Texture = picture
	d.UVScale = if o.cell then Vector2.new(0.5, 0.5) else Vector2.one
	d.UVOffset = o.cell or Vector2.zero
	local k = o.bright or 1
	d.Color3 = Color3.new(o.color.R * k, o.color.G * k, o.color.B * k)
	local turn, from = rng:NextNumber() * 2 * pi, o.grow or 0.5
	run(o.seconds, function(t)
		local s = from + (1 - from) * Stage.Out(min(1, t * o.seconds / (o.rise or 0.14)))
		c.part.Size = V(radius * 2 * s, 0.05, radius * 2 * s)
		c.part.CFrame = CF(at.X, y, at.Z) * A(0, turn + (o.spin or 0) * t * o.seconds * 2 * pi, 0)
		d.Transparency = clamp((t - 0.55) / 0.45, 0, 1) ^ 1.3 * (1 - (o.alpha or 0)) + (o.alpha or 0)
	end, function()
		give(c)
	end)
end

-- a pillar (or any line) of light between two points
function M.Pillar(from: Vector3, to: Vector3, width: number, color: Color3, seconds: number, core: Color3?)
	local c = carrier("pillar", function(p)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = p, p
		local list = {}
		for i = 1, 2 do
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = a0, a1
			b.Texture, b.TextureMode = BEAM, Enum.TextureMode.Static
			b.FaceCamera, b.LightInfluence, b.LightEmission = true, 0, 0.25
			b.Segments = 2
			b.ZOffset = i - 1
			b.Parent = p
			list[i] = b
		end
		return { a0 = a0, a1 = a1, list = list }
	end)
	if not c then
		return
	end
	c.part.CFrame = CFrame.identity
	c.it.a0.Position, c.it.a1.Position = from, to
	for i, b in c.it.list do
		b.Color = ColorSequence.new(if i == 1 then color else core or color:Lerp(WHITE, 0.7))
		b.TextureLength = max(8, width * 2)
		b.TextureSpeed = 5
	end
	run(seconds, function(t)
		local w = width * (if t < 0.15 then t / 0.15 else 1 - Stage.In((t - 0.15) / 0.85)) * (1 + sin(t * 40) * 0.06)
		for i, b in c.it.list do
			b.Width0, b.Width1 = w * (if i == 1 then 1 else 0.5), w * (if i == 1 then 1 else 0.5)
			b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05 + 0.6 * t * t), NumberSequenceKeypoint.new(0.6, 0.15 + 0.6 * t * t), NumberSequenceKeypoint.new(1, 1) })
		end
	end, function()
		give(c)
	end)
end

function M.Light(at: Vector3, color: Color3, reach: number, seconds: number, strength: number?)
	local c = carrier("light", function(p)
		local l = Instance.new("PointLight")
		l.Shadows = false
		l.Parent = p
		return l
	end)
	if not c then
		return
	end
	c.part.CFrame = CF(at)
	c.it.Color, c.it.Range = color, min(60, reach)
	c.it.Enabled = true
	run(seconds, function(t)
		c.it.Brightness = (strength or 6) * (1 - t) ^ 2
	end, function()
		c.it.Enabled = false
		give(c)
	end)
end

-- The whole picture for a moment: colour and glow. Only when it is near.
local grade, bloom
local graded: any = nil
function M.Grade(at: Vector3, color: Color3, strength: number, seconds: number)
	local camera = workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - at).Magnitude > 75 then
		return
	end
	if not grade or not grade.Parent then
		grade = Instance.new("ColorCorrectionEffect")
		grade.Name = "VfxGrade"
		grade.Parent = Lighting
		bloom = Instance.new("BloomEffect")
		bloom.Name = "VfxBloom"
		bloom.Intensity, bloom.Size, bloom.Threshold = 0, 24, 1
		bloom.Parent = Lighting
	end
	local calm = Settings.Get("reduceFlashing") == true
	local s = strength * (if calm then 0.3 else 1)
	local me = {}
	graded = me
	grade.Enabled, bloom.Enabled = true, not calm
	run(seconds, function(t)
		if graded == me then
			local k = (1 - t) ^ 2 * s
			grade.TintColor = WHITE:Lerp(color, 0.3 * min(1, k)) -- the world gets darker, so the attack shines
			grade.Contrast, grade.Saturation, grade.Brightness = 0.12 * k, 0.3 * k, -0.13 * k
			bloom.Intensity = 0.25 * k
		end
	end, function()
		if graded == me then
			grade.Enabled, bloom.Enabled = false, false
		end
	end)
end

function M.Shake(at: Vector3, amount: number)
	local character = Players.LocalPlayer.Character
	local root = World.RootOf(character)
	if root then
		local far = (root.Position - at).Magnitude
		if far < 60 then
			Cam.Shake(amount * clamp(1.25 - far / 60, 0, 1))
		end
	end
end

----------------------------------------------------------------------------------------------
-- What each element is made of
----------------------------------------------------------------------------------------------
-- bit: what flies off. main: what stands up from the ground. haze: the colour of its smoke. mark: the emblem.
local ELEMENTS = {
	Fire = { bit = "ember", main = "fire", haze = rgb(74, 58, 70), mark = "flower", glow = true, float = true },
	Ice = { bit = "ice", main = "ice", haze = rgb(206, 238, 255), mark = "flower" },
	Water = { bit = "glint", main = "splash", haze = rgb(196, 236, 255), mark = "flower" },
	Thunder = { bit = "ember", main = "bolt", haze = rgb(120, 126, 170), mark = "bolt", glow = true },
	Stone = { bit = "rock", main = "rock", mark = "paw" }, -- (its smoke has the colour of the ground)
	Wind = { bit = "leaf", main = "swirl", haze = rgb(226, 238, 244), mark = "paw", spins = true },
	Leaf = { bit = "leaf", main = "leaf", mark = "paw" },
	Moon = { bit = "glint", main = "glint", haze = rgb(190, 198, 255), mark = "moon", glow = true, float = true },
	Dark = { bit = "ember", main = "smoke", haze = rgb(42, 28, 66), mark = "moon", glow = true, float = true },
}
local function vivid(c: Color3): Color3
	local h, s, v = c:ToHSV()
	if h > 0.115 and h < 0.19 then
		h = 0.1 + (h - 0.115) * 0.2 -- warm gold, never the yellow of a marker pen
	end
	return Color3.fromHSV(h, if s < 0.08 then s else clamp(s * 1.45 + 0.12, 0, 0.95), max(v, 0.88))
end
function M.Look(element: string?, c: any, tier: number, power: number?): any
	local e = ELEMENTS[element or "Stone"] or ELEMENTS.Stone
	local g = vivid(c.g)
	if e == ELEMENTS.Fire then -- fire is orange (or the pet's own blue or pink), never gold: its darker edge turns olive
		local h, s, v = g:ToHSV()
		if h > 0.05 and h < 0.2 then
			g = Color3.fromHSV(0.062, max(s, 0.85), 1)
			c = { m = c.m, l = rgb(255, 226, 120), d = c.d }
		end
	end
	return { e = e, name = element or "Stone", g = g, m = vivid(c.m), l = c.l:Lerp(WHITE, 0.35), d = c.d, tier = tier, power = power or 1 }
end
local function hazeOf(L: any, at: Vector3): Color3
	return L.e.haze or World.GroundUnder(nil, at + V(0, 2, 0)).color:Lerp(WHITE, 0.12)
end

-- Lightning from the sky to one place
local function strike(L, at: Vector3, tall: number)
	M.Emit("bolt", CF(at + V(0, tall / 2, 0)), { n = 1, size = tall, life = 0.24, up = true, color = L.g, light = 0.8, fade = "none", squash = 0.4, near = 1 })
	M.Emit("bolt", CF(at + V(0, tall / 2, 0)), { n = 1, size = tall, life = 0.2, up = true, color = WHITE, light = 1, fade = "none", near = 2 })
	M.Emit("burst", CF(at + V(0, 1, 0)), { n = 1, size = { 3, 9 }, life = 0.25, color = L.l, light = 1 })
end
M.Strike = strike

-- Is this place at my own feet? Then it stays low: I must see my own fighter.
function M.Mine(at: Vector3): boolean
	local root = World.RootOf(Players.LocalPlayer.Character)
	return root ~= nil and ((root.Position - at) * V(1, 0, 1)).Magnitude < 5
end

-- Things of the element stand up from the ground for a moment, spread over the circle
local function rise(L, at: Vector3, r: number, n: number, k: number)
	local name = L.e.main
	local box = V(r * 1.5, 0.2, r * 1.5)
	r = min(r, if M.Mine(at) then 7 else 11) -- the circle may be wide, but nothing hides the fight
	if name == "fire" then
		local tall = clamp(r * 0.85, 4, 14) * k
		M.Emit("fire", CF(at + V(0, tall * 0.42, 0)), { n = n, size = { tall * 0.7, tall }, life = { 0.45, 0.8 }, box = box, disc = true, up = true, color = L.g, light = 0.55, fade = "none", speed = 2 })
		M.Emit("fire", CF(at + V(0, tall * 0.3, 0)), { n = max(1, n // 2), size = { tall * 0.4, tall * 0.62 }, life = { 0.35, 0.6 }, box = box * 0.7, disc = true, up = true, color = L.l, light = 0.9, fade = "none", near = 1 })
	elseif name == "ice" then
		M.Emit("ice", CF(at + V(0, r * 0.2, 0)), { n = n, size = { r * 0.1, r * 0.72, r * 0.7, r * 0.5 }, life = { 0.45, 0.75 }, box = box, disc = true, up = true, color = L.g, light = 0.35 })
		M.Emit("ice", CF(at + V(0, r * 0.3, 0)), { n = max(1, n // 3), size = { r * 0.1, r * 1.05, r, r * 0.6 }, life = 0.7, box = box * 0.4, up = true, color = L.l, light = 0.35 })
	elseif name == "splash" then
		M.Emit("splash", CF(at + V(0, r * 0.62, 0)), { n = 1, size = r * 2.5, life = 0.62, up = true, color = L.g, light = 0.25, fade = "none" })
		M.Emit("splash", CF(at + V(0, r * 0.42, 0)), { n = max(1, n // 2), size = { r * 0.9, r * 1.2 }, life = { 0.4, 0.62 }, box = box, disc = true, up = true, color = L.l, light = 0.4, fade = "none", near = 1 })
	elseif name == "bolt" then
		for i = 1, max(1, n // 3) do
			local w, far = rng:NextNumber() * 2 * pi, if i == 1 then 0 else between(0.3, 0.9) * r
			M.After((i - 1) * 0.07, function()
				strike(L, at + V(cos(w) * far, 0, sin(w) * far), clamp(r * 2.6, 12, 34) * k)
			end)
		end
	elseif name == "swirl" then
		for i = 1, if L.tier >= 3 then 3 else 2 do
			M.Emit("swirl", CF(at + V(0, 0.4 + i * 1.1, 0)), { n = 1, size = { r * 0.8, r * (2.5 - i * 0.35) }, life = 0.45 + i * 0.08, flat = true, spin = 700, color = if i == 2 then L.l else L.g, light = 0.4, fade = "soft" })
		end
	elseif name == "smoke" then
		M.Emit("smoke", CF(at + V(0, r * 0.3, 0)), { n = n, size = { r * 0.5, r * 1.1 }, life = { 0.5, 0.9 }, box = box, disc = true, speed = 6, color = L.d:Lerp(L.g, 0.25), light = 0, fade = "late" })
		M.Emit("fire", CF(at + V(0, r * 0.35, 0)), { n = max(1, n // 2), size = { r * 0.5, r * 0.9 }, life = { 0.4, 0.7 }, box = box, disc = true, up = true, color = L.g, light = 0.7, fade = "none", near = 1 })
	else -- rock, leaf, glint: thrown straight up, and down again
		local star = name == "glint"
		M.Emit(name, CF(at + V(0, 0.6, 0)), { n = n, size = { r * 0.2, r * (if star then 0.5 else 0.34), r * 0.16 }, life = { 0.5, 0.85 }, box = box, disc = true, speed = { r * 1.8, r * 4 }, spread = 14, pull = if star then -10 else -r * 9, spin = 320, color = if star then L.l else L.m, light = if star then 0.9 else 0.05 })
	end
end

M.Rise = function(L: any, at: Vector3, r: number, n: number, k: number)
	if L.sig then
		M.Signs.Rise(L, at, r, n)
	else
		rise(L, at, r, n, k)
	end
end

----------------------------------------------------------------------------------------------
-- The big calls
----------------------------------------------------------------------------------------------
-- Something lands at `at` (on the ground) with this radius.
-- (A look with a signature is drawn by Signs: every pet its own way. The rest here: hatching and whatever has no pet.)
M.Signs = nil :: any
function M.Calm(): boolean
	return Settings.Get("reduceFlashing") == true
end
function M.Impact(L: any, at: Vector3, radius: number, o: any?)
	local camera = workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - at).Magnitude > 190 then
		return
	end
	o = o or {}
	if L.sig then
		M.Signs.Impact(L, at, radius, o)
		return
	end
	local tier, k = L.tier, L.power
	local r = clamp(radius, 2.5, 26) * (0.85 + 0.15 * k)
	local s = min(r, if M.Mine(at) then 5 else 13) * (0.8 + tier * 0.05) * k -- how big the flash is
	local middle = at + V(0, min(3, r * 0.35), 0)
	local calm = Settings.Get("reduceFlashing") == true
	-- 1. the flash
	if not calm then
		M.Emit("burst", CF(middle), { n = 1, size = { s * 1.2, s * 2.3 }, life = 0.36, color = L.g, light = 0.7, fade = "none", near = 1 })
	end
	M.Emit("burst", CF(middle), { n = 1, size = { s * 0.6, s * 1.25 }, life = 0.22, color = if calm then L.g else L.l, light = if calm then 0.2 else 1, fade = "none", near = 2 })
	-- 2. the wave along the ground
	M.Emit("ring", CF(at + V(0, 0.45, 0)), { n = 1, size = r * 2.7, life = 0.42, flat = true, color = L.g, light = 0.5, fade = "none" })
	if tier >= 2 then
		M.After(0.07, function()
			M.Emit("ring", CF(at + V(0, 0.6, 0)), { n = 1, size = r * 2, life = 0.36, flat = true, color = L.l, light = 0.8, fade = "none" })
		end)
	end
	-- 3. smoke, pieces, the element itself
	local haze = hazeOf(L, at)
	M.Emit("smoke", CF(at + V(0, 0.8, 0)), { n = 5 + tier * 2, size = { min(r, 9) * 0.28, min(r, 9) * 0.62 }, life = { 0.5, 0.95 }, box = V(r * 0.8, 0.3, r * 0.8), disc = true, speed = { r * 0.8, r * 2 }, spread = 80, drag = 4, pull = 5, spin = 60, color = haze })
	M.Emit(L.e.bit, CF(at + V(0, 1, 0)), { n = 7 + tier * 3, size = { 0.7 + r * 0.06, 0.9 + r * 0.07, 0.2 }, life = { 0.45, 0.95 }, speed = { 14 + r, 30 + r * 2.6 }, spread = 62, pull = if L.e.float then -34 else -90, spin = 420, color = if L.e.glow then L.g else L.m, light = if L.e.glow then 0.8 else 0.15 })
	rise(L, at, r * 0.95, 3 + tier, 1)
	-- 4. what stays on the ground
	if not o.clean then
		M.Mark(CRACK, at, r * 1.15, { color = if L.e.glow or tier >= 4 then L.g else L.d:Lerp(L.g, 0.35), seconds = 1.1 + tier * 0.22, grow = 0.35, alpha = 0.05 })
	end
	M.Light(middle + V(0, 2, 0), L.g, r * 3, 0.45 + tier * 0.05, 0.7 + tier * 0.15)
	M.Shake(at, (0.16 + tier * 0.07) * k * (if o.small then 0.5 else 1))
	if o.small then
		return
	end
	-- 5. the rarer, the more
	if tier >= 3 then
		M.Emit("streak", CF(at + V(0, 1, 0)), { n = 6 + tier * 2, size = { 5 + r * 0.3, 1 }, life = { 0.25, 0.5 }, along = true, turn = 90, speed = { 34, 60 + r * 2 }, spread = 58, drag = 3, color = L.l, light = 1, squash = 0.8 })
	end
	if tier >= 4 then
		M.Pillar(at, at + V(0, 26 + tier * 9, 0), if M.Mine(at) then 2.5 else min(r, 12) * (0.5 + tier * 0.07), L.g, 0.55 + tier * 0.05, L.l)
		M.Mark(CIRCLES, at, r * 1.3, { cell = EMBLEM[L.e.mark], color = L.l:Lerp(L.g, 0.4), seconds = 1.1 + tier * 0.15, grow = 0.2, spin = 0.25, bright = 1.6 })
		M.Grade(at, L.g, 0.4 + (tier - 4) * 0.25, 0.5 + tier * 0.05)
		M.After(0.16, function() -- the second blow
			M.Emit("ring", CF(at + V(0, 0.8, 0)), { n = 1, size = r * 3.9, life = 0.55, flat = true, color = L.g, light = 0.7, fade = "none" })
			rise(L, at, r * 1.15, 3 + tier, 1.2)
			M.Shake(at, 0.14 * tier * 0.5)
		end)
	end
	if tier >= 5 then
		M.After(0.3, function() -- a crown of it all around
			for i = 1, few(6) do
				local w = i / few(6) * 2 * pi
				local spot = at + V(cos(w) * r * 1.05, 0, sin(w) * r * 1.05)
				M.After(i * 0.03, function()
					M.Emit("burst", CF(spot + V(0, 1.6, 0)), { n = 1, size = { r * 0.4, r * 0.9 }, life = 0.3, color = L.l, light = 0.9, fade = "none" })
					rise(L, spot, r * 0.42, 3, 1.1)
				end)
			end
		end)
		M.Emit(if L.e.glow then "ember" else "glint", CF(at + V(0, 2, 0)), { rate = 26, seconds = 1, size = { 0.3, 1.1, 0.1 }, life = { 0.8, 1.5 }, box = V(r * 2, 2, r * 2), disc = true, speed = { 5, 13 }, spread = 12, spin = 200, color = L.g, light = 0.9 })
	end
	if tier >= 6 then
		M.After(0.42, function() -- and the last wave, right through the sky
			M.Emit("ring", CF(at + V(0, 13, 0)), { n = 1, size = r * 4.6, life = 0.7, flat = true, color = L.l, light = 0.9, fade = "none" })
			M.Emit("ring", CF(at + V(0, 1, 0)), { n = 1, size = r * 5.4, life = 0.75, flat = true, color = L.g, light = 0.7, fade = "none" })
			M.Pillar(at, at + V(0, 95, 0), r * 0.55, L.l, 0.6, WHITE)
			M.Shake(at, 0.4)
		end)
	end
end

-- Power gathers around a fighter until it goes off.
function M.Charge(L: any, root: BasePart?, position: Vector3, seconds: number)
	if L.sig then
		M.Signs.Charge(L, root, position, math.max(seconds, 0.2))
		return
	end
	local tier = L.tier
	local feet = position - V(0, 2.8, 0)
	local r = 4.5 + tier * 0.9
	M.Mark(CIRCLES, feet, r, { cell = EMBLEM[L.e.mark], color = L.g:Lerp(L.l, 0.35), seconds = seconds + 0.25, grow = 0.15, rise = 0.3, spin = 0.5, bright = 1.5 })
	M.Emit("glint", CF(position), { rate = 16 + tier * 7, seconds = max(0.1, seconds - 0.2), size = { 0.2, 1.5, 0.3 }, life = 0.34, box = V(1, 1, 1) * r * 1.9, ball = true, inward = true, speed = r * 2.6, spin = 260, color = L.l, light = 1, fade = "come" })
	M.Emit(L.e.bit, CF(feet), { rate = 9 + tier * 5, seconds = seconds, size = { 0.3, 1.1, 0.2 }, life = { 0.4, 0.75 }, box = V(r * 1.7, 0.3, r * 1.7), disc = true, speed = { 9, 20 }, spin = 240, color = if L.e.glow then L.g else L.m, light = if L.e.glow then 0.8 else 0.15 })
	if tier >= 3 then
		M.Emit("swirl", CF(feet + V(0, 0.6, 0)), { n = 2, size = { r * 1.7, r * 0.6 }, life = seconds, flat = true, spin = 620, color = L.g, light = 0.5, fade = "come" })
	end
	if tier >= 4 then
		M.Pillar(feet, feet + V(0, 30 + tier * 8, 0), if M.Mine(position) then 1.8 else 2.5 + tier * 0.7, L.g, seconds + 0.2, L.l)
		M.Mark(CRACK, feet, r * 0.9, { color = L.g, seconds = seconds + 0.8, grow = 0.1, rise = seconds })
	end
	M.Light(position + V(0, 3, 0), L.g, 18 + tier * 3, seconds + 0.3, 0.6 + tier * 0.1)
end

-- Something runs along the ground: it drags its element behind it and leaves marks.
local movers: { any } = {}
function M.Travel(L: any, cf: CFrame, distance: number, speed: number, wait: number, half: number, o: any?)
	o = o or {}
	if L.sig then
		M.Signs.Travel(L, cf, distance, speed, wait, half, o)
		return
	end
	local tier = L.tier
	local seconds = distance / max(speed, 1)
	M.After(wait, function()
		local wide = min(half, 8)
		local list = {}
		local e = L.e
		local size = clamp(wide * 1.1, 2.6, 8)
		local main = if e.main == "fire" or e.main == "splash" then e.main elseif e.main == "smoke" then "fire" else nil
		if main then
			table.insert(list, { y = size * 0.55, c = M.Emit(main, cf, { rate = 20 + tier * 4, seconds = seconds, size = { size * 0.8, size * 1.5 }, life = { 0.35, 0.55 }, box = V(wide * 1.5, 0.3, 1.5), up = true, color = L.g, light = 0.55, fade = "none" }) })
		end
		table.insert(list, { y = 1, c = M.Emit("smoke", cf, { rate = 16 + tier * 3, seconds = seconds, size = { size * 0.45, size * 1.05 }, life = { 0.4, 0.7 }, box = V(wide * 1.6, 0.5, 1), speed = 4, spread = 40, spin = 60, color = hazeOf(L, cf.Position) }) })
		table.insert(list, { y = 1, c = M.Emit(e.bit, cf, { rate = 22 + tier * 6, seconds = seconds, size = { 0.8, 1.3, 0.2 }, life = { 0.4, 0.8 }, box = V(wide * 1.6, 1, 1), speed = { 12, 28 }, spread = 50, pull = if e.float then -20 else -70, spin = 400, color = if e.glow then L.g else L.m, light = if e.glow then 0.8 else 0.15 }) })
		if tier >= 3 then
			table.insert(list, { y = 2.6, back = true, c = M.Emit("streak", cf, { rate = 24 + tier * 4, seconds = seconds, size = { 6, 1 }, life = 0.28, box = V(wide * 1.8, 4, 1), along = true, turn = 90, speed = 20, color = L.l, light = 1, squash = 0.9 }) })
		end
		table.insert(movers, { from = os.clock(), seconds = seconds, cf = cf, distance = distance, list = list, L = L, wide = wide, left = 0, quiet = o.quiet })
		M.Shake(cf.Position, 0.14 + tier * 0.03)
		M.Wake()
	end)
	if not o.quiet then
		M.After(wait + seconds, function()
			M.Impact(L, (cf * CF(0, 0, -distance)).Position, min(half * 1.25, 9), { small = tier < 4 })
		end)
	end
end

-- What a flying thing drags behind it: tail.Move(cframe) every frame, tail.Stop() at the end.
function M.Tail(L: any, at: Vector3, seconds: number, size: number): any
	local e = L.e
	local list = {}
	local main = if e.main == "fire" or e.main == "smoke" then "fire" else "smoke"
	local hot = main == "fire"
	table.insert(list, M.Emit(main, CF(at), { rate = 26, seconds = seconds, size = { size * 1.3, size * 0.4 }, life = { 0.18, 0.32 }, color = if hot then L.g else hazeOf(L, at), light = if hot then 0.6 else 0, up = hot, fade = "late", speed = 1 }))
	table.insert(list, M.Emit(e.bit, CF(at), { rate = 20 + L.tier * 5, seconds = seconds, size = { size * 0.45, 0.1 }, life = { 0.25, 0.45 }, speed = { 2, 8 }, spread = 180, spin = 300, color = L.g, light = 0.7 }))
	return {
		Move = function(cf: CFrame)
			for _, c in list do
				c.part.CFrame = cf
			end
		end,
		Stop = function()
			for _, c in list do
				c.stopAt = 0
			end
		end,
	}
end

-- One cut through the air: cf looks at it, `turn` leans it.
function M.Slash(L: any, cf: CFrame, size: number, turn: number?)
	if L.sig then
		M.Signs.Slash(L, cf, size, turn)
		return
	end
	local plane = cf * A(0, 0, turn or 0) * A(-pi / 2, 0, 0)
	M.Emit("slash", plane, { n = 1, size = size, life = 0.24, flat = true, turn = 0, color = L.g, light = 0.6, fade = "none" })
	M.Emit("slash", plane * CF(0, 0.15, 0), { n = 1, size = size * 0.78, life = 0.2, flat = true, turn = 0, color = L.l, light = 1, fade = "none" })
	if L.tier >= 3 then
		M.Emit("ember", cf, { n = 4 + L.tier, size = { 1, 0.1 }, life = { 0.2, 0.4 }, speed = { 14, 30 }, spread = 70, spin = 300, color = L.g, light = 0.9 })
	end
end
function M.Hit(L: any, at: Vector3, size: number) -- a small hit on a body
	if L.sig then
		M.Signs.Hit(L, at, size)
		return
	end
	M.Emit("burst", CF(at), { n = 1, size = { size * 0.6, size * 1.4 }, life = 0.28, color = L.g, light = 0.8, fade = "none", near = 2 })
	M.Emit("burst", CF(at), { n = 1, size = { size * 0.4, size * 0.85 }, life = 0.2, color = WHITE, light = 1, fade = "none", near = 3 })
	M.Emit(L.e.bit, CF(at), { n = 5 + L.tier, size = { 0.9, 0.2 }, life = { 0.3, 0.55 }, speed = { 14, 30 }, spread = 180, pull = -40, spin = 400, color = if L.e.glow then L.g else L.m, light = if L.e.glow then 0.8 else 0.15 })
end

-- A roar or a breath: everything flies forward. cf looks along it, half = half its width in radians.
function M.Cone(L: any, cf: CFrame, reach: number, half: number)
	if L.sig then
		M.Signs.Cone(L, cf, reach, half)
		return
	end
	local tier, deg = L.tier, math.deg(half)
	local out = cf * A(-pi / 2, 0, 0)
	for i = 1, 3 + tier // 2 do
		M.After((i - 1) * 0.06, function()
			local far = cf * CF(0, 0, -2 - i * reach / 8)
			M.Emit("ring", far * A(-pi / 2, 0, 0), { n = 1, size = 3 + reach * 0.9 * i / 5, life = 0.35, flat = true, speed = reach * 1.6, color = if i % 2 == 0 then L.l else L.g, light = 0.6, fade = "none" })
		end)
	end
	local main = if L.e.main == "fire" or L.e.main == "smoke" then "fire" elseif L.e.main == "splash" then "splash" else "smoke"
	M.Emit(main, out, { n = 12 + tier * 4, size = { 2, reach * 0.34 }, life = { 0.3, 0.55 }, speed = { reach * 0.9, reach * 2.1 }, spread = deg, up = main ~= "smoke", color = if main == "smoke" then hazeOf(L, cf.Position) else L.g, light = if main == "smoke" then 0 else 0.6, fade = "late" })
	M.Emit(L.e.bit, out, { n = 14 + tier * 4, size = { 0.6, 1.6, 0.3 }, life = { 0.3, 0.6 }, speed = { reach, reach * 2.4 }, spread = deg, spin = 400, color = if L.e.glow then L.g else L.l, light = 0.5 })
	M.Emit("streak", out, { n = 8 + tier * 2, size = { 8, 2 }, life = { 0.2, 0.35 }, along = true, turn = 90, speed = { reach * 2, reach * 3.2 }, spread = deg * 0.9, color = L.l, light = 1, squash = 0.9 })
	M.Shake(cf.Position, 0.2 + tier * 0.07)
	if tier >= 4 then
		M.Grade(cf.Position, L.g, 0.5 + (tier - 4) * 0.2, 0.6)
	end
end

----------------------------------------------------------------------------------------------
-- One step for everything that is running
----------------------------------------------------------------------------------------------
M.Wake = World.Register(function(_: number, now: number): boolean
	for i = #delayed, 1, -1 do
		local d = delayed[i]
		if now >= d.at then
			table.remove(delayed, i)
			local ok, err = pcall(d.fn)
			if not ok then
				warn("[Vfx] " .. tostring(err))
			end
		end
	end
	for i = #tweens, 1, -1 do
		local t = tweens[i]
		local k = (now - t.from) / t.seconds
		t.step(clamp(k, 0, 1))
		if k >= 1 then
			table.remove(tweens, i)
			if t.done then
				t.done()
			end
		end
	end
	for i = #movers, 1, -1 do
		local m = movers[i]
		local k = clamp((now - m.from) / m.seconds, 0, 1)
		for _, e in m.list do
			if e.c then
				e.c.part.CFrame = m.cf * CF(0, e.y, -k * m.distance) * (if e.back then A(pi / 2, 0, 0) else CF())
			end
		end
		local z = k * m.distance
		if z - m.left >= 7 then -- the ground breaks where it ran
			m.left = z
			M.Mark(CRACK, (m.cf * CF(rng:NextNumber(-0.3, 0.3) * m.wide, 0, -z)).Position, clamp(m.wide * 1.1, 2.5, 6), { color = if m.L.e.glow or m.L.tier >= 4 then m.L.g else m.L.d, seconds = 0.9 + m.L.tier * 0.15, grow = 0.4, alpha = 0.1 })
			if m.L.name == "Thunder" and not m.quiet then
				strike(m.L, (m.cf * CF(rng:NextNumber(-1, 1) * m.wide, 0, -z)).Position, 18)
			end
		end
		if k >= 1 then
			table.remove(movers, i)
		end
	end
	for i = #rented, 1, -1 do
		local c = rented[i]
		if c.stopAt and now >= c.stopAt then
			c.stopAt = nil
			c.it.Enabled = false
		end
		if now >= c.untilT then
			table.remove(rented, i)
			give(c)
		end
	end
	return #delayed + #tweens + #movers + #rented > 0
end)

-- Loads the pictures before the first fight.
function M.Preload()
	task.spawn(function()
		local list = {}
		for _, s in M.Sheets do
			table.insert(list, "rbxassetid://" .. s[1])
		end
		for _, id in { CRACK, CIRCLES, BEAM, M.LINES } do
			table.insert(list, id)
		end
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(list)
		end)
	end)
end
-- For tests: carriers made, and how much is running now.
function M.Count(): (number, number)
	return made, #delayed + #tweens + #movers + #rented
end

return M
