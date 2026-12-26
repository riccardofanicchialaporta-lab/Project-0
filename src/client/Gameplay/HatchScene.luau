--!nonstrict
-- D-123: opening an egg, as a 3D scene (SUCCESS_PLAN A3). Only a show: the server chose the pet,
-- the variant and the luck already (Pets.Hatch), and the number shown is the pet's true chance.
--   1 the egg falls from the sky and slams into the ground
--   2 your own avatar punches it, once for every quarter of the Fight Luck bar: "LUCK x2.4"
--   3 the build-up: a heartbeat; with every beat light breaks out of more cracks, the egg swells and
--     the colour climbs one rarity, never past the true one. Then a held breath, and it breaks
--   4 a black shape in the smoke, seen from close by, and "1 in 6 ... 1 in 5,900": the true chance
--   5 the shape leaps away, a pillar of light comes down and the pet lands in it; a variant and
--     Huge get a hit of their own; name, NEW, and the buttons Again and Keep
-- Every rarity gets more of everything (SHOW below), not just another colour. A tap makes it three
-- times as fast, a second tap jumps to the pet. "Fewer flashes": no white light, soft shakes.
-- HatchScene.Play(info, options) returns { Close(), Seconds }. It lives far above the map, so
-- nothing in the world changes, and it puts the camera, the lights and the screens back.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config")) :: any
local Here = script.Parent
local Sounds = require(Here:WaitForChild("Sounds"))
local Looks = Here:WaitForChild("Looks")
local PetKit = require(Looks:WaitForChild("PetKit"))
local PetLooks = require(Looks:WaitForChild("PetLooks"))
local Cosmetics = require(script.Parent:WaitForChild("Looks"):WaitForChild("Cosmetics"))
local EggLooks = require(Looks:WaitForChild("EggLooks"))
local BodyPose = require(Here:WaitForChild("BodyPose"))
local Combat = Here:WaitForChild("Combat")
require(Combat:WaitForChild("FightMoves")) -- the punches "Hit2" and "Hit3"
local HatchFx = require(Here:WaitForChild("HatchFx"))
local Shapes = require(Combat:WaitForChild("FxShapes"))
local Debris = require(Combat:WaitForChild("FxDebris"))

local player = Players.LocalPlayer
local M = {}
local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local N, SM = Enum.Material.Neon, Enum.Material.SmoothPlastic
local O = CF(0, 4000, 0)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local RAYS, GLOW = "rbxassetid://114860366098923", "rbxassetid://90327563459576"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local UiKit = require(Here:WaitForChild("UiKit"))
local BIG, BODY = UiKit.BIG, UiKit.BODY
-- sky at the top, sky at the ground, grass, earth
local THEME = {
	MeadowEgg = { rgb(70, 170, 255), rgb(200, 240, 255), rgb(118, 206, 72), rgb(146, 98, 60) },
	DuskEgg = { rgb(108, 52, 140), rgb(255, 152, 84), rgb(206, 104, 70), rgb(92, 50, 66) },
	ThicketEgg = { rgb(36, 130, 96), rgb(214, 246, 150), rgb(86, 160, 58), rgb(104, 70, 44) },
	TideEgg = { rgb(20, 110, 210), rgb(140, 240, 246), rgb(250, 226, 160), rgb(216, 172, 104) },
	StormEgg = { rgb(48, 62, 130), rgb(170, 196, 240), rgb(120, 142, 190), rgb(66, 78, 120) },
	FrostEgg = { rgb(90, 176, 246), rgb(232, 250, 255), rgb(240, 250, 255), rgb(140, 190, 230) },
	CinderEgg = { rgb(120, 26, 24), rgb(255, 152, 48), rgb(92, 60, 58), rgb(230, 84, 30) },
	HollowEgg = { rgb(48, 34, 92), rgb(150, 122, 220), rgb(110, 92, 152), rgb(58, 46, 84) },
	CrystalEgg = { rgb(130, 66, 220), rgb(255, 178, 240), rgb(214, 160, 250), rgb(122, 80, 196) },
	RuinEgg = { rgb(46, 150, 190), rgb(255, 232, 170), rgb(240, 208, 140), rgb(190, 146, 86) },
	EclipseEgg = { rgb(24, 16, 50), rgb(255, 128, 36), rgb(84, 62, 120), rgb(40, 28, 64) },
	MoonfallEgg = { rgb(30, 42, 120), rgb(166, 190, 255), rgb(196, 206, 244), rgb(92, 106, 170) },
}
-- the names on the way up; each needs a chance of 1 in `at` or rarer
local STEPS = {
	{ at = 20, text = "LUCKY!", color = rgb(120, 255, 130) },
	{ at = 100, text = "SUPER LUCKY!", color = rgb(90, 200, 255) },
	{ at = 1000, text = "MEGA LUCKY!", color = rgb(200, 120, 255) },
	{ at = 10000, text = "ULTRA LUCKY!", color = rgb(255, 190, 50) },
	{ at = 100000, text = "LEGENDARY LUCK!", color = rgb(255, 110, 60) },
	{ at = 1000000, text = "ONE IN A MILLION!", color = rgb(255, 70, 150) },
}

-- What each rarity gets, Common to Mythic. Seconds: build + breath + the break (0.4) + count + calm + fall (0.45).
local SHOW = {
	build = { 1.5, 1.75, 2, 2.6, 3.3, 4.1 },
	breath = { 0.25, 0.25, 0.3, 0.4, 0.5, 0.65 },
	count = { 1.1, 1.3, 1.5, 1.8, 2.4, 2.9 },
	calm = { 0.3, 0.35, 0.35, 0.4, 0.5, 0.6 },
	beats = { 3, 4, 5, 6, 8, 10 },
	near = { 13.5, 12.6, 11.6, 10.6, 9.6, 8.6 }, -- how close the camera gets to the egg
	swell = { 0.1, 0.13, 0.17, 0.22, 0.27, 0.34 },
	cracks = { 5, 7, 10, 13, 17, 22 },
	shafts = { 4, 6, 9, 12, 16, 22 },
	sweep = { 0.15, 0.25, 0.45, 0.8, 1.3, 2.2 }, -- the camera goes round, radians
	shots = { 2, 2, 3, 3, 4, 4 },
	pillar = { 3, 4, 5.5, 7.5, 10, 13 },
}

-- Poses of the avatar in here (BodyPose): ready, the last big punch, and shielding the face.
do
	local function turn(x: number, y: number?, z: number?): CFrame
		return A(math.rad(x), math.rad(y or 0), math.rad(z or 0))
	end
	local function arm(side: number, up: number, inward: number): CFrame
		return turn(0, side * inward) * turn(up)
	end
	local function foot(x: number, back: number, yaw: number, heel: number): CFrame
		return CF(x, 0, back) * turn(0, yaw) * turn(-heel)
	end
	local function body(lean: number, yaw: number, y: number, z: number): CFrame
		return CF(0, y, z) * turn(lean, yaw)
	end
	local guard = {
		Body = body(-6, -14, -0.25, 0), Waist = turn(-4, -8), Head = turn(-2, 6),
		LeftShoulder = arm(-1, 62, 20), LeftElbow = turn(88), RightShoulder = arm(1, 44, 22), RightElbow = turn(108),
		LeftFoot = foot(-0.1, -0.5, 0, 0), RightFoot = foot(0.15, 0.45, -24, 14),
	}
	BodyPose.Define("HatchGuard", { seconds = 0.3, hold = true, fadeIn = 0.16, fadeOut = 0.2, keys = { { t = 0, pose = guard }, { t = 1, pose = guard } } })
	BodyPose.Define("HatchBrace", { seconds = 0.4, hold = true, fadeIn = 0.22, fadeOut = 0.2, keys = {
		{ t = 0, pose = guard },
		{ t = 1, pose = {
			Body = body(10, -24, -0.55, 0.35), Waist = turn(6, -12), Head = turn(-10, 14),
			LeftShoulder = arm(-1, 118, 34), LeftElbow = turn(92), RightShoulder = arm(1, 104, 40), RightElbow = turn(104),
			LeftFoot = foot(-0.15, -0.5, 0, 0), RightFoot = foot(0.2, 1, -30, 10),
		} },
	} })
	BodyPose.Define("HatchMega", { seconds = 0.6, land = 0.5, after = 0.5, whip = 2.6, hold = true, fadeIn = 0.4, fadeOut = 0.3, lag = { Body = -0.05, Waist = -0.03 }, keys = {
		{ t = 0, pose = guard },
		{ t = 0.26, pose = { -- all the way back, low, the fist behind the hip
			Body = body(-10, -64, -0.95, 0.35), Waist = turn(-8, -40), Head = turn(4, 40),
			LeftShoulder = arm(-1, 84, 26), LeftElbow = turn(46), RightShoulder = arm(1, -58, -10), RightElbow = turn(112),
			LeftFoot = foot(-0.15, -0.9, 0, 0), RightFoot = foot(0.25, 0.75, -40, 0),
		} },
		{ t = 0.5, pose = {
			Body = body(-24, 40, -0.6, -0.75), Waist = turn(-8, 26), Head = turn(8, -18),
			LeftShoulder = arm(-1, -34, 16), LeftElbow = turn(96), RightShoulder = arm(1, 104, 12), RightElbow = turn(2),
			LeftFoot = foot(-0.15, -1.5, 0, 0), RightFoot = foot(0.2, 0.9, -40, 50),
		} },
		{ t = 0.6, pose = {
			Body = body(-28, 54, -0.66, -0.9), Waist = turn(-10, 34), Head = turn(10, -26),
			LeftShoulder = arm(-1, -48, 14), LeftElbow = turn(90), RightShoulder = arm(1, 108, 20), RightElbow = turn(2),
			LeftFoot = foot(-0.15, -1.5, 0, 0), RightFoot = foot(0.2, 0.8, -44, 58),
		} },
		{ t = 1, pose = {
			Body = body(-22, 46, -0.6, -0.8), Waist = turn(-8, 28), Head = turn(8, -22),
			LeftShoulder = arm(-1, -30, 16), LeftElbow = turn(92), RightShoulder = arm(1, 98, 20), RightElbow = turn(12),
			LeftFoot = foot(-0.15, -1.5, 0, 0), RightFoot = foot(0.2, 0.85, -42, 50),
		} },
	} })
end
-- the outline of the shell (EggLooks): half its width at a height of 0..1
local function shellWidth(t: number): number
	return math.sin(math.pi * math.clamp(t, 0.03, 0.985) ^ 0.82) ^ 0.62 * 5.9
end

