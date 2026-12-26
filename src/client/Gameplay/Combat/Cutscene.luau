--!nonstrict
-- The cutscene of an Epic, Legendary or Mythic ultimate (user, 2026-12-25, D-149), and the short banner of the
-- others. The server decides who is in it and how long the fight stands still (Combat.scene); this only shows it:
--   Epic 1 shot (the pet and the name), Legendary 2 (the eyes first), Mythic 3 (and it leaps right at you).
-- It is played on a small stage high above the map, so nothing of the farm is touched. Whatever happens, the
-- camera and the menus come back: everything ends in finish(), and a second clock calls it too.
--   Cutscene.On(fx)  the server's "scene" message      Cutscene.Banner(id, who, mine)     Cutscene.Playing()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Combat = script.Parent
local Vfx = require(Combat:WaitForChild("Vfx"))
local Ults = require(Combat:WaitForChild("UltLooks"))
local World = require(Combat:WaitForChild("FxWorld"))
local Assets = require(Combat:WaitForChild("FxAssets"))
local UiKit = require(Combat.Parent:WaitForChild("UiKit"))
local Art = require(Combat.Parent:WaitForChild("Art"))
local Settings = require(Combat.Parent:WaitForChild("ClientSettings"))
local Looks = Combat.Parent:WaitForChild("Looks")
local PetKit = require(Looks:WaitForChild("PetKit"))
local PetLooks = require(Looks:WaitForChild("PetLooks"))
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config"))

local M = {}
local player = Players.LocalPlayer
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, clamp, max = math.sin, math.pi, math.clamp, math.max
local WHITE = Color3.new(1, 1, 1)
local new = UiKit.New
local STAGE = V(0, 2600, 2600)
local TURN = A(0, pi, 0)
local STEP = "NightgardenCutscene"

local function K(t: number, from: number, seconds: number): number
	return clamp((t - from) / max(seconds, 1e-3), 0, 1)
end
local function out(k: number): number
	return 1 - (1 - k) ^ 3
end
local function back(k: number): number
	local c = k - 1
	return 1 + 2.7 * c * c * c + 1.7 * c * c
end

----------------------------------------------------------------------------------------------
-- What lies over the picture: two dark bars, speed lines, the name, one flash
----------------------------------------------------------------------------------------------
local function overlay(L: any, name: string, sub: string): any
	local gui = new("ScreenGui", { Name = "CutsceneGui", ScreenInsets = Enum.ScreenInsets.None, ClipToDeviceSafeArea = false, DisplayOrder = 950, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	local o = { gui = gui }
	o.lines = new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = Vfx.LINES, ImageRectSize = Vector2.new(512, 512), ImageColor3 = L.l, ImageTransparency = 0.45, ZIndex = 1 }, gui)
	local function bar(top: boolean)
		local b = new("Frame", { BackgroundColor3 = Color3.fromRGB(12, 9, 24), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, if top then 1 else 0), Position = UDim2.fromScale(0.5, if top then 0 else 1), Size = UDim2.fromScale(1.2, 0.5), Rotation = if top then -2 else -2, ZIndex = 3 }, gui)
		new("Frame", { BackgroundColor3 = L.g, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, if top then 1 else 0), Position = UDim2.fromScale(0, if top then 1 else 0), Size = UDim2.new(1, 0, 0, 7), ZIndex = 3 }, b)
		return b
	end
	o.top, o.bottom = bar(true), bar(false)
	local holder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.74), Size = UDim2.fromScale(0.9, 0.2), Rotation = -4, Visible = false, ZIndex = 5 }, gui)
	o.holder, o.scale = holder, new("UIScale", {}, holder)
	local tall = gui.AbsoluteSize.Y
	local function words(text: string, share: number, at: number, color: Color3, edge: number)
		local l = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromScale(0, at), Size = UDim2.fromScale(1, share), FontFace = UiKit.BIG, Text = text, TextScaled = true, TextColor3 = color, ZIndex = 6 }, holder)
		new("UIStroke", { Color = Color3.fromRGB(16, 10, 30), Thickness = edge, LineJoinMode = Enum.LineJoinMode.Round }, l)
		return l
	end
	o.name = words(string.upper(name), 0.72, 0.28, WHITE, 6)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.45, L.l), ColorSequenceKeypoint.new(1, L.g) }) }, o.name)
	o.sub = words(sub, 0.3, 0, L.g:Lerp(WHITE, 0.35), 3)
	o.flash = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 9 }, gui)
	gui.Parent = player.PlayerGui
	o.tall = tall
	function o.Bars(k: number) -- how much of the picture each bar covers
		o.top.Position = UDim2.fromScale(0.5, k)
		o.bottom.Position = UDim2.fromScale(0.5, 1 - k)
	end
	return o
