--!strict
-- The six moves of the combo, built from the user's own filmed moves (D-108). Looks only, made in
-- code (BodyPose), so they need no animation ids. The same for my own, other players' and dummies' bodies.
--   1 left jab    2 right cross    3 left hook    4 right body shot (low)    5 left palm strike
--   6 "PalmPush": the air ball. Each move starts where the one before ended.
-- Play(model, step, seconds): `seconds` until the hit lands; that is LAND of the move.
--
-- How a move is built (keys): 0 the start, which is how the move before ends (wound up the other
-- way); a small wind-up; the swing; LAND the hit; the body goes on past it; 1 wound up for the next
-- move. After the hit it only gets slower, it never stops. The hips go first, the hand comes last.
-- There is no fighting stance: after the last move the body goes back to normal standing or walking.
local BodyPose = require(script.Parent.Parent:WaitForChild("BodyPose"))

local FightMoves = {}

local LAND = 0.5 -- the share of a move that has passed when it lands
local AFTER = 0.3 -- seconds from the hit to the end of the slow drift, if no next move comes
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

-- From a to b and on past it (k above 1), or only part of the way.
local function beyond(a: CFrame, b: CFrame, k: number): CFrame
	local way = a:ToObjectSpace(b)
	local axis, angle = way:ToAxisAngle()
	return a * (CFrame.new(way.Position * k) * (if angle > 1e-3 then CFrame.fromAxisAngle(axis, angle * k) else CFrame.identity))
end

-- More weight for a punch (user, 2026-12-24), worked out from its keys, so the hit still lands at LAND:
-- the hips, the waist and the fist wind up further back, everything swings past the hit for a moment, and the
-- arm stays out there instead of coming straight back. arms: who strikes.
local WIND, OVER = 1.4, 1.2
local function weighty(keys: Keys, arms: { string }): Keys
	local made: Keys = {}
	local land, wound = 1, 1
	for i, key in ipairs(keys) do
		if key.t == LAND then
			land = i
		elseif key.t < LAND then
			wound = i
		end
	end
	local hit, back = keys[land].pose, keys[wound].pose
	local whole = { "Body", "Waist" }
	for _, side in ipairs(arms) do
		table.insert(whole, side .. "Shoulder")
	end
	for i, key in ipairs(keys) do
		local pose, t = table.clone(key.pose), key.t
		if i == wound then
			for _, name in ipairs(whole) do
				pose[name] = beyond(hit[name], pose[name], WIND)
			end
		elseif i == land + 1 then
			local past = table.clone(hit)
			for n, name in ipairs(whole) do
				past[name] = beyond(back[name], hit[name], if n <= 2 then OVER else 1.05)
			end
			table.insert(made, { t = LAND + 0.09, pose = past })
			t = 0.78
			for name, value in pairs(pose) do
				if hit[name] then
					pose[name] = beyond(hit[name], value, 0.45)
				end
			end
		end
		table.insert(made, { t = t, pose = pose })
	end
	return made
end

local function define(name: string, keys: Keys, plant: number?, arms: { string }?)
	names[name] = true
	BodyPose.Define(name, {
		seconds = 0.2,
		land = LAND,
		after = AFTER,
		whip = 1.4, -- slowly back, then all at once
		fadeIn = 0.6, -- of the time to the hit
		fadeOut = BACK,
		lag = { Body = -0.06, Waist = -0.035, Head = 0.02 },
		keys = if arms then weighty(keys, arms) else keys,
		plant = plant,
	})
end

