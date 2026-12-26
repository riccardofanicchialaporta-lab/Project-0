--!nonstrict
-- Shows the special powers of the Legendary and Mythic Workers (server Pets/WorkerSpecials): a spirit of the
-- pet comes down to the plant, does its one thing, and leaves. About two seconds, one at a time.
-- Also the Prism Unicorn's sign: seven small gems circle a mutated Voidbloom (attribute Prism on its soil).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Here = script.Parent
local ClientSettings = require(Here:WaitForChild("ClientSettings"))
local FarmLand = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("FarmLand")) :: any
local PetKit = require(Here:WaitForChild("Looks"):WaitForChild("PetKit"))
local PetLooks = require(Here.Looks:WaitForChild("PetLooks"))
local Remotes = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Remotes")

local M = {}
local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local NEON, PLAIN = Enum.Material.Neon, Enum.Material.SmoothPlastic
local SECONDS, SEE = 2.2, 160

local function smooth(k)
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function between(t, a, b)
	return math.clamp((t - a) / (b - a), 0, 1)
end
local function block(parent, size, color, shape, material)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material, p.Color, p.Size, p.Transparency = material or NEON, color, size, 1
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

-- What each one does round the plant. Every function gets the folder and the place, and returns what to do at
-- each moment (t in seconds).
local ACTS = {}

-- northern lights: three curtains of light that wave over the plant
ACTS.AuroraReindeer = function(folder, at)
	local colors = { rgb(90, 255, 190), rgb(90, 220, 255), rgb(170, 130, 255) }
	local bars = {}
	for band = 1, 3 do
		for i = 1, 11 do
			table.insert(bars, { band = band, i = i, p = block(folder, Vector3.new(1.1, 1, 0.25), colors[band]) })
		end
	end
	return function(t)
		local k = smooth(between(t, 0.35, 0.8)) * (1 - smooth(between(t, 1.6, 2.1)))
		for _, b in ipairs(bars) do
			local x = (b.i - 6) * 1.12
			local z = (b.band - 2) * 1.7 + math.sin(x * 0.55 + t * 3 + b.band) * 1.2
			local tall = (4 + math.sin(b.i * 1.7 + b.band + t * 4) * 1.4) * k + 0.05
			b.p.Size = Vector3.new(1.1, tall, 0.25)
			b.p.CFrame = CFrame.new(at + Vector3.new(x, 8.5 - tall / 2 + b.band * 0.5, z))
			b.p.Transparency = 1 - 0.55 * k
		end
	end
end

-- burns up and is reborn: a crown of flames, then embers
ACTS.AshbornPhoenix = function(folder, at)
	local flames = {}
	for i = 1, 14 do
		table.insert(flames, block(folder, Vector3.one, if i % 3 == 0 then rgb(255, 226, 110) elseif i % 3 == 1 then rgb(255, 150, 50) else rgb(255, 92, 40)))
	end
	return function(t)
		local k = smooth(between(t, 0.75, 0.95)) * (1 - smooth(between(t, 1.25, 1.7)))
		for i, p in ipairs(flames) do
			local a = i / 14 * 2 * math.pi + t * 1.5
			local r = 1.6 + (i % 3) * 0.7
			local tall = (3 + (i * 5 % 4)) * k + 0.05
			p.Size = Vector3.new(0.9, tall, 0.9)
			p.CFrame = CFrame.new(at + Vector3.new(math.cos(a) * r, tall / 2, math.sin(a) * r)) * CFrame.Angles(0, a, 0.12)
			p.Transparency = 1 - 0.95 * k
		end
	end
end

