--[[
	Nightgarden — Stage 1 greybox map generator (v2.1 — central hub, 16 lots, PvP field; D-069, D-072)
	Run in Roblox Studio (Edit DataModel) via the Studio MCP `execute_luau` tool or the Command Bar.

	* Idempotent: deletes and rebuilds ONLY Workspace.NightgardenMap. Nothing else is touched,
	  except that the place's existing default SpawnLocation is reused as plaza spawn 1.
	* Greybox only: anchored Parts, flat colours, BillboardGui labels. No scripts, no gameplay,
	  no shops/prompts/currency, no ForgeGUI or external assets.
	* All dimensions are PROVISIONAL (see docs/MAP_SPEC.md §8). Units: studs. North = -Z.
]]

local MAP = "NightgardenMap"
local existing = workspace:FindFirstChild(MAP)
if existing then existing:Destroy() end

local root = Instance.new("Folder")
root.Name = MAP
root:SetAttribute("Stage", "1-greybox")
root:SetAttribute("GeneratorVersion", "2.1")
-- Place setting (user requests D-061, D-072, then D-074 on 2026-12-15): very fast base walk
-- speed so players cross the big v2.1 map quickly (hub to a plot is about 9 s). Provisional;
-- the Stage 12 movement system owns final tuning. Roblox default is 16.
game:GetService("StarterPlayer").CharacterWalkSpeed = 50
root:SetAttribute("ProvisionalServerSize", 16)
root.Parent = workspace

local COL = {
	road = Color3.fromRGB(88, 88, 94),
	road2 = Color3.fromRGB(100, 100, 106),
	plaza = Color3.fromRGB(205, 196, 176),
	tower = Color3.fromRGB(70, 80, 120),
	beacon = Color3.fromRGB(255, 225, 120),
	board = Color3.fromRGB(60, 60, 70),
	apron = Color3.fromRGB(150, 150, 150),
	cropLand = Color3.fromRGB(176, 158, 116),
	soil = Color3.fromRGB(112, 80, 52),
	expansion = Color3.fromRGB(196, 120, 96),
	edge = Color3.fromRGB(240, 240, 240),
	lotEdge = Color3.fromRGB(215, 200, 160),
	post = Color3.fromRGB(80, 60, 40),
	visitor = Color3.fromRGB(70, 140, 230),
	animalGround = Color3.fromRGB(150, 172, 122),
	animalLand = Color3.fromRGB(168, 182, 128),
	pen = Color3.fromRGB(205, 182, 120),
	lane = Color3.fromRGB(120, 110, 90),
	collect = Color3.fromRGB(90, 190, 200),
	place = Color3.fromRGB(230, 210, 150),
	merge = Color3.fromRGB(190, 120, 220),
	shed = Color3.fromRGB(130, 100, 80),
	wall = Color3.fromRGB(120, 115, 105),
	locked = Color3.fromRGB(200, 60, 60),
	court = Color3.fromRGB(186, 186, 192),
	stallFloor = Color3.fromRGB(160, 160, 165),
	roof = Color3.fromRGB(70, 70, 80),
	counter = Color3.fromRGB(110, 90, 70),
	servicePad = Color3.fromRGB(250, 250, 255),
	seed = Color3.fromRGB(110, 170, 90),
	egg = Color3.fromRGB(240, 200, 120),
	pet = Color3.fromRGB(240, 150, 170),
	sell = Color3.fromRGB(230, 190, 60),
	upgrade = Color3.fromRGB(110, 150, 220),
	token = Color3.fromRGB(150, 110, 200),
	arenaGround = Color3.fromRGB(170, 165, 185),
	arenaFloor = Color3.fromRGB(120, 112, 150),
	arenaWall = Color3.fromRGB(95, 90, 120),
	casual = Color3.fromRGB(90, 190, 110),
	ranked = Color3.fromRGB(150, 90, 210),
	team = Color3.fromRGB(230, 200, 70),
	boundary = Color3.fromRGB(220, 60, 60),
	safe = Color3.fromRGB(70, 220, 120),
	contested = Color3.fromRGB(245, 140, 40),
	clearing = Color3.fromRGB(150, 160, 110),
	ridge = Color3.fromRGB(125, 140, 95),
	cover = Color3.fromRGB(140, 130, 115),
	trunk = Color3.fromRGB(95, 70, 45),
	leaves = Color3.fromRGB(70, 130, 70),
	wilds = Color3.fromRGB(120, 140, 100),
	boundaryWall = Color3.fromRGB(90, 90, 100),
}

local NOCOLLIDE = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }

local function mk(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, props: { [string]: any }?, class: string?)
	local p = Instance.new(class or "Part") :: BasePart
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then
		for k, v in pairs(props) do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

-- Solid flat slab from y=0 up to topY over the world rectangle (x1,z1)-(x2,z2).
local function flat(parent, name, x1, z1, x2, z2, topY, color, props)
	local sx, sz = math.abs(x2 - x1), math.abs(z2 - z1)
	return mk(parent, name, Vector3.new(sx, topY, sz), CFrame.new((x1 + x2) / 2, topY / 2, (z1 + z2) / 2), color, props)
end

