--!strict
-- The three attacks of every fighting pet (shared PetAttacks holds the data, one `kind` = one function here).
-- Every hit goes through Combat.DealHit, so the fairness limits, blocks, dodges and the who-can-be-hit rule
-- apply exactly as for a punch. An attack starts where its owner stands: that is the player, or the
-- Guardian or bot itself. Nothing here is drawn: the screens show it from the messages "windup" (it begins),
-- "look" (where and when a part of it happens) and "petMove" (it happens now), see client Combat/PetMoveLooks.
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)

local C = Config.Combat

local Strikes = {}

export type Kit = {
	running: { (now: number) -> boolean }, -- called every frame until they return true
	walls: { BasePart }, -- the walls that stand now
	look: (core: any, f: any, move: string, what: string, at: Vector3, duration: number, more: { [string]: any }?) -> (),
	feet: (root: BasePart) -> Vector3,
	here: (core: any, f: any) -> boolean,
}
-- One use of an attack.
type Use = {
	kit: Kit,
	core: any,
	f: any,
	a: any, -- PetAttacks.Attack
	dir: Vector3,
	strikeAt: number, -- until then an Interrupt stops it
	stopped: boolean,
	bonded: boolean,
	target: any?, -- who it was aimed at when it began
}

local LAG = 1.2 -- studs added to every reach: what a fighter moves while the message is on its way

------------------------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------------------------
local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- fn(root) in `delay` seconds, unless the attack was stopped or its owner is out.
local function later(u: Use, delay: number, fn: (root: BasePart) -> ())
	u.core.After(delay, function()
		local root: BasePart? = u.core.Root(u.f)
		if root and not u.stopped and u.kit.here(u.core, u.f) then
			fn(root)
		end
	end)
end

local function every(u: Use, fn: (now: number) -> boolean)
	table.insert(u.kit.running, function(now: number): boolean
		if u.stopped or not u.kit.here(u.core, u.f) then
			return true
		end
		return fn(now)
	end)
end

local function bond(u: Use)
	if not u.bonded then
		u.bonded = true
		u.core.AddBond(u.f, C.bond.petAttack[u.a.slot])
	end
end

-- it happens now
local function shown(u: Use, at: Vector3, more: { [string]: any }?)
	local fx: { [string]: any } = { kind = "petMove", attacker = u.f.inst, position = at, move = u.a.id, direction = u.dir }
	for k, v in pairs(more or {}) do
		fx[k] = v
	end
	u.core.Fx(fx)
end
local function missed(u: Use, at: Vector3)
	u.core.Fx({ kind = "miss", attacker = u.f.inst, position = at, move = u.a.id })
end
local function look(u: Use, what: string, at: Vector3, duration: number, more: { [string]: any }?)
	u.kit.look(u.core, u.f, u.a.id, what, at, duration, more)
end

-- One hit on one fighter. `last`: the big part of the effect comes with the last hit of the attack.
local function land(u: Use, t: any, from: Vector3, damage: number, last: boolean): string
	local a = u.a
	local root: BasePart? = u.core.Root(t)
	if not root then
		return "none"
	end
	if a.jump and u.core.Airborne(t, C.jumpClearStuds) then
		u.core.Fx({ kind = "miss", attacker = u.f.inst, target = t.inst, position = root.Position, move = "jumped" })
		return "none"
	end
	local down = a.down and last
	local result = u.core.DealHit(u.f, t, {
		damage = damage * u.core.PetPower(u.f),
		move = a.id,
		from = from,
		knockdown = if down then true else nil,
		stun = if down then nil else math.max(a.hold or 0, a.stun or 0.2),
		knockback = if last and not a.hold then a.push else nil,
		ignoreBlock = a.through,
		noStagger = true, -- (a Perfect Guard stops the pet, it does not stun the player)
		big = a.slot == 3 and last,
	})
	if result == "hit" then
		bond(u)
		if a.slow then
			u.core.Slow(t, a.slow[1], a.slow[2])
		end
	end
	return result
end

