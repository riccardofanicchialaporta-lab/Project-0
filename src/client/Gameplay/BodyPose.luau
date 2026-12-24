--!strict
-- Our own poses, made in code (D-104): the arms of a jump, the tuck of a double jump, the fight
-- moves. Looks only, on this screen only. No animation ids, so they also work in a live server.
-- A pose is laid over whatever animation plays; joints it does not name keep the animation.
--   BodyPose.Define(name, clip)          BodyPose.Play(model, name, seconds?)
--   BodyPose.Stop(model, fade?, name?)   BodyPose.Playing(model)   BodyPose.Slow(model, seconds, factor)
--
-- How it stays smooth:
--   * Between the keys every joint follows a curve that keeps its speed (no stop at each key).
--   * Play and Stop never blend two poses. The body goes on from where it is, at the speed it has,
--     and what is left of the old movement dies out (`fadeIn` / `fadeOut`).
--   * Feet that stand are worked out backwards from the floor: the hips sink as much as the legs bend.
--
-- A clip: { seconds, keys = { { t = 0..1, pose = { [name] = CFrame } } } } and, if wanted:
--   hold      stay in the last key until Stop
--   fadeIn    seconds the old movement takes to die out (with `land`: a share of the time to the hit)
--   fadeOut   seconds back to the animation
--   land      0..1, the moment of the hit. Then `seconds` in Play is the time until the hit, and
--   after     the seconds the rest takes: at full speed on from the hit, then slower and slower
--   whip      above 1: the way to the hit starts slowly and ends fast (1.4: a fist that cracks)
--   lag       { [name] = share }: this joint comes that much later (minus: earlier) than the keys say
--   plant     0..1: up to this moment the legs are the pose's even while the body goes fast (a dash)
-- Names in a pose: the R15 joints (Waist, Neck, LeftShoulder ... RightAnkle), never "Root", and
--   Body      turn and shift of the whole body, at the hips. MoveLooks draws it for players
--             (BodyPose.Body); on a dummy this module does. Studs are for legs of 2 studs.
--   Head      where the head looks, seen from the whole character; the neck is worked out
--   LeftFoot, RightFoot   a foot on (or over) the floor: how far it is from where it stands, and its
--             turn. The leg is worked out. While the character really walks, it walks on instead.
--             A leg whose key names the Hip instead is free (a kick), also while walking.
-- A CFrame here is the joint's Transform. Shoulder / hip: X + = forward and up. Elbow: X + = bent.
-- Knee: X - = bent. Z + = the limb swings to the body's right (out, for a right limb).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

export type Pose = { [string]: CFrame }
export type Key = { t: number, pose: Pose }
export type Clip = {
	seconds: number,
	keys: { Key },
	hold: boolean?,
	fadeIn: number?,
	fadeOut: number?,
	land: number?,
	after: number?,
	whip: number?,
	lag: { [string]: number }?,
	plant: number?,
}
-- One joint's curve: keys, and for every stretch three small turns (a, b, c) that follow each other.
type Curve = {
	count: number,
	t: { number },
	rot: { CFrame },
	pos: { Vector3 },
	a: { Vector3 },
	b: { Vector3 },
	c: { Vector3 },
	slope: { Vector3 },
}
type Curves = { [string]: Curve }
type Made = { clip: Clip, curves: Curves, stand: Curves } -- stand: 1 = foot on the floor, 0 = free leg
-- One moving thing: where it was in the last two frames, where its goal was, and what is left of
-- the movement before the last Play or Stop.
type Track = {
	out1: CFrame, -- last frame
	out0: CFrame, -- the one before
	goal1: CFrame,
	goal0: CFrame,
	on: boolean,
	turn: Vector3,
	turnSpeed: Vector3,
	shift: Vector3,
	shiftSpeed: Vector3,
}
type Joint = { joint: any, ofLeg: boolean, base: CFrame, wrote: CFrame?, track: Track }
type Leg = {
	side: string,
	hip: Joint,
	knee: Joint,
	ankle: Joint,
	hip0: CFrame, -- where the joints sit on their parts
	hip1: CFrame,
	knee0: CFrame,
	knee1: CFrame,
	ankle0: CFrame,
	ankle1: CFrame,
	upper: number, -- lengths
	lower: number,
	sole: Vector3, -- the middle of the sole when standing, from the root part
	high: number, -- ankle over the sole
	toe: number, -- sole middle to the toes; a raised heel turns over them
	foot: Track,
	pole: Track, -- which way the knee points
	stand: number,
	goalFoot: CFrame,
	goalPole: Vector3,
}
type Live = {
	name: string,
	made: Made,
	seconds: number,
	after: number,
	clock: number, -- the pose's own time
	clock1: number, -- ... one frame ago
	seen: number,
	span: number, -- real seconds between the last two frames
	stopping: boolean,
	fresh: boolean, -- no pose was on before this one
	begin: boolean, -- a Play or Stop waits to be worked in
	from: number,
	fade: number,
	lastDt: number, -- the last two frames, in the time the fading runs in
	slowAt: number,
	slowSeconds: number,
	slowFactor: number,
	joints: { [string]: Joint },
	legs: { Leg },
	scale: number, -- legs / 2 studs
	trunk: BasePart?,
	rootJoint: any, -- the joint between the root part and the hips
	root0: CFrame,
	root1: CFrame,
	lean: CFrame, -- what that joint does without the pose
	mine: boolean, -- a dummy: the whole-body turn is drawn here
	rootBase: CFrame?,
	rootWrote: CFrame?,
	bodyTrack: Track,
	body: CFrame?, -- the whole body's turn right now
	chest1: CFrame,
	chest0: CFrame,
	pelvis1: CFrame,
	pelvis0: CFrame,
	moving: number, -- 0 stands, 1 walks
	movedFor: number,
	walk: number, -- how much the hips stay over walking feet
	floor: number, -- see BodyPose.Floor
	aloft: boolean,
	raise: number, -- the hips are lifted this much, so that legs between a pose and a walk stay out of the floor
	grip: number, -- how much the hips sink for the feet ...
	sunk: number, -- ... in studs, last frame
	sinkLeft: number, -- what is left of that from the pose before
}

