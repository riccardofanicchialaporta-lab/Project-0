-- MAP: 2_plaza
-- datamodel: Edit. World v4, step 2: the plaza floor and an even ring of eight places, all 96 studs from the middle and turned to it:
-- six stores, the record crop and the board with the first steps. Safe to run again. The waterfall: step 2b.
local K = _G.MK
local map, art = K.map, K.map.Art
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rnd = Random.new(3)
local P, NS, CYL, UP, words, grp = K.P, K.NS, K.CYL, K.UP, K.words, K.grp
local WOOD, DARK, STONE, GOLD = K.WOOD, K.DARK, K.STONE, K.GOLD
local RING = 96
-- floor: rings of stones, and the four ways out to the ring road
grp("Plaza")
P(V(0.8, 172, 172), CF(0, 0.12, 0) * UP, rgb(126, 118, 104), M.Cobblestone, CYL)
P(V(0.7, 182, 182), CF(0, 0.08, 0) * UP, rgb(150, 116, 78), M.Ground, CYL)
for r = 29, 81, 7.43 do
	local n = math.floor(r * 2 * math.pi / 8.2)
	for i = 1, n do
		P(V(7.3, 0.5, 6.8), CF(0, 0.45, 0) * A(0, i / n * math.pi * 2 + r, 0) * CF(0, rnd:NextNumber(-0.04, 0.04), r), rgb(220, 196, 154):Lerp(rgb(184, 158, 120), rnd:NextNumber()), M.Slate, { CastShadow = false })
	end
end
for k = 0, 3 do
	for z = 89.5, 217, 7.42 do
		for _, x in { -6.2, 0, 6.2 } do
			P(V(5.9, 0.5, 7), CF(0, 0.33, 0) * A(0, k * math.pi / 2, 0) * CF(x, rnd:NextNumber(-0.04, 0.04), z), rgb(204, 184, 150):Lerp(rgb(168, 148, 118), rnd:NextNumber()), M.Slate, { CastShadow = false })
		end
	end
	for _, x in { -10.2, 10.2 } do
		P(V(1.2, 0.8, 134), CF(0, 0.4, 0) * A(0, k * math.pi / 2, 0) * CF(x, 0, 153), rgb(120, 112, 102), M.Slate, { CastShadow = false })
	end
end
-- flowers: four beds around the water, and one with two flags in each gap between the stores (the fourth gap is the way to the Arena)
for k = 0, 3 do K.bed(rnd, CF(0, 0.6, 0) * A(0, (k + 0.5) * math.pi / 2, 0) * CF(0, 0, 32), 15) end
for i, deg in { 45, 135, -135 } do
	local q = CF(0, 0.4, 0) * A(0, math.rad(deg), 0) * CF(0, 0, -88)
	K.bed(rnd, q, 20)
	for _, s in { -1, 1 } do K.flag(q * CF(s * 12.5, 0, 0) * A(0, if s < 0 then math.pi else 0, 0), 17, ({ rgb(84, 178, 70), rgb(160, 92, 230), rgb(56, 132, 226) })[i], i * 2 + (s + 1) / 2, art.Plaza) end
