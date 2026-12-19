--!strict
-- Every gameplay number in one place. ALL VALUES ARE PLACEHOLDERS (D-066): tune freely,
-- but record approved values in docs/DECISIONS.md. Crop names follow the light, cool
-- fantasy tone (GDD 1.1.1, D-064/D-065).
local Config = {}

export type CropDef = {
	id: string,
	displayName: string,
	category: string,
	level: number, -- Player Level needed to buy its seeds (Stage 9B)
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
		level = 1,
		seedPrice = 10,
		growSeconds = 120,
		sellPrice = 25,
		harvestQuantity = 2,
		sproutColor = Color3.fromRGB(110, 150, 60),
		matureColor = Color3.fromRGB(230, 100, 35),
	} :: CropDef,
	-- Stage 9B (SUCCESS_PLAN B1): sale per tile = sellPrice x 2 units.
	Duskgrain = {
		id = "Duskgrain",
		displayName = "Duskgrain",
		category = "Basic",
		level = 3,
		seedPrice = 40,
		growSeconds = 240,
		sellPrice = 80,
		harvestQuantity = 2,
		sproutColor = Color3.fromRGB(120, 130, 70),
		matureColor = Color3.fromRGB(150, 110, 190),
	} :: CropDef,
	Thornberry = {
		id = "Thornberry",
		displayName = "Thornberry",
		category = "Basic",
		level = 6,
		seedPrice = 150,
		growSeconds = 480,
		sellPrice = 255,
		harvestQuantity = 2,
		sproutColor = Color3.fromRGB(70, 120, 60),
		matureColor = Color3.fromRGB(200, 40, 90),
	} :: CropDef,
	Stormgourd = {
		id = "Stormgourd",
		displayName = "Stormgourd",
		category = "Basic",
		level = 10,
		seedPrice = 600,
		growSeconds = 900,
		sellPrice = 825,
		harvestQuantity = 2,
		sproutColor = Color3.fromRGB(80, 110, 110),
		matureColor = Color3.fromRGB(60, 140, 230),
	} :: CropDef,
} :: { [string]: CropDef }
-- Shop and seed-bar order (cheapest first).
Config.CropOrder = { "Emberroot", "Duskgrain", "Thornberry", "Stormgourd" }

-- Seed Shop stock (A5.5): changes every windowSeconds, per player (nobody can buy it all).
-- chance = how often the seed is in stock; amount = seeds on sale when it is (nil = no limit).
Config.ShopStock = {
	windowSeconds = 300,
	maxPerBuy = 10,
	items = {
		Emberroot = { chance = 1 },
		Duskgrain = { chance = 0.8, min = 6, max = 12 },
		Thornberry = { chance = 0.5, min = 3, max = 6 },
		Stormgourd = { chance = 0.25, min = 1, max = 3 },
	},
}

-- Night and weather (A5.2-4), the same on every server because they follow the real clock.
-- They only change chances or speed, never harm crops, and only touch crops whose owner is
-- online. Night: each growing crop gets one extra mutation roll per night. Mutation weather:
-- each growing crop gets one extra roll for that mutation at chance x mult. Soft Rain: growth
-- x speed while it lasts.
Config.World = {
	daySeconds = 600,
	nightSeconds = 180,
	nightMutationChance = 0.02,
	weatherEverySeconds = 1200,
	weatherSeconds = 180,
	weathers = {
		{ id = "Storm", name = "Storm", icon = "⛈", mutation = "Electric", mult = 5 },
		{ id = "Frost", name = "Frost", icon = "❄", mutation = "Frozen", mult = 5 },
		{ id = "GoldHaze", name = "Gold Haze", icon = "✨", mutation = "Golden", mult = 3 },
		{ id = "SoftRain", name = "Soft Rain", icon = "🌧", growthSpeed = 1.5 },
	},
}

Config.FirstCrop = "Emberroot"
Config.StarterSeeds = { Emberroot = 6 } -- one-time grant: enough to fill all 6 starter tiles
-- Safety net: a player with no seeds, no crops anywhere and too few Coins for one seed would
-- be stuck for good, so the server gives them these seeds (never more often than this).
Config.RescueSeeds = { Emberroot = 3 }
Config.RescueCooldownSeconds = 600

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
	mutationBonus = 25, -- extra XP when harvesting a mutated crop
	-- harvest XP = harvestBase + harvestPerMinute x minutes of growth (B1): Emberroot 10,
	-- Duskgrain 15, Thornberry 25, Stormgourd 42
	harvestBase = 5,
	harvestPerMinute = 2.5,
	-- anti-farming (B1): only this many plants / harvests / tug helps per minute give XP
	perMinuteLimit = { plant = 24, harvest = 24, tug_help = 12 },
}
function Config.HarvestXp(cropId: string): number
	local crop = Config.Crops[cropId]
	local minutes = crop and crop.growSeconds / 60 or 2
	return math.floor(Config.Xp.harvestBase + Config.Xp.harvestPerMinute * minutes)
end
Config.MaxLevel = 100
function Config.XpToNext(level: number): number
	return 60 + 40 * (level - 1) -- L5 at 480 total XP, L10 at 1,980 (targets: GDD 10.3)
end

