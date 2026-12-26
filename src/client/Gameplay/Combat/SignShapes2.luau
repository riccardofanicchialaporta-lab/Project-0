--!nonstrict
-- The figures of the 60 signatures, second half (see SignShapes): adds to the same table.
local Combat = script.Parent
local Stage = require(Combat:WaitForChild("FxStage"))
local Kit = require(Combat:WaitForChild("SignKit"))
local F = require(Combat:WaitForChild("SignShapes"))

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local N, S, ICE, ROCK, MT, WOOD = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Glass, Enum.Material.Slate, Enum.Material.Metal, Enum.Material.Wood
local BALL, ROUND = Enum.PartType.Ball, Enum.PartType.Cylinder
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.fromRGB(14, 10, 24)
local pi, sin, cos, abs, max, min, floor = math.pi, math.sin, math.cos, math.abs, math.max, math.min, math.floor
local TAU = pi * 2
local K, Out, In, Back, Pop = Stage.K, Stage.Out, Stage.In, Stage.Back, Stage.Pop
local Many, Item, Around, Face, Seg, R, Few = Kit.Many, Kit.Item, Kit.Around, Kit.Face, Kit.Seg, Kit.R, Stage.Few
local function rainbow(i: number, n: number): Color3
	return Color3.fromHSV((i - 1) / n * 0.86, 0.62, 1)
end

-- fired out of the middle in a low fan all around, points first; they stick in the ground
function F.volley(C, at, r, o)
	local n = Few(o.n or 12)
	local a = Stage.Act(1.1)
	local list = Many(a, C, n, o.item or "quill")
	local size = r * (o.size or 0.15)
	a.step = function(t)
		for i, th in list do
			local k = Out(K(t, 0, 0.26 + R(i) * 0.12))
			local tilt = 0.5 + R(i, 1) * 0.9
			th:Set(Around(at, i / n * TAU + R(i, 2) * 0.3, r * (0.15 + 0.95 * k * (0.7 + 0.4 * R(i, 3))), 0.5 + sin(k * pi) * r * 0.55 + (1 - k)) * A(-tilt - k * 0.9 + (if k >= 1 then sin(t * 40) * 0.12 * (1 - K(t, 0.4, 0.3)) else 0), 0, 0), size * (1 - K(t, 0.75, 0.3)))
		end
	end
end

-- a ball that is spikes all over; it swells and shakes
function F.urchin(C, at, r, o)
	local n = Few(o.n or 26)
	local a = Stage.Act(1.15)
	local list = Many(a, C, n, o.item or "quill")
	local ball = a:Box(V(2, 2, 2), C.d, S, 1, BALL)
	a.step = function(t)
		local k, gone = Back(K(t, 0, 0.2)), In(K(t, 0.8, 0.32))
		local mid = CF(at + V(0, r * 0.45, 0)) * A(t * 2, t * 3, sin(t * 50) * 0.05)
		for i, th in list do
			local y = 1 - (i - 0.5) / n * 2
			local w = i * 2.4
			local flat = math.sqrt(1 - y * y)
			local way = V(cos(w) * flat, y, sin(w) * flat)
			th:Set(mid * CFrame.lookAlong(way * r * (0.16 + 0.12 * k + gone), way, if abs(y) > 0.95 then Vector3.xAxis else Vector3.yAxis) * A(-pi / 2, 0, 0), max(0.02, r * 0.15 * k * (1 - gone)))
		end
		ball:Set(mid, max(0.02, r * 0.2 * k * (1 - gone)))
	end
end