-- Non-colliding translucent marker sheet (safe zones / contested travel).
local function overlay(parent, name, x1, z1, x2, z2, color, transparency)
	local props = table.clone(NOCOLLIDE)
	props.Transparency = transparency
	local sx, sz = math.abs(x2 - x1), math.abs(z2 - z1)
	return mk(parent, name, Vector3.new(sx, 0.05, sz), CFrame.new((x1 + x2) / 2, 0.7, (z1 + z2) / 2), color, props)
end

local function label(parent, text: string, pos: Vector3, w: number, h: number, maxDist: number?, bg: Color3?)
	local a = mk(parent, "Label_" .. (string.gsub(text, "[^%w]+", "_")):sub(1, 40), Vector3.new(1, 1, 1), CFrame.new(pos), Color3.new(1, 1, 1), NOCOLLIDE)
	a.Transparency = 1
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(w, h) -- scale == studs for BillboardGui
	bb.LightInfluence = 0
	bb.MaxDistance = maxDist or 5000
	bb.Parent = a
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = bg or Color3.fromRGB(20, 20, 28)
	t.BackgroundTransparency = 0.15
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.Text = text
	t.Parent = bb
	return a
end

-- Ground-painted label: SurfaceGui on a thin, invisible, non-colliding sheet. Never blocks the
-- player camera (billboards at head height did — found in the v1.0 playtest). `cf` places the
-- sheet; w = text width (sheet X), d = text height (sheet Z).
local function groundLabel(parent, text: string, cf: CFrame, w: number, d: number, bg: Color3?)
	local props = table.clone(NOCOLLIDE)
	props.Transparency = 1
	-- A Top-face SurfaceGui lays its text along the part's Z axis, so the sheet is rotated -90°
	-- and its size swapped: text then reads along cf's +X with the top of the letters toward cf's -Z.
	local s = mk(parent, "GroundLabel_" .. (string.gsub(text, "[^%w]+", "_")):sub(1, 40), Vector3.new(d, 0.05, w), cf * CFrame.Angles(0, -math.pi / 2, 0), Color3.new(1, 1, 1), props)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Top
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 20
	g.LightInfluence = 0
	g.MaxDistance = 3000
	g.Parent = s
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = bg or Color3.fromRGB(20, 20, 28)
	t.BackgroundTransparency = 0.2
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.Text = text
	t.Parent = g
	return s
end
local GY = 0.75 -- ground-label height: above every floor slab and the 0.7 zone overlays
local function gAt(x, z, yawDeg) return CFrame.new(x, GY, z) * CFrame.Angles(0, math.rad(yawDeg or 0), 0) end

local YAW = { N = 0, S = math.pi, E = -math.pi / 2, W = math.pi / 2 }

-- Open-front stall. `facing` = world direction the open front faces.
local function stall(parent, name, cx, cz, w, d, facing, color, text, locked)
	local m = Instance.new("Model")
	m.Name = name
	local cf = CFrame.new(cx, 0, cz) * CFrame.Angles(0, YAW[facing], 0)
	local H = 12
	mk(m, "Floor", Vector3.new(w, 0.5, d), cf * CFrame.new(0, 0.25, 0), COL.stallFloor)
	mk(m, "BackWall", Vector3.new(w, H, 1), cf * CFrame.new(0, H / 2, d / 2 - 0.5), color)
	mk(m, "SideWallL", Vector3.new(1, H, d), cf * CFrame.new(-w / 2 + 0.5, H / 2, 0), color)
	mk(m, "SideWallR", Vector3.new(1, H, d), cf * CFrame.new(w / 2 - 0.5, H / 2, 0), color)
	mk(m, "Roof", Vector3.new(w + 2, 1, d + 2), cf * CFrame.new(0, H + 0.5, 0), COL.roof)
	mk(m, "Counter_Placeholder", Vector3.new(w * 0.5, 3, 2), cf * CFrame.new(0, 1.5, d / 2 - 6), COL.counter)
	mk(m, "ServicePoint_Reserved", Vector3.new(10, 0.55, 6), cf * CFrame.new(0, 0.275, -d / 2 - 4), locked and COL.locked or COL.servicePad)
	if locked then
		mk(m, "LockedBarrier", Vector3.new(w - 2, 8, 0.5), cf * CFrame.new(0, 4, -d / 2 + 0.75), COL.locked, { Transparency = 0.45 })
	end
	label(m, text, (cf * CFrame.new(0, H + 6, 0)).Position, math.max(w * 0.9, 26), 6, 2500, locked and Color3.fromRGB(110, 20, 20) or nil)
	m:SetAttribute("ReservedService", text)
	m:SetAttribute("Locked", locked == true)
	m.Parent = parent
	return m
end

-- Low ridge for modest terrain variation (3 studs high, ~14° slopes). Axis runs along X.
local function ridge(parent, cx, cz)
	mk(parent, "Ridge_A", Vector3.new(20, 3, 12), CFrame.new(cx, 1.5, cz - 6), COL.ridge, nil, "WedgePart")
	mk(parent, "Ridge_B", Vector3.new(20, 3, 12), CFrame.new(cx, 1.5, cz + 6) * CFrame.Angles(0, math.pi, 0), COL.ridge, nil, "WedgePart")
end

