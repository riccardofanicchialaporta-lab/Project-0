--!nonstrict
-- D-123: builds every pet from blocks, in the style of the user's four standard pictures: soft stepped
-- edges, glowing eyes with a pupil and a light spot, layered fur, one clear idea per pet.
-- Only looks: the server knows nothing about these models. detail 2 = close up, 1 = in the world.
-- A pet is a Model made of limb Models (Body, Head, Tail, WingL, WingR), each with its own pivot, so
-- PetKit.Pose can move them without joints (this also works inside a ViewportFrame).
local M = {}
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local MAT = Enum.Material
local N, W, G, SL, MT, GL, ICE = MAT.Neon, MAT.Wood, MAT.Grass, MAT.Slate, MAT.Metal, MAT.Glass, MAT.Ice
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local BK, WH, GD = rgb(26, 18, 16), rgb(255, 250, 238), rgb(255, 200, 72)
local cur, base, detail, root = nil, CF(), 2, nil

local function Q(size, cf, col, mat, opt)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = true, false, false, false, true
	p.CastShadow = detail == 2 or size.X * size.Y * size.Z > 20
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cf, col, mat or MAT.SmoothPlastic
	if opt then for k, v in opt do p[k] = v end end
	p.Parent = cur
	return p
end
local function P(s, x, y, z, col, mat, rx, ry, rz) return Q(s, base * CF(x, y, z) * A(rx or 0, ry or 0, rz or 0), col, mat) end
local function B(s, x, y, z, col, mat, rx, ry, rz) P(s, x, y, z, col, mat, rx, ry, rz) P(s, -x, y, z, col, mat, rx, -(ry or 0), -(rz or 0)) end
-- X: a block with soft, stepped edges and a lighter top
local function X(s, x, y, z, col, mat, rx, ry, rz, b)
	local c = base * CF(x, y, z) * A(rx or 0, ry or 0, rz or 0)
	if detail == 1 then return Q(s, c, col, mat) end
	b = b or math.min(s.X, s.Y, s.Z) * 0.13
	Q(V(s.X, s.Y - 2 * b, s.Z - 2 * b), c, col, mat)
	Q(V(s.X - 2 * b, s.Y, s.Z - 2 * b), c, col:Lerp(WH, 0.09), mat)
	Q(V(s.X - 2 * b, s.Y - 2 * b, s.Z), c, col, mat)
end
local function XB(s, x, y, z, col, mat, rx, ry, rz, b) X(s, x, y, z, col, mat, rx, ry, rz, b) X(s, -x, y, z, col, mat, rx, -(ry or 0), -(rz or 0), b) end
-- T: a pointed tuft (fur, feather, leaf) hanging down from its root
local function T(x, y, z, w, l, col, rx, ry, rz, t, mat)
	local c = base * CF(x, y, z) * A(rx or 0, ry or 0, rz or 0)
	t = t or 0.5
	if detail == 1 then Q(V(w * 0.85, l * 0.9, t), c * CF(0, -l * 0.45, 0), col, mat) return end
	Q(V(w, l * 0.5, t), c * CF(0, -l * 0.25, 0), col, mat)
	Q(V(w * 0.72, l * 0.32, t * 0.9), c * CF(0, -l * 0.6, 0), col:Lerp(WH, 0.06), mat)
	Q(V(w * 0.38, l * 0.26, t * 0.8), c * CF(0, -l * 0.84, 0), col:Lerp(WH, 0.14), mat)
end
local function TB(x, y, z, w, l, col, rx, ry, rz, t, mat) T(x, y, z, w, l, col, rx, ry, rz, t, mat) T(-x, y, z, w, l, col, rx, -(ry or 0), -(rz or 0), t, mat) end
local function eyes(x, y, z, c, s, brow)
	s = s or 1
	B(V(1.75 * s, 1.7 * s, 0.4), x, y, z, BK)
	B(V(1.35 * s, 1.35 * s, 0.3), x, y, z + 0.14, c, N)
	-- always a pupil and a light spot: a plain glowing square looks dead
	B(V(0.6 * s, 1.15 * s, 0.3), x - 0.12 * s, y, z + 0.24, BK)
	for _, k in { -1, 1 } do P(V(0.42 * s, 0.42 * s, 0.3), k * x - 0.32 * s, y + 0.38 * s, z + 0.32, WH, N) end
	if brow then B(V(2 * s, 0.5 * s, 0.7), x, y + 1.05 * s, z + 0.2, brow, nil, 0, 0, 0.22) end
end
local function leaf(c, s, col)
	local q = base
	base = c
	X(V(1.5, 0.95, 1.5) * s, 0, 0, 0, col, G, 0.35, 0.5, 0, 0.16 * s)
	if detail == 2 then
		X(V(1, 0.75, 1) * s, 0.7 * s, 0.45 * s, 0.25 * s, col:Lerp(rgb(190, 230, 110), 0.35), G, 0.2, 0.9, 0.2, 0.12 * s)
		X(V(0.8, 0.6, 0.8) * s, -0.65 * s, 0.35 * s, -0.2 * s, col:Lerp(rgb(40, 96, 44), 0.35), G, 0.1, 0.2, -0.3, 0.1 * s)
	end
	base = q
end
local function crystal(x, y, z, h, w, col, rx, rz, neon)
	local c = base * CF(x, y, z) * A(rx or 0, 0.4, rz or 0)
	Q(V(w, h * 0.7, w), c * CF(0, h * 0.35, 0), col, neon and N or ICE)
	Q(V(w * 0.62, h * 0.4, w * 0.62), c * CF(0, h * 0.82, 0) * A(0, 0.5, 0), col:Lerp(WH, 0.4), N)
end
local function flame(x, y, z, h, w, rx, rz, c1, c2)
	local c = base * CF(x, y, z) * A(rx or 0, 0, rz or 0)
	Q(V(w, h * 0.5, w), c * CF(0, h * 0.25, 0), c1 or rgb(255, 92, 30))
	Q(V(w * 0.72, h * 0.36, w * 0.72), c * CF(0, h * 0.58, 0) * A(0, 0.5, 0), c1 and c1:Lerp(c2 or WH, 0.5) or rgb(255, 150, 40))
	Q(V(w * 0.42, h * 0.3, w * 0.42), c * CF(0, h * 0.86, 0), c2 or rgb(255, 226, 110), N)
end
-- a small gold gem, the sign of an Epic or better pet
local function gem(x, y, z, s, col, frame)
	P(V(1.3, 1.3, 0.6) * s, x, y, z, frame or GD, MT, 0, 0, 0.785)
	P(V(0.75, 0.75, 0.6) * s, x, y, z + 0.2 * s, col, N, 0, 0, 0.785)
end
local function limb(name, x, y, z)
	local m = Instance.new("Model")
	m.Name = name
	m.WorldPivot = base * CF(x, y, z)
	m:SetAttribute("Limb", true)
	m.Parent = root
	cur = m
	return m
end

