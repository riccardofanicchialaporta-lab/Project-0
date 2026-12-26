--!nonstrict
-- The figures of the 60 signatures, first half: each one is a picture of its own that stands for about a second
-- where something hits. F.<name>(C, at, r, o): C palette (SignKit), at on the ground, r how big, o the row's options
-- (item = what it is made of, n = how many). They only show; the server decides where and when it hits.
local Combat = script.Parent
local Stage = require(Combat:WaitForChild("FxStage"))
local Kit = require(Combat:WaitForChild("SignKit"))

local F = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local N, S, ICE, ROCK, MT, WOOD = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Glass, Enum.Material.Slate, Enum.Material.Metal, Enum.Material.Wood
local BALL, ROUND = Enum.PartType.Ball, Enum.PartType.Cylinder
local WHITE = Color3.new(1, 1, 1)
local UP = Vector3.yAxis
local pi, sin, cos, abs, max, min, floor = math.pi, math.sin, math.cos, math.abs, math.max, math.min, math.floor
local TAU = pi * 2
local K, Out, In, Back, Pop = Stage.K, Stage.Out, Stage.In, Stage.Back, Stage.Pop
local Many, Item, Around, Face, Seg, R, Few = Kit.Many, Kit.Item, Kit.Around, Kit.Face, Kit.Seg, Kit.R, Stage.Few

-- a flower opens, stays, and folds away
function F.petals(C, at, r, o)
	local n = o.n or 8
	local a = Stage.Act(1.3)
	local list = Many(a, C, n, o.item or "petal")
	local heart = a:Box(V(1, 0.7, 1) * r * 0.5, C.l, N, 1, BALL)
	a.step = function(t)
		local open, gone = Back(K(t, 0, 0.34)), In(K(t, 0.85, 0.42))
		for i, th in list do
			local out = i % 2
			th:Set(CF(at) * A(0, i / n * TAU + t * 0.6, 0) * CF(0, 0.4 + (1 - out) * 0.5, 0) * A(1.5 * (1 - open) + (1 - out) * 0.45, 0, 0) * CF(0, 0, -r * (0.55 + out * 0.12)), r * 0.36 * (1 - gone))
		end
		heart:Set(CF(at + V(0, r * 0.14, 0)), max(0.02, Back(K(t, 0.1, 0.25)) * (1 - gone)))
	end
end

-- things shoot up out of the ground in rings, leaning outward
function F.spikes(C, at, r, o)
	local n, rings = o.n or 7, o.rings or 2
	local a = Stage.Act(1.25)
	local list = {}
	for q = 1, rings do
		for i = 1, n do
			table.insert(list, { th = Item(a, C, o.item or "spike", i), w = (i + q * 0.5) / n * TAU, q = q, k = 0.8 + 0.4 * R(i, q) })
		end
	end
	local size = r * (o.size or 0.24) * 0.82
	a.step = function(t)
		for _, e in list do
			local k = Pop(t, (e.q - 1) * 0.09, 0.1, 0.45, 0.35)
			e.th:Set(Around(at, e.w, r * (0.3 + 0.62 * e.q / rings)) * A(-(o.lean or 0.45), 0, 0), k * e.k * size * (1.15 - e.q * 0.12))
		end
	end
end

-- two rows of teeth snap shut on it
function F.jaws(C, at, r, o)
	local a = Stage.Act(0.95)
	local n = o.n or 6
	local up, low = Many(a, C, n, o.item or "tooth"), Many(a, C, n, o.item or "tooth")
	local base = Face(at)
	a.step = function(t)
		local shut = if t < 0.14 then In(K(t, 0, 0.14)) else 1 - 0.18 * sin(K(t, 0.14, 0.16) * pi)
		local gone = K(t, 0.55, 0.35)
		for i = 1, n do
			local x = ((i - 0.5) / n * 2 - 1)
			local z = (1 - x * x) * r * 0.45
			local s = min(r * 0.27, r * 1.35 / n) * (1 - gone)
			low[i]:Set(base * CF(x * r * 0.85, (shut - 1) * r * 0.6 - gone * 2, z), s)
			up[i]:Set(base * CF((x + 1 / n) * r * 0.85, r * (0.72 + (1 - shut) * 1.5) + gone * 4, z) * A(pi, 0, 0), s)
		end
	end
end

-- blocks stack up to a tower that tips over
function F.totem(C, at, r, o)
	local n = o.n or 5
	local a = Stage.Act(1.35)
	local list = Many(a, C, n, o.item or "tile")
	local s = r * 0.17
	local side = R(floor(at.X * 7) + floor(at.Z * 3)) * TAU
	a.step = function(t)
		local tip = In(K(t, 0.62, 0.5)) * 1.35
		local base = CF(at) * A(0, side, 0) * A(-tip, 0, 0)
		for i, th in list do
			local k = K(t, (i - 1) * 0.06, 0.12)
			local high = (i - 0.5) * s * (o.high or 1.1)
			th:Set(base * CF(0, high + (1 - Out(k)) * 9, 0) * A(0, (i % 2) * 0.5 + (1 - k) * 4, 0), if k <= 0 then 0 else s * (1.35 - i * 0.12) * (1 - K(t, 1.05, 0.28)))
		end
	end
end

