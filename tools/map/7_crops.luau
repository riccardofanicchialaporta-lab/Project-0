-- MAP: 7_crops
-- datamodel: Edit. World v3, step 7: ReplicatedStorage.FarmArt: the eight crops, each also in its five mutation looks (Emberroot_Golden, ...), joined into a few parts so a full farm stays light; the sprout and the wild land. Safe to run again.
local Geo, RS = game:GetService("GeometryService"), game:GetService("ReplicatedStorage")
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material local N = M.Neon local rnd = Random.new(31)
local old = RS:FindFirstChild("FarmArt") if old then old:Destroy() end
local art = Instance.new("Folder") art.Name = "FarmArt" art.Parent = RS
local work = Instance.new("Folder") work.Name = "NG_Work" work.Parent = workspace
local cur
local function P(size, cf, col, mat, opt) local p = Instance.new("Part") p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Size = size p.CFrame = cf p.Color = col p.Material = mat or M.SmoothPlastic p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth if opt then for k, v in opt do p[k] = v end end p.Parent = cur return p end
local function blade(cf, len, w, col) P(V(w, len * .6, .45), cf * CF(0, len * .3, 0), col) P(V(w * .62, len * .45, .4), cf * CF(0, len * .58, 0) * A(.32, 0, 0) * CF(0, len * .2, 0), col:Lerp(rgb(150, 190, 80), .3)) end
local C = {}
function C.Emberroot(b) for i, l in { { -.4, 2.2 }, { .9, 3.2 }, { 2.2, 4.3 }, { 3.5, 5.3 }, { 4.8, 5.9 }, { 6, 5.1 } } do P(V(l[2], 1.5, l[2]), b * CF(0, l[1] + .4, 0) * A(0, i * .3, 0), rgb(122, 34, 18):Lerp(rgb(214, 96, 30), i / 6), M.Slate) if i > 1 and i < 6 then for k = 0, 3 do P(V(l[2] * .5, .28, .2), b * CF(0, l[1] + 1.12, 0) * A(0, i * .3 + k * math.pi / 2, 0) * CF(0, 0, l[2] * .5 + .02), rgb(255, 120, 30), N) end end end for i = 1, 4 do P(V(.5, .5, 3), b * A(0, i * 1.6, 0) * CF(0, 1.2 + i * .9, 2.6 + i * .2) * A(.5, 0, 0), rgb(110, 40, 22), M.Slate) end for i = 1, 11 do blade(b * CF(0, 7, 0) * A(0, i / 11 * math.pi * 2, 0) * A(.28 + i % 3 * .28, 0, 0), 4.4 + i % 3 * 1.5, 1.15, i % 2 == 0 and rgb(40, 96, 46) or rgb(70, 132, 50)) end end
function C.Stormgourd(b) for k = 0, 7 do local q = b * A(0, k * math.pi / 4, 0) local c = k % 2 == 0 and rgb(24, 52, 104) or rgb(34, 72, 138) P(V(3.2, 3, 2.9), q * CF(2.6, 2.4, 0), c, M.Slate) P(V(2.6, 2, 2.5), q * CF(2.1, 4.5, 0), c:Lerp(rgb(80, 120, 190), .2), M.Slate) P(V(2.4, 1.2, 2.1), q * CF(1.7, .5, 0), c, M.Slate) for j = 1, 5 do P(V(.25, 1.35, .25), q * CF(j < 4 and 4.24 or 3.44, .6 + j * .92, 0) * A(j % 2 == 0 and .55 or -.55, 0, 0), rgb(80, 220, 255), N) end end P(V(1.3, 2.6, 1.3), b * CF(.3, 6.6, 0) * A(.2, 0, .3), rgb(92, 72, 44), M.Wood) for i = 1, 5 do blade(b * CF(0, 5.6, 0) * A(0, i * 1.25, 0) * A(1.2, 0, 0), 4.4, 2.2, rgb(44, 104, 62)) end end
function C.Thornberry(b) for i = 1, 13 do P(V(3.1, 2.8, 3.1), b * A(0, i * 2.4, 0) * CF(i < 4 and .8 or 2.4, 1.6 + (i % 4) * 1.35, 0) * A(0, i, 0), rgb(28, 72, 40):Lerp(rgb(58, 112, 48), rnd:NextNumber()), M.Grass) end for i = 1, 16 do local q = b * A(0, i * 2.4, 0) * CF(3.7 - math.max(0, i % 5 - 2) * .4, 1 + i % 5 * 1.3, 0) P(V(1.8, .6, .6), q * CF(.2, 0, 0) * A(0, 0, .45), rgb(214, 196, 160)) P(V(1.3, .32, .32), q * CF(1.4, .66, 0) * A(0, 0, .7), rgb(240, 228, 200)) end for i = 1, 12 do local q = b * A(0, i * 2.4 + 1.1, 0) * CF(3.9 - math.max(0, i % 4 - 2) * .5, 1.5 + i % 4 * 1.5, 0) * A(.3, .4, 0) P(V(1.8, 1.6, 1.8), q, rgb(196, 22, 64)) P(V(1.2, 2.1, 1.2), q * A(0, .7, 0), rgb(226, 44, 84)) P(V(.9, .35, .9), q * CF(0, 1.15, 0), rgb(80, 140, 56)) end end
function C.Duskgrain(b) for x = -1, 1 do for z = -1, 1 do local h = 6.2 + rnd:NextNumber(-.7, 1.2) local q = b * CF(x * 2.7 + rnd:NextNumber(-.4, .4), 0, z * 2.7 + rnd:NextNumber(-.4, .4)) * A(rnd:NextNumber(-.1, .1), rnd:NextNumber(0, 3), rnd:NextNumber(-.1, .1)) P(V(.45, h, .45), q * CF(0, h / 2, 0), rgb(176, 142, 66)) blade(q * CF(0, h * .3, 0) * A(.6, 0, 0), 2.6, .7, rgb(150, 150, 70)) for k = 0, 4 do P(V(1.35 - k * .16, .75, 1.35 - k * .16), q * CF(0, h + k * .72, 0) * A(0, k * .78, 0), rgb(104, 60, 150):Lerp(rgb(172, 118, 208), k / 4)) end P(V(.35, 1.1, .35), q * CF(0, h + 3.9, 0), rgb(236, 190, 96)) end end end
function C.Moonpepper(b) P(V(1.3, 7.4, 1.3), b * CF(0, 3.7, 0), rgb(92, 112, 60)) for i = 1, 6 do local q = b * CF(0, 3.4 + i * .75, 0) * A(0, i * 1.1, 0) P(V(3.4, .5, .5), q * CF(1.6, .3, 0) * A(0, 0, .25), rgb(92, 112, 60)) blade(q * CF(1.6, .7, 0) * A(1.2, .3, 0), 3, 1.9, i % 2 == 0 and rgb(70, 158, 92) or rgb(46, 122, 76)) for k = 0, 3 do P(V(1.35 - k * .27, .95, 1.35 - k * .27), q * CF(3.1, -.1 - k * .85, 0) * A(0, k * .5, 0), rgb(244, 240, 226):Lerp(rgb(176, 206, 238), k / 3)) end P(V(.8, .5, .8), q * CF(3.1, .65, 0), rgb(74, 150, 70)) end end
function C.Glassmelon(b) P(V(2.8, 2.8, 2.8), b * CF(0, 3.2, 0) * A(.6, .6, 0), rgb(255, 96, 120), N) for i = 0, 1 do P(V(6, 5.4, 6), b * CF(0, 3.2, 0) * A(0, i * math.pi / 4, 0), rgb(96, 224, 196), M.Glass, { Transparency = .5 }) end for k = 0, 7 do P(V(.5, 5.5, 1), b * A(0, k * math.pi / 4, 0) * CF(3.15, 3.2, 0), rgb(20, 120, 98), M.Slate) end P(V(2.6, .5, 2.6), b * CF(0, 6.1, 0), rgb(20, 120, 98), M.Slate) P(V(.9, 1.8, .9), b * CF(0, 7, 0) * A(0, 0, .4), rgb(96, 140, 62)) for i = 1, 3 do blade(b * CF(0, 6.3, 0) * A(0, i * 2.1, 0) * A(1.3, 0, 0), 4, 2.4, rgb(74, 170, 86)) end end
function C.Wyrmvine(b) P(V(1.5, 11, 1.5), b * CF(0, 5.5, 0), rgb(112, 76, 46), M.Wood) P(V(2.1, .6, 2.1), b * CF(0, 11.2, 0), rgb(84, 54, 32), M.Wood) for i = 0, 38 do local q = b * A(0, i * .42, 0) * CF(1.75, .6 + i * .25, 0) P(V(1.5, 1.25, 1.5), q, i % 2 == 0 and rgb(30, 96, 60) or rgb(47, 120, 66), M.Slate) if i % 3 == 0 then P(V(1.3, .35, .4), q * CF(.9, .4, 0) * A(0, 0, .6), rgb(240, 180, 58)) end if i % 8 == 4 then P(V(1.5, 2, 1.5), q * CF(1.4, -1.2, 0) * A(0, .5, 0), rgb(214, 52, 40)) P(V(.9, .7, .9), q * CF(1.4, -2.4, 0), rgb(255, 170, 60)) end end local h = b * A(0, 16.4, 0) * CF(1.7, 10.8, 0) P(V(2.6, 1.9, 3.2), h, rgb(38, 110, 64), M.Slate) P(V(1.8, 1.1, 1.8), h * CF(0, -.3, -2.2), rgb(56, 130, 72), M.Slate) for _, x in { -.9, .9 } do P(V(.6, .6, .6), h * CF(x, .6, -1.5), rgb(255, 216, 70), N) P(V(.4, 1.9, .4), h * CF(x, 1.5, .9) * A(.6, 0, 0), rgb(240, 180, 58)) end end
function C.Voidbloom(b) P(V(1.2, 7, 1.2), b * CF(0, 3.5, 0), rgb(52, 92, 62)) for i = 1, 3 do blade(b * CF(0, 1 + i * .9, 0) * A(0, i * 2.2, 0) * A(1, 0, 0), 4, 1.7, rgb(48, 116, 76)) end for r = 0, 1 do for i = 1, 8 do local q = b * CF(0, 7.2, 0) * A(0, i * math.pi / 4 + r * .39, 0) * A(1.15 - r * .55, 0, 0) blade(q, 5.4 - r * 1.4, 1.9, r == 0 and rgb(54, 32, 82) or rgb(90, 46, 134)) P(V(.28, 4.4 - r * 1.4, .1), q * CF(0, 2.6 - r * .6, .26), rgb(206, 96, 255), N) end end P(V(2, 2, 2), b * CF(0, 8.2, 0) * A(.7, .7, 0), rgb(255, 150, 255), N) end
local crops = {} for name in C do table.insert(crops, name) end table.sort(crops)
-- a young plant for the first part of the growing time
function C.Sprout(b) P(V(3, .7, 3), b * CF(0, .1, 0) * A(0, .5, 0), rgb(110, 72, 46), M.Ground) P(V(2.2, .6, 2.2), b * CF(0, .5, 0) * A(0, 1.1, 0), rgb(128, 86, 56), M.Ground) P(V(.4, 1.8, .4), b * CF(0, 1.4, 0), rgb(104, 172, 74)) for _, s in { 0, math.pi } do blade(b * CF(0, 2, 0) * A(0, s, 0) * A(.95, 0, 0), 2.4, 1.3, rgb(112, 200, 84)) end end
-- the land you do not own yet: high grass, bushes, stones, a stump and flowers on one bed (62 by 26)
function C.Wild(b)
	for i = 1, 74 do local x, z = rnd:NextNumber(-29, 29), rnd:NextNumber(-11.5, 11.5) for k = 1, 3 do local h = rnd:NextNumber(1.6, 3.8) P(V(.55, h, .55), b * CF(x + k * .6 - 1.2, h / 2 - .1, z + rnd:NextNumber(-.5, .5)) * A(rnd:NextNumber(-.25, .25), rnd:NextNumber(0, 1), rnd:NextNumber(-.25, .25)), rgb(96, 168, 66):Lerp(rgb(170, 206, 92), rnd:NextNumber())) end end
	for i = 1, 7 do local x, z, s = -26 + i * 6.6 + rnd:NextNumber(-2, 2), rnd:NextNumber(-8, 8), rnd:NextNumber(3, 5) for k = 0, 2 do P(V(s, s * .8, s), b * CF(x + k * s * .5 - s * .5, s * .35 + (k == 1 and s * .3 or 0), z) * A(0, k, 0), rgb(66, 140, 62):Lerp(rgb(104, 172, 72), rnd:NextNumber()), M.Grass) end end
	for i = 1, 5 do local s = rnd:NextNumber(1.8, 3.6) P(V(s * 1.3, s, s), b * CF(rnd:NextNumber(-27, 27), s * .3, rnd:NextNumber(-10, 10)) * A(.2, rnd:NextNumber(0, 3), .15), rgb(172, 168, 160), M.Slate) end
	local t = b * CF(16, 0, 4) P(V(4.4, 3, 4.4), t * CF(0, 1.3, 0) * A(0, .4, 0), rgb(120, 82, 54), M.Wood) P(V(3.8, .3, 3.8), t * CF(0, 2.9, 0) * A(0, .4, 0), rgb(226, 188, 130), M.Wood) for i = 0, 3 do P(V(3, 1.1, 1.1), t * A(0, i * 1.6, 0) * CF(2.8, .4, 0) * A(0, 0, -.3), rgb(110, 74, 48), M.Wood) end
	for i = 1, 16 do local x, z = rnd:NextNumber(-28, 28), rnd:NextNumber(-11, 11) P(V(.25, 2.6, .25), b * CF(x, 1.3, z), rgb(86, 150, 60)) P(V(1.2, .5, 1.2), b * CF(x, 2.7, z) * A(0, i, 0), ({ rgb(255, 214, 80), rgb(255, 130, 160), rgb(250, 250, 255), rgb(170, 130, 255) })[i % 4 + 1]) end
