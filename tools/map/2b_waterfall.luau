-- MAP: 2b_waterfall
-- datamodel: Edit. World v4, step 2b: the waterfall in the exact middle of the map. Safe to run again.
-- The water moves by itself (beams with a moving texture, two emitters): no script, cheap on phones.
local K = _G.MK
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rnd = Random.new(12)
local P, NS, CYL, UP = K.P, K.NS, K.CYL, K.UP
local W = K.grp("Waterfall")
local ROCK, ROCK2, WATER, FOAM = rgb(150, 146, 146), rgb(118, 116, 122), rgb(64, 168, 236), rgb(236, 250, 255)
-- pool
P(V(1.6, 52, 52), CF(0, 0.6, 0) * UP, rgb(132, 128, 122), M.Slate, CYL)
P(V(0.6, 47, 47), CF(0, 1.75, 0) * UP, WATER, nil, { Shape = Enum.PartType.Cylinder, CastShadow = false, Reflectance = 0.08 })
for i = 1, 26 do
	local h = if i % 2 == 0 then 3 else 2.5
	P(V(6.1, h, 3), CF(0, h / 2 + 0.3, 0) * A(0, i / 26 * 2 * math.pi, 0) * CF(0, 0, 24.4), rgb(206, 198, 182):Lerp(rgb(172, 164, 152), rnd:NextNumber()), M.Slate)
end
-- the rock, in steps
local function rock(x, y, z, sx, sy, sz, turn) P(V(sx, sy, sz), CF(x, y + sy / 2, z) * A(0, turn or 0, 0), ROCK:Lerp(ROCK2, rnd:NextNumber()), M.Slate) end
local function grass(x, y, z, sx, sz, turn) P(V(sx, 1.1, sz), CF(x, y, z) * A(0, turn or 0, 0), rgb(98, 176, 66):Lerp(rgb(126, 200, 78), rnd:NextNumber()), M.Grass, { CastShadow = false }) end
rock(0, 0, 0, 19, 11, 19) rock(0, 11, -0.5, 14.5, 9, 14) rock(0, 20, -1, 11, 7, 10)
for _, c in { { -9, -8, 8, 8, 0.3 }, { 9.5, -7, 9, 7, -0.25 }, { -9, 8.5, 6, 6, 0.5 }, { 9, 8.6, 7, 5, 0.2 } } do rock(c[1], 0, c[2], c[3], c[4], c[3], c[5]) grass(c[1], c[4], c[2], c[3] * 0.92, c[3] * 0.92, c[5]) end
for _, c in { { -7, 11, -5.5, 6, 5, 0.2 }, { 7, 11, -5.2, 5.6, 7, -0.3 }, { -6.6, 11, 5.6, 4.4, 3.4, 0.1 }, { 6.6, 11, 5.4, 4.6, 4.2, 0.35 } } do rock(c[1], c[2], c[3], c[4], c[5], c[4], c[6]) grass(c[1], c[2] + c[5], c[3], c[4] * 0.92, c[4] * 0.92, c[6]) end
grass(-4.2, 27.2, -1, 3.4, 10.6) grass(4.2, 27.2, -1, 3.4, 10.6) grass(0, 27.2, -5, 6, 2.6)
rock(-4.4, 27, -3.4, 3.4, 3, 3.4, 0.4) rock(4.6, 27, -3.6, 2.8, 2.2, 2.8, 0.2)
-- falling water. at: the middle of the edge on top, looking out of the rock (+z)
local TEX = "rbxasset://textures/particles/smoke_main.dds"
local function fall(at, wide, high)
	local sheet = P(V(wide, high, 0.7), at * CF(0, -high / 2, 0.35), rgb(108, 200, 248), nil, { CastShadow = false, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 0.12 })
	for i, x in { -0.3, 0.02, 0.32 } do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.CFrame = CF(x * wide, high / 2, 0.5) * A(0, 0, -math.pi / 2) b.CFrame = CF(x * wide, -high / 2, 0.6) * A(0, 0, -math.pi / 2)
		a.Parent, b.Parent = sheet, sheet
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.Texture, beam.TextureMode = a, b, TEX, Enum.TextureMode.Wrap
		beam.TextureLength, beam.TextureSpeed = 7 + i * 2, 1.1 + i * 0.25
		beam.Width0, beam.Width1, beam.Segments, beam.FaceCamera = wide * 0.42, wide * 0.42, 1, false
		beam.Color, beam.LightEmission, beam.LightInfluence = ColorSequence.new(rgb(255, 255, 255)), 0.35, 0.6
		beam.Transparency, beam.ZOffset = NumberSequence.new(0.25), 0.1
		beam.Parent = sheet
	end
	P(V(wide + 0.6, 0.7, 1.4), at * CF(0, 0.1, 0.2), FOAM, nil, NS) -- the white edge where it tips over
	return sheet
