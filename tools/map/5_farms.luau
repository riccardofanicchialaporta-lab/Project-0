-- MAP: 5_farms
-- datamodel: Edit. World v3, step 5: the art of the 16 farms (fence, gate, path, ten beds, shed). Safe to run again.
-- Beds: Config.Land in shared/Gameplay/Config.luau has the same places; FarmPlots shows soil on owned beds and tall grass on the others.
local map = workspace.NightgardenMap
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local cur
local function P(size, cf, col, mat, opt)
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.CFrame, p.Color, p.Material = true, size, cf, col, mat or M.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if opt then for k, v in opt do p[k] = v end end
	p.Parent = cur return p
end
local NS = { CastShadow = false, CanCollide = false, CanQuery = false, CanTouch = false }
local POST, RAIL, DARK, WOOD, STONE = rgb(150, 104, 66), rgb(188, 140, 92), rgb(98, 62, 40), rgb(142, 94, 58), rgb(176, 168, 156)
local ROOF = { rgb(232, 84, 62), rgb(64, 150, 240), rgb(255, 184, 48), rgb(96, 196, 90), rgb(168, 98, 240), rgb(255, 122, 170), rgb(60, 196, 196), rgb(255, 138, 48) }
for id = 1, 16 do
	local lot = map.CropFarmDistrict[string.format("CropPlot_%02d", id)]
	for _, n in { "Art", "Beds" } do local o = lot:FindFirstChild(n) if o then o:Destroy() end end
	local rnd = Random.new(id)
	local o = lot.WorldPivot * CF(0, 0.3, 0)
	local folder = Instance.new("Model") folder.Name = "Art" cur = folder
	local roof = ROOF[(id - 1) % #ROOF + 1]
	-- fence: posts every 15 studs and two long rails on each side
	local function run(x0, z0, x1, z1)
		local a, b = V(x0, 0, z0), V(x1, 0, z1)
		local len = (a - b).Magnitude
		local n = math.max(1, math.round(len / 15))
		for i = 0, n do local q = a:Lerp(b, i / n) P(V(1.8, 5, 1.8), o * CF(q.X, 2.5, q.Z), POST, M.Wood) P(V(2.3, 0.6, 2.3), o * CF(q.X, 5.2, q.Z), roof, nil, NS) end
		local mid = (a + b) / 2
		for _, y in { 1.8, 3.6 } do P(if x0 == x1 then V(0.8, 0.9, len) else V(len, 0.9, 0.8), o * CF(mid.X, y, mid.Z), RAIL, M.Wood) end
	end
	run(-79, -39, -14, -39) run(14, -39, 79, -39) run(-79, 139, 79, 139) run(-79, -39, -79, 139) run(79, -39, 79, 139)
	-- gate
	for _, s in { -1, 1 } do P(V(3.2, 15, 3.2), o * CF(s * 12.4, 7.5, -39), WOOD, M.Wood) P(V(4.6, 1.8, 4.6), o * CF(s * 12.4, 0.9, -39), STONE, M.Slate) P(V(4.2, 1, 4.2), o * CF(s * 12.4, 15.4, -39), roof) end
	P(V(31, 1.9, 2.2), o * CF(0, 13.2, -39), WOOD, M.Wood) for _, s in { -1, 1 } do P(V(17, 0.9, 4.4), o * CF(s * 7.6, 16.6, -39) * A(0, 0, -s * 0.22), roof, M.WoodPlanks) end
	-- path, a shed, a well-like water barrel, a scarecrow
	for i = 0, 21 do P(V(rnd:NextNumber(10, 11.4), 0.4, 7.4), o * CF(rnd:NextNumber(-0.3, 0.3), 0.06, -35 + i * 8) * A(0, rnd:NextNumber(-0.04, 0.04), 0), rgb(200, 188, 166):Lerp(rgb(160, 150, 134), rnd:NextNumber()), M.Slate, { CastShadow = false }) end
	local s = o * CF(-60, 0, -29) * A(0, math.pi, 0)
	P(V(18, 9, 11), s * CF(0, 4.5, 0), rgb(255, 240, 214), M.WoodPlanks) P(V(18.4, 1.4, 11.4), s * CF(0, 0.7, 0), STONE, M.Slate) P(V(5, 7, 0.6), s * CF(-3, 3.8, 5.6), WOOD, M.WoodPlanks) P(V(3.6, 3.2, 0.6), s * CF(5, 5.6, 5.6), rgb(130, 214, 255), nil, NS) P(V(4.4, 0.6, 0.9), s * CF(5, 3.8, 5.7), DARK, nil, NS)
	P(V(17.6, 1.4, 10.6), s * CF(0, 9.6, 0), rgb(255, 240, 214), M.WoodPlanks, { Name = "ShedTop", CastShadow = false }) -- closes the gap under the roof, or the camera slips in
	for _, k in { -1, 1 } do for i = 0, 2 do P(V(20.4, 0.8, 3.2), s * CF(0, 13.8 - i * 1.75, k * (1.2 + i * 2.3)) * A(k * 0.65, 0, 0), if i == 1 then roof:Lerp(rgb(255, 246, 228), 0.6) else roof, M.WoodPlanks) end end
	for _, x in { -9, 9 } do P(V(0.8, 2.4, 9), s * CF(x * 0.99, 10, 0), rgb(255, 240, 214), M.WoodPlanks) P(V(0.8, 2.2, 4.6), s * CF(x * 0.99, 12, 0), rgb(255, 240, 214), M.WoodPlanks) end
	local c = o * CF(62, 0, -28)
	P(V(1, 9, 1), c * CF(0, 4.5, 0), DARK, M.Wood) P(V(8, 0.9, 0.9), c * CF(0, 6.2, 0), DARK, M.Wood) P(V(3.6, 3.8, 2.2), c * CF(0, 5.6, 0), roof, M.Fabric, NS) P(V(3, 3, 3), c * CF(0, 9, 0), rgb(255, 214, 120), nil, NS) P(V(5.4, 0.5, 5.4), c * CF(0, 10.4, 0), rgb(214, 160, 84), nil, NS) P(V(3, 1.8, 3), c * CF(0, 11.4, 0), rgb(214, 160, 84), nil, NS) for _, x in { -0.7, 0.7 } do P(V(0.5, 0.7, 0.3), c * CF(x, 9.2, -1.55), rgb(48, 36, 44), nil, NS) end P(V(1.6, 0.35, 0.3), c * CF(0, 8.2, -1.55), rgb(200, 80, 60), nil, NS)
	P(V(5.4, 5, 5), o * CF(48, 2.7, -31) * A(0, 0, math.pi / 2), WOOD, M.WoodPlanks, { Shape = Enum.PartType.Cylinder }) P(V(0.4, 4.4, 4.4), o * CF(48, 5.5, -31) * A(0, 0, math.pi / 2), rgb(90, 190, 246), nil, { Shape = Enum.PartType.Cylinder, CastShadow = false })
	folder.Parent = lot
	-- ten beds, two in a row
	local beds = Instance.new("Folder") beds.Name = "Beds"
	for bed = 1, 10 do
		local x, z = if bed % 2 == 1 then -43 else 43, -5 + ((bed - 1) // 2) * 31
		local f = Instance.new("Model") f.Name = "Frame_" .. bed cur = f
		for _, k in { -1, 1 } do
			P(V(65, 1.7, 1.5), o * CF(x, 0.75, z + k * 13.7), WOOD, M.Wood) P(V(1.5, 1.7, 26), o * CF(x + k * 31.7, 0.75, z), WOOD, M.Wood)
			for _, t in { -1, 1 } do P(V(2.3, 2.5, 2.3), o * CF(x + k * 31.7, 1.15, z + t * 13.7), DARK, M.Wood) end
		end
		f.Parent = beds
		cur = beds
		local soil = P(V(62, 1.2, 26), o * CF(x, 0.45, z), rgb(126, 82, 52), M.Ground, { CastShadow = false }) -- its top is 1.05 above the grass
		soil.Name = "Bed_" .. bed soil:SetAttribute("Bed", bed)
	end
	beds.Parent = lot
	if id % 4 == 0 then task.wait() end
end
return "ok " .. #map.CropFarmDistrict:GetDescendants()