end
local base = { Emberroot = .72, Stormgourd = .78, Thornberry = .74, Duskgrain = .74, Moonpepper = .86, Glassmelon = .84, Wyrmvine = .9, Voidbloom = .92 }
-- the looks of the mutations: from dark to light, and the colour of what glows
local LOOKS = {
	Golden = { rgb(150, 82, 8), rgb(255, 190, 30), rgb(255, 238, 130), rgb(255, 250, 190), .16 },
	Electric = { rgb(16, 22, 74), rgb(30, 90, 214), rgb(120, 226, 255), rgb(190, 246, 255), .05 },
	Frozen = { rgb(54, 128, 196), rgb(140, 210, 246), rgb(244, 252, 255), rgb(210, 250, 255), .12 },
	Moonlit = { rgb(40, 34, 96), rgb(116, 112, 214), rgb(226, 226, 255), rgb(236, 230, 255), .1 },
	Rainbow = { nil, nil, nil, rgb(255, 255, 255), .08 },
}
local report, fails = {}, 0
local function build(name, look)
	local m = Instance.new("Model") m.Name = if look then name .. "_" .. look else name m.Parent = work cur = m C[name](CF(0, 200, 0))
	local L = look and LOOKS[look]
	if L then
		local lo, hi, y0, y1 = 1, 0, math.huge, -math.huge
		for _, p in m:GetChildren() do if p.Material ~= N then local l = p.Color.R * .35 + p.Color.G * .5 + p.Color.B * .15 lo, hi = math.min(lo, l), math.max(hi, l) end y0, y1 = math.min(y0, p.Position.Y), math.max(y1, p.Position.Y) end
		for _, p in m:GetChildren() do
			if p.Material == N then p.Color = L[4]
			else
				local t = math.clamp((p.Color.R * .35 + p.Color.G * .5 + p.Color.B * .15 - lo) / math.max(.01, hi - lo), 0, 1)
				if look == "Rainbow" then p.Color = Color3.fromHSV(((p.Position.Y - y0) / math.max(.1, y1 - y0) * .85 + math.atan2(p.Position.Z, p.Position.X) * .06) % 1, .72, .8 + t * .2)
				else p.Color = if t < .5 then L[1]:Lerp(L[2], t * 2) else L[2]:Lerp(L[3], t * 2 - 1) end
				if p.Material ~= M.Glass then p.Material = if look == "Frozen" then M.Glacier else M.SmoothPlastic end
			end
		end
	end
	local groups = {}
	for _, p in m:GetChildren() do local key = p.Material.Name .. (p.Transparency > 0 and "T" or "") groups[key] = groups[key] or {} table.insert(groups[key], p) end
	local n = 0
	for key, list in groups do
		n += 1
		if #list > 1 then
			local rest = table.clone(list) local first = table.remove(rest, 1)
			local ok, res = pcall(function() return Geo:UnionAsync(first, rest, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic, SplitApart = false }) end)
			if ok and res[1] then
				local u = res[1] u.Name = key u.UsePartColor = false u.Anchored = true u.CanCollide = false u.CanQuery = false u.CanTouch = false u.Material = first.Material u.Transparency = first.Transparency u.CastShadow = key ~= "Neon" and name ~= "Wild" u.Reflectance = if L and first.Material ~= N then L[5] else 0 u.Parent = m
				for _, p in list do p:Destroy() end
			else fails += 1 table.insert(report, m.Name .. key .. " " .. tostring(res)) end
		end
	end
	m.WorldPivot = CF(0, 200, 0)
	if base[name] then m:ScaleTo(base[name]) end
	m:SetAttribute("Base", base[name] or 1)
	m:PivotTo(CF())
	m.Parent = art
	table.insert(report, m.Name .. "=" .. n)
	task.wait()
end
build("Sprout") build("Wild")
for _, name in crops do build(name) for look in LOOKS do build(name, look) end end
work:Destroy()
return "ok " .. #art:GetChildren() .. " models, fails " .. fails .. " " .. table.concat(report, " ")
