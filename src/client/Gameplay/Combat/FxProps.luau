--!nonstrict
-- Small block props of the ultimates and pet moves, as lists for FxStage's act:Prop.
-- Each is made from three or four colours: c = { m = main, l = light, d = dark, g = glow }.
-- They stand on the ground at their origin (or are centred, when they fly) and point along -Z.
local M = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local N, S, ICE, MT = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Glass, Enum.Material.Metal
local ROCK, WOOD = Enum.Material.Slate, Enum.Material.Wood
local BALL, WEDGE, ROUND = Enum.PartType.Ball, Enum.PartType.Wedge, Enum.PartType.Cylinder
local WHITE = Color3.new(1, 1, 1)

function M.rock(c)
	return {
		{ V(1.7, 1.4, 1.6), CF(0, 0.6, 0) * A(0.2, 0.5, 0.1), c.m, ROCK },
		{ V(1, 0.9, 1.1), CF(0.8, 0.4, 0.4) * A(0.3, 1.1, 0.4), c.d, ROCK },
		{ V(0.8, 0.5, 0.8), CF(-0.2, 1.3, 0) * A(0.1, 0.9, 0), c.l, ROCK },
	}
end
function M.ore(c) -- a lump of metal
	return {
		{ V(1.8, 1.5, 1.7), CF() * A(0.3, 0.6, 0.2), c.m, MT },
		{ V(1.2, 1.9, 1.2), CF() * A(0.9, 0.2, 0.7), c.d, MT },
		{ V(1.95, 0.35, 0.5), CF(0, 0.2, 0) * A(0.3, 0.6, 0.2), c.g, N },
	}
end
function M.ice(c) -- a leaning shard
	return {
		{ V(1.3, 3.4, 1.3), CF(0, 1.5, 0) * A(0.1, 0.4, 0.12), c.m, ICE, 0.85 },
		{ V(0.8, 1.5, 0.8), CF(0.08, 3.6, 0.1) * A(0.1, 0.4, 0.12), c.l, ICE, 0.9 },
		{ V(0.9, 1.7, 0.9), CF(-0.9, 0.7, 0.3) * A(0.1, 0.9, 0.45), c.l, ICE, 0.85 },
	}
end
function M.crystal(c)
	return {
		{ V(1.2, 3, 1.2), CF(0, 1.4, 0) * A(0, 0.78, 0.1), c.m, ICE, 0.9 },
		{ V(0.7, 1.2, 0.7), CF(-0.14, 3.2, 0) * A(0, 0.78, 0.1), c.g, N },
		{ V(0.8, 1.9, 0.8), CF(0.9, 0.8, 0.2) * A(0, 0.4, -0.5), c.l, ICE, 0.9 },
		{ V(0.7, 1.5, 0.7), CF(-0.8, 0.6, -0.3) * A(0.3, 0.2, 0.55), c.d, ICE, 0.9 },
	}
end
function M.spire(c) -- a stone tooth with a lit tip
	return {
		{ V(2.2, 1.8, 2.2), CF(0, 0.8, 0) * A(0, 0.3, 0), c.d, ROCK },
		{ V(1.6, 2, 1.6), CF(0, 2.5, 0) * A(0, 0.8, 0), c.m, ROCK },
		{ V(1, 1.8, 1), CF(0, 4.2, 0) * A(0, 0.4, 0), c.l, ROCK },
		{ V(0.5, 1.1, 0.5), CF(0, 5.5, 0) * A(0, 0.8, 0), c.g, N },
	}
end
function M.thorn(c) -- a bent briar
	return {
		{ V(0.8, 1.9, 0.8), CF(0, 0.8, 0) * A(0.25, 0, 0), c.d, WOOD },
		{ V(0.6, 1.7, 0.6), CF(0, 2.2, 0.7) * A(0.7, 0, 0), c.m, WOOD },
		{ V(0.35, 1.2, 0.35), CF(0, 3, 1.7) * A(1.2, 0, 0), c.l },
		{ V(0.3, 0.9, 0.3), CF(0.5, 1.4, 0.2) * A(0, 0, -1), c.l },
		{ V(0.3, 0.9, 0.3), CF(-0.5, 2, 0.6) * A(0, 0, 1), c.l },
	}
