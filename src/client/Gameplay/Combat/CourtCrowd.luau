--!strict
-- D-127: what stands around a court that floats far from the map (Arena bots, raid duels): a meadow,
-- two rows of seats with fruit and vegetable fans, corner towers with banners, bunting and trees.
-- Looks only, built on this device and never sent by the server, which just marks its court with the
-- attributes Stands, Size, Thick, WallHeight and Accent (DuelGrounds). It goes away with the court.
-- The fans hop, and jump high for a moment after a hit (Crowd.Cheer). Low effects: no fans.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ClientSettings = require(script.Parent.Parent:WaitForChild("ClientSettings"))

local Crowd = {}

local rgb = Color3.fromRGB
local FANS = {
	{ rgb(238, 74, 66), rgb(70, 170, 70) }, -- tomato
	{ rgb(255, 150, 46), rgb(96, 140, 60) }, -- pumpkin
	{ rgb(255, 214, 74), rgb(110, 190, 80) }, -- corn
	{ rgb(92, 120, 236), rgb(120, 200, 110) }, -- blueberry
	{ rgb(244, 120, 176), rgb(90, 190, 90) }, -- turnip
	{ rgb(126, 210, 88), rgb(60, 150, 70) }, -- cabbage
}
local FLAGS = { rgb(255, 92, 92), rgb(255, 206, 64), rgb(84, 186, 255), rgb(120, 220, 110), rgb(255, 255, 255) }

type Fan = { parts: { BasePart }, homes: { CFrame }, phase: number, speed: number }
local fans: { Fan } = {}
local court: Model? = nil
-- each side's seats, fans and tower: gone while the camera stands among them (or they fill the picture)
local sides: { { out: Vector3, at: Vector3, edge: number, parts: { BasePart }, hidden: boolean } } = {}
local cheerUntil = 0
local beat: RBXScriptConnection? = nil

local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

local function fan(parent: Instance, at: CFrame, kind: number, rng: Random)
	local look = FANS[kind]
	local s = rng:NextNumber(2.5, 3.2)
	at *= CFrame.new(0, s / 2, 0) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0)
	local parts, homes = {}, {}
	local function add(size: Vector3, offset: CFrame, color: Color3, shape: Enum.PartType?)
		local p = part(parent, size, at * offset, color, shape)
		p.CastShadow = false
		table.insert(parts, p :: BasePart)
		table.insert(homes, p.CFrame)
	end
	add(Vector3.new(s, s, s), CFrame.new(), look[1], Enum.PartType.Ball)
	add(Vector3.new(0.5, 1.1, 1.4), CFrame.new(0, s * 0.55, 0) * CFrame.Angles(0, 0, 0.5), look[2])
	for side = -1, 1, 2 do
		add(Vector3.new(0.38, 0.62, 0.3), CFrame.new(side * s * 0.17, s * 0.1, -s * 0.46), rgb(40, 34, 44))
	end
	table.insert(fans, { parts = parts, homes = homes, phase = rng:NextNumber(0, 6), speed = rng:NextNumber(5, 7.5) })
end

local lastHop = 0
local function hop()
	local now = os.clock()
	local camera = Workspace.CurrentCamera
	for _, s in ipairs(sides) do
		local hide = camera ~= nil and (camera.CFrame.Position - s.at):Dot(s.out) > s.edge
		if hide ~= s.hidden then
			s.hidden = hide
			for _, p in ipairs(s.parts) do
				p.LocalTransparencyModifier = if hide then 1 else 0
			end
		end
	end
	local loud = now < cheerUntil
	-- the crowd needs no 60 pictures a second: 20 on a phone (30 while it cheers), nobody moves behind the camera
	if now - lastHop < (if ClientSettings.Phone() then (if loud then 0.032 else 0.048) else 0.015) then
		return
	end
	lastHop = now
	local parts, frames = {}, {}
	for _, f in ipairs(fans) do
		local s = f.side
		if s and (s.hidden or (camera and (s.at + s.out * s.edge - camera.CFrame.Position):Dot(camera.CFrame.LookVector) < -s.edge)) then
			continue
		end
		local wave = math.abs(math.sin(now * f.speed * (if loud then 1.5 else 0.6) + f.phase))
		local up = Vector3.new(0, wave * (if loud then 2.2 else 0.45), 0)
		for i, p in ipairs(f.parts) do
			table.insert(parts, p)
			table.insert(frames, f.homes[i] + up)
		end
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

local function clear()
	table.clear(fans)
	table.clear(sides)
	court = nil
	if beat then
		beat:Disconnect()
		beat = nil
	end
end

