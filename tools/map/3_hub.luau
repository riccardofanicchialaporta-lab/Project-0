-- MAP: 3_hub
-- datamodel: Edit. World v3, step 3: the green part of the hub (trees, flowers, pond, windmill, lamps, hedge) and the sky. Safe to run again.
local map = workspace.NightgardenMap
local art = map.Art
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M, CS = Enum.Material, game:GetService("CollectionService")
local rnd = Random.new(11)
local cur
local function grp(name, parent)
	local old = (parent or art):FindFirstChild(name) if old then old:Destroy() end
	local m = Instance.new("Model") m.Name = name m.Parent = parent or art cur = m return m
end
local function P(size, cf, col, mat, opt)
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.CFrame, p.Color, p.Material = true, size, cf, col, mat or M.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if opt then for k, v in opt do p[k] = v end end
	p.Parent = cur return p
end
local NS = { CastShadow = false, CanCollide = false, CanQuery = false, CanTouch = false }
local CYL = { Shape = Enum.PartType.Cylinder }
local BALL = { Shape = Enum.PartType.Ball, CanCollide = false, CanQuery = false }
local UP = A(0, 0, math.pi / 2)
for _, s in map.CentralPlaza.Spawns:GetChildren() do s.Transparency = 1 s.CanCollide = false s.CastShadow = false for _, d in s:GetChildren() do if d:IsA("Decal") then d.Transparency = 1 end end end
-- a chunky layered tree, as in the sample; low = fewer parts
local function tree(x, z, s, y)
	local b = CF(x, y or 0.3, z) * A(0, rnd:NextNumber(0, 3), 0)
	P(V(2.6, 10, 2.6) * s, b * CF(0, 5 * s, 0), rgb(120, 82, 54), M.Wood)
	local c = rgb(70, 150, 58):Lerp(rgb(120, 182, 64), rnd:NextNumber())
	for i, l in { { 8.5, 11, 3.6 }, { 11.6, 9.4, 3.4 }, { 14.4, 6.6, 3.2 }, { 16.9, 3.6, 2.4 } } do
		P(V(l[2], l[3], l[2]) * s, b * CF(0, l[1] * s, 0) * A(0, i * 0.5, 0), c:Lerp(rgb(190, 226, 100), i * 0.08), M.Grass, { CanCollide = false, CanQuery = false, CastShadow = i < 3 })
	end
end
local taken = {}
local function free(x, z, r)
	if x * x + z * z < (96 + r) ^ 2 then return false end -- plaza and stores
	if math.abs(x) < 13 + r or (math.abs(z) < 13 + r) then return false end -- the four ways
	if x > 70 - r and z > -80 - r then return false end -- the Arena
	if math.abs(x) > 214 or math.abs(z) > 214 then return false end
	for _, t in taken do if (x - t[1]) ^ 2 + (z - t[2]) ^ 2 < (t[3] + r) ^ 2 then return false end end
	return true
