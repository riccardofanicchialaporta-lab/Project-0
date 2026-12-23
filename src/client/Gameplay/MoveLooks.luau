--!strict
-- How moving looks (D-104), for every character on this screen, Arena bots too. Looks only;
-- MovementInput moves. The poses are in MovePoses, walking and running in Gait.
--   * Running: the body leans the way it goes and banks into turns.
--   * Jump: a white ring on the ground, thin streaks under the feet, a knee driven up, the arms
--     floating out on the way down, a ring on landing.
--   * Double jump: arms swing up, knees wide and feet together, a ring of air around the body and
--     a bigger one under the feet.
--   * Side dash: the body leans over and slides to that side (D-127). Dash back: a backflip.
-- Everything is worked out from how the body moves, so nothing extra goes over the network.
--   * Dash ahead: low and long, the arms left behind; with a punch at the end FightMoves draws it.
-- Started by MovementInput. The poses are our own (BodyPose).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config")) :: any
local BodyPose = require(script.Parent:WaitForChild("BodyPose"))
local Gait = require(script.Parent:WaitForChild("Gait"))
local MINE = require(script.Parent:WaitForChild("MovePoses"))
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
	player: Instance, -- who carries "Downed" and the like: the player, or the bot itself
	joint: any,
	params: RaycastParams,
	standing: number, -- from the root's middle down to the ground
	air: boolean,
	airSince: number,
	fallSpeed: number,
	jumped: boolean,
	yaw: number,
	gait: Gait.State,
	busyArms: boolean, -- a block or an attack clip moves the upper body
	lookAt: number, -- when that was looked up last
	dip: number, -- a hard landing presses the body this much under its height, for a moment
	dipUntil: number,
	jolted: any, -- the last hit on the guard that was shown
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
-- A clip of a fight is on: a block, an attack, getting up.
local function fightClip(b: Body): boolean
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

local function guarding(b: Body): boolean
	return b.model:GetAttribute("Guarding") == true or b.player:GetAttribute("Blocking") == true
end

-- Hit, down, carrying a crop or in the middle of an attack: the jump poses keep out of the way.
local function posesOff(b: Body): boolean
	local p = b.player
	if p:GetAttribute("Downed") == true or p:GetAttribute("Stunned") == true or p:GetAttribute("CarryingFrom") ~= nil or guarding(b) then
		return true
	end
	local now = BodyPose.Playing(b.model)
	if now and not MINE[now] then
		return true -- a fight pose
	end
	return fightClip(b)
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
		b.dipUntil = now + 0.6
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

-- Before the poses: the walk and the leans, worked out from how the body really moves.
local function walk(b: Body, now: number, dt: number)
	local look = flat(b.root.CFrame.LookVector)
	local yaw = math.atan2(-look.X, -look.Z)
	local turn = (yaw - b.yaw + math.pi) % (2 * math.pi) - math.pi
	b.yaw = yaw
	local owner = b.player
	local up = not b.hum.Sit and owner:GetAttribute("Downed") ~= true and b.model:GetAttribute("Ragdoll") ~= true and (owner ~= b.model or b.model:GetAttribute("Pose") == "stand")
	local free = up and not b.root.Anchored and owner:GetAttribute("Stunned") ~= true
	if now - b.lookAt > 0.05 then
		b.lookAt = now
		b.busyArms = fightClip(b)
	end
	-- ("Guarding", "GuardHit": set on this screen by CharacterAnims, so your own guard is up at once)
	local jolt = b.model:GetAttribute("GuardHit")
	local hit = jolt ~= b.jolted
	b.jolted = jolt
	b.dip = 0
	if now < b.dipUntil then
		local floor = workspace:Raycast(b.root.Position, Vector3.new(0, -(b.standing + 0.6), 0), b.params)
		b.dip = if floor then math.clamp(b.standing - floor.Distance, 0, 1.2) else 0
	end
	BodyPose.Floor(b.model, b.dip, b.air or b.spin ~= nil)
	Gait.Step(b.model, b.gait, {
		velocity = b.root.CFrame:VectorToObjectSpace(flat(b.root.AssemblyLinearVelocity)) * Vector3.new(1, 0, 1),
		turn = math.clamp(turn / math.max(dt, 1e-3), -12, 12),
		on = free and not b.air and b.spin == nil and BodyPose.Walks(b.model),
		arms = not b.busyArms,
		still = up and not b.air and b.spin == nil and not b.busyArms,
		guard = up and guarding(b),
		jolt = hit,
		lean = free,
		bank = now >= b.calmUntil,
		looks = L,
		full = M.sprintSpeed,
	}, dt)
end

local function drawWhole(b: Body, now: number)
	local turned = CFrame.identity
	local spin = b.spin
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
	local out = Gait.Whole(b.gait, base, b.dip) * turned
	joint.Transform = out
	b.base, b.wrote = base, out
end

local function seen(b: Body): boolean
	local camera = workspace.CurrentCamera
	return b.model == me.Character or (camera ~= nil and (camera.CFrame.Position - b.root.Position).Magnitude <= L.seeStuds)
end

local function first(dt: number)
	local now = os.clock()
	for _, b in pairs(bodies) do
		if b.root.Parent and b.hum.Health > 0 and seen(b) then
			walk(b, now, dt)
		else
			local g = b.gait
			g.on, g.still, g.guard, g.pitch, g.roll, g.whole = 0, 0, 0, 0, 0, CFrame.identity
		end
	end
end

local function last()
	for _, b in pairs(bodies) do
		Gait.Done(b.gait)
	end
end

local function update(_dt: number)
	local now = os.clock()
	for _, b in pairs(bodies) do
		if not b.root.Parent or b.hum.Health <= 0 then
			streaks(b, false)
			if b.spin then
				b.spin = nil
				torsoSolid(b, true)
			end
		elseif seen(b) then
			jumpLooks(b, now, b.root.AssemblyLinearVelocity)
			drawWhole(b, now)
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

local function addBody(model: Model, owner: Instance)
	local root = model:WaitForChild("HumanoidRootPart", 15)
	local hum = model:WaitForChild("Humanoid", 15)
	if not root or not root:IsA("BasePart") or not hum or not hum:IsA("Humanoid") or (owner:IsA("Player") and owner.Character ~= model) then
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
		model = model, root = root, hum = hum, player = owner, joint = joint, params = params,
		standing = root.Size.Y / 2 + hum.HipHeight,
		air = false, airSince = 0, fallSpeed = 0, jumped = false, yaw = 0, gait = Gait.New(), busyArms = false, lookAt = 0, dip = 0, dipUntil = 0, jolted = nil, spin = nil, calmUntil = 0, base = nil, wrote = nil,
		streaks = makeStreaks(model),
	}
	model.Destroying:Once(function()
		bodies[model] = nil
	end)
end

-- An Arena bot moves on its own feet like a player (the straw dummies are pulled about by the server).
local function watchBot(item: Instance)
	if item:IsA("Model") and item:GetAttribute("Bot") ~= nil then
		BodyPose.Adopt(item)
		addBody(item, item)
	end
end

local function watch(player: Player)
	local function onCharacter(model: Model)
		addBody(model, player)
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
	CollectionService:GetInstanceAddedSignal("CombatDummy"):Connect(watchBot)
	for _, item in ipairs(CollectionService:GetTagged("CombatDummy")) do
		task.spawn(watchBot, item)
	end
	BodyPose.Around(first, last)
	BodyPose.Between(update) -- every frame, after the poses of the upper body and before the legs
end

return MoveLooks