local BodyPose = {}

local WALKS = 7 -- studs per second that count as walking ...
local WALKS_AFTER = 0.16 -- ... when they last this long (the little lunge of a hit is shorter)
local STRETCH = 0.985 -- a standing leg is never straighter than this
local STRAIGHT = 0.999998 -- (a knee needs a little room to be worked out)
local SLACK = 0.04 -- the last bit of a leg's length, where it straightens softly
local MAX_SPEED = 28 -- radians per second that can be carried over into the next pose
local MAX_NECK = math.rad(85)
local IDENTITY = CFrame.identity
local ZERO = Vector3.zero
local NONE: Curves = {}

local clips: { [string]: Made } = {}
local live: { [Model]: Live } = {}
local between: ((number) -> ())? = nil
local before: ((number) -> ())? = nil
local afterAll: (() -> ())? = nil
local floors: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local adopted: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local busy = false -- between the upper bodies and the legs: Play and Stop wait
local waiting: { () -> () } = {}

----------------------------------------------------------------------------------------------
-- Small maths
----------------------------------------------------------------------------------------------
local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end

-- A turn as one arrow (its axis, as long as the angle) and back.
local function arrow(turn: CFrame): Vector3
	local axis, angle = turn:ToAxisAngle()
	if angle ~= angle or math.abs(angle) < 1e-6 then
		return ZERO
	elseif angle > math.pi then
		angle -= 2 * math.pi
	end
	return axis * angle
end

local function turned(v: Vector3): CFrame
	local angle = v.Magnitude
	return if angle < 1e-6 then IDENTITY else CFrame.fromAxisAngle(v / angle, angle)
end

-- Speed at a key between two stretches: none at a turning point (so nothing shoots past it), else
-- the middle of both, but never so much that the curve would swing over.
local function bend(x: number, y: number): number
	if x * y <= 0 then
		return 0
	end
	local size = math.min(3 * math.min(math.abs(x), math.abs(y)), (math.abs(x) + math.abs(y)) / 2)
	return if x > 0 then size else -size
end

local function bends(x: Vector3, y: Vector3): Vector3
	return Vector3.new(bend(x.X, y.X), bend(x.Y, y.Y), bend(x.Z, y.Z))
end

local function limited(v: Vector3, max: number): Vector3
	local size = v.Magnitude
	return if size > max then v * (max / size) else v
end

----------------------------------------------------------------------------------------------
-- Curves
----------------------------------------------------------------------------------------------
local function makeCurve(times: { number }, values: { CFrame }): Curve
	local n = #times
	local rot: { CFrame }, pos: { Vector3 } = {}, {}
	for i, value in ipairs(values) do
		rot[i], pos[i] = value.Rotation, value.Position
	end
	local spin: { Vector3 }, move: { Vector3 } = {}, {} -- speed of each stretch
	for i = 1, n - 1 do
		local h = math.max(1e-3, times[i + 1] - times[i])
		spin[i] = arrow(rot[i]:Inverse() * rot[i + 1]) / h
		move[i] = (pos[i + 1] - pos[i]) / h
	end
	local at: { Vector3 }, slope: { Vector3 } = {}, {}
	for i = 1, n do
		local inside = i > 1 and i < n
		at[i] = if inside then bends(spin[i - 1], spin[i]) else ZERO
		slope[i] = if inside then bends(move[i - 1], move[i]) else ZERO
	end
	local a: { Vector3 }, b: { Vector3 }, c: { Vector3 } = {}, {}, {}
	for i = 1, n - 1 do
		local third = math.max(1e-3, times[i + 1] - times[i]) / 3
		a[i], c[i] = at[i] * third, at[i + 1] * third
		b[i] = arrow(turned(-a[i]) * rot[i]:Inverse() * rot[i + 1] * turned(-c[i]))
	end
	return { count = n, t = times, rot = rot, pos = pos, a = a, b = b, c = c, slope = slope }
end

local function sample(curve: Curve, t: number): CFrame
	local times, n = curve.t, curve.count
	if t <= times[1] then
		return curve.rot[1] + curve.pos[1]
	elseif t >= times[n] then
		return curve.rot[n] + curve.pos[n]
	end
	local i = 1
	while times[i + 1] <= t do
		i += 1
	end
	local h = math.max(1e-3, times[i + 1] - times[i])
	local u = (t - times[i]) / h
	local u2, u3, rest = u * u, u * u * u, 1 - u
	local there = 3 * u2 - 2 * u3
	local turn = curve.rot[i] * turned(curve.a[i] * (1 - rest * rest * rest)) * turned(curve.b[i] * there) * turned(curve.c[i] * u3)
	local at = curve.pos[i] * (1 - there)
		+ curve.pos[i + 1] * there
		+ curve.slope[i] * (h * (u3 - 2 * u2 + u))
		+ curve.slope[i + 1] * (h * (u3 - u2))
	return turn + at
end