-- fn for everybody this fighter may hit within `radius` of a place.
local function around(u: Use, at: Vector3, radius: number, fn: (t: any, root: BasePart, away: number) -> ())
	local now = os.clock()
	for _, t in pairs(u.core.Fighters()) do
		local root: BasePart? = if t ~= u.f then u.core.Root(t) else nil
		if root then
			local rel = root.Position - at
			local away = flat(rel).Magnitude
			if away <= radius and math.abs(rel.Y) <= 9 and u.core.CanHit(u.f, t, now) then
				fn(t, root, away)
			end
		end
	end
end
-- Everybody in a circle; the hit comes from the owner, so a block has to face them.
local function area(u: Use, at: Vector3, radius: number, damage: number, last: boolean): number
	local owner: BasePart? = u.core.Root(u.f)
	local n = 0
	around(u, at, radius, function(t)
		if land(u, t, if owner then owner.Position else at, damage, last) == "hit" then
			n += 1
		end
	end)
	return n
end
-- Everybody in a cone in front.
local function cone(u: Use, root: BasePart, dir: Vector3, range: number, degrees: number, damage: number, last: boolean): number
	local n = 0
	around(u, root.Position, range + LAG, function(t, tRoot, away)
		local way = flat(tRoot.Position - root.Position)
		if away <= C.hit.closeRange or way.Unit:Dot(dir) >= math.cos(math.rad(degrees)) then
			if land(u, t, root.Position, damage, last) == "hit" then
				n += 1
			end
		end
	end)
	return n
end

local function targetSpot(u: Use, root: BasePart, range: number): Vector3
	local tRoot: BasePart? = u.target and u.core.Root(u.target)
	if tRoot then
		local to = flat(tRoot.Position - root.Position)
		if to.Magnitude <= range + 14 then -- (they may run away from it, but not across the map)
			return u.kit.feet(tRoot)
		end
	end
	return u.kit.feet(root) + u.dir * math.min(range * 0.5, 12)
end

local mapParams = RaycastParams.new()
mapParams.FilterType = Enum.RaycastFilterType.Exclude
mapParams.RespectCanCollide = true
local function onlyMap(u: Use)
	local out: { Instance } = {}
	for _, t in pairs(u.core.Fighters()) do
		local body: any = if t.player then t.player.Character else t.inst
		if body then
			table.insert(out, body)
		end
	end
	for _, name in ipairs({ "CombatPets", "CombatEffects" }) do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(out, folder)
		end
	end
	mapParams.FilterDescendantsInstances = out
end

local KINDS: { [string]: (u: Use, root: BasePart) -> () } = {}

------------------------------------------------------------------------------------------
-- Close by
------------------------------------------------------------------------------------------
-- The nearest enemy in front, when the wind-up is over. `then_` does the rest.
local function one(u: Use, then_: (t: any, tRoot: BasePart, root: BasePart) -> ())
	later(u, u.a.windup, function(root)
		local t = u.core.FindTarget(u.f, u.dir, u.a.range, u.a.cone)
		local tRoot: BasePart? = t and u.core.Root(t)
		if not t or not tRoot then
			missed(u, root.Position)
			return
		end
		then_(t, tRoot, root)
	end)
end

KINDS.bite = function(u)
	one(u, function(t, tRoot, root)
		shown(u, tRoot.Position, { target = t.inst })
		land(u, t, root.Position, u.a.damage, true)
	end)
end

KINDS.claw = function(u)
	for i = 1, u.a.beats do
		later(u, u.a.windup + (i - 1) * (u.a.gap or 0), function(root)
			if i == 1 then
				shown(u, root.Position)
			end
			cone(u, root, u.dir, u.a.range, u.a.cone, u.a.damage / u.a.beats, i == u.a.beats)
		end)
	end
end

KINDS.peck = function(u)
	local over = false
	for i = 1, u.a.beats do
		later(u, u.a.windup + (i - 1) * u.a.gap, function(root)
			if over then
				return
			end
			local t = u.core.FindTarget(u.f, u.dir, u.a.range, u.a.cone)
			if i == 1 then
				shown(u, root.Position, { target = t and t.inst })
			end
			local result = if t then land(u, t, root.Position, u.a.damage / u.a.beats, i == u.a.beats) else "none"
			if i == 1 and result ~= "hit" then
				over = true
				look(u, "stop", root.Position, 0)
			end
		end)
	end
end

