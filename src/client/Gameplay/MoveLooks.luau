--!strict
-- How moving looks (D-104), for every character on this screen. Looks only; MovementInput moves.
--   * Running: the body leans the way it goes and banks into turns.
--   * Jump: a white ring on the ground, thin streaks under the feet, arms out on the way up and
--     raised on the way down, a ring on landing.
--   * Double jump: arms swing up, knees wide and feet together, a ring of air around the body and
--     a bigger one under the feet.
--   * Side dash: the body leans over and slides to that side (D-127). Dash back: a backflip.
-- Everything is worked out from how the body moves, so nothing extra goes over the network.
--   * Dash ahead: low and long, the arms left behind; with a punch at the end FightMoves draws it.
-- Started by MovementInput. The poses are our own (BodyPose).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config")) :: any
local BodyPose = require(script.Parent:WaitForChild("BodyPose"))
local Shapes = require(script.Parent:WaitForChild("Combat"):WaitForChild("FxShapes")) :: any

local M = Config.Movement
local L = M.looks
local AIR = Color3.fromRGB(235, 245, 255)
local TAKEOFF_SPEED = 15 -- upward speed that counts as a jump, not a bump

-- axis: in the world. The body may turn round during a flip (it runs on the way you hold); a flip about
-- its own axis then twisted halfway through (D-127).
type Spin = { startedAt: number, seconds: number, axis: Vector3, angle: number }
type Body = {
	model: Model,
	root: BasePart,
	hum: Humanoid,
	player: Player,
	joint: any,
	params: RaycastParams,
	standing: number, -- from the root's middle down to the ground
	air: boolean,
	airSince: number,
	fallSpeed: number,
	jumped: boolean,
	yaw: number,
	pitch: number, -- the lean shown now (radians)
	roll: number,
	spin: Spin?,
	calmUntil: number, -- just dashed: the turn after it is not a bend to lean into
	base: CFrame?,
	wrote: CFrame?,
	streaks: { Trail },
}

local MoveLooks = {}

local me = Players.LocalPlayer
local bodies: { [Model]: Body } = {}
local started = false

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

