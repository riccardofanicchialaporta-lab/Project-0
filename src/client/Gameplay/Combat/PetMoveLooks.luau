--!nonstrict
-- The looks of the pets' own attacks (shared PetAttacks) and of a pet's light hit. The pet model itself does it
-- (PetBodies.Act: it pounces, stamps, roars, charges, digs, dives), and a few blocks in that pet's own colours
-- show what it does. One function per `kind`; the attack's `prop` is what flies or grows.
-- Short and small: an ultimate must always look bigger, and nothing may hide an enemy. Rarer pets get a few
-- glowing bits more (flourish), never a bigger or longer look.
--   M.Windup(fx, seconds)    the server's "windup": it begins
--   M.Move(fx)               its "petMove": it happens now (true: drawn here)
--   M.On(fx)                 its "look" messages: where and when each part happens (Combat/PetStrikes)
--   M.Hit(who, target, at)   the pet's light hit after a full combo
--   M.Colors(species)        { m, l, d, g }: its main, light, dark and glowing colour
local Players = game:GetService("Players")
local Combat = script.Parent
local Stage = require(Combat:WaitForChild("FxStage"))
local Props = require(Combat:WaitForChild("FxProps"))
local Shapes = require(Combat:WaitForChild("FxShapes"))
local World = require(Combat:WaitForChild("FxWorld"))
local Vfx = require(Combat:WaitForChild("Vfx"))
local Ults = require(Combat:WaitForChild("UltLooks"))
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

-- What can still be ended by the server: per fighter, by the attack's id (and "/" with its part)
local lasting = setmetatable({}, { __mode = "k" })
local function keep(who: any, key: string, a: any)
	local list = lasting[who]
	if not list then
		list = {}
		lasting[who] = list
	end
	local old = list[key]
	list[key] = a
	if old then
		old:Stop(0.1)
	end
	a.onEnd = function()
		if list[key] == a then
			list[key] = nil
		end
	end
end
local function kept(who: any, key: string): any
	return lasting[who] and lasting[who][key]
end
local function stopAll(who: any, move: string)
	for key, a in pairs(table.clone(lasting[who] or {})) do
		if key == move or string.sub(key, 1, #move + 1) == move .. "/" then
			a:Stop(0.1)
		end
	end
end

local TIER = { Common = 1, Uncommon = 1, Rare = 2, Epic = 3, Legendary = 3, Mythic = 4 }
-- The colours and the kind of pet somebody fights with (the Lynx is made by hand: no colour list)
local LYNX = { "quad", "D98A4A", "FFEFD0", "5A3420", "7CE04C" }
function M.Colors(id: string?)
	local look = PetLooks.Looks[id] or PetLooks.Looks.GravelHound
	if not look[5] then
		look = LYNX
	end
	return { m = Color3.fromHex(look[2]), l = Color3.fromHex(look[3]), d = Color3.fromHex(look[4]), g = Color3.fromHex(look[5]) }
end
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
		tier = def and TIER[def.rarity] or 1,
		c = M.Colors(id),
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

-- The props of FxProps are made for the ultimates: this makes them right for a pet. FLY: thrown, about two
-- studs. GROW: standing on the ground. LIFT: those that are centred need to be raised.
local FLY = { rock = 0.85, ore = 0.8, ice = 0.6, crystal = 0.6, spire = 0.42, thorn = 0.6, rose = 1.1, root = 0.5, flame = 0.65, geyser = 0.45, quill = 0.5, feather = 0.55, spear = 0.32, moon = 0.6, star = 0.85, diamond = 0.9, bolt = 0.28, puff = 0.8, wave = 0.35, print = 1.3, pincer = 0.55, jaw = 0.2, drum = 0.5, glyph = 0.8, mirror = 0.32, sting = 0.42, twist = 0.45, claw = 0.6, slab = 0.6, antler = 0.35, note = 0.9, drop = 0.9, pebble = 1.1, web = 0.4 }
local GROW = { rock = 1.1, ore = 1, ice = 0.9, crystal = 0.95, spire = 0.75, thorn = 1.05, rose = 1.3, root = 0.85, flame = 0.85, geyser = 0.7, quill = 0.75, feather = 0.75, spear = 0.4, moon = 0.75, star = 0.95, diamond = 1.05, bolt = 0.5, puff = 0.95, wave = 0.48, print = 1.7, pincer = 0.6, jaw = 0.3, drum = 0.7, glyph = 1, mirror = 0.42, sting = 0.75, twist = 0.7, claw = 0.7, slab = 0.8, antler = 0.4, note = 1.1, drop = 0.9, pebble = 1.2, web = 0.8 }
local LIFT = { rose = 0.4, moon = 1.4, star = 1.1, puff = 0.8, claw = 1.6, note = 1.4, drop = 0.8, pincer = 0.8, spear = 1, ore = 0.6, pebble = 0.4, print = 0.15, glyph = 0.25, slab = 0.2 }
local AHEAD = { quill = A(pi / 2, 0, 0), feather = A(pi / 2, 0, 0), flame = A(pi / 2, 0, 0), bolt = A(pi / 2, 0, 0), thorn = A(-pi / 2, 0, 0), ice = A(-pi / 2, 0, 0), spire = A(-pi / 2, 0, 0), crystal = A(-pi / 2, 0, 0), sting = A(-pi / 2, 0, 0), root = A(-pi / 2, 0, 0), spear = CF(), drop = CF(), note = CF(), pincer = CF(), print = CF() }
local FLAT = { moon = true, star = true, mirror = true, claw = true, pebble = true }
local function thing(a, p, m, n: number?)
	return a:Prop(Props[m.prop](p.c, n))
end
local function thrown(cf: CFrame, prop: string, t: number): CFrame
	if AHEAD[prop] then
		return cf * AHEAD[prop] * (if prop == "drop" or prop == "note" then A(0, 0, t * 5) else CF())
	elseif FLAT[prop] then
		return cf * A(0, t * 15, 0) * (if prop == "pebble" then CF() else A(pi / 2, 0, 0))
	end
	return cf * A(t * -9, t * 4, 0)
end
local function standing(at: Vector3, prop: string, turn: number, k: number, size: number): (CFrame, number)
	local s = math.max(0.02, k * size * GROW[prop])
	return CF(at + V(0, (LIFT[prop] or 0) * s, 0)) * A(0, turn, 0), s
end

-- The one thing a rarer pet has more: 3, 5 or 7 small lights that rise and turn; Mythic also a thin ring.
local LIGHTS = { 0, 3, 5, 7 }
-- What an attack is made of, for its drawn effects (Vfx): by the thing it uses, or else like the pet's ultimate.
local MADE_OF: { [string]: string } = {}
for element, props in pairs({
	Fire = "flame geyser", Ice = "ice crystal diamond", Thunder = "bolt", Water = "wave drop", Stone = "rock slab ore pebble spire drum pincer jaw",
	Wind = "twist feather puff", Leaf = "thorn root quill rose antler", Moon = "moon star spear note glyph mirror",
}) do
	for prop in string.gmatch(props, "%a+") do
		MADE_OF[prop] = element
	end
end
local FULL = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6 }
local function vfx(p, m): any
	local def = Config.Combat.pets[p.id]
	local tier = FULL[def and def.rarity] or 1
	local element = MADE_OF[m.prop]
	if not element or m.prop == "puff" then
		local own = def and Ults.Vfx(def.ultimate)
		element = own and own.name or element or "Stone"
	end
	-- the quick first attack is smaller; the full size belongs to the third and to the ultimate
	return Vfx.Look(element, p.c, math.max(1, if m.slot == 3 then tier else tier - 1), if m.slot == 1 then 0.8 elseif m.slot == 2 then 0.9 else 1)
end

local function flourish(p, at: Vector3, r: number)
	local n = LIGHTS[p.tier]
	if n == 0 then
		return
	end
	n = Stage.Few(n)
	local a = Stage.Act(0.6)
	local bits = {}
	for i = 1, n do
		bits[i] = a:Box(V(0.42, 0.42, 0.42), if i % 2 == 0 then p.c.l else p.c.g, N, 0.9)
	end
	if p.tier == 4 then
		Shapes.Ring(at + V(0, 0.2, 0), UP, p.c.l, r, r * 2.3, 0.4, 24)
	end
	a.step = function(t)
		local k = Out(K(t, 0.04, 0.5))
		for i, b in bits do
			b:Set(CF(at) * A(0, i / n * 2 * pi + k * 2.4, 0) * CF(0, 0.4 + k * (2 + i % 3), -r * (0.5 + 0.35 * k)) * A(0.6, t * 5, 0.785), 1 - k * 0.75)
		end
	end
