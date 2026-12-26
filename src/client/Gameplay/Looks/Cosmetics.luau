--!nonstrict
-- Finish plan part 7: every look, built from blocks. The same builders make the world (CosmeticsWorld),
-- the hatch scene and the pictures in the shop, so a picture never promises more than you get.
-- Moving looks have Step(t, feet, speed): t seconds, feet = a CFrame on the ground, speed in studs a second.
-- Few parts, all anchored, no particles and no lights: cheap on a weak phone.
local Here = script.Parent
local PetLooks = require(Here:WaitForChild("PetLooks"))
local PetKit = require(Here:WaitForChild("PetKit"))

local M = {}
local rgb, V, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local MAT = Enum.Material
local SM, NEON, METAL, ICE, WOOD, SLATE = MAT.SmoothPlastic, MAT.Neon, MAT.Metal, MAT.Ice, MAT.Wood, MAT.Slate
local WHITE, GOLD = rgb(255, 255, 255), rgb(255, 200, 60)
local sin, cos, pi = math.sin, math.cos, math.pi

local function part(size: Vector3, cf: CFrame, color: Color3, mat: any?, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = true, false, false, false, true
	p.CastShadow = size.X * size.Y * size.Z > 4
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat or SM
	p.Parent = parent
	return p
end
M.Part = part

------------------------------------------------------------------------------------------
-- Trails: pieces that stay behind and shrink
------------------------------------------------------------------------------------------
-- ribbon: long blocks from the last place to this one, one for each lane; else: loose pieces that spin
local TRAILS = {
	LeafTrail = { n = 14, gap = 0.9, life = 0.95, size = V(0.85, 0.14, 0.5), colors = { rgb(110, 200, 70), rgb(170, 220, 80), rgb(70, 160, 70) }, mat = SM, rise = 1.4, swing = 0.9 },
	SparkTrail = { n = 16, gap = 0.7, life = 0.7, size = V(0.36, 0.36, 0.36), colors = { rgb(255, 214, 80), rgb(255, 246, 200), rgb(255, 170, 50) }, mat = NEON, rise = 2.2, swing = 0.5 },
	SunTrail = { n = 24, gap = 1.5, life = 0.6, ribbon = { { 0.7, rgb(255, 92, 110) }, { 1.35, rgb(255, 150, 60) }, { 2, rgb(255, 220, 96) } }, size = V(0.22, 0.5, 0), mat = NEON },
	CometTrail = { n = 24, gap = 1.5, life = 0.75, ribbon = { { 1.5, rgb(92, 150, 255), 1.7 }, { 1.5, rgb(214, 246, 255), 0.8 } }, size = V(0.5, 0.62, 0), mat = NEON, star = rgb(170, 236, 255) },
}
function M.Trail(id: string, parent: Instance, few: boolean?): any
	local def = TRAILS[id]
	local pieces, nextOne = {}, 0
	for i = 1, if few then def.n // 2 else def.n do
		pieces[i] = { p = part(V(0.1, 0.1, 0.1), CF(0, -500, 0), WHITE, def.mat, parent, nil), born = -9, seed = i * 1.7 }
		pieces[i].p.CastShadow = false
		pieces[i].p.Transparency = 1
	end
	local last: Vector3? = nil
	local side = 1
	local self = {}
	local function drop(t: number, cf: CFrame, size: Vector3, color: Color3, loose: boolean)
		nextOne = nextOne % #pieces + 1
		local x = pieces[nextOne]
		x.born, x.cf, x.size, x.loose = t, cf, size, loose
		x.p.Color, x.p.Transparency, x.p.Size, x.p.CFrame = color, 0, size, cf
	end
	function self.Step(t: number, feet: CFrame, speed: number)
		local at = feet.Position
		if not last or (at - last).Magnitude > 25 then
			last = at
		end
		local way = at - (last :: Vector3)
		if speed > 2.5 and way.Magnitude >= def.gap then
			side = -side
			if def.ribbon then
				local mid = CFrame.lookAt((last :: Vector3) + way / 2, at)
				for _, lane in ipairs(def.ribbon) do
					local wide = lane[3] or 1
					drop(t, mid * CF(0, lane[1], 0), V(def.size.X * wide, def.size.Y * wide, way.Magnitude + 0.15), lane[2], false)
				end
				if def.star and side > 0 then
					drop(t, mid * CF(sin(t * 9) * 1.1, 1.5 + cos(t * 7) * 0.9, 0), V(0.34, 0.34, 0.34), def.star, true)
				end
			else
				drop(t, feet * CF(side * 0.6 + sin(t * 13) * 0.4, 0.5 + (sin(t * 7) + 1) * 0.9, 0.6), def.size, def.colors[nextOne % #def.colors + 1], true)
			end
			last = at
		end
		for _, x in ipairs(pieces) do
			if x.born > 0 then
				local k = (t - x.born) / def.life
				if k >= 1 or k < 0 then
					x.born, x.p.Transparency = -9, 1
				elseif x.loose then
					local s = 1 - k * k
					x.p.Size = x.size * math.max(0.05, s)
					x.p.CFrame = x.cf * CF(sin(k * 5 + x.seed) * (def.swing or 0.6) * k, (def.rise or 1) * k, 0) * A(k * 5 + x.seed, k * 4, x.seed)
				else
					x.p.Size = V(x.size.X * (1 - k), x.size.Y * (1 - k) ^ 1.4 + 0.05, x.size.Z)
				end
			end
		end
	end
	return self
end

------------------------------------------------------------------------------------------
-- Steps
------------------------------------------------------------------------------------------
local AURAS = {}
function AURAS.FlowerSteps(parent: Instance, few: boolean?): any
	local list, nextOne, last, side = {}, 0, nil :: Vector3?, 1
	local petals = { rgb(255, 130, 180), rgb(255, 255, 255), rgb(255, 214, 90), rgb(170, 140, 255) }
	for i = 1, if few then 4 else 7 do
		local c = petals[i % #petals + 1]
		local f = { born = -9, a = part(V(0.1, 0.1, 0.1), CF(0, -500, 0), c, SM, parent), b = part(V(0.1, 0.1, 0.1), CF(0, -500, 0), c, SM, parent), c = part(V(0.1, 0.1, 0.1), CF(0, -500, 0), if c == petals[3] then rgb(255, 140, 60) else rgb(255, 210, 70), SM, parent) }
		for _, p in ipairs({ f.a, f.b, f.c }) do
			p.CastShadow, p.Transparency = false, 1
		end
		list[i] = f
	end
	return { Step = function(t: number, feet: CFrame, speed: number)
		local at = feet.Position
		if not last or (at - last).Magnitude > 25 then
			last = at
		end
		if speed > 2.5 and (at - (last :: Vector3)).Magnitude > 2.3 then
			last, side = at, -side
			nextOne = nextOne % #list + 1
			local f = list[nextOne]
			f.born, f.cf = t, feet * CF(side * 0.75, 0.12, 0.4) * A(0, t * 3, 0)
			f.a.Transparency, f.b.Transparency, f.c.Transparency = 0, 0, 0
		end
		for _, f in ipairs(list) do
			if f.born > 0 then
				local k = (t - f.born) / 1.9
				if k >= 1 or k < 0 then
					f.born = -9
					f.a.Transparency, f.b.Transparency, f.c.Transparency = 1, 1, 1
				else
					local s = math.min(1, k * 7) * (if k < 0.12 then 1.2 else 1) * math.min(1, (1 - k) * 4)
					s = math.max(0.05, s)
					f.a.Size, f.b.Size, f.c.Size = V(1.5, 0.16, 0.55) * s, V(0.55, 0.16, 1.5) * s, V(0.5, 0.34, 0.5) * s
					f.a.CFrame, f.b.CFrame, f.c.CFrame = f.cf, f.cf, f.cf * CF(0, 0.08, 0)
				end
			end
		end
	end }
end
function AURAS.Fireflies(parent: Instance, few: boolean?): any
	local list = {}
	for i = 1, if few then 4 else 8 do
		list[i] = part(V(0.24, 0.24, 0.24), CF(0, -500, 0), if i % 3 == 0 then rgb(190, 255, 120) else rgb(255, 236, 130), NEON, parent)
		list[i].CastShadow = false
	end
	return { Step = function(t: number, feet: CFrame)
		for i, p in ipairs(list) do
			local a = t * (0.5 + i % 3 * 0.16) * (if i % 2 == 0 then 1 else -1) + i * 2.4
			local r = 2.3 + sin(t * 0.7 + i) * 0.6
			p.CFrame = CF(feet.Position) * CF(cos(a) * r, 2.6 + sin(t * 1.1 + i * 1.9) * 1.9, sin(a) * r) * A(t, t + i, 0)
			p.Transparency = 0.15 + 0.55 * math.max(0, sin(t * 2 + i * 1.3))
		end
	end }
end
function AURAS.StormRing(parent: Instance, few: boolean?): any
	local ring, bolts = {}, {}
	local n = if few then 6 else 10
	for i = 1, n do
		ring[i] = part(V(0.42, 0.24, 1.3), CF(0, -500, 0), if i % 2 == 0 then rgb(70, 92, 190) else rgb(120, 156, 255), if i % 2 == 0 then SM else NEON, parent)
		ring[i].CastShadow = false
	end
	for i = 1, if few then 2 else 3 do
		bolts[i] = { part(V(0.24, 1, 0.24), CF(0, -500, 0), rgb(255, 232, 110), NEON, parent), part(V(0.24, 1, 0.24), CF(0, -500, 0), rgb(255, 232, 110), NEON, parent) }
	end
	return { Step = function(t: number, feet: CFrame)
		local base = CF(feet.Position)
		for i, p in ipairs(ring) do
			local a = i / n * 2 * pi + t * 1.3
			p.CFrame = base * CF(cos(a) * 2.7, 0.35 + sin(a * 2 + t * 2) * 0.12, sin(a) * 2.7) * A(0, -a, 0)
		end
		for i, b in ipairs(bolts) do
			local at = base * A(0, -t * 1.9 - i * 2 * pi / #bolts, 0) * CF(2.7, 0.95 + sin(t * 3 + i * 2) * 0.35, 0)
			b[1].CFrame = at * CF(0, 0.36, 0) * A(0.42, 0, 0)
			b[2].CFrame = at * CF(0, -0.42, -0.02) * A(0.42, 0, 0)
		end
	end }
end
function M.Aura(id: string, parent: Instance, few: boolean?): any
	return AURAS[id](parent, few)
end

------------------------------------------------------------------------------------------
-- Hatching: a show of about three seconds around a place. Step(k): seconds since it began.
------------------------------------------------------------------------------------------
M.ShowSeconds = 3.2
local SHOWS = {}
function SHOWS.GoldRain(parent: Instance, few: boolean?): any
	local list = {}
	for i = 1, if few then 14 else 30 do
		list[i] = part(V(0.8, 0.8, 0.2), CF(0, -500, 0), if i % 3 == 0 then rgb(255, 236, 150) else GOLD, if i % 2 == 0 then METAL else SM, parent)
		list[i].CastShadow = false
	end
	return function(k: number, at: CFrame)
		for i, p in ipairs(list) do
			local a, r = i * 2.4, 2.4 + (i * 7 % 10) * 0.42
			local mine = k - (i % 11) * 0.1
			local y = 13 - 5 * mine - 5 * mine * mine
			local floor = 0.3
			if y < floor then -- one small bounce
				local after = mine - 1.2
				y = floor + math.max(0, sin(math.clamp(after * 5, 0, pi))) * 0.9
			end
			local s = math.clamp((M.ShowSeconds - k) * 3, 0, 1)
			p.Transparency = if mine < 0 or s <= 0 then 1 else 0
			p.Size = V(0.8, 0.8, 0.2) * math.max(0.05, s)
			p.CFrame = at * CF(cos(a) * r, y, sin(a) * r) * A(k * 4 + i, k * 3 + i, 0)
		end
	end
end
function SHOWS.Fireworks(parent: Instance, few: boolean?): any
	local list = {}
	local colors = { { rgb(255, 92, 120), rgb(255, 200, 210) }, { rgb(90, 190, 255), rgb(220, 244, 255) }, { rgb(255, 214, 80), rgb(255, 246, 200) } }
	local each = if few then 6 else 12
	for shell = 1, 3 do
		for i = 1, each do
			local p = part(V(0.3, 0.3, 0.9), CF(0, -500, 0), colors[shell][i % 2 + 1], NEON, parent)
			p.CastShadow = false
			table.insert(list, { p = p, shell = shell, i = i })
		end
	end
	local spots = { V(-5, 9, -2), V(5, 10.5, -2), V(0, 13, -3) }
	return function(k: number, at: CFrame)
		for _, x in ipairs(list) do
			local mine = k - (x.shell - 1) * 0.55
			local spot = spots[x.shell]
			local up = math.clamp(mine / 0.4, 0, 1)
			local out = math.clamp((mine - 0.4) / 1.3, 0, 1)
			x.p.Transparency = if mine < 0 or out >= 1 or (out == 0 and x.i > 1) then 1 else 0
			if out == 0 then
				x.p.CFrame = at * CF(spot.X, spot.Y * up, spot.Z) * A(pi / 2, 0, 0)
			else
				local a = x.i / each * 2 * pi
				local tilt = (x.i % 3 - 1) * 0.5
				local r = 4.6 * (1 - (1 - out) ^ 3)
				local dir = V(cos(a) * cos(tilt), sin(a) * cos(tilt), sin(tilt))
				local pos = spot + dir * r - V(0, 2.4 * out * out, 0)
				x.p.CFrame = at * CFrame.lookAt(pos, pos + dir + V(0, 0.001, 0))
				x.p.Size = V(0.32, 0.32, 1) * math.max(0.05, 1 - out * out)
			end
		end
	end
end
function SHOWS.PetalStorm(parent: Instance, few: boolean?): any
	local list = {}
	local colors = { rgb(255, 156, 196), rgb(255, 226, 238), rgb(255, 118, 168) }
	for i = 1, if few then 14 else 30 do
		list[i] = part(V(0.9, 0.14, 0.55), CF(0, -500, 0), colors[i % 3 + 1], SM, parent)
		list[i].CastShadow = false
	end
	return function(k: number, at: CFrame)
		for i, p in ipairs(list) do
			local mine = k - i * 0.03
			local a = i * 0.7 + mine * 3.4
			local up = (mine * 3.6 + i * 0.37) % 11
			local r = 3.4 + sin(up * 0.5) * 1.6
			local s = math.clamp(mine * 3, 0, 1) * math.clamp((M.ShowSeconds - k) * 2.5, 0, 1)
			p.Transparency = if s <= 0 then 1 else 0
			p.Size = V(0.9, 0.14, 0.55) * math.max(0.05, s)
			p.CFrame = at * CF(cos(a) * r, up, sin(a) * r) * A(a, -a, mine * 3)
		end
	end
end
-- returns Step(k, at)
function M.Show(id: string, parent: Instance, few: boolean?): (number, CFrame) -> ()
	return SHOWS[id](parent, few)
end
function M.HasShow(id: any): boolean
	return type(id) == "string" and SHOWS[id] ~= nil
end

------------------------------------------------------------------------------------------
-- Pet wear: sits on the head (or under the chin) of any pet model from PetLooks and moves with it
------------------------------------------------------------------------------------------
local WEAR = {}
function WEAR.StrawHat(at: CFrame, w: number, _: number, add: any)
	add(V(w * 1.5, 0.45, w * 1.35), at * CF(0, 0.2, 0), rgb(236, 200, 110))
	add(V(w * 0.86, 0.5, w * 0.8), at * CF(0, 0.62, 0), rgb(200, 62, 56))
	add(V(w * 0.8, 1.2, w * 0.74), at * CF(0, 1.4, 0), rgb(246, 214, 128))
end
function WEAR.RoyalCrown(at: CFrame, w: number, _: number, add: any)
	local s = w * 0.7
	add(V(s, 0.75, s), at * CF(0, 0.35, 0), GOLD, METAL)
	for i = 0, 3 do
		local side = at * A(0, i * pi / 2, 0) * CF(0, 1, s / 2 - 0.3)
		add(V(s * 0.24, 1.3, 0.5), side, GOLD, METAL)
		add(V(0.55, 0.55, 0.55), side * CF(0, 0.85, 0) * A(0, 0, pi / 4), if i % 2 == 0 then rgb(255, 70, 110) else rgb(80, 180, 255), NEON)
	end
end
function WEAR.FlowerCrown(at: CFrame, w: number, _: number, add: any)
	local colors = { rgb(255, 140, 190), rgb(255, 255, 255), rgb(255, 210, 90) }
	for i = 0, 6 do
		local a = i / 7 * 2 * pi
		local spot = at * CF(sin(a) * w * 0.44, 0.3, cos(a) * w * 0.4) * A(0, a, 0)
		add(V(1.5, 0.9, 0.7), spot, colors[i % 3 + 1])
		add(V(0.55, 0.55, 0.9), spot, rgb(255, 176, 60))
		add(V(1.2, 0.4, 0.6), spot * CF(1.1, -0.2, 0), rgb(96, 180, 84))
	end
end
function WEAR.BowTie(_: CFrame, w: number, _d: number, add: any, chin: CFrame)
	local red, dark = rgb(236, 60, 84), rgb(176, 34, 60)
	for _, s in ipairs({ -1, 1 }) do
		add(V(w * 0.3, 1.5, 0.7), chin * CF(s * w * 0.2, 0, 0) * A(0, 0, s * 0.18), red)
		add(V(w * 0.1, 1.9, 0.8), chin * CF(s * w * 0.35, 0, 0) * A(0, 0, s * 0.18), red)
	end
	add(V(w * 0.14, 1, 1), chin * CF(0, 0, 0.05), dark)
end
-- model: a fresh pet model (not scaled for the world yet, or already: both work)
function M.Dress(model: Model, id: any)
	local make = WEAR[id]
	local head = model:FindFirstChild("Head")
	if not make or not head then
		return
	end
	local skull: BasePart? = nil
	local big = 0
	for _, p in ipairs(head:GetDescendants()) do -- the biggest block of the head is the skull
		if p:IsA("BasePart") then
			local v = p.Size.X * p.Size.Y * p.Size.Z
			if v > big then
				big, skull = v, p
			end
		end
	end
	if not skull then
		return
	end
	local s = skull.Size
	local k = model:GetScale() -- the builders above think in the pet kit's own size
	local lift = 0 -- fur on top of the skull (not ears or horns, they are much higher): sit on the fur
	for _, p in ipairs(head:GetDescendants()) do
		if p:IsA("BasePart") and p ~= skull then
			local rel = skull.CFrame:ToObjectSpace(p.CFrame)
			local half = (rel.RightVector * p.Size.X).Y
			local up = rel.Y + (math.abs(half) + math.abs(rel.UpVector.Y * p.Size.Y) + math.abs(rel.LookVector.Y * p.Size.Z)) / 2 - s.Y / 2
			if math.abs(rel.X) < s.X * 0.3 and up > lift and up < s.Y * 0.32 then
				lift = up
			end
		end
	end
	local top = skull.CFrame * CF(0, s.Y / 2 + lift * 0.85, 0)
	local chin = skull.CFrame * CF(0, -s.Y / 2 - 0.1 * k, s.Z / 2)
	make(top, s.X / k, s.Z / k, function(size: Vector3, cf: CFrame, color: Color3, mat: any?)
		-- places were given in kit studs around the top or the chin: bring them to this scale
		local from = if (cf.Position - chin.Position).Magnitude < (cf.Position - top.Position).Magnitude then chin else top
		local rel = from:ToObjectSpace(cf)
		local p = part(size * k, from * (CF(rel.Position * k) * rel.Rotation), color, mat, head)
		p.CastShadow = false
	end, chin)
end

------------------------------------------------------------------------------------------
-- The farm. at = a place on the grass, looking away from the gate (+Z goes into the farm).
------------------------------------------------------------------------------------------
M.Fences = {
	WhiteFence = { post = { rgb(250, 248, 240), WOOD }, rail = { rgb(236, 234, 228), WOOD }, cap = { rgb(108, 178, 232), SM } },
	GoldFence = { post = { rgb(84, 52, 40), WOOD }, rail = { rgb(116, 72, 50), WOOD }, cap = { rgb(255, 196, 56), METAL } },
	CrystalFence = { post = { rgb(120, 196, 236), ICE }, rail = { rgb(176, 226, 250), ICE }, cap = { rgb(84, 226, 255), SM } },
}
function M.Gate(id: string, parent: Instance, at: CFrame)
	if id ~= "FlowerGate" then
		return
	end
	local pink, white, gold, leaf, dark = rgb(255, 128, 176), rgb(255, 250, 246), rgb(255, 208, 84), rgb(92, 178, 78), rgb(62, 140, 66)
	local function flower(cf: CFrame, color: Color3, s: number)
		part(V(2.1, 0.8, 0.6) * s, cf, color, SM, parent)
		part(V(0.8, 2.1, 0.6) * s, cf, color, SM, parent)
		part(V(0.8, 0.8, 0.9) * s, cf, if color == gold then rgb(255, 136, 70) else gold, SM, parent)
	end
	for i = -6, 6 do -- along the beam
		local x = i * 2.3
		local y = 13.2 + (if i % 2 == 0 then 0.7 else -0.5)
		part(V(2.8, 1.8, 3.2), at * CF(x, 13.2 + sin(i * 2) * 0.3, 0) * A(0, i, 0.1 * (i % 3 - 1)), if i % 2 == 0 then leaf else dark, SM, parent)
		flower(at * CF(x, y, -1.9) * A(0, 0, i), ({ pink, white, gold })[i % 3 + 1], if i % 2 == 0 then 1 else 0.75)
		if i % 3 == 0 then -- vines that hang down
			part(V(0.6, 2.6, 0.6), at * CF(x + 0.8, 11, -1), dark, SM, parent)
			part(V(1, 0.9, 0.9), at * CF(x + 0.8, 9.6, -1), pink, SM, parent)
		end
	end
	for _, s in ipairs({ -1, 1 }) do -- round the two posts
		for i = 0, 4 do
			local a = i * 1.9
			local spot = at * CF(s * 12.3, 1.8 + i * 2.4, 0) * A(0, a, 0)
			part(V(3.6, 0.8, 3.6), spot * A(0.25, 0, 0.2), if i % 2 == 0 then leaf else dark, SM, parent)
			flower(at * CF(s * 12.3 + sin(a) * 1.4, 2.2 + i * 2.4, -1.9), ({ white, pink, gold })[i % 3 + 1], 0.62)
		end
	end
end
function M.Yard(id: string, parent: Instance, at: CFrame): ((number) -> ())?
	if id == "FoxStatue" then
		part(V(8, 1, 8), at * CF(0, 0.5, 0), rgb(176, 168, 156), SLATE, parent)
		part(V(6.4, 1.8, 6.4), at * CF(0, 1.9, 0), rgb(210, 202, 188), SLATE, parent)
		part(V(7, 0.6, 7), at * CF(0, 3.1, 0), GOLD, METAL, parent)
		local fox = PetLooks.Build("LanternFox", 1, "Gold")
		fox:ScaleTo(fox:GetScale() * 0.72)
		fox.Parent = parent
		PetKit.Pose(fox, at * CF(0, 3.4, 0) * A(0, pi, 0), 0, 0)
		return nil
	elseif id ~= "Fountain" then
		return nil
	end
	local stone, light, water = rgb(168, 164, 172), rgb(206, 202, 206), rgb(96, 190, 246)
	for i = 0, 1 do
		local cf = at * A(0, i * pi / 4, 0)
		part(V(9, 1.7, 9), cf * CF(0, 0.85, 0), if i == 0 then stone else light, SLATE, parent)
		part(V(7.6, 0.3, 7.6), cf * CF(0, 1.62 + i * 0.02, 0), water, SM, parent)
		part(V(3.8, 0.7, 3.8), cf * CF(0, 4.9, 0), light, SLATE, parent)
		part(V(3, 0.24, 3), cf * CF(0, 5.2 + i * 0.02, 0), water, SM, parent)
	end
	part(V(1.7, 4, 1.7), at * CF(0, 3, 0), stone, SLATE, parent)
	part(V(0.9, 1.6, 0.9), at * CF(0, 5.9, 0), light, SLATE, parent)
	local drops = {}
	for i = 1, 12 do
		drops[i] = part(V(0.42, 0.42, 0.42), at, if i % 2 == 0 then rgb(214, 242, 255) else rgb(140, 214, 255), SM, parent)
		drops[i].CastShadow = false
	end
	return function(t: number)
		for i, p in ipairs(drops) do
			local k = (t * 0.75 + i / 12 * 2.999) % 1
			local a = i * pi / 6
			local r = 0.3 + 3.1 * k
			p.CFrame = at * CF(cos(a) * r, 6.9 + 3.4 * k - 8.6 * k * k, sin(a) * r) * A(k * 6, a, 0)
		end
	end
end
function M.Guard(id: string, parent: Instance, at: CFrame)
	local wood = rgb(98, 62, 40)
	if id == "PumpkinGuard" then
		local orange, rib, glow = rgb(255, 140, 40), rgb(232, 110, 26), rgb(255, 236, 120)
		part(V(1, 5, 1), at * CF(0, 2.5, 0), wood, WOOD, parent)
		part(V(8.4, 0.9, 0.9), at * CF(0, 6.3, 0), wood, WOOD, parent)
		part(V(3.8, 4, 2.3), at * CF(0, 5.4, 0), rgb(78, 60, 128), SM, parent)
		for _, s in ipairs({ -1, 1 }) do
			part(V(2.3, 1.7, 1.7), at * CF(s * 2.9, 6.3, 0) * A(0, 0, s * -0.12), rgb(98, 78, 156), SM, parent)
			part(V(0.8, 1.5, 0.5), at * CF(s * 4.4, 6.1, 0) * A(0, 0, s * 0.5), rgb(240, 208, 110), SM, parent)
			part(V(0.95, 0.95, 0.3), at * CF(s * 0.95, 10, -2.02) * A(0, 0, pi / 4), glow, NEON, parent)
			part(V(1.1, 3.4, 3.7), at * CF(s * 1.6, 9.7, 0), rib, SM, parent)
		end
		part(V(3.8, 3.4, 3.8), at * CF(0, 9.7, 0), orange, SM, parent)
		part(V(3, 3.8, 3), at * CF(0, 9.7, 0), orange:Lerp(WHITE, 0.12), SM, parent)
		for i = -1, 1 do
			part(V(0.62, 0.55, 0.3), at * CF(i * 0.75, 8.75 + math.abs(i) * 0.25, -1.95), glow, NEON, parent)
		end
		part(V(0.8, 1.4, 0.8), at * CF(0.1, 12, 0) * A(0, 0, -0.2), rgb(96, 150, 62), SM, parent)
		part(V(1.7, 0.3, 1), at * CF(1, 11.7, 0) * A(0, 0.4, -0.2), rgb(112, 186, 76), SM, parent)
	elseif id == "KnightGuard" then
		local steel, dark, red = rgb(204, 214, 230), rgb(116, 126, 150), rgb(224, 54, 74)
		part(V(1, 4, 1), at * CF(0, 2, 0), wood, WOOD, parent)
		part(V(3.8, 3.4, 2.4), at * CF(0, 5.6, 0), steel, METAL, parent)
		part(V(3, 1.3, 2.2), at * CF(0, 3.5, 0), red, SM, parent)
		part(V(1.1, 3.5, 0.3), at * CF(0, 5.6, -1.25), red, SM, parent)
		part(V(2.7, 2.8, 2.7), at * CF(0, 8.8, 0), steel, METAL, parent)
		part(V(2.9, 0.5, 2.9), at * CF(0, 7.6, 0), GOLD, METAL, parent)
		part(V(2.2, 0.42, 0.3), at * CF(0, 9.1, -1.36), rgb(26, 24, 36), SM, parent)
		part(V(0.3, 1.7, 0.3), at * CF(0, 8.5, -1.4), GOLD, METAL, parent)
		for i = 0, 2 do
			part(V(0.7, 1.3 - i * 0.2, 1.2), at * CF(0, 10.6 - i * 0.3, -0.5 + i * 0.95) * A(0.3 * i, 0, 0), red, SM, parent)
		end
		for _, s in ipairs({ -1, 1 }) do
			part(V(1.8, 1.6, 2.2), at * CF(s * 2.6, 6.8, 0) * A(0, 0, s * -0.2), dark, METAL, parent)
			part(V(1.1, 2.4, 1.1), at * CF(s * 3, 5.1, -0.3), steel, METAL, parent)
		end
		part(V(3, 3.4, 0.5), at * CF(3.4, 4.6, -1.3), red, SM, parent)
		part(V(2.1, 0.6, 0.6), at * CF(3.4, 4.8, -1.4), GOLD, METAL, parent)
		part(V(0.6, 2.4, 0.6), at * CF(3.4, 4.7, -1.4), GOLD, METAL, parent)
		part(V(0.6, 6.4, 0.3), at * CF(-3.2, 6.4, -1.2), rgb(232, 240, 250), METAL, parent)
		part(V(2, 0.5, 0.6), at * CF(-3.2, 3.6, -1.2), GOLD, METAL, parent)
	end
end

------------------------------------------------------------------------------------------
-- Pictures
------------------------------------------------------------------------------------------
-- You: a copy of your own character that runs and stands with the game's own clips (user, 2026-12-26: no more blue block man)
local KEEP = { "BasePart", "Motor6D", "Weld", "WeldConstraint", "Attachment", "Accessory", "Clothing", "ShirtGraphic", "BodyColors", "CharacterMesh", "DataModelMesh", "Decal", "SurfaceAppearance", "WrapTarget", "WrapLayer", "Bone", "Humanoid", "Animator", "HumanoidDescription", "AnimationConstraint" }
local function you(parent: Instance): ((CFrame, number, boolean) -> ())?
	local me = game:GetService("Players").LocalPlayer
	local character = me and me.Character
	local body = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not body or body.Health <= 0 or not character:FindFirstChild("HumanoidRootPart") then
		return nil
	end
	local before = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = before
	for _, d in ipairs(copy:GetDescendants()) do
		local keep = false
		for _, class in ipairs(KEEP) do
			keep = keep or d:IsA(class)
		end
		if d:FindFirstAncestorWhichIsA("Tool") or d:IsA("Tool") or not keep then
			if not d:IsA("Folder") or #d:GetChildren() == 0 then
				d:Destroy()
			end
		elseif d:IsA("BasePart") then
			d.Anchored = d.Name == "HumanoidRootPart"
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			d.LocalTransparencyModifier = 0
		end
	end
	local human = copy:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = copy:FindFirstChild("HumanoidRootPart") :: BasePart
	if not human or not root then
		copy:Destroy()
		return nil
	end
	human.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	human.EvaluateStateMachine = false
	local high = if human.RigType == Enum.HumanoidRigType.R6 then 3 else human.HipHeight + root.Size.Y / 2
	local world = Instance.new("WorldModel")
	copy:PivotTo(CF())
	copy.Parent = world
	world.Parent = parent
	local animator = human:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = human
	local ids = game:GetService("ReplicatedStorage"):FindFirstChild("NightgardenAnimationIds")
	local tracks: { [string]: AnimationTrack } = {}
	for _, name in ipairs({ "Run", "Idle" }) do
		local id = ids and ids:GetAttribute(name)
		if type(id) == "string" and id ~= "" then
			local a = Instance.new("Animation")
			a.AnimationId = id
			local ok, track = pcall(animator.LoadAnimation, animator, a)
			if ok then
				track.Looped = true
				tracks[name] = track
			end
		end
	end
	local on = ""
	return function(feet: CFrame, _t: number, runs: boolean)
		local want = if runs then "Run" else "Idle"
		if on ~= want then
			on = want
			for name, track in pairs(tracks) do
				if name == want then
					track:Play(0.1)
				else
					track:Stop(0.1)
				end
			end
		end
		copy:PivotTo(feet * CF(0, high, 0))
	end
end

-- a small block farmer that runs on the spot or stands: only while your character is not there
local function farmer(parent: Instance): (CFrame, number, boolean) -> ()
	local mine = you(parent)
	if mine then
		return mine
	end
	local skin, shirt, trousers = rgb(255, 204, 158), rgb(70, 150, 236), rgb(62, 74, 120)
	local torso, head, hair = part(V(2, 2, 1), CF(), shirt, SM, parent), part(V(1.25, 1.25, 1.25), CF(), skin, SM, parent), part(V(1.4, 0.5, 1.4), CF(), rgb(110, 66, 40), SM, parent)
	local eyes = { part(V(0.18, 0.34, 0.1), CF(), rgb(30, 22, 30), SM, parent), part(V(0.18, 0.34, 0.1), CF(), rgb(30, 22, 30), SM, parent) }
	local arms = { part(V(0.95, 2, 0.95), CF(), skin, SM, parent), part(V(0.95, 2, 0.95), CF(), skin, SM, parent) }
	local legs = { part(V(0.95, 2, 0.95), CF(), trousers, SM, parent), part(V(0.95, 2, 0.95), CF(), trousers, SM, parent) }
	return function(feet: CFrame, t: number, runs: boolean)
		local swing = if runs then sin(t * 11) * 0.85 else sin(t * 2) * 0.05
		local body = feet * CF(0, if runs then math.abs(cos(t * 11)) * 0.2 else 0, 0) * A(if runs then -0.12 else 0, 0, 0)
		torso.CFrame = body * CF(0, 3, 0)
		head.CFrame = body * CF(0, 4.65, 0)
		hair.CFrame = body * CF(0, 5.3, 0.05)
		for i, s in ipairs({ -1, 1 }) do
			eyes[i].CFrame = body * CF(s * 0.28, 4.7, -0.63)
			arms[i].CFrame = body * CF(s * 1.48, 3.9, 0) * A(swing * s, 0, 0) * CF(0, -0.9, 0)
			legs[i].CFrame = body * CF(s * 0.5, 2, 0) * A(-swing * s, 0, 0) * CF(0, -1, 0)
		end
	end
end

local WEAR_PET = { StrawHat = "HoarderHamster", BowTie = "OracleCat", RoyalCrown = "LanternFox", FlowerCrown = "MoonbeamCow" }
-- frame: a ViewportFrame with a camera. Returns Step(t); it changes nothing else.
function M.Stage(frame: ViewportFrame, item: any): (number) -> ()
	local camera = frame.CurrentCamera :: Camera
	camera.FieldOfView = 30
	local from, to = V(0, 0, 1), V()
	local function look(newFrom: Vector3?, newTo: Vector3?)
		from, to = newFrom or from, newTo or to
		local size = frame.AbsoluteSize
		local shape = if size.Y > 1 then size.X / size.Y else 1 -- a narrow picture steps back
		camera.CFrame = CFrame.lookAt(to + (from - to) * math.clamp(1.05 / shape, 1, 1.9), to)
	end
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		look()
	end)
	local slot, id = item.slot, item.id
	if slot == "trail" or slot == "aura" then
		local pose = farmer(frame)
		local made = if slot == "trail" then M.Trail(id, frame) else M.Aura(id, frame)
		local runs = slot == "trail" or id == "FlowerSteps"
		local ahead = #id * 1.3 -- not everybody in the same place
		local r = if runs then 2.3 else 0
		look(V(0, if runs then 7 else 8, 15.5), V(0, 2.4, 0))
		return function(t: number)
			local w = if runs then 3.6 else 0
			local a = -t * w - ahead
			local feet = if runs then CF(cos(a) * r, 0, sin(a) * r) * A(0, -a, 0) else A(0, pi + sin(t * 0.6) * 0.5, 0)
			pose(feet, t, runs)
			made.Step(t, feet, w * r)
		end
	elseif slot == "title" then
		local pose = farmer(frame)
		look(V(0, 5.3, 13.6), V(0, 5, 0))
		return function(t: number)
			pose(A(0, pi + sin(t * 0.7) * 0.45, 0), t, false)
		end
	elseif slot == "hatch" then
		local pet = PetLooks.Build("DuskRabbit", 1)
		pet:ScaleTo(pet:GetScale() * 0.7)
		pet.Parent = frame
		local show = M.Show(id, frame)
		look(V(0, 8.5, 27), V(0, 7, 0))
		return function(t: number)
			local k = t % (M.ShowSeconds + 0.5)
			PetKit.Pose(pet, CF(), t, if k < 2 then 1 else 0.2)
			show(k, CF())
		end
	elseif slot == "pet" then
		local pet = PetLooks.Build(WEAR_PET[id] or "DuskRabbit", 1)
		M.Dress(pet, id)
		pet.Parent = frame
		look(V(9, 9.5, 23), V(0, 6.4, 0))
		return function(t: number)
			PetKit.Pose(pet, A(0, sin(t * 0.8) * 0.3, 0), t, 0.15)
		end
	elseif slot == "fence" then
		local c = M.Fences[id]
		local folder = Instance.new("Model")
		for i = -1, 1 do
			part(V(1.8, 5, 1.8), CF(i * 7, 2.5, 0), c.post[1], c.post[2], folder)
			part(V(2.3, 0.6, 2.3), CF(i * 7, 5.3, 0), c.cap[1], c.cap[2], folder)
		end
		part(V(16, 0.8, 0.8), CF(0, 1.8, 0), c.rail[1], c.rail[2], folder)
		part(V(16, 0.8, 0.8), CF(0, 3.8, 0), c.rail[1], c.rail[2], folder)
		part(V(20, 1, 8), CF(0, -0.5, 0), rgb(120, 200, 90), SM, folder)
		part(V(19, 1.4, 7), CF(0, -1.4, 0), rgb(134, 88, 56), SM, folder)
		folder.Parent = frame
		return function(t: number)
			local a = 0.5 + sin(t * 0.4) * 0.25
			look(V(sin(a) * 40, 17, cos(a) * 40), V(0, 1.6, 0))
		end
	end
	-- things of the farm turn slowly in front of you
	local step: ((number) -> ())? = nil
	local high, far = 5, 30
	if slot == "gate" then
		for _, s in ipairs({ -1, 1 }) do
			part(V(3, 15, 3), CF(s * 12.3, 7.5, 0), rgb(142, 94, 58), WOOD, frame)
			part(V(4, 0.9, 4), CF(s * 12.3, 15.4, 0), rgb(232, 84, 62), SM, frame)
		end
		part(V(31, 2, 2), CF(0, 13, 0), rgb(142, 94, 58), WOOD, frame)
		M.Gate(id, frame, CF())
		high, far = 8, 62
	elseif slot == "yard" then
		step = M.Yard(id, frame, CF())
		high, far = if id == "Fountain" then 3.6 else 5.4, 29
	else
		M.Guard(id, frame, CF())
		high, far = 6.4, 31
	end
	return function(t: number)
		local a = pi + sin(t * 0.5) * 0.5
		look(V(sin(a) * far, high + far * 0.22, cos(a) * far), V(0, high, 0))
		if step then
			step(t)
		end
	end
end

-- small still pictures of the season's other rewards
function M.Token(frame: ViewportFrame, kind: string, color: Color3?)
	local camera = frame.CurrentCamera :: Camera
	camera.FieldOfView = 30
	local function aim()
		local size = frame.AbsoluteSize
		local shape = if size.Y > 1 then size.X / size.Y else 1
		camera.CFrame = CFrame.lookAt(V(0, 1.7, 0) + V(4, 4.5, 12) * math.clamp(1.1 / shape, 1, 1.9), V(0, 1.7, 0))
	end
	aim()
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(aim)
	if kind == "coins" then
		for i = 0, 3 do
			part(V(3, 0.6, 3), CF(-0.8, 0.3 + i * 0.66, 0) * A(0, i * 0.35, 0), if i % 2 == 0 then GOLD else rgb(255, 224, 120), SM, frame)
		end
		part(V(3, 3, 0.6), CF(1.5, 1.6, 1.6) * A(-0.2, 0.5, 0.25), rgb(255, 214, 84), SM, frame)
		part(V(1.5, 1.5, 0.7), CF(1.5, 1.6, 1.6) * A(-0.2, 0.5, 0.25), rgb(255, 244, 190), SM, frame)
	elseif kind == "seeds" then
		local sack = rgb(214, 172, 112)
		part(V(3.8, 3.2, 2.8), CF(0, 1.6, 0), sack, SM, frame)
		part(V(3.2, 0.7, 2.3), CF(0, 3.3, 0), rgb(176, 128, 76), SM, frame)
		part(V(3.6, 0.9, 2.7), CF(0, 4, 0), sack:Lerp(WHITE, 0.2), SM, frame)
		part(V(1.9, 1.9, 0.3), CF(0, 1.6, 1.45) * A(0, 0, pi / 4), color or rgb(255, 120, 60), SM, frame)
	else -- faster growth: a sprout and an arrow up
		part(V(4.4, 1, 3), CF(0, 0.2, 0), rgb(122, 78, 48), SM, frame)
		part(V(0.6, 2.4, 0.6), CF(-1.2, 1.7, 0), rgb(92, 180, 70), SM, frame)
		part(V(1.7, 0.4, 1), CF(-2, 2.9, 0) * A(0, 0, -0.4), rgb(130, 214, 84), SM, frame)
		part(V(1.7, 0.4, 1), CF(-0.5, 3.1, 0) * A(0, 0, 0.4), rgb(130, 214, 84), SM, frame)
		local up = rgb(255, 232, 90)
		part(V(0.8, 2.6, 0.6), CF(1.5, 2, 0.6), up, NEON, frame)
		part(V(0.8, 1.9, 0.6), CF(0.98, 3.2, 0.6) * A(0, 0, -pi / 4), up, NEON, frame)
		part(V(0.8, 1.9, 0.6), CF(2.02, 3.2, 0.6) * A(0, 0, pi / 4), up, NEON, frame)
	end
end

return M
