-- MAP: 1_ground
-- datamodel: Edit. World v3 (D-129), step 1: clears the grey boxes, keeps every part the scripts need, and lays the new ground.
-- Run 1 to 7 in order. Works on a v2.1 map (tools/stage1_greybox) or on its own result.
local map = workspace.NightgardenMap
if not game.ServerStorage:FindFirstChild("NG_OldMap") then
	local copy = map:Clone()
	copy.Name = "NG_OldMap"
	copy.Parent = game.ServerStorage -- only until the new map is checked
end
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
keep(map.ServiceRow, { "SeedShop", "EggPetShop", "FarmUpgrade", "PetCollection" })
for _, s in map.ServiceRow:GetChildren() do keep(s, { "ServicePoint_Reserved" }) end
keep(map.MarketSquare, { "SellingMarket_West", "SellingMarket_East" })
for _, s in map.MarketSquare:GetChildren() do keep(s, { "ServicePoint_Reserved" }) end
local shop = map.ServiceRow:FindFirstChild("HarvesterShop")
if not shop then
	shop = Instance.new("Model") shop.Name = "HarvesterShop"
	map.ServiceRow.SeedShop.ServicePoint_Reserved:Clone().Parent = shop
	shop.Parent = map.ServiceRow
end
keep(map.ArenaDistrict, { "MatchFloor", "Queue_Casual", "DistrictGround" })
keep(map.SafeZones_PROVISIONAL, { "Safe_*" })
keep(map.FarmToMarketRoute, { "PvPField_*", "Clearing_*", "ContestedTravel_*" })
keep(map.WildsCombatBelt, { "Ground_*", "CombatZone_*", "BoundaryWall_*" })
keep(map.Roads, { "RingRoad_*", "OuterRoad_*", "CrossRoad_*", "Avenue_*" })
local art = map:FindFirstChild("Art") if art then art:Destroy() end
art = Instance.new("Folder") art.Name = "Art" art.Parent = map

local GRASS, FIELD, WILD, ROAD = rgb(86, 152, 62), rgb(104, 164, 66), rgb(66, 128, 60), rgb(196, 160, 112)
local function slab(p, x, z, sx, sz, top, color, mat)
	p.Anchored, p.CanCollide, p.Transparency, p.CastShadow = true, true, 0, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = V(sx, 2, sz), CF(x, top - 1, z), color, mat
end
slab(map.CentralHub.HubGround, 0, 0, 440, 440, 0.3, GRASS, M.Grass)
slab(map.CentralPlaza.PlazaGround, 0, 0, 20, 20, 0.28, GRASS, M.Grass)
slab(map.ArenaDistrict.DistrictGround, 148, 72, 144, 296, 0.35, rgb(214, 186, 140), M.Sand)
slab(map.ArenaDistrict.MatchFloor, 178, 50, 72, 200, 0.6, rgb(232, 196, 134), M.Sand)
slab(map.ArenaDistrict.Queue_Casual, 88, -45, 20, 30, 0.42, rgb(236, 226, 206), M.SmoothPlastic)
-- roads: ring 220-244, outer 354-378 (the farms begin behind it), four cross roads
local R = map.Roads
for _, d in { { "N", 0, -1 }, { "S", 0, 1 }, { "E", 1, 0 }, { "W", -1, 0 } } do
	local n, x, z = d[1], d[2], d[3]
	local along = x == 0
	slab(R["RingRoad_" .. n], x * 232, z * 232, if along then 488 else 24, if along then 24 else 440, 0.32, ROAD, M.Ground)
	slab(R["OuterRoad_" .. n], x * 366, z * 366, if along then 756 else 24, if along then 24 else 708, 0.32, ROAD, M.Ground)
	slab(R["CrossRoad_" .. n], x * 299, z * 299, if along then 24 else 110, if along then 110 else 24, 0.34, ROAD, M.Ground)
	slab(map.FarmToMarketRoute["PvPField_" .. n], x * 299, z * 299, if along then 708 else 110, if along then 110 else 488, 0.3, FIELD, M.Grass)
	local c = map.FarmToMarketRoute["ContestedTravel_PvP_" .. n]
	c.Size, c.CFrame, c.Transparency, c.CanCollide, c.CanQuery = V(if along then 708 else 110, 1, if along then 110 else 488), CF(x * 299, 1, z * 299), 1, false, false