end
-- a pond in the north west
grp("Pond")
table.insert(taken, { -150, -150, 40 })
P(V(1, 66, 58), CF(-150, 0.05, -150) * UP, rgb(206, 178, 128), M.Sand, CYL)
P(V(1, 56, 48), CF(-150, 0.2, -150) * UP, rgb(70, 176, 236), M.SmoothPlastic, { Shape = Enum.PartType.Cylinder, Transparency = 0.12, CastShadow = false, Reflectance = 0.12 })
for i = 1, 26 do local a = i / 26 * 2 * math.pi P(V(rnd:NextNumber(3, 6), rnd:NextNumber(1.6, 3.4), rnd:NextNumber(3, 5)), CF(-150 + math.cos(a) * 30.5, 0.7, -150 + math.sin(a) * 27) * A(0, i * 1.3, rnd:NextNumber(-0.2, 0.2)), rgb(170, 166, 156):Lerp(rgb(132, 130, 126), rnd:NextNumber()), M.Slate) end
for i = 1, 9 do local a = i * 2.4 local r = rnd:NextNumber(6, 20) P(V(0.2, 4, 4), CF(-150 + math.cos(a) * r, 0.75, -150 + math.sin(a) * r) * UP, rgb(80, 180, 84), nil, { Shape = Enum.PartType.Cylinder, CastShadow = false, CanCollide = false }) if i % 3 == 0 then P(V(1.3, 0.9, 1.3), CF(-150 + math.cos(a) * r, 1.2, -150 + math.sin(a) * r), rgb(255, 160, 200), nil, NS) end end
for i = 0, 6 do P(V(5, 0.5, 2.4), CF(-122 - i * 2.5, 1.5, -150), rgb(160, 110, 70), M.WoodPlanks) end for _, q in { { -121, -147.6 }, { -121, -152.4 }, { -135, -147.6 }, { -135, -152.4 } } do P(V(0.9, 4, 0.9), CF(q[1], 1.6, q[2]), rgb(104, 70, 46), M.Wood) end
-- a windmill in the south west: the landmark everybody sees
grp("Windmill") table.insert(taken, { -150, 150, 30 })
local w = CF(-150, 0.3, 150) * A(0, math.rad(-135), 0) -- the sails look at the plaza
P(V(2, 34, 34), w * CF(0, 0.2, 0) * UP, rgb(168, 162, 150), M.Slate, CYL)
for i = 0, 7 do local s = 20 - i * 1.35 P(V(s, 5.2, s), w * CF(0, 3.6 + i * 5, 0) * A(0, i * 0.0, 0), if i % 2 == 0 then rgb(255, 244, 222) else rgb(244, 228, 200)) end
P(V(6, 9, 1), w * CF(0, 5.6, -10.1), rgb(140, 92, 58), M.WoodPlanks) P(V(7.4, 1, 1.4), w * CF(0, 10.6, -10.1), rgb(98, 62, 40), M.Wood)
for _, q in { { 0, 20 }, { 0, 31 } } do P(V(3.4, 3.8, 0.6), w * CF(0, q[2], -(20 - (q[2] / 5) * 1.35) / 2 - 0.2), rgb(120, 210, 255), nil, NS) P(V(4.2, 0.6, 0.9), w * CF(0, q[2] - 2.1, -(20 - (q[2] / 5) * 1.35) / 2 - 0.2), rgb(98, 62, 40), nil, NS) end
for i = 0, 3 do P(V(14 - i * 3.4, 3, 14 - i * 3.4), w * CF(0, 43 + i * 2.9, 0), rgb(232, 84, 62):Lerp(rgb(255, 130, 90), i * 0.2), M.WoodPlanks) end
P(V(2.2, 2.2, 6), w * CF(0, 39, -7.6), rgb(98, 62, 40), M.Wood)
local sails = grp("Sails", art.Windmill) local hub = w * CF(0, 39, -10.8)
P(V(3.4, 3.4, 1.6), hub, rgb(238, 178, 58), nil, NS)
for k = 0, 3 do local q = hub * A(0, 0, k * math.pi / 2) P(V(1, 22, 0.7), q * CF(0, 11, 0), rgb(98, 62, 40), M.Wood, NS) for i = 0, 4 do P(V(5, 3.2, 0.3), q * CF(2.8, 5.5 + i * 3.7, 0), if i % 2 == 0 then rgb(255, 250, 240) else rgb(255, 206, 80), M.Fabric, NS) end end
sails.WorldPivot = hub sails:SetAttribute("Roll", 0.5) CS:AddTag(sails, "NG_Motion")
-- a picnic place under trees in the north east
grp("Picnic") table.insert(taken, { 140, -150, 26 })
for _, q in { { 128, -142 }, { 150, -160 }, { 146, -138 } } do local b = CF(q[1], 0.3, q[2]) * A(0, q[1], 0) P(V(9, 0.7, 5), b * CF(0, 3.4, 0), rgb(176, 124, 78), M.WoodPlanks) for _, s in { -1, 1 } do P(V(9, 0.6, 1.8), b * CF(0, 1.9, s * 4), rgb(150, 102, 64), M.WoodPlanks) P(V(1, 3.4, 4), b * CF(s * 3.4, 1.7, 0), rgb(98, 62, 40), M.Wood) P(V(1, 1.8, 8.6), b * CF(s * 3.4, 0.9, 0), rgb(98, 62, 40), M.Wood) end P(V(1.6, 1.2, 1.6), b * CF(1.5, 4.3, 0.4), rgb(236, 84, 72), nil, NS) P(V(1.2, 0.9, 1.2), b * CF(-1.6, 4.2, -0.6), rgb(255, 206, 80), nil, NS) end
-- trees, bushes, flowers, rocks
grp("Trees")
local n = 0
for _ = 1, 700 do
	if n >= 66 then break end
	local x, z, s = rnd:NextNumber(-208, 208), rnd:NextNumber(-208, 208), rnd:NextNumber(1, 1.9)
	if free(x, z, 9 * s * 0.62) then n += 1 table.insert(taken, { x, z, 6.4 * s }) tree(x, z, s) end
