--!strict
-- The twelve surprises of the Legendary and Mythic fighters (PET_CATALOGUE.md section 3). This file is the
-- truth: where it warns, when it lands, whom it hits. Nothing here is drawn (only the ice wall is a real
-- wall): it tells every screen near it the same places and times (CombatFx, kind = "surprise") and
-- Combat/FxSurprises draws them.
-- Fair rules (COMBAT_DESIGN 5.3): one fighter never takes more than the ultimate's `damage` in all, every
-- area is shown before it hurts, wind-up + show is at most 2.5 s, only the last hit knocks down, and there is
-- always a way out (`avoid` in Config.Combat.ultimates). Every hit goes through Combat.DealHit.
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local C = Config.Combat

local Surprises = {}

type Ult = Config.CombatUltimate
-- What PetMoves lends us: its list of things that run every frame, and its list of walls.
export type Api = { running: { (now: number) -> boolean }, walls: { BasePart } }
type Show = {
	core: any,
	f: any,
	ult: Ult,
	api: Api,
	root: BasePart,
	dir: Vector3,
	centre: Vector3, -- the owner's feet when it began
	target: any?,
	t0: number,
	alive: () -> boolean,
	tell: (step: string, data: { [string]: any }) -> (),
	at: (seconds: number, fn: () -> ()) -> (), -- seconds after the button; skipped when the fight is over
}

local FLAT = Vector3.new(1, 0, 1)
local HIP = Vector3.new(0, 2.8, 0) -- from the feet to the middle of the body

-- For the Studio tests: what the last surprise told the screens.
Surprises.Told = {} :: { { [string]: any } }

local function feet(root: BasePart): Vector3
	return root.Position - HIP
end

local function turned(v: Vector3, degrees: number): Vector3
	return CFrame.Angles(0, math.rad(degrees), 0):VectorToWorldSpace(v)
end

local function angleTo(a: Vector3, b: Vector3): number
	return math.deg(math.acos(math.clamp(a:Dot(b), -1, 1)))
end

-- Keeps a place inside the walls of a raid duel or an Arena court, so every way out can be reached.
local function inside(f: any, at: Vector3, keep: number): Vector3
	local g = f.duel and f.duel.ground
	if not g then
		return at
	end
	local half = math.max(g.half - keep, 0)
	return Vector3.new(
		math.clamp(at.X, g.centre.X - half, g.centre.X + half),
		at.Y,
		math.clamp(at.Z, g.centre.Z - half, g.centre.Z + half)
	)
end

-- How far something can run this way before it meets the wall of the ground.
local function room(f: any, from: Vector3, way: Vector3, far: number): number
	local g = f.duel and f.duel.ground
	if not g then
		return far
	end
	for _, axis in ipairs({ "X", "Z" }) do
		local w, p, c = (way :: any)[axis], (from :: any)[axis], (g.centre :: any)[axis]
		if math.abs(w) > 0.01 then
			far = math.min(far, ((if w > 0 then c + g.half else c - g.half) - p) / w)
		end
	end
	return math.max(far, 6)
end

-- One hit. `done`: who had their share already, so two parts of one ultimate never add up.
type Hit = { damage: number, from: Vector3?, last: boolean?, done: { [any]: boolean }?, anySide: boolean?, block: number? }
local function strike(s: Show, t: any, tRoot: BasePart, hit: Hit)
	if hit.done and hit.done[t] then
		return
	end
	local down = hit.last == true and s.ult.knockdown
	local result = s.core.DealHit(s.f, t, {
		damage = hit.damage * s.core.PetPower(s.f),
		move = "ult:" .. s.ult.id,
		-- `anySide`: a held block covers every side (it comes back from behind)
		from = if hit.anySide or not hit.from then tRoot.Position + tRoot.CFrame.LookVector * 0.3 else hit.from,
		knockdown = down,
		stun = if down then nil else C.hitStunSeconds,
		blockRatio = hit.block or s.ult.blockRatio,
		noStagger = true,
		big = true,
	})
	if hit.done and result ~= "none" and result ~= "dodged" and result ~= "immune" then
		hit.done[t] = true
	end
