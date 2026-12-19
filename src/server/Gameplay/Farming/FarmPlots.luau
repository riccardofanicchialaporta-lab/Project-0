--!strict
-- Assigns one Crop Plot lot per player and owns the tiles inside every lot.
-- Tiles are built at runtime inside each lot's PlantingTiles folder; the Stage 1 map
-- generator is not changed. Expansion tiles stay hidden until the lot's owner buys them.
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)

local FarmPlots = {}

local TILE_COLOR = Color3.fromRGB(95, 65, 40)
local TILE_COLOR_PLANTED = Color3.fromRGB(80, 55, 35)
local EXPANSION_OWNED_COLOR = Color3.fromRGB(150, 110, 70)

local owners: { [number]: Player } = {} -- plotId -> player
local plotOf: { [Player]: number } = {}

local function district(): Instance
	return workspace:WaitForChild("NightgardenMap"):WaitForChild("CropFarmDistrict")
end

function FarmPlots.GetLot(plotId: number): Model?
	if type(plotId) ~= "number" or plotId % 1 ~= 0 then
		return nil -- not a whole number (NaN and infinity included): there is no such lot
	end
	return district():FindFirstChild(string.format("CropPlot_%02d", plotId)) :: Model?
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

local function makePrompt(tile: BasePart, name: string, action: string, object: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false -- each player's own client enables the prompts that apply to them
	prompt.Parent = tile
	return prompt
end

local function makeTile(folder: Folder, base: BasePart, plotId: number, index: number, spot: Config.TileSpot)
	local tile = Instance.new("Part")
	tile.Name = string.format("Tile_%d", index)
	tile.Anchored = true
	tile.Size = Vector3.new(Config.TileSize, 0.3, Config.TileSize)
	tile.CFrame = base.CFrame * CFrame.new(spot.offset + Vector3.new(0, base.Size.Y / 2 + 0.15, 0))
	tile.Color = TILE_COLOR
	tile.Material = Enum.Material.Ground
	tile:SetAttribute("PlotId", plotId)
	tile:SetAttribute("TileIndex", index)
	tile:SetAttribute("Tier", spot.tier)
	tile:SetAttribute("Unlocked", spot.tier == 0)
	tile:SetAttribute("Occupied", false)
	tile:SetAttribute("Ready", false)
	if spot.tier > 0 then
		tile.Transparency = 1
		tile.CanCollide = false
		tile.CanQuery = false
	end
	makePrompt(tile, "PlantPrompt", "Plant " .. Config.FirstCrop, string.format("Soil %d", index))
	-- Perfect Pull (Stage 9A): a long hold, so the player can let go inside the glow first
	local harvestPrompt = makePrompt(tile, "HarvestPrompt", "Pull", string.format("Soil %d", index))
	harvestPrompt.HoldDuration = Config.Pull.promptHoldSeconds
	-- Stealing (Stage 9D): off by default. A visitor's own client shows it on a ripe crop
	-- of another farm; the server re-checks everything (Steal.HoldBegan / Steal.Try).
	local stealPrompt = makePrompt(tile, "StealPrompt", "Steal", "Ripe crop")
	stealPrompt.HoldDuration = Config.Steal.holdSeconds
	tile.Parent = folder
end

-- Builds the tile folder for every Crop Plot lot (idempotent).
function FarmPlots.BuildAllTiles()
	for _, plotId in ipairs(allPlotIds()) do
		local lot = FarmPlots.GetLot(plotId) :: Model
		local old = lot:FindFirstChild("PlantingTiles")
		if old then
			old:Destroy()
		end
		local folder = Instance.new("Folder")
		folder.Name = "PlantingTiles"
		for index, spot in ipairs(Config.TileLayout) do
			local base = lot:FindFirstChild(spot.part) :: BasePart?
			if base then
				makeTile(folder, base, plotId, index, spot)
			else
				warn(string.format("[Gameplay] CropPlot_%02d has no %s; tile %d skipped", plotId, spot.part, index))
			end
		end
		local starter = lot:FindFirstChild("Starter_60x60") :: BasePart?
		if starter then
			local sign = Instance.new("Part")
			sign.Name = "OwnerSignAnchor"
			sign.Anchored = true
			sign.CanCollide = false
			sign.CanQuery = false
			sign.Transparency = 1
			sign.Size = Vector3.new(1, 1, 1)
			sign.CFrame = starter.CFrame * CFrame.new(0, 14, 0)
			local gui = Instance.new("BillboardGui")
			gui.Name = "OwnerSign"
			gui.Size = UDim2.fromScale(24, 4)
			gui.MaxDistance = 400
			gui.Enabled = false
			local text = Instance.new("TextLabel")
			text.Size = UDim2.fromScale(1, 1)
			text.BackgroundColor3 = Color3.fromRGB(40, 90, 40)
			text.BackgroundTransparency = 0.15
			text.TextColor3 = Color3.new(1, 1, 1)
			text.TextScaled = true
			text.Font = Enum.Font.GothamBold
			text.Parent = gui
			gui.Parent = sign
			sign.Parent = folder
		end
		-- remember the map colours of the expansion strips, to restore them later
		for _, part in ipairs(lot:GetChildren()) do
			if part:IsA("BasePart") and string.match(part.Name, "^Expansion_T%d") then
				part:SetAttribute("OriginalColor", part.Color)
			end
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
			local folder = lot:FindFirstChild("PlantingTiles")
			local sign = folder and folder:FindFirstChild("OwnerSignAnchor")
			if sign then
				local gui = sign:FindFirstChild("OwnerSign") :: BillboardGui
				(gui:FindFirstChildOfClass("TextLabel") :: TextLabel).Text = player.DisplayName .. "'s Farm"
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

function FarmPlots.GetTile(plotId: number, index: number): BasePart?
	if type(index) ~= "number" or index % 1 ~= 0 then
		return nil
	end
	local lot = FarmPlots.GetLot(plotId)
	local folder = lot and lot:FindFirstChild("PlantingTiles")
	return folder and folder:FindFirstChild(string.format("Tile_%d", index)) :: BasePart?
end

-- Sets the words on the sign above a farm (owner, Farm Worth, shield: built by the gameplay
-- service). Only writes when the text really changed, so it is cheap to call every tick.
function FarmPlots.SetSign(plotId: number, text: string)
	local lot = FarmPlots.GetLot(plotId)
	local folder = lot and lot:FindFirstChild("PlantingTiles")
	local sign = folder and folder:FindFirstChild("OwnerSignAnchor")
	local gui = sign and sign:FindFirstChild("OwnerSign")
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	if label and label.Text ~= text then
		label.Text = text
	end
end

-- Shows the tiles and land for every expansion tier up to `tier` on this lot, and hides
-- the rest. Also hides the "LOCKED" ground labels of owned tiers.
function FarmPlots.ApplyExpansion(plotId: number, tier: number)
	local lot = FarmPlots.GetLot(plotId)
	if not lot then
		return
	end
	local folder = lot:FindFirstChild("PlantingTiles")
	if folder then
		for _, tile in ipairs(folder:GetChildren()) do
			local t = tile:GetAttribute("Tier")
			if tile:IsA("BasePart") and type(t) == "number" and t > 0 then
				local unlocked = t <= tier
				tile:SetAttribute("Unlocked", unlocked)
				tile.Transparency = unlocked and 0 or 1
				tile.CanCollide = unlocked
				tile.CanQuery = unlocked
			end
		end
	end
	for _, part in ipairs(lot:GetChildren()) do
		local t = tonumber(string.match(part.Name, "^Expansion_T(%d)"))
		if t and part:IsA("BasePart") then
			local original = part:GetAttribute("OriginalColor")
			part.Color = (t <= tier) and EXPANSION_OWNED_COLOR or (typeof(original) == "Color3" and original or part.Color)
		end
		local lt = tonumber(string.match(part.Name, "^GroundLabel_T(%d)_EXPANSION_LOCKED"))
		if lt then
			local gui = part:FindFirstChildOfClass("SurfaceGui")
			if gui then
				gui.Enabled = lt > tier
			end
		end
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
				if tile:IsA("BasePart") and tile:GetAttribute("TileIndex") then
					FarmPlots.ClearTile(tile)
					local steal = tile:FindFirstChild("StealPrompt")
					if steal and steal:IsA("ProximityPrompt") then
						steal.HoldDuration = Config.Steal.holdSeconds -- back to normal for the next owner
					end
				end
			end
			local sign = folder:FindFirstChild("OwnerSignAnchor")
			if sign then
				(sign:FindFirstChild("OwnerSign") :: BillboardGui).Enabled = false
			end
		end
		FarmPlots.ApplyExpansion(plotId, 0)
	end
end

function FarmPlots.ClearTile(tile: BasePart)
	for _, name in ipairs({ "Crop", "Lightpillar" }) do
		local old = tile:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	tile:SetAttribute("Mutation", nil)
	tile:SetAttribute("PillarAnnounced", nil)
	tile:SetAttribute("Tug", nil)
	tile:SetAttribute("TugCount", nil)
	tile:SetAttribute("Occupied", false)
	tile:SetAttribute("Ready", false)
	tile:SetAttribute("Stage", nil)
	tile.Color = TILE_COLOR
end

-- A tall beam of light above a tile that the whole server can see (Stage 9A Lightpillar).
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

-- Draws a crop on a tile. Reuses the crop part and only changes what differs, so it is
-- cheap to call every tick.
function FarmPlots.ShowCrop(tile: BasePart, crop: Config.CropDef, stage: string, progress: number, sizeScale: number, label: string, tint: Color3?)
	local part = tile:FindFirstChild("Crop") :: BasePart?
	local text: TextLabel
	if not part then
		local p = Instance.new("Part")
		p.Name = "Crop"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(10, 1.6)
		gui.StudsOffset = Vector3.new(0, 3.5, 0)
		gui.MaxDistance = 80
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.TextColor3 = Color3.new(1, 1, 1)
		t.TextStrokeTransparency = 0.3
		t.TextScaled = true
		t.Font = Enum.Font.GothamBold
		t.Parent = gui
		gui.Parent = p
		p.Parent = tile
		part = p
	end
	text = ((part :: BasePart):FindFirstChildOfClass("BillboardGui") :: BillboardGui):FindFirstChildOfClass("TextLabel") :: TextLabel
	local mature = stage == "Mature"
	local grow = mature and 1 or (0.25 + 0.75 * progress)
	local h = (mature and 4 or 3) * grow * (mature and sizeScale or 1)
	local w = (mature and 2.5 or 1.8) * (mature and sizeScale or 1) * math.max(grow, 0.4)
	local size = Vector3.new(w, math.max(h, 0.4), w);
	(part :: BasePart).Size = size;
	(part :: BasePart).CFrame = tile.CFrame * CFrame.new(0, 0.15 + size.Y / 2, 0);
	(part :: BasePart).Color = (mature and (tint or crop.matureColor)) or crop.sproutColor;
	(part :: BasePart).Material = (mature and tint) and Enum.Material.Neon or Enum.Material.SmoothPlastic
	if text.Text ~= label then
		text.Text = label
	end
	tile.Color = TILE_COLOR_PLANTED
	tile:SetAttribute("Occupied", true)
	tile:SetAttribute("Stage", stage)
	tile:SetAttribute("Ready", mature)
end

return FarmPlots