-- they wind up around the place like a staircase and fly off
function F.spiral(C, at, r, o)
	local n = Few(o.n or 14)
	local a = Stage.Act(1.35)
	local list = Many(a, C, n, o.item or "leaf")
	local size = r * (o.size or 0.13)
	a.step = function(t)
		for i, th in list do
			local k = K(t, (i - 1) / n * 0.4, 0.9)
			local w = k * TAU * 1.5 + i * pi * (o.arms or 1)
			th:Set(Around(at, w, r * (0.25 + 0.6 * k), 0.4 + k * r * 1.35) * A(sin(t * 6 + i) * 0.7, pi / 2, 0.5), if k <= 0 then 0 else size * min(1, k * 6) * (1 - K(k, 0.75, 0.25)))
		end
	end
end

-- a shower: thrown up from the middle; heavy things bounce
function F.fountain(C, at, r, o)
	local n = Few(o.n or 14)
	local a = Stage.Act(1.4)
	local list = Many(a, C, n, o.item or "coin")
	local size, g = r * (o.size or 0.13), r * 8
	a.step = function(t)
		for i, th in list do
			local far, up = (0.35 + 0.75 * R(i)) * r, (2.2 + 1.5 * R(i, 1)) * r
			local life = 2 * up / g
			local y, z = 0, 0
			local s = t - R(i, 2) * 0.12
			if s > 0 then
				if s < life then
					y, z = up * s - g * s * s / 2, far * s / life
				else
					local b = s - life
					local up2 = up * (o.bounce or 0.4)
					y, z = max(0, up2 * b - g * b * b / 2), far * (1 + 0.35 * min(1, b / life))
				end
			end
			th:Set(Around(at, i * 2.4, z, 0.4 + y) * A(t * 11 * (0.5 + R(i, 3)), t * 5, i), if s <= 0 then 0 else size * (1 - K(t, 1.05, 0.33)))
		end
	end
end

-- the floor breaks into tiles that jump up one ring after the other
function F.tiles(C, at, r, o)
	local a = Stage.Act(1.1)
	local list = {}
	local step = r * 0.44
	for x = -2, 2 do
		for z = -2, 2 do
			if x * x + z * z <= 5 then
				table.insert(list, { th = Item(a, C, o.item or "tile", x + z + 6), x = x, z = z, far = math.sqrt(x * x + z * z) })
			end
		end
	end
	a.step = function(t)
		for i, e in list do
			local k = K(t, e.far * 0.09, 0.48)
			local y = sin(k * pi) * r * (0.62 - e.far * 0.1)
			e.th:Set(CF(at + V(e.x * step, y - 0.3, e.z * step)) * A(sin(k * pi) * (e.z * 0.35 + (R(i) - 0.5)), 0, sin(k * pi) * (-e.x * 0.35)), if k <= 0 then 0 else step / 3.1 * (1 - K(t, 0.72, 0.32)))
		end
	end
end

-- a spider's web: spokes first, then the rings; it snaps up at the end
function F.web(C, at, r, o)
	local spokes, rings = o.n or 7, 3
	local a = Stage.Act(1.35)
	local list = {}
	for i = 1, spokes do
		table.insert(list, { th = a:Box(V(1, 1, 1), C.l, N), from = 0, p = function(up)
			return at + V(0, 0.3 + up, 0), Around(at, i / spokes * TAU, r, 0.3).Position
		end })
		for q = 1, rings do
			table.insert(list, { th = a:Box(V(1, 1, 1), if q == rings then C.g else C.l, N), from = 0.07 + q * 0.07, p = function(up)
				local far = r * (q / rings) * 0.92
				local h = 0.3 + up * (1 - q / rings)
				return Around(at, i / spokes * TAU, far, h).Position, Around(at, (i + 1) / spokes * TAU, far, h).Position
			end })
		end
	end
	a.step = function(t)
		local up = Out(K(t, 0.75, 0.3)) * r * 0.9
		local wide = 0.24 * (1 - K(t, 1.05, 0.3))
		for _, e in list do
			local p, q = e.p(up)
			Seg(e.th, p, q, max(0.05, wide), K(t, e.from, 0.13))
		end
	end
end

-- a constellation: stars light up, lines join them, all of it turns and falls
local SKY = { { -0.9, 0.5 }, { -0.45, 0.85 }, { 0, 0.62 }, { 0.42, 0.95 }, { 0.9, 0.7 }, { 0.62, 0.22 }, { 0.1, 0.12 }, { -0.5, 0.18 } }
function F.stars(C, at, r, o)
	local a = Stage.Act(1.4)
	local base = Face(at)
	local n = #SKY
	local dots, lines = Many(a, C, n, o.item or "star"), {}
	for i = 1, n do
		lines[i] = a:Box(V(1, 1, 1), C.l, N, 0.85)
	end
	a.step = function(t)
		local drop = In(K(t, 0.8, 0.4))
		local pos = {}
		for i, d in SKY do
			pos[i] = (base * CF(d[1] * r, (0.5 + d[2] * r) * (1 - drop) + 0.4, sin(i * 2) * r * 0.25)).Position
			dots[i]:Set(CF(pos[i]) * base.Rotation * A(0, 0, t * 2 + i), Back(K(t, i * 0.035, 0.12)) * r * 0.13 * (1 - K(t, 1.15, 0.22)))
		end
		for i, l in lines do
			Seg(l, pos[i], pos[i % n + 1], 0.2, K(t, 0.08 + i * 0.035, 0.12) * (if t > 1.15 then 0 else 1))
		end
	end
end