KINDS.spin = function(u)
	later(u, u.a.windup, function(root)
		shown(u, root.Position)
		area(u, root.Position, u.a.radius, u.a.damage, true)
	end)
end

KINDS.roar = function(u)
	later(u, u.a.windup, function(root)
		shown(u, root.Position)
		cone(u, root, u.dir, u.a.range, u.a.cone, u.a.damage, true)
	end)
end

------------------------------------------------------------------------------------------
-- To a place
------------------------------------------------------------------------------------------
-- It jumps to where the enemy stands at the start; again for every beat.
KINDS.pounce = function(u, root)
	local function jump(i: number, from: BasePart, wait: number)
		local at = targetSpot(u, from, u.a.range)
		look(u, "spot", at, wait, { beat = i })
		later(u, wait, function(r)
			if i == 1 then
				shown(u, at)
			end
			area(u, at, u.a.radius, u.a.damage / u.a.beats, i == u.a.beats)
			if i < u.a.beats then
				jump(i + 1, r, u.a.gap)
			end
		end)
	end
	jump(1, root, u.a.windup)
end

-- Burrow and dive: the spot follows the enemy, stands still for `lock` seconds, then it comes.
local function hunt(u: Use, root: BasePart)
	local a = u.a
	local function go(i: number, from: BasePart, wait: number)
		local spot = targetSpot(u, from, a.range)
		local lockAt, locked = os.clock() + wait - a.lock, false
		look(u, "hunt", spot, wait, { beat = i, target = u.target and u.target.inst })
		every(u, function(now)
			local owner: BasePart? = u.core.Root(u.f)
			if owner then
				spot = targetSpot(u, owner, a.range)
			end
			if now >= lockAt then
				locked = true
				look(u, "lock", spot, math.max(0.05, lockAt + a.lock - now), { beat = i })
				return true
			end
			return false
		end)
		later(u, wait, function(r)
			if not locked then
				look(u, "lock", spot, 0, { beat = i })
			end
			if i == 1 then
				shown(u, spot)
			end
			area(u, spot, a.radius, a.damage / a.beats, i == a.beats)
			if i < a.beats then
				go(i + 1, r, a.gap)
			end
		end)
	end
	go(1, root, a.windup)
end
KINDS.burrow, KINDS.dive = hunt, hunt

-- Charge and line: straight through, from where the owner stood when it began. turn: a second and third run
-- go "back" along the same lane, or "aim" at the enemy again.
local function run(u: Use, root: BasePart)
	local a = u.a
	local lanes: { number } = a.lanes or { 0 }
	local each = a.damage / a.beats
	local function go(i: number, at: Vector3, way: Vector3, wait: number)
		look(u, "run", at, wait, { direction = way, beat = i })
		local startAt = os.clock() + wait
		local right = way:Cross(Vector3.yAxis)
		local last, hit = -1.5, {} :: { [any]: boolean }
		every(u, function(now)
			if now < startAt then
				return false
			end
			if i == 1 and last < 0 then
				shown(u, at + way * 2)
			end
			local front = math.min(a.distance, (now - startAt) * a.speed)
			local time = os.clock()
			for _, t in pairs(u.core.Fighters()) do
				local tRoot: BasePart? = if t ~= u.f and not hit[t] then u.core.Root(t) else nil
				if tRoot then
					local rel = tRoot.Position - at
					local ahead, side = rel:Dot(way), rel:Dot(right)
					if ahead > last - 1 and ahead <= front + 1 and math.abs(rel.Y) <= 9 then
						for _, lane in ipairs(lanes) do
							if math.abs(side - lane) <= a.half + 0.8 and u.core.CanHit(u.f, t, time) then
								hit[t] = true
								land(u, t, tRoot.Position - way * 4, each, i == a.beats)
								break
							end
						end
					end
				end
			end
			last = front
			if front < a.distance then
				return false
			end
			if i < a.beats then
				local stop = at + way * a.distance
				local next_ = -way
				if a.turn == "aim" then
					local tRoot: BasePart? = u.target and u.core.Root(u.target)
					local to = if tRoot then flat(tRoot.Position - stop) else Vector3.zero
					next_ = if to.Magnitude > 2 then to.Unit else -way
				end
				go(i + 1, stop, next_, a.gap)
			end
			return true
		end)
	end
	go(1, u.kit.feet(root), u.dir, a.windup)
