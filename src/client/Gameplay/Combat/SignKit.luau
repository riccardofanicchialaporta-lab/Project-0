--!nonstrict
-- Small things that the figures of SignShapes are made of: items (what flies, grows or falls) and helpers.
-- C is always the palette of one pet: { m = main, l = light, d = dark, g = glow }.
local Combat = script.Parent
local Stage = require(Combat:WaitForChild("FxStage"))
local Props = require(Combat:WaitForChild("FxProps"))

local M = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local N, S, ICE, ROCK, MT, WOOD = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Glass, Enum.Material.Slate, Enum.Material.Metal, Enum.Material.Wood
local BALL, WEDGE, ROUND = Enum.PartType.Ball, Enum.PartType.Wedge, Enum.PartType.Cylinder
local pi, sin, cos = math.pi, math.sin, math.cos
local WHITE = Color3.new(1, 1, 1)
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- a sharp point: two wedges back to back, w wide, h high, standing on y
local function tip(list, w: number, h: number, deep: number, y: number, color: Color3, mat: any?, lean: CFrame?)
	for i = 0, 1 do
		table.insert(list, { V(deep, h, w / 2), (lean or CF()) * CF(0, y + h / 2, 0) * A(0, pi / 2 + i * pi, 0) * CF(0, 0, -w / 4), color, mat or S, 1, WEDGE })
	end
	return list
end
M.Tip = tip

-- Items: about 2 studs big, centred, or standing on their origin when they grow (spike, tree, horn ...)
local I = {}
function I.cube(c)
	return { { V(1, 1, 1), CF(), c.g, N } }
end
function I.gem(c)
	return { { V(1.3, 1.3, 1.3), A(0.615, 0, 0.785), c.m, ICE, 0.85 }, { V(0.75, 0.75, 0.75), A(0.615, 0, 0.785), c.g, N } }
end
function I.ball(c)
	return { { V(1.6, 1.6, 1.6), CF(), c.m, S, 1, BALL } }
end
function I.light(c)
	return { { V(1.2, 1.2, 1.2), CF(), c.g, N, 1, BALL } }
end
function I.bubble(c)
	return { { V(2, 2, 2), CF(), c.l, ICE, 0.45, BALL }, { V(0.45, 0.45, 0.45), CF(-0.5, 0.6, 0.5), WHITE, N, 1, BALL } }
end
function I.spike(c)
	return tip(tip({}, 1.5, 3.6, 0.9, 0, c.m), 0.75, 2.6, 1, 1.4, c.g, N)
end
function I.icicle(c)
	return tip(tip({}, 1.5, 4.2, 0.9, 0, c.m, ICE), 0.8, 2.4, 1, 1.4, c.l, ICE, A(0, 0, 0.06))
end
function I.leaf(c)
	return { { V(1.1, 0.16, 1.7), CF(), c.m }, { V(0.7, 0.17, 0.7), CF(0, 0, -0.95) * A(0, 0.785, 0), c.m }, { V(0.16, 0.2, 2), CF(0, 0.02, 0), c.l } }
end
function I.petal(c)
	return { { V(1.7, 0.2, 2.2), CF(), c.g }, { V(1.2, 0.21, 1.2), CF(0, 0, -1.1) * A(0, 0.785, 0), c.g:Lerp(WHITE, 0.25) }, { V(0.5, 0.24, 2), CF(0, 0.02, 0.5), c.l } }
end
function I.coin(c)
	return { { V(0.34, 2, 2), A(0, 0, pi / 2), c.g, MT, 1, ROUND }, { V(0.4, 1.4, 1.4), A(0, 0, pi / 2), c.l, MT, 1, ROUND } }
end
function I.feather(c)
	return { { V(0.9, 0.12, 2.6), CF(), c.m }, { V(0.14, 0.16, 3.6), CF(0, 0, 0.3), c.l }, { V(0.65, 0.13, 0.65), CF(0, 0, -1.3) * A(0, 0.785, 0), c.g } }
end
function I.rock(c)
	return { { V(1.7, 1.4, 1.6), A(0.2, 0.5, 0.1), c.m, ROCK }, { V(1, 0.9, 1.1), CF(0.7, 0.3, 0.3) * A(0.3, 1.1, 0.4), c.d, ROCK } }
end
function I.star(c)
	return { { V(0.5, 2.2, 0.35), CF(), c.g, N }, { V(0.5, 2.2, 0.35), A(0, 0, pi * 2 / 5), c.g, N }, { V(0.5, 2.2, 0.35), A(0, 0, -pi * 2 / 5), c.l, N } }
