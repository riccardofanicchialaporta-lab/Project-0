--!nonstrict
-- The signature of every fighter (D-151): Vfx asks here how THIS pet charges, runs, cuts, roars and hits, so no two
-- of the 60 look alike. SignRows says who has what, SignShapes(2) draw the big figures, the small ones are here.
--   M.Dress(L, species, slot)   makes a Vfx look into this pet's own (slot 1-3 its attacks, 4 its ultimate)
--   M.Colors(species)           { m, l, d, g }
-- Vfx.Signs = this module: Vfx.Impact, Charge, Travel, Slash, Hit, Cone and Rise come here when a look has a row.
local Players = game:GetService("Players")
local Combat = script.Parent
local Stage = require(Combat:WaitForChild("FxStage"))
local World = require(Combat:WaitForChild("FxWorld"))
local Vfx = require(Combat:WaitForChild("Vfx"))
local Kit = require(Combat:WaitForChild("SignKit"))
local F = require(Combat:WaitForChild("SignShapes2"))
local ROWS = require(Combat:WaitForChild("SignRows"))

local M = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local N, S, MT = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal
local BALL, ROUND = Enum.PartType.Ball, Enum.PartType.Cylinder
local WHITE = Color3.new(1, 1, 1)
local pi, sin, cos, abs, max, min, floor = math.pi, math.sin, math.cos, math.abs, math.max, math.min, math.floor
local TAU = pi * 2
local K, Out, In, Back, Pop = Stage.K, Stage.Out, Stage.In, Stage.Back, Stage.Pop
local Many, Item, Around, Face, Seg, R, Few = Kit.Many, Kit.Item, Kit.Around, Kit.Face, Kit.Seg, Kit.R, Stage.Few
local HIP = V(0, 2.8, 0)

-- Light burns pale colours to plain white on our pale grounds: what glows must be a strong colour.
local function strong(c: Color3, least: number): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, max(s, least), v)
end
local colors = {}
for id, row in ROWS do
	local g, l = Color3.fromHex(row[4]), Color3.fromHex(row[2])
	g = strong(g, 0.55)
	local _, s = l:ToHSV()
	l = if s < 0.12 then l:Lerp(g, 0.32) else strong(l, 0.3)
	colors[id] = { m = Color3.fromHex(row[1]), l = l, d = Color3.fromHex(row[3]), g = g }
end
M.Rows = ROWS
function M.Colors(id: string?): any
	return colors[id]
end
function M.Dress(L: any, id: string, slot: number): any
	local row, c = ROWS[id], colors[id]
	if L and row then
		L.sig, L.C, L.slot = row, c, slot
		L.g, L.m, L.l, L.d = c.g, c.m, c.l, c.d
	end
	return L
end
local function bar(a, c, mat: any?, alpha: number?)
	return a:Box(V(1, 1, 1), c, mat or N, alpha)
end
local function rainbow(i: number, n: number): Color3
	return Color3.fromHSV((i - 1) / n * 0.86, 0.62, 1)
end

----------------------------------------------------------------------------------------------
-- The drawn layer behind a figure: one kind each, never all of them
----------------------------------------------------------------------------------------------
local AIR = {}
function AIR.fire(C, at, r)
	Vfx.Emit("fire", CF(at + V(0, r * 0.35, 0)), { n = 6, size = { r * 0.5, r * 0.85 }, life = { 0.4, 0.75 }, box = V(r * 1.7, 0.2, r * 1.7), disc = true, up = true, color = C.g, light = 0.5, fade = "none", speed = 2 })
end
function AIR.splash(C, at, r)
	Vfx.Emit("splash", CF(at + V(0, r * 0.5, 0)), { n = 1, size = r * 1.9, life = 0.6, up = true, color = C.m, light = 0.2, fade = "none" })
	Vfx.Emit("splash", CF(at + V(0, r * 0.3, 0)), { n = 3, size = { r * 0.5, r * 0.8 }, life = { 0.4, 0.6 }, box = V(r * 1.8, 0.2, r * 1.8), disc = true, up = true, color = C.l, light = 0.3, fade = "none", near = 1 })
end
function AIR.leaf(C, at, r)
	Vfx.Emit("leaf", CF(at + V(0, 1, 0)), { n = 16, size = { 0.9, 1.3, 0.5 }, life = { 0.7, 1.2 }, speed = { r, r * 2.6 }, spread = 70, pull = -r * 1.6, drag = 1.5, spin = 260, color = C.m, to = C.g })
end
function AIR.smoke(C, at, r)
	Vfx.Emit("smoke", CF(at + V(0, 1, 0)), { n = 9, size = { r * 0.25, r * 0.6 }, life = { 0.6, 1.1 }, box = V(r, 0.3, r), disc = true, speed = { r * 0.5, r * 1.4 }, spread = 80, drag = 3, pull = 4, spin = 50, color = C.d:Lerp(C.m, 0.5) })
end
function AIR.bolt(C, at, r)
	Vfx.Emit("bolt", CF(at + V(0, r * 0.4, 0)), { n = 5, size = { r * 0.5, r * 0.8 }, life = { 0.12, 0.3 }, box = V(r * 1.5, r * 0.6, r * 1.5), color = C.g, light = 0.9, fade = "none", near = 1 })
end
function AIR.ice(C, at, r)
	Vfx.Emit("glint", CF(at + V(0, 1, 0)), { n = 14, size = { 0.3, 1.2, 0.1 }, life = { 0.6, 1.2 }, box = V(r * 1.8, r, r * 1.8), speed = { 1, 6 }, spread = 180, spin = 200, color = C.l, light = 0.8, fade = "come" })
end

function AIR.dust(C, at, r)
	local ground = World.GroundUnder(nil, at + V(0, 2, 0))
	Vfx.Emit("smoke", CF(at + V(0, 0.8, 0)), { n = 8, size = { r * 0.22, r * 0.55 }, life = { 0.5, 1 }, box = V(r * 0.8, 0.3, r * 0.8), disc = true, speed = { r * 0.8, r * 2.2 }, spread = 80, drag = 4, pull = 4, spin = 60, color = ground.color:Lerp(WHITE, 0.12) })
	Vfx.Emit("rock", CF(at + V(0, 1, 0)), { n = 8, size = { r * 0.09, r * 0.13, 0.2 }, life = { 0.5, 0.9 }, speed = { r * 1.8, r * 4 }, spread = 55, pull = -r * 9, spin = 400, color = ground.color:Lerp(C.d, 0.4) })
end
function AIR.lines(C, at, r) -- thin fast lines outward: something hard has hit
	Vfx.Emit("streak", CF(at + V(0, r * 0.3, 0)), { n = 12, size = { r * 0.55, 0.6 }, life = { 0.18, 0.34 }, along = true, turn = 90, speed = { r * 4, r * 9 }, spread = 180, drag = 3, color = C.g, light = 0.9, squash = 0.9 })
end
function AIR.embers(C, at, r)
	Vfx.Emit("ember", CF(at + V(0, 1.5, 0)), { n = 18, size = { 0.5, 1.1, 0.1 }, life = { 0.6, 1.3 }, box = V(r * 1.4, 1, r * 1.4), disc = true, speed = { r * 0.6, r * 1.8 }, spread = 28, spin = 220, color = C.g, to = C.m, light = 0.9 })
end
function AIR.motes(C, at, r) -- light that hangs and winks
	Vfx.Emit("glint", CF(at + V(0, r * 0.6, 0)), { n = 12, size = { 0.2, r * 0.17, 0.1 }, life = { 0.4, 1.1 }, box = V(r * 1.9, r * 1.1, r * 1.9), speed = 1.5, spread = 180, spin = 160, color = C.g, light = 0.9, fade = "come", near = 1 })
