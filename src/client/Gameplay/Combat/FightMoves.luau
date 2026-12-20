--!strict
-- The six moves of the combo, from the user's own video (D-105). Looks only, made in code
-- (BodyPose), so they need no animation ids. The same for my own, other players' and dummies' bodies.
--   1 right arm over the top    2 left arm over the top    3 right leg high, up and across
--   4 left roundhouse kick      5 jump, switch legs, front kick    6 "PalmPush": the air ball
-- Play(model, step, seconds): `seconds` until the hit lands; that is LAND of the move.
--
-- How a move is built (keys): 0 the start, which is how the move before ends (wound up the other
-- way); a small wind-up; the swing; LAND the hit; the body goes on past it; 1 wound up for the next
-- move. After the hit it only gets slower, it never stops. The hips go first, the hand comes last.
-- There is no fighting stance: after the last move the body goes back to normal standing or walking.
local BodyPose = require(script.Parent.Parent:WaitForChild("BodyPose"))

local FightMoves = {}

local LAND = 0.5 -- the share of a move that has passed when it lands
local AFTER = 0.42 -- seconds from the hit to the end of the slow drift, if no next move comes
local BACK = 0.38 -- seconds back to normal standing or walking
local COUNT = 5
local names: { [string]: boolean } = {}

type Pose = { [string]: CFrame }
type Keys = { { t: number, pose: Pose } }

