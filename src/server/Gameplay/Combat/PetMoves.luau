--!strict
-- The ultimates as data plus one function per kind (COMBAT_DESIGN 9), and the frame loop they share with the
-- pets' own three attacks (Combat/PetStrikes). The data is in Config.Combat.ultimates. A new animal that
-- uses a kind that exists needs no new code here.
--   ultimate kinds    sweeps (things run forward in lanes): Pack, Wave, Charge, Line, Passes,
--                     Rebound, Copies. Marked spots (a warning, then a burst): Crash, Dive, Rain,
--                     Ring, Quake, Pull. Close by: Flurry. Stage 22: Swarm (Rain with a short
--                     warning), Beam and Eruption (sweeps), Cage, Howl, Eclipse.
-- Every hit goes through Combat.DealHit, so the fairness limits, blocks, dodges and the
-- who-can-be-hit rule apply here exactly as for a punch.
-- The grey parts made here are placeholders with the right TIMING; art comes later.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Log = require((script:FindFirstAncestor("Gameplay") :: Instance).Log)
local Strikes = require(script.Parent.PetStrikes)
local Surprises = require(script.Parent.Surprises)

local PetMoves = {}

local C = Config.Combat

type Sweep = {
	f: any,
	ult: Config.CombatUltimate,
	moveName: string,
	origin: Vector3,
	dir: Vector3,
	right: Vector3,
	startAt: number,
	last: number,
	launched: boolean,
	hit: { [any]: boolean },
	parts: { BasePart },
	damage: number,
	fake: boolean?, -- Copies: it only looks like an attack
	quiet: boolean?, -- not the first one of this ultimate: no big "ultimate" effect again
}

local sweeps: { Sweep } = {}
-- Things that run for a while (a shadow that follows, a ring that grows): called every frame
-- with the time, until they return true.
local running: { (now: number) -> boolean } = {}
local walls: { BasePart } = {} -- standing walls (a pet's barrier, Age of Ice), newest last
local folder: Folder? = nil

-- The looks are drawn on each player's screen (client Combat/UltLooks and Combat/PetMoveLooks),
-- from the messages of `look` below. GREY = true shows the old grey boxes too (for finding errors).
-- Without it those boxes still exist, but in a folder that no player gets.
local GREY = false
local unseen = Instance.new("Folder")
unseen.Name = "CombatEffectsUnseen"
unseen.Parent = game:GetService("ServerStorage")

-- Tells every screen near by where and when a part of a move happens. what: "run" (a sweep starts at
-- `at` in `direction` after `duration`), "fall", "hunt", "lock", "drop", "ring", "quake", "whirl", "slash",
-- "cage" (direction = the way to the gap), "howl", "dark" (safe = the light), "spot", "stop", "end".
-- `duration` is always the time until it can hit, so the drawing and the hit agree.
local function look(core: any, f: any, move: string, what: string, at: Vector3, duration: number, more: { [string]: any }?)
	local fx: { [string]: any } = { kind = "look", what = what, attacker = f.inst, position = at, move = move, duration = duration }
	for k, v in pairs(more or {}) do
		fx[k] = v
	end
	core.Fx(fx)
end
PetMoves.Look = look

local function ghost(name: string, size: Vector3, cf: CFrame, color: Color3, transparency: number): Part
	local f = folder
	if not f or not f.Parent then
		local made = Instance.new("Folder")
		made.Name = "CombatEffects"
		made.Parent = workspace
		folder = made
		f = made
	end
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.Neon
	p.Transparency = transparency
	p.Parent = if GREY then f else unseen
	return p
end

------------------------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------------------------
-- A flat circle on the ground: "something lands here".
local function marker(at: Vector3, radius: number, color: Color3, seconds: number): Part
	local p = ghost("Marker", Vector3.new(0.3, radius * 2, radius * 2), CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2), color, 0.55)
	p.Shape = Enum.PartType.Cylinder
	Debris:AddItem(p, seconds)
	return p
