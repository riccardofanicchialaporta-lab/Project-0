-- MAP: 4b_way
-- datamodel: Edit. World v4, step 4b: the way from the plaza to the Arena, 28 wide and straight: an arch with a sign at the start, flags,
-- lamps, flower beds and trees on both sides, the same distances left and right. Safe to run again.
local K = _G.MK
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rnd = Random.new(21)
local P, NS, AF = K.P, K.NS, K.AF
local W = K.grp("ArenaWay")
local RED, GOLD, CREAM = rgb(228, 72, 66), rgb(255, 196, 64), K.CREAM
for i = 0, 11 do for _, u in { -8.2, 0, 8.2 } do
	P(V(7.9, 0.5, 7.9), AF(94 + i * 8.25, u + rnd:NextNumber(-0.1, 0.1), 0.34 + rnd:NextNumber(-0.03, 0.03)), if u == 0 then rgb(236, 128, 108):Lerp(rgb(222, 108, 92), rnd:NextNumber()) else rgb(232, 212, 176):Lerp(rgb(204, 184, 150), rnd:NextNumber()), M.Slate, { CastShadow = false })
end end
for _, u in { -13, 13 } do P(V(1.4, 0.8, 99), AF(138.5, u, 0.4), rgb(150, 142, 128), M.Slate, { CastShadow = false }) end
-- a red band over the ring road leads on to the gate
for i = 0, 2 do P(V(7.9, 0.06, 5.6), AF(192.6 + i * 7.6, 0, 0.36), rgb(236, 128, 108), M.Slate, NS) end
-- the arch
for _, s in { -1, 1 } do
	local t = AF(92, s * 17)
	P(V(4, 17, 4), t * CF(0, 8.5, 0), CREAM) P(V(5.2, 2.2, 5.2), t * CF(0, 1.1, 0), K.STONE, M.Slate) P(V(4.8, 1.4, 4.8), t * CF(0, 12.4, 0), RED) P(V(5.4, 1.2, 5.4), t * CF(0, 17.4, 0), GOLD)
	for i = 0, 1 do P(V(4.4 - i * 2, 2, 4.4 - i * 2), t * CF(0, 18.9 + i * 2, 0), RED) end
end
local a = AF(92, 0)
P(V(32, 6.4, 2.4), a * CF(0, 19.6, 0), RED) P(V(33, 1, 3), a * CF(0, 23.2, 0), GOLD) P(V(33, 1, 3), a * CF(0, 16, 0), GOLD)
for _, s in { -1, 1 } do
	local p = P(V(29, 5.6, 0.4), a * CF(0, 19.6, s * 1.35), rgb(58, 34, 44))
	K.words(p, if s > 0 then "ARENA" else "PLAZA", 140, rgb(255, 220, 110), if s > 0 then Enum.NormalId.Back else Enum.NormalId.Front, 7)
end
for _, k in { -1, 1 } do local q = a * CF(0, 28, 0) * A(0, 0, k * 0.75) P(V(1.2, 9, 0.7), q * CF(0, 1, 0), rgb(214, 226, 240), nil, NS) P(V(3.6, 0.9, 0.9), q * CF(0, -3.4, 0), GOLD, nil, NS) P(V(0.9, 2.4, 0.8), q * CF(0, -4.8, 0), K.DARK, nil, NS) end
-- both sides: lamp, bed, flag, bed, lamp ... and trees behind
local COL = { rgb(228, 72, 66), rgb(255, 196, 64), rgb(64, 150, 240) }
for _, s in { -1, 1 } do
	for i = 0, 2 do
		K.cur = W
		K.lamp(AF(108 + i * 33, s * 17, 0.3))
		K.bed(rnd, AF(116.5 + i * 33, s * 17, 0.3) * A(0, math.pi / 2, 0), 11)
		K.flag(AF(124.7 + i * 33, s * 17, 0.3) * A(0, if s < 0 then math.pi else 0, 0), 18, COL[i + 1], i + 1 + (s + 1) * 2, W) K.cur = W
		if i < 2 then K.bed(rnd, AF(132.9 + i * 33, s * 17, 0.3) * A(0, math.pi / 2, 0), 11) end
	end
	for i = 0, 3 do K.tree(rnd, AF(123 + i * 17.5, s * (31 + i % 2 * 6), 0.3), 1.25 + i % 2 * 0.25) end
end
-- beyond the hub: trees in the two corners beside the way
for _, s in { -1, 1 } do for _, q in { { 152, 58, 1.5 }, { 168, 76, 1.2 }, { 170, 50, 1.1 } } do K.tree(rnd, AF(q[1], s * q[2], 0.3), q[3]) end end
return "ok " .. #W:GetDescendants()