-- Level rewards are granted exactly once when the level is first reached.
-- unlock = a feature flag that becomes true at that level.
export type Reward = { coins: number?, seeds: { [string]: number }?, unlock: string?, note: string? }
Config.LevelRewards = {
	[2] = { coins = 25 },
	[3] = { seeds = { Duskgrain = 3 } }, -- a first taste of the new crop
	[4] = { coins = 75 },
	[5] = { coins = 100, unlock = "CropExpansionT1", note = "you can now steal ripe crops, and others can steal yours (raise your Ward to stop them)" },
	[6] = { seeds = { Thornberry = 2 } },
	[7] = { seeds = { Emberroot = 5 } },
	[10] = { coins = 300, seeds = { Stormgourd = 1 }, unlock = "CropExpansionT2" },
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

-- Intended pacing (placeholders, D-076; check in playtests). One Emberroot tile: 10-Coin seed,
-- 2 units x 25 Coins = 50 Coins every 120 s (60 s while the Welcome Boost runs).
--   * first minutes: 6 starter seeds fill the starter farm; first sale ~ 300 Coins (boosted)
--   * ~3-5 min: first Meadow Egg (300 Coins) -> first Worker pet
--   * ~11-15 min: Level 5; ~1,500 Coins saved -> Tier 1 expansion (6 -> 12 tiles)
--   * ~35-45 min: Level 10; ~6,000 Coins -> Tier 2 expansion (12 -> 18 tiles)
-- Coins stay a real goal next to the level gates; eggs are the repeatable Coin sink.
-- Stage 7: Crop Farm expansion tiers. Tiles are indices into Config.TileLayout.
export type ExpansionTier = { tier: number, name: string, level: number, coins: number, unlock: string, tiles: { number } }
Config.Expansion = {
	{ tier = 1, name = "Tier 1: side fields", level = 5, coins = 1500, unlock = "CropExpansionT1", tiles = { 7, 8, 9, 10, 17, 18 } },
	{ tier = 2, name = "Tier 2: back field", level = 10, coins = 6000, unlock = "CropExpansionT2", tiles = { 11, 12, 13, 14, 15, 16 } },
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
	{ part = L, offset = Vector3.new(0, 0, -20), tier = 1 },
	{ part = L, offset = Vector3.new(0, 0, 0), tier = 1 },
	{ part = R, offset = Vector3.new(0, 0, -20), tier = 1 },
	{ part = R, offset = Vector3.new(0, 0, 0), tier = 1 },
	{ part = B, offset = Vector3.new(-30, 0, -9), tier = 2 },
	{ part = B, offset = Vector3.new(0, 0, -9), tier = 2 },
	{ part = B, offset = Vector3.new(30, 0, -9), tier = 2 },
	{ part = B, offset = Vector3.new(-30, 0, 9), tier = 2 },
	{ part = B, offset = Vector3.new(0, 0, 9), tier = 2 },
	{ part = B, offset = Vector3.new(30, 0, 9), tier = 2 },
	-- added later (indices are saved, so new tiles always go at the end): third tile on
	-- each 20x60 side strip, so Tier 1 gives 6 tiles instead of 4
	{ part = L, offset = Vector3.new(0, 0, 20), tier = 1 },
	{ part = R, offset = Vector3.new(0, 0, 20), tier = 1 },
} :: { TileSpot }
Config.TileSize = 12

-- Stage 8: pets. Rarity tiers from GDD 6.5. Pet names follow the light, cool fantasy tone
-- (a recognisable animal with one twist, D-064). ALL PLACEHOLDERS.
Config.PetRarities = {
	{ id = "Common", color = Color3.fromRGB(190, 190, 190) },
	{ id = "Uncommon", color = Color3.fromRGB(110, 200, 110) },
	{ id = "Rare", color = Color3.fromRGB(80, 150, 255) },
	{ id = "Epic", color = Color3.fromRGB(180, 90, 255) },
	{ id = "Legendary", color = Color3.fromRGB(255, 180, 40) },
	{ id = "Mythic", color = Color3.fromRGB(255, 70, 120) }, -- best rarity (D-089)
}

-- Worker effects (Stage 9), each a fraction:
--   growth   crops planted grow faster: time / (1 + value)
--   size     sizes above Normal are more likely: their weight * (1 + value)
--   yield    chance of +1 crop per harvest
--   mutation mutation chances * (1 + value)
--   sell     sale income * (1 + value)
-- Stage 16: how a Harvester works (PET_CATALOGUE.md section 4). Data only; the server
-- module Pets/Harvesters reads it. `pace` and `special` are the words shown to players.
export type HarvesterDef = {
	interval: number, -- seconds between two actions
	tiles: number, -- ripe crops pulled per action (99 = the whole farm)
	order: string, -- which ripe crop first: "oldest" | "nearest" | "valuable" | "special" | "big"
	line: boolean?, -- one action takes the first crop and the ripe ones in the same row
	giants: boolean?, -- also pulls Giant and Colossal crops (the others leave them for you)
	replant: boolean?, -- plants the same crop again if the owner has the seed
	replantGrowth: number?, -- crops it replants grow this much faster (0.10 = 10%)
	seedBack: number?, -- chance to bring the seed back
	golden: number?, -- chance that a crop with no mutation turns Golden when pulled
	nightSpeed: number?, -- works this many times as fast at night
	sellShare: number?, -- sells normal crops at once for this share of the Market price
	pace: string,
	special: string,
}
export type PetDef = {
	id: string,
	name: string,
	role: string, -- Worker / Guardian / Raider / Harvester (only Worker exists so far)
	rarity: string,
	effect: string,
	value: number,
	crop: string, -- favourite crop: the power is favoriteMult times as strong on it (D-089)
	color: Color3,
	harvest: HarvesterDef?, -- Harvesters only (Stage 16)
}
Config.Pets = {
	-- The 8 Meadow Egg Workers (PET_CATALOGUE.md section 5). Fighters join in Stage 13.
	DuskRabbit = { id = "DuskRabbit", name = "Dusk Rabbit", role = "Worker", rarity = "Common", effect = "growth", value = 0.10, crop = "Emberroot", color = Color3.fromRGB(150, 140, 170) },
	CloverHen = { id = "CloverHen", name = "Clover Hen", role = "Worker", rarity = "Common", effect = "yield", value = 0.20, crop = "Emberroot", color = Color3.fromRGB(235, 225, 200) },
	StoneshellTurtle = { id = "StoneshellTurtle", name = "Stoneshell Turtle", role = "Worker", rarity = "Uncommon", effect = "size", value = 0.20, crop = "Emberroot", color = Color3.fromRGB(110, 130, 100) },
	RootMole = { id = "RootMole", name = "Root Mole", role = "Worker", rarity = "Uncommon", effect = "yield", value = 0.25, crop = "Duskgrain", color = Color3.fromRGB(120, 90, 70) },
	BrambleMouse = { id = "BrambleMouse", name = "Bramble Mouse", role = "Worker", rarity = "Uncommon", effect = "sell", value = 0.07, crop = "Duskgrain", color = Color3.fromRGB(140, 110, 90) },
	EmberBee = { id = "EmberBee", name = "Ember Bee", role = "Worker", rarity = "Rare", effect = "mutation", value = 0.50, crop = "Emberroot", color = Color3.fromRGB(255, 160, 40) },
	MoonwoolSheep = { id = "MoonwoolSheep", name = "Moonwool Sheep", role = "Worker", rarity = "Rare", effect = "size", value = 0.24, crop = "Duskgrain", color = Color3.fromRGB(215, 215, 240) },
	LanternFox = { id = "LanternFox", name = "Lantern Fox", role = "Worker", rarity = "Epic", effect = "sell", value = 0.10, crop = "Emberroot", color = Color3.fromRGB(240, 110, 40) },
} :: { [string]: PetDef }

-- Stage 16: the 15 Harvesters (PET_CATALOGUE.md section 4, D-089). Never in an egg: each is
-- bought exactly, at the Pet Shop. They pull ripe crops on the owner's own Crop Farm while the
-- owner is online. No sale bonus, never a Perfect Pull. ALL NUMBERS ARE PLACEHOLDERS.
local function harvester(id: string, name: string, rarity: string, color: Color3, h: HarvesterDef): PetDef
	return { id = id, name = name, role = "Harvester", rarity = rarity, effect = "harvest", value = 0, crop = "", color = color, harvest = h }
end
local WHOLE_FARM_SECONDS = 8 -- "the whole farm at once": how often a Mythic sweeps (placeholder)
for _, def in ipairs({
	harvester("SilverStag", "Silver Stag", "Rare", Color3.fromRGB(200, 205, 215), { interval = 4, tiles = 1, order = "nearest", pace = "1 crop every 4 s", special = "Nearest ripe crop first" }),
	harvester("OrbitBeaver", "Orbit Beaver", "Rare", Color3.fromRGB(150, 105, 70), { interval = 4, tiles = 1, order = "valuable", pace = "1 crop every 4 s", special = "Most valuable ripe crop first" }),
	harvester("GildedIbex", "Gilded Ibex", "Rare", Color3.fromRGB(225, 190, 90), { interval = 8, tiles = 2, order = "oldest", line = true, pace = "2 crops every 8 s", special = "Picks two crops side by side" }),
	harvester("HarvestMoose", "Harvest Moose", "Rare", Color3.fromRGB(120, 85, 60), { interval = 12, tiles = 3, order = "oldest", line = true, pace = "3 crops every 12 s", special = "Ploughs a straight line" }),
	harvester("LanternRaccoon", "Lantern Raccoon", "Epic", Color3.fromRGB(110, 110, 130), { interval = 2, tiles = 1, order = "oldest", replant = true, pace = "1 crop every 2 s", special = "Replants if you have the seed" }),
	harvester("SickleCrane", "Sickle Crane", "Epic", Color3.fromRGB(235, 235, 245), { interval = 10, tiles = 3, order = "oldest", line = true, pace = "a whole row every 10 s", special = "Cuts the row in one sweep" }),
	harvester("HoarderHamster", "Hoarder Hamster", "Epic", Color3.fromRGB(235, 185, 120), { interval = 2, tiles = 1, order = "oldest", seedBack = 0.10, pace = "1 crop every 2 s", special = "10% chance to bring the seed back" }),
	harvester("TwilightLemur", "Twilight Lemur", "Epic", Color3.fromRGB(120, 90, 170), { interval = 2, tiles = 1, order = "oldest", nightSpeed = 2, pace = "1 crop every 2 s", special = "Twice as fast at night" }),
	harvester("GoldenfieldRetriever", "Goldenfield Retriever", "Legendary", Color3.fromRGB(240, 195, 90), { interval = 1, tiles = 1, order = "special", giants = true, replant = true, pace = "1 crop every second", special = "Mutated and Giant crops first, and replants" }),
	harvester("SunsackPelican", "Sunsack Pelican", "Legendary", Color3.fromRGB(250, 235, 200), { interval = 1, tiles = 1, order = "oldest", sellShare = 0.9, pace = "1 crop every second", special = "Sells your normal crops for 90% of their price" }),
	harvester("ScythewingEagle", "Scythewing Eagle", "Legendary", Color3.fromRGB(130, 100, 70), { interval = 4, tiles = 4, order = "big", giants = true, pace = "4 crops every 4 s", special = "Dives on Giant and Colossal crops first" }),
	harvester("ThousandhandOctopus", "Thousandhand Octopus", "Legendary", Color3.fromRGB(200, 100, 160), { interval = 8, tiles = 8, order = "oldest", replant = true, pace = "8 crops every 8 s", special = "Eight arms pick and replant together" }),
	harvester("MidasOx", "Midas Ox", "Mythic", Color3.fromRGB(255, 210, 60), { interval = WHOLE_FARM_SECONDS, tiles = 99, order = "oldest", golden = 0.03, pace = "the whole farm at once", special = "3% chance to turn each crop Golden" }),
	harvester("WorldrootElk", "Worldroot Elk", "Mythic", Color3.fromRGB(90, 150, 90), { interval = WHOLE_FARM_SECONDS, tiles = 99, order = "oldest", replant = true, seedBack = 0.15, pace = "the whole farm at once", special = "Replants, 15% chance to bring each seed back" }),
	harvester("CometmaneHorse", "Cometmane Horse", "Mythic", Color3.fromRGB(150, 190, 255), { interval = WHOLE_FARM_SECONDS, tiles = 99, order = "oldest", replant = true, replantGrowth = 0.10, pace = "the whole farm at once", special = "Replants, and those crops grow 10% faster" }),
}) do
	Config.Pets[def.id] = def
end
-- Shop order (catalogue numbers 106 to 120).
Config.HarvesterOrder = {
	"SilverStag", "OrbitBeaver", "GildedIbex", "HarvestMoose",
	"LanternRaccoon", "SickleCrane", "HoarderHamster", "TwilightLemur",
	"GoldenfieldRetriever", "SunsackPelican", "ScythewingEagle", "ThousandhandOctopus",
	"MidasOx", "WorldrootElk", "CometmaneHorse",
}
-- Price and Player Level per rarity. The Level is needed for Robux too. Robux buying is NOT
-- built (robuxOnSale = false): the shop only says "coming later" (purchases come in Stage 24).
Config.HarvesterPrices = {
	Rare = { level = 30, coins = 250000, robux = 399 },
	Epic = { level = 35, coins = 1000000, robux = 699 },
	Legendary = { level = 42, coins = 4000000, robux = 1199 },
	Mythic = { level = 50, coins = 15000000, robux = 1999 },
} :: { [string]: { level: number, coins: number, robux: number } }
Config.Harvester = {
	robuxOnSale = false,
	-- "It stops when the bag is full": no bag size is decided anywhere yet, so this limit
	-- only pauses the Harvester (hand pulling is never stopped by it). PROVISIONAL.
	bagLimit = 300, -- crops in the bag (all stacks together)
	givesXp = false, -- its pulls give no XP and no daily-task progress: hand pulling stays worth it
	noticeSeconds = 5, -- "pulled N crops" is said at most this often
	shopOffset = Vector3.new(11, 0, 0), -- the shop point, beside the egg counter (pad space)
}

-- How each Worker effect is described to the player.
Config.WorkerEffectNames = {
	growth = "faster growth",
	size = "bigger crops",
	yield = "chance of +1 crop",
	mutation = "more mutations",
	sell = "higher sale value",
}

-- Stacking: equipped Workers with the same effect add with diminishing returns (the
-- strongest counts fully, the next half, the next a quarter...), then the total is capped.
Config.WorkerDiminishing = 0.5
-- Limits per crop from all pets together (PET_CATALOGUE.md section 2, D-089).
Config.WorkerCaps = { growth = 0.45, size = 0.75, yield = 0.75, mutation = 1.50, sell = 0.30 }
Config.WorkerFavoriteMult = 1.5

-- Eggs are bought with Coins only (earnable currency; no Robux, no paid random items).
-- weight = relative chance; the odds are shown to the player before buying (GDD 9.7).
export type EggDef = { id: string, name: string, price: number, level: number, odds: { { pet: string, weight: number } } }
Config.Eggs = {
	MeadowEgg = {
		id = "MeadowEgg",
		name = "Meadow Egg",
		price = 300,
		level = 1,
		-- catalogue odds of the 8 Workers (20/12/11/9/7/5/4/2), scaled to 100% until fighters exist
		odds = {
			{ pet = "DuskRabbit", weight = 20 },
			{ pet = "CloverHen", weight = 12 },
			{ pet = "StoneshellTurtle", weight = 11 },
			{ pet = "RootMole", weight = 9 },
			{ pet = "BrambleMouse", weight = 7 },
			{ pet = "EmberBee", weight = 5 },
			{ pet = "MoonwoolSheep", weight = 4 },
			{ pet = "LanternFox", weight = 2 },
		},
	},
} :: { [string]: EggDef }
Config.FirstEgg = "MeadowEgg"

-- Pet slots (D-073): every player can have 4 pets out at once, shared by all roles
-- (Worker farming pets and, later, Guardians). One more slot can be bought with Robux
-- (purchase flow comes in Stage 24), so a player has at most PetSlotsMax. Pets can be
-- swapped freely at any time; there is no equip cooldown.
Config.PetSlots = 4
Config.PetSlotsMax = 5
Config.MaxPets = 100

-- Stage 2 catalogue placeholders for later stages (kept empty on purpose).
Config.Animals = {} -- Stage 20
Config.TraitCards = {} -- Stage 22
Config.Items = {} -- consumables, later

-- Seed shop: amounts a player can buy per prompt use.
Config.SeedShopAmounts = { 1, 5 } -- the two buy buttons in the shop panel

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
	hatch = 1,
	petAction = 0.2,
	shop = 0.5,
	claim = 0.3,
	roles = 0.5,
	roleAnswer = 0.3,
	merge = 0.5,
	ward = 1,
	strike = 0.35,
	steal = 0.5,
	move = 0.1,
	pullStart = 0.15,
	tutorial = 0.5,
	setting = 0.3,
	harvesterBuy = 1,
}

