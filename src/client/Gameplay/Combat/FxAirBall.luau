--!strict
-- The last hit of the combo (D-104): both palms push and a small whirl of air flies out of the hands.
-- Looks only, on this screen: the server decides who it hits and stuns. The same for my own, other
-- players' and dummies' bodies.
--   Throw(model, dir, seconds, ...)  at the wind-up: the palm push starts, the ball grows between the
--                                    hands and flies off so that it arrives as the hit lands
--   Burst(model, at)                 it met somebody: the ball ends there
--   Cancel(model)                    the attack was stopped: no push, and no ball if it had not left
-- A fixed pool of balls; nothing runs while none is flying.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shapes = require(script.Parent:WaitForChild("FxShapes")) :: any
local World = require(script.Parent:WaitForChild("FxWorld")) :: any
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config")) :: any

local FxAirBall = {}

local C: any = Config.Combat or {}
local A: any = C.airBall or { reach = 6, speed = 70, size = 1.8, bloomSize = 3, lead = 0.08 }
local COUNT = 8
local PUSH_AT = 0.45 -- the share of the palm push that has passed when the hit lands
local GROW_FROM = 0.3 -- the ball appears after this share of the wind-up
local SPIN = math.rad(1300) -- per second
local WHITE = Color3.new(1, 1, 1)
local AIR = Color3.fromRGB(205, 235, 255)

type Ball = {
	core: Part,
	shell: Part,
	trails: { Trail },
	arms: { Attachment }, -- outer and inner end of each ribbon
	on: boolean,
	flying: boolean,
	model: Model?,
	dir: Vector3?,
	color: Color3,
	size: number,
	startAt: number,
	leaveAt: number,
	from: Vector3,
	reach: number, -- studs from the body
	range: number, -- studs it flies from the hands
}

local balls: { Ball } = {}
local generation = -1
local nextBall = 0
local wake: () -> ()

----------------------------------------------------------------------------------------------
-- The palm push
----------------------------------------------------------------------------------------------
local poseModule: any = nil
local function poses(): any
	if poseModule == nil then
		local module = script.Parent.Parent:FindFirstChild("BodyPose")
		local ok, loaded = pcall(function()
			return if module then (require :: any)(module) else nil
		end)
		poseModule = if ok and loaded then loaded else false
		if poseModule then
			local function turn(x: number, y: number?, z: number?): CFrame
				return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
			end
			local gather = { -- hands together at the chest, body wound up
				Waist = turn(8, -22),
				Neck = turn(0, 18),
				LeftShoulder = turn(35, 0, 12),
				RightShoulder = turn(25, 0, -12),
				LeftElbow = turn(105),
				RightElbow = turn(115),
			}
			local push = { -- both arms straight out, leaning into it
				Waist = turn(-16),
				Neck = turn(10),
				LeftShoulder = turn(98, 0, 8),
				RightShoulder = turn(98, 0, -8),
				LeftElbow = turn(4),
				RightElbow = turn(4),
			}
			poseModule.Define("PalmPush", {
				seconds = 0.55,
				fadeIn = 0.05,
				fadeOut = 0.14,
				keys = {
					{ t = 0, pose = gather },
					{ t = 0.24, pose = gather },
					{ t = PUSH_AT - 0.04, pose = push },
					{ t = 1, pose = push },
				},
			})
		end
	end
	return if poseModule then poseModule else nil
end

----------------------------------------------------------------------------------------------
-- The balls
----------------------------------------------------------------------------------------------
local function build(i: number, parent: Instance): Ball
	local core: Part = World.Part("AirBall" .. i, parent)
	core.Shape = Enum.PartType.Ball
	core.Material = Enum.Material.Neon
	local shell: Part = World.Part("AirShell" .. i, parent)
	shell.Shape = Enum.PartType.Ball
	shell.Material = Enum.Material.ForceField
	local arms: { Attachment } = {}
	local trails: { Trail } = {}
	for _ = 1, 2 do -- two ribbons that wind around the ball
		local outer, inner = Instance.new("Attachment"), Instance.new("Attachment")
		outer.Parent, inner.Parent = core, core
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = outer, inner
		trail.Lifetime = 0.16
		trail.MinLength = 0.02
		trail.LightEmission = 0.7
		trail.LightInfluence = 0
		trail.Transparency = NumberSequence.new(0.25, 1)
		trail.WidthScale = NumberSequence.new(1, 0.2)
		trail.Enabled = false
		trail.Parent = core
		table.insert(arms, outer)
		table.insert(arms, inner)
		table.insert(trails, trail)
	end
	return {
		core = core, shell = shell, trails = trails, arms = arms, on = false, flying = false,
		model = nil, dir = nil, color = AIR, size = 1, startAt = 0, leaveAt = 0,
		from = Vector3.zero, reach = 0, range = 0,
	}
end

local function ensure()
	local folder, _, g = World.Get()
	if g == generation and #balls > 0 then
		return
	end
	generation = g
	table.clear(balls)
	for i = 1, COUNT do
		table.insert(balls, build(i, folder))
	end
end

local function hide(ball: Ball)
	ball.on = false
	ball.model = nil
	ball.core.Transparency = 1
	ball.shell.Transparency = 1
	for _, trail in ipairs(ball.trails) do
		trail.Enabled = false
	end
end

