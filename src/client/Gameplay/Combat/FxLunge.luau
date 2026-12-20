--!strict
-- The lunge (D-100): each strike carries you the last few studs to the target and turns you to
-- face it, so a punch meets a body instead of the air. Never closer than `stopAt`.
-- Only this device can move its own character (it runs the physics). It uses its own
-- LinearVelocity, the way MovementInput does its dodge, because a LinearVelocity works together
-- with the Character Controller Library; it never touches the active controller. The server
-- allows the distance and still checks it.
-- Runs for about an eighth of a second per strike, and not at all in between.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local FxLunge = {}

local SECONDS = 0.12
local TURN_SPEED = 32 -- higher = turns faster; about 0.1 s for a half turn, without a snap
local FORCE = 1e6
local END_SPEED = 6 -- speed kept after the lunge when no direction is held

type Run = {
	model: Model,
	root: BasePart,
	hum: Humanoid,
	aim: Vector3,
	target: BasePart?,
	stopAt: number,
	budget: number, -- studs it may still move; 0: only turn
	passed: number, -- seconds
	pace: number, -- speed toward the target when it began: never slower than this on the way in
	turn: boolean,
}

local player = Players.LocalPlayer
local run: Run? = nil
local connection: RBXScriptConnection? = nil

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function driveOf(root: BasePart): LinearVelocity
	local found = root:FindFirstChild("LungeDrive")
	if found and found:IsA("LinearVelocity") then
		return found
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "LungeAttachment"
	attachment.Parent = root
	local drive = Instance.new("LinearVelocity")
	drive.Name = "LungeDrive"
	drive.Attachment0 = attachment
	drive.RelativeTo = Enum.ActuatorRelativeTo.World
	drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane -- the height stays free
	drive.PrimaryTangentAxis = Vector3.xAxis
	drive.SecondaryTangentAxis = Vector3.zAxis
	drive.MaxForce = FORCE
	drive.Enabled = false
	drive.Parent = root
	return drive
end

-- A dodge or dash-jump is stronger than the lunge.
local function movingByItself(root: BasePart): boolean
	local move = root:FindFirstChild("MoveDrive")
	return move ~= nil and move:IsA("LinearVelocity") and move.Enabled
end

local function helpless(model: Model): boolean
	return model:GetAttribute("Ragdoll") == true or player:GetAttribute("Downed") == true or player:GetAttribute("Stunned") == true
end

-- The way is covered softly: slow, fast, slow (share of the distance after share t of the time).
-- Not softer than this: the fastest moment must stay well under CombatInput's DASH_SPEED (70), or a
-- lunge would count as a dodge. 5 studs: 13 studs per second at both ends, 57 in the middle.
local SOFT = 0.7
local function eased(t: number): number
	local c = math.clamp(t, 0, 1)
	return c + SOFT * (c * c * (3 - 2 * c) - c)
end

-- The walking speed if a direction is held.
local function walking(model: Model, hum: Humanoid): number?
	local manager = model:FindFirstChildOfClass("ControllerManager") -- it knows the keys; MoveDirection stays zero
	local held = flat(if manager then manager.MovingDirection else hum.MoveDirection).Magnitude > 0.1
	return if held then hum.WalkSpeed else nil
end

local function stop(keepPush: boolean)
	local r = run
	run = nil
	local c = connection
	if c then
		c:Disconnect()
		connection = nil
	end
	if not r or not r.root.Parent then
		return
	end
	local drive = r.root:FindFirstChild("LungeDrive")
	local was = drive ~= nil and drive:IsA("LinearVelocity") and drive.Enabled
	if drive and drive:IsA("LinearVelocity") then
		drive.Enabled = false
	end
	if was and not keepPush then
		-- do not slide on: back to walking speed
		local v = r.root.AssemblyLinearVelocity
		local across = flat(v)
		local keep = walking(r.model, r.hum) or END_SPEED
		if across.Magnitude > keep then
			local slower = across.Unit * keep
			r.root.AssemblyLinearVelocity = Vector3.new(slower.X, v.Y, slower.Z)
		end
	end
end

local function step(dt: number)
	local r = run
	if not r then
		stop(true)
		return
	end
	if player.Character ~= r.model or not r.root.Parent or r.hum.Health <= 0 or helpless(r.model) then
		stop(true) -- a push from a hit must not be braked
		return
	elseif r.passed >= SECONDS - 1e-4 then
		stop(false)
		return
	end
	local root = r.root
	local way = r.aim
	local target = r.target
	local left = math.huge
	if target and target.Parent then
		local to = flat(target.Position - root.Position)
		left = to.Magnitude - r.stopAt
		if to.Magnitude > 0.5 then
			way = to.Unit
		end
	end
	if r.turn then
		local manager = r.model:FindFirstChildOfClass("ControllerManager")
		if manager then
			manager.FacingDirection = way
		end
		local look = flat(root.CFrame.LookVector)
		if look.Magnitude > 0.05 then
			local angle = math.atan2(look.Unit:Cross(way).Y, math.clamp(look.Unit:Dot(way), -1, 1))
			local facing = CFrame.Angles(0, angle * (1 - math.exp(-TURN_SPEED * dt)), 0):VectorToWorldSpace(look.Unit)
			root.CFrame = CFrame.lookAt(root.Position, root.Position + facing) -- always upright
			root.AssemblyAngularVelocity = Vector3.zero
		end
	end
	local drive = driveOf(root)
	local at = drive.Attachment0
	if at then -- pushed at its middle a body tips over: its weight sits lower
		at.Position = root.CFrame:PointToObjectSpace(root.AssemblyCenterOfMass)
	end
	local before = eased(r.passed / SECONDS)
	r.passed += dt
	local goes = math.min(math.max(0, left), r.budget)
	if r.budget <= 0 or movingByItself(root) then
		drive.Enabled = false
		return
	end
	-- this frame's share of what is left, so it arrives in time even if the target moves
	local share = math.clamp((eased(r.passed / SECONDS) - before) / math.max(1e-3, 1 - before), 0, 1)
	local h = math.max(dt, 1 / 240)
	local speed = goes * share / h
	-- somebody who already runs is not braked first; and with nobody in front it ends in a walk
	local least = if not r.target then walking(r.model, r.hum) or 0 elseif r.passed < SECONDS * 0.5 then r.pace else 0
	speed = math.min(math.max(speed, least), goes / h)
	r.budget -= speed * h
	drive.PlaneVelocity = Vector2.new(way.X, way.Z) * speed
	drive.Enabled = true
end

-- aim: flat unit direction. target: who it goes to (nil: `studs` straight on).
-- studs: the most it may move; 0 only turns. turn = false leaves the facing alone (shift lock).
function FxLunge.Go(aim: Vector3, target: BasePart?, studs: number, stopAt: number, turn: boolean)
	local model = player.Character
	local root = model and model:FindFirstChild("HumanoidRootPart")
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if not model or not root or not root:IsA("BasePart") or not hum or root.Anchored or hum.Sit or helpless(model) then
		return
	end
	stop(true)
	local distance = studs
	if target then
		distance = math.clamp(flat(target.Position - root.Position).Magnitude - stopAt, 0, studs)
	end
	run = {
		model = model,
		root = root,
		hum = hum,
		aim = aim,
		target = target,
		stopAt = stopAt,
		budget = if distance > 0.2 then distance else 0,
		passed = 0,
		pace = math.max(0, flat(root.AssemblyLinearVelocity):Dot(aim)),
		turn = turn,
	}
	connection = RunService.PreSimulation:Connect(step)
end

-- I was hit, or I got a new body.
function FxLunge.Stop()
	stop(true)
end

return FxLunge