end
function M.rose(c)
	return {
		{ V(1.1, 0.7, 1.1), CF(0, 0, 0), c.g },
		{ V(0.8, 0.5, 0.8), CF(0, 0.4, 0) * A(0, 0.78, 0), c.g:Lerp(WHITE, 0.3) },
		{ V(0.35, 0.35, 0.35), CF(0, 0.7, 0), Color3.fromRGB(255, 220, 110), N },
	}
end
function M.root(c)
	return {
		{ V(1.1, 2.4, 1.1), CF(0, 1, 0) * A(0.15, 0, 0), c.d, WOOD },
		{ V(0.85, 2, 0.85), CF(0, 2.8, 0.5) * A(0.55, 0, 0), c.m, WOOD },
		{ V(0.55, 1.4, 0.55), CF(0, 3.8, 1.5) * A(1.2, 0, 0), c.m, WOOD },
		{ V(0.9, 0.2, 0.6), CF(0.6, 2.4, 0.3) * A(0, 0.4, 0.4), c.g },
		{ V(0.8, 0.2, 0.6), CF(-0.5, 3.4, 0.9) * A(0, -0.4, -0.4), c.l },
	}
end
function M.flame(c)
	return {
		{ V(1.5, 1.6, 1.5), CF(0, 0.7, 0) * A(0, 0.78, 0), c.m },
		{ V(1.05, 1.5, 1.05), CF(0.1, 1.9, 0) * A(0.1, 0.3, 0.15), c.g, N },
		{ V(0.55, 1.1, 0.55), CF(-0.05, 3, 0) * A(0, 0.78, -0.15), c.l, N },
	}
end
function M.geyser(c) -- a tall fire; only its heart glows, or nine of them blind the player
	return {
		{ V(2.5, 2, 2.3), CF(0, 0.9, 0) * A(0, 0.3, 0), c.m },
		{ V(1.8, 2, 1.7), CF(0.15, 2.7, 0) * A(0, 0.8, 0.08), c.g },
		{ V(0.95, 1.5, 0.95), CF(-0.1, 4.2, 0) * A(0, 0.4, -0.12), c.l, N },
		{ V(0.7, 1.1, 0.7), CF(1.1, 2.8, 0) * A(0, 0.5, -0.4), c.g },
	}
end
function M.quill(c) -- point down, tip at the origin
	return {
		{ V(0.35, 1.2, 0.35), CF(0, 0.6, 0), c.d },
		{ V(0.5, 3.2, 0.5), CF(0, 2.6, 0), c.l },
		{ V(0.62, 0.9, 0.62), CF(0, 4.4, 0), c.m },
	}
end
function M.feather(c) -- tip down
	return {
		{ V(0.18, 4.6, 0.18), CF(0, 2.3, 0), c.l },
		{ V(1.3, 2.4, 0.16), CF(0, 2.6, 0), c.m },
		{ V(0.8, 1.1, 0.17), CF(0, 1.1, 0), c.d },
		{ V(0.8, 0.9, 0.17), CF(0, 4.1, 0) * A(0, 0, 0.78), c.g },
	}
end
function M.antler(c) -- a crown of bone, points down
	local list = { { V(1.5, 1, 1.5), CF(0, 6.2, 0), c.d } }
	for _, s in { -1, 1 } do
		table.insert(list, { V(0.7, 3.4, 0.7), CF(s * 1.2, 5, 0) * A(0, 0, s * 0.75), c.m })
		table.insert(list, { V(0.6, 3.8, 0.6), CF(s * 2.3, 2.6, 0) * A(0, 0, s * -0.1), c.m })
		table.insert(list, { V(0.45, 2.2, 0.45), CF(s * 1.5, 2.2, 0) * A(0, 0, s * -0.55), c.l })
		table.insert(list, { V(0.45, 1.8, 0.45), CF(s * 3.1, 3.6, 0) * A(0, 0, s * 0.7), c.l })
		table.insert(list, { V(0.3, 0.8, 0.3), CF(s * 2.1, 0.5, 0), c.g, N })
	end
	return list
end
function M.log(c)
	local list = {
		{ V(11, 3.2, 3.2), CF(), c.m, WOOD, 1, ROUND },
		{ V(11.1, 2.5, 2.5), CF(), c.l, WOOD, 1, ROUND },
		{ V(11.2, 1.2, 1.2), CF(), c.d, WOOD, 1, ROUND },
		{ V(1.6, 1, 1), CF(2.6, 1.8, 0) * A(0, 0, 0.9), c.m, WOOD },
	}
	for i = -1, 1 do
		table.insert(list, { V(0.5, 3.4, 3.4), CF(i * 3.4, 0, 0) * A(i, 0, 0), c.g })
	end
	return list