------------------------------------------------------------------------------------------
-- Ears, horns, back pieces: shared by the body plans. c = { main, light, dark, accent, mid, eye }
------------------------------------------------------------------------------------------
local EARS = {
	pointy = function(c, y, z) XB(V(2.3, 3.1, 1.4), 2.15, y + 1.2, z, c.main, nil, 0, 0, -0.2) XB(V(1.6, 1.6, 1.3), 2.5, y + 3.1, z, c.dark, nil, 0, 0, -0.2) B(V(1.2, 2.2, 0.4), 2.1, y + 1.1, z + 0.75, c.pink, nil, 0, 0, -0.2) end,
	cat = function(c, y, z) XB(V(2.3, 2.2, 1.4), 2.2, y + 0.8, z, c.main, nil, 0, 0, -0.25) XB(V(1.3, 1.2, 1.2), 2.5, y + 2.2, z, c.main, nil, 0, 0, -0.25) B(V(1.2, 1.5, 0.4), 2.2, y + 0.8, z + 0.7, c.pink, nil, 0, 0, -0.25) end,
	long = function(c, y, z) XB(V(1.9, 4.6, 1.2), 1.6, y + 2.2, z, c.main, nil, 0, 0, -0.12) XB(V(1.5, 2.2, 1.1), 1.95, y + 5.2, z, c.mid, nil, -0.15, 0, -0.16) B(V(0.95, 4.8, 0.4), 1.7, y + 2.9, z + 0.6, c.pink, nil, 0, 0, -0.13) end,
	big = function(c, y, z) XB(V(3, 3.8, 1.2), 3.2, y + 1.4, z, c.main, nil, 0, 0, -0.5) XB(V(1.9, 1.7, 1.1), 4.4, y + 3.6, z, c.dark, nil, 0, 0, -0.5) B(V(1.8, 2.9, 0.4), 3.2, y + 1.4, z + 0.65, c.pink, nil, 0, 0, -0.5) end,
	round = function(c, y, z) XB(V(2.4, 2.3, 1.3), 2.6, y + 0.4, z, c.main) B(V(1.4, 1.3, 0.4), 2.6, y + 0.4, z + 0.65, c.pink) end,
	flop = function(c, y, z) XB(V(1.5, 3.8, 2.3), 3.7, y - 2, z + 0.2, c.dark, nil, 0, 0, 0.16) XB(V(1.9, 1.1, 2.1), 3, y - 0.1, z + 0.2, c.dark) end,
	side = function(c, y, z) XB(V(3.2, 1.7, 1.1), 4.2, y - 1.6, z - 0.2, c.main, nil, 0, 0, -0.18) B(V(2.3, 0.9, 0.4), 4.3, y - 1.65, z + 0.35, c.pink, nil, 0, 0, -0.18) end,
	tuft = function(c, y, z) XB(V(1.9, 2.6, 1.3), 2.3, y + 1, z, c.main, nil, 0, 0, -0.24) XB(V(0.9, 1.9, 0.8), 2.9, y + 3.1, z, c.dark, nil, 0, 0, -0.3) B(V(1, 1.9, 0.4), 2.3, y + 1, z + 0.65, c.pink, nil, 0, 0, -0.24) end,
	fan = function(c, y, z) XB(V(5, 6, 0.9), 5, y - 2.4, z - 0.8, c.main, nil, 0, 0.35, 0.08) XB(V(3.2, 4, 0.7), 5, y - 2.3, z - 0.3, c.pink, nil, 0, 0.35, 0.08) end,
	fin = function(c, y, z) for i = 0, 2 do TB(3, y - 1.4 - i, z, 1, 3 - i * 0.5, i == 1 and c.accent or c.mid, 0, 1.2, 2.1 - i * 0.35, 0.4) end end,
	none = function() end,
}
local HORNS = {
	ram = function(c, y, z) for _, s in { -1, 1 } do for i = 0, 6 do local a = -0.9 + i * 0.72 X(V(1.7 - i * 0.12, 1.5 - i * 0.08, 1.7 - i * 0.12), s * (2.9 + i * 0.28), y - 0.6 + cos(a) * 1.9, z - 0.6 - sin(a) * 1.9, i % 2 == 0 and c.horn or c.horn:Lerp(BK, 0.25), nil, -a, 0, 0) end end end,
	bull = function(c, y, z) XB(V(2.4, 1.3, 1.3), 3.3, y + 0.2, z, c.horn, nil, 0, 0, 0.1) XB(V(1.1, 2.2, 1.1), 4.7, y + 1.2, z, c.horn, nil, 0, 0, -0.15) B(V(0.7, 1.3, 0.7), 4.8, y + 2.7, z, c.accent, c.neonTip and N or nil, 0, 0, 0.1) end,
	goat = function(c, y, z) for i = 0, 3 do XB(V(1.1 - i * 0.14, 1.7, 1.1 - i * 0.14), 1.2 + i * 0.28, y + 1 + i * 1.3, z - 0.4 - i * i * 0.28, i % 2 == 0 and c.horn or c.horn:Lerp(BK, 0.2), nil, -0.25 - i * 0.18, 0, -0.18) end end,
	antler = function(c, y, z) XB(V(0.95, 3.2, 0.95), 1.5, y + 1.6, z - 0.4, c.horn, c.hornMat, -0.1, 0, -0.35) XB(V(0.85, 3, 0.85), 2.9, y + 4, z - 0.6, c.horn, c.hornMat, -0.1, 0, -0.6) XB(V(0.75, 2.8, 0.75), 2.4, y + 5.6, z - 0.6, c.horn, c.hornMat, 0, 0, 0.18) XB(V(0.7, 2.3, 0.7), 4.6, y + 6, z - 0.6, c.horn, c.hornMat, 0, 0, -0.18) XB(V(0.6, 1.5, 0.6), 2, y + 3.2, z + 0.3, c.horn, c.hornMat, 0.6, 0, -0.3) for _, q in { { 2.2, 7.2 }, { 4.8, 7.3 }, { 2.1, 4.1 } } do B(V(0.75, 0.75, 0.75), q[1], y + q[2], z - 0.6 + (q[2] < 5 and 1.3 or 0), c.accent, N, 0.6, 0.6, 0) end end,
	moose = function(c, y, z) XB(V(2.4, 1, 1), 2.4, y + 1, z - 0.4, c.horn, c.hornMat, 0, 0, 0.3) XB(V(3.4, 3.2, 0.9), 5, y + 3, z - 0.4, c.horn, c.hornMat, 0, 0.2, 0.25) for i = 0, 3 do XB(V(0.8, 1.7, 0.8), 3.7 + i * 1.05, y + 5 + i * 0.25, z - 0.4, c.horn, c.hornMat, 0, 0, 0.3 - i * 0.22) end end,
	unicorn = function(c, y, z) for i = 0, 4 do P(V(1.15 - i * 0.2, 1.15, 1.15 - i * 0.2), 0, y + 0.8 + i * 1.02, z + 1.5 + i * 0.42, i % 2 == 0 and c.accent or WH, N, 0.38, i * 0.5, 0) end end,
	rhino = function(c, y, z) X(V(1.9, 2.2, 1.9), 0, y - 3.2, z + 5.2, c.horn, nil, 0.35) crystal(0, y - 2.6, z + 5.6, 4.2, 1.35, c.accent, 0.35) crystal(0, y - 0.9, z + 2.9, 2.2, 1.1, c.accent, 0.2) end,
	tusk = function(c, y, z) local q = base for _, s in { -1, 1 } do base = q * CF(s * 1.9, y - 4.4, z + 3) * A(2.5, 0, s * 0.12) for i = 0, 4 do X(V(1.1 - i * 0.16, 1.6, 1.1 - i * 0.16), 0, 0.6, 0, c.horn) base = base * CF(0, 1.15, 0) * A(-0.42, 0, 0) end end base = q end,
	none = function() end,
}
local BACK = {
	rocks = function(c, y, l) for i = 0, 5 do X(V(2 + i % 3 * 0.5, 1.3 + i % 2 * 0.7, 1.9), (i % 2 * 2 - 1) * 1.15, y + 0.4 + i % 3 * 0.25, 2.4 - i * l / 6.2, c.rock:Lerp(BK, i % 3 * 0.12), SL, i * 0.3, i * 0.7, 0.2) end end,
	spikes = function(c, y, l) for r = 0, 4 do for k = -1, 1 do local h = 2.6 - abs(k) * 0.5 + r % 2 * 0.4 X(V(0.95, h * 0.6, 0.95), k * 1.7, y + h * 0.2, 2.6 - r * l / 5, c.dark, nil, -0.5, 0, -k * 0.35) P(V(0.6, h * 0.55, 0.6), k * 1.95, y + h * 0.68, 2.2 - r * l / 5, c.accent, c.neonTip and N or nil, -0.5, 0, -k * 0.35) end end end,
	crystals = function(c, y, l) for i = 0, 6 do crystal((i % 3 - 1) * 1.7, y - 0.3, 2.4 - i * l / 7, 2.4 + (i * 5 % 4) * 0.75, 1.15, i % 2 == 0 and c.accent or c.accent2, -0.25, -(i % 3 - 1) * 0.4) end end,
	shell = function(c, y, l) X(V(8, 1.4, l + 1.4), 0, y - 1.4, -1, c.dark, SL) for r = 0, 2 do local w = 7.4 - r * 1.9 for i = -1, 1 do for k = -1, 1 do if r < 2 or (i == 0 and k == 0) then X(V(w / 3 + 0.1, 1.5, (l - r * 2) / 3), i * w / 3, y - 0.4 + r * 1.15 - (abs(i) + abs(k)) * 0.2, -1 + k * (l - r * 2) / 3, (i + k + r) % 2 == 0 and c.rock or c.rock:Lerp(WH, 0.18), SL, 0, 0, -i * 0.16) end end end end for i = -1, 1 do P(V(6.6, 0.3, 0.35), 0, y + 0.35, -1 + i * 2.6, c.accent, N) end end,
	plates = function(c, y, l) for i = 0, 5 do X(V(6.6 - abs(i - 2) * 0.35, 1.5, l / 5.4), 0, y + 0.1 + (i % 2) * 0.18, 3 - i * l / 5.2, i % 2 == 0 and c.rock or c.rock:Lerp(WH, 0.15), SL, 0.22) B(V(0.4, 2.8, l / 6.4), 3.2, y - 1.3, 3 - i * l / 5.2, i % 2 == 0 and c.rock:Lerp(BK, 0.15) or c.rock, SL) if i < 5 then P(V(6.1, 0.3, 0.3), 0, y + 0.85, 2.2 - i * l / 5.2, c.accent, N) end end end,
	wool = function(c, y, l) for r = 0, 2 do for i = 0, 4 do for k = -1, 1 do if r > 0 or k ~= 0 then X(V(2.5, 2.3, 2.3), k * (2.7 - r * 0.15), y - 3.4 + r * 1.9 + (i % 2) * 0.35, 2.7 - i * l / 4.4, (i + k + r) % 2 == 0 and c.light or c.light:Lerp(c.main, 0.25), nil, 0.1 * i, 0.3 * k, 0) end end end end end,
	leaves = function(c, y, l) for i = 0, 6 do leaf(base * CF((i % 3 - 1) * 1.8, y + 0.3, 2.6 - i * l / 7) * A(0, i, 0), 1.25, c.accent) end end,
	mushrooms = function(c, y, l) for i, q in { { 0, 0, 1.5 }, { 1.7, -3.4, 1.1 }, { -1.8, -2.2, 1.2 }, { 0.6, -5.4, 0.8 } } do local s = q[3] P(V(1, 1.8, 1) * s, q[1], y + 0.7 * s, q[2] + 0.8, WH) X(V(3, 1.1, 3) * s, q[1], y + 1.9 * s, q[2] + 0.8, c.accent) X(V(1.9, 0.7, 1.9) * s, q[1], y + 2.7 * s, q[2] + 0.8, c.accent) for j = 0, 3 do P(V(0.55, 0.3, 0.55) * s, q[1] + cos(j * 1.6) * s, y + 2.5 * s, q[2] + 0.8 + sin(j * 1.6) * s, WH, N) end end end,
	flames = function(c, y, l) for i = 0, 5 do flame(0, y - 0.2, 3 - i * l / 5.4, 3.2 - abs(i - 1.5) * 0.45, 1.5, -0.55, 0, c.fire1, c.fire2) end end,
	bolts = function(c, y, l) for i = 0, 2 do local z = 2 - i * 3 P(V(0.8, 1.9, 0.8), -0.25, y + 0.7, z, c.accent, N, -0.2, 0, -0.45) P(V(0.8, 1.9, 0.8), 0.25, y + 2, z - 0.3, c.accent, N, -0.2, 0, 0.35) P(V(0.5, 1.4, 0.5), -0.1, y + 3.2, z - 0.6, WH, N, -0.2, 0, -0.45) end end,
	clouds = function(c, y, l) for i = 0, 5 do X(V(2.8, 1.9, 2.6), (i % 2 * 2 - 1) * 1.4, y + 0.3 + i % 3 * 0.35, 2.6 - i * l / 5.6, i % 2 == 0 and WH or rgb(214, 226, 244), nil, 0, i * 0.4, 0) end end,
	quills = function(c, y, l) for r = 0, 5 do for k = -2, 2 do local cc = (r + k) % 2 == 0 and c.dark or c.mid T(k * 1.35, y - abs(k) * 0.75 - 0.2, 2.8 - r * l / 6, 0.9, 3.1, cc, pi - 0.75, 0, k * 0.42, 0.7) P(V(0.4, 0.6, 0.4), k * 2.25, y + 2 - abs(k) * 1.1, 0.7 - r * l / 6, c.accent, c.neonTip and N or nil) end end end,
	runes = function(c, y, l) for i = 0, 3 do X(V(5.9, 0.8, 1.2), 0, y + 0.1, 2.4 - i * 2.3, GD, MT) P(V(1.1, 0.5, 0.7), 0, y + 0.55, 2.4 - i * 2.3, c.accent, N, 0, 0.785, 0) B(V(0.4, 2.6, 1.1), 2.95, y - 1.3, 2.4 - i * 2.3, GD, MT) end end,
	stars = function(c, y, l) for i = 0, 9 do local a = i * 2.4 P(V(0.65, 0.65, 0.4), cos(a) * 2.4, y + 0.15, 2.6 - i * l / 10, i % 3 == 0 and WH or c.accent, N, 1.571, 0, 0.785) B(V(0.4, 0.55, 0.55), 2.8, y - 1 - (i * 7 % 5) * 0.55, 2.8 - i * l / 10, i % 2 == 0 and WH or c.accent, N, 0.785) end end,
	sail = function(c, y, l) for i = 0, 6 do local h = 3.8 - abs(i - 2.5) * 0.7 P(V(0.6, h, 1.35), 0, y + h * 0.45, 3 - i * 1.25, i % 2 == 0 and c.accent or c.mid, nil, -0.2) P(V(0.4, 0.7, 0.9), 0, y + h * 0.95, 2.9 - i * 1.25, WH, N, -0.2) end end,
	bones = function(c, y, l) for i = 0, 4 do X(V(1.2, 1, 1.1), 0, y + 0.3, 2.6 - i * l / 5, c.light) B(V(0.45, 3.2, 0.7), 2.9, y - 1.6, 2.6 - i * l / 5, c.light, nil, 0, 0, 0.08) P(V(0.6, 1.5, 0.6), 0, y + 1.2, 2.4 - i * l / 5, c.light, nil, -0.5) end end,
	none = function() end,
}
-- the sign of each egg, on the forehead or chest, so its pets look like one family
local function corona(y, z, r, col, col2) for i = 0, 11 do local a = i * pi / 6 P(V(0.8, i % 2 == 0 and 2 or 1.3, 0.6), cos(a) * r, y + sin(a) * r, z, i % 2 == 0 and col or col2, N, 0, 0, a - pi / 2) end end
local SIGN = {
	halo = function(c, y, z) corona(y - 1.5, z - 2.6, 5.6, c.accent, c.accent2) end,
	moon = function(c, y, z) for i = -3, 3 do X(V(1.15 - abs(i) * 0.16, 1.15, 0.7), sin(i * 0.42) * 2, y + 3.1 - cos(i * 0.42) * 2, z + 0.4, c.accent, N, 0, 0, i * 0.42) end end,
	crown = function(c, y, z) X(V(4, 0.9, 3), 0, y + 0.5, z, GD, MT) for i = -1, 1 do X(V(0.8, 1.9 - abs(i) * 0.4, 0.8), i * 1.45, y + 1.6, z + 1, GD, MT, 0, 0, -i * 0.15) end P(V(0.9, 0.9, 0.5), 0, y + 0.6, z + 1.6, c.accent, N, 0, 0, 0.785) end,
	gem = function(c, y, z) gem(0, y - 0.9, z + 2.5, 1.1, c.accent) end,
	ring = function(c, y, z) for i = 0, 9 do local a = i * pi / 5 P(V(2.2, 0.5, 0.6), cos(a) * 3.3, y + 2.2, z - 0.4 + sin(a) * 3.3, c.accent, N, 0, -a + pi / 2, 0) end end,
	flower = function(c, y, z) for j = 0, 4 do P(V(1.1, 1.1, 0.5), 2 + cos(j * 1.257) * 0.85, y + 0.4 + sin(j * 1.257) * 0.85, z + 2, c.accent, nil, 0, 0, j) end P(V(0.8, 0.8, 0.6), 2, y + 0.4, z + 2.2, GD, N) end,
	candle = function(c, y, z) X(V(1.5, 2, 1.5), 0, y + 1.3, z, WH) P(V(1.9, 0.5, 1.9), 0, y + 0.4, z, GD, MT) flame(0, y + 2.4, z, 1.9, 0.8) end,
	none = function() end,
}