-- Placeholder fight props (v1.4, user request): plain anchored Parts only — no scripts,
-- no destructibility, no tuning. Exact cover sizes are provisional until combat playtests.
local function coverWall(parent, x, z, yawDeg) -- 12 long, 6 high, 2 thick
	mk(parent, "CoverWall", Vector3.new(12, 6, 2), CFrame.new(x, 3, z) * CFrame.Angles(0, math.rad(yawDeg or 0), 0), COL.cover)
end
local function rampProp(parent, x, z, yawDeg) -- climbable wedge 10 wide, 5 high, 14 long
	mk(parent, "Ramp", Vector3.new(10, 5, 14), CFrame.new(x, 2.5, z) * CFrame.Angles(0, math.rad(yawDeg or 0), 0), COL.cover, nil, "WedgePart")
end
local function platformProp(parent, x, z, yawDeg) -- 12x4x12 low platform with a ramp up one side
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yawDeg or 0), 0)
	mk(parent, "LowPlatform", Vector3.new(12, 4, 12), cf * CFrame.new(0, 2, 0), COL.cover)
	mk(parent, "PlatformRamp", Vector3.new(12, 4, 10), cf * CFrame.new(0, 2, 11) * CFrame.Angles(0, math.pi, 0), COL.cover, nil, "WedgePart")
end
local function tree(parent, x, z)
	mk(parent, "TreeTrunk", Vector3.new(10, 2, 2), CFrame.new(x, 5, z) * CFrame.Angles(0, 0, math.pi / 2), COL.trunk, { Shape = Enum.PartType.Cylinder })
	mk(parent, "TreeCanopy", Vector3.new(10, 10, 10), CFrame.new(x, 13, z), COL.leaves, { Shape = Enum.PartType.Ball, CanCollide = false })
end

------------------------------------------------------------------------------------------
-- Property lots. Local frame: origin at road-edge centre, local -Z faces the road.
------------------------------------------------------------------------------------------
local function cropLot(parent, id: number, cx: number, roadEdgeZ: number, facing: string)
	local m = Instance.new("Model")
	m.Name = string.format("CropPlot_%02d", id)
	local cf = CFrame.new(cx, 0, roadEdgeZ) * CFrame.Angles(0, YAW[facing], 0)
	local function at(x, y, z) return cf * CFrame.new(x, y, z) end
	-- 100 x 106 lot: 6-stud entrance apron, 60x60 starter, T1 side strips 20x60, T2 back strip 100x40
	mk(m, "EntranceApron", Vector3.new(100, 0.3, 6), at(0, 0.15, 3), COL.apron)
	mk(m, "Starter_60x60", Vector3.new(60, 0.35, 60), at(0, 0.175, 36), COL.soil)
	mk(m, "Expansion_T1_Left_LOCKED", Vector3.new(20, 0.3, 60), at(-40, 0.15, 36), COL.expansion)
	mk(m, "Expansion_T1_Right_LOCKED", Vector3.new(20, 0.3, 60), at(40, 0.15, 36), COL.expansion)
	mk(m, "Expansion_T2_Back_LOCKED", Vector3.new(100, 0.3, 40), at(0, 0.15, 86), COL.expansion)
	-- starter boundary (flat, walkable) with 14-stud entrance gap
	mk(m, "StarterEdge_L", Vector3.new(0.8, 0.42, 60), at(-30, 0.21, 36), COL.edge)
	mk(m, "StarterEdge_R", Vector3.new(0.8, 0.42, 60), at(30, 0.21, 36), COL.edge)
	mk(m, "StarterEdge_Back", Vector3.new(60, 0.42, 0.8), at(0, 0.21, 66), COL.edge)
	mk(m, "StarterEdge_FrontL", Vector3.new(23, 0.42, 0.8), at(-18.5, 0.21, 6), COL.edge)
	mk(m, "StarterEdge_FrontR", Vector3.new(23, 0.42, 0.8), at(18.5, 0.21, 6), COL.edge)
	-- outer lot boundary (full expansion footprint)
	mk(m, "LotEdge_L", Vector3.new(0.8, 0.4, 106), at(-50, 0.2, 53), COL.lotEdge)
	mk(m, "LotEdge_R", Vector3.new(0.8, 0.4, 106), at(50, 0.2, 53), COL.lotEdge)
	mk(m, "LotEdge_Back", Vector3.new(100, 0.4, 0.8), at(0, 0.2, 106), COL.lotEdge)
	for _, p in ipairs({ { -30, 6 }, { 30, 6 }, { -30, 66 }, { 30, 66 } }) do
		mk(m, "CornerPost", Vector3.new(1, 4, 1), at(p[1], 2, p[2]), COL.post)
	end
	mk(m, "GatePost_L", Vector3.new(1.5, 8, 1.5), at(-7.75, 4, 6), COL.post)
	mk(m, "GatePost_R", Vector3.new(1.5, 8, 1.5), at(7.75, 4, 6), COL.post)
	mk(m, "VisitorAccessPoint_Placeholder", Vector3.new(8, 0.45, 4), at(18, 0.225, 3), COL.visitor)
	local flip = CFrame.Angles(0, math.pi, 0) -- ground text reads from the road, top pointing into the lot
	label(m, string.format("CROP PLOT %02d", id), at(0, 26, 36).Position, 30, 6, 3000, Color3.fromRGB(70, 45, 20))
	local along = CFrame.Angles(0, math.rad(90), 0) -- T1 strips are long and thin: text runs along them
	groundLabel(m, string.format("CROP PLOT %02d — STARTER 60x60", id), at(0, GY, 15) * flip, 54, 9, Color3.fromRGB(70, 45, 20))
	groundLabel(m, "T1 EXPANSION — LOCKED", at(-40, GY, 36) * flip * along, 50, 12, Color3.fromRGB(110, 40, 30))
	groundLabel(m, "T1 EXPANSION — LOCKED", at(40, GY, 36) * flip * along, 50, 12, Color3.fromRGB(110, 40, 30))
	groundLabel(m, "T2 EXPANSION — LOCKED", at(0, GY, 86) * flip, 84, 16, Color3.fromRGB(110, 40, 30))
	groundLabel(m, "VISITOR", at(18, GY, 3) * flip, 12, 4, Color3.fromRGB(20, 50, 110))
	m:SetAttribute("PlotType", "Crop")
	m:SetAttribute("PlotId", id)
	m:SetAttribute("StarterSize", "60x60")
	m:SetAttribute("FullFootprint", "100x100 (+6 apron)")
	m:SetAttribute("ExpansionTiers", "T1 = two 20x60 side strips; T2 = 100x40 back strip (provisional)")
	m.Parent = parent
	return m
