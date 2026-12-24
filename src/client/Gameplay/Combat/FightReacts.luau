--!strict
-- How a body answers a hit (feel pass): thrown away from the blow in two or three frames, the head
-- whips a moment later, it swings a little past the middle and eases back. Looks only, made in code
-- (BodyPose), on every screen for every body: poses do not travel over the network, so each device
-- plays them itself from the server's message.
--   Play(model, kind, dir, seconds?)   kind: "Hit1".."Hit5" | "Body" | "Up" | "Down" | "Stagger"
--                                      dir: flat, the way the attack goes (from the attacker)
--   Stop(model, fade?)                 the body flies or falls now: let go of it
-- The push is turned into the body's own space, so a hit from behind throws it forward. Eight ways
-- are enough; each clip is made the first time it is needed.
local Players = game:GetService("Players")

local BodyPose = require(script.Parent.Parent:WaitForChild("BodyPose")) :: any
local World = require(script.Parent:WaitForChild("FxWorld")) :: any

local FightReacts = {}

local WAYS = 8
local LEG = 2 -- studs from hip to ankle; BodyPose makes it fit other bodies
local PREFIX = "React"
local RIGHT, LEFT = 1, -1

-- Degrees and studs at the strongest moment.
type Style = {
	side: number, -- how much the blow also goes to the attacker's right (minus: left)
	lean: number, -- the upper body, away from the blow (minus: folds over it)
	twist: number, -- turned with the blow (plus: to its own left)
	head: number,
	arms: number, -- stay behind while the body goes
	splay: number, -- arms out to the sides
	shift: number, -- studs the hips are pushed
	body: number, -- lean of the whole body
	knee: number,
	step: number, -- studs the free foot goes along
	lift: number, -- studs up
	foot: number, -- which foot is free when the push is straight
	seconds: number,
	fadeOut: number,
}
-- One moment: share of the clip, how much of each part, and the way (degrees) from the push.
type Moment = { t: number, torso: number, head: number, arms: number, legs: number, way: number }

local STYLES: { [string]: Style } = {
	Hit1 = { side = -0.55, lean = 20, twist = -22, head = 20, arms = 36, splay = 14, shift = 0.3, body = 5, knee = 16, step = 0.35, lift = 0, foot = LEFT, seconds = 0.36, fadeOut = 0.18 },
	Hit2 = { side = 0.55, lean = 21, twist = 23, head = 21, arms = 38, splay = 14, shift = 0.32, body = 5, knee = 17, step = 0.35, lift = 0, foot = RIGHT, seconds = 0.36, fadeOut = 0.18 },
	Hit3 = { side = -0.3, lean = 23, twist = -15, head = 25, arms = 44, splay = 18, shift = 0.36, body = 6, knee = 16, step = 0.42, lift = 0, foot = LEFT, seconds = 0.37, fadeOut = 0.18 },
	Hit4 = { side = 0.95, lean = 25, twist = 28, head = 22, arms = 46, splay = 18, shift = 0.45, body = 6, knee = 24, step = 0.49, lift = 0, foot = RIGHT, seconds = 0.38, fadeOut = 0.18 },
	Hit5 = { side = 0.1, lean = 25, twist = 8, head = 28, arms = 56, splay = 24, shift = 0.42, body = 7, knee = 14, step = 0.49, lift = 0.12, foot = RIGHT, seconds = 0.4, fadeOut = 0.2 },
	Body = { side = 0, lean = -28, twist = 6, head = -20, arms = 62, splay = 12, shift = 0.75, body = 0, knee = 34, step = 0.56, lift = 0, foot = RIGHT, seconds = 0.46, fadeOut = 0.2 },
	Up = { side = 0, lean = 27, twist = 6, head = 28, arms = 40, splay = 34, shift = 0.35, body = 10, knee = 18, step = 0.42, lift = 0.5, foot = RIGHT, seconds = 0.46, fadeOut = 0.2 },
	Down = { side = 0, lean = -30, twist = 0, head = -22, arms = 30, splay = 26, shift = 0.3, body = 0, knee = 62, step = 0.21, lift = 0, foot = LEFT, seconds = 0.46, fadeOut = 0.2 },
	Stagger = { side = 0, lean = 24, twist = 14, head = 20, arms = 42, splay = 26, shift = 0.55, body = 6, knee = 32, step = 0.49, lift = 0, foot = RIGHT, seconds = 0.7, fadeOut = 0.2 },
}

local THROWN: { Moment } = {
	{ t = 0, torso = 0.8, head = -0.35, arms = 0.45, legs = 0.55, way = 0 },
	{ t = 0.13, torso = 1, head = 0.25, arms = 1, legs = 0.9, way = 0 },
	{ t = 0.34, torso = 0.8, head = 1, arms = 0.9, legs = 1, way = 0 },
	{ t = 0.62, torso = 0.25, head = 0.45, arms = 0.3, legs = 0.55, way = 0 },
	{ t = 0.86, torso = -0.2, head = -0.18, arms = -0.25, legs = 0.12, way = 0 },
	{ t = 1, torso = -0.1, head = -0.16, arms = -0.12, legs = 0, way = 0 },
}
-- Rocks back, then sways over its feet, less each time, and stands again as the stun ends.
local SWAY: { Moment } = {
	{ t = 0, torso = 0.8, head = -0.3, arms = 0.5, legs = 0.6, way = 0 },
	{ t = 0.07, torso = 1, head = 0.3, arms = 1, legs = 1, way = 0 },
	{ t = 0.2, torso = 0.8, head = 1, arms = 0.9, legs = 1, way = 0 },
	{ t = 0.4, torso = 0.5, head = 0.25, arms = 0.45, legs = 0.6, way = 145 },
	{ t = 0.6, torso = 0.5, head = 0.6, arms = 0.45, legs = 0.55, way = -40 },
	{ t = 0.78, torso = 0.25, head = 0.3, arms = 0.2, legs = 0.35, way = 160 },
	{ t = 1, torso = 0, head = 0.05, arms = 0, legs = 0, way = 0 },
}

