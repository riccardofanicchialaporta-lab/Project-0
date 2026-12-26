-- MAP: 2_plaza
-- datamodel: Edit. World v4, step 2: the plaza floor and an even ring of eight places, all 96 studs from the middle and turned to it:
-- the record crop and the board with the first steps. Safe to run again. The waterfall: step 2b, the six stores: 2c.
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
-- two flags in each gap between the stores (the fourth gap is the way to the Arena). (The flower boxes went on 2026-12-26: "random benches".)
for i, deg in { 45, 135, -135 } do
	local q = CF(0, 0.4, 0) * A(0, math.rad(deg), 0) * CF(0, 0, -88)
	for _, s in { -1, 1 } do K.flag(q * CF(s * 12.5, 0, 0) * A(0, if s < 0 then math.pi else 0, 0), 17, ({ rgb(84, 178, 70), rgb(160, 92, 230), rgb(56, 132, 226) })[i], i * 2 + (s + 1) / 2, art.Plaza) end
end
-- a place on the ring. deg: 0 = north, counter-clockwise
local function place(deg) return CF(0, 0.5, 0) * A(0, math.rad(deg), 0) * CF(0, 0, -RING) end
-- the six stores: step 2c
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