end
function AIR.whirl(C, at, r)
	for i = 0, 2 do
		Vfx.Emit("swirl", CF(at + V(0, 0.5 + i * r * 0.4, 0)), { n = 1, size = { r * (0.8 + i * 0.4), r * (1.5 + i * 0.5) }, life = 0.8 + i * 0.1, flat = true, spin = 640, color = if i == 1 then C.l else C.m, light = 0.2, fade = "soft" })
	end
end
function AIR.suck(C, at, r)
	Vfx.Emit("streak", CF(at + V(0, r * 0.42, 0)), { rate = 50, seconds = 0.5, size = { 0.4, r * 0.3, 0.3 }, life = 0.28, box = V(1, 1, 1) * r * 2.2, ball = true, inward = true, along = true, turn = 90, speed = r * 3.6, color = C.g, light = 0.7, squash = 0.8 })
end
function AIR.wave(C, at, r)
	Vfx.Emit("ring", CF(at + V(0, 0.4, 0)), { n = 1, size = r * 2.6, life = 0.45, flat = true, color = C.g, light = 0.5, fade = "none" })
end
function AIR.pieces(C, at, r)
	Vfx.Emit("ice", CF(at + V(0, 1.5, 0)), { n = 12, size = { r * 0.09, r * 0.15, 0.1 }, life = { 0.45, 0.9 }, speed = { r * 2, r * 4 }, spread = 70, pull = -r * 7, spin = 400, color = C.m, light = 0.3 })
end
-- what is drawn with which figure, so that a crater smokes and a crown glitters
local WITH: { [string]: { string } } = {
	petals = { "leaf" }, forest = { "leaf" }, spiral = { "whirl" }, spikes = { "dust" }, fence = { "dust" }, totem = { "dust" }, tiles = { "dust" }, drop = { "dust", "lines" }, stamp = { "dust", "wave" }, crater = { "dust", "lines" },
	jaws = { "lines" }, tusks = { "lines", "dust" }, horns = { "lines" }, pincers = { "lines" }, sting = { "lines", "dust" }, urchin = { "lines" }, volley = { "lines" }, saw = { "embers" }, blades = { "whirl" }, rips = { "lines" },
	tornado = { "whirl", "dust" }, dunes = { "dust" }, avalanche = { "dust" }, comet = { "lines", "dust", "wave" }, ringwall = { "splash" }, beachball = { "splash" }, ripples = { "motes" }, bubbles = { "motes" },
	tree = { "bolt" }, tesla = { "bolt", "embers" }, strikes = { "bolt" }, cloud = { "smoke" }, puffs = { "smoke" }, hole = { "suck" }, eyes = { "smoke" }, splat = { "wave" }, lava = { "fire", "embers" }, brand = { "fire", "embers" },
	fireworks = { "embers" }, flares = { "embers", "fire" }, rays = { "embers" }, crown = { "motes" }, sunrise = { "motes" }, shafts = { "motes" }, eclipse = { "embers" }, stars = { "motes" }, phases = { "motes" }, prism = { "motes" }, dial = { "motes" },
	web = { "motes" }, threads = { "lines" }, shatter = { "pieces" }, cage = { "pieces" }, geode = { "pieces", "dust" }, globe = { "ice" }, snowflake = { "ice" }, curtain = { "ice" }, dome = { "wave" }, hive = { "wave" }, fan = { "wave" },
	arms = { "dust", "leaf" }, coil = { "whirl" }, chain = { "embers" }, ribbon = { "embers" }, tails = { "motes" }, wisps = { "motes" }, flock = { "leaf" }, prints = { "motes" }, spots = { "embers" }, lance = { "lines", "dust" }, fountain = { "motes" }, echo = { "lines" }, equalizer = { "motes" }, beats = { "dust" },
}

----------------------------------------------------------------------------------------------
-- How power gathers around a fighter
----------------------------------------------------------------------------------------------
local G = {}
local function live(root, position)
	return function(): Vector3 -- where its feet are now
		return (if root and root.Parent then root.Position else position) - HIP
	end
end
function G.float(C, feet, sec, r, o) -- pieces of the ground lift and hang trembling, then drop
	local n = Few(o.n or 8)
	local a = Stage.Act(sec + 0.2)
	local list = Many(a, C, n, o.item)
	a.step = function(t)
		local at, k = feet(), Out(K(t, 0, sec * 0.8))
		for i, th in list do
			th:Set(Around(at, i / n * TAU + R(i) * 0.5, r * (0.75 + 0.35 * R(i, 1)), 0.4 + k * (1.5 + 4 * R(i, 2)) * (1 - K(t, sec, 0.2)) + sin(t * 30 + i) * 0.08 * k) * A(t * (1 + R(i)), t, i), r * (0.1 + 0.09 * R(i, 3)) * min(1, t * 8))
		end
	end
end
function G.orbit(C, feet, sec, r, o) -- they race around the waist, closer and faster
	local n = Few(o.n or 7)
	local a = Stage.Act(sec + 0.1)
	local list = Many(a, C, n, o.item)
	a.step = function(t)
		local at, k = feet(), K(t, 0, sec)
		for i, th in list do
			th:Set(Around(at, i / n * TAU + t * 4 + k * k * 10, r * (1.05 - 0.5 * k), 1.6 + sin(t * 6 + i * 2) * 1.1) * A(0, pi / 2, 0), r * 0.13 * (o.size or 1) * min(1, t * 8))
		end
	end
end
function G.inward(C, feet, sec, r, o) -- pulled in from far
	local n = Few(o.n or 16)
	local a = Stage.Act(sec + 0.05)
	local list = Many(a, C, n, o.item)
	a.step = function(t)
		local at = feet() + V(0, 2.6, 0)
		for i, th in list do
			local k = (t / sec * 1.6 + R(i)) % 1
			th:Set(CF(at) * A((R(i, 1) - 0.5) * 1.6, i * 2.4 + k * 2, 0) * CF(0, 0, -r * 1.9 * (1 - k * k)) * A(t * 6, 0, t * 4), r * 0.12 * sin(k * pi))
		end
	end
end
function G.bristle(C, feet, sec, r, o) -- spikes, roots or horns grow in a ring, one after the other
	local n = Few(o.n or 10)
	local a = Stage.Act(sec + 0.25)
	local list = Many(a, C, n, o.item)
	a.step = function(t)
		local at = feet()
		for i, th in list do
			local k = Back(K(t, i / n * sec * 0.75, 0.14))
			th:Set(Around(at, i / n * TAU, r * 0.95) * A(-0.5, 0, sin(t * 40 + i) * 0.04), if k <= 0 then 0 else r * 0.15 * k * (1 - K(t, sec, 0.25)))
		end
	end
end
function G.halo(C, feet, sec, r, o) -- a crown of them turns over the head
	local n = o.n or 6
	local a = Stage.Act(sec + 0.2)
	local list = Many(a, C, n, o.item)
	a.step = function(t)
		local at = feet()
		local k = Back(K(t, 0, 0.25))
		for i, th in list do
			th:Set(Around(at, i / n * TAU + t * 3.5, 2.6 + sin(t * 5) * 0.3, 7.4 - 1.2 * K(t, sec * 0.7, sec * 0.3)) * A(0, 0, 0), max(0.02, 0.8 * (o.size or 1) * k * (1 - K(t, sec, 0.2))))
		end
	end
end
function G.column(C, feet, sec, r) -- rings run up the body, faster and faster
	local a = Stage.Act(sec + 0.1)
	local rings = {}
	for q = 1, 3 do
		rings[q] = {}
		for i = 1, 8 do
			rings[q][i] = a:Box(V(2.1, 0.3, 0.3), if q == 2 then C.l else C.g, N)
		end
	end
	a.step = function(t)
		local at = feet()
		for q, ring in rings do
			local k = ((t / sec) ^ 1.6 * 4 + q / 3) % 1
			for i, th in ring do
				th:Set(Around(at, i / 8 * TAU + k * 2, 2.9 - k * 1.1, 0.3 + k * 7), 1 - k * 0.45)
				th:Show(sin(k * pi) * min(1, t * 8))
			end
		end
	end