end

-- Everybody this fighter may hit whose place passes `test` (flat offset from `at`).
local function strikeAll(s: Show, at: Vector3, hit: Hit, test: (rel: Vector3) -> boolean)
	local now = os.clock()
	for _, t in pairs(s.core.Fighters()) do
		local tRoot: BasePart? = if t ~= s.f then s.core.Root(t) else nil
		if tRoot and math.abs(tRoot.Position.Y - at.Y) <= 12 and test((tRoot.Position - at) * FLAT) and s.core.CanHit(s.f, t, now) then
			strike(s, t, tRoot, hit)
		end
	end
end

-- Something runs along lanes from `from`: everybody it passes is hit once.
type Run = { from: Vector3, way: Vector3, lanes: { number }, half: number, distance: number, speed: number, hit: Hit, moved: ((front: number) -> ())? }
local function run(s: Show, r: Run)
	local right = r.way:Cross(Vector3.yAxis)
	local start, last = os.clock(), -1.5
	local passed: { [any]: boolean } = {}
	table.insert(s.api.running, function(now: number): boolean
		if not s.alive() then
			return true
		end
		local front = math.min(r.distance, (now - start) * r.speed)
		for _, t in pairs(s.core.Fighters()) do
			local tRoot: BasePart? = if t ~= s.f and not passed[t] then s.core.Root(t) else nil
			if tRoot then
				local rel = tRoot.Position - r.from
				local ahead = rel:Dot(r.way)
				if ahead > last and ahead <= front and math.abs(rel.Y) <= 12 then
					local side = rel:Dot(right)
					for _, lane in ipairs(r.lanes) do
						if math.abs(side - lane) <= r.half and s.core.CanHit(s.f, t, now) then
							passed[t] = true
							local hit = table.clone(r.hit)
							hit.from = tRoot.Position - r.way * 4
							strike(s, t, tRoot, hit)
							break
						end
					end
				end
			end
		end
		last = front
		if r.moved then
			r.moved(front)
		end
		return front >= r.distance
	end)
end

local function impact(s: Show, at: Vector3)
	s.core.Fx({ kind = "ultimate", attacker = s.f.inst, position = at, move = "ult:" .. s.ult.id, duration = s.ult.show })
end

local function targetFeet(s: Show, fallback: Vector3): Vector3
	local tRoot: BasePart? = s.target and s.core.Root(s.target)
	return if tRoot then feet(tRoot) else fallback
end

local function aimed(s: Show, range: number): Vector3
	return targetFeet(s, inside(s.f, s.centre + s.dir * range * 0.4, 4))
end

local ALL: { [string]: (s: Show) -> () } = {}

-- Phantom Fox: three spirits cross where you stand, three times. The one that glows is real.
ALL.SpiritHunt = function(s)
	local u = s.ult
	local spot = aimed(s, 34)
	for i, damage in ipairs(u.beatDamage :: { number }) do
		local launch = u.windup + (i - 1) * (u.gap :: number)
		local glow = if i == 1 then 0 else launch - (u.lead :: number)
		s.at(glow, function()
			spot = targetFeet(s, spot)
			local base = if i % 2 == 1 then s.dir else -s.dir
			local ways = { turned(base, -42), base, turned(base, 42) }
			local real = math.random(1, 3)
			local half = u.distance / 2
			s.tell("spirits", { spot = spot, ways = ways, real = real, half = half, wide = u.laneHalfWidth, warn = glow, launch = launch, land = launch + u.distance / u.speed })
			s.at(launch, function()
				if i == 1 then
					impact(s, spot)
				end
				run(s, { from = spot - ways[real] * half + HIP, way = ways[real], lanes = { 0 }, half = u.laneHalfWidth, distance = u.distance, speed = u.speed, hit = { damage = damage, anySide = true, last = i == 3 } })
			end)
		end)
	end
