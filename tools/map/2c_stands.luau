-- MAP: 2c_stands
-- datamodel: Edit. The six stores of the plaza (user, 2026-12-26: "way cooler", "the roof signs are terrible"): a striped awning,
-- a lit marquee sign with a big drawn picture, crates with goods, and strings of lights from store to store.
-- After 0_kit; safe to run again. The pictures come from the sheets of Art.luau.
local K = _G.MK
local map, art = K.map, K.map.Art
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local P, NS, CYL, words, grp = K.P, K.NS, K.CYL, K.words, K.grp
local WOOD, DARK, STONE, GOLD = K.WOOD, K.DARK, K.STONE, K.GOLD
local WHITE, FLAT = rgb(255, 255, 255), A(0, math.pi / 2, 0)
local BULB = rgb(255, 236, 168)
local function place(deg) return CF(0, 0.5, 0) * A(0, math.rad(deg), 0) * CF(0, 0, -96) end
-- a drawn picture standing free in the world, seen from both sides
local ArtSheets = require(game.StarterPlayer.StarterPlayerScripts.Gameplay.Art)
local function cutout(sprite, size, cf)
	local p = P(V(size, size, 0.1), cf, WHITE, nil, NS)
	p.Transparency, p.Name = 1, "Picture"
	for _, face in { Enum.NormalId.Back, Enum.NormalId.Front } do
		local g = Instance.new("SurfaceGui") g.Face = face g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.PixelsPerStud = 24 g.LightInfluence = 0 g.MaxDistance = 420 g.Parent = p
		local l = Instance.new("ImageLabel") l.Size = UDim2.fromScale(1, 1) l.BackgroundTransparency = 1 l.Image, l.ImageRectOffset, l.ImageRectSize = sprite.image, sprite.at, sprite.size l.Parent = g
	end
	return p
