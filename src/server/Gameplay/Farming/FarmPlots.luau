--!strict
-- Assigns one farm per player and owns what stands on it (D-130, free planting): one hidden part
-- "Tile_<n>" for each plant, made where the plant is and gone with it. The part carries the facts
-- (attributes) and the Pull and Steal prompts; every screen draws the plant itself (client FarmView).
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local FarmLand = require(game:GetService("ReplicatedStorage").Shared.Gameplay.FarmLand)

local FarmPlots = {}

local owners: { [number]: Player } = {} -- plotId -> player
local plotOf: { [Player]: number } = {}

local function district(): Instance
	return workspace:WaitForChild("NightgardenMap"):WaitForChild("CropFarmDistrict")
end

local lots: { [number]: Model } = {}
function FarmPlots.GetLot(plotId: number): Model?
	if type(plotId) ~= "number" or plotId % 1 ~= 0 then
		return nil -- not a whole number (NaN and infinity included): there is no such lot
	end
	local known = lots[plotId]
	if known and known.Parent then
		return known
	end
	local lot = district():FindFirstChild(string.format("CropPlot_%02d", plotId)) :: Model?
	lots[plotId] = lot :: any
	return lot
end

local function allPlotIds(): { number }
	local ids = {}
	for _, lot in ipairs(district():GetChildren()) do
		local id = lot:GetAttribute("PlotId")
		if lot:GetAttribute("PlotType") == "Crop" and type(id) == "number" then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids
end

local function makePrompt(tile: BasePart, name: string, action: string, object: string, hold: number)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = hold
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false -- each player's own client enables the prompts that apply to them
	prompt.Parent = tile
end

local function plantsOf(plotId: number): Folder?
	local lot = FarmPlots.GetLot(plotId)
	return lot and lot:FindFirstChild("PlantingTiles") :: Folder?
end

-- The part of one plant, made at its farm place.
function FarmPlots.MakeTile(plotId: number, index: number, x: number, z: number): BasePart?
	local folder, at = plantsOf(plotId), FarmLand.World(FarmPlots.GetLot(plotId), x, z)
	if not folder or not at then
		return nil
	end
	local tile = Instance.new("Part")
	tile.Name = string.format("Tile_%d", index)
	tile.Anchored = true
	tile.CanCollide, tile.CanQuery, tile.CanTouch, tile.CastShadow = false, false, false, false
	tile.Transparency = 1
	tile.Size = Vector3.new(4, 0.3, 4)
	tile.CFrame = at
	tile:SetAttribute("PlotId", plotId)
	tile:SetAttribute("TileIndex", index)
	tile:SetAttribute("X", x)
	tile:SetAttribute("Z", z)
	tile:SetAttribute("Unlocked", true)
	tile:SetAttribute("Occupied", true)
	tile:SetAttribute("Ready", false)
	-- Perfect Pull (Stage 9A): a long hold, so the player can let go inside the glow first
	makePrompt(tile, "HarvestPrompt", "Pull", "Ripe crop", Config.Pull.promptHoldSeconds)
	-- Stealing (Stage 9D): off by default. A visitor's own client shows it on a ripe crop
	-- of another farm; the server re-checks everything (Steal.HoldBegan / Steal.Try).
	makePrompt(tile, "StealPrompt", "Steal", "Ripe crop", Config.Steal.holdSeconds)
	tile.Parent = folder
	return tile
end

-- Makes the folder for the plants and the owner's sign over the gate of every farm (safe to repeat).
function FarmPlots.BuildAllTiles()
	for _, plotId in ipairs(allPlotIds()) do
		local lot = FarmPlots.GetLot(plotId) :: Model
		local old = lot:FindFirstChild("PlantingTiles")
		if old then
			old:Destroy()
		end
		local folder = Instance.new("Folder")
		folder.Name = "PlantingTiles"
		local base = FarmLand.Base(lot)
		lot:SetAttribute("Frame", if base then base.CFrame else nil)
		lot:SetAttribute("Beds", FarmLand.startBeds)
		local at = FarmLand.World(lot, 0, FarmLand.lot.z0)
		if at then
			local sign = Instance.new("Part")
			sign.Name = "OwnerSignAnchor"
			sign.Anchored = true
			sign.CanCollide, sign.CanQuery, sign.CanTouch = false, false, false
			sign.Transparency = 1
			sign.Size = Vector3.new(1, 1, 1)
			sign.CFrame = at * CFrame.new(0, 19, 0)
			local gui = Instance.new("BillboardGui")
			gui.Name = "OwnerSign"
			gui.Size = UDim2.fromScale(22, 4.8)
			gui.MaxDistance = 330
			gui.LightInfluence = 0
			gui.Enabled = false
			for i, name in ipairs({ "Owner", "Worth" }) do
				local text = Instance.new("TextLabel")
				text.Name = name
				text.Position = UDim2.fromScale(0, if i == 1 then 0 else 0.6)
				text.Size = UDim2.fromScale(1, if i == 1 then 0.6 else 0.36)
				text.BackgroundTransparency = 1
				text.TextColor3 = if i == 1 then Color3.new(1, 1, 1) else Color3.fromRGB(255, 222, 96)
				text.TextScaled = true
				text.FontFace = Font.new("rbxasset://fonts/families/BuilderExtended.json", Enum.FontWeight.ExtraBold)
				text.Text = ""
				local edge = Instance.new("UIStroke")
				edge.Thickness = 3
				edge.Color = Color3.fromRGB(40, 24, 32)
				edge.LineJoinMode = Enum.LineJoinMode.Round
				edge.Parent = text
				text.Parent = gui
			end
			gui.Parent = sign
			sign.Parent = folder
		end
		folder.Parent = lot
	end
