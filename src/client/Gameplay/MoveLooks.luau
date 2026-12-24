--!strict
-- How moving looks (D-104), for every character on this screen, Arena bots too. Looks only;
-- MovementInput moves. The poses are in MovePoses, walking and running in Gait.
--   * Running: the body leans the way it goes and banks into turns.
--   * Jump: the legs coil and push off with a little dust, a knee driven up, the arms floating out
--     on the way down, dust again on landing (more after a high fall). No rings (user, 2026-12-24).
--   * Double jump: arms swing up, knees wide and feet together; soft curved streaks of air and a few
--     leaves are pushed away under the feet, against the way you go.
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
local Debris = require(script.Parent:WaitForChild("Combat"):WaitForChild("FxDebris")) :: any
local World = require(script.Parent:WaitForChild("Combat"):WaitForChild("FxWorld")) :: any

local M = Config.Movement
local L = M.looks
local AIR = Color3.fromRGB(235, 245, 255)
local LEAF = Color3.fromRGB(150, 205, 95)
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
}

local MoveLooks = {}

local me = Players.LocalPlayer
local bodies: { [Model]: Body } = {}
local started = false

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

----------------------------------------------------------------------------------------------
-- Dust and air under the feet
----------------------------------------------------------------------------------------------
local function near(position: Vector3): boolean
	local camera = workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - position).Magnitude <= L.seeStuds
end

local function feet(b: Body): Vector3
	return b.root.Position - Vector3.new(0, b.standing - 0.15, 0)
end

-- A low puff in the colour of the ground, pushed back a little when you run.
local function dust(b: Body, count: number, speed: number, size: number)
	local at = feet(b)
	if near(at) then
		pcall(function()
			local ground = World.GroundUnder(b.model, at)
			if ground.found and at.Y - ground.position.Y < 4 then
				local back = flat(b.root.AssemblyLinearVelocity) * -0.03
				Shapes.Dust(ground.position, (Vector3.yAxis + back).Unit, ground.color, count, speed, size, 78)
			end
		end)
	end
end

-- The double jump: three soft curved streaks that shoot out under the feet and thin away. Four sets,
-- used in turn; they move only while they show.
type Gust = { part: Part, beams: { Beam }, at: CFrame, startedAt: number, on: boolean, of: Body? }
local GUST_SECONDS = 0.34
local gusts: { Gust } = {}
local gustTurn = 0
local function gustOf(): Gust
	gustTurn = gustTurn % 4 + 1
	local found = gusts[gustTurn]
	if found and found.part.Parent then
		return found
	end
	local folder = World.Get()
	local part = World.Part("JumpGust", folder)
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	local beams: { Beam } = {}
	for i = 1, 3 do
		local turn = CFrame.Angles(0, (i - 1) * 2 * math.pi / 3 + 0.5, 0)
		local a, c = Instance.new("Attachment"), Instance.new("Attachment")
		-- from under the feet, down and then outward like the lip of a bell
		a.CFrame = turn * CFrame.fromMatrix(Vector3.new(0.35, 0, 0), -Vector3.yAxis, Vector3.xAxis)
		c.CFrame = turn * CFrame.Angles(0, 1.1, 0) * CFrame.fromMatrix(Vector3.new(2.3, -1.1, 0), Vector3.new(0.35, 0.2, -1).Unit, Vector3.yAxis)
		a.Parent, c.Parent = part, part
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, c
		beam.CurveSize0, beam.CurveSize1 = 1.2, 1.6
		beam.Segments = 12
		beam.FaceCamera = true
		beam.LightEmission = 0.15 -- (more, and it is gone in front of light ground)
		beam.LightInfluence = 0
		beam.Brightness = 1.4
		beam.Color = ColorSequence.new(Color3.fromRGB(176, 214, 255), Color3.new(1, 1, 1))
		beam.Enabled = false
		beam.Parent = part
		table.insert(beams, beam)
	end
	local made: Gust = { part = part, beams = beams, at = CFrame.identity, startedAt = 0, on = false, of = nil }
	gusts[gustTurn] = made
	return made
end

local function gust(b: Body)
	local at = feet(b)
	if not near(at) then
		return
	end
	-- the air goes down and against the way of the jump
	local way = flat(b.root.AssemblyLinearVelocity)
	local up = (Vector3.yAxis + (if way.Magnitude > 2 then way.Unit * 0.55 else Vector3.zero)).Unit
	local g = gustOf()
	g.at = World.Along(at + Vector3.new(0, 0.4, 0), up) * CFrame.Angles(0, math.random() * 2, 0)
	g.startedAt, g.on, g.of = os.clock(), true, b
	pcall(Shapes.Dust, at, -up, AIR, 7, 15, 1.3, 38)
	pcall(Debris.Petals, at, -up, LEAF, 5, 17, 55)
end

local function drawGusts(now: number)
	for _, g in pairs(gusts) do
		if g.on then
			local t = (now - g.startedAt) / GUST_SECONDS
			if t >= 1 or not g.part.Parent then
				g.on = false
				for _, beam in ipairs(g.beams) do
					beam.Enabled = false
				end
			else
				local out = 1 - (1 - t) * (1 - t)
				-- it goes up with you most of the way, else it is out of the picture at once
				local b = g.of
				local up = if b and b.root.Parent then (feet(b) + Vector3.new(0, 0.4, 0) - g.at.Position) * 0.8 else Vector3.zero
				g.part.CFrame = (g.at + up) * CFrame.new(0, -0.5 * out, 0) * CFrame.Angles(0, out * 0.9, 0)
				-- the near end lets go first, so each streak runs outward
				local tail = math.clamp(t * 1.5, 0, 0.9)
				local shown = 0.05 + 0.95 * t * t
				for _, beam in ipairs(g.beams) do
					beam.Width0, beam.Width1 = 0.1, 0.42 * (1 - 0.7 * t)
					beam.Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(math.clamp(tail, 0.02, 0.86), math.min(1, shown + 0.25)),
						NumberSequenceKeypoint.new(0.92, shown),
						NumberSequenceKeypoint.new(1, 1),
					})
					beam.Enabled = true
				end
			end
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
				dust(b, 6, 9, 1.5)
				if not b.spin and not posesOff(b) then
					BodyPose.Play(b.model, "JumpRise")
				end
			end
		end
		return
	end
	b.fallSpeed = math.max(b.fallSpeed, -v.Y)
	if v.Y < 4 and now - b.airSince > 0.08 and grounded(b) then
		b.air = false
		b.dipUntil = now + 0.6
		if (b.jumped or now - b.airSince > 0.3) and b.fallSpeed > 12 then
			local hard = math.clamp((b.fallSpeed - 30) / 60, 0, 1)
			dust(b, 7 + math.floor(6 * hard), 11 + 9 * hard, 1.7 + 1.3 * hard)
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
	drawGusts(now)
	for _, b in pairs(bodies) do
		if not b.root.Parent or b.hum.Health <= 0 then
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
		gust(b)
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
