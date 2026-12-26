--!nonstrict
-- Draws the twelve Legendary and Mythic surprises (PET_CATALOGUE.md section 3). The server decides where, when
-- and whom (server Combat/Surprises); every message has a `start` on the shared clock and times in seconds
-- after it, so what you see on the ground is exactly where and when it lands.
-- One language for all: a coloured area with a bright edge fills up until it hurts; warm gold is safe.
-- The sky is never touched: a surprise has its own colour layer and its own things in the sky, all in one
-- folder. When the fight ends early, somebody leaves or the time is over, that folder goes, and the day is back.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Here = script.Parent
local World = require(Here:WaitForChild("FxWorld"))
local Shapes = require(Here:WaitForChild("FxShapes"))
local Vfx = require(Here:WaitForChild("Vfx"))
local Ults = require(Here:WaitForChild("UltLooks"))
local Cutscene = require(Here:WaitForChild("Cutscene"))
local Debris = require(Here:WaitForChild("FxDebris"))
local Settings = require(Here.Parent:WaitForChild("ClientSettings"))
local Looks = Here.Parent:WaitForChild("Looks")
local PetKit = require(Looks:WaitForChild("PetKit"))
local PetLooks = require(Looks:WaitForChild("PetLooks"))
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config"))

local M = {}

local rgb = Color3.fromRGB
local WHITE, GOLD = Color3.new(1, 1, 1), rgb(255, 214, 110)
local UP = Vector3.yAxis
local NEON, PLAIN = Enum.Material.Neon, Enum.Material.SmoothPlastic
local SEE = 150 -- studs: farther fights show nothing
local FADE = 0.35 -- seconds: how fast everything goes at the end
local SKY_FAR = 300 -- studs from the camera to the things in the sky

local shows = {} -- [attacker] = show
local connection = nil
local templates = {} -- [species] = a built pet, copied for every spirit
local acting = nil -- the show whose step runs now
M.Hold = nil -- for pictures: every surprise stands still at this second

local function smooth(k)
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function part(t, a, b) -- 0 to 1 between two times
	return if b > a then math.clamp((t - a) / (b - a), 0, 1) else (if t >= a then 1 else 0)
end

