-- MAP: 2_plaza
-- datamodel: Edit. World v3, step 2: the plaza and its stores, from the sample the user liked (docs/look_v2). Safe to run again.
local map = workspace.NightgardenMap
local art = map.Art
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M, CS = Enum.Material, game:GetService("CollectionService")
local rnd = Random.new(3)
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
local CYL, NCYL = { Shape = Enum.PartType.Cylinder }, { Shape = Enum.PartType.Cylinder, CastShadow = false, CanCollide = false, CanQuery = false }
local UP = A(0, 0, math.pi / 2)
local WOOD, DARK, STONE, GOLD = rgb(142, 94, 58), rgb(88, 56, 36), rgb(168, 162, 150), rgb(238, 178, 58)
local function words(part, s, size, col, face)
	local g = Instance.new("SurfaceGui") g.Face = face or Enum.NormalId.Back g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.PixelsPerStud = 30 g.LightInfluence = 0 g.MaxDistance = 400 g.Parent = part
	local l = Instance.new("TextLabel") l.Size = UDim2.fromScale(1, 1) l.BackgroundTransparency = 1 l.Text = s l.TextSize = size l.TextColor3 = col
	l.FontFace = Font.new("rbxasset://fonts/families/BuilderExtended.json", Enum.FontWeight.ExtraBold) l.Parent = g
	local st = Instance.new("UIStroke") st.Thickness = 5 st.Color = rgb(28, 18, 22) st.LineJoinMode = Enum.LineJoinMode.Round st.Parent = l
end
-- floor: rings of stones, and the four ways out to the ring road
grp("Plaza")
P(V(0.8, 126, 126), CF(0, 0.12, 0) * UP, rgb(126, 118, 104), M.Cobblestone, CYL)
P(V(0.7, 132, 132), CF(0, 0.08, 0) * UP, rgb(150, 116, 78), M.Ground, CYL)
for r = 15, 57, 6 do
	local n = math.floor(r * 2 * math.pi / 6.4)
	for i = 1, n do
		P(V(5.6, 0.5, 5.3), CF(0, 0.45, 0) * A(0, i / n * math.pi * 2 + r, 0) * CF(0, rnd:NextNumber(-0.05, 0.05), r), rgb(196, 186, 166):Lerp(rgb(150, 142, 130), rnd:NextNumber()), M.Slate, { CastShadow = false })
	end
end
for k = 0, 3 do
	local len = if k == 1 then 96 else 220
	for z = 67, len, 7.4 do
		for _, x in { -6.2, 0, 6.2 } do
			P(V(5.9, 0.5, 7), CF(0, 0.33, 0) * A(0, k * math.pi / 2, 0) * CF(x + rnd:NextNumber(-0.15, 0.15), rnd:NextNumber(-0.04, 0.04), z) * A(0, rnd:NextNumber(-0.05, 0.05), 0), rgb(190, 178, 156):Lerp(rgb(146, 136, 122), rnd:NextNumber()), M.Slate, { CastShadow = false })
		end
	end
	for _, x in { -10.2, 10.2 } do
		P(V(1.2, 0.8, len - 64), CF(0, 0.4, 0) * A(0, k * math.pi / 2, 0) * CF(x, 0, 64 + (len - 64) / 2), rgb(120, 112, 102), M.Slate, { CastShadow = false })
	end
end
-- the record crop on its stand
grp("Centre")
for i, l in { { 24, 1.3 }, { 19, 1.3 }, { 14, 4.2 }, { 16, 1.1 } } do
	P(V(l[2], l[1], l[1]), CF(0, ({ 1.1, 2.3, 5, 7.6 })[i], 0) * UP, if i == 4 then GOLD else STONE, if i == 4 then M.SmoothPlastic else M.Slate, CYL)
end
for k = 0, 3 do
	local s = P(V(9.4, 2.6, 0.5), CF(0, 5, 0) * A(0, k * math.pi / 2, 0) * CF(0, 0, 7.05), rgb(52, 40, 48))
	words(s, "RECORD CROP", 30, rgb(255, 206, 80))
end
local g = grp("Spin_Crop", art.Centre)
for k = 0, 7 do
	local q = CF(0, 8.2, 0) * A(0, k * math.pi / 4, 0)
	local c = if k % 2 == 0 then rgb(28, 66, 150) else rgb(40, 92, 190)
	P(V(3.2, 3, 2.9) * 1.7, q * CF(2.6 * 1.7, 2.4 * 1.7, 0), c) P(V(2.6, 2, 2.5) * 1.7, q * CF(2.1 * 1.7, 4.5 * 1.7, 0), c:Lerp(rgb(90, 140, 220), 0.25)) P(V(2.4, 1.2, 2.1) * 1.7, q * CF(1.7 * 1.7, 0.85, 0), c)
	for j = 1, 5 do P(V(0.42, 2.3, 0.42), q * CF(if j < 4 then 7.25 else 5.9, 1 + j * 1.56, 0) * A(if j % 2 == 0 then 0.55 else -0.55, 0, 0), rgb(90, 230, 255), M.Neon, NS) end
