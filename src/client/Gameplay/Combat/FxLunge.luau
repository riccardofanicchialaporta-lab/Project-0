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
	speed: number, -- 0: only turn
	startedAt: number,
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

-- A dodge, slide or dash-jump is stronger than the lunge.
local function movingByItself(root: BasePart): boolean
	local move = root:FindFirstChild("MoveDrive")
	return move ~= nil and move:IsA("LinearVelocity") and move.Enabled
end

local function helpless(model: Model): boolean
	return model:GetAttribute("Ragdoll") == true or player:GetAttribute("Downed") == true or player:GetAttribute("Stunned") == true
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
		local manager = r.model:FindFirstChildOfClass("ControllerManager") -- it knows the keys; MoveDirection stays zero
		local keep = if flat(if manager then manager.MovingDirection else r.hum.MoveDirection).Magnitude > 0.1 then r.hum.WalkSpeed else END_SPEED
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
	elseif os.clock() - r.startedAt >= SECONDS then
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
	if r.speed <= 0 or movingByItself(root) then
		drive.Enabled = false
		return
	end
	-- slower on the last step, so it stops at the line and not behind it
	local speed = math.clamp(left / math.max(dt, 1 / 240), 0, r.speed)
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
		speed = if distance > 0.2 then distance / SECONDS else 0,
		startedAt = os.clock(),
		turn = turn,
	}
	connection = RunService.PreSimulation:Connect(step)
end

-- I was hit, or I got a new body.
function FxLunge.Stop()
	stop(true)
end

return FxLunge
