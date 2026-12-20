--!strict
-- Camera feel of the fight (D-100): a kick in the direction of the hit with a spring back, a
-- small turning shake, a field of view punch and the slow K.O. push-in.
--
-- It is a layer ON TOP of Roblox's camera, never a camera of its own:
--   * after Roblox has placed the camera (priority Camera + 1) the offset is added;
--   * at the very start of the next frame the offset is taken off again, because Roblox's camera
--     script reads the old camera to find out where the player looks. So nothing drifts, and the
--     mouse, shift lock and the walking direction never notice it.
-- When everything has settled both steps are removed: no work at all between fights.
local RunService = game:GetService("RunService")

local CombatCamera = {}

local UNDO_STEP = "NightgardenFightCameraUndo"
local APPLY_STEP = "NightgardenFightCameraApply"

local STIFFNESS = 260 -- spring back of the kick and the field of view
local DAMPING = 22
local MAX_KICK = 1.1 -- studs
local MAX_TURN = math.rad(2.4) -- shake at full trauma
local MAX_ROLL = math.rad(2)
local TRAUMA_DECAY = 2.4 -- per second
local NOISE_SPEED = 22
local MAX_FOV = 9 -- degrees, either way

local enabled = true
local bound = false
local trauma = 0
local clock = 0 -- for the noise; runs only while bound
local kick = Vector3.zero -- world space
local kickVelocity = Vector3.zero
local fov = 0
local fovVelocity = 0
local push: { startedAt: number, seconds: number, degrees: number }? = nil

-- What was written on the last frame, to take it off again.
local wroteCamera: Camera? = nil
local wroteCFrame = CFrame.identity
local cleanCFrame = CFrame.identity
local wroteFov = 70
local cleanFov = 70

local function near(a: CFrame, b: CFrame): boolean
	return (a.Position - b.Position).Magnitude < 0.01 and a.LookVector:Dot(b.LookVector) > 0.99999 and a.UpVector:Dot(b.UpVector) > 0.99999
end

local function undo()
	local camera = wroteCamera
	wroteCamera = nil
	if not camera or not camera.Parent then
		return
	end
	-- only if nobody else moved the camera since
	if near(camera.CFrame, wroteCFrame) then
		camera.CFrame = cleanCFrame
	end
	if math.abs(camera.FieldOfView - wroteFov) < 0.01 then
		camera.FieldOfView = cleanFov
	end
end

local function unbind()
	if bound then
		bound = false
		RunService:UnbindFromRenderStep(UNDO_STEP)
		RunService:UnbindFromRenderStep(APPLY_STEP)
	end
end

local function pushNow(now: number): number
	local p = push
	if not p then
		return 0
	end
	local t = (now - p.startedAt) / p.seconds
	if t >= 1 then
		push = nil
		return 0
	end
	-- in during the first third, then a slow settle
	local k = if t < 0.3 then 1 - (1 - t / 0.3) ^ 3 else 1 - ((t - 0.3) / 0.7) ^ 2 * (3 - 2 * (t - 0.3) / 0.7)
	return -p.degrees * k
end

local function apply(dt: number)
	dt = math.min(dt, 1 / 20)
	clock += dt
	trauma = math.max(0, trauma - TRAUMA_DECAY * dt)
	-- two half steps keep the spring calm on slow phones
	for _ = 1, 2 do
		local h = dt / 2
		kickVelocity += (kick * -STIFFNESS - kickVelocity * DAMPING) * h
		kick += kickVelocity * h
		fovVelocity += (fov * -STIFFNESS - fovVelocity * DAMPING) * h
		fov += fovVelocity * h
	end
	local pushed = pushNow(os.clock())

	local still = trauma <= 0 and push == nil and kick.Magnitude < 0.004 and kickVelocity.Magnitude < 0.05 and math.abs(fov) < 0.02 and math.abs(fovVelocity) < 0.3
	if still then
		kick, kickVelocity, fov, fovVelocity = Vector3.zero, Vector3.zero, 0, 0
		unbind()
		return
	end

	local camera = workspace.CurrentCamera
	if not camera or camera.CameraType ~= Enum.CameraType.Custom then
		return -- somebody else is showing something: stay out of it
	end
	local clean = camera.CFrame
	local amount = trauma * trauma
	local t = clock * NOISE_SPEED
	local turn = CFrame.Angles(
		math.noise(t, 1.3) * 2 * MAX_TURN * amount,
		math.noise(t, 7.7) * 2 * MAX_TURN * amount,
		math.noise(t, 13.1) * 2 * MAX_ROLL * amount
	)
	local base = camera.FieldOfView
	cleanCFrame, cleanFov = clean, base
	camera.CFrame = (clean + kick) * turn
	camera.FieldOfView = math.clamp(base + math.clamp(fov, -MAX_FOV, MAX_FOV) + pushed, 1, 120)
	wroteCFrame, wroteFov = camera.CFrame, camera.FieldOfView -- as Roblox stored them
	wroteCamera = camera
end

local function wake()
	if bound or not enabled then
		return
	end
	bound = true
	RunService:BindToRenderStep(UNDO_STEP, Enum.RenderPriority.First.Value, undo)
	RunService:BindToRenderStep(APPLY_STEP, Enum.RenderPriority.Camera.Value + 1, apply)
end

-- A short shove of the picture in a world direction.
function CombatCamera.Kick(direction: Vector3, studs: number)
	if not enabled or direction.Magnitude < 0.01 then
		return
	end
	-- the push starts as a shift at once and swings back, so it is felt on the same frame
	local wanted = kick + direction.Unit * math.min(studs, MAX_KICK)
	kick = if wanted.Magnitude > MAX_KICK then wanted.Unit * MAX_KICK else wanted
	wake()
end

-- amount 0..1; the strongest one wins, they do not pile up without end.
function CombatCamera.Shake(amount: number)
	if not enabled then
		return
	end
	trauma = math.min(1, math.max(trauma, amount) + math.min(trauma, amount) * 0.25)
	wake()
end

-- Plus = wider for a moment, minus = closer.
function CombatCamera.Fov(degrees: number)
	if not enabled then
		return
	end
	fov = math.clamp(fov + degrees, -MAX_FOV, MAX_FOV)
	wake()
end

-- The K.O.: slowly closer, then slowly back.
function CombatCamera.PushIn(degrees: number, seconds: number)
	if not enabled then
		return
	end
	push = { startedAt = os.clock(), seconds = math.max(seconds, 0.1), degrees = degrees }
	wake()
end

-- Stops everything at once and leaves the camera as Roblox placed it.
function CombatCamera.Reset()
	undo()
	unbind()
	trauma, fov, fovVelocity = 0, 0, 0
	kick, kickVelocity = Vector3.zero, Vector3.zero
	push = nil
end

function CombatCamera.SetEnabled(on: boolean)
	enabled = on
	if not on then
		CombatCamera.Reset()
	end
end

-- For tests: is a step running right now?
function CombatCamera.Busy(): boolean
	return bound
end

return CombatCamera
