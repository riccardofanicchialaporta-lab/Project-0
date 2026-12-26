--!nonstrict
-- D-130: draws every farm on this device: the plants (from the hidden parts of server FarmPlots), the open
-- and the wild fields, and the crop a thief carries. A plant grows step by step, pops when it is ripe, moves
-- a little in the wind and jumps into your arms when you pull it. Looks only; the server decides everything.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local FarmLand = require(Shared:WaitForChild("FarmLand")) :: any
local UiKit = require(script.Parent:WaitForChild("UiKit")) :: any
local Sounds = require(script.Parent:WaitForChild("Sounds")) :: any
local ClientSettings = require(script.Parent:WaitForChild("ClientSettings")) :: any
local FruitPlants = require(script.Parent:WaitForChild("FruitPlants")) :: any

local M = {}
local player = Players.LocalPlayer
local rgb, new = Color3.fromRGB, UiKit.New
local SOIL, WILD, ROPE, POST = rgb(156, 102, 62), rgb(76, 132, 52), rgb(226, 194, 140), rgb(126, 84, 52)
local SEE, SEE_PHONE, SEE_LOW, SEE_LEAST, LABEL = 250, 180, 120, 75, 17 -- studs: a plant is drawn, on a phone, on low effects, on a very slow device, its words are shown
local ROUND = 0.25 -- seconds: every plant is looked at once in this time, a few in each frame
local MOVE, MOVE_PHONE = 60, 20 -- plants that sway in the wind at once: the nearest ones before the camera
local SPROUT_UNTIL = 0.28 -- share of the growing time shown as a young plant

local art: Folder
type Item = { tile: BasePart, crop: string, model: Model?, kind: string?, scale: number, home: CFrame, pop: number?, ripe: boolean, seed: number, label: BillboardGui?, seen: boolean }
local items: { [BasePart]: any } = {}
local order: { any } = {} -- the same items in a row, so each frame can take the next few
local see = SEE
local popping: { [any]: boolean } = {} -- plants with a jump going on (they or a fruit of theirs)
local flying: { any } = {}
local carried: { [BasePart]: Model } = {}
local wilds: { [Instance]: { [number]: Model } } = {}

local function low(): boolean
	return ClientSettings.Get("lowEffects") == true
end
local function clock(): number
	return Workspace:GetServerTimeNow() + (Workspace:GetAttribute("ClockShift") or 0)
end
local function mine(lot: Instance?): boolean
	return lot ~= nil and lot:GetAttribute("PlotId") == player:GetAttribute("CropPlotId")
end
local function eye(): Vector3
	local cam = Workspace.CurrentCamera
	return if cam then cam.CFrame.Position else Vector3.zero
end
local function body(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- A short burst of bits: `style` "dirt" (falls down), "leaf" or "light" (floats up).
function M.Burst(at: Vector3, color: Color3, style: string, count: number)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
	p.Size, p.Position = Vector3.one, at
	local e = Instance.new("ParticleEmitter")
	local light = style == "light"
	e.Texture = if light then "rbxasset://textures/particles/sparkles_main.dds" else UiKit.GLOW
	e.Color = ColorSequence.new(color)
	e.LightEmission = if light then 0.8 else 0
	e.Enabled = false
	e.Speed = NumberRange.new(if light then 6 else 9, if light then 13 else 17)
	e.SpreadAngle = if light then Vector2.new(180, 180) else Vector2.new(48, 48)
	e.EmissionDirection = Enum.NormalId.Top
	e.Acceleration = Vector3.new(0, if light then -4 else -46, 0)
	e.Drag = if light then 2.5 else 0.5
	e.Lifetime = NumberRange.new(0.35, if light then 0.9 else 0.65)
	e.Rotation = NumberRange.new(0, 360)
	local s = if light then 1.1 elseif style == "leaf" then 0.7 else 0.85
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s), NumberSequenceKeypoint.new(1, if light then 0 else s * 0.4) })
	e.Parent = p
	p.Parent = Workspace.CurrentCamera
	e:Emit(if low() then math.ceil(count / 3) else count)
	task.delay(1.4, function()
		p:Destroy()
	end)
end

------------------------------------------------------------------------------------------
-- Plants
------------------------------------------------------------------------------------------
-- `kind`: a crop, "Sprout" or "Wild". Each crop has its own model for every mutation (map step 7).
local function make(kind: string, mutation: string?): Model?
	local source = art and ((mutation and art:FindFirstChild(kind .. "_" .. mutation)) or art:FindFirstChild(kind))
	return source and source:Clone() :: Model?
end
M.Make = make

