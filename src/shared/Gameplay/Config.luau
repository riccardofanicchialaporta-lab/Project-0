--!strict
-- Every gameplay number in one place. ALL VALUES ARE PLACEHOLDERS (D-066): tune freely,
-- but record approved values in docs/DECISIONS.md. Crop names follow the light, cool
-- fantasy tone (GDD 1.1.1, D-064/D-065).
local Config = {}

export type CropDef = {
	id: string,
	displayName: string,
	category: string,
	seedPrice: number, -- Coins per seed
	growSeconds: number, -- real seconds from planting to mature (before boosts)
	sellPrice: number, -- Coins per harvested unit at Normal size, no mutation
	harvestQuantity: number, -- units per harvest (before boosts)
	sproutColor: Color3,
	matureColor: Color3,
}

Config.Crops = {
	Emberroot = {
		id = "Emberroot",
		displayName = "Emberroot",
		category = "Basic",
		seedPrice = 10,
		growSeconds = 120,
		sellPrice = 25,
		harvestQuantity = 2,
		sproutColor = Color3.fromRGB(110, 150, 60),
		matureColor = Color3.fromRGB(230, 100, 35),
	} :: CropDef,
} :: { [string]: CropDef }

Config.FirstCrop = "Emberroot"
Config.StarterSeeds = { Emberroot = 3 } -- one-time grant for brand-new farms

-- Stage 4: crop sizes (rolled once, at planting). weight = relative chance.
export type SizeDef = { id: string, weight: number, valueMult: number, scale: number }
Config.Sizes = {
	{ id = "Small", weight = 30, valueMult = 0.8, scale = 0.8 },
	{ id = "Normal", weight = 45, valueMult = 1, scale = 1 },
	{ id = "Large", weight = 18, valueMult = 1.5, scale = 1.3 },
	{ id = "Giant", weight = 6, valueMult = 3, scale = 1.7 },
	{ id = "Colossal", weight = 1, valueMult = 8, scale = 2.3 },
} :: { SizeDef }

-- Stage 4: mutations (rolled once, at planting, hidden until mature). "None" otherwise.
-- Never sold for Robux; no paid random outcomes (GDD 4.4).
export type MutationDef = { id: string, chance: number, valueMult: number, tint: Color3 }
Config.Mutations = {
	{ id = "Golden", chance = 0.02, valueMult = 5, tint = Color3.fromRGB(255, 200, 40) },
	{ id = "Rainbow", chance = 0.005, valueMult = 10, tint = Color3.fromRGB(170, 90, 255) },
	{ id = "Electric", chance = 0.01, valueMult = 3, tint = Color3.fromRGB(80, 200, 255) },
	{ id = "Frozen", chance = 0.01, valueMult = 3, tint = Color3.fromRGB(190, 240, 255) },
} :: { MutationDef }

-- Growth stages by fraction of growth time.
Config.GrowthStages = {
	{ name = "Seed", from = 0 },
	{ name = "Sprout", from = 0.25 },
	{ name = "Growing", from = 0.6 },
	{ name = "Mature", from = 1 },
}

-- Crops keep growing while the owner is offline, up to this much offline time.
Config.OfflineGrowthCapSeconds = 8 * 3600

-- Stage 6: Player Level and XP.
Config.Xp = {
	plant = 5,
	harvest = 10,
	mutationBonus = 25, -- extra XP when harvesting a mutated crop
	perMinuteCap = 400, -- anti-farming: XP above this in one minute is discarded (after boosts)
}
Config.MaxLevel = 100
function Config.XpToNext(level: number): number
	return 60 + 40 * (level - 1) -- L5 at 480 total XP, L10 at 1,980 (targets: GDD 10.3)
end

-- Level rewards are granted exactly once when the level is first reached.
-- unlock = a feature flag that becomes true at that level.
export type Reward = { coins: number?, seeds: { [string]: number }?, unlock: string? }
Config.LevelRewards = {
	[2] = { coins = 25 },
	[3] = { seeds = { Emberroot = 3 } },
	[4] = { coins = 75 },
	[5] = { coins = 100, unlock = "CropExpansionT1" },
	[7] = { seeds = { Emberroot = 5 } },
	[10] = { coins = 300, unlock = "CropExpansionT2" },
} :: { [number]: Reward }

Config.UnlockNames = {
	CropExpansionT1 = "Crop Farm expansion Tier 1",
	CropExpansionT2 = "Crop Farm expansion Tier 2",
}

-- One-time Welcome Boost for brand-new players (GDD 10.4). Counts down only while online.
Config.WelcomeBoost = {
	seconds = 600,
	growthSpeed = 2, -- crops planted while boosted grow twice as fast
	harvestQuantity = 1.5,
	xp = 2,
	sellIncome = 1.5,
}