end
KINDS.charge, KINDS.line = run, run

-- Spots light up one after the other where the enemy stands; each lands `windup` seconds later.
KINDS.rain = function(u, root)
	local a = u.a
	local first = targetSpot(u, root, a.range)
	for i = 1, a.beats do
		later(u, (i - 1) * a.gap, function(r)
			local spot = if u.target then targetSpot(u, r, a.range) else first + Vector3.new(math.random(-6, 6), 0, math.random(-6, 6))
			look(u, "spot", spot, a.windup, { beat = i })
			later(u, a.windup, function()
				if i == 1 then
					shown(u, spot)
				end
				area(u, spot, a.radius, a.damage / a.beats, i == a.beats)
			end)
		end)
	end
end

------------------------------------------------------------------------------------------
-- From afar
------------------------------------------------------------------------------------------
-- Something flies. Map walls stop it. `back`: it returns to its owner and may hit once more on the way.
-- Several at once are for width: one enemy is hit by one of them only.
KINDS.spit = function(u)
	local a = u.a
	later(u, a.windup, function(root)
		local from = root.Position
		local hit: { [any]: boolean }, homeHit: { [any]: boolean } = {}, {}
		local fars: { number } = {}
		onlyMap(u)
		for i = 1, a.shots do
			local angle = math.rad((i - (a.shots + 1) / 2) * a.spread)
			local way = CFrame.Angles(0, angle, 0):VectorToWorldSpace(u.dir)
			local wall = workspace:Raycast(from, way * a.range, mapParams)
			local far = if wall then math.max(1, wall.Distance - 0.5) else a.range
			fars[i] = far
			local startAt, last, returning = os.clock(), from, false
			local each = if a.back then a.damage / 2 else a.damage
			local mine = hit
			local legAt = from
			every(u, function(now)
				local at: Vector3
				local done = false
				if not returning then
					local d = math.min(far, (now - startAt) * a.speed)
					at = from + way * d
					if d >= far then
						if a.back then
							returning, startAt, legAt = true, now, at
							mine = homeHit
						else
							done = true
						end
					end
				else
					local owner: BasePart? = u.core.Root(u.f)
					local to = if owner then owner.Position else from
					local gap = to - legAt
					local d = (now - startAt) * a.speed
					done = d >= gap.Magnitude
					at = if done then to else legAt + gap.Unit * d
				end
				local step = flat(at - last)
				for _, t in pairs(u.core.Fighters()) do
					local tRoot: BasePart? = if t ~= u.f and not mine[t] then u.core.Root(t) else nil
					if tRoot then
						local rel = flat(tRoot.Position - last)
						local along = if step.Magnitude > 0.01 then math.clamp(rel:Dot(step.Unit), 0, step.Magnitude) else 0
						local near = if step.Magnitude > 0.01 then (rel - step.Unit * along).Magnitude else rel.Magnitude
						if near <= a.radius + LAG and math.abs(tRoot.Position.Y - at.Y) <= 5 and u.core.CanHit(u.f, t, now) then
							mine[t] = true
							local result = land(u, t, if returning then legAt else from, each, returning or not a.back)
							look(u, "burst", tRoot.Position, 0, { beat = i })
							if not a.back and result ~= "dodged" and result ~= "none" then
								done = true -- it breaks on them
							end
						end
					end
				end
				last = at
				return done
			end)
		end
		look(u, "shot", from, 0, { direction = u.dir, far = fars })
		shown(u, from + u.dir * 2)
	end)
end

-- Rings grow along the ground. Each enemy is checked once per ring, as it passes.
KINDS.ring = function(u)
	local a = u.a
	for i = 1, a.beats do
		later(u, a.windup + (i - 1) * (a.gap or 0), function(root)
			local centre = root.Position
			look(u, "ring", u.kit.feet(root), 0, { beat = i })
			if i == 1 then
				shown(u, centre)
			end
			local startAt, last = os.clock(), 0
			local done: { [any]: boolean } = {}
			every(u, function(now)
				local front = math.min(a.distance, (now - startAt) * a.speed)
				around(u, centre, front, function(t, _, away)
					if not done[t] and away > last - 1 then
						done[t] = true
						land(u, t, centre, a.damage / a.beats, i == a.beats)
					end
				end)
				last = front
				return front >= a.distance
			end)
		end)
	end
