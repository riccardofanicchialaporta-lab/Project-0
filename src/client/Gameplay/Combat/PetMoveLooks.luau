--!nonstrict
-- The looks of the 16 pet moves and of a pet's own light hit. The pet model itself does it (PetBodies.Act:
-- it pounces, stamps, roars, charges), and a few blocks in that pet's own colours show what the move does.
-- Short and small: an ultimate must always look bigger. Epic and rarer pets add one glowing layer.
--   M.Windup(fx, seconds)    the server's "windup" of a pet move
--   M.Move(fx)               its "petMove": it happens now (true: drawn here)
--   M.On(fx)                 its "look" messages: "spot" (Upheaval), "end" (a guard, a glow or a sign goes out)
--   M.Hit(who, target, at)   the pet's light hit after a full combo
local Players = game:GetService("Players")
local Combat = script.Parent
local Stage = require(Combat:WaitForChild("FxStage"))
local Props = require(Combat:WaitForChild("FxProps"))
local Shapes = require(Combat:WaitForChild("FxShapes"))
local World = require(Combat:WaitForChild("FxWorld"))
local PetBodies = require(Combat.Parent:WaitForChild("PetBodies"))
local PetLooks = require(Combat.Parent:WaitForChild("Looks"):WaitForChild("PetLooks"))
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config"))

local M = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local N, S, ICE, ROCK = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Glass, Enum.Material.Slate
local UP = Vector3.yAxis
local HIP = V(0, 2.8, 0)
local DANGER = Color3.fromRGB(255, 78, 66)
local pi, sin, cos, abs = math.pi, math.sin, math.cos, math.abs
local K, Out, In, Back, Pop = Stage.K, Stage.Out, Stage.In, Stage.Back, Stage.Pop
local RICH = { Epic = true, Legendary = true, Mythic = true }
local MOVES = Config.Combat.petMoves

-- What stays until the server says "end": one per fighter and move
local lasting = {}
local function keep(who: any, move: string, a: any)
	local key = tostring(who) .. "/" .. move
	local old = lasting[key]
	if old then
		old:Stop(0.1)
	end
	lasting[key] = a
	a.onEnd = function()
		if lasting[key] == a then
			lasting[key] = nil
		end
	end
end
local function kept(who: any, move: string): any
	return lasting[tostring(who) .. "/" .. move]
end

-- The colours and the kind of pet somebody fights with (the Lynx is made by hand: no colour list)
local LYNX = { "quad", "D98A4A", "FFEFD0", "5A3420", "7CE04C" }
local function about(who: any)
	local id = World.Attribute(who, "BattlePet")
	local look = PetLooks.Looks[id] or PetLooks.Looks.GravelHound
	if not look[5] then
		look = LYNX
	end
	local def = Config.Combat.pets[id]
	local root = World.RootOf(World.ModelOf(who))
	return {
		who = who, id = id, root = root, bird = look[1] == "bird" or look[1] == "bug", rich = def ~= nil and RICH[def.rarity] == true,
		c = { m = Color3.fromHex(look[2]), l = Color3.fromHex(look[3]), d = Color3.fromHex(look[4]), g = Color3.fromHex(look[5]) },
		edge = if who == Players.LocalPlayer then Color3.fromHex(look[5]) else DANGER,
	}
end
local function lookOf(p): Vector3
	local v = if p.root then World.Flat(p.root.CFrame.LookVector) else Vector3.zero
	return if v.Magnitude > 0.05 then v.Unit else -Vector3.zAxis
end
local function flat(v: Vector3, other: Vector3): Vector3
	local f = V(v.X, 0, v.Z)
	return if f.Magnitude > 0.05 then f.Unit else other
end
local function act(p, seconds: number, fn)
	if typeof(p.who) == "Instance" then
		PetBodies.Act(p.who, seconds, fn)
	end
end
-- the pet jumps from where it stands to `goal`, does its thing there and comes back
local function pounce(p, goal: () -> Vector3?, go: number, stay: number, home: number, high: number)
	local from
	act(p, go + stay + home, function(t, cf)
		from = from or cf
		local g = goal()
		if not g then
			return cf
		end
		local way = flat(g - from.Position, cf.LookVector)
		if t < go then
			local k = t / go
			local at = from.Position:Lerp(g, Out(k)) + V(0, sin(k * pi) * high, 0)
			return CFrame.lookAlong(at, way) * A(0.35 - k * 0.7, 0, 0)
		elseif t < go + stay then
			return CFrame.lookAlong(g, way) * A(-0.12, sin(t * 30) * 0.12, 0) -- shakes what it holds
		end
		local k = (t - go - stay) / home
		return CFrame.lookAlong(g:Lerp(cf.Position, Out(k)) + V(0, sin(k * pi) * high * 0.7, 0), cf.LookVector)
	end)