-- Stage 9A: Perfect Pull (SUCCESS_PLAN A2). Hold to pull; let go inside the glow.
-- Times are seconds the button is held, measured by the server between "start" and "let go"
-- (both messages travel the same way, so lag mostly cancels out; `lagTolerance` covers jitter).
Config.Pull = {
	promptHoldSeconds = 1.2, -- holding the whole time counts as a late release (a normal harvest)
	perfectFrom = 0.62,
	perfectTo = 0.86, -- glow width 0.24 s (never narrower than 0.15 s)
	lagTolerance = 0.05,
	ringSeconds = 0.74, -- the ring reaches the glow at this point (client visual only)
	perfectBonus = 0.20, -- +20% value of that harvest, paid in Coins at once
	streakStep = 0.05, -- each Perfect in a row adds 5% more
	maxBonus = 0.40,
	easyBonus = 0.10, -- "Easy pull" setting: plain hold, flat +10%
	easyMinHold = 0.5,
	tugPulls = 3, -- Giant and Colossal crops take a tug of three pulls; anyone nearby can help
	tugSeconds = 30, -- an unfinished tug resets after this long
	helperXp = 5, -- helpers get XP, never the crop
}

-- Stage 9A: big reveals (SUCCESS_PLAN A3).
Config.Reveal = {
	eggSeconds = { Common = 3, Uncommon = 3.5, Rare = 4, Epic = 4.5, Legendary = 5, Mythic = 6 },
	announcePetRarities = { Epic = true, Legendary = true, Mythic = true },
	lightpillarSizes = { Colossal = true },
	lightpillarMutations = { Rainbow = true },
	messageGapSeconds = 20, -- at most one server message every 20 s
}