-- A mutated plant sparkles in its colour.
local function dress(model: Model, mutation: string?)
	local def = mutation and Config.GetMutation(mutation)
	if not def or low() then
		return
	end
	local biggest: BasePart? = nil
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and (not biggest or p.Size.Magnitude > biggest.Size.Magnitude) then
			biggest = p
		end
	end
	if biggest then
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(def.tint:Lerp(Color3.new(1, 1, 1), 0.45))
		e.LightEmission, e.Rate, e.Speed, e.Lifetime = 0.8, 6, NumberRange.new(1, 3), NumberRange.new(0.7, 1.4)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.8), NumberSequenceKeypoint.new(1, 0) })
		e.Parent = biggest
	end
end

-- The plant that is shown: which model and how big, for this moment.
local function wanted(item: any, now: number): (string, number)
	local tile = item.tile
	if item.fruity then -- a plant that stays: it grows once and then keeps its size
		local from, to = tile:GetAttribute("Born") or now, tile:GetAttribute("Grown") or now
		local p = math.clamp((now - from) / math.max(1, to - from), 0, 1)
		if p < SPROUT_UNTIL then
			return "Sprout", 0.6 + p / SPROUT_UNTIL * 0.7
		end
		return item.crop, 0.4 + (p - SPROUT_UNTIL) / (1 - SPROUT_UNTIL) * 0.6
	end
	if tile:GetAttribute("Ready") == true then
		local size = Config.GetSize(tile:GetAttribute("SizeId"))
		return item.crop, size and size.scale or 1
	end
	local from, to = tile:GetAttribute("PlantedAt") or now, tile:GetAttribute("ReadyAt") or now
	local p = math.clamp((now - from) / math.max(1, to - from), 0, 1)
	if p < SPROUT_UNTIL then
		return "Sprout", 0.6 + p / SPROUT_UNTIL * 0.7
	end
	return item.crop, 0.3 + (p - SPROUT_UNTIL) / (1 - SPROUT_UNTIL) * 0.5
end

-- The fruits of a plant that stays: { [place] = { from, to, ripe, size, look, model, scale, pop } }.
local lastChime = 0
local pickedAt, pickRow = 0, 0
local function fruitFrame(item: any, slot: number): CFrame
	local at = FruitPlants.Places(item.crop)[slot] or CFrame.new(0, 4, 0)
	return (item.at or item.home) * CFrame.new(at.Position * math.max(item.scale, 0.1)) * at.Rotation
end
local function dropFruit(f: any)
	if f.model then
		f.model:Destroy()
		f.model = nil
	end
end
-- picked: off the branch and to the farmer; quick picks in a row sound higher and higher
local function pickFruit(item: any, slot: number, f: any)
	local model = f.model
	f.model = nil
	if not model then
		return
	end
	local at = fruitFrame(item, slot)
	if (at.Position - eye()).Magnitude > 130 then
		model:Destroy()
		return
	end
	local crop = Config.Crops[item.crop]
	M.Burst(at.Position, crop.matureColor, "leaf", 10)
	M.Burst(at.Position, rgb(96, 170, 70), "leaf", 6)
	table.insert(flying, { model = model, from = at, t0 = os.clock(), base = model:GetScale(), mine = item.mine })
	item.shake = os.clock()
	if item.mine then
		pickRow = if os.clock() - pickedAt < 1.2 then math.min(pickRow + 1, 9) else 0
		pickedAt = os.clock()
		Sounds.Play("pop", 1 + pickRow * 0.07, 0.5)
	end