end

-- Something bursts out of the ground (or lands on it) and everybody in the circle is hit.
local function burst(p, m, at: Vector3, r: number, delay: number?, key: string?)
	local from = delay or 0
	local a = Stage.Act(from + 0.72)
	if key then
		keep(p.who, key, a)
	end
	local n = Stage.Few(math.clamp(math.floor(r * 1.1), 3, 7))
	local middle = thing(a, p, m, 1)
	local round = {}
	for i = 1, n do
		round[i] = thing(a, p, m, i)
	end
	a:At(from, function()
		local ground = World.GroundUnder(nil, at + V(0, 2, 0))
		Shapes.Dust(at, UP, ground.color, 7, 18, 3, 82)
		Shapes.Ring(at + V(0, 0.15, 0), UP, p.c.g, 2, r * 2, 0.26, 20)
		if m.slot == 3 then
			Shapes.Crack(at, UP, r * 1.8, 0.7, if p.rich then p.c.g else nil)
		end
		flourish(p, at, r)
		Vfx.Impact(vfx(p, m), at, r, { small = m.slot < 3 })
	end)
	a.step = function(t)
		local k = Pop(t, from, 0.09, 0.14, 0.32)
		middle:Set(standing(at, m.prop, 0.6, k, 1.25))
		for i, th in round do
			local q = Pop(t, from + 0.02 + (i % 2) * 0.03, 0.09, 0.12, 0.3)
			local w = i / n * 2 * pi
			local cf, s = standing(at + V(sin(w) * r * 0.66, 0, cos(w) * r * 0.66), m.prop, w, q, 0.72)
			th:Set(cf * A(0.3, 0, 0), s)
		end
	end
end

-- A part of a circle on the ground in front: who stands in it when it is full is hit.
local function fan(a, p, m)
	local far, wide = m.range + 1, math.rad(m.cone)
	local n = math.clamp(math.floor(far * wide * 0.8), 6, 14)
	local out, sides = {}, {}
	for i = 1, n do
		out[i] = a:Box(V(2 * wide * far / n * 0.62, 0.1, 0.4), p.edge, N, 0.9)
	end
	for i = 1, 2 do
		sides[i] = a:Box(V(0.3, 0.1, far - 3), p.edge, N, 0.7)
	end
	return function(at: Vector3, way: Vector3, k: number, show: number)
		local cf = CFrame.lookAlong(at + V(0, 0.16, 0), way)
		for i, d in out do
			d:Set(cf * A(0, ((i - 0.5) / n * 2 - 1) * wide, 0) * CF(0, 0, -(3 + (far - 3) * (0.4 + 0.6 * k))))
			d:Show(show)
		end
		for i, d in sides do
			d:Set(cf * A(0, (i * 2 - 3) * wide, 0) * CF(0, 0, -(far + 3) / 2))
			d:Show(show * 0.7)
		end
	end
end

-- Where the pet's last leap ended, so the next one starts there and not at its owner's side.
local lastAt = setmetatable({}, { __mode = "k" })
local function startOf(p, cf: CFrame): Vector3
	local last = lastAt[p.who]
	return if last and os.clock() - last.time < 0.35 then last.at else cf.Position
end
local function been(p, at: Vector3)
	lastAt[p.who] = { at = at, time = os.clock() }
end

-- The pet comes down at `goal()` exactly after `seconds`. high: of its leap; under: it goes through the ground.
local function leapTo(p, goal: () -> Vector3, seconds: number, high: number, under: boolean?)
	local from
	local crouch = math.min(seconds * 0.35, 0.25)
	act(p, seconds + 0.5, function(t, cf)
		from = from or startOf(p, cf)
		local g = goal()
		local way = flat(g - from, cf.LookVector)
		if t < crouch then
			local k = t / crouch
			return CFrame.lookAlong(from + V(0, if under then -3.6 * In(k) else -0.4 * k, 0), way) * A(if under then -0.7 * k else -0.25 * k, 0, 0)
		elseif t < seconds then
			local k = (t - crouch) / (seconds - crouch)
			if under then
				return CFrame.lookAlong(from:Lerp(g, k) - V(0, 3.6 * (1 - K(k, 0.9, 0.1)), 0), way)
			end
			local at = from:Lerp(g, if high > 12 then K(k, 0.1, 0.5) else k)
			return CFrame.lookAlong(at + V(0, sin((if high > 12 then k ^ 1.6 else k) * pi) * high, 0), way) * A(0.4 - k * (if high > 12 then 1.4 else 0.9), 0, 0)
		elseif t < seconds + 0.2 then
			been(p, g)
			local k = K(t, seconds, 0.2)
			return CFrame.lookAlong(g + V(0, if under then sin(k * pi) * 3 else 0, 0), way) * A(if under then 0.5 * sin(k * pi) else 0, 0, 0)
		end
		local k = K(t, seconds + 0.2, 0.3)
		return CFrame.lookAlong(g:Lerp(cf.Position, Out(k)) + V(0, sin(k * pi) * 1.5, 0), cf.LookVector)
	end)
end
local function hop(p, seconds: number, high: number, lean: number?)
	act(p, seconds, function(t, cf)
		local k = sin(K(t, 0, seconds) * pi)
		return cf * CF(0, k * high, 0) * A((lean or 0.3) * k, 0, 0)
	end)
end

------------------------------------------------ close by
-- (a kick or a punch has no teeth)
local KICK = { NightmareStallion1 = true, CometJackrabbit1 = true, DarksideGorilla1 = true }
function MOVE.bite(p, fx, m)
	local target = World.RootOf(World.ModelOf(fx.target))
	local at = if target then target.Position else fx.position
	local way = lookOf(p)
	local long = m.range > 14 -- a tongue, or a bite from afar: the pet stays home
	local a = Stage.Act(0.5)
	local low, high
	if not KICK[m.id] then
		low, high = a:Prop(teeth(p.c, 4, 1.7)), a:Prop(teeth(p.c, 4, 1.7))
	end
	local bits, n = {}, Stage.Few(3)
	for i = 1, n do
		bits[i] = thing(a, p, m, i)
	end
	a:At(0.09, function()
		Shapes.Star(at, p.c.g, if m.slot == 1 then 4.5 else 6, 0.16)
		flourish(p, at - HIP, 2.6)
	end)
	a.step = function(t)
		if target and target.Parent then
			at = target.Position
		end
		if low and high then
			local shut = K(t, 0.03, 0.07)
			local cf = CFrame.lookAlong(at, way)
			low:Set(cf * CF(0, -2.2 + shut * 1.2, 0), Back(K(t, 0, 0.08)))
			high:Set(cf * CF(0, 2.6 - shut * 1.4, 0) * A(0, 0, pi), Back(K(t, 0, 0.08)))
			low:Show(1 - K(t, 0.16, 0.16))
			high:Show(1 - K(t, 0.16, 0.16))
		end
		for i, th in bits do
			local k = Out(K(t, 0.08, 0.4))
			local w = (i / n - 0.5) * 2.2
			th:Set(CFrame.lookAlong(at, way) * A(0, w, 0) * CF(0, k * 1.4 - k * k * 2, -1 - k * 3.6) * A(t * 8, i, 0), (if t < 0.08 then 0.02 else 1 - k * 0.6) * FLY[m.prop] * 0.7)
		end
	end
	if long and m.prop == "spire" and p.root then -- the lizard's tongue
		local links = {}
		for i = 1, 6 do
			links[i] = a:Box(V(0.7, 0.35, 3), if i == 6 then p.c.g else p.c.l)
		end
		local step = a.step
		a.step = function(t)
			step(t)
			local from = p.root.Position + way
			local k = K(t, 0, 0.07) * (1 - K(t, 0.2, 0.2))
			for i, th in links do
				local spot = from:Lerp(at, k * (i - 0.5) / 6)
				th:Set(CFrame.lookAlong(spot, flat(at - from, way)), 1)
				th:Show(if k > 0.02 then 1 else 0)
			end
		end
		return
	end
	pounce(p, function()
		return at - HIP - way * 2
	end, 0.09, 0.08, 0.26, 1.2)
end