end

local function feet(root: BasePart): Vector3
	return root.Position - Vector3.new(0, 2.8, 0)
end

local function here(core: any, f: any): boolean
	return core.Fighters()[f.inst] == f and f.lostUntil <= 0
end

-- Everybody `f` may hit in a circle. Returns how many were hit.
type Burst = { damage: number, move: string, radius: number, jumpAvoids: boolean?, blockRatio: number?, knockdown: boolean?, stun: number?, big: boolean? }
local function burst(core: any, f: any, at: Vector3, b: Burst): number
	local now = os.clock()
	local n = 0
	for _, t in pairs(core.Fighters()) do
		local root: BasePart? = if t ~= f then core.Root(t) else nil
		if root then
			local rel = root.Position - at
			if Vector3.new(rel.X, 0, rel.Z).Magnitude <= b.radius and math.abs(rel.Y) <= 12 and core.CanHit(f, t, now) then
				if b.jumpAvoids and core.Airborne(t, C.jumpClearStuds) then
					core.Fx({ kind = "miss", attacker = f.inst, target = t.inst, position = root.Position, move = "jumped" })
				else
					local result = core.DealHit(f, t, {
						damage = b.damage * core.PetPower(f),
						move = b.move,
						from = at,
						knockdown = b.knockdown,
						stun = if b.knockdown then nil else b.stun,
						blockRatio = b.blockRatio,
						noStagger = true,
						big = b.big,
					})
					if result == "hit" then
						n += 1
					end
				end
			end
		end
	end
	return n
end

local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Include
-- Is one of the raised walls between these two places?
function PetMoves.Walled(from: Vector3, to: Vector3): boolean
	if #walls == 0 then
		return false
	end
	wallParams.FilterDescendantsInstances = walls
	return workspace:Raycast(from, to - from, wallParams) ~= nil
end

-- One of a pet's three attacks (shared PetAttacks).
local kit = { running = running, walls = walls, look = look, feet = feet, here = here }
function PetMoves.Run(core: any, f: any, attack: any, dir: Vector3)
	Strikes.Run(kit, core, f, attack, dir)
end

------------------------------------------------------------------------------------------
-- Ultimates. Every kind warns for the whole wind-up (at least 0.7 s), is over within 2.5 s,
-- does about 25 damage in all, and can be avoided (`avoid` in Config.Combat.ultimates).
------------------------------------------------------------------------------------------
-- Things stand at a start line, then run forward in lanes. A fighter is hit when the front
-- passes them inside a lane.
local function addSweep(core: any, f: any, ult: Config.CombatUltimate, origin: Vector3, feetY: number, dir: Vector3, startIn: number, damage: number, quiet: boolean?, fake: boolean?)
	local right = dir:Cross(Vector3.yAxis)
	local wide = ult.laneHalfWidth > 6
	local parts: { BasePart } = {}
	local color: Color3 = f.color or Color3.fromRGB(150, 145, 135)
	for _, lane in ipairs(ult.lanes) do
		local size = if wide then Vector3.new(ult.laneHalfWidth * 2, 9, 1.5) else Vector3.new(ult.laneHalfWidth * 2 - 1, math.max(3, ult.laneHalfWidth * 1.5), 5)
		local start = Vector3.new(origin.X, feetY + size.Y / 2, origin.Z) + right * lane
		table.insert(parts, ghost(ult.id, size, CFrame.lookAt(start, start + dir), color, if wide then 0.45 else 0.25))
	end
	local sweep: Sweep = {
		f = f,
		ult = ult,
		moveName = "ult:" .. ult.id,
		origin = origin,
		dir = dir,
		right = right,
		startAt = os.clock() + startIn,
		last = -1.5,
		launched = false,
		hit = {},
		parts = parts,
		damage = damage,
		quiet = quiet,
		fake = fake,
	}
	table.insert(sweeps, sweep)
	look(core, f, sweep.moveName, "run", Vector3.new(origin.X, feetY, origin.Z), startIn, { direction = dir, fake = fake, later = quiet })