end
local function fruits(item: any, now: number, far: number)
	local text = item.tile:GetAttribute("Fruits") or ""
	if text ~= item.fruitText then
		item.fruitText = text
		local seen = {}
		for slot, from, to, size, look in string.gmatch(text, "(%d+),(%d+),(%d+),(%a*),(%a*)") do
			local s = tonumber(slot) :: number
			local ripe = size ~= ""
			local old = item.fruits[s]
			seen[s] = true
			if old and old.ripe and not ripe then
				pickFruit(item, s, old)
				old = nil
			end
			local f = old or { ripe = false }
			item.fruits[s] = f
			f.from, f.to = tonumber(from), tonumber(to)
			if ripe and (not f.ripe or f.size ~= size or f.look ~= look) then
				local fresh = old ~= nil and not f.ripe
				f.ripe, f.size, f.look = true, size, look
				dropFruit(f)
				if fresh and far < 120 then
					f.pop, popping[item] = os.clock(), true
					local def = Config.GetMutation(look)
					M.Burst(fruitFrame(item, s).Position, if def then def.tint else rgb(255, 236, 120), "light", if def then 30 else 10)
					if item.mine and far < 80 and os.clock() - lastChime > 0.4 then
						lastChime = os.clock()
						Sounds.Play("pop", 1.2 + item.seed * 0.03, 0.35)
					end
				end
			end
		end
		for s, f in pairs(item.fruits) do
			if not seen[s] then
				item.fruits[s] = nil
				if f.ripe then
					pickFruit(item, s, f)
				else
					dropFruit(f)
				end
			end
		end
	end
	local shown = item.kind == item.crop and item.scale > 0.72
	for s, f in pairs(item.fruits) do
		if not shown then
			dropFruit(f)
			continue
		end
		local g = math.clamp((now - f.from) / math.max(1, f.to - f.from), 0, 1)
		local step = if f.ripe then 3 elseif g > 0.66 then 2 elseif g > 0.33 then 1 else 0 -- its colour, in steps
		if f.step ~= step then
			f.step = step
			dropFruit(f)
		end
		if not f.model then
			local look = if f.ripe and f.look ~= "" then f.look else nil
			local def = look and Config.GetMutation(look)
			local model = FruitPlants.Fruit(item.crop, look, def and def.tint, if f.ripe then 0 else 1 - step * 0.3, art)
			if not model then
				continue
			end
			f.model, f.base, f.drawn = model, model:GetAttribute("Base") or 1, nil
			if look then
				dress(model, look)
			end
			if ClientSettings.Phone() then
				for _, p in ipairs(model:GetChildren()) do
					if p:IsA("BasePart") then
						p.CastShadow = false
					end
				end
			end
			model.Parent = Workspace.CurrentCamera
		end
		local size = f.ripe and Config.GetSize(f.size)
		f.scale = if f.ripe then (size and size.scale or 1) else 0.32 + 0.42 * g
		if not f.pop and (not f.drawn or math.abs(f.drawn - f.scale) > 0.03) then
			f.drawn = f.scale
			f.model:ScaleTo(f.base * f.scale)
			f.model:PivotTo(fruitFrame(item, s))
		end
	end
end

local function strip(item: any)
	for _, f in pairs(item.fruits) do
		dropFruit(f)
	end
	if item.model then
		item.model:Destroy()
		item.model, item.kind = nil, nil
	end
	if item.label then
		item.label:Destroy()
		item.label = nil
	end
end

local function resize(item: any, scale: number)
	item.model:ScaleTo(item.base * math.max(scale, 0.02))
	item.model:PivotTo(item.home)
end

local function refresh(item: any, now: number, at: Vector3)
	local tile = item.tile
	local far = (tile.Position - at).Magnitude
	if far > see then
		if item.model then
			strip(item)
			item.seen = true
		end
		return
	end
	local kind, scale = wanted(item, now)
	local ripe = not item.fruity and tile:GetAttribute("Ready") == true
	local fresh = item.model == nil
	if item.kind ~= kind or (ripe and not item.ripe) then
		if item.model then
			item.model:Destroy()
		end
		local model = if item.fruity and kind == item.crop then FruitPlants.Body(kind, art) else make(kind, if ripe then tile:GetAttribute("Mutation") else nil)
		if not model then
			item.model = nil
			return
		end
		item.model, item.kind, item.base = model, kind, model:GetAttribute("Base") or 1
		if ripe then
			dress(model, tile:GetAttribute("Mutation"))
		end
		item.scale = -1
		if ClientSettings.Phone() then
			for _, p in ipairs(model:GetChildren()) do
				if p:IsA("BasePart") then
					p.CastShadow = false
				end
			end
		end
		model.Parent = Workspace.CurrentCamera
	end
	if math.abs(item.scale - scale) > 0.025 then
		item.scale = scale
		resize(item, scale)
	end
	-- the small shows: a seed goes in, a plant turns ripe
	if fresh and not item.seen and not ripe and now - (tile:GetAttribute("PlantedAt") or 0) < 3 then
		item.pop, popping[item] = os.clock(), true
		if far < 120 then
			M.Burst(tile.Position + Vector3.new(0, 0.5, 0), rgb(122, 80, 48), "dirt", 14)
		end
	elseif ripe and not item.ripe and not fresh then
		item.pop, popping[item] = os.clock(), true
		if far < 120 then
			local def = Config.GetMutation(tile:GetAttribute("Mutation"))
			M.Burst(tile.Position + Vector3.new(0, 4 * scale, 0), if def then def.tint else rgb(255, 236, 120), "light", if def then 34 else 14)
			if item.mine and far < 80 and os.clock() - lastChime > 0.4 then
				lastChime = os.clock()
				Sounds.Play("pop", 1.2 + item.seed * 0.03, 0.35)
			end
		end
	end
	item.seen = true
	item.ripe = ripe
	if item.fruity then
		fruits(item, now, far)
	end
end

