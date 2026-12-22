--!nonstrict
-- D-123: the 12 eggs, in the style of the user's four standard pictures: seven rings of plates with
-- glowing seams, a belt with a gem, and a crown and feet that tell what is inside.
local PetKit = require(script.Parent.PetKit)
local M = {}
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local MAT = Enum.Material
local N, W, G, SL, MT, ICE, SM = MAT.Neon, MAT.Wood, MAT.Grass, MAT.Slate, MAT.Metal, MAT.Ice, MAT.SmoothPlastic
local sin, cos, pi = math.sin, math.cos, math.pi
local BK, WH, GD = rgb(26, 18, 16), rgb(255, 250, 238), rgb(255, 200, 72)
local function R(t) return sin(pi * math.clamp(t, 0.03, 0.985) ^ 0.82) ^ 0.62 end
local TS = { 0.02, 0.12, 0.25, 0.4, 0.55, 0.7, 0.83, 0.955 }

local function shell(t, d, full)
	local rnd = Random.new(d.seed)
	local H0, W0, n = 15.6, 5.9, 10
	for r = 1, 7 do
		local t0, t1 = TS[r], TS[r + 1]
		local r0, r1, y0, y1 = R(t0) * W0, R(t1) * W0, t0 * H0, t1 * H0
		local dy, dr = y1 - y0, r0 - r1
		local len = math.sqrt(dy * dy + dr * dr)
		local w = 2 * math.max(r0, r1) * math.tan(pi / n)
		for k = 0, n - 1 do
			local q = A(0, (k + (r % 2) * 0.5) * 2 * pi / n, 0) * CF(0, (y0 + y1) / 2 - H0 / 2, -(r0 + r1) / 2) * A(math.atan2(dr, dy), 0, 0)
			local b = d.pick and d.pick(r, k)
			local c = b and d.b1:Lerp(d.b2, rnd:NextNumber()) or d.a1:Lerp(d.a2, (r - 1) / 6):Lerp(d.a3 or d.a1, rnd:NextNumber() * 0.4)
			local m = b and d.bm or d.am
			local j = rnd:NextNumber(-0.1, 0.1)
			local plate = t.Q(V(w * 0.86, len * 0.88, 1), q * CF(0, 0, 0.42 + j), c, m)
			plate:SetAttribute("Ring", r)
			if full then t.Q(V(w * 0.7, len * 0.7, 1), q * CF(0, 0, 0.22 + j), c:Lerp(WH, 0.1), m):SetAttribute("Ring", r) end
			local seam = t.Q(V(w * 1.02, len * 1.04, 0.8), q * CF(0, 0, 0.78), d.seam, N, { CastShadow = false })
			seam:SetAttribute("Ring", r)
			seam:SetAttribute("Seam", true)
		end
	end
	t.Q(V(3, 0.9, 3), CF(0, H0 / 2 - 0.15, 0), d.b1 or d.a2, d.bm or d.am)
	-- belt with the gem
	local y = -0.6
	local br = R((y + 7.8) / 15.6) * 5.9 + 0.12
	for k = 0, 19 do
		local q = A(0, k * pi / 10, 0) * CF(0, y, -br)
		t.Q(V(2.05, 1.15, 0.7), q, d.belt, MT)
		if k % 2 == 0 and full then t.Q(V(0.55, 0.55, 0.5), q * CF(0, 0, -0.4) * A(0, 0, 0.785), d.belt:Lerp(WH, 0.45), MT) end
	end
	local q = CF(0, y, br + 0.35)
	t.Q(V(3.3, 3.3, 0.7), q * A(0, 0, 0.785), d.belt, MT)
	t.Q(V(2.5, 2.5, 0.7), q * CF(0, 0, 0.25) * A(0, 0, 0.785), d.belt:Lerp(BK, 0.35), MT)
	t.Q(V(1.8, 1.8, 0.8), q * CF(0, 0, 0.5) * A(0, 0, 0.785), d.gem, N)
	t.Q(V(0.5, 0.5, 0.4), q * CF(-0.3, 0.45, 0.95) * A(0, 0, 0.785), WH, N)