end

----------------------------------------------------------------------------------------------
-- One scene
----------------------------------------------------------------------------------------------
local now: any = nil

local function finish()
	local s = now
	if not s then
		return
	end
	now = nil
	pcall(RunService.UnbindFromRenderStep, RunService, STEP)
	player:SetAttribute("Cutscene", nil)
	local camera = workspace.CurrentCamera
	if camera and s.keep then
		camera.CameraType = if s.keep.type == Enum.CameraType.Scriptable then Enum.CameraType.Custom else s.keep.type
		camera.CameraSubject = s.keep.subject
		camera.CFrame, camera.FieldOfView = s.keep.cf, s.keep.fov
	end
	for _, g in s.hidden do
		if g.Parent then
			g.Enabled = true
		end
	end
	s.ui.gui:Destroy()
	s.folder:Destroy()
end
M.Stop = finish

local function eyeOf(model: Model): Vector3
	local head = model:FindFirstChild("Head")
	local spots = {}
	for _, p in (head or model):GetDescendants() do -- the light spots in its eyes: small and white
		if p:IsA("BasePart") and p.Material == Enum.Material.Neon and math.min(p.Color.R, p.Color.G, p.Color.B) > 0.9 and p.Size.X < 0.6 and math.abs(p.Position.X - STAGE.X) > 0.2 then
			table.insert(spots, p.Position)
		end
	end
	-- the pair: one left, one right, at the same height and depth; of all pairs the one furthest in front
	local best: Vector3? = nil
	for i, a in spots do
		for q = i + 1, #spots do
			local b = spots[q]
			if (a.X - STAGE.X) * (b.X - STAGE.X) < 0 and math.abs(a.Y - b.Y) < 0.5 and math.abs(a.Z - b.Z) < 0.6 then
				local middle = V(STAGE.X, (a.Y + b.Y) / 2, (a.Z + b.Z) / 2)
				if not best or middle.Z < best.Z then
					best = middle
				end
			end
		end
	end
	if best then
		return best
	end
	local cf, size = model:GetBoundingBox()
	return (cf * CF(0, size.Y * 0.2, size.Z * 0.4)).Position
end

