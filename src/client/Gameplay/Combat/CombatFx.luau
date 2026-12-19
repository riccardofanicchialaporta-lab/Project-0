--!strict
-- Stage 13 combat effects on the player's device (COMBAT_DESIGN.md sections 4, 5.5 and 7).
-- Looks and sounds only: the server decides every hit and tells us with the CombatFx remote.
--   * your own wind-up shows at once (Fx.LocalWindup), before the server answers;
--   * every hit: a tiny pause (animations only, never input), a sound, a flash, a number;
--   * finishers get more of each; the camera shake is small and can be switched off;
--   * every attack by someone else shows its wind-up, with a screen-edge warning when the
--     attacker is off-screen.
-- PLACEHOLDER ART: glows, arcs and rings carry the right TIMING (0.2 s hit, 0.45 s Slam,
-- 0.7 s ultimate). Our own first animations (D-098) play through CharacterAnims; final
-- animations come in the art stage and must keep this timing.
-- Nothing here grows without limit: every effect comes from a small fixed pool, and the
-- per-frame step only runs while an arc or a shake is on screen.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

local Fx = {}

-- The player's own fighting animations (D-098); loaded lazily and optional.
local animsModule: any = nil
local function anims(): any
	if animsModule == nil then
		local module = script.Parent.Parent:FindFirstChild("CharacterAnims")
		local ok, loaded = pcall(function()
			return if module then require(module) :: any else nil
		end)
		animsModule = if ok and loaded then loaded else false
	end
	return if animsModule then animsModule else nil
end

export type Options = {
	onWarn: ((position: Vector3, seconds: number) -> ())?, -- an attack is coming from off-screen
	onFlash: ((color: Color3, strength: number) -> ())?, -- a short screen flash
	onEvent: ((name: string) -> ())?, -- "gotHit" | "hitLanded" | "blocked" | "downed" | "involved"
	petColor: ((petId: string) -> Color3?)?, -- the Battle Pet's colour (Config.Combat.pets)
	ultimateWindup: ((petId: string) -> number?)?, -- that pet's ultimate wind-up seconds
	moveName: ((id: string) -> string?)?, -- "AshStep" -> "Ash Step"
}

-- Wind-up seconds (COMBAT_DESIGN 4 and 5.3). Timing is gameplay: keep it in the art stage.
Fx.Timing = { strike = 0.2, finisher = 0.2, slam = 0.45, dash = 0.15, ultimate = 0.7 }

local MAX_DISTANCE = 160 -- studs from the camera; further effects are not drawn
local MOON = Color3.fromRGB(215, 230, 255) -- no fighting pet: plain moonlight
local STRAW = Color3.fromRGB(235, 205, 120) -- training dummies
local HURT = Color3.fromRGB(255, 110, 110)
local GOLD = Color3.fromRGB(255, 220, 110)
local GUARD = Color3.fromRGB(150, 200, 255)
local PET_COLORS: { [string]: Color3 } = {
	gravelhound = Color3.fromRGB(165, 185, 215),
	ashcrow = Color3.fromRGB(255, 140, 70),
}

-- Sounds that ship with Roblox (the files are in the Studio install). Placeholders until the audio pass.
local SOUNDS: { [string]: { id: string, speed: number, volume: number } } = {
	swing = { id = "rbxasset://sounds/action_jump.mp3", speed = 1.7, volume = 0.35 },
	charge = { id = "rbxasset://sounds/action_jump.mp3", speed = 0.8, volume = 0.5 },
	hit = { id = "rbxasset://sounds/action_jump_land.mp3", speed = 1.35, volume = 0.7 },
	finisher = { id = "rbxasset://sounds/impact_explosion_03.mp3", speed = 1.5, volume = 0.55 },
	block = { id = "rbxasset://sounds/volume_slider.ogg", speed = 0.7, volume = 0.9 },
	perfect = { id = "rbxasset://sounds/volume_slider.ogg", speed = 1.8, volume = 1 },
	guardBreak = { id = "rbxasset://sounds/impact_explosion_03.mp3", speed = 2.2, volume = 0.5 },
	knockdown = { id = "rbxasset://sounds/action_jump_land.mp3", speed = 0.7, volume = 0.8 },
	getup = { id = "rbxasset://sounds/action_get_up.mp3", speed = 1, volume = 0.5 },
	petMove = { id = "rbxasset://sounds/impact_water.mp3", speed = 1.6, volume = 0.5 },
	moonbond = { id = "rbxasset://sounds/impact_water.mp3", speed = 0.6, volume = 0.7 },
	ultimate = { id = "rbxasset://sounds/impact_explosion_03.mp3", speed = 0.7, volume = 0.8 },
	warn = { id = "rbxasset://sounds/volume_slider.ogg", speed = 1.2, volume = 0.7 },
}