----------------------------------------------------------------------------------------------
-- One surprise that is running
----------------------------------------------------------------------------------------------
local function finish(show)
	if show.endedAt then
		return
	end
	show.endedAt = os.clock()
	for _, d in ipairs(show.folder:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(show.fading, { d, d.Transparency })
		end
	end
end

local function remove(who, show)
	show.folder:Destroy()
	if show.layer then
		show.layer:Destroy()
	end
	if shows[who] == show then
		shows[who] = nil
	end
end

local function step()
	local clock = workspace:GetServerTimeNow()
	for who, show in pairs(shows) do
		local t = M.Hold or clock - show.start
		if not show.endedAt and (t > show.untilT or not who.Parent or not show.folder.Parent) then
			finish(show)
		end
		if show.endedAt then
			local k = (os.clock() - show.endedAt) / FADE
			if k >= 1 then
				remove(who, show)
			else
				for _, f in ipairs(show.fading) do
					f[1].Transparency = f[2] + (1 - f[2]) * k
				end
				if show.layer then
					show.layer.TintColor = show.tintNow:Lerp(WHITE, k)
					show.layer.Brightness = show.dimNow * (1 - k)
				end
			end
		else
			if show.layer then
				local k = smooth(part(t, 0, 0.6)) * (1 - smooth(part(t, show.skyUntil, show.skyUntil + FADE)))
				show.tintNow = WHITE:Lerp(show.tint, k)
				show.dimNow = show.dim * k
				show.layer.TintColor, show.layer.Brightness = show.tintNow, show.dimNow
			end
			acting = show
			for i = #show.acts, 1, -1 do
				local ok, more = pcall(show.acts[i], t)
				if not ok then
					warn("[FxSurprises] " .. tostring(more))
				end
				if not ok or more == false then
					table.remove(show.acts, i)
				end
			end
		end
	end
	if next(shows) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function open(who, fx)
	local folder = Instance.new("Folder")
	folder.Name = "NG_Surprise"
	folder.Parent = workspace
	local show = {
		who = who, start = fx.start, folder = folder, acts = {}, fading = {}, untilT = (tonumber(fx.duration) or 2.5) + 0.1, skyUntil = 0,
		tint = WHITE, dim = 0, tintNow = WHITE, dimNow = 0, low = Settings.Get("lowEffects") == true, calm = Settings.Get("reduceFlashing") == true, body = World.ModelOf(who),
	}
	shows[who] = show
	if not connection then
		connection = RunService.RenderStepped:Connect(step)
	end
	return show
end

----------------------------------------------------------------------------------------------
-- Building blocks
----------------------------------------------------------------------------------------------
local function block(show, size, cf, color, transparency, material, class)
	local p = Instance.new(class or "Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material, p.Color, p.Transparency = material or NEON, color, transparency or 0
	p.Size, p.CFrame = size, cf
	p.Parent = show.folder
	return p
end

local function act(show, fn)
	table.insert(show.acts, fn)
end

-- The ground under a place the server named (its feet), a hair above it.
local function floor(show, at, lift)
	local hit = World.Ray(at + Vector3.new(0, 0.6, 0), Vector3.new(0, -9, 0), show.body)
	return Vector3.new(at.X, (if hit then hit.Position.Y else at.Y - 0.2) + 0.07 + (lift or 0), at.Z)
end

local function disc(show, at, radius, color, transparency, material)
	local p = block(show, Vector3.new(0.08, radius * 2, radius * 2), CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2), color, transparency, material or PLAIN)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function ball(show, at, size, color, transparency, material)
	local p = block(show, Vector3.one * size, CFrame.new(at), color, transparency, material)
	p.Shape = Enum.PartType.Ball
	return p
end

-- a bright edge round a circle
local function edge(show, at, radius, color, thick)
	local out, n = {}, math.clamp(math.floor(radius * 2.4), 14, 30)
	for i = 1, n do
		local a = i / n * 2 * math.pi
		local way = Vector3.new(math.cos(a), 0, math.sin(a))
		table.insert(out, block(show, Vector3.new(2 * math.pi * radius / n * 0.72, 0.14, thick or 0.3), CFrame.lookAlong(at + way * radius, way), color, 0.05))
	end
	return out
end

-- a flat triangle (two wedges)
local function triangle(show, a, b, c, color, transparency)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local high = math.abs(ab:Dot(up))
	return {
		block(show, Vector3.new(0.08, high, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back), color, transparency, PLAIN, "WedgePart"),
		block(show, Vector3.new(0.08, high, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back), color, transparency, PLAIN, "WedgePart"),
	}
end

-- a slice of a circle; `way` is its middle, `half` in degrees
local function slice(show, at, way, half, radius, color, transparency)
	local out, n = {}, math.max(1, math.ceil(half * 2 / 24))
	local right = way:Cross(UP)
	local function point(degrees)
		local a = math.rad(degrees)
		return at + (way * math.cos(a) + right * math.sin(a)) * radius
	end
	for i = 1, n do
		local a, b = -half + (i - 1) / n * half * 2, -half + i / n * half * 2
		for _, w in ipairs(triangle(show, at, point(a), point(b), color, transparency)) do
			table.insert(out, w)
		end
		local p, q = point(a), point(b)
		table.insert(out, block(show, Vector3.new(0.3, 0.14, (q - p).Magnitude), CFrame.lookAt((p + q) / 2, q), color:Lerp(WHITE, 0.45), 0.05))
	end
	return out
end

local function fadeOut(parts, k)
	for _, p in ipairs(parts) do
		p.Transparency = math.max(p.Transparency, k)
	end
end

-- A long area: edges at once, and a filling that reaches the far end when it starts to hurt.
local function strip(show, from, way, distance, wide, color, warnAt, launch, seconds)
	local at = floor(show, from)
	local right = way:Cross(UP)
	local middle = at + way * distance / 2
	local parts = { block(show, Vector3.new(wide * 2, 0.06, distance), CFrame.lookAlong(middle, way), color, 0.72, PLAIN) }
	for _, side in ipairs({ -1, 1 }) do
		table.insert(parts, block(show, Vector3.new(0.3, 0.12, distance), CFrame.lookAlong(middle + right * wide * side, way), color:Lerp(WHITE, 0.45), 0.05))
	end
	local fill = block(show, Vector3.new(wide * 2, 0.07, 0.2), CFrame.lookAlong(at, way), color, 0.35)
	local gone = false
	act(show, function(t)
		if t >= launch and not gone then -- what runs there drags its element along
			gone = true
			if show.L and t < launch + 0.3 then
				Vfx.Travel(show.L, CFrame.lookAlong(at, way), distance, distance / math.max(seconds, 0.05), 0, wide)
			end
		end
		local k = part(t, warnAt, launch)
		fill.Size = Vector3.new(wide * 2, 0.07, math.max(0.2, distance * k))
		fill.CFrame = CFrame.lookAlong(at + UP * 0.03 + way * distance * k / 2, way)
		local out = part(t, launch + seconds, launch + seconds + 0.2)
		if out > 0 then
			fadeOut(parts, out)
			fadeOut({ fill }, out)
			return out < 1
		end
		return true
	end)
	return at
end

-- A round area that fills up from the middle.
local function pool(show, at, radius, color, warnAt, land)
	local ring = edge(show, at, radius, color:Lerp(WHITE, 0.45))
	local base = disc(show, at, radius, color, 0.72)
	local fill = disc(show, at + UP * 0.03, 0.2, color, 0.35, NEON)
	act(show, function(t)
		local r = radius * part(t, warnAt, land)
		fill.Size = Vector3.new(0.08, math.max(0.2, r * 2), math.max(0.2, r * 2))
		local out = part(t, land, land + 0.2)
		if out > 0 then
			fadeOut(ring, out)
			fadeOut({ base, fill }, out)
			return out < 1
		end
		return true
	end)
end

-- A copy of the pet as a spirit of light, `tall` studs high.
local function beast(show, species, tall, tint, strength, transparency)
	local from = templates[species]
	if not from then
		from = PetLooks.Build(species, 1)
		templates[species] = from
	end
	local m = from:Clone()
	m:ScaleTo(m:GetScale() * tall / 10)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			if p.Material ~= NEON or strength >= 1 then
				p.Color = p.Color:Lerp(tint, strength)
				p.Material = PLAIN
			end
			p.Transparency = math.max(p.Transparency, transparency)
		elseif p:IsA("ParticleEmitter") or p:IsA("Light") or p:IsA("Trail") then
			p:Destroy()
		end
	end
	m.Parent = show.folder
	return m
end

local function stand(m, at, way, t, lean, up)
	PetKit.Pose(m, CFrame.lookAlong(at + UP * (up or 0), -way) * CFrame.Angles(lean or 0, 0, 0), t, 0)
end

local function ghostOut(m, k)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Transparency = math.max(p.Transparency, k)
		end
	end
end

-- It waits at its start, gallops along its way, and is gone.
local function runner(show, m, at, way, distance, launch, seconds, rise)
	act(show, function(t)
		local k = part(t, launch, launch + seconds)
		local stride = k * distance * 0.42
		local crouch = smooth(part(t, launch - 0.3, launch)) * (1 - math.min(1, k * 6))
		stand(m, at + way * distance * k, way, t, if k > 0 then 0.14 + math.sin(stride * 2) * 0.08 else -0.12 * crouch, (if k > 0 then math.abs(math.sin(stride)) * 1.6 else 0) + (rise or 0))
		local out = part(t, launch + seconds, launch + seconds + 0.18)
		if out > 0 then
			ghostOut(m, out)
			if out >= 1 then
				m:Destroy()
				return false
			end
		end
		return true
	end)
end

-- Colour over the whole picture while the surprise lasts. dim: below 0 is darker.
local function mood(show, tint, dim, untilT)
	local strength = if show.calm then 0.5 else 1
	show.tint, show.dim, show.skyUntil = WHITE:Lerp(tint, strength), dim * strength, untilT
	if not show.layer then
		show.layer = Instance.new("ColorCorrectionEffect")
		show.layer.Name = "NG_SurpriseColor"
		show.layer.Parent = Lighting
	end
end

-- Things in the sky stand still in the world, ahead of where you looked when it began.
local function sky(show)
	local camera = workspace.CurrentCamera
	local look = World.Flat(camera.CFrame.LookVector)
	look = if look.Magnitude > 0.05 then look.Unit else -Vector3.zAxis
	local right = look:Cross(UP)
	local eye = camera.CFrame.Position
	return function(side, high) -- degrees to the right and up
		local a, b = math.rad(side), math.rad(high)
		return eye + (look * math.cos(a) + right * math.sin(a)) * math.cos(b) * SKY_FAR + UP * math.sin(b) * SKY_FAR
	end, right, look
end

-- A pillar of safe, warm light. Returns a function that moves and dims it.
local function lantern(show, at, radius)
	local ground = disc(show, at + UP * 0.05, radius, rgb(255, 226, 140), 0.1, NEON)
	local column = block(show, Vector3.new(26, radius * 2, radius * 2), CFrame.new(at + UP * 13) * CFrame.Angles(0, 0, math.pi / 2), rgb(255, 236, 170), 0.78)
	column.Shape = Enum.PartType.Cylinder
	return function(where, light) -- light 0 to 1
		ground.CFrame = CFrame.new(where + UP * 0.05) * CFrame.Angles(0, 0, math.pi / 2)
		column.CFrame = CFrame.new(where + UP * 13) * CFrame.Angles(0, 0, math.pi / 2)
		ground.Transparency = 0.95 - 0.85 * light
		column.Transparency = 0.99 - 0.09 * light -- thin: who is safe stands inside and must still see the fight
	end
end

local lastBoom = 0
local function boom(at, color, size)
	local L = acting and acting.L
	if L then -- one of many blows at once is smaller (each is one explosion of the drawn effects)
		local now = os.clock()
		Vfx.Impact(L, at, math.clamp(size * 0.5, 4, 20), { small = now - lastBoom < 0.12 or size < 9 })
		lastBoom = now
	else
		Shapes.Ring(at, UP, color, 2, size, 0.4, 18)
		Shapes.Sparks(at + UP * 2, UP, color, 18, 34, 0.9, 70)
	end
end

-- runs once when its time comes
local function when(show, at, fn)
	act(show, function(t)
		if t >= at then
			fn()
			return false
		end
		return true
	end)
end

----------------------------------------------------------------------------------------------
-- The twelve
----------------------------------------------------------------------------------------------
local DRAW = {}

-- Phantom Fox: a violet moon rises in the day; three foxes, and only the one that glows is real.
DRAW["SpiritHunt/spirits"] = function(show, d)
	if not show.moon and not show.low then
		show.moon = true
		mood(show, rgb(226, 204, 255), -0.05, 2.3)
		local place = sky(show)
		local moon = ball(show, place(9, -8), 54, rgb(172, 112, 255), 0)
		local halo = ball(show, place(9, -8), 72, rgb(196, 150, 255), 0.82)
		act(show, function(t)
			local at = place(9, -8 + 21 * smooth(part(t, 0, 1.1)))
			moon.Position, halo.Position = at, at
			return true
		end)
	end
	local seconds = d.land - d.launch
	for i, way in ipairs(d.ways) do
		local from = d.spot - way * d.half
		local real = i == d.real
		local at = floor(show, from)
		if real then
			strip(show, from, way, d.half * 2, d.wide, rgb(190, 110, 255), d.warn, d.launch, seconds)
		end
		local m = beast(show, "PhantomFox", 7, if real then rgb(236, 214, 255) else rgb(92, 72, 140), if real then 0.75 else 0.85, if real then 0 else 0.55)
		if real then
			local light = Instance.new("Highlight")
			light.FillColor, light.OutlineColor = rgb(214, 160, 255), WHITE
			light.FillTransparency, light.OutlineTransparency = 0.45, 0
			light.DepthMode = Enum.HighlightDepthMode.Occluded
			light.Parent = m
		end
		runner(show, m, at, way, d.half * 2, d.launch, seconds)
	end
	when(show, d.launch + seconds / 2, function()
		boom(floor(show, d.spot), rgb(200, 140, 255), 12)
	end)
end

-- Permafrost Mammoth: the ground freezes, the mammoth stamps, and the ice runs forward.
DRAW["AgeOfIce/ice"] = function(show, d)
	show.untilT = d.launch + d.stay
	mood(show, rgb(212, 236, 255), 0.02, d.land + 0.5)
	local at = floor(show, d.from)
	local ice = disc(show, at - UP * 0.03, 1, rgb(196, 232, 250), 0.3, Enum.Material.Ice)
	local reach = math.min(34, d.distance * 0.8)
	act(show, function(t)
		local r = 1 + reach * smooth(part(t, 0.05, 0.85))
		ice.Size = Vector3.new(0.06, r * 2, r * 2)
		return true
	end)
	strip(show, d.from, d.way, d.distance, d.wide, rgb(70, 170, 255), 0, d.launch, d.land - d.launch)
	local m = beast(show, "PermafrostMammoth", 13, rgb(170, 220, 255), 0.6, 0.25)
	act(show, function(t)
		local up = smooth(part(t, 0.3, 0.75)) * (1 - part(t, 0.78, d.launch))
		stand(m, at - d.way * 7, d.way, t, -0.5 * up, 2.5 * up)
		local out = part(t, d.launch + 0.15, d.launch + 0.5)
		if out > 0 then
			ghostOut(m, out)
		end
		if out >= 1 then
			m:Destroy()
			return false
		end
		return true
	end)
	when(show, d.launch, function()
		boom(at, rgb(170, 226, 255), 18)
	end)
	-- the blades that shoot up with the front, then sink back; the wall behind them is real
	local right = d.way:Cross(UP)
	for i = 1, math.floor(d.distance / 3.2) do
		local along = i * 3.2
		local tall = 5 + (i * 7 % 5)
		local side = (i % 3 - 1) * 1.1
		local blade = block(show, Vector3.new(1.7, tall, 1.7), CFrame.new(at - UP * 20), rgb(206, 240, 255), 0.1, Enum.Material.Ice)
		local turn = CFrame.Angles(0.12 * (i % 3 - 1), i, 0.2 * (i % 2 - 0.5))
		local hit = d.launch + along / d.distance * (d.land - d.launch)
		act(show, function(t)
			local h = smooth(part(t, hit - 0.05, hit + 0.06)) * (1 - smooth(part(t, hit + 0.35, hit + 0.8)))
			blade.CFrame = CFrame.new(at + d.way * along + right * side + UP * (tall * (h - 0.55))) * turn
			if t > hit + 0.8 then
				blade:Destroy()
				return false
			end
			return true
		end)
	end
end

-- Nightmare Stallion: a horse as big as the sky gallops over, and the wave below it comes back.
DRAW["RideOfShadows/wave"] = function(show, d)
	if not show.low then
		mood(show, rgb(214, 200, 240), -0.06, d.land - 0.1)
		local place, right = sky(show)
		local horse = beast(show, "NightmareStallion", 78, rgb(58, 34, 92), 0.9, 0)
		act(show, function(t)
			local k = part(t, 0, d.land + 0.1)
			local side = -44 + 88 * k
			local hop = math.abs(math.sin(t * 7))
			stand(horse, place(side, 1 + 3 * hop), right, t, 0.1 * math.sin(t * 14), 0)
			return true
		end)
	end
	local color = rgb(132, 74, 224)
	strip(show, d.from, d.way, d.distance, d.wide, color, 0, d.launch, d.land - d.launch)
	local at = floor(show, d.from)
	local right = d.way:Cross(UP)
	local wall = {}
	for i = -4, 4 do
		local tall = 6.5 - math.abs(i) * 0.45
		table.insert(wall, { side = i * d.wide / 4.5, tall = tall, a = block(show, Vector3.new(d.wide / 4.5 + 0.1, tall, 2), CFrame.new(at - UP * 30), rgb(70, 38, 122), 0.15, PLAIN), b = block(show, Vector3.new(d.wide / 4.5 + 0.1, 0.7, 2.6), CFrame.new(at - UP * 30), rgb(206, 160, 255), 0) })
	end
	act(show, function(t)
		local grow = smooth(part(t, d.launch - 0.35, d.launch))
		local there = part(t, d.launch, d.turn)
		local home = part(t, d.back, d.land)
		local along = d.distance * (there - home)
		local way = if t < d.turn then d.way else -d.way
		local out = part(t, d.land - 0.04, d.land + 0.1)
		for i, w in ipairs(wall) do
			local tall = w.tall * grow * (0.92 + 0.08 * math.sin(t * 16 + i))
			local cf = CFrame.lookAlong(at + d.way * along + right * w.side + UP * (tall / 2 - 0.1), way)
			w.a.Size = Vector3.new(w.a.Size.X, math.max(tall, 0.1), 2)
			w.a.CFrame = cf * CFrame.Angles(-0.16, 0, 0)
			w.b.CFrame = cf * CFrame.new(0, tall / 2, -0.8)
			w.a.Transparency = math.max(0.15, out)
			w.b.Transparency = math.max(if grow > 0.05 then 0 else 1, out)
		end
		return out < 1
	end)
end

-- Sphinx Lioness: she sits with closed eyes, and a faint line shows where the slow beam will go.
DRAW["RiddleOfLight/riddle"] = function(show, d)
	mood(show, rgb(255, 242, 210), 0, 2.2)
	local at = floor(show, d.from)
	local right = d.way:Cross(UP)
	local m = beast(show, "SphinxLioness", 9, GOLD, 0.45, 0.1)
	local lids, eyes = {}, {}
	for _, side in ipairs({ -1, 1 }) do
		table.insert(lids, block(show, Vector3.new(2.6, 0.42, 0.42), CFrame.new(at), rgb(120, 78, 30), 0, PLAIN))
		table.insert(eyes, ball(show, at, 2.2, rgb(255, 226, 120), 1))
	end
	show.line = block(show, Vector3.new(d.wide * 2, 0.06, d.distance), CFrame.lookAlong(at + d.way * d.distance / 2, d.way), GOLD, 0.8, PLAIN)
	act(show, function(t)
		stand(m, at - d.way * 6, d.way, t * 0.5)
		local open_ = show.eyesOpen and smooth(part(t, show.eyesOpen, show.eyesOpen + 0.15)) or 0
		for i, side in ipairs({ -1, 1 }) do
			local cf = CFrame.lookAlong(at - d.way * 4 + right * side * 2.4 + UP * (12.4 + 0.25 * math.sin(t * 2)), d.way) * CFrame.Angles(0, 0, side * 0.16)
			lids[i].CFrame, lids[i].Transparency = cf, open_
			eyes[i].CFrame, eyes[i].Transparency = cf, 1 - open_
		end
		return true
	end)
end
DRAW["RiddleOfLight/beam"] = function(show, d)
	show.eyesOpen = math.max(0, d.launch - 0.35)
	if show.line then
		show.line:Destroy()
		show.line = nil
	end
	local seconds = d.land - d.launch
	strip(show, d.from, d.way, d.distance, d.wide, if d.quick then rgb(255, 120, 60) else rgb(255, 190, 60), d.launch - 0.35, d.launch, seconds)
	local at = floor(show, d.from) + UP * 2.6
	local shell = block(show, Vector3.new(d.wide * 2, 3.4, 0.2), CFrame.lookAlong(at, d.way), rgb(255, 200, 80), 1)
	local core = block(show, Vector3.new(d.wide * 0.9, 1.5, 0.2), CFrame.lookAlong(at, d.way), rgb(255, 250, 225), 1)
	act(show, function(t)
		local k = part(t, d.launch, d.land)
		local long = math.max(0.2, d.distance * k)
		local cf = CFrame.lookAlong(at + d.way * long / 2, d.way)
		local thin = 1 - part(t, d.land, d.land + 0.15)
		shell.Size, core.Size = Vector3.new(d.wide * 2 * thin + 0.05, 3.4 * thin + 0.05, long), Vector3.new(d.wide * 0.9 * thin + 0.05, 1.5 * thin + 0.05, long)
		shell.CFrame, core.CFrame = cf, cf
		if k > 0 then
			shell.Transparency, core.Transparency = 0.45, 0
		end
		if thin <= 0 then
			shell:Destroy()
			core:Destroy()
			return false
		end
		return true
	end)
	when(show, d.launch, function()
		boom(floor(show, d.from), GOLD, 14)
	end)
end

-- the dark floor that both Eclipse surprises share
local function shade(show, d, color)
	local at = floor(show, d.centre)
	local floor_ = disc(show, at, d.radius, color, 1)
	local ring = edge(show, at, d.radius, color:Lerp(WHITE, 0.35), 0.4)
	act(show, function(t)
		floor_.Transparency = 1 - 0.72 * smooth(part(t, 0, 0.35)) + 0.72 * part(t, d.land, d.land + 0.25)
		fadeOut(ring, part(t, d.land, d.land + 0.25))
		return true
	end)
	when(show, d.land, function()
		Shapes.Ring(at, UP, color:Lerp(WHITE, 0.4), 4, d.radius * 2, 0.4, 20)
	end)
	return at
end

-- Eclipse Wolf: a wolf as big as the sky walks up to the sun and swallows it. The light that flickers is false.
DRAW["TotalEclipse/eclipse"] = function(show, d)
	mood(show, rgb(158, 140, 206), -0.13, d.land + 0.05)
	if not show.low then
		local place, right, look = sky(show)
		local sun = ball(show, place(14, 14), 40, rgb(255, 214, 110), 0)
		local halo = ball(show, place(14, 14), 56, rgb(255, 176, 80), 0.75)
		local wolf = beast(show, "EclipseWolf", 104, rgb(34, 24, 62), 0.9, 0)
		act(show, function(t)
			local k = smooth(part(t, 0, d.land - 0.15))
			local gulp = 1 - smooth(part(t, d.land - 0.3, d.land - 0.02))
			stand(wolf, place(-34 + 34 * k, -7) - look * 12, right, t, -0.12 * k)
			sun.Size, halo.Size = Vector3.one * math.max(0.1, 40 * gulp), Vector3.one * math.max(0.1, 56 * gulp)
			return true
		end)
	end
	shade(show, d, rgb(26, 16, 52))
	local real, fake = floor(show, d.real, 0.05), floor(show, d.fake, 0.05)
	local good, bad = lantern(show, real, d.light), lantern(show, fake, d.light)
	act(show, function(t)
		local on = smooth(part(t, 0, 0.2))
		good(real, on)
		-- on and off, two and a half times a second: easy to see, and calm enough for everybody
		bad(fake, on * (if (t * 2.5) % 1 > 0.55 then 0.12 else 0.85) * (1 - part(t, d.land - 0.05, d.land)))
		return true
	end)
end

-- Dawnshield Elephant: a small sunrise; the light crosses the floor along a golden path and stops.
DRAW["FirstLight/sunrise"] = function(show, d)
	mood(show, rgb(255, 214, 178), -0.09, d.land + 0.05)
	if not show.low then
		local place = sky(show)
		local sun = ball(show, place(-26, 0), 44, rgb(255, 190, 96), 0)
		local halo = ball(show, place(-26, 0), 62, rgb(255, 220, 160), 0.78)
		act(show, function(t)
			local k = smooth(part(t, 0.2, d.stop))
			local at = place(-26 + 40 * k, -6 + 21 * math.sin(k * math.pi * 0.62))
			sun.Position, halo.Position = at, at
			return true
		end)
	end
	local at = shade(show, d, rgb(56, 34, 58))
	local m = beast(show, "DawnshieldElephant", 11, rgb(255, 220, 150), 0.5, 0.25)
	local from, to = floor(show, d.from, 0.05), floor(show, d.to, 0.05)
	local way = World.Flat(to - from)
	local side = way.Unit
	act(show, function(t)
		stand(m, at - (from + way / 2 - at).Unit * 5, (from + way / 2 - at).Unit * Vector3.new(1, 0, 1), t, -0.2 * smooth(part(t, 0.2, 0.6)))
		return true
	end)
	-- the way it will go, and where it stops: shown from the start
	for i = 1, 6 do
		local spot = from + way * (i / 7)
		block(show, Vector3.new(0.6, 0.12, 1.8), CFrame.lookAlong(spot, side), GOLD, 0.1)
	end
	edge(show, to, d.light, GOLD, 0.45)
	local move = lantern(show, from, d.light)
	act(show, function(t)
		move(from + way * smooth(part(t, d.go, d.stop)), smooth(part(t, 0, 0.2)))
		return true
	end)
end

-- Starhide Bear: five stars join into a bear in the sky; each one falls on its fifth of the ring.
local BEAR = { { -17, 3 }, { -9, 15 }, { 5, 14 }, { 15, 21 }, { 18, 6 } } -- degrees, the five big stars
local BONES = { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 3, 5 }, { 1, 5 } }
DRAW["ConstellationCage/stars"] = function(show, d)
	mood(show, rgb(196, 200, 246), -0.08, d.land)
	local at = floor(show, d.centre)
	local right = d.way:Cross(UP)
	local function lit(i)
		return 0.12 + (i - 1) * d.lit
	end
	if not show.low then
		local place, across = sky(show)
		local bear = beast(show, "StarhideBear", 74, rgb(74, 84, 176), 0.85, 1)
		act(show, function(t)
			local k = smooth(part(t, 0.2, 1))
			stand(bear, place(-2, -3), across, t)
			for _, p in ipairs(bear:GetDescendants()) do
				if p:IsA("BasePart") then
					p.Transparency = 1 - 0.45 * k
				end
			end
			return k < 1
		end)
		local points = {}
		for i, b in ipairs(BEAR) do
			local s = ball(show, place(b[1], b[2]) - (place(0, 5) - workspace.CurrentCamera.CFrame.Position).Unit * 40, 0.1, rgb(255, 240, 180), 0)
			points[i] = s
			act(show, function(t)
				local falls = part(t, d.falls[i] - 0.25, d.falls[i])
				s.Size = Vector3.one * (0.1 + 7 * smooth(part(t, lit(i), lit(i) + 0.14)) * (1 - falls))
				return falls < 1
			end)
		end
		for _, b in ipairs(BONES) do
			local p, q = points[b[1]].Position, points[b[2]].Position
			local line = block(show, Vector3.new(0.9, 0.9, 0.1), CFrame.lookAt(p, q), rgb(200, 214, 255), 1)
			local from, last = lit(math.max(b[1], b[2])), math.min(d.falls[b[1]], d.falls[b[2]])
			act(show, function(t)
				local k = smooth(part(t, from, from + 0.15))
				line.Size = Vector3.new(0.9, 0.9, math.max(0.1, (q - p).Magnitude * k))
				line.CFrame = CFrame.lookAt(p + (q - p) * k / 2, q)
				line.Transparency = if k > 0 then 0.2 + 0.8 * part(t, last - 0.2, last) else 1
				return t < last
			end)
		end
	end
	edge(show, at, d.radius, rgb(200, 214, 255), 0.35)
	for i, place in ipairs(d.order) do
		local a = math.rad((place - 0.5) * 72)
		local way = d.way * math.cos(a) + right * math.sin(a)
		local area = slice(show, at, way, 35, d.radius, rgb(96, 110, 236), 1)
		local over = at + way * d.radius * 0.6
		local star = {}
		for n = 1, 2 do
			table.insert(star, block(show, Vector3.one * 1.9, CFrame.new(over), rgb(255, 236, 160), 1))
		end
		local fall = d.falls[i]
		local landed = false
		act(show, function(t)
			local on = smooth(part(t, lit(i), lit(i) + 0.12))
			local near = part(t, fall - 0.3, fall)
			local high = 15 * (1 - near * near)
			for n, p in ipairs(star) do
				p.CFrame = CFrame.new(over + UP * (high + 1)) * CFrame.Angles(t * 3, n * math.pi / 4 + t * 2, math.pi / 4)
				p.Transparency = 1 - on
			end
			local gone = part(t, fall, fall + 0.18)
			for _, p in ipairs(area) do
				-- the one that falls next is the brightest; a fallen one is clear, and safe
				p.Transparency = 1 - on * (0.42 + 0.5 * near) * (1 - gone)
			end
			if t >= fall and not landed then
				landed = true
				boom(over, rgb(255, 230, 150), 9)
				for _, p in ipairs(star) do
					p:Destroy()
				end
			end
			return gone < 1
		end)
	end
