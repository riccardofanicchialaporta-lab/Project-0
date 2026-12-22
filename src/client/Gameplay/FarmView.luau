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

local M = {}
local player = Players.LocalPlayer
local rgb, new = Color3.fromRGB, UiKit.New
local SOIL, WILD = rgb(156, 102, 62), rgb(98, 160, 66)
local SEE, SEE_LOW, LABEL = 250, 130, 17 -- studs: a plant is drawn, on low effects, its words are shown
local SPROUT_UNTIL = 0.28 -- share of the growing time shown as a young plant

local art: Folder
type Item = { tile: BasePart, crop: string, model: Model?, kind: string?, scale: number, home: CFrame, pop: number?, ripe: boolean, seed: number, label: BillboardGui?, seen: boolean }
local items: { [BasePart]: any } = {}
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

local function strip(item: any)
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

local lastChime = 0
local function refresh(item: any, now: number, at: Vector3)
	local tile = item.tile
	local far = (tile.Position - at).Magnitude
	if far > (if low() then SEE_LOW else SEE) then
		if item.model then
			strip(item)
			item.seen = true
		end
		return
	end
	local kind, scale = wanted(item, now)
	local ripe = tile:GetAttribute("Ready") == true
	local fresh = item.model == nil
	if item.kind ~= kind or (ripe and not item.ripe) then
		if item.model then
			item.model:Destroy()
		end
		local model = make(kind, if ripe then tile:GetAttribute("Mutation") else nil)
		if not model then
			item.model = nil
			return
		end
		item.model, item.kind, item.base = model, kind, model:GetAttribute("Base") or 1
		if ripe then
			dress(model, tile:GetAttribute("Mutation"))
		end
		item.scale = -1
		model.Parent = Workspace.CurrentCamera
	end
	if math.abs(item.scale - scale) > 0.025 then
		item.scale = scale
		resize(item, scale)
	end
	-- the small shows: a seed goes in, a plant turns ripe
	if fresh and not item.seen and not ripe and now - (tile:GetAttribute("PlantedAt") or 0) < 3 then
		item.pop = os.clock()
		if far < 120 then
			M.Burst(tile.Position + Vector3.new(0, 0.5, 0), rgb(122, 80, 48), "dirt", 14)
		end
	elseif ripe and not item.ripe and not fresh then
		item.pop = os.clock()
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
	local item = { tile = tile, crop = crop, scale = -1, home = tile.CFrame * CFrame.Angles(0, seed, 0), ripe = false, seed = seed, seen = false, base = 1, mine = mine(lot), lot = lot }
	items[tile] = item
	refresh(item, clock(), eye())
end

local function remove(tile: Instance)
	local item = items[tile :: BasePart]
	if not item then
		return
	end
	items[tile :: BasePart] = nil
	if item.label then
		item.label:Destroy()
	end
	local model = item.model
	if not model then
		return
	end
	local at = item.home.Position
	if item.ripe and (at - eye()).Magnitude < 130 and item.lot:GetAttribute("OwnerUserId") ~= nil then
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
		label = new("BillboardGui", { Name = "PlantWords", Adornee = tile, Size = UDim2.fromScale(9, 2.5), LightInfluence = 0, MaxDistance = 60 }, tile)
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
	if item.ripe then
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
-- Fields: brown soil when they are yours, wild high grass before
------------------------------------------------------------------------------------------
local function fields(lot: Instance, show: boolean)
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
			if bed <= open then
				local wild = set[bed]
				soil.Material = Enum.Material.Ground
				if wild then
					set[bed] = nil
					if show and (soil.Position - eye()).Magnitude < 260 then
						-- the field opens: the wild plants fly off, the soil comes through
						local x, z = FarmLand.BedCentre(bed)
						for i = -2, 2 do
							local at = (base * CFrame.new(x + i * 12, 2.5, z)).Position
							task.delay((i + 2) * 0.09, function()
								M.Burst(at, rgb(120, 190, 78), "leaf", 26)
								M.Burst(at, rgb(255, 230, 120), "light", 16)
								Sounds.Play("pop", 0.9 + i * 0.08, 0.4)
							end)
						end
						Sounds.Play("firework", 1, 0.5)
						Sounds.Play("happy", 1, 0.5)
						TweenService:Create(soil, TweenInfo.new(0.7), { Color = SOIL }):Play()
						task.spawn(function()
							local t0, pivot = os.clock(), wild:GetPivot()
							while os.clock() - t0 < 0.55 do
								local t = (os.clock() - t0) / 0.55
								wild:ScaleTo(math.max(0.05, 1 - t * t))
								wild:PivotTo(pivot * CFrame.new(0, math.sin(t * math.pi) * 3, 0) * CFrame.Angles(0, t * 1.2, 0))
								RunService.RenderStepped:Wait()
							end
							wild:Destroy()
						end)
					else
						soil.Color = SOIL
						wild:Destroy()
					end
				else
					soil.Color = SOIL
				end
			elseif not set[bed] then
				soil.Color, soil.Material = WILD, Enum.Material.Grass
				local wild = make("Wild")
				if wild then
					local x, z = FarmLand.BedCentre(bed)
					wild:PivotTo(base * CFrame.new(x, FarmLand.top - 0.8, z) * CFrame.Angles(0, if bed % 4 < 2 then 0 else math.pi, 0))
					wild.Parent = lot
					set[bed] = wild
				end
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

local slow, wind = 0, 0
local function step(dt: number)
	local clockNow = os.clock()
	slow += dt
	wind += dt
	local at = eye()
	if slow >= 0.25 then
		slow = 0
		local now = clock()
		local root = body()
		local me = root and player:GetAttribute("InFight") ~= true and root.Position or nil
		local best = math.huge
		nearest = nil
		for tile in pairs(items) do
			local far = if me then (tile.Position - me).Magnitude else math.huge
			if far < best then
				nearest, best = tile, far
			end
		end
		for tile, item in pairs(items) do
			if tile.Parent then
				refresh(item, now, at)
				words(item, now, me)
			end
		end
	end
	local sway = wind >= (if low() then 0.12 else 0.03)
	if sway then
		wind = 0
	end
	for _, item in pairs(items) do
		local model = item.model
		if model then
			if item.pop then
				local t = clockNow - item.pop
				local from = if item.ripe then 0.7 else 0
				resize(item, item.scale * (from + (1 - from) * popScale(t)))
				if t >= 0.5 then
					item.pop = nil
				end
			elseif sway and (item.home.Position - at).Magnitude < 70 then
				local s = math.sin(clockNow * 1.7 + item.seed * 3)
				local up = 0
				if item.ripe then -- a ripe one hops now and then: "pull me!"
					local beat = (clockNow * 0.33 + item.seed) % 1
					if beat < 0.12 then
						up = math.sin(beat / 0.12 * math.pi) * 0.7
					end
				end
				model:PivotTo(item.home * CFrame.new(0, up, 0) * CFrame.Angles(s * 0.035, 0, math.cos(clockNow * 1.3 + item.seed) * 0.03))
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
			fields(lot, false)
			if folder then -- a field's part comes when you come near (streaming): give it the right look again
				folder.ChildAdded:Connect(function(soil)
					local bed = tonumber(string.match(soil.Name, "^Bed_(%d+)$"))
					if bed and soil:IsA("BasePart") then
						local open = bed <= (lot:GetAttribute("Beds") or FarmLand.startBeds)
						soil.Color = if open then SOIL else WILD
						soil.Material = if open then Enum.Material.Ground else Enum.Material.Grass
						fields(lot, false)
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
				fields(lot, n == had + 1) -- one more = bought; all at once = somebody joined
				had = n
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