function MOVE.claw(p, fx, m)
	local gap = m.gap or 0
	local a = Stage.Act((m.beats - 1) * gap + 0.42)
	local root = p.root
	local way = flat(fx.direction or lookOf(p), lookOf(p))
	local wide = math.rad(math.min(m.cone, 70))
	local blades = {}
	for i = 1, m.beats do
		blades[i] = {}
		for q = 1, if m.beats > 2 then 2 else 3 do
			blades[i][q] = thing(a, p, m, q)
		end
	end
	a:At(0.05, function()
		flourish(p, fx.position - HIP + way * m.range * 0.6, 3)
	end)
	a.step = function(t)
		local at = if root and root.Parent then root.Position else fx.position
		for i, set in blades do
			local side = if i % 2 == 0 then 1 else -1
			for q, th in set do
				local k = K(t, (i - 1) * gap + (q - 1) * 0.028, 0.15)
				if k <= 0 then
					th:Hide()
				else
					local w = side * wide * (1 - 2 * Out(k))
					th:Set(CFrame.lookAlong(at, way) * A(0, w, 0) * CF(0, 0.2 + side * (0.5 - k) * 1.4, -m.range * 0.62) * A(0, -side * pi / 2, side * 0.5), FLY[m.prop] * (1.35 - q * 0.2))
					th:Show((1 - K(t, (i - 1) * gap + 0.12, 0.2)) * (1.2 - q * 0.3))
				end
			end
		end
	end
	act(p, (m.beats - 1) * gap + 0.42, function(t, cf)
		local at = if root and root.Parent then root.Position - HIP else cf.Position
		local out = K(t, 0, 0.08) * (1 - K(t, (m.beats - 1) * gap + 0.2, 0.22))
		local beat = math.min(m.beats, math.floor(t / math.max(gap, 0.01)) + 1)
		if m.beats == 1 then
			beat = 1
		end
		local k = K(t, (beat - 1) * gap, 0.16)
		local side = if beat % 2 == 0 then 1 else -1
		return CFrame.lookAlong(cf.Position:Lerp(at + way * 3.6, Out(out)), way) * CF(0, sin(k * pi) * 0.7 * out, 0) * A(0.2 * out, side * (0.9 - 1.8 * k) * out, 0)
	end)
end

function MOVE.peck(p, fx, m)
	local target = World.RootOf(World.ModelOf(fx.target))
	local way = flat(fx.direction or lookOf(p), lookOf(p))
	local gap = m.gap or 0.2
	local total = (m.beats - 1) * gap + 0.35
	local a = Stage.Act(total)
	keep(p.who, m.id, a)
	local at = if target then target.Position else fx.position + way * m.range * 0.6
	local beaks = { thing(a, p, m, 1), thing(a, p, m, 2) }
	for i = 1, m.beats do
		a:At((i - 1) * gap + 0.03, function()
			Shapes.Star(at + V((i % 2 - 0.5) * 1.2, (i % 3 - 1) * 0.7, 0), p.c.g, if i == m.beats then 5 else 3, 0.13)
			if i == m.beats then
				flourish(p, at - HIP, 2.4)
			end
		end)
	end
	a.step = function(t)
		if target and target.Parent then
			at = target.Position
		end
		local beat = math.min(m.beats, math.floor(t / gap) + 1)
		local k = K(t, (beat - 1) * gap, math.min(gap, 0.22))
		for i, th in beaks do
			if (beat - 1) % 2 + 1 == i then
				local cf = CFrame.lookAlong(at - way * (0.6 + 2.4 * (if k < 0.25 then 1 - k * 4 else k * 0.6)), way) * A(0, 0, (beat % 3 - 1) * 0.5) * CF((beat % 2 - 0.5) * 1.1, (beat % 3 - 1) * 0.6, 0)
				th:Set(thrown(cf, m.prop, 0), FLY[m.prop])
				th:Show(1 - K(k, 0.6, 0.4))
			else
				th:Hide()
			end
		end
	end
	act(p, total, function(t, cf)
		if a.done and t < total - 0.1 then
			return cf
		end
		local beat = math.min(m.beats, math.floor(t / gap) + 1)
		local k = K(t, (beat - 1) * gap, gap)
		local home = K(t, total - 0.22, 0.22)
		local near = at - HIP - way * (2.6 + 1.6 * sin(k * pi))
		return CFrame.lookAlong(cf.Position:Lerp(near, Out(K(t, 0, 0.06))):Lerp(cf.Position, home) + V(0, 1.2 * (1 - home), 0), way) * A(-0.45 * cos(k * pi) * (1 - home), 0, 0)
	end)
end

function MOVE.spin(p, fx, m)
	local root = p.root
	local a = Stage.Act(0.62)
	local n = Stage.Few(8)
	local list = {}
	for i = 1, n do
		list[i] = thing(a, p, m, i)
	end
	local at = fx.position - HIP
	Shapes.Ring(at + V(0, 0.2, 0), UP, p.c.g, 4, m.radius * 2, 0.3, 24)
	flourish(p, at, m.radius * 0.8)
	a.step = function(t)
		local k = Out(K(t, 0, 0.26))
		for i, th in list do
			local w = i / n * 2 * pi + t * 9
			th:Set(CF(at) * A(0, w, 0) * CF(0, 1.4, -(1.5 + (m.radius - 2) * k)) * A(0, -pi / 2, 0) * (AHEAD[m.prop] or CF()), FLY[m.prop] * 1.15 * math.max(0.05, 1 - K(t, 0.4, 0.22)))
		end
	end
	act(p, 0.62, function(t, cf)
		local mid = if root and root.Parent then root.Position - HIP else at
		local k = K(t, 0, 0.42)
		local w = k * 2 * pi
		local home = K(t, 0.42, 0.2)
		local spot = mid + V(sin(w), 0, cos(w)) * m.radius * 0.6
		return (CFrame.lookAlong(cf.Position:Lerp(spot, K(t, 0, 0.05)):Lerp(cf.Position, home) + V(0, 0.4, 0), V(cos(w), 0, -sin(w))) * A(-t * 20 * (1 - home), 0, 0))
	end)
end