end

-- Permafrost Mammoth: a line of ice; it stays as a broken wall for 3 s that shelters both.
ALL.AgeOfIce = function(s)
	local u = s.ult
	local from = s.centre + s.dir * 3
	local distance = room(s.f, from, s.dir, u.distance)
	s.tell("ice", { from = from, way = s.dir, distance = distance, wide = u.laneHalfWidth, launch = u.windup, land = u.windup + distance / u.speed, stay = u.staySeconds })
	s.at(u.windup, function()
		impact(s, from)
		local nextPiece = 1
		local pieces: { BasePart } = {}
		local function raise(k: number)
			local at = from + s.dir * (k * 9 - 2) + Vector3.new(0, 3.8, 0)
			for _, t in pairs(s.core.Fighters()) do
				local tRoot: BasePart? = s.core.Root(t)
				if tRoot and ((tRoot.Position - at) * FLAT).Magnitude < 5.5 then
					return -- never on top of somebody
				end
			end
			local w = Instance.new("Part")
			w.Name = "IceWall"
			w.Anchored, w.CanTouch, w.CastShadow = true, false, false
			w.Size = Vector3.new(2.2, 8, 6)
			w.CFrame = CFrame.lookAt(at, at + s.dir) * CFrame.Angles(0, (k % 3 - 1) * 0.12, (k % 2 - 0.5) * 0.12)
			w.Color = if k % 2 == 0 then Color3.fromRGB(176, 226, 250) else Color3.fromRGB(150, 208, 246)
			w.Material = Enum.Material.Ice
			w.Transparency = 0.12
			w.Parent = workspace:FindFirstChild("CombatEffects") or workspace
			table.insert(pieces, w)
			table.insert(s.api.walls, w)
		end
		run(s, {
			from = from + HIP, way = s.dir, lanes = { 0 }, half = u.laneHalfWidth, distance = distance, speed = u.speed, hit = { damage = u.damage, last = true },
			moved = function(front: number)
				while nextPiece * 9 + 1 <= distance and (front >= nextPiece * 9 + 9 or front >= distance) do
					raise(nextPiece)
					nextPiece += 1
				end
			end,
		})
		local gone = os.clock() + (u.staySeconds :: number)
		table.insert(s.api.running, function(now: number): boolean
			if now < gone and s.alive() then
				return false
			end
			for _, w in ipairs(pieces) do
				local i = table.find(s.api.walls, w)
				if i then
					table.remove(s.api.walls, i)
				end
				w:Destroy()
			end
			return true
		end)
	end)
end

-- Nightmare Stallion: the wave sweeps forward, then comes back once. A held block stops both.
ALL.RideOfShadows = function(s)
	local u = s.ult
	local from = s.centre + s.dir * 3
	local distance = room(s.f, from, s.dir, u.distance)
	local seconds = distance / u.speed
	local back = u.windup + seconds + (u.gap :: number)
	s.tell("wave", { from = from, way = s.dir, distance = distance, wide = u.laneHalfWidth, launch = u.windup, turn = u.windup + seconds, back = back, land = back + seconds })
	local damages = u.beatDamage :: { number }
	s.at(u.windup, function()
		impact(s, from + s.dir * 6)
		run(s, { from = from + HIP, way = s.dir, lanes = { 0 }, half = u.laneHalfWidth, distance = distance, speed = u.speed, hit = { damage = damages[1], anySide = true } })
	end)
	s.at(back, function()
		run(s, { from = from + s.dir * distance + HIP, way = -s.dir, lanes = { 0 }, half = u.laneHalfWidth, distance = distance, speed = u.speed, hit = { damage = damages[2], anySide = true, last = true } })
	end)
end