end
for _, n in { "N", "S", "E", "W" } do R["Avenue_" .. n]:Destroy() end
for _, c in { { "NE", 1, -1 }, { "NW", -1, -1 }, { "SE", 1, 1 }, { "SW", -1, 1 } } do
	slab(map.FarmToMarketRoute["Clearing_" .. c[1]], c[2] * 469, c[3] * 469, 182, 182, 0.3, FIELD, M.Grass)
end
for _, p in map.WildsCombatBelt:GetChildren() do
	if p.Name:sub(1, 7) == "Ground_" then
		p.Size, p.CFrame, p.Color, p.Material = V(p.Size.X, 2, p.Size.Z), CF(p.Position.X, 0.29 - 1, p.Position.Z), WILD, M.Grass
		p.CastShadow, p.TopSurface = false, Enum.SurfaceType.Smooth
	elseif p.Name:sub(1, 11) == "CombatZone_" or p.Name:sub(1, 9) == "BoundaryW" then
		p.Transparency = 1
		if p.Name:sub(1, 9) == "BoundaryW" then p.Size = V(p.Size.X, 80, p.Size.Z) p.Position = V(p.Position.X, 40, p.Position.Z) end
	end
end
for _, p in map.SafeZones_PROVISIONAL:GetChildren() do p.Transparency, p.CanCollide, p.CanQuery, p.CanTouch = 1, false, false, false end
local b = workspace.Baseplate
b.Color, b.Material = rgb(74, 138, 62), M.Grass
for _, d in b:GetChildren() do if d:IsA("Texture") or d:IsA("Decal") then d:Destroy() end end
map:SetAttribute("GeneratorVersion", "3.0") map:SetAttribute("Stage", "3-art")

-- the 16 farms: 160 x 180, the same order and the same reference part (Starter_60x60) as before.
-- In a farm's own space the gate is at z = -40 (toward the hub) and the back at z = 140.
for id = 1, 16 do
	local lot = map.CropFarmDistrict[string.format("CropPlot_%02d", id)]
	keep(lot, { "Starter_60x60" })
	local s = lot.Starter_60x60
	local side = (id - 1) // 4 -- 0 north, 1 east, 2 south, 3 west (clockwise)
	local k = (id - 1) % 4
	local along = ({ -270, -90, 90, 270 })[k + 1]
	local pos = ({ V(along, 0, -420), V(420, 0, along), V(-along, 0, 420), V(-420, 0, -along) })[side + 1]
	local cf = CFrame.lookAt(pos, V(if side % 2 == 0 then pos.X else 0, 0, if side % 2 == 0 then 0 else pos.Z))
	s.Size, s.CFrame = V(60, 0.35, 60), cf + V(0, 0.13, 0) -- hidden: the art lies over it
	s.Transparency, s.CanCollide, s.CanQuery, s.CastShadow = 1, false, false, false
	local g = Instance.new("Part") g.Name = "Yard" g.Parent = lot
	slab(g, 0, 0, 160, 182, 0.3, rgb(96, 160, 64), M.Grass)
	g.Size, g.CFrame = V(160, 2, 182), cf * CF(0, 0.3 - 1, 51)
	lot.PrimaryPart = s
	lot.WorldPivot = cf
	for _, a in { "ExpansionTiers", "StarterSize", "FullFootprint" } do lot:SetAttribute(a, nil) end
	lot:SetAttribute("FullFootprint", "160x180")
end
local where = {}
for id = 1, 16 do table.insert(where, tostring(id) .. ":" .. tostring(map.CropFarmDistrict[string.format("CropPlot_%02d", id)].Starter_60x60.Position)) end
return "ok " .. #map:GetDescendants() .. "\n" .. table.concat(where, " | ")