end

-- Things circle the owner; whoever comes near is hit again and again, `beats` times at most.
KINDS.orbit = function(u)
	local a = u.a
	later(u, a.windup, function(root)
		look(u, "orbit", root.Position, a.seconds)
		shown(u, root.Position)
		local untilAt, pause = os.clock() + a.seconds, a.seconds / a.beats * 0.95
		local count: { [any]: number }, nextAt: { [any]: number } = {}, {}
		every(u, function(now)
			local r: BasePart? = u.core.Root(u.f)
			if not r or now >= untilAt then
				return true
			end
			around(u, r.Position, a.radius, function(t)
				if now >= (nextAt[t] or 0) and (count[t] or 0) < a.beats then
					nextAt[t] = now + pause
					count[t] = (count[t] or 0) + 1
					land(u, t, r.Position, a.damage / a.beats, count[t] == a.beats)
				end
			end)
			return false
		end)
	end)
end

-- A cloud or a pool on the ground: slow inside, and it stings now and then.
KINDS.cloud = function(u)
	local a = u.a
	later(u, a.windup, function(root)
		local at = u.kit.feet(root) + u.dir * a.distance
		look(u, "cloud", at, a.seconds)
		shown(u, at)
		local untilAt, pause = os.clock() + a.seconds, a.seconds / a.beats * 0.95
		local count: { [any]: number }, nextAt: { [any]: number }, slowAt = {}, {}, 0
		every(u, function(now)
			if now >= untilAt then
				return true
			end
			if now >= slowAt then
				slowAt = now + 0.25
				around(u, at, a.radius, function(t)
					u.core.Slow(t, a.slow[1], a.slow[2])
					if now >= (nextAt[t] or 0) and (count[t] or 0) < a.beats then
						nextAt[t] = now + pause
						count[t] = (count[t] or 0) + 1
						land(u, t, at, a.damage / a.beats, count[t] == a.beats)
					end
				end)
			end
			return false
		end)
	end)
end

------------------------------------------------------------------------------------------
-- Tricks
------------------------------------------------------------------------------------------
-- used just as somebody was about to hit: well timed
local function timed(u: Use)
	if u.core.Threatened(u.f) then
		bond(u)
	end
end

-- Holds the enemy. A block does not stop it; a dodge or stepping out of reach does.
KINDS.hold = function(u)
	one(u, function(t, tRoot, root)
		if land(u, t, root.Position, u.a.damage, true) ~= "hit" then
			return
		end
		shown(u, tRoot.Position, { target = t.inst, duration = u.a.hold })
		if u.a.push then
			later(u, u.a.hold - 0.05, function(r)
				local now: BasePart? = u.core.Root(t)
				local away = if now then flat(now.Position - r.Position) else Vector3.zero
				if away.Magnitude > 0.1 and t.lostUntil <= 0 then
					u.core.Knock(t, away.Unit, u.a.push)
				end
			end)
		end
	end)
end

KINDS.pull = function(u)
	one(u, function(t, tRoot, root)
		local across = flat(tRoot.Position - root.Position)
		if land(u, t, root.Position, u.a.damage, true) == "hit" then
			shown(u, tRoot.Position, { target = t.inst })
			if across.Magnitude > u.a.to + 1 and t.lostUntil <= 0 then
				u.core.Knock(t, -across.Unit, across.Magnitude - u.a.to)
			end
		end
	end)
end

KINDS.ram = function(u)
	one(u, function(t, tRoot, root)
		if land(u, t, root.Position, u.a.damage, true) == "hit" then
			shown(u, tRoot.Position, { target = t.inst })
		end
	end)
end

KINDS.shockwave = function(u)
	local a = u.a
	for i = 1, a.beats do
		later(u, a.windup + (i - 1) * (a.gap or 0), function(root)
			shown(u, root.Position, { beat = i })
			around(u, root.Position, a.radius, function(t, tRoot, away)
				if land(u, t, root.Position, a.damage / a.beats, i == a.beats) == "hit" and a.inward and away > 5 then
					u.core.Knock(t, -flat(tRoot.Position - root.Position).Unit, math.min(a.inward, away - 4))
				end
			end)
		end)
	end