------------------------------------------------------------------------------------------
-- Body plans
------------------------------------------------------------------------------------------
local function legFeet(o, c, x, y, z, w)
	local f = o.legs or "paw"
	XB(V(w, y + 0.8, w), x, y / 2 + 0.7, z, c.main)
	if f == "paw" then
		XB(V(w + 0.4, 1.7, w + 0.9), x, 0.85, z + 0.35, c.sock)
		if detail == 2 then for j = -1, 1 do B(V(0.45, 0.55, 0.5), x + j * 0.68, 0.32, z + w / 2 + 0.75, c.claw) end end
	elseif f == "hoof" then
		XB(V(w + 0.3, 1.5, w + 0.3), x, 0.75, z + 0.1, c.dark)
		B(V(w + 0.15, 0.7, w + 0.15), x, 1.9, z, c.light)
	elseif f == "stub" then
		XB(V(w + 0.9, 1.5, w + 0.9), x, 0.75, z + 0.1, c.sock)
		for j = -1, 1 do B(V(0.65, 0.7, 0.5), x + j * 0.85, 0.4, z + w / 2 + 0.5, c.claw) end
	end
end
-- friendly pets have no angry eyebrows
local function brow(c, o) if o.cute then return nil end return c.dark end
local PLAN = {}
function PLAN.quad(c, o)
	local w, h, l, leg = o.w or 5.4, o.h or 4.8, o.l or 8.4, o.leg or 3.2
	local by, top = leg + h / 2, leg + h
	local hs, neck = o.head or 1, o.neck or 0
	limb("Body", 0, leg, 0)
	X(V(w, h, l), 0, by, -1.2, c.main)
	X(V(w + 0.5, h - 0.4, 4.2), 0, by + 0.3, 1.5, c.mid)
	X(V(w - 1.1, 1.2, l - 1), 0, leg + 0.05, -1.2, c.light)
	if not o.bare then
		for r = 0, (o.mane and 4 or 3) do for k = -1, 1 do T(k * 1.35 + (r % 2) * 0.45 - 0.22, top + 0.1 - r * 1.08, 3.5 + (k == 0 and 0.4 or 0) - r * 0.08, 1.6, 2.2, r % 2 == 0 and c.light or c.light:Lerp(WH, 0.5), -0.2, 0, k * 0.15) end end
		TB(w / 2, top - 0.3, 3, 1.5, 2.6, c.mid, -0.18, 0.5, 0.2)
	else
		X(V(w - 1, h - 1.4, 1), 0, by - 0.1, 3.5, c.light)
	end
	local lx = w / 2 - 0.85
	if o.legs == "flipper" then
		XB(V(4.4, 1, 2.6), w / 2 + 1.3, 1.1, 1.7, c.dark, nil, 0, -0.35, -0.25) XB(V(1.7, 0.8, 2), w / 2 + 3.6, 0.5, 2.1, c.dark, nil, 0, -0.35, -0.2)
	else
		for _, z in { 1.8, -l / 2 + 0.1 } do legFeet(o, c, lx, leg, z, o.legW or 2.1) if not o.bare then TB(w / 2 + 0.05, leg + 0.2, z, 1.2, 1.8, c.mid, 0, 1.571, 0) end end
		XB(V(2.3, h * 0.72, 3.5), w / 2 - 0.55, by - 0.4, -l / 2 + 0.2, c.mid)
	end
	;(BACK[o.back or "none"])(c, top, l)
	if o.pattern == "stripes" then for i = 0, 4 do P(V(w + 0.1 - i * 0.05, 0.4, 0.95), 0, top + 0.1, 2.4 - i * 1.75, c.dark) B(V(0.4, 2.2 - i % 2 * 0.6, 0.85), w / 2 + 0.1, top - 1.2, 2.4 - i * 1.75, c.dark) end
	elseif o.pattern == "spots" then for i = 0, 11 do local s = i % 2 * 2 - 1 local z = 2.6 - (i // 2) * 1.6 P(V(0.4, 1.05, 1.05), s * (w / 2 + 0.12), by - 0.9 + (i * 5 % 4) * 0.75, z, c.dark) if detail == 2 then P(V(0.45, 0.5, 0.5), s * (w / 2 + 0.14), by - 0.9 + (i * 5 % 4) * 0.75, z, c.mid) end P(V(1, 0.4, 1), s * (0.7 + i % 3 * 0.5), top + 0.1, z - 0.6, c.dark) end
	elseif o.pattern == "patches" then X(V(w + 0.3, h * 0.55, 2.8), 0, by + 0.9, -2.6, c.dark) XB(V(0.6, 1.9, 2), w / 2 + 0.05, by - 0.3, 1.3, c.dark)
	elseif o.pattern == "cracks" then for i = 0, 4 do B(V(0.4, 0.45, 2), w / 2 + 0.12, by - 1.2 + i % 3 * 1.1, 2 - i * 1.6, c.accent, N, i * 0.9 - 1) P(V(2, 0.4, 0.4), (i % 2 * 2 - 1), top + 0.1, 2 - i * 1.6, c.accent, N, 0, i, 0) end end
	if o.saddle then X(V(w + 0.7, 0.9, 3.4), 0, top + 0.2, -1, c.accent) B(V(0.5, h * 0.7, 3), w / 2 + 0.25, by + 0.4, -1, c.accent) B(V(0.55, 0.5, 3.2), w / 2 + 0.3, by - 1, -1, GD, MT) end

	-- tail
	local tz, tail = -l / 2 - 1.1, o.tail or "thin"
	limb("Tail", 0, top - 1.2, tz + 0.4)
	if tail == "fluff" then for i = 0, 5 do local t = i / 5 local tw = ({ 2.1, 3, 3.9, 4.2, 3.6, 2.3 })[i + 1] X(V(tw, 2.7, tw), t * t * 3.4, top - 1.4 + t * 8, tz - 0.6 - sin(t * 2.7) * 3, i >= 4 and c.light or i % 2 == 0 and c.main or c.mid, nil, 0.2, i * 0.1, -0.35) if i > 0 and i < 5 then T(t * t * 3.4 - tw * 0.4, top - 0.6 + t * 8, tz - 0.4 - sin(t * 2.7) * 3 + tw * 0.4, 1.3, 2.1, c.mid, -0.3, -0.3, -0.4) end end
	elseif tail == "thin" then for i = 0, 4 do local t = i / 4 X(V(1.5 - t * 0.4, 2.1, 1.5 - t * 0.4), 0, top - 1.6 + t * 5.4, tz - 0.2 - sin(t * 2.4) * 2.6, i == 4 and c.dark or c.main, nil, -0.5 + t * 0.7) end
	elseif tail == "stub" then X(V(2.3, 2.2, 2), 0, top - 0.7, tz, c.light) X(V(1.4, 1.4, 1.2), 0, top + 0.2, tz - 1, c.light)
	elseif tail == "horse" then for i = 0, 4 do T((i - 2) * 0.55, top - 0.2, tz - 0.3 - i % 2 * 0.4, 1.3, 6.4 - i % 2, i % 2 == 0 and c.hair or c.hair:Lerp(WH, 0.25), 0.35 + i % 2 * 0.12, 0, (i - 2) * 0.12, 0.9, c.hairMat) end
	elseif tail == "lion" then for i = 0, 3 do X(V(1.1, 2.2, 1.1), 0, top - 1.4 + i * 1.7, tz - 0.3 - sin(i * 0.8) * 2, c.main, nil, -0.3) end X(V(2.3, 2.4, 2.3), 0, top + 5, tz - 1.6, c.hair, c.hairMat) T(0, top + 5.4, tz - 1.6, 1.3, 2.6, c.hair, pi, 0, 0, 1, c.hairMat)
	elseif tail == "flame" then for i = 0, 2 do X(V(1.4, 2, 1.4), 0, top - 1.4 + i * 1.6, tz - 0.3 - i * 0.7, c.main, nil, -0.4) end flame(0, top + 2.6, tz - 1.8, 4.4, 2.2, -0.1, 0, c.fire1, c.fire2)
	elseif tail == "club" then for i = 0, 3 do X(V(2.2 - i * 0.3, 1.7 - i * 0.15, 2.3), 0, leg + 1.6 - i * 0.2, tz - i * 1.9, c.main) end crystal(0, leg + 0.6, tz - 7, 2.6, 1.5, c.accent, -1.1)
	elseif tail == "fin" then X(V(1.8, 1.8, 2.6), 0, leg + 0.9, tz - 0.6, c.main) XB(V(3, 0.7, 2.6), 1.6, leg + 0.4, tz - 2.8, c.dark, nil, 0, 0.5, 0)
	end

	-- head
	local hy, hz = top + neck + 2.2 * hs + (o.low or 0), 3.3 + (o.fwd or 0)
	limb("Head", 0, top + neck * 0.5 - 0.3, 2.6)
	X(V(3.8, 3.2 + neck, 3.2), 0, top + neck / 2 - 0.2, 2.3, c.main, nil, 0.22)
	local q = base
	base = base * CF(0, hy, hz) * CF(0, 0, 0)
	local hw = (o.hw or 6.4) * hs
	X(V(hw, 5.2 * hs, 4.9 * hs), 0, 0, 0, c.main)
	X(V(hw - 1, 1.2, 4.4 * hs), 0, 2.5 * hs, 0, c.mid)
	local fz = 2.45 * hs
	if o.mask then X(V(hw - 0.6, 2.2, 0.8), 0, 0.5, fz - 0.05, c.dark) end
	if o.face then X(V(hw - 1.4, 4.2 * hs, 0.7), 0, -0.2, fz, c.light) end
	local sn = o.snout or "short"
	if sn == "short" then X(V(3.2, 2.2, 2), 0, -1.25, fz + 0.6, c.light) X(V(1.4, 1, 0.8), 0, -0.4, fz + 1.6, c.nose) P(V(0.3, 0.6, 0.3), 0, -1.2, fz + 1.62, c.dark) B(V(0.95, 0.3, 0.3), 0.5, -1.6, fz + 1.6, c.dark, nil, 0, 0, -0.25)
	elseif sn == "long" then X(V(3, 2.4, 3.6), 0, -1.1, fz + 1.4, c.main) X(V(2.7, 1.3, 3.4), 0, -1.9, fz + 1.4, c.light) X(V(1.4, 1.1, 0.8), 0, -0.3, fz + 3.2, c.nose) B(V(0.35, 0.35, 0.3), 1.2, -1.1, fz + 3.1, c.dark)
	elseif sn == "pig" then X(V(3, 2.2, 1.7), 0, -0.9, fz + 0.6, c.pink) B(V(0.55, 0.9, 0.3), 0.65, -0.9, fz + 1.45, c.dark)
	elseif sn == "cow" then X(V(4.6, 2.5, 2.4), 0, -1.35, fz + 0.8, c.light) B(V(0.7, 0.55, 0.3), 1.1, -0.9, fz + 2, c.dark) B(V(1.1, 0.3, 0.3), 0.55, -2.1, fz + 2, c.dark, nil, 0, 0, -0.15)
	elseif sn == "trunk" then for i = 0, 5 do X(V(2.5 - i * 0.2, 1.9, 2.3 - i * 0.18), 0, -0.9 - i * 1.35 + (i > 3 and (i - 3) * 0.7 or 0), fz + 0.8 + (i > 3 and (i - 3) * 1.2 or i * 0.2), i % 2 == 0 and c.main or c.mid, nil, i > 3 and -0.6 or 0) end
	elseif sn == "croc" then X(V(3.8, 1.5, 6.4), 0, -0.6, fz + 2.8, c.main) X(V(3.5, 1.1, 6), 0, -1.9, fz + 2.6, c.light) for i = 0, 3 do B(V(0.45, 0.8, 0.45), 1.75, -1.3, fz + 1 + i * 1.4, WH) end B(V(0.7, 0.6, 0.7), 0.9, 0.3, fz + 5.4, c.dark) end
	eyes(o.ex or 1.75 * hs, (o.ey or 0.65) * hs, fz + ((o.face or o.mask) and 0.36 or -0.05), c.eye, (o.es or 1.1) * hs, brow(c, o))
	if o.fangs then B(V(0.5, 1.3, 0.45), 0.95, -2.7, fz + 1.2, WH) end
	if o.blush then B(V(1.2, 0.5, 0.3), 2.6, -1.1, fz - 0.05, rgb(255, 150, 140)) end
	if o.whiskers then for _, s in { -1, 1 } do for i = 0, 1 do P(V(2.4, 0.2, 0.2), s * 2.7, -1.2 - i * 0.6, fz + 1, WH, nil, 0, s * 0.3, s * (0.12 - i * 0.24)) end end end
	if o.cheeks ~= false then for i = 0, 2 do TB(hw / 2 - 0.05 + i * 0.22, 0.6 - i * 1.15, 1 - i * 0.35, 1.7, 2.4, i % 2 == 0 and c.light or c.light:Lerp(WH, 0.5), 0, 0.4, 0.5 - i * 0.1, 0.7) end end
	if o.mane then for i = 0, 12 do local a = -0.35 + i * (pi + 0.7) / 12 T(cos(a) * (hw / 2 + 0.2), sin(a) * 3 * hs, -0.7, 2.1, 3.6, i % 2 == 0 and c.hair or c.hair:Lerp(c.accent, 0.4), 0, 0, a + pi / 2, 1.3, c.hairMat) T(cos(a) * (hw / 2 - 0.3), sin(a) * 2.7 * hs, 0.7, 1.7, 2.7, c.hair:Lerp(WH, 0.2), 0, 0, a + pi / 2, 1, c.hairMat) end end
	if o.crest then for i = 0, 4 do X(V(1.4, 2.4 - i * 0.15, 1.6), 0, 2.9 * hs - i * 1.5, 0.6 - i * 1.05, i % 2 == 0 and c.hair or c.hair:Lerp(WH, 0.25), c.hairMat, -0.5 - i * 0.15) end T(0, 3.2 * hs, fz - 0.1, 1.5, 2.3, c.hair, -0.25, 0, 0.2, 0.6, c.hairMat) end
	if o.fringe ~= false and not o.crest and not o.bare then for i = -1, 1 do T(i * 0.85, 3 * hs, fz - 0.15, 1, 1.7, c.mid, -0.35, 0, i * 0.35) end end
	if o.pattern == "stripes" then for i = -1, 1 do P(V(0.7, 1.5, 0.4), i * 1.15, 2.1 * hs, fz, c.dark, nil, -0.2, 0, -i * 0.25) end end
	;(EARS[o.ears or "pointy"])(c, 2.4 * hs, -0.3)
	;(HORNS[o.horns or "none"])(c, 2.5 * hs, -0.2)
	;(SIGN[o.sign or "none"])(c, 2.8 * hs, 0)
	base = q
	if o.collar then X(V(5.6, 0.9, 3.9), 0, top + 0.2, 2.6, c.accent, nil, 0.2) gem(0, top - 0.6, 4.9, 1, c.accent2) end
end
function PLAN.bird(c, o)
	local leg, w, neck, hs = o.leg or 2.4, o.w or 5.2, o.neck or 1, o.head or 1
	local by = leg + 2.8
	limb("Body", 0, leg, 0)
	X(V(w, 5.4, 6.6), 0, by, -0.5, c.main, nil, -0.12)
	X(V(w - 0.6, 4.6, 1.9), 0, by, 2.6, c.light)
	for r = 0, 3 do for k = -1, 1 do T(k * 1.35 + (r % 2) * 0.45 - 0.2, by + 2.4 - r * 1.1, 3.4 + (k == 0 and 0.35 or 0), 1.4, 2, r % 2 == 0 and c.light or c.light:Lerp(c.accent, 0.3), -0.2, 0, k * 0.12) end end
	XB(V(2, 1.8, 2.2), 1.35, leg + 0.2, -0.2, c.mid) XB(V(0.95, leg + 0.4, 0.95), 1.35, leg / 2 + 0.1, 0, c.beak)
	if o.web then B(V(2.4, 0.5, 2.8), 1.35, 0.27, 0.9, c.beak) else for k = -1, 1 do B(V(0.6, 0.6, 2.1), 1.35 + k * 0.7, 0.32, 1, c.beak, nil, 0, k * 0.35, 0) B(V(0.45, 0.45, 0.7), 1.35 + k * 1.02, 0.3, 2.1, BK, nil, 0, k * 0.35, 0) end end
	;(BACK[o.back or "none"])(c, by + 2.6, 5.6)
	-- wings
	for _, s in { -1, 1 } do
		limb(s < 0 and "WingL" or "WingR", s * (w / 2), by + 1.9, 0.4)
		local q = base
		base = base * CF(s * (w / 2 + 0.5), by + 2, 0.2) * A(0.15, s * -0.12, s * (o.spread or 0.4))
		if o.bat then X(V(1, 1, 5.4), 0, 0, -0.6, c.dark) for i = 0, 3 do X(V(0.6, 5.4 - i * 0.6, 0.7), s * 0.2, -2.6, 1.6 - i * 1.7, c.dark, nil, 0.1 * i) P(V(0.35, 4.6 - i * 0.6, 1.6), s * 0.2, -2.1, 0.8 - i * 1.7, c.accent) end
		else X(V(1.4, 2.8, 4.4), 0, -1, -0.6, c.dark) for i = 0, 4 do T(s * 0.35, -0.5 - i * 0.1, 1.4 - i * 1.15, 1.35, (o.wing or 4.4) - i * 0.25, ({ c.accent, c.mid, c.main, c.main, c.dark })[i + 1], 0, 1.571, s * (0.12 + i * 0.05), 0.6) T(s * 0.75, 0.1, 1.2 - i * 1.1, 1.2, 2.3, i % 2 == 0 and c.light or c.mid, 0, 1.571, s * 0.1, 0.55) end end
		base = q
	end
	-- tail
	limb("Tail", 0, by + 0.6, -3.4)
	if o.tail == "fan" then for i = -4, 4 do local q = base local a = abs(i) base = base * CF(i * 0.4, by, -3.2) * A(-0.5, 0, -i * 0.28) X(V(1.4, 5, 0.7), 0, 2.4, 0, c.dark) X(V(1.6, 3.6, 0.7), 0, 6, 0.3, i % 2 == 0 and c.main or c.mid, nil, 0.15) X(V(1.9, 1.9, 0.7), 0, 8.4 - a * 0.1, 0.8, c.accent, nil, 0.2) P(V(1, 1, 0.8), 0, 8.4 - a * 0.1, 1, c.accent2, N, 0.2, 0, 0.785) base = q end
	elseif o.tail == "flame" then for i = -2, 2 do flame(i * 0.9, by + 0.4, -3.6, 6.4 - abs(i) * 0.8, 1.6, -0.9, -i * 0.25, c.fire1, c.fire2) end
	elseif o.tail == "long" then for i = -1, 1 do T(i * 0.9, by + 0.8, -3.4, 1.4, 6.5 - abs(i), i == 0 and c.accent or c.dark, 1.15, i * 0.2, 0, 0.6) end
	else for i = -1, 1 do T(i * 1.1, by + 0.9, -3.3, 1.5, 3.6, i == 0 and c.main or c.dark, 1.75, i * 0.3, 0, 0.6) end end
	-- neck and head
	local ny = by + 2.6
	limb("Head", 0, ny, 1.4)
	for i = 0, math.max(0, math.floor(neck)) do X(V(2.9 - math.min(neck, 5) * 0.16, 2.2, 2.7 - math.min(neck, 5) * 0.14), 0, ny + 0.3 + i * 1.5, 1.6 + sin(i * 0.6) * (neck > 2 and 0.7 or 0), i % 2 == 0 and c.main or c.mid) end
	if neck <= 2 then for i = -2, 2 do T(i * 0.95, ny + 0.9 + neck, 3.1, 1.15, 2.3, i % 2 == 0 and c.accent or c.light, -0.2, 0, i * 0.12) end end
	local q = base
	base = base * CF(0, ny + 1.4 + neck * 1.45, 2.1)
	X(V(4.4, 4, 4.2) * hs, 0, 1, 0, c.head) X(V(3.6, 0.9, 3.6) * hs, 0, 3 * hs, 0, c.head:Lerp(WH, 0.12))
	local fz = 2.1 * hs
	local bk = o.beak or "short"
	if bk == "short" then X(V(1.6, 1.1, 2), 0, 0.7, fz + 0.7, c.beak) X(V(1.3, 0.7, 1.4), 0, -0.05, fz + 0.5, c.beak:Lerp(BK, 0.2))
	elseif bk == "long" then X(V(1.2, 1, 4.6), 0, 0.6, fz + 2, c.beak) P(V(0.6, 0.6, 1.3), 0, 0.5, fz + 4.8, c.beak:Lerp(BK, 0.5))
	elseif bk == "curve" then for i = 0, 4 do X(V(1.25 - i * 0.13, 1.1 - i * 0.1, 1.5), 0, 0.7 - i * i * 0.17, fz + 0.5 + i * 1.05, c.beak, nil, i * 0.2) end
	elseif bk == "hook" then X(V(1.8, 1.5, 1.7), 0, 0.7, fz + 0.6, c.beak) X(V(1, 1.7, 0.9), 0, 0, fz + 1.5, c.beak:Lerp(BK, 0.35), nil, -0.2)
	elseif bk == "duck" then X(V(2.7, 0.8, 2.6), 0, 0.5, fz + 1, c.beak) X(V(2.4, 0.5, 2.2), 0, -0.1, fz + 0.9, c.beak:Lerp(BK, 0.2))
	elseif bk == "pouch" then X(V(1.9, 0.9, 5.6), 0, 0.9, fz + 2.4, c.beak) X(V(1.8, 2, 4.4), 0, -0.5, fz + 1.9, c.beak:Lerp(c.accent, 0.5), nil, 0.1) end
	eyes(1.35 * hs, 1.6 * hs, fz - 0.05, c.eye, (o.es or 1) * hs, brow(c, o))
	if o.crest == "comb" then for i = 0, 3 do X(V(0.9, 2.1 - abs(i - 1) * 0.35, 1.2), 0, 3.6 * hs, 1.4 - i * 1, c.accent) end B(V(0.7, 1.5, 0.6), 0.5, -1, fz + 0.4, c.accent)
	elseif o.crest == "plume" then for i = -1, 1 do local q2 = base base = base * CF(i * 0.5, 3.1 * hs, -0.6) * A(-0.5, 0, -i * 0.35) X(V(0.5, 3, 0.5), 0, 1.5, 0, c.dark) P(V(1.1, 1.1, 0.6), 0, 3.4, 0, c.accent, N, 0, 0, 0.785) base = q2 end
	elseif o.crest == "flame" then for i = 0, 3 do flame(0, 2.8 * hs, 1.2 - i * 0.95, 3.6 - i * 0.5, 1.3, -0.3 - i * 0.2, 0, c.fire1, c.fire2) end
	elseif o.crest == "spike" then for i = 0, 3 do T(0, 3 * hs - i * 0.5, 0.9 - i * 0.9, 1.4, 2.8, i % 2 == 0 and c.accent or c.dark, pi - 0.9, 0, 0, 0.7) end
	elseif o.crest == "ears" then XB(V(1.7, 3, 1), 1.5, 4 * hs, -0.2, c.main, nil, 0, 0, -0.22) B(V(0.9, 2.2, 0.4), 1.5, 4 * hs, 0.35, c.pink, nil, 0, 0, -0.22) end
	;(SIGN[o.sign or "none"])(c, 3.75 * hs, -0.2)
	base = q
end
function PLAN.lizard(c, o)
	local w, l = o.w or 5, o.l or 9
	limb("Body", 0, 1.8, 0)
	X(V(w, 3.4, l), 0, 3.1, -1, c.main) X(V(w - 1, 1, l - 0.6), 0, 1.5, -1, c.light) X(V(w + 0.5, 3, 3.6), 0, 3.2, 1.8, c.mid)
	for _, z in { 2.2, -3.8 } do XB(V(2.4, 1.6, 1.7), w / 2 + 0.7, 2, z, c.main, nil, 0, 0, 0.35) XB(V(2.2, 1, 2.6), w / 2 + 1.4, 0.5, z + 0.5, c.sock) for j = -1, 1 do B(V(0.5, 0.45, 0.9), w / 2 + 1.4 + j * 0.75, 0.3, z + 2, c.claw) end end
	;(BACK[o.back or "none"])(c, 4.8, l)
	if o.pattern == "spots" then for i = 0, 9 do P(V(1.05, 0.4, 1.05), (i % 2 * 2 - 1) * (0.8 + i % 3 * 0.5), 4.9, 2.6 - i * 0.8, i % 3 == 0 and c.accent or c.dark, i % 3 == 0 and N or nil) end elseif o.pattern == "stripes" then for i = 0, 4 do P(V(w + 0.15, 0.4, 0.9), 0, 4.85, 2.4 - i * 1.7, c.dark) B(V(0.4, 1.8, 0.9), w / 2 + 0.08, 3.6, 2.4 - i * 1.7, c.dark) end end
	limb("Tail", 0, 3, -l / 2 - 1)
	for i = 0, 5 do local t = i / 5 if o.tail == "curl" then local a = t * 4.6 X(V(1.9 - t, 1.8 - t * 0.8, 2), 0, 3 + sin(a) * (2.6 - t * 1.4) + 1, -l / 2 - 1.8 - t * 1.4 - cos(a) * 1.6 + 1.6, i % 2 == 0 and c.main or c.mid, nil, a) else X(V(3.4 - t * 2.4, 2.5 - t * 1.5, 2.3), sin(t * 3) * 1.6, 2.6 - t * 1.2, -l / 2 - 1.4 - i * 1.8, i % 2 == 0 and c.main or c.mid, nil, 0, -t * 0.7, 0) if i % 2 == 0 then P(V(0.6, 0.9, 1), sin(t * 3) * 1.6, 4 - t * 1.9, -l / 2 - 1.4 - i * 1.8, c.accent, c.neonTip and N or nil) end end end
	limb("Head", 0, 3.8, 3.2)
	local q = base
	base = base * CF(0, 5.6 + (o.up or 0), 5)
	X(V(3.4, 3, 3), 0, -1.8, -1.6, c.main, nil, 0.4) X(V(6.2, 3.8, 4.8), 0, 0, 0, c.main) X(V(5.2, 1, 4), 0, 1.9, 0, c.mid)
	if o.snout == "croc" then X(V(4.2, 1.5, 6), 0, -0.5, 4.6, c.main) X(V(3.9, 1.1, 5.6), 0, -1.7, 4.4, c.light) for i = 0, 3 do B(V(0.5, 0.9, 0.5), 1.95, -1.1, 3 + i * 1.4, WH) end B(V(0.8, 0.7, 0.8), 1, 0.5, 7, c.dark) else X(V(4.8, 2, 2.2), 0, -0.9, 2.9, c.light) B(V(0.4, 0.4, 0.3), 0.7, -0.3, 4, c.dark) P(V(3, 0.3, 0.3), 0, -1.3, 4, c.dark) end
	XB(V(2.2, 2.2, 2), 2.1, 2, 1, c.mid) eyes(2.1, 2, 2.05, c.eye, 1.15, brow(c, o))
	;(EARS[o.ears or "none"])(c, 1.6, 0)
	;(HORNS[o.horns or "none"])(c, 1.8, -0.6)
	;(SIGN[o.sign or "none"])(c, 2.6, -0.6)
	base = q
end
function PLAN.frog(c, o)
	limb("Body", 0, 0, 0)
	X(V(7.6, 5.2, 7), 0, 4, -0.6, c.main, nil, -0.18) X(V(6.4, 3.8, 1.4), 0, 3.4, 3, c.light)
	for _, s in { -1, 1 } do X(V(2.6, 3.6, 4.4), s * 4, 2.3, -1.8, c.mid) X(V(2.8, 0.9, 4), s * 4.4, 0.5, 0, c.sock) X(V(1.7, 3.2, 1.7), s * 2.8, 1.8, 2.6, c.main) X(V(2.6, 0.7, 2.2), s * 2.9, 0.4, 3.4, c.sock) end
	for i = 0, 6 do P(V(1.1, 0.7, 1.1), (i % 3 - 1) * 2.2, 6.4 + i % 2 * 0.2, 0.6 - i * 0.6, i % 2 == 0 and c.accent or c.dark, i % 2 == 0 and c.neonTip and N or nil) end
	limb("Head", 0, 6, 1)
	X(V(8.2, 3.6, 5.6), 0, 7.6, 1, c.main) X(V(7.4, 1.5, 5.2), 0, 6, 1.4, c.light) P(V(6.2, 0.35, 0.4), 0, 6.8, 3.95, c.dark) XB(V(2.7, 2.7, 2.5), 2.5, 10, 1.4, c.mid) eyes(2.5, 10.1, 2.65, c.eye, 1.3, brow(c, o)) B(V(1.4, 0.6, 0.3), 3, 7.3, 3.9, rgb(255, 150, 140))
	;(SIGN[o.sign or "none"])(c, 9.6, 0.6)
	limb("Tail", 0, 3, -4)
end
function PLAN.snake(c, o)
	limb("Body", 0, 0, 0)
	for r = 0, 2 do local rad, n = 4.6 - r * 1.05, 14 - r * 3 for i = 0, n - 1 do local a = i * 2 * pi / n + r * 0.3 X(V(2.4, 2.3 - r * 0.15, 2 * rad * 0.52), cos(a) * rad, 1.2 + r * 1.9, sin(a) * rad, (i + r) % 3 == 0 and c.accent or i % 2 == 0 and c.main or c.mid, nil, 0, -a, 0) if detail == 2 and i % 2 == 0 then P(V(0.9, 0.4, 0.9), cos(a) * rad, 2.4 + r * 1.85, sin(a) * rad, c.dark, nil, 0, 0.785 - a, 0) end end end
	;(BACK[o.back or "none"])(c, 6, 5)
	limb("Tail", 0, 1.2, -5)
	for i = 0, 3 do X(V(1.7 - i * 0.35, 1.7 - i * 0.3, 1.9), 3.7 + i * 0.35, 1.1 + i * i * 0.3, -2.7 - i * 1.25, i == 3 and c.accent or c.main, nil, -0.3 * i, -0.4, 0) end
	limb("Head", 0, 6, 0)
	for i = 0, 4 do X(V(2.7, 2.2, 2.5), 0, 6.4 + i * 1.7, -1 + sin(i * 0.75) * 1.5, i % 2 == 0 and c.main or c.mid) P(V(1.8, 1.7, 0.6), 0, 6.4 + i * 1.7, 0.4 + sin(i * 0.75) * 1.5, c.light) end
	if o.hood then for _, s in { -1, 1 } do for i = 0, 3 do X(V(2, 1.6, 0.9), s * (1.9 + (i == 1 and 0.9 or i == 2 and 0.8 or 0)), 9.2 + i * 1.5, 0, i % 2 == 0 and c.main or c.accent, nil, 0, s * -0.3, 0) end end end
	local q = base
	base = base * CF(0, 14.9, 1.4)
	X(V(4.6, 3, 5), 0, 0, 0.6, c.main) X(V(4.2, 1.2, 4.6), 0, -1.7, 0.9, c.light) X(V(3.6, 0.9, 3.6), 0, 1.6, 0.4, c.mid) B(V(0.4, 1.2, 0.4), 1.2, -2.3, 2.9, WH) P(V(0.4, 0.2, 2.2), 0, -1.4, 4, rgb(240, 60, 80)) B(V(0.3, 0.2, 0.9), 0.25, -1.4, 5.3, rgb(240, 60, 80), nil, 0, 0.5, 0) eyes(1.45, 0.4, 3.05, c.eye, 0.95, c.dark)
	;(EARS[o.ears or "none"])(c, 1.6, 0)
	;(SIGN[o.sign or "none"])(c, 1.9, 0.2)
	base = q
end
function PLAN.bug(c, o)
	local up = o.up or 0
	limb("Body", 0, 1 + up, 0)
	X(V(5, 4.4, 4), 0, 4 + up, 0.8, c.main) X(V(5.6, 5, 5.8), 0, 4.2 + up, -3.4, c.mid)
	for i = 0, 2 do P(V(5.75, 4.7 - i * 0.3, 0.9), 0, 4.2 + up, -1.7 - i * 1.7, c.dark) end
	if o.shell then XB(V(3.3, 1.8, 7.4), 1.65, 6.7 + up, -2.6, c.accent, o.shellMat, 0.12, 0, -0.18) P(V(0.4, 0.5, 7.2), 0, 7.5 + up, -2.6, c.accent2, N) for i = 0, 2 do B(V(1, 0.5, 1), 1.7, 7.7 + up, -0.6 - i * 1.9, c.accent2, N, 0, 0.785, -0.18) end end
	if o.fur then for i = -2, 2 do T(i * 1.05, 6 + up, 2.6, 1.2, 2.2, i % 2 == 0 and c.light or c.light:Lerp(WH, 0.5), -0.3, 0, i * 0.15) end end
	for _, s in { -1, 1 } do for i = 0, 2 do local z = 1.8 - i * 2 X(V(2.4, 0.7, 0.7), s * 3.3, 2.8 + up * 0.7, z, c.dark, nil, 0, s * (0.3 - i * 0.3), s * 0.5) X(V(0.7, 2.6 + up * 0.8, 0.7), s * 4.4, 1.2 + up * 0.3, z + (1 - i) * 0.4, c.dark, nil, 0, 0, s * 0.2) end end
	if o.glow then X(V(4.4, 4, 3.6), 0, 4 + up, -6.6, c.accent, N) end
	limb("Tail", 0, 4 + up, -6)
	if o.sting then for i = 0, 5 do local a = i * 0.42 X(V(2.2 - i * 0.2, 2, 2), 0, 5.4 + up + sin(a) * 6.6, -7.4 + (1 - cos(a)) * 4.6, i % 2 == 0 and c.main or c.mid, nil, a) end X(V(1.9, 2.2, 1.9), 0, 12.4 + up, -2.2, c.accent, nil, 0.5) P(V(0.8, 2.2, 0.8), 0, 11.4 + up, -0.8, c.accent2, N, 2.2) end
	if o.wings then for _, s in { -1, 1 } do limb(s < 0 and "WingL" or "WingR", s * 1.6, 6.6 + up, 0) if o.wings == "moth" then for i = 0, 2 do X(V(4.6, 0.5, 5 - i * 0.6), s * (3.2 + i * 2.3), 7.4 + up + i * 1.7, 0.4 - i * 0.3, i % 2 == 0 and c.main or c.accent, nil, 0, s * 0.15, s * 0.65) P(V(1.7, 0.4, 1.7), s * (3.2 + i * 2.3), 7.85 + up + i * 1.7, 0.5 - i * 0.3, i == 1 and WH or c.accent2, N, 0, 0.785, s * 0.65) end for i = 0, 1 do X(V(3.8, 0.45, 3.6), s * (2.9 + i * 1.8), 6.4 + up + i * 0.5, -3.4 - i * 0.9, i == 0 and c.mid or c.light, nil, 0, s * -0.3, s * 0.3) end else for i = 0, 1 do for j = 0, 2 do P(V(2.9, 0.35, 2.1 - j * 0.2), s * (2.4 + j * 2.4), 7.3 + up + j * (1.5 - i * 0.7), -0.4 - i * 2.2 - j * 0.4, j == 2 and WH or c.wingc, GL, 0, s * (0.2 + i * 0.3), s * (0.55 - i * 0.2)).Transparency = 0.25 end end end end end
	limb("Head", 0, 4.4 + up, 2.6)
	local q = base
	base = base * CF(0, 5.6 + up + (o.headUp or 0), 4)
	X(V(5.6, 4.6, 3.8), 0, 0, 0, c.head) X(V(4.6, 1, 3.4), 0, 2.2, 0, c.head:Lerp(WH, 0.12)) eyes(1.65, 0.3, 1.9, c.eye, 1.25, brow(c, o))
	P(V(1.6, 0.3, 0.3), 0, -1.5, 1.95, c.dark)
	if o.horn == "beetle" then for i = 0, 3 do X(V(1.5 - i * 0.2, 1.8, 1.4 - i * 0.2), 0, 2.4 + i * 1.35, 1.2 + i * 0.75, i == 3 and c.accent2 or c.dark, i == 3 and N or nil, 0.5) end B(V(0.7, 1.6, 0.7), 0.9, 7.4, 3.6, c.dark, nil, 0.4, 0, -0.6)
	elseif o.feelers ~= false then for _, s in { -1, 1 } do for i = 0, 2 do P(V(0.45, 1.6, 0.45), s * (1.2 + i * 0.6), 2.9 + i * 1.2, 0.8 + i * 0.6, c.dark, nil, 0.35, 0, s * -0.45) end P(V(1, 1, 1), s * 3, 6.4, 2.3, c.accent, N, 0.6, 0.6, 0) if o.wings == "moth" then for i = 0, 2 do P(V(1.4, 0.3, 0.3), s * (1.8 + i * 0.6), 3.2 + i * 1.2, 0.9 + i * 0.6, c.light) end end end end
	;(SIGN[o.sign or "none"])(c, 2.6, -0.2)
	base = q
	if o.claws then for _, s in { -1, 1 } do limb(s < 0 and "WingL" or "WingR", s * 3, 3.4 + up, 2) if o.claws == "scythe" then X(V(1.2, 1.2, 4), s * 3.4, 5 + up, 3.6, c.main, nil, -0.5) X(V(0.9, 5.2, 1.4), s * 3.6, 6.4 + up, 6, c.accent, nil, 0.35) P(V(0.5, 5, 0.5), s * 3.6, 6.2 + up, 6.9, c.accent2, N, 0.35) else X(V(1.6, 1.6, 3), s * 4, 2.8 + up, 3.4, c.main, nil, 0, s * 0.3, 0) X(V(3.4, 3.4, 3.4), s * 4.9, 3.2 + up, 5.8, c.accent) X(V(1.3, 1.6, 3.4), s * 5.8, 3.6 + up, 8.4, c.accent, nil, 0, s * -0.25, 0) X(V(1.1, 1.3, 2.8), s * 3.8, 3 + up, 8.2, c.light, nil, 0, s * 0.2, 0) end end end
end
function PLAN.ape(c, o)
	limb("Body", 0, 0, 0)
	XB(V(3, 3, 3.6), 2, 1.5, -1, c.dark) XB(V(3.2, 1.2, 4.2), 2, 0.6, -0.2, c.sock)
	X(V(8.2, 6.6, 5.6), 0, 6, -0.4, c.main, nil, 0.1) X(V(6.2, 4.6, 1), 0, 6.2, 2.5, c.light) for r = 0, 2 do for k = -1, 1 do T(k * 1.8 + r % 2 * 0.5, 9 - r * 1.3, 3, 1.9, 2.1, r % 2 == 0 and c.light or c.light:Lerp(WH, 0.3), -0.15, 0, k * 0.1) end end
	;(BACK[o.back or "none"])(c, 9.2, 4.6)
	for _, s in { -1, 1 } do limb(s < 0 and "WingL" or "WingR", s * 4.4, 8.4, 0.4) X(V(3.4, 3.4, 3.6), s * 5, 8.4, 0.4, c.mid) X(V(2.8, 5, 2.9), s * 5.6, 5, 1, c.main, nil, -0.12) X(V(3.6, 2.8, 3.8), s * 5.8, 1.6, 1.6, c.dark) for j = 0, 2 do P(V(0.9, 1.4, 0.8), s * 5.8 + (j - 1) * 1.1, 0.8, 3.6, c.sock) end if o.bands then X(V(3.4, 1, 3.4), s * 5.65, 3.6, 1.2, c.accent2, MT) P(V(1, 1, 0.6), s * 5.65, 3.6, 3, c.accent, N, 0, 0, 0.785) end end
	limb("Head", 0, 9.4, 0.8)
	local q = base
	base = base * CF(0, 11.6, 1.6)
	X(V(6.2, 5, 4.8), 0, 0, 0, c.main) X(V(5, 1.4, 4.2), 0, 2.6, 0, c.mid) X(V(5.2, 1.3, 1.2), 0, 1.6, 2.3, c.dark) X(V(4.6, 2.9, 1.8), 0, -1.1, 2.6, c.light) B(V(0.5, 0.45, 0.3), 0.55, -0.4, 3.55, c.dark) P(V(2.6, 0.3, 0.3), 0, -1.7, 3.55, c.dark) B(V(0.5, 1, 0.4), 1, -1.3, 3.55, WH) eyes(1.45, 0.65, 2.55, c.eye, 0.95, c.dark)
	XB(V(1, 1.9, 1.7), 3.4, 0, 0, c.light)
	if o.mane then for i = 0, 10 do local a = -0.2 + i * (pi + 0.4) / 10 T(cos(a) * 3.2, sin(a) * 2.8, -0.6, 2, 3.4, i % 2 == 0 and c.hair or c.hair:Lerp(WH, 0.2), 0, 0, a + pi / 2, 1.2) end end
	;(HORNS[o.horns or "none"])(c, 2.6, 0)
	;(SIGN[o.sign or "none"])(c, 3.2, 0)
	base = q
	limb("Tail", 0, 4, -3)
	if o.tail == "thin" then for i = 0, 4 do X(V(1.1, 2.1, 1.1), 0, 4 + i * 1.7, -3.8 - sin(i * 0.7) * 2, c.main, nil, -0.2) end end
end
function PLAN.octo(c, o)
	limb("Body", 0, 4, 0)
	X(V(7, 6.6, 6.4), 0, 9, 0, c.main) X(V(5.6, 1.6, 5.2), 0, 12.7, 0, c.mid) X(V(6, 2.4, 5.6), 0, 5.2, 0, c.mid) for i = 0, 5 do P(V(1.1, 0.5, 1.1), cos(i) * 2.2, 13.5, sin(i) * 2, c.accent, N) end
	eyes(1.8, 9.2, 3.2, c.eye, 1.4, nil) P(V(1.8, 0.35, 0.4), 0, 7.4, 3.2, c.dark) B(V(1.3, 0.5, 0.3), 2.8, 7.8, 3.2, rgb(255, 150, 150))
	for i = 0, 7 do limb(i % 2 == 0 and "WingL" or "WingR", 0, 4.6, 0) local a = i * pi / 4 + 0.39 local q = base base = base * CF(0, 0, 0) * A(0, a, 0) for j = 0, 4 do X(V(1.9 - j * 0.24, 1.7 - j * 0.15, 2.4), 0, 4 - j * 1.1 + (j == 4 and 1.4 or 0) + (j == 3 and 0.3 or 0), 2.6 + j * 1.7, j % 2 == 0 and c.main or c.mid, nil, j < 3 and 0.5 or -0.5) P(V(0.9, 0.5, 0.9), 0, 3.4 - j * 1.1 + (j > 2 and 0.6 or 0), 3.4 + j * 1.7, c.light) end if i % 2 == 0 then P(V(0.5, 3, 0.5), 0, 2, 9.8, GD, MT, 0.2) X(V(1.8, 0.7, 0.7), 0.6, 3.6, 10, c.accent2, MT) end base = q end
	limb("Head", 0, 12, 0)
	;(SIGN[o.sign or "crown"])(c, 13.4, 0)
	limb("Tail", 0, 4, 0)
end

------------------------------------------------------------------------------------------
-- The four pets of the standard pictures, block for block
------------------------------------------------------------------------------------------
local SPECIAL = {}
function SPECIAL.WildcrownLynx()
	local F, L, D, H, AN = rgb(200, 122, 58), rgb(246, 222, 180), rgb(84, 46, 30), rgb(226, 150, 78), rgb(124, 84, 52)
	limb("Body", 0, 3, 0)
	base = base * CF(0, 6.6, 0)
	X(V(5.8, 5.2, 9), 0, 0, -1.1, F) X(V(6.3, 4.8, 4.4), 0, 0.4, 1.7, H) X(V(4.6, 1.4, 7.8), 0, -2.4, -1, L)
	for i = 0, 3 do P(V(6 - i * 0.2, 0.4, 1), 0, 2.55 - i * 0.02, -4.4 + i * 1.75, D) B(V(0.5, 1.9 - i * 0.2, 0.9), 2.95, 1.5, -4.4 + i * 1.75, D) B(V(0.4, 0.8, 0.7), 3, -0.1, -3.9 + i * 1.75, D) end
	for r = 0, 3 do for k = -1, 1 do T(k * 1.35 + (r % 2) * 0.5 - 0.25, 1.9 - r * 1.15, 4 - r * 0.12 + (k == 0 and 0.35 or 0), 1.6, 2.2, r % 2 == 0 and L or rgb(255, 240, 212), -0.22, 0, k * 0.14) end end
	TB(2.75, 1.7, 3.6, 1.5, 2.8, H, -0.2, 0.5, 0.2) TB(2.9, -0.1, 3.3, 1.3, 2.2, F, -0.2, 0.6, 0.15)
	for _, q in { { 2.7, 2 }, { -4.2, 2.4 } } do XB(V(2.2, 4.4, 2.3), 1.95, -3.4, q[1], F) XB(V(2.6, 1.6, 3.2), 1.95, -5.7, q[1] + 0.4, L) for j = -1, 1 do B(V(0.5, 0.7, 0.6), 1.95 + j * 0.75, -6.05, q[1] + 2, D) end TB(3, -2.9, q[1], 1.2, 1.9, H, 0, 1.571, 0) B(V(2.35, 0.5, 2.45), 1.95, -3.2, q[1], D) end
	XB(V(2.5, 3.6, 3.8), 2.1, -1.2, -3.9, H)
	limb("Tail", 0, 1.4, -5.6)
	X(V(2.1, 2.1, 2.4), 0, 1.7, -6.2, F, nil, 0.5) X(V(2.4, 2.3, 2), 0, 3, -7.5, H, nil, 0.5) X(V(1.9, 1.8, 1.6), 0, 4.2, -8.3, D, nil, 0.5)
	limb("Head", 0, 2, 3)
	base = base * CF(0, 4.5, 5) * A(0.05, 0, 0)
	X(V(6.6, 5.4, 5), 0, 0, 0, F) X(V(5.6, 1.2, 4.6), 0, 2.5, 0, H) X(V(3.7, 2.6, 2), 0, -1.25, 2.9, L) X(V(1.6, 1.1, 0.8), 0, -0.2, 3.95, rgb(110, 54, 48)) P(V(0.3, 0.7, 0.3), 0, -1.1, 3.95, D) B(V(1.1, 0.3, 0.3), 0.6, -1.55, 3.95, D, nil, 0, 0, -0.25) B(V(0.5, 1.2, 0.45), 0.75, -2.5, 3.6, WH) B(V(0.35, 0.35, 0.3), 1.3, -0.8, 3.9, D)
	eyes(1.75, 0.7, 2.55, rgb(96, 255, 110), 1.08, D)
	for i = -1, 1 do P(V(0.7, 1.5, 0.4), i * 1.15, 2.1, 2.5, D, nil, -0.2, 0, -i * 0.25) end
	for i = 0, 2 do TB(3.25 + i * 0.25, 1 - i * 1.25, 1.1 - i * 0.25, 1.7, 2.6, i % 2 == 0 and L or rgb(255, 240, 212), 0, 0.35, 0.5 - i * 0.12, 0.7) TB(3.5 + i * 0.15, 0.2 - i * 1.2, -0.4, 1.5, 2.4, i == 2 and D or H, 0, 0.6, 0.45 - i * 0.1, 0.7) end
	XB(V(2, 2.9, 1.3), 2.35, 3.6, -0.2, F, nil, 0, 0, -0.24) XB(V(1.6, 1.5, 1.2), 2.75, 5.1, -0.2, H, nil, 0, 0, -0.24) B(V(1.1, 2.2, 0.4), 2.35, 3.6, 0.5, rgb(255, 190, 170), nil, 0, 0, -0.24)
	XB(V(1.1, 3.2, 1.1), 1.15, 3.9, -1.3, AN, W, -0.2, 0, -0.35) XB(V(1, 3, 1), 2.3, 6.1, -1.6, AN, W, -0.2, 0, -0.75) XB(V(0.9, 3.1, 0.9), 2, 7.6, -1.8, AN, W, -0.1, 0, 0.16) XB(V(0.8, 2.7, 0.8), 4.2, 7.9, -1.8, AN, W, 0, 0, -0.2) XB(V(0.7, 1.7, 0.7), 3.5, 6.4, -1, AN, W, 0.6, 0, -0.5)
	for _, s in { -1, 1 } do
		for _, q in { { 1.8, 9.4, -1.9, 1.25 }, { 4.5, 9.5, -1.8, 1.35 }, { 4.1, 7.2, -0.2, 0.8 }, { 0.7, 5.7, -1.6, 0.8 } } do leaf(base * CF(s * q[1], q[2], q[3]) * A(0, s * 0.6, 0), q[4], rgb(98, 170, 62)) end
		for _, q in { { 2.6, 8.9, -1.1 }, { 3.6, 8.9, -1.2 }, { 4.9, 8.7, -1 } } do P(V(0.55, 0.55, 0.55), s * q[1], q[2], q[3], rgb(232, 52, 60), nil, 0.4, 0.4, 0) end
	end
	X(V(2.2, 1.7, 0.9), 0, 3.35, 1.6, GD, MT, -0.35, 0, 0) P(V(1.2, 1.2, 0.9), 0, 3.45, 2, rgb(255, 110, 60), N, -0.35, 0, 0.785)
end
function SPECIAL.LanternFox()
	local F, L, D, H, IR = rgb(244, 112, 40), rgb(255, 240, 218), rgb(76, 40, 34), rgb(255, 150, 70), rgb(58, 60, 74)
	limb("Body", 0, 3, 0)
	X(V(5.2, 4.7, 8.2), 0, 5.4, -1.2, F) X(V(4.2, 1.2, 7.2), 0, 3.1, -1.2, L)
	for r = 0, 3 do for k = -1, 1 do T(k * 1.3 + (r % 2) * 0.4 - 0.2, 7.6 - r * 1.05, 3.1 + (k == 0 and 0.4 or 0) - r * 0.05, 1.5, 2.1, r % 2 == 0 and L or WH, -0.2, 0, k * 0.16) end end
	TB(2.5, 7.2, 2.6, 1.4, 2.6, H, -0.15, 0.5, 0.22) for i = 0, 4 do T(0, 8.2, 0.8 - i * 1.35, 1.6, 1.4, i % 2 == 0 and H or F, 1.2, 0, 0) end
	for _, z in { 1.9, -4.2 } do XB(V(1.9, 3.8, 2), 1.75, 2.6, z, F) XB(V(2.2, 2, 2.7), 1.75, 0.95, z + 0.3, D) for j = -1, 1 do B(V(0.4, 0.5, 0.4), 1.75 + j * 0.6, 0.3, z + 1.7, L) end TB(2.72, 3.6, z, 1.1, 1.6, H, 0, 1.571, 0) end
	XB(V(2.1, 3, 3.4), 1.9, 4.6, -4, H)
	X(V(6.2, 0.9, 4), 0, 8.5, 2.8, rgb(94, 150, 58), G, 0.2) for i = -2, 2 do T(i * 1.15, 8.6, 4.9, 1.1, 1.5, i % 2 == 0 and rgb(108, 172, 62) or rgb(78, 136, 52), -0.3, 0, i * 0.2, 0.45, G) end gem(0, 8.1, 5.3, 1, rgb(255, 220, 110))
	limb("Tail", 0, 6, -5)
	for i = 0, 6 do local t = i / 6 local w = ({ 2.4, 3.4, 4.2, 4.6, 4.4, 3.6, 2.4 })[i + 1] X(V(w, 2.9, w), 0.2 + t * t * 6.2, 6.2 + t * 10.4, -5.4 - sin(t * 2.7) * 3.2, i >= 5 and L or i % 2 == 0 and F or H, nil, 0.2, i * 0.1, -0.5) if i > 1 and i < 6 then T(0.2 + t * t * 6.2 - w * 0.5, 6.9 + t * 10.4, -5 - sin(t * 2.7) * 3.2 + w * 0.35, 1.4, 2.2, i % 2 == 0 and H or F, -0.3, -0.4, -0.6) T(0.2 + t * t * 6.2 + w * 0.3, 6.2 + t * 10.4, -5 - sin(t * 2.7) * 3.2 + w * 0.5, 1.4, 2.2, H, -0.3, 0.2, 0.2) end end
	local lx, ly, lz = 7.2, 11.6, -2.8
	X(V(0.5, 2.6, 0.5), lx - 0.3, ly + 3.4, lz - 0.6, IR, MT, 0.4, 0, 0.2) X(V(1.1, 0.7, 1.1), lx, ly + 2.3, lz, GD, MT) X(V(3.2, 0.7, 3.2), lx, ly + 1.7, lz, IR, MT) P(V(2.1, 2.9, 2.1), lx, ly, lz, rgb(255, 176, 60), N) P(V(1, 1.7, 2.3), lx, ly - 0.2, lz, rgb(255, 236, 150), N) for _, k in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do P(V(0.4, 3.1, 0.4), lx + k[1] * 1.2, ly, lz + k[2] * 1.2, IR, MT) end X(V(3.2, 0.7, 3.2), lx, ly - 1.75, lz, IR, MT) X(V(1.3, 0.6, 1.3), lx, ly - 2.25, lz, GD, MT) P(V(0.7, 0.7, 0.4), lx, ly + 1.7, lz + 1.6, GD, MT, 0, 0, 0.785)
	limb("Head", 0, 8, 2.4)
	X(V(3.8, 3.2, 3.2), 0, 8, 2.2, F, nil, 0.3) X(V(6.5, 5.1, 4.8), 0, 11, 3.4, F) X(V(5.4, 1.2, 4.4), 0, 13.4, 3.4, H) X(V(3, 2, 2.8), 0, 9.6, 6.5, L) X(V(1.4, 1.1, 0.9), 0, 10.4, 8, BK) P(V(0.3, 0.6, 0.3), 0, 9.7, 7.95, D) B(V(0.9, 0.3, 0.3), 0.5, 9.2, 7.9, D, nil, 0, 0, -0.25) eyes(1.7, 11.5, 5.8, rgb(255, 190, 50), 1.12, D)
	for i = 0, 2 do TB(3.1 + i * 0.25, 11.6 - i * 1.1, 4.6 - i * 0.4, 1.7, 2.4, i % 2 == 0 and L or WH, 0, 0.4, 0.5 - i * 0.1, 0.7) end B(V(1.2, 0.5, 0.3), 2.6, 9.9, 5.75, rgb(255, 150, 130))
	XB(V(2.4, 3.2, 1.4), 2.15, 14.4, 3, F, nil, 0, 0, -0.2) XB(V(1.9, 1.8, 1.35), 2.5, 16.4, 3, D, nil, 0, 0, -0.2) B(V(0.9, 1.1, 0.9), 2.75, 17.6, 3, D, nil, 0, 0, -0.2) B(V(1.3, 2.4, 0.4), 2.1, 14.2, 3.75, rgb(255, 200, 180), nil, 0, 0, -0.2) for i = -1, 1 do T(i * 0.8, 14.3, 5.5, 0.95, 1.8, H, -0.35, 0, i * 0.35) end
end
function SPECIAL.EmbercrestRooster()
	local F, D, O, Y, CO = rgb(204, 38, 40), rgb(92, 24, 40), rgb(255, 112, 36), rgb(255, 198, 64), rgb(255, 232, 130)
	limb("Body", 0, 3, 0)
	X(V(5.8, 5.8, 7), 0, 6.6, -0.6, F, nil, -0.12) X(V(5.2, 4.8, 2), 0, 6.6, 2.6, rgb(228, 64, 38)) for r = 0, 4 do for k = -2, 2 do if abs(k) < 2 or r % 2 == 0 then T(k * 1.05 + (r % 2) * 0.5, 9.2 - r * 1.05, 3.5 + (2 - abs(k)) * 0.18 - r * 0.06, 1.25, 1.9, ({ Y, O, Y, rgb(236, 74, 40), O })[r + 1], -0.2, 0, k * 0.1) end end end
	XB(V(2.5, 2.2, 2.6), 1.5, 3.5, -0.2, rgb(228, 64, 38)) for _, s in { -1, 1 } do for k = -1, 1 do T(s * 1.5 + k * 0.7, 2.9, 1, 0.8, 1.3, O, -0.1, 0, 0) end end XB(V(1.1, 2.6, 1.1), 1.5, 1.7, 0, Y) for k = -1, 1 do B(V(0.6, 0.6, 2.1), 1.5 + k * 0.7, 0.35, 1, Y, nil, 0, k * 0.35, 0) B(V(0.45, 0.45, 0.7), 1.5 + k * 1.02, 0.32, 2.15, BK, nil, 0, k * 0.35, 0) end B(V(0.5, 0.5, 1.4), 1.5, 1.4, -1, BK, nil, 0.4)
	for _, s in { -1, 1 } do limb(s < 0 and "WingL" or "WingR", s * 3, 8.8, 0.4) local q = base base = base * CF(s * 3.1, 8.6, 0.2) * A(0.15, s * -0.15, s * 0.5) X(V(1.5, 3, 4.6), 0, -1.1, -0.6, D) for i = 0, 4 do T(s * 0.35, -0.6 - i * 0.12, 1.4 - i * 1.15, 1.35, 4.4 - i * 0.25, ({ Y, O, rgb(236, 74, 40), F, D })[i + 1], 0, 1.571, s * (0.12 + i * 0.05), 0.6) T(s * 0.75, 0, 1.2 - i * 1.1, 1.2, 2.4, ({ CO, Y, O, rgb(236, 74, 40), F })[i + 1], 0, 1.571, s * 0.1, 0.55) end base = q end
	limb("Tail", 0, 8, -3.4)
	for i = -3, 3 do local q = base local a = abs(i) base = base * CF(i * 0.6, 8, -3.4) * A(-0.62, 0, -i * 0.33) X(V(1.7, 4.4, 1), 0, 2.2, 0, D) X(V(1.6, 3.4, 0.95), 0, 5.6, 0.55, F, nil, 0.32) X(V(1.45, 2.9, 0.9), 0, 8.2, 1.8, O, nil, 0.66) X(V(1.15, 2, 0.8), 0, 10, 3.4 - a * 0.05, Y, nil, 0.98) P(V(0.75, 1.5, 0.6), 0, 10.9, 4.6, CO, N, 1.2) P(V(0.35, 6, 0.3), 0, 4, 0.75, Y, nil, 0.2) base = q end
	limb("Head", 0, 9.6, 1.5)
	X(V(4, 4.8, 3.6), 0, 10.6, 1.5, F, nil, 0.15) for r = 0, 1 do for i = -2, 2 do T(i * 0.95, 11.6 - r * 1.2, 3.3 + r * 0.25, 1.15, 2.4, (i + r) % 2 == 0 and Y or O, -0.2, 0, i * 0.12) end end X(V(4.4, 4, 4.2), 0, 14.2, 2.2, F) X(V(1.7, 1.1, 2), 0, 14.1, 5, Y) X(V(1.5, 0.8, 1.6), 0, 13.3, 4.8, rgb(230, 150, 40)) P(V(0.9, 0.6, 0.8), 0, 14, 6.1, rgb(230, 150, 40)) for _, s in { -1, 1 } do T(s * 0.55, 12.9, 4.5, 0.9, 2.2, rgb(255, 60, 70), 0, 0, s * 0.1, 0.6) end eyes(1.35, 14.9, 4.25, rgb(255, 226, 80), 1, D) TB(2.3, 14.2, 2.6, 1.1, 1.7, O, 0, 1.4, 0.2)
	for i = 0, 5 do local h = ({ 2.8, 4.2, 5.2, 4.6, 3.4, 2.2 })[i + 1] local q = base base = base * CF(0, 15.9, 4 - i * 1.05) * A(-0.1 - i * 0.19, 0, 0) P(V(1.3, h * 0.5, 1.4), 0, h * 0.25, 0, rgb(236, 60, 36)) P(V(1.05, h * 0.34, 1.2), 0, h * 0.6, 0.1, O) P(V(0.75, h * 0.26, 0.9), 0, h * 0.84, 0.25, CO, N) base = q end
end
function SPECIAL.LagoonKoi()
	local WW, O, D, H = rgb(255, 248, 240), rgb(255, 104, 44), rgb(206, 52, 34), rgb(255, 164, 92)
	local AQ, A2, FO = rgb(44, 176, 214), rgb(98, 220, 236), rgb(228, 252, 255)
	limb("Body", 0, 0, 0)
	for r = 0, 1 do for k = 0, 13 do local a = k * 0.449 + r * 0.2 local rr = 7 - r * 1.7 local h = 1.4 + ((k * 5) % 4) * 0.45 + r * 0.8 X(V(3.2 - r * 0.5, h, 1.8), cos(a) * rr, h / 2, sin(a) * rr * 0.78, (k + r) % 2 == 0 and AQ or A2, nil, 0, -a + 1.571, 0) X(V(1.8 - r * 0.3, 0.8, 1.4), cos(a) * rr, h + 0.2, sin(a) * rr * 0.78, FO, nil, 0, -a + 1.2, 0.1) end end P(V(9.5, 1, 7.4), 0, 0.5, 0, rgb(28, 140, 186)) for i = 0, 4 do X(V(3 - i * 0.32, 1.7, 2.8 - i * 0.3), sin(i) * 0.35, 1.6 + i * 1.35, cos(i) * 0.3, i % 2 == 0 and AQ or A2, nil, 0, i * 0.5, 0) end for i = 0, 9 do local a = i * 0.63 P(V(0.8, 0.8, 0.8) * (1 - 0.04 * i), cos(a) * (3.6 + i % 3), 3.8 + (i * 7 % 5) * 1.1, sin(a) * 3.4, FO, nil, i, i, 0) end
	base = base * CF(0, 10, 0) * A(-0.22, 0, 0.06)
	limb("Head", 0, 0, 0)
	X(V(5, 4.4, 4), 0, 0, 5, WW) X(V(3.9, 3, 1.9), 0, -0.35, 7.5, WW) X(V(3.4, 1.5, 3), 0, 2, 5.4, O) X(V(1.9, 1, 1.6), 0, 1.1, 7.4, O) X(V(5.6, 5.3, 4.6), 0, 0.1, 1.5, O) X(V(4.5, 1.4, 4.4), 0, -2.4, 1.5, WW) X(V(4.9, 4.6, 4), 0.35, 0.45, -2.2, WW) X(V(3.5, 1.8, 2.6), 0.35, 2.2, -1.9, D)
	for r = 0, 2 do for i = 0, 3 do B(V(0.35, 1.15, 1.05), 2.8, 1.6 - r * 1.3, 3.2 - i * 1.1 - (r % 2) * 0.5, (r + i) % 2 == 0 and H or rgb(255, 136, 66), nil, 0, 0, 0.05) end end eyes(2.1, 0.75, 6.45, rgb(90, 236, 255), 1.05) P(V(1.7, 0.5, 0.5), 0, -1.2, 8.4, D) B(V(1, 0.7, 0.4), 1.9, -0.6, 7.4, rgb(255, 176, 160)) for _, s in { -1, 1 } do for i = 0, 3 do P(V(0.35, 0.35, 1.2), s * (1.7 + i * 0.55), -1.3 - i * 0.35, 8.2 + i * 0.55 - i * i * 0.18, GD, nil, 0.3 + i * 0.15, s * 0.7, 0) end end
	for i = 0, 5 do local h = ({ 3.4, 4.2, 4, 3.4, 2.6, 1.8 })[i + 1] local q = base base = base * CF(0.05 * i, 2.4, 3 - i * 1.15) * A(-0.5 - i * 0.06, 0, 0) P(V(0.7, h * 0.55, 1.3), 0, h * 0.28, 0, i % 2 == 0 and D or O) P(V(0.55, h * 0.4, 1.1), 0, h * 0.72, 0, H) P(V(0.4, h * 0.2, 0.8), 0, h, 0, WW) base = q end
	X(V(3.2, 0.8, 2.6), 0, 3.05, 5.3, GD, MT) for i = -1, 1 do X(V(0.7, 1.7 - abs(i) * 0.4, 0.7), i * 1.15, 4, 5.9, GD, MT, 0, 0, -i * 0.15) end P(V(1.4, 1.4, 1.4), 0, 4.2, 5, rgb(170, 250, 255), N, 0.6, 0.7, 0)
	for _, s in { -1, 1 } do limb(s < 0 and "WingL" or "WingR", s * 2.4, -1, 2) for i = 0, 4 do local q = base base = base * CF(s * 2.6, -1.2, 3.2 - i * 0.85) * A(0.1 + i * 0.12, 0, s * (1.15 - i * 0.13)) P(V(0.5, 2.4, 1), 0, -1.2, 0, O) P(V(0.45, 2.2, 1), 0, -3.3, 0, H) P(V(0.4, 1.9, 0.9), 0, -5.2, 0, WW) base = q end end
	limb("Tail", 0.7, 0.8, -4)
	X(V(3.9, 3.6, 3.5), 1, 0.95, -5.3, O) X(V(2.7, 2.6, 2.7), 1.9, 1.5, -8, WW) for _, s in { -1, 1 } do for i = 0, 4 do local q = base base = base * CF(2.2, 1.6 + s * 0.4, -9) * A(s * (0.25 + i * 0.2), 0.3, 0) P(V(0.55, 1.1, 2.6), 0, s * 0.2 * i, -1.2, O) P(V(0.5, 1.15, 2.6), 0, s * 0.25 * i, -3.6, H) P(V(0.45, 1.1, 2.4 - i * 0.2), 0, s * 0.3 * i, -5.9, WW) base = q end end
end

------------------------------------------------------------------------------------------
-- Build and move
------------------------------------------------------------------------------------------
local function hex(s) return Color3.fromHex(s) end
-- look = { plan, main, light, dark, accent, options }
function M.Build(id, look, level)
	detail, base = level or 2, CF()
	root = Instance.new("Model")
	root.Name = id
	if SPECIAL[id] then
		SPECIAL[id]()
	else
		local o = look[6] or {}
		local main, light, dark, accent = hex(look[2]), hex(look[3]), hex(look[4]), hex(look[5])
		local c = { main = main, light = light, dark = dark, accent = accent, mid = main:Lerp(light, 0.28), pink = o.pink and hex(o.pink) or light:Lerp(rgb(255, 170, 160), 0.55), sock = o.sock and hex(o.sock) or dark, claw = light, nose = o.nose and hex(o.nose) or dark:Lerp(BK, 0.4), eye = o.eye and hex(o.eye) or accent, horn = o.horn and o.horn ~= "beetle" and hex(o.horn) or rgb(236, 222, 196), rock = o.rock and hex(o.rock) or dark:Lerp(main, 0.4), hair = o.hair and hex(o.hair) or dark, accent2 = o.accent2 and hex(o.accent2) or accent:Lerp(WH, 0.45), beak = o.beakc and hex(o.beakc) or rgb(255, 184, 60), head = o.headc and hex(o.headc) or main, wingc = o.wingc and hex(o.wingc) or rgb(214, 240, 255), hairMat = o.hairNeon and N or nil, hornMat = o.hornWood and W or nil, neonTip = o.neon, fire1 = o.fire and hex(o.fire) or nil, fire2 = o.fire and accent or nil, shellMat = nil }
		if o.shellMetal then o.shellMat = MT end
		PLAN[look[1]](c, o)
	end
	-- feet on the ground, the middle in the middle, always about 10 studs tall
	base = CF()
	local box, size = root:GetBoundingBox()
	local low = box.Position.Y - size.Y / 2
	root.WorldPivot = CF(0, low, 0)
	root:ScaleTo(10 / math.max(size.Y, size.X * 0.82, size.Z * 0.62))
	root:SetAttribute("Built", root:GetScale()) -- the size the limb places below belong to
	for _, m in root:GetChildren() do m:SetAttribute("Rel", root.WorldPivot:ToObjectSpace(m.WorldPivot)) end
	return root
end
local SPECIAL_IDS = SPECIAL
function M.IsSpecial(id) return SPECIAL_IDS[id] ~= nil end

-- Colours of the variations (D-111): the whole pet changes, only the eyes stay (glow, rim and pupil).
local VARIANT = {
	Silver = { rgb(214, 224, 238), MT, 0.72 }, Gold = { rgb(255, 196, 48), MT, 0.74 },
	Diamond = { rgb(150, 232, 255), ICE, 0.7 }, Ruby = { rgb(236, 30, 74), ICE, 0.7 },
}
function M.Dress(model, variant)
	local v = VARIANT[variant]
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Material ~= N and (math.abs(p.Color.R - BK.R) + math.abs(p.Color.G - BK.G) + math.abs(p.Color.B - BK.B)) > 0.02 then
			local h, s, b = p.Color:ToHSV()
			if v then
				p.Color = p.Color:Lerp(v[1]:Lerp(BK, (1 - b) * 0.45):Lerp(WH, math.max(0, b - 0.8) * 1.2 * (1 - s)), v[3])
				p.Material = v[2]
			elseif variant == "Shiny" then
				p.Color = Color3.fromHSV(h, math.min(1, s * 1.25), math.min(1, b * 1.12 + 0.05))
				p.Reflectance = 0.12
			elseif variant == "Rainbow" or variant == "Disco" then
				p:SetAttribute("Hue", (p.Position.Y * 0.07 + p.Position.Z * 0.03) % 1)
				p:SetAttribute("Light", b)
				p.Color = Color3.fromHSV(p:GetAttribute("Hue"), 0.72, 0.55 + b * 0.45)
			end
		end
	end
	if variant == "Rainbow" or variant == "Disco" then model:SetAttribute("Cycle", variant) end
end
-- all black, for the shape behind the reveal
function M.Shadow(model)
	model:SetAttribute("Cycle", nil) -- a Rainbow or Disco pet must not give itself away
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then p.Color, p.Material, p.Reflectance, p.CastShadow = Color3.new(0, 0, 0), MAT.SmoothPlastic, 0, false end
	end
end
-- moves the whole pet to cf; t = seconds, mood 0 = calm, 1 = happy (hops)
function M.Pose(model, cf, t, mood)
	mood = mood or 0
	local s = model:GetScale()
	local grown = s / (model:GetAttribute("Built") or s) -- made bigger or smaller since then: the limbs keep together
	local breath = sin(t * 2.6)
	local hop = mood > 0 and abs(sin(t * 6)) * 1.5 * mood * s or 0
	local r = cf * CF(0, hop, 0) * A(mood > 0 and sin(t * 6) * 0.05 * mood or 0, 0, sin(t * 3) * 0.02)
	for _, m in model:GetChildren() do
		local rel = m:GetAttribute("Rel")
		if rel then
			local n, a = m.Name, nil
			if grown ~= 1 then rel = CF(rel.Position * grown) * rel.Rotation end
			if n == "Head" then a = CF(0, breath * 0.12 * s, 0) * A(sin(t * 1.3) * 0.05 - mood * 0.08, sin(t * 0.9) * 0.12, sin(t * 1.7) * 0.05 * (1 + mood))
			elseif n == "Tail" then a = A(sin(t * 2.2) * 0.06, sin(t * (3.4 + mood * 6)) * (0.16 + mood * 0.2), 0)
			elseif n == "WingL" then a = A(0, 0, -(0.08 + 0.1 * breath) - mood * abs(sin(t * 12)) * 0.5)
			elseif n == "WingR" then a = A(0, 0, (0.08 + 0.1 * breath) + mood * abs(sin(t * 12)) * 0.5)
			else a = CF(0, breath * 0.05 * s, 0) end
			m:PivotTo(r * rel * a)
		end
	end
	local cycle = model:GetAttribute("Cycle")
	if cycle then
		local step = math.floor(t * 10)
		if model:GetAttribute("Step") ~= step then
			model:SetAttribute("Step", step)
			for _, p in model:GetDescendants() do
				local h = p:GetAttribute("Hue")
				if h then
					local k = cycle == "Disco" and math.floor((h * 5 + t * 3) % 5) / 5 or (h + t * 0.25) % 1
					p.Color = Color3.fromHSV(k, 0.72, 0.55 + p:GetAttribute("Light") * 0.45)
				end
			end
		end
	end
end
-- the helpers, for the eggs
function M.Tools(level, parent)
	detail, base, root, cur = level or 2, CF(), parent, parent
	return { Q = Q, P = P, X = X, T = T, leaf = leaf, crystal = crystal, flame = flame, set = function(b) base = b end, limb = limb }
end
return M