-- BEGIN KEYS (tools read this part)
-- 1 Left jab: a small step, the left shoulder turns in, the arm snaps out straight and back.
local JAB: Keys = {
	{ t = 0, pose = {
		Body = body(-2, -4, 0, 0, -0.05, 0), Waist = turn(-2, -4), Head = turn(-1, 2),
		LeftShoulder = limb(-1, 32, 24), LeftElbow = turn(100), RightShoulder = limb(1, 38, 28), RightElbow = turn(108),
		LeftFoot = foot(-0.05, -0.1, 0, 0, 0), RightFoot = foot(0.05, 0.1, 0, 0, 0) } },
	{ t = 0.3, pose = {
		Body = body(-5, -10, 0, 0, -0.12, 0), Waist = turn(-3, -6), Head = turn(-2, 6),
		LeftShoulder = limb(-1, 55, 20), LeftElbow = turn(85), RightShoulder = limb(1, 40, 30), RightElbow = turn(110),
		LeftFoot = foot(-0.05, -0.25, 0, 0, 0.1), RightFoot = foot(0.05, 0.12, -6, 10, 0) } },
	{ t = LAND, pose = {
		Body = body(-9, -20, 0, 0, -0.15, -0.25), Waist = turn(-4, -12), Head = turn(-2, 10),
		LeftShoulder = limb(-1, 92, 12), LeftElbow = turn(4), RightShoulder = limb(1, 42, 32), RightElbow = turn(112),
		LeftFoot = foot(-0.05, -0.4, 0, 0, 0), RightFoot = foot(0.05, 0.12, -10, 18, 0) } },
	{ t = 0.72, pose = {
		Body = body(-7, -14, 0, 0, -0.12, -0.15), Waist = turn(-3, -8), Head = turn(-2, 7),
		LeftShoulder = limb(-1, 66, 20), LeftElbow = turn(60), RightShoulder = limb(1, 40, 30), RightElbow = turn(108),
		LeftFoot = foot(-0.05, -0.4, 0, 0, 0), RightFoot = foot(0.05, 0.12, -10, 12, 0) } },
	{ t = 1, pose = {
		Body = body(-5, -12, 0, 0, -0.1, -0.1), Waist = turn(-3, -8), Head = turn(-1, 6),
		LeftShoulder = limb(-1, 40, 26), LeftElbow = turn(98), RightShoulder = limb(1, 34, 24), RightElbow = turn(96),
		LeftFoot = foot(-0.05, -0.4, 0, 0, 0), RightFoot = foot(0.05, 0.12, -12, 15, 0) } },
}

-- 2 Right cross: the back heel turns, the hips turn left, the right arm goes straight through.
local CROSS: Keys = {
	{ t = 0, pose = JAB[5].pose },
	{ t = 0.28, pose = {
		Body = body(-6, -18, 0, 0, -0.14, -0.05), Waist = turn(-4, -10), Head = turn(-2, 8),
		LeftShoulder = limb(-1, 42, 30), LeftElbow = turn(105), RightShoulder = limb(1, 30, 12), RightElbow = turn(115),
		LeftFoot = foot(-0.05, -0.4, 0, 0, 0), RightFoot = foot(0.05, 0.12, -10, 12, 0) } },
	{ t = LAND, pose = {
		Body = body(-13, 26, 0, 0, -0.2, -0.38), Waist = turn(-6, 16), Head = turn(-2, -10),
		LeftShoulder = limb(-1, 34, 40), LeftElbow = turn(118), RightShoulder = limb(1, 92, 16), RightElbow = turn(3),
		LeftFoot = foot(-0.05, -0.4, 0, 0, 0), RightFoot = foot(0.08, 0.1, -32, 38, 0) } },
	{ t = 0.72, pose = {
		Body = body(-11, 22, 0, 0, -0.18, -0.3), Waist = turn(-5, 13), Head = turn(-2, -8),
		LeftShoulder = limb(-1, 38, 34), LeftElbow = turn(112), RightShoulder = limb(1, 68, 22), RightElbow = turn(58),
		LeftFoot = foot(-0.05, -0.4, 0, 0, 0), RightFoot = foot(0.08, 0.1, -30, 30, 0) } },
	{ t = 1, pose = {
		Body = body(-8, 20, 0, 0, -0.16, -0.24), Waist = turn(-4, 12), Head = turn(-2, -6),
		LeftShoulder = limb(-1, 40, 18), LeftElbow = turn(96), RightShoulder = limb(1, 40, 28), RightElbow = turn(102),
		LeftFoot = foot(-0.05, -0.4, 0, 0, 0), RightFoot = foot(0.08, 0.1, -28, 26, 0) } },
}

