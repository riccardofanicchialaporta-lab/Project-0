--!strict
-- Crop definitions shared by server and client. Stage 3: one crop only.
-- Values are provisional (GDD 4.1: seed price, growth time, sell value are designed in Stages 4–5).
-- Crop names follow the light, cool fantasy tone (GDD 1.1.1, D-064, crop names D-065).
local CropDefinitions = {}

export type CropDef = {
	id: string,
	displayName: string,
	category: string,
	sproutColor: Color3,
}

CropDefinitions.Crops = {
	Emberroot = {
		id = "Emberroot",
		displayName = "Emberroot",
		category = "Basic",
		sproutColor = Color3.fromRGB(210, 95, 40),
	} :: CropDef,
}

-- One-time starter grant (roadmap Stage 3 allows a starter-seed grant instead of a shop).
CropDefinitions.StarterSeeds = { Emberroot = 3 }

-- The only plantable crop in Stage 3.
CropDefinitions.FirstCrop = "Emberroot"

-- Planting tiles in each starter Crop Plot (provisional; expansions add more in Stage 7).
CropDefinitions.TilesPerStarterPlot = 6

function CropDefinitions.Get(cropId: string): CropDef?
	return CropDefinitions.Crops[cropId]
end

return CropDefinitions