-- a wheel with teeth spins on the spot and throws sparks
function F.saw(C, at, r, o)
	local a = Stage.Act(1)
	local teeth = o.n or 10
	local list = { { V(0.7, 4.2, 4.2), CF(), C.m, o.mat or MT, 1, ROUND }, { V(0.8, 2.6, 2.6), CF(), C.d, o.mat or MT, 1, ROUND }, { V(0.9, 1.1, 1.1), CF(), C.g, N, 1, ROUND } }
	for i = 1, teeth do
		table.insert(list, { V(0.6, 1.3, 1), A(i / teeth * TAU, 0, 0) * CF(0, 2.4, 0) * A(0.6, 0, 0), C.l, o.mat or MT })
	end
	local wheel = a:Prop(list)
	local bits = Many(a, C, Few(9), o.item or "cube")
	local base = Face(at) * A(0, pi / 2 + 0.5, 0)
	a.step = function(t)
		local s = max(0.02, r * 0.2 * Back(K(t, 0, 0.14)) * (1 - In(K(t, 0.7, 0.3))))
		wheel:Set(base * CF(0, 2.6 * s, 0) * A(-t * 26, 0, 0), s)
		for i, th in bits do
			local k = (t * 2.4 + i / #bits) % 1
			th:Set(base * CF((R(i) - 0.5) * r * 0.5, 0.4 + k * r * 0.7, k * r * 1.3) * A(k * 6, i, 0), if t > 0.75 then 0 else r * 0.07 * (1 - k))
		end
	end
end

-- a big splat of paint, juice or ink with drops around it
function F.splat(C, at, r, o)
	local n = Few(o.n or 11)
	local a = Stage.Act(1.3)
	local list = {}
	for i = 1, n do
		local color = if o.rainbow then rainbow(i, n) elseif i % 3 == 0 then C.l elseif i % 3 == 1 then C.g else C.m
		local w = if i == 1 then 1 else 0.28 + 0.34 * R(i)
		list[i] = { disc = a:Box(V(0.16, r * 1.15 * w, r * 1.15 * w), color, S, 1, ROUND), ball = a:Box(V(1, 1, 1) * r * 0.24 * w, color, S, 1, BALL), w = w, far = if i == 1 then 0 else r * (0.5 + 0.55 * R(i, 1)) }
	end
	a.step = function(t)
		for i, e in list do
			local k = K(t, 0, 0.1 + 0.2 * R(i, 2))
			local spot = Around(at, i * 2.4, e.far * k, 0.16 + i * 0.012)
			e.ball:Set(spot * CF(0, sin(k * pi) * r * 0.6 + 0.4, 0), if k >= 1 then 0 else 1)
			local s = Back(K(t, 0.1 + 0.2 * R(i, 2), 0.14))
			e.disc:Set(spot * A(0, 0, pi / 2), if k < 1 and i > 1 then 0 else max(0.02, s))
			e.disc:Show(1 - K(t, 0.9, 0.38))
		end
	end
end

-- rockets go up and burst into round flowers of light
function F.fireworks(C, at, r, o)
	local n = o.n or 3
	local a = Stage.Act(1.45)
	local shells = {}
	for i = 1, n do
		local dots = {}
		for q = 1, Few(11) do
			dots[q] = a:Box(V(0.5, 0.5, 1.4), if o.rainbow then rainbow(i, n) elseif i % 3 == 0 then C.l elseif i % 3 == 1 then C.g else C.m, N)
		end
		shells[i] = { rocket = a:Box(V(0.4, 2, 0.4), C.l, N), dots = dots }
	end
	a.step = function(t)
		for i, e in shells do
			local from = (i - 1) * 0.16
			local up = K(t, from, 0.26)
			local top = Around(at, i / n * TAU + 0.5, r * 0.55, r * (0.8 + 0.35 * (i % 2)))
			local foot = Around(at, i / n * TAU + 0.5, r * 0.15, 0.3)
			e.rocket:Set(CF(foot.Position:Lerp(top.Position, Out(up))), if up <= 0 or up >= 1 then 0 else r * 0.12)
			local k = K(t, from + 0.26, 0.62)
			for q, d in e.dots do
				local y = 1 - (q - 0.5) / #e.dots * 2
				local flat = math.sqrt(1 - y * y)
				local way = V(cos(q * 2.4) * flat, y, sin(q * 2.4) * flat)
				local p = top.Position + way * r * 0.55 * Out(k) - V(0, k * k * r * 0.25, 0)
				d:Set(CFrame.lookAlong(p, way, if abs(y) > 0.95 then Vector3.xAxis else Vector3.yAxis), if k <= 0 then 0 else r * 0.13 * (1 - In(k)))
			end
		end
	end
end

-- two big eyes open over the place, look, and close
function F.eyes(C, at, r, o)
	local a = Stage.Act(1.2)
	local base = Face(at) * CF(0, r * (o.high or 0.85), 0)
	local list = {}
	for i = -1, 1, 2 do
		list[i] = { ring = a:Prop({ { V(0.4, 3.6, 3.6), A(0, pi / 2, 0), C.d, S, 1, ROUND }, { V(0.5, 3, 3), A(0, pi / 2, 0), C.g, N, 1, ROUND } }), pupil = a:Prop({ { V(0.7, if o.slit then 2.5 else 1.6, if o.slit then 0.55 else 1.6), A(0, pi / 2, 0), BLACK, S, 1, if o.slit then Enum.PartType.Block else ROUND }, { V(0.5, 0.5, 0.3), CF(0.35, 0.5, 0.35), WHITE, N } }) }
	end
	a.step = function(t)
		local s = r * 0.17 * Back(K(t, 0, 0.14)) * (1 - In(K(t, 0.98, 0.2)))
		local see = sin(K(t, 0.3, 0.5) * TAU) * 0.55
		for i, e in list do
			local cf = base * CF(i * 2.3 * s, sin(t * 5) * 0.15, 0) * A(0, 0, i * (o.angry and 0.3 or 0))
			e.ring:Set(cf, max(0.02, s))
			e.pupil:Set(cf * CF(see * s, 0, 0), max(0.02, s))

		end
	end
end

-- a crown comes down, turns, and its jewels flash
function F.crown(C, at, r, o)
	local n = o.n or 9
	local a = Stage.Act(1.35)
	local list = {}
	for i = 1, n do
		list[i] = a:Prop({ { V(2.6, 1.5, 0.6), CF(0, 0.7, 0), C.g, MT }, { V(1.5, 1.6, 0.55), CF(0, 2.1, 0), C.g, MT }, { V(0.7, 1, 0.5), CF(0, 3.2, 0), C.l, MT }, { V(0.8, 0.8, 0.8), CF(0, 0.8, -0.2) * A(0, 0, 0.785), if i % 2 == 0 then C.m else C.l, N }, { V(0.6, 0.6, 0.6), CF(0, 4, 0), C.m, N, 1, BALL } })
	end
	local far = r * 0.78
	a.step = function(t)
		local down = Out(K(t, 0, 0.3))
		local y = (1 - down) * r * 1.8 + sin(K(t, 0.3, 0.25) * pi) * r * 0.12
		local gone = In(K(t, 1, 0.33))
		for i, th in list do
			th:Set(Around(at, i / n * TAU + t * 2.2, far * (1 + gone * 0.6), y) * A(-0.18, 0, 0), max(0.02, far * TAU / n / 2.6 * min(1, t * 9) * (1 - gone)))
		end
	end
end

-- two giant pincers close from both sides
function F.pincers(C, at, r, o)
	local a = Stage.Act(1.05)
	local base = Face(at) * CF(0, r * 0.42, 0)
	local list = {}
	for i = -1, 1, 2 do
		local claw = {}
		for j = -1, 1, 2 do
			table.insert(claw, a:Prop({ { V(2.4, 1.6, 2), CF(-1.2, j * 0.6, 0), C.m }, { V(2.4, 1.3, 1.6), CF(-3.2, j * 1.15, 0) * A(0, 0, j * 0.15), C.m }, { V(1.8, 0.9, 1.2), CF(-4.9, j * 0.75, 0) * A(0, 0, j * 0.75), C.l }, { V(0.6, 0.5, 0.8), CF(-3.4, j * 0.4, 0), C.g }, { V(0.6, 0.5, 0.8), CF(-2.3, j * 0.3, 0), C.g } }))
		end
		list[i] = { claw = claw, arm = a:Prop({ { V(3, 1.5, 1.6), CF(1.4, 0, 0), C.d }, { V(1.8, 1.8, 1.8), CF(), C.m, S, 1, BALL } }) }
	end
	a.step = function(t)
		local come = Out(K(t, 0, 0.16))
		local snap = In(K(t, 0.2, 0.1))
		local gone = In(K(t, 0.72, 0.32))
		local s = max(0.02, r * 0.19 * min(1, t * 10) * (1 - gone))
		for i, e in list do
			local cf = base * A(0, if i < 0 then pi else 0, 0) * CF(r * (1.9 - come * 0.85 - snap * 0.22 + gone), 0, 0) * A(sin(t * 60) * 0.03 * snap, 0, 0)
			e.arm:Set(cf, s)
			for q, th in e.claw do
				local j = q * 2 - 3
				th:Set(cf * A(0, 0, -j * (0.62 * come * (1 - snap) + 0.02)), s)
			end
		end
	end
end

-- a shell that opens like a fan
function F.fan(C, at, r, o)
	local n = o.n or 9
	local a = Stage.Act(1.1)
	local base = Face(at)
	local list = {}
	for i = 1, n do
		list[i] = a:Prop({ { V(1.5, 4.4, 0.4), CF(0, 2.4, 0), if i % 2 == 0 then C.m else C.l, o.mat or S }, { V(1.9, 1, 0.45), CF(0, 4.9, 0), C.g, if o.soft then S else N }, { V(0.3, 4.6, 0.5), CF(0.7, 2.4, 0), C.d } })
	end
	a.step = function(t)
		local k, gone = Back(K(t, 0, 0.3)), In(K(t, 0.8, 0.28))
		for i, th in list do
			local w = ((i - 0.5) / n * 2 - 1) * 1.35 * k * (1 - gone)
			th:Set(base * CF(0, 0.2, i * 0.03) * A(-0.2, 0, -w), max(0.02, r * 0.22 * min(1, t * 9) * (1 - gone)))
		end
	end
end

-- a striped ball that bounces around the place, with a splash each time
function F.beachball(C, at, r, o)
	local a = Stage.Act(1.5)
	local list = {}
	for i = 0, 5 do
		table.insert(list, { V(1.5, 1.5, 1.5), A(0, i / 6 * TAU, 0) * CF(0, 0, -0.62), if i % 2 == 0 then C.g else C.l, S, 1, BALL })
	end
	table.insert(list, { V(0.7, 0.3, 0.7), CF(0, 1, 0), C.m })
	table.insert(list, { V(2.3, 2.3, 2.3), CF(), C.l, S, 1, BALL })
	local ball = a:Prop(list)
	local drops = {}
	for b = 1, 3 do
		drops[b] = Many(a, C, Few(6), "drop")
	end
	local beat = 0.34
	local function spot(b: number): Vector3
		return if b <= 0 then at elseif b > 3 then at else Around(at, b / 3 * TAU, r * 0.75).Position
	end
	a.step = function(t)
		local b = min(3, floor(t / beat))
		local k = K(t, b * beat, beat)
		local p = spot(b):Lerp(spot(b + 1), k)
		local s = r * 0.3 * (1 - K(t, 1.25, 0.25))
		ball:Set(CF(p + V(0, s * 1.15 + sin(k * pi) * r * 0.85, 0)) * A(t * 7, t * 3, 0), s)
		for q, row in drops do
			local h = K(t, q * beat, 0.4)
			for i, th in row do
				th:Set(Around(spot(q), i / #row * TAU, r * 0.45 * h, 0.3 + sin(h * pi) * r * 0.5), if h <= 0 or h >= 1 then 0 else r * 0.13 * (1 - h * 0.5))
			end
		end
	end
end

-- a round cloud swells, and its rain, hail or lightning falls out
function F.cloud(C, at, r, o)
	local a = Stage.Act(1.6)
	local puffs = Many(a, C, 6, "puff")
	local n = Few(o.n or 9)
	local rain = Many(a, C, n, o.item or "bolt")
	local top = r * 1.35
	a.step = function(t)
		local k, gone = Back(K(t, 0, 0.26)), In(K(t, 1.2, 0.38))
		for i, th in puffs do
			local w = i / 6 * TAU
			th:Set(CF(at + V(cos(w) * r * 0.5 * k, top + sin(i * 2) * r * 0.1, sin(w) * r * 0.32 * k)) * A(0, i, 0), max(0.02, r * 0.27 * k * (1 - gone)))
		end
		for i, th in rain do
			local q = K(t, 0.25 + i / n * 0.6, if o.slow then 0.4 else 0.16)
			local p = V(cos(i * 2.4) * r * 0.75 * math.sqrt(i / n), 0, sin(i * 2.4) * r * 0.75 * math.sqrt(i / n))
			if o.slow then
				th:Set(CF(at + p + V(0, (1 - q * q) * top, 0)) * A(0, i, 0), if q <= 0 or q >= 1 then 0 else r * 0.13)
			else
				th:Set(CF(at + p) * A(0, i, 0), if q <= 0 or q >= 1 then 0 else top / 10)
			end
		end
	end
end

-- soft balls of cloud swell one over the other and drift apart
function F.puffs(C, at, r, o)
	local n = Few(o.n or 10)
	local a = Stage.Act(1.15)
	local list = Many(a, C, n, "puff")
	a.step = function(t)
		for i, th in list do
			local k = Out(K(t, R(i) * 0.12, 0.7))
			th:Set(Around(at, i * 2.4, r * (0.2 + 0.75 * k * math.sqrt(i / n)), r * (0.1 + 0.5 * R(i, 1) * k)) * A(0, i, 0), max(0.02, r * (0.1 + 0.16 * R(i, 2)) * sin(min(1, t / 1.1) * pi) ^ 0.5 * 1.2))
		end
	end
end

-- posts in a ring, with lightning jumping between their heads
function F.tesla(C, at, r, o)
	local n = o.n or 6
	local a = Stage.Act(1.3)
	local posts, arcs = {}, {}
	for i = 1, n do
		local list = { { V(1.6, 0.7, 1.6), CF(0, 0.3, 0), C.d, MT }, { V(0.8, 4, 0.8), CF(0, 2.4, 0), C.m, MT }, { V(1.8, 1.8, 1.8), CF(0, 5, 0), C.g, N, 1, BALL } }
		for q = 1, 3 do
			table.insert(list, { V(0.3, 1.7, 1.7), CF(0, 0.8 + q * 0.9, 0) * A(0, 0, pi / 2), C.l, MT, 1, ROUND })
		end
		posts[i] = a:Prop(list)
		arcs[i] = {}
		for q = 1, 4 do
			arcs[i][q] = a:Box(V(1, 1, 1), if q % 2 == 0 then C.l else C.g, N)
		end
	end
	local s = r * 0.19
	a.step = function(t)
		local gone = In(K(t, 1, 0.3))
		for i, th in posts do
			th:Set(Around(at, i / n * TAU, r * 0.85), max(0.02, Back(K(t, i * 0.03, 0.14)) * s * (1 - gone)))
		end
		local tick = floor(t * 18)
		for i, arc in arcs do
			local to = if tick % 3 == 0 then i + 2 else i + 1
			local p, q = Around(at, i / n * TAU, r * 0.85, 5 * s).Position, Around(at, to / n * TAU, r * 0.85, 5 * s).Position
			local from = p
			for j, th in arc do
				local e = if j == 4 then q else p:Lerp(q, j / 4) + V(R(tick, i + j) - 0.5, R(tick, i * 3 + j) - 0.5, R(tick, i * 5 + j) - 0.5) * r * 0.3
				Seg(th, from, e, if t < 0.22 or t > 1 or (tick + i) % 4 == 0 then 0.05 else 0.34, 1)
				from = e
			end
		end
	end
end

-- lightning (or light) strikes in spots around the place, one after the other
function F.strikes(C, at, r, o)
	local n = o.n or 6
	local a = Stage.Act(0.3 + n * 0.1 + 0.3)
	local list = {}
	for i = 1, n do
		list[i] = { bolt = Item(a, C, o.item or "bolt", i), ring = a:Box(V(0.14, 1, 1), C.g, N, 0.9, ROUND) }
	end
	a.step = function(t)
		for i, e in list do
			local from = (i - 1) * 0.1
			local spot = Around(at, i * 2.4, r * (0.25 + 0.65 * (i % 3) / 2))
			local k = K(t, from, 0.2)
			e.bolt:Set(spot * A(0, i, 0), if k <= 0 or k >= 1 then 0 else r * 0.24 * (if floor(t * 30) % 2 == 0 then 1 else 0.85))
			local q = K(t, from, 0.4)
			e.ring:Size(V(0.14, r * 0.7 * Out(q) + 0.1, r * 0.7 * Out(q) + 0.1))
			e.ring:Set(CF(spot.Position + V(0, 0.2 + i * 0.012, 0)) * A(0, 0, pi / 2), if q <= 0 then 0 else 1)
			e.ring:Show(1 - q)
		end
	end
end

-- two huge horns grow out of the ground and hook inward
function F.horns(C, at, r, o)
	local a = Stage.Act(1.1)
	local base = Face(at)
	local parts = o.n or 8
	local list = {}
	for i = -1, 1, 2 do
		list[i] = {}
		for q = 1, parts do
			list[i][q] = a:Prop({ { V(2.3 - q * 0.2, 1.7, 2.3 - q * 0.2), CF(), if q == parts then C.g elseif q % 2 == 0 then C.l else C.m, if q == parts then N else S }, { V(2.5 - q * 0.2, 0.3, 2.5 - q * 0.2), CF(0, 0.7, 0), C.d } })
		end
	end
	local s = r * 0.18
	a.step = function(t)
		local up, gone = Out(K(t, 0, 0.24)), In(K(t, 0.72, 0.35))
		local swing = In(K(t, 0.24, 0.12)) * 0.4
		for i, horn in list do
			local cf = base * CF(i * r * 0.62, -gone * r, 0) * A(0, 0, -i * (0.75 - swing))
			for q, th in horn do
				cf *= CF(0, 0.75 * s, 0)
				th:Set(cf, if up * parts < q - 1 then 0 else s)
				cf *= CF(0, 0.75 * s, 0) * A(0, 0, i * ((o.curl or 0.3) + swing * 0.1))
			end
		end
	end
end

-- little lights wander around it like will-o'-the-wisps, each on its own way
function F.wisps(C, at, r, o)
	local n = Few(o.n or 9)
	local a = Stage.Act(1.5)
	local list = Many(a, C, n, o.item or "wisp")
	a.step = function(t)
		for i, th in list do
			local w = t * (2 + R(i) * 2) * (if i % 2 == 0 then 1 else -1) + i * 2
			local far = r * (0.35 + 0.6 * abs(sin(t * 1.7 + i)))
			local dir = if i % 2 == 0 then pi / 2 else -pi / 2
			th:Set(Around(at, w, far, r * (0.25 + 0.55 * R(i, 1) + 0.18 * sin(t * 5 + i))) * A(0, dir, 0), r * 0.15 * min(1, t * 6) * (1 - In(K(t, 1.05 + R(i, 2) * 0.2, 0.24))))
		end
	end
end

-- a fan of long tails unfolds behind it and whips together
function F.tails(C, at, r, o)
	local n, links = o.n or 9, 5
	local a = Stage.Act(1.35)
	local base = Face(at)
	local list = {}
	for i = 1, n do
		list[i] = {}
		for q = 1, links do
			list[i][q] = a:Box(V(1.15 + sin(q / links * pi) * 0.9, 1.9, 0.7), if q == links then C.l elseif q % 2 == 0 then C.g else C.m, if q >= links - 1 then N else S, 0.92)
		end
	end
	local s = r * 0.17
	a.step = function(t)
		local open, clap, gone = Back(K(t, 0, 0.32)), In(K(t, 0.72, 0.14)), K(t, 0.98, 0.35)
		for i, tail in list do
			local x = (i - 0.5) / n * 2 - 1
			local cf = base * CF(0, 0.4, 0) * A(0, 0, -x * 1.3 * open * (1 - clap * 0.8))
			for q, th in tail do
				cf *= CF(0, 0.85 * s, 0)
				th:Set(cf, max(0.02, s * min(1, t * 8) * (1 - gone)))
				cf *= CF(0, 0.85 * s, 0) * A(-0.1 - clap * 0.28, 0, -x * 0.12 + sin(t * 7 + q * 0.8 + i) * 0.13)
			end
		end
	end
end

-- a cage of bars rises and meets at the top
function F.cage(C, at, r, o)
	local n = o.n or 9
	local a = Stage.Act(1.25)
	local low, high = {}, {}
	for i = 1, n do
		low[i] = a:Box(V(1, 1, 1), C.m, o.mat or ICE, 0.95)
		high[i] = a:Box(V(1, 1, 1), C.g, N)
	end
	local top = Item(a, C, o.item or "gem")
	a.step = function(t)
		local k, gone = Out(K(t, 0, 0.26)), In(K(t, 0.88, 0.34))
		for i = 1, n do
			local w = i / n * TAU
			local foot, knee = Around(at, w, r * 0.82 * (1 + gone)).Position, Around(at, w, r * 0.72 * (1 + gone), r * 0.85).Position
			Seg(low[i], foot, knee, max(0.05, r * 0.085 * (1 - gone)), min(1, k * 1.6))
			Seg(high[i], knee, at + V(0, r * 1.35 + gone * r, 0), max(0.05, r * 0.06 * (1 - gone)), K(k, 0.6, 0.4))
		end
		top:Set(CF(at + V(0, r * 1.4 + gone * r, 0)) * A(0, t * 5, 0), if k < 0.95 then 0 else r * 0.16 * (1 - gone))
	end
end

-- two giant tusks come down and cross
function F.tusks(C, at, r, o)
	local a = Stage.Act(1.1)
	local base = Face(at)
	local list = {}
	for i = -1, 1, 2 do
		list[i] = {}
		for q = 1, 7 do
			list[i][q] = a:Prop({ { V(1.9 - q * 0.2, 1.5, 1.9 - q * 0.2), CF(), if q == 7 then C.g else C.l, if q == 7 then N else S }, { V(2 - q * 0.2, 0.25, 2 - q * 0.2), CF(0, 0.6, 0), if q < 3 then C.m else C.l } })
		end
	end
	local s = r * 0.2
	a.step = function(t)
		local down = In(K(t, 0, 0.17))
		local gone = In(K(t, 0.7, 0.38))
		for i, tusk in list do
			local cf = base * CF(i * r * 0.55, r * (1.55 + (1 - down) * 1.6) + gone * r * 2, 0) * A(0, 0, pi + i * 0.5)
			for q, th in tusk do
				cf *= CF(0, 0.62 * s, 0)
				th:Set(cf, s)
				th:Show(1 - gone)
				cf *= CF(0, 0.62 * s, 0) * A(0, 0, -i * -0.16)
			end
		end
	end
end

-- a glass ball with a storm inside; it cracks open
function F.globe(C, at, r, o)
	local a = Stage.Act(1.4)
	local ball = a:Prop({ { V(2, 2, 2), CF(), C.l, ICE, 0.4, BALL }, { V(1.5, 0.4, 1.5), CF(0, -0.95, 0), C.d }, { V(0.25, 0.5, 0.2), CF(-0.5, 0.55, 0.6), WHITE, N } })
	local n = Few(o.n or 16)
	local bits = Many(a, C, n, o.item or "snow")
	local mid = CF(at + V(0, r * 0.75, 0))
	a.step = function(t)
		local big = Back(K(t, 0, 0.25))
		local out = Out(K(t, 0.72, 0.6))
		ball:Set(mid * Face(at).Rotation * A(0, 0, if t > 0.45 and t < 0.72 then sin(t * 90) * 0.06 else 0), if t > 0.72 then 0 else max(0.02, r * 0.7 * big))
		for i, th in bits do
			local far = r * (0.55 * math.sqrt(R(i)) * big + out * (0.7 + R(i, 1)))
			th:Set(mid * A(0, t * 9 + i * 2.4, 0) * CF(0, (R(i, 2) - 0.5) * r * (0.9 + out) - out * r * 0.45, -far) * A(t * 5, 0, i), r * 0.075 * (1 - K(t, 1.05, 0.34)))
		end
	end
end

-- paw prints (hooves, stars ...) run once around the place and meet in the middle
function F.prints(C, at, r, o)
	local n = Few(o.n or 12)
	local a = Stage.Act(1.2)
	local list = Many(a, C, n, o.item or "print")
	a.step = function(t)
		for i, th in list do
			local k = (i - 1) / n
			local w = k * TAU * 1.25
			th:Set(Around(at, w, r * (0.95 - k * 0.7), 0.24) * A(0, pi / 2 + 0.4, 0) * (if o.stand then A(pi / 2, 0, 0) else CF()), Pop(t, k * 0.5, 0.06, 0.32, 0.25) * r * (o.size or 0.24))
		end
	end
end

-- balls of snow (or rock, or fire) roll over it, each bigger than the last
function F.avalanche(C, at, r, o)
	local n = Few(o.n or 11)
	local a = Stage.Act(1.25)
	local list = Many(a, C, n, o.item or "hail")
	local base = Face(at) * A(0, 0.7, 0)
	a.step = function(t)
		for i, th in list do
			local k = K(t, i / n * 0.4, 0.75)
			local x = (R(i) * 2 - 1) * r * 0.85
			local s = r * (0.12 + 0.17 * R(i, 1)) * (0.5 + k * 0.7)
			th:Set(base * CF(x, s * 0.8 + abs(sin(k * 9 + i)) * r * 0.22 * (1 - k), r * (1.35 - k * 2.7)) * A(-k * 14, 0, 0), if k <= 0 or k >= 1 then 0 else s * min(1, (1 - k) * 6))
		end
	end
end

-- a ribbon draws a loop in the air around it
function F.ribbon(C, at, r, o)
	local n = Few(o.n or 26)
	local loops = o.loops or 2
	local a = Stage.Act(1.2)
	local list = {}
	for i = 1, n do
		list[i] = a:Box(V(1, 1, 1), if o.rainbow then rainbow(i, n) elseif i % 5 == 0 then C.l elseif i % 2 == 0 then C.g else C.m, if o.soft then S else N)
	end
	local base = Face(at) * CF(0, r * 0.62, 0)
	local function place(k: number): Vector3
		local w = k * TAU * loops
		return (base * CF(sin(w) * r * 0.95, sin(w * 1.5 + 0.6) * r * 0.45, cos(w) * r * 0.7)).Position
	end
	a.step = function(t)
		local head = Out(K(t, 0, 0.75)) * 1.1
		for i, th in list do
			local k = head - (i - 1) / n * 0.75
			if k <= 0.03 or k > 1.1 then
				th:Hide()
			else
				local e = place(k - 0.75 / n - 0.004)
				Seg(th, e, place(k), max(0.05, r * 0.14 * (1 - i / n * 0.7) * (1 - K(t, 0.85, 0.33))))
			end
		end
	end
end

-- the ground glows and boils: a pool with bubbles and small spurts
function F.lava(C, at, r, o)
	local a = Stage.Act(1.5)
	local pool = {}
	for i = 1, 7 do
		pool[i] = a:Prop({ { V(0.2, 3, 3), A(0, 0, pi / 2), C.d, ROCK, 1, ROUND }, { V(0.24, 2.5, 2.5), A(0, 0, pi / 2), C.g, N, 1, ROUND }, { V(0.28, 1.4, 1.4), A(0, 0, pi / 2), C.l, N, 1, ROUND } })
	end
	local n = Few(o.n or 12)
	local blobs = {}
	for i = 1, n do
		blobs[i] = a:Box(V(1.6, 1.6, 1.6), if i % 3 == 0 then C.l else C.g, N, 1, BALL)
	end
	a.step = function(t)
		local gone = In(K(t, 1.15, 0.34))
		for i, th in pool do
			th:Set(Around(at, i * 1.05, if i == 7 then 0 else r * 0.55, 0.14 + i * 0.012), max(0.02, r * (if i == 7 then 0.36 else 0.24) * Back(K(t, (i % 7) * 0.025, 0.2)) * (1 - gone)))
		end
		for i, th in blobs do
			local k = (t * 1.5 + R(i)) % 1
			th:Set(Around(at, i * 2.4, r * 0.8 * math.sqrt(R(i, 1)), sin(k * pi) * r * (0.35 + 0.6 * R(i, 2))), if t < 0.08 then 0 else r * (0.07 + 0.09 * R(i, 3)) * (1 - gone) * (1 - k * 0.4))
		end
	end
end

-- a glowing hoof (or moon) is burnt into the ground
function F.brand(C, at, r, o)
	local a = Stage.Act(1.5)
	local base = Face(at)
	local iron, mark = {}, {}
	for i = -4, 4 do
		local w = i / 4 * 2.35
		local cf = CF(sin(w) * 2.6, 0, cos(w) * -2.6) * A(0, -w, 0)
		table.insert(iron, { V(1.7, 1.3, 1.2), cf, if abs(i) == 4 then C.l else C.d, MT })
		table.insert(mark, { V(1.75, 0.16, 1.25), cf, if i % 2 == 0 then C.g else C.l, N })
	end
	local up, down = a:Prop(iron), a:Prop(mark)
	local smoke = Many(a, C, Few(6), o.item or "flame")
	a.step = function(t)
		local fall, lift = In(K(t, 0, 0.16)), In(K(t, 0.4, 0.3))
		local s = r * 0.3
		up:Set(base * CF(0, (1 - fall) * r * 2 + lift * r * 2 + 0.6 * s, 0), s)
		up:Show(1 - lift)
		down:Set(base * CF(0, 0.22, 0), if t < 0.16 then 0 else s)
		down:Show(1 - K(t, 1.1, 0.4))
		for i, th in smoke do
			local w = ((i - 0.5) / #smoke * 2 - 1) * 2.35
			th:Set(base * CF(sin(w) * 2.6 * s, 0.2, cos(w) * -2.6 * s), Pop(t, 0.3 + i * 0.04, 0.12, 0.35, 0.3) * r * 0.16)
		end
	end
end

-- bars of sound in a circle that jump up and down
function F.equalizer(C, at, r, o)
	local n = Few(o.n or 18)
	local a = Stage.Act(1.35)
	local list = {}
	for i = 1, n do
		list[i] = { bar = a:Box(V(1, 1, 1), if i % 3 == 0 then C.l elseif i % 3 == 1 then C.g else C.m, N), cap = a:Box(V(r * 0.24, 0.3, r * 0.14), C.l, N) }
	end
	a.step = function(t)
		local gone = In(K(t, 1.05, 0.3))
		for i, e in list do
			local h = max(0.1, r * (0.15 + 0.85 * abs(sin(t * 11 + i * 1.7) * cos(t * 5 + i * 0.6))) * min(1, t * 8) * (1 - gone))
			local cf = Around(at, i / n * TAU, r * 0.85)
			e.bar:Size(V(r * 0.2, h, r * 0.1))
			e.bar:Set(cf * CF(0, h / 2, 0))
			e.cap:Set(cf * CF(0, h + 0.5 + 0.4 * sin(t * 11), 0), if gone > 0.6 then 0 else 1)
		end
	end
end

-- thin threads of light cut through from all sides at once
function F.threads(C, at, r, o)
	local n = o.n or 11
	local a = Stage.Act(0.95)
	local list = {}
	local mid = at + V(0, r * 0.55, 0)
	for i = 1, n do
		local way = V(cos(i * 2.4), (R(i) - 0.5) * 1.3, sin(i * 2.4)).Unit
		local off = V(R(i, 1) - 0.5, R(i, 2) - 0.3, R(i, 3) - 0.5) * r * 0.6
		list[i] = { th = a:Box(V(1, 1, 1), if i % 2 == 0 then C.l else C.g, N), p = mid + off - way * r * 1.25, q = mid + off + way * r * 1.25, from = i * 0.028 }
	end
	a.step = function(t)
		for _, e in list do
			local p = e.p:Lerp(e.q, In(K(t, 0.5 + e.from * 0.5, 0.2)))
			Seg(e.th, p, e.q, max(0.05, 0.2 * (1 + 2 * (1 - K(t, e.from, 0.18)))), K(t, e.from, 0.07))
		end
	end
end

-- a stone ball splits open and shows what grows inside
function F.geode(C, at, r, o)
	local a = Stage.Act(1.4)
	local base = Face(at)
	local half = {}
	for i = -1, 1, 2 do
		half[i] = a:Prop({ { V(4, 4, 4), CF(i * 0.4, 0, 0), Color3.fromRGB(104, 96, 110), ROCK, 1, BALL }, { V(0.5, 3.4, 3.4), CF(-i * 1.55, 0, 0), C.m, ICE, 1, ROUND }, { V(0.6, 2.4, 2.4), CF(-i * 1.6, 0, 0), C.g, N, 1, ROUND } })
	end
	local n = Few(o.n or 12)
	local bits = Many(a, C, n, o.item or "crystal")
	a.step = function(t)
		local s = r * 0.24
		local fall, open, gone = In(K(t, 0, 0.15)), Back(K(t, 0.24, 0.22)), In(K(t, 1.05, 0.33))
		for i, th in half do
			th:Set(base * CF(i * open * 2.6 * s, 2 * s + (1 - fall) * r * 2, 0) * A(0, i * open * 0.7, -i * open * 0.55), max(0.02, s * (1 - gone)))
		end
		for i, th in bits do
			local w = (i - 0.5) / n * 2 - 1
			th:Set(base * CF(w * r * 0.35 * open, 0.3, (R(i) - 0.5) * r * 0.5) * A((R(i, 1) - 0.5) * 0.8, i, -w * 1.1), if t < 0.27 then 0 else Pop(t, 0.27 + R(i, 2) * 0.12, 0.12, 0.5, 0.33) * r * 0.24)
		end
	end
end

-- squares turn inside each other and grow like in a kaleidoscope
function F.prism(C, at, r, o)
	local n = o.n or 5
	local a = Stage.Act(1.2)
	local base = Face(at) * CF(0, r * 0.7, 0)
	local list = {}
	for q = 1, n do
		list[q] = {}
		for i = 1, 4 do
			list[q][i] = a:Box(V(1, 1, 1), if o.rainbow then rainbow(q, n) elseif q % 2 == 0 then C.l else C.g, N)
		end
	end
	a.step = function(t)
		local gone = In(K(t, 0.85, 0.34))
		for q, frame in list do
			local half = r * 0.95 * q / n * Back(K(t, (q - 1) * 0.05, 0.3)) * (1 + gone * 0.5)
			local cf = base * A(0, 0, t * (if q % 2 == 0 then 2.6 else -2.6) + q * 0.3)
			for i, th in frame do
				th:Size(V(half * 2 + 0.5, 0.5, 0.4))
				th:Set(cf * A(0, 0, i * pi / 2) * CF(0, half, q * 0.25), if t < (q - 1) * 0.05 then 0 else 1)
				th:Show(1 - gone)
			end
		end
	end
end

-- waves of sand (or grass) roll outward, one hill behind the other
function F.dunes(C, at, r, o)
	local a = Stage.Act(1.25)
	local list = {}
	local n = Few(8)
	for q = 1, 3 do
		for i = 1, n do
			table.insert(list, { th = a:Prop({ { V(3.4, 1.5, 2.2), CF(0, 0.2, 0) * A(0.5, 0, 0), if q == 2 then C.l else C.m, Enum.Material.Sand }, { V(3.3, 0.5, 1), CF(0, 1, -0.5) * A(0.2, 0, 0), C.g, Enum.Material.Sand } }), w = (i + q * 0.5) / n * TAU, q = q })
		end
	end
	a.step = function(t)
		for _, e in list do
			local k = K(t, (e.q - 1) * 0.16, 0.85)
			local far = r * (0.15 + Out(k))
			e.th:Set(Around(at, e.w, far, sin(k * pi) * r * 0.08), if k <= 0 or k >= 1 then 0 else far * TAU / n / 3.4 * (0.4 + 0.6 * sin(k * pi)))
		end
	end
end

-- a scorpion's tail rises behind it and stabs down
function F.sting(C, at, r, o)
	local a = Stage.Act(1.15)
	local n = o.n or 1
	local tails = {}
	for i = 1, n do
		tails[i] = {}
		for q = 1, 8 do
			tails[i][q] = a:Prop(if q == 8 then { { V(1.5, 1.5, 1.5), CF(), C.m, S, 1, BALL }, { V(0.6, 1.9, 0.6), CF(0, 1.4, 0), C.g, N } } else { { V(1.9 - q * 0.12, 1.2, 1.9 - q * 0.12), CF(), if q % 2 == 0 then C.m else C.d }, { V(0.5, 0.6, 0.4), CF(0, 0, 0.95), C.g, N } })
		end
	end
	local base = Face(at)
	local s = r * (if n == 1 then 0.24 else 0.15)
	a.step = function(t)
		for i, tail in tails do
			local from = (i - 1) * 0.12
			local up, stab, gone = Out(K(t, from, 0.2)), In(K(t, from + 0.24, 0.09)), In(K(t, 0.78, 0.35))
			local foot = if n == 1 then base * CF(r * 0.95, 0, 0) * A(0, pi / 2, 0) else Around(at, i / n * TAU, r * 0.9) * A(0, pi, 0) * A(0, pi, 0)
			local cf = foot * CF(0, -gone * r, 0) * A(if n == 1 then 0.2 else 0.2, 0, 0)
			for q, th in tail do
				th:Set(cf, if up * 8 < q - 1 then 0 else s)
				cf *= CF(0, 1.15 * s, 0) * A((if n == 1 then -1 else 1) * (0.12 + q * 0.045 + stab * 0.13), 0, 0)
			end
		end
	end
end

-- black spots pop up everywhere, each with a glowing rim
function F.spots(C, at, r, o)
	local n = Few(o.n or 16)
	local a = Stage.Act(1.05)
	local list = Many(a, C, n, o.item or "spot")
	a.step = function(t)
		for i, th in list do
			local k = Pop(t, i / n * 0.3, 0.07, 0.25, 0.22)
			th:Set(Around(at, i * 2.4, r * math.sqrt(i / n), 0.25 + k * r * 0.12 + i * 0.008), k * r * (0.09 + 0.1 * R(i)))
		end
	end
end

-- arches of fire leap out of the ground and back, like on the sun
function F.flares(C, at, r, o)
	local n, parts = o.n or 5, 7
	local a = Stage.Act(1.25)
	local list = {}
	for i = 1, n do
		list[i] = {}
		for q = 1, parts do
			list[i][q] = a:Box(V(1, 1, 1), if q % 3 == 0 then C.l elseif q % 3 == 1 then C.g else C.m, N)
		end
	end
	local core = a:Box(V(2, 2, 2), C.g, N, 1, BALL)
	a.step = function(t)
		core:Set(CF(at), max(0.02, r * 0.33 * Back(K(t, 0, 0.2)) * (1 - In(K(t, 0.9, 0.3)))))
		for i, arch in list do
			local from = (i - 1) * 0.07
			local head, tail = Out(K(t, from, 0.4)), In(K(t, from + 0.42, 0.42))
			local w = i / n * TAU
			local function place(k: number): Vector3
				return (CF(at) * A(0, w + (k - 0.5) * 1.1, 0) * CF(0, sin(k * pi) * r * (0.6 + 0.3 * (i % 2)), -r * (0.25 + 0.8 * sin(k * pi * 0.5 + 0.4)))).Position
			end
			for q, th in arch do
				local k0, k1 = max(tail, (q - 1) / parts), min(head, q / parts)
				if k1 - k0 < 0.01 then
					th:Hide()
				else
					Seg(th, place(k0), place(k1), r * 0.12 * (0.6 + 0.6 * sin(q / parts * pi)))
				end
			end
		end
	end
end

-- a crater: the rim is pushed up, dust and blocks fly, the middle glows
function F.crater(C, at, r, o)
	local n = o.n or 12
	local a = Stage.Act(1.35)
	local rim, bits = {}, Many(a, C, Few(9), "rock")
	for i = 1, n do
		rim[i] = a:Prop({ { V(2.7, 2, 1.5), CF(0, 0.4, 0) * A(-0.6, 0, 0), if i % 2 == 0 then C.m else C.d, ROCK }, { V(2.4, 0.5, 0.4), CF(0, 0.7, 0.9), C.g, N } })
	end
	local pit = a:Box(V(0.2, 2, 2), C.d, S, 1, ROUND)
	local glow = a:Box(V(0.22, 1.2, 1.2), C.g, N, 1, ROUND)
	a.step = function(t)
		local k, gone = Back(K(t, 0, 0.17)), In(K(t, 1, 0.34))
		for i, th in rim do
			th:Set(Around(at, i / n * TAU, r * 0.8 * (0.5 + 0.5 * k), -gone * 2), max(0.02, r * 0.8 * TAU / n / 2.7 * k * (0.8 + 0.4 * R(i))))
		end
		pit:Set(CF(at + V(0, 0.14, 0)) * A(0, 0, pi / 2), max(0.02, r * 0.75 * k * (1 - gone)))
		glow:Set(CF(at + V(0, 0.18, 0)) * A(0, 0, pi / 2), max(0.02, r * 0.75 * k * (1 - K(t, 0.3, 0.7))))
		for i, th in bits do
			local q = K(t, 0, 0.9)
			th:Set(Around(at, i * 2.4, r * q * (0.8 + R(i)), 0.4 + max(0, sin(min(1, q * 1.2) * pi)) * r * (0.8 + R(i, 1))) * A(t * 8, i, t * 5), r * 0.1 * (1 - K(t, 0.75, 0.2)))
		end
	end
end

-- shafts of light fall on it from above
function F.shafts(C, at, r, o)
	local n = o.n or 7
	local a = Stage.Act(1.4)
	local list = {}
	for i = 1, n do
		list[i] = a:Prop({ { V(12, 1.3, 1.3), CF(0, 6, 0) * A(0, 0, pi / 2), C.g, N, 0.2, ROUND }, { V(12, 0.4, 0.4), CF(0, 6, 0) * A(0, 0, pi / 2), C.l, N, 0.6, ROUND }, { V(0.2, 2.4, 2.4), CF(0, 0.15, 0) * A(0, 0, pi / 2), C.g, N, 0.9, ROUND } })
	end
	a.step = function(t)
		for i, th in list do
			local k = K(t, i * 0.05, 0.16)
			local gone = K(t, 0.9 + i * 0.03, 0.26)
			th:Set(Around(at, i / n * TAU + t * 0.7, if i == n then 0 else r * 0.72) * A(0, 0, sin(i * 3) * 0.12), if k <= 0 then 0 else r * 0.2 * Back(k))
			th:Show(1 - gone)
		end
	end
end

-- the sun rises behind it: a half disc with rays, on a line of horizon
function F.sunrise(C, at, r, o)
	local a = Stage.Act(1.6)
	local base = Face(at)
	local sun = a:Prop({ { V(0.5, 4.4, 4.4), A(0, pi / 2, 0), C.g, N, 1, ROUND }, { V(0.6, 3.2, 3.2), A(0, pi / 2, 0), C.l, N, 1, ROUND } })
	local n = o.n or 9
	local rays = {}
	for i = 1, n do
		rays[i] = a:Prop({ { V(0.9, 1.4, 0.3), CF(0, 0.7, 0), C.g, N }, { V(0.5, 1.4, 0.32), CF(0, 2, 0), C.m, N } })
	end
	local line = a:Box(V(r * 2.6, 0.3, 0.5), C.l, N)
	a.step = function(t)
		local up, gone = Out(K(t, 0.08, 0.55)), In(K(t, 1.2, 0.38))
		local y = -r * 0.5 + up * r * 0.95
		line:Set(base * CF(0, 0.25, 0.4), max(0.02, Out(K(t, 0, 0.2)) * (1 - gone)))
		sun:Set(base * CF(0, y, r * 0.15), max(0.02, r * 0.2 * (1 - gone)))
		for i, th in rays do
			local w = ((i - 0.5) / n * 2 - 1) * 1.45
			th:Set(base * CF(0, y, r * 0.15) * A(0, 0, w) * CF(0, r * (0.52 + 0.06 * sin(t * 12 + i * 2)), 0), if t < 0.2 then 0 else r * (0.12 + 0.07 * (i % 2)) * Back(K(t, 0.2 + abs(w) * 0.1, 0.2)) * (1 - gone))
		end
	end
end

-- a black sun with a burning rim
function F.eclipse(C, at, r, o)
	local a = Stage.Act(1.5)
	local base = Face(at) * CF(0, r * 0.95, 0)
	local n = 16
	local rim = {}
	for i = 1, n do
		rim[i] = a:Prop({ { V(1.2, 0.8, 0.3), CF(), C.l, N }, { V(0.7, 1, 0.3), CF(0, 0.75, 0), C.g, N }, { V(0.3, 1, 0.3), CF(0, 1.6, 0), C.m, N } })
	end
	local disc = a:Box(V(0.6, 2, 2), BLACK, S, 1, ROUND)
	local bead = a:Prop({ { V(0.4, 3.2, 0.4), CF(), WHITE, N }, { V(3.2, 0.4, 0.4), CF(), WHITE, N }, { V(1.1, 1.1, 1.1), CF(), WHITE, N, 1, BALL } })
	a.step = function(t)
		local k, gone = Back(K(t, 0, 0.25)), In(K(t, 1.12, 0.36))
		local size = r * 0.55 * k * (1 - gone)
		disc:Set(base * CF(0, 0, 0.3) * A(0, pi / 2, 0), max(0.02, size))
		for i, th in rim do
			th:Set(base * A(0, 0, i / n * TAU + t * 0.5) * CF(0, size * 1.02, 0), if t < 0.18 then 0 else r * 0.17 * (0.6 + 0.7 * abs(sin(t * 6 + i * 2.1))) * (1 - gone))
		end
		bead:Set(base * CF(size * 0.72, size * 0.72, 0.7) * A(0, 0, t * 2), Pop(t, 0.55, 0.1, 0.12, 0.3) * r * 0.16)
	end
end

-- a chain is thrown around it and pulled tight
function F.chain(C, at, r, o)
	local n = Few(o.n or 20)
	local a = Stage.Act(1.2)
	local list = {}
	for i = 1, n do
		list[i] = a:Prop({ { V(1.5, 0.35, 0.35), CF(0, 0, 0.45), C.l, MT }, { V(1.5, 0.35, 0.35), CF(0, 0, -0.45), C.l, MT }, { V(0.35, 0.35, 1.2), CF(0.7, 0, 0), C.g, MT }, { V(0.35, 0.35, 1.2), CF(-0.7, 0, 0), C.g, MT } })
	end
	a.step = function(t)
		local run, pull, gone = Out(K(t, 0, 0.35)), Back(K(t, 0.42, 0.14)), In(K(t, 0.88, 0.3))
		for i, th in list do
			local k = i / n
			local far = r * (1 - 0.5 * pull)
			th:Set(Around(at, k * TAU * 1.0, far, r * 0.35 + sin(k * TAU * 2 + t * 4) * r * 0.12 * (1 - pull) - gone * 2) * A((i % 2) * pi / 2, 0, 0), if k > run then 0 else far * TAU / n / 1.35 * (1 - gone))
		end
	end
end

-- the moon goes through its phases in an arc over the place
function F.phases(C, at, r, o)
	local n = o.n or 5
	local a = Stage.Act(1.6)
	local base = Face(at)
	local list = {}
	for i = 1, n do
		list[i] = { moon = a:Prop({ { V(0.4, 2.4, 2.4), A(0, pi / 2, 0), C.l, N, 1, ROUND }, { V(0.42, 0.6, 0.6), CF(0.4, 0.3, 0.03) * A(0, pi / 2, 0), C.g, S, 1, ROUND } }), dark = a:Box(V(0.5, 2.5, 2.5), C.d, S, 1, ROUND) }
	end
	a.step = function(t)
		local gone = In(K(t, 1.2, 0.36))
		for i, e in list do
			local x = (i - 0.5) / n * 2 - 1
			local s = r * (0.2 - 0.05 * abs(x)) * Back(K(t, i * 0.07, 0.16)) * (1 - gone)
			local cf = base * CF(x * r * 1.05, r * (1.25 - x * x * 0.6) - gone * r, 0)
			e.moon:Set(cf, if t < i * 0.07 then 0 else max(0.02, s))
			local cover = x * 2.4 -- how much of it is dark: none in the middle
			e.dark:Set(cf * CF((if x < 0 then 1 else -1) * (2.4 - abs(cover)) * s * 0.95, 0, 0.12) * A(0, pi / 2, 0), if abs(x) < 0.1 or t < i * 0.07 then 0 else max(0.02, s))
		end
	end
end

-- a forest grows at once and drops its leaves
function F.forest(C, at, r, o)
	local n = o.n or 8
	local a = Stage.Act(1.4)
	local trees, leaves = Many(a, C, n, o.item or "tree"), Many(a, C, Few(9), "leaf")
	a.step = function(t)
		for i, th in trees do
			th:Set(Around(at, i * 2.4, r * (0.25 + 0.7 * math.sqrt((i - 0.5) / n))) * A(sin(t * 9 + i) * 0.05, i, sin(t * 8 + i) * 0.06), Pop(t, i * 0.035, 0.16, 0.6, 0.3) * r * (0.17 + 0.08 * R(i)))
		end
		for i, th in leaves do
			local k = K(t, 0.15 + i * 0.03, 0.9)
			th:Set(Around(at, i * 1.7 + t, r * (0.3 + 0.8 * R(i)), r * (1.1 - k)) * A(sin(t * 7 + i), t * 2, cos(t * 6 + i)), if k <= 0 or k >= 1 then 0 else r * 0.1)
		end
	end
end

-- a lance of light goes straight through, from the sky into the ground
function F.lance(C, at, r, o)
	local n = o.n or 1
	local a = Stage.Act(1)
	local list = {}
	for i = 1, n do
		list[i] = a:Prop({ { V(0.7, 9, 0.7), CF(0, 6.5, 0), C.l, o.mat or S }, { V(1.5, 1.5, 0.5), CF(0, 2.4, 0) * A(0, 0, 0.785), C.g, N }, { V(0.9, 2.6, 0.5), CF(0, 1.2, 0), C.g, N }, { V(2.8, 0.4, 0.5), CF(0, 3.7, 0), C.m } })
	end
	local base = Face(at)
	a.step = function(t)
		for i, th in list do
			local from = (i - 1) * 0.07
			local down = In(K(t, from, 0.12))
			local spot = if n == 1 then base else base * CF(((i - 0.5) / n * 2 - 1) * r * 0.9, 0, sin(i * 2) * r * 0.3)
			th:Set(spot * CF(0, (1 - down) * r * 3, 0) * A(0, 0, 0.16 * sin(i * 2) + sin(t * 45) * 0.06 * (1 - K(t, from + 0.12, 0.3)) * down), if t < from then 0 else r * (if n == 1 then 0.2 else 0.14))
			th:Show(1 - K(t, 0.72, 0.27))
		end
	end
end
return F
