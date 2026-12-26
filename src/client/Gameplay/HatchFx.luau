--!nonstrict
-- The big drawn effects of opening an egg (user, 2026-12-25: "it needs to look cool", and "a lucky punch should
-- look and feel special"): blows, lightning round the egg, a vortex, the break, the landing, and the whole moment
-- of a Lucky Punch. Only drawing on top of HatchScene, which owns the time, the camera and the words.
--   local fx = HatchFx.New({ O, gui, ui, low, noFlash, seam })     positions are in the scene's own space
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Here = script.Parent
local Combat = Here:WaitForChild("Combat")
local Vfx = require(Combat:WaitForChild("Vfx"))
local Art = require(Here:WaitForChild("Art"))
local UiKit = require(Here:WaitForChild("UiKit"))

local M = {}
local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local WHITE, INK, GOLD = Color3.new(1, 1, 1), rgb(16, 10, 30), rgb(255, 196, 44)
local RAYS = "rbxassetid://114860366098923"
local new = UiKit.New
-- what the egg is made of on the way up: sparks, wind, lightning, fire, and both for a Mythic
local MADE = { "Moon", "Moon", "Wind", "Thunder", "Fire", "Thunder" }

function M.New(c: any): any
	local O, gui, ui, low, noFlash = c.O, c.gui, c.ui, c.low, c.noFlash
	local fx = {}
	local function look(color: Color3, tier: number, element: string?)
		return Vfx.Look(element or MADE[math.clamp(tier, 1, 6)], { m = color, l = color:Lerp(WHITE, 0.6), d = color:Lerp(INK, 0.6), g = color }, tier)
	end
	local function at(p: Vector3): Vector3
		return (O * CF(p)).Position
	end
	local function tween(o: Instance, t: number, goal: any, style: any?, dir: any?)
		TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal):Play()
	end

	-- speed lines over the picture
	local lines = new("ImageLabel", { Name = "Lines", BackgroundTransparency = 1, Position = UDim2.fromOffset(-60, -60), Size = UDim2.new(1, 120, 1, 120), Image = Vfx.LINES, ImageRectSize = Vector2.new(512, 512), ImageTransparency = 1, ZIndex = 4 }, gui)
	local lineRun = 0
	function fx.Lines(color: Color3, alpha: number, seconds: number)
		lineRun += 1
		local me = lineRun
		lines.ImageColor3 = color
		lines.ImageTransparency = if noFlash then 1 - (1 - alpha) * 0.4 else alpha
		task.spawn(function()
			local from = os.clock()
			local i = 0
			while me == lineRun and lines.Parent and os.clock() - from < seconds do
				i += 1
				lines.ImageRectOffset = Vector2.new(i % 2, i // 2 % 2) * 512
				task.wait(0.05)
			end
			if me == lineRun and lines.Parent then
				tween(lines, 0.15, { ImageTransparency = 1 })
			end
		end)
	end
	-- one or two frames like a drawing: hard black and one colour
	function fx.Frame(color: Color3, seconds: number)
		if noFlash or low then
			return
		end
		local e = Instance.new("ColorCorrectionEffect")
		e.Name = "HatchFrame"
		e.Saturation, e.Contrast, e.TintColor, e.Brightness = -1, 2.4, color, 0.08
		e.Parent = Lighting
		task.delay(seconds, function()
			e:Destroy()
		end)
	end

	function fx.Slam(color: Color3)
		Vfx.Impact(look(color, 3, "Stone"), at(V(0, 0, 0)), 10)
		fx.Lines(WHITE, 0.35, 0.25)
	end

	-- a punch: power 1 to about 3
	function fx.Punch(p: Vector3, power: number, color: Color3, last: boolean)
		local L = look(color, if last then 5 else 3, "Moon")
		Vfx.Hit(L, at(p), 4.5 + power * 2.2)
		Vfx.Emit("ring", CF(at(p)) * A(0, 0, math.pi / 2), { n = 1, size = 8 + power * 5, life = 0.34, flat = true, color = color, light = 0.7, fade = "none" })
		Vfx.Emit("streak", CF(at(p)) * A(0, 0, math.pi / 2), { n = math.floor(6 + power * 5), size = { 5, 0.8 }, life = { 0.2, 0.36 }, along = true, turn = 90, speed = { 30, 60 }, spread = 62, color = WHITE, light = 1 })
		fx.Lines(WHITE, if last then 0.1 else 0.45, if last then 0.3 else 0.12)
		if last then
			fx.Frame(color:Lerp(WHITE, 0.4), 0.09)
			Vfx.Impact(look(color, 4, "Stone"), at(V(0, 0, 0)), 11, { small = true })
		end
	end

	------------------------------------------------------------------ the Lucky Punch
	-- before it lands: gold runs into the fist, so you know a moment earlier
	function fx.LuckyCharge(p: Vector3, seconds: number)
		local L = look(GOLD, 5, "Moon")
		Vfx.Emit("glint", CF(at(p)), { rate = 60, seconds = seconds, size = { 0.2, 1.6, 0.3 }, life = 0.3, box = V(1, 1, 1) * 13, ball = true, inward = true, speed = 21, spin = 300, color = L.g, light = 0.6, fade = "come" })
		Vfx.Emit("burst", CF(at(p)), { rate = 14, seconds = seconds, size = { 1, 3.4 }, life = 0.2, color = L.g, light = 0.9, fade = "none", near = 2 })
		Vfx.Mark(Vfx.CIRCLES, at(V(p.X, 0, 0)), 6, { cell = Vfx.EMBLEM.flower, color = GOLD, seconds = seconds + 0.5, grow = 0.1, rise = seconds, spin = 0.8, bright = 1.3 })
		Vfx.Light(at(p + V(0, 1, 2)), GOLD, 22, seconds + 0.3, 2.5)
		fx.Lines(GOLD, 0.45, seconds)
	end
	-- it lands
	function fx.LuckyHit(p: Vector3, amount: number)
		fx.Frame(GOLD, 0.13)
		task.delay(if noFlash or low then 0 else 0.1, function()
			if not gui.Parent then
				return
			end
			local L = look(GOLD, 6, "Moon")
			Vfx.Impact(L, at(V(-2, 0, 1)), 13)
			Vfx.Hit(L, at(p), 13)
			for i = 1, if low then 2 else 5 do
				Vfx.After(i * 0.07, function()
					Vfx.Strike(L, at(V((i - 3) * 5, 0, -5 - i % 2 * 3)), 30)
				end)
			end
			fx.Lines(rgb(255, 236, 150), 0.05, 0.5)
		end)
		-- the words, with turning light behind them
		local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.33), Size = UDim2.fromOffset(1000, 200), BackgroundTransparency = 1, Rotation = -5, ZIndex = 8 }, ui)
		local scale = new("UIScale", { Scale = 3.4 }, holder)
		local rays = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(820, 820), BackgroundTransparency = 1, Image = RAYS, ImageColor3 = GOLD, ImageTransparency = if noFlash then 0.6 else 0.25, ZIndex = 1 }, holder)
		local fading: { any } = {}
		local function words(text: string, size: number, y: number, top: Color3, bottom: Color3, edge: number)
			local l = new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, y), Size = UDim2.fromOffset(1000, size), FontFace = UiKit.BIG, TextSize = size, Text = text, TextColor3 = WHITE, ZIndex = 3 }, holder)
			local s = new("UIStroke", { Color = rgb(92, 38, 4), Thickness = edge, LineJoinMode = Enum.LineJoinMode.Round }, l)
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(0.5, top), ColorSequenceKeypoint.new(0.51, bottom), ColorSequenceKeypoint.new(1, bottom) }) }, l)
			table.insert(fading, l)
			table.insert(fading, s)
			return l
		end
		local big = words("LUCKY PUNCH!", 150, -26, rgb(255, 250, 190), rgb(255, 190, 30), 9)
		local plus = words(string.format("+%.1f LUCK", amount), 64, 66, rgb(214, 255, 170), rgb(92, 230, 60), 6)
		plus.Visible = false
		tween(scale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		-- clovers, coins and stars fly out of it
		local bits = {}
		local names = { "luck", "coin", "star", "luck", "gem" }
		for i = 1, if low then 8 else 20 do
			local size = math.random(52, 96)
			local o = Art.Make(ui, Art.Icon(names[i % #names + 1]), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(size, size), ZIndex = 7 })
			local way = i * 2.39996
			bits[i] = { o = o, x = 0, y = 0, vx = math.cos(way) * math.random(380, 860), vy = math.sin(way) * math.random(260, 560) - 420, spin = math.random(-420, 420) }
		end
		local from = os.clock()
		local link
		link = RunService.RenderStepped:Connect(function(dt)
			local t = os.clock() - from
			if t > 1.9 or not holder.Parent then
				link:Disconnect()
				holder:Destroy()
				for _, b in bits do
					b.o:Destroy()
				end
				return
			end
			rays.Rotation = t * 60
			local shake = math.max(0, 1 - t / 0.45) * 12
			big.Position = UDim2.new(0.5, math.random(-100, 100) / 100 * shake, 0.5, -26 + math.random(-100, 100) / 100 * shake)
			if t > 0.32 and not plus.Visible then
				plus.Visible = true
			end
			if plus.Visible then
				plus.TextSize = 64 + 40 * math.max(0, 1 - (t - 0.32) / 0.16)
			end
			for _, b in bits do
				b.vy += 1500 * dt
				b.x += b.vx * dt
				b.y += b.vy * dt
				b.o.Position = UDim2.new(0.5, b.x, 0.36, b.y)
				b.o.Rotation += b.spin * dt
			end
			if t > 1.15 then -- it all runs up into the luck number
				local k = math.clamp((t - 1.15) / 0.24, 0, 1)
				holder.Position = UDim2.fromScale(0.5, 0.33 - 0.2 * k * k)
				scale.Scale = 1 - 0.75 * k * k
				rays.ImageTransparency = 0.25 + 0.75 * k
				for _, o in fading do
					if o:IsA("TextLabel") then
						o.TextTransparency = k * k
					else
						o.Transparency = k * k
					end
				end
				if k >= 1 then
					holder.Visible = false
				end
			end
		end)
	end

	------------------------------------------------------------------ the build-up, the break, the landing
	-- power turns round the egg while it waits
	function fx.Vortex(rank: number, color: Color3, seconds: number)
		Vfx.Mark(Vfx.SWIRL, at(V(0, 0, 0)), 9 + rank * 1.8, { color = color, seconds = seconds, grow = 0.3, rise = seconds * 0.8, spin = 0.55 + rank * 0.12, bright = 1.2 })
		Vfx.Mark(Vfx.CIRCLES, at(V(0, 0, 0)), 8 + rank * 1.4, { cell = Vfx.EMBLEM.paw, color = color:Lerp(WHITE, 0.4), seconds = seconds, grow = 0.2, rise = 0.6, spin = -0.12, bright = 1.3 })
		Vfx.Emit("glint", CF(at(V(0, 0, 0))), { rate = 16 + rank * 6, seconds = seconds, size = { 0.2, 1.3, 0.2 }, life = { 0.8, 1.3 }, box = V(22, 0.4, 22), disc = true, speed = { 9, 20 }, spin = 220, color = color:Lerp(WHITE, 0.3), light = 0.9 })
	end
	-- one heartbeat: share 0 to 1, g = the rarity shown now, fresh = it has just climbed
	function fx.Beat(share: number, g: number, color: Color3, fresh: boolean, middle: Vector3)
		local L = look(color, g)
		Vfx.Emit("ring", CF(at(V(0, 0.5, 0))), { n = 1, size = 16 + 22 * share, life = 0.42, flat = true, color = color, light = 0.6, fade = "none" })
		if g >= 3 then
			Vfx.Emit("swirl", CF(at(V(0, 1.2 + share * 3, 0))), { n = 1, size = { 9, 17 + g * 1.5 }, life = 0.5, flat = true, spin = 620, color = color, light = 0.5, fade = "come" })
		end
		if g == 4 or g == 6 then
			for i = 1, if low then 1 else g // 2 do
				local w = math.random() * 6.28
				Vfx.After(i * 0.06, function()
					Vfx.Strike(L, at(V(math.cos(w) * 11, 0, math.sin(w) * 11 - 4)), 26)
				end)
			end
		end
		if g >= 5 then
			for i = 1, if low then 2 else 5 do
				local w = i / 5 * 6.28 + share * 4
				Vfx.Rise(look(color, g, "Fire"), at(V(math.cos(w) * 10, 0, math.sin(w) * 10 - 1)), 3.6 + share * 2, 2, 1)
			end
		end
		if fresh then -- one rarity further: that has to be felt
			Vfx.Emit("burst", CF(at(middle)), { n = 1, size = { 10, 24 + g * 2 }, life = 0.34, color = color, light = 0.7, fade = "none" })
			Vfx.Emit("ring", CF(at(middle)) * A(math.pi / 2, 0, 0), { n = 1, size = 24 + g * 4, life = 0.45, flat = true, color = color:Lerp(WHITE, 0.4), light = 0.8, fade = "none" })
			fx.Lines(color:Lerp(WHITE, 0.4), 0.3, 0.22)
		end
	end
	function fx.Breath(color: Color3, middle: Vector3, seconds: number)
		Vfx.Emit("streak", CF(at(middle)), { rate = 70, seconds = math.max(0.05, seconds - 0.1), size = { 0.5, 4, 1 }, life = 0.24, box = V(1, 1, 1) * 30, ball = true, inward = true, along = true, turn = 90, speed = 56, color = color:Lerp(WHITE, 0.3), light = 1 })
		fx.Lines(color, 0.55, seconds)
	end
	function fx.Break(rank: number, color: Color3, middle: Vector3)
		fx.Frame(color:Lerp(WHITE, 0.25), 0.06 + rank * 0.012)
		local L = look(color, math.max(3, rank))
		local r = 9 + rank * 1.3
		Vfx.Impact(L, at(V(0, 0, 0)), r)
		Vfx.Emit("burst", CF(at(middle)), { n = 1, size = { 16, 44 + rank * 5 }, life = 0.5, color = color, light = 0.6, fade = "none", near = 1 })
		Vfx.Emit("burst", CF(at(middle)), { n = 1, size = { 9, 27 + rank * 3 }, life = 0.38, color = color:Lerp(WHITE, 0.6), light = 1, fade = "none", near = 2 })
		Vfx.Emit("smoke", CF(at(middle)), { n = 12 + rank * 2, size = { 4, 10 }, life = { 0.5, 1 }, speed = { 16, 38 }, spread = 180, drag = 3, spin = 80, color = color:Lerp(WHITE, 0.55) })
		Vfx.Emit("streak", CF(at(middle)), { n = 18 + rank * 5, size = { 12, 2 }, life = { 0.25, 0.5 }, along = true, turn = 90, speed = { 50, 120 }, spread = 180, color = WHITE, light = 1 })
		fx.Lines(WHITE, 0, 0.4)
		if rank >= 4 then
			for i = 1, if low then 3 else rank * 2 do
				Vfx.After(0.05 + i * 0.05, function()
					local w = i * 2.4
					Vfx.Strike(L, at(V(math.cos(w) * (8 + i), 0, math.sin(w) * 9 - 4)), 36)
				end)
			end
		end
	end
	function fx.Land(rank: number, color: Color3)
		Vfx.Impact(look(color, math.max(2, rank)), at(V(0, 0, 0)), 8 + rank * 1.2)
		fx.Lines(color:Lerp(WHITE, 0.4), 0.15, 0.3)
	end
	return fx
end

return M
