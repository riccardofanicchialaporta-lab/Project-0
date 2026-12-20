--!strict
-- The six moves of the combo, from the user's own video (D-105). Looks only, made in code
-- (BodyPose), so they need no animation ids. The same for my own, other players' and dummies' bodies.
--   1 right arm over the top    2 left arm over the top    3 right leg high, up and across
--   4 left roundhouse kick      5 jump, switch legs, front kick    6 "PalmPush": the air ball
-- Play(model, step, seconds): `seconds` until the hit lands; that is LAND of the move.
-- Punches leave the legs alone, so you can walk while you throw them.
local BodyPose = require(script.Parent.Parent:WaitForChild("BodyPose"))

local FightMoves = {}

local LAND = 0.5 -- the share of a move that has passed when it lands
local COUNT = 5
local names: { [string]: boolean } = { PalmPush = true }

local function turn(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

-- An arm or leg: `up` degrees forward and up (90: level, 180: straight up), then swung `inward`
-- across the body (minus: out to its own side). side: 1 right, -1 left.
local function limb(side: number, up: number, inward: number): CFrame
	return turn(0, side * inward) * turn(up)
end

local function define(name: string, fadeOut: number, keys: { { t: number, pose: { [string]: CFrame } } })
	names[name] = true
	BodyPose.Define(name, { seconds = 0.5, fadeIn = 0.06, fadeOut = fadeOut, keys = keys })
end

-- Over the top and down across, the whole body turning behind it. Mirrored for the left arm.
local function overhand(name: string, side: number)
	local arm, elbow = if side == 1 then "RightShoulder" else "LeftShoulder", if side == 1 then "RightElbow" else "LeftElbow"
	local guard, guardElbow = if side == 1 then "LeftShoulder" else "RightShoulder", if side == 1 then "LeftElbow" else "RightElbow"
	define(name, 0.16, {
		{ t = 0, pose = { Body = turn(5, -28 * side), Waist = turn(4, -22 * side), Neck = turn(0, 30 * side), [arm] = limb(side, 150, -75), [elbow] = turn(55), [guard] = limb(-side, 70, -10), [guardElbow] = turn(70) } },
		{ t = 0.25, pose = { Body = turn(2, -8 * side), Waist = turn(0, -6 * side), Neck = turn(0, 10 * side), [arm] = limb(side, 150, -20), [elbow] = turn(25), [guard] = limb(-side, 50, 0), [guardElbow] = turn(85) } },
		{ t = LAND, pose = { Body = turn(-9, 26 * side), Waist = turn(-8, 24 * side), Neck = turn(4, -36 * side), [arm] = limb(side, 92, -8), [elbow] = turn(6), [guard] = limb(-side, 10, -20), [guardElbow] = turn(80) } },
		{ t = 1, pose = { Body = turn(-6, 34 * side), Waist = turn(-8, 30 * side), Neck = turn(2, -40 * side), [arm] = limb(side, 62, 42), [elbow] = turn(45), [guard] = limb(-side, -15, -15), [guardElbow] = turn(55) } },
	})
end
overhand("Hit1", 1)
overhand("Hit2", -1)

-- The right leg goes up on the outside, over head height and down across.
define("Hit3", 0.18, {
	{ t = 0, pose = { Body = turn(0, -22), Waist = turn(0, -15), RightHip = limb(1, -15, -10), RightKnee = turn(-45), LeftHip = limb(-1, 6, 0), LeftKnee = turn(-12), RightShoulder = limb(1, 70, -70), RightElbow = turn(15), LeftShoulder = limb(-1, 60, -70), LeftElbow = turn(15) } },
	{ t = 0.28, pose = { Body = turn(10, -5), Waist = turn(0, 0), RightHip = limb(1, 75, -50), RightKnee = turn(-35), LeftHip = limb(-1, -10, 0), LeftKnee = turn(-10), RightShoulder = limb(1, 60, -70), RightElbow = turn(40), LeftShoulder = limb(-1, 45, -70), LeftElbow = turn(20) } },
	{ t = LAND, pose = { Body = turn(22, 14), Waist = turn(-10, 10), Neck = turn(-8, -18), RightHip = limb(1, 128, -14), RightKnee = turn(-4), LeftHip = limb(-1, -22, 0), LeftKnee = turn(-6), RightShoulder = limb(1, 40, -60), RightElbow = turn(60), LeftShoulder = limb(-1, 20, -60), LeftElbow = turn(35) } },
	{ t = 1, pose = { Body = turn(4, 62), Waist = turn(-6, 14), RightHip = limb(1, 45, 30), RightKnee = turn(-35), LeftHip = limb(-1, -4, 0), LeftKnee = turn(-14), RightShoulder = limb(1, 45, 10), RightElbow = turn(40), LeftShoulder = limb(-1, 5, -30), LeftElbow = turn(40) } },
})

-- The left leg comes around level, the body turning away to the right.
define("Hit4", 0.18, {
	{ t = 0, pose = { Body = turn(0, 24), Waist = turn(0, 14), LeftHip = limb(-1, 10, -50), LeftKnee = turn(-70), RightHip = limb(1, 4, 0), RightKnee = turn(-14), LeftShoulder = limb(-1, 75, 10), LeftElbow = turn(50), RightShoulder = limb(1, 25, -40), RightElbow = turn(40) } },
	{ t = 0.28, pose = { Body = turn(0, -12, -14), Waist = turn(0, 6, 4), LeftHip = limb(-1, 80, -66), LeftKnee = turn(-85), RightHip = limb(1, 0, -6), RightKnee = turn(-14), LeftShoulder = limb(-1, 70, 30), LeftElbow = turn(60), RightShoulder = limb(1, 15, -50), RightElbow = turn(30) } },
	{ t = LAND, pose = { Body = turn(4, -52, -24), Waist = turn(0, 18, 10), Neck = turn(0, 28), LeftHip = limb(-1, 98, -46), LeftKnee = turn(-4), RightHip = limb(1, -4, -22), RightKnee = turn(-10), LeftShoulder = limb(-1, 10, -50), LeftElbow = turn(30), RightShoulder = limb(1, 60, 5), RightElbow = turn(70) } },
	{ t = 1, pose = { Body = turn(0, -84, -6), Waist = turn(0, 10), Neck = turn(0, 35), LeftHip = limb(-1, 50, -10), LeftKnee = turn(-40), RightHip = limb(1, 0, -6), RightKnee = turn(-14), LeftShoulder = limb(-1, 25, -35), LeftElbow = turn(30), RightShoulder = limb(1, 40, -10), RightElbow = turn(60) } },
})

-- Right knee up and off the ground, legs switch in the air, the left one kicks straight up.
define("Hit5", 0.16, {
	{ t = 0, pose = { Body = turn(-8) + Vector3.new(0, -0.35, 0), RightHip = limb(1, 35, 0), RightKnee = turn(-55), LeftHip = limb(-1, 20, 0), LeftKnee = turn(-45), RightShoulder = limb(1, -30, -15), RightElbow = turn(25), LeftShoulder = limb(-1, -30, -15), LeftElbow = turn(25) } },
	{ t = 0.26, pose = { Body = turn(4) + Vector3.new(0, 1.1, 0), RightHip = limb(1, 95, 0), RightKnee = turn(-100), LeftHip = limb(-1, -12, 0), LeftKnee = turn(-12), RightShoulder = limb(1, 80, -70), RightElbow = turn(20), LeftShoulder = limb(-1, 155, -30), LeftElbow = turn(20) } },
	{ t = LAND, pose = { Body = turn(20) + Vector3.new(0, 1.7, 0), Waist = turn(-10), Neck = turn(-8), RightHip = limb(1, 5, -6), RightKnee = turn(-65), LeftHip = limb(-1, 122, 4), LeftKnee = turn(-3), RightShoulder = limb(1, 85, -75), RightElbow = turn(30), LeftShoulder = limb(-1, 80, -85), LeftElbow = turn(5) } },
	{ t = 1, pose = { Body = turn(-4), RightHip = limb(1, 22, -4), RightKnee = turn(-45), LeftHip = limb(-1, 30, 0), LeftKnee = turn(-40), RightShoulder = limb(1, 30, -35), RightElbow = turn(30), LeftShoulder = limb(-1, 30, -35), LeftElbow = turn(30) } },
})

-- Both hands gather at the right hip, then push out and open like a gate.
define("PalmPush", 0.14, {
	{ t = 0, pose = { Body = turn(2, -22), Waist = turn(-6, -24), Neck = turn(0, 36), RightShoulder = limb(1, -12, 8), RightElbow = turn(95), LeftShoulder = limb(-1, 38, 48), LeftElbow = turn(62), RightHip = limb(1, -10, -8), RightKnee = turn(-22), LeftHip = limb(-1, 24, -6), LeftKnee = turn(-24) } },
	{ t = 0.26, pose = { Body = turn(4, -30), Waist = turn(-8, -28), Neck = turn(0, 46), RightShoulder = limb(1, -20, 10), RightElbow = turn(108), LeftShoulder = limb(-1, 32, 54), LeftElbow = turn(72), RightHip = limb(1, -4, -10), RightKnee = turn(-32), LeftHip = limb(-1, 26, -6), LeftKnee = turn(-34) } },
	{ t = LAND, pose = { Body = turn(-12, 6), Waist = turn(-8, 4), Neck = turn(12), RightShoulder = limb(1, 104, 8), RightElbow = turn(3), LeftShoulder = limb(-1, 90, 8), LeftElbow = turn(3), RightHip = limb(1, -22, -6), RightKnee = turn(-8), LeftHip = limb(-1, 42, -4), LeftKnee = turn(-38) } },
	{ t = 1, pose = { Body = turn(-10, 4), Waist = turn(-6, 2), Neck = turn(10), RightShoulder = limb(1, 108, -26), RightElbow = turn(10), LeftShoulder = limb(-1, 88, -26), LeftElbow = turn(10), RightHip = limb(1, -18, -6), RightKnee = turn(-10), LeftHip = limb(-1, 38, -4), LeftKnee = turn(-36) } },
})

-- step 1 to 5; seconds until it lands
function FightMoves.Play(model: Model, step: number, seconds: number)
	BodyPose.Play(model, "Hit" .. math.clamp(step, 1, COUNT), seconds / LAND)
end

function FightMoves.Push(model: Model, seconds: number)
	BodyPose.Play(model, "PalmPush", seconds / LAND)
end

-- The attack was stopped. Other poses (a jump) stay.
function FightMoves.Stop(model: Model?)
	local now = BodyPose.Playing(model)
	if now and names[now] then
		BodyPose.Stop(model, 0.08)
	end
end

return FightMoves