local function play(id: string, variant: string?, seconds: number)
	local L, pet, ult = Ults.Vfx(id), Ults.PetOf(id), Config.Combat.ultimates[id]
	local camera = workspace.CurrentCamera
	if not L or not pet or not ult or not camera then
		return
	end
	finish()
	local calm = Settings.Get("reduceFlashing") == true
	local folder = Instance.new("Folder")
	folder.Name = "NG_Cutscene"
	folder.Parent = workspace
	local s = { folder = folder, hidden = {}, keep = { type = camera.CameraType, cf = camera.CFrame, fov = camera.FieldOfView, subject = camera.CameraSubject } }
	for _, g in player.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled then
			g.Enabled = false
			table.insert(s.hidden, g)
		end
	end
	s.ui = overlay(L, ult.name, string.upper((pet.name or pet.id) .. "  ·  " .. pet.rarity))
	now = s
	player:SetAttribute("Cutscene", true)

	-- the backdrop goes with the camera: deep colour, light in the middle, big turning swirl
	local wall = World.Part("Wall", folder)
	wall.Size = V(300, 170, 0.2)
	local face = new("SurfaceGui", { Face = Enum.NormalId.Back, LightInfluence = 0, Brightness = 1, CanvasSize = Vector2.new(1200, 680), SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, Adornee = wall }, wall)
	local deep = L.d:Lerp(Color3.fromRGB(14, 8, 34), 0.55)
	local sky = new("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, face)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, deep), ColorSequenceKeypoint.new(0.55, L.g:Lerp(deep, 0.35)), ColorSequenceKeypoint.new(0.8, L.g), ColorSequenceKeypoint.new(1, deep) }) }, sky)
	local swirl = new("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(1050, 1050), Image = Vfx.SWIRL, ImageColor3 = L.l, ImageTransparency = 0.45 }, sky)
	local rays = new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = Vfx.LINES, ImageRectSize = Vector2.new(512, 512), ImageColor3 = WHITE, ImageTransparency = 0.35 }, sky)
	-- the ground: one round stone with the emblem of its element
	local ground = World.Part("Ground", folder)
	ground.Shape = Enum.PartType.Cylinder
	ground.Size = V(2, 34, 34)
	ground.CFrame = CF(STAGE - V(0, 1.05, 0)) * A(0, 0, pi / 2)
	ground.Color, ground.Material, ground.Transparency = deep:Lerp(L.g, 0.3), Enum.Material.SmoothPlastic, 0
	Vfx.Mark(Vfx.CIRCLES, STAGE, 13, { cell = Vfx.EMBLEM[L.e.mark], color = L.l, seconds = seconds + 0.3, grow = 0.3, rise = 0.4, spin = 0.15, bright = 1.4 })
	-- light: warm from the front, its own colour from behind
	for i, spot in { { V(-7, 9, -13), WHITE, 1.6 }, { V(9, 6, 9), L.g, 7 }, { V(-9, 5, 9), L.g, 7 } } do
		local p = World.Part("Light" .. i, folder)
		p.CFrame = CF(STAGE + spot[1])
		new("PointLight", { Color = spot[2], Brightness = spot[3], Range = 34, Shadows = false }, p)
	end

	local model = PetLooks.Build(pet.id, 1, variant)
	model:ScaleTo(model:GetScale() * 0.95)
	model.Parent = folder
	local home = CF(STAGE)
	PetKit.Pose(model, home * TURN, 0, 0)
	local eye = eyeOf(model)

	-- the shots: when each begins
	local tier = L.tier
	local eyes = if tier >= 6 then 0.62 elseif tier == 5 then 0.55 else 0
	local leap = if tier >= 6 then seconds - 0.85 else math.huge
	local roar = eyes + 0.34 -- the name slams in, the element bursts out
	local cues = {
		{ 0, function()
			Assets.Sound("ultCharge", nil)
			Vfx.Emit("glint", CF(STAGE + V(0, 4, 0)), { rate = 40, seconds = seconds - 0.2, size = { 0.2, 1.3, 0.2 }, life = 0.5, box = V(1, 1, 1) * 26, ball = true, inward = true, speed = 20, spin = 260, color = L.l, fade = "come" })
			Vfx.Emit(L.e.bit, CF(STAGE), { rate = 30, seconds = seconds - 0.2, size = { 0.3, 1.4, 0.2 }, life = { 0.5, 0.9 }, box = V(26, 0.3, 26), disc = true, speed = { 12, 26 }, spin = 240, color = L.g })
		end },
		{ if eyes > 0 then 0.24 else math.huge, function() -- a spark in its eye
			Vfx.Emit("glint", CF(eye + V(1, 0.3, -1.6)), { n = 1, size = { 0.5, 4.5, 0.2 }, life = 0.36, color = WHITE, light = 1, near = 4, spin = 200, fade = "none" })
			Assets.Sound("bloomReady", nil)
		end },
		{ roar, function()
			local sheet = "el" .. L.name
			Assets.Sound(if L.name == "Leaf" then "elStone" else sheet, nil)
			Assets.Sound("ultimate", nil)
			Vfx.Impact(L, STAGE + V(0, 0, 9), 9)
			Vfx.Rise(L, STAGE + V(-9, 0, 3), 5, 4, 1.3)
			Vfx.Rise(L, STAGE + V(9, 0, 3), 5, 4, 1.3)
			s.kick = os.clock()
			if not calm then
				s.flashAt = os.clock()
			end
		end },
		{ leap, function()
			Assets.Sound("downslam", nil)
			Vfx.Impact(L, STAGE, 8, { small = true })
		end },
		{ if tier >= 6 then seconds - 0.16 else math.huge, function()
			s.flashAt = os.clock() - 0.02
			s.long = true
		end },
	}
	table.sort(cues, function(a, b)
		return a[1] < b[1]
	end)
	local from = os.clock()
	local ui = s.ui
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 20, function()
		local t = os.clock() - from
		if now ~= s or t >= seconds or not folder.Parent then
			finish()
			return
		end
		while cues[1] and t >= cues[1][1] do
			local ok, err = pcall(table.remove(cues, 1)[2])
			if not ok then
				warn("[Cutscene] " .. tostring(err))
			end
		end
		-- the pet: tense, then it rears up and roars; a Mythic then jumps over the camera
		local tense = K(t, 0, roar - 0.05) * (1 - K(t, roar - 0.05, 0.07))
		local loud = back(K(t, roar - 0.05, 0.16)) * (1 - 0.65 * K(t, roar + 0.4, 0.4))
		local place = home * CF(0, -tense * 0.4 + loud * 0.7, tense * 0.8 - loud * 1.2) * A(-tense * 0.1 + loud * 0.24, 0, sin(t * 60) * 0.02 * loud)
		if t >= leap then
			local k = K(t, leap, seconds - leap)
			local jump = k ^ 1.6
			place = home * CF(0, sin(math.min(1, k * 1.05) * pi * 0.62) * 7.5, 6 - jump * 23) * A(0.5 - k * 0.65, 0, sin(k * 5) * 0.12)
		end
		PetKit.Pose(model, place * TURN, t * 1.4, if t > roar then 0.35 else 0)
		-- the camera
		local cf, fov, bars
		if t < eyes then
			local k = t / eyes
			local eye = place * home:PointToObjectSpace(eye) -- it goes with the body
			cf = CFrame.lookAt(eye + V(2 - k * 1.6, -0.1, -13 + k * 2.5), eye + V(0.3 - k * 0.3, -0.15, 0))
			fov, bars = 34 - k * 5, 0.31 - 0.02 * k
		elseif t < leap then
			local long = (if leap < seconds then leap else seconds) - eyes
			local k = out(K(t, eyes, long))
			cf = CFrame.lookAt(STAGE + V(9 - k * 15, 1.4 + k * 1.6, -21 + k * 5.5), STAGE + V(0, 5.4, 0)) * A(0, 0, (0.5 - k) * 0.14)
			fov, bars = 62 - k * 10, 0.09
		else
			local k = K(t, leap, seconds - leap)
			cf = CFrame.lookAt(STAGE + V(0.8, 2.6 + k * 1.5, -17), STAGE + V(0, 5 + k * 3, 0)) * A(0, 0, -0.06)
			fov, bars = 58 + k * 24, 0.07
		end
		if s.kick then
			local k = 1 - K(os.clock() - s.kick, 0, 0.45)
			cf *= CF(sin(t * 71) * 0.35 * k * k, sin(t * 83) * 0.35 * k * k, 0) * A(0, 0, sin(t * 67) * 0.02 * k)
			fov += 9 * k * k
		end
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame, camera.FieldOfView = cf, fov
		wall.CFrame = CF(cf.Position) * cf.Rotation * CF(0, 0, -105)
		swirl.Rotation = t * 130
		local cell = Vector2.new(math.floor(t * 16) % 2, math.floor(t * 8) % 2) * 512
		rays.ImageRectOffset, ui.lines.ImageRectOffset = cell, Vector2.new(512, 512) - cell
		ui.lines.ImageTransparency = if t < eyes then 0.35 elseif t >= leap then 0.2 else 0.6
		-- the words
		ui.Bars(bars * out(K(t, 0, 0.12)) * (1 - K(t, seconds - 0.1, 0.1)))
		local come = K(t, roar, 0.16)
		ui.holder.Visible = come > 0
		ui.scale.Scale = 2.6 - 1.6 * back(come) + 0.05 * K(t, roar + 0.16, seconds)
		ui.name.TextTransparency = 1 - math.min(1, come * 3)
		ui.sub.TextTransparency = 1 - K(t, roar + 0.12, 0.1)
		if s.flashAt then
			local k = K(os.clock() - s.flashAt, 0, if s.long then 0.6 else 0.22)
			ui.flash.BackgroundTransparency = if s.long then 1 - (1 - k) * (if calm then 0.3 else 0.95) else 0.25 + 0.75 * k
		end
	end)
	task.delay(seconds + 0.3, function() -- if the render step ever stops
		if now == s then
			finish()
		end
	end)
