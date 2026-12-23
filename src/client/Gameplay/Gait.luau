--!strict
-- Walking and running, made in code (user: the walk of a battleground game). Looks only, for every
-- body on this screen: worked out from how fast it really moves, so nothing goes over the network.
--   * One stride takes about 0.7 s. The body leans far forward, dips on every step and rises between
--     them, rolls from foot to foot; the knees come up high; the arms swing wide across the chest.
--   * The foot on the floor never sinks or floats: the hips are set so that its sole touches.
--   * Starting, the body throws itself forward; stopping, it leans back; turning, it banks and looks in.
--   * Standing, it breathes and looks about a little. Blocking, both forearms are up before the face.
--   * Sideways the hips turn the way you go and the chest keeps looking ahead; backwards the steps run
--     backwards.
-- MoveLooks calls Step before the poses (BodyPose lays them on top) and Whole when the hips are drawn.
-- A CFrame here is a joint's Transform (see BodyPose). Phase 0 of a leg: its foot touches down.
local Gait = {}

export type Rig = { joints: { [string]: any }, upper: number, lower: number, high: number, toe: number, heel: number, hip: Vector3, stand: number, seed: number, madeAt: number }
export type State = {
	rig: Rig?,
	phase: number,
	on: number, -- 0: the normal animation, 1: this walk
	arms: number, -- the same for the upper body (0 while a block or an attack clip moves it)
	still: number, -- 1: our own standing instead of the animation's
	guard: number, -- 1: the arms are up to block
	jolt: number, -- a hit on the guard, dying out
	run: number, -- 0 walk, 1 run
	back: number, -- 1: steps run backwards
	way: number, -- how far the hips turn toward the way it goes
	pitch: number,
	roll: number,
	slow: Vector3, -- the speed a moment ago
	look: number, -- the head looks into the turn
	whole: CFrame, -- turn and shift of the hips, without the leans
	was: { [string]: CFrame }, -- what the animation gave each joint ...
	left: { [string]: CFrame }, -- ... and what stood there at the end of the frame
}
export type Move = {
	velocity: Vector3, -- flat, in the body's own space
	turn: number, -- radians per second, plus: to the left
	on: boolean, -- feet on the floor and free to walk
	arms: boolean,
	still: boolean, -- may stand our way
	guard: boolean,
	jolt: boolean, -- the guard was hit since the last frame
	lean: boolean, -- false: stunned, down, sitting
	bank: boolean,
	looks: any, -- Config.Movement.looks
	full: number, -- Config.Movement.sprintSpeed
}

local TAU = 2 * math.pi
local MIN_SPEED, FULL_WALK = 1.5, 6 -- studs per second: where the walk comes in
local ID = CFrame.identity
local rad, sin, cos, clamp, exp = math.rad, math.sin, math.cos, math.clamp, math.exp

-- One leg over a stride. Hip and foot are degrees against the floor (plus: forward, toes up), the
-- knee is how far it bends.
local TIMES = { 0, 0.095, 0.19, 0.3, 0.46, 0.62, 0.77, 0.9 }
local RUN = {
	hip = { 36, 14, -30, -36, 2, 54, 74, 56 },
	knee = { 16, 36, 9, 58, 112, 112, 84, 36 },
	foot = { 5, 0, -40, -88, -96, -56, -16, 10 },
}
local WALK = {
	hip = { 25, 15, 4, -10, -26, -2, 24, 30 },
	knee = { 5, 14, 11, 8, 24, 62, 48, 14 },
	foot = { 12, 0, 0, -3, -38, -52, -14, 14 },
}
local STANCE_RUN, STANCE_WALK = 0.19, 0.5 -- the share of a stride a foot is on the floor

-- A smooth closed curve through the keys.
type Loop = { at: { number }, slope: { number } }
local function loop(at: { number }): Loop
	local n, slope = #at, {}
	for i = 1, n do
		local a, b = if i == 1 then n else i - 1, i % n + 1
		local before = TIMES[i] - TIMES[a] + (if i == 1 then 1 else 0)
		local after = TIMES[b] - TIMES[i] + (if i == n then 1 else 0)
		slope[i] = (at[b] - at[a]) / (before + after)
	end
	return { at = at, slope = slope }
end
local LOOPS = { hip = { loop(RUN.hip), loop(WALK.hip) }, knee = { loop(RUN.knee), loop(WALK.knee) }, foot = { loop(RUN.foot), loop(WALK.foot) } }