end
local function every(n, f) for i = 0, n - 1 do f(i, A(0, i * 2 * pi / n, 0)) end end

local D = {}
D.MeadowEgg = { seed = 1, a1 = rgb(150, 146, 130), a2 = rgb(184, 178, 158), am = SL, b1 = rgb(94, 150, 58), b2 = rgb(124, 184, 74), bm = G, pick = function(r, k) return (r * 2 + k) % 5 < 2 or r == 7 end, seam = rgb(255, 186, 50), belt = GD, gem = rgb(255, 150, 40),
	deco = function(t) every(9, function(i, a) t.set(a) t.T(0, 7.2, 0.3, 1.4, 4.6 + i % 3 * 1.1, i % 2 == 0 and rgb(84, 156, 56) or rgb(124, 196, 76), pi + 0.35 + i % 3 * 0.28, 0, 0, 0.5) end) every(6, function(i, a) t.set(a * CF(0, 6.7, 2.2)) for j = 0, 3 do t.P(V(0.8, 0.45, 0.8), cos(j * 1.571) * 0.65, 0.6, sin(j * 1.571) * 0.65, i % 3 == 0 and WH or i % 3 == 1 and rgb(255, 120, 150) or rgb(170, 120, 240), nil, 0.3, j, 0) end t.P(V(0.6, 0.6, 0.6), 0, 0.75, 0, rgb(255, 210, 70)) end) every(10, function(i, a) t.set(a) t.T(0, -5.9, 3.9, 1.2, 2.8, i % 2 == 0 and rgb(84, 146, 54) or rgb(116, 180, 70), pi + 0.75, 0, 0, 0.45) end) end }
D.DuskEgg = { seed = 2, a1 = rgb(60, 34, 62), a2 = rgb(136, 58, 54), a3 = rgb(70, 36, 52), am = SL, seam = rgb(255, 96, 30), belt = rgb(214, 132, 60), gem = rgb(255, 190, 60),
	deco = function(t) every(6, function(_, a) t.set(a * CF(0, 6, -2.1) * A(-0.42, 0, 0)) t.X(V(1.9, 2.8, 1.9), 0, 1, 0, rgb(48, 32, 50), SL) t.X(V(1.4, 2.4, 1.4), 0, 3.1, 0.25, rgb(104, 48, 52), SL, 0.22) t.X(V(1, 1.8, 1), 0, 4.8, 0.8, rgb(168, 70, 46), SL, 0.42) t.P(V(0.65, 1.5, 0.65), 0, 6.1, 1.5, rgb(255, 190, 80), N, 0.55) end) t.set(CF()) t.P(V(1.6, 2.2, 1.6), 0, 8.2, 0, rgb(255, 150, 50), N, 0, 0.785, 0) t.P(V(1, 2, 1), 0, 9.8, 0, rgb(255, 226, 120), N, 0, 0.4, 0) every(8, function(i, a) t.set(a) t.X(V(2.4, 2.2 + i % 2, 1.6), 0, -6.4, -4.2, rgb(48, 34, 48), SL, 0.35) t.P(V(0.4, 1.8, 0.3), 0, -6.2, -5, rgb(255, 120, 40), N, 0.35) end) end }