end
function G.sparks(C, feet, sec, r) -- small lightning jumps around the body
	local a = Stage.Act(sec + 0.05)
	local list = {}
	for i = 1, 15 do
		list[i] = bar(a, if i % 3 == 0 then C.l else C.g)
	end
	a.step = function(t)
		local at, tick, k = feet(), floor(t * 16), K(t, 0, sec)
		for b = 0, 4 do
			local w = R(tick, b) * TAU
			local p = Around(at, w, 2 + k * 2.2, 0.3 + R(tick, b + 9) * 5).Position
			for q = 1, 3 do
				local e = p + V(R(tick, b * 7 + q) - 0.5, R(tick, b * 9 + q) - 0.4, R(tick, b * 11 + q) - 0.5) * 3
				Seg(list[b * 3 + q], p, e, if (tick + b) % 3 == 0 then 0.05 else 0.14 + 0.14 * k, 1)
				p = e
			end
		end
	end
end
function G.petals(C, feet, sec, r) -- a closed bud around the fighter that opens
	local a = Stage.Act(sec + 0.2)
	local list = Many(a, C, 7, "petal")
	a.step = function(t)
		local at, open = feet(), In(K(t, 0, sec))
		for i, th in list do
			th:Set(CF(at) * A(0, i / 7 * TAU + t, 0) * CF(0, 0.4, -1.6) * A(1.35 - open * 1.1, 0, 0) * CF(0, 0, -2.4), 1.7 * min(1, t * 7) * (1 - K(t, sec, 0.2)))
		end
	end
end
function G.shade(C, feet, sec, r) -- a dark pool spreads and drips upward
	local a = Stage.Act(sec + 0.25)
	local pool = a:Prop({ { V(0.16, 2, 2), A(0, 0, pi / 2), C.d, S, 0.95, ROUND }, { V(0.13, 2.2, 2.2), A(0, 0, pi / 2), C.g, N, 0.8, ROUND } })
	local n = Few(12)
	local list = {}
	for i = 1, n do
		list[i] = a:Box(V(0.5, 1.6, 0.5), if i % 3 == 0 then C.g else C.d, if i % 3 == 0 then N else S)
	end
	a.step = function(t)
		local at, k = feet(), Out(K(t, 0, sec))
		pool:Set(CF(at + V(0, 0.16, 0)), max(0.02, r * k * (1 - K(t, sec, 0.25))))
		for i, th in list do
			local q = (t * 1.6 + R(i)) % 1
			th:Set(Around(at, i * 2.4, r * k * math.sqrt(R(i, 1)), q * 5), (1 - q) * min(1, t * 6))
		end
	end
end
function G.ripple(C, feet, sec, r) -- calm rings on the ground that run inward
	local a = Stage.Act(sec + 0.1)
	local list = {}
	for i = 1, 36 do
		list[i] = a:Box(V(1, 0.16, 0.3), if i % 3 == 0 then C.l else C.g, N, 0.9)
	end
	a.step = function(t)
		local at = feet()
		for i, th in list do
			local k = 1 - (t / sec * 1.4 + (i % 3) / 3) % 1
			th:Set(Around(at, i / 36 * TAU, 1 + r * 1.1 * k, 0.25), r * 0.62 * (0.2 + k))
			th:Show(1 - k * 0.8)
		end
	end
end
function G.hex(C, feet, sec, r) -- shell plates close around it
	local a = Stage.Act(sec + 0.2)
	local list = {}
	for i = 1, 6 do
		list[i] = a:Prop({ { V(2.9, 3.6, 0.35), CF(), C.m, Enum.Material.Slate, 0.9 }, { V(1.5, 1.8, 0.45), A(0, 0, 0.785), C.g, N, 0.9 } })
	end
	a.step = function(t)
		local at = feet()
		for i, th in list do
			local k = K(t, i / 6 * sec * 0.7, 0.16)
			th:Set(Around(at, i / 6 * TAU + t * 0.8, 6.5 - 2.6 * Out(k), 2), if k <= 0 then 0 else 1 - K(t, sec, 0.2))
		end
	end
end
function G.eyes(C, feet, sec, r)
	local a = Stage.Act(sec + 0.15)
	local list = {}
	for i = 1, 2 do
		list[i] = a:Prop({ { V(0.3, 1.7, 1.7), A(0, pi / 2, 0), C.g, N, 1, ROUND }, { V(0.4, 0.8, 0.8), A(0, pi / 2, 0), C.d, S, 1, ROUND } })
	end
	a.step = function(t)
		local base = Face(feet() + V(0, 8, 0))
		local blink = if abs(t - sec * 0.45) < 0.06 then 0.1 else 1
		for i, th in list do
			th:Set(base * CF((i * 2 - 3) * 1.5, 0, 0), max(0.02, 1.2 * Back(K(t, 0, 0.2)) * blink * (1 - K(t, sec, 0.15))))
		end
	end
end
function G.bubbles(C, feet, sec, r)
	local n = Few(14)
	local a = Stage.Act(sec + 0.15)
	local list = Many(a, C, n, "bubble")
	a.step = function(t)
		local at = feet()
		for i, th in list do
			local k = (t * 0.9 + R(i)) % 1
			th:Set(Around(at, i * 2.4 + t, r * (0.4 + 0.5 * R(i, 1)), k * 7), (0.25 + 0.5 * R(i, 2)) * sin(k * pi) ^ 0.5 * min(1, t * 6))
		end
	end
end
function G.wind(C, feet, sec, r) -- curved strokes run around it
	local a = Stage.Act(sec + 0.1)
	local list = {}
	for i = 1, 20 do
		list[i] = a:Box(V(0.18, 0.18, 1.5), if i % 2 == 0 then C.l else C.g, S, 0.8)
	end
	a.step = function(t)
		local at = feet()
		for i, th in list do
			local b, q = (i - 1) % 4, floor((i - 1) / 4)
			th:Set(Around(at, b * 1.57 + t * (7 + b) - q * 0.36, r * (0.55 + b * 0.13), 0.8 + b * 1.4) * A(0, pi / 2, 0), 1 - q * 0.15)
			th:Show(min(1, t * 6) * (1 - q * 0.17))
		end
	end
end
function G.puffs(C, feet, sec, r)
	local n = Few(9)
	local a = Stage.Act(sec + 0.2)
	local list = Many(a, C, n, "puff")
	a.step = function(t)
		local at = feet()
		for i, th in list do
			th:Set(Around(at, i / n * TAU + t * 1.4, r * 0.8, 0.8 + sin(t * 4 + i) * 0.3), r * (0.12 + 0.06 * R(i)) * Out(K(t, i * 0.03, 0.3)) * (1 - K(t, sec, 0.2)) + 0.02)
		end
	end
end
function G.steam(C, feet, sec, r) -- snorts: jets of steam to both sides, and a hoof that scrapes the ground
	local a = Stage.Act(sec + 0.1)
	local list = {}
	for i = 1, 14 do
		list[i] = a:Box(V(1.2, 1.2, 1.2), if i % 4 == 0 then C.g else WHITE, if i % 4 == 0 then N else S, 0.85, BALL)
	end
	a.step = function(t)
		local base = Face(feet())
		for i, th in list do
			local k = (t * 2.2 + floor((i + 1) / 2) / 7) % 1
			local side = i % 2 * 2 - 1
			th:Set(base * CF(side * (1.2 + k * r * 0.95), 3.4 + k * k * 2.4, -k * 1.5), (0.3 + k) * min(1, t * 8))
			th:Show(1 - k)
		end
	end
