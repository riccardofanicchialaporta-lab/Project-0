--!strict
-- Assigns one Crop Plot lot per player and manages the planting tiles inside it.
-- Tiles are built at runtime inside each lot's PlantingTiles folder (Farming owns that folder;
-- the Stage 1 map generator is not changed).
local CropDefinitions = require(game:GetService("ReplicatedStorage").Shared.Farming.CropDefinitions)

local FarmPlots = {}

local TILE_SIZE = 12
local TILE_COLOR = Color3.fromRGB(95, 65, 40)
local TILE_COLOR_PLANTED = Color3.fromRGB(80, 55, 35)
-- 3 columns x 2 rows, offsets in the starter part's local space (provisional layout)
local TILE_OFFSETS = {
	Vector3.new(-18, 0, -9), Vector3.new(0, 0, -9), Vector3.new(18, 0, -9),
	Vector3.new(-18, 0, 9), Vector3.new(0, 0, 9), Vector3.new(18, 0, 9),
}
assert(#TILE_OFFSETS == CropDefinitions.TilesPerStarterPlot, "tile layout must match TilesPerStarterPlot")

local owners: { [number]: Player } = {} -- plotId -> player
local plotOf: { [Player]: number } = {}

local function district(): Instance
	return workspace:WaitForChild("NightgardenMap"):WaitForChild("CropFarmDistrict")
end

function FarmPlots.GetLot(plotId: number): Model?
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

local function makeTile(folder: Folder, starter: BasePart, plotId: number, index: number)
	local tile = Instance.new("Part")
	tile.Name = string.format("Tile_%d", index)
	tile.Anchored = true
	tile.Size = Vector3.new(TILE_SIZE, 0.3, TILE_SIZE)
	tile.CFrame = starter.CFrame * CFrame.new(TILE_OFFSETS[index] + Vector3.new(0, starter.Size.Y / 2 + 0.15, 0))
	tile.Color = TILE_COLOR
	tile.Material = Enum.Material.Ground
	tile:SetAttribute("PlotId", plotId)
	tile:SetAttribute("TileIndex", index)
	tile:SetAttribute("Occupied", false)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PlantPrompt"
	prompt.ActionText = "Plant " .. CropDefinitions.FirstCrop
	prompt.ObjectText = string.format("Soil %d", index)
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = tile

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
		local starter = lot:FindFirstChild("Starter_60x60") :: BasePart?
		if starter then
			local folder = Instance.new("Folder")
			folder.Name = "PlantingTiles"
			for i = 1, #TILE_OFFSETS do
				makeTile(folder, starter, plotId, i)
			end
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
			folder.Parent = lot
		end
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
			local sign = lot:FindFirstChild("PlantingTiles") and lot.PlantingTiles:FindFirstChild("OwnerSignAnchor")
			if sign then
				local gui = sign:FindFirstChild("OwnerSign") :: BillboardGui
				(gui:FindFirstChildOfClass("TextLabel") :: TextLabel).Text = player.DisplayName .. "'s Farm"
				gui.Enabled = true
			end
			return plotId
		end
	end
	return nil -- server full of farms; the player can still walk around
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
		local folder = lot:FindFirstChild("PlantingTiles")
		if folder then
			for _, tile in ipairs(folder:GetChildren()) do
				if tile:IsA("BasePart") and tile:GetAttribute("TileIndex") then
					FarmPlots.RenderTile(tile, nil)
				end
			end
			local sign = folder:FindFirstChild("OwnerSignAnchor")
			if sign then
				(sign:FindFirstChild("OwnerSign") :: BillboardGui).Enabled = false
			end
		end
	end
end

function FarmPlots.PlotOf(player: Player): number?
	return plotOf[player]
end

function FarmPlots.OwnerOf(plotId: number): Player?
	return owners[plotId]
end

function FarmPlots.GetTile(plotId: number, index: number): BasePart?
	local lot = FarmPlots.GetLot(plotId)
	local folder = lot and lot:FindFirstChild("PlantingTiles")
	return folder and folder:FindFirstChild(string.format("Tile_%d", index)) :: BasePart?
end

-- Shows a crop (or nothing) on a tile. Stage 3 shows a sprout only; growth is Stage 4.
function FarmPlots.RenderTile(tile: BasePart, cropId: string?)
	local old = tile:FindFirstChild("Crop")
	if old then
		old:Destroy()
	end
	tile:SetAttribute("Occupied", cropId ~= nil)
	tile.Color = cropId and TILE_COLOR_PLANTED or TILE_COLOR
	if not cropId then
		return
	end
	local def = CropDefinitions.Get(cropId)
	local sprout = Instance.new("Part")
	sprout.Name = "Crop"
	sprout.Anchored = true
	sprout.CanCollide = false
	sprout.Size = Vector3.new(2, 2.5, 2)
	sprout.CFrame = tile.CFrame * CFrame.new(0, 1.4, 0)
	sprout.Color = def and def.sproutColor or Color3.new(0, 1, 0)
	sprout:SetAttribute("CropId", cropId)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(8, 1.6)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.MaxDistance = 80
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.3
	text.TextScaled = true
	text.Font = Enum.Font.GothamBold
	text.Text = (def and def.displayName or cropId) .. " — planted"
	text.Parent = gui
	gui.Parent = sprout
	sprout.Parent = tile
end

-- Draws a player's saved farm onto their assigned lot.
function FarmPlots.RenderFarm(plotId: number, tiles: { [string]: { crop: string, plantedAt: number } })
	for i = 1, #TILE_OFFSETS do
		local tile = FarmPlots.GetTile(plotId, i)
		if tile then
			local saved = tiles[tostring(i)]
			FarmPlots.RenderTile(tile, saved and saved.crop or nil)
		end
	end
end

return FarmPlots