end

-- Who the ultimate is aimed at, and where they stand (or a spot in front if there is nobody).
local function aimedAt(core: any, f: any, root: BasePart, dir: Vector3, range: number): (any?, Vector3)
	local target = core.FindTarget(f, dir, range, 75)
	local tRoot: BasePart? = target and core.Root(target)
	if target and tRoot then
		return target, feet(tRoot)
	end
	return nil, feet(root) + dir * range * 0.5
end

local function shown(core: any, f: any, ult: Config.CombatUltimate, at: Vector3)
	core.Fx({ kind = "ultimate", attacker = f.inst, position = at, move = "ult:" .. ult.id, duration = ult.show })
end

type UltKind = (core: any, f: any, ult: Config.CombatUltimate, root: BasePart, dir: Vector3) -> ()
local KINDS: { [string]: UltKind } = {}

local function oneSweep(core: any, f: any, ult: Config.CombatUltimate, root: BasePart, dir: Vector3)
	addSweep(core, f, ult, root.Position + dir * 3, root.Position.Y - 3, dir, ult.windup, ult.damage)
end
KINDS.Pack, KINDS.Wave, KINDS.Charge, KINDS.Line = oneSweep, oneSweep, oneSweep, oneSweep

local WARN = 0.12 -- how long a later pass stands at its start before it runs

-- Passes and Rebound: the thing runs to the far end, then comes back, again and again. A
-- Rebound turns toward where the enemy is each time; a Pass always keeps its line.
local function backAndForth(core: any, f: any, ult: Config.CombatUltimate, root: BasePart, dir: Vector3)
	local damages = ult.beatDamage or { ult.damage }
	local feetY = root.Position.Y - 3
	local target = core.FindTarget(f, dir, ult.distance, 75)
	local at, way = root.Position + dir * 3, dir
	addSweep(core, f, ult, at, feetY, way, ult.windup, damages[1])
	for i = 2, #damages do
		core.After(ult.windup + (i - 1) * (ult.gap or 0.6) - WARN, function()
			if not here(core, f) then
				return
			end
			at += way * ult.distance
			way = -way
			if ult.kind == "Rebound" then
				local tRoot: BasePart? = target and core.Root(target)
				local to = if tRoot then (tRoot.Position - at) * Vector3.new(1, 0, 1) else Vector3.zero
				if to.Magnitude > 4 then
					way = to.Unit
				end
			end
			addSweep(core, f, ult, at, feetY, way, WARN, damages[i], true)
		end)
	end
end
KINDS.Passes, KINDS.Rebound = backAndForth, backAndForth

-- Copies: they stand around the enemy, then all run in. Only the one with footprints is real.
KINDS.Copies = function(core, f, ult, root, dir)
	local _, spot = aimedAt(core, f, root, dir, ult.range or 34)
	local n = ult.beats or 4
	local real = math.random(1, n)
	for i = 1, n do
		local angle = (i - 1) / n * 2 * math.pi + math.pi / 4
		local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local from = spot - way * ult.distance * 0.6 + Vector3.new(0, 2.8, 0)
		addSweep(core, f, ult, from, spot.Y - 0.2, way, ult.windup, ult.damage, i ~= real, i ~= real)
		if i == real then
			for step = 1, 5 do
				marker(spot - way * (ult.distance * 0.6 - step * 2.6), 0.9, Color3.fromRGB(30, 30, 40), ult.windup + ult.show).Transparency = 0.1
			end
		end
	end
end

local function areaBurst(core: any, f: any, ult: Config.CombatUltimate, at: Vector3, damage: number)
	burst(core, f, at, { damage = damage, move = "ult:" .. ult.id, radius = ult.radius or 8, jumpAvoids = ult.jumpAvoids, blockRatio = ult.blockRatio, knockdown = ult.knockdown, stun = C.hitStunSeconds, big = true })
