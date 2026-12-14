--[[
	Nightgarden — Stage 1 greybox map generator (v1.4)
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
root:SetAttribute("GeneratorVersion", "1.4")
-- Place setting (user request 2026-12-14, D-061): faster base walk speed. Provisional; the
-- Stage 12 movement system owns final tuning. Roblox default is 16.
game:GetService("StarterPlayer").CharacterWalkSpeed = 24
root:SetAttribute("ProvisionalServerSize", 8)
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

local function animalLot(parent, id: number, cx: number, roadEdgeZ: number, facing: string)
	local m = Instance.new("Model")
	m.Name = string.format("AnimalPlot_%02d", id)
	local cf = CFrame.new(cx, 0, roadEdgeZ) * CFrame.Angles(0, YAW[facing], 0)
	local function at(x, y, z) return cf * CFrame.new(x, y, z) end
	-- 150 x 146 lot: 6 apron, 90x80 starter, T1 side strips 30x80, T2 back strip 150x60
	mk(m, "EntranceApron", Vector3.new(150, 0.3, 6), at(0, 0.15, 3), COL.apron)
	mk(m, "Starter_90x80", Vector3.new(90, 0.35, 80), at(0, 0.175, 46), COL.animalLand)
	mk(m, "Expansion_T1_Left_LOCKED", Vector3.new(30, 0.3, 80), at(-60, 0.15, 46), COL.expansion)
	mk(m, "Expansion_T1_Right_LOCKED", Vector3.new(30, 0.3, 80), at(60, 0.15, 46), COL.expansion)
	mk(m, "Expansion_T2_Back_LOCKED", Vector3.new(150, 0.3, 60), at(0, 0.15, 116), COL.expansion)
	mk(m, "StarterEdge_L", Vector3.new(0.8, 0.42, 80), at(-45, 0.21, 46), COL.edge)
	mk(m, "StarterEdge_R", Vector3.new(0.8, 0.42, 80), at(45, 0.21, 46), COL.edge)
	mk(m, "StarterEdge_Back", Vector3.new(90, 0.42, 0.8), at(0, 0.21, 86), COL.edge)
	mk(m, "StarterEdge_FrontL", Vector3.new(38, 0.42, 0.8), at(-26, 0.21, 6), COL.edge)
	mk(m, "StarterEdge_FrontR", Vector3.new(38, 0.42, 0.8), at(26, 0.21, 6), COL.edge)
	mk(m, "LotEdge_L", Vector3.new(0.8, 0.4, 146), at(-75, 0.2, 73), COL.lotEdge)
	mk(m, "LotEdge_R", Vector3.new(0.8, 0.4, 146), at(75, 0.2, 73), COL.lotEdge)
	mk(m, "LotEdge_Back", Vector3.new(150, 0.4, 0.8), at(0, 0.2, 146), COL.lotEdge)
	mk(m, "GatePost_L", Vector3.new(1.5, 8, 1.5), at(-7.75, 4, 6), COL.post)
	mk(m, "GatePost_R", Vector3.new(1.5, 8, 1.5), at(7.75, 4, 6), COL.post)
	-- reserved functional areas inside the starter property (flat placeholders only)
	for i, x in ipairs({ -28, 0, 28 }) do
		mk(m, "Pen_" .. i .. "_Reserved", Vector3.new(22, 0.45, 24), at(x, 0.225, 62), COL.pen)
	end
	mk(m, "ProductionLane_Reserved", Vector3.new(80, 0.45, 5), at(0, 0.225, 44), COL.lane)
	mk(m, "CollectionPoint_Reserved", Vector3.new(8, 0.5, 8), at(-34, 0.25, 22), COL.collect)
	mk(m, "AnimalPlacement_Reserved", Vector3.new(16, 0.5, 12), at(0, 0.25, 22), COL.place)
	mk(m, "PersonalMergePad_Reserved", Vector3.new(10, 0.5, 10), at(34, 0.25, 22), COL.merge)
	mk(m, "Storage_Placeholder", Vector3.new(12, 8, 10), at(-36, 4, 80), COL.shed)
	mk(m, "VisitorAccessPoint_Placeholder", Vector3.new(8, 0.45, 4), at(20, 0.225, 3), COL.visitor)
	local flip = CFrame.Angles(0, math.pi, 0)
	label(m, string.format("ANIMAL PLOT %02d", id), at(0, 26, 46).Position, 34, 6, 3000, Color3.fromRGB(40, 70, 30))
	local along = CFrame.Angles(0, math.rad(90), 0)
	groundLabel(m, "PENS (3 reserved)", at(0, GY, 62) * flip, 20, 6)
	groundLabel(m, "PRODUCTION LANE", at(0, GY, 44) * flip, 44, 5)
	groundLabel(m, "COLLECT", at(-34, GY, 12) * flip, 16, 4.5)
	groundLabel(m, "PLACEMENT", at(0, GY, 12) * flip, 18, 4.5)
	groundLabel(m, "PERSONAL MERGE PAD", at(32, GY, 12) * flip, 24, 4.5)
	label(m, "STORAGE", at(-36, 14, 80).Position, 10, 3, 250)
	groundLabel(m, "T1 EXPANSION — LOCKED", at(-60, GY, 46) * flip * along, 66, 16, Color3.fromRGB(110, 40, 30))
	groundLabel(m, "T1 EXPANSION — LOCKED", at(60, GY, 46) * flip * along, 66, 16, Color3.fromRGB(110, 40, 30))
	groundLabel(m, "T2 EXPANSION — LOCKED", at(0, GY, 116) * flip, 120, 22, Color3.fromRGB(110, 40, 30))
	groundLabel(m, "VISITOR", at(20, GY, 3) * flip, 12, 4, Color3.fromRGB(20, 50, 110))
	m:SetAttribute("PlotType", "Animal")
	m:SetAttribute("PlotId", id)
	m:SetAttribute("StarterSize", "90x80")
	m:SetAttribute("FullFootprint", "150x140 (+6 apron)")
	m:SetAttribute("ExpansionTiers", "T1 = two 30x80 side strips; T2 = 150x60 back strip (provisional)")
	m.Parent = parent
	return m
end

------------------------------------------------------------------------------------------
-- 1. Roads and routes
------------------------------------------------------------------------------------------
local roads = Instance.new("Model")
roads.Name = "Roads"
flat(roads, "Spine_North", -12, -398, 12, -70, 0.4, COL.road)
flat(roads, "FarmRow", -295, -232, 295, -208, 0.43, COL.road2)
flat(roads, "WestRoad", -265, -12, -70, 12, 0.4, COL.road)
flat(roads, "EastRoad", 70, -12, 265, 12, 0.4, COL.road)
flat(roads, "SouthBoulevard", -12, 70, 12, 265, 0.4, COL.road)
flat(roads, "ArenaExitPath", 168, 12, 182, 50, 0.38, COL.road)
groundLabel(roads, "FARM ROW", gAt(-245, -220), 30, 9)
groundLabel(roads, "FARM ROW", gAt(245, -220), 30, 9)
roads.Parent = root
task.wait()

local route = Instance.new("Model")
route.Name = "FarmToMarketRoute"
-- v1.3: the Selling Market sits in a Market Square NORTH of the crop district (see section 5b), so
-- every farm-to-market trip uses a contested approach and never passes through the safe plaza.
-- Approaches: the central corridor between the north crop lots, and two outer legs.
flat(route, "MarketApproach_West", -295, -342, -265, -232, 0.43, COL.road2)
flat(route, "MarketApproach_East", 265, -342, 295, -232, 0.43, COL.road2)
overlay(route, "ContestedTravel_CentralCorridor", -20, -342, 20, -232, COL.contested, 0.55)
overlay(route, "ContestedTravel_WestApproach", -295, -342, -265, -232, COL.contested, 0.55)
overlay(route, "ContestedTravel_EastApproach", 265, -342, 295, -232, COL.contested, 0.55)
-- neutral outer roads link Farm Row to the West/East roads (alternate loop, not a market route)
flat(route, "OuterRoad_West", -295, -208, -265, 12, 0.43, COL.road)
flat(route, "OuterRoad_East", 265, -208, 295, 12, 0.43, COL.road)
-- open clearings beside the approaches for future non-ranked cargo skirmishes + terrain variation
flat(route, "Clearing_ApproachW", -345, -335, -298, -245, 0.3, COL.clearing)
flat(route, "Clearing_ApproachE", 298, -335, 345, -245, 0.3, COL.clearing)
ridge(route, -322, -290)
ridge(route, 322, -290)
flat(route, "Clearing_NW", -345, -80, -238, -10, 0.3, COL.clearing)
flat(route, "Clearing_NE", 238, -80, 345, -10, 0.3, COL.clearing)
ridge(route, -322, -45)
ridge(route, 322, -45)
groundLabel(route, "MARKET APPROACH — contested (future)", gAt(-280, -287, 90), 100, 24, Color3.fromRGB(120, 60, 10))
groundLabel(route, "MARKET APPROACH — contested (future)", gAt(280, -287, -90), 100, 24, Color3.fromRGB(120, 60, 10))
groundLabel(route, "TO MARKET — contested (future)", gAt(0, -287, -90), 90, 20, Color3.fromRGB(120, 60, 10))
groundLabel(route, "OUTER ROAD", gAt(-280, -110, 90), 60, 22)
groundLabel(route, "OUTER ROAD", gAt(280, -110, -90), 60, 22)
groundLabel(route, "OPEN CLEARING", gAt(-322, -320, 90), 30, 12)
groundLabel(route, "OPEN CLEARING", gAt(322, -320, -90), 30, 12)
groundLabel(route, "OPEN CLEARING", gAt(-322, -70), 36, 8)
groundLabel(route, "OPEN CLEARING", gAt(322, -70), 36, 8)
-- south open field: broad traversal / future movement-testing space (no obstacles yet)
flat(route, "OpenField_South", -110, 265, 110, 335, 0.3, COL.clearing)
ridge(route, -55, 310)
ridge(route, 55, 310)
groundLabel(route, "OPEN FIELD — traversal / movement space (future)", gAt(0, 280), 120, 14)
-- v1.4 fight props in the clearings and the open field (cargo lanes and roads stay clear)
for _, sd in ipairs({ -1, 1 }) do
	coverWall(route, 322 * sd, -258, 90)
	tree(route, 337 * sd, -325)
	tree(route, 305 * sd, -318)
	coverWall(route, 250 * sd, -40, 90)
	tree(route, 335 * sd, -20)
end
coverWall(route, -85, 292, 0)
coverWall(route, 85, 292, 0)
platformProp(route, 0, 312, 0)
rampProp(route, -25, 300, 90)
rampProp(route, 25, 300, -90)
tree(route, -100, 325)
tree(route, 100, 325)
route.Parent = root
task.wait()

------------------------------------------------------------------------------------------
-- 2. Central spawn & social plaza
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
-- direction signs at each plaza exit: raised above head height (camera-safe)
label(plaza, "NORTH: CROP FARMS · SELLING MARKET · ANIMAL FARM (locked)", Vector3.new(0, 20, -66), 48, 6, 1200)
label(plaza, "WEST: SERVICE ROW · OUTER ROAD", Vector3.new(-66, 20, 0), 32, 5, 1200)
label(plaza, "EAST: ARENA · OUTER ROAD", Vector3.new(66, 20, 0), 30, 5, 1200)
label(plaza, "SOUTH: SERVICES · ARENA · OPEN FIELD", Vector3.new(0, 20, 66), 40, 5, 1200)
-- 8 spawns on a 32-stud ring, each facing outward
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
-- 3. Crop Farm districts (8 lots, 4 west / 4 east of the spine, both sides of Farm Row)
------------------------------------------------------------------------------------------
local crops = Instance.new("Model")
crops.Name = "CropFarmDistrict"
local cropX = { -184, -70, 70, 184 }
for i, x in ipairs(cropX) do
	cropLot(crops, i, x, -232, "S") -- north row, road to the south
end
for i, x in ipairs(cropX) do
	cropLot(crops, 4 + i, x, -208, "N") -- south row, road to the north
end
label(crops, "CROP FARM DISTRICT — WEST", Vector3.new(-127, 40, -220), 54, 9, 6000, Color3.fromRGB(70, 45, 20))
label(crops, "CROP FARM DISTRICT — EAST", Vector3.new(127, 40, -220), 54, 9, 6000, Color3.fromRGB(70, 45, 20))
crops.Parent = root
task.wait()

------------------------------------------------------------------------------------------
-- 4. Future Animal Farm district (walled, locked gate, 8 lots)
------------------------------------------------------------------------------------------
local animal = Instance.new("Model")
animal.Name = "AnimalFarmDistrict_LOCKED"
flat(animal, "DistrictGround", -345, -722, 345, -398, 0.2, COL.animalGround)
flat(animal, "Spine_Inside", -12, -548, 12, -398, 0.4, COL.road)
flat(animal, "AnimalLane", -340, -572, 340, -548, 0.43, COL.road2)
local WH = 10
mk(animal, "Wall_South_W", Vector3.new(333, WH, 2), CFrame.new(-178.5, WH / 2, -398), COL.wall)
mk(animal, "Wall_South_E", Vector3.new(333, WH, 2), CFrame.new(178.5, WH / 2, -398), COL.wall)
mk(animal, "Wall_North", Vector3.new(692, WH, 2), CFrame.new(0, WH / 2, -722), COL.wall)
mk(animal, "Wall_West", Vector3.new(2, WH, 326), CFrame.new(-346, WH / 2, -560), COL.wall)
mk(animal, "Wall_East", Vector3.new(2, WH, 326), CFrame.new(346, WH / 2, -560), COL.wall)
mk(animal, "Gate_LOCKED", Vector3.new(24, WH, 1), CFrame.new(0, WH / 2, -398), COL.locked, { Transparency = 0.35 })
mk(animal, "GatePillar_W", Vector3.new(3, 16, 3), CFrame.new(-13.5, 8, -398), COL.post)
mk(animal, "GatePillar_E", Vector3.new(3, 16, 3), CFrame.new(13.5, 8, -398), COL.post)
label(animal, "ANIMAL FARM — LOCKED", Vector3.new(0, 22, -394), 40, 7, 6000, Color3.fromRGB(110, 20, 20))
label(animal, "ANIMAL FARM DISTRICT (future unlock)", Vector3.new(0, 45, -560), 60, 9, 6000, Color3.fromRGB(40, 70, 30))
local animalX = { -257, -95, 95, 257 }
for i, x in ipairs(animalX) do
	animalLot(animal, i, x, -548, "N") -- south row (between gate and lane), lane to the north
end
task.wait()
for i, x in ipairs(animalX) do
	animalLot(animal, 4 + i, x, -572, "S") -- north row, lane to the south
end
animal.Parent = root
task.wait()

------------------------------------------------------------------------------------------
-- 5. Service court (south-west) + Selling Market (south end of boulevard)
------------------------------------------------------------------------------------------
local service = Instance.new("Model")
service.Name = "ServiceRow"
flat(service, "CourtGround", -255, 22, -22, 255, 0.3, COL.court)
stall(service, "SeedShop", -220, 46, 34, 24, "S", COL.seed, "SEED SHOP")
stall(service, "EggPetShop", -165, 46, 34, 24, "S", COL.egg, "EGG / PET SHOP")
stall(service, "PetCollection", -110, 46, 34, 24, "S", COL.pet, "PET COLLECTION / EQUIPMENT")
stall(service, "FarmUpgrade", -220, 232, 34, 24, "N", COL.upgrade, "FARM EXPANSION / UPGRADES")
stall(service, "AnimalShop", -165, 232, 34, 24, "N", COL.wall, "ANIMAL SHOP — LOCKED", true)
stall(service, "BattleTokenShop", -110, 232, 34, 24, "N", COL.token, "BATTLE TOKEN SHOP (placeholder)")
stall(service, "PetMerge", -235, 110, 34, 24, "E", COL.merge, "PET MERGE STATION (shared)")
stall(service, "AnimalMerge", -235, 170, 34, 24, "E", COL.wall, "ANIMAL MERGE STATION (shared) — LOCKED", true)
label(service, "SERVICE ROW", Vector3.new(-135, 40, 140), 40, 8, 6000, Color3.fromRGB(40, 40, 60))
task.wait()
service.Parent = root
task.wait()

------------------------------------------------------------------------------------------
-- 5b. Market Square (north of the crop district, beside the locked Animal Farm gate)
------------------------------------------------------------------------------------------
local market = Instance.new("Model")
market.Name = "MarketSquare"
flat(market, "SquareGround", -295, -396, 295, -342, 0.35, COL.court)
-- Two identical counters of the one Selling Market, mirrored so west and east farms are equally far.
for _, side in ipairs({ -1, 1 }) do
	local x = 80 * side
	stall(market, side < 0 and "SellingMarket_West" or "SellingMarket_East", x, -371, 80, 32, "S", COL.sell, "SELLING MARKET")
	mk(market, "CargoDropOff_Outer", Vector3.new(15, 0.6, 28), CFrame.new(x + 55 * side, 0.3, -371), COL.sell)
	mk(market, "CargoDropOff_Inner", Vector3.new(15, 0.6, 28), CFrame.new(x - 52 * side, 0.3, -371), COL.sell)
	groundLabel(market, "CARGO DROP-OFF", CFrame.new(x + 55 * side, 0.9, -371) * CFrame.Angles(0, math.rad(90), 0), 26, 12)
	groundLabel(market, "CARGO DROP-OFF", CFrame.new(x - 52 * side, 0.9, -371) * CFrame.Angles(0, math.rad(90), 0), 26, 12)
	groundLabel(market, "MARKET SQUARE", gAt(205 * side, -369), 60, 18)
end
-- Boundary fence behind the north crop row: the square is entered only through the contested
-- central corridor or the two outer approaches, never by cutting between crop lots.
mk(market, "BoundaryFence_W", Vector3.new(214, 8, 1), CFrame.new(-127, 4, -340), COL.post)
mk(market, "BoundaryFence_E", Vector3.new(214, 8, 1), CFrame.new(127, 4, -340), COL.post)
label(market, "MARKET SQUARE — SELL HERE", Vector3.new(0, 34, -371), 48, 8, 6000, Color3.fromRGB(110, 85, 10))
market.Parent = root
task.wait()

------------------------------------------------------------------------------------------
-- 6. Arena district (south-east)
------------------------------------------------------------------------------------------
local arena = Instance.new("Model")
arena.Name = "ArenaDistrict"
flat(arena, "DistrictGround", 22, 22, 255, 255, 0.3, COL.arenaGround)
flat(arena, "Queue_Casual", 44, 56, 72, 84, 0.5, COL.casual)
flat(arena, "Queue_TeamCustom", 44, 118, 72, 158, 0.5, COL.team)
flat(arena, "Queue_Ranked_ToSeparateServer", 44, 192, 72, 220, 0.5, COL.ranked)
groundLabel(arena, "CASUAL QUEUE", gAt(58, 70), 26, 6, Color3.fromRGB(20, 80, 30))
groundLabel(arena, "TEAM / CUSTOM QUEUE", gAt(58, 138), 26, 6, Color3.fromRGB(110, 90, 10))
groundLabel(arena, "RANKED QUEUE → separate Ranked server (future)", gAt(58, 206), 28, 9, Color3.fromRGB(70, 30, 110))
flat(arena, "ArenaInteriorFloor", 105, 50, 245, 230, 0.45, COL.arenaGround)
local AH = 14
local function wall(name, x1, z1, x2, z2)
	local sx, sz = math.max(math.abs(x2 - x1), 2), math.max(math.abs(z2 - z1), 2)
	mk(arena, name, Vector3.new(sx, AH, sz), CFrame.new((x1 + x2) / 2, AH / 2, (z1 + z2) / 2), COL.arenaWall)
end
wall("Wall_W_1", 104, 50, 106, 63)
wall("Wall_W_2", 104, 77, 106, 203)
wall("Wall_W_3", 104, 217, 106, 230)
wall("Wall_N_1", 104, 49, 168, 51)
wall("Wall_N_2", 182, 49, 246, 51)
wall("Wall_E", 244, 50, 246, 230)
wall("Wall_S", 104, 229, 246, 231)
flat(arena, "Waiting_Casual", 108, 53, 140, 118, 0.55, COL.casual)
flat(arena, "PartyArea_TeamCustom", 108, 122, 140, 158, 0.55, COL.team)
flat(arena, "Waiting_Ranked", 108, 162, 140, 227, 0.55, COL.ranked)
flat(arena, "MatchFloor", 150, 62, 238, 198, 0.6, COL.arenaFloor)
flat(arena, "Boundary_N", 150, 62, 238, 63, 0.66, COL.boundary)
flat(arena, "Boundary_S", 150, 197, 238, 198, 0.66, COL.boundary)
flat(arena, "Boundary_W", 150, 62, 151, 198, 0.66, COL.boundary)
flat(arena, "Boundary_E", 237, 62, 238, 198, 0.66, COL.boundary)
mk(arena, "SpectatorStand", Vector3.new(88, 4, 20), CFrame.new(194, 2, 216), COL.arenaWall)
mk(arena, "SpectatorRamp", Vector3.new(20, 4, 10), CFrame.new(145, 2, 216) * CFrame.Angles(0, math.pi / 2, 0), COL.arenaWall, nil, "WedgePart")
label(arena, "ARENA — Casual · Team · Custom", Vector3.new(175, 32, 130), 56, 9, 6000, Color3.fromRGB(50, 30, 90))
label(arena, "RANKED: separate server", Vector3.new(58, 16, 206), 26, 5, 1500, Color3.fromRGB(70, 30, 110))
groundLabel(arena, "MATCH FLOOR (1v1 · 2v2 · 3v3 · custom)", gAt(194, 130), 70, 10)
groundLabel(arena, "CASUAL WAITING", gAt(124, 85), 28, 5)
groundLabel(arena, "TEAM / CUSTOM PARTY", gAt(124, 140), 30, 5)
groundLabel(arena, "RANKED HANDOFF (teleport, future)", gAt(124, 195), 30, 7)
groundLabel(arena, "SPECTATORS", CFrame.new(194, 4.05, 216), 30, 6)
groundLabel(arena, "ARENA EXIT", gAt(175, 30, 90), 30, 10)
arena.Parent = root
task.wait()

------------------------------------------------------------------------------------------
-- 6b. Wilds combat belt (v1.4, user request): a band around the whole map set aside for
-- fighting, filled with placeholder cover, ramps, low platforms and trees, closed by a
-- boundary wall. Combat rules for it (who may be attacked) remain an open decision.
------------------------------------------------------------------------------------------
local wilds = Instance.new("Model")
wilds.Name = "WildsCombatBelt"
local IN_X, OUT_X, IN_N, OUT_N, IN_S, OUT_S = 360, 430, -740, -810, 350, 420
flat(wilds, "Ground_North", -OUT_X, OUT_N, OUT_X, IN_N, 0.25, COL.wilds)
flat(wilds, "Ground_South", -OUT_X, IN_S, OUT_X, OUT_S, 0.25, COL.wilds)
flat(wilds, "Ground_West", -OUT_X, IN_N, -IN_X, IN_S, 0.25, COL.wilds)
flat(wilds, "Ground_East", IN_X, IN_N, OUT_X, IN_S, 0.25, COL.wilds)
overlay(wilds, "CombatZone_North", -OUT_X, OUT_N, OUT_X, IN_N, COL.contested, 0.8)
overlay(wilds, "CombatZone_South", -OUT_X, IN_S, OUT_X, OUT_S, COL.contested, 0.8)
overlay(wilds, "CombatZone_West", -OUT_X, IN_N, -IN_X, IN_S, COL.contested, 0.8)
overlay(wilds, "CombatZone_East", IN_X, IN_N, OUT_X, IN_S, COL.contested, 0.8)
local BW, BT = 16, 4 -- 4 thick: 2-stud walls left gaps in the pathfinding navmesh (v1.4 test)
mk(wilds, "BoundaryWall_North", Vector3.new(2 * OUT_X + 2 * BT, BW, BT), CFrame.new(0, BW / 2, OUT_N - BT / 2), COL.boundaryWall)
mk(wilds, "BoundaryWall_South", Vector3.new(2 * OUT_X + 2 * BT, BW, BT), CFrame.new(0, BW / 2, OUT_S + BT / 2), COL.boundaryWall)
mk(wilds, "BoundaryWall_West", Vector3.new(BT, BW, OUT_S - OUT_N), CFrame.new(-OUT_X - BT / 2, BW / 2, (OUT_N + OUT_S) / 2), COL.boundaryWall)
mk(wilds, "BoundaryWall_East", Vector3.new(BT, BW, OUT_S - OUT_N), CFrame.new(OUT_X + BT / 2, BW / 2, (OUT_N + OUT_S) / 2), COL.boundaryWall)
-- deterministic prop pattern along each side (no randomness, so rebuilds are identical)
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
groundLabel(wilds, "WILDS — COMBAT ZONE (rules TBD)", gAt(midW, -195, 90), 160, 20, Color3.fromRGB(120, 60, 10))
groundLabel(wilds, "WILDS — COMBAT ZONE (rules TBD)", gAt(midE, -195, -90), 160, 20, Color3.fromRGB(120, 60, 10))
wilds.Parent = root
task.wait()

------------------------------------------------------------------------------------------
-- 7. Safe-zone footprints (provisional, visual only — no logic)
------------------------------------------------------------------------------------------
local safe = Instance.new("Model")
safe.Name = "SafeZones_PROVISIONAL"
overlay(safe, "Safe_Plaza", -80, -80, 80, 80, COL.safe, 0.7)
overlay(safe, "Safe_ServiceRow", -255, 22, -22, 255, COL.safe, 0.7)
overlay(safe, "Safe_Boulevard", -22, 80, 22, 265, COL.safe, 0.7)
overlay(safe, "Safe_MarketPocket_W", -150, -396, -18, -346, COL.safe, 0.7)
overlay(safe, "Safe_MarketPocket_E", 18, -396, 150, -346, COL.safe, 0.7)
overlay(safe, "Safe_ArenaForecourt", 22, 22, 98, 255, COL.safe, 0.7)
groundLabel(safe, "SAFE ZONE (provisional)", gAt(-40, -60), 34, 5, Color3.fromRGB(20, 90, 40))
groundLabel(safe, "SAFE ZONE (provisional)", gAt(-140, 85), 40, 6, Color3.fromRGB(20, 90, 40))
groundLabel(safe, "SAFE (provisional)", gAt(0, 248, 90), 24, 5, Color3.fromRGB(20, 90, 40))
groundLabel(safe, "SAFE ZONE (provisional)", gAt(58, 240), 40, 6, Color3.fromRGB(20, 90, 40))
groundLabel(safe, "SAFE (provisional)", gAt(-80, -393), 40, 5, Color3.fromRGB(20, 90, 40))
groundLabel(safe, "SAFE (provisional)", gAt(80, -393), 40, 5, Color3.fromRGB(20, 90, 40))
safe.Parent = root

local count = 0
for _, d in ipairs(root:GetDescendants()) do
	if d:IsA("BasePart") then count += 1 end
end
return string.format("NightgardenMap built: %d parts", count)