local function compile(clip: Clip): Made
	local names: { [string]: boolean } = {}
	for _, key in ipairs(clip.keys) do
		for name in pairs(key.pose) do
			names[name] = true
		end
	end
	local lag: { [string]: number } = clip.lag or {}
	local curves: Curves = {}
	for name in pairs(names) do
		local times: { number }, values: { CFrame } = {}, {}
		for _, key in ipairs(clip.keys) do
			local value = key.pose[name]
			if value then
				table.insert(times, key.t + (lag[name] or 0))
				table.insert(values, value)
			end
		end
		curves[name] = makeCurve(times, values)
	end
	local stand: Curves = {}
	for _, side in ipairs({ "Left", "Right" }) do
		if names[side .. "Foot"] then
			local times: { number }, values: { CFrame } = {}, {}
			for _, key in ipairs(clip.keys) do
				local on, free = key.pose[side .. "Foot"] ~= nil, key.pose[side .. "Hip"] ~= nil
				if on or free then
					table.insert(times, key.t)
					table.insert(values, CFrame.new(if on then 1 else 0, 0, 0))
				end
			end
			stand[side] = makeCurve(times, values)
		end
	end
	return { clip = clip, curves = curves, stand = stand }
end

-- The share of the clip that has passed at `clock` seconds. With `land`: steady up to the hit, then
-- on at the same speed and slower and slower, so nothing stops at the hit.
local function share(entry: Live, clock: number): number
	local land = entry.made.clip.land
	if not land then
		return clock / entry.seconds
	end
	local whip = entry.made.clip.whip or 1
	if clock <= entry.seconds then
		local u = clock / entry.seconds
		return land * (if u > 0 and whip ~= 1 then u ^ whip else u)
	end
	local s = math.min((clock - entry.seconds) / entry.after, 1)
	local speed = math.min(3, whip * land / entry.seconds * entry.after / (1 - land))
	return land + (1 - land) * (speed * (s * s * s - 2 * s * s + s) + s * s * (3 - 2 * s))
end

----------------------------------------------------------------------------------------------
-- Tracks: going on from the old movement
----------------------------------------------------------------------------------------------
local function newTrack(at: CFrame): Track
	return { out1 = at, out0 = at, goal1 = at, goal0 = at, on = false, turn = ZERO, turnSpeed = ZERO, shift = ZERO, shiftSpeed = ZERO }
end

-- What is left of the old movement, measured from the new goal, a moment ago (0) and now (1).
local function carry(track: Track, goal1: CFrame, goal0: CFrame, dt: number)
	local turn = arrow(goal1.Rotation:Inverse() * track.out1.Rotation)
	local before = arrow(goal0.Rotation:Inverse() * track.out0.Rotation)
	-- near half a turn the arrow can point the other way round for the same turn
	if turn:Dot(before) < 0 and turn.Magnitude > 2 then
		before -= before.Unit * 2 * math.pi
	end
	track.turn = turn
	track.turnSpeed = limited((turn - before) / dt, MAX_SPEED)
	track.shift = track.out1.Position - goal1.Position
	track.shiftSpeed = limited((track.shift - (track.out0.Position - goal0.Position)) / dt, 60)
	track.on = true
end

-- The goal plus what is left. It starts with the old place and speed and ends at zero, with no
-- speed, after exactly `fade` seconds, at any frame rate.
local function settle(track: Track, goal: CFrame, passed: number, fade: number): CFrame
	if not track.on then
		return goal
	end
	local s = math.max(passed / fade, 0)
	if s >= 1 then
		track.on = false
		return goal
	end
	local s3 = s * s * s
	local place = 1 - s3 * (10 - 15 * s + 6 * s * s)
	local speed = fade * (s - s3 * (6 - 8 * s + 3 * s * s))
	local at = goal.Position + track.shift * place + track.shiftSpeed * speed
	return goal.Rotation * turned(track.turn * place + track.turnSpeed * speed) + at
end

local function remember(track: Track, out: CFrame, goal: CFrame)
	track.out0, track.out1 = track.out1, out
	track.goal0, track.goal1 = track.goal1, goal
end

----------------------------------------------------------------------------------------------
-- The rig
----------------------------------------------------------------------------------------------
local function isJoint(child: Instance): boolean
	return child:IsA("Motor6D") or child:IsA("AnimationConstraint")
end

-- Where a joint sits on its first and on its second part.
local function seats(joint: any): (CFrame, CFrame)
	if joint:IsA("Motor6D") then
		return joint.C0, joint.C1
	end
	local a, b = joint.Attachment0, joint.Attachment1
	return if a then a.CFrame else IDENTITY, if b then b.CFrame else IDENTITY
end

local function findJoints(model: Model): { [string]: Joint }
	local found: { [string]: Joint } = {}
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") then
			for _, child in ipairs(part:GetChildren()) do
				local name = child.Name
				if name ~= "Root" and isJoint(child) then
					local now: CFrame = (child :: any).Transform
					local ofLeg = string.find(name, "Hip") or string.find(name, "Knee") or string.find(name, "Ankle")
					found[name] = { joint = child, ofLeg = ofLeg ~= nil, base = now, track = newTrack(now) }
				end
			end
		end
	end
	return found
end

local function findRoot(model: Model): any
	local lower = model:FindFirstChild("LowerTorso")
	for _, child in ipairs(if lower then lower:GetChildren() else {}) do
		if child.Name == "Root" and isJoint(child) then
			return child
		end
	end
	return nil
end

