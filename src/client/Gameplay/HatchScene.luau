--!nonstrict
-- D-123: opening an egg, as a 3D scene (SUCCESS_PLAN A3). Only a show: the server chose the pet,
-- the variant and the luck already (Pets.Hatch), and the number shown is the pet's true chance.
--   1 the egg falls from the sky and slams into the ground
--   2 your own avatar punches it, once for every quarter of the Fight Luck bar: "LUCK x2.4"
--   3 the world goes dark, the egg glows and bursts
--   4 a black shape, and "1 in 6 ... 1 in 5,900": the number climbs to the true chance, never past it
--   5 light, colour, name, NEW, and the buttons Again and Keep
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

local player = Players.LocalPlayer
local M = {}
local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local N, SM = Enum.Material.Neon, Enum.Material.SmoothPlastic
local O = CF(0, 4000, 0)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local RAYS, GLOW = "rbxassetid://114860366098923", "rbxassetid://90327563459576"
local BIG = Font.new("rbxasset://fonts/families/BuilderExtended.json", Enum.FontWeight.ExtraBold)
local BODY = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)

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
	camera.CameraType = Enum.CameraType.Scriptable
	local color = new("ColorCorrectionEffect", { Name = "NG_HatchColor" }, Lighting)
	local bloom = new("BloomEffect", { Name = "NG_HatchBloom", Intensity = 0.3, Size = 24, Threshold = 1.6 }, Lighting)
	local world = new("Folder", { Name = "NG_HatchScene" }, workspace)

	--------------------------------------------------------------------------- the screen parts
	local gui = new("ScreenGui", { Name = "HatchGui", IgnoreGuiInset = true, DisplayOrder = 60, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
	local ui = new("Frame", { Name = "Center", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(1280, 720), ZIndex = 5 }, gui)
	local uiScale = new("UIScale", {}, ui)
	local tap = new("TextButton", { Name = "Tap", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Modal = true, ZIndex = 1 }, gui)
	local fade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = theme[1], BackgroundTransparency = 0, ZIndex = 20 }, gui)
	local function fit()
		local s = camera.ViewportSize
		uiScale.Scale = math.clamp(math.min(s.X / 1180, s.Y / 700), 0.42, 1.35)
	end
	fit()
	table.insert(binds, camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit))
	local function label(props: any): TextLabel
		local l = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, TextColor3 = WHITE, FontFace = BIG, TextSize = 60, Text = "", ZIndex = 6, Size = UDim2.fromOffset(1100, 90) }, ui)
		new("UIStroke", { Thickness = 6, Color = rgb(24, 12, 40), LineJoinMode = Enum.LineJoinMode.Round }, l)
		new("UIScale", {}, l)
		for k, v in pairs(props) do
			(l :: any)[k] = v
		end
		return l
	end
	local function pop(l: GuiObject, from: number)
		local s = l:FindFirstChildOfClass("UIScale") :: UIScale
		s.Scale = from
		tween(s, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
	end

	--------------------------------------------------------------------------- moving things
	local cam = { pos = V(4, 1.5, 16), look = V(0, 60, 0), fov = 70, k = 6 }
	local camNow = { pos = cam.pos, look = cam.look, fov = cam.fov }
	local shake, kick = 0, 0
	local clock = 0
	local steps: { [any]: (number, number) -> () } = {} -- run every frame
	-- the scene has its own light, whatever the time of day is down there
	local sun = { ClockTime = 13.2, Brightness = 1.9, Ambient = rgb(96, 96, 108), OutdoorAmbient = rgb(118, 118, 130), ExposureCompensation = 0 }
	local function step(dt: number)
		dt = math.min(dt, 0.1)
		for name, v in pairs(sun) do
			(Lighting :: any)[name] = v
		end
		clock += dt
		for _, f in pairs(steps) do
			f(dt, clock)
		end
		local a = 1 - math.exp(-cam.k * dt)
		camNow.pos = camNow.pos:Lerp(cam.pos, a)
		camNow.look = camNow.look:Lerp(cam.look, a)
		camNow.fov += (cam.fov - camNow.fov) * a
		shake *= math.exp(-7 * dt)
		kick *= math.exp(-9 * dt)
		local s = if options.shake == false then 0 else shake
		local wide = math.clamp(1.5 / math.max(0.3, camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)), 1, 1.9) -- an upright phone stands further back
		local shape = camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
		if shape > 1.7 then -- a low wide phone too, so no head is cut off
			wide = math.clamp(shape / 1.5, 1, 1.32)
		end
		local pos = camNow.look + (camNow.pos - camNow.look) * wide
		camera.CFrame = CFrame.lookAt((O * CF(pos)).Position, (O * CF(camNow.look)).Position) * CF((math.noise(clock * 23, 1) * s), (math.noise(clock * 23, 9) * s), 0) * A(0, 0, math.noise(clock * 19, 5) * s * 0.03)
		camera.FieldOfView = math.clamp(camNow.fov - kick, 15, 100)
	end
	RunService:BindToRenderStep("NG_HatchScene", Enum.RenderPriority.Last.Value, step)
	-- waits; a skip makes every wait before the reveal end at once
	local function pause(t: number)
		t *= speed
		local passed = 0
		while passed < t and not skipping do
			passed += RunService.RenderStepped:Wait()
		end
	end
	local function during(t: number, f: (number) -> ())
		t *= speed
		local passed = 0
		while passed < t and not skipping do
			f(passed / t)
			passed += RunService.RenderStepped:Wait()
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
	steps.ground = function()
		local t = clock - waveAt
		if t > 1.4 then
			return
		end
		local ps, cfs = table.create(#tiles), table.create(#tiles)
		for i, tile in ipairs(tiles) do
			local x = t * 34 - tile.far
			local up = if x > 0 and x < 14 then math.sin(x / 14 * math.pi) * wavePower * math.exp(-tile.far / 26) else 0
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
			else
				table.insert(stay, x)
				table.insert(ps, x.p)
				local at = x.from + x.dir * t - V(0, 34 * t * t, 0)
				if (at - camera.CFrame.Position).Magnitude < 7 then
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
	local function ring(y: number, size: number, c: Color3, t: number)
		local p = part(V(0.5, 4, 4), O * CF(0, y, 0) * A(0, 0, math.pi / 2), c, N, world, { Shape = Enum.PartType.Cylinder, Transparency = 0.35, CastShadow = false })
		tween(p, t, { Size = V(0.2, size, size), Transparency = 1 }, Enum.EasingStyle.Quart)
		task.delay(t, function()
			p:Destroy()
		end)
	end
	local lamp = part(V(1, 1, 1), O * CF(3, 9, 12), WHITE, SM, world, { Transparency = 1 })
	local light = new("PointLight", { Range = 30, Brightness = 0.6, Color = WHITE }, lamp)
	local spark = part(V(0.2, 0.2, 0.2), O * CF(0, 5, 0), WHITE, SM, world, { Transparency = 1 })
	local sparks = new("ParticleEmitter", {
		Texture = GLOW, Rate = 0, LightEmission = 1, LightInfluence = 0, Speed = NumberRange.new(14, 34), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.3, 0.7),
		Drag = 3, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.3), NumberSequenceKeypoint.new(1, 0) }), Transparency = NumberSequence.new(0.2), Color = ColorSequence.new(seam),
	}, spark)

	--------------------------------------------------------------------------- the end
	local ready: { [boolean]: Model } = {} -- the pets, built behind the cover at the start, so nothing stutters later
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
	table.insert(binds, tap.Activated:Connect(function()
		if options.skip and not revealed then
			skipping = true
		end
	end))
	table.insert(binds, UserInputService.InputBegan:Connect(function(input)
		if options.skip and not revealed and (input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return) then
			skipping = true
		end
	end))

	--------------------------------------------------------------------------- your avatar
	local tier = math.clamp(tonumber(info.tier) or 1, 1, #Config.Punches.tiers)
	local punch = Config.Punches.tiers[tier]
	local JOINT = { "RightShoulder", "RightElbow", "LeftShoulder", "LeftElbow", "Waist", "Neck", "RightHip", "RightKnee", "LeftHip", "LeftKnee" }
	local function d(x: number, y: number?, z: number?): CFrame
		return A(math.rad(x), math.rad(y or 0), math.rad(z or 0))
	end
	local STANCE = { RightHip = d(-22), RightKnee = d(-24), LeftHip = d(34), LeftKnee = d(-34) }
	local POSE = {
		guard = { RightShoulder = d(62, 0, -8), RightElbow = d(96), LeftShoulder = d(74, 0, 8), LeftElbow = d(84), Waist = d(-6, -14), Neck = d(0, 12), at = 0 },
		backR = { RightShoulder = d(-34, 0, 18), RightElbow = d(118), LeftShoulder = d(84, 0, 6), LeftElbow = d(40), Waist = d(4, -46), Neck = d(0, 42), at = -1.1 },
		hitR = { RightShoulder = d(94, 0, -10), RightElbow = d(4), LeftShoulder = d(-20, 0, -14), LeftElbow = d(104), Waist = d(-14, 44), Neck = d(6, -36), at = 1.5 },
		backL = { LeftShoulder = d(-34, 0, -18), LeftElbow = d(118), RightShoulder = d(84, 0, -6), RightElbow = d(40), Waist = d(4, 46), Neck = d(0, -42), at = -1.1 },
		hitL = { LeftShoulder = d(94, 0, 10), LeftElbow = d(4), RightShoulder = d(-20, 0, 14), RightElbow = d(104), Waist = d(-14, -44), Neck = d(6, 36), at = 1.5 },
		cheer = { RightShoulder = d(168, 0, 22), RightElbow = d(16), LeftShoulder = d(168, 0, -22), LeftElbow = d(16), Waist = d(8), Neck = d(12), at = -2 },
	}
	local pose, poseSpeed = POSE.guard, 16
	local hero: Model? = nil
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
		local followers = clone:FindFirstChild("NightgardenPets")
		if followers then
			followers:Destroy() -- only the avatar, not the pets beside it
		end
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
					local ball = part(V(1, 1, 1) * (1.7 + tier * 0.16), hand.CFrame, punch.color, N, clone, { Shape = Enum.PartType.Ball, Transparency = 0.45, CastShadow = false, Massless = true, Name = "Glove" })
					ball.Anchored = false
					local w = Instance.new("WeldConstraint")
					w.Part0, w.Part1 = hand, ball
					w.Parent = ball
					new("ParticleEmitter", { Texture = GLOW, Rate = if low then 4 else 10 + tier * 5, LightEmission = 1, LightInfluence = 0, Speed = NumberRange.new(0.5, 2), Lifetime = NumberRange.new(0.25, 0.5), Size = NumberSequence.new(0.9 + tier * 0.15, 0), Transparency = NumberSequence.new(0.2, 1), Color = ColorSequence.new(punch.color) }, ball)
				end
			end
		end
		clone.Parent = world
		local joints = {}
		for _, i in ipairs(clone:GetDescendants()) do
			if (i:IsA("Motor6D") or i:IsA("AnimationConstraint")) and table.find(JOINT, i.Name) then
				joints[i.Name] = { joint = i, now = CFrame.identity }
			end
		end
		local stand = root.Size.Y / 2 + (hum and hum.HipHeight or 2)
		local x = -8.6
		steps.hero = function(dt)
			local a = 1 - math.exp(-poseSpeed * dt)
			x += (-7.6 + pose.at - x) * a
			local bob = math.sin(clock * 5) * 0.06
			root.CFrame = O * CF(x, stand - 0.28 + bob, 0.8) * A(0, -math.pi / 2, 0)
			for name, j in pairs(joints) do
				local goal = (pose :: any)[name] or (if pose == POSE.cheer then CFrame.identity else (STANCE :: any)[name]) or CFrame.identity
				j.now = j.now:Lerp(goal, a)
				j.joint.Transform = j.now
			end
		end
		hero = clone
	end

	--------------------------------------------------------------------------- the pet
	local size = if info.huge == true then 1.25 else 0.86
	local petAt = O * CF(0, 0, 0)
	local mood, turn = 0, 0
	local function makePet(black: boolean)
		local species = if type(info.species) == "string" and Config.GetPet(info.species) then info.species else "DuskRabbit"
		local pet = PetLooks.Build(species, if low then 1 else 2, info.variant)
		if black then
			PetKit.Shadow(pet)
		end
		pet:ScaleTo(pet:GetScale() * size)
		ready[black] = pet
	end
	local function addPet(black: boolean): Model
		local pet = ready[black]
		pet.Parent = world
		steps.pet = function(_, t)
			PetKit.Pose(pet, petAt * A(0, turn, 0), t, mood)
		end
		return pet
	end

	--------------------------------------------------------------------------- the last picture
	local function endCard(luckLine: string?)
		local egg = Config.GetEgg(info.egg)
		local title = if type(info.title) == "string" then info.title else tostring(info.name)
		local plate = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 486), Size = UDim2.fromOffset(250, 40), BackgroundColor3 = rare, ZIndex = 6, Rotation = -2 }, ui)
		new("UICorner", { CornerRadius = UDim.new(0, 12) }, plate)
		new("UIStroke", { Thickness = 4, Color = rgb(24, 12, 40) }, plate)
		new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, FontFace = BIG, TextSize = 24, TextColor3 = rgb(24, 12, 40), Text = string.upper(tostring(info.rarity)), ZIndex = 7 }, plate)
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
		local function button(text: string, x: number, w: number, c: Color3): TextButton
			local b = new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0, 672), Size = UDim2.fromOffset(w, 62), BackgroundColor3 = c, FontFace = BIG, TextSize = 26, TextColor3 = WHITE, Text = text, AutoButtonColor = false, ZIndex = 8 }, ui)
			new("UICorner", { CornerRadius = UDim.new(0, 16) }, b)
			new("UIStroke", { Thickness = 5, Color = rgb(24, 12, 40), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
			new("UIStroke", { Thickness = 3, Color = rgb(24, 12, 40), ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, b)
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(196, 196, 206)) }, b)
			local s = new("UIScale", {}, b)
			b.MouseEnter:Connect(function()
				Sounds.Play("hover", 1.4)
				tween(s, 0.15, { Scale = 1.08 }, Enum.EasingStyle.Back)
			end)
			b.MouseLeave:Connect(function()
				tween(s, 0.15, { Scale = 1 })
			end)
			pop(b, 0.2)
			return b
		end
		local coins = options.coins()
		local again = egg ~= nil and not plain and options.again ~= nil and (coins == nil or coins >= egg.price)
		local done = button(if plain then "Nice!" else "Keep", if again then 150 else 0, 220, rgb(60, 140, 240))
		done.Activated:Connect(function()
			Sounds.Play("click")
			self.Close()
		end)
		if again then
			local b = button("Again  " .. commas(egg.price), -110, 270, rgb(62, 190, 70))
			b.Activated:Connect(function()
				if self.waiting then
					return
				end
				self.waiting = true
				b.Text = "..."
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

	local function reveal(old: { Instance })
		revealed, skipping = true, false
		speed = 1
		for _, i in ipairs(old) do
			i:Destroy()
		end
		mood, turn = 1, 0
		sun.OutdoorAmbient = rgb(128, 128, 138)
		addPet(false)
		pose, poseSpeed = POSE.cheer, 12
		color.Brightness, color.Contrast, color.Saturation = 0, 0.06, 0.12
		light.Color, light.Brightness, light.Range = WHITE, 0.9, 34
		sun.Brightness, sun.Ambient = 1.45, rgb(112, 112, 122)
		paint(shine:Lerp(BLACK, 0.45), shine:Lerp(WHITE, 0.35), 0.35)
		fade.BackgroundColor3 = if noFlash then shine else WHITE
		fade.BackgroundTransparency = if noFlash or low then 0.7 else 0.05
		tween(fade, if great then 0.6 else 0.4, { BackgroundTransparency = 1 })
		shake = if great then 2.2 else 1
		wave(if great then 3 else 1.6)
		ring(0.4, 46, shine, 0.8)
		Sounds.Play("chime", 1)
		Sounds.Play("boom", if great then 0.9 else 1.3, if great then 0.9 else 0.4)
		-- rays that turn behind the pet
		local back = part(V(1, 1, 1), O * CF(0, 5.5, -9), WHITE, SM, world, { Transparency = 1 })
		local rays = new("BillboardGui", { Size = UDim2.fromScale(64, 64), LightInfluence = 0, Adornee = back }, back)
		local img = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.2, 0.2), BackgroundTransparency = 1, Image = RAYS, ImageColor3 = shine:Lerp(WHITE, 0.55), ImageTransparency = 0.25 }, rays)
		tween(img, 0.6, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Back)
		-- a pillar of light
		local pillar = part(V(120, 0.5, 0.5), O * CF(0, 60, -13) * A(0, 0, math.pi / 2), shine:Lerp(WHITE, 0.25), N, world, { Shape = Enum.PartType.Cylinder, Transparency = 0.25, CastShadow = false })
		tween(pillar, 0.35, { Size = V(120, if great then 13 else 8, if great then 13 else 8), Transparency = 0.6 }, Enum.EasingStyle.Back)
		task.delay(if great then 2.6 else 0.9, function()
			tween(pillar, 0.6, { Size = V(120, 0.2, 0.2), Transparency = 1 })
		end)
		sparks.Color = ColorSequence.new(shine:Lerp(WHITE, 0.4))
		spark.CFrame = O * CF(0, 5, 0)
		sparks:Emit(if low then 14 else 30 + rank * 12)
		local party = { shine, WHITE, rgb(255, 226, 90), rgb(110, 220, 255), rgb(255, 120, 190) }
		bits(V(-9, 2, 3), 14 + rank * 7, party, 30, 0.9)
		bits(V(9, 2, 3), 14 + rank * 7, party, 30, 0.9)
		steps.spin = function(dt)
			img.Rotation += dt * 14
		end
		local look = player:GetAttribute("Look_hatch") -- the hatching look this player wears
		if Cosmetics.HasShow(look) then
			local show, from = Cosmetics.Show(look, world, low), clock
			steps.look = function(_, t)
				show(t - from, O)
				if t - from > Cosmetics.ShowSeconds then
					steps.look = nil
				end
			end
		end
		cam.pos, cam.look, cam.fov, cam.k = V(3, 5.6, 17 * math.max(1, size)), V(0, 2.6 * size, 0), 58, 9
		kick = 16
		local start = clock
		steps.orbit = function(_, t)
			local a = math.sin((t - start) * 0.5) * 0.42
			local r = 17 * math.max(1, size)
			cam.pos = V(math.sin(a) * r, 5.6, math.cos(a) * r)
			turn = math.sin((t - start) * 0.9) * 0.3
			mood = if t - start < 3 then 1 else 0.35 + math.max(0, math.sin(t * 0.8)) * 0.5
		end
		if great then
			task.spawn(function()
				for i = 1, 3 + rank do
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
		task.delay(0.25, function()
			if alive then
				Sounds.Play(if great then "happy" else "sparkle", 1)
			end
		end)
	end

	local function show()
		-- cover first, then the building work, a piece per frame
		RunService.RenderStepped:Wait()
		RunService.RenderStepped:Wait()
		buildPlace()
		RunService.RenderStepped:Wait()
		makePet(false)
		if oneIn then
			RunService.RenderStepped:Wait()
			makePet(true)
		end
		RunService.RenderStepped:Wait()
		if plain then
			fade.BackgroundColor3 = WHITE
			reveal({})
			task.wait(0.45)
			endCard(nil)
			task.wait(12)
			self.Close()
			return
		end
		------------------------------------------------------------------ 1 it falls
		local egg = EggLooks.Build(info.egg, if low then 1 else 2)
		egg.Parent = world
		addHero()
		local eggY, tilt, tiltV = 105, 0, 0
		local spin = 0
		steps.egg = function(dt)
			tiltV += (-190 * tilt - 9 * tiltV) * dt
			tilt += tiltV * dt
			egg:PivotTo(O * CF(0, eggY, 0) * A(0, spin, 0) * A(0, 0, tilt))
		end
		local tail = new("ParticleEmitter", { Texture = GLOW, Rate = if low then 30 else 110, LightEmission = 1, LightInfluence = 0, Speed = NumberRange.new(0, 3), Lifetime = NumberRange.new(0.4, 0.8), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 0) }), Transparency = NumberSequence.new(0.35, 1), Color = ColorSequence.new(seam, shine) }, spark)
		tween(fade, 0.25, { BackgroundTransparency = 1 })
		Sounds.Play("fall", 0.8)
		cam.pos, cam.k = V(5, 4.4, 20), 30
		camNow.pos, camNow.look = cam.pos, V(0, 90, 0)
		during(1.05, function(t)
			eggY = 105 * (1 - t * t)
			spin = (1 - t) * 9
			spark.CFrame = O * CF(0, eggY + 9, 0)
			cam.look = V(0, math.max(4.5, eggY * 0.86), 0)
			cam.fov = 78 - t * 12
		end)
		tail.Enabled = false
		eggY, spin = 0, 0
		cam.look = V(-1.4, 4.4, 0)
		------------------------------------------------------------------ the slam
		if not skipping then
			Sounds.Play("boom", 1.1)
			Sounds.Play("rock", 0.8)
			shake, kick = 3.2, 10
			wave(3.6)
			ring(0.4, 60, seam, 0.7)
			bits(V(0, 1, 0), 34, { theme[3], theme[4], theme[4]:Lerp(BLACK, 0.3) }, 30, 1.3)
			tiltV = 3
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
		for _, p in ipairs(egg:GetDescendants()) do
			if p:IsA("BasePart") and p:GetAttribute("Ring") and not p:GetAttribute("Seam") then
				table.insert(plates, p)
			end
		end
		rng:Shuffle(plates)
		local each = math.floor(#plates * 0.5 / hits)
		local text = label({ Position = UDim2.new(0.5, 0, 0, 96), TextSize = 84, Visible = false })
		local sub = label({ Position = UDim2.new(0.5, 0, 0, 160), TextSize = 26, FontFace = BODY, Visible = false })
		for i = 1, hits do
			if skipping then
				break
			end
			local last = i == hits
			local right = i % 2 == 1
			pose, poseSpeed = if right then POSE.backR else POSE.backL, 14
			Sounds.Play("swing", 0.8 + i * 0.06)
			if last then
				cam.pos, cam.look, cam.fov, cam.k = V(-9, 3.2, 15), V(-2.4, 4.6, 0), 46, 5
				pause(0.5)
			else
				pause(0.16)
			end
			pose, poseSpeed = if right then POSE.hitR else POSE.hitL, 48
			pause(0.06)
			if skipping then
				break
			end
			tiltV -= 5 + i * 1.6
			shake, kick = 1 + i * 0.45, 5 + i * 1.6
			Sounds.Play("hit", 0.85 + i * 0.05)
			Sounds.Play("crack" .. (i % 3 + 1), 0.9 + i * 0.06)
			Sounds.Play("bell", 0.7 + i * 0.16, 0.5)
			wave(0.7 + i * 0.35)
			spark.CFrame = O * CF(-4, 5, 1.4)
			sparks:Emit(if low then 8 else 16 + i * 6)
			for _ = 1, each do
				local p = table.remove(plates)
				if p then
					local out = (p.Position - (O * CF(0, 5, 0)).Position).Unit
					fling(p, out * rng:NextNumber(14, 30) + V(0, rng:NextNumber(8, 22), 0), 1.2)
				end
			end
			local isLucky = table.find(luckyOnes, i) ~= nil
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
				ring(5, 12 + tier * 3, punch.color, 0.35)
			end
			if isLucky then -- everything stops for a moment: this one was lucky
				local gold = rgb(255, 214, 60)
				local word = label({ Position = UDim2.new(0.5, rng:NextInteger(-60, 60), 0, 236), TextSize = 62, Rotation = -4, TextColor3 = gold, Text = string.format("LUCKY PUNCH! +%.1f", Config.Punches.luckyLuck) })
				pop(word, 2.6)
				shake, kick = 2.4, 14
				ring(5, 44, gold, 0.6)
				wave(2)
				sparks.Color = ColorSequence.new(gold)
				sparks:Emit(if low then 14 else 46)
				bits(V(-3, 5, 2), if low then 8 else 20, { gold, WHITE, punch.color }, 26, 0.9)
				Sounds.Play("chime", 1.25)
				Sounds.Play("happy", 1.25, 0.45)
				Sounds.Play("boom", 1.4, 0.4)
				pause(0.62)
				tween(word, 0.2, { TextTransparency = 1 })
				local edge = word:FindFirstChildOfClass("UIStroke")
				if edge then
					tween(edge, 0.2, { Transparency = 1 })
				end
				sparks.Color = ColorSequence.new(seam)
			end
			pause(if last then 0.32 else 0.15)
			pose, poseSpeed = POSE.guard, 16
		end
		pose = POSE.guard
		------------------------------------------------------------------ 3 dark, glow, burst
		local glow = new("Highlight", { FillColor = WHITE, FillTransparency = 1, OutlineColor = shine, OutlineTransparency = 1, DepthMode = Enum.HighlightDepthMode.Occluded }, egg)
		if not skipping then
			paint(theme[1]:Lerp(BLACK, 0.86), theme[2]:Lerp(BLACK, 0.8), 0.7)
			sun.Brightness, sun.Ambient, sun.OutdoorAmbient = 0.35, rgb(44, 40, 62), rgb(50, 46, 70)
			tween(light, 0.7, { Color = shine, Brightness = 2 })
			Sounds.Play("rumble", 1.2)
			cam.pos, cam.look, cam.fov, cam.k = V(0, 4.6, 19), V(0, 5, 0), 46, 3
			local long = if great then 1.5 else 0.95
			task.delay(math.max(0, long * speed - 0.9), function()
				if alive and not revealed then
					Sounds.Play("rise", 0.9)
				end
			end)
			local beat = 0
			during(long, function(t)
				local want = math.floor(t * t * 7)
				if want > beat then
					beat = want
					tiltV += (if beat % 2 == 0 then 1 else -1) * (2 + beat * 0.7)
					shake = 0.5 + t * 1.1
					Sounds.Play("crack" .. (beat % 3 + 1), 1 + t * 0.4, 0.4 + t * 0.4)
				end
				glow.FillTransparency = 1 - t * t * 0.95
				glow.OutlineTransparency = 1 - t
				cam.fov = 46 - t * 14
			end)
		end
		text:Destroy()
		sub:Destroy()
		steps.egg = nil
		glow:Destroy()
		local shapes: { Instance } = {}
		if not skipping then
			Sounds.Play("boom", 1)
			Sounds.Play("crack1", 0.7)
			shake, kick = 3, -14
			ring(5, 60, shine, 0.6)
			sparks.Color = ColorSequence.new(shine)
			spark.CFrame = O * CF(0, 5, 2)
			sparks:Emit(if low then 12 else 50)
			-- the shell flies apart, past the camera (moved by hand: hundreds of real falling parts are slow)
			local middle = (O * CF(0, 5, 0)).Position
			for i, p in ipairs(egg:GetDescendants()) do
				if p:IsA("BasePart") and (not low or i % 3 == 0) then
					local out = p.Position - middle
					out = if out.Magnitude > 0.1 then out.Unit else Vector3.yAxis
					fling(p, (out + V(0, 0.25, 0.3)) * rng:NextNumber(38, 95), rng:NextNumber(0.5, 0.8))
				end
			end
			task.wait()
		end
		egg:Destroy()
		------------------------------------------------------------------ 4 who is it?
		local luckLine: string? = nil
		if oneIn then
			if luck > 1 then
				local mine = M.OneIn(info, luck)
				if mine then
					luckLine = string.format("1 in %s  (your luck made it 1 in %s)", commas(oneIn), commas(mine))
				end
			else
				luckLine = "1 in " .. commas(oneIn)
			end
		end
		if oneIn and not skipping then
			local black = addPet(true)
			table.insert(shapes, black)
			local rim = new("Highlight", { FillTransparency = 1, OutlineColor = WHITE, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.Occluded }, black)
			local hero_ = hero
			if hero_ then
				steps.hero = nil
				hero_.Parent = nil
			end
			paint(rgb(8, 6, 18), rgb(26, 20, 44), 0.2)
			sun.Brightness, sun.Ambient, sun.OutdoorAmbient = 0.2, rgb(34, 30, 52), rgb(40, 36, 60)
			light.Brightness = 1.2
			local close = V(1.2, 6.6 * size, 7.5 * size)
			local far = V(0.6, 5.2 * size, 21 * size)
			camNow.pos, camNow.look = close, V(0, 5.8 * size, 0)
			cam.look, cam.fov, cam.k = V(0, 4.2 * size, 0), 52, 6
			local number = label({ Position = UDim2.new(0.5, 0, 0, 128), TextSize = 96, Size = UDim2.fromOffset(1200, 110), Text = "1 in 1" })
			local word = label({ Position = UDim2.new(0.5, 0, 0, 224), TextSize = 58, Rotation = -3 })
			pop(number, 0.3)
			local power = math.log10(oneIn)
			local total = 0.75 + 0.62 * power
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
					Sounds.Play("bell", 0.8 + t * power * 0.22, 0.25)
				end
				return n
			end
			local passed = 0
			while passed < total * speed and not skipping do
				local t = passed / (total * speed)
				local n = climb(t)
				cam.pos = close:Lerp(far, t)
				turn = -0.5 + t * 0.5
				shake = math.max(shake, t * power * 0.09)
				local nextStep = STEPS[on + 1]
				if nextStep and n >= nextStep.at then
					on += 1
					word.Text, word.TextColor3, number.TextColor3 = nextStep.text, nextStep.color, nextStep.color
					pop(word, 2.4)
					pop(number, 1.35)
					rim.OutlineColor = nextStep.color
					light.Color = nextStep.color
					paint(rgb(8, 6, 18):Lerp(nextStep.color, 0.12 + on * 0.03), rgb(26, 20, 44):Lerp(nextStep.color, 0.3 + on * 0.07), 0.2)
					shake, kick = 0.9 + on * 0.5, -8 - on * 1.5
					sparks.Color = ColorSequence.new(nextStep.color)
					spark.CFrame = O * CF(0, 4, -3)
					sparks:Emit(if low then 6 else 14 + on * 8)
					ring(0.4, 26 + on * 8, nextStep.color, 0.6)
					Sounds.Play("chime", 0.85 + on * 0.12)
					Sounds.Play("boom", 1.5 - on * 0.1, 0.25 + on * 0.1)
					pause(0.24)
				end
				passed += RunService.RenderStepped:Wait()
			end
			climb(1)
			pop(number, 1.25)
			-- a breath before the light
			local calm = if great then 0.7 else 0.35
			cam.fov, cam.k = 40, 3
			Sounds.Play("rise", 1.1)
			pause(calm)
			number:Destroy()
			word:Destroy()
			if hero_ and alive then
				hero_:Destroy()
			end
		end
		------------------------------------------------------------------ 5 there it is
		if hero then
			steps.hero = nil
			hero:Destroy()
		end
		reveal(shapes)
		task.wait(if great then 0.9 else 0.5)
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
	self.Seconds = (if plain then 2 else 7 + (if oneIn then 0.62 * math.log10(oneIn) else 0)) * speed
	return self
end

return M