local LIMBS: { [string]: { string } } = {
	rightHand = { "RightHand", "Right Arm" },
	leftHand = { "LeftHand", "Left Arm" },
	rightFoot = { "RightFoot", "Right Leg" },
	leftFoot = { "LeftFoot", "Left Leg" },
}
local COMBO_LIMBS = { "rightHand", "leftHand", "rightFoot", "rightHand" }

type Burst = { att: Attachment, emitter: ParticleEmitter }
type NumberSlot = { att: Attachment, gui: BillboardGui, label: TextLabel, stamp: number }
type RingSlot = { part: Part, stamp: number }
type FlashSlot = { highlight: Highlight, stamp: number }
type Blade = {
	part: Part,
	near: Attachment,
	far: Attachment,
	trail: Trail,
	root: BasePart?,
	startedAt: number,
	seconds: number,
	from: number,
	to: number,
	height: number,
	reach: number,
	vertical: boolean,
	active: boolean,
	stamp: number,
}
type SwingShape = { from: number, to: number, reach: number, length: number, height: number, seconds: number, vertical: boolean? }

local options: Options = {}
local shakeOn = true
local folder: Folder? = nil
local anchor: Part? = nil
local bursts: { Burst } = {}
local numbers: { NumberSlot } = {}
local rings: { RingSlot } = {}
local flashes: { FlashSlot } = {}
local blades: { Blade } = {}
local soundSlots: { [string]: { att: Attachment, sound: Sound } } = {}
local burstIndex, numberIndex, ringIndex, flashIndex, bladeIndex = 1, 1, 1, 1, 1
local otherSteps: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local loopConn: RBXScriptConnection? = nil
local frozenUntil = 0
local lastLocalWindup = -math.huge
local shakeHum: Humanoid? = nil
local shakeBase = Vector3.zero
local shakeAmp = 0
local shakeSeconds = 0.1
local shakeUntil = 0

----------------------------------------------------------------------------------------------
-- Small helpers
----------------------------------------------------------------------------------------------
local function modelOf(who: any): Model?
	if typeof(who) ~= "Instance" then
		return nil
	end
	if who:IsA("Player") then
		return who.Character
	elseif who:IsA("Model") then
		return who
	end
	return nil
end

local function rootOf(model: Model?): BasePart?
	if not model then
		return nil
	end
	local found: any = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if found and found:IsA("BasePart") then
		return found
	end
	return nil
end

local function limbOf(model: Model, key: string): BasePart?
	local names = LIMBS[key]
	if names then
		for _, name in ipairs(names) do
			local part = model:FindFirstChild(name)
			if part and part:IsA("BasePart") then
				return part
			end
		end
	end
	return rootOf(model)
end

-- The glow colour is the colour of the fighter's Battle Pet (player attribute "BattlePet").
local function colorFor(who: any): Color3
	if typeof(who) ~= "Instance" then
		return MOON
	end
	if who:IsA("Player") then
		local pet = who:GetAttribute("BattlePet")
		if type(pet) == "string" and pet ~= "" then
			local lookup = options.petColor
			local known = lookup and lookup(pet)
			if known then
				return known
			end
			local key = string.lower((string.gsub(pet, "[^%a]", "")))
			return PET_COLORS[key] or MOON
		end
		return MOON
	end
	return STRAW
end

local function isBad(v: Vector3): boolean
	return v.X ~= v.X or v.Y ~= v.Y or v.Z ~= v.Z
end

local function event(name: string)
	local handler = options.onEvent
	if handler then
		handler(name)
	end
end