-- lightning (or roots, or cracks) that branches over the ground
function F.tree(C, at, r, o)
	local arms = o.n or 5
	local a = Stage.Act(o.long or 0.75)
	local list = {}
	local high = o.high or 0
	local function branch(from: Vector3, w: number, far: number, depth: number, start: number)
		local p = from
		for q = 1, 3 do
			w += (R(#list, 5) - 0.5) * 1.1
			local e = p + V(sin(w) * far, (R(#list, 6) - 0.3) * high * r * 0.3, cos(w) * far)
			e = V(e.X, max(at.Y + 0.35, e.Y), e.Z)
			table.insert(list, { th = a:Box(V(1, 1, 1), if #list % 3 == 0 then C.l else C.g, o.mat or N), p = p, q = e, from = start + q * 0.03, wide = (0.62 - depth * 0.2) * (1.1 - q * 0.15) })
			if depth == 0 and q < 3 then
				branch(e, w + (if q == 1 then 0.8 else -0.8), far * 0.6, 1, start + q * 0.03)
			end
			p = e
		end
	end
	for i = 1, arms do
		branch(at + V(0, 0.4, 0), i / arms * TAU + R(i), r * 0.34, 0, 0)
	end
	local fall = (o.long or 0.75) - 0.25
	a.step = function(t)
		local blink = if o.mat then 1 elseif floor(t * 22) % 3 == 0 then 0.55 else 1.15
		for _, e in list do
			Seg(e.th, e.p, e.q, max(0.05, e.wide * blink * (1 - K(t, fall, 0.25)) * r * 0.13), K(t, e.from, 0.05))
		end
	end
end

-- one huge paw comes down and leaves its print
function F.stamp(C, at, r, o)
	local a = Stage.Act(1.25)
	local count = o.n or 1
	local base = Face(at)
	local paws, prints = {}, {}
	for i = 1, count do
		local list = { { V(5, 2.2, 4.4), CF(0, 1.1, 0.8), C.m, S, 1, BALL }, { V(4.6, 3.3, 3.3), CF(0, 3.9, 1.2) * A(0, 0, pi / 2), C.m, S, 1, ROUND }, { V(0.8, 3.7, 3.7), CF(0, 5.4, 1.2) * A(0, 0, pi / 2), C.g, S, 1, ROUND } }
		local flat = { { V(3.6, 0.14, 3), CF(0, 0, 0.9), C.g, N } }
		for q = -1, 1 do
			table.insert(list, { V(1.9, 1.7, 2.2), CF(q * 1.75, 0.9, -1.7 + abs(q) * 0.5), C.l, S, 1, BALL })
			table.insert(flat, { V(1.2, 0.14, 1.5), CF(q * 1.75, 0, -1.7 + abs(q) * 0.5), C.g, N })
		end
		paws[i], prints[i] = a:Prop(list), a:Prop(flat)
	end
	a.step = function(t)
		for i = 1, count do
			local from = (i - 1) * 0.13
			local spot = if count == 1 then base else base * CF((i % 2 * 2 - 1) * r * 0.42, 0, r * 0.7 - i / count * r * 1.5)
			local size = r * (if count == 1 then 0.24 else 0.15)
			local down, up = In(K(t, from, 0.13)), In(K(t, from + 0.3, 0.25))
			paws[i]:Set(spot * CF(0, (1 - down) * r * 2 + up * r * 2.2, 0), if t < from then 0 else size)
			paws[i]:Show(1 - up)
			prints[i]:Set(spot * CF(0, 0.2 + i * 0.01, 0), if t < from + 0.13 then 0 else size)
			prints[i]:Show(1 - K(t, 0.85, 0.35))
		end
	end
end

-- claws tear the air open: long bent cuts that stay for a moment
function F.rips(C, at, r, o)
	local n, parts = o.n or 3, 7
	local a = Stage.Act(0.8)
	local base = Face(at) * CF(0, r * 0.62, 0) * A(0, 0, o.lean or 0.6)
	local list = {}
	for i = 1, n do
		for q = 1, parts do
			local x = q / (parts + 1) * 2 - 1
			local thick = (1 - x * x) * r * 0.17
			local cf = base * CF((i - (n + 1) / 2) * r * 0.42 + x * x * r * 0.25, -x * r * 0.95, 0) * A(0, 0, x * 0.5)
			table.insert(list, { th = a:Prop({ { V(thick, r * 0.3, 0.25), CF(), C.g, N }, { V(thick * 0.45, r * 0.31, 0.35), CF(), C.l, N } }), cf = cf, from = (i - 1) * 0.05 + q * 0.012 })
		end
	end
	a.step = function(t)
		for _, e in list do
			local k = K(t, e.from, 0.07)
			e.th:Set(e.cf, if k <= 0 then 0 else (0.5 + 0.5 * Out(k)) * (1 - In(K(t, 0.42, 0.34))))
		end
	end
	if o.cross then
		F.rips(C, at, r, { n = n, lean = -(o.lean or 0.6) })
	end
end

-- a wall of columns runs outward in a ring, like a wave
function F.ringwall(C, at, r, o)
	local n = Few(o.n or 18)
	local a = Stage.Act(1)
	local list = Many(a, C, n, o.item or "wave")
	local size = r * (o.size or 0.058)
	a.step = function(t)
		local k = Out(K(t, 0, 0.8))
		for i, th in list do
			th:Set(Around(at, i / n * TAU, r * (0.2 + 0.95 * k)), max(0.02, size * (0.5 + k) * sin(min(1, t / 0.95) * pi) ^ 0.6))
		end
	end
end

-- blades fly out in a circle and come back
function F.blades(C, at, r, o)
	local n = o.n or 5
	local a = Stage.Act(0.95)
	local list = Many(a, C, n, o.item or "blade")
	a.step = function(t)
		local k = sin(K(t, 0, 0.85) * pi)
		for i, th in list do
			th:Set(Around(at, i / n * TAU + t * 3.4, r * 1.15 * k, 1.4 + (i % 2) * 1.1) * A(0, t * 24, 0), max(0.02, r * 0.22 * min(1, t * 14) * (1 - K(t, 0.78, 0.17))))
		end
	end
end

-- standing rings of sound, one behind the other
function F.echo(C, at, r, o)
	local rings, parts = o.n or 4, 10
	local a = Stage.Act(0.95)
	local base = Face(at) * CF(0, r * 0.55, 0)
	local flat = o.flat
	local list = {}
	for q = 1, rings do
		list[q] = {}
		for i = 1, parts do
			list[q][i] = a:Box(V(r * 0.36, 0.34, 0.34), if q % 2 == 0 then C.l else C.g, N)
		end
	end
	a.step = function(t)
		for q, ring in list do
			local from = (q - 1) * 0.11
			local k = Out(K(t, from, 0.5))
			for i, th in ring do
				local w = i / parts * TAU
				local cf = if flat then CF(at + V(0, 0.6 + (q - 1) * r * 0.32, 0)) * A(pi / 2, 0, 0) else base
				th:Set(cf * A(0, 0, w + q * 0.3) * CF(0, r * (0.12 + 0.95 * k), 0), if t < from then 0 else (0.35 + k * 1.3))
				th:Show(1 - k ^ 3)
			end
		end
	end
end

-- panes stand in a ring, crack, and fall to pieces
function F.shatter(C, at, r, o)
	local n = o.n or 6
	local a = Stage.Act(1.3)
	local panes, bits = {}, {}
	for i = 1, n do
		panes[i] = a:Prop({ { V(3, 5, 0.3), CF(0, 2.5, 0), C.m, o.mat or ICE, o.alpha or 0.8 }, { V(0.35, 5.2, 0.4), CF(1.4, 2.5, 0), C.l, N }, { V(0.35, 5.2, 0.4), CF(-1.4, 2.5, 0), C.l, N } })
		for q = 1, 3 do
			table.insert(bits, { th = a:Prop({ { V(1.5, 1.7, 0.25), A(0, 0, 0.7), if q == 2 then C.l else C.m, o.mat or ICE, 0.9 } }), i = i, q = q })
		end
	end
	a.step = function(t)
		local s = r * 0.17
		for i, th in panes do
			th:Set(Around(at, i / n * TAU, r * 0.8), if t > 0.4 then 0 else Back(K(t, 0, 0.16)) * s)
		end
		local k = K(t, 0.4, 0.8)
		for j, e in bits do
			e.th:Set(Around(at, e.i / n * TAU + (e.q - 2) * 0.25, r * (0.8 + k * (0.5 + R(j) * 0.6)), max(0.2, (e.q * 1.4 + k * 9 * R(j, 1) - 13 * k * k) * s)) * A(k * 7 * R(j, 2), k * 5, k * 6), if t <= 0.4 then 0 else s * (1 - K(k, 0.7, 0.3)))
		end
	end
end

-- arms of several links curl out of the ground and slam in
function F.arms(C, at, r, o)
	local n, links = o.n or 5, 6
	local a = Stage.Act(1.3)
	local list = {}
	for i = 1, n do
		list[i] = {}
		for q = 1, links do
			list[i][q] = a:Prop({ { V(1.5 - q * 0.18, 2.4, 1.5 - q * 0.18), CF(0, 1, 0), if q % 2 == 0 then C.m else C.d, o.mat or WOOD }, { V(0.5, 0.5, 0.3), CF(0, 1.2, -0.7 + q * 0.08), if o.suck then C.l else C.g, if o.suck then S else N } })
		end
	end
	local s = r * 0.17
	a.step = function(t)
		for i, arm in list do
			local rise = Back(K(t, i * 0.02, 0.22))
			local slam = In(K(t, 0.32, 0.18))
			local away = K(t, 0.9, 0.36)
			local cf = Around(at, i / n * TAU, r * 0.98, -away * 7) * A(-0.35 * rise, 0, 0)
			for q, th in arm do
				local bend = -0.32 + slam * 0.75 + sin(t * 9 + i + q) * 0.06
				cf *= A(bend * rise, 0, 0)
				th:Set(cf, if K(rise, 0, 1) * links < q - 1 then 0 else s)
				cf *= CF(0, 1.85 * s, 0)
			end
		end
	end
end

-- one giant thing falls down flat, bounces once and sinks
function F.drop(C, at, r, o)
	local a = Stage.Act(1.2)
	local n = o.n or 1
	local list = Many(a, C, n, o.item or "rock")
	local size = r * (o.size or 0.4) / (if n > 1 then 1.6 else 1)
	a.step = function(t)
		for i, th in list do
			local from = (i - 1) * 0.14
			local down = In(K(t, from, 0.16))
			local jump = sin(K(t, from + 0.16, 0.26) * pi) * r * 0.22
			local flatten = 1 - 0.15 * sin(K(t, from + 0.16, 0.1) * pi)
			local spot = if n == 1 then CF(at) else Around(at, i / n * TAU, r * 0.62)
			th:Set(spot * CF(0, (1 - down) * r * 2.4 + jump + size * (o.lift or 0.7) * flatten, 0) * A((1 - down) * 2.5, (o.turn or 0.5) + i, 0), if t < from then 0 else size * (1 - K(t, 0.85, 0.32)))
		end
	end
end

-- a dome of plates closes over it, holds, and bursts
function F.dome(C, at, r, o)
	local a = Stage.Act(1.25)
	local list = {}
	for q, row in { { 8, 0.25 }, { 7, 0.72 }, { 4, 1.15 }, { 1, pi / 2 } } do
		for i = 1, row[1] do
			local w = (i + q * 0.5) / row[1] * TAU
			table.insert(list, { th = a:Prop({ { V(3.1, 2.7, 0.35), CF(), if (i + q) % 2 == 0 then C.m else C.d, o.mat or S, o.alpha or 0.85 }, { V(1.6, 1.4, 0.45), A(0, 0, 0.785), C.g, N, 0.9 } }), cf = A(0, w, 0) * A(row[2], 0, 0), q = q })
		end
	end
	local s = r * 0.2
	a.step = function(t)
		local out = K(t, 0.62, 0.55)
		for i, e in list do
			local k = Back(K(t, e.q * 0.05, 0.14))
			e.th:Set(CF(at) * e.cf * CF(0, 0, -r * 0.82 * (0.4 + 0.6 * k) * (1 + Out(out) * 0.8)) * A(out * (R(i) - 0.5) * 6, 0, out * 4), if t < e.q * 0.05 then 0 else s * (1 - out) ^ 1.6)
		end
	end
end

-- a tornado of stacked rings that sways, with things flying around it
function F.tornado(C, at, r, o)
	local a = Stage.Act(1.45)
	local floors = 8
	local list = {}
	for q = 1, floors do
		local w = 0.9 + q * 0.62
		list[q] = a:Prop({ { V(w, 0.4, w * 0.3), CF(0, 0, w * 0.45) * A(0, 0, 0.12), if q % 2 == 0 then C.m else C.l, S, 0.8 }, { V(w, 0.4, w * 0.3), CF(0, 0, -w * 0.45) * A(0, 0, -0.12), C.g, S, 0.8 }, { V(w * 0.3, 0.3, w), CF(w * 0.45, 0.2, 0), C.l, S, 0.7 }, { V(w * 0.3, 0.3, w), CF(-w * 0.45, -0.2, 0), C.m, S, 0.7 } })
	end
	local bits = Many(a, C, Few(o.n or 7), o.item or "rock")
	local s = r * 0.23
	a.step = function(t)
		local k = Back(K(t, 0, 0.25)) * (1 - In(K(t, 1.1, 0.33)))
		local sway = CF(sin(t * 4) * r * 0.2, 0, cos(t * 3) * r * 0.2)
		for q, th in list do
			th:Set(CF(at) * sway * CF(sin(t * 7 + q * 0.7) * q * 0.09 * s, q * 0.95 * s * k, cos(t * 7 + q * 0.7) * q * 0.09 * s) * A(0, t * (17 - q) + q, 0), max(0.02, s * k))
		end
		for i, th in bits do
			th:Set(CF(at) * sway * A(0, t * 8 + i * 2, 0) * CF(0, (0.8 + i % 5 * 1.4) * s * k, -(1.2 + i % 5 * 0.55) * s * 1.7) * A(t * 6, i, t * 4), max(0.02, r * 0.085 * k))
		end
	end
end

-- bubbles (or lanterns, or hearts of light) rise, wobble and pop one by one
function F.bubbles(C, at, r, o)
	local n = Few(o.n or 14)
	local a = Stage.Act(1.6)
	local list, pops = Many(a, C, n, o.item or "bubble"), {}
	for i = 1, n do
		pops[i] = a:Prop({ { V(0.2, 2.4, 0.2), CF(), C.l, N }, { V(2.4, 0.2, 0.2), CF(), C.l, N } })
	end
	a.step = function(t)
		for i, th in list do
			local from, die = R(i) * 0.25, 0.75 + R(i, 1) * 0.7
			local y = 0.6 + Out(K(t, from, 1.5)) * r * (0.7 + R(i, 2) * 0.9)
			local cf = Around(at, i * 2.4 + t * 0.5, r * math.sqrt(i / n) * 0.95, y) * CF(sin(t * 5 + i) * 0.4, 0, 0)
			local size = r * (0.1 + 0.13 * R(i, 3))
			th:Set(cf, if t < from or t > die then 0 else size * min(1, (t - from) * 6) * (1 + sin(t * 9 + i) * 0.06))
			local k = K(t, die, 0.14)
			pops[i]:Set(CF(cf.Position) * Face(at).Rotation * A(0, 0, 0.6), if k <= 0 or k >= 1 then 0 else size * 1.5 * (0.4 + k))
		end
	end
end

-- a sun: long rays turn around the middle
function F.rays(C, at, r, o)
	local n = o.n or 10
	local a = Stage.Act(1.15)
	local stand = o.stand
	local base = if stand then Face(at) * CF(0, r * 0.75, 0) else CF(at + V(0, 0.5, 0)) * A(pi / 2, 0, 0)
	local list = {}
	for i = 1, n do
		list[i] = a:Prop({ { V(1.1, 1, 0.3), CF(0, 0.5, 0), C.g, N }, { V(0.7, 1, 0.32), CF(0, 1.4, 0), C.g, N }, { V(0.3, 0.9, 0.34), CF(0, 2.2, 0), C.l, N } })
	end
	local disc = a:Prop({ { V(0.4, 3, 3), A(0, pi / 2, 0), C.l, N, 1, ROUND }, { V(0.3, 3.7, 3.7), A(0, pi / 2, 0), C.m, S, 1, ROUND } })
	a.step = function(t)
		local k, gone = Back(K(t, 0, 0.22)), In(K(t, 0.8, 0.34))
		for i, th in list do
			local long = if i % 2 == 0 then 1 else 0.68
			th:Set(base * A(0, 0, i / n * TAU + t * 1.8) * CF(0, r * 0.3 * k + gone * r, 0), r * 0.27 * long * max(0.05, k) * (1 - gone))
		end
		disc:Set(base, max(0.02, r * 0.17 * k * (1 - gone)))
	end
end

-- a clock of signs on the ground: marks light up around it, two hands race and stop
function F.dial(C, at, r, o)
	local n = o.n or 8
	local a = Stage.Act(1.35)
	local marks = Many(a, C, n, o.item or "glyph")
	local big = a:Prop({ { V(0.5, 0.24, 4.4), CF(0, 0, -2.2), C.g, N }, { V(1.2, 0.26, 1.2), CF(0, 0, -4.2) * A(0, 0.785, 0), C.g, N } })
	local small = a:Prop({ { V(0.6, 0.24, 2.8), CF(0, 0, -1.4), C.l, N } })
	local hub = a:Box(V(0.5, 1.6, 1.6), C.d, MT, 1, ROUND)
	a.step = function(t)
		local k, gone = Out(K(t, 0, 0.62)), In(K(t, 1.05, 0.28))
		for i, th in marks do
			local on = K(k, (i - 1) / n, 0.08)
			th:Set(Around(at, -i / n * TAU, r * 0.85, 0.3 + Back(on) * r * 0.12) * A(0, 0, 0), on * r * 0.15 * (1 - gone))
		end
		local s = max(0.02, r * 0.15 * min(1, t * 8) * (1 - gone))
		big:Set(CF(at + V(0, 0.55, 0)) * A(0, -k * TAU, 0), s)
		small:Set(CF(at + V(0, 0.75, 0)) * A(0, -k * TAU * 3, 0), s)
		hub:Set(CF(at + V(0, 0.6, 0)) * A(0, 0, pi / 2), s)
	end
end

-- square frames beat outward, as many as there are beats
function F.beats(C, at, r, o)
	local n = o.n or 3
	local a = Stage.Act(0.35 + n * 0.17)
	local list = {}
	for q = 1, n do
		list[q] = {}
		for i = 1, 4 do
			list[q][i] = a:Box(V(1, 1, 1), if q % 2 == 0 then C.l else C.g, N)
		end
	end
	local drum = Item(a, C, o.item or "drum")
	a.step = function(t)
		local jump = 0
		for q, frame in list do
			local from = (q - 1) * 0.17
			local k = Out(K(t, from, 0.45))
			jump = max(jump, 1 - K(t, from, 0.17))
			for i, th in frame do
				local half = r * (0.2 + 0.85 * k)
				th:Size(V(half * 2, 0.7, 0.45))
				th:Set(Around(at, i * pi / 2 + q * 0.39, half, 0.5), if t < from then 0 else 1)
				th:Show(1 - k ^ 3)
			end
		end
		drum:Set(CF(at) * A(0, 0.4, 0), r * 0.17 * (1 + jump * 0.35) * (1 - K(t, a.life - 0.2, 0.2)))
	end
end

-- curtains of light, like the northern lights
function F.curtain(C, at, r, o)
	local n = Few(o.n or 18)
	local a = Stage.Act(1.6)
	local list = {}
	for i = 1, n do
		list[i] = a:Prop({ { V(r * 0.19, 2.6, 0.2), CF(0, 1.3, 0), C.g, N, 0.85 }, { V(r * 0.19, 2.4, 0.2), CF(0, 3.8, 0), C.m, N, 0.55 }, { V(r * 0.19, 1.8, 0.2), CF(0, 5.9, 0), C.l, N, 0.25 } })
	end
	local base = Face(at)
	a.step = function(t)
		for i, th in list do
			local x = (i - 0.5) / n * 2 - 1
			local k = Out(K(t, abs(x) * 0.25, 0.3)) * (1 - In(K(t, 1.15, 0.42)))
			th:Set(base * CF(x * r * 1.25, 0.2, sin(x * 5 + t * 4) * r * 0.3) * A(0, cos(x * 5 + t * 4) * -0.8, 0), max(0.02, k * r * 0.2 * (0.85 + 0.3 * sin(x * 9 + t * 5)) / max(0.6, r * 0.2)) * max(0.6, r * 0.2))
		end
	end
end

-- a black hole: a dark ball grows, everything winds into it, then a ring of light flies out
function F.hole(C, at, r, o)
	local n = Few(o.n or 14)
	local a = Stage.Act(1.25)
	local mid = at + V(0, r * 0.42, 0)
	local ball = a:Prop({ { V(2, 2, 2), CF(), Color3.fromRGB(10, 6, 20), S, 1, BALL }, { V(2.5, 2.5, 2.5), CF(), C.m, N, 0.22, BALL } })
	local bits = Many(a, C, n, o.item or "cube")
	local halo = {}
	for i = 1, 14 do
		halo[i] = a:Box(V(r * 0.22, 0.16, 0.5), if i % 2 == 0 then C.l else C.g, N)
	end
	a.step = function(t)
		local boom = Out(K(t, 0.68, 0.42))
		local size = r * 0.27 * (if t < 0.62 then Out(K(t, 0, 0.5)) else 1 - In(K(t, 0.62, 0.1)))
		ball:Set(CF(mid), max(0.02, size))
		for i, th in bits do
			local k = K(t, i / n * 0.25, 0.42)
			th:Set(CF(mid) * A(R(i) - 0.5, i * 2.4 + k * k * 7, 0) * CF(0, 0, -r * 1.1 * (1 - In(k))), if k >= 1 then 0 else r * 0.075 * (1 - k * 0.6))
		end
		for i, th in halo do
			th:Set(CF(mid) * A(0.35, 0, 0.2) * A(0, i / 14 * TAU + t * 3, 0) * CF(0, 0, -r * (0.42 + boom * 0.95)), if t < 0.1 then 0 else 1 + boom)
			th:Show(1 - boom ^ 2)
		end
	end
end

-- a row of things stands up across the way
function F.fence(C, at, r, o)
	local n = o.n or 7
	local a = Stage.Act(1.15)
	local list = Many(a, C, n, o.item or "spike")
	local base = Face(at)
	local size = r * (o.size or 0.24)
	a.step = function(t)
		for i, th in list do
			local x = (i - 0.5) / n * 2 - 1
			th:Set(base * CF(x * r, 0, (o.bow or 0) * (1 - x * x) * r * 0.5) * A(0, (o.face and 0 or i), (o.lean or 0) * x), Pop(t, abs(x) * 0.14, 0.1, 0.5, 0.3) * size * (1.2 - abs(x) * 0.4))
		end
	end
end

-- a long body winds around the place, higher and tighter
function F.coil(C, at, r, o)
	local n = Few(o.n or 22)
	local a = Stage.Act(1.4)
	local list = {}
	for i = 1, n do
		list[i] = a:Prop({ { V(1.5, 1.4, 1.7), CF(), if i % 4 < 2 then C.m else C.d, o.mat or S }, { V(0.9, 0.35, 1.2), CF(0, 0.65, 0), if o.back then C.l else C.g, if o.back then S else N } })
	end
	local head = a:Prop({ { V(2.2, 1.5, 2.6), CF(0, 0, -0.4), C.m, o.mat or S }, { V(0.4, 0.5, 0.4), CF(0.75, 0.6, -1.1), C.g, N }, { V(0.4, 0.5, 0.4), CF(-0.75, 0.6, -1.1), C.g, N }, { V(1.6, 0.4, 1.6), CF(0, -0.8, -0.8), C.l } })
	a.step = function(t)
		local run = Out(K(t, 0, 0.6)) * 1.15
		local tight = 1 - 0.32 * Out(K(t, 0.6, 0.2))
		local gone = K(t, 1.1, 0.28)
		local function place(k: number): CFrame
			local w = k * TAU * 2.1
			return Around(at, w, r * (0.85 - k * 0.3) * tight, 0.7 + k * r * 0.75) * A(0, pi / 2, 0)
		end
		for i, th in list do
			local k = run - i / n * 1.0 
			th:Set(place(max(0, k)), if k <= 0 then 0 else r * 0.135 * (1 - gone))
		end
		head:Set(place(run) * CF(0, 0.2, 0), r * 0.16 * (1 - gone))
	end
end

-- a flock sweeps around the place once and flies off
function F.flock(C, at, r, o)
	local n = Few(o.n or 9)
	local a = Stage.Act(1.35)
	local list = {}
	for i = 1, n do
		list[i] = { body = a:Prop({ { V(0.8, 0.7, 1.7), CF(), C.m }, { V(0.35, 0.3, 0.7), CF(0, 0, -1.1), C.g } }), l = a:Prop({ { V(1.7, 0.16, 0.95), CF(-0.95, 0, 0), C.l } }), r = a:Prop({ { V(1.7, 0.16, 0.95), CF(0.95, 0, 0), C.l } }) }
	end
	a.step = function(t)
		for i, b in list do
			local k = K(t, i / n * 0.25, 1.05)
			local w = i * 0.55 + k * TAU * 1.15
			local far = r * (0.35 + 0.35 * (i % 3) / 2 + 1.5 * K(k, 0.7, 0.3) ^ 2)
			local cf = Around(at, w, far, 1 + (i % 4) * r * 0.2 + K(k, 0.6, 0.4) ^ 2 * r) * A(0, pi / 2, 0) * A(0.2, 0, -0.45)
			local s = if k <= 0 then 0 else r * 0.15 * min(1, k * 8) * (1 - K(k, 0.85, 0.15))
			local flap = sin(t * 26 + i) * 0.7
			b.body:Set(cf, s)
			b.l:Set(cf * A(0, 0, -flap), s)
			b.r:Set(cf * A(0, 0, flap), s)
		end
	end
end

-- a snowflake grows on the ground, lifts and breaks
function F.snowflake(C, at, r, o)
	local a = Stage.Act(1.35)
	local list = {}
	for i = 1, 6 do
		local w = i / 6 * TAU
		local function line(p, q, from, wide, color)
			table.insert(list, { th = a:Box(V(1, 1, 1), color, N), p = p, q = q, from = from, wide = wide, i = i })
		end
		local way = A(0, w, 0)
		line(V(0, 0, 0), way * V(0, 0, -r), 0, 0.5, C.l)
		for _, z in { 0.45, 0.75 } do
			for _, s in { -1, 1 } do
				line(way * V(0, 0, -r * z), way * V(s * r * 0.24, 0, -r * (z + 0.2)), z * 0.2, 0.36, C.g)
			end
		end
	end
	a.step = function(t)
		local up, out = Out(K(t, 0.45, 0.4)) * r * 0.45, In(K(t, 0.9, 0.42))
		local turn = CF(at + V(0, 0.35 + up, 0)) * A(K(t, 0.45, 0.4) * 0.4, t * 1.2, 0)
		for _, e in list do
			local push = A(0, e.i / 6 * TAU, 0) * V(0, 0, -out * r * 0.8)
			Seg(e.th, turn * (e.p + push), turn * (e.q + push), max(0.05, e.wide * r * 0.11 * (1 - out)), K(t, e.from, 0.18))
		end
	end
end

-- honeycomb: six-sided cells light up from the middle outward
function F.hive(C, at, r, o)
	local a = Stage.Act(1.2)
	local cells = {}
	local s = r * 0.3
	for x = -2, 2 do
		for z = -2, 2 do
			if abs(x + z) <= 2 and #cells < Few(19) then
				local p = V((x + z / 2) * 1.76 * s, 0, z * 1.52 * s)
				local list = { { V(1.1, 0.5, 1.75), CF(), C.m, o.mat or S, 0.9 }, { V(1.1, 0.5, 1.75), A(0, pi / 3, 0), C.m, o.mat or S, 0.9 }, { V(1.1, 0.5, 1.75), A(0, -pi / 3, 0), C.m, o.mat or S, 0.9 }, { V(0.9, 0.6, 0.9), A(0, 0.5, 0), C.g, N } }
				table.insert(cells, { th = a:Prop(list), p = p, far = p.Magnitude / r })
			end
		end
	end
	a.step = function(t)
		for _, e in cells do
			local k = Pop(t, e.far * 0.26, 0.12, 0.36, 0.3)
			e.th:Set(CF(at + e.p + V(0, sin(K(t, e.far * 0.26, 0.4) * pi) * r * 0.2 + 0.2, 0)), k * s * 0.86)
		end
	end
end

-- something comes down from the sky at a slant, with a tail of light
function F.comet(C, at, r, o)
	local a = Stage.Act(1)
	local n = o.n or 1
	local list = {}
	for i = 1, n do
		list[i] = { head = a:Prop({ { V(2.2, 2.2, 2.2), CF(), C.l, N, 1, BALL }, { V(1.5, 1.5, 3.4), CF(0, 0, 2.4), C.g, N, 0.85 }, { V(1, 1, 4), CF(0, 0, 5.4), C.m, N, 0.55 }, { V(0.5, 0.5, 4), CF(0, 0, 8.6), C.l, N, 0.3 } }) }
	end
	local bits = Many(a, C, Few(8), o.item or "cube")
	local base = Face(at)
	a.step = function(t)
		for i, e in list do
			local from = (i - 1) * 0.12
			local k = K(t, from, 0.2)
			local spot = if n == 1 then at else Around(at, i / n * TAU, r * 0.6).Position
			local start = (CF(spot) * base.Rotation * CF(-r * 1.9, r * 2.4, r * 0.6)).Position
			e.head:Set(CFrame.lookAt(start:Lerp(spot, k), spot + (spot - start)), if k <= 0 or k >= 1 then 0 else r * 0.23 / math.sqrt(n))
		end
		for i, th in bits do
			local k = K(t, 0.2, 0.6)
			th:Set(Around(at, i * 2.4, r * k * (0.6 + 0.6 * R(i)), 0.4 + sin(k * pi) * r * (0.4 + R(i, 1) * 0.6)) * A(t * 8, i, t * 6), if k <= 0 then 0 else r * 0.12 * (1 - k * 0.8))
		end
	end
end

-- slow rings on water, with one drop that jumps out of the middle
function F.ripples(C, at, r, o)
	local rings, parts = o.n or 3, 12
	local a = Stage.Act(1.25)
	local list = {}
	for q = 1, rings do
		list[q] = {}
		for i = 1, parts do
			list[q][i] = a:Box(V(r * 0.5, 0.18, 0.34), if q == 1 then C.l else C.g, S, 0.9)
		end
	end
	local drop = Item(a, C, o.item or "drop")
	a.step = function(t)
		for q, ring in list do
			local k = Out(K(t, (q - 1) * 0.16, 0.8))
			for i, th in ring do
				th:Set(Around(at, i / parts * TAU, r * (0.08 + k), 0.25 + sin(k * 9) * 0.12), if t < (q - 1) * 0.16 then 0 else 0.15 + k)
				th:Show(1 - k ^ 2)
			end
		end
		local k = K(t, 0, 0.62)
		drop:Set(CF(at + V(0, sin(k * pi) * r * 0.95, 0)) * A(0, t * 4, 0), if k >= 1 then 0 else r * 0.2)
	end
end
return F