end
P(V(2.2, 4.4, 2.2), CF(0.5, 19.4, 0) * A(0.2, 0, 0.3), rgb(110, 84, 50), M.Wood)
for i = 1, 5 do P(V(3.4, 0.8, 8), CF(0, 17.6, 0) * A(0, i * 1.25, 0) * A(-0.35, 0, 0) * CF(0, 0, 4), if i % 2 == 0 then rgb(70, 170, 80) else rgb(96, 196, 92), nil, NS) end
g.WorldPivot = CF(0, 8.2, 0) g:SetAttribute("Turn", 0.25) CS:AddTag(g, "NG_Motion")
-- banner poles around the plaza, not in the ways
for i, deg in { 86, 42, 0, -42, -86, 138, 222, 180 } do
	if deg ~= 0 and deg ~= 180 and math.abs(deg) ~= 86 then
		local q = CF(0, 0.4, 0) * A(0, math.rad(deg), 0) * CF(0, 0, -61)
		P(V(1.1, 21, 1.1), q * CF(0, 10.5, 0), DARK, M.Wood) P(V(1.9, 0.9, 1.9), q * CF(0, 21.3, 0), GOLD) P(V(6.6, 0.6, 0.6), q * CF(0, 19.6, 0.3), DARK, M.Wood)
		local c = ({ rgb(84, 178, 70), rgb(230, 74, 62), rgb(255, 184, 48), rgb(56, 132, 226), rgb(230, 74, 62), rgb(160, 92, 230), rgb(255, 184, 48) })[i]
		local b = grp("Banner" .. i, art.Plaza)
		for k = 0, 4 do P(V(5.3, 1.95, 0.25), q * CF(0, 18.3 - k * 1.85, 0.8), if k == 4 then rgb(255, 246, 228) else c, M.Fabric, NS).Name = "Cloth" .. k end
		b.WorldPivot = q b:SetAttribute("Wave", i) CS:AddTag(b, "NG_Motion") cur = art.Plaza
	end