local function turn(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

-- An arm or leg: `up` degrees forward and up (90: level, 180: straight up), then swung `inward`
-- across the body (minus: out to its own side). side: 1 right, -1 left.
local function limb(side: number, up: number, inward: number): CFrame
	return turn(0, side * inward) * turn(up)
end

-- The whole body: lean (minus: forward), turn (plus: to the left), tilt (plus: to the left), and
-- how far the hips go right, up and back.
local function body(lean: number, yaw: number, tilt: number, x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z) * turn(lean, yaw, tilt)
end

-- A foot on the floor, from where it normally stands: right, back (minus: ahead), turned to the
-- left, heel up in degrees, and how high it is lifted.
local function foot(x: number, back: number, yaw: number, heel: number, lift: number): CFrame
	return CFrame.new(x, lift, back) * turn(0, yaw) * turn(-heel)
end

-- The same pose for the other side.
local function mirrored(keys: Keys): Keys
	local made: Keys = {}
	for i, key in ipairs(keys) do
		local pose: Pose = {}
		for name, value in pairs(key.pose) do
			local other = if name:sub(1, 5) == "Right" then "Left" .. name:sub(6) elseif name:sub(1, 4) == "Left" then "Right" .. name:sub(5) else name
			local x, y, z, a, b, c, d, e, f, g, h, i2 = value:GetComponents()
			pose[other] = CFrame.new(-x, y, z, a, -b, -c, -d, e, f, -g, h, i2)
		end
		made[i] = { t = key.t, pose = pose }
	end
	return made
end

local function define(name: string, keys: Keys)
	names[name] = true
	BodyPose.Define(name, {
		seconds = 0.2,
		land = LAND,
		after = AFTER,
		fadeIn = 0.72, -- of the time to the hit
		fadeOut = BACK,
		lag = { Body = -0.05, Waist = -0.025, Head = 0.02 },
		keys = keys,
	})
end

-- BEGIN KEYS (tools read this part)
-- Over the top and down across: the right foot steps in, the hips turn, the arm comes over last.
local OVERHAND: Keys = {
	{ t = 0, pose = {
		Body = body(-6, -26, 0, 0, -0.12, 0.1), Waist = turn(-4, -20), Head = turn(-2, -6),
		RightShoulder = limb(1, 20, -50), RightElbow = turn(70), LeftShoulder = limb(-1, 50, 0), LeftElbow = turn(50),
		RightFoot = foot(0.1, 0.4, -15, 25, 0), LeftFoot = foot(-0.1, -0.2, 8, 0, 0) } },
	{ t = 0.18, pose = {
		Body = body(2, -38, 0, 0, -0.15, 0.1), Waist = turn(4, -28), Head = turn(-2, -8),
		RightShoulder = limb(1, 95, -85), RightElbow = turn(95), LeftShoulder = limb(-1, 80, 10), LeftElbow = turn(30),
		RightFoot = foot(0.1, 0.1, -10, 15, 0.22), LeftFoot = foot(-0.1, 0, 10, 0, 0) } },
	{ t = 0.36, pose = {
		Body = body(-8, -4, -4, 0, -0.2, -0.15), Waist = turn(-4, -10), Head = turn(-4, 0),
		RightShoulder = limb(1, 160, -35), RightElbow = turn(60), LeftShoulder = limb(-1, 40, -20), LeftElbow = turn(50),
		RightFoot = foot(0.05, -0.75, 0, 0, 0.18), LeftFoot = foot(-0.1, 0.45, 18, 25, 0) } },
	{ t = LAND, pose = {
		Body = body(-18, 30, -6, 0, -0.35, -0.35), Waist = turn(-16, 22), Head = turn(-4, 4),
		RightShoulder = limb(1, 146, -2), RightElbow = turn(6), LeftShoulder = limb(-1, -20, -25), LeftElbow = turn(55),
		RightFoot = foot(0, -1.15, 4, 0, 0), LeftFoot = foot(-0.15, 0.8, 25, 40, 0) } },
	{ t = 0.66, pose = {
		Body = body(-20, 40, -5, 0, -0.42, -0.42), Waist = turn(-20, 27), Head = turn(-4, 7),
		RightShoulder = limb(1, 92, 34), RightElbow = turn(16), LeftShoulder = limb(-1, -34, -30), LeftElbow = turn(62),
		RightFoot = foot(0, -1.15, 6, 0, 0), LeftFoot = foot(-0.15, 0.8, 28, 45, 0) } },
	{ t = 1, pose = {
		Body = body(-18, 54, -1, 0, -0.5, -0.3), Waist = turn(-22, 34), Head = turn(-3, 14),
		RightShoulder = limb(1, 50, 56), RightElbow = turn(45), LeftShoulder = limb(-1, -18, -50), LeftElbow = turn(88),
		RightFoot = foot(0, -1.15, 6, 0, 0), LeftFoot = foot(-0.15, 0.8, 28, 42, 0) } },
}

-- The right leg goes up on the outside, over head height and down across.
local HIGH_KICK: Keys = {
	{ t = 0, pose = {
		Body = body(-10, -34, 0, 0, -0.3, -0.2), Waist = turn(-12, -22), Head = turn(-2, -8),
		RightShoulder = limb(1, -10, -45), RightElbow = turn(70), LeftShoulder = limb(-1, 50, 40), LeftElbow = turn(45),
		RightFoot = foot(0.1, 0.8, -25, 40, 0), LeftFoot = foot(0, -0.9, -4, 0, 0) } },
	{ t = 0.16, pose = {
		Body = body(0, -30, 4, 0, -0.25, -0.25), Waist = turn(-4, -18), Head = turn(-2, -6),
		RightShoulder = limb(1, 40, -70), RightElbow = turn(50), LeftShoulder = limb(-1, 75, -10), LeftElbow = turn(35),
		RightHip = limb(1, 14, -25), RightKnee = turn(-80), LeftFoot = foot(0, -0.85, 6, 0, 0) } },
	{ t = 0.34, pose = {
		Body = body(12, -6, 8, 0, -0.08, -0.85), Waist = turn(-2, -2), Head = turn(-4, 0),
		RightShoulder = limb(1, 45, -80), RightElbow = turn(30), LeftShoulder = limb(-1, 60, -60), LeftElbow = turn(30),
		RightHip = limb(1, 92, -50), RightKnee = turn(-35), LeftFoot = foot(0, -0.9, 20, 10, 0) } },
	{ t = LAND, pose = {
		Body = body(20, 20, 16, 0, 0.05, -1.4), Waist = turn(-18, 8), Head = turn(-4, 2),
		RightShoulder = limb(1, -38, -45), RightElbow = turn(35), LeftShoulder = limb(-1, 70, -50), LeftElbow = turn(45),
		RightHip = limb(1, 118, -20), RightKnee = turn(-4), LeftFoot = foot(0, -1, 35, 25, 0) } },
	{ t = 0.68, pose = {
		Body = body(4, 46, 0, 0, -0.2, -1.15), Waist = turn(-18, 14), Head = turn(-4, 8),
		RightShoulder = limb(1, -5, -50), RightElbow = turn(50), LeftShoulder = limb(-1, 30, -55), LeftElbow = turn(55),
		RightHip = limb(1, 76, 16), RightKnee = turn(-18), LeftFoot = foot(0, -0.85, 45, 25, 0) } },
	{ t = 0.84, pose = { RightFoot = foot(-0.1, -1.6, 20, 0, 0.28) } },
	{ t = 1, pose = {
		Body = body(-10, 50, 0, 0, -0.35, -0.65), Waist = turn(-14, 22), Head = turn(-3, 10),
		RightShoulder = limb(1, 40, 15), RightElbow = turn(50), LeftShoulder = limb(-1, -5, -50), LeftElbow = turn(65),
		RightFoot = foot(-0.1, -1.55, 20, 0, 0), LeftFoot = foot(-0.1, -0.05, 45, 32, 0) } },
}

-- The left leg comes around level, the body turning away to the right.
local ROUNDHOUSE: Keys = {
	{ t = 0, pose = {
		Body = body(-8, 46, 0, 0, -0.3, -0.5), Waist = turn(-10, 20), Head = turn(-2, 8),
		RightShoulder = limb(1, 45, 10), RightElbow = turn(50), LeftShoulder = limb(-1, 0, -50), LeftElbow = turn(60),
		LeftFoot = foot(-0.1, 0.1, 40, 35, 0), RightFoot = foot(-0.1, -1.4, 10, 0, 0) } },
	{ t = 0.16, pose = {
		Body = body(-2, 34, -6, 0.1, -0.22, -0.7), Waist = turn(-4, 18), Head = turn(-2, 6),
		RightShoulder = limb(1, 70, 10), RightElbow = turn(60), LeftShoulder = limb(-1, 50, -60), LeftElbow = turn(45),
		LeftHip = limb(-1, 25, -40), LeftKnee = turn(-85), RightFoot = foot(0, -1.25, -10, 0, 0) } },
	{ t = 0.34, pose = {
		Body = body(2, -14, -24, 0.15, -0.05, -1), Waist = turn(0, 8, 8), Head = turn(-2, 2),
		RightShoulder = limb(1, 50, -30), RightElbow = turn(70), LeftShoulder = limb(-1, 55, -30), LeftElbow = turn(50),
		LeftHip = limb(-1, 80, -64), LeftKnee = turn(-88), RightFoot = foot(0, -1.1, -45, 12, 0) } },
	{ t = LAND, pose = {
		Body = body(4, -54, -42, 0.25, 0, -1.4), Waist = turn(0, 20, 20), Head = turn(-2, 0),
		RightShoulder = limb(1, 60, 15), RightElbow = turn(85), LeftShoulder = limb(-1, -20, -50), LeftElbow = turn(25),
		LeftHip = limb(-1, 92, -44), LeftKnee = turn(-4), RightFoot = foot(0, -1.1, -75, 25, 0) } },
	{ t = 0.68, pose = {
		Body = body(2, -82, -22, 0.1, -0.15, -1.15), Waist = turn(-4, 10, 6), Head = turn(-2, -12),
		RightShoulder = limb(1, 35, -20), RightElbow = turn(75), LeftShoulder = limb(-1, 20, -50), LeftElbow = turn(30),
		LeftHip = limb(-1, 70, -14), LeftKnee = turn(-38), RightFoot = foot(0, -0.95, -80, 22, 0) } },
	{ t = 0.84, pose = { LeftFoot = foot(0.1, -1.55, -32, 0, 0.28) } },
	{ t = 1, pose = {
		Body = body(-8, -62, 0, 0, -0.35, -0.65), Waist = turn(-12, -6), Head = turn(-2, -14),
		RightShoulder = limb(1, 0, -50), RightElbow = turn(60), LeftShoulder = limb(-1, 45, 0), LeftElbow = turn(45),
		LeftFoot = foot(0.1, -1.5, -30, 0, 0), RightFoot = foot(0.05, -0.05, -65, 25, 0) } },
}

-- Right knee up and off the ground, the legs switch in the air, the left one kicks.
local JUMP_KICK: Keys = {
	{ t = 0, pose = {
		Body = body(-10, -44, 0, 0, -0.5, -0.55), Waist = turn(-12, -8), Head = turn(-2, -8),
		RightShoulder = limb(1, -25, -40), RightElbow = turn(55), LeftShoulder = limb(-1, 0, -40), LeftElbow = turn(50),
		LeftFoot = foot(0.05, -1.3, -20, 0, 0), RightFoot = foot(0.05, 0, -40, 30, 0) } },
	{ t = 0.12, pose = {
		Body = body(-12, -30, 0, 0, -0.45, -0.75), Waist = turn(-14, -6), Head = turn(-2, -6),
		RightShoulder = limb(1, -40, -30), RightElbow = turn(40), LeftShoulder = limb(-1, -35, -30), LeftElbow = turn(40),
		LeftFoot = foot(0.05, -1.25, -12, 10, 0), RightHip = limb(1, 30, 0), RightKnee = turn(-80) } },
	{ t = 0.21, pose = {
		Body = body(-4, -18, 0, 0, 0.2, -0.95), LeftFoot = foot(0.05, -1.2, -8, 60, 0.08),
		RightHip = limb(1, 75, 0), RightKnee = turn(-100) } },
	{ t = 0.33, pose = {
		Body = body(4, -6, 0, 0, 0.95, -1.1), Waist = turn(-6, 0), Head = turn(-6, 0),
		RightShoulder = limb(1, 60, -60), RightElbow = turn(40), LeftShoulder = limb(-1, 150, -35), LeftElbow = turn(30),
		LeftHip = limb(-1, -6, -4), LeftKnee = turn(-45), RightHip = limb(1, 100, 0), RightKnee = turn(-105) } },
	{ t = LAND, pose = {
		Body = body(20, 12, 0, 0, 1.35, -1.6), Waist = turn(-20, 4), Head = turn(-8, 0),
		RightShoulder = limb(1, 95, -45), RightElbow = turn(40), LeftShoulder = limb(-1, 5, -65), LeftElbow = turn(20),
		LeftHip = limb(-1, 88, 4), LeftKnee = turn(-3), RightHip = limb(1, 10, -8), RightKnee = turn(-95) } },
	{ t = 0.68, pose = {
		Body = body(10, 10, 0, 0, 0.9, -1.3), Waist = turn(-20, 0), Head = turn(-8, 0),
		RightShoulder = limb(1, 70, -60), RightElbow = turn(35), LeftShoulder = limb(-1, 20, -70), LeftElbow = turn(25),
		LeftHip = limb(-1, 80, 0), LeftKnee = turn(-30), RightHip = limb(1, 2, -8), RightKnee = turn(-55) } },
	{ t = 0.88, pose = {
		Body = body(-8, -10, 0, 0, -0.3, -0.75), Waist = turn(-16, -10), Head = turn(-4, -2),
		RightShoulder = limb(1, 30, -50), RightElbow = turn(45), LeftShoulder = limb(-1, 30, -45), LeftElbow = turn(40),
		LeftFoot = foot(0, -1.4, 0, 0, 0), RightFoot = foot(0.05, 0.2, -20, 30, 0) } },
	{ t = 1, pose = {
		Body = body(-12, -18, 0, 0, -0.55, -0.6), Waist = turn(-18, -16), Head = turn(-3, -4),
		RightShoulder = limb(1, 5, -35), RightElbow = turn(60), LeftShoulder = limb(-1, 30, 0), LeftElbow = turn(50),
		LeftFoot = foot(0, -1.4, 0, 0, 0), RightFoot = foot(0.05, 0.2, -20, 30, 0) } },
}

-- Both hands gather at the right hip, then push out.
local PALMS: Keys = {
	{ t = 0, pose = {
		Body = body(-8, -24, 0, 0, -0.4, -0.35), Waist = turn(-10, -20), Head = turn(-2, -4),
		RightShoulder = limb(1, 5, -20), RightElbow = turn(80), LeftShoulder = limb(-1, 40, 25), LeftElbow = turn(55),
		LeftFoot = foot(0, -1.1, 0, 0, 0), RightFoot = foot(0.05, 0.35, -20, 18, 0) } },
	{ t = 0.24, pose = {
		Body = body(-6, -42, 0, 0, -0.5, 0), Waist = turn(-12, -30), Head = turn(-2, -6),
		RightShoulder = limb(1, -22, 8), RightElbow = turn(108), LeftShoulder = limb(-1, 36, 52), LeftElbow = turn(70),
		LeftFoot = foot(0, -0.9, 0, 0, 0.12), RightFoot = foot(0.05, 0.45, -30, 8, 0) } },
	{ t = 0.38, pose = {
		Body = body(-12, -14, 0, 0, -0.45, -0.1), Waist = turn(-14, -14), Head = turn(-2, -2),
		RightShoulder = limb(1, 45, 6), RightElbow = turn(80), LeftShoulder = limb(-1, 62, 30), LeftElbow = turn(60),
		LeftFoot = foot(0, -1.05, 0, 0, 0.08), RightFoot = foot(0.05, 0.75, -24, 25, 0) } },
	{ t = LAND, pose = {
		Body = body(-20, 10, 0, 0, -0.45, -0.45), Waist = turn(-14, 8), Head = turn(-2, 0),
		RightShoulder = limb(1, 138, 8), RightElbow = turn(6), LeftShoulder = limb(-1, 126, 12), LeftElbow = turn(6),
		LeftFoot = foot(0, -1.3, 0, 0, 0), RightFoot = foot(0.05, 0.95, -18, 42, 0) } },
	{ t = 0.68, pose = {
		Body = body(-23, 16, 0, 0, -0.5, -0.5), Waist = turn(-18, 12), Head = turn(-2, 2),
		RightShoulder = limb(1, 142, -2), RightElbow = turn(2), LeftShoulder = limb(-1, 130, 2), LeftElbow = turn(2),
		LeftFoot = foot(0, -1.3, 0, 0, 0), RightFoot = foot(0.05, 0.95, -18, 45, 0) } },
	{ t = 1, pose = {
		Body = body(-20, 24, 0, 0, -0.55, -0.42), Waist = turn(-16, 18), Head = turn(-2, 4),
		RightShoulder = limb(1, 124, -20), RightElbow = turn(18), LeftShoulder = limb(-1, 112, -14), LeftElbow = turn(18),
		LeftFoot = foot(0, -1.3, 0, 0, 0), RightFoot = foot(0.05, 0.95, -18, 40, 0) } },
}
-- END KEYS

define("Hit1", OVERHAND)
define("Hit2", mirrored(OVERHAND))
define("Hit3", HIGH_KICK)
define("Hit4", ROUNDHOUSE)
define("Hit5", JUMP_KICK)
define("PalmPush", PALMS)

-- step 1 to 5; seconds until it lands
function FightMoves.Play(model: Model, step: number, seconds: number)
	BodyPose.Play(model, "Hit" .. math.clamp(step, 1, COUNT), seconds)
end

function FightMoves.Push(model: Model, seconds: number)
	BodyPose.Play(model, "PalmPush", seconds)
end

-- The attack was stopped. Other poses (a jump) stay.
function FightMoves.Stop(model: Model?)
	local now = BodyPose.Playing(model)
	if now and names[now] then
		BodyPose.Stop(model, 0.2)
	end
end

return FightMoves