end

-- Where I look at the fight from: during a cutscene the camera is far away, but what happens in the fight still counts.
function M.Eye(): Vector3
	return if now and now.keep then now.keep.cf.Position else (workspace.CurrentCamera :: Camera).CFrame.Position
end
function M.Playing(): boolean
	return now ~= nil
end

-- "scene": the fight stands still. Who is in it sees the cutscene; everybody else sees power gather.
function M.On(fx: any)
	local id = string.match(tostring(fx.move), "^ult:(.+)$")
	local seconds = clamp((tonumber(fx.duration) or 0) - 0.12, 0, 3) -- (back in the fight a moment before it goes on)
	if not id or seconds < 0.3 then
		return
	end
	local inIt = false
	for _, who in if type(fx.cast) == "table" then fx.cast else {} do
		if who == player then
			inIt = true
		end
	end
	if inIt then
		play(id, if type(fx.variant) == "string" then fx.variant else nil, seconds)
	else
		local L = Ults.Vfx(id)
		if L and typeof(fx.position) == "Vector3" then
			Vfx.Charge(L, nil, fx.position, seconds)
		end
	end
end

----------------------------------------------------------------------------------------------
-- The banner of a Common, Uncommon or Rare ultimate: it flies across and the fight goes on
----------------------------------------------------------------------------------------------
local banner: any = nil
function M.Banner(id: string, mine: boolean)
	local L, pet, ult = Ults.Vfx(id), Ults.PetOf(id), Config.Combat.ultimates[id]
	if not L or not pet or not ult or L.tier >= 4 then
		return
	end
	if banner then
		banner:Destroy()
	end
	local gui = new("ScreenGui", { Name = "UltBanner", IgnoreGuiInset = true, DisplayOrder = 60, ResetOnSpawn = false }, nil)
	banner = gui
	local side = if mine then 0 else 1 -- mine comes from the left, the enemy's from the right
	local small = (workspace.CurrentCamera :: Camera).ViewportSize.Y < 500
	local high = if small then 58 else 92
	local band = new("CanvasGroup", { AnchorPoint = Vector2.new(side, 0.5), Position = UDim2.fromScale(if mine then -0.6 else 1.6, 0.27), Size = UDim2.new(0.42, 0, 0, high + 50), BackgroundTransparency = 1 }, gui)
	local plate = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1.1, 0, 0, high), Rotation = -3, BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = false }, band)
	local dark = L.d:Lerp(Color3.fromRGB(18, 12, 40), 0.5)
	new("UIGradient", { Rotation = if mine then 0 else 180, Color = ColorSequence.new(L.g, dark), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.75, 0.1), NumberSequenceKeypoint.new(1, 1) }) }, plate)
	local lines = new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = Vfx.LINES, ImageRectSize = Vector2.new(512, 512), ImageTransparency = 0.55, ImageColor3 = L.l }, plate)
	Art.Make(band, Art.Pet(pet.id), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(if mine then 0.16 else 0.84, 0, 0.5, -4), Size = UDim2.fromOffset(high * 1.45, high * 1.45), ZIndex = 3 })
	local words = new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(if mine then 0.6 else 0.4, 0, 0.5, 0), Size = UDim2.new(0.56, 0, 0, high * 0.5), Rotation = -3, FontFace = UiKit.BIG, Text = string.upper(ult.name) .. "!", TextScaled = true, TextColor3 = WHITE, ZIndex = 4 }, band)
	new("UIStroke", { Color = Color3.fromRGB(16, 10, 30), Thickness = if small then 3 else 4 }, words)
	gui.Parent = player.PlayerGui
	UiKit.Tween(band, 0.2, { Position = UDim2.fromScale(if mine then 0 else 1, 0.27) }, Enum.EasingStyle.Back)
	task.spawn(function()
		for i = 1, 14 do
			lines.ImageRectOffset = Vector2.new(i % 2, i // 2 % 2) * 512
			task.wait(0.07)
		end
	end)
	task.delay(0.85, function()
		if gui.Parent then
			UiKit.Tween(band, 0.18, { Position = UDim2.fromScale(if mine then -0.6 else 1.6, 0.27) }, Enum.EasingStyle.Quad)
			task.delay(0.22, function()
				gui:Destroy()
				if banner == gui then
					banner = nil
				end
			end)
		end
	end)
end

return M
