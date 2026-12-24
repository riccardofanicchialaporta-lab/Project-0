-- MAP: 4_arena
-- datamodel: Edit. World v4 (user, 2026-12-24), step 4: the Arena, a place of its own in the north east, 175 studs from the plaza.
-- A square stadium with its corner cut off toward the plaza. Inside: two 1v1 courts and one 2v2 court, low stands, no pillar on a court.
-- The scripts read the parts in ArenaDistrict: Court_1..3 (attributes Mode, Label) with Circle_1..n (attribute Team), BotSpot_1..5,
-- ArrivalSpot, Queue_Casual (the sign), DistrictGround (the whole place). Safe to run again.
local K = _G.MK
local map, art = K.map, K.map.Art
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local P, NS, NCYL, UP, AF, words = K.P, K.NS, K.NCYL, K.UP, K.AF, K.words
local root = K.grp("Arena")
local CREAM, RED, GOLD, STONE, DARK = K.CREAM, rgb(228, 72, 66), rgb(255, 196, 64), rgb(176, 168, 156), rgb(98, 62, 40)
local FLAGS = { rgb(228, 72, 66), rgb(255, 196, 64), rgb(64, 150, 240), rgb(96, 200, 90), rgb(168, 98, 240) }
local D = map.ArenaDistrict
for _, c in D:GetChildren() do if c.Name ~= "MatchFloor" and c.Name ~= "Queue_Casual" and c.Name ~= "DistrictGround" then c:Destroy() end end
local function lay(p, cf, sx, sz, top, color, mat)
	p.Anchored, p.CanCollide, p.Transparency, p.CastShadow, p.TopSurface = true, true, 0, false, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = V(sx, 2, sz), cf + V(0, top - 1, 0), color, mat
end
-- the whole place, only to know who is at the Arena
lay(D.DistrictGround, CF(228, 0, -228), 256, 256, 0.3, CREAM, M.SmoothPlastic)
D.DistrictGround.Transparency, D.DistrictGround.CanCollide, D.DistrictGround.CanQuery = 1, false, false
-- the floor inside the walls: two rectangles and the triangle behind the front
local SAND = rgb(212, 180, 128)
lay(D.MatchFloor, CF(249, 0, -289), 202, 122, 0.6, SAND, M.Sand)
P(V(122, 2, 80), CF(289, -0.4, -188), SAND, M.Sand, { CastShadow = false })
local tri = Instance.new("WedgePart")
tri.Anchored, tri.Size, tri.Color, tri.Material, tri.CastShadow = true, V(2, 80, 80), SAND, M.Sand, false
tri.CFrame = CFrame.fromMatrix(V(188, -0.4, -188), V(0, 1, 0), V(0, 0, 1), V(1, 0, 0)) -- the right angle lies inside
tri.Parent = root
-- the paved place in front of the gate
lay(P(V(1, 1, 1), CF(), CREAM), AF(238, 0), 172, 52, 0.36, rgb(150, 132, 104), M.Cobblestone)
for i = 0, 13 do for k = 0, 3 do P(V(11.9, 0.3, 12.6), AF(218.5 + k * 13, (i - 6.5) * 12.28, 0.32), rgb(220, 196, 154):Lerp(rgb(190, 164, 124), (i + k) % 2 * 0.7 + (i * 7 + k * 5) % 5 * 0.06), M.Slate, { CastShadow = false }) end end
P(V(172, 0.5, 1.4), AF(212.6, 0, 0.35), rgb(150, 142, 128), M.Slate, { CastShadow = false })
-- walls, 11 high
local H = 11
local function wall(a, b)
	local mid, len = (a + b) / 2, (a - b).Magnitude
	local cf = CFrame.lookAt(mid, b) * A(0, math.pi / 2, 0)
	P(V(len, H, 2.4), cf * CF(0, H / 2, 0), CREAM) P(V(len, 2.2, 2.8), cf * CF(0, 1.1, 0), STONE, M.Slate) P(V(len, 1.5, 2.8), cf * CF(0, H * 0.62, 0), RED) P(V(len, 0.9, 3.2), cf * CF(0, H, 0), GOLD)
	local n = math.max(1, math.floor(len / 25))
	for i = 0, n do local x = -len / 2 + len * i / n P(V(3.4, H + 1.6, 3.8), cf * CF(x, (H + 1.6) / 2, 0), RED:Lerp(CREAM, 0.08)) P(V(4.4, 1.2, 4.8), cf * CF(x, H + 1.8, 0), GOLD) end
	local m = math.floor(len / 8.4)
	for i = 0, m - 1 do P(V(3.6, 2, 2), cf * CF((i + 0.5) * len / m - len / 2, H + 1.4, 0), CREAM) end