----------------------------------------------------------------------------------------------
-- The poses. Both sides are mirrored from the right one.
----------------------------------------------------------------------------------------------
local function deg(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

-- a limb swung out to its side by `out`, raised forward by `forward`, turned about itself by `twist`
local function limb(side: number, forward: number, out: number, twist: number): CFrame
	return deg(0, 0, side * out) * deg(forward, 0, 0) * deg(0, side * twist, 0)
end

local function both(joint: string, forward: number, out: number, twist: number, into: { [string]: CFrame })
	into["Right" .. joint] = limb(1, forward, out, twist)
	into["Left" .. joint] = limb(-1, forward, out, twist)
end

type Pose = { arms: { number }, elbows: number, hips: { number }, knees: number, waist: number? }
local function pose(p: Pose): { [string]: CFrame }
	local made: { [string]: CFrame } = {}
	both("Shoulder", p.arms[1], p.arms[2], p.arms[3], made)
	both("Elbow", p.elbows, 0, 0, made)
	both("Hip", p.hips[1], p.hips[2], p.hips[3], made)
	both("Knee", -p.knees, 0, 0, made)
	made.Waist = deg(-(p.waist or 0), 0, 0)
	return made
end

local RISE = pose({ arms = { 0, 78, 0 }, elbows = 12, hips = { 4, 5, 0 }, knees = 12 })
local FALL = pose({ arms = { 0, 128, 0 }, elbows = 14, hips = { 14, 10, 0 }, knees = 28 })
BodyPose.Define("JumpRise", {
	seconds = 0.22,
	hold = true,
	fadeIn = 0.16,
	keys = { { t = 0, pose = pose({ arms = { 0, 30, 0 }, elbows = 10, hips = { 0, 3, 0 }, knees = 4 }) }, { t = 1, pose = RISE } },
})
BodyPose.Define("JumpFall", { seconds = 0.3, hold = true, fadeIn = 0.34, fadeOut = 0.18, keys = { { t = 0, pose = FALL }, { t = 1, pose = FALL } } })
-- The knees give way to the landing and come up again; the feet stay on the floor (and whoever runs on, runs on).
local function landing(drop: number, lean: number, out: number, elbows: number): { [string]: CFrame }
	local made: { [string]: CFrame } = { Body = CFrame.new(0, -drop, 0), Waist = deg(-lean, 0, 0) }
	both("Shoulder", 8, out, 0, made)
	both("Elbow", elbows, 0, 0, made)
	made.RightFoot, made.LeftFoot = CFrame.new(0.12, 0, 0) * deg(0, -8, 0), CFrame.new(-0.12, 0, 0) * deg(0, 8, 0)
	return made
end
BodyPose.Define("JumpLand", {
	seconds = 0.26,
	fadeIn = 0.09,
	fadeOut = 0.24,
	keys = { { t = 0, pose = landing(0.2, 4, 60, 10) }, { t = 0.36, pose = landing(0.55, 15, 42, 20) }, { t = 1, pose = landing(0.2, 6, 20, 12) } },
})
-- Ahead on the ground, as fast as it goes: the body low and long, the arms left behind.
local function dashing(lean: number, back: number, stride: number): { [string]: CFrame }
	local made: { [string]: CFrame } = { Body = deg(-lean, 0, 0) + Vector3.new(0, -0.25, 0), Waist = deg(-12, -10, 0), Head = deg(-4, 0, 0) }
	both("Shoulder", -back, 22, 0, made)
	both("Elbow", 20, 0, 0, made)
	made.RightHip, made.RightKnee = limb(1, stride + lean, 4, 0), deg(-70, 0, 0)
	made.LeftHip, made.LeftKnee = limb(-1, lean - 50, 4, 0), deg(-25, 0, 0)
	return made
end
BodyPose.Define("DashAhead", {
	seconds = 0.24,
	fadeIn = 0.1,
	fadeOut = 0.22,
	keys = { { t = 0, pose = dashing(26, 40, 50) }, { t = 0.5, pose = dashing(32, 62, 42) }, { t = 1, pose = dashing(22, 48, 25) } },
})
-- To the side, still looking ahead: the body leans into it, the leading foot reaches out, the other one
-- pushes off and trails, the trailing arm is left behind. side: 1 to the right, -1 to the left.
local function sliding(side: number, tilt: number, reach: number, trail: number, arm: number): { [string]: CFrame }
	local lead, other = if side > 0 then "Right" else "Left", if side > 0 then "Left" else "Right"
	local made: { [string]: CFrame } = {
		Body = deg(-10, 0, -side * tilt) + Vector3.new(0, -0.45, 0),
		Waist = deg(-8, side * 10, side * tilt * 0.4),
		Head = deg(4, -side * 6, side * tilt * 0.4),
	}
	made[lead .. "Hip"], made[lead .. "Knee"] = limb(side, 34, reach, 0), deg(-58, 0, 0)
	made[other .. "Hip"], made[other .. "Knee"] = limb(-side, -4, trail, 0), deg(-16, 0, 0)
	made[lead .. "Shoulder"], made[lead .. "Elbow"] = limb(side, 48, 14, 0), deg(88, 0, 0)
	made[other .. "Shoulder"], made[other .. "Elbow"] = limb(-side, 6, arm, 0), deg(26, 0, 0)
	return made
end
for name, side in pairs({ DashRight = 1, DashLeft = -1 }) do
	BodyPose.Define(name, {
		seconds = 0.22,
		fadeIn = 0.08,
		fadeOut = 0.16,
		keys = {
			{ t = 0, pose = sliding(side, 12, 30, 30, 50) },
			{ t = 0.45, pose = sliding(side, 20, 42, 44, 78) },
			{ t = 1, pose = sliding(side, 8, 26, 22, 45) },
		},
	})
end
-- The user's own double jump, from the video: arms up, then knees wide with the feet together.
local TUCK = pose({ arms = { 10, 82, 0 }, elbows = 35, hips = { 20, 62, -70 }, knees = 98, waist = 4 })
BodyPose.Define("DoubleJump", {
	seconds = 0.62,
	hold = true,
	fadeIn = 0.14,
	keys = {
		{ t = 0, pose = pose({ arms = { 150, 12, 0 }, elbows = 25, hips = { 5, 12, 0 }, knees = 18, waist = -4 }) },
		{ t = 0.18, pose = pose({ arms = { 165, 14, 0 }, elbows = 20, hips = { 0, 16, 0 }, knees = 10, waist = -6 }) },
		{ t = 0.5, pose = TUCK },
		{ t = 0.78, pose = TUCK },
		{ t = 1, pose = pose({ arms = { 5, 60, 0 }, elbows = 20, hips = { 14, 24, -20 }, knees = 40 }) },
	},
})
-- Rolled up small for the flips.
BodyPose.Define("FlipTuck", {
	seconds = L.flipSeconds,
	fadeIn = 0.16,
	fadeOut = 0.2,
	keys = {
		{ t = 0, pose = pose({ arms = { 60, 25, 0 }, elbows = 40, hips = { 50, 8, 0 }, knees = 70, waist = 10 }) },
		{ t = 0.4, pose = pose({ arms = { 70, 15, 0 }, elbows = 70, hips = { 95, 8, 0 }, knees = 115, waist = 18 }) },
		{ t = 1, pose = pose({ arms = { 20, 40, 0 }, elbows = 20, hips = { 25, 10, 0 }, knees = 40, waist = 4 }) },
	},
})
local MINE: { [string]: boolean } = { JumpRise = true, JumpFall = true, JumpLand = true, DoubleJump = true, FlipTuck = true, DashAhead = true, DashLeft = true, DashRight = true }

----------------------------------------------------------------------------------------------
-- Rings and streaks
----------------------------------------------------------------------------------------------
local function near(position: Vector3): boolean
	local camera = workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - position).Magnitude <= L.seeStuds