-- Stage 9A: the first five minutes (TUTORIAL.md section 4). Words are at most 7 per line.
-- target: where Glim and the arrow point. kind "tile" = a tile of the player's own farm.
Config.TutorialSteps = {
	{ id = "pull", text = "Pull it out!", hint = "Walk to the glowing crop. Hold, then let go.", target = "ripe" },
	{ id = "plant", text = "Plant a seed!", hint = "Stand on empty soil and hold to plant.", target = "empty" },
	{ id = "grow", text = "Watch it grow!", hint = "Your seeds grow fast this first time.", target = "growing" },
	{ id = "sell", text = "Sell them!", hint = "The trader at your gate buys your crops.", target = "trader" },
	{ id = "gift", text = "A present!", hint = "The trader gave you an egg.", target = "none" },
	{ id = "shop", text = "Let's buy seeds!", hint = "Follow the golden light to the Seed Shop.", target = "shop" },
	{ id = "home", text = "Go home and plant!", hint = "Follow the light back to your farm.", target = "empty" },
	{ id = "loop", text = "You did it!", hint = "Plant, pull, sell, upgrade. That is the game!", target = "none" },
}
Config.Tutorial = {
	firstPlantSeconds = 15, -- a player's first plantings ever grow in 15 s
	firstPlantCount = 3,
	giftPet = "DuskRabbit", -- fixed, not random
	ripeTile = 1,
	stuckHintSeconds = 10,
	stuckHelpSeconds = 20,
}

