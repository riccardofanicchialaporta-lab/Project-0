--!strict
-- Effects that belong to a body (D-100): the trail and the glow on the hand or foot that
-- strikes, the Moonbond aura, the closing ring of light on the fist (Full Bloom), and the
-- afterimages and skid dust of somebody who is flying.
-- Trails and lights are made once per limb and go away with the character. Afterimages are a
-- fixed pool.
local TweenService = game:GetService("TweenService")

local Shapes = require(script.Parent:WaitForChild("FxShapes")) :: any
local World = require(script.Parent:WaitForChild("FxWorld")) :: any
local Assets = require(script.Parent:WaitForChild("FxAssets")) :: any

local FxBody = {}

local WHITE = Color3.new(1, 1, 1)
local GHOSTS = 8
local GHOST_PARTS = { "Head", "UpperTorso", "Torso", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg" }
local GHOST_SECONDS = 0.28
local GHOST_GAP = 0.05
local SKID_GAP = 0.07
local MAX_FLIGHTS = 4
local FLIGHT_SECONDS = 1.5

type Ghost = { parts: { Part }, bornAt: number, active: boolean }
type Flight = { model: Model, root: BasePart, color: Color3, startedAt: number, skidAt: number, skidded: boolean, limit: number, lastAt: Vector3, lastTime: number }
type Closing = { att: Attachment, gui: BillboardGui, stroke: UIStroke, scale: UIScale, stamp: number }

local built = 0
local ghosts: { Ghost } = {}
local ghostIndex = 1
local flights: { Flight } = {}
local closing: Closing? = nil

local function ensure()
	local folder, anchor, generation = World.Get()
	if built == generation then
		return
	end
	built = generation
	ghosts = {}
	ghostIndex = 1
	for i = 1, GHOSTS do
		local parts: { Part } = {}
		for n = 1, 6 do
			local part = World.Part("Ghost" .. i .. "_" .. n, folder)
			part.Material = Enum.Material.Neon
			table.insert(parts, part)
		end
		table.insert(ghosts, { parts = parts, bornAt = 0, active = false })
	end
	local att = Instance.new("Attachment")
	att.Name = "BloomRing"
	att.Parent = anchor
	local gui = Instance.new("BillboardGui")
	gui.Name = "BloomRing"
	gui.Size = UDim2.fromScale(5, 5)
	gui.StudsOffset = Vector3.new(0, 0, 1.5)
	gui.LightInfluence = 0
	gui.Brightness = 3
	gui.Enabled = false
	gui.ResetOnSpawn = false
	gui.Parent = anchor
	local circle = Instance.new("Frame")
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = UDim2.fromScale(0.5, 0.5)
	circle.Size = UDim2.fromScale(0.94, 0.94)
	circle.BackgroundTransparency = 1
	circle.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = circle
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = circle
	local scale = Instance.new("UIScale")
	scale.Parent = circle
	closing = { att = att, gui = gui, stroke = stroke, scale = scale, stamp = 0 }
end

function FxBody.Prepare()
	ensure()
end

----------------------------------------------------------------------------------------------
-- The limb that strikes
----------------------------------------------------------------------------------------------
local function limbTrail(part: BasePart): Trail
	local found = part:FindFirstChild("CombatTrail")
	if found and found:IsA("Trail") then
		return found
	end
	local top = Instance.new("Attachment")
	top.Name = "CombatTrailA"
	top.Parent = part
	local bottom = Instance.new("Attachment")
	bottom.Name = "CombatTrailB"
	bottom.Parent = part
	local trail = Instance.new("Trail")
	trail.Name = "CombatTrail"
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Brightness = 2.5
	trail.MinLength = 0.05
	trail.WidthScale = NumberSequence.new(1, 0) -- a blade, not a ribbon
	trail.Enabled = false
	trail.Parent = part
	return trail
end

-- The path of the hand or foot, drawn by a real Trail on it, for `seconds`.
function FxBody.LimbTrail(model: Model, key: string, color: Color3, seconds: number, width: number, lasts: number)
	local part = World.LimbOf(model, key)
	if not part then
		return
	end
	local trail = limbTrail(part)
	local a, b = trail.Attachment0, trail.Attachment1
	if a and b then
		a.Position = Vector3.new(0, width / 2, 0)
		b.Position = Vector3.new(0, -width / 2, 0)
	end
	trail.Color = ColorSequence.new(color:Lerp(WHITE, 0.7), color)
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.Lifetime = lasts
	trail:SetAttribute("Lasts", lasts)
	trail:Clear()
	trail.Enabled = true
	local stamp = os.clock()
	trail:SetAttribute("Stamp", stamp)
	task.delay(seconds, function()
		if trail.Parent and trail:GetAttribute("Stamp") == stamp then
			trail.Enabled = false
		end
	end)
end

-- During the pause of a hit the trails wait too, instead of fading behind a frozen fist.
function FxBody.HoldTrails(model: Model?, seconds: number)
	if not model then
		return
	end
	for _, key in ipairs({ "rightHand", "leftHand", "rightFoot", "leftFoot" }) do
		local part = World.LimbOf(model, key)
		local trail: any = part and part:FindFirstChild("CombatTrail")
		if trail and trail.Enabled then
			local lasts = trail:GetAttribute("Lasts") or 0.15
			trail.Lifetime = lasts + seconds
			task.delay(seconds + lasts, function()
				if trail.Parent and not trail.Enabled then
					trail.Lifetime = lasts
				end
			end)
		end
	end
end

-- Sparks and a light on the limb for the length of a wind-up.
function FxBody.Glow(model: Model, key: string, color: Color3, seconds: number, strength: number)
	local part = World.LimbOf(model, key) or World.RootOf(model)
	if not part then
		return
	end
	local att = part:FindFirstChild("CombatGlow") :: Attachment?
	if not att then
		local made = Instance.new("Attachment")
		made.Name = "CombatGlow"
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "Sparks"
		emitter.Texture = Assets.Texture("glow")
		emitter.Rate = 0
		emitter.Lifetime = NumberRange.new(0.12, 0.25)
		emitter.Speed = NumberRange.new(1, 4)
		emitter.SpreadAngle = Vector2.new(180, 180)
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
		emitter.Size = NumberSequence.new(0.6 + 0.35 * strength, 0)
		emitter:Emit(Assets.Count(5 + 4 * strength))
	end
	if light and light:IsA("PointLight") then
		light.Color = color
		light.Brightness = 1 + strength
		light.Enabled = true
		local stamp = os.clock()
		a:SetAttribute("Stamp", stamp)
		task.delay(seconds + 0.08, function()
			if a.Parent and a:GetAttribute("Stamp") == stamp then
				light.Enabled = false
			end
		end)
	end
end

-- The Moonbond spirit glow around a fighter. seconds = 0 ends it.
function FxBody.Aura(model: Model, color: Color3, seconds: number)
	local root = World.RootOf(model)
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
		newEmitter.Texture = Assets.Texture("glow")
		newEmitter.Rate = Assets.Count(18)
		newEmitter.Lifetime = NumberRange.new(0.8, 1.2)
		newEmitter.Speed = NumberRange.new(2, 4)
		newEmitter.SpreadAngle = Vector2.new(180, 180)
		newEmitter.Acceleration = Vector3.new(0, 4, 0)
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
	local function set(on: boolean)
		if emitter then
			emitter.Enabled = on
		end
		if light then
			light.Enabled = on
		end
	end
	if emitter then
		emitter.Color = ColorSequence.new(color)
	end
	if light then
		light.Color = color
	end
	set(seconds > 0)
	local stamp = os.clock()
	a:SetAttribute("Stamp", stamp)
	if seconds > 0 then
		task.delay(seconds, function()
			if a.Parent and a:GetAttribute("Stamp") == stamp then
				set(false)
			end
		end)
	end
end

----------------------------------------------------------------------------------------------
-- Full Bloom: a ring of light closes on the fist; when it is closed, hit
----------------------------------------------------------------------------------------------
function FxBody.CloseRing(model: Model, color: Color3, seconds: number)
	local part = World.LimbOf(model, "rightHand") or World.RootOf(model)
	if not part then
		return
	end
	ensure()
	local slot = closing
	if not slot then
		return
	end
	slot.stamp += 1
	local stamp = slot.stamp
	slot.gui.Adornee = part
	slot.stroke.Color = color:Lerp(WHITE, 0.4)
	slot.stroke.Transparency = 0.7
	slot.scale.Scale = 1
	slot.gui.Enabled = true
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Linear)
	TweenService:Create(slot.scale, info, { Scale = 0.14 }):Play()
	TweenService:Create(slot.stroke, info, { Transparency = 0 }):Play()
	task.delay(seconds, function()
		if slot.stamp == stamp then
			slot.gui.Enabled = false
			slot.gui.Adornee = nil
		end
	end)