D.ThicketEgg = { seed = 3, a1 = rgb(92, 60, 38), a2 = rgb(136, 90, 54), am = W, b1 = rgb(84, 146, 54), b2 = rgb(112, 176, 66), bm = G, pick = function(r, k) return (r * 3 + k) % 4 == 0 end, seam = rgb(70, 240, 80), belt = rgb(196, 146, 70), gem = rgb(110, 255, 110),
	deco = function(t) local AN = rgb(132, 90, 54) for _, s in { -1, 1 } do t.set(CF(0, 6.6, 0)) t.X(V(1.4, 4.8, 1.4), s * 1.8, 1.9, 0, AN, W, 0, 0, s * -0.42) t.X(V(1.2, 3.4, 1.2), s * 3.9, 4.1, 0, AN, W, 0, 0, s * -1) t.X(V(1.1, 3.5, 1.1), s * 2.8, 5.4, 0, AN, W, 0, 0, s * 0.12) t.X(V(1, 2.8, 1), s * 5.4, 5.9, 0, AN, W, 0, 0, s * 0.05) t.X(V(0.8, 1.9, 0.8), s * 4.2, 5, 0.9, AN, W, 0.6, 0, s * -0.3) t.P(V(1.6, 0.6, 1.6), s * 2.3, 3, 0, rgb(110, 170, 66), G, 0, 0, s * -0.42) for _, q in { { 2.6, 7.6, 0, 1.5 }, { 5.6, 7.7, 0, 1.6 }, { 4.6, 6.2, 1.7, 0.9 }, { 0.9, 1.6, 1.4, 1 } } do t.leaf(CF(0, 6.6, 0) * CF(s * q[1], q[2], q[3]) * A(0, s, 0), q[4], rgb(98, 170, 62)) end for _, q in { { 3.3, 7.2, 0.9 }, { 4.9, 7.2, 1 }, { 6.3, 7.2, 0.7 } } do t.P(V(0.6, 0.6, 0.6), s * q[1], q[2], q[3], rgb(232, 52, 60), nil, 0.4, 0.4, 0) end end every(7, function(_, a) t.set(a) t.X(V(1.2, 4.4, 1.2), 0, -6.2, -4.4, rgb(108, 72, 46), W, 0.95) end) every(3, function(_, a) t.set(a * A(0, 0.5, 0) * CF(0, -6.2, 5.4)) t.P(V(0.7, 1.5, 0.7), 0, 0, 0, WH) t.X(V(2.1, 0.8, 2.1), 0, 1, 0, rgb(226, 54, 46)) t.P(V(0.5, 0.3, 0.5), 0.4, 1.45, 0.4, WH) end) end }
D.TideEgg = { seed = 4, a1 = rgb(18, 58, 112), a2 = rgb(56, 156, 186), a3 = rgb(26, 78, 130), am = SL, seam = rgb(70, 226, 255), belt = rgb(255, 214, 140), gem = rgb(120, 240, 255),
	deco = function(t) local C1, C2 = rgb(240, 88, 92), rgb(255, 164, 130) every(5, function(_, a) for j = 0, 3 do t.set(a * A(0, 0.63, 0) * CF(0, 4.4 - j * 2.6, R(0.8 - j * 0.165) * 5.9 + 0.4) * A(0.5, 0, 0)) if j ~= 2 then t.X(V(0.9, 2.9 - j * 0.3, 2.2 - j * 0.25), 0, 0, 0, C1:Lerp(C2, j / 3), SL) t.P(V(1, 0.6, 0.7), 0, 1.6 - j * 0.15, 0.2, WH) end end end) every(6, function(i, a) t.set(a * CF(0, 7, -1.2) * A(-0.42, 0, 0)) t.X(V(1.2, 3.2 + i % 2 * 1.4, 1.2), 0, 1.2, 0, C1, SL) t.X(V(0.9, 1.8, 0.9), 0.8, 2.6, 0, C2, SL, 0, 0, -0.7) t.P(V(0.7, 0.7, 0.7), 0, 3.3 + i % 2 * 0.7, 0, WH) end) t.set(CF()) t.X(V(2.2, 2.2, 2.2), 0, 8.9, 0, rgb(206, 250, 255), nil, 0.5, 0.6, 0) t.P(V(1.5, 1.5, 1.5), 0, 8.9, 0.7, rgb(160, 244, 255), N, 0.5, 0.6, 0) every(8, function(i, a) t.set(a) t.X(V(1.1, 2.6 + i % 3 * 0.7, 1.1), 0, -6.2, -4.7, i % 2 == 0 and C1 or rgb(196, 110, 220), SL, 0.45) end) end }