end
function G.rays(C, feet, sec, r) -- a sun wheel on the ground
	local a = Stage.Act(sec + 0.15)
	local list = {}
	for i = 1, 12 do
		list[i] = a:Prop({ { V(0.9, 0.2, 1), CF(0, 0, -0.5), C.g, N }, { V(0.45, 0.2, 1), CF(0, 0, -1.4), C.l, N } })
	end
	a.step = function(t)
		local at, k = feet(), Out(K(t, 0, sec * 0.8))
		for i, th in list do
			th:Set(Around(at, i / 12 * TAU + t * 1.5, 2.4, 0.28), max(0.02, r * 0.3 * k * (if i % 2 == 0 then 1 else 0.65) * (1 - K(t, sec, 0.15))))
		end
	end
end
function G.bars(C, feet, sec, r)
	local n = Few(14)
	local a = Stage.Act(sec + 0.1)
	local list = {}
	for i = 1, n do
		list[i] = bar(a, if i % 2 == 0 then C.g else C.l)
	end
	a.step = function(t)
		local at = feet()
		for i, th in list do
			local h = 0.4 + abs(sin(t * 13 + i * 1.9)) * 4 * K(t, 0, sec)
			th:Size(V(0.9, h, 0.35))
			th:Set(Around(at, i / n * TAU, r * 0.75, h / 2))
		end
	end
end
function G.web(C, feet, sec, r)
	F.web(C, feet(), r * 0.95, { n = 6 })
end
function G.snow(C, feet, sec, r)
	F.snowflake(C, feet(), r, {})
end
function G.tails(C, feet, sec, r)
	F.tails(C, feet(), r * 0.8, { n = 5 })
end
function G.stars(C, feet, sec, r)
	F.stars(C, feet() + V(0, 2.5, 0), r * 0.85, {})
end
function G.chain(C, feet, sec, r)
	F.chain(C, feet(), r * 0.8, { n = 16 })
end
function G.spots(C, feet, sec, r)
	F.spots(C, feet(), r, { n = 14 })
end
function G.sunrise(C, feet, sec, r)
	F.sunrise(C, feet(), r * 0.8, { n = 7 })
end
function G.eclipse(C, feet, sec, r)
	F.eclipse(C, feet() + V(0, 4, 0), r * 0.65, {})
end
function G.prints(C, feet, sec, r)
	F.prints(C, feet(), r, { n = 10 })
end
function G.mirrors(C, feet, sec, r) -- panes stand around it and show the light in turn
	local a = Stage.Act(sec + 0.15)
	local list = {}
	for i = 1, 5 do
		list[i] = a:Prop({ { V(2.2, 4.4, 0.25), CF(), C.m, Enum.Material.Glass, 0.7 }, { V(0.3, 4.4, 0.35), CF(0.4, 0, 0) * A(0, 0, -0.3), WHITE, N, 0.8 } })
	end
	a.step = function(t)
		local at = feet()
		for i, th in list do
			th:Set(Around(at, i / 5 * TAU + t * 2, r * 0.75, 3) * A(0, sin(t * 6 + i) * 0.5, 0), Back(K(t, i * 0.05, 0.15)) * (1 - K(t, sec, 0.15)) + 0.02)
		end
	end
end
function G.drum(C, feet, sec, r) -- short square beats, faster and faster
	local a = Stage.Act(sec + 0.1)
	local list = {}
	for i = 1, 8 do
		list[i] = a:Box(V(1, 1, 1), if i > 4 then C.l else C.g, N)
	end
	a.step = function(t)
		local at = feet()
		for i, th in list do
			local k = ((t / sec) ^ 1.5 * 4 + (if i > 4 then 0.5 else 0)) % 1
			th:Size(V((1.6 + k * r * 0.7) * 2, 0.5, 0.35))
			th:Set(Around(at, i * pi / 2 + (if i > 4 then 0.785 else 0), 1.6 + k * r * 0.7, 0.4))
			th:Show(1 - k)
		end
	end
end
function G.glyphs(C, feet, sec, r) -- stone signs rise and turn, and light up one by one
	local a = Stage.Act(sec + 0.2)
	local list = Many(a, C, 6, "glyph")
	a.step = function(t)
		local at = feet()
		for i, th in list do
			local k = Out(K(t, i / 6 * sec * 0.6, 0.25))
			th:Set(Around(at, i / 6 * TAU + t * 0.7, r * 0.8, k * 3) * A(pi / 2, 0, 0), max(0.02, 0.95 * k * (1 - K(t, sec, 0.2))))
		end
	end
end
function G.rainbow(C, feet, sec, r)
	local a = Stage.Act(sec + 0.1)
	local list = {}
	for i = 1, 24 do
		list[i] = a:Box(V(0.45, 0.45, 1.2), rainbow(i, 24), N)
	end
	a.step = function(t)
		local at = feet()
		for i, th in list do
			local k = i / 24
			th:Set(Around(at, k * TAU * 2 + t * 6, r * (0.35 + 0.4 * k), 0.3 + k * 6.5) * A(0, pi / 2, 0), min(1, t * 6) * (0.6 + 0.4 * k))
		end
	end
end

----------------------------------------------------------------------------------------------
-- What it leaves where it runs. cf: on the ground at that place, looking along the way. i: which step
----------------------------------------------------------------------------------------------
local P = {}
function P.grow(C, cf, i, wide, o)
	local a = Stage.Act(0.85)
	local list = Many(a, C, 2, o.item)
	a.step = function(t)
		for q, th in list do
			local side = q * 2 - 3
			th:Set(cf * CF(side * wide * (0.45 + 0.3 * R(i, q)), 0, R(i, q + 4) * 2) * A(0, i, side * -0.35), Pop(t, q * 0.03, 0.09, 0.3, 0.35) * min(1.15, wide * 0.22) * (0.8 + 0.4 * R(i, q + 2)))
		end
	end
end
function P.tiles(C, cf, i, wide, o)
	local a = Stage.Act(0.75)
	local list = Many(a, C, 3, o.item or "tile")
	a.step = function(t)
		for q, th in list do
			local k = K(t, abs(q - 2) * 0.04, 0.5)
			th:Set(cf * CF((q - 2) * wide * 0.62, sin(k * pi) * 2.6 - 0.35, 0) * A(-sin(k * pi) * 0.9, 0, (q - 2) * -0.4 * sin(k * pi)), if k <= 0 or k >= 1 then 0 else wide * 0.2)
		end
	end
end
function P.prints(C, cf, i, wide, o)
	local a = Stage.Act(1)
	local th = Item(a, C, o.item or "print")
	a.step = function(t)
		th:Set(cf * CF((i % 2 * 2 - 1) * min(1.7, wide * 0.4), 0.22, 0), Pop(t, 0, 0.07, 0.5, 0.4) * min(2.2, wide * 0.5))
	end
end
function P.rise(C, cf, i, wide, o)
	local a = Stage.Act(0.95)
	local list = Many(a, C, 3, o.item)
	a.step = function(t)
		for q, th in list do
			local k = K(t, q * 0.04, 0.85)
			th:Set(cf * CF((R(i, q) - 0.5) * wide * 1.8, 0.4 + k * (3 + 3 * R(i, q + 3)), R(i, q + 6) * 3) * A(t * 3, i + t * 2, sin(t * 6 + q)), if k <= 0 then 0 else (0.45 + 0.4 * R(i, q + 5)) * (1 - In(k)))
		end
	end
end
function P.hop(C, cf, i, wide, o)
	local a = Stage.Act(0.85)
	local list = Many(a, C, 2, o.item)
	a.step = function(t)
		for q, th in list do
			local side = q * 2 - 3
			local k = K(t, 0, 0.8)
			th:Set(cf * CF(side * (1 + k * wide * 1.3), 0.5 + abs(sin(k * pi * 1.8)) * (3 - 2 * k), R(i, q) * 2) * A(t * 9, i, t * 7), 0.75 * (1 - K(t, 0.6, 0.24)))
		end
	end