end

function FarmPlots.Assign(player: Player): number?
	if plotOf[player] then
		return plotOf[player]
	end
	for _, plotId in ipairs(allPlotIds()) do
		if not owners[plotId] then
			owners[plotId] = player
			plotOf[player] = plotId
			local lot = FarmPlots.GetLot(plotId) :: Model
			lot:SetAttribute("OwnerUserId", player.UserId)
			FarmPlots.SetSign(plotId, player.DisplayName .. "'s Farm")
			local folder = plantsOf(plotId)
			local sign = folder and folder:FindFirstChild("OwnerSignAnchor")
			local gui = sign and sign:FindFirstChild("OwnerSign")
			if gui and gui:IsA("BillboardGui") then
				gui.Enabled = true
			end
			return plotId
		end
	end
	return nil -- every farm on this server is taken; the player can still explore
end

function FarmPlots.PlotOf(player: Player): number?
	return plotOf[player]
end

function FarmPlots.OwnerOf(plotId: number): Player?
	return owners[plotId]
end

-- The part of plant number `index`, or nil when nothing grows there.
function FarmPlots.GetTile(plotId: number, index: number): BasePart?
	if type(index) ~= "number" or index % 1 ~= 0 then
		return nil
	end
	local folder = plantsOf(plotId)
	return folder and folder:FindFirstChild(string.format("Tile_%d", index)) :: BasePart?
end

-- Sets the words over a farm's gate: the owner, and under it (after a line break) Farm Worth. Only
-- writes when the text really changed, so it is cheap to call every tick.
function FarmPlots.SetSign(plotId: number, text: string)
	local folder = plantsOf(plotId)
	local sign = folder and folder:FindFirstChild("OwnerSignAnchor")
	local gui = sign and sign:FindFirstChild("OwnerSign")
	if not gui then
		return
	end
	local parts = string.split(text, "\n")
	for i, name in ipairs({ "Owner", "Worth" }) do
		local label = gui:FindFirstChild(name)
		local words = parts[i] or ""
		if label and label:IsA("TextLabel") and label.Text ~= words then
			label.Text = words
		end
	end
end

-- Tells every screen how many fields of this farm are open (client FarmView draws them).
function FarmPlots.ApplyExpansion(plotId: number, tier: number)
	local lot = FarmPlots.GetLot(plotId)
	if lot then
		lot:SetAttribute("Beds", FarmLand.startBeds + tier)
	end
end

function FarmPlots.Release(player: Player)
	local plotId = plotOf[player]
	if not plotId then
		return
	end
	plotOf[player] = nil
	owners[plotId] = nil
	local lot = FarmPlots.GetLot(plotId)
	if lot then
		lot:SetAttribute("OwnerUserId", nil)
		lot:SetAttribute("FarmWorth", nil)
		lot:SetAttribute("Shield", nil)
		local folder = lot:FindFirstChild("PlantingTiles")
		if folder then
			for _, tile in ipairs(folder:GetChildren()) do
				if tile:GetAttribute("TileIndex") then
					tile:Destroy()
				end
			end
			local sign = folder:FindFirstChild("OwnerSignAnchor")
			local gui = sign and sign:FindFirstChild("OwnerSign")
			if gui and gui:IsA("BillboardGui") then
				gui.Enabled = false
			end
		end
		FarmPlots.ApplyExpansion(plotId, 0)
	end
end

-- The plant is gone (pulled, stolen): its part goes with it.
function FarmPlots.ClearTile(tile: BasePart)
	tile:Destroy()
end

-- A tall beam of light above a plant that the whole server can see (Stage 9A Lightpillar).
-- Removed with the crop. No collision, no queries, no shadow: it costs one part.
function FarmPlots.ShowLightpillar(tile: BasePart, color: Color3)
	local p = Instance.new("Part")
	p.Name = "Lightpillar"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.35
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(300, 3, 3)
	p.CFrame = tile.CFrame * CFrame.new(0, 150, 0) * CFrame.Angles(0, 0, math.rad(90))
	p.Parent = tile
end

local function set(tile: BasePart, name: string, value: any)
	if tile:GetAttribute(name) ~= value then
		tile:SetAttribute(name, value)
	end
end

-- The public facts of one plant. Its size and look stay a secret until it is ripe. Only writes what
-- changed, so it is cheap to call every tick.
function FarmPlots.ShowCrop(tile: BasePart, facts: { crop: string, plantedAt: number, readyAt: number, stage: string, size: string?, mutation: string?, fav: boolean?, fruits: string?, born: number?, grown: number?, left: number? })
	set(tile, "Crop", facts.crop)
	set(tile, "PlantedAt", facts.plantedAt)
	set(tile, "ReadyAt", facts.readyAt)
	set(tile, "Fav", facts.fav)
	set(tile, "SizeId", facts.size)
	set(tile, "Mutation", facts.mutation)
	set(tile, "Stage", facts.stage)
	set(tile, "Ready", facts.stage == "Mature")
	if facts.fruits then -- a plant that stays (D-152): each fruit is picked with one press
		set(tile, "Born", facts.born)
		set(tile, "Grown", facts.grown)
		set(tile, "Left", facts.left)
		set(tile, "Fruits", facts.fruits)
		local prompt = tile:FindFirstChild("HarvestPrompt")
		if prompt and prompt:IsA("ProximityPrompt") and prompt.HoldDuration ~= 0 then
			prompt.HoldDuration, prompt.ActionText, prompt.ObjectText = 0, "Pick", "Ripe fruit"
		end
	end
end

return FarmPlots