end

-- Stormhorn Ram: the ram runs under a small storm cloud that waits where it will stop.
DRAW["ThunderCharge/charge"] = function(show, d)
	mood(show, rgb(224, 226, 246), -0.05, d.land)
	local color = rgb(255, 206, 60)
	local seconds = d.stop - d.launch
	local at = strip(show, d.from, d.way, d.distance, d.wide, color, 0, d.launch, seconds)
	runner(show, beast(show, "StormhornRam", 8, rgb(255, 232, 140), 0.45, 0.05), at, d.way, d.distance, d.launch, seconds)
	local ends = floor(show, d.ends, 0.04)
	pool(show, ends, d.radius, rgb(90, 160, 255), 0, d.land)
	local puffs = {}
	for i, p in ipairs({ { 0, 0, 0, 9 }, { 6, -1, 2, 7 }, { -6, -0.6, 1, 7.5 }, { 2, -1, -5, 7 }, { -3, -1, 6, 6 } }) do
		puffs[i] = ball(show, ends + Vector3.new(p[1], 27 + p[2], p[3]), p[4], if i % 2 == 0 then rgb(96, 104, 138) else rgb(122, 130, 164), 1, PLAIN)
	end
	act(show, function(t)
		for i, p in ipairs(puffs) do
			p.Transparency = 1 - 0.95 * smooth(part(t, 0.1 + i * 0.06, 0.5 + i * 0.06)) * (1 - part(t, d.land + 0.05, d.land + 0.25))
		end
		return true
	end)
	when(show, d.land, function()
		local bolt = {}
		local last = ends + UP * 26
		for i = 1, 6 do
			local to = ends + UP * (26 - 26 * i / 6) + (if i < 6 then Vector3.new(math.random(-3, 3), 0, math.random(-3, 3)) else Vector3.zero)
			table.insert(bolt, block(show, Vector3.new(1.1, 1.1, (to - last).Magnitude + 0.6), CFrame.lookAt((last + to) / 2, to), rgb(236, 244, 255), 0))
			last = to
		end
		boom(ends, rgb(150, 200, 255), d.radius * 2)
		local t0 = d.land
		act(show, function(t)
			local k = part(t, t0 + 0.08, t0 + 0.3)
			fadeOut(bolt, k)
			return k < 1
		end)
	end)