end
function P.zig(C, cf, i, wide) -- a crooked line of light runs on
	local a = Stage.Act(0.6)
	local one, two = bar(a, C.g), bar(a, C.l)
	local x0, x1 = (i % 2 * 2 - 1) * wide * 0.6, (i % 2 * 2 - 1) * -wide * 0.6
	local p, q, e = (cf * CF(x0, 0.35, 2.4)).Position, (cf * CF(x1, 0.35, -2.4)).Position, (cf * CF(x1 * 2.2, 0.35 + R(i) * 2.5, -4)).Position
	a.step = function(t)
		local w = 0.55 * (1 - K(t, 0.25, 0.35)) * (if floor(t * 24) % 3 == 0 then 0.6 else 1)
		Seg(one, p, q, max(0.05, w), K(t, 0, 0.05))
		Seg(two, q, e, max(0.05, w * 0.6), K(t, 0.04, 0.05))
	end
end
function P.ring(C, cf, i, wide)
	local a = Stage.Act(0.75)
	local list = {}
	for q = 1, 10 do
		list[q] = a:Box(V(0.7, 0.14, 0.26), if i % 2 == 0 then C.l else C.g, N, 0.9)
	end
	a.step = function(t)
		local k = Out(K(t, 0, 0.7))
		for q, th in list do
			th:Set(Around(cf.Position, q / 10 * TAU, 0.6 + k * wide * 0.95, 0.24), 0.5 + k * wide * 0.7)
			th:Show(1 - k)
		end
	end
end
function P.wake(C, cf, i, wide, o) -- two low walls fold away to both sides
	local a = Stage.Act(0.7)
	local list = {}
	for q = 1, 2 do
		list[q] = a:Prop({ { V(0.9, 2.4, 4.6), CF(0, 1, 0), C.m, o.mat and Enum.Material[o.mat] or S, 0.92 }, { V(1.1, 0.7, 4.6), CF(0, 2.4, 0), C.l, S, 1 } })
	end
	a.step = function(t)
		local k = K(t, 0, 0.68)
		for q, th in list do
			local side = q * 2 - 3
			th:Set(cf * CF(side * (0.7 + Out(k) * wide * 1.2), 0, 0) * A(0, side * -0.45, side * -(0.2 + k * 1.1)), max(0.02, sin(min(1, k * 1.1 + 0.15) * pi) * min(1.25, wide * 0.25)))
		end
	end
end
function P.splash(C, cf, i, wide)
	Vfx.Emit("splash", cf + V(0, wide * 0.5, 0), { n = 1, size = wide * 1.7, life = 0.55, up = true, color = if i % 2 == 0 then C.m else C.l, light = 0.2, fade = "none" })
end
function P.flames(C, cf, i, wide)
	Vfx.Emit("fire", cf + V(0, wide * 0.4, 0), { n = 2, size = { wide * 0.6, wide * 1.1 }, life = { 0.45, 0.8 }, box = V(wide * 1.3, 0.2, 1.5), up = true, color = C.g, light = 0.5, fade = "none" })
end
function P.lava(C, cf, i, wide)
	local a = Stage.Act(1.2)
	local th = a:Prop({ { V(0.16, 3, 3), A(0, 0, pi / 2), C.d, Enum.Material.Slate, 1, ROUND }, { V(0.2, 2.3, 2.3), A(0, 0, pi / 2), C.g, N, 1, ROUND }, { V(0.24, 1.1, 1.1), CF(0.3, 0, 0.4) * A(0, 0, pi / 2), C.l, N, 1, ROUND } })
	a.step = function(t)
		th:Set(cf * CF((R(i) - 0.5) * wide, 0.16 + (i % 3) * 0.012, 0), Pop(t, 0, 0.12, 0.55, 0.5) * wide * 0.36)
	end
end
function P.shade(C, cf, i, wide)
	local a = Stage.Act(1)
	local th = a:Prop({ { V(0.16, 2.6, 2.6), A(0, 0, pi / 2), C.d, S, 0.95, ROUND }, { V(0.13, 2.9, 2.9), A(0, 0, pi / 2), C.g, N, 0.75, ROUND } })
	a.step = function(t)
		th:Set(cf * CF(0, 0.16 + (i % 3) * 0.012, 0), Pop(t, 0, 0.1, 0.35, 0.5) * wide * 0.5)
	end
	Vfx.Emit("smoke", cf + V(0, 1, 0), { n = 2, size = { 1.5, wide * 0.8 }, life = { 0.5, 0.9 }, speed = 3, spread = 60, spin = 50, color = C.d:Lerp(C.m, 0.4) })
end
function P.cloud(C, cf, i, wide)
	local a = Stage.Act(0.95)
	local list = Many(a, C, 2, "puff")
	a.step = function(t)
		for q, th in list do
			th:Set(cf * CF((q * 2 - 3) * wide * (0.4 + t * 0.4), 0.9 + t * 1.2, R(i, q) * 2) * A(0, i + q, 0), max(0.02, sin(min(1, t / 0.9) * pi) ^ 0.6 * wide * 0.22))
		end
	end
end
function P.arc(C, cf, i, wide) -- a flat crescent for every step, turned left and right
	local a = Stage.Act(0.5)
	local th = Item(a, C, "blade")
	a.step = function(t)
		th:Set(cf * CF((i % 2 * 2 - 1) * wide * 0.35, 1.2 + t * 2, -t * 6) * A(0, pi / 2, (i % 2 * 2 - 1) * 0.6), wide * 0.42 * Out(K(t, 0, 0.1)) + 0.02)
		th:Show(1 - K(t, 0.15, 0.33))
	end
end
function P.arch(C, cf, i, wide, o) -- a gate of light over the way
	if i % 2 == 0 then
		return
	end
	local bands = if o.rainbow then 4 else 2
	local a = Stage.Act(0.9)
	local list = {}
	for b = 1, bands do
		for q = 1, 7 do
			table.insert(list, { th = bar(a, if o.rainbow then rainbow(b, bands) elseif b == 1 then C.g else C.l), b = b, q = q })
		end
	end
	a.step = function(t)
		local k, gone = Out(K(t, 0, 0.22)), K(t, 0.5, 0.38)
		for _, e in list do
			local far = wide * (1.1 - e.b * 0.1)
			local w0, w1 = (e.q - 1) / 7 * pi, e.q / 7 * pi
			Seg(e.th, (cf * CF(-cos(w0) * far, sin(w0) * far * 1.1, 0)).Position, (cf * CF(-cos(w1) * far, sin(w1) * far * 1.1, 0)).Position, if k * 7 < e.q - 1 then 0.05 else max(0.05, 0.42 * (1 - gone)))
		end
	end
end
function P.bars(C, cf, i, wide)
	local a = Stage.Act(0.7)
	local list = {}
	for q = 1, 4 do
		list[q] = bar(a, if q % 2 == 0 then C.g else C.l)
	end
	a.step = function(t)
		for q, th in list do
			local h = max(0.1, abs(sin(t * 12 + q * 2 + i)) * 4 * (1 - K(t, 0.3, 0.38)))
			th:Size(V(0.7, h, 0.5))
			th:Set(cf * CF((q - 2.5) * wide * 0.5, h / 2, 0))
		end
	end