end
-- a place on the ring. deg: 0 = north, counter-clockwise
local function place(deg) return CF(0, 0.5, 0) * A(0, math.rad(deg), 0) * CF(0, 0, -RING) end
-- a store. pad: the part the prompts hang on
local function store(kind, deg, name, acc, pad, keeper)
	local m = grp("Store_" .. kind)
	local b = place(deg)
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
	-- the sign: big enough to read from the other side of the plaza
	P(V(27, 7, 0.9), b * CF(0, 15.8, 11.2), rgb(48, 34, 42)) P(V(28, 0.9, 1.4), b * CF(0, 19.5, 11.2), acc) P(V(28, 0.9, 1.4), b * CF(0, 12.1, 11.2), acc)
	local s = P(V(26, 6.2, 0.3), b * CF(0, 15.8, 11.75), rgb(58, 42, 52)) words(s, name, if #name > 8 then 84 else 122, rgb(255, 250, 240), nil, 6)
	-- shelves and lamps
	for y = 0, 1 do
		P(V(25, 0.5, 2.6), b * CF(0, 6.4 + y * 3, -6.9), DARK, M.Wood)
		for i = -5, 5 do
			local h = rnd:NextNumber(1.1, 2)
			P(V(1.5, h, 1.5), b * CF(i * 2.2, 6.65 + y * 3 + h / 2, -6.9) * A(0, rnd:NextNumber(0, 2), 0), acc:Lerp(({ rgb(255, 214, 90), rgb(240, 250, 250), rgb(236, 84, 72), rgb(96, 200, 110) })[(i + y) % 4 + 1], 0.75), nil, NS)
		end
	end
	for _, x in { -9.5, 9.5 } do P(V(1.1, 1.4, 1.1), b * CF(x, 10.6, 7.6), rgb(255, 224, 150), M.Neon, NS) end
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
	K.motion(kg, k, { Bob = 0.16 })
	-- the place of the prompts, with a ring of light on the ground
	K.cur = m
	pad.Size, pad.CFrame, pad.Transparency, pad.CanCollide, pad.CanQuery, pad.CanTouch = V(10, 0.6, 6), b * CF(0, 0.5, 17), 1, false, false, false
	for i = 0, 13 do P(V(1.5, 0.12, 0.35), b * CF(0, 0.32, 19) * A(0, i / 14 * 2 * math.pi, 0) * CF(0, 0, 4.6), acc:Lerp(rgb(255, 255, 255), 0.5), M.Neon, NS) end
	return m, b, b * CF(0, 22, 0)
end
local SR, MS = map.ServiceRow, map.MarketSquare
-- seen from where you start (south, looking north): SEEDS left, SELL right, MORE LAND and EGGS behind them
local m, b, t = store("Seeds", 67.5, "SEEDS", rgb(74, 176, 62), SR.SeedShop.ServicePoint_Reserved, { rgb(236, 226, 214), rgb(255, 196, 206), "long" })
for i, l in { { 7, 1.6 }, { 8.4, 2.6 }, { 7.6, 2.4 }, { 5.2, 1.6 } } do P(V(l[1], l[2], l[1] * 0.8), t * CF(0, ({ 0.8, 2.8, 5.2, 7 })[i], 0), rgb(226, 188, 126), M.Fabric) end
P(V(1.2, 6, 1.2), t * CF(0, 10, 0), rgb(76, 160, 54)) for _, s in { -1, 1 } do P(V(6.6, 0.9, 3.6), t * CF(s * 3.3, 13.4, 0) * A(0, 0, s * 0.45), rgb(96, 200, 72)) P(V(3, 0.8, 2.4), t * CF(s * 6.8, 15.2, 0) * A(0, 0, s * 0.75), rgb(140, 224, 92)) end
-- EGGS: a nest with an egg that wobbles
m, b, t = store("Eggs", -22.5, "EGGS", rgb(236, 84, 60), SR.EggPetShop.ServicePoint_Reserved, { rgb(255, 222, 120), rgb(255, 150, 50), "short" })
for i = 1, 22 do P(V(10, 1, 1), t * CF(0, 0.8 + i % 4 * 0.7, 0) * A(0, i * 0.9, 0) * CF(0, 0, 5.4) * A(0, 0, rnd:NextNumber(-0.15, 0.15)), rgb(186, 138, 76):Lerp(DARK, rnd:NextNumber() * 0.5), M.Wood) end
local egg = grp("Wobble_Egg", m)
local LV = { 5.4, 7.6, 9, 9.6, 9.6, 9, 8, 6.8, 5.2, 3.2 }
for i, l in LV do local q = t * CF(0, 0.6 + i * 1.18, 0) P(V(l, 1.2, l * 0.62), q, rgb(255, 244, 222)) P(V(l * 0.62, 1.2, l), q, rgb(255, 244, 222)) P(V(l * 0.84, 1.2, l * 0.84), q, rgb(248, 232, 204)) end
for i = 1, 14 do local lv = 2 + i * 3 % 8 P(V(1.7, 1.3, 0.7), t * A(0, i * math.pi / 2, 0) * CF((i % 3 - 1) * 0.9, 0.6 + lv * 1.18, LV[lv] * 0.5), rgb(240, 90, 60)) end
K.motion(egg, t, { Wobble = 2.6 })
-- SELL: a turning Coin. The one place where crops are sold.
m, b, t = store("Sell", -67.5, "SELL", rgb(255, 176, 38), MS.SellingMarket_West.ServicePoint_Reserved, { rgb(150, 112, 84), rgb(230, 206, 170), "short" })
local coin = grp("Spin_Coin", m)
local q = t * CF(0, 8.6, 0) * A(0, math.pi / 2, 0)
P(V(2.2, 15, 15), q, rgb(232, 158, 28), nil, CYL) P(V(2.6, 11.6, 11.6), q, rgb(255, 206, 70), nil, CYL)
for _, s in { -1, 1 } do P(V(0.5, 7, 1.5), q * CF(s * 1.35, 0, -2), rgb(196, 124, 20)) P(V(0.5, 1.5, 5), q * CF(s * 1.35, 2.8, 0.4), rgb(196, 124, 20)) P(V(0.5, 1.5, 5), q * CF(s * 1.35, -2.8, 0.4), rgb(196, 124, 20)) end
K.motion(coin, t * CF(0, 8.6, 0), { Turn = 1.4, Bob = 0.5 })
-- HARVESTERS: a turning gear
m, b, t = store("Harvesters", -157.5, "HARVESTERS", rgb(52, 128, 232), SR.HarvesterShop.ServicePoint_Reserved, { rgb(232, 142, 70), rgb(255, 240, 222), "short" })
local gear = grp("Spin_Gear", m) local c = t * CF(0, 8, 0)
P(V(2.4, 11, 11), c * A(0, math.pi / 2, 0), rgb(158, 176, 200), nil, CYL) for i = 0, 9 do P(V(3, 3.4, 2.4), c * A(0, 0, i * math.pi / 5) * CF(0, 6.4, 0), rgb(134, 152, 178)) end P(V(2.8, 4.6, 4.6), c * A(0, math.pi / 2, 0), rgb(56, 64, 82), nil, CYL)
K.motion(gear, c, { Roll = 0.7 })
-- MY PETS: a paw
m, b, t = store("Pets", 157.5, "MY PETS", rgb(162, 92, 240), SR.PetCollection.ServicePoint_Reserved, { rgb(196, 170, 236), rgb(255, 255, 255), "long" })
local paw = grp("Bob_Paw", m) c = t * CF(0, 6.4, 0) * A(0, math.pi / 2, 0)
P(V(2, 8.6, 8.6), c * CF(0, -1.4, 0), rgb(255, 255, 255), nil, CYL) for _, d in { { -4.6, 3 }, { -1.7, 5.4 }, { 1.7, 5.4 }, { 4.6, 3 } } do P(V(2, 3.4, 3.4), c * CF(0, d[2], d[1]), rgb(255, 255, 255), nil, CYL) end
P(V(2.4, 6, 6), c * CF(0, -1.4, 0), rgb(196, 140, 255), nil, CYL) for _, d in { { -4.6, 3 }, { -1.7, 5.4 }, { 1.7, 5.4 }, { 4.6, 3 } } do P(V(2.4, 2.1, 2.1), c * CF(0, d[2], d[1]), rgb(196, 140, 255), nil, CYL) end
K.motion(paw, c, { Turn = 0.8, Bob = 0.5 })
-- MORE LAND: an arrow up
m, b, t = store("Land", 22.5, "MORE LAND", rgb(214, 108, 58), SR.FarmUpgrade.ServicePoint_Reserved, { rgb(116, 84, 62), rgb(236, 210, 176), "short" })
local ar = grp("Bob_Arrow", m)
P(V(3.4, 7, 2), t * CF(0, 4.6, 0), rgb(110, 224, 90)) for i = 0, 3 do P(V(9.6 - i * 2.4, 1.6, 2), t * CF(0, 8.6 + i * 1.5, 0), rgb(110, 224, 90)) end
K.motion(ar, t, { Bob = 0.9 })
-- the board with the first steps
local bd = map.CentralPlaza.Board_WELCOME_TUTORIAL_BOARD
grp("BoardFrame")
local bc = place(112.5) * CF(0, 0, 6)
P(V(28, 1, 9), bc * CF(0, 0.2, 0), STONE, M.Slate)
bd.Size, bd.CFrame, bd.Color, bd.Material = V(20, 11, 0.8), bc * CF(0, 8, 0), rgb(58, 42, 52), M.SmoothPlastic
P(V(22, 13, 0.6), bc * CF(0, 8, -0.5), WOOD, M.WoodPlanks) for _, s in { -1, 1 } do P(V(1.6, 16, 1.6), bc * CF(s * 11.2, 8, 0), DARK, M.Wood) P(V(2.2, 0.8, 2.2), bc * CF(s * 11.2, 16.3, 0), GOLD) end
for i = 0, 1 do P(V(25, 0.8, 3), bc * CF(0, 16.4, (i - 0.5) * 2.4) * A((i - 0.5) * 1.1, 0, 0), rgb(84, 178, 70), M.WoodPlanks) end
-- the record crop on its stand (client RecordCrop puts the best crop of this server on it)
local centre = grp("Centre")
local rc = place(-112.5) * CF(0, 0, 5)
for i, l in { { 26, 1.2 }, { 19, 1.6 }, { 12, 4.4 }, { 14, 0.9 } } do P(V(l[2], l[1], l[1]), rc * CF(0, ({ 0.2, 1.5, 4.4, 7 })[i], 0) * UP, if i == 4 then GOLD else STONE, if i == 4 then M.SmoothPlastic else M.Slate, CYL) end
for k = 0, 1 do
	local s = P(V(13, 3.8, 0.6), rc * A(0, k * math.pi, 0) * CF(0, 4.3, 6.4), rgb(52, 40, 48))
	P(V(13.8, 0.6, 1), rc * A(0, k * math.pi, 0) * CF(0, 6.4, 6.4), GOLD) P(V(13.8, 0.6, 1), rc * A(0, k * math.pi, 0) * CF(0, 2.2, 6.4), GOLD)
	words(s, "RECORD CROP", 44, rgb(255, 206, 80))
end
local top = rc * CF(0, 7.45, 0)
centre:SetAttribute("Place", top.Position)
for _, s in { -1, 1 } do K.flag(rc * CF(s * 12, 0.3, -3) * A(0, if s < 0 then math.pi else 0, 0), 17, rgb(255, 196, 64), 20 + s, centre) end
local g = grp("Spin_Crop", centre)
for k = 0, 7 do
	local w = top * A(0, k * math.pi / 4, 0)
	local col = if k % 2 == 0 then rgb(236, 120, 40) else rgb(250, 146, 56)
	P(V(3.6, 7.6, 3.4), w * CF(3.2, 4.4, 0), col, nil, NS) P(V(2.8, 9, 2.8), w * CF(2.2, 4.6, 0), col:Lerp(rgb(255, 190, 90), 0.25), nil, NS)
end
P(V(1.8, 3, 1.8), top * CF(0.2, 10, 0) * A(0.15, 0, 0.2), rgb(96, 134, 60), M.Wood, NS)
K.motion(g, top, { Turn = 0.25 })
-- where players appear: south of the water, looking at it
for i, s in map.CentralPlaza.Spawns:GetChildren() do
	s.CFrame = CF(((i - 1) % 4 - 1.5) * 9, 0.95, 55 + (i - 1) // 4 * 9)
	s.Transparency = 1 s.CanCollide = false s.CastShadow = false
	for _, d in s:GetChildren() do if d:IsA("Decal") then d.Transparency = 1 end end
end
return "ok " .. #art:GetDescendants()