local function findLeg(model: Model, side: string, joints: { [string]: Joint }, root0: CFrame, root1: CFrame): Leg?
	local hip, knee, ankle = joints[side .. "Hip"], joints[side .. "Knee"], joints[side .. "Ankle"]
	local foot = model:FindFirstChild(side .. "Foot")
	if not hip or not knee or not ankle or not foot or not foot:IsA("BasePart") then
		return nil
	end
	local hip0, hip1 = seats(hip.joint)
	local knee0, knee1 = seats(knee.joint)
	local ankle0, ankle1 = seats(ankle.joint)
	local high = foot.Size.Y / 2 + ankle1.Position.Y
	local stands = root0 * root1:Inverse() * hip0 * hip1:Inverse() * knee0 * knee1:Inverse() * ankle0
	return {
		side = side, hip = hip, knee = knee, ankle = ankle,
		hip0 = hip0, hip1 = hip1, knee0 = knee0, knee1 = knee1, ankle0 = ankle0, ankle1 = ankle1,
		upper = math.max(0.05, (knee0.Position - hip1.Position).Magnitude),
		lower = math.max(0.05, (ankle0.Position - knee1.Position).Magnitude),
		sole = stands.Position - Vector3.new(0, high, 0),
		high = high,
		toe = foot.Size.Z * 0.48,
		foot = newTrack(IDENTITY),
		pole = newTrack(IDENTITY),
		stand = 0,
		goalFoot = IDENTITY,
		goalPole = -Vector3.zAxis,
	}
end

-- Joint turns of a leg -> the foot (place of the ankle, turn of the foot) and which way the knee points.
local function footOf(leg: Leg, pelvis: CFrame, hip: CFrame, knee: CFrame, ankle: CFrame): (CFrame, Vector3)
	local upper = pelvis * leg.hip0 * hip * leg.hip1:Inverse()
	local at = upper * leg.knee0 * knee * leg.knee1:Inverse() * leg.ankle0 * ankle
	return at * leg.ankle1.Rotation:Inverse(), upper.LookVector
end

-- A foot of a pose (studs from where it stands, turn, heel up) -> place of the ankle, turn of the foot.
local function footGoal(leg: Leg, value: CFrame, scale: number): (CFrame, Vector3)
	local ahead = Vector3.yAxis:Cross(value.RightVector) -- the turn without the raised heel
	local ball = leg.sole + value.Position * scale + ahead * leg.toe
	return value.Rotation + (ball + value.Rotation * Vector3.new(0, leg.high, leg.toe)), ahead
end

-- The foot as it is drawn -> the foot as it was asked for, before the soft straightening of solveLeg.
-- (Without this, the straightening would count twice at every Play and Stop, and the knee would jump.)
local function askedFoot(leg: Leg, pelvis: CFrame, foot: CFrame, slack: number): CFrame
	local hip = (pelvis * leg.hip0).Position
	local down = foot.Position - hip
	local far, longest = down.Magnitude, (leg.upper + leg.lower) * STRAIGHT
	local soft = longest * slack
	if soft <= 1e-4 or far <= longest - soft then
		return foot
	end
	local asked = longest - soft - soft * math.log(math.max((longest - far) / soft, 0.02))
	return foot.Rotation + (hip + down * (asked / far))
end

-- The foot -> the three joint turns: hip and knee make a triangle in the plane the knee points in.
-- slack: a foot out of reach straightens the leg softly (a leg that snaps straight looks like a jerk).
local function solveLeg(leg: Leg, pelvis: CFrame, foot: CFrame, pole: Vector3, slack: number): (CFrame, CFrame, CFrame)
	local hip = (pelvis * leg.hip0).Position
	local down = foot.Position - hip
	local a, b = leg.upper, leg.lower
	local far, longest = down.Magnitude, (a + b) * STRAIGHT
	local soft = longest * slack
	if soft > 1e-4 and far > longest - soft then
		far = longest - soft * math.exp((longest - soft - far) / soft)
	end
	far = math.clamp(far, math.abs(a - b) + 0.05, longest)
	local way = if down.Magnitude > 1e-3 then down.Unit else -Vector3.yAxis
	local front = pole - way * pole:Dot(way)
	if front.Magnitude < 1e-3 then
		front = pelvis.LookVector - way * pelvis.LookVector:Dot(way)
	end
	front = front.Unit
	local cos = math.clamp((a * a + far * far - b * b) / (2 * a * far), -1, 1)
	local knee = way * (a * cos) + front * (a * math.sqrt(1 - cos * cos)) -- from the hip
	local side = front:Cross(-way).Unit
	local upper = CFrame.fromMatrix(ZERO, side, -knee.Unit)
	local lower = CFrame.fromMatrix(ZERO, side, (knee - way * far).Unit)
	return leg.hip0.Rotation:Inverse() * pelvis.Rotation:Inverse() * upper * leg.hip1.Rotation,
		leg.knee0.Rotation:Inverse() * upper:Inverse() * lower * leg.knee1.Rotation,
		leg.ankle0.Rotation:Inverse() * lower:Inverse() * foot.Rotation * leg.ankle1.Rotation
end

----------------------------------------------------------------------------------------------
-- One frame. First the upper body and the turn of the whole body, then (when that is drawn) the legs.
----------------------------------------------------------------------------------------------
local function write(j: Joint, out: CFrame)
	if j.joint.Parent then
		j.joint.Transform = out
		j.wrote = out
	end
end

local function release(entry: Live)
	local r = entry.rootJoint
	if entry.mine and r and r.Parent and entry.rootBase then
		r.Transform = entry.rootBase
	end
	for _, j in pairs(entry.joints) do
		local joint = j.joint
		if joint.Parent and j.wrote and joint.Transform:FuzzyEq(j.wrote, 1e-3) then
			joint.Transform = j.base
		end
	end
end

-- How fast the pose's own time runs: slower for a moment after Slow, with soft edges.
local function rate(entry: Live, now: number): number
	local s = (now - entry.slowAt) / entry.slowSeconds
	if s <= 0 or s >= 1 then
		return 1
	end
	return 1 - (1 - entry.slowFactor) * smooth(math.min(1, math.min(s, 1 - s) / 0.3))