end
function P.stars(C, cf, i, wide)
	local a = Stage.Act(1)
	local star, line = Item(a, C, "star"), bar(a, C.l, N, 0.8)
	local p = (cf * CF((i % 2 * 2 - 1) * wide * 0.5, 2 + R(i) * 2, 0)).Position
	local q = (cf * CF((i % 2 * 2 - 1) * -wide * 0.5, 2 + R(i + 1) * 2, -4.4)).Position
	a.step = function(t)
		star:Set(CF(p) * cf.Rotation * A(0, 0, t * 3), Pop(t, 0, 0.1, 0.45, 0.35) * 0.9)
		Seg(line, p, q, if t > 0.7 then 0.05 else 0.18, K(t, 0.04, 0.09))
	end
end
function P.threads(C, cf, i, wide)
	local a = Stage.Act(0.6)
	local list = { bar(a, C.l), bar(a, C.g) }
	a.step = function(t)
		for q, th in list do
			local s = q * 2 - 3
			Seg(th, (cf * CF(-s * wide, 0.4, 2)).Position, (cf * CF(s * wide, 3.5 + R(i, q) * 2, -3)).Position, max(0.05, 0.2 * (1 - K(t, 0.3, 0.3))), K(t, 0, 0.08))
		end
	end
end
function P.cuts(C, cf, i, wide)
	local a = Stage.Act(0.75)
	local list = { bar(a, C.g), bar(a, C.l), bar(a, C.g) }
	a.step = function(t)
		for q, th in list do
			Seg(th, (cf * CF(-wide * 0.9, 0.3, 1 + q * 0.9)).Position, (cf * CF(wide * 0.9, 0.3, -3 + q * 0.9)).Position, max(0.05, 0.34 * (1 - K(t, 0.35, 0.4))), K(t, q * 0.03, 0.08))
		end
	end
end

----------------------------------------------------------------------------------------------
-- A blow on a body: small and short. size: about how wide
----------------------------------------------------------------------------------------------
local H = {}
function H.chips(C, at, s, row)
	local a = Stage.Act(0.5)
	local list = Many(a, C, Few(7), row.item)
	a.step = function(t)
		local k = Out(K(t, 0, 0.45))
		for i, th in list do
			th:Set(CF(at) * A((R(i) - 0.3) * 2, i * 2.4, 0) * CF(0, 0, -s * 0.95 * k) * A(t * 9, i, 0) + V(0, -t * t * 14 + t * 3, 0), s * 0.12 * (1 - K(t, 0.25, 0.25)))
		end
	end
end
function H.cross(C, at, s)
	local a = Stage.Act(0.32)
	local base = Face(at)
	local list = { bar(a, C.l), bar(a, C.g) }
	a.step = function(t)
		for i, th in list do
			local way = (base * A(0, 0, (i * 2 - 3) * 0.75)).RightVector * s * 0.9
			Seg(th, at - way, at + way, max(0.05, s * 0.1 * (1 - K(t, 0.1, 0.22))), K(t, (i - 1) * 0.03, 0.06))
		end
	end
end
function H.pow(C, at, s) -- a comic star
	local a = Stage.Act(0.32)
	local base = Face(at)
	local list = {}
	for i = 1, 8 do
		list[i] = a:Prop({ { V(0.9, 1, 0.3), CF(0, 0.5, 0), C.g, N }, { V(0.4, 1, 0.32), CF(0, 1.4, 0), C.l, N } })
	end
	a.step = function(t)
		local k = Back(K(t, 0, 0.1))
		for i, th in list do
			th:Set(base * A(0, 0, i / 8 * TAU + 0.2) * CF(0, s * 0.12 + t * s, 0), max(0.02, s * 0.24 * k * (if i % 2 == 0 then 1 else 0.65) * (1 - K(t, 0.14, 0.18))))
		end
	end
end
function H.splash(C, at, s)
	local a = Stage.Act(0.5)
	local n = Few(8)
	local list = Many(a, C, n, "drop")
	a.step = function(t)
		local k = K(t, 0, 0.5)
		for i, th in list do
			th:Set(Around(at, i / n * TAU, s * 0.8 * Out(k), sin(k * pi) * s * 0.5 - k * 1.5), s * 0.14 * (1 - k))
		end
	end
	Vfx.Emit("splash", CF(at), { n = 1, size = s * 1.1, life = 0.4, color = C.l, light = 0.3, fade = "none", near = 1 })
end
function H.puff(C, at, s)
	Vfx.Emit("smoke", CF(at), { n = 6, size = { s * 0.2, s * 0.55 }, life = { 0.3, 0.6 }, speed = { s, s * 2.4 }, spread = 180, drag = 5, spin = 80, color = C.m })
	Vfx.Emit("glint", CF(at), { n = 1, size = { s * 0.3, s * 0.9 }, life = 0.2, color = C.g, light = 1, fade = "none", near = 2 })
end
function H.petals(C, at, s)
	local a = Stage.Act(0.6)
	local list = Many(a, C, 6, "petal")
	a.step = function(t)
		local k = Out(K(t, 0, 0.55))
		for i, th in list do
			th:Set(CF(at) * A(0, i / 6 * TAU, 0) * A(0.6 - k * 0.9, 0, t * 3) * CF(0, 0, -s * 0.75 * k), s * 0.15 * (1 - K(t, 0.35, 0.25)))
		end
	end
end
function H.ring(C, at, s)
	local a = Stage.Act(0.4)
	local base = Face(at)
	local list = {}
	for i = 1, 16 do
		list[i] = a:Box(V(s * 0.3, 0.26, 0.26), if i > 8 then C.l else C.g, N)
	end
	a.step = function(t)
		for i, th in list do
			local k = Out(K(t, if i > 8 then 0.07 else 0, 0.3))
			th:Set(base * A(0, 0, i / 8 * TAU) * CF(0, s * 0.75 * k + 0.2, 0), 0.4 + k)
			th:Show(1 - k ^ 3)
		end
	end
end
function H.zap(C, at, s)
	F.tree(C, at - V(0, 0.6, 0), s * 0.8, { n = 4, high = 2, long = 0.42 })
end
function H.bite(C, at, s)
	local a = Stage.Act(0.4)
	local base = Face(at)
	local list = Many(a, C, 8, "tooth")
	a.step = function(t)
		local k = In(K(t, 0, 0.1))
		for i, th in list do
			local up = i > 4
			local x = ((i - 1) % 4 - 1.5) * s * 0.2
			th:Set(base * CF(x + (if up then s * 0.1 else 0), (if up then 1 else -1) * s * (0.62 - 0.27 * k), 0.4) * A(if up then pi else 0, 0, 0), s * 0.13 * (1 - K(t, 0.24, 0.16)))
		end
	end
end
function H.frame(C, at, s) -- a square that turns and grows
	local a = Stage.Act(0.4)
	local base = Face(at)
	local list = {}
	for i = 1, 4 do
		list[i] = a:Box(V(1, 0.14, 0.2), if i % 2 == 0 then C.l else C.g, N)
	end
	a.step = function(t)
		local k = Out(K(t, 0, 0.38))
		for i, th in list do
			th:Set(base * A(0, 0, 0.785 + k * 1.2 + i * pi / 2) * CF(0, s * 0.6 * k + 0.2, 0), s * 1.2 * k + 0.4)
			th:Show(1 - k ^ 3)
		end
	end
	H.chips(C, at, s * 0.8, { item = "cube" })
end

----------------------------------------------------------------------------------------------
-- Claws and wings. cf looks at it, turn leans the cut, side of it left or right
----------------------------------------------------------------------------------------------
local X = {}
function X.rip(C, cf, s, turn)
	local a = Stage.Act(0.36)
	local list = {}
	for i = 1, 3 do
		for q = 1, 5 do
			local x = q / 3 - 1
			local thick = (1 - x * x * 0.85) * s * 0.075
			table.insert(list, { th = a:Box(V(thick, s * 0.2, 0.24), if i == 2 then C.l else C.g, N), cf = cf * A(0, 0, turn) * CF((i - 2) * s * 0.17 + x * x * s * 0.1, -x * s * 0.42, (i - 2) * 0.1) * A(0, 0, x * 0.4), from = i * 0.02 + q * 0.015 })
		end
	end
	a.step = function(t)
		for _, e in list do
			local k = K(t, e.from, 0.04)
			e.th:Set(e.cf, if k <= 0 then 0 else 1 - K(t, 0.16, 0.2) * 0.98)
		end
	end