-- 3 Left hook: the elbow comes up level, the hips turn hard to the right, the fist swings across.
local HOOK: Keys = {
	{ t = 0, pose = CROSS[5].pose },
	{ t = 0.3, pose = {
		Body = body(-8, 28, 4, 0, -0.2, -0.22), Waist = turn(-4, 16, 4), Head = turn(-2, -8),
		LeftShoulder = limb(-1, 74, -30), LeftElbow = turn(92), RightShoulder = limb(1, 40, 30), RightElbow = turn(108),
		LeftFoot = foot(-0.05, -0.4, 6, 0, 0), RightFoot = foot(0.08, 0.1, -24, 20, 0) } },
	{ t = LAND, pose = {
		Body = body(-10, -30, -6, 0, -0.24, -0.3), Waist = turn(-5, -18, -4), Head = turn(-3, 12),
		LeftShoulder = limb(-1, 88, 48), LeftElbow = turn(88), RightShoulder = limb(1, 44, 34), RightElbow = turn(112),
		LeftFoot = foot(-0.08, -0.4, 28, 32, 0), RightFoot = foot(0.08, 0.1, -10, 0, 0) } },
	{ t = 0.72, pose = {
		Body = body(-9, -36, -4, 0, -0.24, -0.28), Waist = turn(-5, -20, -3), Head = turn(-3, 13),
		LeftShoulder = limb(-1, 74, 56), LeftElbow = turn(98), RightShoulder = limb(1, 44, 30), RightElbow = turn(108),
		LeftFoot = foot(-0.08, -0.4, 30, 30, 0), RightFoot = foot(0.08, 0.1, -10, 0, 0) } },
	{ t = 1, pose = {
		Body = body(-12, -24, 0, 0, -0.32, -0.25), Waist = turn(-6, -14), Head = turn(-3, 9),
		LeftShoulder = limb(-1, 46, 34), LeftElbow = turn(110), RightShoulder = limb(1, 26, 10), RightElbow = turn(100),
		LeftFoot = foot(-0.08, -0.4, 20, 18, 0), RightFoot = foot(0.08, 0.1, -10, 0, 0) } },
}

-- 4 Right body shot: the knees bend, the body dips and the right fist drives in low.
local BODY: Keys = {
	{ t = 0, pose = HOOK[5].pose },
	{ t = 0.3, pose = {
		Body = body(-18, -26, 0, 0, -0.5, -0.2), Waist = turn(-8, -14), Head = turn(4, 8),
		LeftShoulder = limb(-1, 52, 36), LeftElbow = turn(115), RightShoulder = limb(1, 12, 6), RightElbow = turn(95),
		LeftFoot = foot(-0.08, -0.45, 14, 10, 0), RightFoot = foot(0.1, 0.15, -10, 10, 0) } },
	{ t = LAND, pose = {
		Body = body(-24, 24, 0, 0, -0.62, -0.42), Waist = turn(-10, 14), Head = turn(8, -6),
		LeftShoulder = limb(-1, 56, 40), LeftElbow = turn(120), RightShoulder = limb(1, 56, 22), RightElbow = turn(22),
		LeftFoot = foot(-0.08, -0.5, 6, 0, 0), RightFoot = foot(0.1, 0.15, -30, 36, 0) } },
	{ t = 0.72, pose = {
		Body = body(-22, 26, 0, 0, -0.58, -0.4), Waist = turn(-9, 15), Head = turn(7, -7),
		LeftShoulder = limb(-1, 52, 38), LeftElbow = turn(118), RightShoulder = limb(1, 46, 24), RightElbow = turn(55),
		LeftFoot = foot(-0.08, -0.5, 6, 0, 0), RightFoot = foot(0.1, 0.15, -30, 32, 0) } },
	{ t = 1, pose = {
		Body = body(-18, 18, 0, 0, -0.48, -0.32), Waist = turn(-8, 10), Head = turn(5, -4),
		LeftShoulder = limb(-1, 34, 10), LeftElbow = turn(95), RightShoulder = limb(1, 30, 26), RightElbow = turn(105),
		LeftFoot = foot(-0.08, -0.5, 6, 0, 0), RightFoot = foot(0.1, 0.15, -26, 26, 0) } },
}