----------------------------------------------------------------------------------------------
-- The fixed pools (made the first time an effect is needed)
----------------------------------------------------------------------------------------------
local function ensureWorld(): (Folder, Part)
	local f, a = folder, anchor
	if f and a and f.Parent and a.Parent then
		return f, a
	end
	local newFolder = Instance.new("Folder")
	newFolder.Name = "CombatFxLocal"
	local newAnchor = Instance.new("Part")
	newAnchor.Name = "Anchor"
	newAnchor.Anchored = true
	newAnchor.CanCollide = false
	newAnchor.CanQuery = false
	newAnchor.CanTouch = false
	newAnchor.Transparency = 1
	newAnchor.Size = Vector3.one
	newAnchor.CFrame = CFrame.new(0, 0, 0)
	newAnchor.Parent = newFolder

	bursts, numbers, rings, flashes, blades, soundSlots = {}, {}, {}, {}, {}, {}
	burstIndex, numberIndex, ringIndex, flashIndex, bladeIndex = 1, 1, 1, 1, 1

	for i = 1, 8 do
		local att = Instance.new("Attachment")
		att.Name = "Burst" .. i
		att.Parent = newAnchor
		local emitter = Instance.new("ParticleEmitter")
		emitter.Rate = 0
		emitter.Lifetime = NumberRange.new(0.2, 0.45)
		emitter.Speed = NumberRange.new(7, 12)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new(0.7, 0)
		emitter.Transparency = NumberSequence.new(0, 1)
		emitter.LightEmission = 1
		emitter.Drag = 3
		emitter.Parent = att
		table.insert(bursts, { att = att, emitter = emitter })
	end

	for i = 1, 10 do
		local att = Instance.new("Attachment")
		att.Name = "Number" .. i
		att.Parent = newAnchor
		local gui = Instance.new("BillboardGui")
		gui.Name = "Number" .. i
		gui.Size = UDim2.fromOffset(220, 50)
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.MaxDistance = MAX_DISTANCE
		gui.Adornee = att
		gui.Enabled = false
		gui.Parent = newAnchor
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBlack
		label.TextSize = 26
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.2
		label.Text = ""
		label.Parent = gui
		table.insert(numbers, { att = att, gui = gui, label = label, stamp = 0 })
	end

	for i = 1, 6 do
		local part = Instance.new("Part")
		part.Name = "Ring" .. i
		part.Shape = Enum.PartType.Cylinder
		part.Material = Enum.Material.Neon
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.new(0.15, 1, 1)
		part.Parent = newFolder
		table.insert(rings, { part = part, stamp = 0 })
	end

	for i = 1, 4 do
		local highlight = Instance.new("Highlight")
		highlight.Name = "Flash" .. i
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.OutlineTransparency = 1
		highlight.FillTransparency = 1
		highlight.Enabled = false
		highlight.Parent = newFolder
		table.insert(flashes, { highlight = highlight, stamp = 0 })
	end

	for i = 1, 6 do
		local part = Instance.new("Part")
		part.Name = "Arc" .. i
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.new(0.2, 0.2, 0.2)
		local near = Instance.new("Attachment")
		near.Name = "Near"
		near.Parent = part
		local far = Instance.new("Attachment")
		far.Name = "Far"
		far.Parent = part
		local trail = Instance.new("Trail")
		trail.Attachment0 = near
		trail.Attachment1 = far
		trail.Lifetime = 0.16
		trail.LightEmission = 0.9
		trail.FaceCamera = true
		trail.Transparency = NumberSequence.new(0.15, 1)
		trail.Enabled = false
		trail.Parent = part
		part.Parent = newFolder
		table.insert(blades, {
			part = part,
			near = near,
			far = far,
			trail = trail,
			root = nil,
			startedAt = 0,
			seconds = 0.2,
			from = 0,
			to = 0,
			height = 0,
			reach = 3,
			vertical = false,
			active = false,
			stamp = 0,
		})
	end

	newFolder.Parent = workspace
	folder, anchor = newFolder, newAnchor
	return newFolder, newAnchor
end

----------------------------------------------------------------------------------------------
-- The per-frame step: swing arcs and the camera shake. Runs only while one of them is active.
----------------------------------------------------------------------------------------------
local function placeBlade(b: Blade, t: number)
	local root = b.root
	if not root or not root.Parent then
		b.active = false
		return
	end
	local angle = b.from + (b.to - b.from) * t
	local turn = if b.vertical then CFrame.Angles(angle, 0, 0) else CFrame.Angles(0, angle, 0)
	b.part.CFrame = root.CFrame * CFrame.new(0, b.height, 0) * turn * CFrame.new(0, 0, -b.reach)
end

local function endBlade(b: Blade)
	b.active = false
	local stamp = b.stamp
	task.delay(0.2, function()
		if b.stamp == stamp then
			b.trail.Enabled = false
		end
	end)
end

local function step(dt: number)
	local now = os.clock()
	local busy = false
	local frozen = now < frozenUntil
	for _, b in ipairs(blades) do
		if b.active then
			if frozen then
				b.startedAt += dt -- the tiny pause on a hit holds the arc still
			else
				local t = (now - b.startedAt) / b.seconds
				if t >= 1 then
					placeBlade(b, 1)
					endBlade(b)
				else
					placeBlade(b, t)
				end
			end
			if b.active then
				busy = true
			end
		end
	end
	local hum = shakeHum
	if hum then
		if now >= shakeUntil or not hum.Parent then
			if hum.Parent then
				hum.CameraOffset = shakeBase
			end
			shakeHum = nil
		else
			local k = (shakeUntil - now) / shakeSeconds
			local jitter = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0)
			hum.CameraOffset = shakeBase + jitter * (2 * shakeAmp * k)
			busy = true
		end
	end
	local conn = loopConn
	if not busy and conn then
		conn:Disconnect()
		loopConn = nil
	end