local function build(model: Model)
	local floor = model:WaitForChild("Floor", 10)
	if not floor or not floor:IsA("BasePart") or not model.Parent then
		return
	end
	clear()
	court = model
	local size, thick = model:GetAttribute("Size") :: number, model:GetAttribute("Thick") :: number
	local wall, accent = model:GetAttribute("WallHeight") :: number, model:GetAttribute("Accent") :: Color3
	local top = CFrame.new(floor.Position + Vector3.new(0, floor.Size.Y / 2, 0))
	local rng = Random.new(7)
	local folder = Instance.new("Folder")
	folder.Name = "Stands"
	local edge = size / 2 + thick
	-- the meadow, with a soft lower ring, so the court is a small island
	local wide = size * 2.3
	part(folder, Vector3.new(3, wide, wide), top * CFrame.new(0, -2.1, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(126, 206, 92), Enum.PartType.Cylinder)
	part(folder, Vector3.new(10, wide * 0.93, wide * 0.93), top * CFrame.new(0, -8.5, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(176, 122, 84), Enum.PartType.Cylinder)
	local low = ClientSettings.Get("lowEffects") == true
	for side = 0, 3 do
		local face = top * CFrame.Angles(0, side * math.pi / 2, 0)
		local before = #folder:GetChildren()
		local firstFan = #fans + 1
		for row = 1, 2 do
			local high = wall - 0.5 + (row - 1) * 3.6
			local z = edge + 3.6 + (row - 1) * 5
			part(folder, Vector3.new(size * 0.94, high + 1, 5), face * CFrame.new(0, high / 2 - 0.5, z), if row == 1 then rgb(255, 246, 228) else accent)
			part(folder, Vector3.new(size * 0.94, 0.4, 5.2), face * CFrame.new(0, high + 0.1, z), if row == 1 then accent else rgb(255, 246, 228))
			if not low then
				local n = 8 - row
				for i = 1, n do
					local x = (i - (n + 1) / 2) * size * 0.88 / n + rng:NextNumber(-0.8, 0.8)
					fan(folder, face * CFrame.new(x, high + 0.3, z), rng:NextInteger(1, #FANS), rng)
				end
			end
		end
		-- a corner tower with a banner, and the bunting to the next one
		local tall = wall + 13
		local corner = face * CFrame.new(edge + 5, 0, edge + 5)
		part(folder, Vector3.new(4, tall, 4), corner * CFrame.new(0, tall / 2 - 1, 0), rgb(255, 246, 228))
		part(folder, Vector3.new(5.2, 1.2, 5.2), corner * CFrame.new(0, tall - 0.8, 0), accent)
		part(folder, Vector3.new(4, 4, 4), corner * CFrame.new(0, tall + 1.4, 0), rgb(255, 206, 64), Enum.PartType.Ball)
		local inward = corner * CFrame.Angles(0, math.pi / 4, 0)
		part(folder, Vector3.new(3.4, 8, 0.3), inward * CFrame.new(0, tall - 6, -3), accent)
		part(folder, Vector3.new(1.1, 8.1, 0.36), inward * CFrame.new(0, tall - 6, -3), rgb(255, 255, 255))
		for i = 1, 13 do
			local t = i / 14
			local sag = -4.5 * math.sin(t * math.pi)
			part(folder, Vector3.new(1.9, 2.2, 0.15), face * CFrame.new((t - 0.5) * 2 * (edge + 5), tall - 3 + sag, edge + 5) * CFrame.Angles(0, 0, (t - 0.5) * 0.7), FLAGS[(i + side) % #FLAGS + 1])
		end
		table.insert(sides, { out = face.ZVector, at = top.Position, edge = edge - 1, parts = table.move(folder:GetChildren(), before + 1, #folder:GetChildren(), 1, {}) :: any, hidden = false })
		for i = firstFan, #fans do
			(fans[i] :: any).side = sides[#sides]
		end
	end
	for i = 1, 14 do
		local a = (i + 0.5) / 14 * 2 * math.pi
		local far = size * rng:NextNumber(0.97, 1.06)
		local at = top * CFrame.new(math.cos(a) * far, -0.6, math.sin(a) * far)
		local tall = rng:NextNumber(9, 14)
		part(folder, Vector3.new(2, tall, 2), at * CFrame.new(0, tall / 2, 0), rgb(150, 98, 62))
		local crown = rgb(94, 196, 84):Lerp(rgb(170, 224, 90), rng:NextNumber())
		part(folder, Vector3.one * 10, at * CFrame.new(0, tall + 2, 0), crown, Enum.PartType.Ball)
		part(folder, Vector3.one * 7, at * CFrame.new(3, tall - 0.5, 2), crown, Enum.PartType.Ball)
		part(folder, Vector3.one * 6.5, at * CFrame.new(-3, tall, -2), crown, Enum.PartType.Ball)
	end
	folder.Parent = model
	beat = RunService.Heartbeat:Connect(hop)
end

-- Somebody was hit or knocked out: the crowd jumps.
function Crowd.Cheer(seconds: number?)
	cheerUntil = math.max(cheerUntil, os.clock() + (seconds or 0.9))
end

function Crowd.Start()
	local function look(child: Instance)
		if child:IsA("Model") and child:GetAttribute("Stands") == true then
			local ok, err = pcall(build, child)
			if not ok then
				warn("[Combat] no stands: " .. tostring(err))
			end
		end
	end
	Workspace.ChildAdded:Connect(function(child)
		task.defer(look, child)
	end)
	Workspace.ChildRemoved:Connect(function(child)
		if child == court then
			clear()
		end
	end)
	for _, child in ipairs(Workspace:GetChildren()) do
		task.spawn(look, child)
	end
end

return Crowd