end

KINDS.upheaval = function(u)
	one(u, function(_, tRoot)
		local spot = u.kit.feet(tRoot)
		look(u, "spot", spot, u.a.seconds)
		later(u, u.a.seconds, function()
			shown(u, spot)
			area(u, spot, u.a.radius, u.a.damage, true)
		end)
	end)
end

KINDS.trap = function(u, root)
	local a = u.a
	local at = u.kit.feet(root) + u.dir * a.distance
	shown(u, at, { duration = a.seconds })
	local armedAt, untilAt = os.clock() + a.windup, os.clock() + a.windup + a.seconds
	u.strikeAt = 0 -- it lies there: nobody stops it any more
	every(u, function(now)
		if now < armedAt then
			return false
		end
		local caught = false
		around(u, at, a.radius, function(t, tRoot)
			if not caught then
				caught = true
				if land(u, t, at, a.damage, true) == "hit" then
					shown(u, tRoot.Position, { target = t.inst, duration = a.hold })
				else
					look(u, "end", at, 0)
				end
			end
		end)
		return caught or now >= untilAt
	end)
end

-- Whoever is winding up an attack close by is stopped, and so is their pet.
KINDS.interrupt = function(u, root)
	local a = u.a
	shown(u, root.Position)
	local now = os.clock()
	around(u, root.Position, a.radius, function(t, tRoot)
		local theirs = t.petUse
		local petToo = theirs ~= nil and not theirs.stopped and now < theirs.strikeAt
		if not t.pending and not petToo then
			return
		end
		if petToo then
			theirs.stopped = true
			theirs.kit.look(theirs.core, theirs.f, theirs.a.id, "stop", tRoot.Position, 0)
		end
		if u.core.DealHit(u.f, t, { damage = 0, move = a.id, from = root.Position, stun = a.seconds, ignoreBlock = true }) == "hit" then
			bond(u)
		end
	end)
end

-- A guard on yourself; Combat.DealHit asks it before anything else.
KINDS.guard = function(u, root)
	local a, f = u.a, u.f
	timed(u)
	local mine = { untilTime = os.clock() + a.seconds, hits = a.hits, throwBack = a.throwBack, knockback = a.bounce, move = a.id }
	f.guard = mine
	shown(u, root.Position, { duration = a.seconds })
	table.insert(u.kit.running, function(now: number): boolean
		if f.guard ~= mine or now >= mine.untilTime or not u.kit.here(u.core, f) then
			if f.guard == mine then
				f.guard = nil
			end
			look(u, "end", root.Position, 0)
			return true
		end
		return false
	end)
end

-- A real wall in front of you: nobody walks or hits through it. (The screens draw a finished one there.)
KINDS.barrier = function(u)
	local a = u.a
	later(u, a.windup, function(root)
		timed(u)
		local at = u.kit.feet(root) + u.dir * a.distance + Vector3.new(0, 4, 0)
		shown(u, at, { duration = a.seconds })
		local home = workspace:FindFirstChild("CombatEffects")
		if not home then
			local made = Instance.new("Folder")
			made.Name = "CombatEffects"
			made.Parent = workspace
			home = made
		end
		local wall = Instance.new("Part")
		wall.Name = "PetWall"
		wall.Anchored, wall.CanTouch, wall.CastShadow = true, false, false
		wall.Transparency = 1
		wall.Size = Vector3.new(14, 8, 1.6)
		wall.CFrame = CFrame.lookAt(at, at + u.dir)
		wall.Parent = home
		table.insert(u.kit.walls, wall)
		u.core.After(a.seconds, function()
			local i = table.find(u.kit.walls, wall)
			if i then
				table.remove(u.kit.walls, i)
			end
			wall:Destroy()
		end)
	end)
end

KINDS.retreat = function(u, root)
	timed(u)
	shown(u, root.Position, { direction = -u.dir, duration = u.a.cloudSeconds })
	u.core.Knock(u.f, -u.dir, u.a.distance)
end