end

----------------------------------------------------------------------------------------------
-- Props of the moves
----------------------------------------------------------------------------------------------
local function teeth(c, n: number, r: number) -- a half jaw, open to -Z
	local list = {}
	for i = 1, n do
		local a = ((i - 0.5) / n * 2 - 1) * 1.35
		local at = CF(sin(a) * r, 0, -cos(a) * r) * A(0, -a, 0)
		table.insert(list, { V(r * 2.7 / n * 1.08, 0.7, 0.75), at, if i % 2 == 0 then c.m else c.d })
		table.insert(list, { V(r * 1.5 / n, 1.05, 0.5), at * CF(0, 0.8, 0), c.l })
	end
	return list
end
local function plate(c, rich: boolean, high: number)
	local list = { { V(2.5, high, 0.35), CF(0, 0, 0), c.m, S, 0.62 }, { V(2, high * 0.72, 0.45), CF(0, 0, 0), c.l, S, 0.5 }, { V(2.5, 0.22, 0.42), CF(0, high / 2, 0), c.g, N, 0.95 } }
	if rich then
		table.insert(list, { V(0.7, 0.7, 0.5), CF(0, 0, -0.05) * A(0, 0, 0.785), c.g, N })
	end
	return list
end
local WALL = { ShellguardCrab = S, GlacierWalrus = ICE, StalagmiteLizard = ROCK, ObeliskCrocodile = Enum.Material.Sandstone }

----------------------------------------------------------------------------------------------
-- It happens now
----------------------------------------------------------------------------------------------
local MOVE = {}

function MOVE.Grip(p, fx)
	local seconds = tonumber(fx.duration) or 1
	local target = World.RootOf(World.ModelOf(fx.target))
	if not target then
		return
	end
	local a = Stage.Act(seconds + 0.25)
	local low, high = a:Prop(teeth(p.c, 5, 2.5)), a:Prop(teeth(p.c, 5, 2.5))
	local at = target.Position
	a:At(0.09, function()
		Shapes.Star(at, p.c.g, 5, 0.16)
	end)
	a.step = function(t)
		if target.Parent then
			at = target.Position
		end
		-- a snap, then it holds and shakes
		local shut = K(t, 0.02, 0.08) * (1 - K(t, seconds, 0.12))
		local wobble = sin(t * 26) * 0.06 * shut
		local cf = CFrame.lookAlong(at, lookOf(p)) * A(0, wobble, wobble)
		low:Set(cf * CF(0, -2.6 + shut * 1.1, 0) * A(0.25 * (1 - shut), 0, 0), Back(K(t, 0, 0.1)))
		high:Set(cf * CF(0, 3 - shut * 1.5, 0) * A(0, 0, pi) * A(0.25 * (1 - shut), 0, 0), Back(K(t, 0, 0.1)))
		local show = 1 - K(t, seconds + 0.05, 0.2)
		low:Show(show)
		high:Show(show)
	end
	pounce(p, function()
		return at - HIP - lookOf(p) * 2.2
	end, 0.1, seconds - 0.1, 0.25, 1)
end

local function guard(p, fx, move: string)
	local seconds = tonumber(fx.duration) or 1.5
	local double = move == "Shelter"
	local a = Stage.Act(seconds + 0.4)
	keep(p.who, move, a)
	local plates = {}
	local n = if double then 8 else 5
	for i = 1, n do
		plates[i] = a:Prop(plate(p.c, p.rich, if double then 2.3 else 3.4))
	end
	a.gone = seconds
	a.step = function(t)
		local root = p.root
		if not root or not root.Parent then
			return
		end
		local after = K(t, a.gone, 0.3)
		for i, th in plates do
			local row = if double then (i - 1) % 2 else 0
			local w = i / n * 2 * pi + t * (if row == 0 then 1.1 else -1.1)
			local up = Back(K(t, (i - 1) * 0.02, 0.16))
			local y = if double then (if row == 0 then -1.3 else 1.4) else -0.2
			th:Set(CF(root.Position) * A(0, w, 0) * CF(0, y - 2 * (1 - up), -3.5 - after * 3.5) * A(if double and row == 1 then -0.3 else 0, 0, after * 2), math.max(0.03, up * (1 - after * 0.5)))
			th:Show(1 - after)
		end
	end
	act(p, 0.45, function(t, cf)
		-- a hedgehog curls, a tortoise ducks: down, and up again
		return cf * CF(0, -0.5 * sin(K(t, 0, 0.45) * pi), 0) * A(-0.25 * sin(K(t, 0, 0.45) * pi), 0, 0)
	end)
