-- MAP: 1_ground
-- datamodel: Edit. World v4 (user, 2026-12-24), step 1: keeps every part the scripts need, lays the ground, the roads and the safe zones.
-- Run 0 to 9 in order (9_smooth again after 2, 4, 4b or 5). The farms (step 5) are only laid again when they are missing: nothing on them changes.
local map = workspace.NightgardenMap
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local function keep(model, names)
	for _, c in model:GetChildren() do
		local ok = false
		for _, n in names do
			if c.Name == n or (n:sub(-1) == "*" and c.Name:sub(1, #n - 1) == n:sub(1, -2)) then ok = true end
		end
		if not ok then c:Destroy() end
	end
end
-- plaza, stalls, arena, zones: only what scripts use
keep(map.CentralHub, { "HubGround" })
keep(map.CentralPlaza, { "Spawns", "PlazaGround", "Board_WELCOME_TUTORIAL_BOARD" })
keep(map.ServiceRow, { "SeedShop", "EggPetShop", "FarmUpgrade", "PetCollection", "HarvesterShop" })
for _, s in map.ServiceRow:GetChildren() do keep(s, { "ServicePoint_Reserved" }) end
keep(map.MarketSquare, { "SellingMarket_West" }) -- the only place in the game that buys crops
for _, s in map.MarketSquare:GetChildren() do keep(s, { "ServicePoint_Reserved" }) end
keep(map.ArenaDistrict, { "MatchFloor", "Queue_Casual", "DistrictGround" })
keep(map.SafeZones_PROVISIONAL, { "Safe_*" })
keep(map.FarmToMarketRoute, { "PvPField_*", "Clearing_*", "ContestedTravel_*" })
keep(map.WildsCombatBelt, { "Ground_*", "CombatZone_*", "BoundaryWall_*" })
keep(map.Roads, { "RingRoad_N", "RingRoad_S", "RingRoad_E", "RingRoad_W", "OuterRoad_*", "CrossRoad_N", "CrossRoad_S", "CrossRoad_E", "CrossRoad_W" })
local art = map:FindFirstChild("Art") if art then art:Destroy() end
art = Instance.new("Folder") art.Name = "Art" art.Parent = map

local GRASS, FIELD, WILD, ROAD = rgb(86, 152, 62), rgb(104, 164, 66), rgb(66, 128, 60), rgb(196, 160, 112)
local function lay(p, cf, sx, sz, top, color, mat)
	p.Anchored, p.CanCollide, p.Transparency, p.CastShadow = true, true, 0, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = V(sx, 2, sz), cf + V(0, top - 1, 0), color, mat
end
local function slab(p, x, z, ...) lay(p, CF(x, 0, z), ...) end
local function fresh(name, parent) local p = Instance.new("Part") p.Name = name p.Parent = parent return p end
-- Every ground that you cross has the same top, 0.32: a lip of 0.02 already makes a runner hop now and then.
slab(map.CentralHub.HubGround, 0, 0, 440, 440, 0.32, GRASS, M.Grass)
slab(map.CentralPlaza.PlazaGround, 0, 0, 20, 20, 0.28, GRASS, M.Grass)
-- the hub's grass goes on under the corner where the ring road cuts to the Arena
slab(fresh("HubCorner_E", map.CentralHub), 232, -99.5, 24, 97, 0.32, GRASS, M.Grass)
slab(fresh("HubCorner_N", map.CentralHub), 99.5, -232, 97, 24, 0.32, GRASS, M.Grass)
-- roads, 24 wide: ring 220-244, four cross roads; outer 354-380, up to the farms' grass (with 378 a ditch 2 wide was left there).
-- In the north east the ring runs straight across, in front of the Arena.
local R = map.Roads
for _, d in { { "N", 0, -1 }, { "S", 0, 1 }, { "E", 1, 0 }, { "W", -1, 0 } } do
	local n, x, z = d[1], d[2], d[3]
	local along = x == 0
	slab(R["RingRoad_" .. n], x * 232, z * 232, if along then 488 else 24, if along then 24 else 440, 0.32, ROAD, M.Ground)
	slab(R["OuterRoad_" .. n], x * 367, z * 367, if along then 760 else 26, if along then 26 else 708, 0.32, ROAD, M.Ground)
	slab(R["CrossRoad_" .. n], x * 299, z * 299, if along then 24 else 110, if along then 110 else 24, 0.34, ROAD, M.Ground)
	slab(map.FarmToMarketRoute["PvPField_" .. n], x * 299, z * 299, if along then 708 else 110, if along then 110 else 488, 0.32, FIELD, M.Grass)
	local c = map.FarmToMarketRoute["ContestedTravel_PvP_" .. n]
	c.Size, c.CFrame, c.Transparency, c.CanCollide, c.CanQuery = V(if along then 708 else 110, 1, if along then 110 else 488), CF(x * 299, 1, z * 299), 1, false, false
end
slab(R.RingRoad_N, -96.5, -232, 295, 24, 0.32, ROAD, M.Ground)
slab(R.RingRoad_E, 232, 84.5, 24, 271, 0.32, ROAD, M.Ground)
-- in the east the training yard stands at the end of the way: the cross road passes it on both sides
slab(R.CrossRoad_E, 299, -54, 110, 12, 0.34, ROAD, M.Ground)
slab(fresh("CrossRoad_E2", R), 299, 54, 110, 12, 0.34, ROAD, M.Ground)
lay(fresh("RingRoad_NE", R), A(0, -math.pi / 4, 0) * CF(0, 0, -200), 276, 24, 0.34, ROAD, M.Ground)
-- these lie on the grass: only to look at
for _, n in { "CrossRoad_N", "CrossRoad_S", "CrossRoad_E", "CrossRoad_W", "CrossRoad_E2", "RingRoad_NE" } do R[n].CanCollide = false end
-- the lanes between the farms
for side = 0, 3 do for i, u in { -365, -180, 0, 180, 365 } do
	lay(fresh("FarmLane_" .. side .. "_" .. i, R), A(0, side * math.pi / 2, 0) * CF(u, 0, 471), if i == 1 or i == 5 then 30 else 20, 182, 0.32, GRASS, M.Grass)
end end
for _, c in { { "NE", 1, -1 }, { "NW", -1, -1 }, { "SE", 1, 1 }, { "SW", -1, 1 } } do
	slab(map.FarmToMarketRoute["Clearing_" .. c[1]], c[2] * 470, c[3] * 470, 180, 180, 0.32, FIELD, M.Grass)
end
for _, p in map.WildsCombatBelt:GetChildren() do
	if p.Name:sub(1, 7) == "Ground_" then
		p.Size, p.CFrame, p.Color, p.Material = V(p.Size.X, 2, p.Size.Z), CF(p.Position.X, 0.315 - 1, p.Position.Z), WILD, M.Grass
		p.CastShadow, p.TopSurface = false, Enum.SurfaceType.Smooth
	elseif p.Name:sub(1, 11) == "CombatZone_" or p.Name:sub(1, 9) == "BoundaryW" then
		p.Transparency = 1
		if p.Name:sub(1, 9) == "BoundaryW" then p.Size = V(p.Size.X, 80, p.Size.Z) p.Position = V(p.Position.X, 40, p.Position.Z) end
	end
end
-- where nobody can be hit: the hub, and the inside of the Arena's walls (they had slipped 100 studs away, turned)
local safe = map.SafeZones_PROVISIONAL
safe.Safe_Hub_Main.Size, safe.Safe_Hub_Main.CFrame = V(440, 0.05, 440), CF(0, 0.5, 0)
local second = safe:FindFirstChild("Safe_Hub_MarketEast") or safe:FindFirstChild("Safe_Arena")
second.Name, second.Size, second.CFrame = "Safe_Arena", V(202, 0.05, 202), CF(249, 0.5, -249)
for _, p in safe:GetChildren() do p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Locked = 1, true, false, false, false, true end
local b = workspace.Baseplate
b.Color, b.Material = rgb(74, 138, 62), M.Grass
b.Position = V(b.Position.X, 0.24 - b.Size.Y / 2, b.Position.Z) -- just under the other grounds: no step between the farms
for _, d in b:GetChildren() do if d:IsA("Texture") or d:IsA("Decal") then d:Destroy() end end
map:SetAttribute("GeneratorVersion", "4.0") map:SetAttribute("Stage", "4-art")

-- the 16 farms: 160 x 180, the same order and the same reference part (Starter_60x60) as before.
-- In a farm's own space the gate is at z = -40 (toward the hub) and the back at z = 140.
local laid = 0
for id = 1, 16 do
	local lot = map.CropFarmDistrict[string.format("CropPlot_%02d", id)]
	if lot:FindFirstChild("Yard") and lot:FindFirstChild("Art") and lot:FindFirstChild("Beds") then continue end
	laid += 1
	keep(lot, { "Starter_60x60" })
	local s = lot.Starter_60x60
	local side = (id - 1) // 4 -- 0 north, 1 east, 2 south, 3 west (clockwise)
	local k = (id - 1) % 4
	local along = ({ -270, -90, 90, 270 })[k + 1]
	local pos = ({ V(along, 0, -420), V(420, 0, along), V(-along, 0, 420), V(-420, 0, -along) })[side + 1]
	local cf = CFrame.lookAt(pos, V(if side % 2 == 0 then pos.X else 0, 0, if side % 2 == 0 then 0 else pos.Z))
	s.Size, s.CFrame = V(60, 0.35, 60), cf + V(0, 0.13, 0) -- hidden: the art lies over it
	s.Transparency, s.CanCollide, s.CanQuery, s.CastShadow = 1, false, false, false
	local g = fresh("Yard", lot)
	lay(g, cf * CF(0, 0, 51), 160, 182, 0.32, rgb(96, 160, 64), M.Grass)
	lot.PrimaryPart = s
	lot.WorldPivot = cf
	for _, a in { "ExpansionTiers", "StarterSize" } do lot:SetAttribute(a, nil) end
	lot:SetAttribute("FullFootprint", "160x180")
end
return "ok " .. #map:GetDescendants() .. " farms laid " .. laid