local function finish(ball: Ball, at: Vector3)
	local dir = ball.dir or Vector3.yAxis
	Shapes.Ring(at, dir, ball.color:Lerp(WHITE, 0.5), ball.size * 0.6, ball.size * 3.2, 0.22, 14)
	Shapes.Sparks(at, dir, ball.color, 6, 22, 0.5, 80)
	hide(ball)
end

local function wayOf(ball: Ball, root: BasePart): Vector3
	local flat = World.Flat(ball.dir or root.CFrame.LookVector)
	return if flat.Magnitude > 0.05 then flat.Unit else -Vector3.zAxis
end

local function hands(model: Model, root: BasePart, dir: Vector3): Vector3
	local left, right = World.LimbOf(model, "leftHand"), World.LimbOf(model, "rightHand")
	local middle = if left and right then (left.Position + right.Position) / 2 else root.Position + Vector3.new(0, 0.8, 0) + dir
	return middle + dir * 0.9
end

local function draw(ball: Ball, at: Vector3, dir: Vector3, size: number, now: number)
	ball.core.Size = Vector3.one * math.max(0.05, size * 0.55)
	ball.shell.Size = Vector3.one * math.max(0.05, size)
	ball.core.CFrame = CFrame.lookAlong(at, dir) * CFrame.Angles(0, 0, now * SPIN)
	ball.shell.CFrame = ball.core.CFrame
	for i, arm in ipairs(ball.arms) do
		local side = if i <= 2 then 1 else -1
		arm.Position = Vector3.new(side * size * (if i % 2 == 1 then 0.72 else 0.42), 0, 0)
	end
end

local function stepBall(ball: Ball, now: number)
	if not ball.flying then
		local model = ball.model
		local root = World.RootOf(model)
		if not model or not model.Parent or not root then
			hide(ball)
			return
		end
		local dir = wayOf(ball, root)
		local at = hands(model, root, dir)
		if now < ball.leaveAt then
			local share = (now - ball.startAt) / math.max(0.02, ball.leaveAt - ball.startAt)
			if share < GROW_FROM then
				return
			end
			ball.core.Transparency = 0.35
			ball.shell.Transparency = 0
			draw(ball, at, dir, ball.size * (0.2 + 0.8 * (share - GROW_FROM) / (1 - GROW_FROM)), now)
			return
		end
		-- off it goes; a wall ends it sooner
		ball.flying = true
		ball.dir = dir
		ball.from = at
		ball.leaveAt = now
		ball.range = math.max(1, ball.reach - World.Flat(at - root.Position).Magnitude)
		local wall = World.Ray(root.Position, dir * ball.reach, model)
		if wall then
			ball.range = math.clamp(wall.Distance - World.Flat(at - root.Position).Magnitude, 0.2, ball.range)
		end
		ball.core.Transparency = 0.35
		ball.shell.Transparency = 0
		for _, trail in ipairs(ball.trails) do
			trail.Enabled = true
		end
	end
	local dir = ball.dir :: Vector3
	local gone = (now - ball.leaveAt) * A.speed
	local at = ball.from + dir * math.min(gone, ball.range)
	if gone >= ball.range then
		finish(ball, at)
	else
		draw(ball, at, dir, ball.size, now)
	end
end

wake = World.Register(function(_dt: number, now: number): boolean
	local busy = false
	for _, ball in ipairs(balls) do
		if ball.on then
			stepBall(ball, now)
			busy = busy or ball.on
		end
	end
	return busy
end)

local function ballOf(model: Model?): Ball?
	if model then
		for _, ball in ipairs(balls) do
			if ball.on and ball.model == model then
				return ball
			end
		end
	end
	return nil
end

----------------------------------------------------------------------------------------------
-- API
----------------------------------------------------------------------------------------------
function FxAirBall.Throw(model: Model, dir: Vector3?, seconds: number, color: Color3, bloom: boolean, class: string)
	ensure()
	local P = poses()
	if P then
		P.Play(model, "PalmPush", seconds / PUSH_AT)
	end
	local ball = ballOf(model)
	if not ball then
		nextBall = nextBall % #balls + 1
		ball = balls[nextBall]
	end
	local b = ball :: Ball
	hide(b)
	local def = C.classes and C.classes[class]
	local now = os.clock()
	b.on = true
	b.flying = false
	b.model = model
	b.dir = dir
	b.color = color:Lerp(AIR, 0.6)
	b.size = if bloom then A.bloomSize else A.size
	b.reach = (if def then def.reach else 8) + A.reach
	b.startAt = now
	b.leaveAt = now + math.max(0, seconds - A.lead)
	b.core.Color = b.color:Lerp(WHITE, 0.5)
	b.shell.Color = b.color
	for _, trail in ipairs(b.trails) do
		trail:Clear()
		trail.Color = ColorSequence.new(b.color:Lerp(WHITE, 0.4), b.color)
	end
	wake()
end

function FxAirBall.Burst(model: Model?, at: Vector3)
	local ball = ballOf(model)
	if ball then
		finish(ball, at)
	end
end

function FxAirBall.Cancel(model: Model?)
	if not model then
		return
	end
	local ball = ballOf(model)
	if ball and not ball.flying then
		hide(ball)
	end
	local P = poses()
	if P then
		P.Stop(model, 0.08, "PalmPush")
	end
end

return FxAirBall