end

local function ring(position: Vector3, from: number, to: number, seconds: number, thick: number?)
	if near(position) then
		pcall(Shapes.Ring, position, Vector3.yAxis, AIR, from, to, seconds, thick)
	end
end

local function feet(b: Body): Vector3
	return b.root.Position - Vector3.new(0, b.standing - 0.15, 0)
end

local function makeStreaks(model: Model): { Trail }
	local made = {}
	for _, name in ipairs({ "LeftFoot", "RightFoot" }) do
		local foot = model:FindFirstChild(name)
		if foot and foot:IsA("BasePart") then
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Name, b.Name = "StreakA", "StreakB"
			a.Position, b.Position = Vector3.new(-0.07, 0, 0), Vector3.new(0.07, 0, 0)
			a.Parent, b.Parent = foot, foot
			local trail = Instance.new("Trail")
			trail.Name = "JumpStreak"
			trail.Attachment0, trail.Attachment1 = a, b
			trail.FaceCamera = true
			trail.Lifetime = 0.3
			trail.LightEmission = 0.7
			trail.Color = ColorSequence.new(AIR)
			trail.Transparency = NumberSequence.new(0.2, 1)
			trail.Enabled = false
			trail.Parent = foot
			table.insert(made, trail)
		end
	end
	return made
end

local function streaks(b: Body, on: boolean)
	for _, trail in ipairs(b.streaks) do
		if trail.Enabled ~= on then
			trail.Enabled = on
		end
	end
end