local function read(l: Loop, i: number, h: number, u: number): number
	local j = i % #TIMES + 1
	local u2 = u * u
	local u3 = u2 * u
	return l.at[i] * (2 * u3 - 3 * u2 + 1) + l.slope[i] * h * (u3 - 2 * u2 + u) + l.at[j] * (3 * u2 - 2 * u3) + l.slope[j] * h * (u3 - u2)
end

-- hip, knee, foot in radians
local function legAt(phase: number, run: number, size: number): (number, number, number)
	local t = phase % 1
	local i = #TIMES
	while TIMES[i] > t do
		i -= 1
	end
	local h = (if i == #TIMES then 1 else TIMES[i + 1]) - TIMES[i]
	local u = (t - TIMES[i]) / h
	local function mix(pair: { Loop }): number
		local w = read(pair[2], i, h, u)
		return rad(w + (read(pair[1], i, h, u) - w) * run) * size
	end
	return mix(LOOPS.hip), math.max(0, mix(LOOPS.knee)), mix(LOOPS.foot)
end

-- How far under the hip the lowest point of the sole is.
local function depth(rig: Rig, hip: number, knee: number, foot: number): number
	return cos(hip) * rig.upper + cos(hip - knee) * rig.lower + cos(foot) * rig.high + (if foot < 0 then -sin(foot) * rig.toe else sin(foot) * rig.heel)
end

local function smooth(t: number): number
	t = clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function Gait.New(): State
	return { rig = nil, phase = 0, on = 0, arms = 0, still = 0, guard = 0, jolt = 0, run = 0, back = 0, way = 0, pitch = 0, roll = 0, slow = Vector3.zero, look = 0, whole = ID, was = {}, left = {} }
end

local NAMES = { "Waist", "Neck", "LeftShoulder", "RightShoulder", "LeftElbow", "RightElbow", "LeftWrist", "RightWrist", "LeftHip", "RightHip", "LeftKnee", "RightKnee", "LeftAnkle", "RightAnkle" }
local LEGS: { [string]: boolean } = { LeftHip = true, RightHip = true, LeftKnee = true, RightKnee = true, LeftAnkle = true, RightAnkle = true }

local function seat(joint: any, second: boolean): Vector3
	if joint:IsA("Motor6D") then
		return (if second then joint.C1 else joint.C0).Position
	end
	local a = if second then joint.Attachment1 else joint.Attachment0
	return if a then a.Position else Vector3.zero
end

local function rigOf(model: Model): Rig?
	local joints: { [string]: any } = {}
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") then
			for _, child in ipairs(part:GetChildren()) do
				if child:IsA("Motor6D") or child:IsA("AnimationConstraint") then
					joints[child.Name] = child
				end
			end
		end
	end
	for _, name in ipairs(NAMES) do
		if not joints[name] then
			return nil
		end
	end
	local foot = model:FindFirstChild("RightFoot")
	if not joints.Root or not foot or not foot:IsA("BasePart") then
		return nil
	end
	local upper = (seat(joints.RightKnee, false) - seat(joints.RightHip, true)).Magnitude
	local lower = (seat(joints.RightAnkle, false) - seat(joints.RightKnee, true)).Magnitude
	local high = foot.Size.Y / 2 + seat(joints.RightAnkle, true).Y
	-- the ankle often sits closer to the heel: how far the sole goes on in front of it and behind it
	local ahead = seat(joints.RightAnkle, true).Z
	local hip = seat(joints.RightHip, false) - seat(joints.Root, true)
	return { joints = joints, upper = upper, lower = lower, high = high, toe = math.max(0, foot.Size.Z * 0.47 + ahead), heel = math.max(0, foot.Size.Z * 0.47 - ahead), hip = hip, stand = upper + lower + high, seed = #model:GetFullName() * 1.7 % 20, madeAt = os.clock() }
end

function Gait.Step(model: Model, s: State, m: Move, dt: number)
	local v = m.velocity
	local speed = v.Magnitude
	local looks = m.looks

	-- the leans of the whole body
	s.slow += (v - s.slow) * (1 - exp(-7 * dt))
	local gain = v - s.slow -- how much faster it got just now
	local goalPitch, goalRoll, goalLook = 0, 0, 0
	if m.lean then
		local ahead = clamp(-v.Z / m.full, -0.6, 1.2)
		local side = clamp(v.X / m.full, -1.2, 1.2)
		local max = if m.bank then rad(looks.bankDegrees) else 0
		-- (soon at its full lean: a walk leans nearly as much as a run)
		local far = if ahead > 0 then 1 - (1 - math.min(ahead, 1)) ^ 2.2 else ahead * 0.8
		goalPitch = -rad(looks.leanDegrees) * far + rad(clamp(gain.Z * 0.8, -10, 20))
		goalRoll = -rad(looks.leanDegrees) * 0.5 * side + clamp(m.turn * looks.bankPerTurn, -max, max) * clamp(speed / m.full, 0, 1) - rad(clamp(gain.X * 0.4, -8, 8))
		goalLook = clamp(m.turn * 0.07, -0.4, 0.4)
	end
	local ease = 1 - exp(-looks.leanEase * dt)
	s.pitch += (goalPitch - s.pitch) * ease
	s.roll += (goalRoll - s.roll) * ease
	s.look += (goalLook - s.look) * ease

	local goal = if m.on then smooth((speed - MIN_SPEED) / (FULL_WALK - MIN_SPEED)) else 0
	if goal > 0 and s.on < 0.02 then
		s.phase = if v.X < -math.abs(v.Z) then 0.4 else 0.9 -- a first step with the foot on that side
	end
	s.on += (goal - s.on) * (1 - exp(-(if goal > s.on then 16 else 11) * dt))
	s.arms += ((if m.arms then 1 else 0) - s.arms) * (1 - exp(-16 * dt))
	s.still += ((if m.still then 1 else 0) - s.still) * (1 - exp(-9 * dt))
	s.guard += ((if m.guard then 1 else 0) - s.guard) * (1 - exp(-(if m.guard then 30 else 14) * dt))
	s.jolt = if m.jolt then 1 else s.jolt * exp(-9 * dt)
	if s.on < 0.004 and goal == 0 then
		s.on = 0
	end
	if s.on == 0 and s.still < 0.004 and s.guard < 0.004 then
		s.whole = ID
		return
	end
	local rig = s.rig
	if not rig or os.clock() - rig.madeAt > 3 or not rig.joints.RightHip.Parent then
		rig = rigOf(model)
		s.rig = rig
	end
	if not rig then
		s.on, s.still, s.guard = 0, 0, 0
		s.whole = ID
		return
	end

	-- which way the steps go, seen from the body
	if speed > MIN_SPEED and goal > 0 then
		local angle = math.atan2(-v.X, -v.Z) -- plus: to the left
		local backwards = math.abs(angle) > (if s.back > 0.5 then rad(80) else rad(100))
		if backwards then
			angle -= math.sign(angle) * math.pi
		end
		s.back += ((if backwards then 1 else 0) - s.back) * (1 - exp(-14 * dt))
		s.way += (clamp(angle, -rad(78), rad(78)) - s.way) * (1 - exp(-13 * dt))
		s.run += (smooth((speed - 7) / 11) - s.run) * (1 - exp(-10 * dt))
	end
	local seconds = if speed < 12 then 1.02 - 0.02 * speed elseif speed < 24 then 0.78 - 0.08 * (speed - 12) / 12 else math.max(0.52, 0.7 - 0.0095 * (speed - 24))
	s.phase = (s.phase + dt / seconds * (if s.back > 0.5 then -1 else 1)) % 1
	local run, on, phase = s.run, s.on, s.phase
	local size = 1 - 0.32 * s.back -- shorter steps backwards
	local sideways = math.abs(sin(s.way))
	size *= 1 - 0.18 * sideways

	-- the legs; phase is the right one's, the left one is half a stride away
	local hipR, kneeR, footR = legAt(phase, run, size)
	local hipL, kneeL, footL = legAt(phase + 0.5, run, size)
	local stance = STANCE_WALK + (STANCE_RUN - STANCE_WALK) * run
	-- in a stance the sole of that foot touches; in between the body flies in a small arc
	local half = (phase % 0.5)
	local down: number
	if half <= stance then
		down = depth(rig, legAt(half, run, size))
		if run < 1 then -- both feet down: the lower one counts
			local other = depth(rig, legAt(half + 0.5, run, size))
			down += math.max(0, other - down) * (1 - run)
		end
	else
		local u = (half - stance) / (0.5 - stance)
		local from, to = depth(rig, legAt(stance, run, size)), depth(rig, legAt(0, run, size))
		down = from + (to - from) * u + 4 * u * (1 - u) * 0.32 * run * size * rig.stand / 2
	end

	-- hips and chest turn against each other
	local swing = cos(TAU * (phase - 0.28)) -- 1: the right leg is far behind, the right arm far ahead
	local arm = cos(TAU * (phase - 0.3) - 0.3 * sin(TAU * (phase - 0.3)))
	local step = cos(TAU * (phase - 0.09)) -- 1: the weight is on the right foot
	local nod = cos(2 * TAU * (phase - 0.12)) -- 1: the weight has just come down
	local big = (0.45 + 0.55 * run) * size
	local hips = CFrame.Angles(0, 0, rad(3.5) * step * big) * CFrame.Angles(0, s.way * 0.62 - rad(10) * swing * big, 0)
	local shift = Vector3.new(0.09 * step * big, down - rig.stand, -0.12 * run * (1 - 2 * s.back))
	local tilt = CFrame.Angles(s.pitch, 0, s.roll)
	local pelvis = tilt * ID:Lerp(hips, on)
	-- the body banks over its feet, not over its hips; the hip over the standing foot counts
	local overR = (pelvis * Vector3.new(rig.hip.X, rig.hip.Y, 0)).Y - rig.hip.Y
	local overL = (pelvis * Vector3.new(-rig.hip.X, rig.hip.Y, 0)).Y - rig.hip.Y
	local onRight = smooth(step * 1.5 + 0.5)
	shift -= Vector3.new(sin(s.roll) * rig.stand * 0.35, (1 - cos(s.roll * 0.7)) * rig.stand + overL + (overR - overL) * onRight, 0)
	local unpelvis = pelvis:Inverse()

	local out: { [string]: CFrame } = {}
	local plane = CFrame.Angles(0, 0, s.roll * 0.7) * CFrame.Angles(0, s.way, 0)
	local flat = CFrame.Angles(0, s.way * 0.8, 0)
	local function leg(side: string, sign: number, hip: number, knee: number, foot: number)
		local thigh = plane * CFrame.Angles(0, 0, sign * rad(2.5)) * CFrame.Angles(hip, 0, 0)
		local shin = thigh * CFrame.Angles(-knee, 0, 0)
		out[side .. "Hip"] = unpelvis * thigh
		out[side .. "Knee"] = CFrame.Angles(-knee, 0, 0)
		out[side .. "Ankle"] = shin:Inverse() * flat * CFrame.Angles(foot, 0, 0)
	end
	leg("Right", 1, hipR, kneeR, footR)
	leg("Left", -1, hipL, kneeL, footL)

	local lean = s.pitch - rad(9 * run + 3 * nod * run + 3) * (1 - 1.5 * s.back)
	local chest = CFrame.Angles(lean, 0, s.roll * 0.7 - rad(4.5) * step * big) * CFrame.Angles(0, s.way * 0.16 + rad(23) * swing * big, 0)
	out.Waist = unpelvis * chest
	local head = CFrame.Angles(lean * 0.22 - rad(2) * nod * run, s.look + s.way * 0.1 + rad(3) * swing * big, s.roll * 0.35)
	out.Neck = chest:Inverse() * head
	local function reach(side: string, sign: number, a: number)
		-- a: 1 the hand is up in front of the other half of the chest, -1 the elbow is far behind
		local up = if a > 0 then 8 + 70 * a else 8 + 66 * a
		local upWalk = 3 + 27 * a
		local across = 20 + 18 * a
		local bent = 86 + (if a > 0 then 24 else 4) * a
		local bentWalk = 20 + 14 * a
		out[side .. "Shoulder"] = CFrame.Angles(0, 0, rad(sign * (5 + 5 * run))) * CFrame.Angles(0, rad(sign * (across * run + 8 * (1 - run))), 0) * CFrame.Angles(rad(upWalk + (up - upWalk) * run) * size, 0, 0)
		out[side .. "Elbow"] = CFrame.Angles(rad(bentWalk + (bent - bentWalk) * run), 0, 0)
		out[side .. "Wrist"] = CFrame.Angles(rad(-6 * a * run), 0, 0)
	end
	reach("Right", 1, arm)
	reach("Left", -1, -arm)

	-- standing: a soft stance that breathes; lower behind a guard
	local rest: { [string]: CFrame } = {}
	local guard, jolt = s.guard, s.jolt * s.guard
	local clock = os.clock() + rig.seed
	local breath = sin(clock * TAU / 3.4)
	local bend = rad(9 + 24 * guard + 10 * jolt)
	for i = 1, 2 do
		local side, sign = if i == 1 then "Right" else "Left", if i == 1 then 1 else -1
		local ahead = rad(if i == 1 then -3 - 7 * guard else 3 + 7 * guard) -- one foot a little in front
		local thigh = CFrame.Angles(0, rad(-7) * sign, 0) * CFrame.Angles(0, 0, sign * rad(3.5 + 2 * guard)) * CFrame.Angles(bend * 0.5 + ahead, 0, 0)
		rest[side .. "Hip"] = unpelvis * thigh
		rest[side .. "Knee"] = CFrame.Angles(-bend, 0, 0)
		rest[side .. "Ankle"] = (thigh * CFrame.Angles(-bend, 0, 0)):Inverse() * CFrame.Angles(0, rad(-7) * sign, 0)
		rest[side .. "Shoulder"] = CFrame.Angles(0, 0, sign * rad(6 + 1.2 * breath)) * CFrame.Angles(rad(3 + 2 * breath), 0, 0)
		rest[side .. "Elbow"] = CFrame.Angles(rad(15 - 2 * breath), 0, 0)
		rest[side .. "Wrist"] = ID
	end
	rest.Waist = unpelvis * CFrame.Angles(s.pitch - rad(1.5 - 1.3 * breath), 0, s.roll)
	rest.Neck = CFrame.Angles(rad(1 - 1.4 * breath), rad(16) * math.noise(clock * 0.16, rig.seed), 0)
	local restDown = depth(rig, bend * 0.5 + rad(3), bend, 0) - rig.stand

	-- the guard: the forearms close before the chin, the head behind them; a hit drives them back
	local shield: { [string]: CFrame } = {
		RightShoulder = CFrame.Angles(0, rad(31), 0) * CFrame.Angles(rad(70 - 14 * jolt), 0, 0),
		LeftShoulder = CFrame.Angles(0, rad(-25), 0) * CFrame.Angles(rad(60 - 14 * jolt), 0, 0),
		RightElbow = CFrame.Angles(rad(100 + 16 * jolt), 0, 0),
		LeftElbow = CFrame.Angles(rad(112 + 14 * jolt), 0, 0),
		RightWrist = ID,
		LeftWrist = ID,
		Waist = unpelvis * CFrame.Angles(s.pitch - rad(9 - 20 * jolt), rad(8), s.roll),
		Neck = CFrame.Angles(rad(3 - 12 * jolt), rad(-8), 0),
	}

	local arms, up = on * smooth(s.arms), smooth(s.arms)
	for _, name in ipairs(NAMES) do
		local joint = rig.joints[name]
		if joint.Parent then
			-- (an animation that did not move this frame left our own numbers there)
			local now: CFrame = joint.Transform
			local left = s.left[name]
			local was = if left and s.was[name] and now:FuzzyEq(left, 1e-3) then s.was[name] else now
			s.was[name] = was
			local leg = LEGS[name]
			local drawn = was:Lerp(rest[name], if leg then s.still else s.still * up):Lerp(out[name], if leg then on else arms)
			if guard > 0.004 and not leg then
				drawn = drawn:Lerp(shield[name], guard * up)
			end
			out[name] = drawn
			joint.Transform = drawn
		end
	end
	-- half this walk, half the animation (starting, stopping): that must not sink into the floor either
	local lift = shift.Y * on + restDown * s.still * (1 - on)
	if on < 0.98 then
		for _, side in ipairs({ "Right", "Left" }) do
			local hipAt = pelvis * Vector3.new(if side == "Right" then rig.hip.X else -rig.hip.X, rig.hip.Y, 0)
			local thigh = pelvis * out[side .. "Hip"].Rotation
			local shin = thigh * out[side .. "Knee"].Rotation
			local sole = shin * out[side .. "Ankle"].Rotation
			local under = -hipAt.Y + rig.hip.Y + thigh.UpVector.Y * rig.upper + shin.UpVector.Y * rig.lower + sole.UpVector.Y * rig.high + (if sole.LookVector.Y < 0 then -sole.LookVector.Y * rig.toe else sole.LookVector.Y * rig.heel)
			lift = math.max(lift, under - rig.stand)
		end
	end
	s.whole = ID:Lerp(hips, on) + Vector3.new(shift.X * on, lift, shift.Z * on + 0.25 * jolt)
end

-- At the very end of the frame, when the poses are on too.
function Gait.Done(s: State)
	local rig = s.rig
	if not rig or (s.on == 0 and s.still < 0.004 and s.guard < 0.004) then
		return
	end
	for _, name in ipairs(NAMES) do
		local joint = rig.joints[name]
		if joint.Parent then
			s.left[name] = joint.Transform
		end
	end
end

-- The hips: what the animation wants -> how they are drawn, before a pose is added.
function Gait.Whole(s: State, base: CFrame, up: number): CFrame
	return CFrame.new(0, up, 0) * base:Lerp(ID, math.max(s.on, s.still)) * (CFrame.Angles(s.pitch, 0, s.roll) * s.whole.Rotation + s.whole.Position)
end

return Gait