local function add(tile: Instance)
	if not tile:IsA("BasePart") or not tile:GetAttribute("TileIndex") or items[tile] then
		return
	end
	local crop = tile:GetAttribute("Crop")
	if type(crop) ~= "string" then
		-- its facts come one by one just after it appears
		task.spawn(function()
			for _ = 1, 40 do
				task.wait(0.05)
				if not tile.Parent or type(tile:GetAttribute("Crop")) == "string" then
					break
				end
			end
			if tile.Parent and type(tile:GetAttribute("Crop")) == "string" then
				add(tile)
			end
		end)
		return
	end
	local lot = tile.Parent and tile.Parent.Parent
	local seed = ((tile:GetAttribute("X") or 0) * 7.3 + (tile:GetAttribute("Z") or 0) * 3.1) % 6.28
	local item = { tile = tile, crop = crop, scale = -1, home = tile.CFrame * CFrame.Angles(0, seed, 0), ripe = false, seed = seed, seen = false, base = 1, mine = mine(lot), lot = lot, fruits = {}, fruity = Config.Crops[crop] ~= nil and Config.Crops[crop].fruits ~= nil }
	items[tile] = item
	table.insert(order, item)
	item.at_order = #order
	if item.fruity then -- a picked fruit leaves at once, not at the next slow step
		tile:GetAttributeChangedSignal("Fruits"):Connect(function()
			if items[tile] == item and item.model then
				fruits(item, clock(), (tile.Position - eye()).Magnitude)
			end
		end)
	end
	refresh(item, clock(), eye())
end