-- Stage 7: Crop Farm expansion tiers. Tiles are indices into Config.TileLayout.
export type ExpansionTier = { tier: number, name: string, level: number, coins: number, unlock: string, tiles: { number } }
Config.Expansion = {
	{ tier = 1, name = "Tier 1: side fields", level = 5, coins = 500, unlock = "CropExpansionT1", tiles = { 7, 8, 9, 10 } },
	{ tier = 2, name = "Tier 2: back field", level = 10, coins = 2000, unlock = "CropExpansionT2", tiles = { 11, 12, 13, 14, 15, 16 } },
} :: { ExpansionTier }

-- Where each tile sits: the map part it is placed on, its offset in that part's local
-- space, and the expansion tier that unlocks it (0 = starter).
export type TileSpot = { part: string, offset: Vector3, tier: number }
local S, L, R, B = "Starter_60x60", "Expansion_T1_Left_LOCKED", "Expansion_T1_Right_LOCKED", "Expansion_T2_Back_LOCKED"
Config.TileLayout = {
	{ part = S, offset = Vector3.new(-18, 0, -9), tier = 0 },
	{ part = S, offset = Vector3.new(0, 0, -9), tier = 0 },
	{ part = S, offset = Vector3.new(18, 0, -9), tier = 0 },
	{ part = S, offset = Vector3.new(-18, 0, 9), tier = 0 },
	{ part = S, offset = Vector3.new(0, 0, 9), tier = 0 },
	{ part = S, offset = Vector3.new(18, 0, 9), tier = 0 },
	{ part = L, offset = Vector3.new(0, 0, -12), tier = 1 },
	{ part = L, offset = Vector3.new(0, 0, 12), tier = 1 },
	{ part = R, offset = Vector3.new(0, 0, -12), tier = 1 },
	{ part = R, offset = Vector3.new(0, 0, 12), tier = 1 },
	{ part = B, offset = Vector3.new(-30, 0, -9), tier = 2 },
	{ part = B, offset = Vector3.new(0, 0, -9), tier = 2 },
	{ part = B, offset = Vector3.new(30, 0, -9), tier = 2 },
	{ part = B, offset = Vector3.new(-30, 0, 9), tier = 2 },
	{ part = B, offset = Vector3.new(0, 0, 9), tier = 2 },
	{ part = B, offset = Vector3.new(30, 0, 9), tier = 2 },
} :: { TileSpot }
Config.TileSize = 12

-- Seed shop: amounts a player can buy per prompt use.
Config.SeedShopAmounts = { 1, 5 }

-- Safety limits.
Config.MaxSeeds = 9999
Config.MaxCoins = 1e12
Config.MaxStack = 99999

-- Minimum seconds between requests of each kind, per player (anti-spam).
Config.RateLimits = {
	plant = 0.25,
	harvest = 0.25,
	buy = 0.3,
	sell = 1,
	favorite = 0.2,
	expansionOffer = 1,
	expansionAnswer = 0.5,
}

Config.ExpansionOfferSeconds = 30

function Config.GetCrop(id: any): CropDef?
	if type(id) ~= "string" then
		return nil
	end
	return Config.Crops[id]
end

function Config.GetSize(id: any): SizeDef?
	for _, s in ipairs(Config.Sizes) do
		if s.id == id then
			return s
		end
	end
	return nil
end

function Config.GetMutation(id: any): MutationDef?
	for _, m in ipairs(Config.Mutations) do
		if m.id == id then
			return m
		end
	end
	return nil
end

-- Coins for one harvested unit (before the Welcome Boost sale bonus).
function Config.UnitValue(cropId: string, sizeId: string, mutationId: string): number
	local crop = Config.Crops[cropId]
	if not crop then
		return 0
	end
	local size = Config.GetSize(sizeId)
	local mutation = Config.GetMutation(mutationId)
	return math.floor(crop.sellPrice * (size and size.valueMult or 1) * (mutation and mutation.valueMult or 1))
end

function Config.DescribeReward(reward: Reward): string
	local parts = {}
	if reward.coins then
		table.insert(parts, string.format("%d Coins", reward.coins))
	end
	if reward.seeds then
		for cropId, n in pairs(reward.seeds) do
			table.insert(parts, string.format("%d %s seeds", n, cropId))
		end
	end
	if reward.unlock then
		table.insert(parts, "unlocks " .. (Config.UnlockNames[reward.unlock] or reward.unlock))
	end
	return table.concat(parts, ", ")
end

return Config