end

-- Furnace Lion: he roars in front, turns round, and roars behind.
DRAW["KingsBlaze/roars"] = function(show, d)
	mood(show, rgb(255, 226, 200), -0.02, d.land + 0.1)
	local at = floor(show, d.centre)
	local m = beast(show, "FurnaceLion", 11, rgb(255, 170, 80), 0.4, 0.15)
	act(show, function(t)
		local turn = smooth(part(t, d.first + 0.15, d.land - 0.2)) * math.pi
		local way = CFrame.Angles(0, turn, 0):VectorToWorldSpace(d.way)
		local pull = math.max(smooth(part(t, d.first - 0.45, d.first - 0.1)) * (1 - part(t, d.first - 0.06, d.first)), smooth(part(t, d.land - 0.3, d.land - 0.08)) * (1 - part(t, d.land - 0.06, d.land)))
		stand(m, at + UP * 4.5, way, t, -0.3 * pull)
		return true
	end)
	for i, land in ipairs({ d.first, d.land }) do
		local way = if i == 1 then d.way else -d.way
		local warn = if i == 1 then 0 else d.first - 0.1
		local area = slice(show, at, way, d.half, d.radius, rgb(255, 110, 50), 1)
		when(show, land, function()
			if show.L then
				Vfx.Cone(show.L, CFrame.lookAlong(at + UP * 3, way), d.radius, math.rad(d.half))
				for s = -1, 1 do
					local a = math.rad(s * d.half * 0.65)
					local out = way * math.cos(a) + way:Cross(UP) * math.sin(a)
					for q = 1, 3 do
						Vfx.After(q * 0.06, function()
							Vfx.Rise(show.L, at + out * d.radius * q / 3.3, 5 + q, 3, 1)
						end)
					end
				end
			end
		end)
		act(show, function(t)
			-- the second one is faintly there from the start, and glows after the first roar
			local k = part(t, warn, land)
			local base = if i == 1 then 0.3 else 0.12 + 0.18 * part(t, warn, warn + 0.12)
			local gone = part(t, land, land + 0.2)
			for _, p in ipairs(area) do
				p.Transparency = 1 - (base + 0.4 * k * k) * (1 - gone)
			end
			return gone < 1
		end)
		local waves = {}
		local right = way:Cross(UP)
		for n = 1, 3 do
			for s = -3, 3 do
				local a = math.rad(s * d.half / 3.5)
				table.insert(waves, { n = n, way = way * math.cos(a) + right * math.sin(a), p = block(show, Vector3.one * 0.1, CFrame.new(at - UP * 20), if n == 2 then rgb(255, 214, 90) else rgb(255, 126, 44), 0) })
			end
		end
		act(show, function(t)
			local k = part(t, land - 0.03, land + 0.34)
			if k <= 0 then
				return true
			end
			for _, w in ipairs(waves) do
				local r = d.radius * math.clamp(k * 1.25 - (w.n - 1) * 0.12, 0, 1)
				local tall = (3.4 - w.n * 0.5) * math.sin(math.min(1, k * 1.2) * math.pi) + 0.1
				w.p.Size = Vector3.new(math.max(0.2, r * 2 * math.sin(math.rad(d.half / 7)) * 1.05), tall, 0.8)
				w.p.CFrame = CFrame.lookAlong(at + w.way * r + UP * tall / 2, w.way)
				w.p.Transparency = smooth(part(k, 0.55, 1))
			end
			return k < 1
		end)
	end