end
function X.sheet(C, cf, s, turn)
	local plane = cf * A(0, 0, turn) * A(-pi / 2, 0, 0)
	Vfx.Emit("slash", plane, { n = 1, size = s, life = 0.24, flat = true, turn = 0, color = C.g, light = 0.5, fade = "none" })
	Vfx.Emit("slash", plane * CF(0, 0.15, 0), { n = 1, size = s * 0.74, life = 0.2, flat = true, turn = 0, color = C.l, light = 0.9, fade = "none" })
end
function X.fire(C, cf, s, turn)
	X.sheet(C, cf, s, turn)
	local across = cf * A(0, 0, turn)
	for q = -1, 1 do
		Vfx.Emit("fire", CF((across * CF(q * s * 0.3, 0, 0)).Position), { n = 1, size = { s * 0.25, s * 0.42 }, life = { 0.25, 0.45 }, up = true, color = C.g, light = 0.6, fade = "none" })
	end
end
function X.crescent(C, cf, s, turn) -- one solid crescent sweeps from side to side
	local a = Stage.Act(0.34)
	local th = Item(a, C, "blade")
	local side = if turn >= 0 then 1 else -1
	a.step = function(t)
		local k = Out(K(t, 0, 0.26))
		th:Set(cf * A(0, 0, turn * 0.6) * CF(0, 0, s * 0.3) * A(0, side * (1.1 - 2.2 * k), 0) * CF(0, 0, -s * 0.55) * A(0, pi / 2, 0), s * 0.26)
		th:Show(1 - K(t, 0.2, 0.13))
	end
end
function X.spray(C, cf, s, turn, row) -- a row of small things follows the cut
	local a = Stage.Act(0.5)
	local n = Few(8)
	local list = Many(a, C, n, row.item)
	local across = cf * A(0, 0, turn)
	a.step = function(t)
		for i, th in list do
			local w = ((i - 0.5) / n * 2 - 1) * 1.15
			local k = K(t, i * 0.014, 0.4)
			th:Set(across * CF(0, 0, s * 0.35) * A(0, -w, 0) * CF(0, 0, -s * (0.5 + 0.4 * Out(k))) * A(t * 7, 0, i), if k <= 0 then 0 else s * 0.075 * (1 - In(k)))
		end
	end
	Vfx.Emit("slash", across * A(-pi / 2, 0, 0), { n = 1, size = s * 0.8, life = 0.18, flat = true, turn = 0, color = C.l, light = 0.5, fade = "none" })
end
function X.thread(C, cf, s, turn)
	local a = Stage.Act(0.4)
	local list = {}
	for i = 1, 4 do
		list[i] = bar(a, if i % 2 == 0 then C.g else C.l)
	end
	a.step = function(t)
		for i, th in list do
			local c = cf * A(0, 0, turn + (i - 2.5) * 0.24)
			Seg(th, (c * CF(-s * 0.7, 0, 0)).Position, (c * CF(s * 0.7, 0, 0)).Position, max(0.05, 0.2 * (1 - K(t, 0.18, 0.2))), K(t, i * 0.02, 0.05))
		end
	end
end

----------------------------------------------------------------------------------------------
-- A roar or a breath. cf looks along it, reach how far, half its width in radians
----------------------------------------------------------------------------------------------
local E = {}
function E.rings(C, cf, reach, half)
	local a = Stage.Act(0.75)
	local list = {}
	for q = 1, 4 do
		for i = 1, 10 do
			table.insert(list, { th = a:Box(V(1, 1, 1), if q % 2 == 0 then C.l else C.g, N), q = q, i = i })
		end
	end
	a.step = function(t)
		for _, e in list do
			local k = K(t, (e.q - 1) * 0.09, 0.42)
			local wide = 0.8 + math.tan(min(half, 1)) * reach * k * 0.75
			e.th:Size(V(wide * 0.62, 0.4, 0.3))
			e.th:Set(cf * CF(0, 0, -reach * k) * A(0, 0, e.i / 10 * TAU) * CF(0, wide, 0), if k <= 0 then 0 else 1)
			e.th:Show(1 - k ^ 3)
		end
	end
end
function E.spray(C, cf, reach, half, row)
	local a = Stage.Act(0.75)
	local n = Few(20)
	local list = Many(a, C, n, row.item)
	if row.rainbow then
		for i, th in list do
			th:Color(rainbow(i, n))
		end
	end
	a.step = function(t)
		for i, th in list do
			local k = K(t, R(i) * 0.22, 0.45)
			th:Set(cf * A((R(i, 2) - 0.5) * 0.5, (R(i, 1) * 2 - 1) * half, 0) * CF(0, 0, -reach * Out(k)) * A(t * 9, i, t * 5), if k <= 0 then 0 else reach * (0.025 + 0.025 * R(i, 3)) * (1 - In(k)))
		end
	end
end
function E.wave(C, cf, reach, half) -- three rows of water columns run forward
	local a = Stage.Act(0.8)
	local list = {}
	for q = 1, 3 do
		for i = 1, 4 do
			table.insert(list, { th = Item(a, C, "wave"), q = q, w = (i - 2.5) / 2 * half })
		end
	end
	a.step = function(t)
		for _, e in list do
			local k = K(t, (e.q - 1) * 0.11, 0.5)
			e.th:Set(cf * CF(0, -3, 0) * A(0, e.w, 0) * CF(0, 0, -reach * k), if k <= 0 or k >= 1 then 0 else reach * (0.02 + 0.03 * k) * sin(k * pi) ^ 0.4)
		end
	end
end
function E.fire(C, cf, reach, half)
	local out = cf * A(-pi / 2, 0, 0)
	for q = 0, 2 do
		Vfx.After(q * 0.08, function()
			Vfx.Emit("fire", out, { n = 9, size = { 2, reach * 0.34 }, life = { 0.3, 0.55 }, speed = { reach * 0.9, reach * 2.1 }, spread = math.deg(half), up = true, color = if q == 1 then C.m else C.g, light = 0.6, fade = "late" })
		end)
	end
	Vfx.Emit("ember", out, { n = 18, size = { 0.6, 1.5, 0.2 }, life = { 0.3, 0.7 }, speed = { reach, reach * 2.2 }, spread = math.deg(half), spin = 300, color = C.g, light = 0.9 })
end
function E.swirl(C, cf, reach, half) -- whirls that grow as they go
	local a = Stage.Act(0.8)
	local list = Many(a, C, 5, "twist")
	a.step = function(t)
		for i, th in list do
			local k = K(t, i * 0.05, 0.52)
			th:Set(cf * CF(0, -2.8, 0) * A(0, (i - 3) / 2.5 * half + sin(t * 10 + i) * 0.1, 0) * CF(0, 0, -reach * k) * A(0, t * 24, 0), if k <= 0 or k >= 1 then 0 else (0.4 + k) * min(1, (1 - k) * 4))
		end
	end
end
function E.zap(C, cf, reach, half)
	local a = Stage.Act(0.5)
	local list = {}
	for b = 1, 4 do
		for q = 1, 5 do
			table.insert(list, { th = bar(a, if b % 2 == 0 then C.l else C.g), b = b, q = q })
		end
	end
	a.step = function(t)
		local tick = floor(t * 20)
		for _, e in list do
			local function p(q)
				local far = reach * q / 5
				return (cf * A(0, (e.b - 2.5) / 2 * half, 0) * CF((R(tick, e.b * 9 + q) - 0.5) * 2.4 * min(q, 1), (R(tick, e.b * 7 + q) - 0.5) * 2.4 * min(q, 1), -far)).Position
			end
			Seg(e.th, p(e.q - 1), p(e.q), if t > 0.42 then 0.05 else 0.3, if t * 12 < (e.q - 1) / 5 then 0 else 1)
		end
	end