end

function FxBody.StopRing()
	local slot = closing
	if slot then
		slot.stamp += 1
		slot.gui.Enabled = false
		slot.gui.Adornee = nil
	end
end

----------------------------------------------------------------------------------------------
-- Flying bodies
----------------------------------------------------------------------------------------------
local function dropGhost(flight: Flight, now: number)
	local ghost = ghosts[ghostIndex]
	ghostIndex = ghostIndex % #ghosts + 1
	ghost.active = true
	ghost.bornAt = now
	local n = 0
	for _, name in ipairs(GHOST_PARTS) do
		local source = flight.model:FindFirstChild(name)
		if source and source:IsA("BasePart") and n < #ghost.parts then
			n += 1
			local part = ghost.parts[n]
			part.Size = source.Size * 0.9
			part.CFrame = source.CFrame
			part.Color = flight.color
			part.Transparency = 0.6
		end
	end
	if n == 0 then -- not a person: one shape in the size of the body
		n = 1
		local part = ghost.parts[1]
		part.Size = flight.root.Size * 0.9
		part.CFrame = flight.root.CFrame
		part.Color = flight.color
		part.Transparency = 0.6
	end
	for i = n + 1, #ghost.parts do
		ghost.parts[i].Transparency = 1
	end
end

local function stepFlight(flight: Flight, now: number): boolean
	local age = now - flight.startedAt
	local root = flight.root
	if age > flight.limit or not root.Parent then
		return false
	end
	-- dummies are moved by tweens and have no velocity: measure the way instead
	local at = root.Position
	local passed = now - flight.lastTime
	if passed < GHOST_GAP then
		return true
	end
	local velocity = (at - flight.lastAt) / passed
	flight.lastAt, flight.lastTime = at, now
	local speed = velocity.Magnitude
	if speed < 5 then
		return age < 0.35 -- has not started yet, or lies still
	end
	if speed > 14 then
		dropGhost(flight, now)
	end
	local across = World.Flat(velocity)
	if age > 0.12 and across.Magnitude > 8 and now - flight.skidAt >= SKID_GAP then
		flight.skidAt = now
		local ground = World.GroundUnder(flight.model, at)
		if ground.found and at.Y - ground.position.Y < 2.6 then
			Shapes.Dust(ground.position + Vector3.new(0, 0.3, 0), (across.Unit * -1 + Vector3.yAxis), ground.color, 3, 10, 2.4, 25)
			if not flight.skidded then
				flight.skidded = true
				Assets.Sound("skid", at)
			end
		end
	end
	return true