-- Sphinx Lioness: her eyes are closed. Hurt her owner now and the beam answers at once, at you. Wait, and it
-- comes slowly, straight ahead.
ALL.RiddleOfLight = function(s)
	local u = s.ult
	local from = s.centre + s.dir * 2
	local health = s.f.health
	local fired = false
	s.tell("riddle", { from = from, way = s.dir, distance = room(s.f, from, s.dir, u.distance), wide = u.laneHalfWidth, launch = u.windup, land = u.windup })
	local function fire(way: Vector3, speed: number, launch: number, quick: boolean)
		fired = true
		local start = if quick then feet(s.core.Root(s.f) or s.root) + way * 2 else from
		local distance = room(s.f, start, way, u.distance)
		s.tell("beam", { from = start, way = way, distance = distance, wide = u.laneHalfWidth, launch = launch, land = launch + distance / speed, quick = quick })
		s.at(launch, function()
			impact(s, start + way * 4)
			run(s, { from = start + HIP, way = way, lanes = { 0 }, half = u.laneHalfWidth, distance = distance, speed = speed, hit = { damage = u.damage, last = true } })
		end)
	end
	table.insert(s.api.running, function(now: number): boolean
		local t = now - s.t0
		if fired or not s.alive() then
			return true
		end
		if s.f.health < health - 0.01 and t < u.windup - 0.3 then
			local root: BasePart? = s.core.Root(s.f)
			local tRoot: BasePart? = s.target and s.core.Root(s.target)
			local to = if root and tRoot then (tRoot.Position - root.Position) * FLAT else Vector3.zero
			fire(if to.Magnitude > 1 then to.Unit else s.dir, 130, math.max(0.7, t + (u.lead :: number)), true)
			return true
		end
		health = s.f.health
		if t >= u.windup - 0.3 then
			fire(s.dir, u.speed, u.windup, false)
			return true
		end
		return false
	end)
end

-- Everybody near is hit except in the light.
local function dark(s: Show, light: Vector3)
	local u = s.ult
	s.at(u.windup, function()
		impact(s, s.centre)
		strikeAll(s, s.centre, { damage = u.damage, last = true, from = s.centre }, function(rel)
			return rel.Magnitude <= (u.radius :: number) and ((s.centre + rel - light) * FLAT).Magnitude > (u.safeRadius :: number)
		end)
	end)
end

-- Eclipse Wolf: all dark but two lights. The one that flickers is false.
ALL.TotalEclipse = function(s)
	local u = s.ult
	local side = s.dir:Cross(Vector3.yAxis) * (if math.random() < 0.5 then 1 else -1) * (u.safeDistance :: number)
	local real = inside(s.f, s.centre + side, 5)
	s.tell("eclipse", { centre = s.centre, radius = u.radius, real = real, fake = inside(s.f, s.centre - side, 5), light = u.safeRadius, land = u.windup })
	dark(s, real)
end

-- Dawnshield Elephant: the light crosses the floor once, like a sunrise, and stops.
ALL.FirstLight = function(s)
	local u = s.ult
	local side = s.dir:Cross(Vector3.yAxis) * (if math.random() < 0.5 then 1 else -1) * (u.safeDistance :: number)
	local from = inside(s.f, s.centre + s.dir * 8 + side, 5)
	local to = inside(s.f, s.centre + s.dir * 8 - side, 5)
	s.tell("sunrise", { centre = s.centre, radius = u.radius, from = from, to = to, go = 0.55, stop = 1.35, light = u.safeRadius, land = u.windup })
	dark(s, to)
end

-- Starhide Bear: five stars light up round you, one after the other, and fall in the same order. Each takes
-- one fifth of the ring. Where a star has fallen it is safe.
ALL.ConstellationCage = function(s)
	local u = s.ult
	local centre = aimed(s, u.range or 34)
	local right = s.dir:Cross(Vector3.yAxis)
	local order = { 1, 2, 3, 4, 5 }
	for i = 5, 2, -1 do
		local j = math.random(1, i)
		order[i], order[j] = order[j], order[i]
	end
	local falls = {}
	for i = 1, 5 do
		falls[i] = u.windup + (i - 1) * (u.gap :: number)
	end
	s.tell("stars", { centre = centre, radius = u.radius, order = order, lit = 0.16, falls = falls, way = s.dir, land = falls[5] })
	local done = {}
	for i, slice in ipairs(order) do
		s.at(falls[i], function()
			if i == 1 then
				impact(s, centre)
			end
			strikeAll(s, centre, { damage = u.damage, last = true, done = done, from = centre }, function(rel)
				local degrees = math.deg(math.atan2(rel:Dot(right), rel:Dot(s.dir))) % 360
				return rel.Magnitude <= (u.radius :: number) and math.floor(degrees / 72) + 1 == slice
			end)
		end)
	end