end
function I.flame(c)
	return { { V(1.3, 1.5, 1.3), CF(0, 0.6, 0) * A(0, 0.78, 0), c.m, N }, { V(0.8, 1.6, 0.8), CF(0.1, 1.7, 0) * A(0.1, 0.3, 0.2), c.g, N }, { V(0.4, 1, 0.4), CF(-0.05, 2.7, 0) * A(0, 0.78, -0.2), c.l, N } }
end
function I.puff(c)
	return { { V(2.4, 2, 2.2), CF(), c.l, S, 1, BALL }, { V(1.6, 1.5, 1.6), CF(1, -0.2, 0.3), c.m, S, 1, BALL }, { V(1.5, 1.4, 1.5), CF(-1, -0.25, -0.2), c.m, S, 1, BALL } }
end
function I.snow(c)
	return { { V(0.2, 2, 0.2), CF(), c.l, N }, { V(0.2, 2, 0.2), A(0, 0, pi / 3), c.l, N }, { V(0.2, 2, 0.2), A(0, 0, -pi / 3), c.g, N } }
end
function I.tree(c) -- a round tree
	return { { V(0.7, 2.6, 0.7), CF(0, 1.3, 0), c.d, WOOD }, { V(2.6, 2.4, 2.6), CF(0, 3.4, 0), c.g, S, 1, BALL }, { V(1.9, 1.8, 1.9), CF(0.9, 2.8, 0.4), c.m, S, 1, BALL }, { V(1.8, 1.7, 1.8), CF(-0.7, 4.3, -0.2), c.g:Lerp(WHITE, 0.25), S, 1, BALL } }
end
function I.pine(c)
	return { { V(0.7, 1.2, 0.7), CF(0, 0.6, 0), c.d, WOOD }, { V(3, 1.2, 3), CF(0, 1.6, 0), c.m }, { V(2.1, 1.2, 2.1), CF(0, 2.7, 0) * A(0, 0.5, 0), c.g }, { V(1.1, 1.3, 1.1), CF(0, 3.8, 0), c.l } }
end
function I.brick(c)
	return { { V(2.6, 1.2, 1.4), CF(), c.m, Enum.Material.Brick }, { V(2.7, 0.2, 1.5), CF(0, 0.6, 0), c.d } }
end
function I.obelisk(c)
	return { { V(1.9, 5.4, 1.9), CF(0, 2.7, 0), c.m, Enum.Material.Sandstone }, { V(1.3, 1.3, 1.3), CF(0, 5.9, 0) * A(0, 0.785, 0), c.g, N }, { V(2, 0.4, 2), CF(0, 4.2, 0), c.d }, { V(0.5, 1.8, 2), CF(0, 2.4, 0), c.g, N } }
end
function I.antler(c) -- one branch that grows up
	return {
		{ V(0.7, 2.6, 0.7), CF(0, 1.2, 0) * A(0, 0, 0.12), c.m }, { V(0.55, 2.2, 0.55), CF(-0.6, 3.2, 0) * A(0, 0, 0.4), c.m }, { V(0.45, 1.7, 0.45), CF(0.7, 2.2, 0) * A(0, 0, -0.8), c.l },
		{ V(0.4, 1.4, 0.4), CF(-0.3, 4.4, 0) * A(0, 0, -0.35), c.l }, { V(0.35, 0.8, 0.35), CF(-1.3, 4.5, 0) * A(0, 0, 0.7), c.g, N },
	}
end
function I.horn(c) -- a bull's horn, standing
	return tip({ { V(1.3, 1.6, 1.3), CF(0, 0.8, 0), c.d }, { V(1, 1.7, 1), CF(0.15, 2.2, 0) * A(0, 0, -0.25), c.l } }, 0.8, 2.6, 0.7, 0, c.g, N, CF(0.4, 2.9, 0) * A(0, 0, -0.6))
end
function I.drop(c)
	return { { V(1.3, 1.3, 1.3), CF(), c.m, S, 0.95, BALL }, { V(0.7, 0.7, 0.7), CF(0, 0.75, 0) * A(0.615, 0, 0.785), c.m, S, 0.95 }, { V(0.4, 0.4, 0.4), CF(-0.3, 0.2, 0.5), WHITE, N, 1, BALL } }
end
function I.pebble(c)
	return { { V(2, 0.7, 1.7), CF(), c.l, S, 1, BALL }, { V(1.2, 0.8, 1), CF(0, 0.05, 0), c.g, S, 1, BALL } }
end
function I.bone(c)
	return { { V(0.6, 0.6, 2.4), CF(), c.l }, { V(1.3, 0.7, 0.6), CF(0, 0, 1.3), c.l }, { V(1.3, 0.7, 0.6), CF(0, 0, -1.3), c.l } }