end
-- look = { sign text, accent, light stripe, picture, goods = { sprite, ... }, keeper = { fur, light, ears } }
local function store(kind, deg, look, pad)
	local m = grp("Store_" .. kind)
	local b = place(deg)
	local acc, pale = look.color, look.pale
	-- floor, walls, counter
	P(V(32, 1.4, 22), b * CF(0, 0.5, 0), STONE, M.Slate) P(V(20, 0.8, 4), b * CF(0, 0.2, 12.6), STONE, M.Slate)
	P(V(28, 12, 1), b * CF(0, 7.1, -8.5), acc:Lerp(DARK, 0.35), M.WoodPlanks)
	for _, s in { -1, 1 } do
		P(V(1, 12, 16), b * CF(s * 13.6, 7.1, -0.6), acc:Lerp(DARK, 0.25), M.WoodPlanks)
		for _, z in { -8.6, 7.6 } do P(V(2, 13.4, 2), b * CF(s * 14, 7.4, z), rgb(255, 250, 240), M.SmoothPlastic) P(V(2.5, 1.2, 2.5), b * CF(s * 14, 1.6, z), GOLD) end
	end
	P(V(25, 3.8, 2.6), b * CF(0, 3.1, 6.4), acc, M.WoodPlanks) P(V(26.4, 0.8, 4), b * CF(0, 5.3, 6.6), rgb(255, 250, 240), M.SmoothPlastic)
	for i = -3, 3 do P(V(1.5, 3.8, 0.2), b * CF(i * 3.6, 3.1, 7.75), pale, M.WoodPlanks, NS) end
	-- the awning: broad stripes from the ridge down to a round edge
	local n, w = 11, 3.2
	for i = 1, n do
		local x = (i - (n + 1) / 2) * w
		local c = if i % 2 == 1 then acc else pale
		P(V(w, 0.7, 10.6), b * CF(x, 16.4, 8.2) * A(0.42, 0, 0), c, M.Fabric)
		P(V(w, 0.7, 12.4), b * CF(x, 16.5, -2.6) * A(-0.34, 0, 0), c, M.Fabric)
		P(V(0.62, w, w), b * CF(x, 14.15, 13) * FLAT, c, M.Fabric, K.NCYL)
	end
	P(V(n * w + 0.6, 0.9, 0.9), b * CF(0, 14.4, 12.95), rgb(255, 250, 240)) -- the bar the edge hangs on
	-- the marquee: a round-ended board with a gold edge, bulbs, and the words
	local long, high = look.long or 24, 6.6
	local s = b * CF(0, 21.6, 6.4)
	for _, l in { { 1.5, GOLD, 0 }, { 0.5, rgb(40, 24, 40), 0.35 }, { 0, acc, 0.7 } } do
		P(V(long, high + l[1], 0.8), s * CF(0, 0, l[3]), l[2])
		for _, e in { -1, 1 } do P(V(0.8, high + l[1], high + l[1]), s * CF(e * long / 2, 0, l[3]) * FLAT, l[2], nil, CYL) end
	end
	for _, e in { -1, 1 } do P(V(1.2, 5, 1.2), b * CF(e * long * 0.36, 17.4, 5.4), rgb(255, 250, 240)) end
	local w2 = P(V(long + 4, high, 0.1), s * CF(0, -0.1, 1.16), acc, nil, NS) w2.Transparency = 1
	words(w2, look.text, look.size or 165, WHITE, nil, 9)
	local w3 = P(V(long + 4, high, 0.1), s * CF(0, -0.1, -0.5), acc, nil, NS) w3.Transparency = 1
	words(w3, look.text, look.size or 165, WHITE, Enum.NormalId.Front, 9)
	local steps = math.floor(long / 2.4)
	for i = 0, steps do for _, e in { -1, 1 } do P(V(0.75, 0.75, 0.75), s * CF((i / steps - 0.5) * long, e * (high / 2 + 0.42), 0.55), BULB, M.Neon, NS).Shape = Enum.PartType.Ball end end
	for _, e in { -1, 1 } do for i = -2, 2 do local a = i * 0.62 P(V(0.75, 0.75, 0.75), s * CF(e * (long / 2 + math.cos(a) * (high / 2 + 0.42)), math.sin(a) * (high / 2 + 0.42), 0.55), BULB, M.Neon, NS).Shape = Enum.PartType.Ball end end
	-- the picture stands on the sign, before a gold disc, and moves a little
	local pic = grp("Bob_Picture", m)
	local c = s * CF(0, high / 2 + 6, 0.2)
	P(V(0.7, 13, 13), c * CF(0, 0, -0.5) * FLAT, GOLD, nil, K.NCYL) P(V(0.7, 11.8, 11.8), c * CF(0, 0, -0.35) * FLAT, look.disc or pale, nil, K.NCYL)
	cutout(look.picture, 14, c * CF(0, 0, 0.7))
	K.motion(pic, c, { Bob = 0.35 })
	K.cur = m
	-- goods: on the shelves, and in two crates beside the counter
	for y = 0, 1 do
		P(V(25, 0.5, 2.6), b * CF(0, 6.6 + y * 3.4, -6.9), rgb(255, 250, 240))
		for i = -2, 2 do cutout(look.goods[(i + 2 + y) % #look.goods + 1], 3.4, b * CF(i * 4.9, 8.5 + y * 3.4, -6.6)) end
	end
	for _, e in { -1, 1 } do
		local q = b * CF(e * 13.2, 1.2, 11.2) * A(0, -e * 0.18, 0)
		P(V(5.4, 2.8, 4), q * CF(0, 1.4, 0), WOOD:Lerp(rgb(220, 170, 110), 0.45), M.WoodPlanks) P(V(5.8, 0.5, 4.4), q * CF(0, 2.7, 0), DARK, M.Wood)
		for i = 1, 3 do cutout(look.goods[(i + (if e > 0 then 1 else 0)) % #look.goods + 1], 3.6, q * CF((i - 2) * 1.6, 4.2 + (i % 2) * 0.35, 0.5 - i * 0.5)) end
	end
	for _, x in { -9, 9 } do P(V(1.5, 1.5, 1.5), b * CF(x, 11.6, 7.4), BULB, M.Neon, NS).Shape = Enum.PartType.Ball end
	-- the keeper behind the counter: a chunky little animal
	local k = b * CF(0, 1.4, 1.6)
	local kg = grp("Keeper", m)
	local fur, light, ears = look.keeper[1], look.keeper[2], look.keeper[3]
	P(V(4.4, 4.6, 3), k * CF(0, 3.2, 0), fur, nil, NS) P(V(3.6, 3.4, 0.5), k * CF(0, 3.2, 1.45), acc, nil, NS)
	P(V(4.8, 4, 3.8), k * CF(0, 7.4, 0.2), fur, nil, NS) P(V(2.4, 1.5, 1), k * CF(0, 6.6, 2.3), light, nil, NS) P(V(0.9, 0.7, 0.4), k * CF(0, 7, 2.9), rgb(50, 36, 40), nil, NS)
	for _, x in { -1, 1 } do
		P(V(1, 1.3, 0.3), k * CF(x * 1.35, 8.1, 2.15), WHITE, nil, NS) P(V(0.6, 0.9, 0.3), k * CF(x * 1.25, 8, 2.3), rgb(38, 30, 40), nil, NS)
		P(if ears == "long" then V(1.1, 3, 0.8) else V(1.5, 1.5, 0.8), k * CF(x * 1.6, if ears == "long" then 10.6 else 9.8, 0) * A(0, 0, -x * 0.14), fur, nil, NS)
		P(V(1.3, 1.3, 3.2), k * CF(x * 2.4, 4.1, 2.2), fur, nil, NS)
	end
	P(V(5.6, 0.5, 4.8), k * CF(0, 9.5, 0.2), acc, nil, NS) P(V(3.6, 1.4, 3.2), k * CF(0, 10.3, 0.2), pale, nil, NS)
	K.motion(kg, k, { Bob = 0.16 })
	-- the place of the prompts, with a ring of light on the ground
	K.cur = m
	pad.Size, pad.CFrame, pad.Transparency, pad.CanCollide, pad.CanQuery, pad.CanTouch = V(10, 0.6, 6), b * CF(0, 0.5, 17), 1, false, false, false
	for i = 0, 13 do P(V(1.5, 0.12, 0.35), b * CF(0, 0.32, 19) * A(0, i / 14 * 2 * math.pi, 0) * CF(0, 0, 4.6), acc:Lerp(WHITE, 0.5), M.Neon, NS) end
end
local function crop(...) local l = {} for _, id in { ... } do table.insert(l, ArtSheets.Crop(id)) end return l end
local function eggs(...) local l = {} for _, id in { ... } do table.insert(l, ArtSheets.Egg(id)) end return l end
local function pets(...) local l = {} for _, id in { ... } do table.insert(l, ArtSheets.Pet(id)) end return l end
local SR, MS = map.ServiceRow, map.MarketSquare
-- seen from where you start (south, looking north): SEEDS left, SELL right, MORE LAND and EGGS behind them
store("Seeds", 67.5, { text = "SEEDS", color = rgb(66, 190, 60), pale = rgb(244, 255, 226), disc = rgb(150, 236, 90), picture = ArtSheets.Crop("Emberroot"), goods = crop("Emberroot", "Duskgrain", "Thornberry", "Stormgourd", "Moonpepper"), keeper = { rgb(236, 226, 214), rgb(255, 196, 206), "long" } }, SR.SeedShop.ServicePoint_Reserved)
store("Eggs", -22.5, { text = "EGGS", color = rgb(244, 74, 84), pale = rgb(255, 244, 232), disc = rgb(255, 190, 96), picture = ArtSheets.Egg("DuskEgg"), goods = eggs("MeadowEgg", "TideEgg", "CrystalEgg", "ThicketEgg", "FrostEgg"), keeper = { rgb(255, 222, 120), rgb(255, 150, 50), "short" } }, SR.EggPetShop.ServicePoint_Reserved)
store("Sell", -67.5, { text = "SELL", color = rgb(255, 160, 24), pale = rgb(255, 246, 214), disc = rgb(255, 232, 120), picture = ArtSheets.Icon("coin"), goods = { ArtSheets.Icon("coin"), ArtSheets.Crop("Stormgourd"), ArtSheets.Icon("coin"), ArtSheets.Crop("Glassmelon") }, keeper = { rgb(150, 112, 84), rgb(230, 206, 170), "short" } }, MS.SellingMarket_West.ServicePoint_Reserved)
store("Harvesters", -157.5, { text = "HARVESTERS", long = 32, size = 158, color = rgb(38, 132, 246), pale = rgb(230, 246, 255), disc = rgb(130, 220, 255), picture = ArtSheets.Icon("basket"), goods = { ArtSheets.Icon("basket"), ArtSheets.Pet("BrookOtter"), ArtSheets.Crop("Duskgrain"), ArtSheets.Pet("CloverHen") }, keeper = { rgb(232, 142, 70), rgb(255, 240, 222), "short" } }, SR.HarvesterShop.ServicePoint_Reserved)
store("Pets", 157.5, { text = "MY PETS", long = 27, color = rgb(158, 78, 246), pale = rgb(246, 234, 255), disc = rgb(220, 170, 255), picture = ArtSheets.Pet("LanternFox"), goods = pets("DuskRabbit", "LanternFox", "FernFawn", "OracleCat", "HarborSeal"), keeper = { rgb(196, 170, 236), WHITE, "long" } }, SR.PetCollection.ServicePoint_Reserved)
store("Land", 22.5, { text = "MORE LAND", long = 30, color = rgb(20, 176, 160), pale = rgb(228, 255, 248), disc = rgb(160, 240, 150), picture = ArtSheets.Icon("farm"), goods = { ArtSheets.Icon("farm"), ArtSheets.Icon("sprout"), ArtSheets.Crop("Thornberry"), ArtSheets.Icon("field") }, keeper = { rgb(116, 84, 62), rgb(236, 210, 176), "short" } }, SR.FarmUpgrade.ServicePoint_Reserved)
-- strings of lights: from sign to sign, over the heads. Not over the way to the Arena.
grp("LightStrings")
local TINT = { rgb(255, 226, 120), rgb(255, 140, 160), rgb(130, 220, 255), rgb(170, 240, 120) }
local function lights(a, z, n, sag)
	local last = a
	for i = 1, n do
		local f = i / n
		local p = a:Lerp(z, f) - V(0, math.sin(f * math.pi) * sag, 0)
		P(V(0.14, 0.14, (p - last).Magnitude), CF((p + last) / 2, p), rgb(52, 40, 56), nil, NS)
		if i < n then P(V(1.2, 1.2, 1.2), CF(p - V(0, 0.8, 0)), TINT[i % #TINT + 1], M.Neon, NS).Shape = Enum.PartType.Ball end
		last = p
	end
end
-- where the board and the record crop stand, two poles carry them
for _, deg in { 112.5, 247.5 } do for _, s in { -1, 1 } do
	local q = place(deg) * CF(s * 16, 0, 9)
	P(V(0.9, 18.4, 0.9), q * CF(0, 9, 0), rgb(255, 250, 240)) P(V(1.5, 1.5, 1.5), q * CF(0, 18.6, 0), GOLD, nil, NS)
end end
for _, pair in { { 22.5, 67.5 }, { 67.5, 112.5 }, { 112.5, 157.5 }, { 157.5, 202.5 }, { 202.5, 247.5 }, { 247.5, 292.5 }, { -22.5, 22.5 } } do
	lights(place(pair[1]) * V(-16, 17.6, 9), place(pair[2]) * V(16, 17.6, 9), 11, 4)
end
return "ok " .. #art:GetDescendants()
