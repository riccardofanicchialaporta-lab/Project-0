-- MAP: 9_smooth
-- datamodel: Edit. User, 2026-12-24 (FIX_PLAN 11): no more bouncing over the paving. RUN IT LAST, AND AGAIN AFTER 2, 4, 4b OR 5.
-- The paving stones stay what you see, but nobody touches them any more. You walk on SmoothFloor: one invisible sheet, 0.05 thick,
-- exactly at the stones' tops, with a gentle invisible wedge at each edge, so there is no lip to trip on.
-- The stones of a place all get the same height here (0.01 apart), and the ways lie lower than before, so the wedges stay flat.
-- Safe to run again. Test: tools/tests/smooth_floor_client.luau.
local map = workspace.NightgardenMap
local art = map.Art
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local count = 0
local function near(a, b) return math.abs(a - b) < 0.06 end
local function unseen(p, name, parent)
	p.Name, p.Anchored, p.Transparency, p.CastShadow, p.CanTouch, p.CanCollide, p.CanQuery = name, true, 1, false, false, true, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material, p.Color, p.Parent = M.Slate, Color3.fromRGB(204, 180, 142), parent -- (what dust and steps read)
	count += 1
	return p
end
-- cf: the middle of the sheet, its height is not used
local function sheet(parent, cf, sx, sz, top)
	local p = Instance.new("Part")
	p.Size, p.CFrame = V(sx, 0.05, sz), cf + V(0, top - 0.025 - cf.Y, 0)
	return unseen(p, "SmoothFloor", parent)
end
-- edge: the middle of the high edge, -Z looks outward and down. From `high` to `low` over `run` studs.
local function ramp(parent, edge, long, run, high, low)
	local p = Instance.new("WedgePart")
	-- (0.1 over the next part on three sides: through an exact seam a foot found the old ground now and then)
	p.Size, p.CFrame = V(long + 0.2, high - low, run), (edge + V(0, (high + low) / 2 - edge.Y, 0)) * CF(0, 0, 0.1 - run / 2)
	return unseen(p, "SmoothEdge", parent)
end
local function clean(parent)
	for _, d in parent:GetDescendants() do if d.Name == "SmoothFloor" or d.Name == "SmoothEdge" then d:Destroy() end end
end
local seen = 0
local function stone(p, top) -- only to look at
	seen += 1
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.Position = V(p.Position.X, top - p.Size.Y / 2 + (seen % 3 - 1) * 0.01, p.Position.Z)
end
local GRASS, ROAD, WAY = 0.3, 0.31, 0.46 -- (the wedges end a hair under the ground, 0.32)

-- the plaza and its four ways
local plaza = art.Plaza
clean(plaza)
local FLOOR, INNER, OUTER = 0.7, 84.4, 95
for _, p in plaza:GetChildren() do
	if p:IsA("BasePart") then
		local s = p.Size
		if near(s.X, 7.3) and near(s.Z, 6.8) then stone(p, FLOOR)
		elseif near(s.X, 5.9) and near(s.Z, 7) then stone(p, WAY)
		elseif near(s.X, 1.2) and near(s.Z, 134) then stone(p, WAY + 0.03) -- the kerb
		elseif near(s.Y, 172) then p.Position = V(0, 0.6 - s.X / 2, 0) end -- the cobbles between the stones
	end
end
local disc = sheet(plaza, CF(), 1, 1, FLOOR)
disc.Shape, disc.Size, disc.CFrame = Enum.PartType.Cylinder, V(0.05, INNER * 2 + 0.4, INNER * 2 + 0.4), CF(0, FLOOR - 0.025, 0) * A(0, 0, math.pi / 2)
local N = 48
for i = 1, N do
	ramp(plaza, A(0, i / N * 2 * math.pi, 0) * CF(0, 0, -INNER), 2 * OUTER * math.tan(math.pi / N), OUTER - INNER, FLOOR, GRASS)
end
for k = 0, 3 do
	local q = A(0, k * math.pi / 2, 0)
	sheet(plaza, q * CF(0, 0, 153.7), 21.6, 131.4, WAY)
	for _, s in { -1, 1 } do ramp(plaza, q * CF(s * 10.8, 0, 156.2) * A(0, -s * math.pi / 2, 0), 126.4, 5, WAY, GRASS) end
	ramp(plaza, q * CF(0, 0, 219.4) * A(0, math.pi, 0), 21.6, 6, WAY, ROAD)