end

-- Diamondback Cobra: a ring of diamonds. Its gap closes and opens where the sparkle was.
DRAW["DiamondCoil/coil"] = function(show, d)
	mood(show, rgb(222, 246, 255), 0, d.land)
	local at = floor(show, d.centre)
	pool(show, at, d.radius, rgb(60, 170, 220), 0, d.land)
	local function gap(way, from, to)
		local area = slice(show, at + UP * 0.06, way, d.half, d.radius, rgb(255, 222, 120), 1)
		act(show, function(t)
			local k = smooth(part(t, from, from + 0.12)) * (1 - part(t, to, to + 0.12))
			for _, p in ipairs(area) do
				p.Transparency = 1 - 0.92 * k
			end
			return t < to + 0.12
		end)
	end
	gap(d.first, 0, d.move)
	gap(d.second, d.move, d.land)
	local function off(way, gapWay)
		return math.deg(math.acos(math.clamp(way:Dot(gapWay), -1, 1))) > d.half + 6
	end
	for i = 1, 18 do
		local a = i / 18 * 2 * math.pi
		local way = Vector3.new(math.cos(a), 0, math.sin(a))
		local tall = if i % 2 == 0 then 4.6 else 3.4
		local gem = block(show, Vector3.new(1.5, tall, 1.5), CFrame.new(at - UP * 20), if i % 2 == 0 then rgb(150, 236, 255) else rgb(224, 250, 255), 0.08, Enum.Material.Glass)
		local before, after = if off(way, d.first) then 1 else 0, if off(way, d.second) then 1 else 0
		act(show, function(t)
			local up = before + (after - before) * smooth(part(t, d.move - 0.1, d.move + 0.12))
			up *= smooth(part(t, 0.02 * i * 0.5, 0.2 + 0.01 * i))
			local burst = part(t, d.land, d.land + 0.18)
			gem.CFrame = CFrame.new(at + way * d.radius * (1 - burst * 0.75) + UP * (tall * (up - 0.55))) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, burst * 1.1) * CFrame.Angles(0, math.pi / 4, 0)
			return true
		end)
	end
	-- the sparkle: a turning diamond over the place where the gap will be
	local spark = at + d.second * d.radius * 0.8
	local gem = block(show, Vector3.one * 1.7, CFrame.new(spark), rgb(255, 240, 170), 1)
	act(show, function(t)
		local k = smooth(part(t, d.sparkle, d.sparkle + 0.1))
		gem.CFrame = CFrame.new(spark + UP * (4 + math.sin(t * 6) * 0.4)) * CFrame.Angles(0, t * 5, 0) * CFrame.Angles(math.pi / 4, 0, math.pi / 4)
		gem.Size = Vector3.one * 1.7 * (0.6 + 0.4 * k)
		gem.Transparency = 1 - k
		return true
	end)
	when(show, d.sparkle, function()
		Shapes.Sparks(spark + UP * 4, nil, GOLD, 14, 16, 0.7)
	end)
	when(show, d.land, function()
		boom(at, rgb(170, 240, 255), d.radius * 2)
	end)
	local cobra = beast(show, "DiamondbackCobra", 9, rgb(190, 246, 255), 0.4, 0.1)
	act(show, function(t)
		stand(cobra, at - d.second * (d.radius + 3) , d.second, t, 0.25 * smooth(part(t, d.land - 0.15, d.land)), -9 * (1 - smooth(part(t, 0.05, 0.4))))
		return true
	end)