end

------------------------------------------------------------------------------------------
local HUB, RING = 220, 244
-- v2.1 (D-072, user request 2026-12-14): 16 players per server, so 16 Crop Farm lots, four per
-- side, pushed out past an open PvP field. The Animal Farm district is removed for now.
--   Hub ring road  220..244
--   Open PvP field 244..404 (contested, cover props; combat rules TBD, never Ranked)
--   Outer road     404..428
--   Crop lots      road edge at 428, extend outward 106 (to 534); centres -270,-90,90,270
--   Wilds belt     560..630 (outer edge, boundary walls)
local PVP_OUT, OUTER = 404, 428
local LOT_X = { -270, -90, 90, 270 }

------------------------------------------------------------------------------------------
-- 1. Hub ground, ring road, avenues
------------------------------------------------------------------------------------------
local roads = Instance.new("Model")
roads.Name = "Roads"
flat(roads, "RingRoad_N", -RING, -RING, RING, -HUB, 0.43, COL.road)
flat(roads, "RingRoad_S", -RING, HUB, RING, RING, 0.43, COL.road)
flat(roads, "RingRoad_W", -RING, -HUB, -HUB, HUB, 0.43, COL.road)
flat(roads, "RingRoad_E", HUB, -HUB, RING, HUB, 0.43, COL.road)
-- outer road loop in front of all 16 lots, and four roads across the PvP field
flat(roads, "OuterRoad_N", -OUTER, -OUTER, OUTER, -PVP_OUT, 0.43, COL.road)
flat(roads, "OuterRoad_S", -OUTER, PVP_OUT, OUTER, OUTER, 0.43, COL.road)
flat(roads, "OuterRoad_W", -OUTER, -PVP_OUT, -PVP_OUT, PVP_OUT, 0.43, COL.road)
flat(roads, "OuterRoad_E", PVP_OUT, -PVP_OUT, OUTER, PVP_OUT, 0.43, COL.road)
flat(roads, "CrossRoad_N", -12, -PVP_OUT, 12, -RING, 0.4, COL.road2)
flat(roads, "CrossRoad_S", -12, RING, 12, PVP_OUT, 0.4, COL.road2)
flat(roads, "CrossRoad_W", -PVP_OUT, -12, -RING, 12, 0.4, COL.road2)
flat(roads, "CrossRoad_E", RING, -12, PVP_OUT, 12, 0.4, COL.road2)
-- avenues from the plaza to the ring road (over the hub ground)
flat(roads, "Avenue_N", -12, -HUB, 12, -70, 0.4, COL.road2)
flat(roads, "Avenue_S", -12, 70, 12, HUB, 0.4, COL.road2)
flat(roads, "Avenue_W", -HUB, -12, -70, 12, 0.4, COL.road2)
flat(roads, "Avenue_E", 70, -12, 100, 12, 0.4, COL.road2)
for _, p in ipairs({ { 0, -232, 0 }, { 0, 232, 0 }, { -232, 0, 90 }, { 232, 0, 90 } }) do
	groundLabel(roads, "RING ROAD", gAt(p[1], p[2], p[3]), 36, 9)
end
roads.Parent = root
task.wait()

local hub = Instance.new("Model")
hub.Name = "CentralHub"
flat(hub, "HubGround", -HUB, -HUB, HUB, HUB, 0.3, COL.court)
label(hub, "NIGHTGARDEN HUB — shops · market · arena", Vector3.new(0, 70, 0), 70, 10, 8000, Color3.fromRGB(30, 30, 70))
hub:SetAttribute("Layout", "v2.0 central hub (D-069)")
hub.Parent = root
task.wait()

