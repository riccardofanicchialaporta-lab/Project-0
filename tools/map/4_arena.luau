-- MAP: 4_arena
-- datamodel: Edit. World v3, step 4: the Arena as a small stadium around the two courts. Safe to run again.
local map = workspace.NightgardenMap
local art = map.Art
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M, CS = Enum.Material, game:GetService("CollectionService")
local rnd = Random.new(5)
local old = art:FindFirstChild("Arena") if old then old:Destroy() end
local root = Instance.new("Model") root.Name = "Arena" root.Parent = art
local cur = root
local function P(size, cf, col, mat, opt)
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.CFrame, p.Color, p.Material = true, size, cf, col, mat or M.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if opt then for k, v in opt do p[k] = v end end
	p.Parent = cur return p
end
local NS = { CastShadow = false, CanCollide = false, CanQuery = false, CanTouch = false }
local CREAM, RED, GOLD, STONE, DARK, WOOD = rgb(255, 242, 216), rgb(228, 72, 66), rgb(255, 196, 64), rgb(176, 168, 156), rgb(98, 62, 40), rgb(150, 100, 62)
local FLAGS = { rgb(228, 72, 66), rgb(255, 196, 64), rgb(64, 150, 240), rgb(96, 200, 90), rgb(168, 98, 240) }
-- inside floor and the lines of both courts
P(V(42, 0.6, 226), CF(121, 0.25, 50), rgb(206, 192, 170), M.Slate, { CastShadow = false })
for _, z in { 0, 100 } do
	for _, s in { -1, 1 } do P(V(68, 0.12, 0.7), CF(178, 0.63, z + s * 34), CREAM, nil, NS) P(V(0.7, 0.12, 68), CF(178 + s * 34, 0.63, z), CREAM, nil, NS) end
	for i = 0, 23 do local a = i / 24 * 2 * math.pi P(V(2.4, 0.12, 0.6), CF(178, 0.63, z) * A(0, a, 0) * CF(0, 0, 9), CREAM, nil, NS) end
	P(V(68, 0.12, 0.5), CF(178, 0.63, z), CREAM, nil, NS)
end
-- seats: three steps you can stand on
local function seats(cf, long)
	for i = 0, 2 do
		P(V(long, 2.2 + i * 2.2, 4.4), cf * CF(0, 1.1 + i * 1.1 + 0.3, i * 4.4), if i % 2 == 0 then CREAM else RED:Lerp(CREAM, 0.12), nil)
		P(V(long, 0.3, 4.6), cf * CF(0, 2.35 + i * 2.2 + 0.3, i * 4.4), if i % 2 == 0 then RED else CREAM, nil, { CastShadow = false })
	end
end
seats(CF(178, 0, -53.5) * A(0, math.pi, 0), 72) seats(CF(178, 0, 153.5), 72)
for _, q in { { -30, 38 }, { 50, 60 }, { 126, 46 } } do seats(CF(138.8, 0, q[1]) * A(0, -math.pi / 2, 0), q[2]) end
-- walls with pillars and battlements
local function wall(a, b, h)
	local mid, len = (a + b) / 2, (a - b).Magnitude
	local cf = CFrame.lookAt(V(mid.X, 0, mid.Z), V(b.X, 0, b.Z)) * A(0, math.pi / 2, 0)
	P(V(len, h, 2.4), cf * CF(0, h / 2, 0), CREAM) P(V(len, 2.4, 2.8), cf * CF(0, 1.2, 0), STONE, M.Slate) P(V(len, 1.6, 2.8), cf * CF(0, h * 0.62, 0), RED) P(V(len, 1, 3.2), cf * CF(0, h, 0), GOLD)
	local n = math.max(1, math.floor(len / 22))
	for i = 0, n do local x = -len / 2 + len * i / n P(V(3.4, h + 1.6, 3.8), cf * CF(x, (h + 1.6) / 2, 0), RED:Lerp(CREAM, 0.08)) P(V(4.4, 1.2, 4.8), cf * CF(x, h + 1.8, 0), GOLD) end
	for i = 0, math.floor(len / 5.5) - 1 do P(V(2.6, 2, 2), cf * CF(-len / 2 + 2.75 + i * 5.5, h + 1.4, 0), CREAM) end
end
wall(V(100, 0, -66), V(100, 0, -17), 15) wall(V(100, 0, 17), V(100, 0, 168), 15) wall(V(100, 0, -66), V(219, 0, -66), 15) wall(V(100, 0, 168), V(219, 0, 168), 15) wall(V(219, 0, -66), V(219, 0, 168), 15)
-- the gate, open to the plaza
for _, s in { -1, 1 } do
	local t = CF(100, 0, s * 15.5)
	P(V(8, 27, 8), t * CF(0, 13.5, 0), CREAM) P(V(9.4, 3, 9.4), t * CF(0, 1.5, 0), STONE, M.Slate) P(V(9, 2, 9), t * CF(0, 19, 0), RED) P(V(10, 1.4, 10), t * CF(0, 27.4, 0), GOLD)
	for i = 0, 3 do P(V(9 - i * 2.4, 2.4, 9 - i * 2.4), t * CF(0, 29.2 + i * 2.3, 0), RED:Lerp(rgb(255, 140, 110), i * 0.2)) end
	P(V(1.6, 4, 1.6), t * CF(0, 40, 0), GOLD) P(V(0.4, 9, 4.4), t * CF(-4.3, 11.5, 0), FLAGS[if s < 0 then 3 else 5], M.Fabric, NS) P(V(0.5, 1.2, 4.4), t * CF(-4.3, 7.2, 0), GOLD, nil, NS)