end
function MOVE.Brace(p, fx)
	guard(p, fx, "Brace")
end
function MOVE.Shelter(p, fx)
	guard(p, fx, "Shelter")
end

function MOVE.Wall(p, fx)
	local seconds = tonumber(fx.duration) or 3
	local way = flat(fx.direction or lookOf(p), lookOf(p))
	local cf = CFrame.lookAlong(fx.position, way) -- its middle; 14 wide, 8 high, 1.6 deep, as on the server
	local a = Stage.Act(seconds + 0.35)
	local mat = WALL[p.id] or ROCK
	local slabs = {}
	for i = 1, 5 do
		local list = {
			{ V(2.75, 7.2, 1.5), CF(0, -0.4, 0), if i % 2 == 0 then p.c.m else p.c.m:Lerp(p.c.d, 0.35), mat, if mat == ICE then 0.88 else 1 },
			{ V(2.3, 0.9, 1.6), CF(0, 3.5, 0), p.c.l },
			{ V(2.8, 1, 1.9), CF(0, -3.6, 0), p.c.d },
		}
		if p.rich or i % 2 == 1 then
			table.insert(list, { V(0.9, 0.9, 1.65), CF(0, 0.6, 0) * A(0, 0, 0.785), p.c.g, N })
		end
		slabs[i] = a:Prop(list)
	end
	a:At(0.05, function()
		Shapes.Dust(cf.Position - V(0, 4, 0), UP, World.GroundUnder(nil, cf.Position).color, 8, 16, 3.4, 80)
	end)
	a.step = function(t)
		for i, th in slabs do
			local up = Out(K(t, abs(i - 3) * 0.035, 0.12))
			local after = In(K(t, seconds, 0.3))
			th:Set(cf * CF((i - 3) * 2.8, -8 * (1 - up) - 8 * after, 0))
			th:Show(1 - after)
		end
	end
	act(p, 0.3, function(t, body)
		return body * CF(0, sin(K(t, 0, 0.3) * pi) * 1.4, 0) * A(0.2 * cos(K(t, 0, 0.3) * pi), 0, 0)
	end)
end

function MOVE.Stomp(p, fx)
	local at = fx.position - HIP
	local R = MOVES.Stomp.radius
	local a = Stage.Act(0.7)
	local bits = {}
	for ring = 1, 3 do
		for i = 1, 5 + ring * 3 do
			table.insert(bits, { th = a:Prop(Props.slab({ m = p.c.d, l = if ring == 3 and p.rich then p.c.g else p.c.m })), w = i / (5 + ring * 3) * 2 * pi + ring, r = R * ring / 3.3, at = ring * 0.05 })
		end
	end
	Shapes.Ring(at, UP, p.c.g, 3, R * 2, 0.3, 22)
	Shapes.Dust(at, UP, World.GroundUnder(nil, fx.position).color, 9, 24, 4, 82)
	a.step = function(t)
		for _, b in bits do
			local k = Pop(t, b.at, 0.08, 0.1, 0.25)
			b.th:Set(CF(at) * A(0, b.w, 0) * CF(0, -0.3 + k * 0.5, -b.r) * A(0.35, 0, 0), math.max(0.02, k * 0.62))
		end
	end
end

function MOVE.Ram(p, fx)
	local way = lookOf(p)
	local target = World.RootOf(World.ModelOf(fx.target))
	local at = if target then target.Position else fx.position
	local a = Stage.Act(0.45)
	local list = {}
	for i = 1, 3 do
		list[i] = a:Prop({
			{ V(2.6, 0.7, 0.7), CF(-1, 0, 0.4) * A(0, 0.75, 0), if i == 2 then p.c.l else p.c.g, N, 0.9 },
			{ V(2.6, 0.7, 0.7), CF(1, 0, 0.4) * A(0, -0.75, 0), if i == 2 then p.c.l else p.c.g, N, 0.9 },
		})
	end
	Shapes.Star(at, p.c.g, 8, 0.18)
	Shapes.Ring(at, -way, p.c.l, 2, 9, 0.26, 26)
	a.step = function(t)
		for i, th in list do
			local k = K(t, i * 0.04, 0.3)
			th:Set(CFrame.lookAlong(at, way) * CF(0, (i - 2) * 1.1, 1 - Out(k) * 7), 0.7 + k * 0.6)
			th:Show((1 - k) * math.min(1, k * 8))
		end
	end
end