end

KINDS.Crash = function(core, f, ult, root, dir)
	local _, spot = aimedAt(core, f, root, dir, ult.range or 34)
	local color: Color3 = f.color or Color3.fromRGB(200, 120, 80)
	marker(spot, ult.radius or 10, Color3.fromRGB(255, 110, 80), ult.windup)
	local body = ghost(ult.id, Vector3.new(4, 4, 6), CFrame.new(spot + Vector3.new(0, 34, 0)), color, 0.15)
	TweenService:Create(body, TweenInfo.new(ult.windup, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(spot + Vector3.new(0, 2, 0)) }):Play()
	Debris:AddItem(body, ult.windup + 0.3)
	look(core, f, "ult:" .. ult.id, "fall", spot, ult.windup)
	core.After(ult.windup, function()
		if here(core, f) then
			shown(core, f, ult, spot)
			areaBurst(core, f, ult, spot, ult.damage)
		end
	end)
end

-- Dive: the shadow follows the enemy, then stands still for `gap` seconds: that is the moment.
KINDS.Dive = function(core, f, ult, root, dir)
	local target, spot = aimedAt(core, f, root, dir, ult.range or 40)
	local lockAt = os.clock() + ult.windup - (ult.gap or 0.45)
	local shadow = marker(spot, ult.radius or 7, Color3.fromRGB(25, 25, 40), ult.windup + 0.2)
	shadow.Material = Enum.Material.SmoothPlastic
	look(core, f, "ult:" .. ult.id, "hunt", spot, ult.windup, { target = target and target.inst })
	table.insert(running, function(now: number): boolean
		if now >= lockAt or not here(core, f) then
			look(core, f, "ult:" .. ult.id, "lock", spot, ult.gap or 0.45)
			shadow.Color = Color3.fromRGB(255, 80, 80)
			return true
		end
		local tRoot: BasePart? = target and core.Root(target)
		if tRoot then
			spot = feet(tRoot)
			shadow.Position = spot
		end
		return false
	end)
	core.After(ult.windup, function()
		if here(core, f) then
			local body = ghost(ult.id, Vector3.new(5, 3, 5), CFrame.new(spot + Vector3.new(0, 1.5, 0)), f.color or Color3.fromRGB(200, 200, 220), 0.2)
			Debris:AddItem(body, 0.3)
			shown(core, f, ult, spot)
			areaBurst(core, f, ult, spot, ult.damage)
		end
	end)
end

-- Rain: each spot is marked where the enemy stands at that moment, and lands 0.5 s later.
KINDS.Rain = function(core, f, ult, root, dir)
	local target, first = aimedAt(core, f, root, dir, ult.range or 40)
	local lead = ult.lead or 0.5
	for i = 1, ult.beats or 5 do
		core.After(ult.windup - lead + (i - 1) * (ult.gap or 0.4), function()
			if not here(core, f) then
				return
			end
			local tRoot: BasePart? = target and core.Root(target)
			local spot = if tRoot then feet(tRoot) else first + Vector3.new(math.random(-8, 8), 0, math.random(-8, 8))
			marker(spot, ult.radius or 5, Color3.fromRGB(255, 110, 80), lead)
			look(core, f, "ult:" .. ult.id, "drop", spot, lead, { beat = i })
			core.After(lead, function()
				if here(core, f) then
					if i == 1 then
						shown(core, f, ult, spot)
					end
					local spike = ghost(ult.id, Vector3.new(2, 8, 2), CFrame.new(spot + Vector3.new(0, 4, 0)), f.color or Color3.fromRGB(140, 110, 80), 0.1)
					Debris:AddItem(spike, 0.25)
					areaBurst(core, f, ult, spot, (ult.beatDamage or {})[i] or ult.damage / (ult.beats or 5))
				end
			end)
		end)
	end
end

