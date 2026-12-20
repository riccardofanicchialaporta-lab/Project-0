--!strict
-- Our own poses, made in code (D-104): the arms of a jump, the tuck of a double jump, the palm push
-- of the last hit. Looks only, on this screen only. No animation ids, so they also work in a live
-- server. A pose is laid over whatever animation plays; joints it does not name keep the animation.
--   BodyPose.Define(name, { seconds, hold?, fadeIn?, fadeOut?, keys = { { t = 0..1, pose = { [joint] = CFrame } } } })
--   BodyPose.Play(model, name, seconds?)     BodyPose.Stop(model, fade?)     BodyPose.Playing(model)
-- Joint names are the R15 ones (Waist, Neck, LeftShoulder ... RightAnkle). Never "Root": the turns
-- and leans of the whole body belong to MoveLooks.
-- A CFrame here is the joint's Transform. Shoulder / hip: X + = forward and up. Elbow: X + = bent.
-- Knee: X - = bent. Z + = the limb swings to the body's right (out, for a right limb).
local RunService = game:GetService("RunService")

export type Key = { t: number, pose: { [string]: CFrame } }
export type Clip = { seconds: number, hold: boolean?, fadeIn: number?, fadeOut: number?, keys: { Key } }
type Joint = { joint: any, base: CFrame?, wrote: CFrame?, from: CFrame?, last: CFrame? }
type Live = {
	name: string,
	clip: Clip,
	startedAt: number,
	seconds: number,
	stopAt: number?, -- fading out since
	fadeOut: number,
	joints: { [string]: Joint },
}

local BodyPose = {}

local clips: { [string]: Clip } = {}
local live: { [Model]: Live } = {}

local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end

local function findJoints(model: Model): { [string]: Joint }
	local found: { [string]: Joint } = {}
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") then
			for _, child in ipairs(part:GetChildren()) do
				if child.Name ~= "Root" and (child:IsA("Motor6D") or child:IsA("AnimationConstraint")) then
					found[child.Name] = { joint = child }
				end
			end
		end
	end
	return found
end

-- The pose of one joint at share t of the clip, or nil when no key names it.
local function sample(clip: Clip, name: string, t: number): CFrame?
	local before: Key? = nil
	for _, key in ipairs(clip.keys) do
		local pose = key.pose[name]
		if pose then
			if key.t >= t then
				local b = before
				if not b then
					return pose
				end
				local share = (t - b.t) / math.max(1e-3, key.t - b.t)
				return b.pose[name]:Lerp(pose, smooth(share))
			end
			before = key
		end
	end
	return if before then before.pose[name] else nil
end

local function release(entry: Live)
	for _, j in pairs(entry.joints) do
		local joint = j.joint
		if joint.Parent and j.base and j.wrote and joint.Transform:FuzzyEq(j.wrote, 1e-3) then
			joint.Transform = j.base
		end
	end
end

local function step(model: Model, entry: Live, now: number): boolean -- false: finished
	if not model.Parent or model:GetAttribute("Ragdoll") == true then
		return false
	end
	local clip = entry.clip
	local t = (now - entry.startedAt) / entry.seconds
	if t >= 1 and not clip.hold and not entry.stopAt then
		entry.stopAt = now
	end
	local weight = 1
	local stopAt = entry.stopAt
	if stopAt then
		weight = 1 - (now - stopAt) / entry.fadeOut
		if weight <= 0 then
			return false
		end
	end
	local arrive = math.clamp((now - entry.startedAt) / (clip.fadeIn or 0.08), 0, 1)
	for name, j in pairs(entry.joints) do
		local joint = j.joint
		local pose = sample(clip, name, math.clamp(t, 0, 1))
		local from = j.from
		if joint.Parent and (pose or from) then
			-- the animation writes the joint every frame; if nothing did, go on from our own start
			local current: CFrame = joint.Transform
			local wrote = j.wrote
			local base = if wrote and j.base and current:FuzzyEq(wrote, 1e-3) then j.base else current
			-- come from the pose before this one (or from the animation), go to this one
			local out = (from or base):Lerp(pose or base, smooth(arrive))
			if weight < 1 then
				out = base:Lerp(out, smooth(weight))
			end
			joint.Transform = out
			j.base, j.wrote, j.last = base, out, out
		end
	end
	return true
end

function BodyPose.Define(name: string, clip: Clip)
	clips[name] = clip
end

function BodyPose.Play(model: Model?, name: string, seconds: number?): boolean
	local clip = clips[name]
	if not model or not clip or not model.Parent or model:GetAttribute("Ragdoll") == true then
		return false
	end
	local old = live[model]
	local joints = if old then old.joints else findJoints(model)
	if not next(joints) then
		return false
	end
	for _, j in pairs(joints) do
		j.from = if old then j.last else nil
		j.last = nil
	end
	live[model] = {
		name = name,
		clip = clip,
		startedAt = os.clock(),
		seconds = math.max(0.05, seconds or clip.seconds),
		fadeOut = math.max(0.01, clip.fadeOut or 0.15),
		joints = joints,
	}
	return true
end

-- name given: only if that pose is the one playing.
function BodyPose.Stop(model: Model?, fade: number?, name: string?)
	local entry = model and live[model]
	if entry and not entry.stopAt and (name == nil or entry.name == name) then
		entry.stopAt = os.clock()
		entry.fadeOut = math.max(0.01, fade or entry.fadeOut)
	end
end

-- The name of the pose that is on (nil while fading out).
function BodyPose.Playing(model: Model?): string?
	local entry = model and live[model]
	return if entry and not entry.stopAt then entry.name else nil
end

RunService.PreSimulation:Connect(function()
	local now = os.clock()
	for model, entry in pairs(live) do
		if not step(model, entry, now) then
			release(entry)
			live[model] = nil
		end
	end
end)

return BodyPose