end
local a, b, c, d, e = V(228, 0, -148), V(350, 0, -148), V(350, 0, -350), V(148, 0, -350), V(148, 0, -228)
wall(a, b) wall(b, c) wall(c, d) wall(d, e)
local G = 266 -- the front: how far from the middle of the map
wall(e, AF(G, -19).Position) wall(AF(G, 19).Position, a)
-- the gate
for _, s in { -1, 1 } do
	local t = AF(G, s * 18.5)
	P(V(8, 27, 8), t * CF(0, 13.5, 0), CREAM) P(V(9.4, 3, 9.4), t * CF(0, 1.5, 0), STONE, M.Slate) P(V(9, 2, 9), t * CF(0, 19, 0), RED) P(V(10, 1.4, 10), t * CF(0, 27.4, 0), GOLD)
	for i = 0, 3 do P(V(9 - i * 2.4, 2.4, 9 - i * 2.4), t * CF(0, 29.2 + i * 2.3, 0), RED:Lerp(rgb(255, 140, 110), i * 0.2)) end
	P(V(1.6, 4, 1.6), t * CF(0, 40, 0), GOLD) P(V(4.4, 9, 0.4), t * CF(0, 11.5, 4.3), FLAGS[if s < 0 then 3 else 5], M.Fabric, NS) P(V(4.4, 1.2, 0.5), t * CF(0, 7.2, 4.3), GOLD, nil, NS)
end
local g = AF(G, 0)
P(V(30, 6.4, 5), g * CF(0, 21.6, 0), RED) P(V(30, 1.1, 5.8), g * CF(0, 25.2, 0), GOLD) P(V(30, 1.1, 5.8), g * CF(0, 18, 0), GOLD)
for _, s in { -1, 1 } do
	local p = P(V(27, 5.6, 0.4), g * CF(0, 21.6, s * 2.8), rgb(58, 34, 44)) words(p, "ARENA", 150, rgb(255, 220, 110), if s > 0 then Enum.NormalId.Back else Enum.NormalId.Front, 7)
	for _, k in { -1, 1 } do local q = g * CF(0, 31.5, s * 1.6) * A(0, 0, k * 0.75) P(V(1.5, 12, 0.7), q * CF(0, 1.5, 0), rgb(214, 226, 240), nil, NS) P(V(4.4, 1, 0.9), q * CF(0, -4.6, 0), GOLD, nil, NS) P(V(1, 3, 0.8), q * CF(0, -6.4, 0), DARK, nil, NS) end
end
P(V(30, 0.5, 3), AF(264.4, 0, 0.2), rgb(218, 198, 163), M.Slate, { CastShadow = false }) -- no grass between the paving and the sand
P(V(16, 0.14, 62), AF(269, 0, 0.7), RED, M.Fabric, NS) for _, s in { -1, 1 } do P(V(0.8, 0.16, 62), AF(269, s * 8, 0.71), GOLD, nil, NS) end
-- the courts. The fight stands a little above them (server DuelGrounds), so they stay when a match builds its walls.
local BLUE, TRED, WHITE = rgb(52, 132, 255), rgb(255, 74, 70), rgb(255, 255, 255)
local function court(id, x, z, size, mode, label, color)
	local at = CF(x, 0.6, z)
	K.cur = root
	P(V(size + 5, 0.5, size + 5), at * CF(0, 0.02, 0), CREAM, nil, { CastShadow = false })
	local f = P(V(size, 0.6, size), at * CF(0, 0.05, 0), color, nil, { CastShadow = false })
	f.Name = "Court_" .. id f:SetAttribute("Mode", mode) f:SetAttribute("Label", label) f.Parent = D
	local lines = color:Lerp(WHITE, 0.72)
	local top = at * CF(0, 0.36, 0)
	for i = -2, 2 do P(V(size / 10, 0.02, size), top * CF(i * size / 5, 0, 0), color:Lerp(WHITE, 0.1), nil, NS) end
	P(V(size, 0.05, 0.7), top, lines, nil, NS)
	P(V(0.06, 22, 22), top * UP, lines, nil, NCYL) P(V(0.08, 20.6, 20.6), top * UP, color, nil, NCYL)
	for _, s in { -1, 1 } do
		P(V(size - 1.5, 0.08, 1.6), top * CF(0, 0, s * (size / 2 - 1.6)), if s > 0 then BLUE else TRED, nil, NS) -- the colour of each side
		local t = P(V(9, 0.1, 34), top * CF(0, -0.01, s * (size / 2 - 7.6)) * A(0, -s * math.pi / 2, 0), color, nil, { Transparency = 1, CastShadow = false, CanCollide = false, CanQuery = false, CanTouch = false })
		words(t, label, 140, lines, Enum.NormalId.Top, 0)
	end
	local n = 0
	for _, s in { 1, -1 } do for _, cx in if mode == 2 then { -11, 11 } else { 0 } do
		n += 1
		local q = top * CF(cx, 0, s * (if mode == 2 then 21 else 15))
		P(V(0.08, 13.6, 13.6), q * UP, if s > 0 then BLUE else TRED, nil, NCYL)
		local ring = P(V(0.16, 12.2, 12.2), q * CF(0, 0.02, 0) * UP, WHITE, nil, NCYL)
		ring.Name = "Circle_" .. n ring:SetAttribute("Team", if s > 0 then 1 else 2) ring.Parent = f
		local inner = P(V(0.2, 10, 10), q * CF(0, 0.03, 0) * UP, color:Lerp(WHITE, 0.25), nil, NCYL)
		inner.Name = "Inner" inner.Parent = ring
	end end
