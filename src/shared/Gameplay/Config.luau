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
export type PetDef = {
	id: string,
	name: string,
	role: string, -- Worker / Guardian / Raider / Harvester (only Worker exists so far)
	rarity: string,
	effect: string,
	value: number,
	crop: string, -- favourite crop: the power is favoriteMult times as strong on it (D-089)
	color: Color3,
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
	merge = 0.5,
	ward = 1,
	strike = 0.35,
	steal = 0.5,
	move = 0.1,
	pullStart = 0.15,
	tutorial = 0.5,
	setting = 0.3,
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
	carrySpeedRatio = 0.6, -- carrying is 30 when normal speed is 50 (COMBAT_DESIGN)
	homeRadius = 40, -- studs from the centre of your farm that count as home
	strikeRange = 9,
	wardSeconds = 60,
	wardRechargeSeconds = 120,
	stealsBeforeProtection = 2,
	protectionSeconds = 300,
	sameFarmCooldown = 900, -- same thief, same farm
	revengeSeconds = 300, -- the thief's farm is marked for the owner
	repeatKnockdownSeconds = 600, -- A7: same attacker, same target: credit once per 10 min
}

-- Character Controller Library abilities the game does not use yet (see server Movement.luau)
Config.Movement = {
	disabledAbilities = { "Sprinting", "Crouching" },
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