function MOVE.Lash(p, fx)
	local target = World.RootOf(World.ModelOf(fx.target))
	local root = p.root
	if not target or not root then
		return
	end
	local a = Stage.Act(0.5)
	local links = {}
	local n = 11
	for i = 1, n do
		links[i] = a:Prop({ { V(0.75, 0.75, 1.9), CF(), if i % 2 == 0 then p.c.m else p.c.d }, { V(0.35, 0.95, 0.5), CF(0, 0.1, 0), if p.rich then p.c.g else p.c.l, if p.rich then N else S } })
	end
	local hook = a:Prop({ { V(2.8, 0.7, 2.8), CF(), p.c.m }, { V(1.9, 0.8, 1.9), CF(), p.c.l }, { V(0.5, 1, 3.1), CF(), p.c.g, N } })
	Shapes.Star(target.Position, p.c.g, 5, 0.16)
	a.step = function(t)
		if not target.Parent or not root.Parent then
			return
		end
		local _, stand = PetBodies.Where(p.who)
		local from = if stand and (stand.Position - root.Position).Magnitude < 14 then stand.Position + V(0, 2, 0) else root.Position
		local to = target.Position
		local after = K(t, 0.32, 0.18)
		local last = from
		for i, th in links do
			local k = i / n
			-- a whip that is pulled tight
			local wave = sin(k * pi * 2 + t * 30) * 1.1 * (1 - K(t, 0, 0.12)) * sin(k * pi)
			local at = from:Lerp(to, k) + V(0, sin(k * pi) * 1.4 * (1 - K(t, 0, 0.15)) + wave, 0)
			local step = at - last
			if step.Magnitude > 0.05 then
				th:Set(CFrame.lookAlong((at + last) / 2, step, if abs(step.Unit.Y) > 0.98 then Vector3.xAxis else UP), 0.95)
			end
			th:Show(1 - after)
			last = at
		end
		hook:Set(CF(to) * A(0, t * 9, 0.15), 1 - after * 0.6)
		hook:Show(1 - after)
	end
end

function MOVE.Screech(p, fx)
	local R = MOVES.Screech.radius
	local at = fx.position
	local a = Stage.Act(0.62)
	local waves = {}
	for q = 1, 3 do
		waves[q] = {}
		for i = 1, 14 do
			waves[q][i] = a:Box(V(2.6, if q == 2 then 0.9 else 0.5, 0.4), if q == 2 then p.c.g else p.c.l, N, 0.8)
		end
	end
	a.step = function(t)
		for q, ring in waves do
			local k = Out(K(t, (q - 1) * 0.07, 0.38))
			local r = 1.5 + (R - 1.5) * k
			for i, th in ring do
				if t < (q - 1) * 0.07 then
					th:Hide()
				else
					th:Set(CF(at) * A(0, i / 14 * 2 * pi + q * 0.2, 0) * CF(0, 0.4 + (i % 2) * 0.7, -r) * A(0, 0, (i % 2 * 2 - 1) * 0.35), 0.35 + 1.3 * k)
					th:Show((1 - k ^ 3) * (1 - K(t, 0.4, 0.2)))
				end
			end
		end
	end
	act(p, 0.6, function(t, cf)
		local k = sin(K(t, 0, 0.6) * pi)
		return cf * CF(0, k * 1.2, 0) * A(0.45 * k, 0, sin(t * 60) * 0.05 * k)
	end)
end

function MOVE.Snare(p, fx)
	local seconds = tonumber(fx.duration) or 6
	local target = World.RootOf(World.ModelOf(fx.target))
	if target then
		local old = kept(p.who, "Snare")
		if old then
			old:Stop()
		end
		local a = Stage.Act(seconds + 0.25)
		local halves = { a:Prop(teeth(p.c, 6, 2.6)), a:Prop(teeth(p.c, 6, 2.6)) }
		local at = target.Position - HIP
		Shapes.Star(target.Position, p.c.g, 6, 0.16)
		a.step = function(t)
			local shut = K(t, 0, 0.08)
			for i, h in halves do
				h:Set(CF(at) * A(0, (i - 1) * pi, 0) * CF(0, 0.4, 0) * A(0.95 * shut, 0, 0), 1.15)
				h:Show(1 - K(t, seconds, 0.2))
			end
		end
		return
	end
	local at = fx.position
	local a = Stage.Act(seconds + 0.3)
	keep(p.who, "Snare", a)
	local mark = a:Circle(MOVES.Snare.radius, p.edge, p.c.d, 14)
	local halves = { a:Prop(teeth(p.c, 6, 2.6)), a:Prop(teeth(p.c, 6, 2.6)) }
	local heart = a:Box(V(1.1, 0.4, 1.1), p.c.g, N)
	a.step = function(t)
		local up = Back(K(t, 0, 0.2)) * (1 - K(t, seconds, 0.25))
		mark:Set(at, 0.01, 0.8 * K(t, 0, 0.2) * (1 - K(t, seconds, 0.25)))
		for i, h in halves do
			h:Set(CF(at) * A(0, (i - 1) * pi, 0) * CF(0, 0.3, -0.2) * A(-0.12, 0, 0), math.max(0.03, up))
		end
		heart:Set(CF(at + V(0, 0.35, 0)) * A(0, t * 1.5, 0), math.max(0.03, up * (0.9 + sin(t * 5) * 0.1)))
	end
	act(p, 0.35, function(t, cf)
		return cf * CF(0, sin(K(t, 0, 0.35) * pi) * 1.2, 0) * A(-0.3 * sin(K(t, 0, 0.35) * pi), 0, 0)
	end)