end

-- Dune Scorpion: it digs in; the ground cracks, burns, and cracks again beside the first cracks.
DRAW["DesertSting/cracks"] = function(show, d)
	mood(show, rgb(255, 234, 204), 0, d.land)
	local at = floor(show, d.from)
	local right = d.way:Cross(UP)
	local m = beast(show, "DuneScorpion", 6, rgb(255, 200, 120), 0.3, 0)
	act(show, function(t)
		local k = smooth(part(t, 0.25, 0.75))
		stand(m, at, d.way, t, 0.5 * math.sin(k * math.pi), -7 * k)
		return k < 1
	end)
	when(show, 0.45, function()
		Shapes.Dust(at, UP, rgb(226, 190, 130), 12, 16, 4, 70)
	end)
	for round, lanes in ipairs({ d.lanes, d.swapped }) do
		local warn, launch = if round == 1 then 0 else d.warn, if round == 1 then d.launch else d.again
		local color = if round == 1 then rgb(255, 130, 40) else rgb(255, 70, 60)
		for _, lane in ipairs(lanes) do
			when(show, launch, function()
				if show.L then
					Vfx.Travel(show.L, CFrame.lookAlong(at + right * lane, d.way), d.distance, d.distance / math.max(d.seconds, 0.05), 0, d.wide)
				end
			end)
			local parts = {}
			-- a crooked glowing crack inside the area
			for i = 0, 7 do
				local long = d.distance / 8
				local spot = at + right * (lane + (i % 2 - 0.5) * 1.3) + d.way * (i + 0.5) * long
				table.insert(parts, block(show, Vector3.new(0.6, 0.12, long * 1.04), CFrame.lookAlong(spot + UP * 0.04, d.way) * CFrame.Angles(0, (i % 2 - 0.5) * 0.5, 0), color:Lerp(WHITE, 0.25), 1))
			end
			local area = block(show, Vector3.new(d.wide * 2, 0.06, d.distance), CFrame.lookAlong(at + right * lane + d.way * d.distance / 2, d.way), color, 1, PLAIN)
			local fire = {} -- three thin tongues in a row, the middle one tall and lighter
			for i = 1, 7 do
				for n = -1, 1 do
					local tongue = block(show, Vector3.one, CFrame.new(at - UP * 20), if n == 0 then rgb(255, 132, 30) else rgb(226, 58, 20), if n == 0 then 0.1 else 0.2)
					table.insert(fire, { part = tongue, row = i, side = n, high = (if n == 0 then 6.5 else 3.8) * (0.75 + 0.5 * math.random()), fat = if n == 0 then 0.95 else 1.25, turn = CFrame.Angles(math.random() * 0.3 - 0.15, 0, -n * 0.16) * CFrame.Angles(0, math.pi / 4, 0) })
				end
			end
			act(show, function(t)
				local k = part(t, warn, warn + 0.25)
				local gone = part(t, launch + d.seconds, launch + d.seconds + 0.2)
				area.Transparency = 1 - (0.25 + 0.3 * part(t, warn, launch)) * k * (1 - gone)
				for i, p in ipairs(parts) do
					p.Transparency = 1 - math.clamp(part(t, warn, warn + 0.3) * 8 - i + 1, 0, 1) * (1 - gone)
				end
				for _, f in ipairs(fire) do
					local along = f.row / 7.5 * d.distance
					local hit = launch + along / d.distance * d.seconds
					local h = smooth(part(t, hit - 0.05, hit + 0.05)) * (1 - smooth(part(t, hit + 0.08, hit + 0.3)))
					local tall = 0.1 + f.high * h
					f.part.Size = Vector3.new(f.fat * (1.2 - 0.5 * h), tall, f.fat * (1.2 - 0.5 * h))
					f.part.CFrame = CFrame.lookAlong(at + right * (lane + f.side * d.wide * 0.55) + d.way * along + UP * (if h > 0 then tall / 2 else -20), d.way) * f.turn
				end
				return gone < 1
			end)
		end
	end
