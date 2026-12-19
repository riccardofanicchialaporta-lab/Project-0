--!strict
-- Stage 13: pet moves and ultimates as data plus small effect blocks (COMBAT_DESIGN 9).
-- The data is in Config.Combat.petMoves and Config.Combat.ultimates. A new animal that uses
-- an effect block that exists needs no new code here.
--   pet move blocks   "hold" (Grip), "retreat" (Ash Step)
--   ultimate block    a sweep: things run forward in lanes. Three narrow lanes = Pack (jump,
--                     or stand between two); one wide lane = Wave (block it).
-- Every hit goes through Combat.DealHit, so the fairness limits, blocks, dodges and the
-- who-can-be-hit rule apply here exactly as for a punch.
-- The grey parts made here are placeholders with the right TIMING; art comes later.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local BattlePet = require(script.Parent.BattlePet)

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
}

local sweeps: { Sweep } = {}
local folder: Folder? = nil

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
	p.Parent = f
	return p
end

------------------------------------------------------------------------------------------
-- Pet moves
------------------------------------------------------------------------------------------
local BLOCKS: { [string]: (core: any, f: any, move: Config.CombatMove, dir: Vector3) -> () } = {}

-- Grip: after a short wind-up the pet bites the nearest enemy in front and holds them.
-- A block does not stop a hold; a dodge or stepping out of reach does.
BLOCKS.hold = function(core: any, f: any, move: Config.CombatMove, dir: Vector3)
	local root: BasePart? = core.Root(f)
	if not root then
		return
	end
	local seconds = move.holdSeconds or 1
	core.Fx({ kind = "windup", attacker = f.inst, position = root.Position, move = move.id, direction = dir, duration = move.windup })
	core.After(move.windup, function()
		local from: BasePart? = core.Root(f)
		if not from then
			return
		end
		local target = core.FindTarget(f, dir, move.range or 10, move.coneDegrees or 60)
		local targetRoot: BasePart? = target and core.Root(target)
		if not target or not targetRoot then
			core.Fx({ kind = "miss", attacker = f.inst, position = from.Position, move = move.id })
			return
		end
		local result = core.DealHit(f, target, { damage = 0, move = move.id, from = from.Position, stun = seconds, ignoreBlock = true })
		if result ~= "hit" then
			return
		end
		core.AddBond(f, C.bond.petMove)
		local at = targetRoot.Position
		core.Fx({ kind = "petMove", attacker = f.inst, target = target.inst, position = at, move = move.id, duration = seconds })
		BattlePet.Lunge(f, at - Vector3.new(0, 0.5, 0), seconds)
		local jaws = ghost("Grip", Vector3.new(0.8, 6.5, 6.5), CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(200, 190, 170), 0.4)
		jaws.Shape = Enum.PartType.Cylinder
		Debris:AddItem(jaws, seconds)
	end)
end

-- Ash Step: the player jumps back at once and leaves a cloud where they stood.
BLOCKS.retreat = function(core: any, f: any, move: Config.CombatMove, dir: Vector3)
	local root: BasePart? = core.Root(f)
	if not root then
		return
	end
	local at = root.Position
	local seconds = move.cloudSeconds or 2
	core.Fx({ kind = "petMove", attacker = f.inst, position = at, move = move.id, direction = -dir, duration = seconds })
	if core.Threatened(f) then
		core.AddBond(f, C.bond.petMove) -- used just as somebody was about to hit: well timed
	end
	core.Knock(f, -dir, move.distance or 14)
	local radius = move.cloudRadius or 6
	local cloud = ghost("AshCloud", Vector3.one * radius * 2, CFrame.new(at), Color3.fromRGB(70, 70, 80), 0.15)
	cloud.Shape = Enum.PartType.Ball
	cloud.Material = Enum.Material.SmoothPlastic
	TweenService:Create(cloud, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	Debris:AddItem(cloud, seconds + 0.1)
end

function PetMoves.Run(core: any, f: any, move: Config.CombatMove, dir: Vector3)
	local block = BLOCKS[move.kind]
	if block then
		block(core, f, move, dir)
	end
end

------------------------------------------------------------------------------------------
-- Ultimates: a sweep. The things stand at the start line for the whole wind-up (the warning),
-- then run forward. A fighter is hit when the front passes them inside a lane.
------------------------------------------------------------------------------------------
function PetMoves.Ultimate(core: any, f: any, ult: Config.CombatUltimate, dir: Vector3)
	local root: BasePart? = core.Root(f)
	if not root then
		return
	end
	local moveName = "ult:" .. ult.id
	local origin = root.Position + dir * 3
	local right = dir:Cross(Vector3.yAxis)
	local feetY = root.Position.Y - 3
	core.Fx({ kind = "windup", attacker = f.inst, position = root.Position, move = moveName, direction = dir, duration = ult.windup })
	local wide = ult.laneHalfWidth > 6
	local parts: { BasePart } = {}
	for _, lane in ipairs(ult.lanes) do
		local size = if wide then Vector3.new(ult.laneHalfWidth * 2, 9, 1.5) else Vector3.new(ult.laneHalfWidth * 2 - 1, 3, 5)
		local start = Vector3.new(origin.X, feetY + size.Y / 2, origin.Z) + right * lane
		local color = if wide then Color3.fromRGB(45, 45, 60) else Color3.fromRGB(150, 145, 135)
		table.insert(parts, ghost(ult.id, size, CFrame.lookAt(start, start + dir), color, if wide then 0.45 else 0.25))
	end
	table.insert(sweeps, {
		f = f,
		ult = ult,
		moveName = moveName,
		origin = origin,
		dir = dir,
		right = right,
		startAt = os.clock() + ult.windup,
		last = -1.5,
		launched = false,
		hit = {},
		parts = parts,
	})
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
		core.Fx({ kind = "ultimate", attacker = s.f.inst, position = s.origin, move = s.moveName, direction = s.dir, duration = seconds })
		for _, part in ipairs(s.parts) do
			TweenService:Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { CFrame = part.CFrame + s.dir * ult.distance }):Play()
		end
	end
	local front = math.min(ult.distance, (now - s.startAt) * ult.speed)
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
								damage = ult.damage * (1 + core.RarityBonus(s.f)),
								move = s.moveName,
								from = root.Position - s.dir * 4, -- it comes from where it runs from
								knockdown = ult.knockdown,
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

-- Called every frame by Combat's one loop; does nothing while no ultimate is running.
function PetMoves.Step(core: any, now: number)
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