end
function I.blade(c) -- a crescent that lies flat
	local list = {}
	for i = -2, 2 do
		local a = i * 0.55
		list[i + 3] = { V(1.2 - math.abs(i) * 0.36, 0.22, 1.15), CF(cos(a) * 1.7 - 1.1, 0, sin(a) * 1.7) * A(0, -a, 0), if i == 0 then c.l else c.g, N }
	end
	return list
end
function I.tile(c)
	return { { V(3, 0.8, 3), CF(), c.m, ROCK }, { V(2.7, 0.3, 2.7), CF(0, 0.4, 0), c.l } }
end
function I.icetile(c)
	return { { V(3, 0.8, 3), CF(), c.m, ICE, 0.85 }, { V(2.8, 0.2, 2.8), CF(0, 0.45, 0), WHITE, S, 0.9 } }
end
function I.fruit(c)
	return { { V(1.7, 1.7, 1.7), CF(), c.g, S, 1, BALL }, { V(0.9, 0.2, 0.5), CF(0.3, 0.95, 0) * A(0, 0, 0.4), rgb(92, 190, 80) } }
end
function I.note(c)
	return { { V(1.1, 0.8, 0.5), CF(-0.4, -1, 0) * A(0, 0, 0.3), c.g, N }, { V(0.26, 2.4, 0.3), CF(0.05, 0.2, 0), c.g, N }, { V(1, 0.5, 0.3), CF(0.5, 1.2, 0) * A(0, 0, -0.35), c.l, N } }
end
function I.print(c)
	return Props.print(c)
end
function I.spot(c)
	return { { V(0.14, 2.6, 2.6), A(0, 0, pi / 2), c.d, S, 1, ROUND }, { V(0.16, 1.5, 1.5), A(0, 0, pi / 2), c.g, N, 1, ROUND } }
end
function I.glyph(c, i)
	return Props.glyph(c, i)
end
function I.wisp(c)
	return { { V(1.5, 1.5, 1.5), CF(), c.g, N, 0.95, BALL }, { V(1, 1, 1), CF(0, 0.2, 0.9), c.g, N, 0.6, BALL }, { V(0.6, 0.6, 0.6), CF(0, 0.35, 1.7), c.l, N, 0.4, BALL } }
end
function I.hail(c)
	return { { V(1.5, 1.5, 1.5), CF(), c.l, ICE, 1, BALL }, { V(1.1, 1.1, 1.1), A(0.5, 0.5, 0), c.m, S } }
end
function I.tooth(c)
	return tip({ { V(1.5, 0.7, 1.1), CF(0, 0.1, 0), c.g } }, 1.4, 2.6, 0.9, 0.3, c.l:Lerp(WHITE, 0.5))
end
function I.quill(c)
	return { { V(0.5, 2.6, 0.5), CF(0, 1.3, 0), c.d }, { V(0.42, 1.6, 0.42), CF(0, 3.3, 0), c.l }, { V(0.24, 1, 0.24), CF(0, 4.5, 0), c.g } }
end
-- Everything else comes from FxProps.
function M.Item(a, c, name: string, i: number?)
	return a:Prop((I[name] or Props[name])(c, i))
end
function M.Many(a, c, n: number, name: string)
	local list = {}
	for i = 1, n do
		list[i] = M.Item(a, c, name, i)
	end
	return list
end

-- A place on a circle around `at`, looking outward
function M.Around(at: Vector3, w: number, r: number, y: number?): CFrame
	return CF(at) * A(0, w, 0) * CF(0, y or 0, -r)
end
-- Stands at `at` and looks at whoever watches: for figures that are flat like a picture
function M.Face(at: Vector3): CFrame
	local camera = workspace.CurrentCamera
	local way = if camera then (camera.CFrame.Position - at) * V(1, 0, 1) else Vector3.zAxis
	return CFrame.lookAlong(at, if way.Magnitude > 0.5 then -way.Unit else -Vector3.zAxis)
end
-- A straight thin block from p to q (seg = act:Box of size 1)
function M.Seg(th, p: Vector3, q: Vector3, wide: number, k: number?)
	local way = q - p
	local far = way.Magnitude
	if far < 0.05 or (k and k <= 0.02) then
		th:Hide()
		return
	end
	local to = p + way * math.min(1, k or 1)
	th:Size(V(wide, wide, far * math.min(1, k or 1)))
	th:Set(CFrame.lookAlong((p + to) / 2, way, if math.abs(way.Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis))
end
-- A small random number that is always the same for the same i
function M.R(i: number, salt: number?): number
	local x = sin(i * 127.1 + (salt or 0) * 311.7) * 43758.5453
	return x - math.floor(x)
end
return M