D.StormEgg = { seed = 5, a1 = rgb(48, 58, 100), a2 = rgb(126, 146, 196), a3 = rgb(70, 84, 136), am = SL, b1 = rgb(232, 240, 252), b2 = WH, bm = SM, pick = function(r, k) return r == 7 or (r == 6 and k % 2 == 0) end, seam = rgb(255, 222, 60), belt = rgb(196, 208, 230), gem = rgb(255, 236, 90),
	deco = function(t) every(7, function(i, a) t.set(a) t.X(V(3, 2, 2.6), 0, 7 + i % 2 * 0.7, 2.6, i % 2 == 0 and WH or rgb(210, 224, 246)) t.X(V(2.4, 1.6, 2), 0, 8.4 + i % 2 * 0.5, 1.2, WH) end) every(4, function(_, a) t.set(a * A(0, 0.4, 0) * CF(0, 0, 2.6)) for j = 0, 3 do t.P(V(1, 2.4, 0.9), (j % 2 * 2 - 1) * 0.4, 9 + j * 1.6, 0, j == 3 and WH or rgb(255, 222, 60), N, 0, 0, (j % 2 * 2 - 1) * 0.5) end end) every(8, function(i, a) t.set(a) t.X(V(2.6, 1.8 + i % 2 * 0.8, 2), 0, -6.6, 4.3, i % 2 == 0 and WH or rgb(206, 220, 244), nil, -0.3) end) every(5, function(_, a) t.set(a * A(0, 0.3, 0)) t.P(V(0.6, 2.2, 0.5), 0.3, 3.6, 5.6, rgb(255, 222, 60), N, 0.1, 0, 0.5) t.P(V(0.6, 2.2, 0.5), -0.3, 2, 5.95, rgb(255, 222, 60), N, 0.1, 0, -0.4) end) end }
D.FrostEgg = { seed = 6, a1 = rgb(96, 150, 206), a2 = rgb(222, 242, 255), a3 = rgb(150, 196, 236), am = ICE, seam = rgb(120, 236, 255), belt = rgb(222, 234, 250), gem = rgb(140, 244, 255),
	deco = function(t) every(7, function(i, a) t.set(a) t.crystal(0, 6.2, 2.2, 4.4 + i % 3 * 1.2, 1.5, rgb(168, 226, 255), 0.38 + i % 2 * 0.14, 0) end) t.set(CF()) t.crystal(0, 6.8, 0, 7.4, 1.9, rgb(206, 244, 255), 0, 0) every(9, function(i, a) t.set(a) t.crystal(0, -6.4, 4, 2.6 + i % 3 * 0.8, 1.3, rgb(150, 214, 255), 2.2, 0) end) every(5, function(i, a) t.set(a * A(0, 0.6, 0)) t.crystal(0, 3.2 - i % 2 * 6, 5.2, 2, 1, rgb(190, 236, 255), 1.1, 0) end) end }
D.CinderEgg = { seed = 7, a1 = rgb(40, 32, 38), a2 = rgb(94, 52, 46), a3 = rgb(62, 40, 42), am = SL, b1 = rgb(214, 78, 32), b2 = rgb(255, 126, 44), bm = SM, pick = function(r, k) return (r + k * 3) % 7 == 0 end, seam = rgb(255, 78, 20), belt = rgb(120, 92, 88), gem = rgb(255, 150, 40),
	deco = function(t) every(8, function(i, a) t.set(a) t.flame(0, 6.2, 2.1, 4.6 + i % 3 * 1.3, 1.6, 0.28, 0) end) t.set(CF()) t.flame(0, 7, 0, 9, 2.4) every(7, function(i, a) t.set(a) t.X(V(2.2, 3 + i % 2, 1.7), 0, -6, -4.4, rgb(46, 36, 42), SL, 0.5) t.P(V(0.5, 2, 0.4), 0, -5.8, -5.3, rgb(255, 110, 30), N, 0.5) end) every(5, function(_, a) t.set(a) t.flame(0, 2.4, 5.4, 2.6, 1.1, 0.7) end) end }