-- little glowing mushrooms pop up round the plant
ACTS.GlowcapOpossum = function(folder, at)
	local list = {}
	for i = 1, 6 do
		table.insert(list, { stem = block(folder, Vector3.one, rgb(240, 236, 255), nil, PLAIN), cap = block(folder, Vector3.one, if i % 2 == 0 then rgb(130, 255, 190) else rgb(170, 130, 255), Enum.PartType.Ball) })
	end
	return function(t)
		for i, m in ipairs(list) do
			local a = i / 6 * 2 * math.pi
			local k = smooth(between(t, 0.6 + i * 0.07, 0.8 + i * 0.07)) * (1 - smooth(between(t, 1.75, 2.1)))
			local tall = (1.1 + (i % 3) * 0.5) * k + 0.02
			local base = at + Vector3.new(math.cos(a), 0, math.sin(a)) * (2.5 + (i % 2) * 0.5)
			m.stem.Size, m.stem.CFrame = Vector3.new(0.35, tall, 0.35), CFrame.new(base + UP * tall / 2)
			m.cap.Size, m.cap.CFrame = Vector3.one * (1.3 * k + 0.02), CFrame.new(base + UP * tall)
			m.stem.Transparency, m.cap.Transparency = 1 - k, 1 - k
		end
	end
end

-- silver dust falls from the moth's wings
ACTS.MoonmotherMoth = function(folder, at)
	local dust = {}
	for i = 1, 18 do
		table.insert(dust, block(folder, Vector3.one * (0.22 + i % 3 * 0.08), if i % 3 == 0 then rgb(255, 224, 150) else rgb(210, 200, 255)))
	end
	return function(t)
		for i, p in ipairs(dust) do
			local k = between(t, 0.7 + i * 0.03, 1.6 + i * 0.03)
			local a = i * 2.4 + t
			local r = 1 + (i % 5) * 0.5
			p.CFrame = CFrame.new(at + Vector3.new(math.cos(a) * r, 6 * (1 - k) + 0.3, math.sin(a) * r)) * CFrame.Angles(t * 3, a, 0)
			p.Transparency = if k <= 0 or k >= 1 then 1 else 0.1 + 0.6 * k
		end
	end
end

-- the koi jumps through a ring of water
ACTS.LagoonKoi = function(folder, at)
	local drops = {}
	for _ = 1, 14 do
		table.insert(drops, block(folder, Vector3.one * 0.5, rgb(110, 210, 255), Enum.PartType.Ball))
	end
	return function(t)
		for i, p in ipairs(drops) do
			local a = i / 14 * 2 * math.pi
			local k = between(t, 0.55, 1.25)
			p.CFrame = CFrame.new(at + Vector3.new(math.cos(a), 0, math.sin(a)) * (0.8 + 3.2 * k) + UP * (0.4 + 4 * math.sin(k * math.pi)))
			p.Transparency = if k <= 0 or k >= 1 then 1 else 0.15 + 0.5 * k
		end
	end
end

local queue = {}
local busy = false
-- What comes close to the camera fades, so nothing ever fills the whole screen.
local function clearView(folder)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, p in ipairs(folder:GetDescendants()) do
		if p:IsA("BasePart") then
			local near = 5 + math.min(p.Size.Magnitude * 0.4, 6)
			p.LocalTransparencyModifier = 1 - math.clamp(((p.Position - eye).Magnitude - near) / 4, 0, 1)
		end
	end
end

local function play(species, at)
	local folder = Instance.new("Folder")
	folder.Name = "NG_WorkerPower"
	local pet = PetLooks.Build(species, 1)
	pet:ScaleTo(pet:GetScale() * 0.55)
	pet.Parent = folder
	local act = ACTS[species](folder, at)
	folder.Parent = workspace
	local t0 = os.clock()
	local c
	c = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > SECONDS then
			c:Disconnect()
			folder:Destroy()
			return
		end
		act(t)
		-- the pet itself: down in a curve, a moment over the plant, up again
		local down, up = smooth(between(t, 0, 0.7)), smooth(between(t, 1.55, SECONDS))
		local a = 2.6 - 2.6 * down + 2.2 * up
		local r = 9 * (1 - down) + 9 * up
		local high = if species == "LagoonKoi" then 5.5 * math.sin(between(t, 0.2, 1.5) * math.pi) - 2 else 4.4 + 9 * (1 - down) + 11 * up
		local spot = at + Vector3.new(math.cos(a) * r, high, math.sin(a) * r)
		local face = Vector3.new(math.sin(a), 0, -math.cos(a))
		PetKit.Pose(pet, CFrame.lookAlong(spot, face), t * 1.6, 0.25)
		clearView(folder)
	end)
	task.delay(SECONDS + 0.5, function() -- whatever happens, nothing stays behind
		if folder.Parent then
			c:Disconnect()
			folder:Destroy()
		end
	end)