Config.ExpansionOfferSeconds = 30

-- Glim's short lessons for later features (TUTORIAL.md sections 3 and 5, D-088): one picture
-- and at most 7 words, shown once, the first time it matters. Seen ones are saved in the
-- player's settings (settings.lessons).
Config.Lessons = {
	daily = { picture = "🎁", words = "A gift every day!" },
	guide = { picture = "📖", words = "Collect them all!" },
	ward = { picture = "🛡️", words = "Shield up! Nobody gets in!" },
	robbed = { picture = "🏃", words = "You can win it back!" },
	merge = { picture = "✨", words = "Two the same? Make one stronger!" },
	helper = { picture = "🤝", words = "They can help on your farm!" },
	harvester = { picture = "🧺", words = "It pulls crops for you!" },
} :: { [string]: { picture: string, words: string } }

-- Stage 9C (SUCCESS_PLAN A4, A5, A8, A9). ALL PLACEHOLDERS (D-093).
-- Daily gift: seven gifts in a row; a missed day pauses the row and never resets it.
Config.DailyGifts = {
	{ coins = 100 },
	{ seeds = { Emberroot = 10 } },
	{ coins = 250 },
	{ seeds = { Duskgrain = 5 } },
	{ coins = 500 },
	{ seeds = { Thornberry = 3 } },
	{ coins = 1000, seeds = { Stormgourd = 1 } },
}
-- Three daily tasks from the core loop, about 10-15 minutes in all. Never stealing or fighting.
Config.DailyTasks = {
	count = 3,
	pool = {
		{ id = "perfect", text = "Make %d Perfect Pulls", goal = 10, reward = { coins = 150 } },
		{ id = "harvest", text = "Pull %d crops", goal = 20, reward = { coins = 150 } },
		{ id = "plant", text = "Plant %d seeds", goal = 20, reward = { coins = 100 } },
		{ id = "earn", text = "Earn %d Coins from sales", goal = 1000, reward = { coins = 200 } },
		{ id = "sell", text = "Sell crops %d times", goal = 3, reward = { coins = 100 } },
		{ id = "hatch", text = "Hatch %d egg", goal = 1, reward = { coins = 150 } },
	},
}
-- Field Guide (A4): an entry counts when a crop reaches your bag (grown or stolen) or a pet
-- reaches your collection. Rewards are granted once each by the server. Titles and farm
-- decorations come with the cosmetics stage; until then rewards are Coins, seeds and pets.
Config.FieldGuide = {
	cropRewards = {
		{ at = 5, reward = { coins = 200 } },
		{ at = 15, reward = { seeds = { Duskgrain = 5 } } },
		{ at = 30, reward = { coins = 1500 } },
		{ at = 60, reward = { coins = 5000, seeds = { Stormgourd = 2 } } },
		{ at = 100, reward = { pet = "LanternFox" } }, -- one guaranteed Epic pet
		{ at = 150, reward = { coins = 25000 } },
		{ at = 200, reward = { coins = 60000 } },
	},
	petRewards = {
		{ at = 10, reward = { coins = 2000 } },
		{ at = 25, reward = { coins = 6000 } },
		{ at = 40, reward = { coins = 12000 } },
		{ at = 60, reward = { coins = 25000 } },
		{ at = 80, reward = { coins = 40000 } },
		{ at = 100, reward = { coins = 60000 } },
		{ at = 120, reward = { coins = 100000 } },
	},
	eggSetReward = { coins = 1500 }, -- every pet of one egg found
}
Config.FriendBoost = { perFriend = 0.10, max = 0.30 } -- extra sale income per friend in the server
Config.ReturnCardMinAway = 600 -- seconds away before the "while you were away" card shows
Config.Leaderboards = {
	store = "Nightgarden_Leaders_v1",
	publishSeconds = 300, -- how often a player's scores are sent
	refreshSeconds = 120, -- how often the top lists are read
	top = 10,
	boards = {
		{ id = "coinsEarned", name = "Most Coins earned" },
		{ id = "bestCrop", name = "Best single crop" },
		{ id = "recovered", name = "Crops won back from thieves" },
	},
}

-- Stage 10 (SUCCESS_PLAN B2): pet merging. Levels 2-5 need 1 copy, 6-10 need 2, 11-15 need 3
-- (29 copies in all). Copies must be the same species, Level 1, not locked, not equipped.
-- Cost: coinsPerLevel x the new level. Each level adds levelBonus of the pet's starting value.
Config.PetMerge = { maxLevel = 15, coinsPerLevel = 100, levelBonus = 0.04 }
function Config.CopiesForLevel(newLevel: number): number
	return newLevel <= 5 and 1 or (newLevel <= 10 and 2 or 3)