end

-- the way to the Arena, and the place before its gate
local function AF(d, u) return A(0, -math.pi / 4, 0) * CF(u or 0, 0, -d) end
local BACK = A(0, math.pi, 0)
local way = art.ArenaWay
clean(way)
for _, p in way:GetChildren() do
	if p:IsA("BasePart") and p.Material == M.Slate then
		local s = p.Size
		if near(s.X, 7.9) and near(s.Z, 7.9) then stone(p, WAY) elseif near(s.X, 1.4) and near(s.Z, 99) then stone(p, WAY + 0.03) end
	end
end
sheet(way, AF(138.2), 27.4, 100.4, WAY)
for _, s in { -1, 1 } do ramp(way, AF(140.7, s * 13.7) * A(0, -s * math.pi / 2, 0), 95.4, 5, WAY, GRASS) end
ramp(way, AF(188.4), 27.4, 6, WAY, ROAD)

local arena = art.Arena
clean(arena)
local courts = map.ArenaDistrict
for _, p in arena:GetChildren() do
	if p:IsA("BasePart") then
		local s = p.Size
		if near(s.X, 11.9) and near(s.Z, 12.6) and near(s.Y, 0.3) then stone(p, WAY)
		elseif near(s.X, 172) and near(s.Z, 1.4) then stone(p, WAY + 0.03)
		elseif near(s.X, 30) and near(s.Z, 3) then stone(p, WAY)
		elseif near(s.X, s.Z) and near(s.Y, 0.5) and (near(s.X, 73) or near(s.X, 93)) then stone(p, 0.84) end -- the white frame of a court
	end
end
sheet(arena, AF(238.4), 172, 53, WAY)
ramp(arena, AF(211.9) * BACK, 172, 5, WAY, ROAD)
for _, s in { -1, 1 } do ramp(arena, AF(238.4, s * 86) * A(0, -s * math.pi / 2, 0), 53, 5, WAY, GRASS) end
ramp(arena, AF(267), 28, 5, 0.6, WAY).CFrame = (AF(264.5) + V(0, (0.6 + WAY) / 2, 0)) * BACK -- up to the sand
-- the courts: an even slope over the white frame
for i = 1, 3 do
	local c = courts["Court_" .. i]
	local top, half, run, sand = c.Position.Y + c.Size.Y / 2, c.Size.X / 2, 10, 0.59
	local mid = CF(c.Position.X, 0, c.Position.Z)
	for k = 0, 3 do
		local q = mid * A(0, k * math.pi / 2, 0)
		ramp(arena, q * CF(0, 0, -half), half * 2, run, top, sand)
		local corner = Instance.new("CornerWedgePart")
		corner.Size = V(run, top - sand, run)
		unseen(corner, "SmoothEdge", arena)
		-- turned so that its high corner touches the court
		local at, best, turn = q * CF(half + run / 2, (top + sand) / 2, -half - run / 2), -1, 0
		local only = RaycastParams.new() only.FilterType = Enum.RaycastFilterType.Include only.FilterDescendantsInstances = { corner }
		local look = q * V(half + 0.3, top + 1, -half - 0.3)
		for t = 0, 3 do
			corner.CFrame = at * A(0, t * math.pi / 2, 0)
			local hit = workspace:Raycast(look, V(0, -3, 0), only)
			if hit and hit.Position.Y > best then best, turn = hit.Position.Y, t end
		end
		corner.CFrame = at * A(0, turn * math.pi / 2, 0)
	end
end

-- the path of each farm
for id = 1, 16 do
	local lot = map.CropFarmDistrict[string.format("CropPlot_%02d", id)]
	local a, o, T = lot.Art, lot.WorldPivot, 0.42
	clean(a)
	for _, p in a:GetChildren() do if p:IsA("BasePart") and p.Material == M.Slate and near(p.Size.Y, 0.4) and near(p.Size.Z, 7.4) then stone(p, T) end end
	sheet(a, o * CF(0, 0, 49), 10.4, 175.4, T)
	for _, s in { -1, 1 } do ramp(a, o * CF(s * 5.2, 0, 49) * A(0, -s * math.pi / 2, 0), 175.4, 3, T, GRASS) end
	ramp(a, o * CF(0, 0, -38.7), 10.4, 3, T, GRASS)
end
return "ok stones " .. seen .. " unseen parts " .. count