end

-- Really walking, not the short lunge of a hit. Goes over softly.
local function watchWalking(entry: Live, dt: number)
	local trunk = entry.trunk
	local fast = false
	if trunk then
		local v = trunk.AssemblyLinearVelocity
		fast = v.X * v.X + v.Z * v.Z > WALKS * WALKS
		if fast then
			local lunge = trunk:FindFirstChild("LungeDrive")
			fast = not (lunge and lunge:IsA("LinearVelocity") and lunge.Enabled)
		end
	end
	local plant = entry.made.clip.plant
	if plant and not entry.stopping then
		fast = fast and share(entry, entry.clock) >= plant
		if fast then
			entry.movedFor = math.max(entry.movedFor, WALKS_AFTER) -- it was fast all along: walk on at once
		end
	end
	entry.movedFor = if fast then math.min(entry.movedFor + dt, 1) else 0
	local goal = if entry.movedFor >= WALKS_AFTER then 1 else 0
	entry.moving = if entry.fresh then goal else entry.moving + (goal - entry.moving) * (1 - math.exp(-26 * dt))
end

-- A joint (or the whole body): its goal at this moment and what is left of the old movement.
local function follow(entry: Live, track: Track, curve: Curve?, base: CFrame, t: number): CFrame
	if entry.begin then
		local goal1, goal0 = track.goal1, track.goal0
		if curve then
			goal1 = sample(curve, share(entry, entry.from))
			goal0 = sample(curve, share(entry, entry.from - entry.lastDt))
		end
		carry(track, goal1, goal0, entry.lastDt)
	end
	return settle(track, if curve then sample(curve, t) else base, entry.clock - entry.from, entry.fade)
end

-- The neck gives way softly before it is at its end.
local function headGoal(chest: CFrame, look: CFrame): CFrame
	local way = arrow(chest:Inverse() * look.Rotation)
	local angle, free = way.Magnitude, MAX_NECK * 0.7
	if angle > free then
		local rest = MAX_NECK - free
		way *= (free + rest * (1 - math.exp((free - angle) / rest))) / angle
	end
	return turned(way)
end

-- Where this leg's foot should be now.
local function aimFoot(entry: Live, leg: Leg, curve: Curve?, lean: CFrame, t: number)
	local goal, pole: Vector3
	if curve then
		goal, pole = footGoal(leg, sample(curve, t), entry.scale)
		goal += Vector3.new(0, entry.floor, 0)
	else
		goal, pole = footOf(leg, lean, leg.hip.base, leg.knee.base, leg.ankle.base)
	end
	if entry.begin then
		local h, k, a = leg.hip.track, leg.knee.track, leg.ankle.track
		local was1, pole1 = footOf(leg, entry.pelvis1, h.out1, k.out1, a.out1)
		local was0, pole0 = footOf(leg, entry.pelvis0, h.out0, k.out0, a.out0)
		local slack = SLACK * smooth(entry.grip)
		leg.foot.out1, leg.foot.out0 = askedFoot(leg, entry.pelvis1, was1, slack), askedFoot(leg, entry.pelvis0, was0, slack)
		leg.pole.out1, leg.pole.out0 = CFrame.new(pole1), CFrame.new(pole0)
		local goal1, goal0 = goal, goal
		local ahead1, ahead0 = pole, pole
		if curve then
			goal1, ahead1 = footGoal(leg, sample(curve, share(entry, entry.from)), entry.scale)
			goal0, ahead0 = footGoal(leg, sample(curve, share(entry, entry.from - entry.lastDt)), entry.scale)
		else
			goal1, ahead1 = footOf(leg, lean, h.goal1, k.goal1, a.goal1)
			goal0, ahead0 = footOf(leg, lean, h.goal0, k.goal0, a.goal0)
		end
		carry(leg.foot, goal1, goal0, entry.lastDt)
		carry(leg.pole, CFrame.new(ahead1), CFrame.new(ahead0), entry.lastDt)
	end
	local passed = entry.clock - entry.from
	leg.goalFoot = settle(leg.foot, goal, passed, entry.fade)
	leg.goalPole = settle(leg.pole, CFrame.new(pole), passed, entry.fade).Position
end

