--!strict
-- Crop definitions shared by server and client. Stage 3: one crop only.
-- Values are provisional (GDD 4.1: seed price, growth time, sell value are designed in Stages 4–5).
local CropDefinitions = {}

export type CropDef = {
	id: string,
	displayName: string,
	category: string,
	sproutColor: Color3,
}

CropDefinitions.Crops = {
	Carrot = {
		id = "Carrot",
		displayName = "Carrot",
		category = "Basic",
		sproutColor = Color3.fromRGB(90, 170, 70),
	} :: CropDef,
}

-- One-time starter grant (roadmap Stage 3 allows a starter-seed grant instead of a shop).
CropDefinitions.StarterSeeds = { Carrot = 3 }

-- Planting tiles in each starter Crop Plot (provisional; expansions add more in Stage 7).
CropDefinitions.TilesPerStarterPlot = 6

function CropDefinitions.Get(cropId: string): CropDef?
	return CropDefinitions.Crops[cropId]
end

return CropDefinitions