------------------------------------------------------------------------------------------
-- 2. Central spawn & social plaza (unchanged footprint, centre of the hub)
------------------------------------------------------------------------------------------
local plaza = Instance.new("Model")
plaza.Name = "CentralPlaza"
flat(plaza, "PlazaGround", -70, -70, 70, 70, 0.45, COL.plaza)
mk(plaza, "Landmark_Tower", Vector3.new(10, 40, 10), CFrame.new(0, 20, 0), COL.tower)
mk(plaza, "Landmark_Beacon", Vector3.new(7, 7, 7), CFrame.new(0, 43.5, 0), COL.beacon, { Shape = Enum.PartType.Ball, Material = Enum.Material.Neon })
label(plaza, "NIGHTGARDEN PLAZA — SPAWN", Vector3.new(0, 54, 0), 64, 10, 6000, Color3.fromRGB(30, 30, 70))
local boards = {
	{ "WELCOME / TUTORIAL BOARD", Vector3.new(-50, 0, -50) },
	{ "LEADERBOARDS", Vector3.new(50, 0, -50) },
	{ "NOTICES / EVENTS", Vector3.new(-50, 0, 50) },
	{ "SOCIAL / PROFILE BOARD", Vector3.new(50, 0, 50) },
}
for _, b in ipairs(boards) do
	local pos = b[2] + Vector3.new(0, 6.45, 0)
	mk(plaza, "Board_" .. (string.gsub(b[1], "[^%w]+", "_")), Vector3.new(24, 12, 1), CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0)), COL.board)
	label(plaza, b[1], pos + Vector3.new(0, 9, 0), 22, 4, 600)
end
groundLabel(plaza, "SOCIAL MEETING SPACE", gAt(-40, 0), 30, 5)
groundLabel(plaza, "SOCIAL MEETING SPACE", gAt(40, 0), 30, 5)
label(plaza, "NORTH: SELLING MARKET", Vector3.new(0, 20, -66), 30, 6, 1200)
label(plaza, "WEST: SEED SHOP · FARM EXPANSION", Vector3.new(-66, 20, 0), 34, 5, 1200)
label(plaza, "EAST: ARENA", Vector3.new(66, 20, 0), 22, 5, 1200)
label(plaza, "SOUTH: EGGS · PETS · PET MERGE", Vector3.new(0, 20, 66), 36, 5, 1200)
local spawns = Instance.new("Folder")
spawns.Name = "Spawns"
spawns.Parent = plaza
local oldSpawn = workspace:FindFirstChildOfClass("SpawnLocation")
for k = 0, 7 do
	local a = math.rad(22.5 + 45 * k)
	local dir = Vector3.new(math.sin(a), 0, -math.cos(a))
	local pos = dir * 32 + Vector3.new(0, 0.95, 0)
	local s: SpawnLocation
	if k == 0 and oldSpawn then
		s = oldSpawn
	else
		s = Instance.new("SpawnLocation")
	end
	s.Name = string.format("PlazaSpawn_%d", k + 1)
	s.Anchored = true
	s.Size = Vector3.new(6, 1, 6)
	s.CFrame = CFrame.lookAt(pos, pos + dir)
	s.Neutral = true
	s.AllowTeamChangeOnTouch = false
	s.Duration = 0
	s.Color = Color3.fromRGB(120, 200, 255)
	s.Material = Enum.Material.SmoothPlastic
	s.Parent = spawns
end
plaza.Parent = root
task.wait()

------------------------------------------------------------------------------------------
-- 3. Shops and services inside the hub. Model names "ServiceRow" and "MarketSquare" are
-- kept because gameplay code looks the stalls up by them.
--   West band  : Seed Shop, Farm Expansion, Animal Shop (locked), Animal Merge (locked)
--   South band : Egg/Pet Shop, Pet Collection, Pet Merge, Battle Token Shop
------------------------------------------------------------------------------------------
local service = Instance.new("Model")
service.Name = "ServiceRow"
stall(service, "SeedShop", -120, -40, 34, 24, "E", COL.seed, "SEED SHOP")
stall(service, "FarmUpgrade", -120, 40, 34, 24, "E", COL.upgrade, "FARM EXPANSION / UPGRADES")
stall(service, "AnimalShop", -190, -40, 34, 24, "E", COL.wall, "ANIMAL SHOP — LOCKED", true)
stall(service, "AnimalMerge", -190, 40, 34, 24, "E", COL.wall, "ANIMAL MERGE STATION (shared) — LOCKED", true)
stall(service, "EggPetShop", -170, 140, 34, 24, "N", COL.egg, "EGG / PET SHOP")
stall(service, "PetCollection", -110, 140, 34, 24, "N", COL.pet, "PET COLLECTION / EQUIPMENT")
stall(service, "PetMerge", -50, 140, 34, 24, "N", COL.merge, "PET MERGE STATION (shared)")
stall(service, "BattleTokenShop", 40, 140, 34, 24, "N", COL.token, "BATTLE TOKEN SHOP (placeholder)")
groundLabel(service, "FARM SERVICES", gAt(-155, 0), 40, 8)
groundLabel(service, "PET SERVICES", gAt(-110, 100), 40, 8)
service.Parent = root
task.wait()

local market = Instance.new("Model")
market.Name = "MarketSquare"
for _, side in ipairs({ -1, 1 }) do
	local x = 110 * side
	stall(market, side < 0 and "SellingMarket_West" or "SellingMarket_East", x, -150, 80, 32, "S", COL.sell, "SELLING MARKET")
	mk(market, "CargoDropOff_Outer", Vector3.new(15, 0.6, 28), CFrame.new(x + 55 * side, 0.3, -150), COL.sell)
	mk(market, "CargoDropOff_Inner", Vector3.new(15, 0.6, 28), CFrame.new(x - 52 * side, 0.3, -150), COL.sell)
	groundLabel(market, "CARGO DROP-OFF", CFrame.new(x + 55 * side, 0.9, -150) * CFrame.Angles(0, math.rad(90), 0), 26, 12)
	groundLabel(market, "CARGO DROP-OFF", CFrame.new(x - 52 * side, 0.9, -150) * CFrame.Angles(0, math.rad(90), 0), 26, 12)