----------------------------------------------------------------------------------------------
-- One character
----------------------------------------------------------------------------------------------
-- Hit, down, carrying a crop or in the middle of an attack: the jump poses keep out of the way.
local function posesOff(b: Body): boolean
	local p = b.player
	if p:GetAttribute("Downed") == true or p:GetAttribute("Stunned") == true or p:GetAttribute("CarryingFrom") ~= nil then
		return true
	end
	local now = BodyPose.Playing(b.model)
	if now and not MINE[now] then
		return true -- a fight pose
	end
	local animator = b.hum:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			local priority = track.Priority.Value
			-- (on other players' bodies finished tracks stay in the list with no weight)
			if track.WeightCurrent > 0.1 and priority >= Enum.AnimationPriority.Action.Value and priority < Enum.AnimationPriority.Core.Value then
				return true
			end
		end
	end
	return false
end

local function dropPose(b: Body, fade: number?)
	local now = BodyPose.Playing(b.model)
	if now and MINE[now] then
		BodyPose.Stop(b.model, fade)
	end
end

local function grounded(b: Body): boolean
	return workspace:Raycast(b.root.Position, Vector3.new(0, -(b.standing + 0.6), 0), b.params) ~= nil
end

-- The torso is solid: upside down near the ground it would scrape along and shove you away.
local function torsoSolid(b: Body, on: boolean)
	if b.model ~= me.Character then
		return
	end
	for _, name in ipairs({ "UpperTorso", "LowerTorso" }) do
		local part = b.model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			part.CanCollide = on
		end
	end
end

local function jumpLooks(b: Body, now: number, v: Vector3)
	if not b.air then
		if math.abs(v.Y) > 4 and not grounded(b) then
			b.air = true
			b.airSince = now
			b.fallSpeed = 0
			b.jumped = v.Y > TAKEOFF_SPEED and b.player:GetAttribute("Stunned") ~= true and b.player:GetAttribute("Downed") ~= true
			if b.jumped then
				ring(feet(b), 1, 5, 0.35, 26)
				streaks(b, true)
				if not b.spin and not posesOff(b) then
					BodyPose.Play(b.model, "JumpRise")
				end
			end
		end
		return
	end
	b.fallSpeed = math.max(b.fallSpeed, -v.Y)
	if v.Y < 6 then
		streaks(b, false)
	end
	if v.Y < 4 and now - b.airSince > 0.08 and grounded(b) then
		b.air = false
		streaks(b, false)
		if (b.jumped or now - b.airSince > 0.3) and b.fallSpeed > 12 then
			ring(feet(b), 1.5, 6, 0.4, 28)
			if not b.spin and not posesOff(b) then
				BodyPose.Play(b.model, "JumpLand")
				return
			end
		end
		dropPose(b, 0.18)
		return
	end
	if posesOff(b) then
		dropPose(b, 0.12)
		return
	end
	local showing = BodyPose.Playing(b.model)
	if v.Y < -2 and now - b.airSince > 0.18 and not b.spin and (showing == nil or showing == "JumpRise") then
		BodyPose.Play(b.model, "JumpFall")
	elseif showing == "DoubleJump" and v.Y < -26 then
		BodyPose.Play(b.model, "JumpFall") -- coming down for a long time: open up again
	end
end

local function leanAndSpin(b: Body, now: number, dt: number, v: Vector3)
	local look = flat(b.root.CFrame.LookVector)
	local yaw = math.atan2(-look.X, -look.Z)
	local turn = (yaw - b.yaw + math.pi) % (2 * math.pi) - math.pi
	b.yaw = yaw
	local player = b.player
	local goalPitch, goalRoll = 0, 0
	if not b.hum.Sit and player:GetAttribute("Downed") ~= true and player:GetAttribute("Stunned") ~= true then
		local own = b.root.CFrame:VectorToObjectSpace(flat(v))
		local full = M.sprintSpeed
		local ahead = math.clamp(-own.Z / full, -0.5, 1.2)
		local side = math.clamp(own.X / full, -1.2, 1.2)
		local share = math.clamp(own.Magnitude / full, 0, 1)
		local max = if now < b.calmUntil then 0 else math.rad(L.bankDegrees)
		goalPitch = -math.rad(L.leanDegrees) * ahead
		goalRoll = -math.rad(L.leanDegrees) * side + math.clamp(turn / math.max(dt, 1e-3) * L.bankPerTurn, -max, max) * share
	end
	local ease = 1 - math.exp(-L.leanEase * dt)
	b.pitch += (goalPitch - b.pitch) * ease
	b.roll += (goalRoll - b.roll) * ease

	local spin = b.spin
	local turned = CFrame.Angles(b.pitch, 0, b.roll)
	if spin then
		local t = (now - spin.startedAt) / spin.seconds
		if t >= 1 then
			b.spin = nil
			torsoSolid(b, true)
		else
			turned = CFrame.fromAxisAngle(b.root.CFrame:VectorToObjectSpace(spin.axis), spin.angle * (t * t * (3 - 2 * t)))
		end
	end
	local joint = b.joint
	if not joint or not joint.Parent or b.model:GetAttribute("Ragdoll") == true then
		b.wrote = nil
		return
	end
	-- The animation writes the joint every frame; if nothing did, keep turning from our own start.
	-- (compared with a little room: the joint does not always give back the exact numbers, and then
	-- every frame would add the turn once more and leave the body lying on its back, D-101)
	local current: CFrame = joint.Transform
	local base = if b.wrote and b.base and current:FuzzyEq(b.wrote, 1e-3) then b.base else current
	local pose = BodyPose.Body(b.model)
	if pose then
		turned = turned * pose
	end
	local out = base * turned
	joint.Transform = out
	b.base, b.wrote = base, out
end

local function update(dt: number)
	local now = os.clock()
	local camera = workspace.CurrentCamera
	for model, b in pairs(bodies) do
		if not b.root.Parent or b.hum.Health <= 0 then
			streaks(b, false)
			if b.spin then
				b.spin = nil
				torsoSolid(b, true)
			end
		elseif model == me.Character or (camera and (camera.CFrame.Position - b.root.Position).Magnitude <= L.seeStuds) then
			local v = b.root.AssemblyLinearVelocity
			jumpLooks(b, now, v)
			leanAndSpin(b, now, dt, v)
		end
	end
end

local function rootJoint(model: Model): Instance?
	local lower = model:WaitForChild("LowerTorso", 10)
	if not lower then
		return nil
	end
	local deadline = os.clock() + 10
	repeat
		for _, child in ipairs(lower:GetChildren()) do
			if child.Name == "Root" and (child:IsA("Motor6D") or child:IsA("AnimationConstraint")) then
				return child
			end
		end
		task.wait(0.1)
	until os.clock() > deadline or not model.Parent
	return nil
end

local function watch(player: Player)
	local function onCharacter(model: Model)
		local root = model:WaitForChild("HumanoidRootPart", 15)
		local hum = model:WaitForChild("Humanoid", 15)
		if not root or not root:IsA("BasePart") or not hum or not hum:IsA("Humanoid") or player.Character ~= model then
			return
		end
		local joint = rootJoint(model)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { model }
		params.RespectCanCollide = true
		if not model.Parent then
			return
		end
		bodies[model] = {
			model = model, root = root, hum = hum, player = player, joint = joint, params = params,
			standing = root.Size.Y / 2 + hum.HipHeight,
			air = false, airSince = 0, fallSpeed = 0, jumped = false, yaw = 0, pitch = 0, roll = 0, spin = nil, calmUntil = 0, base = nil, wrote = nil,
			streaks = makeStreaks(model),
		}
		model.Destroying:Once(function()
			bodies[model] = nil
		end)
	end
	player.CharacterAdded:Connect(onCharacter)
	player.CharacterRemoving:Connect(function(model)
		bodies[model] = nil
	end)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

----------------------------------------------------------------------------------------------
-- A move started. dir: flat way it goes; look: where the body faces meanwhile.
----------------------------------------------------------------------------------------------
function MoveLooks.Show(model: Model, kind: string, dir: Vector3, flips: boolean, look: Vector3?)
	local b = bodies[model]
	if not b then
		return
	end
	if kind == "DoubleJump" then
		if not posesOff(b) then
			BodyPose.Play(model, "DoubleJump")
		end
		b.fallSpeed = 0
		streaks(b, true)
		-- a circle of air around the body and a bigger one pushed away under the feet
		ring(b.root.Position, 1.5, 6.5, 0.4, 22)
		ring(feet(b), 2, 9, 0.5, 34)
		pcall(Shapes.Dust, feet(b), -Vector3.yAxis, AIR, 8, 10, 0.9, 60)
		return
	end
	local facing = flat(look or b.root.CFrame.LookVector)
	local frame = if facing.Magnitude > 0.01 then CFrame.lookAt(Vector3.zero, facing) else b.root.CFrame.Rotation
	local own = frame:VectorToObjectSpace(dir)
	if not flips then
		if not posesOff(b) then
			local sideways = math.abs(own.X) > math.abs(own.Z)
			b.calmUntil = os.clock() + 0.6
			BodyPose.Play(model, if not sideways then "DashAhead" elseif own.X > 0 then "DashRight" else "DashLeft")
		end
		return
	end
	local over = if own.Z > 0.5 and kind ~= "DashJump" then 2 * math.pi else -2 * math.pi -- backflip or forward
	b.spin = { startedAt = os.clock(), seconds = L.flipSeconds, axis = frame:VectorToWorldSpace(Vector3.xAxis), angle = over }
	torsoSolid(b, false)
	if not posesOff(b) then
		BodyPose.Play(model, "FlipTuck", L.flipSeconds)
	end
end

function MoveLooks.Start()
	if started then
		return
	end
	started = true
	Players.PlayerAdded:Connect(watch)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(watch, player)
	end
	BodyPose.Between(update) -- every frame, after the poses of the upper body and before the legs
end

return MoveLooks