end

local wake = World.Register(function(_dt: number, now: number): boolean
	local busy = false
	for i = #flights, 1, -1 do
		local flight = flights[i]
		if stepFlight(flight, now) then
			busy = true
		else
			table.remove(flights, i)
		end
	end
	for _, ghost in ipairs(ghosts) do
		if ghost.active then
			local t = (now - ghost.bornAt) / GHOST_SECONDS
			if t >= 1 then
				ghost.active = false
			else
				busy = true
			end
			for _, part in ipairs(ghost.parts) do
				if part.Transparency < 1 then
					part.Transparency = if t >= 1 then 1 else 0.6 + 0.4 * t
				end
			end
		end
	end
	return busy
end) :: () -> ()

-- Somebody was launched: afterimages while fast, dust while sliding. Ends by itself.
function FxBody.Fly(model: Model, color: Color3, seconds: number?)
	local root = World.RootOf(model)
	if not root then
		return
	end
	ensure()
	for i = #flights, 1, -1 do
		if flights[i].model == model then
			table.remove(flights, i)
		end
	end
	if #flights >= MAX_FLIGHTS then
		table.remove(flights, 1)
	end
	local now = os.clock()
	table.insert(flights, {
		model = model,
		root = root,
		color = color,
		startedAt = now,
		lastAt = root.Position,
		lastTime = now,
		skidAt = 0,
		skidded = false,
		limit = math.min((seconds or 1) + 0.5, FLIGHT_SECONDS),
	})
	wake()
end

return FxBody