end
P(V(5, 6.4, 25), CF(100, 21.6, 0), RED) P(V(5.8, 1.1, 25), CF(100, 25.2, 0), GOLD) P(V(5.8, 1.1, 25), CF(100, 18, 0), GOLD)
for _, s in { -1, 1 } do
	local b = P(V(0.4, 5.4, 22), CF(100 + s * 2.8, 21.6, 0), rgb(58, 34, 44))
	local g = Instance.new("SurfaceGui") g.Face = if s < 0 then Enum.NormalId.Left else Enum.NormalId.Right g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.PixelsPerStud = 30 g.LightInfluence = 0 g.MaxDistance = 500 g.Parent = b
	local l = Instance.new("TextLabel") l.Size = UDim2.fromScale(1, 1) l.BackgroundTransparency = 1 l.Text = "ARENA" l.TextSize = 128 l.TextColor3 = rgb(255, 220, 110) l.FontFace = Font.new("rbxasset://fonts/families/BuilderExtended.json", Enum.FontWeight.ExtraBold) l.Parent = g
	local st = Instance.new("UIStroke") st.Thickness = 7 st.Color = rgb(28, 14, 22) st.LineJoinMode = Enum.LineJoinMode.Round st.Parent = l
	-- crossed swords above the sign
	for _, k in { -1, 1 } do local q = CF(100 + s * 1.6, 31.5, 0) * A(k * 0.75, 0, 0) P(V(0.7, 12, 1.5), q * CF(0, 1.5, 0), rgb(214, 226, 240), nil, NS) P(V(0.9, 1, 4.4), q * CF(0, -4.6, 0), GOLD, nil, NS) P(V(0.8, 3, 1), q * CF(0, -6.4, 0), DARK, nil, NS) end
end
-- carpet from the plaza's way to the courts
P(V(46, 0.14, 12), CF(119, 0.62, 0), RED, M.Fabric, NS) for _, s in { -1, 1 } do P(V(46, 0.16, 0.8), CF(119, 0.63, s * 6), GOLD, nil, NS) end
-- waving flags on the walls
local i = 0
local function flag(x, z, ry)
	i += 1
	local q = CF(x, 16, z) * A(0, ry, 0)
	P(V(0.7, 15, 0.7), q * CF(0, 7.5, 0), DARK, M.Wood, NS) P(V(1.2, 1.2, 1.2), q * CF(0, 15.4, 0), GOLD, nil, NS)
	local m = Instance.new("Model") m.Name = "Flag" .. i m.Parent = root cur = m
	for k = 0, 3 do P(V(2.3, 5 - k * 0.5, 0.25), q * CF(1.5 + k * 2.2, 12, 0), FLAGS[i % 5 + 1], M.Fabric, NS).Name = "Cloth" .. k end
	m.WorldPivot = q m:SetAttribute("Wave", i) CS:AddTag(m, "NG_Motion") cur = root
end
for z = 34, 150, 29 do flag(100, z, math.pi / 2) flag(219, z, -math.pi / 2) end for x = 124, 200, 38 do flag(x, -66, 0) flag(x, 168, math.pi) end flag(100, -42, math.pi / 2) flag(219, -30, -math.pi / 2)
-- lamps and barrels inside
for _, z in { -58, -20, 20, 80, 160 } do P(V(3.4, 4.4, 3.4), CF(106, 2.6, z), WOOD, M.WoodPlanks, { Shape = Enum.PartType.Block }) P(V(3.8, 0.5, 3.8), CF(106, 3.8, z), DARK) P(V(3.8, 0.5, 3.8), CF(106, 1.4, z), DARK) end
for _, q in { { 112, -60 }, { 112, 162 }, { 134, -60 }, { 134, 162 } } do P(V(1, 12, 1), CF(q[1], 6, q[2]), DARK, M.Wood) P(V(2.4, 2.4, 2.4), CF(q[1], 13, q[2]), rgb(255, 232, 160), M.Neon, NS) P(V(3.2, 0.7, 3.2), CF(q[1], 14.5, q[2]), RED) end
-- south of the stadium: grass again
P(V(144, 0.3, 50), CF(148, 0.3, 195.5), rgb(86, 152, 62), M.Grass, { CastShadow = false })
return "ok " .. #root:GetDescendants()