end

local function ensureLoop()
	if not loopConn then
		loopConn = RunService.RenderStepped:Connect(step)
	end
end

----------------------------------------------------------------------------------------------
-- Effect pieces
----------------------------------------------------------------------------------------------
local function sound(name: string, position: Vector3?, pitch: number?)
	local def = SOUNDS[name]
	if not def then
		return
	end
	local _, a = ensureWorld()
	local slot = soundSlots[name]
	if not slot then
		local att = Instance.new("Attachment")
		att.Name = "Sound_" .. name
		att.Parent = a
		local s = Instance.new("Sound")
		s.Name = name
		s.SoundId = def.id
		s.Volume = def.volume
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 12
		s.RollOffMaxDistance = 110
		s.Parent = att
		slot = { att = att, sound = s }
		soundSlots[name] = slot
	end
	local camera = workspace.CurrentCamera
	local at = position or (camera and camera.CFrame.Position)
	if at then
		slot.att.WorldPosition = at
	end
	slot.sound.PlaybackSpeed = def.speed * (pitch or 1) * (0.96 + math.random() * 0.08)
	slot.sound:Play()
end

local function burst(position: Vector3, color: Color3, count: number, speed: number?)
	ensureWorld()
	local slot = bursts[burstIndex]
	burstIndex = burstIndex % #bursts + 1
	local s = speed or 12
	slot.att.WorldPosition = position
	slot.emitter.Color = ColorSequence.new(color)
	slot.emitter.Speed = NumberRange.new(s * 0.6, s)
	slot.emitter:Emit(count)
end