end
-- Level 15: one permanent choice of three per kind of Worker (B2 table).
Config.PetChoices = {
	growth = { "Crops grow 10% faster at night", "Once a day, your next planting ripens at once", "First planting after joining grows twice as fast, once a day" },
	size = { "Colossal chance is 1.25 times higher", "Giant crops take 1 s longer to steal", "Small size never appears" },
	yield = { "Extra-crop chance +5%", "10% chance to get the seed back", "Perfect Pulls have a 10% chance of +1 crop" },
	mutation = { "Weather mutation chances are 1.25 times higher", "Night chance 2% becomes 3%", "One crop a day is sure to mutate" },
	sell = { "+5% sale of mutated crops", "+5% sale of Giant and larger", "+10% on the first sale each day" },
}

-- Stage 9D (SUCCESS_PLAN A6, A7): simple stealing. ALL PLACEHOLDERS (D-093).
Config.Steal = {
	minLevel = 5, -- nobody below this can steal or be stolen from
	holdSeconds = 2.5,
	holdTolerance = 0.25, -- lag allowance on the server's hold check
	carryWalkSpeed = 10, -- a thief carrying a crop walks at this speed everywhere (user, 2026-12-19)
	homeRadius = 40, -- studs from the centre of your farm that count as home
	strikeRange = 9,
	wardSeconds = 60,
	wardRechargeSeconds = 120,
	stealsBeforeProtection = 2,
	protectionSeconds = 300,
	sameFarmCooldown = 900, -- same thief, same farm
	maxCarrySeconds = 120, -- a carried crop goes home after this long (no endless limbo)
	revengeSeconds = 300, -- the thief's farm is marked for the owner
	repeatKnockdownSeconds = 600, -- A7: same attacker, same target: credit once per 10 min
}