end
grp("Flowers")
local FL = { rgb(255, 110, 140), rgb(255, 214, 80), rgb(255, 255, 255), rgb(170, 120, 255), rgb(110, 190, 255) }
for i = 1, 70 do
	local x, z = rnd:NextNumber(-208, 208), rnd:NextNumber(-208, 208)
	if free(x, z, 2) then
		local c = FL[i % #FL + 1]
		for k = 1, 4 do local px, pz, h = x + rnd:NextNumber(-3, 3), z + rnd:NextNumber(-3, 3), rnd:NextNumber(1.2, 2.2) P(V(0.25, h, 0.25), CF(px, 0.3 + h / 2, pz), rgb(80, 160, 60), nil, NS) P(V(1.1, 0.6, 1.1), CF(px, 0.4 + h, pz) * A(0, k, 0), c, nil, NS) end
	end
end
for i = 1, 90 do
	local x, z = rnd:NextNumber(-210, 210), rnd:NextNumber(-210, 210)
	if free(x, z, 1) then for k = 1, 3 do local h = rnd:NextNumber(1, 2.2) P(V(0.35, h, 0.35), CF(x + k * 0.5, 0.3 + h / 2, z + rnd:NextNumber(-0.5, 0.5)) * A(rnd:NextNumber(-0.35, 0.35), 0, rnd:NextNumber(-0.35, 0.35)), rgb(140, 206, 84), nil, NS) end end
end
grp("Rocks")
for i = 1, 26 do local x, z = rnd:NextNumber(-205, 205), rnd:NextNumber(-205, 205) if free(x, z, 4) then for k = 1, 2 do local s = rnd:NextNumber(2.4, 5) P(V(s, s * 0.8, s * 1.1), CF(x + k * 2.2, 0.3 + s * 0.25, z + k) * A(rnd:NextNumber(-0.3, 0.3), i + k, rnd:NextNumber(-0.3, 0.3)), rgb(178, 174, 166):Lerp(rgb(138, 136, 134), rnd:NextNumber()), M.Slate) end end end
-- lamps along the ways and a low hedge at the ring road
grp("Lamps")
for k = 0, 3 do for z = 78, if k == 1 then 90 else 210, 33 do for _, x in { -13.5, 13.5 } do
	local q = A(0, k * math.pi / 2, 0) * CF(x, 0.3, z)
	P(V(0.9, 9, 0.9), q * CF(0, 4.5, 0), rgb(98, 62, 40), M.Wood) P(V(1.8, 0.7, 1.8), q * CF(0, 0.4, 0), rgb(150, 144, 134), M.Slate) P(V(2, 2, 2), q * CF(0, 10, 0), rgb(255, 232, 160), M.Neon, NS) P(V(2.8, 0.6, 2.8), q * CF(0, 11.3, 0), rgb(98, 62, 40)) P(V(1.4, 0.6, 1.4), q * CF(0, 11.9, 0), rgb(238, 178, 58))
end end end
grp("Hedge")
for k = 0, 3 do for i = -10, 10 do
	local x = i * 20
	if math.abs(x) > 14 then
		local q = CF(0, 0.3, 0) * A(0, k * math.pi / 2, 0) * CF(x, 0, 217.5)
		if not (k == 1) or true then P(V(20.2, 3.6, 3.4), q * CF(0, 1.8, 0), rgb(76, 156, 62):Lerp(rgb(96, 176, 68), rnd:NextNumber()), M.Grass) if i % 2 == 0 then P(V(4.4, 5.6, 4.4), q * CF(0, 2.8, 0), rgb(110, 188, 76), M.Grass) end end
	end
end end
-- sky and light (the running game sets the same day light: FarmWorld DAY)
local L = game.Lighting
L.ClockTime, L.Brightness, L.Ambient, L.OutdoorAmbient, L.ExposureCompensation = 14.2, 2.3, rgb(112, 116, 134), rgb(142, 148, 170), 0.12
local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
clouds.Cover, clouds.Density, clouds.Color, clouds.Enabled, clouds.Parent = 0.52, 0.62, rgb(255, 255, 255), true, workspace.Terrain
return "ok " .. #art:GetDescendants() .. " trees " .. n