local function upperBody(model: Model, entry: Live, now: number, frame: number): boolean -- false: finished
	if not model.Parent or model:GetAttribute("Ragdoll") == true then
		return false
	end
	local dt = math.max(now - entry.seen, 0)
	entry.clock1 = entry.clock
	entry.clock += dt * rate(entry, now - dt / 2)
	entry.seen, entry.span = now, dt
	local clip = entry.made.clip
	local ends = if clip.land then entry.seconds + entry.after else entry.seconds
	if not entry.stopping and not entry.begin and not clip.hold and entry.clock >= ends then
		entry.stopping, entry.begin, entry.from = true, true, entry.clock1
		entry.fade = math.max(0.02, clip.fadeOut or 0.15)
	end
	if entry.stopping and not entry.begin and entry.clock - entry.from >= entry.fade then
		return false
	end
	watchWalking(entry, dt)

	local joints = entry.joints
	for _, j in pairs(joints) do
		-- the animation writes the joint every frame; if nothing did, go on from our own start
		if j.joint.Parent then
			local current: CFrame = j.joint.Transform
			local wrote = j.wrote
			if not (wrote and current:FuzzyEq(wrote, 1e-3)) then
				j.base = current
			end
		end
		if entry.fresh then -- the track was filled in Play, a frame ago: that gives the speed
			remember(j.track, j.base, j.base)
		end
	end
	if entry.fresh then
		entry.from = entry.clock
		entry.lastDt = math.max(frame, 1e-3)
		entry.pelvis0, entry.pelvis1 = entry.pelvis1, entry.root0 * entry.lean * entry.root1:Inverse()
	end
	if entry.begin and not entry.stopping then
		entry.fade = math.max(0.02, entry.fade - entry.from) -- over at the same moment, whenever it began
	end

	local curves = if entry.stopping then NONE else entry.made.curves
	local t = share(entry, entry.clock)
	local passed = entry.clock - entry.from

	-- the whole body, the waist, then the head that keeps looking
	local body = follow(entry, entry.bodyTrack, curves.Body, IDENTITY, t)
	remember(entry.bodyTrack, body, IDENTITY)
	local waist = joints.Waist
	local bent = IDENTITY
	if waist then
		bent = follow(entry, waist.track, curves.Waist, waist.base, t)
		remember(waist.track, bent, waist.base)
	end
	local chest = body.Rotation * bent.Rotation
	local neck = joints.Neck
	if neck then
		local look = curves.Head
		local out: CFrame
		if look then
			if entry.begin then
				carry(
					neck.track,
					headGoal(entry.chest1, sample(look, share(entry, entry.from))),
					headGoal(entry.chest0, sample(look, share(entry, entry.from - entry.lastDt))),
					entry.lastDt
				)
			end
			out = settle(neck.track, headGoal(chest, sample(look, t)), passed, entry.fade)
		else
			out = follow(entry, neck.track, curves.Neck, neck.base, t)
		end
		if look or curves.Neck or neck.track.on then
			write(neck, out)
		end
		remember(neck.track, out, neck.base)
	end
	entry.chest0, entry.chest1 = entry.chest1, chest

	-- arms and hands
	for name, j in pairs(joints) do
		if j ~= waist and j ~= neck and not j.ofLeg then
			local curve = curves[name]
			local out = follow(entry, j.track, curve, j.base, t)
			if curve or j.track.on then
				write(j, out)
			end
			remember(j.track, out, j.base)
		end
	end

	-- where the feet go
	local floor = floors[model] or 0
	entry.aloft, entry.floor = floor < 0, math.max(0, floor)
	local lean = entry.root0 * entry.lean * entry.root1:Inverse()
	local standing = if #entry.legs > 0 then 1 else 0
	-- in the middle of a flip there is no floor to stand on
	local upright = math.clamp((entry.lean.UpVector.Y - 0.7) / 0.2, 0, 1)
	for _, leg in ipairs(entry.legs) do
		local stand = entry.made.stand[leg.side]
		if not entry.stopping then
			leg.stand = if stand then math.clamp(sample(stand, t).Position.X, 0, 1) * upright else 0
		elseif entry.begin then
			leg.stand = if leg.stand >= 0.5 then 1 else 0
		end
		standing = math.min(standing, leg.stand)
		local curve = curves[leg.side .. "Foot"]
		if curve or leg.stand > 0 then
			aimFoot(entry, leg, curve, lean, t)
		end
	end

	-- While walking the hips stay over the walking feet, and the waist does the turning.
	local goal = entry.moving * standing
	local walk = if entry.fresh then goal else entry.walk + (goal - entry.walk) * (1 - math.exp(-60 * dt))
	entry.walk = walk
	local hips = IDENTITY:Lerp(body.Rotation, 1 - 0.7 * walk)
	if waist and (curves.Waist or waist.track.on or walk > 0.001) then
		write(waist, hips:Inverse() * chest)
	end
	local move = body.Position * entry.scale
	move = Vector3.new(move.X * (1 - walk), if move.Y < 0 then move.Y * (1 - walk) else move.Y, move.Z * (1 - walk))
	local shown = hips + move
	-- lower the hips until the standing legs can reach the floor
	entry.grip = math.clamp(entry.grip + (if entry.stopping then -dt else dt) / 0.14, 0, 1)
	local sink = 0
	local pelvis = entry.root0 * entry.lean * shown * entry.root1:Inverse()
	-- legs that walk were set for hips without this pose: they must not be pushed into the floor by it
	if entry.moving > 0.01 then
		local right, now2 = math.huge, math.huge
		for _, leg in ipairs(entry.legs) do
			right = math.min(right, (footOf(leg, lean, leg.hip.base, leg.knee.base, leg.ankle.base)).Position.Y)
			now2 = math.min(now2, (footOf(leg, pelvis, leg.hip.base, leg.knee.base, leg.ankle.base)).Position.Y)
		end
		if right > now2 then
			shown += Vector3.new(0, (right - now2) * entry.moving, 0)
			pelvis = entry.root0 * entry.lean * shown * entry.root1:Inverse()
		end
	end
	local soft = 0.04 * entry.scale -- no hard edge where it starts
	for _, leg in ipairs(entry.legs) do
		if leg.stand > 0 then
			local hip, foot = (pelvis * leg.hip0).Position, leg.goalFoot.Position
			local reach = (leg.upper + leg.lower) * STRETCH
			local across = Vector3.new(hip.X - foot.X, 0, hip.Z - foot.Z).Magnitude
			local over = hip.Y - foot.Y - math.sqrt(math.max(reach * reach - across * across, 0.04))
			over = if over > soft then over elseif over < -soft then 0 else (over + soft) * (over + soft) / (4 * soft)
			sink = math.max(sink, over * leg.stand)
		end
	end
	sink *= smooth(entry.grip) * (1 - walk)
	if entry.begin then -- feet that take hold of the floor only now must not pull the hips down at once
		entry.sinkLeft = entry.sunk - sink
	end
	sink += entry.sinkLeft * (1 - smooth(math.clamp(passed / entry.fade, 0, 1)))
	entry.sunk = sink
	entry.body = shown - Vector3.new(0, sink - entry.raise, 0)

	local r = entry.rootJoint
	if entry.mine and r and r.Parent then
		local current: CFrame = r.Transform
		local base = if entry.rootWrote and entry.rootBase and current:FuzzyEq(entry.rootWrote, 1e-3) then entry.rootBase else current
		local out = base * (entry.body :: CFrame)
		r.Transform = out
		entry.rootBase, entry.rootWrote = base, out
	end
	return true