-- Ring: it grows from you outward along the ground. Each enemy is checked once, as it passes.
KINDS.Ring = function(core, f, ult, root, _dir)
	local centre = feet(root)
	marker(centre, 4, Color3.fromRGB(120, 200, 255), ult.windup)
	look(core, f, "ult:" .. ult.id, "ring", centre, ult.windup)
	core.After(ult.windup, function()
		if not here(core, f) then
			return
		end
		shown(core, f, ult, centre)
		local wave = marker(centre, 1, Color3.fromRGB(120, 200, 255), ult.distance / ult.speed + 0.2)
		local startAt, last = os.clock(), 0
		TweenService:Create(wave, TweenInfo.new(ult.distance / ult.speed, Enum.EasingStyle.Linear), { Size = Vector3.new(1, ult.distance * 2, ult.distance * 2) }):Play()
		local done: { [any]: boolean } = {}
		table.insert(running, function(now: number): boolean
			if not here(core, f) then
				return true
			end
			local front = math.min(ult.distance, (now - startAt) * ult.speed)
			for _, t in pairs(core.Fighters()) do
				local tRoot: BasePart? = if t ~= f and not done[t] then core.Root(t) else nil
				if tRoot then
					local rel = tRoot.Position - centre
					local away = Vector3.new(rel.X, 0, rel.Z).Magnitude
					if away > last and away <= front and math.abs(rel.Y) <= 12 and core.CanHit(f, t, now) then
						done[t] = true
						if core.Airborne(t, C.jumpClearStuds) then
							core.Fx({ kind = "miss", attacker = f.inst, target = t.inst, position = tRoot.Position, move = "jumped" })
						else
							core.DealHit(f, t, { damage = ult.damage * core.PetPower(f), move = "ult:" .. ult.id, from = centre, knockdown = ult.knockdown, blockRatio = ult.blockRatio, noStagger = true, big = true })
						end
					end
				end
			end
			last = front
			return front >= ult.distance
		end)
	end)
end

KINDS.Quake = function(core, f, ult, root, _dir)
	local centre = feet(root)
	look(core, f, "ult:" .. ult.id, "quake", centre, ult.windup)
	for i, damage in ipairs(ult.beatDamage or { ult.damage }) do
		local at = ult.windup + (i - 1) * (ult.gap or 0.7)
		core.After(at - 0.35, function()
			if here(core, f) then
				marker(centre, ult.radius or 24, Color3.fromRGB(255, 170, 80), 0.35).Transparency = 0.75
			end
		end)
		core.After(at, function()
			if here(core, f) then
				if i == 1 then
					shown(core, f, ult, centre)
				end
				marker(centre, ult.radius or 24, Color3.fromRGB(255, 90, 60), 0.15)
				areaBurst(core, f, ult, centre, damage)
			end
		end)
	end
end