end
groundLabel(market, "MARKET SQUARE — SELL HERE", gAt(0, -110), 60, 10, Color3.fromRGB(110, 85, 10))
label(market, "MARKET SQUARE — SELL HERE", Vector3.new(0, 34, -150), 48, 8, 6000, Color3.fromRGB(110, 85, 10))
market.Parent = root
task.wait()

------------------------------------------------------------------------------------------
-- 4. Arena (east side of the hub: x 76..220, z -76..220)
------------------------------------------------------------------------------------------
local arena = Instance.new("Model")
arena.Name = "ArenaDistrict"
flat(arena, "DistrictGround", 76, -76, HUB, HUB, 0.35, COL.arenaGround)
flat(arena, "Queue_Casual", 78, -60, 98, -30, 0.5, COL.casual)
flat(arena, "Queue_TeamCustom", 78, 30, 98, 70, 0.5, COL.team)
flat(arena, "Queue_Ranked_ToSeparateServer", 78, 150, 98, 180, 0.5, COL.ranked)
groundLabel(arena, "CASUAL QUEUE", gAt(88, -45, 90), 26, 6, Color3.fromRGB(20, 80, 30))
groundLabel(arena, "TEAM / CUSTOM QUEUE", gAt(88, 50, 90), 30, 6, Color3.fromRGB(110, 90, 10))
groundLabel(arena, "RANKED → separate server", gAt(88, 165, 90), 26, 6, Color3.fromRGB(70, 30, 110))
flat(arena, "ArenaInteriorFloor", 101, -65, 217, 217, 0.45, COL.arenaGround)
local AH = 14
local function wall(name, x1, z1, x2, z2)
	local sx, sz = math.max(math.abs(x2 - x1), 2), math.max(math.abs(z2 - z1), 2)
	mk(arena, name, Vector3.new(sx, AH, sz), CFrame.new((x1 + x2) / 2, AH / 2, (z1 + z2) / 2), COL.arenaWall)
end
-- west wall with four entrances: casual (-52..-38), main avenue (-7..7), team (43..57), ranked (158..172)
wall("Wall_W_1", 99, -66, 101, -52)
wall("Wall_W_2", 99, -38, 101, -7)
wall("Wall_W_3", 99, 7, 101, 43)
wall("Wall_W_4", 99, 57, 101, 158)
wall("Wall_W_5", 99, 172, 101, 218)
wall("Wall_N", 99, -67, 219, -65)
wall("Wall_E", 217, -66, 219, 218)
wall("Wall_S_1", 99, 216, 150, 218) -- exit gap 150..164 to the south ring road
wall("Wall_S_2", 164, 216, 219, 218)
flat(arena, "Waiting_Casual", 104, -62, 136, -12, 0.55, COL.casual)
flat(arena, "PartyArea_TeamCustom", 104, 14, 136, 90, 0.55, COL.team)
flat(arena, "Waiting_Ranked", 104, 120, 136, 212, 0.55, COL.ranked)
flat(arena, "MatchFloor", 142, -50, 214, 150, 0.6, COL.arenaFloor)
flat(arena, "Boundary_N", 142, -50, 214, -49, 0.66, COL.boundary)
flat(arena, "Boundary_S", 142, 149, 214, 150, 0.66, COL.boundary)
flat(arena, "Boundary_W", 142, -50, 143, 150, 0.66, COL.boundary)
flat(arena, "Boundary_E", 213, -50, 214, 150, 0.66, COL.boundary)
mk(arena, "SpectatorStand", Vector3.new(60, 4, 20), CFrame.new(185, 2, 185), COL.arenaWall)
mk(arena, "SpectatorRamp", Vector3.new(20, 4, 10), CFrame.new(150, 2, 185) * CFrame.Angles(0, math.pi / 2, 0), COL.arenaWall, nil, "WedgePart")
label(arena, "ARENA — Casual · Team · Custom", Vector3.new(178, 32, 50), 56, 9, 6000, Color3.fromRGB(50, 30, 90))
groundLabel(arena, "MATCH FLOOR (1v1 · 2v2 · 3v3 · custom)", gAt(178, 50, 90), 70, 10)
groundLabel(arena, "CASUAL WAITING", gAt(120, -37, 90), 28, 5)
groundLabel(arena, "TEAM / CUSTOM PARTY", gAt(120, 52, 90), 30, 5)
groundLabel(arena, "RANKED HANDOFF (teleport, future)", gAt(120, 166, 90), 36, 6)
groundLabel(arena, "SPECTATORS", CFrame.new(185, 4.05, 185), 30, 6)
groundLabel(arena, "ARENA EXIT", gAt(157, 205, 90), 20, 8)
arena.Parent = root
task.wait()