end

local function onPower(species, at)
	local camera = workspace.CurrentCamera
	if not ACTS[species] or typeof(at) ~= "Vector3" or not camera or (camera.CFrame.Position - at).Magnitude > SEE or #queue >= 4 then
		return
	end
	table.insert(queue, { species, at })
	if busy then
		return
	end
	busy = true
	task.spawn(function()
		while #queue > 0 do
			local item = table.remove(queue, 1)
			local ok, err = pcall(play, item[1], item[2])
			if not ok then
				warn("[WorkerPowers] " .. tostring(err))
			end
			task.wait(if ClientSettings.Get("lowEffects") then SECONDS + 1 else SECONDS - 0.4)
		end
		busy = false
	end)
end

----------------------------------------------------------------------------------------------
-- The unicorn's seven gems
----------------------------------------------------------------------------------------------
local gems = {} -- [soil part] = { folder, parts }
local function gemsOf(soil)
	local folder = Instance.new("Folder")
	folder.Name = "NG_Prism"
	local parts = {}
	for i = 1, 7 do
		parts[i] = block(folder, Vector3.one * 0.55, Color3.fromHSV((i - 1) / 7, 0.65, 1))
		parts[i].Transparency = 0.05
	end
	folder.Parent = soil
	return { folder = folder, parts = parts }
end

local function look() -- twice a second: which plants near you shine
	local camera = workspace.CurrentCamera
	local map = workspace:FindFirstChild("NightgardenMap")
	local farms = map and map:FindFirstChild("CropFarmDistrict")
	local seen = {}
	local n = 0
	for _, lot in ipairs(if farms and camera then farms:GetChildren() else {}) do
		local tiles = FarmLand.Outside(lot, camera.CFrame.Position) < 90 and lot:FindFirstChild("PlantingTiles") -- (up to 120 plants on each of 16 farms)
		for _, soil in ipairs(if tiles then tiles:GetChildren() else {}) do
			if n < 12 and soil:GetAttribute("Prism") and soil:IsA("BasePart") and (soil.Position - camera.CFrame.Position).Magnitude < 90 then
				n += 1
				seen[soil] = true
				gems[soil] = gems[soil] or gemsOf(soil)
			end
		end
	end
	for soil, g in pairs(gems) do
		if not seen[soil] then
			g.folder:Destroy()
			gems[soil] = nil
		end
	end
end

function M.Start()
	Remotes:WaitForChild("WorkerPower").OnClientEvent:Connect(onPower)
	task.spawn(function()
		while true do
			pcall(look)
			task.wait(0.5)
		end
	end)
	RunService.RenderStepped:Connect(function()
		if next(gems) == nil then
			return
		end
		local t = os.clock()
		for soil, g in pairs(gems) do
			for i, p in ipairs(g.parts) do
				local a = t * 1.1 + i / 7 * 2 * math.pi
				p.CFrame = CFrame.new(soil.Position + Vector3.new(math.cos(a) * 2.7, 3 + math.sin(t * 2 + i) * 0.5, math.sin(a) * 2.7)) * CFrame.Angles(t, a, math.pi / 4)
			end
		end
	end)
end
M.Play = play -- for pictures

return M
