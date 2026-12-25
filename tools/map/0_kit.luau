-- MAP: 0_kit
-- datamodel: Edit. World v4 (user, 2026-12-24): small helpers for the map scripts. Run it first, then 1 to 9 in order (9_smooth always last).
local K = {}
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M, CS = Enum.Material, game:GetService("CollectionService")
K.map = workspace.NightgardenMap
K.cur = nil
K.NS = { CastShadow = false, CanCollide = false, CanQuery = false, CanTouch = false }
K.CYL = { Shape = Enum.PartType.Cylinder }
K.NCYL = { Shape = Enum.PartType.Cylinder, CastShadow = false, CanCollide = false, CanQuery = false, CanTouch = false }
K.UP = A(0, 0, math.pi / 2)
K.WOOD, K.DARK, K.STONE, K.GOLD, K.CREAM = rgb(142, 94, 58), rgb(88, 56, 36), rgb(168, 162, 150), rgb(238, 178, 58), rgb(255, 242, 216)
function K.grp(name, parent)
	parent = parent or K.map.Art
	local old = parent:FindFirstChild(name) if old then old:Destroy() end
	local m = Instance.new("Model") m.Name = name m.Parent = parent K.cur = m return m
end
function K.P(size, cf, col, mat, opt)
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.CFrame, p.Color, p.Material = true, size, cf, col, mat or M.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if opt then for k, v in opt do p[k] = v end end
	p.Parent = K.cur return p
end
-- words on one side of a part; edge: the dark outline in pixels
function K.words(part, s, size, col, face, edge)
	local fine = math.min(1, 100 / size) -- (100 is the biggest TextSize there is: bigger letters get fewer pixels)
	size *= fine
	edge = (edge or 5) * fine
	local g = Instance.new("SurfaceGui") g.Face = face or Enum.NormalId.Back g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.PixelsPerStud = 30 * fine g.LightInfluence = 0 g.MaxDistance = 500 g.Parent = part
	local l = Instance.new("TextLabel") l.Size = UDim2.fromScale(1, 1) l.BackgroundTransparency = 1 l.Text = s l.TextSize = size l.TextColor3 = col
	l.FontFace = Font.new("rbxasset://fonts/families/BuilderExtended.json", Enum.FontWeight.ExtraBold) l.Parent = g
	local st = Instance.new("UIStroke") st.Thickness = edge st.Color = rgb(28, 18, 22) st.LineJoinMode = Enum.LineJoinMode.Round st.Parent = l
	return l
end
function K.motion(model, pivot, attributes) -- moved by the client (WorldMotion)
	model.WorldPivot = pivot
	for k, v in attributes do model:SetAttribute(k, v) end
	CS:AddTag(model, "NG_Motion")
end
-- the way to the Arena runs north east: d studs from the middle of the map, u to the right of the way. Looks at the Arena.
function K.AF(d, u, y) return CF(0, y or 0, 0) * A(0, -math.pi / 4, 0) * CF(u or 0, 0, -d) end
-- a chunky tree of five parts
function K.tree(rnd, cf, s, a, b)
	local q = cf * A(0, rnd:NextNumber(0, 3), 0)
	K.P(V(2.6, 10, 2.6) * s, q * CF(0, 5 * s, 0), rgb(120, 82, 54), M.Wood)
	local c = (a or rgb(70, 150, 58)):Lerp(b or rgb(120, 182, 64), rnd:NextNumber())
	for i, l in { { 8.5, 11, 3.6 }, { 11.6, 9.4, 3.4 }, { 14.4, 6.6, 3.2 }, { 16.9, 3.6, 2.4 } } do
		K.P(V(l[2], l[3], l[2]) * s, q * CF(0, l[1] * s, 0) * A(0, i * 0.5, 0), c:Lerp(rgb(190, 226, 100), i * 0.08), M.Grass, { CanCollide = false, CanQuery = false, CastShadow = i < 3 })
	end
end
function K.lamp(q)
	K.P(V(0.9, 9, 0.9), q * CF(0, 4.5, 0), rgb(98, 62, 40), M.Wood) K.P(V(1.8, 0.7, 1.8), q * CF(0, 0.4, 0), rgb(150, 144, 134), M.Slate)
	K.P(V(2, 2, 2), q * CF(0, 10, 0), rgb(255, 232, 160), M.Neon, K.NS) K.P(V(2.8, 0.6, 2.8), q * CF(0, 11.3, 0), rgb(98, 62, 40)) K.P(V(1.4, 0.6, 1.4), q * CF(0, 11.9, 0), K.GOLD)
end
K.FLOWERS = { rgb(255, 110, 140), rgb(255, 214, 80), rgb(255, 255, 255), rgb(170, 120, 255), rgb(110, 190, 255) }
-- a long wooden box full of flowers
function K.bed(rnd, q, long)
	K.P(V(long, 1.5, 4), q * CF(0, 0.75, 0), K.WOOD, M.WoodPlanks) K.P(V(long - 0.8, 0.3, 3.2), q * CF(0, 1.55, 0), rgb(92, 160, 66), M.Grass, K.NS)
	local n = math.floor(long / 2)
	for i = 1, n do K.P(V(1.4, 1.2, 1.4), q * CF(-long / 2 + (i - 0.5) * long / n, 2.2 + i % 3 * 0.3, (i % 2 - 0.5) * 1.7) * A(0, i, 0), K.FLOWERS[i % #K.FLOWERS + 1], nil, K.NS) end
end
-- a pole with a waving flag
function K.flag(q, high, color, i, parent)
	K.P(V(0.7, high, 0.7), q * CF(0, high / 2, 0), K.DARK, M.Wood, K.NS) K.P(V(1.2, 1.2, 1.2), q * CF(0, high + 0.4, 0), K.GOLD, nil, K.NS)
	local back = K.cur
	local m = K.grp("Flag" .. i, parent)
	for k = 0, 3 do K.P(V(2.3, 5 - k * 0.5, 0.25), q * CF(1.5 + k * 2.2, high - 3, 0), color, M.Fabric, K.NS).Name = "Cloth" .. k end
	K.motion(m, q, { Wave = i })
	K.cur = back
end
_G.MK = K
return "ok"