function MOVE.roar(p, fx, m)
	local way = flat(fx.direction or lookOf(p), lookOf(p))
	local a = Stage.Act(0.6)
	local rows = {}
	local wide = math.rad(m.cone) * 0.85
	for q = 1, 3 do
		rows[q] = {}
		for i = 1, Stage.Few(4) do
			rows[q][i] = thing(a, p, m, q + i)
		end
	end
	a:At(0.04, function()
		flourish(p, fx.position - HIP + way * 4, 3)
	end)
	a.step = function(t)
		for q, row in rows do
			local k = Out(K(t, (q - 1) * 0.08, 0.34))
			for i, th in row do
				if t < (q - 1) * 0.08 then
					th:Hide()
				else
					local w = (if #row == 1 then 0 else (i - 1) / (#row - 1) * 2 - 1) * wide
					local cf = CFrame.lookAlong(fx.position - V(0, 0.8, 0), way) * A(0, w, 0) * CF(0, 0, -(2.5 + (m.range - 2) * k))
					th:Set(thrown(cf, m.prop, t * 0.5), FLY[m.prop] * (0.5 + 0.75 * k))
					th:Show(1 - k ^ 4)
				end
			end
		end
	end
	local root = p.root
	act(p, 0.55, function(t, cf)
		local at = if root and root.Parent then root.Position - HIP + way * 2.5 else cf.Position
		local k = K(t, 0, 0.05) * (1 - K(t, 0.32, 0.23))
		return CFrame.lookAlong(cf.Position:Lerp(at, Out(k)), way) * CF(0, 0, -0.6 * k) * A(-0.25 * k, 0, sin(t * 70) * 0.05 * k)
	end)
end

------------------------------------------------ it stays for a while
function MOVE.ambush(p, fx, m)
	MOVE.slip(p, fx, m)
end

------------------------------------------------ tricks
local TEETH = { rock = true, jaw = true }
function MOVE.hold(p, fx, m)
	local seconds = tonumber(fx.duration) or 1
	local target = World.RootOf(World.ModelOf(fx.target))
	if not target then
		return
	end
	local a = Stage.Act(seconds + 0.25)
	local at = target.Position
	a:At(0.09, function()
		Shapes.Star(at, p.c.g, 5, 0.16)
		flourish(p, at - HIP, 2.8)
	end)
	if TEETH[m.prop] then
		local low, high = a:Prop(teeth(p.c, 5, 2.5)), a:Prop(teeth(p.c, 5, 2.5))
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
	else
		-- they grow in a ring around the enemy's legs and lean in: the enemy itself stays in sight
		local list = {}
		for i = 1, 6 do
			list[i] = thing(a, p, m, i)
		end
		a.step = function(t)
			if target.Parent then
				at = target.Position
			end
			local shut = K(t, 0, 0.14) * (1 - K(t, seconds, 0.16))
			for i, th in list do
				local w = i / 6 * 2 * pi + (if m.prop == "glyph" then t * 1.2 else 0)
				local cf, s = standing(at - HIP + V(sin(w), 0, cos(w)) * (3.4 - shut * 1.5), m.prop, w, Back(shut), 0.75)
				th:Set(cf * A(if m.prop == "glyph" then 0 else 0.35 * shut, 0, 0), s)
				th:Show(1 - K(t, seconds + 0.04, 0.2))
			end
		end
	end
	if m.range <= 14 then
		pounce(p, function()
			return at - HIP - lookOf(p) * 2.2
		end, 0.1, seconds - 0.1, 0.25, 1)
	else -- from afar: it stamps, and stares
		hop(p, 0.4, 0.6)
	end
end

function MOVE.guard(p, fx, m)
	local seconds = tonumber(fx.duration) or 1.5
	local double = m.hits >= 2
	local a = Stage.Act(seconds + 0.4)
	keep(p.who, m.id, a)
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
function MOVE.barrier(p, fx, m)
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

function MOVE.shockwave(p, fx, m)
	local at = fx.position - HIP
	local R = m.radius
	local a = Stage.Act(0.7)
	local bits = {}
	local rim = {}
	for i = 1, Stage.Few(9) do
		rim[i] = thing(a, p, m, i)
	end
	flourish(p, at, R * 0.8)
	for ring = 1, 2 do
		for i = 1, 4 + ring * 3 do
			table.insert(bits, { th = a:Prop(Props.slab({ m = p.c.d, l = p.c.m })), w = i / (4 + ring * 3) * 2 * pi + ring, r = R * ring / 3.3, at = ring * 0.05 })
		end
	end
	Shapes.Ring(at, UP, p.c.g, 3, R * 2, 0.3, 22)
	Shapes.Dust(at, UP, World.GroundUnder(nil, fx.position).color, 9, 24, 4, 82)
	a.step = function(t)
		for _, b in bits do
			local k = Pop(t, b.at, 0.08, 0.1, 0.25)
			b.th:Set(CF(at) * A(0, b.w, 0) * CF(0, -0.3 + k * 0.5, -b.r) * A(0.35, 0, 0), math.max(0.02, k * 0.62))
		end
		-- what the pet is made of jumps up along the edge (inwards when it pulls)
		for i, th in rim do
			local k = Pop(t, 0.13, 0.08, 0.08, 0.26)
			local w = i / #rim * 2 * pi
			local r = if m.inward then R * (0.9 - 0.45 * Out(K(t, 0.1, 0.4))) else R * 0.88
			th:Set(standing(at + V(sin(w) * r, 0, cos(w) * r), m.prop, w, k, 0.7))
		end
	end
end

function MOVE.ram(p, fx, m)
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
	Shapes.Star(at, p.c.g, 7, 0.18)
	Shapes.Ring(at, -way, p.c.l, 2, 9, 0.26, 26)
	flourish(p, at - HIP, 3)
	local n = Stage.Few(4)
	local bits = {}
	for i = 1, n do
		bits[i] = thing(a, p, m, i)
	end
	a.step = function(t)
		for i, th in bits do
			local k = Out(K(t, 0, 0.42))
			th:Set(CFrame.lookAlong(at, way) * A(0, (i - (n + 1) / 2) * 0.42, 0) * CF(0, -0.6 + sin(k * pi) * 1.8, -1 - k * 6) * A(t * 9, i, 0), FLY[m.prop] * (1 - k * 0.55))
		end
		for i, th in list do
			local k = K(t, i * 0.04, 0.3)
			th:Set(CFrame.lookAlong(at, way) * CF(0, (i - 2) * 1.1, 1 - Out(k) * 7), 0.7 + k * 0.6)
			th:Show((1 - k) * math.min(1, k * 8))
		end
	end
end

function MOVE.pull(p, fx, m)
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
	local ends = {}
	for i = 1, 3 do
		ends[i] = thing(a, p, m, i)
	end
	Shapes.Star(target.Position, p.c.g, 5, 0.16)
	flourish(p, target.Position - HIP, 2.6)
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
		for i, th in ends do
			th:Set(CF(to) * A(0, i / 3 * 2 * pi + t * 9, 0) * CF(0, 0, -2) * (AHEAD[m.prop] or CF()), FLY[m.prop] * 0.8)
			th:Show(1 - after)
		end
	end
end

function MOVE.interrupt(p, fx, m)
	local R = m.radius
	local at = fx.position
	local a = Stage.Act(0.62)
	flourish(p, at - HIP, 3)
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

function MOVE.trap(p, fx, m)
	local seconds = tonumber(fx.duration) or 6
	local target = World.RootOf(World.ModelOf(fx.target))
	if target then
		local old = kept(p.who, m.id)
		if old then
			old:Stop()
		end
		MOVE.hold(p, fx, setmetatable({ range = 99, prop = if m.prop == "web" then "moon" else m.prop }, { __index = m }))
		return
	end
	local at = fx.position
	local a = Stage.Act(seconds + 0.3)
	keep(p.who, m.id, a)
	local mark = a:Circle(m.radius, p.edge, p.c.d, 14)
	local web = m.prop == "web"
	local halves = if web then {} else { a:Prop(teeth(p.c, 6, 2.6)), a:Prop(teeth(p.c, 6, 2.6)) }
	local net = if web then thing(a, p, m) else nil
	local heart = a:Box(V(1.1, 0.4, 1.1), p.c.g, N)
	a.step = function(t)
		local up = Back(K(t, 0, 0.2)) * (1 - K(t, seconds, 0.25))
		mark:Set(at, 0.01, 0.8 * K(t, 0, 0.2) * (1 - K(t, seconds, 0.25)))
		for i, h in halves do
			h:Set(CF(at) * A(0, (i - 1) * pi, 0) * CF(0, 0.3, -0.2) * A(-0.12, 0, 0), math.max(0.03, up))
		end
		if net then
			net:Set(CF(at + V(0, 0.12, 0)) * A(0, 0.3, 0), math.max(0.03, up * m.radius / 3))
		end
		heart:Set(CF(at + V(0, 0.35, 0)) * A(0, t * 1.5, 0), math.max(0.03, up * (0.9 + sin(t * 5) * 0.1)))
	end
	act(p, 0.35, function(t, cf)
		return cf * CF(0, sin(K(t, 0, 0.35) * pi) * 1.2, 0) * A(-0.3 * sin(K(t, 0, 0.35) * pi), 0, 0)
	end)
end

function MOVE.retreat(p, fx, m)
	local seconds = tonumber(fx.duration) or 2.5
	local R = m.cloudRadius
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

function MOVE.slip(p, fx, m)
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
	flourish(p, from - HIP, 2.4)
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

function MOVE.leap(p, fx, m)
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
	flourish(p, begin, 2.6)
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

function MOVE.buff(p, fx, m)
	local seconds = tonumber(fx.duration)
	local model = World.ModelOf(p.who)
	if not seconds then
		-- the lit punch is coming: the fire jumps out of the hand
		local a = kept(p.who, m.id)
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
	keep(p.who, m.id, a)
	flourish(p, hand.Position - HIP, 2.2)
	local fire = thing(a, p, m)
	local small = GROW[m.prop] * 0.8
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
		fire:Set(CF(hand.Position - V(0, 0.4, 0)) * A(0, t * 4, 0), math.max(0.03, small * k * big))
		for i, e in ring do
			e:Set(CF(hand.Position) * A(0, i / #ring * 2 * pi + t * 5, 0) * CF(0, 0.2, -1.5 * big) * A(0.4, 0, 0), math.max(0.03, k))
		end
	end
	act(p, 0.4, function(t, cf)
		return cf * CF(0, sin(K(t, 0, 0.4) * pi) * 0.8, 0) * A(0.35 * sin(K(t, 0, 0.4) * pi), 0, 0)
	end)
end

function MOVE.fade(p, fx, m)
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

function MOVE.upheaval(p, fx, m)
	burst(p, m, fx.position, m.radius)
end

function MOVE.mark(p, fx, m)
	local seconds = tonumber(fx.duration) or 6
	local root = p.root
	if not root then
		return
	end
	local a = Stage.Act(seconds + 0.2)
	keep(p.who, m.id, a)
	flourish(p, root.Position, 2)
	local list = {
		{ V(1.1, 1.1, 0.35), CF() * A(0, 0, 0.785), p.c.g, N },
		{ V(0.6, 0.6, 0.45), CF() * A(0, 0, 0.785), p.c.d },
	}
	for i = 0, 3 do
		table.insert(list, { V(0.3, 0.8, 0.3), A(0, 0, i * pi / 2) * CF(0, 1.35, 0), if p.rich then p.c.g else p.c.l, N })
	end
	local sign = a:Prop(list)
	local own = thing(a, p, m)
	a.step = function(t)
		if not root.Parent then
			return
		end
		-- slams in big, then waits small above the head
		local k = K(t, 0, 0.22)
		local after = K(t, seconds, 0.2)
		sign:Set(CF(root.Position + V(0, 4.4 + sin(t * 3) * 0.12, 0)) * A(0, t * 2.2, 0), (2.4 - 1.6 * Out(k)) * (1 - after))
		sign:Show(math.min(1, k * 4))
		-- the pet's own sign comes with it, and goes
		own:Set(CF(root.Position + V(0, 4.4, 0)) * A(0, t * -4, 0), FLY[m.prop] * (1.2 + Out(K(t, 0, 0.5)) * 1.2))
		own:Show(1 - K(t, 0.2, 0.3))
	end
	act(p, 0.5, function(t, cf)
		return cf * A(0.4 * sin(K(t, 0, 0.5) * pi), 0, 0)
	end)
end

----------------------------------------------------------------------------------------------
-- Before it happens
----------------------------------------------------------------------------------------------
local WINDUP = {}
local function ready(p, _, seconds, way) -- low, and ready to jump
	act(p, seconds, function(t, cf)
		local k = Out(K(t, 0, seconds))
		return CFrame.lookAlong(cf.Position, way) * CF(0, -0.35 * k, 0.9 * k) * A(-0.2 * k, 0, sin(t * 40) * 0.03)
	end)
end
for _, kind in { "bite", "peck", "spit", "hold", "trap", "cloud", "orbit", "barrier" } do
	WINDUP[kind] = ready
end
local function inFront(p, fx, seconds, way, m) -- where the claws or the roar will reach
	local a = Stage.Act(seconds + 0.16)
	local mark = fan(a, p, m)
	local root = p.root
	a.step = function(t)
		local at = if root and root.Parent then root.Position else fx.position
		mark(at - HIP, way, K(t, 0, seconds), K(t, 0, 0.08) * (1 - K(t, seconds, 0.14)))
	end
	act(p, seconds + 0.12, function(t, cf) -- it draws back and stands up
		local k = Out(K(t, 0, seconds))
		return CFrame.lookAlong(cf.Position, way) * CF(0, 0.3 * k, 0.8 * k) * A(0.4 * k, 0, sin(t * 45) * 0.03 * k)
	end)
end
WINDUP.claw, WINDUP.roar = inFront, inFront
function WINDUP.spin(p, fx, seconds, _, m)
	local root = p.root
	local a = Stage.Act(seconds + 0.15)
	local mark = a:Circle(m.radius, p.edge, p.c.m)
	local signs = {}
	for i = 1, if m.prop == "glyph" then Stage.Few(8) else 0 do -- the lioness writes them one by one
		signs[i] = thing(a, p, m, i)
	end
	a.step = function(t)
		local at = (if root and root.Parent then root.Position else fx.position) - HIP
		mark:Set(at, K(t, 0, seconds), 1 - K(t, seconds, 0.12))
		for i, th in signs do
			local w = i / #signs * 2 * pi
			th:Set(CF(at + V(sin(w) * m.radius * 0.75, 0.3, cos(w) * m.radius * 0.75)) * A(0, w, 0), math.max(0.02, Back(K(t, seconds * 0.8 * (i - 1) / #signs, 0.12))))
			th:Show(1 - K(t, seconds, 0.12))
		end
	end
	act(p, seconds + 0.1, function(t, cf)
		local k = K(t, 0, seconds)
		return cf * CF(0, -0.3 * k, 0) * A(0, k * k * 2 * pi, 0)
	end)
end
function WINDUP.ram(p, _, seconds, way, m) -- runs up beside its owner, and through
	local root = p.root
	local a = Stage.Act(seconds + 0.2)
	local mark = a:Lane(if m.cone >= 70 then 2.6 else 1.8, m.range, p.edge, p.c.m)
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
function WINDUP.pull(p, _, seconds, way) -- turns its back, then whips round
	act(p, seconds + 0.3, function(t, cf)
		local wind = K(t, 0, seconds * 0.7)
		local whip = Out(K(t, seconds * 0.75, seconds * 0.25 + 0.05))
		return CFrame.lookAlong(cf.Position + V(0, sin(whip * pi) * 1, 0), way) * A(0, -1.2 * wind + 1.2 * whip + whip * 2 * pi, 0)
	end)
end
function WINDUP.shockwave(p, fx, seconds, _, m) -- high up, and down with all its weight
	local root = p.root
	local a = Stage.Act(seconds + 0.15)
	local mark = a:Circle(m.radius or m.distance, p.edge, p.c.m)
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
WINDUP.ring = WINDUP.shockwave
function WINDUP.upheaval(p, _, seconds)
	act(p, seconds + 0.25, function(t, cf)
		local k = K(t, 0, seconds + 0.05)
		return cf * CF(0, sin(k * pi) * 2, 0) * A(0.45 * sin(k * pi) - 0.2 * K(t, seconds, 0.1) * (1 - K(t, seconds + 0.1, 0.15)), 0, 0)
	end)
end

----------------------------------------------------------------------------------------------
-- The parts of an attack, as the server tells them (`fx.what`)
----------------------------------------------------------------------------------------------
local LOOK = {}

-- "spot": something lands here in fx.duration seconds.
function LOOK.spot(p, fx, m, seconds)
	local beat = fx.beat or 1
	local at = fx.position
	local a = Stage.Act(seconds + 0.12)
	keep(p.who, m.id .. "/mark" .. beat, a)
	local mark = a:Circle(m.radius, p.edge, p.c.d, if m.radius < 5 then 14 else nil)
	if m.kind == "upheaval" then
		a.step = function(t)
			mark:Set(at, K(t, 0, seconds), 1 - K(t, seconds, 0.1))
		end
		return
	end
	if m.kind == "pounce" then
		a.step = function(t)
			mark:Set(at, K(t, 0, seconds), 1 - K(t, seconds, 0.1))
		end
		leapTo(p, function()
			return at
		end, seconds, if m.range > 25 then 9 else 6)
	else -- rain: it falls the last moment, stings shoot up instead
		local falls = m.prop ~= "sting"
		local drop = if falls then thing(a, p, m, beat) else nil
		local from = if m.prop == "bolt" then 0.09 else 0.32
		a.step = function(t)
			mark:Set(at, K(t, 0, seconds), 1 - K(t, seconds, 0.1))
			if drop then
				local k = K(t, seconds - from, from)
				if k <= 0 or k >= 1 then
					drop:Hide()
				elseif m.prop == "bolt" then
					drop:Set(CF(at + V(0, 9 * (1 - k), 0)), 1.5)
				else
					drop:Set(CF(at + V(0, 22 * (1 - k), 0)) * A(t * 5, beat, 0), GROW[m.prop] * 1.1)
				end
			end
		end
		if beat == 1 then -- the pet calls it down
			act(p, seconds + 0.4, function(t, cf)
				local k = Out(K(t, 0, 0.2)) * (1 - K(t, seconds + 0.1, 0.3))
				return cf * CF(0, 0.5 * k, 0) * A(0.55 * k, 0, sin(t * 40) * 0.04 * k)
			end)
		end
	end
	burst(p, m, at, m.radius * (if m.beats > 3 then 0.8 else 1), seconds, m.id .. "/hit" .. beat)
end

-- "hunt": the spot runs after the enemy; "lock": now it stands still, and in fx.duration it comes.
function LOOK.hunt(p, fx, m, seconds)
	local target = World.RootOf(World.ModelOf(fx.target))
	local under = m.kind == "burrow"
	local a = Stage.Act(seconds + 0.5)
	keep(p.who, m.id .. "/hunt", a)
	a.goal = fx.position
	local mark = a:Circle(m.radius, p.edge, p.c.d)
	local heap = {}
	local earth = World.GroundUnder(nil, fx.position + UP).color
	for i = 1, if under then 4 else 0 do
		heap[i] = a:Prop(Props.slab({ m = earth, l = earth:Lerp(p.c.m, 0.4) }))
	end
	a.step = function(t)
		if not a.lockAt and target and target.Parent then
			a.goal = target.Position - HIP
		end
		local over = if a.hitAt then K(t, a.hitAt, 0.1) else 0
		mark:Set(a.goal, if a.lockAt then 0.25 + 0.75 * K(t, a.lockAt, math.max(0.05, a.hitAt - a.lockAt)) else 0.12, (if a.lockAt then 1 else 0.6) * (1 - over))
		local home = p.root and p.root.Position - HIP or a.goal
		local k = K(t, 0.25, math.max(0.1, seconds - 0.35))
		for i, th in heap do
			local back = math.max(0, k - (i - 1) * 0.07)
			th:Set(CF(home:Lerp(a.goal, back) + V(0, -0.25 + abs(sin(t * 16 + i)) * 0.3, 0)) * A(0.2, i * 1.3, 0), (0.85 - i * 0.13) * (1 - over) * K(t, 0.2, 0.1))
		end
	end
	leapTo(p, function()
		return a.goal
	end, seconds, if under then 0 else 20, under)
end
function LOOK.lock(p, fx, m, seconds)
	local a = kept(p.who, m.id .. "/hunt")
	if a then
		a.goal = fx.position
		a.lockAt = os.clock() - a.from
		a.hitAt = a.lockAt + seconds
	end
	burst(p, m, fx.position, m.radius, seconds, m.id .. "/hit")
end

-- "run": straight ahead in fx.duration seconds. The pet itself charges; for a "line" things burst up.
function LOOK.run(p, fx, m, seconds)
	local way = flat(fx.direction or lookOf(p), lookOf(p))
	local at = fx.position
	local lanes = m.lanes or { 0 }
	local need = m.distance / m.speed
	local right = way:Cross(UP)
	local a = Stage.Act(seconds + need + 0.55)
	keep(p.who, m.id .. "/run" .. (fx.beat or 1), a)
	local marks, list = {}, {}
	for i, lane in lanes do
		marks[i] = a:Lane(m.half, m.distance, p.edge, p.c.d)
		local n = Stage.Few(math.floor(m.distance / (if m.kind == "line" then 4 elseif m.beats > 1 then 6 else 5)))
		for q = 1, n do
			table.insert(list, { th = thing(a, p, m, q), lane = lane, d = (q - 0.4) / n * m.distance, turn = q * 1.7 })
		end
	end
	local line = m.kind == "line"
	a:At(seconds, function()
		flourish(p, at + way * 3, 2.6)
		if line then
			Shapes.Dust(at + way * 2, UP, World.GroundUnder(nil, at + UP).color, 6, 16, 3, 80)
		end
	end)
	a.step = function(t)
		local over = K(t, seconds + need, 0.15)
		for i, lane in lanes do
			marks[i]:Set(CFrame.lookAlong(at + right * lane, way), K(t, 0, seconds), K(t, 0, 0.08) * (1 - over) * (if t > seconds then 0.45 else 1))
		end
		for _, e in list do
			local k = Pop(t, seconds + e.d / m.speed, 0.08, 0.1, 0.28)
			local side = if line then 0 else (e.turn % 2 - 1) * m.half * 0.8
			e.th:Set(standing(at + way * e.d + right * (e.lane + side), m.prop, e.turn, k, if line then 1 else 0.55))
		end
	end
	local from
	if line then
		hop(p, seconds + 0.25, 2.6, 0.5)
		return
	end
	local total = seconds + need + 0.35
	act(p, total, function(t, cf)
		from = from or startOf(p, cf)
		if t < seconds then -- draws back at its start, scraping
			local k = Out(K(t, 0, math.min(0.2, seconds)))
			local set = at - way * (1.4 * K(t, 0, seconds))
			return CFrame.lookAlong(from:Lerp(set, k) + V(0, sin(k * pi) * 0.8, 0), way) * A(-0.25 * k, 0, sin(t * 40) * 0.05)
		elseif t < seconds + need then
			local front = at + way * (t - seconds) * m.speed
			been(p, front)
			local rolls = m.prop == "ore" or m.id == "GeodePangolin3" or m.id == "BrookOtter3"
			return CFrame.lookAlong(front + V(0, if rolls then 0.6 else abs(sin(t * 24)) * 0.5, 0), way) * A(if rolls then -t * 22 else -0.15, 0, 0)
		end
		local stop = at + way * m.distance
		local k = K(t, seconds + need, 0.35)
		if t < seconds + need + 0.03 then
			been(p, stop)
		end
		return CFrame.lookAlong(stop:Lerp(cf.Position, Out(k)) + V(0, sin(k * pi) * 1.6, 0), if k < 0.5 then way else cf.LookVector)
	end)
end

-- "shot": they fly, each as far as fx.far says; "burst": one of them hit somebody.
function LOOK.shot(p, fx, m)
	local dir = flat(fx.direction or lookOf(p), lookOf(p))
	local from = fx.position
	local fars = if type(fx.far) == "table" then fx.far else { m.range }
	local a = Stage.Act(m.range / m.speed * (if m.back then 3 else 1) + 0.3)
	a.ended = {}
	keep(p.who, m.id .. "/shot", a)
	local list = {}
	for i, far in fars do
		local angle = math.rad((i - (#fars + 1) / 2) * m.spread)
		list[i] = { th = thing(a, p, m, i), way = CFrame.Angles(0, angle, 0):VectorToWorldSpace(dir), far = tonumber(far) or m.range }
		if p.tier >= 2 then -- a short line of light behind it
			list[i].tail = a:Box(V(0.3, 0.3, 2.4 + p.tier * 0.5), p.c.g, N, 0.45)
		end
	end
	local size = FLY[m.prop] * math.clamp(m.radius / 1.6, 0.85, 2.2)
	local L = vfx(p, m)
	for _, s in list do
		s.vfx = Vfx.Tail(L, from, a.life - 0.3, 1.6 + size)
	end
	a.step = function(t)
		for i, s in list do
			local d = t * m.speed
			local at, way = from + s.way * math.min(d, s.far), s.way
			local over = a.ended[i] ~= nil or (not m.back and d >= s.far)
			if m.back and d > s.far then
				local turn = from + s.way * s.far
				local to = if p.root and p.root.Parent then p.root.Position else from
				local gap = to - turn
				over = d - s.far >= gap.Magnitude
				way = flat(gap, -s.way)
				at = turn + gap.Unit * math.min(d - s.far, gap.Magnitude)
			end
			if over then
				if not s.over then
					s.over = true
					s.vfx.Stop()
					Vfx.Hit(L, at, 3.5)
					if not m.back then
						Shapes.Star(at, p.c.g, 3.4, 0.14)
					end
				end
				s.th:Hide()
				if s.tail then
					s.tail:Hide()
				end
			else
				s.th:Set(thrown(CFrame.lookAlong(at, way), m.prop, t), size * (0.6 + 0.4 * K(t, 0, 0.08)))
				s.vfx.Move(CF(at))
				if s.tail then
					s.tail:Set(CFrame.lookAlong(at - way * 2.4, way))
				end
			end
		end
	end
	act(p, 0.4, function(t, cf)
		local k = K(t, 0, 0.4)
		return CFrame.lookAlong(cf.Position + dir * sin(k * pi) * 1.4 + V(0, sin(k * pi) * 0.8, 0), dir) * A(-0.5 * sin(k * pi), 0, 0)
	end)
end
function LOOK.burst(p, fx, m)
	local a = kept(p.who, m.id .. "/shot")
	if a and not m.back then
		a.ended[fx.beat or 1] = true
	end
	Shapes.Star(fx.position, p.c.g, 5, 0.16)
	flourish(p, fx.position - HIP, 2.4)
end

-- "ring": it grows along the ground, low enough to jump over.
function LOOK.ring(p, fx, m)
	local at = fx.position
	local need = m.distance / m.speed
	local a = Stage.Act(need + 0.25)
	keep(p.who, m.id .. "/ring" .. (fx.beat or 1), a)
	local n = Stage.Few(16)
	local list = {}
	for i = 1, n do
		list[i] = thing(a, p, m, i)
	end
	local band = {}
	for i = 1, 20 do
		band[i] = a:Box(V(1, 0.4, 0.45), p.c.g, N, 0.8)
	end
	flourish(p, at, 3)
	Shapes.Dust(at, UP, World.GroundUnder(nil, at + UP).color, 6, 18, 3, 82)
	a.step = function(t)
		local r = math.max(1.2, math.min(t, need) * m.speed)
		local over = K(t, need, 0.25)
		for i, th in list do
			local w = i / n * 2 * pi
			local cf, s = standing(at + V(sin(w) * r, 0, cos(w) * r), m.prop, w, (0.7 + 0.3 * sin(t * 20 + i * 2)) * (1 - over), 0.62)
			th:Set(cf, s)
		end
		for i, th in band do
			th:Size(V(2 * pi * r / 20 * 0.8, 0.4, 0.45))
			th:Set(CF(at + V(0, 0.3, 0)) * A(0, (i + 0.5) / 20 * 2 * pi, 0) * CF(0, 0, -r))
			th:Show(1 - over)
		end
	end
	if (fx.beat or 1) > 1 then
		hop(p, 0.35, 1.6)
	end
end

function LOOK.orbit(p, fx, m, seconds)
	local a = Stage.Act(seconds + 0.25)
	keep(p.who, m.id, a)
	local root = p.root
	local mark = a:Circle(m.radius, p.edge, p.c.d)
	local runs = m.prop == "print" -- the dog itself runs round and leaves its prints
	local n = if runs then 7 else Stage.Few(5)
	local list = {}
	for i = 1, n do
		list[i] = thing(a, p, m, i)
	end
	flourish(p, fx.position - HIP, m.radius * 0.7)
	local pace = 2 * pi / math.max(0.7, seconds / m.beats)
	a.step = function(t)
		local at = (if root and root.Parent then root.Position else fx.position) - HIP
		local show = K(t, 0, 0.15) * (1 - K(t, seconds, 0.2))
		mark:Set(at, 0.01, 0.5 * show)
		for i, th in list do
			local w = if runs then t * pace - i * 0.3 else t * pace + i / n * 2 * pi
			local spot = at + V(sin(w), 0, cos(w)) * m.radius * 0.76
			if runs then
				th:Set(CF(spot + V(0, 0.15, 0)) * A(0, w - pi / 2, 0), GROW.print * math.max(0.02, 1 - i * 0.11))
			else
				th:Set(CF(spot + V(0, 0.4 + sin(t * 6 + i) * 0.35, 0)) * A(0, w, 0), math.max(0.02, FLY[m.prop] * 0.9 * show))
			end
			th:Show(show)
		end
	end
	if runs then
		act(p, seconds + 0.25, function(t, cf)
			if a.done then
				return cf
			end
			local at = (if root and root.Parent then root.Position else fx.position) - HIP
			local w = t * pace
			local out = K(t, 0, 0.12) * (1 - K(t, seconds, 0.25))
			return CFrame.lookAlong(cf.Position:Lerp(at + V(sin(w), 0, cos(w)) * m.radius * 0.76, out) + V(0, abs(sin(t * 20)) * 0.5, 0), V(cos(w), 0, -sin(w)))
		end)
	else
		hop(p, 0.45, 1)
	end
end

function LOOK.cloud(p, fx, m, seconds)
	local at, R = fx.position, m.radius
	local a = Stage.Act(seconds + 0.15)
	keep(p.who, m.id, a)
	local mark = a:Circle(R, p.edge, p.c.m)
	local hot = m.prop ~= "puff"
	local list = {}
	local n = if hot then Stage.Few(7) else 0 -- (fog is drawn smoke: DRESS_LOOK.cloud)
	for i = 1, n do
		local w, far = i * 2.39996, R * 0.8 * math.sqrt(i / n)
		list[i] = { th = thing(a, p, m, i), at = V(cos(w) * far, if hot then 0 else 0.6 + (i * 7 % 3) * 0.7, sin(w) * far), late = i / n * 0.14, phase = i * 1.9 }
	end
	flourish(p, at, R * 0.7)
	a.step = function(t)
		local over = K(t, seconds - 0.35, 0.45)
		mark:Set(at, if hot then 1 else 0.01, 0.75 * K(t, 0, 0.15) * (1 - over))
		for i, e in list do
			local k = Out(K(t, e.late, 0.2)) * (1 - over)
			-- small flames that breathe in the pool
			e.th:Set(standing(at + e.at, m.prop, e.phase, k * (0.45 + 0.4 * math.max(0, sin(t * 4 + e.phase))), 0.8))
		end
	end
	hop(p, 0.4, 1)
end

-- From behind: the pet crouches there, then both strike.
function LOOK.ready(p, fx, m, seconds)
	local way = flat(fx.direction or lookOf(p), lookOf(p))
	inFront(p, fx, seconds, way, setmetatable({ range = m.near, cone = 60 }, { __index = m }))
end
function LOOK.strike(p, fx, m)
	MOVE.claw(p, fx, setmetatable({ range = m.near, cone = 60, beats = 2, gap = 0.12 }, { __index = m }))
end
function LOOK.stop(p, _, m)
	stopAll(p.who, m.id)
	hop(p, 0.2, 0.4)
end
LOOK["end"] = function(p, _, m)
	local a = kept(p.who, m.id)
	if a and not a.burst then
		if a.gone then -- a guard: its plates fly off
			a.gone = math.min(a.gone, os.clock() - a.from)
			a.life = math.min(a.life, a.gone + 0.32)
		else
			a:Stop(0.18)
		end
	end
end

----------------------------------------------------------------------------------------------
-- The drawn effects that go with each kind (Vfx). (burst() and "shot" have theirs where they are made.)
----------------------------------------------------------------------------------------------
local function targetAt(fx): Vector3
	local root = World.RootOf(World.ModelOf(fx.target))
	return if root then root.Position else fx.position
end
local function wayOf(p, fx): Vector3
	return flat(if typeof(fx.direction) == "Vector3" then fx.direction else lookOf(p), lookOf(p))
end
local DRESS = {}
function DRESS.bite(L, p, fx, m)
	Vfx.After(0.09, function()
		local at = targetAt(fx)
		Vfx.Hit(L, at, 5 + L.tier * 0.5)
		if L.tier >= 3 then
			Vfx.Impact(L, at - HIP, 3 + L.tier * 0.4, { small = true, clean = true })
		end
	end)
end
function DRESS.claw(L, p, fx, m)
	local way = wayOf(p, fx)
	for i = 0, m.beats - 1 do
		Vfx.After(i * (m.gap or 0), function()
			local at = if p.root and p.root.Parent then p.root.Position else fx.position
			local cf = CFrame.lookAlong(at, way) * CF(0, 0.6, -m.range * 0.5)
			local side = if i % 2 == 0 then 1 else -1
			local n = if m.beats > 2 then 1 elseif L.tier >= 3 then 3 else 2
			for q = 1, n do
				Vfx.After((q - 1) * 0.04, function()
					Vfx.Slash(L, cf * CF((q - (n + 1) / 2) * 1.4, 0, (q - 1) * 0.5), m.range * 0.95 + L.tier * 0.5, side * (0.6 + q * 0.15))
				end)
			end
		end)
	end
	if L.tier >= 4 then
		Vfx.After(0.1, function()
			Vfx.Impact(L, fx.position - HIP + way * m.range * 0.65, 4, { small = true })
		end)
	end
end
function DRESS.peck(L, p, fx, m)
	for i = 0, m.beats - 1 do
		Vfx.After(i * (m.gap or 0.2) + 0.03, function()
			local last = i == m.beats - 1
			Vfx.Hit(L, targetAt(fx) + V((i % 2 - 0.5) * 1.2, (i % 3 - 1) * 0.7, 0), if last then 5 + L.tier * 0.4 else 3.4)
		end)
	end
end
function DRESS.around(L, p, fx, m)
	Vfx.Impact(L, fx.position - HIP, m.radius * 0.8, { small = m.slot < 3 })
end
DRESS.shockwave = DRESS.around
function DRESS.spin(L, p, fx, m)
	DRESS.around(L, p, fx, m)
	for i = 0, 2 do
		Vfx.After(i * 0.09, function()
			Vfx.Emit("slash", CF(fx.position + V(0, 0.4 + i * 0.5, 0)), { n = 2, size = m.radius * 2.3, life = 0.28, flat = true, spin = 500, color = if i == 1 then L.l else L.g, light = 0.7, fade = "none" })
		end)
	end
end
function DRESS.roar(L, p, fx, m)
	local way = wayOf(p, fx)
	Vfx.Cone(L, CFrame.lookAlong(fx.position + way * 2, way), m.range, math.rad(m.cone) * 0.8)
end
function DRESS.hold(L, p, fx, m)
	local at = targetAt(fx)
	Vfx.Hit(L, at, 5)
	Vfx.Rise(L, at - HIP, 3.2, 3 + L.tier, 0.8)
	Vfx.Mark(Vfx.SWIRL, at - HIP, 4, { color = L.g, seconds = m.hold or 1, spin = 0.8, bright = 1.3 })
end
function DRESS.pull(L, p, fx, m)
	local at = targetAt(fx)
	Vfx.Hit(L, at, 4.5)
	Vfx.Emit("swirl", CF(at - HIP + V(0, 0.8, 0)), { n = 2, size = { 11, 3 }, life = 0.45, flat = true, spin = 700, color = L.g, light = 0.5, fade = "late" })
end
function DRESS.ram(L, p, fx, m)
	local way, at = wayOf(p, fx), targetAt(fx)
	Vfx.Hit(L, at, 7 + L.tier * 0.5)
	Vfx.Impact(L, at - HIP, 5, { small = m.slot < 3 })
	Vfx.Emit("streak", CFrame.lookAlong(at, way) * A(-pi / 2, 0, 0), { n = 10 + L.tier * 2, size = { 8, 1 }, life = { 0.2, 0.35 }, along = true, turn = 90, speed = { 40, 80 }, spread = 22, color = L.l, light = 1, squash = 0.9 })
end
function DRESS.interrupt(L, p, fx, m)
	for i = 0, 2 do
		Vfx.After(i * 0.08, function()
			Vfx.Emit("ring", CF(fx.position - HIP + V(0, 0.6 + i, 0)), { n = 1, size = m.radius * (2.4 - i * 0.5), life = 0.4, flat = true, color = if i == 1 then L.l else L.g, light = 0.7, fade = "none" })
		end)
	end
	Vfx.Hit(L, fx.position, 5 + L.tier * 0.5)
	Vfx.Shake(fx.position, 0.2)
end
function DRESS.trap(L, p, fx, m)
	if fx.target ~= nil then
		Vfx.Impact(L, targetAt(fx) - HIP, m.radius, { small = true })
	else
		Vfx.Mark(Vfx.SWIRL, fx.position, m.radius, { color = L.g, seconds = 1, spin = 0.5 })
	end
end
function DRESS.own(L, p, fx, m) -- something for its owner's body
	Vfx.Charge(Vfx.Look(L.name, p.c, math.min(2, L.tier)), p.root, if p.root then p.root.Position else fx.position, 0.45)
	if L.tier >= 3 then
		Vfx.Emit("ring", CF(fx.position - HIP + V(0, 0.5, 0)), { n = 1, size = 13, life = 0.4, flat = true, color = L.g, light = 0.6, fade = "none" })
	end
end
DRESS.guard, DRESS.barrier, DRESS.buff, DRESS.leap, DRESS.mark = DRESS.own, DRESS.own, DRESS.own, DRESS.own, DRESS.own
function DRESS.away(L, p, fx, m) -- gone in a cloud
	Vfx.Emit("smoke", CF(fx.position - V(0, 1, 0)), { n = 8 + L.tier, size = { 2, 5.5 }, life = { 0.4, 0.8 }, speed = { 5, 14 }, spread = 180, drag = 4, spin = 60, color = L.e.haze or L.l })
	Vfx.Emit(L.e.bit, CF(fx.position), { n = 8 + L.tier * 2, size = { 1.1, 0.2 }, life = { 0.3, 0.6 }, speed = { 10, 26 }, spread = 180, spin = 400, color = L.g, light = 0.6 })
end
DRESS.retreat, DRESS.slip, DRESS.fade = DRESS.away, DRESS.away, DRESS.away

local DRESS_LOOK = {}
function DRESS_LOOK.run(L, p, fx, m, seconds)
	local way = wayOf(p, fx)
	for _, lane in m.lanes or { 0 } do
		Vfx.Travel(L, CFrame.lookAlong(fx.position + way:Cross(UP) * lane, way), m.distance, m.speed, seconds, m.half)
	end
end
function DRESS_LOOK.burst(L, p, fx, m)
	Vfx.Hit(L, fx.position, 5.5 + L.tier * 0.5)
end
function DRESS_LOOK.ring(L, p, fx, m)
	Vfx.Impact(L, fx.position, 5, { small = m.slot < 3 })
	local need = m.distance / m.speed
	for i = 1, 4 do -- it breaks out again on its way
		Vfx.After(need * i / 4, function()
			local n = Stage.Few(4 + i)
			for q = 1, n do
				local w = q / n * 2 * pi + i
				Vfx.Emit(L.e.bit, CF(fx.position + V(sin(w), 0.1, cos(w)) * m.distance * i / 4), { n = 3, size = { 1.4, 0.2 }, life = { 0.3, 0.5 }, speed = { 12, 24 }, spread = 25, pull = -50, spin = 300, color = L.g, light = 0.4 })
			end
		end)
	end
end
function DRESS_LOOK.orbit(L, p, fx, m, seconds)
	Vfx.Emit("swirl", CF(fx.position - HIP + V(0, 0.7, 0)), { n = 2, size = m.radius * 2.2, life = math.min(seconds, 3), flat = true, spin = 420, color = L.g, light = 0.4, fade = "come" })
	Vfx.Emit(L.e.bit, CF(fx.position - HIP), { rate = 26, seconds = seconds, size = { 1, 0.2 }, life = { 0.4, 0.7 }, box = V(m.radius * 2, 0.3, m.radius * 2), disc = true, speed = { 8, 16 }, spin = 300, color = L.g, light = 0.6 })
end
function DRESS_LOOK.cloud(L, p, fx, m, seconds)
	local hot = m.prop ~= "puff"
	Vfx.Impact(L, fx.position, m.radius * 0.7, { small = true })
	if not hot then -- the fog: a low bank that rolls, and lighter wisps above it
		Vfx.Emit("smoke", CF(fx.position + V(0, 1.1, 0)), { rate = 34, seconds = seconds, size = { 3, 6 }, life = { 0.6, 0.95 }, box = V(m.radius * 1.6, 0.3, m.radius * 1.6), disc = true, speed = 1, spin = 40, color = L.e.haze or L.l, fade = "soft" })
		Vfx.Emit("swirl", CF(fx.position + V(0, 0.4, 0)), { n = 2, size = m.radius * 2.1, life = math.min(seconds, 3), flat = true, spin = 200, color = L.g, light = 0.3, fade = "come" })
	end
	Vfx.Emit(if hot then "fire" else "smoke", CF(fx.position + V(0, if hot then 1.6 else 2, 0)), { rate = 16, seconds = seconds, size = { 2, 4.5 }, life = { 0.5, 0.8 }, box = V(m.radius * 1.7, 0.3, m.radius * 1.7), disc = true, up = hot, speed = 1.5, color = if hot then L.g else L.e.haze or L.l, light = if hot then 0.5 else 0, fade = if hot then "none" else "soft" })
end
function DRESS_LOOK.strike(L, p, fx, m)
	DRESS.claw(L, p, fx, setmetatable({ range = m.near, beats = 2, gap = 0.12 }, { __index = m }))
end

----------------------------------------------------------------------------------------------
-- API
----------------------------------------------------------------------------------------------
function M.Windup(fx: any, seconds: number)
	local m = MOVES[fx.move]
	local fn = m and WINDUP[m.kind]
	if fn then
		local p = about(fx.attacker)
		fn(p, fx, seconds, flat(if typeof(fx.direction) == "Vector3" then fx.direction else lookOf(p), lookOf(p)), m)
	end
end
function M.Move(fx: any): boolean
	local m = MOVES[fx.move]
	if not m then
		return false
	end
	local fn = MOVE[m.kind] -- (none: its parts are drawn by M.On)
	if fn then
		local p = about(fx.attacker)
		fn(p, fx, m)
		local dress = DRESS[m.kind]
		if dress and typeof(fx.position) == "Vector3" then
			dress(vfx(p, m), p, fx, m)
		end
	end
	return true
end
function M.On(fx: any): boolean
	local m = MOVES[fx.move]
	if not m then
		return false
	end
	local fn = LOOK[fx.what]
	if fn then
		local p = about(fx.attacker)
		fn(p, fx, m, tonumber(fx.duration) or 0.6)
		local dress = DRESS_LOOK[fx.what]
		if dress and typeof(fx.position) == "Vector3" then
			dress(vfx(p, m), p, fx, m, tonumber(fx.duration) or 0.6)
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