end

-- Stormhorn Ram: a straight charge, and lightning where it ends.
ALL.ThunderCharge = function(s)
	local u = s.ult
	local from = s.centre + s.dir * 3
	local distance = room(s.f, from, s.dir, u.distance)
	local ends = from + s.dir * distance
	local stop = u.windup + distance / u.speed
	local land = stop + (u.gap :: number)
	s.tell("charge", { from = from, way = s.dir, distance = distance, wide = u.laneHalfWidth, launch = u.windup, stop = stop, ends = ends, radius = u.radius, land = land })
	local done = {}
	s.at(u.windup, function()
		impact(s, from)
		run(s, { from = from + HIP, way = s.dir, lanes = { 0 }, half = u.laneHalfWidth, distance = distance, speed = u.speed, hit = { damage = u.damage, last = true, done = done } })
	end)
	s.at(land, function()
		strikeAll(s, ends, { damage = u.damage, last = true, done = done, from = ends }, function(rel)
			return rel.Magnitude <= (u.radius :: number)
		end)
	end)
end

-- Furnace Lion: one roar in front, then one behind.
ALL.KingsBlaze = function(s)
	local u = s.ult
	local second = u.windup + (u.gap :: number)
	s.tell("roars", { centre = s.centre, way = s.dir, radius = u.radius, half = u.coneDegrees, first = u.windup, land = second })
	local done = {}
	for i, way in ipairs({ s.dir, -s.dir }) do
		s.at(if i == 1 then u.windup else second, function()
			if i == 1 then
				impact(s, s.centre + s.dir * 6)
			end
			strikeAll(s, s.centre, { damage = u.damage, last = true, done = done, from = s.centre }, function(rel)
				return rel.Magnitude <= (u.radius :: number) and rel.Magnitude > 0.5 and angleTo(rel.Unit, way) <= (u.coneDegrees :: number)
			end)
		end)
	end
end

-- Diamondback Cobra: a ring with one gap, and the gap moves once. A sparkle shows the new place first.
ALL.DiamondCoil = function(s)
	local u = s.ult
	local centre = aimed(s, u.range or 34)
	local first = turned(s.dir, math.random(0, 359))
	local second = turned(first, (if math.random() < 0.5 then 1 else -1) * math.random(90, 150))
	local half = (u.gapDegrees :: number) / 2
	s.tell("coil", { centre = centre, radius = u.radius, first = first, second = second, half = half, sparkle = 0.35, move = 0.8, land = u.windup })
	s.at(u.windup, function()
		impact(s, centre)
		strikeAll(s, centre, { damage = u.damage, last = true, from = centre }, function(rel)
			local out = rel.Magnitude > (u.radius :: number) * 0.4 and angleTo(rel.Unit, second) <= half
			return rel.Magnitude <= (u.radius :: number) and not out
		end)
	end)
end

-- Dune Scorpion: the cracks open twice, and the second time the safe places swap.
ALL.DesertSting = function(s)
	local u = s.ult
	local from = s.centre + s.dir * 3
	local distance = room(s.f, from, s.dir, u.distance)
	local again = u.windup + (u.gap :: number)
	local seconds = distance / u.speed
	local swapped = { -10.5, -3.5, 3.5, 10.5 }
	s.tell("cracks", { from = from, way = s.dir, distance = distance, wide = u.laneHalfWidth, lanes = u.lanes, swapped = swapped, launch = u.windup, warn = u.windup + 0.1, again = again, seconds = seconds, land = again + seconds })
	local done = {}
	for i, lanes in ipairs({ u.lanes, swapped }) do
		s.at(if i == 1 then u.windup else again, function()
			if i == 1 then
				impact(s, from + s.dir * 6)
			end
			run(s, { from = from + HIP, way = s.dir, lanes = lanes, half = u.laneHalfWidth, distance = distance, speed = u.speed, hit = { damage = u.damage, last = true, done = done } })
		end)
	end