end

local function lowerBody(entry: Live)
	local t = share(entry, entry.clock)
	local curves = if entry.stopping then NONE else entry.made.curves
	local r = entry.rootJoint
	local drawn: CFrame = if r and r.Parent then r.Transform else IDENTITY
	entry.lean = drawn * (entry.body or IDENTITY):Inverse()
	local pelvis = entry.root0 * drawn * entry.root1:Inverse()
	-- how much the legs are the animation's: walking, or at the end of the way back to it (the feet
	-- are there first, so they do not dip into the floor)
	local back = if entry.stopping then smooth(math.clamp(((entry.clock - entry.from) / entry.fade - 0.7) / 0.3, 0, 1)) else 0
	local theirs = 1 - (1 - entry.moving) * (1 - back)
	for _, leg in ipairs(entry.legs) do
		local hip, knee, ankle = leg.hip, leg.knee, leg.ankle
		local hipCurve, kneeCurve, ankleCurve = curves[leg.side .. "Hip"], curves[leg.side .. "Knee"], curves[leg.side .. "Ankle"]
		local h = follow(entry, hip.track, hipCurve, hip.base, t)
		local k = follow(entry, knee.track, kneeCurve, knee.base, t)
		local a = follow(entry, ankle.track, ankleCurve, ankle.base, t)
		local stand = leg.stand
		if stand > 0 then
			local h2, k2, a2 = solveLeg(leg, pelvis, leg.goalFoot, leg.goalPole, SLACK * smooth(entry.grip))
			-- (without a curve of their own h, k and a are the animation's, softly reached)
			h2 = h2:Lerp(if hipCurve then hip.base else h, theirs)
			k2 = k2:Lerp(if kneeCurve then knee.base else k, theirs)
			a2 = a2:Lerp(if ankleCurve then ankle.base else a, theirs)
			h, k, a = h:Lerp(h2, stand), k:Lerp(k2, stand), a:Lerp(a2, stand)
		end
		if stand > 0 or hipCurve or hip.track.on then
			write(hip, h)
		end
		if stand > 0 or kneeCurve or knee.track.on then
			write(knee, k)
		end
		if stand > 0 or ankleCurve or ankle.track.on then
			write(ankle, a)
		end
		remember(hip.track, h, hip.base)
		remember(knee.track, k, knee.base)
		remember(ankle.track, a, ankle.base)
	end
	-- how deep the lowest sole is: made good on the next frame
	local deep = -1
	if not entry.aloft and entry.lean.UpVector.Y > 0.8 then
		for _, leg in ipairs(entry.legs) do
			local foot = footOf(leg, pelvis, leg.hip.track.out1, leg.knee.track.out1, leg.ankle.track.out1)
			local ahead = -leg.ankle1.Position.Z -- the sole reaches further on one side of the ankle
			local reach = if foot.LookVector.Y < 0 then leg.toe - ahead else leg.toe + ahead
			local low = foot.Position.Y - foot.UpVector.Y * leg.high - math.abs(foot.LookVector.Y) * reach
			deep = math.max(deep, leg.sole.Y + entry.floor - low)
		end
	end
	entry.raise = math.clamp(entry.raise + math.clamp(deep, -0.12, 1) * 0.8, 0, 1.2)
	entry.pelvis0, entry.pelvis1 = entry.pelvis1, pelvis
	entry.begin, entry.fresh = false, false
	entry.lastDt = math.max(entry.clock - entry.clock1, 1e-3)
end

----------------------------------------------------------------------------------------------
-- For the others
----------------------------------------------------------------------------------------------
function BodyPose.Define(name: string, clip: Clip)
	clips[name] = compile(clip)
end

local function newEntry(model: Model, name: string, made: Made, now: number): Live?
	local joints = findJoints(model)
	if not next(joints) then
		return nil
	end
	local root = findRoot(model)
	local root0, root1 = IDENTITY, IDENTITY
	local legs: { Leg } = {}
	if root then
		root0, root1 = seats(root)
		for _, side in ipairs({ "Left", "Right" }) do
			local leg = findLeg(model, side, joints, root0, root1)
			if leg then
				table.insert(legs, leg)
			end
		end
	end
	local lean: CFrame = if root then root.Transform else IDENTITY
	local pelvis = root0 * lean * root1:Inverse()
	local chest = if joints.Waist then joints.Waist.base.Rotation else IDENTITY
	local trunk = model:FindFirstChild("HumanoidRootPart")
	local body = if trunk and trunk:IsA("BasePart") then trunk else nil
	local v = if body then body.AssemblyLinearVelocity else ZERO
	local first = legs[1]
	return {
		name = name, made = made, seconds = 1, after = 0,
		clock = 0, clock1 = 0, seen = now, span = 1 / 60, stopping = false, fresh = true, begin = true, from = 0, fade = 0.1, lastDt = 1 / 60,
		slowAt = -1, slowSeconds = 0.01, slowFactor = 1,
		joints = joints, legs = legs,
		scale = if first then (first.upper + first.lower + first.high) / 2 else 1,
		trunk = body, rootJoint = root, root0 = root0, root1 = root1, lean = lean,
		mine = Players:GetPlayerFromCharacter(model) == nil and not adopted[model], rootBase = nil, rootWrote = nil,
		bodyTrack = newTrack(IDENTITY), body = nil,
		chest1 = chest, chest0 = chest, pelvis1 = pelvis, pelvis0 = pelvis,
		moving = 0, movedFor = if Vector3.new(v.X, 0, v.Z).Magnitude > WALKS then 1 else 0, -- already walking
		walk = 0, floor = 0, aloft = false, raise = 0, grip = 0, sunk = 0, sinkLeft = 0,
	}
end

function BodyPose.Play(model: Model?, name: string, seconds: number?): boolean
	local made = clips[name]
	if not model or not made or not model.Parent or model:GetAttribute("Ragdoll") == true then
		return false
	end
	local entry = live[model]
	if entry and busy then
		table.insert(waiting, function()
			BodyPose.Play(model, name, seconds)
		end)
		return true
	end
	local clip, now = made.clip, os.clock()
	if not entry then
		local new = newEntry(model, name, made, now)
		if not new then
			return false
		end
		entry = new
		live[model] = new
	elseif entry.fresh then
		entry.clock, entry.seen = 0, now
	else
		-- the body was last drawn a moment before now: its own time starts there, below zero
		entry.clock = entry.seen - now
		entry.from = entry.clock
		entry.lastDt = math.max(entry.span, 1e-3)
	end
	local land = clip.land
	local length = math.max(0.05, seconds or clip.seconds)
	entry.name, entry.made, entry.seconds = name, made, length
	-- `after` is cut short when the hit is very quick: the body could not go on at that speed for so long
	entry.after = if land then math.max(0.05, math.min(clip.after or 0.4, 3 * (1 - land) * length / land)) else 0
	entry.fade = (clip.fadeIn or 0.08) * (if land then length else 1)
	entry.stopping, entry.begin = false, true
	entry.slowAt, entry.slowSeconds = -1, 0.01
	return true
end

-- name given: only if that pose is the one playing.
function BodyPose.Stop(model: Model?, fade: number?, name: string?)
	local entry = model and live[model]
	if not entry or entry.stopping or (name ~= nil and entry.name ~= name) then
		return
	elseif busy then
		table.insert(waiting, function()
			BodyPose.Stop(model, fade, name)
		end)
		return
	end
	if not entry.begin then -- (begin: a Play of this same frame; its start and speed stay right)
		entry.from = entry.clock
	end
	entry.stopping, entry.begin = true, true
	entry.fade = math.max(0.02, fade or entry.made.clip.fadeOut or 0.15)
end

-- A hit pause: for `seconds` of real time the pose runs at `factor` of its speed (0.15: nearly
-- still), softly in and out. The next Play is not slowed.
function BodyPose.Slow(model: Model?, seconds: number, factor: number)
	local entry = model and live[model]
	if entry and seconds > 0 then
		entry.slowAt, entry.slowSeconds = os.clock(), seconds
		entry.slowFactor = math.clamp(factor, 0, 1)
	end
end

-- How the whole body is turned by the pose right now (nil: not at all).
function BodyPose.Body(model: Model): CFrame?
	local entry = live[model]
	return if entry then entry.body else nil
end

-- Whether the feet are free to walk: no pose is on, or this body really walks under it (and is not just
-- pushed or carried forward by a hit).
function BodyPose.Walks(model: Model): boolean
	local entry = live[model]
	return entry == nil or entry.movedFor >= WALKS_AFTER or (entry.stopping and entry.moving > 0.5)
end

-- The name of the pose that is on (nil while fading out).
function BodyPose.Playing(model: Model?): string?
	local entry = model and live[model]
	return if entry and not entry.stopping then entry.name else nil
end

-- For MoveLooks: called every frame when the upper bodies are done and before the legs, to draw
-- BodyPose.Body together with its own leans. The legs then start from the hips as they really are.
function BodyPose.Between(draw: (number) -> ())
	between = draw
end

-- ... and before everything (the walk, Gait, which the poses are laid over) and after everything.
function BodyPose.Around(first: (number) -> (), last: () -> ())
	before, afterAll = first, last
end

-- The body stands this much lower (studs) than it should: a hard landing presses it down for a moment.
-- The planted feet stay on the real floor.
-- aloft: in the air or upside down, no floor to keep the feet out of.
function BodyPose.Floor(model: Model, studs: number, aloft: boolean)
	floors[model] = if aloft then -1 elseif studs > 0.01 then studs else nil
end

-- MoveLooks draws the whole-body turn of this body too, like a player's (an Arena bot).
function BodyPose.Adopt(model: Model)
	adopted[model] = true
end

local function safely(run: ((number) -> ())?, dt: number)
	if run then
		local ok, problem = pcall(run, dt)
		if not ok then
			warn("[BodyPose] " .. tostring(problem))
		end
	end
end

RunService.PreSimulation:Connect(function(dt: number)
	local now = os.clock()
	safely(before, dt)
	for model, entry in pairs(live) do
		if not upperBody(model, entry, now, dt) then
			release(entry)
			live[model] = nil
		end
	end
	busy = true
	safely(between, dt)
	busy = false
	for _, entry in pairs(live) do
		if entry.body then -- (not one that was started this very moment)
			lowerBody(entry)
		end
	end
	safely(afterAll :: any, dt)
	if #waiting > 0 then
		local now2 = waiting
		waiting = {}
		for _, run in ipairs(now2) do
			run()
		end
	end
end)

return BodyPose