end

function MOVE.AshStep(p, fx)
	local seconds = tonumber(fx.duration) or 2.5
	local R = MOVES.AshStep.cloudRadius or 6
	local a = Stage.Act(seconds + 0.1)
	local puffs = {}
	local n = Stage.Few(15)
	for i = 1, n do
		local w, far = i * 2.39996, R * 0.82 * math.sqrt(i / n)
		puffs[i] = { th = a:Prop(Props.puff({ m = p.c.m:Lerp(Color3.fromRGB(70, 70, 82), 0.5), l = p.c.d:Lerp(Color3.fromRGB(96, 96, 108), 0.5) })), at = V(cos(w) * far, -1 + (i * 7 % 5) * 1.05, sin(w) * far), late = i / n * 0.1 }
	end
	local embers = {}
	for i = 1, if p.rich then 6 else 4 do
		embers[i] = a:Box(V(0.5, 0.5, 0.5), p.c.g, N)
	end
	a.step = function(t)
		for i, e in puffs do
			local k = Out(K(t, e.late, 0.22))
			local after = K(t, seconds * 0.55, seconds * 0.45)
			e.th:Set(CF(fx.position + e.at * (0.35 + 0.65 * k) + V(0, after * 1.5, 0)) * A(0, i + t * 0.35, 0), 1.3 * k * (1 - after * 0.35))
			e.th:Show(1 - after)
		end
		for i, e in embers do
			local k = (t * 0.5 + i / #embers) % 1
			e:Set(CF(fx.position + V(cos(i * 2.4) * 3.4, -2 + k * 6, sin(i * 2.4) * 3.4)) * A(t * 3, t * 2 + i, 0), (1 - k) * (1 - K(t, seconds * 0.5, seconds * 0.4)))
		end
	end
end

function MOVE.Slip(p, fx)
	local root = p.root
	if not root then
		return
	end
	local from = fx.position
	local a = Stage.Act(0.5)
	local cuts = {}
	for i = 1, 6 do
		cuts[i] = a:Prop({ { V(0.5, 4.6 - abs(i - 3) * 0.4, 1.5), CF() * A(0.35, 0, 0), if i % 2 == 0 then p.c.g else p.c.m, N, 0.75 }, { V(0.3, 3, 2.2), CF(0.5, 0, 0.5) * A(0.35, 0, 0), p.c.l, N, 0.4 } })
	end
	a.step = function(t)
		if not root.Parent then
			return
		end
		local to = root.Position -- the server has put the player there by now
		local way = flat(to - from, lookOf(p))
		for i, th in cuts do
			local k = K(t, i * 0.022, 0.26)
			th:Set(CFrame.lookAlong(from:Lerp(to, (i - 0.5) / 6), way), 1 - k * 0.6)
			th:Show((1 - k) * math.min(1, k * 10))
		end
	end
	act(p, 0.3, function(t, cf)
		return if t < 0.12 then nil else cf * CF(0, sin(K(t, 0.12, 0.18) * pi), 0)
	end)
end

function MOVE.TwinLeap(p, fx)
	local root = p.root
	if not root then
		return
	end
	local seconds = tonumber(fx.duration) or 2
	local a = Stage.Act(seconds + 0.4)
	local rings = {}
	for i = 1, 2 do
		rings[i] = {}
		for q = 1, 8 do
			rings[i][q] = a:Box(V(1.3, 0.28, 0.5), if i == 1 then p.c.g else p.c.l, N, 0.9)
		end
	end
	local steps = {}
	for i = 1, 8 do
		steps[i] = { th = a:Prop(Props.print({ g = p.c.g })), born = -9, cf = CF() }
	end
	local nextStep, at = 0, 1
	local begin = root.Position - HIP
	a.step = function(t)
		if not root.Parent then
			return
		end
		-- two leaps: two small rings, one above the other
		for i, ring in rings do
			local k = K(t, (i - 1) * 0.12, 0.3)
			for q, th in ring do
				th:Set(CF(begin + V(0, 0.3 + (i - 1) * 2.6, 0)) * A(0, q / 8 * 2 * pi, 0) * CF(0, 0, -1.2 - Out(k) * 2), 1)
				th:Show((1 - k) * (if t >= (i - 1) * 0.12 then 1 else 0))
			end
		end
		-- then its prints light up under the running feet
		if t >= nextStep and t < seconds and World.Flat(root.AssemblyLinearVelocity).Magnitude > 4 then
			nextStep = t + 0.16
			at = at % #steps + 1
			steps[at].born = t
			steps[at].cf = CFrame.lookAlong(root.Position - HIP + V(0, 0.15, 0), lookOf(p)) * CF((at % 2 * 2 - 1) * 0.6, 0, 0)
		end
		for _, s in steps do
			local k = K(t, s.born, 0.5)
			if k < 1 and s.born >= 0 then
				s.th:Set(s.cf, 1.1)
				s.th:Show(1 - k)
			else
				s.th:Hide()
			end
		end
	end
	act(p, 0.5, function(t, cf)
		return cf * CF(0, abs(sin(K(t, 0, 0.5) * 2 * pi)) * 2.2, 0) * A(cos(K(t, 0, 0.5) * 4 * pi) * 0.25, 0, 0)
	end)
end

function MOVE.Flare(p, fx)
	local seconds = tonumber(fx.duration)
	local model = World.ModelOf(p.who)
	if not seconds then
		-- the lit punch is coming: the fire jumps out of the hand
		local a = kept(p.who, "Flare")
		if a then
			a.burst = os.clock() - a.from
			a:Stop(0.35)
		end
		return
	end
	local hand = model and World.LimbOf(model, "rightHand")
	if not hand then
		return
	end
	local a = Stage.Act(seconds + 0.2)
	keep(p.who, "Flare", a)
	local fire = a:Prop(Props.flame({ m = p.c.m:Lerp(Color3.fromRGB(255, 110, 40), 0.45), g = p.c.g, l = Color3.fromRGB(255, 246, 200) }))
	local ring = {}
	for i = 1, if p.rich then 6 else 4 do
		ring[i] = a:Box(V(0.35, 0.9, 0.35), p.c.g, N)
	end
	a.step = function(t)
		if not hand.Parent then
			return
		end
		local k = Back(K(t, 0, 0.18)) * (1 - K(t, seconds, 0.2))
		local big = if a.burst then 1 + 1.6 * Out(K(t, a.burst, 0.2)) else 1 + sin(t * 17) * 0.1
		fire:Set(CF(hand.Position - V(0, 0.4, 0)) * A(0, t * 4, 0), math.max(0.03, 0.72 * k * big))
		for i, e in ring do
			e:Set(CF(hand.Position) * A(0, i / #ring * 2 * pi + t * 5, 0) * CF(0, 0.2, -1.5 * big) * A(0.4, 0, 0), math.max(0.03, k))
		end
	end
	act(p, 0.4, function(t, cf)
		return cf * CF(0, sin(K(t, 0, 0.4) * pi) * 0.8, 0) * A(0.35 * sin(K(t, 0, 0.4) * pi), 0, 0)
	end)
end

function MOVE.Fade(p, fx)
	local seconds = tonumber(fx.duration) or 1.5
	local root = p.root
	if not root then
		return
	end
	local a = Stage.Act(seconds + 0.45)
	local bits = {}
	for i = 1, Stage.Few(14) do
		bits[i] = { th = a:Box(V(1, 1, 1) * (0.45 + i % 3 * 0.25), if i % 3 == 0 then p.c.g else p.c.m, if i % 3 == 0 then N else S, 0.85), w = i * 2.39996, y = -2.4 + i % 7 * 0.8 }
	end
	a.step = function(t)
		if not root.Parent then
			return
		end
		-- the body comes apart in little blocks, and together again when it is over
		local out = Out(K(t, 0, 0.45))
		local back = K(t, seconds, 0.35)
		for i, b in bits do
			local r = if t < seconds then 1 + out * 2.6 else 3.6 * (1 - back) + 0.6
			b.th:Set(CF(root.Position + V(cos(b.w + t) * r, b.y + (if t < seconds then out * 1.8 else 1.8 * (1 - back)), sin(b.w + t) * r)) * A(t * 2 + i, t + i, 0))
			b.th:Show(if t < seconds then 1 - K(t, 0.15, 0.4) else sin(back * pi))
		end
	end
	act(p, seconds, function(t, cf)
		return if t > 0.12 and t < seconds - 0.12 then nil else cf -- the pet hides with its owner
	end)
end

function MOVE.Upheaval(p, fx)
	local at = fx.position
	local R = MOVES.Upheaval.radius
	local a = Stage.Act(0.85)
	local slabs = {}
	for i = 1, 6 do
		slabs[i] = a:Prop(Props.slab({ m = p.c.d, l = p.c.m }))
	end
	local spike = a:Prop(Props.spire({ m = p.c.m, l = p.c.l, d = p.c.d, g = p.c.g }))
	Shapes.Dust(at, UP, World.GroundUnder(nil, at + UP).color, 8, 20, 3.4, 80)
	Shapes.Crack(at, UP, R * 2.2, 0.8, if p.rich then p.c.g else nil)
	a.step = function(t)
		local k = Pop(t, 0, 0.1, 0.3, 0.3)
		for i, th in slabs do
			th:Set(CF(at) * A(0, i / 6 * 2 * pi, 0) * CF(0, -0.4 + k * 0.9, -R * 0.62) * A(-0.75 * k, 0, 0), math.max(0.03, k * 0.72))
		end
		spike:Set(CF(at) * A(0, 0.6, 0.1), math.max(0.03, k * 0.85))
	end
end

function MOVE.Mark(p, fx)
	local seconds = tonumber(fx.duration) or 6
	local root = p.root
	if not root then
		return
	end
	local a = Stage.Act(seconds + 0.2)
	keep(p.who, "Mark", a)
	local list = {
		{ V(1.1, 1.1, 0.35), CF() * A(0, 0, 0.785), p.c.g, N },
		{ V(0.6, 0.6, 0.45), CF() * A(0, 0, 0.785), p.c.d },
	}
	for i = 0, 3 do
		table.insert(list, { V(0.3, 0.8, 0.3), A(0, 0, i * pi / 2) * CF(0, 1.35, 0), if p.rich then p.c.g else p.c.l, N })
	end
	local sign = a:Prop(list)
	a.step = function(t)
		if not root.Parent then
			return
		end
		-- slams in big, then waits small above the head
		local k = K(t, 0, 0.22)
		local after = K(t, seconds, 0.2)
		sign:Set(CF(root.Position + V(0, 4.4 + sin(t * 3) * 0.12, 0)) * A(0, t * 2.2, 0), (2.4 - 1.6 * Out(k)) * (1 - after))
		sign:Show(math.min(1, k * 4))
	end
	act(p, 0.5, function(t, cf)
		return cf * A(0.4 * sin(K(t, 0, 0.5) * pi), 0, 0)
	end)
end

----------------------------------------------------------------------------------------------
-- Before it happens
----------------------------------------------------------------------------------------------
local WINDUP = {}
function WINDUP.Grip(p, _, seconds, way) -- low, and ready to jump
	act(p, seconds, function(t, cf)
		local k = Out(K(t, 0, seconds))
		return CFrame.lookAlong(cf.Position, way) * CF(0, -0.35 * k, 0.9 * k) * A(-0.2 * k, 0, sin(t * 40) * 0.03)
	end)
end
function WINDUP.Ram(p, _, seconds, way) -- runs up beside its owner, and through
	local root = p.root
	local a = Stage.Act(seconds + 0.2)
	local mark = a:Lane(1.6, MOVES.Ram.range, p.edge, p.c.m)
	a.step = function(t)
		if root and root.Parent then
			mark:Set(CFrame.lookAlong(root.Position - HIP + way, way), K(t, 0, seconds), K(t, 0, 0.1) * (1 - K(t, seconds, 0.15)))
		end
	end
	act(p, seconds + 0.45, function(t, cf)
		if not root or not root.Parent then
			return cf
		end
		local start = root.Position - HIP + way:Cross(UP) * 2.6
		local back = Out(K(t, 0, seconds * 0.6))
		local go = In(K(t, seconds * 0.62, seconds * 0.38 + 0.05))
		local home = K(t, seconds + 0.12, 0.33)
		local at = cf.Position:Lerp(start - way * 3, back):Lerp(root.Position - HIP + way * 7, go):Lerp(cf.Position, Out(home))
		return CFrame.lookAlong(at + V(0, abs(sin(t * 22)) * 0.4 + sin(home * pi) * 1.5, 0), way) * A(-0.2 * go * (1 - home), 0, 0)
	end)
end
function WINDUP.Lash(p, _, seconds, way) -- turns its back, then whips round
	act(p, seconds + 0.3, function(t, cf)
		local wind = K(t, 0, seconds * 0.7)
		local whip = Out(K(t, seconds * 0.75, seconds * 0.25 + 0.05))
		return CFrame.lookAlong(cf.Position + V(0, sin(whip * pi) * 1, 0), way) * A(0, -1.2 * wind + 1.2 * whip + whip * 2 * pi, 0)
	end)
end
function WINDUP.Stomp(p, fx, seconds) -- high up, and down with all its weight
	local root = p.root
	local a = Stage.Act(seconds + 0.15)
	local mark = a:Circle(MOVES.Stomp.radius, p.edge, p.c.m)
	a.step = function(t)
		local at = if root and root.Parent then root.Position else fx.position
		mark:Set(at - HIP, K(t, 0, seconds), 1 - K(t, seconds, 0.12))
	end
	act(p, seconds + 0.3, function(t, cf)
		local at = if root and root.Parent then root.Position - HIP else cf.Position
		local k = K(t, 0, seconds)
		local home = K(t, seconds + 0.1, 0.2)
		local front = at + cf.LookVector * 2.5
		return CFrame.lookAlong(cf.Position:Lerp(front, Out(k)):Lerp(cf.Position, home) + V(0, 7 * sin(k ^ 1.5 * pi), 0), cf.LookVector) * A(0.35 * sin(k * pi), 0, 0)
	end)
end
function WINDUP.Upheaval(p, _, seconds)
	act(p, seconds + 0.25, function(t, cf)
		local k = K(t, 0, seconds + 0.05)
		return cf * CF(0, sin(k * pi) * 2, 0) * A(0.45 * sin(k * pi) - 0.2 * K(t, seconds, 0.1) * (1 - K(t, seconds + 0.1, 0.15)), 0, 0)
	end)
end

----------------------------------------------------------------------------------------------
-- API
----------------------------------------------------------------------------------------------
function M.Windup(fx: any, seconds: number)
	local fn = WINDUP[fx.move]
	if fn then
		local p = about(fx.attacker)
		fn(p, fx, seconds, flat(if typeof(fx.direction) == "Vector3" then fx.direction else lookOf(p), lookOf(p)))
	end
end
function M.Move(fx: any): boolean
	local fn = MOVE[fx.move]
	if not fn then
		return false
	end
	fn(about(fx.attacker), fx)
	return true
end
function M.On(fx: any): boolean
	if not MOVES[fx.move] then
		return false
	end
	if fx.what == "end" then
		local a = kept(fx.attacker, fx.move)
		if a and not a.burst then
			if a.gone then -- a guard: its plates fly off
				a.gone = math.min(a.gone, os.clock() - a.from)
				a.life = math.min(a.life, a.gone + 0.32)
			else
				a:Stop(0.18)
			end
		end
	elseif fx.what == "spot" then
		local p = about(fx.attacker)
		local seconds = tonumber(fx.duration) or 0.6
		local a = Stage.Act(seconds + 0.12)
		local mark = a:Circle(MOVES.Upheaval.radius, p.edge, p.c.d, 14)
		a.step = function(t)
			mark:Set(fx.position, K(t, 0, seconds), 1 - K(t, seconds, 0.1))
		end
	end
	return true
end

-- The light hit of the pet itself, when its player lands a full combo: a quick jump at the enemy. Paws leave
-- three small cuts, a beak or a sting leaves one star.
function M.Hit(who: any, target: Model?, at: Vector3)
	local p = about(who)
	local root = World.RootOf(target)
	pounce(p, function()
		return (if root and root.Parent then root.Position else at) - HIP - lookOf(p) * 1.8
	end, 0.13, 0.05, 0.26, 2.4)
	local a = Stage.Act(0.42)
	local side = math.random(0, 1) * 2 - 1
	local cut = if p.bird then a:Prop(Props.star({ g = p.c.g, l = p.c.l })) else a:Prop(Props.claw({ g = p.c.g, l = p.c.l }))
	a.step = function(t)
		local k = K(t, 0.11, 0.07)
		if k <= 0 then
			cut:Hide()
			return
		end
		local spot = if root and root.Parent then root.Position else at
		cut:Set(CFrame.lookAlong(spot + V(0, 0.4, 0), -lookOf(p)) * CF(0, 0, -1.4) * A(0, 0, side * (if p.bird then t * 4 else 0.35)) * CF(0, (1 - k) * 1.6, 0), if p.bird then 0.5 + k * 0.6 else 0.6)
		cut:Show(1 - K(t, 0.2, 0.2))
	end
end
-- The real pet leaves the picture while its ultimate is drawn with bigger ones.
function M.Hide(who: any, seconds: number)
	if typeof(who) == "Instance" then
		PetBodies.Hide(who, seconds)
	end
end

return M