end

-- Moonshade Tiger: two passes, then the last one comes from above. Its shadow follows you, stops, and lands.
ALL.LunarPasses = function(s)
	local u = s.ult
	local gap = u.gap :: number
	local damages = u.beatDamage :: { number }
	local from = s.centre + s.dir * 3
	local seconds = u.distance / u.speed
	local land = u.windup + u.show
	s.tell("passes", { from = from, way = s.dir, distance = u.distance, wide = u.laneHalfWidth, launch = u.windup, again = u.windup + gap, seconds = seconds, land = land })
	s.at(u.windup, function()
		impact(s, from)
		run(s, { from = from + HIP, way = s.dir, lanes = { 0 }, half = u.laneHalfWidth, distance = u.distance, speed = u.speed, hit = { damage = damages[1], anySide = true } })
	end)
	s.at(u.windup + gap, function()
		run(s, { from = from + s.dir * u.distance + HIP, way = -s.dir, lanes = { 0 }, half = u.laneHalfWidth, distance = u.distance, speed = u.speed, hit = { damage = damages[2], anySide = true } })
	end)
	local appear, lock = u.windup + gap + seconds, land - (u.lead :: number)
	local spot = s.centre
	s.at(appear, function()
		s.tell("shadow", { target = s.target and s.target.inst, spot = aimed(s, 34), radius = u.radius, lock = lock, land = land })
	end)
	s.at(lock, function()
		spot = aimed(s, 34)
		s.tell("locked", { spot = spot, radius = u.radius, land = land })
	end)
	s.at(land, function()
		strikeAll(s, spot, { damage = damages[3], last = true, from = spot, block = 0.3 }, function(rel)
			return rel.Magnitude <= (u.radius :: number)
		end)
	end)
end

function Surprises.Has(id: string): boolean
	return ALL[id] ~= nil
end

function Surprises.Run(api: Api, core: any, f: any, ult: Ult, root: BasePart, dir: Vector3)
	local t0 = os.clock()
	local clock0 = workspace:GetServerTimeNow()
	local duel = f.duel
	local ended = false
	local function alive(): boolean
		return core.Fighters()[f.inst] == f and f.lostUntil <= 0 and f.duel == duel and (duel == nil or duel.live == true)
	end
	table.clear(Surprises.Told)
	local s: Show = {
		core = core,
		f = f,
		ult = ult,
		api = api,
		root = root,
		dir = dir,
		centre = feet(root),
		target = core.FindTarget(f, dir, ult.range or 44, 75),
		t0 = t0,
		alive = alive,
		tell = function(step, data)
			-- every time in `data` is in seconds after `start` (workspace:GetServerTimeNow())
			local fx = { kind = "surprise", attacker = f.inst, position = root.Position, move = ult.id, step = step, start = clock0, duration = ult.windup + ult.show, data = data }
			table.insert(Surprises.Told, fx)
			core.Fx(fx)
		end,
		at = function(seconds, fn)
			core.After(t0 + seconds - os.clock(), function()
				if alive() then
					fn()
				end
			end)
		end,
	}
	ALL[ult.id](s)
	-- the fight is over, or this fighter lost or left: every screen puts the sky back at once
	local over = t0 + ult.windup + ult.show + (ult.staySeconds or 0)
	table.insert(api.running, function(now: number): boolean
		if not ended and not alive() then
			ended = true
			s.tell("end", {})
		end
		return ended or now > over
	end)
end

return Surprises