D.HollowEgg = { seed = 8, a1 = rgb(46, 38, 66), a2 = rgb(104, 88, 140), a3 = rgb(66, 54, 92), am = SL, b1 = rgb(222, 212, 190), b2 = rgb(246, 238, 220), bm = SM, pick = function(r, k) return k % 5 == 0 end, seam = rgb(110, 255, 176), belt = rgb(236, 226, 202), gem = rgb(130, 255, 190),
	deco = function(t) for _, s in { -1, 1 } do t.set(CF(0, 5.8, 0)) for i = 0, 5 do local q = i / 5 t.X(V(1.9 - q * 1.1, 2.1, 1.9 - q * 1.1), s * (2 + sin(q * 2.6) * 3), 1 + i * 1.5, 0, i % 2 == 0 and rgb(240, 230, 208) or rgb(214, 200, 176), nil, 0, 0, s * (-0.8 + q * 1.5)) end end every(5, function(i, a) t.set(a * A(0, 0.3, 0) * CF(0, 6.2 + i % 2 * 0.4, 2.2)) t.P(V(0.7, 1.8, 0.7), 0, 0.8, 0, WH) t.X(V(2.4, 1, 2.4), 0, 2, 0, rgb(96, 220, 180)) t.P(V(1.4, 0.5, 1.4), 0, 2.7, 0, rgb(170, 255, 220), N) end) every(6, function(i, a) t.set(a) t.X(V(1.3, 3.6, 1.3), 0, -6, 4.4, i % 2 == 0 and rgb(236, 226, 202) or rgb(206, 194, 170), nil, -0.6) end) every(3, function(_, a) t.set(a * A(0, 1, 0) * CF(0, 3.4, 5.1)) t.P(V(1.3, 1.5, 0.6), -0.9, 0, 0, rgb(120, 255, 190), N) t.P(V(1.3, 1.5, 0.6), 0.9, 0, 0, rgb(120, 255, 190), N) end) end }
D.CrystalEgg = { seed = 9, a1 = rgb(112, 76, 190), a2 = rgb(226, 170, 246), a3 = rgb(150, 110, 220), am = ICE, seam = rgb(255, 130, 236), belt = rgb(255, 226, 250), gem = rgb(140, 255, 236),
	deco = function(t) local cs = { rgb(255, 140, 220), rgb(140, 220, 255), rgb(170, 140, 255), rgb(150, 255, 220) } every(8, function(i, a) t.set(a) t.crystal(0, 6, 2.3, 4 + i % 3 * 1.6, 1.7, cs[i % 4 + 1], 0.45, 0) end) t.set(CF()) t.crystal(0, 6.6, 0, 9, 2.2, rgb(255, 214, 250), 0, 0, false) every(8, function(i, a) t.set(a) t.crystal(0, -6.2, 4.1, 3 + i % 2, 1.4, cs[(i + 1) % 4 + 1], 2.1, 0) end) every(6, function(i, a) t.set(a * A(0, 0.5, 0)) t.crystal(0, 2.8 - i % 2 * 5.6, 5.3, 2.4, 1.2, cs[(i + 2) % 4 + 1], 1, 0) end) end }
D.RuinEgg = { seed = 10, a1 = rgb(176, 138, 84), a2 = rgb(236, 206, 146), a3 = rgb(206, 170, 112), am = MAT.Sandstone, b1 = rgb(40, 132, 140), b2 = rgb(56, 176, 172), bm = SM, pick = function(r, k) return r == 5 or r == 3 and k % 2 == 0 end, seam = rgb(76, 240, 214), belt = GD, gem = rgb(90, 250, 226),
	deco = function(t) t.set(CF()) for i = 0, 3 do t.X(V(5.4 - i * 1.3, 1.3, 5.4 - i * 1.3), 0, 7.4 + i * 1.25, 0, i % 2 == 0 and GD or rgb(236, 206, 146), i % 2 == 0 and MT or MAT.Sandstone) end t.P(V(1.5, 1.5, 1.5), 0, 13.4, 0, rgb(90, 250, 226), N, 0.6, 0.785, 0) every(4, function(_, a) t.set(a * CF(0, 6.4, 3.1)) t.X(V(1.3, 5.4, 1.3), 0, 2, 0, rgb(222, 190, 130), MAT.Sandstone) t.X(V(1.7, 0.8, 1.7), 0, 4.9, 0, GD, MT) t.P(V(0.5, 2.6, 0.4), 0, 2, 0.6, rgb(76, 240, 214), N) end) every(8, function(i, a) t.set(a) t.X(V(3, 1.6, 2), 0, -6.9, 4.1, i % 2 == 0 and rgb(206, 170, 112) or GD, i % 2 == 0 and MAT.Sandstone or MT) end) end }