-- Stage 12 movement (COMBAT_DESIGN 4 and 7). Speeds are studs per second. All placeholders (D-066).
-- Walking speed depends on where you are (user, 2026-12-19, D-097): fast in safe zones, normal
-- elsewhere. Combat sets it on the server every step (Combat.wantedSpeed).
-- Rules: shared/Gameplay/Abilities/MoveRules. Server checks: server/Gameplay/Movement.
Config.Movement = {
	walkSpeed = 16, -- outside safe zones (Roblox's normal speed)
	safeWalkSpeed = 32, -- inside safe zones (the hub, the market)
	-- Character Controller Library abilities the game does not use (kept off on every spawn)
	disabledAbilities = { "Sprinting", "Crouching" },
	doubleJump = { height = 8, perAir = 1, minGap = 0.3 }, -- once per time in the air
	-- Dodge: a burst in any direction. In the air it is the air dash / side jump (once per air time).
	-- cooldown: Combat may set a player's own (attribute "DodgeCooldown"); carrying a crop: at least carryCooldown.
	dodge = { speed = 80, seconds = 0.2, cooldown = 2.5, carryCooldown = 4, perAir = 1, invulnerableSeconds = 0.15 },
	-- Slide: only while running on the ground; starts fast and eases off.
	slide = { startSpeed = 72, endSpeed = 40, seconds = 0.7, cooldown = 2, minSpeedRatio = 0.8 },
	-- Dash-jump: press Jump during a ground dodge or a slide for a long forward leap.
	dashJump = { speed = 72, seconds = 0.35, chainGrace = 0.1 },
	exitSpeed = 14, -- flat speed kept after a move when no direction is held
	flipSeconds = 0.4, -- looks only
	trailSeconds = 0.35, -- looks only
	touchButtonSize = 64, -- pixels; the phone Dodge and Slide buttons
	server = {
		enforce = true, -- false: only log, never put a player back
		cooldownSlack = 0.25, -- seconds forgiven for network delay
		requestsPerSecond = 8, -- move requests above this are dropped
		groundMemory = 0.35, -- seconds a player still counts as "on the ground" for slide and dash-jump
		groundReach = 1.2, -- studs below the feet that still count as ground
		speedTolerance = 1.15, -- allowed flat speed = walk speed x this
		budgetSeconds = 1.0, -- how much allowed distance can be saved up (covers a short network stall)
		carryBudgetSeconds = 0.4, -- the same while carrying a stolen crop: shorter, so no long jump ahead
		extraBudget = 30, -- studs of approved moves on top of that, at most
		extraDrain = 60, -- studs per second: unused extra drains away, so it cannot be saved up
		allowMax = 60, -- studs the server itself may grant for knockbacks at one time (Movement.Allow)
		allowSeconds = 1.5, -- ... and how long an unused grant stays good
		budgetSlack = 12, -- studs: room for one knockback and network jitter
		anchorBudget = 0.9, -- a spot is only remembered as "fine" while this share of that distance is unused
		movePad = 3, -- studs added to each approved move
		riseSlack = 6, -- studs above jump + double jump before a player is put back
		hoverSeconds = 1.5, -- after this long in the air a player must be lower than before ...
		hoverDrop = 2, -- ... by at least this many studs
		spawnGrace = 3, -- seconds without checks after spawning
		teleportGrace = 1, -- and after the server itself moved the player
	},
}

-- Teleport buttons (user, 2026-12-19, D-097): to your farm, the spawn plaza or the market.
-- The server refuses while carrying a stolen crop, knocked down or stunned, or soon after a fight.
Config.Travel = {
	cooldownSeconds = 10, -- between two teleports
	fightSeconds = 5, -- no teleport this long after hitting or being hit
}

-- Stage 13 combat (COMBAT_DESIGN.md sections 3 to 7; pets: PET_CATALOGUE.md section 3).
-- Every number of the fight lives here. Seconds, studs and health points. ALL PLACEHOLDERS (D-066).
-- Server: server/Gameplay/Combat. The server decides every hit; the client only sends presses.
export type CombatClass = {
	id: string,
	hits: { number }, -- damage of the first three hits
	interval: number, -- seconds between hits of the combo
	reach: number,
	petHealth: number, -- not used yet (no rule says what hurts a pet)
	petMoveCooldown: number?, -- Balanced: 13 s
	dodgeCooldown: number?, -- Fast: 2.2 s (the movement system must read this)
	blockBreakHits: number?, -- Heavy: the block breaks on the 7th hit
	thirdHitPull: boolean?, -- Reach: the third hit pulls the target in a little
	fourthName: string,
}
export type CombatPet = { id: string, name: string, role: string, rarity: string, class: string, move: string, ultimate: string, color: Color3 }
export type CombatMove = {
	id: string,
	name: string,
	kind: string, -- effect block: "hold" | "retreat"
	windup: number,
	range: number?,
	coneDegrees: number?,
	holdSeconds: number?,
	distance: number?,
	cloudSeconds: number?,
	cloudRadius: number?,
}
export type CombatUltimate = {
	id: string,
	name: string,
	kind: string, -- PET_CATALOGUE kind: "Pack" | "Wave"
	damage: number,
	windup: number, -- at least 0.7 s (COMBAT_DESIGN 5.3)
	speed: number, -- studs per second of the sweep
	distance: number,
	lanes: { number }, -- sideways offsets of the things that run forward
	laneHalfWidth: number,
	jumpAvoids: boolean,
	blockRatio: number, -- share of the damage that gets through a block (0: a block stops it)
	knockdown: boolean,
}
Config.Combat = {
	maxHealth = 110,
	loseDownSeconds = 3, -- lying down after losing a fight in the world
	loseHealth = 30, -- health when standing up at your own farm
	loseSafeSeconds = 2, -- cannot be hit right after standing up at home
	regen = { delaySeconds = 8, fractionPerSecond = 0.04, stepSeconds = 0.5 },
	-- Pace: after a hit both fighters ease to fightSpeed; back to normal holdSeconds after the last hit.
	pace = { fightSpeed = 34, holdSeconds = 3, easePerSecond = 45, blockSpeedRatio = 0.5 },
	hudSeconds = 8, -- player attribute InCombat stays true this long after the last hit

	firstHitWindup = 0.2, -- the first hit lands this long after pressing
	fourthDamage = 12,
	fourthKnockback = 14, -- studs
	petHitDamage = 3, -- the Battle Pet's light hit on each fourth hit
	spiritStrikeDamage = 4, -- during Moonbond, after each fourth hit
	slam = { damage = 12, windup = 0.45, recovery = 0.3, missRecovery = 0.6 },
	dashStrike = { damage = 10, windup = 0.2, recovery = 0.45, missRecovery = 0.5, forwardDot = 0.3 },
	comboResetSeconds = 0.9, -- a longer pause starts the combo again at the first hit
	finisherRecovery = 0.45, -- the attacker cannot act this long after a fourth hit
	missRecovery = 0.4, -- the opening after hitting nothing
	hitStunSeconds = 0.35, -- a normal hit stops the target this long (and cancels its attack)
	getUpSeconds = 1, -- a knocked-down player gets up by themselves
	hitDowned = false, -- a player lying down cannot be hit

	block = {
		damageRatio = 0.3,
		breakHits = 6, -- normal hits: the block breaks on this one
		brokenSeconds = 1,
		countResetSeconds = 3, -- blocked hits are forgotten after this long without one
		perfectWindow = 0.2,
		perfectStagger = 0.6,
		perfectRearm = 0.6, -- the block must have been down this long for a Perfect Guard (no mashing)
		frontDegrees = 75, -- a block covers this far to each side of where the blocker faces
	},
	breakout = { rechargeSeconds = 20, immuneSeconds = 0.5 },
	-- Fairness limits (COMBAT_DESIGN 4). These always apply, whoever attacks and however many.
	fairness = {
		maxHelplessSeconds = 2,
		helplessGapSeconds = 0.4, -- free for less than this still counts as "in a row"
		comboDamageCap = 45,
		comboWindowSeconds = 1.5, -- hits closer together than this are one combo
		releaseImmuneSeconds = 0.5,
	},
	-- Hit checks on the server.
	hit = {
		coneDegrees = 60, -- the target must be this close to the direction of the attack
		closeRange = 3.5, -- closer than this the direction is not checked
		aimHelpDegrees = 35, -- the client's aim is only used this far from where the server sees it face
		lagSeconds = 0.2, -- reach is stretched by at most this much movement ...
		lagStudsMax = 4, -- ... and never by more than this
		verticalReach = 7,
		slamVerticalReach = 16,
		pushSpeed = 12, -- the small push of a normal hit (studs per second, on the hit player's device)
		pullSpeed = 14, -- Reach class, third hit
		pushStuds = 3,
	},
	knockback = { speedPerStud = 4, upSpeed = 25 }, -- 14 studs: 56 flat + 25 up (Stage 9D used 40 + 25 for about 10)

	petMoveCooldown = 15,
	moonbond = { seconds = 8, damageTakenRatio = 0.85, emptyAfterSeconds = 30, petRestSeconds = 10 },
	-- How the Bond bar fills (1 = full). Never faster for Robux, level or rarity.
	bond = { fourthHit = 0.2, perfectGuard = 0.15, stopThief = 0.25, petMove = 0.1, perDamageTaken = 0.003 },
	rarityBonus = { Common = 0, Uncommon = 0.02, Rare = 0.04, Epic = 0.06, Legendary = 0.08, Mythic = 0.10 },

	classOrder = { "Balanced", "Fast", "Heavy", "Reach" },
	classes = {
		Balanced = { id = "Balanced", hits = { 5, 5, 6 }, interval = 0.25, reach = 8, petHealth = 90, petMoveCooldown = 13, fourthName = "rising palm punch" },
		Fast = { id = "Fast", hits = { 4, 4, 5 }, interval = 0.20, reach = 8, petHealth = 70, dodgeCooldown = 2.2, fourthName = "spinning kick" },
		Heavy = { id = "Heavy", hits = { 6, 6, 6 }, interval = 0.30, reach = 8, petHealth = 120, blockBreakHits = 7, fourthName = "two-handed shove punch" },
		Reach = { id = "Reach", hits = { 5, 5, 5 }, interval = 0.27, reach = 10, petHealth = 80, thirdHitPull = true, fourthName = "wide sweeping kick" },
	} :: { [string]: CombatClass },
	-- The two test fighters of Stage 13 (picked at the yard's fighter stand, never saved or owned).
	petOrder = { "GravelHound", "AshCrow" },
	pets = {
		GravelHound = { id = "GravelHound", name = "Gravel Hound", role = "Guardian", rarity = "Common", class = "Balanced", move = "Grip", ultimate = "PackOfStone", color = Color3.fromRGB(140, 135, 125) },
		AshCrow = { id = "AshCrow", name = "Ash Crow", role = "Raider", rarity = "Common", class = "Balanced", move = "AshStep", ultimate = "MurderOfCrows", color = Color3.fromRGB(60, 60, 75) },
	} :: { [string]: CombatPet },
	petMoves = {
		Grip = { id = "Grip", name = "Grip", kind = "hold", windup = 0.3, range = 12, coneDegrees = 70, holdSeconds = 1 },
		AshStep = { id = "AshStep", name = "Ash Step", kind = "retreat", windup = 0, distance = 16, cloudSeconds = 2.5, cloudRadius = 7 },
	} :: { [string]: CombatMove },
	ultimates = {
		-- Pack: three run in side by side. Avoid: jump, or stand between two.
		PackOfStone = { id = "PackOfStone", name = "Pack of Stone", kind = "Pack", damage = 25, windup = 0.8, speed = 50, distance = 40, lanes = { -7, 0, 7 }, laneHalfWidth = 2, jumpAvoids = true, blockRatio = 0.3, knockdown = true },
		-- Wave: a wide wall sweeps forward. Avoid: block it.
		MurderOfCrows = { id = "MurderOfCrows", name = "Murder of Crows", kind = "Wave", damage = 25, windup = 0.9, speed = 45, distance = 36, lanes = { 0 }, laneHalfWidth = 15, jumpAvoids = false, blockRatio = 0, knockdown = true },
	} :: { [string]: CombatUltimate },
	jumpClearStuds = 3, -- feet this far above the ground count as "jumped over it"

	-- The chase (COMBAT_DESIGN 6.3 to 6.5).
	chase = {
		dropDamage = 30, -- damage since picking the crop up that makes the thief drop it
		chaserSeconds = 10, -- someone who hit a thief can be hit for this long
		retaliateSeconds = 10, -- someone who hit YOU can be hit back by you for this long (0: off)
		carrierDodgeCooldown = 4, -- for the movement system (it refuses the carrier's dodge today)
	},
	-- Requests from one player: a small bucket, so holding or mashing a button never floods the server.
	rate = { perSecond = 12, burst = 8, bufferSeconds = 0.3, pickSeconds = 0.4 },
	fxRange = 120, -- CombatFx goes to players this close
	statePushSeconds = 0.1, -- CombatState: at most 10 a second

	-- Used only when the map has no zone parts to read (SafeZones_PROVISIONAL, WildsCombatBelt).
	zones = { hubHalf = 220, wildsInner = 560, wildsOuter = 630 },

	-- The test yard: one duel ground beside the Arena, built by the server when the game starts.
	yard = {
		modelName = "CombatTestYard",
		arenaName = "ArenaDistrict",
		-- ground the yard may stand on (name starts with); anything else under it counts as "in the way"
		groundNames = { "PvPField_", "Clearing_" },
		ignoreNames = { "GroundLabel_", "ContestedTravel_" }, -- flat markers that may be covered
		searchRadius = 200, -- studs around the Arena that are searched
		-- inside sizes tried in this order (x, z); the first that fits somewhere clear is used
		sizes = { { 90, 90 }, { 80, 80 }, { 90, 60 }, { 60, 90 }, { 90, 50 }, { 50, 90 }, { 60, 60 }, { 50, 50 } },
		-- set to { x = , z = , sizeX = , sizeZ = , entrance = "W" | "E" | "N" | "S" } to skip the search
		fixed = nil :: { x: number, z: number, sizeX: number, sizeZ: number, entrance: string }?,
		wallHeight = 12,
		wallThickness = 2,
		margin = 1,
		entranceWidth = 14,
		floorThickness = 0.6,
		loseStaysInYard = true, -- losing in the yard: stand up at the yard's door with full health (training)
		standRange = 9, -- reach of the fighter stand's prompts
	},
	dummies = {
		health = 110,
		restSeconds = 4, -- back to full health this long after the last hit
		downSeconds = 2, -- lying down at zero health
		thinkSeconds = 0.2,
		list = {
			{ id = "Stand", name = "Straw Dummy", hint = "Hit me: 4 hits" },
			{ id = "Block", name = "Blocking Dummy", hint = "I block. Jump and hit!" },
			{ id = "Swing", name = "Swinging Dummy", hint = "I swing slowly" },
		},
		swing = { everySeconds = 3, windup = 0.9, strikeDamage = 6, slamDamage = 10, reach = 9, pattern = { "strike", "slam" } },
	},
}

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

function Config.GetPet(id: any): PetDef?
	if type(id) ~= "string" then
		return nil
	end
	return Config.Pets[id]
end

function Config.GetEgg(id: any): EggDef?
	if type(id) ~= "string" then
		return nil
	end
	return Config.Eggs[id]
end

-- Egg odds as percentages, in catalogue order: { { pet, percent } }.
function Config.EggPercents(egg: EggDef): { { pet: string, percent: number } }
	local total = 0
	for _, o in ipairs(egg.odds) do
		total += o.weight
	end
	local out = {}
	for _, o in ipairs(egg.odds) do
		table.insert(out, { pet = o.pet, percent = o.weight / total * 100 })
	end
	return out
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
	if reward.note then
		table.insert(parts, reward.note)
	end
	return table.concat(parts, ", ")
end

return Config