end
local splash = K.grp("Foam", W)
K.motion(splash, CF(0, 2.1, 0), { Bob = 0.12 })
K.cur = W
local function foam(at, wide, n) -- white lumps where the water lands
	K.cur = splash
	for i = 1, n do local s = rnd:NextNumber(1.3, 2.4) P(V(s * 1.3, s * 0.7, s), at * CF((i - (n + 1) / 2) * wide / n, 0, rnd:NextNumber(-0.3, 0.8)) * A(0, rnd:NextNumber(0, 1), 0), FOAM, nil, NS) end
	K.cur = W
end
local function mist(at, wide, rate)
	local p = P(V(wide, 0.4, 2), at, FOAM, nil, { CastShadow = false, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1 })
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Rate, e.Lifetime, e.Speed = TEX, rate, NumberRange.new(1.2, 2), NumberRange.new(1.5, 3.5)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 5.5) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) })
	e.Color, e.SpreadAngle, e.LightInfluence, e.EmissionDirection = ColorSequence.new(rgb(255, 255, 255)), Vector2.new(28, 28), 0.6, Enum.NormalId.Top
	e.Parent = p
end
-- south, toward the players who arrive: two steps. Water runs along the top and over the ledge.
P(V(5, 0.7, 9), CF(0, 27.15, 0.1), WATER, nil, NS)
fall(CF(0, 27.3, 4.1), 5.4, 7.6) P(V(8.4, 0.7, 4.4), CF(0, 20.1, 5.2), WATER, nil, NS) foam(CF(0, 20.6, 5), 6, 4)
fall(CF(0, 20.3, 6.7), 8.6, 9.4) P(V(11, 0.7, 4.6), CF(0, 11.3, 8.2), WATER, nil, NS) foam(CF(0, 11.8, 7.8), 9, 5)
fall(CF(0, 11.5, 9.7), 11.4, 9.6) foam(CF(0, 2.2, 11.2), 13, 8) mist(CF(0, 2.6, 11.6), 12, 9)
-- east and west: one long fall each from the middle step; north: one more, for those who come from there
for _, s in { -1, 1 } do
	local e = CF(0, 0, 0) * A(0, s * math.pi / 2, 0)
	P(V(5.4, 0.7, 4), e * CF(0, 11.3, 8.2), WATER, nil, NS)
	fall(e * CF(0, 11.5, 9.7), 5.8, 9.6) foam(e * CF(0, 2.2, 10.9), 7, 5)
end
local n = A(0, math.pi, 0)
P(V(7, 0.7, 4), n * CF(0, 11.3, 8.2), WATER, nil, NS) fall(n * CF(0, 11.5, 9.7), 7.6, 9.6) foam(n * CF(0, 2.2, 10.9), 9, 6)
-- ripples in the pool, water lilies
for _, r in { 30, 38 } do for i = 0, 11 do P(V(3.6, 0.06, 0.4), CF(0, 2.08, 0) * A(0, i / 12 * 2 * math.pi + r, 0) * CF(0, 0, r / 2), rgb(190, 232, 255), nil, { CastShadow = false, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 0.35 }) end end
for i, a in { 0.7, 2.3, 3.9, 5.4 } do
	local q = CF(math.cos(a) * 18.6, 2.15, math.sin(a) * 18.6) * A(0, i, 0)
	P(V(0.25, 4, 4), q * UP, rgb(82, 180, 84), nil, K.NCYL) P(V(1.5, 1, 1.5), q * CF(0.4, 0.6, 0), rgb(255, 160, 205), nil, NS) P(V(0.8, 0.5, 0.8), q * CF(0.4, 1.2, 0), rgb(255, 226, 120), nil, NS)
end
-- plants on the rock: one small tree on top, bushes, flowers, vines
K.tree(rnd, CF(-3.4, 28, -4.4), 0.62) K.tree(rnd, CF(9.6, 9.3, -8), 0.5) K.tree(rnd, CF(-9, 8, -8.4), 0.42)
for i, c in { { 4.4, 28.4, 1.6 }, { -4.2, 28.4, 2.2 }, { -9, 7, 8.8 }, { 9, 6, 9 }, { 6.8, 16, 5.4 }, { -6.8, 15.2, 5.6 }, { -7, 17, -5.4 }, { 7, 19, -5 } } do
	P(V(2.8, 1.8, 2.8), CF(c[1], c[2], c[3]) * A(0, i, 0), rgb(76, 164, 60):Lerp(rgb(130, 206, 80), rnd:NextNumber()), M.Grass, NS)
	for k = 1, 2 do P(V(0.9, 0.7, 0.9), CF(c[1] + (k - 1.5) * 1.6, c[2] + 1, c[3] + 0.5) * A(0, k, 0), K.FLOWERS[(i + k) % 5 + 1], nil, NS) end
end
for _, c in { { -9.7, 11, 3, 5 }, { 9.7, 11, -4, 6 }, { -9.7, 11, -4, 4 }, { 5.6, 27, -2, 5 }, { -5.6, 27, 1, 6 } } do P(V(0.5, c[4], 1.6), CF(c[1], c[2] - c[4] / 2 + 0.6, c[3]), rgb(82, 168, 62), M.Grass, NS) end
return "ok " .. #W:GetDescendants()