local made: { [string]: boolean } = {}

local function turnX(degrees: number): CFrame
	return CFrame.Angles(math.rad(degrees), 0, 0)
end

local function turnY(degrees: number): CFrame
	return CFrame.Angles(0, math.rad(degrees), 0)
end

-- Tips the top of something toward the flat way (x, z); what hangs down goes the other way.
local function tilt(x: number, z: number, degrees: number): CFrame
	return CFrame.fromAxisAngle(Vector3.new(z, 0, -x), math.rad(degrees))
end

local function poseAt(s: Style, m: Moment, angle: number, foot: number): { [string]: CFrame }
	local a = angle + math.rad(m.way)
	local x, z = math.sin(a), math.cos(a) -- 0: pushed straight back
	local pose: { [string]: CFrame } = {}

	-- the hips are pushed and sink, so the knees give; the feet stay on the floor, one steps along
	-- (BodyPose works the legs out, and lets somebody who walks walk on)
	local shift = s.shift * 1.25 * m.legs
	local long = LEG * math.cos(math.rad(s.knee * m.legs / 2))
	local drop = LEG - math.sqrt(math.max(0.5, long * long - shift * shift))
	pose.Body = CFrame.new(x * shift, s.lift * m.legs - drop, z * shift) * tilt(x, z, s.body * 1.6 * m.legs) * turnY(s.twist * 0.4 * m.torso)
	pose.Waist = tilt(x, z, s.lean * 1.3 * m.torso) * turnY(s.twist * 0.6 * m.torso)
	pose.Neck = tilt(x, z, s.head * 1.25 * m.head) * turnY(s.twist * 0.7 * m.head)

	for _, side in ipairs({ RIGHT, LEFT }) do
		local name = if side == RIGHT then "Right" else "Left"
		local step = if side == foot then s.step * m.legs else 0
		pose[name .. "Foot"] = CFrame.new(x * step, s.lift * m.legs, z * step)

		local forward = s.arms * m.arms * z
		if forward < 0 then
			forward *= 0.7 -- an arm goes less far back than forward
		end
		-- never into the body
		local out = math.max(3, s.splay * math.abs(m.arms) - side * s.arms * m.arms * x)
		pose[name .. "Shoulder"] = CFrame.Angles(0, 0, math.rad(side * out)) * turnX(forward)
		pose[name .. "Elbow"] = turnX(10 + 30 * math.abs(m.arms))
	end
	return pose
end

local function clipFor(kind: string, s: Style, way: number): string
	local name = PREFIX .. kind .. way
	if not made[name] then
		made[name] = true
		local angle = way / WAYS * 2 * math.pi
		local across = math.sin(angle)
		local foot = if across > 0.5 then RIGHT elseif across < -0.5 then LEFT else s.foot
		local keys = {}
		for _, moment in ipairs(if kind == "Stagger" then SWAY else THROWN) do
			table.insert(keys, { t = moment.t, pose = poseAt(s, moment, angle, foot) })
		end
		BodyPose.Define(name, { seconds = s.seconds, fadeIn = 0.05, fadeOut = s.fadeOut, keys = keys })
	end
	return name
end

-- Lying, flying and limp bodies are moved by something else.
local function standing(model: Model): boolean
	if not model.Parent or model:GetAttribute("Ragdoll") == true then
		return false
	end
	local pose = model:GetAttribute("Pose") -- dummies
	if type(pose) == "string" and pose ~= "stand" then
		return false
	end
	local owner = Players:GetPlayerFromCharacter(model)
	return owner == nil or owner:GetAttribute("Downed") ~= true
end

-- seconds: until the body stands normally again (nothing given: the length of the reaction).
function FightReacts.Play(model: Model?, kind: string, dir: Vector3, seconds: number?): boolean
	local s = STYLES[kind]
	local root: BasePart? = World.RootOf(model)
	if not s or not model or not root or not standing(model) then
		return false
	end
	local ahead = World.Flat(dir)
	if ahead.Magnitude < 0.05 then
		return false
	end
	ahead = ahead.Unit
	local right = ahead:Cross(Vector3.yAxis)
	local push = World.Flat(root.CFrame:VectorToObjectSpace(ahead + right * s.side))
	if push.Magnitude < 0.05 then
		push = Vector3.zAxis
	end
	local way = math.floor(math.atan2(push.X, push.Z) / (2 * math.pi) * WAYS + 0.5) % WAYS
	local length = if seconds then math.max(0.2, seconds - s.fadeOut * 0.5) else nil
	return BodyPose.Play(model, clipFor(kind, s, way), length) == true
end

function FightReacts.Stop(model: Model?, fade: number?)
	local now = if model then BodyPose.Playing(model) else nil
	if type(now) == "string" and string.sub(now, 1, #PREFIX) == PREFIX then
		BodyPose.Stop(model, fade or 0.12, now)
	end
end

return FightReacts