end

-- Moonshade Tiger: it runs through twice, jumps to the crescent moon, and comes down on its shadow.
DRAW["LunarPasses/passes"] = function(show, d)
	mood(show, rgb(210, 220, 250), -0.05, d.land)
	if not show.low then
		local place, right = sky(show)
		local moon = ball(show, place(10, -6), 42, rgb(246, 244, 220), 0)
		local bite = ball(show, place(10, -6), 40, rgb(150, 196, 240), 0, PLAIN)
		act(show, function(t)
			local at = place(10, -6 + 21 * smooth(part(t, 0, 1.1)))
			moon.Position = at
			bite.Position = at + right * 13 + UP * 6 + (workspace.CurrentCamera.CFrame.Position - at).Unit * 10
			return true
		end)
	end
	local color = rgb(110, 150, 255)
	strip(show, d.from, d.way, d.distance, d.wide, color, 0, d.launch, d.again + d.seconds - d.launch)
	local at = floor(show, d.from)
	local far = at + d.way * d.distance
	local m = beast(show, "MoonshadeTiger", 8, rgb(206, 220, 255), 0.45, 0.05)
	act(show, function(t)
		if t < d.again then
			local k = part(t, d.launch, d.launch + d.seconds)
			stand(m, at + d.way * d.distance * k, d.way, t, if k > 0 and k < 1 then 0.16 + 0.08 * math.sin(k * 30) else 0, if k > 0 then math.abs(math.sin(k * 14)) * 1.5 else 0)
		else
			local k = part(t, d.again, d.again + d.seconds)
			local leap = part(t, d.again + d.seconds, d.again + d.seconds + 0.25)
			stand(m, far - d.way * d.distance * k, -d.way, t, 0.16 - 0.7 * leap, math.abs(math.sin(k * 14)) * 1.5 + 60 * leap * leap)
			if leap >= 1 then
				m:Destroy()
				return false
			end
		end
		return true
	end)