end
function M.spear(c) -- 12 long, the point in front
	return {
		{ V(0.55, 0.55, 8), CF(0, 0, 2.6), c.l },
		{ V(0.75, 0.75, 1), CF(0, 0, -1.4), c.d, MT },
		{ V(1.5, 0.3, 2), CF(0, 0, -2.8) * A(0, 0.78, 0), c.g, N },
		{ V(0.8, 0.32, 2.6), CF(0, 0, -3.8), c.g, N },
		{ V(0.4, 0.3, 2.2), CF(1.2, 0, -1.4) * A(0, 0.75, 0), c.l, N },
		{ V(0.4, 0.3, 2.2), CF(-1.2, 0, -1.4) * A(0, -0.75, 0), c.l, N },
	}
end
function M.moon(c) -- a crescent of blocks, 5 studs across, standing
	local list = {}
	for i = -3, 3 do
		local a = i * 0.42
		local w = 1.3 - math.abs(i) * 0.3
		table.insert(list, { V(math.max(0.35, w), 1.2, 0.5), CF(math.cos(a) * 2.3 - 1, math.sin(a) * 2.3, 0) * A(0, 0, a), if i % 2 == 0 then c.g else c.l, N })
	end
	return list
end
function M.star(c)
	return {
		{ V(1.1, 1.1, 0.5), CF(), c.g, N },
		{ V(1.1, 1.1, 0.5), CF() * A(0, 0, 0.785), c.g, N },
		{ V(0.35, 2.2, 0.3), CF(), c.l, N },
		{ V(2.2, 0.35, 0.3), CF(), c.l, N },
	}
end
function M.diamond(c)
	return {
		{ V(1.5, 1.5, 1.5), CF(0, 1.6, 0) * A(0.615, 0, 0.785), c.m, ICE, 0.9 },
		{ V(0.9, 0.9, 0.9), CF(0, 1.6, 0) * A(0.615, 0, 0.785), c.g, N },
		{ V(1.3, 0.35, 1.3), CF(0, 0.2, 0) * A(0, 0.4, 0), c.d },
	}
end
function M.bolt(c) -- 10 studs of lightning, standing
	local list, x = {}, 0
	for i = 1, 5 do
		local side = if i % 2 == 0 then 1 else -1
		table.insert(list, { V(0.55, 2.7, 0.55), CF(x + side * 0.55, i * 2 - 1, 0) * A(0, 0, side * -0.55), if i % 2 == 0 then c.l else c.g, N })
	end
	return list
end
function M.puff(c) -- a cloud
	return {
		{ V(2.8, 1.9, 2.4), CF(0, 0, 0), c.l },
		{ V(1.8, 1.6, 1.9), CF(1.4, -0.2, 0.3) * A(0, 0.5, 0), c.m },
		{ V(1.7, 1.5, 1.8), CF(-1.4, -0.25, -0.2) * A(0, 0.3, 0), c.m },
		{ V(1.4, 1.2, 1.4), CF(0.2, 1, 0) * A(0, 0.7, 0), c.l },
	}
end
function M.wave(c) -- one column of a wall of water, 3 wide, 8 high, breaking forward
	return {
		{ V(3.05, 5, 2.4), CF(0, 2.4, 0.6), c.m, S, 0.92 },
		{ V(3.05, 2.6, 2.2), CF(0, 5.6, 0.1) * A(-0.25, 0, 0), c.g, S, 0.92 },
		{ V(3.1, 1.2, 2.4), CF(0, 7.1, -0.9) * A(-0.6, 0, 0), c.l },
		{ V(3.05, 1.1, 2), CF(0, 0.5, -1.4), c.l, S, 0.9 },
	}
end
function M.crow(c)
	return {
		{ V(1, 1, 2), CF(), c.m },
		{ V(0.95, 0.95, 0.95), CF(0, 0.45, -1.3), c.d },
		{ V(0.35, 0.35, 0.9), CF(0, 0.35, -2.1), c.l },
		{ V(0.8, 0.25, 1.1), CF(0, 0, 1.4), c.d },
		{ V(1.05, 0.22, 0.22), CF(0, 0.6, -1.5), c.l, N },
	}