end
function E.curtain(C, cf, reach, half) -- sheets of northern light fly forward
	local a = Stage.Act(0.95)
	local list = {}
	for q = 1, 3 do
		for i = 1, 7 do
			table.insert(list, { th = a:Prop({ { V(1.7, 3.4, 0.2), CF(), C.g, N, 0.75 }, { V(1.7, 2, 0.2), CF(0, 2.6, 0), if q == 2 then C.l else C.m, N, 0.4 } }), q = q, i = i })
		end
	end
	a.step = function(t)
		for _, e in list do
			local k = K(t, (e.q - 1) * 0.13, 0.6)
			local w = (e.i - 4) / 3.5 * half
			local far = 1.5 + reach * k
			e.th:Set(cf * A(0, w, 0) * CF(0, sin(e.i * 1.3 + t * 9) * 0.7 - 0.6, -far), if k <= 0 then 0 else max(0.4, far * half / 6))
			e.th:Show(1 - k ^ 3)
		end
	end
end
function E.light(C, cf, reach, half) -- a fan of straight beams
	local a = Stage.Act(0.65)
	local list = {}
	for i = 1, 7 do
		list[i] = bar(a, if i % 2 == 0 then C.g else C.l, N, 0.85)
	end
	a.step = function(t)
		for i, th in list do
			local w = (i - 4) / 3 * half * Out(K(t, 0, 0.3))
			local from = K(t, 0.32, 0.3)
			local c = cf * A(0, w, 0)
			Seg(th, (c * CF(0, 0, -reach * from)).Position, (c * CF(0, 0, -reach * Out(K(t, 0, 0.16)) - 0.1)).Position, max(0.05, (if i == 4 then 0.9 else 0.5) * (1 - from)))
		end
	end
end

----------------------------------------------------------------------------------------------
-- What Vfx asks for
----------------------------------------------------------------------------------------------
local function draw(L, fig: any, at: Vector3, r: number)
	local fn = F[fig[1]]
	if not fn then
		warn("[Signs] no figure " .. tostring(fig[1]))
		return
	end
	local function go()
		fn(L.C, at, r * (fig.k or 1), fig)
	end
	if fig.at then
		Vfx.After(fig.at, go)
	else
		go()
	end
end
-- the floor right under a place
local function floorOf(at: Vector3): Vector3
	local ground = World.GroundUnder(nil, at + V(0, 2.5, 0))
	return if ground.found and abs(ground.position.Y - at.Y) < 7 then V(at.X, ground.position.Y, at.Z) else at
end
local turns = 0
function M.Impact(L: any, at: Vector3, radius: number, o: any)
	local row, C = L.sig, L.C
	at = floorOf(at)
	local ult = L.slot == 4
	local small = o.small == true
	local mine = Vfx.Mine(at)
	local r = if ult and not small then math.clamp(radius * 1.05, 7, if mine then 9 else 15) else math.clamp(radius * (if L.slot == 1 then 0.9 else 1.1), 3.4, if ult then 6.5 else 9)
	local calm = Vfx.Calm()
	-- short light and weight: the same idea for all, but small. What you see is the figure.
	Vfx.Emit("burst", CF(at + V(0, r * 0.3, 0)), { n = 1, size = { r * 0.5, r * 1.05 }, life = 0.2, color = if calm then C.g else C.l, light = if calm then 0.2 else 0.9, fade = "none", near = 1 })
	Vfx.Light(at + V(0, 3, 0), C.g, r * 3, 0.45, 0.8 + L.tier * 0.12)
	Vfx.Shake(at, (0.14 + L.tier * 0.06) * (if small then 0.5 else 1))
	-- the drawn layers: what fits the figure, then the pet's own
	local first = if ult and not small then row.ult[1] elseif ult then row[5 + turns % 3] else row[4 + L.slot]
	for i, name in WITH[first[1]] or {} do
		if i == 1 or not small then
			AIR[name](C, at, r)
		end
	end
	if row.air and not (small and L.tier < 3) then
		AIR[row.air](C, at, r)
	end
	if row.dust and not small then
		AIR.dust(C, at, r)
	end
	if ult and not small then
		for _, fig in row.ult do
			draw(L, fig, at, r)
		end
		if L.tier >= 4 then
			Vfx.Grade(at, C.g, 0.25 + (L.tier - 4) * 0.1, 0.4 + L.tier * 0.04)
		end
	elseif ult then -- one of several blows: its three figures take turns
		turns = turns % 3 + 1
		draw(L, row[4 + turns], at, r)
	else
		-- once for one attack, even when it hits several at the same moment
		local now = os.clock()
		if L.drawn and now - L.drawn < 0.12 then
			H[row.hit](C, at + HIP, r, row)
			return
		end
		L.drawn = now
		draw(L, row[4 + L.slot], at, r)
	end
end
function M.Charge(L: any, root: BasePart?, position: Vector3, seconds: number)
	local g = L.sig.gather
	G[g[1]](L.C, live(root, position), seconds, 4.6 + L.tier * 0.55, g)
	Vfx.Light(position + V(0, 3, 0), L.C.g, 18 + L.tier * 2, seconds + 0.2, 0.6 + L.tier * 0.1)
end
function M.Travel(L: any, cf: CFrame, distance: number, speed: number, wait: number, half: number, o: any)
	local row = L.sig
	local seconds = distance / max(speed, 1)
	local wide = min(half, 7)
	local n = max(3, floor(distance / 4.4))
	local step = P[row.step[1]]
	local foot = cf.Rotation
	for i = 1, n do
		Vfx.After(wait + seconds * i / n, function()
			step(L.C, CF(floorOf((cf * CF(0, 0, -distance * i / n)).Position)) * foot, i, max(2.4, wide), row.step)
			if i % 3 == 1 then
				Vfx.Shake((cf * CF(0, 0, -distance * i / n)).Position, 0.08 + L.tier * 0.02)
			end
		end)
	end
	if not o.quiet then
		Vfx.After(wait + seconds, function()
			M.Impact(L, (cf * CF(0, 0, -distance)).Position, min(half * 1.4, 10), { small = o.side == true })
		end)
	end
end
function M.Slash(L: any, cf: CFrame, size: number, turn: number?)
	X[L.sig.cut](L.C, cf, size, turn or 0, L.sig)
end
function M.Hit(L: any, at: Vector3, size: number)
	H[L.sig.hit](L.C, at, size * 1.15, L.sig)
	Vfx.Emit("burst", CF(at), { n = 1, size = { size * 0.3, size * 0.75 }, life = 0.16, color = L.C.l, light = 1, fade = "none", near = 3 })
end
function M.Cone(L: any, cf: CFrame, reach: number, half: number)
	E[L.sig.cone](L.C, cf, reach, half, L.sig)
	Vfx.Shake(cf.Position, 0.18 + L.tier * 0.06)
	if L.tier >= 4 then
		Vfx.Grade(cf.Position, L.C.g, 0.4 + (L.tier - 4) * 0.2, 0.6)
	end
end
-- one of its small things stands up for a moment
function M.Rise(L: any, at: Vector3, r: number, n: number)
	turns += 1
	P[L.sig.step[1]](L.C, CF(floorOf(at)) * A(0, turns * 2.4, 0), turns, max(2.4, r), L.sig.step)
end
M.F, M.G, M.P, M.H, M.X, M.E = F, G, P, H, X, E -- (for the tests)
Vfx.Signs = M
return M