-- You are behind the enemy at once. Only where there is ground and no wall between. Returns whether it worked.
local function behind(u: Use, root: BasePart): boolean
	local a, f = u.a, u.f
	local body: any = if f.player then f.player.Character else f.inst
	local t = u.core.FindTarget(f, u.dir, a.range, a.cone)
	local tRoot: BasePart? = t and u.core.Root(t)
	if not t or not tRoot or not body then
		missed(u, root.Position)
		return false
	end
	timed(u)
	local back = flat(-tRoot.CFrame.LookVector)
	back = if back.Magnitude > 0.1 then back.Unit else u.dir
	onlyMap(u)
	local to = tRoot.Position + back * a.distance
	-- no wall between me and them, and none between them and the place behind them
	local ground = workspace:Raycast(to + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), mapParams)
	if not ground or workspace:Raycast(root.Position, tRoot.Position - root.Position, mapParams) or workspace:Raycast(tRoot.Position, back * (a.distance + 1), mapParams) then
		missed(u, root.Position)
		return false
	end
	shown(u, root.Position)
	local stand = Vector3.new(to.X, ground.Position.Y + 3, to.Z)
	body:PivotTo(CFrame.lookAt(stand, Vector3.new(tRoot.Position.X, stand.Y, tRoot.Position.Z)))
	u.dir = -back
	return true
end
KINDS.slip = function(u, root)
	behind(u, root)
end
-- ... and then the pet strikes from there.
KINDS.ambush = function(u, root)
	if behind(u, root) then
		look(u, "ready", root.Position, u.a.windup, { direction = u.dir })
		later(u, u.a.windup, function(r)
			look(u, "strike", r.Position, 0, { direction = u.dir })
			cone(u, r, u.dir, u.a.near, 60, u.a.damage, true)
		end)
	end
end

KINDS.leap = function(u, root)
	timed(u)
	shown(u, root.Position, { duration = u.a.seconds })
	u.core.RefillDodge(u.f)
	u.core.Haste(u.f, u.a.seconds, u.a.speedRatio)
end

-- The next hit cannot be blocked. It glows until then, and that hit winds up a little longer (Combat).
KINDS.buff = function(u, root)
	local f = u.f
	f.flareUntil = os.clock() + u.a.seconds
	f.flareMove = u.a.id
	shown(u, root.Position, { duration = u.a.seconds })
	table.insert(u.kit.running, function(now: number): boolean
		if now >= f.flareUntil or not u.kit.here(u.core, f) then
			look(u, "end", root.Position, 0)
			return true
		end
		return false
	end)
end

-- Almost see-through for everybody, for a moment. Hits still land.
KINDS.fade = function(u, root)
	local body = root.Parent
	if not body then
		return
	end
	timed(u)
	shown(u, root.Position, { duration = u.a.seconds })
	local was: { [BasePart]: number } = {}
	for _, part in ipairs(body:GetDescendants()) do
		if part:IsA("BasePart") and part.Transparency < 0.84 then
			was[part] = part.Transparency
			part.Transparency = 0.85
		end
	end
	u.core.After(u.a.seconds, function()
		for part, t in pairs(was) do
			if part.Parent then
				part.Transparency = t
			end
		end
	end)
end

-- The next last hit of the combo does more (Combat adds Config.Combat.markBonus).
KINDS.mark = function(u, root)
	u.f.markUntil = os.clock() + u.a.seconds
	u.f.markMove = u.a.id
	shown(u, root.Position, { duration = u.a.seconds })
end

------------------------------------------------------------------------------------------
-- `f` uses attack `a` in direction `dir`. The caller checked cooldown, state and zone.
------------------------------------------------------------------------------------------
function Strikes.Run(kit: Kit, core: any, f: any, a: any, dir: Vector3)
	local root: BasePart? = core.Root(f)
	local kind = KINDS[a.kind]
	if not root or not kind then
		return
	end
	local u: Use = { kit = kit, core = core, f = f, a = a, dir = dir, strikeAt = os.clock() + a.windup, stopped = false, bonded = false, target = core.FindTarget(f, dir, a.reach, 75) }
	f.petUse = u
	if a.windup > 0 and a.kind ~= "ambush" then
		core.Fx({ kind = "windup", attacker = f.inst, position = root.Position, move = a.id, direction = dir, duration = a.windup })
	end
	kind(u, root)
	if a.haste then
		core.Haste(f, a.haste[1], a.haste[2])
	end
end

return Strikes