end
function M.wing(c) -- a right wing; turn it round for the left one
	return {
		{ V(1.7, 0.2, 1.3), CF(0.9, 0, 0), c.m },
		{ V(1.2, 0.18, 0.9), CF(2.2, 0, 0.2), c.d },
	}
end
function M.print(c) -- a glowing paw print
	return {
		{ V(0.9, 0.08, 0.8), CF(0, 0, 0.2), c.g, N },
		{ V(0.32, 0.08, 0.4), CF(-0.45, 0, -0.5), c.g, N },
		{ V(0.32, 0.08, 0.45), CF(0, 0, -0.65), c.g, N },
		{ V(0.32, 0.08, 0.4), CF(0.45, 0, -0.5), c.g, N },
	}
end
function M.pincer(c) -- one half of a crab claw, reaching forward, the hinge at the origin
	return {
		{ V(1.8, 1.6, 2.2), CF(0.7, 0, -0.6) * A(0, -0.5, 0), c.m },
		{ V(1.5, 1.4, 2.4), CF(1.3, 0, -2.4) * A(0, 0.15, 0), c.m },
		{ V(0.9, 1, 1.8), CF(0.7, 0, -3.9) * A(0, 0.75, 0), c.l },
		{ V(0.5, 0.5, 0.7), CF(0.5, 0, -2.3), c.g },
	}
end
function M.jaw(c) -- half a ring of teeth, 7 studs round, that closes like a trap
	local list = {}
	for i = -3, 3 do
		local a = i * 0.45
		local at = CF(math.sin(a) * 7, 0, -math.cos(a) * 7) * A(0, -a, 0)
		table.insert(list, { V(3.2, 1.5, 1.6), at, if i % 2 == 0 then c.m else c.d, ROCK })
		table.insert(list, { V(1.3, 2, 1), at * CF(0, 1.6, 0), c.l })
		table.insert(list, { V(0.7, 1.2, 0.6), at * CF(0, 3, 0), c.l })
		if i % 2 == 0 then
			table.insert(list, { V(0.9, 0.5, 0.2), at * CF(0, 0.1, -0.8), c.g, N })
		end
	end
	return list
end
function M.drum(c)
	return {
		{ V(3, 3.4, 3.4), CF(0, 1.5, 0) * A(0, 0, math.pi / 2), c.m, WOOD, 1, ROUND },
		{ V(3.15, 2.9, 2.9), CF(0, 1.5, 0) * A(0, 0, math.pi / 2), c.l, S, 1, ROUND },
		{ V(0.4, 3.7, 3.7), CF(0, 2.5, 0) * A(0, 0, math.pi / 2), c.g, MT, 1, ROUND },
		{ V(0.4, 3.7, 3.7), CF(0, 0.5, 0) * A(0, 0, math.pi / 2), c.g, MT, 1, ROUND },
	}
end
function M.glyph(c, n: number?) -- a stone tile with a lit sign
	local k = (n or 1) % 3
	local list = { { V(2.2, 0.35, 2.2), CF(), c.m, Enum.Material.Sandstone }, { V(1.8, 0.37, 1.8), CF(), c.d, Enum.Material.Sandstone } }
	if k == 0 then
		table.insert(list, { V(1.2, 0.4, 0.3), CF(0, 0.02, 0), c.g, N })
		table.insert(list, { V(0.3, 0.4, 1.2), CF(0, 0.02, 0), c.g, N })
	elseif k == 1 then
		table.insert(list, { V(0.9, 0.4, 0.9), CF(0, 0.02, 0) * A(0, 0.785, 0), c.g, N })
	else
		table.insert(list, { V(1.2, 0.4, 0.28), CF(0, 0.02, -0.45), c.g, N })
		table.insert(list, { V(1.2, 0.4, 0.28), CF(0, 0.02, 0.45), c.g, N })
	end
	return list
end
function M.mirror(c)
	return {
		{ V(5.4, 7.6, 0.5), CF(0, 4, 0), c.d },
		{ V(4.6, 6.8, 0.6), CF(0, 4, 0), c.l, ICE, 0.75 },
		{ V(0.6, 7, 0.65), CF(-0.9, 4, 0) * A(0, 0, -0.35), WHITE, N, 0.55 },
		{ V(1.5, 1.5, 0.7), CF(0, 8, 0) * A(0, 0, 0.785), c.g, N },
	}