end
DRAW["LunarPasses/shadow"] = function(show, d)
	local at = floor(show, d.spot, 0.05)
	local dark = disc(show, at, d.radius, rgb(24, 26, 60), 1)
	local body = World.ModelOf(d.target)
	act(show, function(t)
		if show.locked then
			dark:Destroy()
			return false
		end
		local root = World.RootOf(body)
		if root then
			local hit = World.Ray(root.Position, Vector3.new(0, -12, 0), body)
			local to = if hit then hit.Position + UP * 0.12 else root.Position - UP * 2.8
			dark.Position = Vector3.new(root.Position.X, to.Y, root.Position.Z)
		end
		dark.Transparency = 1 - 0.6 * part(t, d.lock - 0.16, d.lock)
		return true
	end)
end
DRAW["LunarPasses/locked"] = function(show, d)
	show.locked = true
	local at = floor(show, d.spot, 0.05)
	disc(show, at - UP * 0.02, d.radius, rgb(24, 26, 60), 0.4)
	pool(show, at, d.radius, rgb(120, 140, 255), d.land - 0.45, d.land)
	local m = beast(show, "MoonshadeTiger", 9, rgb(206, 220, 255), 0.45, 0)
	act(show, function(t)
		local k = part(t, d.land - 0.22, d.land)
		stand(m, at, Vector3.zAxis, t, 0.9 * (1 - k), 70 * (1 - k * k))
		return true
	end)
	when(show, d.land, function()
		boom(at, rgb(180, 200, 255), d.radius * 2)
		Shapes.Dust(at, UP, rgb(200, 200, 210), 10, 22, 4, 80)
	end)
end

----------------------------------------------------------------------------------------------
-- Messages
----------------------------------------------------------------------------------------------
function M.OnServer(fx)
	if type(fx) ~= "table" or fx.kind ~= "surprise" or typeof(fx.attacker) ~= "Instance" or type(fx.start) ~= "number" then
		return
	end
	local who = fx.attacker
	local show = shows[who]
	if fx.step == "end" then
		if show and show.start == fx.start then
			finish(show)
		end
		return
	end
	if show and show.start ~= fx.start then
		remove(who, show)
		show = nil
	end
	if show and show.endedAt then
		return
	end
	local camera = workspace.CurrentCamera
	local draw = DRAW[tostring(fx.move) .. "/" .. tostring(fx.step)]
	if not draw or type(fx.data) ~= "table" or not camera or (not show and typeof(fx.position) == "Vector3" and (Cutscene.Eye() - fx.position).Magnitude > SEE) then
		return
	end
	show = show or open(who, fx)
	show.L = Ults.Vfx(tostring(fx.move))
	local ok, err = pcall(draw, show, fx.data)
	if not ok then
		warn("[FxSurprises] " .. tostring(fx.move) .. ": " .. tostring(err))
	end
end

-- How many are running now (tests: 0 means the day is exactly as before).
function M.Running()
	local n = 0
	for _ in pairs(shows) do
		n += 1
	end
	return n
end

function M.Init(remote)
	remote.OnClientEvent:Connect(M.OnServer)
end

return M