D.EclipseEgg = { seed = 11, a1 = rgb(20, 16, 36), a2 = rgb(66, 50, 98), a3 = rgb(36, 28, 60), am = SL, seam = rgb(255, 140, 30), belt = rgb(255, 176, 60), gem = rgb(255, 226, 110),
	deco = function(t) t.set(CF(0, 11.4, 0)) t.X(V(4.6, 4.6, 1.6), 0, 0, 0, rgb(18, 14, 30)) t.X(V(4.6, 4.6, 1.4), 0, 0, 0, rgb(18, 14, 30), nil, 0, 0, 0.785) for i = 0, 15 do local a = i * pi / 8 t.P(V(1.1, i % 2 == 0 and 3 or 1.8, 0.9), cos(a) * 4.3, sin(a) * 4.3, 0, i % 2 == 0 and rgb(255, 150, 30) or rgb(255, 226, 110), N, 0, 0, a - pi / 2) end every(6, function(i, a) t.set(a * CF(0, 6.2, -2.4) * A(-0.5, 0, 0)) t.X(V(1.4, 3 + i % 2, 1.4), 0, 0.8, 0, rgb(44, 34, 70), SL) end) every(8, function(i, a) t.set(a) t.X(V(2, 3, 1.4), 0, -6.1, 4.4, rgb(34, 26, 56), SL, -0.6) t.P(V(0.5, 1.8, 0.4), 0, -6, 5.2, rgb(255, 150, 30), N, -0.6) end) end }
D.MoonfallEgg = { seed = 12, a1 = rgb(46, 56, 120), a2 = rgb(150, 170, 236), a3 = rgb(80, 96, 176), am = SM, b1 = rgb(244, 240, 220), b2 = WH, bm = SL, pick = function(r, k) return (r * 3 + k * 2) % 9 == 0 end, seam = rgb(255, 232, 150), belt = rgb(236, 236, 250), gem = rgb(255, 240, 170),
	deco = function(t) t.set(CF(0, 12, 0)) for i = -5, 5 do t.X(V(1.9 - math.abs(i) * 0.24, 1.7, 1.5 - math.abs(i) * 0.12), sin(i * 0.36) * 3.6, -cos(i * 0.36) * 3.6 + 0.6, 0, rgb(255, 240, 180), N, 0, 0, i * 0.36) end t.P(V(1.4, 1.4, 0.8), 0, 1, 0, WH, N, 0, 0, 0.785) every(7, function(i, a) t.set(a) t.X(V(1.6, 2.4 + i % 2, 1.6), 0, 7.2, 2.2, i % 2 == 0 and rgb(120, 140, 220) or WH, nil, 0.35) end) every(9, function(i, a) t.set(a) t.P(V(0.9, 0.9, 0.5), 0, 4.6 - i % 3 * 3.6, 5.5 + (i % 3 == 1 and 0.6 or 0), i % 2 == 0 and WH or rgb(255, 232, 150), N, 0, 0, 0.785) end) every(8, function(i, a) t.set(a) t.X(V(2.4, 1.7 + i % 2 * 0.7, 2), 0, -6.6, 4.2, i % 2 == 0 and WH or rgb(200, 212, 246), nil, -0.3) end) end }
M.Seam = {}
for id, d in D do M.Seam[id] = d.seam end
-- an egg about 10 studs tall, standing on the ground, its gem to +Z
function M.Build(eggId, level)
	local d = D[eggId] or D.MeadowEgg
	local m = Instance.new("Model")
	m.Name = eggId
	local body = Instance.new("Model")
	body.Name = "Shell"
	body.Parent = m
	local t = PetKit.Tools(level, body)
	shell(t, d, (level or 2) == 2)
	d.deco(t)
	t.set(CF())
	local box, size = m:GetBoundingBox()
	m.WorldPivot = CF(0, box.Position.Y - size.Y / 2, 0)
	m:ScaleTo(10 / size.Y)
	return m
end
return M
