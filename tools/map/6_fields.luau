-- MAP: 6_fields
-- datamodel: Edit. World v3, step 6: fields with cover to fight around, the four corners, the Wilds forest and the hills. Safe to run again.
local map = workspace.NightgardenMap
local art = map.Art
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M, CS = Enum.Material, game:GetService("CollectionService")
local rnd = Random.new(29)
local cur
local function grp(name)
	local old = art:FindFirstChild(name) if old then old:Destroy() end
	local m = Instance.new("Model") m.Name = name m.Parent = art cur = m return m
end
local function P(size, cf, col, mat, opt)
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.CFrame, p.Color, p.Material = true, size, cf, col, mat or M.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if opt then for k, v in opt do p[k] = v end end
	p.Parent = cur return p
end
local NS = { CastShadow = false, CanCollide = false, CanQuery = false, CanTouch = false }
local SOFT = { CanCollide = false, CanQuery = false }
local CYL = { Shape = Enum.PartType.Cylinder }
local UP = A(0, 0, math.pi / 2)
for _, lot in map.CropFarmDistrict:GetChildren() do for _, b in lot.Beds:GetChildren() do if b:IsA("BasePart") then b.Color = rgb(156, 102, 62) end end end
local function tree(x, z, s, dark)
	local b = CF(x, 0.3, z) * A(0, rnd:NextNumber(0, 3), 0)
	P(V(2.6, 10, 2.6) * s, b * CF(0, 5 * s, 0), rgb(120, 82, 54), M.Wood)
	local c = if dark then rgb(48, 122, 66):Lerp(rgb(84, 156, 66), rnd:NextNumber()) else rgb(80, 158, 60):Lerp(rgb(136, 192, 68), rnd:NextNumber())
	for i, l in { { 8.5, 11, 3.6 }, { 11.8, 8.8, 3.6 }, { 15.2, 5.4, 4 } } do P(V(l[2], l[3], l[2]) * s, b * CF(0, l[1] * s, 0) * A(0, i * 0.5, 0), c:Lerp(rgb(190, 226, 100), i * 0.08), M.Grass, { CanCollide = false, CanQuery = false, CastShadow = i < 3 }) end
end
local function pine(x, z, s)
	local b = CF(x, 0.3, z) * A(0, rnd:NextNumber(0, 3), 0)
	P(V(2.2, 8, 2.2) * s, b * CF(0, 4 * s, 0), rgb(104, 72, 50), M.Wood)
	local c = rgb(40, 112, 74):Lerp(rgb(66, 142, 78), rnd:NextNumber())
	for i = 0, 3 do local w = 11 - i * 2.7 P(V(w, 3.6, w) * s, b * CF(0, (7 + i * 3.9) * s, 0) * A(0, i * 0.78, 0), c:Lerp(rgb(150, 210, 110), i * 0.07), M.Grass, { CanCollide = false, CanQuery = false, CastShadow = i < 2 }) end