------------------------------------------------------------------------------------------
-- 5. Crop Farm ring: 16 lots facing the hub across the PvP field, four on each side.
-- Numbered clockwise from the north-west: north 1-4, east 5-8, south 9-12, west 13-16.
------------------------------------------------------------------------------------------
local crops = Instance.new("Model")
crops.Name = "CropFarmDistrict"
for i, x in ipairs(LOT_X) do
	cropLot(crops, i, x, -OUTER, "S") -- north side, west to east
end
for i, z in ipairs(LOT_X) do
	cropLot(crops, 4 + i, OUTER, z, "W") -- east side, north to south
end
task.wait()
for i, x in ipairs(LOT_X) do
	cropLot(crops, 8 + i, -x, OUTER, "N") -- south side, east to west
end
for i, z in ipairs(LOT_X) do
	cropLot(crops, 12 + i, -OUTER, -z, "E") -- west side, south to north
end
crops.Parent = root
task.wait()

------------------------------------------------------------------------------------------
-- 6. Animal Farm district: REMOVED in v2.1 (D-072, user request "delete it for now").
-- The Animal Shop / Animal Merge stalls in the hub stay as locked placeholders. Where the
-- Animal Farm goes (off-map area, separate zone or instance) is decided before Stage 20.
------------------------------------------------------------------------------------------

