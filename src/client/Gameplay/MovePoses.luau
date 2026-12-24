--!strict
-- The poses of moving about (D-104, D-127): jump, fall, landing, double jump, dashes, flip. Looks
-- only, made in code; MoveLooks decides when they play. Our own, no animation ids.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config")) :: any
local BodyPose = require(script.Parent:WaitForChild("BodyPose"))

local flipSeconds: number = Config.Movement.looks.flipSeconds

-- Both sides are mirrored from the right one.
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

-- One side at a time, so a jump out of a run stays a run: a knee drives up, the other leg pushes off.
-- arms and legs: { forward, out, bend } right, then left.
type Sides = { arms: { { number } }, legs: { { number } }, toes: { number }, waist: number, twist: number, look: number }
local function sides(p: Sides): { [string]: CFrame }
	local made: { [string]: CFrame } = { Waist = deg(-p.waist, p.twist, 0), Neck = deg(p.look, -p.twist * 0.7, 0) }
	for i, name in ipairs({ "Right", "Left" }) do
		local side = if i == 1 then 1 else -1
		local arm, leg = p.arms[i], p.legs[i]
		made[name .. "Shoulder"], made[name .. "Elbow"] = limb(side, arm[1], arm[2], 0), deg(arm[3], 0, 0)
		made[name .. "Hip"], made[name .. "Knee"] = limb(side, leg[1], leg[2], 0), deg(-leg[3], 0, 0)
		made[name .. "Ankle"] = deg(p.toes[i], 0, 0)
	end
	return made
end
BodyPose.Define("JumpRise", {
	seconds = 0.26,
	hold = true,
	fadeIn = 0.13,
	keys = {
		{ t = 0, pose = sides({ arms = { { -20, 16, 40 }, { 60, 10, 60 } }, legs = { { 44, 4, 78 }, { 10, 4, 58 } }, toes = { -20, -38 }, waist = 12, twist = 6, look = 10 }) }, -- coiled for a blink
		{ t = 1, pose = sides({ arms = { { -30, 26, 46 }, { 112, 14, 48 } }, legs = { { 58, 4, 72 }, { -16, 4, 20 } }, toes = { -18, -34 }, waist = 6, twist = 12, look = 6 }) },
	},
})
-- Coming down: the arms float up and out for balance, the legs reach for the ground.
BodyPose.Define("JumpFall", {
	seconds = 0.5,
	hold = true,
	fadeIn = 0.26,
	fadeOut = 0.18,
	keys = {
		{ t = 0, pose = sides({ arms = { { 10, 62, 34 }, { 48, 52, 40 } }, legs = { { 40, 6, 56 }, { 4, 6, 34 } }, toes = { -14, -22 }, waist = 8, twist = 5, look = -8 }) },
		{ t = 1, pose = sides({ arms = { { 22, 98, 26 }, { 40, 88, 30 } }, legs = { { 30, 9, 40 }, { 12, 9, 26 } }, toes = { -8, -12 }, waist = 12, twist = 2, look = -10 }) },
	},
})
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
	local made: { [string]: CFrame } = { Body = deg(-lean, 0, 0) + Vector3.new(0, -0.08, 0), Waist = deg(-12, -10, 0), Head = deg(-4, 0, 0) }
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
	plant = 0.8,
	keys = { { t = 0, pose = dashing(26, 40, 50) }, { t = 0.5, pose = dashing(32, 62, 42) }, { t = 1, pose = dashing(22, 48, 25) } },
})
-- To the side, still looking ahead: the body leans into it, the leading foot reaches out, the other one
-- pushes off and trails, the trailing arm is left behind. side: 1 to the right, -1 to the left.
local function sliding(side: number, tilt: number, reach: number, trail: number, arm: number): { [string]: CFrame }
	local lead, other = if side > 0 then "Right" else "Left", if side > 0 then "Left" else "Right"
	local made: { [string]: CFrame } = {
		Body = deg(-10, 0, -side * tilt) + Vector3.new(0, -0.14 - 0.006 * reach, 0),
		Waist = deg(-8, side * 10, side * tilt * 0.4),
		Head = deg(4, -side * 6, side * tilt * 0.4),
	}
	made[lead .. "Hip"], made[lead .. "Knee"] = limb(side, 52, reach, 0), deg(-96, 0, 0)
	made[lead .. "Ankle"] = deg(34, 0, 0) -- flat over the floor
	made[other .. "Hip"], made[other .. "Knee"] = limb(-side, -8, trail, 0), deg(-26, 0, 0)
	made[other .. "Ankle"] = deg(-16, 0, 0)
	made[lead .. "Shoulder"], made[lead .. "Elbow"] = limb(side, 48, 14, 0), deg(88, 0, 0)
	made[other .. "Shoulder"], made[other .. "Elbow"] = limb(-side, 6, arm, 0), deg(26, 0, 0)
	return made
end
for name, side in pairs({ DashRight = 1, DashLeft = -1 }) do
	BodyPose.Define(name, {
		seconds = 0.22,
		fadeIn = 0.08,
		fadeOut = 0.18,
		plant = 0.8,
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
	seconds = flipSeconds,
	fadeIn = 0.16,
	fadeOut = 0.2,
	keys = {
		{ t = 0, pose = pose({ arms = { 60, 25, 0 }, elbows = 40, hips = { 50, 8, 0 }, knees = 70, waist = 10 }) },
		{ t = 0.4, pose = pose({ arms = { 70, 15, 0 }, elbows = 70, hips = { 95, 8, 0 }, knees = 115, waist = 18 }) },
		{ t = 1, pose = pose({ arms = { 20, 40, 0 }, elbows = 20, hips = { 25, 10, 0 }, knees = 40, waist = 4 }) },
	},
})

-- the names that belong to moving: a fight pose is never cut short by them
return { JumpRise = true, JumpFall = true, JumpLand = true, DoubleJump = true, FlipTuck = true, DashAhead = true, DashLeft = true, DashRight = true } :: { [string]: boolean }