end
-- a store. deg: where on the ring (0 = north, clockwise is minus). pad: the part the prompts hang on
local function store(kind, deg, name, acc, pad, keeper)
	local m = grp("Store_" .. kind)
	local b = CF(0, 0.5, 0) * A(0, math.rad(deg), 0) * CF(0, 0, -72)
	P(V(32, 1.4, 22), b * CF(0, 0.5, 0), STONE, M.Slate) P(V(20, 0.8, 4), b * CF(0, 0.2, 12.6), STONE, M.Slate)
	P(V(28, 11, 1), b * CF(0, 6.6, -8.5), WOOD, M.WoodPlanks)
	for _, s in { -1, 1 } do
		P(V(1, 11, 16), b * CF(s * 13.6, 6.6, -0.6), WOOD:Lerp(DARK, 0.25), M.WoodPlanks)
		for _, z in { -8.6, 7.6 } do P(V(1.9, 12.6, 1.9), b * CF(s * 14, 7, z), DARK, M.Wood) end
	end
	P(V(30, 1.7, 1.7), b * CF(0, 12.4, 7.6), DARK, M.Wood)
	P(V(24, 3.6, 2.4), b * CF(0, 3, 6.4), WOOD:Lerp(rgb(190, 146, 96), 0.4), M.WoodPlanks) P(V(25.4, 0.7, 3.8), b * CF(0, 5.1, 6.6), DARK, M.Wood)
	-- striped roof
	for _, s in { -1, 1 } do for i = 0, 3 do P(V(34, 0.8, 4.4), b * CF(0, 20.4 - i * 2.35, s * (1.7 + i * 3.05)) * A(s * 0.65, 0, 0), if i % 2 == 0 then acc else acc:Lerp(rgb(255, 246, 228), 0.62), M.WoodPlanks) end end
	P(V(35, 1.2, 1.4), b * CF(0, 21.4, 0), DARK, M.Wood)
	for _, s in { -1, 1 } do for i = 0, 3 do P(V(0.9, 2.5, 14 - i * 3.6), b * CF(s * 14.4, 13.8 + i * 1.9, 0), WOOD, M.WoodPlanks) end end
	-- sign
	P(V(21, 5.8, 0.9), b * CF(0, 15.2, 10.4), rgb(48, 34, 42)) P(V(22, 0.8, 1.3), b * CF(0, 18.2, 10.4), acc) P(V(22, 0.8, 1.3), b * CF(0, 12.2, 10.4), acc)
	local s = P(V(20, 5, 0.3), b * CF(0, 15.2, 10.95), rgb(58, 42, 52)) words(s, name, if #name > 8 then 66 else 96, rgb(255, 250, 240))
	-- shelves, crates, lamps
	for y = 0, 1 do
		P(V(25, 0.5, 2.6), b * CF(0, 6.4 + y * 3, -6.9), DARK, M.Wood)
		for i = -5, 5 do
			local h = rnd:NextNumber(1.1, 2)
			P(V(1.5, h, 1.5), b * CF(i * 2.2, 6.65 + y * 3 + h / 2, -6.9) * A(0, rnd:NextNumber(0, 2), 0), acc:Lerp(({ rgb(255, 214, 90), rgb(240, 250, 250), rgb(236, 84, 72), rgb(96, 200, 110) })[(i + y) % 4 + 1], 0.75), nil, NS)
		end
	end
	for _, q in { -1, 1 } do for i = 0, 2 do P(V(3.6, 3.2, 3.6), b * CF(q * (18 + i % 2 * 3.8), 1.4 + (if i == 2 then 3.2 else 0), 6 - i * 2.2) * A(0, q * 0.2 + i * 0.3, 0), WOOD:Lerp(DARK, i * 0.2), M.WoodPlanks) end end
	for _, x in { -9.5, 9.5 } do P(V(1.1, 1.4, 1.1), b * CF(x, 10.6, 7.6), rgb(255, 224, 150), M.Neon, NS) P(V(0.2, 1.2, 0.2), b * CF(x, 11.6, 7.6), rgb(60, 50, 50), nil, NS) end
	-- the keeper behind the counter: a chunky little animal
	local k = b * CF(0, 1.2, 1.6)
	local kg = grp("Keeper", m)
	local fur, light = keeper[1], keeper[2]
	P(V(4.4, 4.6, 3), k * CF(0, 3.2, 0), fur, nil, NS) P(V(3.6, 3.4, 0.5), k * CF(0, 3.2, 1.45), acc, nil, NS)
	P(V(4.8, 4, 3.8), k * CF(0, 7.4, 0.2), fur, nil, NS) P(V(2.4, 1.5, 1), k * CF(0, 6.6, 2.3), light, nil, NS) P(V(0.9, 0.7, 0.4), k * CF(0, 7, 2.9), rgb(50, 36, 40), nil, NS)
	for _, x in { -1, 1 } do
		P(V(1, 1.3, 0.3), k * CF(x * 1.35, 8.1, 2.15), rgb(255, 255, 255), nil, NS) P(V(0.6, 0.9, 0.3), k * CF(x * 1.25, 8, 2.3), rgb(38, 30, 40), nil, NS)
		P(if keeper[3] == "long" then V(1.1, 3.4, 0.8) else V(1.5, 1.5, 0.8), k * CF(x * 1.6, if keeper[3] == "long" then 10.8 else 9.8, 0) * A(0, 0, -x * 0.14), fur, nil, NS)
		P(V(1.3, 1.3, 3.2), k * CF(x * 2.4, 4.1, 2.2), fur, nil, NS)
	end
	P(V(5.6, 0.5, 4.8), k * CF(0, 9.5, 0.2), acc, nil, NS) P(V(3.6, 1.6, 3.2), k * CF(0, 10.4, 0.2), acc, nil, NS)
	kg.WorldPivot = k kg:SetAttribute("Bob", 0.16) CS:AddTag(kg, "NG_Motion")
	-- the place of the prompts, with a ring of light on the ground
	cur = m
	pad.Size, pad.CFrame, pad.Transparency, pad.CanCollide, pad.CanQuery, pad.CanTouch = V(10, 0.6, 6), b * CF(0, 0.5, 17), 1, false, false, false
	for i = 0, 13 do P(V(1.5, 0.12, 0.35), b * CF(0, 0.32, 19) * A(0, i / 14 * 2 * math.pi, 0) * CF(0, 0, 4.6), acc:Lerp(rgb(255, 255, 255), 0.5), M.Neon, NS) end
	return m, b
end
local SR, MS = map.ServiceRow, map.MarketSquare
local function roofTop(b) return b * CF(0, 22, 0) end
-- SEEDS
local _, b = store("Seeds", 63, "SEEDS", rgb(74, 176, 62), SR.SeedShop.ServicePoint_Reserved, { rgb(236, 226, 214), rgb(255, 196, 206), "long" })
local t = roofTop(b)
for i, l in { { 7, 1.6 }, { 8.4, 2.6 }, { 7.6, 2.4 }, { 5.2, 1.6 } } do P(V(l[1], l[2], l[1] * 0.8), t * CF(0, ({ 0.8, 2.8, 5.2, 7 })[i], 0), rgb(226, 188, 126), M.Fabric) end
P(V(1.2, 6, 1.2), t * CF(0, 10, 0), rgb(76, 160, 54)) for _, s in { -1, 1 } do P(V(6.6, 0.9, 3.6), t * CF(s * 3.3, 13.4, 0) * A(0, 0, s * 0.45), rgb(96, 200, 72)) P(V(3, 0.8, 2.4), t * CF(s * 6.8, 15.2, 0) * A(0, 0, s * 0.75), rgb(140, 224, 92)) end
-- EGGS: a nest with an egg that wobbles
local m m, b = store("Eggs", 21, "EGGS", rgb(236, 84, 60), SR.EggPetShop.ServicePoint_Reserved, { rgb(255, 222, 120), rgb(255, 150, 50), "short" })
t = roofTop(b)
for i = 1, 22 do P(V(10, 1, 1), t * CF(0, 0.8 + i % 4 * 0.7, 0) * A(0, i * 0.9, 0) * CF(0, 0, 5.4) * A(0, 0, rnd:NextNumber(-0.15, 0.15)), rgb(186, 138, 76):Lerp(DARK, rnd:NextNumber() * 0.5), M.Wood) end
local egg = grp("Wobble_Egg", m)
local LV = { 5.4, 7.6, 9, 9.6, 9.6, 9, 8, 6.8, 5.2, 3.2 }
for i, l in LV do local q = t * CF(0, 0.6 + i * 1.18, 0) P(V(l, 1.2, l * 0.62), q, rgb(255, 244, 222)) P(V(l * 0.62, 1.2, l), q, rgb(255, 244, 222)) P(V(l * 0.84, 1.2, l * 0.84), q, rgb(248, 232, 204)) end
for i = 1, 14 do local lv = 2 + i * 3 % 8 P(V(1.7, 1.3, 0.7), t * A(0, i * math.pi / 2, 0) * CF((i % 3 - 1) * 0.9, 0.6 + lv * 1.18, LV[lv] * 0.5), rgb(240, 90, 60)) end
egg.WorldPivot = t egg:SetAttribute("Wobble", 2.6) CS:AddTag(egg, "NG_Motion")
-- SELL: a turning Coin
local function coin(model, at)
	local c = grp("Spin_Coin", model)
	local q = at * CF(0, 8.6, 0) * A(0, math.pi / 2, 0)
	P(V(2.2, 15, 15), q, rgb(232, 158, 28), nil, CYL) P(V(2.6, 11.6, 11.6), q, rgb(255, 206, 70), nil, CYL)
	for _, s in { -1, 1 } do P(V(0.5, 7, 1.5), q * CF(s * 1.35, 0, -2), rgb(196, 124, 20)) P(V(0.5, 1.5, 5), q * CF(s * 1.35, 2.8, 0.4), rgb(196, 124, 20)) P(V(0.5, 1.5, 5), q * CF(s * 1.35, -2.8, 0.4), rgb(196, 124, 20)) end
	c.WorldPivot = at * CF(0, 8.6, 0) c:SetAttribute("Turn", 1.4) c:SetAttribute("Bob", 0.5) CS:AddTag(c, "NG_Motion")
end
m, b = store("Sell", -21, "SELL", rgb(255, 176, 38), MS.SellingMarket_West.ServicePoint_Reserved, { rgb(150, 112, 84), rgb(230, 206, 170), "short" }) coin(m, roofTop(b))
m, b = store("SellSouth", 156, "SELL", rgb(255, 176, 38), MS.SellingMarket_East.ServicePoint_Reserved, { rgb(120, 124, 140), rgb(220, 224, 232), "short" }) coin(m, roofTop(b))
-- HARVESTERS: a turning gear
m, b = store("Harvesters", -63, "HARVESTERS", rgb(52, 128, 232), SR.HarvesterShop.ServicePoint_Reserved, { rgb(232, 142, 70), rgb(255, 240, 222), "short" })
t = roofTop(b) local gear = grp("Spin_Gear", m) local c = t * CF(0, 8, 0)
P(V(2.4, 11, 11), c * A(0, math.pi / 2, 0), rgb(158, 176, 200), nil, CYL) for i = 0, 9 do P(V(3, 3.4, 2.4), c * A(0, 0, i * math.pi / 5) * CF(0, 6.4, 0), rgb(134, 152, 178)) end P(V(2.8, 4.6, 4.6), c * A(0, math.pi / 2, 0), rgb(56, 64, 82), nil, CYL)
gear.WorldPivot = c gear:SetAttribute("Roll", 0.7) CS:AddTag(gear, "NG_Motion")
-- MY PETS: a paw
m, b = store("Pets", 204, "MY PETS", rgb(162, 92, 240), SR.PetCollection.ServicePoint_Reserved, { rgb(196, 170, 236), rgb(255, 255, 255), "long" })
local paw = grp("Bob_Paw", m) c = roofTop(b) * CF(0, 6.4, 0) * A(0, math.pi / 2, 0)
P(V(2, 8.6, 8.6), c * CF(0, -1.4, 0), rgb(255, 255, 255), nil, CYL) for i, q in { { -4.6, 3 }, { -1.7, 5.4 }, { 1.7, 5.4 }, { 4.6, 3 } } do P(V(2, 3.4, 3.4), c * CF(0, q[2], q[1]), rgb(255, 255, 255), nil, CYL) end
P(V(2.4, 6, 6), c * CF(0, -1.4, 0), rgb(196, 140, 255), nil, CYL) for i, q in { { -4.6, 3 }, { -1.7, 5.4 }, { 1.7, 5.4 }, { 4.6, 3 } } do P(V(2.4, 2.1, 2.1), c * CF(0, q[2], q[1]), rgb(196, 140, 255), nil, CYL) end
paw.WorldPivot = c paw:SetAttribute("Turn", 0.8) paw:SetAttribute("Bob", 0.5) CS:AddTag(paw, "NG_Motion")
-- FARM LAND: a little barn with an arrow
m, b = store("Land", 243, "MORE LAND", rgb(214, 108, 58), SR.FarmUpgrade.ServicePoint_Reserved, { rgb(116, 84, 62), rgb(236, 210, 176), "short" })
t = roofTop(b) local ar = grp("Bob_Arrow", m)
P(V(3.4, 7, 2), t * CF(0, 4.6, 0), rgb(110, 224, 90)) for i = 0, 3 do P(V(9.6 - i * 2.4, 1.6, 2), t * CF(0, 8.6 + i * 1.5, 0), rgb(110, 224, 90)) end
ar.WorldPivot = t ar:SetAttribute("Bob", 0.9) CS:AddTag(ar, "NG_Motion")
-- the board with the first steps, at the south east of the plaza
local bd = map.CentralPlaza.Board_WELCOME_TUTORIAL_BOARD
grp("BoardFrame")
local bc = CF(0, 0.5, 0) * A(0, math.rad(117), 0) * CF(0, 0, -58)
bd.Size, bd.CFrame, bd.Color, bd.Material = V(20, 11, 0.8), bc * CF(0, 8, 0), rgb(58, 42, 52), M.SmoothPlastic
P(V(22, 13, 0.6), bc * CF(0, 8, -0.5), WOOD, M.WoodPlanks) for _, s in { -1, 1 } do P(V(1.6, 16, 1.6), bc * CF(s * 11.2, 8, 0), DARK, M.Wood) P(V(2.2, 0.8, 2.2), bc * CF(s * 11.2, 16.3, 0), GOLD) end
for i = 0, 1 do P(V(25, 0.8, 3), bc * CF(0, 16.4, (i - 0.5) * 2.4) * A((i - 0.5) * 1.1, 0, 0), rgb(84, 178, 70), M.WoodPlanks) end
-- benches and flower tubs
for _, deg in { 0, 180 } do for _, s in { -1, 1 } do
	local q = CF(0, 0.6, 0) * A(0, math.rad(deg), 0) * CF(s * 17, 0, -56)
	P(V(3.8, 2.2, 3.8), q * CF(0, 1, 0), WOOD, M.WoodPlanks) for i = 1, 7 do P(V(1.2, 1.2, 1.2), q * CF(rnd:NextNumber(-1.3, 1.3), 2.6 + rnd:NextNumber(0, 0.9), rnd:NextNumber(-1.3, 1.3)) * A(0, i, 0), ({ rgb(255, 110, 140), rgb(255, 214, 80), rgb(255, 255, 255), rgb(170, 120, 255) })[i % 4 + 1], nil, NS) end
end end
return "ok " .. #art:GetDescendants()