end
function M.sting(c) -- a scorpion tail that whips over
	return {
		{ V(1.7, 1.5, 1.7), CF(0, 0.7, 0), c.m },
		{ V(1.45, 1.5, 1.45), CF(0, 2.1, 0.4) * A(0.25, 0, 0), c.d },
		{ V(1.25, 1.5, 1.25), CF(0, 3.5, 0.5) * A(-0.2, 0, 0), c.m },
		{ V(1.05, 1.5, 1.05), CF(0, 4.6, -0.3) * A(-0.9, 0, 0), c.d },
		{ V(0.8, 1.7, 0.8), CF(0, 4.7, -1.5) * A(-1.9, 0, 0), c.g, N },
	}
end
function M.twist(c) -- a small whirl of sand or snow: turn it
	local list = {}
	for i = 0, 4 do
		local w = 0.8 + i * 0.42
		table.insert(list, { V(w, 0.95, w), CF(math.sin(i * 1.4) * 0.35, 0.5 + i * 1.15, math.cos(i * 1.4) * 0.35) * A(0.08, i * 0.6, 0.06), if i % 2 == 0 then c.m else c.l, S, 0.85 })
	end
	return list
end
function M.claw(c) -- three cuts side by side, upright, 5 high
	local list = {}
	for i = -1, 1 do
		local h = if i == 0 then 5.4 else 4.2
		table.insert(list, { V(0.42, h, 0.2), CF(i * 1.15, 0, 0) * A(0, 0, 0.35), if i == 0 then c.l else c.g, N })
	end
	return list
end
function M.note(c) -- a ring of sound, standing: eight short bars
	local list = {}
	for i = 0, 7 do
		local a = i / 8 * 2 * math.pi
		table.insert(list, { V(0.95, 0.3, 0.3), CF(math.sin(a) * 1.1, math.cos(a) * 1.1, 0) * A(0, 0, -a), if i % 2 == 0 then c.g else c.l, N, 0.9 })
	end
	table.insert(list, { V(0.5, 0.5, 0.5), CF() * A(0, 0, 0.785), c.g, N })
	return list
end
function M.drop(c) -- a ball of water, its tail behind it
	return {
		{ V(1.7, 1.7, 1.7), CF(), c.m, S, 0.9, BALL },
		{ V(1.1, 1.1, 1.1), CF(-0.2, 0.3, -0.35), c.l, S, 1, BALL },
		{ V(0.9, 0.9, 0.9), CF(0, 0, 1) * A(0, 0, 0.785), c.g, S, 0.8 },
		{ V(0.5, 0.5, 0.5), CF(0, 0, 1.7) * A(0, 0, 0.785), c.l, S, 0.7 },
	}
end
function M.pebble(c) -- a round shell with three ribs
	local list = { { V(1.5, 0.7, 1.5), CF(), c.l }, { V(0.7, 0.85, 0.7), CF(0, 0, 0.6), c.d } }
	for i = -1, 1 do
		table.insert(list, { V(0.22, 0.85, 1.5), CF(i * 0.42, 0, -0.1) * A(0, i * -0.25, 0), c.g })
	end
	return list
end
function M.web(c) -- a flat web, 6 studs across, on the ground
	local list = {}
	for i = 0, 2 do
		table.insert(list, { V(6, 0.08, 0.14), CF(0, 0.02 * i, 0) * A(0, i / 3 * math.pi, 0), c.l, S, 0.9 })
	end
	for q = 1, 2 do
		for i = 0, 5 do
			table.insert(list, { V(q * 1.32, 0.08, 0.12), A(0, (i + 0.5) / 6 * 2 * math.pi, 0) * CF(0, 0.07, -q * 1.14), if q == 2 then c.g else c.l, if q == 2 then N else S, 0.9 })
		end
	end
	return list
end
function M.slab(c) -- a piece of floor that is thrown up
	return {
		{ V(3.6, 0.9, 3.2), CF(0, 0, 0), c.m, ROCK },
		{ V(3.3, 0.3, 2.9), CF(0, 0.5, 0), c.l },
	}
end
return M