end
court(1, 190, -300, 68, 1, "COURT 1", rgb(44, 150, 146))
court(2, 300, -190, 68, 1, "COURT 2", rgb(222, 142, 66))
court(3, 290, -290, 88, 2, "2 v 2", rgb(126, 92, 204))
K.cur = root
-- low stands: along the two far walls, and between the courts
local function seats(cf, long, rows, both)
	for i = 0, rows - 1 do
		local h, z = 1.7 + i * 1.7, i * 3.6
		for _, s in if both and i < rows - 1 then { -1, 1 } else { 1 } do
			local q = cf * CF(0, h / 2, if both then s * (rows - 1 - i) * 3.6 else z)
			P(V(long, h, 3.6), q, if i % 2 == 0 then CREAM else rgb(240, 222, 190)) P(V(long, 0.3, 3.8), q * CF(0, h / 2, 0), if i % 2 == 0 then RED else rgb(255, 214, 120), nil, { CastShadow = false })
		end
	end
end
seats(CF(339.8, 0.6, -246) * A(0, math.pi / 2, 0), 166, 3) seats(CF(246, 0.6, -339.8) * A(0, math.pi, 0), 166, 3)
seats(CF(300, 0.6, -235) * A(0, math.pi, 0), 60, 2, true) seats(CF(235, 0.6, -300) * A(0, math.pi / 2, 0), 60, 2, true)
-- flags on the walls, lamps in the corners
for i, q in { { 262, -148, 0 }, { 306, -148, 0 }, { 350, -199, 1 }, { 350, -249, 1 }, { 350, -300, 1 }, { 300, -350, 0 }, { 249, -350, 0 }, { 199, -350, 0 }, { 148, -306, 1 }, { 148, -262, 1 } } do
	K.flag(CF(q[1], H + 1, q[2]) * A(0, q[3] * math.pi / 2, 0), 14, FLAGS[i % 5 + 1], i, root) K.cur = root
end
for _, q in { { 343, -156 }, { 343, -343 }, { 156, -343 }, { 236, -156 }, { 156, -236 } } do
	P(V(1, 12, 1), CF(q[1], 6.6, q[2]), DARK, M.Wood) P(V(2.6, 2.6, 2.6), CF(q[1], 13.4, q[2]), rgb(255, 232, 160), M.Neon, NS) P(V(3.4, 0.7, 3.4), CF(q[1], 15, q[2]), RED)
end
-- where the five bots stand, from easy (left) to hard, all in the open, turned a little to the one who arrives; then the sign
local function spot(name, u)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = name, true, false, false, false, 1, V(2, 0.2, 2)
	p.CFrame = AF(251 - (math.abs(u) / 78) ^ 2 * 14, u, 0.4) * A(0, math.pi, 0) * A(0, math.rad(u * 0.32), 0)
	p.Parent = D
	return p
end
for i, u in { -80, -56, -32, 32, 56 } do spot("BotSpot_" .. i, u) end
local board = spot("x", 80)
D.Queue_Casual.Size, D.Queue_Casual.CFrame = V(16, 0.4, 6), board.CFrame
D.Queue_Casual.Transparency, D.Queue_Casual.CanCollide, D.Queue_Casual.CanQuery, D.Queue_Casual.Anchored = 1, false, false, true
board:Destroy()
-- the teleport button lands here, with everything in view
local land = spot("ArrivalSpot", 0) land.CFrame = AF(196, 0, 0.4)
return "ok " .. #root:GetDescendants()