local function commas(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local out = string.gsub(string.reverse(s), "(%d%d%d)", "%1,")
	out = string.reverse(out)
	return (string.gsub(out, "^,", ""))
end
M.Commas = commas

-- The true chance of this find as "1 in N", with this luck (1 = none).
function M.OneIn(info: any, luck: number): number?
	local egg = Config.GetEgg(info.egg)
	if not egg then
		return nil
	end
	local chance = nil
	for _, o in ipairs(Config.EggOddsWithLuck(egg, luck)) do
		if o.pet == info.species then
			chance = o.chance
		end
	end
	if not chance or chance <= 0 then
		return nil
	end
	if info.variant and info.variant ~= "Normal" then
		for _, o in ipairs(Config.VariantOdds(luck)) do
			if o.id == info.variant then
				chance *= o.chance
			end
		end
	end
	if info.huge == true then
		chance *= Config.HugeChance(luck)
	end
	return math.max(1, math.floor(1 / chance + 0.5))
end

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local i = Instance.new(class)
	for k, v in pairs(props) do
		i[k] = v
	end
	i.Parent = parent
	return i
end
local function part(size: Vector3, cf: CFrame, color: Color3, material: any, parent: Instance, props: any?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material
	if props then
		for k, v in pairs(props) do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end
local function tween(i: Instance, t: number, goal: any, style: any?, dir: any?)
	local tw = TweenService:Create(i, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end

local current: any = nil

function M.Active(): boolean
	return current ~= nil
end
-- "Again" was pressed and the scene waits for the server's answer
function M.Waiting(): boolean
	return current ~= nil and current.waiting == true
end

-- options = { low, reduceFlashing, shake, skip (may be skipped), quick, rarityColor(rarity),
--   coins() -> number?, again(eggId), closed() }
function M.Play(info: any, options: any): any
	local kept = current and current.keep -- the camera and screens to give back at the end
	if current then
		current.Close(true)
	end
	local low = options.low == true
	local noFlash = options.reduceFlashing == true
	local plain = info.gift == true or info.bought == true or not Config.GetEgg(info.egg)
	local theme = THEME[info.egg] or THEME.MeadowEgg
	local seam = EggLooks.Seam[info.egg] or rgb(255, 230, 120)
	local variant = Config.GetVariant(info.variant)
	local rare = options.rarityColor(tostring(info.rarity))
	local shine = if variant and variant.id ~= "Normal" then variant.color else rare
	local rank = 1
	for i, r in ipairs(Config.PetRarities) do
		if r.id == info.rarity then
			rank = i
		end
	end
	local oneIn = if plain then nil else M.OneIn(info, 1)
	local great = rank >= 4 or info.huge == true or (oneIn ~= nil and oneIn >= 1000)
	local speed = if options.quick then 0.62 else 1
	local rng = Random.new()

	local self: any = { waiting = false }
	current = self
	local alive, skipping, revealed = true, false, false
	local thread: thread? = nil
	local binds: { RBXScriptConnection } = {}

	--------------------------------------------------------------------------- take the screen
	local camera = workspace.CurrentCamera
	local keep = kept
	if not keep then
		keep = { type = camera.CameraType, cf = camera.CFrame, fov = camera.FieldOfView, subject = camera.CameraSubject, guis = {}, effects = {} }
		for _, g in ipairs(player.PlayerGui:GetChildren()) do
			if g:IsA("ScreenGui") and g.Enabled then
				g.Enabled = false
				table.insert(keep.guis, g)
			end
		end
		for _, e in ipairs(Lighting:GetChildren()) do
			if (e:IsA("DepthOfFieldEffect") or e:IsA("SunRaysEffect") or e:IsA("BloomEffect") or e:IsA("BlurEffect")) and e.Enabled then
				e.Enabled = false
				table.insert(keep.effects, e)
			end
		end
		keep.light = { ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, ExposureCompensation = Lighting.ExposureCompensation }
		for _, holder in ipairs({ game:GetService("StarterPlayer") :: Instance, player:FindFirstChild("PlayerScripts") :: Instance }) do -- the avatar stands still meanwhile
			local module = holder and holder:FindFirstChild("PlayerModule")
			local contexts = module and module:FindFirstChild("InputContexts")
			local walk = contexts and contexts:FindFirstChild("CharacterContext")
			if walk and walk:IsA("InputContext") and walk.Enabled then
				walk.Enabled = false
				keep.walk = walk
			end
		end
	end
	self.keep = keep
	player:SetAttribute("HatchScene", true) -- menus and the key guide wait
	camera.CameraType = Enum.CameraType.Scriptable
	local color = new("ColorCorrectionEffect", { Name = "NG_HatchColor" }, Lighting)
	local bloom = new("BloomEffect", { Name = "NG_HatchBloom", Intensity = 0.3, Size = 24, Threshold = 1.6 }, Lighting)
	local world = new("Folder", { Name = "NG_HatchScene" }, workspace)

	--------------------------------------------------------------------------- the screen parts
	local gui = new("ScreenGui", { Name = "HatchGui", IgnoreGuiInset = true, ClipToDeviceSafeArea = false, DisplayOrder = 60, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
	local ui = new("Frame", { Name = "Center", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(1280, 720), ZIndex = 5 }, gui)
	local uiScale = new("UIScale", {}, ui)
	local tap = new("TextButton", { Name = "Tap", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Modal = true, ZIndex = 1 }, gui)
	local fade = new("Frame", { Position = UDim2.fromOffset(-160, -120), Size = UDim2.new(1, 320, 1, 240), BackgroundColor3 = theme[1], BackgroundTransparency = 0, ZIndex = 20 }, gui)
	local function fit()
		local s = camera.ViewportSize
		uiScale.Scale = math.clamp(math.min(s.X / 1180, s.Y / 700), 0.42, 1.35)
	end
	fit()
	table.insert(binds, camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit))
	local function label(props: any): TextLabel
		local l = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, TextColor3 = WHITE, FontFace = BIG, TextSize = 60, Text = "", ZIndex = 6, Size = UDim2.fromOffset(1100, 90) }, ui)
		new("UIStroke", { Thickness = 4, Color = rgb(13, 13, 17), LineJoinMode = Enum.LineJoinMode.Round }, l)
		new("UIScale", {}, l)
		for k, v in pairs(props) do
			(l :: any)[k] = v
		end
		return l
	end
	local fx = HatchFx.New({ O = O, gui = gui, ui = ui, low = low, noFlash = noFlash })
	local function pop(l: GuiObject, from: number)
		local s = l:FindFirstChildOfClass("UIScale") :: UIScale
		s.Scale = from
		tween(s, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
	end

	--------------------------------------------------------------------------- moving things
	local cam = { pos = V(4, 1.5, 16), look = V(0, 60, 0), fov = 70, k = 6, tight = false }
	local camNow = { pos = cam.pos, look = cam.look, fov = cam.fov }
	local shake, kick = 0, 0
	local clock, wind = 0, 0 -- the scene's own time, and the real one
	local frozen = 0 -- seconds everything (but the camera) still stands almost still: the weight of a hit
	local pace = 1 -- a tap makes it 3
	local steps: { [any]: (number, number) -> () } = {} -- run every frame
	-- the scene has its own light, whatever the time of day is down there
	local sun = { ClockTime = 13.2, Brightness = 1.9, Ambient = rgb(96, 96, 108), OutdoorAmbient = rgb(118, 118, 130), ExposureCompensation = 0 }
	local function step(dt: number)
		dt = math.min(dt, 0.1)
		for name, v in pairs(sun) do
			(Lighting :: any)[name] = v
		end
		wind += dt
		local passed = dt * pace
		if frozen > 0 then
			frozen -= dt
			passed = dt * 0.04
		end
		clock += passed
		for _, f in pairs(steps) do
			f(passed, clock)
		end
		local a = 1 - math.exp(-cam.k * dt)
		camNow.pos = camNow.pos:Lerp(cam.pos, a)
		camNow.look = camNow.look:Lerp(cam.look, a)
		camNow.fov += (cam.fov - camNow.fov) * a
		shake *= math.exp(-7 * dt)
		kick *= math.exp(-9 * dt)
		local s = if options.shake == false then 0 elseif noFlash then math.min(shake, 2) * 0.4 else shake
		local wide = math.clamp(1.5 / math.max(0.3, camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)), 1, 1.9) -- an upright phone stands further back
		local shape = camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
		if shape > 1.7 then -- a low wide phone too, so no head is cut off
			wide = math.clamp(shape / 1.5, 1, 1.32)
		end
		if cam.tight then -- the egg may fill the picture
			wide = 1 + (wide - 1) * 0.35
		end
		local pos = camNow.look + (camNow.pos - camNow.look) * wide
		pos = V(pos.X, math.max(pos.Y, math.min(camNow.pos.Y, 1.2)), pos.Z) -- looking up from further back must not go under the floor
		camera.CFrame = CFrame.lookAt((O * CF(pos)).Position, (O * CF(camNow.look)).Position) * CF((math.noise(wind * 23, 1) * s), (math.noise(wind * 23, 9) * s), 0) * A(0, 0, math.noise(wind * 19, 5) * s * 0.03)
		camera.FieldOfView = math.clamp(camNow.fov - (if noFlash then kick * 0.5 else kick), 15, 100)
	end
	-- the picture is somewhere else at once (a cut)
	local function cut(pos: Vector3, look: Vector3, fov: number)
		cam.pos, cam.look, cam.fov = pos, look, fov
		camNow.pos, camNow.look, camNow.fov = pos, look, fov
	end
	RunService:BindToRenderStep("NG_HatchScene", Enum.RenderPriority.Last.Value, step)
	-- waits; a skip makes every wait before the reveal end at once
	local function pause(t: number)
		t *= speed
		local passed = 0
		while passed < t and not skipping do
			passed += RunService.RenderStepped:Wait() * pace
		end
	end
	local function during(t: number, f: (number) -> ())
		t *= speed
		local passed = 0
		while passed < t and not skipping do
			f(passed / t)
			passed += RunService.RenderStepped:Wait() * pace
		end
		f(1)
	end

	--------------------------------------------------------------------------- the place
	local walls: { Frame } = {}
	local function paint(top: Color3, bottom: Color3, t: number)
		for _, w in ipairs(walls) do
			tween(w, t, { BackgroundColor3 = if w.Name == "Top" then top else bottom })
		end
	end
	local tiles: { { p: BasePart, home: CFrame, far: number } } = {}
	local function buildPlace()
		local n = 16
		for i = 0, n - 1 do
			local face = O * A(0, i * 2 * math.pi / n, 0) * CF(0, 34, -120)
			local p = part(V(50, 170, 1), face * A(0, math.pi, 0), theme[2], SM, world, { CastShadow = false })
			local g = new("SurfaceGui", { Face = Enum.NormalId.Front, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(50, 170) }, p)
			local bottom = new("Frame", { Name = "Bottom", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = theme[2] }, g)
			local top = new("Frame", { Name = "Top", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = theme[1], ZIndex = 2 }, g)
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.18, 0.1), NumberSequenceKeypoint.new(0.72, 1), NumberSequenceKeypoint.new(1, 1) }) }, top)
			table.insert(walls, bottom)
			table.insert(walls, top)
		end
		local lid = part(V(260, 1, 260), O * CF(0, 119, 0), theme[1], SM, world, { CastShadow = false })
		local g = new("SurfaceGui", { Face = Enum.NormalId.Bottom, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(50, 50) }, lid)
		table.insert(walls, new("Frame", { Name = "Top", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = theme[1] }, g))
		-- the ground: loose blocks, so it can jump
		local s = 4.4
		for x = -6, 6 do
			for z = -6, 6 do
				local d = math.sqrt(x * x + z * z)
				if d < 6.3 then
					local h = if d > 4.6 then rng:NextNumber(0, 1.6) else 0
					local tone = rng:NextNumber(-0.1, 0.1)
					local grass = theme[3]:Lerp(BLACK, 0.1):Lerp(if tone > 0 then WHITE else BLACK, math.abs(tone))
					local home = O * CF(x * s, -0.6 + h, z * s)
					table.insert(tiles, { p = part(V(s - 0.12, 1.2, s - 0.12), home, grass, SM, world), home = home, far = d * s })
					local deep = rng:NextNumber(3, 6) + math.max(0, 5 - d) * 1.6
					local under = O * CF(x * s, -1.2 - deep / 2 + h, z * s)
					table.insert(tiles, { p = part(V(s - 0.12, deep, s - 0.12), under, theme[4]:Lerp(BLACK, rng:NextNumber(0, 0.18)), SM, world), home = under, far = d * s })
				end
			end
		end
		-- tufts and stones on the rim
		for i = 1, 16 do
			local a = -math.rad(230) + i / 16 * math.rad(280) + rng:NextNumber(-0.1, 0.1) -- none between you and the camera
			local r = rng:NextNumber(18, 24)
			local at = O * CF(math.cos(a) * r, 0.4, math.sin(a) * r - 1) * A(0, rng:NextNumber(0, 6), 0)
			if i % 3 == 0 then
				local w = rng:NextNumber(2, 3.6)
				part(V(w, w * 0.8, w * 0.9), at * A(0.1, 0, 0.15), theme[4]:Lerp(WHITE, 0.25), SM, world)
			else
				for j = -1, 1 do
					part(V(0.7, rng:NextNumber(2, 4), 0.35), at * CF(j * 0.8, 1, 0) * A(0, j, j * -0.3), theme[3]:Lerp(if j == 0 then WHITE else BLACK, 0.16), SM, world)
				end
			end
		end
	end
	local waveAt, wavePower = -10, 0
	local lift = 0 -- 0..1: the ground comes loose and floats
	steps.ground = function()
		local t = clock - waveAt
		if t > 1.4 and lift <= 0 then
			return
		end
		local ps, cfs = table.create(#tiles), table.create(#tiles)
		for i, tile in ipairs(tiles) do
			local x = t * 34 - tile.far
			local up = if x > 0 and x < 14 then math.sin(x / 14 * math.pi) * wavePower * math.exp(-tile.far / 26) else 0
			if lift > 0 then -- (the two blocks of one place float together)
				local h = tile.home.Position
				local n = math.noise(h.X * 0.31, h.Z * 0.31, 3.7) + 0.35
				-- never between you and the egg
				local flat = V(cam.pos.X, 0, cam.pos.Z)
				local here = V(h.X, 0, h.Z)
				local along = math.clamp(here:Dot(flat.Unit), 0, 99)
				n *= math.clamp(((here - flat.Unit * along).Magnitude - 5) / 5, 0, 1)
				up += math.max(0, n) * 5 * lift * (0.35 + math.min(1, tile.far / 16)) + math.sin(clock * 3 + h.X) * 0.12 * lift
			end
			ps[i], cfs[i] = tile.p, tile.home * CF(0, up, 0) * A(up * 0.03, 0, up * -0.02)
		end
		workspace:BulkMoveTo(ps, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local function wave(power: number)
		waveAt, wavePower = clock, power
	end
	-- loose pieces: thrown, turning, falling, gone after a moment (moved by hand, all in one go)
	local loose: { any } = {}
	local function fling(p: BasePart, dir: Vector3, life: number)
		p.Parent = world
		p.CastShadow = false
		table.insert(loose, { p = p, from = p.CFrame.Position, rot = p.CFrame.Rotation, dir = dir, born = clock, life = life, turn = V(rng:NextNumber(-12, 12), rng:NextNumber(-12, 12), rng:NextNumber(-12, 12)) })
	end
	steps.loose = function()
		if #loose == 0 then
			return
		end
		local ps, cfs, stay = {}, {}, {}
		for _, x in ipairs(loose) do
			local t = clock - x.born
			if t > x.life then
				x.p:Destroy()
			elseif x.into then -- sucked in, round and round, faster and faster
				local e = (t / x.life) ^ 2.4
				local off = CFrame.Angles(0, e * 2.6, 0) * ((x.from - x.into) * (1 - e))
				table.insert(stay, x)
				table.insert(ps, x.p)
				table.insert(cfs, CF(x.into + off + V(0, math.sin(t / x.life * math.pi) * 1.5, 0)) * x.rot * A(x.turn.X * t, x.turn.Y * t, 0))
			else
				table.insert(stay, x)
				table.insert(ps, x.p)
				local at = x.from + x.dir * t - V(0, 34 * t * t, 0)
				if (at - camera.CFrame.Position).Magnitude < 4 then
					x.born = -100 -- never right in front of the eyes
				end
				table.insert(cfs, CF(at) * x.rot * A(x.turn.X * t, x.turn.Y * t, x.turn.Z * t))
			end
		end
		loose = stay
		workspace:BulkMoveTo(ps, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local function bits(at: Vector3, count: number, colors: { Color3 }, power: number, size: number, material: any?)
		if low then
			count = math.ceil(count * 0.35)
		end
		for i = 1, count do
			local w = size * rng:NextNumber(0.5, 1.3)
			local p = part(V(w, w, w * 0.6), O * CF(at) * A(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), colors[(i % #colors) + 1], material or SM, world)
			local a = rng:NextNumber(0, 2 * math.pi)
			fling(p, V(math.cos(a) * power * rng:NextNumber(0.4, 1), power * rng:NextNumber(0.7, 1.7), math.sin(a) * power * rng:NextNumber(0.4, 1)), rng:NextNumber(0.9, 1.7))
		end
	end
	local function halo(at: Vector3, normal: Vector3, size: number, c: Color3, t: number, thick: number?)
		Shapes.Ring((O * CF(at)).Position, normal, c, size * 0.12, size, t, thick or 26)
	end
	local function ring(y: number, size: number, c: Color3, t: number)
		halo(V(0, y, 0), Vector3.yAxis, size, c, t, 34)
	end
	-- blocks torn from the ground and swallowed by the egg
	local function swallow(count: number, middle: Vector3, life: number)
		for _ = 1, if low then math.ceil(count / 3) else count do
			-- (none from where you look)
			local a, r = math.atan2(cam.pos.Z, cam.pos.X) + rng:NextNumber(0.9, 2 * math.pi - 0.9), rng:NextNumber(9, 20)
			local w = rng:NextNumber(0.4, 1.2)
			local p = part(V(w, w * 0.8, w), O * CF(math.cos(a) * r, 0.3, math.sin(a) * r), if rng:NextNumber() < 0.5 then theme[3]:Lerp(BLACK, 0.35) else theme[4]:Lerp(BLACK, 0.35), SM, world)
			fling(p, Vector3.zero, life * rng:NextNumber(0.7, 1.1))
			loose[#loose].into = (O * CF(middle)).Position
		end
	end
	-- everything holds its breath for a few frames; the avatar too
	local hero: Model? = nil
	local function stop(seconds: number)
		frozen = math.max(frozen, seconds)
		if hero then
			BodyPose.Slow(hero, seconds * 1.4, 0.02)
		end
	end
	local lamp = part(V(1, 1, 1), O * CF(3, 9, 12), WHITE, SM, world, { Transparency = 1 })
	local light = new("PointLight", { Range = 30, Brightness = 0.6, Color = WHITE }, lamp)
	local spark = part(V(0.2, 0.2, 0.2), O * CF(0, 5, 0), WHITE, SM, world, { Transparency = 1 })
	local sparks = new("ParticleEmitter", {
		Texture = GLOW, Rate = 0, LightEmission = 1, LightInfluence = 0, Speed = NumberRange.new(14, 34), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.3, 0.7),
		Drag = 3, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.3), NumberSequenceKeypoint.new(1, 0) }), Transparency = NumberSequence.new(0.2), Color = ColorSequence.new(seam),
	}, spark)

	--------------------------------------------------------------------------- the end
	local ready: { [string]: Model } = {} -- the pets, built behind the cover at the start, so nothing stutters later
	function self.Close(replaced: boolean?)
		if not alive then
			return
		end
		alive = false
		RunService:UnbindFromRenderStep("NG_HatchScene")
		for _, b in ipairs(binds) do
			b:Disconnect()
		end
		if thread and coroutine.status(thread) ~= "running" and coroutine.status(thread) ~= "normal" then
			task.cancel(thread)
		end
		world:Destroy()
		for _, pet in pairs(ready) do
			pet:Destroy()
		end
		gui:Destroy()
		color:Destroy()
		bloom:Destroy()
		if current == self then
			current = nil
		end
		if replaced then
			return
		end
		local c = workspace.CurrentCamera
		c.CameraType = if keep.type == Enum.CameraType.Scriptable then Enum.CameraType.Custom else keep.type
		c.FieldOfView = keep.fov
		c.CFrame = keep.cf
		if keep.walk then
			keep.walk.Enabled = true
		end
		player:SetAttribute("HatchScene", nil)
		for _, g in ipairs(keep.guis) do
			if g.Parent then
				g.Enabled = true
			end
		end
		for _, e in ipairs(keep.effects) do
			e.Enabled = true
		end
		for name, v in pairs(keep.light) do
			(Lighting :: any)[name] = v
		end
		if GuiService.SelectedObject and not GuiService.SelectedObject:IsDescendantOf(game) then
			GuiService.SelectedObject = nil
		end
		options.closed()
	end
	-- the first tap makes it faster, the second shows the pet
	local function hurry()
		if options.skip and not revealed then
			if pace > 1 then
				skipping = true
			end
			pace = 3
		end
	end
	table.insert(binds, tap.Activated:Connect(function()
		hurry()
	end))
	-- dead or gone in the middle of it: the pet is yours already, so just let go of the screen
	table.insert(binds, player.CharacterRemoving:Connect(function()
		self.Close()
	end))
	local living = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if living then
		table.insert(binds, living.Died:Connect(function()
			self.Close()
		end))
	end
	table.insert(binds, UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return then
			hurry()
		end
	end))

	--------------------------------------------------------------------------- your avatar
	local tier = math.clamp(tonumber(info.tier) or 1, 1, #Config.Punches.tiers)
	local punch = Config.Punches.tiers[tier]
	local heroX, heroGoal, heroEase = -10, -9, 12
	local armLong = 3 -- studs from the middle of the body to the fist of a straight punch
	local function act(name: string, seconds: number?)
		if hero then
			BodyPose.Play(hero, name, seconds)
		end
	end
	local function addHero()
		local character = player.Character
		if not character or not character:FindFirstChild("HumanoidRootPart") then
			return
		end
		local was = character.Archivable
		character.Archivable = true
		local clone = character:Clone()
		character.Archivable = was
		if not clone then
			return
		end
		clone.Name = "HatchHero"
		for _, i in ipairs(clone:GetDescendants()) do
			if i:IsA("LuaSourceContainer") or i:IsA("Tool") or i:IsA("ForceField") or i:IsA("BillboardGui") or i:IsA("Highlight") or i:IsA("Sound") or i:IsA("Animator") or i:IsA("ProximityPrompt") or i:IsA("SurfaceGui") or i:IsA("Trail") or i:IsA("Beam") or i:IsA("ParticleEmitter") then
				i:Destroy()
			elseif i:IsA("BasePart") then
				i.CanCollide, i.CanQuery, i.CanTouch, i.Massless = false, false, false, true
				i.LocalTransparencyModifier = 0
			end
		end
		local hum = clone:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			hum.PlatformStand = false
			hum.EvaluateStateMachine = false
		end
		local root = clone:FindFirstChild("HumanoidRootPart") :: BasePart
		root.Anchored = true
		clone:ScaleTo(clone:GetScale() * 1.3)
		if tier > 1 then -- a stronger punch glows
			for _, name in ipairs({ "RightHand", "LeftHand" }) do
				local hand = clone:FindFirstChild(name)
				if hand and hand:IsA("BasePart") then
					local ball = part(V(1, 1, 1) * (1.35 + tier * 0.08), hand.CFrame, punch.color, N, clone, { Shape = Enum.PartType.Ball, Transparency = 0.6, CastShadow = false, Massless = true, Name = "Glove" })
					ball.Anchored = false
					local w = Instance.new("WeldConstraint")
					w.Part0, w.Part1 = hand, ball
					w.Parent = ball
					new("ParticleEmitter", { Texture = GLOW, Rate = if low then 4 else 10 + tier * 5, LightEmission = 1, LightInfluence = 0, Speed = NumberRange.new(0.5, 2), Lifetime = NumberRange.new(0.25, 0.5), Size = NumberSequence.new(0.7 + tier * 0.08, 0), Transparency = NumberSequence.new(0.35, 1), Color = ColorSequence.new(punch.color) }, ball)
				end
			end
		end
		clone.Parent = world
		local stand = root.Size.Y / 2 + (hum and hum.HipHeight or 2)
		local long = 0
		for _, name in ipairs({ "RightUpperArm", "RightLowerArm", "RightHand" }) do
			local piece = clone:FindFirstChild(name)
			long += if piece and piece:IsA("BasePart") then piece.Size.Y else 0.9
		end
		armLong = long * 0.82 + 1.1 -- (parts overlap at the joints; the shoulder comes forward too)
		steps.hero = function(dt)
			heroX += (heroGoal - heroX) * (1 - math.exp(-heroEase * dt))
			root.CFrame = O * CF(heroX, stand, 0.8) * A(0, -math.pi / 2, 0)
		end
		steps.hero(0)
		hero = clone
	end

	--------------------------------------------------------------------------- the pet
	local size, HUGE = 0.86, 1.25
	local species = if type(info.species) == "string" and Config.GetPet(info.species) then info.species else "DuskRabbit"
	local changed = variant ~= nil and variant.id ~= "Normal"
	local petAt, act_ = CF(), CF() -- where it is (in the scene), and its own little act on top
	local mood, turn = 0, 0
	local standing: Model? = nil
	local tall = 1 -- against a usual pet: a flat one is seen from closer by
	local function makePet(kind: string) -- "pet" | "plain" (before its variant shows) | "black"
		local pet = PetLooks.Build(species, if low then 1 else 2, if kind == "pet" then info.variant else nil)
		if kind == "black" then
			PetKit.Shadow(pet)
		end
		pet:ScaleTo(pet:GetScale() * size)
		tall = math.clamp(pet:GetExtentsSize().Y / 8.4, 0.66, 1.15)
		ready[kind] = pet
	end
	local function addPet(kind: string): Model
		if standing then
			standing.Parent = nil
		end
		local pet = ready[kind]
		pet.Parent = world
		standing = pet
		steps.pet = function(_, t)
			PetKit.Pose(pet, O * petAt * A(0, turn, 0) * act_, t, mood)
		end
		steps.pet(0, clock)
		return pet
	end
	-- What it does when it has landed, by the way it is built: { seconds, when it thumps, where it is at 0..1 }
	local function hop(u: number, from: number, to: number, high: number): number
		local s = math.clamp((u - from) / (to - from), 0, 1)
		return 4 * s * (1 - s) * high
	end
	local function ease(u: number, from: number, to: number): number
		local s = math.clamp((u - from) / (to - from), 0, 1)
		return s * s * (3 - 2 * s)
	end
	local fly = { 1.7, { 0.97 }, function(u: number): CFrame -- up, once round in the air, down
		return CF(0, 3.4 * (ease(u, 0, 0.3) - ease(u, 0.75, 0.97)), 0) * A(-0.25 * hop(u, 0, 0.4, 1), 2 * math.pi * ease(u, 0.2, 0.8), 0)
	end }
	local rear = { 1.3, { 0.56 }, function(u: number): CFrame -- rears up and comes down hard
		local up = ease(u, 0.05, 0.35) - ease(u, 0.46, 0.56)
		return CF(0, up * 1.6, -up * 1.2) * A(-0.55 * up + 0.12 * hop(u, 0.54, 0.75, 1), 0, 0)
	end }
	local ACTS: { [string]: { any } } = {
		quad = { 1.4, { 0.55 }, function(u: number): CFrame -- crouches, pounces at you
			local crouch = ease(u, 0, 0.18) - ease(u, 0.2, 0.28)
			return CF(0, hop(u, 0.24, 0.55, 3.2) - crouch * 0.3, 2.6 * ease(u, 0.24, 0.55) - 2.6 * ease(u, 0.75, 1)) * A(0.14 * crouch - 0.35 * hop(u, 0.24, 0.42, 1) + 0.3 * hop(u, 0.4, 0.58, 1), 0, 0)
		end },
		bird = fly, bug = fly, lizard = rear, frog = rear, snake = rear,
		ape = { 1.5, { 0.3, 0.55, 0.85 }, function(u: number): CFrame -- stamps left, right, and both
			return CF(0, hop(u, 0.58, 0.85, 3), 0) * A(0, 0, 0.3 * hop(u, 0.05, 0.3, 1) - 0.3 * hop(u, 0.3, 0.55, 1))
		end },
		octo = { 1.4, { 0.95 }, function(u: number): CFrame
			return CF(0, hop(u, 0.1, 0.95, 2.4), 0) * A(0, 4 * math.pi * ease(u, 0.05, 0.95), 0)
		end },
	}
	local look_ = PetLooks.Looks[species]
	local own = ACTS[if look_ and type(look_[1]) == "string" then look_[1] else "quad"] or ACTS.quad

	--------------------------------------------------------------------------- the last picture
	local function endCard(luckLine: string?)
		local egg = Config.GetEgg(info.egg)
		local title = if type(info.title) == "string" then info.title else tostring(info.name)
		local plate = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 478), Size = UDim2.fromOffset(270, 48), ZIndex = 6 }, ui)
		UiKit.Plate(plate, rare, 15, 5)
		UiKit.Text(plate, string.upper(tostring(info.rarity)), 30, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 7 }, true)
		local name = label({ Position = UDim2.new(0.5, 0, 0, 564), TextSize = 62, Text = title, Size = UDim2.fromOffset(1140, 74), TextScaled = true })
		new("UITextSizeConstraint", { MaxTextSize = 62 }, name)
		if info.variant == "Rainbow" or info.variant == "Disco" then
			local g = new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 90, 90)), ColorSequenceKeypoint.new(0.25, rgb(255, 220, 70)), ColorSequenceKeypoint.new(0.5, rgb(90, 255, 140)), ColorSequenceKeypoint.new(0.75, rgb(90, 180, 255)), ColorSequenceKeypoint.new(1, rgb(240, 110, 255)) }) }, name)
			steps.name = function(_, t)
				g.Offset = Vector2.new(math.sin(t) * 0.3, 0)
			end
		elseif variant and variant.id ~= "Normal" then
			name.TextColor3 = variant.color
		end
		pop(name, 1.7)
		local small = {}
		if (tonumber(info.farmBoost) or 0) > 0 then
			table.insert(small, string.format("+%d%% farm work", math.floor(info.farmBoost * 100 + 0.5)))
		end
		if luckLine then
			table.insert(small, luckLine)
		end
		label({ Position = UDim2.new(0.5, 0, 0, 614), TextSize = 25, FontFace = BODY, Text = table.concat(small, "   ·   "), Size = UDim2.fromOffset(1000, 30) }):FindFirstChildOfClass("UIStroke").Thickness = 3
		if info.isNew then
			local new_ = label({ Position = UDim2.new(0.5, 188, 0, 498), Size = UDim2.fromOffset(150, 60), TextSize = 40, Text = "NEW!", TextColor3 = rgb(255, 232, 70), Rotation = 10 })
			pop(new_, 3)
			steps.new = function(_, t)
				new_.Rotation = 10 + math.sin(t * 6) * 5
			end
		end
		local function button(text: string, x: number, w: number, c: Color3, icon: string?, press: () -> ()): TextButton
			local b = UiKit.Button(ui, text, c, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0, 672), Size = UDim2.fromOffset(w, 62), ZIndex = 8 }, press, icon)
			b.Name = if icon then "Again" else "Keep"
			local s = UiKit.ScaleOf(b)
			s.Scale = 0.2
			tween(s, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
			return b
		end
		local coins = options.coins()
		local again = egg ~= nil and not plain and options.again ~= nil and (coins == nil or coins >= egg.price)
		local done = button(if plain then "Nice!" else "Keep", if again then 135 else 0, 230, UiKit.GREEN, nil, function()
			self.Close()
		end)
		if again then
			local b: TextButton
			b = button("Again  " .. commas(egg.price), -125, 260, UiKit.BLUE, "coin", function()
				if self.waiting then
					return
				end
				self.waiting = true
				local words = b:FindFirstChild("Label", true)
				if words then
					words.Text = "..."
				end
				Sounds.Play("cash")
				options.again(egg.id)
				task.delay(2.5, function()
					if alive and self.waiting then
						self.Close() -- the server said no; its message is in the normal screen
					end
				end)
			end)
		end
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = done
		end
	end

	local tier_ = rank -- (short names for the tables of SHOW)
	local function of(name: string): number
		return (SHOW :: any)[name][tier_]
	end
	local fog = new("ParticleEmitter", {
		Texture = SMOKE, Enabled = false, Rate = (if low then 4 else 12) + rank, LightInfluence = 0, Lifetime = NumberRange.new(1.4, 2.4), Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(70, 70),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30), Size = NumberSequence.new(6, 13), ZOffset = -2,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.7), NumberSequenceKeypoint.new(1, 1) }),
	}, part(V(34, 1, 16), O * CF(0, 1, -6), WHITE, SM, world, { Transparency = 1 }))
	-- light that shoots out of the middle of something: a fan of soft beams that turns slowly
	local fan = part(V(0.2, 0.2, 0.2), O * CF(0, 4, 0), WHITE, SM, world, { Transparency = 1 })
	local shafts: { Beam } = {}
	local function makeShafts(count: number, long: number)
		if low then
			count = math.ceil(count / 2)
		end
		local a0 = new("Attachment", {}, fan)
		for i = 1, count do
			local a = (i + rng:NextNumber(-0.35, 0.35)) / count * 2 * math.pi
			local reach = long * rng:NextNumber(0.6, 1.1)
			local a1 = new("Attachment", { Position = V(math.cos(a) * reach, math.sin(a) * reach, rng:NextNumber(-1, 2.5)) }, fan)
			table.insert(shafts, new("Beam", { Attachment0 = a0, Attachment1 = a1, FaceCamera = true, Segments = 1, Width0 = 0.2, Width1 = rng:NextNumber(1.6, 4.4), LightEmission = 1, LightInfluence = 0, Brightness = 1.6, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.45, 0.6), NumberSequenceKeypoint.new(1, 1) }), Enabled = false }, fan))
		end
		steps.fan = function(dt)
			fan.CFrame *= A(0, 0, dt * 0.35)
		end
	end
	local function shine_(count: number, c: Color3)
		for i, b in ipairs(shafts) do
			b.Enabled = i <= count
			b.Color = ColorSequence.new(c:Lerp(WHITE, 0.35), c)
		end
	end
	-- lines of light on the ground, from the middle outward
	local floorLines: { { p: BasePart, far: number } } = {}
	local function makeFloorLines(count: number)
		for i = 1, count do
			local a = (i + rng:NextNumber(-0.3, 0.3)) / count * 2 * math.pi
			local at = V(math.cos(a) * 2.4, 0.07, math.sin(a) * 2.4)
			for s = 1, 4 do
				local b = a + rng:NextNumber(-0.55, 0.55)
				local to = at + V(math.cos(b), 0, math.sin(b)) * rng:NextNumber(2.4, 3.8)
				table.insert(floorLines, { p = part(V(0.42 - s * 0.08, 0.05, (to - at).Magnitude + 0.2), O * CFrame.lookAt((at + to) / 2, to), WHITE, N, world, { Transparency = 1, CastShadow = false }), far = s / 4 })
				at = to
			end
		end
	end
	local function lightFloor(share: number, c: Color3)
		for _, l in ipairs(floorLines) do
			l.p.Color = c
			l.p.Transparency = if l.far <= share + 0.01 then 0 else 1
		end
	end
	-- a crown of blocks high up behind everything, turning (Legendary and Mythic)
	local function crown(radius: number, count: number, c: Color3, way: number)
		local ps = {}
		for i = 1, count do
			ps[i] = part(V(if i % 2 == 0 then 1.2 else 2, if i % 2 == 0 then 6 else 3, 1), O, if i % 3 == 0 then c:Lerp(WHITE, 0.6) else c, N, world, { CastShadow = false })
		end
		local from = clock
		steps["crown" .. radius] = function(_, t)
			local cfs = table.create(count)
			local grown = radius * (1 - (1 - math.min(1, (t - from) / 0.5)) ^ 3)
			for i = 1, count do
				cfs[i] = O * CF(0, 15, -46) * A(0, 0, i / count * 2 * math.pi + (t - from) * 0.25 * way) * CF(0, grown + math.sin(t * 3 + i) * 0.6, 0)
			end
			workspace:BulkMoveTo(ps, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
	-- a pillar of light out of the sky: a white core in a coloured coat
	local function pillar(x: number, z: number, wide: number, c: Color3, holds: number)
		for i, share in ipairs({ 0.45, 1 }) do
			local p = part(V(130, 0.3, 0.3), O * CF(x, 65, z) * A(0, 0, math.pi / 2), if i == 1 then c:Lerp(WHITE, if noFlash then 0.35 else 0.75) else c, N, world, { Shape = Enum.PartType.Cylinder, Transparency = if i == 1 then 0.1 else 0.55, CastShadow = false })
			tween(p, 0.28, { Size = V(130, wide * share, wide * share) }, Enum.EasingStyle.Back)
			task.delay(holds, function()
				tween(p, 0.9, { Size = V(130, 0.1, 0.1), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
		end
	end
	local party = { shine, WHITE, rgb(255, 226, 90), rgb(110, 220, 255), rgb(255, 120, 190) }
	-- every time something heavy comes down
	local function thump(power: number, c: Color3)
		shake, kick = math.max(shake, 0.6 * power), 4 * power
		wave(math.min(power, 1.9)) -- (higher, and the ground hides the pet)
		halo(V(0, 0.4, 0), Vector3.yAxis, 14 + 10 * power, c, 0.5, 30)
		Shapes.Dust((O * CF(0, 0.3, 0)).Position, Vector3.yAxis, theme[3], 6 + math.floor(5 * power), 14 + 8 * power, 2.4 + power, 82)
		Sounds.Play("boom", 1.25 - 0.12 * power, 0.35 + 0.12 * power)
	end
	local function flash(c: Color3, strength: number, t: number)
		fade.BackgroundColor3 = if noFlash then c else c:Lerp(WHITE, 0.75)
		fade.BackgroundTransparency = if noFlash then 0.8 elseif low then 0.55 else 1 - strength
		tween(fade, t, { BackgroundTransparency = 1 })
	end

	local function reveal()
		revealed, skipping, pace, speed = true, false, 1, 1
		steps.shape = nil
		shine_(0, shine)
		fog.Enabled = false
		mood, turn, lift = 0, 0, 0
		sun.OutdoorAmbient = rgb(128, 128, 138)
		color.Brightness, color.Contrast, color.Saturation = 0, 0.06, 0.12
		light.Color, light.Brightness, light.Range = WHITE, 0.9, 34
		sun.Brightness, sun.Ambient = 1.45, rgb(112, 112, 122)
		if rank == 1 and not changed then -- grey would be a dull sky: the egg's own, lighter
			paint(theme[1]:Lerp(WHITE, 0.1), theme[2]:Lerp(WHITE, 0.3), 0.35)
		else
			paint(shine:Lerp(BLACK, 0.45), shine:Lerp(WHITE, 0.35), 0.35)
		end
		pillar(0, -9, of("pillar") * 1.15, rare, if great then 3 else 1.6)
		Sounds.Play("reveal" .. math.clamp(if great then math.max(rank, 4) else rank, 1, 6))
		flash(rare, 0.5, 0.3)
		-- it falls down the light and lands with its whole weight
		petAt = CF(0, 40, 0)
		addPet(if changed then "plain" else "pet")
		cut(V(-3.5, 1.8, 14.5), V(0, 8, 0), 66)
		cam.k = 9
		during(0.26, function(t)
			petAt = CF(0, 40 * (1 - t * t), 0) * A(0.2 * (1 - t), 0, 0)
			cam.look = V(0, 8 - 4 * t, 0)
		end)
		petAt = CF()
		thump(1.4 + rank * 0.45, rare)
		fx.Land(rank, rare)
		stop(0.05 + rank * 0.01)
		flash(rare, 0.45 + rank * 0.05, 0.3)
		if rank >= 3 then
			if #floorLines == 0 then
				makeFloorLines(3 + rank * 2)
			end
			lightFloor(1, rare:Lerp(WHITE, 0.2))
		end
		bits(V(0, 1, 0), 6 + rank * 5, { theme[3], theme[4] }, 24 + rank * 2, 1.2)
		if rank >= 3 then
			halo(V(0, 5, 0), Vector3.zAxis, 30 + rank * 8, rare, 0.7, 20)
		end
		-- rays that turn behind the pet
		local back = part(V(1, 1, 1), O * CF(0, 5.5, -9), WHITE, SM, world, { Transparency = 1 })
		local rays = new("BillboardGui", { Size = UDim2.fromScale(48 + rank * 6, 48 + rank * 6), LightInfluence = 0, Adornee = back }, back)
		local img = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.2, 0.2), BackgroundTransparency = 1, Image = RAYS, ImageColor3 = shine:Lerp(WHITE, 0.55), ImageTransparency = 0.25 }, rays)
		tween(img, 0.6, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Back)
		sparks.Color = ColorSequence.new(shine:Lerp(WHITE, 0.4))
		spark.CFrame = O * CF(0, 5, 0)
		sparks:Emit(if low then 14 else 30 + rank * 12)
		bits(V(-9, 2, 3), 10 + rank * 8, party, 30, 0.9)
		bits(V(9, 2, 3), 10 + rank * 8, party, 30, 0.9)
		steps.spin = function(dt)
			img.Rotation += dt * 14
		end
		if rank >= 5 then -- the sky opens, and pillars come down one after another
			crown(24, if low then 12 else 24, rare, 1)
			if rank >= 6 then
				crown(33, if low then 14 else 32, rgb(255, 214, 90), -1)
			end
			task.spawn(function()
				for i = 1, (rank - 4) * 4 do
					task.wait(0.11)
					if not alive then
						return
					end
					local side = if i % 2 == 0 then 1 else -1
					local out = math.ceil(i / 2)
					pillar(side * (6 + out * 6), -14 - out * 3, 3.4, if i % 3 == 0 then rgb(255, 214, 90) else rare, 2.4)
					shake = math.max(shake, 0.9)
					Sounds.Play("boom", 1.3, 0.3)
				end
			end)
		end
		local worn = player:GetAttribute("Look_hatch") -- the hatching look this player wears
		if Cosmetics.HasShow(worn) then
			local show, from = Cosmetics.Show(worn, world, low), clock
			steps.look = function(_, t)
				show(t - from, O)
				if t - from > Cosmetics.ShowSeconds then
					steps.look = nil
				end
			end
		end
		cam.pos, cam.look, cam.fov, cam.k = V(3, 5, 15), V(0, 3 * size * tall, 0), 58, 5
		local start = clock
		steps.orbit = function(_, t)
			local a = math.sin((t - start) * 0.5) * 0.42
			local r = 15 * math.max(1, size * 1.05) * tall
			cam.pos = V(math.sin(a) * r, 5, math.cos(a) * r)
			cam.look = V(0, 3 * size * tall, 0)
			turn = math.sin((t - start) * 0.9) * 0.3
			if mood > 0 then
				mood = 0.35 + math.max(0, math.sin(t * 0.8)) * 0.5
			end
		end
		if rank >= 3 or great then
			task.spawn(function()
				for i = 1, 2 + rank do
					task.wait(0.34)
					if not alive then
						return
					end
					local c = party[(i % #party) + 1]
					Sounds.Play("firework", rng:NextNumber(0.95, 1.2), 0.35)
					local at = V(rng:NextNumber(-24, 24), rng:NextNumber(12, 24), -16)
					bits(at, 16, { c, c:Lerp(WHITE, 0.5) }, 20, 0.6, N)
				end
			end)
		end
		pause(0.4)

		-- a variant, and Huge: the pet stands there, shivers, and is hit once more
		local function second(word: string, c: Color3, change: () -> ())
			Sounds.Play("breath", 2.2)
			swallow(6, V(0, 4, 0), 0.45)
			during(0.42, function(t)
				act_ = CF(math.sin(t * 90) * 0.14 * t, 0, 0)
				cam.fov = 58 - 12 * t
			end)
			act_ = CF()
			cam.fov = 58
			change()
			thump(2.4, c)
			stop(0.08)
			flash(c, 0.6, 0.4)
			halo(V(0, 5, 0), Vector3.zAxis, 44, c, 0.6, 30)
			sparks.Color = ColorSequence.new(c:Lerp(WHITE, 0.3))
			sparks:Emit(if low then 16 else 60)
			bits(V(0, 5, 1), 26, { c, WHITE, c:Lerp(WHITE, 0.5) }, 30, 0.8, N)
			Sounds.Play("step", 1.1)
			local l = label({ Position = UDim2.new(0.5, 0, 0, 120), TextSize = 108, Size = UDim2.fromOffset(1200, 130), Text = word, TextColor3 = c, Rotation = -3 })
			pop(l, 2.6)
			pause(0.75)
			local edge = l:FindFirstChildOfClass("UIStroke")
			tween(l, 0.2, { TextTransparency = 1 })
			tween(edge, 0.2, { Transparency = 1 })
		end
		if changed and variant then
			second(string.upper(variant.name) .. "!", variant.color, function()
				addPet("pet")
			end)
		end
		if info.huge == true then
			local pet = ready.pet
			local one = pet:GetScale() / size
			second("HUGE!", rgb(255, 214, 90), function()
				task.spawn(function() -- three pumps
					for i = 1, 3 do
						size = 0.86 + (HUGE - 0.86) * i / 3
						if not alive or not pet.Parent then
							return
						end
						pet:ScaleTo(one * size)
						task.wait(0.09)
					end
				end)
			end)
		end
		-- its own little act
		local from, seconds, thumps = clock + 0.15, own[1], table.clone(own[2])
		steps.act = function(_, t)
			local u = (t - from) / seconds
			if u >= 1 then
				steps.act = nil
				act_ = CF()
				mood = 0.4
				return
			elseif u > 0 then
				local at: CFrame = own[3](u)
				act_ = CF(at.Position * size) * at.Rotation
				if thumps[1] and u >= thumps[1] then
					table.remove(thumps, 1)
					thump(1.3, shine)
				end
			end
		end
	end

	local function show()
		-- cover first, then the building work, a piece per frame
		RunService.RenderStepped:Wait()
		RunService.RenderStepped:Wait()
		buildPlace()
		RunService.RenderStepped:Wait()
		makePet("pet")
		if changed then
			RunService.RenderStepped:Wait()
			makePet("plain")
		end
		if oneIn then
			RunService.RenderStepped:Wait()
			makePet("black")
		end
		RunService.RenderStepped:Wait()
		if plain then
			reveal()
			endCard(nil)
			task.wait(12)
			self.Close()
			return
		end
		------------------------------------------------------------------ the egg, moved piece by piece
		local egg = EggLooks.Build(info.egg, if low then 1 else 2)
		local scale = egg:GetScale()
		local bottom = egg:GetPivot()
		local pieces: { BasePart }, homes: { CFrame } = {}, {}
		local rows, sum = 0, 0
		for _, p in ipairs(egg:GetDescendants()) do
			if p:IsA("BasePart") then
				table.insert(pieces, p)
				table.insert(homes, bottom:ToObjectSpace(p.CFrame))
				if p:GetAttribute("Ring") == 4 then
					rows += 1
					sum += homes[#homes].Position.Y
				end
			end
		end
		local middle = V(0, sum / math.max(1, rows) + 0.39 * scale, 0) -- the middle of the shell itself, without its crown
		local eggR = 5.9 * scale
		-- inside it is light: seen as soon as the plates move apart
		local core = part(V(1, 1, 1), O, seam:Lerp(WHITE, 0.4), N, egg, { CastShadow = false })
		new("SpecialMesh", { MeshType = Enum.MeshType.Sphere, Scale = V(8.6, 12.4, 8.6) * scale }, core)
		table.insert(pieces, core)
		table.insert(homes, CF(middle))
		-- cracks of light: jagged paths over the shell, dark until they break open one after another
		local cracks: { BasePart } = {}
		local function onShell(a: number, v: number): Vector3
			local r = (shellWidth((v * 7.8 + 7.8) / 15.6) + 0.6) * scale
			return middle + V(math.sin(a) * r, v * 7.8 * scale, math.cos(a) * r)
		end
		local paths = if low then math.ceil(of("cracks") / 2) else of("cracks")
		for i = 1, paths do
			local a, v = -0.95 + rng:NextNumber(-0.2, 0.2), 0.12 -- the first ones start where the fist lands
			if i > 3 then
				a, v = rng:NextNumber(-1.5, 1.5), rng:NextNumber(-0.7, 0.7)
			end
			local da, dv = (if a > 0 then -1 else 1) * rng:NextNumber(0.08, 0.24), (if i % 2 == 0 then 1 else -1) * rng:NextNumber(0.08, 0.2)
			for s = 1, 6 do -- a sharp zigzag
				local zig = if s % 2 == 0 then 1 else -1
				local a2, v2 = a + da + zig * rng:NextNumber(0.06, 0.16), math.clamp(v + dv + zig * rng:NextNumber(0.03, 0.12), -0.88, 0.88)
				local p1, p2 = onShell(a, v), onShell(a2, v2)
				if (p2 - p1).Magnitude > 0.05 then
					local mid = (p1 + p2) / 2
					local wide = (0.2 - s * 0.022) * (0.85 + rank * 0.05)
					local c = part(V(wide, 0.16, (p2 - p1).Magnitude + 0.1), O, WHITE, N, egg, { Transparency = 1, CastShadow = false })
					table.insert(cracks, c)
					table.insert(pieces, c)
					table.insert(homes, CFrame.lookAt(mid, p2, (mid - middle) * V(1, 0.4, 1)))
				end
				a, v = a2, v2
			end
		end
		local seams: { BasePart } = {}
		for _, p in ipairs(pieces) do
			if p:GetAttribute("Seam") then
				table.insert(seams, p)
			end
		end
		local opened = 0
		local function openCracks(share: number)
			local want = math.min(#cracks, math.floor(#cracks * share + 0.5))
			for i = opened + 1, want do
				cracks[i].Transparency = 0
			end
			opened = math.max(opened, want)
		end
		local eggY, spin, swell, tremble = 105, 0, 0, 0
		local tilt, tiltV, push, pushV, squash, squashV = 0, 0, 0, 0, 0, 0
		steps.egg = function(dt)
			dt = math.min(dt, 0.05)
			tiltV += (-190 * tilt - 9 * tiltV) * dt
			tilt += tiltV * dt
			pushV += (-260 * push - 15 * pushV) * dt
			push += pushV * dt
			squashV += (-420 * squash - 16 * squashV) * dt
			squash += squashV * dt
			local base = O * CF(push + math.noise(wind * 31, 2) * tremble, eggY, math.noise(wind * 31, 8) * tremble) * A(0, spin, 0) * A(0, 0, tilt + math.noise(wind * 27, 4) * tremble * 0.16)
			local up, out = (1 + swell) * (1 - squash), (1 + swell) * (1 + squash * 0.7)
			local cfs = table.create(#pieces)
			for i, h in ipairs(homes) do
				local at = h.Position - middle
				cfs[i] = base * (CF(at.X * out, (middle.Y + at.Y) * up, at.Z * out) * h.Rotation)
			end
			workspace:BulkMoveTo(pieces, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		steps.egg(0)
		egg.Parent = world
		addHero()
		act("HatchGuard")
		local touch = -(eggR + armLong) -- where the avatar stands when its fist meets the shell
		heroX, heroGoal = touch - 2.2, touch - 2.2
		------------------------------------------------------------------ 1 it falls
		local tail = new("ParticleEmitter", { Texture = GLOW, Rate = if low then 30 else 110, LightEmission = 1, LightInfluence = 0, Speed = NumberRange.new(0, 3), Lifetime = NumberRange.new(0.4, 0.8), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 0) }), Transparency = NumberSequence.new(0.35, 1), Color = ColorSequence.new(seam, WHITE) }, spark)
		tween(fade, 0.25, { BackgroundTransparency = 1 })
		Sounds.Play("eggFall")
		cam.pos, cam.k = V(5, 4.4, 20), 30
		camNow.pos, camNow.look = cam.pos, V(0, 90, 0)
		-- we see it from below: two lamps fall with it, so its plates shine, and it burns through the air
		local lamps = {}
		for i, at in { V(7, -9, 13), V(-8, -7, 10) } do
			local p = part(V(0.2, 0.2, 0.2), O, WHITE, N, world, { Transparency = 1, CastShadow = false })
			new("PointLight", { Color = if i == 1 then WHITE else seam:Lerp(WHITE, 0.25), Brightness = if i == 1 then 2.2 else 5, Range = 38, Shadows = false }, p)
			lamps[p] = at
		end
		fx.Lines(seam:Lerp(WHITE, 0.6), 0.3, 1)
		during(1.05, function(t)
			eggY = 105 * (1 - t * t)
			spin = (1 - t) * 9
			spark.CFrame = O * CF(0, eggY + 9, 0)
			for p, at in lamps do
				p.CFrame = O * CF(at + V(0, eggY + 4, 0))
			end
			cam.look = V(0, math.max(4.5, eggY * 0.86), 0)
			cam.fov = 78 - t * 12
		end)
		tail.Enabled = false
		for p in lamps do
			p:Destroy()
		end
		eggY, spin = 0, 0
		cam.look = V(-1.4, 4.4, 0)
		------------------------------------------------------------------ the slam
		if not skipping then
			Sounds.Play("eggLand")
			shake, kick = 3.2, 10
			wave(3.6)
			ring(0.4, 50, seam, 0.6)
			bits(V(0, 1, 0), 34, { theme[3], theme[4], theme[4]:Lerp(BLACK, 0.3) }, 30, 1.3)
			tiltV, squashV = 3, 6
			fx.Slam(seam)
			stop(0.06)
			cam.pos, cam.k, cam.fov = V(-2.4, 6, 20), 7, 58
			pause(0.55)
		end
		------------------------------------------------------------------ 2 your punches
		local charge = math.clamp(tonumber(info.charge) or 0, 0, Config.FightLuck.full)
		local luck = tonumber(info.luck) or 1
		local hits = Config.PunchCount(charge)
		local base = tonumber(info.baseLuck) or luck
		local luckyOnes = if type(info.lucky) == "table" then info.lucky else {}
		local extra = 0
		local plates = {}
		for _, p in ipairs(pieces) do
			if p:GetAttribute("Ring") and not p:GetAttribute("Seam") then
				table.insert(plates, p)
			end
		end
		rng:Shuffle(plates)
		local each = math.floor(#plates * 0.4 / hits)
		local text = label({ Position = UDim2.new(0.5, 0, 0, 96), TextSize = 84, Visible = false })
		local sub = label({ Position = UDim2.new(0.5, 0, 0, 160), TextSize = 26, FontFace = BODY, Visible = false })
		local contact = middle + V(-eggR, 0.6, 0.8)
		cam.pos, cam.look, cam.fov = V(-4.6, 4.2, 15.5), V(-2.7, 4.3, 0), 52
		for i = 1, hits do
			if skipping then
				break
			end
			local last = i == hits
			local isLucky = table.find(luckyOnes, i) ~= nil
			local windup = if isLucky then 0.8 elseif last then 0.62 else 0.27
			-- back on the hind foot, then the whole body goes in
			act(if last then "HatchMega" elseif i % 2 == 1 then "Hit2" else "Hit3", windup * speed / pace)
			heroGoal, heroEase = touch - (if last then 3 else 2.2), 14
			if last then
				cam.pos, cam.look, cam.fov, cam.k = V(-9.5, 2.8, 14), V(-2.8, 4.4, 0), 46, 5
				Sounds.Play("breath", 1.7)
			end
			if isLucky then -- gold runs into the fist: this one is different
				cam.pos, cam.look, cam.fov, cam.k = V(-10.5, 3.2, 9.5), V(touch - 1.4, 4, 0), 40, 6
				Sounds.Play("breath", 1.4)
				Sounds.Play("note", 1.5)
				fx.LuckyCharge(V(touch - 2.6, 4.6, 0.6), windup * 0.72 * speed)
			end
			pause(windup * (if last or isLucky then 0.72 else 0.5))
			Sounds.Play("punchAir", 0.88 + i * 0.05)
			heroGoal, heroEase = touch, 40
			pause(windup * (if last or isLucky then 0.28 else 0.5))
			if skipping then
				break
			end
			local power = (if last then 2 else 1) + i * 0.2
			local at = (O * CF(contact)).Position
			heroX = touch
			tiltV -= 4 + power * 2
			pushV += 16 * power
			squashV -= 5 * power -- pressed in from the side: tall and thin for a moment
			shake, kick = 0.9 + power * 0.7, 5 + power * 4
			stop(if isLucky then 0.3 elseif last then 0.13 else 0.07)
			if not isLucky then
				fx.Punch(contact, power, punch.color, last)
			end
			Shapes.Star(at, punch.color, 4.5 + 2 * power, 0.16)
			Shapes.Ring(at, Vector3.xAxis, WHITE, 1, 5 + 4 * power, 0.26, 34)
			Debris.Needles(at, V(-1, 0.5, 0.5), seam, 6 + math.floor(4 * power), 60, 3, 60)
			Shapes.Dust((O * CF(heroX - 1.4, 0.2, 1)).Position, V(-0.8, 0.6, 0.1), theme[3], 4 + math.floor(2 * power), 16, 1.8, 40)
			if last then
				ring(0.4, 34, WHITE, 0.5)
				bits(V(-2, 1, 1), 14, { theme[3], theme[4] }, 22, 1)
			end
			openCracks(math.min(0.3, 3 / math.max(1, paths)) * i / hits)
			for _, c in ipairs(cracks) do
				c.Color = seam:Lerp(WHITE, 0.35)
			end
			Sounds.Play(if last then "punchMega" else "punchHit", 0.92 + i * 0.03)
			Sounds.Play("crack", 0.9 + i * 0.06)
			Sounds.Play("note", ({ 0.5, 0.63, 0.75, 0.84, 1 })[math.clamp(i, 1, 5)]) -- each punch one note higher
			wave(0.7 + power * 0.7)
			spark.CFrame = O * CF(contact)
			sparks:Emit(if low then 8 else 12 + math.floor(power * 12))
			for _ = 1, each do
				local p = table.remove(plates)
				local where = p and table.find(pieces, p)
				if p and where then
					table.remove(pieces, where)
					table.remove(homes, where)
					local out = (p.Position - (O * CF(middle)).Position).Unit
					fling(p, out * rng:NextNumber(14, 30) + V(0, rng:NextNumber(8, 22), 0), 1.2)
				end
			end
			if isLucky then
				extra += Config.Punches.luckyLuck
			end
			local now = 1 + (base - 1) * i / hits + extra
			text.Visible = true
			text.Text = string.format("LUCK x%.1f", if last then luck else now)
			text.TextColor3 = if luck <= 1 then rgb(226, 232, 244) else rgb(150, 255, 120):Lerp(rgb(255, 196, 40), math.clamp((now - 1) / 3, 0, 1))
			pop(text, 1.5 + i * 0.12)
			if last then
				sub.Visible = true
				sub.Text = if charge >= Config.FightLuck.full then punch.name .. ", full bar!" elseif charge > 0 then punch.name .. ": luck from your fights" else "Win fights to fill your luck"
			end
			if tier > 1 then
				Shapes.Ring(at, V(-1, 0.2, 0.4).Unit, punch.color, 1, 9 + tier * 2.5, 0.34, 30)
			end
			if isLucky then -- everything stops for a moment: this one was lucky
				local gold = rgb(255, 214, 60)
				cut(V(-13, 1.2, 10), V(-3.4, 4.6, 0), 66) -- from below, from the other side, close
				cam.pos, cam.fov, cam.k = V(-9, 1.6, 13), 56, 2.2
				shake, kick = 4.2, 22
				fx.LuckyHit(contact, Config.Punches.luckyLuck)
				local full = text.Text
				text.Text = string.format("LUCK x%.1f", (if last then luck else now) - Config.Punches.luckyLuck)
				ring(5, 44, gold, 0.6)
				wave(2.6)
				sparks.Color = ColorSequence.new(gold)
				sparks:Emit(if low then 14 else 46)
				bits(V(-3, 5, 2), if low then 8 else 26, { gold, WHITE, punch.color }, 30, 0.9)
				Sounds.Play("punchMega", 0.85)
				Sounds.Play("lucky")
				pause(1.22)
				text.Text = full
				pop(text, 2.6) -- the luck arrives in the number
				Sounds.Play("step", 1.3)
				pause(0.2)
				cam.pos, cam.look, cam.fov, cam.k = V(-4.6, 4.2, 15.5), V(-2.7, 4.3, 0), 52, 7
				sparks.Color = ColorSequence.new(seam)
			end
			pause(if last then 0.32 else 0.17)
		end
		------------------------------------------------------------------ 3 the build-up
		local function rarityAt(g: number): Color3
			return if g <= 1 then seam:Lerp(WHITE, 0.35) else options.rarityColor(Config.PetRarities[g].id)
		end
		fan.CFrame = O * CF(middle)
		if not skipping then
			for _, l in ipairs({ text, sub }) do -- nothing to read now, only to look
				tween(l, 0.4, { TextTransparency = 1 })
				tween(l:FindFirstChildOfClass("UIStroke"), 0.4, { Transparency = 1 })
			end
			act("HatchBrace")
			heroGoal, heroEase = touch - 3.4, 6
			local gather = new("ParticleEmitter", {
				Texture = GLOW, Rate = (if low then 14 else 40) + rank * (if low then 5 else 22), LightEmission = 1, LightInfluence = 0, Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				Speed = NumberRange.new(20, 30), Lifetime = NumberRange.new(0.4, 0.55), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = NumberSequence.new(0.9, 0.2), Squash = NumberSequence.new(2), Transparency = NumberSequence.new(1, 0.1),
			}, part(V(28, 28, 28), O * CF(middle), WHITE, SM, world, { Transparency = 1 }))
			makeShafts(of("shafts"), 13 + rank)
			makeFloorLines(2 + rank * 2)
			fog.Enabled, fog.Color = true, ColorSequence.new(theme[1]:Lerp(BLACK, 0.4))
			paint(theme[1]:Lerp(BLACK, 0.86), theme[2]:Lerp(BLACK, 0.8), 0.5)
			sun.Brightness, sun.Ambient, sun.OutdoorAmbient = 0.35, rgb(44, 40, 62), rgb(50, 46, 70)
			color.Contrast, color.Saturation = 0.12, 0.15
			local long = of("build")
			fx.Vortex(3, seam:Lerp(WHITE, 0.2), long * speed + 0.3) -- (its colour never tells the rarity)
			local beats = of("beats")
			Sounds.Play("tension", 2 / ((long + of("breath")) * speed)) -- ends with the break
			local shown = 0
			local far, near = 18, of("near")
			local started = clock
			local lean = 0
			-- the heart: every beat comes sooner than the one before
			local lengths, all = {}, 0
			for i = 1, beats do
				lengths[i] = 0.86 ^ i
				all += lengths[i]
			end
			cam.tight = true
			steps.shape = function(_, t)
				local u = math.clamp((t - started) / (long * speed), 0, 1)
				local a = (0.72 - u) * of("sweep") -- ends where your fist opened it
				local d = far + (near - far) * lean
				cam.pos = V(math.sin(a) * d, middle.Y + 0.4 - 1.6 * u, math.cos(a) * d)
				cam.look = V(0, middle.Y * (1 + swell * 0.8) + 0.3, 0)
			end
			cam.k = 7
			for i = 1, beats do
				if skipping then
					break
				end
				local share = i / beats
				local g = math.max(1, math.ceil(share * rank))
				local c = rarityAt(g)
				local new_ = g > shown
				shown = g
				lean = share
				local strong = 0.5 + share
				fx.Beat(share, g, c, new_ and g > 1, middle)
				-- lub
				Sounds.Play("boom", 0.6 + share * 0.25, 0.3 + 0.35 * share)
				Sounds.Play("crack", 0.8 + share * 0.6, 0.25 + share * 0.35)
				openCracks(0.25 + 0.75 * share)
				lightFloor(share, c)
				for _, p in ipairs(cracks) do
					p.Color = c:Lerp(WHITE, 0.35)
				end
				if new_ and g > 1 then
					for _, p in ipairs(seams) do
						p.Color = c
					end
				end
				core.Color = c:Lerp(WHITE, 0.55)
				shine_(math.ceil(#shafts * share ^ 1.4), c)
				gather.Color = ColorSequence.new(c:Lerp(WHITE, 0.3))
				light.Color, light.Brightness = c, 1 + 2.4 * share
				paint(theme[1]:Lerp(BLACK, 0.88):Lerp(c, 0.05 + 0.12 * share), theme[2]:Lerp(BLACK, 0.86):Lerp(c, 0.12 + 0.3 * share), 0.12)
				squashV -= 4 * strong
				tiltV += (if i % 2 == 0 then 1 else -1) * (2 + 5 * share)
				shake, kick = math.max(shake, 0.25 + 1.1 * share + rank * 0.05), 3 + 6 * share
				tremble = 0.05 + 0.3 * share * share
				swell = of("swell") * share
				if rank >= 4 then
					lift = share * (rank - 3) / 3
				end
				if new_ and g > 1 then -- one rarity further
					halo(middle, Vector3.zAxis, 14 + g * 5, c, 0.5, 26)
					ring(0.4, 20 + g * 6, c, 0.6)
					sparks.Color = ColorSequence.new(c)
					spark.CFrame = O * CF(middle)
					sparks:Emit(if low then 8 else 14 + g * 8)
					kick += 3
				end
				swallow(2 + rank * 2, middle, 0.6)
				local length = lengths[i] / all * long
				pause(length * 0.3)
				-- dub
				squashV += 3 * strong
				pause(length * 0.7)
			end
			------------------------------------------------------------ the held breath
			steps.shape = nil
			if not skipping then
					gather.Enabled = false
				fx.Breath(rare, middle, of("breath") * speed)
				shine_(0, rare)
				Sounds.Play("breath", 0.95 / math.max(of("breath") * speed, 0.3))
				sun.Brightness, sun.Ambient, sun.OutdoorAmbient = 0.05, rgb(16, 14, 24), rgb(18, 16, 26)
				light.Brightness = 0.3
				paint(rgb(4, 3, 9), rgb(9, 7, 16), 0.1)
				local full = swell
				cam.k = 3
				cam.fov = 38
				for _, p in ipairs(seams) do
					p.Color = rare:Lerp(BLACK, 0.75)
				end
				during(of("breath"), function(t)
					swell = full * (1 - t) - 0.07 * t -- everything draws in
					tremble = 0.02
					core.Color = rare:Lerp(WHITE, 0.55):Lerp(BLACK, 0.7 * t)
				end)
			end
		end
		text:Destroy()
		sub:Destroy()
		------------------------------------------------------------------ the break
		if not skipping then
			Sounds.Play("burst")
			Sounds.Play("boom", 0.7, 0.6)
			-- Common is a light grey, which looks like a white flash: it breaks in the egg's own colour.
			-- "Fewer flashes": much darker, and nothing in it is white
			local rare = if rank == 1 then seam else rare
			if noFlash then
				rare = rare:Lerp(BLACK, 0.5)
				for _, p in ipairs(cracks) do
					p.Color = rare
				end
			end
			swell, tremble = 0.42 + rank * 0.06, 0
			for _, p in ipairs(seams) do
				p.Color = rare
			end
			core.Color = if noFlash then rare else WHITE
			steps.egg(0)
			sun.Brightness, sun.Ambient, sun.OutdoorAmbient = 0.6, rare:Lerp(BLACK, 0.45), rare:Lerp(BLACK, 0.4)
			light.Color, light.Brightness = rare, if noFlash then 1.5 else 5
			paint(rare:Lerp(BLACK, 0.25), rare:Lerp(WHITE, 0.25), 0.05)
			shine_(#shafts, rare)
			cam.fov, cam.k = 56 + rank * 2, 10
			shake, kick = 2.6 + rank * 0.5, -10 - rank * 3
			local lines = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.4, 0.4), SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundTransparency = 1, Image = RAYS, ImageColor3 = rare:Lerp(WHITE, 0.5), ImageTransparency = if noFlash then 0.75 else 0.2, ZIndex = 3 }, gui)
			tween(lines, 0.45, { Size = UDim2.fromScale(3, 3), Rotation = 35, ImageTransparency = 1 })
			task.delay(0.5, function()
				lines:Destroy()
			end)
			-- a few frames of nothing but plates hanging in the light
			local held = 0.07 + rank * 0.012
			fx.Break(rank, rare, middle)
			stop(held)
			if hero then
				heroGoal, heroEase = -30, 5
			end
			pause(held / speed)
			flash(rare, 0.35 + rank * 0.07, 0.3)
			halo(middle, Vector3.zAxis, 34 + rank * 8, if noFlash then rare else WHITE, 0.55, 40)
			halo(middle, V(0.5, 1, 0.3).Unit, 30 + rank * 6, rare, 0.6, 26)
			ring(0.4, 40 + rank * 8, rare, 0.7)
			lift = 0
			wave(2)
			sparks.Color = ColorSequence.new(rare)
			spark.CFrame = O * CF(middle)
			sparks:Emit(if low then 14 else 40 + rank * 14)
			bits(V(0, 1, 0), 8 + rank * 6, { theme[3], theme[4], rare }, 34, 1.4)
			local heart = (O * CF(middle)).Position
			for i, p in ipairs(pieces) do
				if p ~= core and p.Transparency < 1 and (not low or i % 3 == 0) then
					local out = p.Position - heart
					out = if out.Magnitude > 0.1 then out.Unit else Vector3.yAxis
					local dir = (out + V(0, 0.3, 0.35)) * rng:NextNumber(30, 80)
					if i % 4 == 0 then -- these come at you
						local to = camera.CFrame.Position + V(rng:NextNumber(-5, 5), rng:NextNumber(-3, 4), 0) - p.Position
						dir = to.Unit * rng:NextNumber(50, 85) + V(0, 6, 0)
					end
					fling(p, dir, rng:NextNumber(0.55, 1))
				end
			end
			steps.egg = nil
			egg:Destroy()
			fog.Color = ColorSequence.new(rare:Lerp(WHITE, 0.3))
			fog:Emit(if low then 8 else 22)
			pause(0.3)
		end
		steps.egg = nil
		egg:Destroy()
		cam.tight = false
		steps.hero = nil
		if hero then
			local gone: Model = hero
			hero = nil
			gone:Destroy()
		end
		lightFloor(0, rare)
		------------------------------------------------------------------ 4 who is it?
		local luckLine: string? = nil
		if oneIn then
			if luck > 1 then
				local mine = M.OneIn(info, luck)
				if mine == oneIn then
					luckLine = "1 in " .. commas(oneIn)
				elseif mine then
					luckLine = string.format("1 in %s  (your luck made it 1 in %s)", commas(oneIn), commas(mine))
				end
			else
				luckLine = "1 in " .. commas(oneIn)
			end
		end
		if oneIn and not skipping then
			local black = addPet("black")
			local rim = new("Highlight", { FillTransparency = 1, OutlineColor = WHITE, OutlineTransparency = 0.15, DepthMode = Enum.HighlightDepthMode.Occluded }, black)
			paint(rgb(8, 6, 18), rgb(26, 20, 44), 0.15)
			sun.Brightness, sun.Ambient, sun.OutdoorAmbient = 0.15, rgb(34, 30, 52), rgb(40, 36, 60)
			light.Brightness = 1.2
			fog.Color = ColorSequence.new(rgb(90, 84, 120))
			fan.CFrame = O * CF(0, 5, -4)
			shine_(math.ceil(#shafts * 0.6), rgb(120, 116, 150))
			-- a disc of light behind it, so the shape stands out
			local behind = part(V(1, 1, 1), O * CF(0, 5, -7), WHITE, SM, world, { Transparency = 1 })
			local disc = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = GLOW, ImageColor3 = rgb(170, 164, 210), ImageTransparency = 0.25 }, new("BillboardGui", { Size = UDim2.fromScale(30, 30), LightInfluence = 0, Adornee = behind }, behind))
			local function backlight(c: Color3)
				rim.OutlineColor, light.Color = c, c
				disc.ImageColor3 = c
				shine_(#shafts, c)
				fog.Color = ColorSequence.new(c:Lerp(BLACK, 0.45))
			end
			-- from so close that nobody can tell, then further off; the last one shows all of it
			local views = {
				{ V(3.2, 8.2, 6.4), V(0, 6.6, 1), 42 },
				{ V(-7.5, 1.2, 6.5), V(0, 5, 0), 50 },
				{ V(6.5, 10.5, 7.5), V(0, 4, 0), 48 },
			}
			local shots = of("shots")
			local shot = 0
			local number = label({ Position = UDim2.new(0.5, 0, 0, 122), Size = UDim2.fromOffset(1160, 96 + rank * 9), TextScaled = true, Text = "1 in 1" })
			new("UITextSizeConstraint", { MaxTextSize = 92 + rank * 8 }, number)
			local word = label({ Position = UDim2.new(0.5, 0, 0, 208 + rank * 5), TextSize = 56 + rank * 3, Rotation = -3 })
			pop(number, 0.3)
			local power = math.log10(oneIn)
			local on, ticked = 0, 0
			local function climb(t: number)
				-- slow at first, then it runs, and it lands exactly on the true number
				local n = math.floor(10 ^ (power * t ^ 0.85) + 0.5)
				if t >= 1 then
					n = oneIn
				end
				number.Text = "1 in " .. commas(n)
				local sound = math.floor(t * (6 + power * 5))
				if sound > ticked then
					ticked = sound
					Sounds.Play("tick", 0.8 + t * power * 0.22)
				end
				return n
			end
			cam.k = 5
			during(of("count"), function(t)
				local n = climb(t)
				local now = math.min(shots, 1 + math.floor(t * shots))
				local view = if now == shots then { V(0.4, 4, 17.5 * tall), V(0, 5 * tall, 0), 54 } else views[now]
				if now ~= shot then
					shot = now
					cut(view[1] * V(1, size, 1), view[2] * V(1, size, 1), view[3])
					shake, kick = 0.8 + rank * 0.12, 6
					Sounds.Play("boom", 0.75 + now * 0.08, 0.4)
				end
				local inside = t * shots - (now - 1)
				cam.pos = view[1] * V(1, size, 1) * (1 + 0.14 * inside)
				turn = -0.35 + t * 0.35
				shake = math.max(shake, t * power * 0.08)
				local nextStep = STEPS[on + 1]
				while nextStep and n >= nextStep.at do
					on += 1
					word.Text, word.TextColor3, number.TextColor3 = nextStep.text, nextStep.color, nextStep.color
					pop(word, 2.4)
					pop(number, 1.4)
					backlight(nextStep.color)
					paint(rgb(8, 6, 18):Lerp(nextStep.color, 0.12 + on * 0.03), rgb(26, 20, 44):Lerp(nextStep.color, 0.3 + on * 0.07), 0.2)
					shake, kick = 0.9 + on * 0.5, -8 - on * 1.5
					sparks.Color = ColorSequence.new(nextStep.color)
					spark.CFrame = O * CF(0, 4, -3)
					sparks:Emit(if low then 6 else 14 + on * 8)
					ring(0.4, 26 + on * 8, nextStep.color, 0.6)
					stop(0.05)
					Sounds.Play("step", 0.8 + on * 0.1)
					nextStep = STEPS[on + 1]
				end
			end)
			pop(number, 1.35)
			shake = math.max(shake, 1)
			-- the shape crouches, and is gone upward
			local calm = of("calm")
			cam.fov, cam.k = 44, 3
			pause(calm * 0.6)
			Sounds.Play("punchAir", 0.7)
			during(calm * 0.4, function(t)
				petAt = CF(0, 46 * t * t, 0)
			end)
			number:Destroy()
			word:Destroy()
			behind:Destroy()
		end
		------------------------------------------------------------------ 5 there it is
		reveal()
		endCard(luckLine)
		task.wait(22)
		self.Close()
	end
	thread = task.spawn(function()
		local ok, err = xpcall(show, debug.traceback)
		if not ok then
			warn("[HatchScene] " .. tostring(err))
			self.Close()
		end
	end)
	self.Seconds = (if plain then 2 else 5 + 2.2 * (if type(info.lucky) == "table" then #info.lucky else 0) + SHOW.build[rank] + SHOW.breath[rank] + SHOW.count[rank] + SHOW.calm[rank]) * speed + (if changed then 1.2 else 0) + (if info.huge == true then 1.2 else 0)
	return self
end

return M