local function popNumber(position: Vector3, text: string, color: Color3, size: number, seconds: number)
	ensureWorld()
	local slot = numbers[numberIndex]
	numberIndex = numberIndex % #numbers + 1
	slot.stamp += 1
	local stamp = slot.stamp
	slot.att.WorldPosition = position + Vector3.new((math.random() - 0.5) * 1.6, 2.2, (math.random() - 0.5) * 1.6)
	slot.label.Text = text
	slot.label.TextColor3 = color
	slot.label.TextSize = size
	slot.label.TextTransparency = 0
	slot.label.TextStrokeTransparency = 0.2
	slot.gui.StudsOffset = Vector3.zero
	slot.gui.Enabled = true
	TweenService:Create(slot.gui, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, 2.4, 0) }):Play()
	local fade = TweenInfo.new(seconds * 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, seconds * 0.5)
	TweenService:Create(slot.label, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(seconds + 0.05, function()
		if slot.stamp == stamp then
			slot.gui.Enabled = false
		end
	end)
end

-- A flat ring on the ground. Shrinking = "something lands here"; growing = "it landed".
local function ring(position: Vector3, color: Color3, fromSize: number, toSize: number, seconds: number, fade: boolean)
	ensureWorld()
	local slot = rings[ringIndex]
	ringIndex = ringIndex % #rings + 1
	slot.stamp += 1
	local stamp = slot.stamp
	local part = slot.part
	part.Color = color
	part.Size = Vector3.new(0.15, fromSize, fromSize)
	part.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	part.Transparency = 0.4
	local goal: { [string]: any } = { Size = Vector3.new(0.15, toSize, toSize) }
	if fade then
		goal.Transparency = 1
	end
	TweenService:Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	task.delay(seconds + 0.02, function()
		if slot.stamp == stamp then
			part.Transparency = 1
		end
	end)
end

local function groundUnder(model: Model?, position: Vector3): Vector3
	local f = ensureWorld()
	local ignore: { Instance } = { f }
	if model then
		table.insert(ignore, model)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(position + Vector3.new(0, 2, 0), Vector3.new(0, -40, 0), params)
	if hit then
		return hit.Position + Vector3.new(0, 0.15, 0)
	end
	return position - Vector3.new(0, 2.9, 0)
end

local function flash(model: Model?, color: Color3, seconds: number)
	if not model then
		return
	end
	ensureWorld()
	local slot = flashes[flashIndex]
	flashIndex = flashIndex % #flashes + 1
	slot.stamp += 1
	local stamp = slot.stamp
	local h = slot.highlight
	h.Adornee = model
	h.FillColor = color
	h.FillTransparency = 0.2
	h.Enabled = true
	TweenService:Create(h, TweenInfo.new(seconds), { FillTransparency = 1 }):Play()
	task.delay(seconds + 0.02, function()
		if slot.stamp == stamp then
			h.Enabled = false
			h.Adornee = nil
		end
	end)
end

-- Hand or foot glow: sparks and a light on the limb for the length of the wind-up.
local function glow(model: Model, key: string, color: Color3, seconds: number, big: boolean)
	local part = limbOf(model, key)
	if not part then
		return
	end
	local att = part:FindFirstChild("CombatGlow") :: Attachment?
	if not att then
		local made = Instance.new("Attachment")
		made.Name = "CombatGlow"
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "Sparks"
		emitter.Rate = 0
		emitter.Lifetime = NumberRange.new(0.15, 0.3)
		emitter.Speed = NumberRange.new(2, 5)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new(0.9, 0)
		emitter.Transparency = NumberSequence.new(0.1, 1)
		emitter.LightEmission = 1
		emitter.LockedToPart = true
		emitter.Parent = made
		local light = Instance.new("PointLight")
		light.Name = "Light"
		light.Range = 9
		light.Enabled = false
		light.Parent = made
		made.Parent = part
		att = made
	end
	local a = att :: Attachment
	local emitter = a:FindFirstChild("Sparks")
	local light = a:FindFirstChild("Light")
	if emitter and emitter:IsA("ParticleEmitter") then
		emitter.Color = ColorSequence.new(color)
		emitter:Emit(if big then 16 else 8)
	end
	if light and light:IsA("PointLight") then
		local l = light
		l.Color = color
		l.Brightness = if big then 4 else 2
		l.Enabled = true
		local stamp = os.clock()
		a:SetAttribute("Stamp", stamp)
		task.delay(seconds + 0.1, function()
			if a.Parent and a:GetAttribute("Stamp") == stamp then
				l.Enabled = false
			end
		end)
	end
end

local function swing(root: BasePart, color: Color3, shape: SwingShape)
	ensureWorld()
	local b = blades[bladeIndex]
	bladeIndex = bladeIndex % #blades + 1
	b.stamp += 1
	b.root = root
	b.startedAt = os.clock()
	b.seconds = math.max(shape.seconds, 0.05)
	b.from = shape.from
	b.to = shape.to
	b.height = shape.height
	b.reach = shape.reach
	b.vertical = shape.vertical == true
	b.near.Position = Vector3.new(0, 0, shape.length / 2)
	b.far.Position = Vector3.new(0, 0, -shape.length / 2)
	b.trail.Enabled = false
	b.active = true
	placeBlade(b, 0)
	b.trail.Color = ColorSequence.new(color)
	b.trail:Clear()
	b.trail.Enabled = true
	ensureLoop()
end

-- The tiny pause on a hit: the two fighters' animations stand still for a moment.
-- Input is never paused.
local function hitStop(models: { Model? }, seconds: number)
	frozenUntil = math.max(frozenUntil, os.clock() + seconds)
	for _, model in pairs(models) do
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if animator then
			local saved: { [AnimationTrack]: number } = {}
			local ok = pcall(function()
				for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
					if track.Speed ~= 0 then
						saved[track] = track.Speed
						track:AdjustSpeed(0)
					end
				end
			end)
			if ok and next(saved) ~= nil then
				task.delay(seconds, function()
					for track, speed in pairs(saved) do
						pcall(function()
							if track.IsPlaying and track.Speed == 0 then
								track:AdjustSpeed(speed)
							end
						end)
					end
				end)
			end
		end
	end
end

local function shake(amount: number, seconds: number)
	if not shakeOn then
		return
	end
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local now = os.clock()
	if shakeHum ~= hum then
		local old = shakeHum
		if old and old.Parent then
			old.CameraOffset = shakeBase
		end
		shakeBase = hum.CameraOffset
		shakeHum = hum
		shakeAmp = amount
	else
		shakeAmp = math.max(amount, shakeAmp * math.max(0, (shakeUntil - now) / shakeSeconds))
	end
	shakeSeconds = math.max(seconds, 0.05)
	shakeUntil = now + shakeSeconds
	ensureLoop()
end

-- The Moonbond spirit glow around a fighter (placeholder for the huge spirit pet).
local function aura(model: Model, color: Color3, seconds: number)
	local root = rootOf(model)
	if not root then
		return
	end
	local att = root:FindFirstChild("MoonAura") :: Attachment?
	if not att then
		if seconds <= 0 then
			return
		end
		local made = Instance.new("Attachment")
		made.Name = "MoonAura"
		local newEmitter = Instance.new("ParticleEmitter")
		newEmitter.Name = "Sparks"
		newEmitter.Rate = 18
		newEmitter.Lifetime = NumberRange.new(0.8, 1.2)
		newEmitter.Speed = NumberRange.new(2, 4)
		newEmitter.SpreadAngle = Vector2.new(180, 180)
		newEmitter.Size = NumberSequence.new(1.3, 0)
		newEmitter.Transparency = NumberSequence.new(0.2, 1)
		newEmitter.LightEmission = 1
		newEmitter.Enabled = false
		newEmitter.Parent = made
		local newLight = Instance.new("PointLight")
		newLight.Name = "Light"
		newLight.Range = 16
		newLight.Brightness = 2
		newLight.Enabled = false
		newLight.Parent = made
		made.Parent = root
		att = made
	end
	local a = att :: Attachment
	local emitter: any = a:FindFirstChild("Sparks")
	local light: any = a:FindFirstChild("Light")
	local on = seconds > 0
	if emitter then
		emitter.Color = ColorSequence.new(color)
		emitter.Enabled = on
	end
	if light then
		light.Color = color
		light.Enabled = on
	end
	local stamp = os.clock()
	a:SetAttribute("Stamp", stamp)
	if on then
		task.delay(seconds, function()
			if a.Parent and a:GetAttribute("Stamp") == stamp then
				if emitter then
					emitter.Enabled = false
				end
				if light then
					light.Enabled = false
				end
			end
		end)
	end
end

----------------------------------------------------------------------------------------------
-- Wind-ups (your own at once; other fighters' when the server says so)
----------------------------------------------------------------------------------------------
-- move: "strike" | "finisher" | "slam" | "dash" | "ultimate"; comboStep: 1..4 of the combo.
local function showWindup(model: Model, move: string, comboStep: number, color: Color3, ultimateSeconds: number?)
	local root = rootOf(model)
	if not root then
		return
	end
	local T = Fx.Timing
	if move == "slam" then
		glow(model, "rightFoot", color, T.slam, true)
		glow(model, "leftFoot", color, T.slam, true)
		ring(groundUnder(model, root.Position), color, 10, 2.5, T.slam, false)
		swing(root, color, { from = math.rad(65), to = math.rad(-75), reach = 3.2, length = 3, height = 0.5, seconds = T.slam, vertical = true })
		sound("charge", root.Position)
	elseif move == "ultimate" then
		local seconds = math.max(T.ultimate, ultimateSeconds or 0) -- never shorter than 0.7 s
		glow(model, "rightHand", color, seconds, true)
		glow(model, "leftHand", color, seconds, true)
		ring(groundUnder(model, root.Position), color, 24, 3, seconds, false)
		sound("charge", root.Position, 0.7)
	elseif move == "dash" then
		glow(model, "rightHand", color, T.dash, false)
		swing(root, color, { from = math.rad(-20), to = math.rad(20), reach = 3.6, length = 3.4, height = 0.6, seconds = T.dash })
		sound("swing", root.Position, 1.15)
	else
		local s = (math.max(1, math.floor(comboStep)) - 1) % 4 + 1
		local finisher = move == "finisher" or s == 4
		local seconds = if finisher then T.finisher else T.strike
		glow(model, COMBO_LIMBS[s], color, seconds, finisher)
		local side = if s % 2 == 1 then -1 else 1
		if finisher then
			swing(root, color, { from = math.rad(-85) * side, to = math.rad(85) * side, reach = 3.6, length = 3.4, height = 0.4, seconds = seconds })
		else
			swing(root, color, { from = math.rad(-55) * side, to = math.rad(55) * side, reach = 2.9, length = 2.2, height = if s == 3 then -1.2 else 0.6, seconds = seconds })
		end
		sound("swing", root.Position, if finisher then 0.8 else 1)
	end
end

local function classify(move: any, kind: string, finisher: boolean): string
	local text = if type(move) == "string" then string.lower(move) else ""
	if kind == "ultimate" or string.find(text, "ult", 1, true) then
		return "ultimate"
	elseif string.find(text, "slam", 1, true) then
		return "slam"
	elseif string.find(text, "dash", 1, true) then
		return "dash"
	elseif finisher or string.find(text, "finish", 1, true) or string.find(text, "four", 1, true) then
		return "finisher"
	end
	return "strike"
end

local function moveLabel(move: any, fallback: string): string
	if type(move) == "string" and #move > 0 and #move <= 28 then
		local lookup = options.moveName
		local name = lookup and lookup(move)
		if type(name) == "string" and #name > 0 and #name <= 28 then
			return name
		end
		return move
	end
	return fallback
end

local function ultimateSecondsFor(who: any): number?
	local lookup = options.ultimateWindup
	if lookup and typeof(who) == "Instance" and who:IsA("Player") then
		local pet = who:GetAttribute("BattlePet")
		if type(pet) == "string" and pet ~= "" then
			return lookup(pet)
		end
	end
	return nil
end

----------------------------------------------------------------------------------------------
-- API
----------------------------------------------------------------------------------------------
function Fx.Init(o: Options?)
	options = o or {}
end

function Fx.SetShake(on: boolean)
	shakeOn = on
	if not on then
		local hum = shakeHum
		if hum and hum.Parent then
			hum.CameraOffset = shakeBase
		end
		shakeHum = nil
	end
end

function Fx.ColorFor(who: any): Color3
	return colorFor(who)
end

-- Your own attack, the moment you press (before the server answers).
function Fx.LocalWindup(move: string, comboStep: number)
	local character = player.Character
	if not character then
		return
	end
	lastLocalWindup = os.clock()
	showWindup(character, move, comboStep, colorFor(player))
	local A = anims()
	if A then
		A.Attack(classify(move, "", comboStep >= 4), comboStep)
	end
end

-- Your own block, the moment you press.
function Fx.LocalBlock(on: boolean)
	local A = anims()
	if A then
		A.Block(on)
	end
	local character = player.Character
	if not character or not on then
		return
	end
	glow(character, "rightHand", GUARD, 0.25, false)
	glow(character, "leftHand", GUARD, 0.25, false)
end

-- New character: stop what belonged to the old one.
function Fx.Reset()
	for _, b in ipairs(blades) do
		b.active = false
		b.root = nil
		b.trail.Enabled = false
	end
	local hum = shakeHum
	if hum and hum.Parent then
		hum.CameraOffset = shakeBase
	end
	shakeHum = nil
	frozenUntil = 0
end

-- The server's CombatFx message (combat contract).
function Fx.OnServer(fx: any)
	if type(fx) ~= "table" or type(fx.kind) ~= "string" then
		return
	end
	local kind: string = fx.kind
	local attacker = modelOf(fx.attacker)
	local target = modelOf(fx.target)
	local aRoot, tRoot = rootOf(attacker), rootOf(target)
	local position: Vector3? = nil
	if typeof(fx.position) == "Vector3" and not isBad(fx.position) then
		position = fx.position
	elseif (kind == "windup" or kind == "miss" or kind == "moonbond" or kind == "petMove") and aRoot then
		position = aRoot.Position
	elseif tRoot then
		position = tRoot.Position
	elseif aRoot then
		position = aRoot.Position
	end
	local camera = workspace.CurrentCamera
	if not position or not camera or (camera.CFrame.Position - position).Magnitude > MAX_DISTANCE then
		return
	end
	local at: Vector3 = position
	local myCharacter = player.Character
	local mine = attacker ~= nil and attacker == myCharacter
	local onMe = target ~= nil and target == myCharacter
	local involved = mine or onMe
	local color = colorFor(fx.attacker)
	local finisher = fx.finisher == true
	local move = classify(fx.move, kind, finisher)
	local damage: number? = nil
	if type(fx.damage) == "number" and fx.damage == fx.damage then
		damage = math.clamp(math.floor(fx.damage + 0.5), 0, 999)
	end
	local screenFlash = options.onFlash
	if involved then
		event("involved")
	end

	if kind == "windup" then
		if not attacker then
			return
		end
		if mine and move ~= "ultimate" and os.clock() - lastLocalWindup < 0.4 then
			return -- already shown the moment the button was pressed
		end
		local A = if mine then anims() else nil
		if A then
			A.Attack(move, 1) -- the ultimate starts on the server's word
		end
		local s = 1
		if not mine then
			s = (otherSteps[attacker] or 0) % 4 + 1
			otherSteps[attacker] = if move == "strike" or move == "finisher" then s else 0
		end
		local ultimateSeconds = if move == "ultimate" then ultimateSecondsFor(fx.attacker) else nil
		showWindup(attacker, move, if move == "finisher" then 4 else s, color, ultimateSeconds)
		-- nothing hits from off-screen without a warning
		local myRoot = rootOf(myCharacter)
		local warnPlayer = options.onWarn
		if not mine and myRoot and aRoot and warnPlayer then
			local distance = (aRoot.Position - myRoot.Position).Magnitude
			if distance <= 45 and (onMe or (target == nil and distance <= 16)) then
				local _, onScreen = camera:WorldToViewportPoint(aRoot.Position)
				if not onScreen then
					local T: any = Fx.Timing
					warnPlayer(aRoot.Position, ultimateSeconds or T[move] or T.strike)
					sound("warn", nil)
				end
			end
		end
	elseif kind == "hit" then
		flash(target, if onMe then HURT else Color3.new(1, 1, 1), if finisher then 0.18 else 0.1)
		burst(at, color, if finisher then 28 else 12, if finisher then 18 else 12)
		if damage then
			local numberColor = if onMe then HURT elseif finisher then GOLD else Color3.new(1, 1, 1)
			popNumber(at, tostring(damage), numberColor, if finisher then 40 else 26, if finisher then 1 else 0.7)
		end
		sound(if finisher then "finisher" else "hit", at)
		if finisher then
			ring(groundUnder(target, at), color, 2, 12, 0.35, true)
		end
		if involved then
			hitStop({ attacker, target }, if finisher then 0.09 else 0.05)
			shake(if finisher then 0.32 else 0.13, if finisher then 0.24 else 0.12)
		end
		if onMe then
			if screenFlash then
				screenFlash(HURT, if finisher then 0.3 else 0.18)
			end
			local A = anims()
			if A then
				A.GotHit()
			end
			event("gotHit")
		elseif mine then
			event("hitLanded")
		end
	elseif kind == "block" then
		burst(at, GUARD, 8, 8)
		popNumber(at, if damage and damage > 0 then tostring(damage) else "Block", Color3.fromRGB(190, 200, 215), 20, 0.6)
		sound("block", at)
		if onMe then
			shake(0.06, 0.08)
		elseif mine then
			event("blocked")
		end
	elseif kind == "perfect" then
		flash(target, GUARD, 0.2)
		burst(at, Color3.fromRGB(190, 240, 255), 22, 16)
		popNumber(at, "PERFECT!", Color3.fromRGB(170, 235, 255), 30, 0.9)
		sound("perfect", at)
		if involved then
			hitStop({ attacker, target }, 0.08)
		end
		if onMe and screenFlash then
			screenFlash(Color3.fromRGB(190, 240, 255), 0.2)
		end
		local A = if onMe then anims() else nil
		if A then
			A.Play("PerfectGuard", 0.05)
		end
	elseif kind == "guardBreak" then
		flash(target, Color3.fromRGB(255, 190, 90), 0.2)
		burst(at, Color3.fromRGB(255, 190, 90), 26, 18)
		popNumber(at, "GUARD BREAK!", Color3.fromRGB(255, 190, 90), 28, 1)
		ring(groundUnder(target, at), Color3.fromRGB(255, 190, 90), 2, 9, 0.3, true)
		sound("guardBreak", at)
		if involved then
			shake(0.25, 0.2)
		end
	elseif kind == "knockdown" then
		ring(groundUnder(target, at), Color3.fromRGB(220, 210, 190), 2, 8, 0.4, true)
		sound("knockdown", at)
		if onMe then
			local A = anims()
			if A then
				A.Down()
			end
			event("downed")
		end
	elseif kind == "getup" then
		burst(at, Color3.fromRGB(220, 230, 255), 8, 6)
		sound("getup", at)
		local A = if onMe then anims() else nil
		if A then
			A.Up()
		end
	elseif kind == "petMove" then
		ring(groundUnder(attacker, at), color, 2, 10, 0.4, true)
		burst(at, color, 18, 14)
		popNumber(at, moveLabel(fx.move, "Pet move!"), color, 24, 1)
		sound("petMove", at)
	elseif kind == "moonbond" then
		if attacker then
			aura(attacker, color, 8)
		end
		local A = if mine then anims() else nil
		if A then
			A.Play("Ultimate", 0.08) -- calling the pet's spirit
		end
		ring(groundUnder(attacker, at), MOON, 3, 18, 0.6, true)
		burst(at, MOON, 30, 16)
		popNumber(at, "MOONBOND!", MOON, 32, 1.2)
		sound("moonbond", at)
		if mine and screenFlash then
			screenFlash(MOON, 0.45)
		end
	elseif kind == "ultimate" then
		if attacker then
			aura(attacker, color, 0) -- the spirit fades after its one ultimate
		end
		flash(target, color, 0.25)
		burst(at, color, 40, 24)
		ring(groundUnder(target or attacker, at), color, 3, 20, 0.5, true)
		popNumber(at, moveLabel(fx.move, "ULTIMATE!"), color, 34, 1.4)
		if damage and damage > 0 then
			popNumber(at, tostring(damage), if onMe then HURT else GOLD, 40, 1)
		end
		sound("ultimate", at)
		if involved then
			hitStop({ attacker, target }, 0.1)
		end
		local myRoot = rootOf(myCharacter)
		if myRoot and (myRoot.Position - at).Magnitude <= 40 then
			shake(0.45, 0.35) -- small: the camera is never taken away
		end
		if onMe then
			if screenFlash then
				screenFlash(HURT, 0.35)
			end
			event("gotHit")
		end
	elseif kind == "miss" then
		if mine then
			popNumber(at, "miss", Color3.fromRGB(170, 175, 185), 18, 0.5)
		end
	end
end

return Fx