-- Pull: a whirl drags everybody near it to the middle, then it bursts.
KINDS.Pull = function(core, f, ult, root, dir)
	local _, spot = aimedAt(core, f, root, dir, ult.range or 30)
	local radius = ult.radius or 8
	marker(spot, radius, Color3.fromRGB(255, 110, 80), ult.windup)
	marker(spot, radius * 2, Color3.fromRGB(90, 150, 200), ult.windup).Transparency = 0.8
	look(core, f, "ult:" .. ult.id, "whirl", spot, ult.windup)
	local nextPull, burstAt = os.clock() + 0.35, os.clock() + ult.windup
	table.insert(running, function(now: number): boolean
		if now >= burstAt - 0.2 or not here(core, f) then
			return true
		end
		if now >= nextPull then
			nextPull = now + 0.3
			for _, t in pairs(core.Fighters()) do
				local tRoot: BasePart? = if t ~= f then core.Root(t) else nil
				if tRoot then
					local to = (spot - tRoot.Position) * Vector3.new(1, 0, 1)
					-- a dodge is faster than the whirl: it is left alone, so it really gets you out
					local fast = (tRoot.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 26
					if to.Magnitude > 3 and to.Magnitude <= radius * 2 and not fast and core.CanHit(f, t, now) then
						core.Push(t, to.Unit * 18)
					end
				end
			end
		end
		return false
	end)
	core.After(ult.windup, function()
		if here(core, f) then
			shown(core, f, ult, spot)
			areaBurst(core, f, ult, spot, ult.damage)
		end
	end)
end

-- Flurry: slashes in front of you. If the first one is blocked or dodged, it is over.
KINDS.Flurry = function(core, f, ult, startRoot, dir)
	local damages = ult.beatDamage or { ult.damage }
	look(core, f, "ult:" .. ult.id, "slash", startRoot.Position, ult.windup, { direction = dir })
	local over = false
	for i, damage in ipairs(damages) do
		core.After(ult.windup + (i - 1) * (ult.gap or 0.2), function()
			local root: BasePart? = core.Root(f)
			if over or not root or not here(core, f) then
				return
			end
			if i == 1 then
				shown(core, f, ult, root.Position + dir * 4)
			end
			local slash = ghost(ult.id, Vector3.new(8, 0.3, 1), CFrame.lookAt(root.Position + dir * 5, root.Position + dir * 8) * CFrame.Angles(0, 0, (i % 2 * 2 - 1) * 0.6), f.color or Color3.fromRGB(230, 220, 160), 0.1)
			Debris:AddItem(slash, 0.15)
			local target = core.FindTarget(f, dir, ult.range or 12, 60)
			if not target then
				over = i == 1
				if over then
					look(core, f, "ult:" .. ult.id, "stop", root.Position, 0)
				end
				return
			end
			local last = i == #damages
			local result = core.DealHit(f, target, {
				damage = damage * core.PetPower(f),
				move = "ult:" .. ult.id,
				from = root.Position,
				stun = if last then nil else C.hitStunSeconds,
				knockdown = if last then ult.knockdown else nil,
				blockRatio = ult.blockRatio,
				noStagger = true,
				big = last,
			})
			if i == 1 and result ~= "hit" then
				over = true
				look(core, f, "ult:" .. ult.id, "stop", root.Position, 0)
			end
		end)
	end
end

-- Stage 22 kinds ------------------------------------------------------------------------
-- Swarm: like Rain, but each spot shows only a short moment before it lands.
KINDS.Swarm = KINDS.Rain
-- Beam and Eruption run forward like the other sweeps (Eruption in three lanes, with safe gaps).
KINDS.Beam, KINDS.Eruption = oneSweep, oneSweep

-- Cage: lights ring the enemy, then burst. Anyone inside is hit, except in the gap.
KINDS.Cage = function(core, f, ult, root, dir)
	local _, centre = aimedAt(core, f, root, dir, ult.range or 34)
	local radius = ult.radius or 9
	local gapAngle = math.random() * 2 * math.pi
	local gapHalf = math.rad((ult.gapDegrees or 50) / 2)
	local gapWay = Vector3.new(math.cos(gapAngle), 0, math.sin(gapAngle))
	for i = 0, 11 do
		local a = i / 12 * 2 * math.pi
		local way = Vector3.new(math.cos(a), 0, math.sin(a))
		if math.acos(math.clamp(way:Dot(gapWay), -1, 1)) > gapHalf then
			marker(centre + way * radius, 1.2, Color3.fromRGB(255, 230, 120), ult.windup + 0.2).Transparency = 0.2
		end
	end
	marker(centre + gapWay * radius, 2.5, Color3.fromRGB(120, 255, 140), ult.windup).Transparency = 0.4
	look(core, f, "ult:" .. ult.id, "cage", centre, ult.windup, { direction = gapWay })
	core.After(ult.windup, function()
		if not here(core, f) then
			return
		end
		shown(core, f, ult, centre)
		local now = os.clock()
		for _, t in pairs(core.Fighters()) do
			local tRoot: BasePart? = if t ~= f then core.Root(t) else nil
			if tRoot then
				local rel = (tRoot.Position - centre) * Vector3.new(1, 0, 1)
				local inGap = rel.Magnitude > radius * 0.45 and math.acos(math.clamp(rel.Unit:Dot(gapWay), -1, 1)) <= gapHalf
				if rel.Magnitude <= radius and not inGap and math.abs(tRoot.Position.Y - centre.Y) <= 12 and core.CanHit(f, t, now) then
					core.DealHit(f, t, { damage = ult.damage * core.PetPower(f), move = "ult:" .. ult.id, from = centre, knockdown = ult.knockdown, blockRatio = ult.blockRatio, noStagger = true, big = true })
				end
			end
		end
	end)
end

-- Howl: a cone of sound in front of the pet's owner. To its side or behind is safe.
KINDS.Howl = function(core, f, ult, root, dir)
	local from = feet(root)
	local half = math.rad(ult.coneDegrees or 45)
	look(core, f, "ult:" .. ult.id, "howl", from, ult.windup, { direction = dir })
	for step = 1, 4 do
		marker(from + dir * step * (ult.radius or 24) / 4, step * 2, Color3.fromRGB(255, 160, 90), ult.windup).Transparency = 0.7
	end
	core.After(ult.windup, function()
		local r: BasePart? = core.Root(f)
		if not r or not here(core, f) then
			return
		end
		shown(core, f, ult, r.Position + dir * 6)
		local now = os.clock()
		for _, t in pairs(core.Fighters()) do
			local tRoot: BasePart? = if t ~= f then core.Root(t) else nil
			if tRoot then
				local rel = (tRoot.Position - r.Position) * Vector3.new(1, 0, 1)
				local inside = rel.Magnitude <= (ult.radius or 24) and (rel.Magnitude < 2 or math.acos(math.clamp(rel.Unit:Dot(dir), -1, 1)) <= half)
				if inside and math.abs(tRoot.Position.Y - r.Position.Y) <= 12 and core.CanHit(f, t, now) then
					core.DealHit(f, t, { damage = ult.damage * core.PetPower(f), move = "ult:" .. ult.id, from = r.Position, knockdown = ult.knockdown, blockRatio = ult.blockRatio, noStagger = true, big = true })
				end
			end
		end
	end)
end

-- Eclipse: everything around goes dark except one spot of light beside the owner.
KINDS.Eclipse = function(core, f, ult, root, dir)
	local centre = feet(root)
	local side = dir:Cross(Vector3.yAxis) * (if math.random() < 0.5 then 1 else -1)
	local safe = centre + side * (ult.safeDistance or 12)
	local safeRadius = ult.safeRadius or 6
	marker(centre, ult.radius or 30, Color3.fromRGB(20, 15, 35), ult.windup).Transparency = 0.6
	marker(safe, safeRadius, Color3.fromRGB(255, 240, 170), ult.windup + 0.2).Transparency = 0.1
	look(core, f, "ult:" .. ult.id, "dark", centre, ult.windup, { safe = safe })
	core.After(ult.windup, function()
		if not here(core, f) then
			return
		end
		shown(core, f, ult, centre)
		local now = os.clock()
		for _, t in pairs(core.Fighters()) do
			local tRoot: BasePart? = if t ~= f then core.Root(t) else nil
			if tRoot then
				local away = ((tRoot.Position - centre) * Vector3.new(1, 0, 1)).Magnitude
				local lit = ((tRoot.Position - safe) * Vector3.new(1, 0, 1)).Magnitude <= safeRadius
				if away <= (ult.radius or 30) and not lit and math.abs(tRoot.Position.Y - centre.Y) <= 12 and core.CanHit(f, t, now) then
					core.DealHit(f, t, { damage = ult.damage * core.PetPower(f), move = "ult:" .. ult.id, from = centre, knockdown = ult.knockdown, blockRatio = ult.blockRatio, noStagger = true, big = true })
				end
			end
		end
	end)
end

function PetMoves.Ultimate(core: any, f: any, ult: Config.CombatUltimate, dir: Vector3)
	local root: BasePart? = core.Root(f)
	local kind = KINDS[ult.kind]
	if not root or not kind then
		return
	end
	core.Fx({ kind = "windup", attacker = f.inst, position = root.Position, move = "ult:" .. ult.id, direction = dir, duration = ult.windup })
	if ult.surprise and Surprises.Has(ult.id) then
		Surprises.Run({ running = running, walls = walls }, core, f, ult, root, dir) -- Legendary and Mythic
		return
	end
	kind(core, f, ult, root, dir)
end

-- Returns true when the sweep is over.
local function stepSweep(core: any, s: Sweep, now: number): boolean
	local fighters = core.Fighters()
	if fighters[s.f.inst] ~= s.f then
		return true -- the player left
	end
	if now < s.startAt then
		return false
	end
	local ult = s.ult
	local seconds = ult.distance / ult.speed
	if not s.launched then
		s.launched = true
		if not s.quiet then
			core.Fx({ kind = "ultimate", attacker = s.f.inst, position = s.origin, move = s.moveName, direction = s.dir, duration = seconds })
		end
		for _, part in ipairs(s.parts) do
			TweenService:Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { CFrame = part.CFrame + s.dir * ult.distance }):Play()
		end
	end
	local front = math.min(ult.distance, (now - s.startAt) * ult.speed)
	if s.fake then
		return front >= ult.distance
	end
	for _, t in pairs(fighters) do
		if t ~= s.f and not s.hit[t] then
			local root: BasePart? = core.Root(t)
			if root then
				local rel = root.Position - s.origin
				local ahead = rel:Dot(s.dir)
				if ahead > s.last and ahead <= front and math.abs(rel.Y) <= 10 then
					local sideways = rel:Dot(s.right)
					local inLane = false
					for _, lane in ipairs(ult.lanes) do
						if math.abs(sideways - lane) <= ult.laneHalfWidth then
							inLane = true
							break
						end
					end
					if inLane and core.CanHit(s.f, t, now) then
						s.hit[t] = true
						if ult.jumpAvoids and core.Airborne(t, C.jumpClearStuds) then
							core.Fx({ kind = "miss", attacker = s.f.inst, target = t.inst, position = root.Position, move = "jumped" })
						else
							core.DealHit(s.f, t, {
								damage = s.damage * core.PetPower(s.f),
								move = s.moveName,
								-- it comes from where it runs from; a Passes ultimate comes back from
								-- behind, so a held block covers every side ("Block all three")
								from = if ult.kind == "Passes" then root.Position + root.CFrame.LookVector * 0.3 else root.Position - s.dir * 4,
								knockdown = ult.knockdown,
								stun = if ult.knockdown then nil else C.hitStunSeconds,
								blockRatio = ult.blockRatio,
								noStagger = true,
								big = true,
							})
						end
					end
				end
			end
		end
	end
	s.last = front
	return front >= ult.distance
end

local lastWarning = -math.huge
-- Called every frame by Combat's one loop; does nothing while no ultimate or attack is running.
function PetMoves.Step(core: any, now: number)
	for i = #running, 1, -1 do
		local ok, done = pcall(running[i], now)
		if not ok or done then
			table.remove(running, i)
		end
		if not ok and now - lastWarning > 10 then
			lastWarning = now
			Log.Warn("Combat", "a pet attack stopped: %s", tostring(done))
		end
	end
	if #sweeps == 0 then
		return
	end
	for i = #sweeps, 1, -1 do
		local s = sweeps[i]
		local ok, done = pcall(stepSweep, core, s, now)
		if not ok or done then
			table.remove(sweeps, i)
			for _, part in ipairs(s.parts) do
				Debris:AddItem(part, if ok then 0.25 else 0)
			end
		end
	end
end

return PetMoves