------------------------------------------------------------------------------------------
-- 7. Open PvP field between the hub and the crop lots. Cargo travels lot -> outer road ->
-- across the field -> hub, so harvested crops are exposed here (future, non-ranked
-- skirmishes). Cover walls, ramps, platforms and trees break sightlines. The hub is safe.
------------------------------------------------------------------------------------------
local route = Instance.new("Model")
route.Name = "FarmToMarketRoute"
flat(route, "PvPField_N", -PVP_OUT, -PVP_OUT, PVP_OUT, -RING, 0.3, COL.clearing)
flat(route, "PvPField_S", -PVP_OUT, RING, PVP_OUT, PVP_OUT, 0.3, COL.clearing)
flat(route, "PvPField_W", -PVP_OUT, -RING, -RING, RING, 0.3, COL.clearing)
flat(route, "PvPField_E", RING, -RING, PVP_OUT, RING, 0.3, COL.clearing)
overlay(route, "ContestedTravel_PvP_N", -PVP_OUT, -PVP_OUT, PVP_OUT, -RING, COL.contested, 0.8)
overlay(route, "ContestedTravel_PvP_S", -PVP_OUT, RING, PVP_OUT, PVP_OUT, COL.contested, 0.8)
overlay(route, "ContestedTravel_PvP_W", -PVP_OUT, -RING, -RING, RING, COL.contested, 0.8)
overlay(route, "ContestedTravel_PvP_E", RING, -RING, PVP_OUT, RING, COL.contested, 0.8)
local fieldKinds = { "cover", "tree", "ramp", "cover", "platform", "tree" }
local fk = 0
local function fieldProp(x, z, yaw)
	fk += 1
	local kind = fieldKinds[(fk - 1) % #fieldKinds + 1]
	if kind == "tree" then
		tree(route, x, z)
	elseif kind == "cover" then
		coverWall(route, x, z, yaw)
	elseif kind == "ramp" then
		rampProp(route, x, z, yaw)
	else
		platformProp(route, x, z, yaw)
	end
end
-- two staggered rows of props per side, kept off the cross roads (|along| > 30)
for _, side in ipairs({ { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }) do
	local sx, sz = side[1], side[2]
	for along = -360, 360, 60 do
		-- east/west rows stop short of the corners so they don't overlap the north/south rows
		if math.abs(along) > 30 and (sz ~= 0 or math.abs(along) <= 240) then
			for row, depth in ipairs({ 290, 360 }) do
				local off = (row == 2) and 30 or 0
				local a2 = math.clamp(along + off, -380, 380)
				local x = sx ~= 0 and sx * depth or a2
				local z = sz ~= 0 and sz * depth or a2
				fieldProp(x, z, (sx ~= 0) and 90 or 0)
			end
		end
	end
	task.wait()
end
for _, p in ipairs({ { 0, -324, 0 }, { 0, 324, 0 }, { -324, 0, 90 }, { 324, 0, -90 } }) do
	groundLabel(route, "OPEN PVP FIELD — contested (rules TBD)", gAt(p[1] + (p[3] == 0 and 120 or 0), p[2] + (p[3] ~= 0 and 120 or 0), p[3]), 90, 10, Color3.fromRGB(120, 60, 10))
end
-- corner clearings beyond the lot rows
for _, c in ipairs({ { -1, -1, "NW" }, { 1, -1, "NE" }, { -1, 1, "SW" }, { 1, 1, "SE" } }) do
	local sx, sz = c[1], c[2]
	flat(route, "Clearing_" .. c[3], math.min(sx * 330, sx * 534), math.min(sz * 330, sz * 534), math.max(sx * 330, sx * 534), math.max(sz * 330, sz * 534), 0.3, COL.clearing)
	ridge(route, sx * 480, sz * 470)
	coverWall(route, sx * 400, sz * 470, 45)
	coverWall(route, sx * 470, sz * 400, -45)
	tree(route, sx * 510, sz * 510)
	tree(route, sx * 370, sz * 510)
end
route.Parent = root
task.wait()

------------------------------------------------------------------------------------------
-- 8. Wilds combat belt (outer edge, v2.1 square)
------------------------------------------------------------------------------------------
local wilds = Instance.new("Model")
wilds.Name = "WildsCombatBelt"
local IN_X, OUT_X, IN_N, OUT_N, IN_S, OUT_S = 560, 630, -560, -630, 560, 630
flat(wilds, "Ground_North", -OUT_X, OUT_N, OUT_X, IN_N, 0.25, COL.wilds)
flat(wilds, "Ground_South", -OUT_X, IN_S, OUT_X, OUT_S, 0.25, COL.wilds)
flat(wilds, "Ground_West", -OUT_X, IN_N, -IN_X, IN_S, 0.25, COL.wilds)
flat(wilds, "Ground_East", IN_X, IN_N, OUT_X, IN_S, 0.25, COL.wilds)
overlay(wilds, "CombatZone_North", -OUT_X, OUT_N, OUT_X, IN_N, COL.contested, 0.8)
overlay(wilds, "CombatZone_South", -OUT_X, IN_S, OUT_X, OUT_S, COL.contested, 0.8)
overlay(wilds, "CombatZone_West", -OUT_X, IN_N, -IN_X, IN_S, COL.contested, 0.8)
overlay(wilds, "CombatZone_East", IN_X, IN_N, OUT_X, IN_S, COL.contested, 0.8)
local BW, BT = 16, 4
mk(wilds, "BoundaryWall_North", Vector3.new(2 * OUT_X + 2 * BT, BW, BT), CFrame.new(0, BW / 2, OUT_N - BT / 2), COL.boundaryWall)
mk(wilds, "BoundaryWall_South", Vector3.new(2 * OUT_X + 2 * BT, BW, BT), CFrame.new(0, BW / 2, OUT_S + BT / 2), COL.boundaryWall)
mk(wilds, "BoundaryWall_West", Vector3.new(BT, BW, OUT_S - OUT_N), CFrame.new(-OUT_X - BT / 2, BW / 2, (OUT_N + OUT_S) / 2), COL.boundaryWall)
mk(wilds, "BoundaryWall_East", Vector3.new(BT, BW, OUT_S - OUT_N), CFrame.new(OUT_X + BT / 2, BW / 2, (OUT_N + OUT_S) / 2), COL.boundaryWall)
local kinds = { "tree", "cover", "ramp", "tree", "platform", "cover", "tree" }
local k = 0
local function place(x, z, alongX)
	k += 1
	local kind = kinds[(k - 1) % #kinds + 1]
	local yaw = (alongX and 0 or 90) + ((k % 2 == 0) and 90 or 0)
	if kind == "tree" then
		tree(wilds, x, z)
	elseif kind == "cover" then
		coverWall(wilds, x, z, yaw)
	elseif kind == "ramp" then
		rampProp(wilds, x, z, yaw)
	else
		platformProp(wilds, x, z, yaw)
	end
end
local midN, midS, midW, midE = (IN_N + OUT_N) / 2, (IN_S + OUT_S) / 2, -(IN_X + OUT_X) / 2, (IN_X + OUT_X) / 2
local flipOff = 1
for x = -OUT_X + 20, OUT_X - 20, 36 do
	flipOff = -flipOff
	place(x, midN + 18 * flipOff, true)
	place(x, midS - 18 * flipOff, true)
end
task.wait()
for z = IN_N + 30, IN_S - 30, 36 do
	flipOff = -flipOff
	place(midW + 18 * flipOff, z, false)
	place(midE - 18 * flipOff, z, false)
end
groundLabel(wilds, "WILDS — COMBAT ZONE (rules TBD)", gAt(0, midN), 160, 20, Color3.fromRGB(120, 60, 10))
groundLabel(wilds, "WILDS — COMBAT ZONE (rules TBD)", gAt(0, midS), 160, 20, Color3.fromRGB(120, 60, 10))
groundLabel(wilds, "WILDS — COMBAT ZONE (rules TBD)", gAt(midW, -180, 90), 160, 20, Color3.fromRGB(120, 60, 10))
groundLabel(wilds, "WILDS — COMBAT ZONE (rules TBD)", gAt(midE, -180, -90), 160, 20, Color3.fromRGB(120, 60, 10))
wilds.Parent = root
task.wait()

------------------------------------------------------------------------------------------
-- 9. Safe-zone footprints (provisional, visual only — no logic). The hub is safe except
-- the Arena, which has its own formal match rules.
------------------------------------------------------------------------------------------
local safe = Instance.new("Model")
safe.Name = "SafeZones_PROVISIONAL"
overlay(safe, "Safe_Hub_Main", -HUB, -HUB, 76, HUB, COL.safe, 0.75)
overlay(safe, "Safe_Hub_MarketEast", 76, -HUB, HUB, -76, COL.safe, 0.75)
groundLabel(safe, "SAFE ZONE (provisional)", gAt(-40, -90), 40, 6, Color3.fromRGB(20, 90, 40))
groundLabel(safe, "SAFE ZONE (provisional)", gAt(-40, 200), 40, 6, Color3.fromRGB(20, 90, 40))
safe.Parent = root

local count = 0
for _, d in ipairs(root:GetDescendants()) do
	if d:IsA("BasePart") then count += 1 end
end
return string.format("NightgardenMap v2.1 built: %d parts", count)