local function remove(tile: Instance)
	local item = items[tile :: BasePart]
	if not item then
		return
	end
	items[tile :: BasePart] = nil
	local last = order[#order] -- the last one takes its place in the row
	order[item.at_order], last.at_order = last, item.at_order
	order[#order] = nil
	if item.label then
		item.label:Destroy()
	end
	local model = item.model
	local at = item.home.Position
	for slot, f in pairs(item.fruits) do -- the last fruit of a plant that stays
		if f.ripe and item.lot and item.lot:GetAttribute("OwnerUserId") ~= nil then
			pickFruit(item, slot, f)
		end
		dropFruit(f)
	end
	if not model then
		return
	end
	if not item.ripe and (at - eye()).Magnitude < 90 and item.lot and item.lot:GetAttribute("OwnerUserId") ~= nil then
		M.Burst(at + Vector3.new(0, 0.6, 0), rgb(122, 80, 48), "dirt", 14) -- dug up, or used up
		M.Burst(at + Vector3.new(0, 2.5, 0), rgb(96, 170, 70), "leaf", 14)
	end
	if item.ripe and (at - eye()).Magnitude < 130 and item.lot and item.lot:GetAttribute("OwnerUserId") ~= nil then
		-- pulled: up out of the soil and to the farmer
		local crop = Config.Crops[item.crop]
		M.Burst(at + Vector3.new(0, 0.6, 0), rgb(122, 80, 48), "dirt", 18)
		M.Burst(at + Vector3.new(0, 3, 0), crop and crop.matureColor or rgb(255, 230, 120), "leaf", 8)
		table.insert(flying, { model = model, from = item.home, t0 = os.clock(), base = item.base * item.scale, mine = item.mine })
	else
		model:Destroy()
	end
end

------------------------------------------------------------------------------------------
-- Words over a plant, only close to you
------------------------------------------------------------------------------------------
local nearest: BasePart? = nil -- the plant closest to you: the only one that says its name while it grows
local function words(item: any, now: number, me: Vector3?)
	local tile = item.tile
	if not me or not item.model or (tile.Position - me).Magnitude > LABEL then
		if item.label then
			item.label:Destroy()
			item.label = nil
		end
		return
	end
	local label = item.label
	if not label then
		label = new("BillboardGui", { Name = "PlantWords", Adornee = tile, Size = UDim2.fromScale(9, 2.5), LightInfluence = 0, MaxDistance = 60, DistanceLowerLimit = 26 }, tile) -- (never bigger than seen from 26 studs)
		local top = UiKit.Text(label, "", 20, { Name = "Top", Size = UDim2.fromScale(1, 0.5), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center }, true)
		local under = UiKit.Text(label, "", 20, { Name = "Under", Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0.46), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center })
		local _ = top, under
		item.label = label
	end
	local _, box = item.model:GetBoundingBox()
	label.StudsOffsetWorldSpace = Vector3.new(0, box.Y + 1.6, 0)
	local crop = Config.Crops[item.crop]
	local name = (if tile:GetAttribute("Fav") then "♥ " else "") .. crop.displayName
	local color, line = Color3.new(1, 1, 1), ""
	if item.fruity then
		local ready = 0
		for _, f in pairs(item.fruits) do
			if f.ripe then
				ready += 1
				local def = Config.GetMutation(f.look)
				if def then
					name = f.look .. " " .. crop.displayName
					color = def.tint:Lerp(Color3.new(1, 1, 1), 0.25)
				end
			end
		end
		if tile == nearest then
			name ..= string.format("  %d left", tile:GetAttribute("Left") or 0)
		end
		if ready > 0 then
			line = string.format("%d READY!", ready)
			label.Under.TextColor3 = rgb(150, 255, 110)
		else
			local left = math.max(0, math.ceil((tile:GetAttribute("ReadyAt") or now) - now))
			line = string.format("%d:%02d", left // 60, left % 60)
			label.Under.TextColor3 = rgb(255, 226, 120)
		end
	elseif item.ripe then
		local size, mutation = tile:GetAttribute("SizeId"), tile:GetAttribute("Mutation")
		local def = mutation and Config.GetMutation(mutation)
		if size and size ~= "Normal" then
			name = size .. " " .. name
		end
		if def then
			name = mutation .. " " .. name
			color = def.tint:Lerp(Color3.new(1, 1, 1), 0.25)
		end
		line = "READY!"
		label.Under.TextColor3 = rgb(150, 255, 110)
	else
		local left = math.max(0, math.ceil((tile:GetAttribute("ReadyAt") or now) - now))
		line = string.format("%d:%02d", left // 60, left % 60)
		label.Under.TextColor3 = rgb(255, 226, 120)
	end
	if tile ~= nearest and color == Color3.new(1, 1, 1) then
		name = ""
	end
	label.Top.Text, label.Top.TextColor3, label.Under.Text = name, color, line
end

------------------------------------------------------------------------------------------
-- Fields: brown soil in its wooden frame when they are yours. Before that there is only wild land: dark
-- high grass behind a low rope. Open a field: the wild plants fly off, the bed rises out of the ground
-- and the rope moves out.
------------------------------------------------------------------------------------------
local opening: { [Instance]: number } = {} -- a field that was bought while nobody looked: its show waits

local function bedParts(folder: Instance, bed: number): { BasePart }
	local out = {}
	local soil, frame = folder:FindFirstChild("Bed_" .. bed), folder:FindFirstChild("Frame_" .. bed)
	if soil and soil:IsA("BasePart") then
		table.insert(out, soil)
	end
	for _, p in ipairs(frame and frame:GetChildren() or {}) do
		if p:IsA("BasePart") then
			table.insert(out, p)
		end
	end
	return out
end
local function showBed(folder: Instance, bed: number, open: boolean)
	for _, p in ipairs(bedParts(folder, bed)) do
		p.Transparency, p.CanCollide = if open then 0 else 1, open
	end
end

local function rise(folder: Instance, bed: number)
	local parts = bedParts(folder, bed)
	for _, p in ipairs(parts) do
		local home = p.CFrame
		p.CFrame = home + Vector3.new(0, -2.6, 0)
		TweenService:Create(p, TweenInfo.new(0.9, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.25), { CFrame = home }):Play()
	end
end

local function flyOff(wild: Model)
	task.spawn(function()
		local t0, pivot = os.clock(), wild:GetPivot()
		while os.clock() - t0 < 0.55 and wild.Parent do
			local t = (os.clock() - t0) / 0.55
			wild:ScaleTo(math.max(0.05, 1 - t * t))
			wild:PivotTo(pivot * CFrame.new(0, math.sin(t * math.pi) * 3, 0) * CFrame.Angles(0, t * 1.2, 0))
			RunService.Heartbeat:Wait()
		end
		wild:Destroy()
	end)
end

local function fields(lot: Instance)
	local folder = lot:FindFirstChild("Beds")
	local base = FarmLand.Frame(lot)
	if not folder or not base then
		return
	end
	local open = lot:GetAttribute("Beds") or FarmLand.startBeds
	local set = wilds[lot] or {}
	wilds[lot] = set
	for bed = 1, FarmLand.beds do
		local soil = folder:FindFirstChild("Bed_" .. bed)
		if soil and soil:IsA("BasePart") then
			local x, z = FarmLand.BedCentre(bed)
			local wild = set[bed]
			local show = false
			if bed <= open and opening[lot] == bed then
				show = (soil.Position - eye()).Magnitude < 170
			end
			if bed <= open and (show or opening[lot] ~= bed) then
				soil.Color, soil.Material = SOIL, Enum.Material.Ground
				set[bed] = nil
				showBed(folder, bed, true)
				if show then
					opening[lot] = nil
					for i = -2, 2 do
						local at = (base * CFrame.new(x + i * 12, 2.5, z)).Position
						task.delay((i + 2) * 0.09, function()
							M.Burst(at, rgb(120, 190, 78), "leaf", 22)
							M.Burst(at, rgb(122, 80, 48), "dirt", 16)
							M.Burst(at, rgb(255, 230, 120), "light", 12)
						end)
					end
					Sounds.Play("field")
					rise(folder, bed)
				end
				if wild then
					if show then
						flyOff(wild)
					else
						wild:Destroy()
					end
				end
			else
				showBed(folder, bed, false)
				if not wild then
					wild = make("Wild")
					if wild then
						wild:PivotTo(base * CFrame.new(x, 0.2, z) * CFrame.Angles(0, if bed % 4 < 2 then 0 else math.pi, 0))
						wild.Parent = lot
						set[bed] = wild
					end
				end
			end
		end
	end
end

-- The rope before the first wild field on each side of the path, and the dark ground behind it. Only for
-- farms near you; two ropes, five posts and one ground part for each side.
local borders: { [Instance]: { [number]: any } } = {}
local function placeBorder(b: any, base: CFrame, z: number)
	b.z = z
	b.model:PivotTo(base * CFrame.new(b.side * 43.5, 0, z))
	local back = FarmLand.lot.z1 - 1.4
	b.ground.Size = Vector3.new(70.5, 0.16, math.max(1, back - z))
	b.ground.CFrame = base * CFrame.new(b.side * 43.2, 0.2, (back + z) / 2)
end
local function makeBorder(lot: Instance, side: number): any
	local model = new("Model", { Name = "WildRope" }, nil)
	local function part(size: Vector3, at: CFrame, color: Color3, material: Enum.Material, parent: Instance): Part
		return new("Part", { Size = size, CFrame = at, Color = color, Material = material, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, parent)
	end
	for i = -2, 2 do
		part(Vector3.new(0.9, 3.4, 0.9), CFrame.new(i * 17, 1.7, 0), POST, Enum.Material.Wood, model)
	end
	for _, y in ipairs({ 1.5, 2.7 }) do
		part(Vector3.new(69, 0.34, 0.34), CFrame.new(0, y, 0), ROPE, Enum.Material.Fabric, model)
	end
	model.WorldPivot = CFrame.new()
	local ground = part(Vector3.one, CFrame.new(), WILD, Enum.Material.Grass, model)
	ground.Name = "WildGround"
	ground.Parent = lot
	model.Parent = lot
	return { side = side, model = model, ground = ground }
end
local function border(lot: Instance, at: Vector3)
	local base = FarmLand.Frame(lot)
	if not base then
		return
	end
	local set = borders[lot]
	local middle = (base * CFrame.new(0, 0, 50)).Position
	local far = (middle - at).Magnitude > (if low() then 260 else 360)
	if far then
		if set then
			for _, b in pairs(set) do
				b.model:Destroy()
				b.ground:Destroy()
			end
			borders[lot] = nil
		end
		return
	end
	set = set or {}
	borders[lot] = set
	local open = lot:GetAttribute("Beds") or FarmLand.startBeds
	if opening[lot] then
		open = math.min(open, opening[lot] - 1)
	end
	for _, side in ipairs({ -1, 1 }) do
		local bed = open + 1
		if (bed % 2 == 1) ~= (side == -1) then
			bed += 1
		end
		local b = set[side]
		if bed > FarmLand.beds then
			if b then
				set[side] = nil
				b.model:Destroy()
				b.ground:Destroy()
			end
		else
			local _, z = FarmLand.BedCentre(bed)
			z -= 15.5
			if not b then
				b = makeBorder(lot, side)
				set[side] = b
				placeBorder(b, base, z)
			elseif b.goal ~= z and b.z ~= z then
				b.goal = z
				local from = b.z
				task.spawn(function() -- the rope walks out to the new edge of your land
					local t0 = os.clock()
					while b.goal == z and b.model.Parent do
						local t = math.min(1, (os.clock() - t0) / 1.1)
						placeBorder(b, base, from + (z - from) * (t * t * (3 - 2 * t)))
						if t >= 1 then
							break
						end
						RunService.Heartbeat:Wait()
					end
				end)
			end
		end
	end
end

------------------------------------------------------------------------------------------
-- Every frame: pops, wind, pulled crops; four times a second: growth and words
------------------------------------------------------------------------------------------
local function popScale(t: number): number -- 0 to 1 with a bounce, over 0.5 s
	local x = math.clamp(t / 0.5, 0, 1)
	return 1 + 2.7 * (x - 1) ^ 3 + 1.7 * (x - 1) ^ 2
end

local wind, land = 0, 0
local at_row, budget = 0, 0 -- the plant looked at last, and how many are due
local closest, closestFar = nil, math.huge -- of this round
local moving: { any } = {} -- the plants that sway now

-- One plant a few times a second: does it grow, is it near, is it before the camera?
local function look(item: any, now: number, at: Vector3, me: Vector3?)
	if not item.tile.Parent then
		return
	end
	refresh(item, now, at)
	words(item, now, me)
	if me then
		local far = (item.tile.Position - me).Magnitude
		if far < closestFar then
			closest, closestFar = item.tile, far
		end
	end
end

-- Which plants sway: the nearest ones the camera looks at.
local function chooseMoving(at: Vector3)
	table.clear(moving)
	local cam = Workspace.CurrentCamera
	if not cam or player:GetAttribute("VeryLow") == true then
		return
	end
	local ahead, reach = cam.CFrame.LookVector, if low() then 30 elseif ClientSettings.Phone() then 50 else 70
	for _, item in ipairs(order) do
		if item.model then
			local to = item.home.Position - at
			local far = to.Magnitude
			if far < reach and (far < 14 or to:Dot(ahead) > 0) then
				item.far = far
				table.insert(moving, item)
			end
		end
	end
	local most = if ClientSettings.Phone() or low() then MOVE_PHONE else MOVE
	if #moving > most then
		table.sort(moving, function(a, b)
			return a.far < b.far
		end)
		for i = #moving, most + 1, -1 do
			moving[i] = nil
		end
	end
end

local function swayOne(item: any, clockNow: number)
	local model = item.model
	local s = math.sin(clockNow * 1.7 + item.seed * 3)
	local up = 0
	if item.ripe then -- a ripe one hops now and then: "pull me!"
		local beat = (clockNow * 0.33 + item.seed) % 1
		if beat < 0.12 then
			up = math.sin(beat / 0.12 * math.pi) * 0.7
		end
	end
	local shake = if item.shake and clockNow - item.shake < 0.4 then math.sin((clockNow - item.shake) * 40) * 0.12 * (1 - (clockNow - item.shake) / 0.4) else 0
	item.at = item.home * CFrame.new(0, up, 0) * CFrame.Angles(s * 0.035 + shake, 0, math.cos(clockNow * 1.3 + item.seed) * 0.03)
	model:PivotTo(item.at)
	for slot, f in pairs(item.fruits) do
		if f.model then
			local bob = 0
			if f.ripe then -- a ripe fruit hops now and then: "pick me!"
				local beat = (clockNow * 0.4 + item.seed + slot * 0.31) % 1
				bob = if beat < 0.14 then math.sin(beat / 0.14 * math.pi) * 0.45 else 0
			end
			f.model:PivotTo(fruitFrame(item, slot) * CFrame.new(0, bob, 0) * CFrame.Angles(s * 0.09, 0, shake * 2))
		end
	end
end

-- A plant or a fruit that just came or turned ripe jumps up, also far away.
local function popOne(item: any, clockNow: number)
	local busy = false
	if item.model and item.pop then
		local t = clockNow - item.pop
		local from = if item.ripe then 0.7 else 0
		resize(item, item.scale * (from + (1 - from) * popScale(t)))
		if t >= 0.5 then
			item.pop = nil
		else
			busy = true
		end
	end
	for slot, f in pairs(item.fruits) do
		if f.model and f.pop then
			local t = clockNow - f.pop
			f.drawn = f.scale * (0.5 + 0.5 * popScale(t))
			f.model:ScaleTo(f.base * f.drawn)
			f.model:PivotTo(fruitFrame(item, slot))
			if t >= 0.5 then
				f.pop = nil
			else
				busy = true
			end
		end
	end
	if not busy then
		popping[item] = nil
	end
end

local function step(dt: number)
	local clockNow = os.clock()
	wind += dt
	local at = eye()
	land += dt
	if land >= 0.8 then
		land = 0
		see = if player:GetAttribute("VeryLow") == true then SEE_LEAST elseif low() then SEE_LOW elseif ClientSettings.Phone() then SEE_PHONE else SEE
		for lot in pairs(wilds) do
			if opening[lot] then
				fields(lot)
			end
			border(lot, at)
		end
	end
	-- a few plants in every frame, all of them in one round
	budget = math.min(budget + #order * dt / ROUND, #order)
	if budget >= 1 then
		local now = clock()
		local root = body()
		local me = root and player:GetAttribute("InFight") ~= true and root.Position or nil
		for _ = 1, math.floor(budget) do
			budget -= 1
			at_row += 1
			if at_row > #order then
				at_row = 1
				nearest, closest, closestFar = closest, nil, math.huge
				chooseMoving(at)
			end
			local item = order[at_row]
			if item then
				look(item, now, at, me)
			end
		end
	end
	for item in pairs(popping) do
		if items[item.tile] == item then
			popOne(item, clockNow)
		else
			popping[item] = nil
		end
	end
	if wind >= (if low() then 0.1 elseif ClientSettings.Phone() then 0.045 else 0.03) then
		wind = 0
		for _, item in ipairs(moving) do
			if item.model and not item.pop and items[item.tile] == item then
				swayOne(item, clockNow)
			end
		end
	end
	for i = #flying, 1, -1 do
		local f = flying[i]
		local t = (clockNow - f.t0) / 0.5
		local root = body()
		local goal = if f.mine and root then root.Position + Vector3.new(0, 1.2, 0) else f.from.Position + Vector3.new(0, 9, 0)
		if t >= 1 or not f.model.Parent then
			f.model:Destroy()
			table.remove(flying, i)
			if f.mine and root then
				M.Burst(goal, rgb(255, 236, 140), "light", 10)
			end
		else
			local k = t * t * (3 - 2 * t)
			local pos = f.from.Position:Lerp(goal, k) + Vector3.new(0, math.sin(t * math.pi) * 7, 0)
			f.model:ScaleTo(f.base * (1 - 0.72 * k))
			f.model:PivotTo(CFrame.new(pos) * CFrame.Angles(t * 5, t * 8, 0))
		end
	end
	for p, model in pairs(carried) do
		model:PivotTo(p.CFrame * CFrame.new(0, -0.6, 0) * CFrame.Angles(0, clockNow * 1.6, 0))
	end
end

function M.Start()
	art = ReplicatedStorage:WaitForChild("FarmArt", 60) :: Folder
	local map = Workspace:WaitForChild("NightgardenMap", 60)
	local district = map and map:WaitForChild("CropFarmDistrict", 60)
	if not art or not district then
		warn("[FarmView] no farm art or no farms")
		return
	end
	local function lotAdded(lot: Instance)
		if lot:GetAttribute("PlotType") ~= "Crop" then
			return
		end
		task.spawn(function()
			local folder = lot:WaitForChild("Beds", 60)
			fields(lot)
			if folder then -- a field's parts come when you come near (streaming): give them the right look again
				folder.DescendantAdded:Connect(function(p)
					local bed = tonumber(string.match(p.Name, "^Bed_(%d+)$"))
					if bed then
						fields(lot)
					elseif p:IsA("BasePart") and p.Parent then
						bed = tonumber(string.match(p.Parent.Name, "^Frame_(%d+)$"))
						if bed and (bed > (lot:GetAttribute("Beds") or FarmLand.startBeds) or opening[lot] == bed) then
							p.Transparency, p.CanCollide = 1, false
						end
					end
				end)
			end
			if folder then -- a field out of sight does not keep its wild plants
				folder.ChildRemoved:Connect(function(soil)
					local bed = tonumber(string.match(soil.Name, "^Bed_(%d+)$"))
					local set = wilds[lot]
					local wild = bed and set and set[bed]
					if wild then
						set[bed] = nil
						wild:Destroy()
					end
				end)
			end
			local had = lot:GetAttribute("Beds") or FarmLand.startBeds
			lot:GetAttributeChangedSignal("Beds"):Connect(function()
				local n = lot:GetAttribute("Beds") or FarmLand.startBeds
				opening[lot] = if n == had + 1 then n else nil -- one more = bought; all at once = somebody joined
				had = n
				fields(lot)
				border(lot, eye())
			end)
		end)
		local function plants(folder: Instance)
			if folder.Name == "PlantingTiles" then
				folder.ChildAdded:Connect(add)
				folder.ChildRemoved:Connect(remove)
				for _, tile in ipairs(folder:GetChildren()) do
					task.spawn(add, tile)
				end
			end
		end
		lot.ChildAdded:Connect(plants)
		for _, child in ipairs(lot:GetChildren()) do
			plants(child)
		end
	end
	district.ChildAdded:Connect(lotAdded)
	for _, lot in ipairs(district:GetChildren()) do
		lotAdded(lot)
		task.wait()
	end
	-- the farm is given to you a moment after you join
	player:GetAttributeChangedSignal("CropPlotId"):Connect(function()
		for _, item in pairs(items) do
			item.mine = mine(item.lot)
		end
	end)
	local function carry(p: Instance)
		if p:IsA("BasePart") and p:IsDescendantOf(Workspace) then
			local model = make(p:GetAttribute("Crop") or "", p:GetAttribute("Mutation"))
			if model then
				dress(model, p:GetAttribute("Mutation"))
				model:ScaleTo((model:GetAttribute("Base") or 1) * 0.62 * math.min(p:GetAttribute("Scale") or 1, 1.7))
				model.Parent = Workspace.CurrentCamera
				carried[p] = model
			end
		end
	end
	CollectionService:GetInstanceAddedSignal("NG_CarriedCrop"):Connect(carry)
	CollectionService:GetInstanceRemovedSignal("NG_CarriedCrop"):Connect(function(p)
		local model = carried[p :: BasePart]
		if model then
			carried[p :: BasePart] = nil
			model:Destroy()
		end
	end)
	for _, p in ipairs(CollectionService:GetTagged("NG_CarriedCrop")) do
		carry(p)
	end
	RunService.Heartbeat:Connect(step)
end

return M