end
local function rock(x, z, s) for k = 1, 3 do local q = s * rnd:NextNumber(0.7, 1.1) P(V(q * 1.3, q, q), CF(x + (k - 2) * s * 0.75, 0.3 + q * 0.3, z + (k % 2) * s * 0.4) * A(rnd:NextNumber(-0.25, 0.25), rnd:NextNumber(0, 3), rnd:NextNumber(-0.25, 0.25)), rgb(184, 180, 170):Lerp(rgb(142, 140, 138), rnd:NextNumber()), M.Slate) end end
local function hay(x, z, r) local b = CF(x, 0.3, z) * A(0, r, 0) for _, q in { { -3.1, 2, 0 }, { 3.1, 2, 0 }, { 0, 5.8, 0 } } do P(V(5.8, 3.9, 4), b * CF(q[1], q[2], q[3]), rgb(244, 204, 98)) for _, t in { -1.5, 1.5 } do P(V(0.5, 4, 4.1), b * CF(q[1] + t, q[2], q[3]), rgb(206, 120, 62), nil, NS) end end end
local function log(x, z, r) local b = CF(x, 2.2, z) * A(0, r, 0) P(V(15, 4, 4), b, rgb(136, 92, 60), M.Wood, CYL) for _, s in { -1, 1 } do P(V(0.3, 3.4, 3.4), b * CF(s * 7.45, 0, 0), rgb(226, 188, 130), nil, { Shape = Enum.PartType.Cylinder, CastShadow = false }) end P(V(5, 0.8, 2.4), b * CF(1, 2, 0), rgb(110, 190, 80), M.Grass, NS) end
local function crates(x, z, r) local b = CF(x, 0.3, z) * A(0, r, 0) for _, q in { { -2.5, 2.4, 0 }, { 2.6, 2.4, 0.6 }, { 0, 7, 0.2 } } do P(V(4.8, 4.6, 4.8), b * CF(q[1], q[2], q[3]) * A(0, q[3], 0), rgb(176, 124, 78), M.WoodPlanks) P(V(5, 0.7, 5), b * CF(q[1], q[2], q[3]) * A(0, q[3], 0), rgb(110, 72, 46), nil, NS) end end
local COVER = { rock, hay, log, crates }
local function put(kind, x, z) if kind == 1 then rock(x, z, rnd:NextNumber(4, 6.5)) else COVER[kind](x, z, rnd:NextNumber(0, 3)) end end
-- fields: x or z between 250 and 348, never on the four cross roads. East has the training yard: left empty at z 40 to 170
grp("Fields")
local spots = {}
local function far(x, z, d) for _, s in spots do if (s[1] - x) ^ 2 + (s[2] - z) ^ 2 < d * d then return false end end return true end
local n, k = 0, 0
for _ = 1, 1500 do
	if n >= 150 then break end
	local side, along, deep = rnd:NextInteger(0, 3), rnd:NextNumber(-346, 346), rnd:NextNumber(252, 346)
	local x, z = if side == 0 then along elseif side == 2 then along elseif side == 1 then deep else -deep, if side == 0 then -deep elseif side == 2 then deep else along
	local onRoad = math.abs(along) < 20
	local yard = side == 1 and z > 30 and z < 178
	if not onRoad and not yard and far(x, z, 21) then
		n += 1 k += 1 table.insert(spots, { x, z })
		if k % 2 == 0 then tree(x, z, rnd:NextNumber(1.1, 2)) else put(k // 2 % 4 + 1, x, z) end
	end
end
-- corners: little groves with a ruin in the middle
for _, c in { { 1, -1 }, { -1, -1 }, { 1, 1 }, { -1, 1 } } do
	local cx, cz = c[1] * 462, c[2] * 462
	for i = 0, 7 do local a = i / 8 * 2 * math.pi local h = if i % 3 == 0 then 6 else rnd:NextNumber(11, 17) local q = CF(cx + math.cos(a) * 20, 0.3, cz + math.sin(a) * 20) P(V(4, h, 4), q * CF(0, h / 2, 0), rgb(236, 226, 204), M.Slate) P(V(5.4, 1.4, 5.4), q * CF(0, 0.7, 0), rgb(184, 176, 160), M.Slate) if h > 7 then P(V(5.4, 1.4, 5.4), q * CF(0, h, 0), rgb(184, 176, 160), M.Slate) end end
	P(V(1, 50, 50), CF(cx, 0.1, cz) * UP, rgb(214, 202, 178), M.Slate, CYL) P(V(2.4, 14, 14), CF(cx, 1.4, cz) * UP, rgb(236, 226, 204), M.Slate, CYL)
	for i = 1, 60 do local x, z = cx + rnd:NextNumber(-84, 84), cz + rnd:NextNumber(-84, 84) if (x - cx) ^ 2 + (z - cz) ^ 2 > 34 ^ 2 and far(x, z, 19) and #spots < 260 then table.insert(spots, { x, z }) if i % 3 == 0 then put(rnd:NextInteger(1, 3), x, z) else tree(x, z, rnd:NextNumber(1.2, 2.2)) end end end
	task.wait()
end
-- the Wilds: a dark forest with cover, between 562 and 628
grp("Wilds")
local w = {}
for i = 1, 1200 do
	if #w >= 170 then break end
	local side, along, deep = rnd:NextInteger(0, 3), rnd:NextNumber(-622, 622), rnd:NextNumber(566, 622)
	local x, z = if side == 1 then deep elseif side == 3 then -deep else along, if side == 0 then -deep elseif side == 2 then deep else along
	local ok = true for _, s in w do if (s[1] - x) ^ 2 + (s[2] - z) ^ 2 < 19 ^ 2 then ok = false break end end
	if ok then table.insert(w, { x, z }) if i % 4 == 0 then put(if i % 8 == 0 then 1 else 3, x, z) else pine(x, z, rnd:NextNumber(1.2, 2.3)) end end
end
-- hills all around, outside the invisible wall
grp("Hills")
for side = 0, 3 do for i = -9, 9 do
	local q = A(0, side * math.pi / 2, 0) * CF(i * 74 + rnd:NextNumber(-8, 8), 0, 676 + rnd:NextNumber(-6, 14))
	local h, wd, c = rnd:NextNumber(26, 62), rnd:NextNumber(84, 120), rgb(96, 164, 74):Lerp(rgb(140, 184, 96), rnd:NextNumber())
	for t = 0, 2 do P(V(wd * (1 - t * 0.27), h * 0.5, wd * (1 - t * 0.27)), q * CF(0, h * (0.2 + t * 0.4), t * 6) * A(0, rnd:NextNumber(0, 0.6), 0), c:Lerp(rgb(196, 220, 140), t * 0.12), M.Grass, { CanCollide = false, CanQuery = false, CastShadow = false }) end
end end
-- signposts where the cross roads meet the ring road
grp("Signposts")
for k2, name in { [0] = "NORTH FARMS", [1] = "EAST FARMS", [2] = "SOUTH FARMS", [3] = "WEST FARMS" } do
	local q = CF(0, 0.3, 0) * A(0, -k2 * math.pi / 2, 0) * CF(17, 0, -248)
	P(V(1.2, 10, 1.2), q * CF(0, 5, 0), rgb(98, 62, 40), M.Wood) P(V(1.9, 0.7, 1.9), q * CF(0, 10.2, 0), rgb(238, 178, 58))
	local b = P(V(12, 3.4, 0.7), q * CF(0, 7.6, 0.8), rgb(150, 100, 62), M.WoodPlanks)
	local g = Instance.new("SurfaceGui") g.Face = Enum.NormalId.Back g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.PixelsPerStud = 30 g.LightInfluence = 0 g.MaxDistance = 260 g.Parent = b
	local l = Instance.new("TextLabel") l.Size = UDim2.fromScale(1, 1) l.BackgroundTransparency = 1 l.Text = name l.TextSize = 44 l.TextColor3 = rgb(255, 250, 236) l.FontFace = Font.new("rbxasset://fonts/families/BuilderExtended.json", Enum.FontWeight.ExtraBold) l.Parent = g
	local st = Instance.new("UIStroke") st.Thickness = 4 st.Color = rgb(40, 24, 22) st.Parent = l
end
return "ok parts " .. #map:GetDescendants() .. " fields " .. n .. " wilds " .. #w