-- 5 Left palm strike: up out of the dip, the left foot steps in and the open hand shoves; the right
-- hand is pulled back to the hip, where the air ball starts.
local PALM: Keys = {
	{ t = 0, pose = BODY[5].pose },
	{ t = 0.3, pose = {
		Body = body(-12, 6, 0, 0, -0.35, -0.3), Waist = turn(-6, 4), Head = turn(2, -2),
		LeftShoulder = limb(-1, 58, 14), LeftElbow = turn(80), RightShoulder = limb(1, 10, 20), RightElbow = turn(80),
		LeftFoot = foot(-0.08, -0.6, 4, 0, 0.12), RightFoot = foot(0.1, 0.15, -20, 20, 0) } },
	{ t = LAND, pose = {
		Body = body(-10, -26, 0, 0, -0.2, -0.5), Waist = turn(-5, -14), Head = turn(-2, 10),
		LeftShoulder = limb(-1, 98, 6), LeftElbow = turn(4), RightShoulder = limb(1, -8, 18), RightElbow = turn(88),
		LeftFoot = foot(-0.05, -0.75, 0, 0, 0), RightFoot = foot(0.1, 0.18, -16, 30, 0) } },
	{ t = 0.72, pose = {
		Body = body(-9, -22, 0, 0, -0.22, -0.45), Waist = turn(-5, -12), Head = turn(-2, 8),
		LeftShoulder = limb(-1, 84, 12), LeftElbow = turn(24), RightShoulder = limb(1, -4, 20), RightElbow = turn(86),
		LeftFoot = foot(-0.05, -0.75, 0, 0, 0), RightFoot = foot(0.1, 0.18, -16, 26, 0) } },
	{ t = 1, pose = {
		Body = body(-8, -24, 0, 0, -0.4, -0.35), Waist = turn(-10, -20), Head = turn(-2, -4),
		LeftShoulder = limb(-1, 40, 25), LeftElbow = turn(55), RightShoulder = limb(1, 5, -20), RightElbow = turn(80),
		LeftFoot = foot(0, -1.1, 0, 0, 0), RightFoot = foot(0.05, 0.35, -20, 18, 0) } },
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
-- The end of a dash forward (D-127): low and long with the right fist held back, then the whole body
-- goes into one straight punch.
local LUNGE: Keys = {
	{ t = 0, pose = {
		Body = body(-22, -14, 0, 0, -0.3, 0), Waist = turn(-8, -14), Head = turn(8, 8),
		LeftShoulder = limb(-1, 58, 18), LeftElbow = turn(60), RightShoulder = limb(1, -30, 4), RightElbow = turn(96),
		LeftFoot = foot(-0.05, -0.9, 0, 0, 0.35), RightFoot = foot(0.08, 1.1, -10, 45, 0.2) } },
	{ t = 0.34, pose = {
		Body = body(-30, -24, 0, 0, -0.5, -0.1), Waist = turn(-10, -22), Head = turn(12, 14),
		LeftShoulder = limb(-1, 72, 22), LeftElbow = turn(40), RightShoulder = limb(1, -48, 6), RightElbow = turn(112),
		LeftFoot = foot(-0.05, -1.3, 0, 0, 0.2), RightFoot = foot(0.08, 1.35, -14, 55, 0.25) } },
	{ t = LAND, pose = {
		Body = body(-26, 30, 0, 0, -0.55, -0.55), Waist = turn(-10, 22), Head = turn(8, -14),
		LeftShoulder = limb(-1, -20, 20), LeftElbow = turn(100), RightShoulder = limb(1, 104, 12), RightElbow = turn(2),
		LeftFoot = foot(-0.05, -1.5, 0, 0, 0), RightFoot = foot(0.1, 1.1, -30, 50, 0) } },
	{ t = 0.74, pose = {
		Body = body(-24, 34, 0, 0, -0.55, -0.55), Waist = turn(-10, 26), Head = turn(8, -16),
		LeftShoulder = limb(-1, -24, 22), LeftElbow = turn(98), RightShoulder = limb(1, 100, 22), RightElbow = turn(6),
		LeftFoot = foot(-0.05, -1.5, 0, 0, 0), RightFoot = foot(0.1, 1.1, -30, 46, 0) } },
	{ t = 1, pose = {
		Body = body(-14, 22, 0, 0, -0.4, -0.35), Waist = turn(-6, 14), Head = turn(4, -8),
		LeftShoulder = limb(-1, 20, 18), LeftElbow = turn(92), RightShoulder = limb(1, 60, 26), RightElbow = turn(60),
		LeftFoot = foot(-0.05, -1.1, 0, 0, 0), RightFoot = foot(0.1, 0.8, -24, 34, 0) } },
}
-- A leg in the air: the hip forward, out to its side, the knee and the toes.
local function leg(pose: Pose, side: string, up: number, out: number, bent: number, toes: number)
	local sign = if side == "Right" then 1 else -1
	pose[side .. "Hip"] = turn(0, 0, sign * out) * turn(up)
	pose[side .. "Knee"], pose[side .. "Ankle"] = turn(-bent), turn(toes)
end
local function inAir(pose: Pose, right: { number }, left: { number }): Pose
	leg(pose, "Right", right[1], right[2], right[3], right[4])
	leg(pose, "Left", left[1], left[2], left[3], left[4])
	return pose
end

-- Uppercut: down into the knees, then the whole body goes up behind the right fist.
local RISING: Keys = {
	{ t = 0, pose = {
		Body = body(-8, -16, 0, 0, -0.25, -0.1), Waist = turn(-6, -10), Head = turn(2, 6),
		LeftShoulder = limb(-1, 48, 28), LeftElbow = turn(105), RightShoulder = limb(1, 22, 14), RightElbow = turn(100),
		LeftFoot = foot(-0.05, -0.5, 0, 0, 0), RightFoot = foot(0.1, 0.25, -14, 14, 0) } },
	{ t = 0.3, pose = {
		Body = body(-16, -34, 0, 0, -0.8, -0.1), Waist = turn(-14, -20), Head = turn(12, 16),
		LeftShoulder = limb(-1, 56, 30), LeftElbow = turn(112), RightShoulder = limb(1, -22, 8), RightElbow = turn(92),
		LeftFoot = foot(-0.08, -0.6, 0, 0, 0), RightFoot = foot(0.12, 0.3, -20, 26, 0) } },
	{ t = LAND, pose = {
		Body = body(6, 22, 0, 0, 0.05, -0.4), Waist = turn(10, 16), Head = turn(12, -12),
		LeftShoulder = limb(-1, -12, 14), LeftElbow = turn(88), RightShoulder = limb(1, 158, 10), RightElbow = turn(26),
		LeftFoot = foot(-0.08, -0.65, 0, 10, 0), RightFoot = foot(0.12, 0.25, -34, 52, 0) } },
	{ t = 0.72, pose = {
		Body = body(9, 30, 0, 0, 0.1, -0.4), Waist = turn(12, 20), Head = turn(14, -16),
		LeftShoulder = limb(-1, -18, 12), LeftElbow = turn(80), RightShoulder = limb(1, 174, 4), RightElbow = turn(16),
		LeftFoot = foot(-0.08, -0.65, 0, 14, 0), RightFoot = foot(0.12, 0.25, -36, 56, 0) } },
	{ t = 1, pose = {
		Body = body(-2, 14, 0, 0, -0.12, -0.25), Waist = turn(-2, 8), Head = turn(2, -6),
		LeftShoulder = limb(-1, 10, 14), LeftElbow = turn(60), RightShoulder = limb(1, 92, 16), RightElbow = turn(62),
		LeftFoot = foot(-0.08, -0.6, 0, 0, 0), RightFoot = foot(0.12, 0.25, -26, 26, 0) } },
}
-- Slam, out of the air: bent back like a bow with both fists over the head, then folded over them into the ground.
local SMASH: Keys = {
	{ t = 0, pose = inAir({
		Body = body(0, 0, 0, 0, 0, 0), Waist = turn(4), Head = turn(-6),
		LeftShoulder = limb(-1, 118, 4), LeftElbow = turn(52), RightShoulder = limb(1, 118, 4), RightElbow = turn(52) },
		{ 50, 4, 78, -20 }, { 26, 4, 70, -24 }) },
	{ t = 0.3, pose = inAir({
		Body = body(14, 0, 0, 0, 0.7, 0), Waist = turn(16), Head = turn(-12),
		LeftShoulder = limb(-1, 186, 8), LeftElbow = turn(48), RightShoulder = limb(1, 186, 8), RightElbow = turn(48) },
		{ -6, 7, 84, -34 }, { -22, 7, 92, -34 }) },
	{ t = LAND, pose = inAir({
		Body = body(-26, 0, 0, 0, -0.3, -0.1), Waist = turn(-26), Head = turn(4),
		LeftShoulder = limb(-1, 62, 16), LeftElbow = turn(6), RightShoulder = limb(1, 62, 16), RightElbow = turn(6) },
		{ 82, 9, 96, 38 }, { 38, 9, 84, 20 }) },
	{ t = 0.7, pose = inAir({
		Body = body(-28, 0, 0, 0, -0.42, -0.1), Waist = turn(-28), Head = turn(8),
		LeftShoulder = limb(-1, 50, 18), LeftElbow = turn(16), RightShoulder = limb(1, 50, 18), RightElbow = turn(16) },
		{ 86, 9, 102, 40 }, { 40, 9, 90, 22 }) },
	{ t = 1, pose = inAir({
		Body = body(-12, 0, 0, 0, -0.07, -0.05), Waist = turn(-10), Head = turn(4),
		LeftShoulder = limb(-1, 26, 14), LeftElbow = turn(40), RightShoulder = limb(1, 26, 14), RightElbow = turn(40) },
		{ 46, 6, 66, 30 }, { 24, 6, 56, 18 }) },
}
-- Down slam, the end of a combo in the air: the right fist comes over the top and spikes them down.
local SPIKE: Keys = {
	{ t = 0, pose = inAir({
		Body = body(-4, -10, 0, 0, 0, 0), Waist = turn(-2, -8), Head = turn(-4, 6),
		LeftShoulder = limb(-1, 66, 14), LeftElbow = turn(70), RightShoulder = limb(1, 90, 0), RightElbow = turn(90) },
		{ 10, 5, 50, -20 }, { 40, 5, 62, -18 }) },
	{ t = 0.3, pose = inAir({
		Body = body(10, -28, -6, 0, 0.05, 0), Waist = turn(12, -22, -6), Head = turn(-14, 18),
		LeftShoulder = limb(-1, 96, 4), LeftElbow = turn(24), RightShoulder = limb(1, 178, -14), RightElbow = turn(72) },
		{ -28, 6, 74, -34 }, { 52, 6, 74, -20 }) },
	{ t = LAND, pose = inAir({
		Body = body(-28, 26, 4, 0, -0.1, -0.2), Waist = turn(-22, 18, 4), Head = turn(-6, -14),
		LeftShoulder = limb(-1, -34, 10), LeftElbow = turn(76), RightShoulder = limb(1, 66, 26), RightElbow = turn(4) },
		{ 44, 6, 30, -26 }, { -4, 6, 46, -34 }) },
	{ t = 0.72, pose = inAir({
		Body = body(-32, 32, 4, 0, -0.12, -0.2), Waist = turn(-24, 24, 4), Head = turn(-2, -18),
		LeftShoulder = limb(-1, -42, 8), LeftElbow = turn(70), RightShoulder = limb(1, 26, 40), RightElbow = turn(12) },
		{ 48, 6, 40, -20 }, { 6, 6, 50, -28 }) },
	{ t = 1, pose = inAir({
		Body = body(-12, 12, 0, 0, -0.1, -0.1), Waist = turn(-8, 10), Head = turn(0, -8),
		LeftShoulder = limb(-1, 10, 6), LeftElbow = turn(50), RightShoulder = limb(1, 22, 24), RightElbow = turn(40) },
		{ 34, 6, 44, -10 }, { 14, 6, 40, -14 }) },
}
-- Meteor, at somebody thrown up: the right heel goes up to the head and comes down like an axe.
local AXE: Keys = {
	{ t = 0, pose = inAir({
		Body = body(4, 0, 0, 0, 0, 0), Waist = turn(4), Head = turn(-6),
		LeftShoulder = limb(-1, 40, -20), LeftElbow = turn(40), RightShoulder = limb(1, 40, -20), RightElbow = turn(40) },
		{ 60, 3, 80, 0 }, { 10, 5, 40, -20 }) },
	{ t = 0.3, pose = inAir({
		Body = body(20, 6, 0, 0, 0, 0), Waist = turn(-14, -8), Head = turn(-14, 4),
		LeftShoulder = limb(-1, 66, -34), LeftElbow = turn(30), RightShoulder = limb(1, 30, -44), RightElbow = turn(30) },
		{ 138, 2, 18, 20 }, { -14, 5, 34, -30 }) },
	{ t = LAND, pose = inAir({
		Body = body(-8, 12, 0, 0, -0.1, -0.2), Waist = turn(-20, -6), Head = turn(-4, -4),
		LeftShoulder = limb(-1, -36, -26), LeftElbow = turn(24), RightShoulder = limb(1, -40, -30), RightElbow = turn(24) },
		{ 62, 2, 4, 14 }, { -20, 6, 70, -34 }) },
	{ t = 0.72, pose = inAir({
		Body = body(-14, 14, 0, 0, -0.12, -0.2), Waist = turn(-20, -6), Head = turn(0, -6),
		LeftShoulder = limb(-1, -30, -30), LeftElbow = turn(28), RightShoulder = limb(1, -34, -34), RightElbow = turn(28) },
		{ 26, 2, 8, 0 }, { -6, 6, 74, -30 }) },
	{ t = 1, pose = inAir({
		Body = body(-6, 6, 0, 0, -0.05, -0.1), Waist = turn(-8), Head = turn(0),
		LeftShoulder = limb(-1, 14, -20), LeftElbow = turn(34), RightShoulder = limb(1, 6, -22), RightElbow = turn(34) },
		{ 24, 4, 34, -6 }, { 12, 6, 44, -14 }) },
}
-- END KEYS

define("Hit1", JAB, nil, { "Left" })
define("Hit2", CROSS, nil, { "Right" })
define("Hit3", HOOK, nil, { "Left" })
define("Hit4", BODY, nil, { "Right" })
define("Hit5", PALM, nil, { "Left" })
define("PalmPush", PALMS, nil, { "Left", "Right" })
define("DashPunch", LUNGE, 0.66, { "Right" }) -- it stands in its long step until the fist has landed

define("uppercut", RISING, 0.66, { "Right" })
define("slam", SMASH)
define("downslam", SPIKE)
define("meteor", AXE)
local BIG: { [string]: boolean } = { uppercut = true, slam = true, downslam = true, meteor = true }

-- The big hits by the names the server gives them. False: not one of them.
function FightMoves.Big(model: Model, move: string, seconds: number): boolean
	return BIG[move] == true and BodyPose.Play(model, move, seconds)
end

-- step 1 to 5; seconds until it lands
function FightMoves.Play(model: Model, step: number, seconds: number)
	BodyPose.Play(model, "Hit" .. math.clamp(step, 1, COUNT), seconds)
end

function FightMoves.Push(model: Model, seconds: number)
	BodyPose.Play(model, "PalmPush", seconds)
end

function FightMoves.Dash(model: Model, seconds: number)
	BodyPose.Play(model, "DashPunch", seconds)
end

-- The attack was stopped. Other poses (a jump) stay.
function FightMoves.Stop(model: Model?)
	local now = BodyPose.Playing(model)
	if now and names[now] then
		BodyPose.Stop(model, 0.2)
	end
end

return FightMoves
