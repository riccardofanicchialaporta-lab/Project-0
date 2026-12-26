--!strict
-- Every gameplay number in one place. ALL VALUES ARE PLACEHOLDERS (D-066): tune freely,
-- but record approved values in docs/DECISIONS.md. Crop names follow the light, cool
-- fantasy tone (GDD 1.1.1, D-064/D-065).
local Config = {}
local PetAttacks = require(script.Parent:WaitForChild("PetAttacks")) :: any -- three attacks for every fighting pet

export type CropDef = {
	id: string,
	displayName: string,
	category: string,
	level: number, -- Player Level needed to buy its seeds (Stage 9B)
	seedPrice: number, -- Coins per seed
	growSeconds: number, -- real seconds from planting to mature (before boosts)
	-- D-156: how rare it is. Common grows in at most 30 seconds, Uncommon in 45, Rare in 60, the last fruit
	-- and a fruit that grows again included. The rarer ones take long and grow while you are offline.
	rarity: string,
	harvestXp: number?, -- XP for one harvest; nil: from the growing time (Config.HarvestXp)
	sellPrice: number, -- Coins per harvested unit at Normal size, no mutation
	harvestQuantity: number, -- units per harvest (before boosts)
	-- D-152: a plant that stays. `fruits` hang on it at once, each is picked on its own and grows again in
	-- `regrow` x growSeconds; after `picks` fruits in all the plant is used up. nil: one harvest, plant gone.
	fruits: number?,
	picks: number?,
	regrow: number?,
	sproutColor: Color3,
	matureColor: Color3,
	nightOnly: boolean?, -- Stage 22: ripens only at night (Voidbloom); a crop due by day waits for dark
}

Config.Crops = {
	Emberroot = {
		id = "Emberroot",
		displayName = "Emberroot",
		category = "Basic",
		level = 1,
		seedPrice = 10,
		growSeconds = 25,
		rarity = "Common",
		harvestXp = 10,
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
		growSeconds = 30,
		rarity = "Common",
		harvestXp = 15,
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
		seedPrice = 675,
		growSeconds = 30, -- its last fruit after 39, a new one after 45
		rarity = "Uncommon",
		harvestXp = 25,
		sellPrice = 255,
		harvestQuantity = 1,
		fruits = 3,
		picks = 9,
		regrow = 1.5,
		sproutColor = Color3.fromRGB(70, 120, 60),
		matureColor = Color3.fromRGB(200, 40, 90),
	} :: CropDef,
	Stormgourd = {
		id = "Stormgourd",
		displayName = "Stormgourd",
		category = "Basic",
		level = 10,
		seedPrice = 600,
		growSeconds = 60,
		rarity = "Rare",
		harvestXp = 42,
		sellPrice = 825,
		harvestQuantity = 2,
		sproutColor = Color3.fromRGB(80, 110, 110),
		matureColor = Color3.fromRGB(60, 140, 230),
	} :: CropDef,
	-- Stage 22 (SUCCESS_PLAN B1): the last four launch crops.
	Moonpepper = {
		id = "Moonpepper",
		displayName = "Moonpepper",
		category = "Basic",
		level = 15,
		seedPrice = 9000,
		growSeconds = 1500,
		rarity = "Epic",
		sellPrice = 2375,
		harvestQuantity = 1,
		fruits = 3,
		picks = 9,
		regrow = 1.6,
		sproutColor = Color3.fromRGB(90, 110, 90),
		matureColor = Color3.fromRGB(235, 235, 255),
	} :: CropDef,
	Glassmelon = {
		id = "Glassmelon",
		displayName = "Glassmelon",
		category = "Basic",
		level = 20,
		seedPrice = 27000,
		growSeconds = 2400,
		rarity = "Epic",
		sellPrice = 6600,
		harvestQuantity = 1,
		fruits = 3,
		picks = 9,
		regrow = 1.6,
		sproutColor = Color3.fromRGB(90, 140, 130),
		matureColor = Color3.fromRGB(150, 235, 220),
	} :: CropDef,
	Wyrmvine = {
		id = "Wyrmvine",
		displayName = "Wyrmvine",
		category = "Basic",
		level = 28,
		seedPrice = 90000,
		growSeconds = 3600,
		rarity = "Legendary",
		sellPrice = 19000,
		harvestQuantity = 1,
		fruits = 3,
		picks = 9,
		regrow = 1.6,
		sproutColor = Color3.fromRGB(70, 100, 60),
		matureColor = Color3.fromRGB(60, 190, 110),
	} :: CropDef,
	Voidbloom = {
		id = "Voidbloom",
		displayName = "Voidbloom",
		category = "Basic",
		level = 35,
		seedPrice = 60000,
		growSeconds = 5400,
		rarity = "Mythic",
		sellPrice = 52500,
		harvestQuantity = 2,
		sproutColor = Color3.fromRGB(60, 50, 90),
		matureColor = Color3.fromRGB(120, 40, 200),
		nightOnly = true,
	} :: CropDef,
} :: { [string]: CropDef }
-- Shop and seed-bar order (cheapest first).
Config.CropOrder = { "Emberroot", "Duskgrain", "Thornberry", "Stormgourd", "Moonpepper", "Glassmelon", "Wyrmvine", "Voidbloom" }

-- Seed Shop stock (A5.5): changes every windowSeconds, per player (nobody can buy it all).
-- chance = how often the seed is in stock; amount = seeds on sale when it is (nil = no limit).
Config.ShopStock = {
	windowSeconds = 300,
	maxPerBuy = 10,
	items = {
		Emberroot = { chance = 1 },
		Duskgrain = { chance = 0.8, min = 6, max = 12 },
		Thornberry = { chance = 0.4, min = 2, max = 4 }, -- a plant that stays gives 9 fruits (D-152)
		Stormgourd = { chance = 0.25, min = 1, max = 3 },
		-- Stage 22, PROVISIONAL (D-110): the big crops are often in stock, but only a few seeds.
		Moonpepper = { chance = 0.25, min = 1, max = 2 },
		Glassmelon = { chance = 0.2, min = 1, max = 2 },
		Wyrmvine = { chance = 0.17, min = 1, max = 1 },
		Voidbloom = { chance = 0.15, min = 1, max = 2 },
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
	-- Stage 24B (D-114): only the Harvest Moon gives it (chance 0 here: never rolled otherwise)
	{ id = "Moonlit", chance = 0, valueMult = 6, tint = Color3.fromRGB(150, 175, 255) },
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
	perMinuteLimit = { plant = 24, harvest = 24, tug_help = 12, dummy = 6, guardian = 3 },
}
function Config.HarvestXp(cropId: string): number
	local crop = Config.Crops[cropId]
	if crop and crop.harvestXp then
		return crop.harvestXp
	end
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
	[5] = { coins = 100, note = "you can now steal ripe crops, and others can steal yours (raise your Ward to stop them)" },
	[6] = { seeds = { Thornberry = 2 } },
	[7] = { seeds = { Emberroot = 5 } },
	[10] = { coins = 300, seeds = { Stormgourd = 1 } },
} :: { [number]: Reward }

Config.UnlockNames = {} :: { [string]: string }

-- One-time Welcome Boost for brand-new players (GDD 10.4). Counts down only while online.
Config.WelcomeBoost = {
	seconds = 600,
	growthSpeed = 2, -- crops planted while boosted grow twice as fast
	harvestQuantity = 1.5,
	xp = 2,
	sellIncome = 1.5,
}

-- Free planting and farm land (D-130; prices are placeholders, D-076). A farm has ten fields (FarmLand).
-- You start with two (24 plants); each step opens one more field for a Level and Coins (+12 plants).
-- D-153: from the second step on 1.5 times the old price, because a field holds 1.5 times the plants. Eggs too.
-- One Emberroot: a 10-Coin seed, 2 crops x 25 Coins = 50 Coins every 60 s (30 s with the Welcome Boost).
local FarmLand = require(script.Parent:WaitForChild("FarmLand")) :: any
export type ExpansionTier = { tier: number, name: string, level: number, coins: number, bed: number, adds: number }
Config.Expansion = {} :: { ExpansionTier }
for tier, step in ipairs({
	{ 3, 1500 },
	{ 5, 6000 },
	{ 8, 15000 },
	{ 12, 37500 },
	{ 17, 105000 },
	{ 23, 270000 },
	{ 30, 675000 },
	{ 38, 1500000 },
}) do
	local bed = FarmLand.startBeds + tier
	table.insert(Config.Expansion, { tier = tier, name = "Field " .. bed, level = step[1], coins = step[2], bed = bed, adds = FarmLand.perBed })
end
-- Farms from before D-130: what the old land turns into (old tier -> new tier; never less room).
Config.OldLand = { [1] = 2, [2] = 3 }

-- One entry for each plant a farm can hold. Its number is the plant's key in the save; `offset` is its
-- usual place (FarmLand.Spot), used when the plant has no place of its own. `tier`: the step it needs.
export type TileSpot = { part: string, offset: Vector3, tier: number }
Config.TileLayout = {} :: { TileSpot }
for index = 1, FarmLand.beds * FarmLand.perBed do
	local x, z = FarmLand.Spot(index)
	table.insert(Config.TileLayout, { part = "Starter_60x60", offset = Vector3.new(x, 0, z), tier = math.max(0, (index - 1) // FarmLand.perBed + 1 - FarmLand.startBeds) })
end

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
	role: string, -- Worker / Guardian / Raider / Harvester
	rarity: string,
	effect: string,
	value: number,
	crop: string, -- favourite crop: the power is favoriteMult times as strong on it (D-089)
	color: Color3,
	harvest: HarvesterDef?, -- Harvesters only (Stage 16)
	-- Guardians and Raiders only (Stage 14): how they fight (Config.Combat)
	class: string?,
	move: string?, -- the id of its second attack, its trick (Config.Combat.petMoves; all three: Config.Combat.pets[id].attacks)
	ultimate: string?, -- Config.Combat.ultimates
}
Config.Pets = {
	-- The 8 Meadow Egg Workers (PET_CATALOGUE.md section 5). The fighters are listed below.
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
	harvester("HarvestMoose", "Harvest Moose", "Rare", Color3.fromRGB(120, 85, 60), { interval = 12, tiles = 3, order = "oldest", line = true, pace = "3 crops every 12 s", special = "Ploughs out three neighbours at once" }),
	harvester("LanternRaccoon", "Lantern Raccoon", "Epic", Color3.fromRGB(110, 110, 130), { interval = 2, tiles = 1, order = "oldest", replant = true, pace = "1 crop every 2 s", special = "Replants if you have the seed" }),
	harvester("SickleCrane", "Sickle Crane", "Epic", Color3.fromRGB(235, 235, 245), { interval = 10, tiles = 3, order = "oldest", line = true, pace = "3 crops every 10 s", special = "Cuts three neighbours in one sweep" }),
	harvester("HoarderHamster", "Hoarder Hamster", "Epic", Color3.fromRGB(235, 185, 120), { interval = 2, tiles = 1, order = "oldest", seedBack = 0.10, pace = "1 crop every 2 s", special = "10% chance to bring the seed back" }),
	harvester("TwilightLemur", "Twilight Lemur", "Epic", Color3.fromRGB(120, 90, 170), { interval = 2, tiles = 1, order = "oldest", nightSpeed = 2, pace = "1 crop every 2 s", special = "Twice as fast in Glow Time" }),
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
-- Stage 14: Guardians and Raiders (PET_CATALOGUE.md section 5), the only pets that fight.
-- They have no farm power: effect "guardian" / "raider" only names their Level 15 choices.
-- (`trick`: the kind of trick the catalogue gave it, PET_CATALOGUE section 5; what it became: PetAttacks)
local function fighter(id: string, name: string, role: string, rarity: string, class: string, _trick: string, ultimate: string, color: Color3): PetDef
	return { id = id, name = name, role = role, rarity = rarity, effect = string.lower(role), value = 0, crop = "", color = color, class = class, move = PetAttacks.of[id][2], ultimate = ultimate }
end
local function worker(id: string, name: string, rarity: string, effect: string, value: number, crop: string, color: Color3): PetDef
	return { id = id, name = name, role = "Worker", rarity = rarity, effect = effect, value = value, crop = crop, color = color }
end
for _, def in ipairs({
	-- Meadow Egg
	fighter("GravelHound", "Gravel Hound", "Guardian", "Common", "Balanced", "Grip", "PackOfStone", Color3.fromRGB(140, 135, 125)),
	fighter("AshCrow", "Ash Crow", "Raider", "Common", "Balanced", "AshStep", "MurderOfCrows", Color3.fromRGB(60, 60, 75)),
	-- Dusk Egg
	worker("TwilightToad", "Twilight Toad", "Common", "growth", 0.10, "Duskgrain", Color3.fromRGB(110, 100, 150)),
	fighter("BurrHedgehog", "Burr Hedgehog", "Guardian", "Common", "Heavy", "Brace", "ThousandQuills", Color3.fromRGB(130, 100, 75)),
	fighter("SootWeasel", "Soot Weasel", "Raider", "Common", "Fast", "TwinLeap", "CinderDash", Color3.fromRGB(75, 65, 65)),
	worker("CandleCat", "Candle Cat", "Uncommon", "sell", 0.07, "Thornberry", Color3.fromRGB(250, 220, 160)),
	fighter("ShadeFerret", "Shade Ferret", "Raider", "Uncommon", "Fast", "Slip", "NineShadows", Color3.fromRGB(85, 75, 115)),
	fighter("CopperGoat", "Copper Goat", "Guardian", "Uncommon", "Reach", "Ram", "CopperAvalanche", Color3.fromRGB(200, 120, 70)),
	fighter("ThornbackBoar", "Thornback Boar", "Guardian", "Rare", "Heavy", "Brace", "BriarCharge", Color3.fromRGB(95, 85, 60)),
	fighter("NightHeron", "Night Heron", "Raider", "Rare", "Reach", "Lash", "Moonspear", Color3.fromRGB(70, 85, 130)),
	worker("EmbercrestRooster", "Embercrest Rooster", "Epic", "growth", 0.17, "Thornberry", Color3.fromRGB(230, 80, 50)),
	-- Thicket Egg
	worker("TwigSquirrel", "Twig Squirrel", "Common", "yield", 0.20, "Thornberry", Color3.fromRGB(165, 115, 75)),
	fighter("BarkBadger", "Bark Badger", "Guardian", "Common", "Balanced", "Grip", "Timberfall", Color3.fromRGB(105, 85, 65)),
	worker("FernFawn", "Fern Fawn", "Uncommon", "mutation", 0.42, "Duskgrain", Color3.fromRGB(150, 180, 110)),
	fighter("BriarViper", "Briar Viper", "Raider", "Uncommon", "Reach", "Lash", "VinewhipCoil", Color3.fromRGB(90, 140, 70)),
	worker("MushroomHog", "Mushroom Hog", "Uncommon", "size", 0.20, "Thornberry", Color3.fromRGB(200, 130, 120)),
	fighter("RootbackTortoise", "Rootback Tortoise", "Guardian", "Rare", "Heavy", "Shelter", "Rootquake", Color3.fromRGB(100, 120, 80)),
	worker("HollowWoodpecker", "Hollow Woodpecker", "Rare", "mutation", 0.50, "Thornberry", Color3.fromRGB(190, 70, 60)),
	fighter("NightwatchOwl", "Nightwatch Owl", "Guardian", "Rare", "Fast", "Screech", "SilentDive", Color3.fromRGB(120, 110, 140)),
	fighter("WildcrownLynx", "Wildcrown Lynx", "Raider", "Epic", "Fast", "Flare", "ThicketFlurry", Color3.fromRGB(215, 170, 95)),
	-- Tide Egg
	worker("DewFrog", "Dew Frog", "Uncommon", "growth", 0.12, "Stormgourd", Color3.fromRGB(100, 200, 170)),
	fighter("BrookOtter", "Brook Otter", "Raider", "Uncommon", "Balanced", "TwinLeap", "RapidsRush", Color3.fromRGB(125, 95, 75)),
	worker("PearlSwan", "Pearl Swan", "Uncommon", "size", 0.20, "Stormgourd", Color3.fromRGB(240, 240, 250)),
	fighter("ShellguardCrab", "Shellguard Crab", "Guardian", "Rare", "Heavy", "Wall", "TidalPincers", Color3.fromRGB(220, 95, 75)),
	worker("MistNewt", "Mist Newt", "Rare", "mutation", 0.50, "Stormgourd", Color3.fromRGB(160, 200, 215)),
	fighter("RiptideEel", "Riptide Eel", "Raider", "Rare", "Reach", "Lash", "Undertow", Color3.fromRGB(50, 110, 150)),
	fighter("HarborSeal", "Harbor Seal", "Guardian", "Epic", "Balanced", "Stomp", "BreakerRoll", Color3.fromRGB(130, 145, 165)),
	fighter("StormtideGull", "Stormtide Gull", "Raider", "Epic", "Fast", "Flare", "SkybreakerDive", Color3.fromRGB(205, 220, 240)),
	-- Lagoon Koi: its extra crop is always Large or bigger (bigExtra in Config.BigExtraPets).
	worker("LagoonKoi", "Lagoon Koi", "Legendary", "yield", 0.40, "Moonpepper", Color3.fromRGB(255, 130, 70)),
	-- Stage 22: the eight last eggs (PET_CATALOGUE.md section 5, generated from its tables).
	-- Colours are placeholders. Their specials: Config.WorkerSpecials.
	-- Storm Egg
	worker("StaticLamb", "Static Lamb", "Uncommon", "sell", 0.07, "Stormgourd", Color3.fromRGB(135, 204, 110)),
	fighter("HailHound", "Hail Hound", "Guardian", "Uncommon", "Fast", "Snare", "HailstonePack", Color3.fromRGB(120, 153, 78)),
	worker("ThunderDonkey", "Thunder Donkey", "Rare", "yield", 0.30, "Stormgourd", Color3.fromRGB(219, 202, 142)),
	fighter("SquallJackal", "Squall Jackal", "Raider", "Rare", "Heavy", "Slip", "WhirlwindPull", Color3.fromRGB(216, 167, 93)),
	fighter("CloudYak", "Cloud Yak", "Guardian", "Rare", "Heavy", "Stomp", "Cloudstampede", Color3.fromRGB(219, 131, 134)),
	worker("RainCrane", "Rain Crane", "Epic", "growth", 0.17, "Moonpepper", Color3.fromRGB(74, 145, 89)),
	fighter("VoltclawBear", "Voltclaw Bear", "Raider", "Epic", "Heavy", "Upheaval", "ChainLightningClaws", Color3.fromRGB(179, 122, 211)),
	fighter("StormhornRam", "Stormhorn Ram", "Guardian", "Legendary", "Reach", "Ram", "ThunderCharge", Color3.fromRGB(214, 134, 183)),
	fighter("PhantomFox", "Phantom Fox", "Raider", "Mythic", "Reach", "Fade", "SpiritHunt", Color3.fromRGB(127, 224, 142)),
	-- Frost Egg
	worker("SnowdriftHare", "Snowdrift Hare", "Uncommon", "size", 0.20, "Moonpepper", Color3.fromRGB(81, 136, 140)),
	fighter("FrostjawWolf", "Frostjaw Wolf", "Guardian", "Uncommon", "Balanced", "Grip", "WinterHowl", Color3.fromRGB(131, 160, 96)),
	worker("RimeGoose", "Rime Goose", "Rare", "sell", 0.08, "Moonpepper", Color3.fromRGB(86, 181, 163)),
	fighter("GlacierWalrus", "Glacier Walrus", "Guardian", "Rare", "Reach", "Wall", "IceshelfBreak", Color3.fromRGB(161, 191, 101)),
	fighter("SleetMarten", "Sleet Marten", "Raider", "Rare", "Fast", "Fade", "BlizzardCopies", Color3.fromRGB(154, 92, 168)),
	worker("HoarfrostOx", "Hoarfrost Ox", "Epic", "yield", 0.35, "Glassmelon", Color3.fromRGB(89, 209, 191)),
	fighter("SnowveilLeopard", "Snowveil Leopard", "Raider", "Epic", "Balanced", "Slip", "WhiteSilence", Color3.fromRGB(193, 120, 169)),
	worker("AuroraReindeer", "Aurora Reindeer", "Legendary", "growth", 0.20, "Glassmelon", Color3.fromRGB(75, 160, 82)),
	fighter("PermafrostMammoth", "Permafrost Mammoth", "Guardian", "Mythic", "Reach", "Ram", "AgeOfIce", Color3.fromRGB(136, 209, 129)),
	-- Cinder Egg
	worker("CoalPiglet", "Coal Piglet", "Uncommon", "mutation", 0.42, "Moonpepper", Color3.fromRGB(96, 140, 60)),
	fighter("FlameStoat", "Flame Stoat", "Raider", "Uncommon", "Fast", "TwinLeap", "WildfireChase", Color3.fromRGB(145, 147, 87)),
	worker("SunflareQuail", "Sunflare Quail", "Rare", "sell", 0.08, "Glassmelon", Color3.fromRGB(133, 96, 158)),
	fighter("SlagbackArmadillo", "Slagback Armadillo", "Guardian", "Rare", "Reach", "Shelter", "MoltenRoll", Color3.fromRGB(150, 80, 211)),
	fighter("BrandBull", "Brand Bull", "Raider", "Rare", "Heavy", "Upheaval", "RedStampede", Color3.fromRGB(142, 141, 67)),
	worker("KilnBeetle", "Kiln Beetle", "Epic", "mutation", 0.60, "Glassmelon", Color3.fromRGB(175, 137, 221)),
	fighter("SmokePanther", "Smoke Panther", "Raider", "Epic", "Balanced", "Fade", "SmokeAndClaw", Color3.fromRGB(145, 61, 97)),
	fighter("FurnaceLion", "Furnace Lion", "Guardian", "Legendary", "Balanced", "Screech", "KingsBlaze", Color3.fromRGB(105, 170, 87)),
	worker("AshbornPhoenix", "Ashborn Phoenix", "Mythic", "growth", 0.24, "Wyrmvine", Color3.fromRGB(214, 155, 83)),
	-- Hollow Egg
	fighter("EchoBat", "Echo Bat", "Raider", "Uncommon", "Heavy", "Flare", "EchoStorm", Color3.fromRGB(76, 155, 100)),
	worker("GloomSalamander", "Gloom Salamander", "Uncommon", "size", 0.20, "Glassmelon", Color3.fromRGB(62, 101, 153)),
	fighter("BonehornElk", "Bonehorn Elk", "Guardian", "Rare", "Reach", "Ram", "AntlerFall", Color3.fromRGB(83, 170, 162)),
	worker("TombScarab", "Tomb Scarab", "Rare", "sell", 0.08, "Wyrmvine", Color3.fromRGB(114, 113, 198)),
	fighter("GraveRaven", "Grave Raven", "Raider", "Rare", "Reach", "AshStep", "BlackFeatherRain", Color3.fromRGB(82, 178, 143)),
	fighter("StalagmiteLizard", "Stalagmite Lizard", "Guardian", "Epic", "Heavy", "Wall", "SpiresBelow", Color3.fromRGB(115, 117, 221)),
	fighter("SilkwingMantis", "Silkwing Mantis", "Guardian", "Epic", "Fast", "Snare", "MidnightWeb", Color3.fromRGB(186, 117, 121)),
	worker("GlowcapOpossum", "Glowcap Opossum", "Legendary", "mutation", 0.70, "Voidbloom", Color3.fromRGB(98, 91, 160)),
	fighter("NightmareStallion", "Nightmare Stallion", "Raider", "Mythic", "Heavy", "Mark", "RideOfShadows", Color3.fromRGB(142, 58, 76)),
	-- Crystal Egg
	fighter("OpalChameleon", "Opal Chameleon", "Raider", "Rare", "Balanced", "Fade", "PrismBeam", Color3.fromRGB(83, 88, 188)),
	fighter("GeodePangolin", "Geode Pangolin", "Guardian", "Rare", "Fast", "Shelter", "GeodeBurst", Color3.fromRGB(142, 52, 106)),
	worker("SapphirePeacock", "Sapphire Peacock", "Rare", "size", 0.24, "Wyrmvine", Color3.fromRGB(147, 117, 196)),
	fighter("ShardhornRhino", "Shardhorn Rhino", "Guardian", "Epic", "Reach", "Ram", "ShardStorm", Color3.fromRGB(69, 134, 158)),
	worker("GlimmerFirefly", "Glimmer Firefly", "Epic", "mutation", 0.60, "Wyrmvine", Color3.fromRGB(196, 132, 100)),
	fighter("MirrorwingFalcon", "Mirrorwing Falcon", "Guardian", "Epic", "Fast", "Screech", "HallOfMirrors", Color3.fromRGB(181, 90, 138)),
	fighter("DiamondbackCobra", "Diamondback Cobra", "Raider", "Legendary", "Reach", "Lash", "DiamondCoil", Color3.fromRGB(108, 171, 178)),
	worker("PrismUnicorn", "Prism Unicorn", "Mythic", "sell", 0.15, "Voidbloom", Color3.fromRGB(69, 165, 157)),
	-- Ruin Egg
	worker("RelicIbis", "Relic Ibis", "Rare", "growth", 0.14, "Wyrmvine", Color3.fromRGB(95, 84, 168)),
	fighter("DuneFennec", "Dune Fennec", "Raider", "Rare", "Fast", "TwinLeap", "Sandstorm", Color3.fromRGB(71, 170, 109)),
	fighter("IdolBaboon", "Idol Baboon", "Raider", "Rare", "Balanced", "Mark", "TempleDrums", Color3.fromRGB(140, 76, 153)),
	worker("RuneBuffalo", "Rune Buffalo", "Epic", "yield", 0.35, "Wyrmvine", Color3.fromRGB(198, 71, 150)),
	fighter("ObeliskCrocodile", "Obelisk Crocodile", "Guardian", "Epic", "Heavy", "Wall", "JawsOfTheDeep", Color3.fromRGB(140, 58, 98)),
	worker("OracleCat", "Oracle Cat", "Epic", "sell", 0.10, "Voidbloom", Color3.fromRGB(224, 130, 221)),
	fighter("DuneScorpion", "Dune Scorpion", "Raider", "Legendary", "Reach", "Lash", "DesertSting", Color3.fromRGB(178, 74, 176)),
	fighter("SphinxLioness", "Sphinx Lioness", "Guardian", "Mythic", "Balanced", "Grip", "RiddleOfLight", Color3.fromRGB(186, 111, 129)),
	-- Eclipse Egg
	worker("UmbraGoose", "Umbra Goose", "Rare", "yield", 0.30, "Voidbloom", Color3.fromRGB(106, 196, 88)),
	fighter("SunspotCheetah", "Sunspot Cheetah", "Raider", "Rare", "Fast", "Slip", "SolarFlurry", Color3.fromRGB(178, 211, 95)),
	fighter("CoronaHawk", "Corona Hawk", "Guardian", "Rare", "Fast", "Screech", "RingOfFire", Color3.fromRGB(219, 190, 140)),
	worker("PenumbraDeer", "Penumbra Deer", "Epic", "growth", 0.17, "Voidbloom", Color3.fromRGB(74, 91, 142)),
	fighter("DarksideGorilla", "Darkside Gorilla", "Raider", "Epic", "Heavy", "Upheaval", "Blackout", Color3.fromRGB(54, 81, 150)),
	worker("StarfallDove", "Starfall Dove", "Epic", "size", 0.28, "Voidbloom", Color3.fromRGB(214, 126, 176)),
	fighter("DawnshieldElephant", "Dawnshield Elephant", "Guardian", "Legendary", "Heavy", "Shelter", "FirstLight", Color3.fromRGB(178, 175, 91)),
	fighter("EclipseWolf", "Eclipse Wolf", "Raider", "Mythic", "Balanced", "Mark", "TotalEclipse", Color3.fromRGB(79, 60, 158)),
	-- Moonfall Egg
	fighter("MoonwatchMastiff", "Moonwatch Mastiff", "Guardian", "Rare", "Balanced", "Snare", "MoonlitPack", Color3.fromRGB(63, 145, 122)),
	fighter("CometJackrabbit", "Comet Jackrabbit", "Raider", "Rare", "Heavy", "TwinLeap", "MoonfallKick", Color3.fromRGB(130, 165, 101)),
	fighter("CrescentStork", "Crescent Stork", "Guardian", "Rare", "Fast", "Stomp", "CrescentSweep", Color3.fromRGB(204, 105, 102)),
	worker("MoonbeamCow", "Moonbeam Cow", "Epic", "growth", 0.17, "Wyrmvine", Color3.fromRGB(70, 163, 132)),
	worker("NebulaAlpaca", "Nebula Alpaca", "Epic", "sell", 0.10, "Wyrmvine", Color3.fromRGB(122, 175, 75)),
	fighter("MoonshadeTiger", "Moonshade Tiger", "Raider", "Legendary", "Balanced", "Mark", "LunarPasses", Color3.fromRGB(112, 146, 178)),
	fighter("StarhideBear", "Starhide Bear", "Guardian", "Mythic", "Balanced", "Stomp", "ConstellationCage", Color3.fromRGB(193, 85, 188)),
	worker("MoonmotherMoth", "Moonmother Moth", "Mythic", "mutation", 0.85, "Voidbloom", Color3.fromRGB(100, 170, 104)),
}) do
	Config.Pets[def.id] = def
end
Config.BigExtraPets = { LagoonKoi = true } :: { [string]: boolean }
-- The six special Worker powers (PET_CATALOGUE.md section 2; server Pets/WorkerSpecials). `text`: for the player.
-- `seconds`: the rest between two uses; `glow`: only in Glow Time. PROVISIONAL numbers.
Config.WorkerSpecials = {
	LagoonKoi = { text = "Its extra crops are always Large or bigger" },
	AuroraReindeer = { text = "In Glow Time it ripens a Glassmelon at once", seconds = 900, glow = true },
	AshbornPhoenix = { text = "Every 10 min it ripens a Wyrmvine at once", seconds = 600 },
	GlowcapOpossum = { text = "Voidbloom gets a second try to mutate" },
	PrismUnicorn = { text = "Mutated Voidbloom gets the sale bonus twice" },
	MoonmotherMoth = { text = "Each Glow Time one Voidbloom surely mutates" },
} :: { [string]: { text: string, seconds: number?, glow: boolean? } }
-- Badges. The ids come from Roblox (docs/CREATE_SHOP_PRODUCTS_TASK.md, "Badges"); 0 = not made yet.
Config.Badges = {
	FirstHarvest = { id = 0, name = "First Harvest", text = "Pull your first crop." },
	FirstHatch = { id = 0, name = "First Friend", text = "Hatch your first egg." },
	FirstSteal = { id = 0, name = "Sneaky Farmer", text = "Steal a crop and bring it home." },
	FirstDefence = { id = 0, name = "Not My Crop!", text = "Win a stolen crop back." },
	LegendaryHatch = { id = 0, name = "Legendary Luck", text = "Hatch a Legendary pet." },
	MythicHatch = { id = 0, name = "Mythic Moment", text = "Hatch a Mythic pet." },
	AllFields = { id = 0, name = "Ten Fields", text = "Own all ten fields of your farm." },
	Bot1 = { id = 0, name = "Sprout Beaten", text = "Beat Sprout at its last rank." },
	Bot2 = { id = 0, name = "Thistle Beaten", text = "Beat Thistle at its last rank." },
	Bot3 = { id = 0, name = "Bramble Beaten", text = "Beat Bramble at its last rank." },
	Bot4 = { id = 0, name = "Ironbark Beaten", text = "Beat Ironbark at its last rank." },
	Bot5 = { id = 0, name = "New Harvest King", text = "Beat the Harvest King at its last rank." },
} :: { [string]: { id: number, name: string, text: string } }
-- The free fighter at Level 5 (COMBAT_DESIGN 5.1): every player picks one, once.
Config.FreeFighter = { level = 5, choices = { "GravelHound", "AshCrow" } }

-- Shop order (catalogue numbers 106 to 120).
Config.HarvesterOrder = {
	"SilverStag", "OrbitBeaver", "GildedIbex", "HarvestMoose",
	"LanternRaccoon", "SickleCrane", "HoarderHamster", "TwilightLemur",
	"GoldenfieldRetriever", "SunsackPelican", "ScythewingEagle", "ThousandhandOctopus",
	"MidasOx", "WorldrootElk", "CometmaneHorse",
}
-- Price and Player Level per rarity. The Level is needed for Robux too. Robux buying is in the
-- Shop (Stage 24B, Config.Shop.products), once the product ids exist.
Config.HarvesterPrices = {
	Rare = { level = 30, coins = 375000, robux = 399 },
	Epic = { level = 35, coins = 1500000, robux = 699 },
	Legendary = { level = 42, coins = 6000000, robux = 1199 },
	Mythic = { level = 50, coins = 22500000, robux = 1999 },
} :: { [string]: { level: number, coins: number, robux: number } }
Config.Harvester = {
	robuxOnSale = true, -- Stage 24B: in the Shop (More list), once the product ids exist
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
		odds = {
			{ pet = "DuskRabbit", weight = 20 },
			{ pet = "GravelHound", weight = 16 },
			{ pet = "AshCrow", weight = 14 },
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
-- Stage 14: three more eggs. Nine pets each, always with these chances, in this order.
local NINE = { 22, 18, 15, 13, 11, 9, 6, 4, 2 }
local function egg(id: string, name: string, price: number, level: number, pets: { string }, weights: { number }?)
	local odds = {}
	for i, pet in ipairs(pets) do
		odds[i] = { pet = pet, weight = (weights or NINE)[i] }
	end
	Config.Eggs[id] = { id = id, name = name, price = price, level = level, odds = odds }
end
egg("DuskEgg", "Dusk Egg", 3750, 8, { "TwilightToad", "BurrHedgehog", "SootWeasel", "CandleCat", "ShadeFerret", "CopperGoat", "ThornbackBoar", "NightHeron", "EmbercrestRooster" })
egg("ThicketEgg", "Thicket Egg", 7500, 12, { "TwigSquirrel", "BarkBadger", "FernFawn", "BriarViper", "MushroomHog", "RootbackTortoise", "HollowWoodpecker", "NightwatchOwl", "WildcrownLynx" })
egg("TideEgg", "Tide Egg", 13500, 15, { "DewFrog", "BrookOtter", "PearlSwan", "ShellguardCrab", "MistNewt", "RiptideEel", "HarborSeal", "StormtideGull", "LagoonKoi" })
-- Stage 22: Storm to Moonfall, with the odds of PET_CATALOGUE.md section 1.
egg("StormEgg", "Storm Egg", 22500, 18, { "StaticLamb", "HailHound", "ThunderDonkey", "SquallJackal", "CloudYak", "RainCrane", "VoltclawBear", "StormhornRam", "PhantomFox" }, { 22, 18, 15, 13, 11, 9, 7, 4, 1 })
egg("FrostEgg", "Frost Egg", 37500, 21, { "SnowdriftHare", "FrostjawWolf", "RimeGoose", "GlacierWalrus", "SleetMarten", "HoarfrostOx", "SnowveilLeopard", "AuroraReindeer", "PermafrostMammoth" }, { 22, 18, 15, 13, 11, 9, 7, 4, 1 })
egg("CinderEgg", "Cinder Egg", 60000, 24, { "CoalPiglet", "FlameStoat", "SunflareQuail", "SlagbackArmadillo", "BrandBull", "KilnBeetle", "SmokePanther", "FurnaceLion", "AshbornPhoenix" }, { 22, 18, 15, 13, 11, 9, 7, 4, 1 })
egg("HollowEgg", "Hollow Egg", 97500, 27, { "EchoBat", "GloomSalamander", "BonehornElk", "TombScarab", "GraveRaven", "StalagmiteLizard", "SilkwingMantis", "GlowcapOpossum", "NightmareStallion" }, { 22, 18, 15, 13, 11, 9, 7, 4, 1 })
egg("CrystalEgg", "Crystal Egg", 150000, 30, { "OpalChameleon", "GeodePangolin", "SapphirePeacock", "ShardhornRhino", "GlimmerFirefly", "MirrorwingFalcon", "DiamondbackCobra", "PrismUnicorn" }, { 24, 20, 17, 14, 11, 8, 5, 1 })
egg("RuinEgg", "Ruin Egg", 240000, 33, { "RelicIbis", "DuneFennec", "IdolBaboon", "RuneBuffalo", "ObeliskCrocodile", "OracleCat", "DuneScorpion", "SphinxLioness" }, { 24, 20, 17, 14, 11, 8, 5, 1 })
egg("EclipseEgg", "Eclipse Egg", 375000, 36, { "UmbraGoose", "SunspotCheetah", "CoronaHawk", "PenumbraDeer", "DarksideGorilla", "StarfallDove", "DawnshieldElephant", "EclipseWolf" }, { 24, 20, 17, 14, 11, 8, 5, 1 })
egg("MoonfallEgg", "Moonfall Egg", 600000, 40, { "MoonwatchMastiff", "CometJackrabbit", "CrescentStork", "MoonbeamCow", "NebulaAlpaca", "MoonshadeTiger", "StarhideBear", "MoonmotherMoth" }, { 25, 21, 18, 14, 11, 9, 1, 1 })
Config.EggOrder = { "MeadowEgg", "DuskEgg", "ThicketEgg", "TideEgg", "StormEgg", "FrostEgg", "CinderEgg", "HollowEgg", "CrystalEgg", "RuinEgg", "EclipseEgg", "MoonfallEgg" }
Config.FirstEgg = "MeadowEgg"

-- D-111: pet variants, Huge and the dice hatch. The user chose the boosts, the fight cap and the
-- dice count; the chances and the luck formula are PROVISIONAL (Claude's first numbers).
-- boost: how much stronger than the Normal pet. Farm work counts the whole boost; any fight
-- counts at most fightCap (raids, farm defence, raid duel, Arena), so luck can't decide a fight.
-- chance: base chance in percent at luck x1 (Normal gets what is left).
export type VariantDef = { id: string, name: string, boost: number, chance: number, color: Color3, look: string }
Config.PetVariants = {
	order = { "Normal", "Shiny", "Silver", "Gold", "Diamond", "Ruby", "Disco", "Rainbow" },
	list = {
		Normal = { id = "Normal", name = "", boost = 0, chance = 0, color = Color3.fromRGB(235, 235, 235), look = "none" },
		Shiny = { id = "Shiny", name = "Shiny", boost = 0.10, chance = 8, color = Color3.fromRGB(255, 250, 190), look = "sparkle" },
		Silver = { id = "Silver", name = "Silver", boost = 0.20, chance = 4, color = Color3.fromRGB(205, 215, 230), look = "metal" },
		Gold = { id = "Gold", name = "Gold", boost = 0.35, chance = 2, color = Color3.fromRGB(255, 200, 50), look = "metal" },
		Diamond = { id = "Diamond", name = "Diamond", boost = 0.50, chance = 0.8, color = Color3.fromRGB(170, 235, 255), look = "glass" },
		Ruby = { id = "Ruby", name = "Ruby", boost = 0.65, chance = 0.35, color = Color3.fromRGB(235, 40, 80), look = "glass" },
		Disco = { id = "Disco", name = "Disco", boost = 0.80, chance = 0.15, color = Color3.fromRGB(255, 90, 220), look = "disco" },
		Rainbow = { id = "Rainbow", name = "Rainbow", boost = 1.00, chance = 0.05, color = Color3.fromRGB(120, 255, 200), look = "rainbow" },
	} :: { [string]: VariantDef },
	huge = { boost = 0.50, chance = 0.5, maxChance = 5, scale = 1.6 }, -- any variant can be Huge; boosts add up
	fightCap = 0.35, -- user's choice (D-111)
	normalFloor = 0.40, -- luck never pushes the Normal chance below 40% (PROVISIONAL)
	-- the server-wide message for very rare finds (also Epic and better pets, as before)
	announce = { Disco = true, Rainbow = true },
	announceHuge = true,
}
-- D-123: Fight Luck (replaces the dice of D-111). Fighting fills a bar (0 to 1000), and opening an
-- egg uses the whole bar. A full bar is worth more every 10 Player Levels: x1.6 at Level 1 up to
-- x4.6 at Level 50, the same highest luck as the dice had. Luck multiplies the chance of every pet
-- above the egg's lowest rarity and of every variant and Huge. The pets of the egg's lowest rarity
-- keep at least lowestFloor of their normal share. ALL NUMBERS ARE PROVISIONAL.
-- Hits (dummies, thieves, Guardians) fill at most hitLimit of the bar; the rest needs the result of a
-- real 1v1 (raid duel or Arena). The same two players count once per pairSeconds. Never sold.
Config.FightLuck = {
	full = 1000,
	perLevels = 10, steps = 6, stepLuck = 0.6,
	lowestFloor = 0.5,
	hit = 15, dummyWin = 60, hitLimit = 300, -- a real 1v1 is worth more than the straw dummies
	win = 500, lose = 200, pairSeconds = 600, perDay = 20,
}

-- D-126: fights give the most XP. KoXp(level of the beaten player) for every knockout, once more for
-- winning the 1v1; the loser gets lossShare of one. After perDay paid 1v1s a day only tiredShare is
-- left. Straw dummies give a little, a few times a minute. PROVISIONAL.
Config.FightXp = {
	base = 90, perLevel = 6,
	lossShare = 0.5, tiredShare = 0.25,
	guardianShare = 0.4, -- of KoXp(level of the farm's owner)
	dummy = 5,
}
function Config.KoXp(level: number): number
	return Config.FightXp.base + Config.FightXp.perLevel * math.max(1, level)
end

-- D-126: the punches that open an egg. The bar gives their number (1 to 5), your Level their kind
-- (a new one every perLevels Levels: that is MaxLuck below), and each one can be a Lucky Punch, which
-- adds luck. The server rolls it before the pet and shows it as it was.
Config.Punches = {
	extra = 4, -- more punches with a full bar
	luckyLuck = 0.5, luckyChance = 0.10, luckyPerTier = 0.02,
	tiers = {
		{ name = "Punch", color = Color3.fromRGB(255, 255, 255) },
		{ name = "Power Punch", color = Color3.fromRGB(110, 235, 110) },
		{ name = "Mega Punch", color = Color3.fromRGB(80, 180, 255) },
		{ name = "Ultra Punch", color = Color3.fromRGB(190, 110, 255) },
		{ name = "Titan Punch", color = Color3.fromRGB(255, 150, 50) },
		{ name = "Legend Punch", color = Color3.fromRGB(255, 70, 130) },
	},
}
function Config.PunchTier(level: number): number
	return math.clamp(1 + math.floor(math.max(0, level) / Config.FightLuck.perLevels), 1, #Config.Punches.tiers)
end
function Config.PunchCount(charge: number): number
	return 1 + math.floor(math.clamp(charge, 0, Config.FightLuck.full) / Config.FightLuck.full * Config.Punches.extra)
end
function Config.LuckyChance(level: number): number
	return Config.Punches.luckyChance + Config.Punches.luckyPerTier * (Config.PunchTier(level) - 1)
end

-- the luck of a full bar at this Player Level
function Config.MaxLuck(level: number): number
	local F = Config.FightLuck
	return 1 + F.stepLuck * math.clamp(1 + math.floor(math.max(0, level) / F.perLevels), 1, F.steps)
end

-- the luck of this bar (0 to 1000), in steps of 0.1 so the number shown is the number used
function Config.LuckOf(level: number, charge: number): number
	local share = math.clamp(charge, 0, Config.FightLuck.full) / Config.FightLuck.full
	return 1 + math.floor((Config.MaxLuck(level) - 1) * share * 10 + 0.5) / 10
end

function Config.GetVariant(id: any): VariantDef?
	if type(id) ~= "string" then
		return nil
	end
	return Config.PetVariants.list[id]
end

-- How much stronger a pet is for its variant and size. context "farm": the whole boost;
-- "fight": at most Config.PetVariants.fightCap.
function Config.PetBoost(variant: any, huge: any, context: string): number
	local v = Config.GetVariant(variant)
	local b = (v and v.boost or 0) + (if huge == true then Config.PetVariants.huge.boost else 0)
	if context == "fight" then
		return math.min(b, Config.PetVariants.fightCap)
	end
	return b
end

-- "HUGE GOLD Ember Fox", "Shiny Dusk Rabbit", "Dusk Rabbit"
function Config.PetTitle(name: string, variant: any, huge: any): string
	local v = Config.GetVariant(variant)
	local parts = {}
	if huge == true then
		table.insert(parts, "Huge")
	end
	if v and v.name ~= "" then
		table.insert(parts, v.name)
	end
	table.insert(parts, name)
	return table.concat(parts, " ")
end

-- The variant chances at this luck, in order, as fractions that add up to 1: { { id, chance } }.
function Config.VariantOdds(luck: number): { { id: string, chance: number } }
	local V = Config.PetVariants
	local others = 0
	for _, id in ipairs(V.order) do
		others += V.list[id].chance
	end
	local normal = math.max(0, 100 - others)
	local k = math.max(1, luck)
	-- keep Normal at its floor or above
	if others * k > 0 and normal / (normal + others * k) < V.normalFloor then
		k = normal * (1 - V.normalFloor) / (V.normalFloor * others)
	end
	local total = normal + others * k
	local out = {}
	for _, id in ipairs(V.order) do
		local w = if id == "Normal" then normal else V.list[id].chance * k
		table.insert(out, { id = id, chance = w / total })
	end
	return out
end

-- The Huge chance (a fraction) at this luck.
function Config.HugeChance(luck: number): number
	local h = Config.PetVariants.huge
	return math.min(h.maxChance, h.chance * math.max(1, luck)) / 100
end

-- Pet slots (D-073): every player can have 4 pets out at once, shared by all roles
-- (Worker farming pets and, later, Guardians). One more slot can be bought with Robux
-- (purchase flow comes in Stage 24), so a player has at most PetSlotsMax. Pets can be
-- swapped freely at any time; there is no equip cooldown.
Config.PetSlots = 4
Config.PetSlotsMax = 5
Config.MaxPets = 300 -- Stage 22: 120 kinds and their copies (PET_CATALOGUE.md section 6)

-- Stage 2 catalogue placeholders for later stages (kept empty on purpose).
Config.Animals = {} -- Stage 20
-- Stage 22 (SUCCESS_PLAN B6): trait cards. At each milestone level the server offers three
-- traits; the player keeps one. At least one new trait while any is left, at most two upgrades
-- of owned ones. Each trait has three ranks; `ranks` is the effect at rank 1, 2 and 3.
-- Fairness (COMBAT_DESIGN 6, "Strength"): no trait counts inside a raid duel or the Arena.
-- Never sold for Robux. One free reset, then resetCoins.
export type TraitDef = { id: string, name: string, picture: string, says: string, ranks: { number }, unit: string }
Config.TraitCards = {
	milestones = { 10, 20, 30, 40, 50 },
	maxRank = 3,
	resetCoins = 10000,
	freeResets = 1,
	order = { "QuickFeet", "StrongBack", "GreenHands", "SteadyPull", "FairPrice", "LongWard", "LoyalGuard", "LightFingers", "SecondWind", "PetBond" },
	traits = {
		QuickFeet = { id = "QuickFeet", name = "Quick Feet", picture = "👟", says = "Walk faster outside fights", ranks = { 0.03, 0.05, 0.07 }, unit = "%" },
		StrongBack = { id = "StrongBack", name = "Strong Back", picture = "🎒", says = "Faster while carrying a crop", ranks = { 0.04, 0.07, 0.10 }, unit = "%" },
		GreenHands = { id = "GreenHands", name = "Green Hands", picture = "🌱", says = "Your crops grow faster", ranks = { 0.03, 0.05, 0.08 }, unit = "%" },
		SteadyPull = { id = "SteadyPull", name = "Steady Pull", picture = "✨", says = "Wider Perfect Pull glow", ranks = { 0.10, 0.15, 0.20 }, unit = "%" },
		FairPrice = { id = "FairPrice", name = "Fair Price", picture = "💰", says = "Crops sell for more", ranks = { 0.02, 0.04, 0.06 }, unit = "%" },
		LongWard = { id = "LongWard", name = "Long Ward", picture = "🛡️", says = "Your Ward lasts longer", ranks = { 5, 10, 15 }, unit = "s" },
		LoyalGuard = { id = "LoyalGuard", name = "Loyal Guard", picture = "🐕", says = "Your Guardian rests less", ranks = { 1, 2, 3 }, unit = "-s" },
		LightFingers = { id = "LightFingers", name = "Light Fingers", picture = "🤏", says = "Steal faster", ranks = { 0.2, 0.3, 0.5 }, unit = "-s" },
		SecondWind = { id = "SecondWind", name = "Second Wind", picture = "💨", says = "Healing starts sooner", ranks = { 1, 2, 3 }, unit = "-s" },
		PetBond = { id = "PetBond", name = "Pet Bond", picture = "💞", says = "Pet attacks ready sooner", ranks = { 0.05, 0.10, 0.15 }, unit = "%" },
	} :: { [string]: TraitDef },
	minStealHold = 1.5, -- seconds: no mix of powers makes a steal shorter than this
}

Config.Items = {} -- consumables, later

-- Seed shop: amounts a player can buy per prompt use.
Config.SeedShopAmounts = { 1, 5 } -- the two buy buttons in the shop panel

-- Safety limits.
Config.MaxSeeds = 9999
Config.MaxCoins = 1e12
Config.MaxStack = 99999

-- Stage 23 (SUCCESS_PLAN B7, D-112): friends on your farm. Placeholder numbers (provisional).
Config.FarmRoles = {
	maxHelpers = 4, -- Helpers and Managers together, per farm (B7: owner plus up to 4)
	maxVisitors = 10, -- Visitors are counted on their own
	inviteSeconds = 60, -- an invite nobody answers ends after this
	inviteGapSeconds = 15, -- the same farm asks the same player at most this often
	declineWaitSeconds = 60, -- after "No thanks", that farm cannot ask that player again for this long
	maxOpenInvites = 4, -- invites from one farm waiting for an answer at once
	kickSeconds = 600, -- a player sent away cannot visit the farm for this long (stealing stays fair, A7)
	logSize = 8, -- lines in the owner's "What happened" list
}

-- Minimum seconds between requests of each kind, per player (anti-spam).
Config.RateLimits = {
	plant = 0.2,
	plantAsk = 0.1, -- every request, also the ones that are refused
	harvest = 0.25,
	pick = 0.15, -- a fruit of a plant that stays (D-152)
	dig = 0.4, -- the shovel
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
	holdSeed = 0.08,
	duel = 0.3,
	arena = 0.2,
	harvesterBuy = 1,
	raid = 0.3,
	trait = 0.5, -- Stage 22: pick or reset a trait card
	code = 2, -- Stage 24B: one code try every 2 seconds
	shopBuy = 1, -- Stage 24B: one purchase prompt a second
	shopOpen = 0.5,
	wear = 0.15,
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

-- The tutorial (docs/TUTORIAL.md). Part 1: farming, about 2 minutes. Part 2: the rival, stealing and fighting.
-- A save keeps the step as its number in this list, so the numbers stay: never renumber, add at the end.
-- 3, 5, 7 and 8 belong to older versions: a save that still has one is moved on by FirstSession.
-- order = the place in the row of dots. target: where Glim and the arrow point. go = the words of the
-- green button for a long way.
Config.TutorialSteps = {
	{ id = "pull", part = 1, order = 3, text = "Pull them out!", hint = "Hold, then let go in the glow.", target = "ripe", icon = "hand" },
	{ id = "plant", part = 1, order = 2, text = "Plant 3 seeds!", hint = "Anywhere on the brown soil.", target = "empty", icon = "sprout" },
	{ id = "grow", part = 1, order = 3, text = "Pull them out!", hint = "", target = "ripe", icon = "hand", old = true },
	{ id = "sell", part = 1, order = 4, text = "Sell your crops!", hint = "Walk into the light.", target = "market", icon = "market", go = "Go to the market!" },
	{ id = "gift", part = 1, order = 6, text = "Open an egg!", hint = "", target = "none", icon = "egg", old = true },
	{ id = "shop", part = 1, order = 5, text = "Buy a seed!", hint = "Pick the lit one.", target = "shop", icon = "seeds", go = "Go to the seeds!" },
	{ id = "home", part = 1, order = 5, text = "Plant it!", hint = "", target = "empty", icon = "sprout", old = true },
	{ id = "loop", part = 1, order = 6, text = "Open an egg!", hint = "", target = "none", icon = "egg", old = true },
	{ id = "pick", part = 1, order = 1, text = "Take a seed!", hint = "It must be in your hand.", target = "bar", icon = "seeds" },
	{ id = "egg", part = 1, order = 6, text = "Open your first egg!", hint = "You have the Coins.", target = "eggs", icon = "egg", go = "Go to the eggs!" },
	{ id = "steal", part = 2, order = 1, text = "Steal the golden crop!", hint = "Hold on until it is yours.", target = "rival", icon = "run", go = "Go to Rusty's farm!" },
	{ id = "run", part = 2, order = 2, text = "Run home! Hit him!", hint = "Inside your fence it is yours.", target = "home", icon = "home" },
	{ id = "defend", part = 2, order = 3, text = "Rusty wants it back!", hint = "Press Fight 1v1!", target = "rusty", icon = "alarm" },
	{ id = "fight", part = 2, order = 4, text = "Beat Rusty!", hint = "", target = "none", icon = "fist" },
}
Config.Tutorial = {
	firstPlantSeconds = 6, -- a player's first plantings ever grow this fast
	firstPlantCount = 3,
	parts = { 6, 4 }, -- dots
	stuckHintSeconds = 5,
	stuckHelpSeconds = 8,
	helpButtonSeconds = 12, -- then a "Help me!" button: Glim does the step with you
	helpWaitSeconds = 8, -- (server) not before the step is this old, and this long between two helps
	goStuds = 60, -- farther away than this a green button takes you there
}
-- Part 2 (server Tutorial/RivalLesson). Places are farm places of the player's own lot (FarmLand): the rival's
-- small farm stands across the road from the gate. PROVISIONAL numbers.
Config.Rival = {
	name = "Rusty",
	z = -98, -- the middle of his farm
	half = Vector2.new(24, 22),
	-- the Arena stands across from these two farms: he lives in the corner clearing beside them
	places = { [4] = CFrame.new(-140, 0, -9) * CFrame.Angles(0, math.pi, 0), [5] = CFrame.new(141, 0, 99) * CFrame.Angles(0, math.pi, 0) } :: { [number]: CFrame },
	crop = { crop = "Duskgrain", size = "Normal", mutation = "Golden", count = 1 }, -- the prize, once per player
	others = { "Duskgrain", "Thornberry", "Thornberry", "Duskgrain" },
	guards = { "GravelHound", "BarkBadger" },
	guard = { health = 45, damage = 2 },
	lend = { species = "WildcrownLynx", level = 5 }, -- the borrowed pet
	carryPace = 0.7, -- like a real stolen crop
	easier = 0.6, -- after each lost try he hits only this share
}

Config.ExpansionOfferSeconds = 30

-- Tiny hints for later features (TUTORIAL.md section 5): one picture and a few words, shown once,
-- the first time it matters, gone after some seconds. Only what a player cannot guess: keep it
-- short. Seen ones are saved in the player's settings (settings.lessons).
-- icon: client Icons. rank: the highest one waiting comes first; 90 and up does not wait for the
-- pause between hints. target: the arrow shows the place for a while.
Config.Lessons = {
	field = { icon = "field", words = "You can open a new field!", rank = 70, target = "sign" },
	egg = { icon = "egg", words = "You can buy an egg!", rank = 65, target = "eggs" },
	mutation = { icon = "glow", words = "Rare crop! Worth much more!", rank = 60 },
	giant = { icon = "big", words = "So big! Pull three times!", rank = 75, target = "giant" },
	merge = { icon = "merge", words = "Two the same? Make one stronger!", rank = 30 },
	fightBots = { icon = "arena", words = "Crops grow. Go fight a bot!", rank = 50 },
	luck = { icon = "luck", words = "Fights fill your Luck. Open an egg!", rank = 64 }, -- D-123
	traits = { icon = "card", words = "Pick a power!", rank = 66 },
	-- stealing
	ward = { icon = "shield", words = "Shield up! Nobody gets in!", rank = 72 },
	steal = { icon = "run", words = "Take one. Run home!", rank = 55 },
	defend = { icon = "alarm", words = "Press Defend! Go fight the thief!", rank = 100 },
	robbed = { icon = "run", words = "You can win it back!", rank = 90 },
	wilds = { icon = "arena", words = "Players can fight in here!", rank = 95 },
	-- shown by the fight screen itself (client CombatHud), remembered here
	block = { icon = "shield", words = "Hold to block!" },
	slam = { icon = "jump", words = "He blocks? Jump and hit!" },
	petAttack = { icon = "pets", words = "Your pet has three attacks!" },
	moonbond = { icon = "pets", words = "Your pet is ready. GO BIG!" },
	-- two cards of their own (client Combat/DuelScreen), only remembered here
	duelRules = { icon = "arena", words = "Steal? They can fight you 1v1!" },
	duelOffer = { icon = "arena", words = "Fight 1v1! Winner takes the crop!" },
} :: { [string]: { icon: string, words: string, rank: number?, target: string? } }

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
	growth = { "Crops grow 10% faster in Glow Time", "Once a day, your next planting ripens at once", "First planting after joining grows twice as fast, once a day" },
	size = { "Colossal chance is 1.25 times higher", "Giant crops take 1 s longer to steal", "Small size never appears" },
	yield = { "Extra-crop chance +5%", "10% chance to get the seed back", "Perfect Pulls have a 10% chance of +1 crop" },
	mutation = { "Weather mutation chances are 1.25 times higher", "Glow Time chance 2% becomes 3%", "One crop a day is sure to mutate" },
	-- Stage 14 (farm raids only; never in a duel or the Arena)
	guardian = { "Thieves must hold 0.5 s longer to grab your crops", "Back on guard twice as fast after losing", "25% more health when it guards your farm" },
	raider = { "You carry stolen crops 5% faster", "You grab crops 0.3 s faster", "Your pet's attacks are ready when you grab a crop" },
	sell = { "+5% sale of mutated crops", "+5% sale of Giant and larger", "+10% on the first sale each day" },
}

-- Stage 9D (SUCCESS_PLAN A6, A7): simple stealing. ALL PLACEHOLDERS (D-093).
Config.Steal = {
	minLevel = 5, -- nobody below this can steal or be stolen from
	holdSeconds = 2.5,
	holdTolerance = 0.25, -- lag allowance on the server's hold check
	carrySpeedRatio = 0.7, -- a thief carrying a crop is 30% slower, walking and running (user, 2026-12-20, D-102)
	strikeRange = 9,
	wardSeconds = 60,
	wardRechargeSeconds = 540, -- the free one: 60 seconds, about once every 10 minutes (D-147); the 30-minute one is in Config.Shop
	stealsBeforeProtection = 2,
	protectionSeconds = 300,
	sameFarmCooldown = 900, -- same thief, same farm
	maxCarrySeconds = 120, -- a carried crop goes home after this long (no endless limbo)
	revengeSeconds = 300, -- the thief's farm is marked for the owner
	repeatKnockdownSeconds = 600, -- A7: same attacker, same target: credit once per 10 min
	raiderCarry = 1.05, -- Level 15 Raider choice 1
	raidRecoverySeconds = 300, -- Stage 15 (D-032): a Raider pet rests this long after its raid failed
	-- D-007, D-008: with one of these as Battle Pet the alerts say "An unknown raider". (Phantom Fox
	-- comes with a later egg.) The server log always keeps the real player.
	hiddenPets = { PhantomFox = true } :: { [string]: boolean },
	hiddenCooldown = 600,
	raiderGrabFaster = 0.3, -- Level 15 Raider choice 2 (seconds)
	guardianHoldLonger = 0.5, -- Level 15 Guardian choice 1 (seconds)

	-- Stage 14 (D-099, D-135): the Guardian at home really fights the thief, as a bot. A hit breaks a
	-- grab that is going on. For each stolen crop there is one roll, winChance: if it comes up, the
	-- Guardian pounces ("Pounce!" over its head, faster than any thief) and that bite wins the crop
	-- back, unless the thief dodges it, beats the Guardian or gets off the farm first. Its other bites
	-- only hurt. (Before D-135 every bite had its own small chance: a running thief was never caught.)
	guardian = {
		leash = 30, -- studs outside the fence: it never fights further away
		speed = 30, -- studs per second while it hunts (a carrying thief walks at 17 and runs at 25)
		windupSpeed = 22, -- it keeps running while it bites, or it would never reach a running thief
		stopAt = 4.5, -- studs from the thief where it stops and bites
		bite = { damage = 5, windup = 0.55, reach = 9, everySeconds = 2.2 },
		damagePerLevel = 0.02, -- each pet level above 1
		healthPerLevel = 0.04,
		biggerHealth = 1.25, -- Level 15 choice 3
		attackEverySeconds = 3.2, -- between two of its own three attacks (each has its own cooldown too)
		firstAttackSeconds = 2.5,
		winChance = 0.06, -- alone against a thief who just leaves: pet Level 1 (user, 2026-12-23: 5 to 7%)
		winPerLevel = 0.016, -- each pet level above 1: Level 5 12%, Level 10 20%, Level 15 28% (user: 25 to 30%)
		-- seconds after the crop is taken; studs per second, faster from far away (there in about `arrive`
		-- seconds, `topSpeed` at most); it aims `lead` seconds ahead of the thief
		pounce = { after = { 0.3, 0.7 }, speed = 46, arrive = 0.7, topSpeed = 100, windupSpeed = 36, everySeconds = 0.8, lead = 0.2 },
		dropShare = 0.5, -- its bites count half toward the drop limit: strong levels must not win alone
		restSeconds = 20, -- after it was beaten (Level 15 choice 2: half)
		forgetSeconds = 15, -- a thief who does nothing this long is left alone
		graceSeconds = 2, -- the fight ends this long after the last thief is gone
		sizeScale = 1.5,
		-- the owner's two buttons from far away
		roar = { cooldown = 30, slowSeconds = 2, slowRatio = 0.3, radius = 40 },
		haste = { cooldown = 30, seconds = 6, speedRatio = 1.5, biteRatio = 0.45 },
	},
}

-- Stage 15: the raid duel (COMBAT_DESIGN 6, D-084) and what follows a raid. Seconds and studs.
Config.Duel = {
	offerSeconds = 8, -- the owner's "Fight 1v1" button
	graceSeconds = 0.4, -- network delay forgiven after that
	fadeSeconds = 0.5, -- the screen goes dark, then both are moved
	settleSeconds = 0.8, -- the ground loads behind the fade
	countdownSeconds = 3,
	fightSeconds = 75,
	closeSeconds = 30, -- overtime: the walls come in
	drainPerSecond = 3, -- health both lose once the walls stand still
	resultSeconds = 5,
	homeSeconds = 1, -- both stand still at home while their devices catch up, then the ground goes
	longestSeconds = 200, -- no duel lasts longer than this (the farm is protected meanwhile)
	size = 90,
	smallSize = 20,
	sinkShare = 0.2, -- the props are gone after this part of the closing
	startStuds = 28, -- from the middle
	wallHeight = 14,
	wallThickness = 6,
	guardHeight = 60, -- the invisible wall above the one you see
	maxAtOnce = 8,
	origin = Vector3.new(4000, 500, 0), -- far outside the map
	spacing = 400,
	pairSeconds = 900, -- the same two players: one duel in this time
	-- afterwards
	protectSeconds = 300, -- the owner's farm, win or lose
	thiefBanSeconds = 300, -- a beaten thief cannot steal
	rewardShare = 0.10, -- of the crop's value, in Coins, for an owner who wins ...
	rewardsPerDay = 5, -- ... this many times a day (the XP: Config.FightXp)
}

-- Stage 17: the Arena, Casual 1v1 (COMBAT_DESIGN 6, SUCCESS_PLAN B5). Round time, overtime and the
-- countdown are those of the raid duel above. Prizes are small on purpose: farming pays more.
-- A match lasts about 2 to 5 minutes.
Config.Arena = {
	minLevel = 5, -- the free fighter comes at this level
	roundsToWin = 2,
	maxTies = 2, -- both down at the same moment: the round is played again, this many times at most
	betweenSeconds = 3, -- who won the round, then the next one
	againSeconds = 14, -- a bot's result screen, with Rematch and Leave
	resultSeconds = 6, -- the result of a match between players; then everybody stands beside the circles again
	circleSeconds = 3, -- every circle of a court is taken: this long until the match starts
	circleStay = 0.8, -- studs you may lean out of your circle before it is free again
	firstCountdown = 2, -- the 3, 2, 1 of round one is shorter: the circles already counted down
	statusSeconds = 0.3, -- the words over the courts
	prizes = {
		win = { coins = 60 }, -- the XP: Config.FightXp
		lose = { coins = 25 }, -- only for somebody who fought
		perDay = 10, -- matches with a prize
		pairSeconds = 600, -- the same players against each other: one prize, and one win that counts
	},
	-- the courts lie on the map (ArenaDistrict.Court_1 to 3, attribute Mode: players on a side)
	court = { size = 68, thick = 2, wallHeight = 3, startStuds = 25, height = 0.62 },
	bigCourt = { size = 88, thick = 2, wallHeight = 3, startStuds = 30, height = 0.62 },
}

-- D-127: five bots at the Arena board, for everybody and for fighting alone. One round.
--   health, power: a player has Combat.maxHealth and 1. speed: studs per second. react: seconds until it answers.
--   rest: seconds between its combos, combo: hits in one. block, dodge, slam, dash: how likely, 0 to 1.
--   xp: share of KoXp(your Level) for beating it; luck: of the 1000 of the Egg Luck bar. PROVISIONAL.
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
Config.ArenaBots = {
	fightSeconds = 90, -- then the healthier one wins
	perDay = 20, -- wins with full XP and Egg Luck; after that FightXp.tiredShare of the XP
	lossShare = 0.15, foughtShare = 0.3, -- a loss pays this much, if the bot lost at least this share of its health
	away = 1200, wallHeight = 9, startStuds = 18,
	list = {
		{ id = 1, name = "Sprout", level = "Low", rankCost = 300, prize = "MeadowEgg", xp = 0.3, luck = 60, health = 70, power = 0.5, speed = 13, react = 0.6, rest = { 1.5, 2.5 }, combo = { 1, 2 }, block = 0.05, dodge = 0, slam = 0, dash = 0, scale = 0.92,
			color = rgb(110, 215, 80), skin = rgb(190, 235, 150), cloth = rgb(95, 180, 80), dark = rgb(70, 130, 65), glow = rgb(210, 255, 140) },
		{ id = 2, name = "Thistle", level = "Medium low", rankCost = 1000, prize = "DuskEgg", xp = 0.5, luck = 90, health = 90, power = 0.7, speed = 16, react = 0.45, rest = { 1, 1.8 }, combo = { 2, 3 }, block = 0.2, dodge = 0, slam = 0.3, dash = 0, scale = 0.98,
			color = rgb(80, 175, 255), skin = rgb(175, 215, 250), cloth = rgb(70, 120, 210), dark = rgb(45, 70, 140), glow = rgb(190, 235, 255) },
		{ id = 3, name = "Bramble", level = "Medium", rankCost = 3000, prize = "ThicketEgg", xp = 0.8, luck = 130, health = 110, power = 0.9, speed = 19, react = 0.35, rest = { 0.7, 1.4 }, combo = { 2, 4 }, block = 0.35, dodge = 0.1, slam = 0.5, dash = 0.35, scale = 1.05,
			color = rgb(255, 170, 50), skin = rgb(250, 215, 165), cloth = rgb(200, 105, 45), dark = rgb(110, 60, 40), glow = rgb(255, 235, 150) },
		{ id = 4, name = "Ironbark", level = "Medium high", rankCost = 8000, prize = "TideEgg", xp = 1.2, luck = 180, health = 130, power = 1.05, speed = 21, react = 0.27, rest = { 0.5, 1 }, combo = { 3, 5 }, block = 0.5, dodge = 0.2, slam = 0.7, dash = 0.55, scale = 1.14,
			color = rgb(175, 95, 245), skin = rgb(150, 115, 90), cloth = rgb(95, 70, 60), dark = rgb(62, 46, 48), glow = rgb(215, 150, 255) },
		{ id = 5, name = "Harvest King", level = "High", rankCost = 20000, prize = "StormEgg", xp = 1.8, luck = 250, health = 160, power = 1.2, speed = 23, react = 0.2, rest = { 0.3, 0.7 }, combo = { 3, 6 }, block = 0.62, dodge = 0.28, slam = 0.85, dash = 0.75, scale = 1.24,
			color = rgb(225, 50, 60), skin = rgb(110, 60, 70), cloth = rgb(70, 30, 45), dark = rgb(45, 25, 38), glow = rgb(255, 205, 70) },
	},
}
-- Number 0 is the rival of the tutorial: nobody can pick him, and he pays nothing (Tutorial/RivalLesson).
Config.ArenaBots.list[0] = { id = 0, name = Config.Rival.name, level = "Cheeky", rankCost = 0, prize = "MeadowEgg", xp = 0, luck = 0, calm = true, health = 42, power = 0.3, speed = 16, react = 0.6, rest = { 1.6, 2.8 }, combo = { 1, 2 }, block = 0.08, dodge = 0, slam = 0, dash = 0, scale = 1,
	color = rgb(214, 84, 48), skin = rgb(244, 200, 160), cloth = rgb(196, 62, 48), dark = rgb(64, 92, 150), glow = rgb(244, 206, 110) }
-- The pets of the Arena bots (Sprout has none: it is for learning). share: times the damage of the pet's attacks,
-- because a bot hits more often than a new player. every: seconds between two attacks. PROVISIONAL.
Config.BotPets = {
	[2] = { pet = "BurrHedgehog", share = 0.5, every = { 5, 8 } },
	[3] = { pet = "BarkBadger", share = 0.65, every = { 4, 7 } },
	[4] = { pet = "RootbackTortoise", share = 0.8, every = { 3.5, 6 } },
	[5] = { pet = "StormhornRam", share = 0.9, every = { 3, 5 } },
} :: { [number]: { pet: string, share: number, every: { number } } }
-- 1234567 -> "1,234,567"
function Config.Commas(n: number): string
	local out = string.reverse((string.gsub(string.reverse(tostring(math.floor(n))), "(%d%d%d)", "%1,")))
	return (string.gsub(out, "^,", ""))
end

-- D-128 (user, 2026-12-22): every player raises each bot with Coins, for himself only. A higher rank
-- looks better, is tougher and pays more; a win against the last rank gives an egg, once a day per bot.
--   xp: times the XP and Egg Luck. health, power, quick (reaction time): times the bot's own.
--   cost: times the bot's `rankCost`, to reach this rank. PROVISIONAL.
Config.BotRanks = {
	{ name = "Straw", xp = 1, health = 1, power = 1, quick = 1, cost = 0, color = rgb(226, 196, 120), light = rgb(255, 236, 170) },
	{ name = "Bronze", xp = 1.3, health = 1.15, power = 1.06, quick = 0.95, cost = 1, color = rgb(205, 122, 62), light = rgb(255, 186, 120) },
	{ name = "Silver", xp = 1.6, health = 1.3, power = 1.12, quick = 0.9, cost = 3, color = rgb(196, 210, 228), light = rgb(255, 255, 255) },
	{ name = "Gold", xp = 2, health = 1.5, power = 1.2, quick = 0.85, cost = 8, color = rgb(255, 194, 40), light = rgb(255, 238, 140) },
	{ name = "Cosmic", xp = 2.5, health = 1.75, power = 1.28, quick = 0.8, cost = 20, color = rgb(150, 80, 255), light = rgb(255, 120, 230) },
}
-- "31111": the rank of each bot, as the player attribute BotRanks has it.
function Config.BotRankOf(ranks: any, id: number): number
	return math.clamp(if type(ranks) == "string" then tonumber(string.sub(ranks, id, id)) or 1 else 1, 1, #Config.BotRanks)
end
-- What the next rank costs; nil at the last one.
function Config.BotRankCost(id: number, rank: number): number?
	local after = Config.BotRanks[rank + 1]
	return if after then Config.ArenaBots.list[id].rankCost * after.cost else nil
end
function Config.BotXp(id: number, level: number, rank: number?): number
	return math.floor(Config.KoXp(level) * Config.ArenaBots.list[id].xp * Config.BotRanks[rank or 1].xp)
end

-- Stage 12 movement (COMBAT_DESIGN 4 and 7). Speeds are studs per second. All placeholders (D-066).
-- Walking speed depends on where you are (user, 2026-12-19, D-097): fast in safe zones, normal
-- elsewhere. Combat sets it on the server every step (Combat.wantedSpeed).
-- Rules: shared/Gameplay/Abilities/MoveRules. Server checks: server/Gameplay/Movement.
Config.Movement = {
	walkSpeed = 24, -- outside safe zones (was 16 until D-101)
	safeWalkSpeed = 32, -- inside safe zones (the hub, the market)
	-- Running (D-101): W twice, left stick press, or a fully pushed phone stick. With a stolen crop 30% slower.
	sprintSpeed = 36,
	safeSprintSpeed = 44,
	sprintTapSeconds = 0.3, -- two taps on W this close together start it
	touchSprintSeconds = 0.6, -- phone: the stick fully pushed this long
	-- Character Controller Library abilities the game does not use (kept off on every spawn)
	disabledAbilities = { "Sprinting", "Crouching", "Grab", "Hold", "TriggerHeld", "OrientHeld", "PositionHeld", "Throw", "Manipulate" }, -- (nothing in this game is held or thrown)
	doubleJump = { height = 8, perAir = 1, minGap = 0.3 }, -- once per time in the air
	-- Dodge (the player sees "Dash"): a burst in any direction. Forward it ends in a punch, sideways the
	-- body slides over and keeps looking ahead (D-127), back it is a backflip, hopUp high. In the air once per air time.
	-- cooldown: Combat may set a player's own (attribute "DodgeCooldown"); carrying a crop: at least carryCooldown.
	dodge = { speed = 80, seconds = 0.2, hopUp = 42, cooldown = 2.5, carryCooldown = 4, perAir = 1, invulnerableSeconds = 0.15 },
	sideTapSeconds = 0.28, -- two taps on A (or D) this close together: the dodge to that side (D-104)
	-- Dash-jump: press Jump during a ground dodge for a long forward leap.
	dashJump = { speed = 72, seconds = 0.35, chainGrace = 0.1 },
	exitSpeed = 14, -- flat speed kept after a move when no direction is held
	-- Looks only (D-104, client MoveLooks). leanDegrees: at full running speed, the way you go;
	-- bankPerTurn: seconds of turning speed that become lean, at most bankDegrees.
	looks = { flipSeconds = 0.5, leanDegrees = 13, bankDegrees = 24, bankPerTurn = 0.075, leanEase = 11, seeStuds = 160 },
	trailSeconds = 0.35, -- looks only
	touchButtonSize = 64, -- pixels; the phone Dash button
	server = {
		enforce = true, -- false: only log, never put a player back
		cooldownSlack = 0.25, -- seconds forgiven for network delay
		requestsPerSecond = 8, -- move requests above this are dropped
		groundMemory = 0.35, -- seconds a player still counts as "on the ground" for a dash-jump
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
		minSpeed = 6, -- studs per second always allowed (a knocked down body slides)
	},
}

-- Teleport buttons (user, 2026-12-19, D-097): to your farm, the spawn plaza or the market.
-- The server refuses while carrying a stolen crop, knocked down or stunned, or soon after a fight.
-- Stage 24A (D-113): Settings panel volumes are whole numbers from 0 to this.
Config.SettingsVolumeMax = 10
Config.SettingsDefaultVolume = { sound = 8, music = 5 }

Config.Travel = {
	cooldownSeconds = 10, -- between two teleports
	fightSeconds = 5, -- no teleport this long after hitting or being hit
}

------------------------------------------------------------------------------------------
-- Stage 24B (D-114): codes, the weekly Harvest Moon and the Robux shop. PROVISIONAL numbers.
------------------------------------------------------------------------------------------
-- Codes (SUCCESS_PLAN A5.9): small Coin or seed gifts only. Never pets, luck or shop items.
-- The codes themselves are server-only (server/Gameplay/Social/CodeList.luau), so players
-- cannot read them from the game files. Only the limits are shared.
export type CodeDef = { coins: number?, seeds: { [string]: number }?, expires: number }
Config.Codes = {
	maxLength = 20, -- longer texts are refused before any lookup
	maxSaved = 200, -- used codes kept in a save (oldest codes have long expired)
}

-- Harvest Moon (SUCCESS_PLAN A5.8): every weekend, twice, for different time zones. The same
-- on every server (worked out from UTC). During it the whole 30 minutes are night, each growing
-- crop of an ONLINE owner gets one Harvest Moon roll, and half of those rolls give the special
-- "Moonlit" look, which is only found then (a new Field Guide look). Never harms crops.
Config.HarvestMoon = {
	-- day: 0 = Sunday ... 6 = Saturday (UTC). Saturday 18:00 UTC (Europe evening) and
	-- Sunday 02:00 UTC (Americas Saturday evening).
	slots = { { day = 6, hour = 18 }, { day = 0, hour = 2 } },
	seconds = 1800,
	mutationChance = 0.08, -- one roll per growing crop per moon (a normal night roll is 0.02)
	moonlitShare = 0.5, -- of the rolls that hit, this share gives Moonlit; the rest a normal mutation
	mutation = "Moonlit",
	soonSeconds = 6 * 3600, -- the countdown shows from this long before the start
}

-- The Robux shop (SUCCESS_PLAN B9). Guaranteed items only. Prices are B9's starting values.
-- id = 0: not created on the Creator Dashboard yet. The shop shows "not available yet" and the
-- server never prompts. The game's owner creates them: docs/CREATE_SHOP_PRODUCTS_TASK.md.
export type ShopProduct = { id: number, robux: number, kind: string, rarity: string?, name: string, seconds: number? }
Config.Shop = {
	passes = {
		FifthPetSlot = { id = 0, robux = 299, kind = "slot", name = "Fifth pet slot" },
		SellAnywhere = { id = 0, robux = 249, kind = "sell", name = "Sell Anywhere" }, -- the Bag sells from everywhere, at the stall's prices
		TeleportPass = { id = 0, robux = 199, kind = "travel", name = "Teleport Pass" }, -- the Plaza and Arena buttons (D-148); your own farm stays free
	} :: { [string]: ShopProduct },
	-- one developer product per rarity: the player picks the exact pet before the prompt
	products = {
		FighterCommon = { id = 0, robux = 99, kind = "fighter", rarity = "Common", name = "Fighter pet (Common)" },
		FighterUncommon = { id = 0, robux = 149, kind = "fighter", rarity = "Uncommon", name = "Fighter pet (Uncommon)" },
		FighterRare = { id = 0, robux = 249, kind = "fighter", rarity = "Rare", name = "Fighter pet (Rare)" },
		FighterEpic = { id = 0, robux = 499, kind = "fighter", rarity = "Epic", name = "Fighter pet (Epic)" },
		FighterLegendary = { id = 0, robux = 999, kind = "fighter", rarity = "Legendary", name = "Fighter pet (Legendary)" },
		FighterMythic = { id = 0, robux = 1999, kind = "fighter", rarity = "Mythic", name = "Fighter pet (Mythic)" },
		HarvesterRare = { id = 0, robux = Config.HarvesterPrices.Rare.robux, kind = "harvester", rarity = "Rare", name = "Harvester pet (Rare)" },
		HarvesterEpic = { id = 0, robux = Config.HarvesterPrices.Epic.robux, kind = "harvester", rarity = "Epic", name = "Harvester pet (Epic)" },
		HarvesterLegendary = { id = 0, robux = Config.HarvesterPrices.Legendary.robux, kind = "harvester", rarity = "Legendary", name = "Harvester pet (Legendary)" },
		HarvesterMythic = { id = 0, robux = Config.HarvesterPrices.Mythic.robux, kind = "harvester", rarity = "Mythic", name = "Harvester pet (Mythic)" },
		-- looks (Shared/Gameplay/Cosmetics): one product per price, the player picks the exact look first
		Look79 = { id = 0, robux = 79, kind = "look", name = "Look (79)" },
		Look149 = { id = 0, robux = 149, kind = "look", name = "Look (149)" },
		Look249 = { id = 0, robux = 249, kind = "look", name = "Look (249)" },
		-- bundles: what is inside stands in Cosmetics.Bundles
		BundleStarter = { id = 0, robux = 149, kind = "bundle", name = "Starter Pack" },
		BundleFarmer = { id = 0, robux = 349, kind = "bundle", name = "Farmer Pack" },
		BundleFighter = { id = 0, robux = 299, kind = "bundle", name = "Fighter Look" },
		BundleSupporter = { id = 0, robux = 249, kind = "bundle", name = "Supporter Pack" },
		SeasonPass = { id = 0, robux = 399, kind = "season", name = "Season Pass" }, -- for the season that runs now
		-- D-147: the long shield. The seconds are saved and only run while its owner is in the game; more of them add up
		FarmShield = { id = 0, robux = 49, kind = "shield", seconds = 1800, name = "Farm Shield (30 minutes)" },
	} :: { [string]: ShopProduct },
	maxShieldSeconds = 4 * 3600, -- no new one while more than this is left
	privateServerNote = "Private servers: 100 Robux a month, from the game page.",
	maxReceipts = 500, -- purchase ids kept in a save to refuse a second grant
	pendingSeconds = 600, -- a chosen pet waits this long for its receipt
}

-- The season pass (part 7 of the finish plan). PROVISIONAL numbers. Times are Unix seconds (UTC), read
-- on the server. Never remove an old season: players who come back later still get what they earned.
-- What each level gives: Shared/Gameplay/Cosmetics (Rewards).
export type SeasonDef = { id: number, name: string, start: number, weeks: number }
Config.Seasons = {
	{ id = 1, name = "First Harvest", start = 1797811200, weeks = 8 }, -- Monday 2026-12-21 00:00 UTC: SET TO THE LAUNCH DAY
} :: { SeasonDef }
Config.SeasonRules = {
	levels = 30,
	perLevel = 600, -- about 20 minutes of play and the three daily tasks: a level a day
	-- points for one action, and the most points a day from it
	points = {
		harvest = { 5, 500 },
		plant = { 1, 100 },
		perfect = { 3, 150 },
		sell = { 10, 100 },
		hatch = { 20, 200 },
		fight = { 25, 300 }, -- a finished fight: a player, an Arena bot or a Guardian
		daily = { 100, 300 }, -- a claimed daily task
	} :: { [string]: { number } },
	stopSellingDays = 3, -- the pass is not sold in the last days: too little time to enjoy it
	growBoost = 0.25, -- crops planted while a growth boost runs are ready this much faster
	maxBoostSeconds = 24 * 3600,
}

-- PROVISIONAL (D-114): buying a fighter needs the Player Level that opens its egg, as with
-- Harvesters ("nobody skips learning the game"). A fighter in no egg needs Level 1.
function Config.FighterBuyLevel(species: string): number
	local best: number? = nil
	for _, egg in pairs(Config.Eggs) do
		for _, o in ipairs(egg.odds) do
			if o.pet == species and (best == nil or egg.level < best) then
				best = egg.level
			end
		end
	end
	return best or 1
end

-- Stage 13 combat (COMBAT_DESIGN.md sections 3 to 7; pets: PET_CATALOGUE.md section 3).
-- Every number of the fight lives here. Seconds, studs and health points. ALL PLACEHOLDERS (D-066).
-- Server: server/Gameplay/Combat. The server decides every hit; the client only sends presses.
export type CombatClass = {
	id: string,
	hits: { number }, -- damage of the hits before the last (comboLength - 1 of them)
	interval: number, -- seconds between hits of the combo
	swing: number, -- ... of which this is the swing, press to hit; the rest is the follow-through
	reach: number,
	petHealth: number, -- not used yet (no rule says what hurts a pet)
	petCooldownRatio: number?, -- Balanced: its pet's attacks are ready a little sooner
	dodgeCooldown: number?, -- Fast: 2.2 s (the movement system must read this)
	blockBreakHits: number?, -- Heavy: the block breaks one hit later than for others
	thirdHitPull: boolean?, -- Reach: the third hit pulls the target in a little
	fourthName: string,
}
export type CombatPet = { id: string, name: string, role: string, rarity: string, class: string, move: string, attacks: { string }, ultimate: string, color: Color3 }
export type CombatMove = {
	id: string,
	name: string,
	kind: string, -- what it does (server Combat/PetStrikes)
	says: string, -- for the player, at most 8 words
	slot: number, -- 1, 2 or 3: its key
	cooldown: number,
	windup: number,
	[string]: any, -- the numbers of its kind: PetAttacks
}
export type CombatUltimate = {
	id: string,
	name: string,
	kind: string, -- PET_CATALOGUE kind
	damage: number,
	windup: number, -- at least 0.7 s (COMBAT_DESIGN 5.3)
	speed: number, -- studs per second of the sweep
	distance: number,
	lanes: { number }, -- sideways offsets of the things that run forward
	laneHalfWidth: number,
	jumpAvoids: boolean,
	blockRatio: number, -- share of the damage that gets through a block (0: a block stops it)
	knockdown: boolean,
	-- Stage 14: kinds that are not one sweep. `show` = seconds from the end of the wind-up to
	-- the end of the last hit; wind-up + show is never above 2.5 s.
	show: number,
	beats: number?, -- how many hits or spots, `gap` seconds apart
	gap: number?,
	beatDamage: { number }?, -- damage of each beat (together `damage`)
	radius: number?,
	range: number?, -- how far away the aimed spot may be
	avoid: string, -- how to avoid it, for the player
	-- Stage 22 kinds
	lead: number?, -- Swarm: seconds a spot shows before it lands
	gapDegrees: number?, -- Cage: width of the safe gap
	coneDegrees: number?, -- Howl
	safeRadius: number?, -- Eclipse: the spot of light
	safeDistance: number?,
	-- Legendary and Mythic (server Combat/Surprises): what is special about it, for the player
	surprise: string?,
	staySeconds: number?, -- Age of Ice: how long the wall stands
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
	-- a hit between two players: both stay in the fighting area this long (user, 2026-12-24; server Combat/HitTimer)
	timer = { seconds = 15, marginStuds = 1 },

	-- The combo (D-105, from the user's video): two overhand punches, three kicks, then the ending.
	-- "fourth" in the names below is that last hit. Each class lists the damage of the hits before it.
	comboLength = 6,
	firstHitWindup = 0.14, -- the first hit lands this long after pressing
	fourthDamage = 12,
	fourthKnockback = 18, -- studs a Full Bloom last hit (or one that wins the fight) sends the target back
	fourthUp = 45, -- ... and its upward speed (about 5 studs high)
	petHitDamage = 3, -- the Battle Pet's light hit on each fourth hit
	slam = { damage = 12, windup = 0.45, recovery = 0.3, missRecovery = 0.6 },
	-- The other endings of the combo (D-100). up / rise: how the body flies; recovery: the attacker waits.
	-- uppercut: the fourth hit with Jump held (action "strikeUp"). maxHeight keeps the rise under what
	-- the movement check allows; airMaxHeight is for a target that was already in the air.
	uppercut = { damage = 10, rise = 14, downSeconds = 1.1, recovery = 0.2, maxHeight = 20, airMaxHeight = 14 },
	-- meteor: a strike in the air at somebody your own uppercut sent up. Once per rise.
	meteor = { damage = 8, windup = 0.15, recovery = 0.3, fallSpeed = 90, graceSeconds = 0.2 },
	-- downslam: the fourth hit while in the air. Breaks a block like a Slam.
	downslam = { damage = 12, windup = 0.3, recovery = 0.3, missRecovery = 0.6, bounceUp = 14 },
	-- Full Bloom: the last press arrives this long after the hit before it started. Later than anybody
	-- gets by holding or mashing. hold: that hit holds the target long enough for a good press to land.
	bloom = { from = 0.42, to = 0.62, damage = 3, knockback = 1.4, bond = 0.1, windup = 0.15, hold = 0.85 },
	-- wall: a launched body meets a wall. bodyStuds: its middle stops this far from the wall.
	wall = { damage = 4, helplessSeconds = 0.4, bodyStuds = 1.2, rebound = 3 },
	-- lunge: the attacker's device carries them toward the target (the server only allows it).
	lunge = { studs = 5, stopAt = 4 },
	-- D-127: every dash forward ends in this punch by itself; it lands as the dash ends.
	-- A miss leaves only a short opening, so a dash stays a good way to get about.
	dashStrike = { damage = 10, windup = 0.2, recovery = 0.45, missRecovery = 0.25 },
	comboResetSeconds = 0.9, -- a longer pause starts the combo again at the first hit
	-- airBall: the last hit standing (D-104). Both palms push and a ball of air flies out: it reaches
	-- `reach` studs further than a punch, and stuns on their feet. radius: how far beside the line it
	-- still hits beyond punch reach. speed, size, bloomSize (studs), lead (leaves the hands this long
	-- before the hit lands): also used for the looks.
	airBall = { reach = 6, radius = 3.5, stunSeconds = 0.8, pushStuds = 5, speed = 70, size = 1.8, bloomSize = 3, lead = 0.08 },
	finisherRecovery = 0.85, -- the attacker cannot act this long after a last hit: the next one lands after its stun is over
	whiffRecovery = 0.12, -- a hit at nobody before the last: this little wait, and the combo goes on
	missRecovery = 0.4, -- the opening after any other attack that hits nothing
	hitStunSeconds = 0.35, -- a normal hit stops the target at least this long (and cancels its attack)
	comboHold = 0.1, -- a combo hit holds the target until the next one can land, and this much longer
	getUpSeconds = 1, -- a knocked-down player gets up by themselves
	hitDowned = false, -- a player lying down cannot be hit

	block = {
		damageRatio = 0.3,
		breakHits = 8, -- normal hits: the block breaks on this one, so one full combo never does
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
		maxHelplessSeconds = 3.3, -- one whole combo with its stun (D-107, the user's choice; it was 2)
		helplessGapSeconds = 0.4, -- free for less than this still counts as "in a row"
		comboDamageCap = 50,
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
	-- speedPerStud, upSpeed: pushes without a launch (Ram, Lash, Ash Step). A launch flies airShare of its
	-- studs and skids the rest in about skidSeconds.
	knockback = { speedPerStud = 4, upSpeed = 25, airShare = 0.85, skidSeconds = 0.3 },

	-- The ultimate (key 4) comes at once when the Bond bar is full. While it runs its owner takes a little less;
	-- the bar empties after a while without a fight, and the attacks rest this long after it.
	moonbond = { damageTakenRatio = 0.85, emptyAfterSeconds = 30, petRestSeconds = 3 },
	-- How the Bond bar fills (1 = full). Never faster for Robux, level or rarity.
	-- petAttack: a pet's attack that lands (or is well timed), once per use, for key 1, 2 and 3.
	bond = { fourthHit = 0.2, perfectGuard = 0.15, stopThief = 0.25, petAttack = { 0.04, 0.06, 0.08 }, perDamageTaken = 0.003 },
	rarityBonus = { Common = 0, Uncommon = 0.02, Rare = 0.04, Epic = 0.06, Legendary = 0.08, Mythic = 0.10 },
	-- What an ultimate takes in all, the rarity bonus already in it (user, 2026-12-25, D-150). A player has about 100.
	ultimateDamage = { Common = 25, Uncommon = 27, Rare = 29, Epic = 32, Legendary = 35, Mythic = 38 },
	-- The cutscene of a rare ultimate (D-149): so many seconds everybody in this fight stands still, nobody can be
	-- hit, and everybody sees it. Then its normal warning begins, so there is always time to dodge or block.
	scenes = { Epic = 1.3, Legendary = 1.9, Mythic = 2.5 },
	sceneReach = 60, -- studs

	classOrder = { "Balanced", "Fast", "Heavy", "Reach" },
	classes = {
		Balanced = { id = "Balanced", hits = { 4, 4, 4, 5, 5 }, interval = 0.3, swing = 0.12, reach = 8, petHealth = 90, petCooldownRatio = 0.9, fourthName = "ball of air" },
		Fast = { id = "Fast", hits = { 3, 3, 4, 4, 4 }, interval = 0.27, swing = 0.1, reach = 8, petHealth = 70, dodgeCooldown = 2.2, fourthName = "ball of air" },
		Heavy = { id = "Heavy", hits = { 5, 5, 5, 5, 5 }, interval = 0.34, swing = 0.14, reach = 8, petHealth = 120, blockBreakHits = 9, fourthName = "ball of air" },
		Reach = { id = "Reach", hits = { 4, 4, 4, 4, 4 }, interval = 0.32, swing = 0.13, reach = 10, petHealth = 80, thirdHitPull = true, fourthName = "ball of air" },
	} :: { [string]: CombatClass },
	-- The two test fighters of Stage 13 (picked at the yard's fighter stand, never saved or owned).
	-- Fighters the test yard's stand offers one by one; the "Try another pet" stand shows all.
	petOrder = { "GravelHound", "AshCrow" },
	allPets = {} :: { string }, -- every Guardian and Raider in catalogue (egg) order, filled below
	pets = {} :: { [string]: CombatPet }, -- filled below from Config.Pets
	levelBonus = 0.01, -- per pet level above 1, in raids, chases and the Wilds (COMBAT_DESIGN 5)
	maxBonus = 0.20, -- rarity and level together
	petMoves = PetAttacks.list :: { [string]: CombatMove }, -- every attack by its id
	ultimates = {
		-- Pack: three run in side by side. Avoid: jump, or stand between two.
		PackOfStone = { id = "PackOfStone", name = "Pack of Stone", kind = "Pack", damage = 25, windup = 0.8, speed = 50, distance = 40, lanes = { -7, 0, 7 }, laneHalfWidth = 2, jumpAvoids = true, blockRatio = 0.3, knockdown = true, show = 0.8, avoid = "Jump over them" },
		-- Wave: a wide wall sweeps forward. Avoid: block it.
		MurderOfCrows = { id = "MurderOfCrows", name = "Murder of Crows", kind = "Wave", damage = 25, windup = 0.9, speed = 45, distance = 36, lanes = { 0 }, laneHalfWidth = 15, jumpAvoids = false, blockRatio = 0, knockdown = true, show = 0.8, avoid = "Block it" },
		RapidsRush = { id = "RapidsRush", name = "Rapids Rush", kind = "Wave", damage = 25, windup = 0.9, speed = 45, distance = 36, lanes = { 0 }, laneHalfWidth = 15, jumpAvoids = false, blockRatio = 0, knockdown = true, show = 0.8, avoid = "Block it" },
		-- Charge: one big thing runs straight through and cannot turn.
		CopperAvalanche = { id = "CopperAvalanche", name = "Copper Avalanche", kind = "Charge", damage = 25, windup = 0.8, speed = 60, distance = 48, lanes = { 0 }, laneHalfWidth = 4, jumpAvoids = false, blockRatio = 0.3, knockdown = true, show = 0.8, avoid = "Dodge sideways" },
		BriarCharge = { id = "BriarCharge", name = "Briar Charge", kind = "Charge", damage = 25, windup = 0.8, speed = 60, distance = 48, lanes = { 0 }, laneHalfWidth = 4, jumpAvoids = false, blockRatio = 0.3, knockdown = true, show = 0.8, avoid = "Dodge sideways" },
		-- Line: the ground bursts in a long, thin line.
		Moonspear = { id = "Moonspear", name = "Moonspear", kind = "Line", damage = 25, windup = 0.9, speed = 120, distance = 54, lanes = { 0 }, laneHalfWidth = 2.5, jumpAvoids = false, blockRatio = 0.3, knockdown = true, show = 0.45, avoid = "Step sideways" },
		-- Passes: it runs through you three times, back and forth. Guard each one.
		CinderDash = { id = "CinderDash", name = "Cinder Dash", kind = "Passes", damage = 25, windup = 0.7, speed = 70, distance = 34, lanes = { 0 }, laneHalfWidth = 5, jumpAvoids = false, blockRatio = 0, knockdown = false, show = 1.7, beats = 3, gap = 0.6, beatDamage = { 8, 8, 9 }, avoid = "Block all three" },
		-- Rebound: a ball bounces off three times, each time at another angle.
		BreakerRoll = { id = "BreakerRoll", name = "Breaker Roll", kind = "Rebound", damage = 25, windup = 0.7, speed = 65, distance = 34, lanes = { 0 }, laneHalfWidth = 4, jumpAvoids = false, blockRatio = 0.3, knockdown = false, show = 1.7, beats = 3, gap = 0.6, beatDamage = { 8, 8, 9 }, avoid = "Step aside each time it comes back" },
		-- Copies: four run at you from four sides. Only the one with footprints is real.
		NineShadows = { id = "NineShadows", name = "Nine Shadows", kind = "Copies", damage = 25, windup = 1, speed = 50, distance = 30, lanes = { 0 }, laneHalfWidth = 2.5, jumpAvoids = false, blockRatio = 0.3, knockdown = true, show = 0.6, beats = 4, range = 34, avoid = "Dodge the one with footprints" },
		-- Crash: leaps and lands in a marked circle.
		Timberfall = { id = "Timberfall", name = "Timberfall", kind = "Crash", damage = 25, windup = 1.1, speed = 0, distance = 0, lanes = {}, laneHalfWidth = 0, jumpAvoids = false, blockRatio = 0.3, knockdown = true, show = 0.1, radius = 10, range = 34, avoid = "Leave the circle" },
		-- Dive: a shadow follows you, stops, then it strikes from above.
		SilentDive = { id = "SilentDive", name = "Silent Dive", kind = "Dive", damage = 25, windup = 1.3, speed = 0, distance = 0, lanes = {}, laneHalfWidth = 0, jumpAvoids = false, blockRatio = 0.3, knockdown = true, show = 0.1, gap = 0.45, radius = 7, range = 40, avoid = "Dodge when the shadow stops" },
		SkybreakerDive = { id = "SkybreakerDive", name = "Skybreaker Dive", kind = "Dive", damage = 25, windup = 1.3, speed = 0, distance = 0, lanes = {}, laneHalfWidth = 0, jumpAvoids = false, blockRatio = 0.3, knockdown = true, show = 0.1, gap = 0.45, radius = 7, range = 40, avoid = "Dodge when the shadow stops" },
		-- Rain: spots fall where you stand, one after the other.
		ThousandQuills = { id = "ThousandQuills", name = "Thousand Quills", kind = "Rain", damage = 25, windup = 0.7, speed = 0, distance = 0, lanes = {}, laneHalfWidth = 0, jumpAvoids = false, blockRatio = 0.3, knockdown = false, show = 1.6, beats = 5, gap = 0.4, beatDamage = { 5, 5, 5, 5, 5 }, radius = 5, range = 40, avoid = "Keep moving" },
		-- Ring: a ring spreads along the ground.
		TidalPincers = { id = "TidalPincers", name = "Tidal Pincers", kind = "Ring", damage = 25, windup = 0.8, speed = 32, distance = 26, lanes = {}, laneHalfWidth = 0, jumpAvoids = true, blockRatio = 0.3, knockdown = true, show = 0.85, avoid = "Jump over the ring" },
		-- Quake: the ground shakes three times.
		Rootquake = { id = "Rootquake", name = "Rootquake", kind = "Quake", damage = 25, windup = 0.8, speed = 0, distance = 0, lanes = {}, laneHalfWidth = 0, jumpAvoids = true, blockRatio = 0.3, knockdown = false, show = 1.5, beats = 3, gap = 0.7, beatDamage = { 8, 8, 9 }, radius = 24, avoid = "Jump on each shake" },
		-- Pull: a whirl drags you in, then bursts.
		VinewhipCoil = { id = "VinewhipCoil", name = "Vinewhip Coil", kind = "Pull", damage = 25, windup = 1.3, speed = 0, distance = 0, lanes = {}, laneHalfWidth = 0, jumpAvoids = false, blockRatio = 0.3, knockdown = true, show = 0.1, radius = 8, range = 30, avoid = "Dodge out before the burst" },
		Undertow = { id = "Undertow", name = "Undertow", kind = "Pull", damage = 25, windup = 1.3, speed = 0, distance = 0, lanes = {}, laneHalfWidth = 0, jumpAvoids = false, blockRatio = 0.3, knockdown = true, show = 0.1, radius = 8, range = 30, avoid = "Dodge out before the burst" },
		-- Flurry: five fast slashes, then a big one. Block the first and it ends.
		ThicketFlurry = { id = "ThicketFlurry", name = "Thicket Flurry", kind = "Flurry", damage = 25, windup = 0.7, speed = 0, distance = 0, lanes = {}, laneHalfWidth = 0, jumpAvoids = false, blockRatio = 0, knockdown = true, show = 1.2, beats = 6, gap = 0.2, beatDamage = { 2, 2, 2, 2, 2, 15 }, range = 12, avoid = "Block the first slash" },
	} :: { [string]: CombatUltimate },
	jumpClearStuds = 3, -- feet this far above the ground count as "jumped over it"
	markBonus = 5, -- Stage 22: Mark adds this to the next last hit of the combo

	-- The chase (COMBAT_DESIGN 6.3 to 6.5).
	chase = {
		dropDamage = 30, -- damage since picking the crop up that makes the thief drop it
		chaserSeconds = 10, -- someone who hit a thief can be hit for this long
		retaliateSeconds = 10, -- someone who hit YOU can be hit back by you for this long (0: off)
		carrierDodgeCooldown = 4, -- for the movement system (it refuses the carrier's dodge today)
	},
	-- Requests from one player: a small bucket, so holding or mashing a button never floods the server.
	rate = { perSecond = 12, burst = 8, bufferSeconds = 0.35, pickSeconds = 0.4 },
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
		-- (user, 2026-12-24: at the end of the plaza's east way; the cross road passes it on both sides)
		fixed = { x = 299, z = 0, sizeX = 90, sizeZ = 90, entrance = "W" } :: { x: number, z: number, sizeX: number, sizeZ: number, entrance: string }?,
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
		hintSeconds = 4, -- a dummy with several hints shows each one this long
		bounceStuds = 1.2, -- the small bounce where a launched dummy lands
		rootLies = true, -- a fallen dummy's Root lies down (so it also works without any animation)
		list = {
			{ id = "Stand", name = "Straw Dummy", hint = "Hit me: 6 hits", hints = { "Hit me 6 times: AIR BALL!", "Hit 6 with Jump held: UP!", "I am up? Jump and hit!", "Hit 6 in the air: CRASH!", "Wait for the glint, then hit!" } },
			{ id = "Block", name = "Blocking Dummy", hint = "I block. Jump and hit!" },
			{ id = "Swing", name = "Swinging Dummy", hint = "I swing slowly" },
		} :: { { id: string, name: string, hint: string, hints: { string }? } },
		swing = { everySeconds = 3, windup = 0.9, strikeDamage = 6, slamDamage = 10, reach = 9, pattern = { "strike", "slam" } },
	},
}

-- Stage 22: the ultimates of the last eight eggs. Each copies the numbers of one model per kind
-- (so every kind keeps the same timing, damage and way out) with its own id and name. Six kinds
-- are new here: Swarm, Cage, Beam, Howl, Eruption, Eclipse (PET_CATALOGUE.md section 3).
-- PROVISIONAL numbers. The Legendary and Mythic ones change below the list.
do
	local U = Config.Combat.ultimates
	local function base(kind: string, extra: { [string]: any }): CombatUltimate
		local t: { [string]: any } = { kind = kind, damage = 25, speed = 0, distance = 0, lanes = {}, laneHalfWidth = 0, jumpAvoids = false, blockRatio = 0.3, knockdown = true }
		for k, v in pairs(extra) do
			t[k] = v
		end
		return t :: any
	end
	local model: { [string]: CombatUltimate } = {
		Pack = U.PackOfStone, Wave = U.MurderOfCrows, Charge = U.CopperAvalanche, Line = U.Moonspear,
		Passes = U.CinderDash, Rebound = U.BreakerRoll, Copies = U.NineShadows, Crash = U.Timberfall,
		Dive = U.SilentDive, Rain = U.ThousandQuills, Ring = U.TidalPincers, Quake = U.Rootquake,
		Pull = U.Undertow, Flurry = U.ThicketFlurry,
		-- Swarm: small ones hunt you; each spot shows only `lead` s before it lands.
		Swarm = base("Swarm", { windup = 0.8, knockdown = false, show = 1.4, beats = 5, gap = 0.3, lead = 0.35, beatDamage = { 5, 5, 5, 5, 5 }, radius = 4, range = 40, avoid = "Dodge at the last moment" }),
		-- Cage: lights ring you, then burst. One gap in the ring is safe.
		Cage = base("Cage", { windup = 1.2, show = 0.6, radius = 9, gapDegrees = 50, range = 34, avoid = "Escape through the gap" }),
		-- Beam: a long, slow beam along the ground.
		Beam = base("Beam", { windup = 0.9, speed = 50, distance = 42, lanes = { 0 }, laneHalfWidth = 2.5, show = 0.9, avoid = "Get out of its line" }),
		-- Howl: a cone of sound in front.
		Howl = base("Howl", { windup = 0.9, show = 0.4, radius = 24, coneDegrees = 45, avoid = "Get to its side or behind it" }),
		-- Eruption: three cracks, then fire. Between the cracks is safe.
		Eruption = base("Eruption", { windup = 1, speed = 90, distance = 40, lanes = { -7, 0, 7 }, laneHalfWidth = 2, show = 0.5, avoid = "Stand between the cracks" }),
		-- Eclipse: all dark around it except one spot of light.
		Eclipse = base("Eclipse", { windup = 1.4, show = 0.5, radius = 30, safeRadius = 6, safeDistance = 12, avoid = "Reach the light" }),
	}
	local function ult(id: string, name: string, kind: string)
		local t = table.clone(model[kind] :: any)
		t.id, t.name = id, name
		U[id] = t
	end
	for _, row in ipairs({
		{ "HailstonePack", "Hailstone Pack", "Pack"},
		{ "WhirlwindPull", "Whirlwind Pull", "Pull"},
		{ "Cloudstampede", "Cloudstampede", "Rebound"},
		{ "ChainLightningClaws", "Chain Lightning Claws", "Flurry"},
		{ "ThunderCharge", "Thunder Charge", "Charge"},
		{ "SpiritHunt", "Spirit Hunt", "Passes"},
		{ "WinterHowl", "Winter Howl", "Howl"},
		{ "IceshelfBreak", "Iceshelf Break", "Quake"},
		{ "BlizzardCopies", "Blizzard Copies", "Copies"},
		{ "WhiteSilence", "White Silence", "Dive"},
		{ "AgeOfIce", "Age of Ice", "Line"},
		{ "WildfireChase", "Wildfire Chase", "Swarm"},
		{ "MoltenRoll", "Molten Roll", "Rebound"},
		{ "RedStampede", "Red Stampede", "Eruption"},
		{ "SmokeAndClaw", "Smoke and Claw", "Swarm"},
		{ "KingsBlaze", "King's Blaze", "Howl"},
		{ "EchoStorm", "Echo Storm", "Howl"},
		{ "AntlerFall", "Antler Fall", "Rain"},
		{ "BlackFeatherRain", "Black Feather Rain", "Rain"},
		{ "SpiresBelow", "Spires Below", "Line"},
		{ "MidnightWeb", "Midnight Web", "Cage"},
		{ "RideOfShadows", "Ride of Shadows", "Wave"},
		{ "PrismBeam", "Prism Beam", "Beam"},
		{ "GeodeBurst", "Geode Burst", "Ring"},
		{ "ShardStorm", "Shard Storm", "Eruption"},
		{ "HallOfMirrors", "Hall of Mirrors", "Copies"},
		{ "DiamondCoil", "Diamond Coil", "Cage"},
		{ "Sandstorm", "Sandstorm", "Swarm"},
		{ "TempleDrums", "Temple Drums", "Quake"},
		{ "JawsOfTheDeep", "Jaws of the Deep", "Crash"},
		{ "DesertSting", "Desert Sting", "Eruption"},
		{ "RiddleOfLight", "Riddle of Light", "Beam"},
		{ "SolarFlurry", "Solar Flurry", "Flurry"},
		{ "RingOfFire", "Ring of Fire", "Ring"},
		{ "Blackout", "Blackout", "Eclipse"},
		{ "FirstLight", "First Light", "Eclipse"},
		{ "TotalEclipse", "Total Eclipse", "Eclipse"},
		{ "MoonlitPack", "Moonlit Pack", "Pack"},
		{ "MoonfallKick", "Moonfall Kick", "Crash"},
		{ "CrescentSweep", "Crescent Sweep", "Beam"},
		{ "LunarPasses", "Lunar Passes", "Passes"},
		{ "ConstellationCage", "Constellation Cage", "Cage"},
	}) do
		ult(row[1], row[2], row[3])
	end
	-- The twelve surprises (PET_CATALOGUE.md section 3; the server's Combat/Surprises runs them). The same 25
	-- damage in all, a warning for the whole wind-up, over within 2.5 s. PROVISIONAL numbers.
	for id, change in pairs({
		SpiritHunt = { gap = 0.64, lead = 0.4, laneHalfWidth = 3.5, show = 1.77, avoid = "Dodge or block the one that glows", surprise = "Three spirits. Only the one that glows is real" },
		AgeOfIce = { staySeconds = 3, avoid = "Step sideways", surprise = "The ice stays 3 s as a wall to hide behind" },
		RideOfShadows = { speed = 54, gap = 0.12, beatDamage = { 12, 13 }, show = 1.46, avoid = "Keep blocking: it comes back", surprise = "The wave comes back once" },
		RiddleOfLight = { windup = 1.3, speed = 40, lead = 0.35, show = 1.06, avoid = "Don't hit her. Step out of the slow beam", surprise = "Hit her while she waits and the beam answers at once" },
		TotalEclipse = { windup = 1.5, show = 0.3, avoid = "Reach the light that does not flicker", surprise = "Two lights. The one that flickers is false" },
		ConstellationCage = { gap = 0.25, show = 1.1, avoid = "Step where the first star fell", surprise = "Five stars fall in the order they lit up" },
		ThunderCharge = { gap = 0.35, radius = 7, show = 1.2, avoid = "Dodge sideways, away from its end", surprise = "Lightning strikes where the charge ends" },
		KingsBlaze = { gap = 0.7, show = 0.8, avoid = "Get to its side", surprise = "It roars twice: in front, then behind" },
		DiamondCoil = { windup = 1.6, show = 0.3, avoid = "Go to the sparkle: the gap moves there", surprise = "The gap in the ring moves once" },
		DesertSting = { gap = 0.75, show = 1.2, avoid = "Stand between the cracks, then swap", surprise = "The cracks open twice and the safe places swap" },
		FirstLight = { windup = 1.9, show = 0.3, avoid = "Follow the light", surprise = "The safe light crosses the floor" },
		LunarPasses = { lead = 0.45, radius = 7, show = 1.7, avoid = "Block two, then dodge the shadow", surprise = "The last pass comes from above" },
	}) do
		for key, value in pairs(change) do
			(U[id] :: any)[key] = value
		end
	end
end

-- The fighting pets, taken from Config.Pets, so a pet's class, move and ultimate stand in one place.
for _, eggId in ipairs(Config.EggOrder) do
	for _, o in ipairs(Config.Eggs[eggId].odds) do
		local def = Config.Pets[o.pet]
		if def.class and def.move and def.ultimate then
			Config.Combat.pets[def.id] = { id = def.id, name = def.name, role = def.role, rarity = def.rarity, class = def.class, move = def.move, attacks = PetAttacks.of[def.id], ultimate = def.ultimate, color = def.color }
			table.insert(Config.Combat.allPets, def.id)
		end
	end
end
-- The rarer the pet, the harder its ultimate hits (Combat.ultimateDamage). The numbers in `ultimates` say how the
-- 25 of a Common one is shared over its beats; here they become the real ones.
for _, pet in Config.Combat.pets do
	local u = Config.Combat.ultimates[pet.ultimate] :: any
	local k = Config.Combat.ultimateDamage[pet.rarity] / (1 + Config.Combat.rarityBonus[pet.rarity]) / 25
	u.damage *= k
	if u.beatDamage then
		local beats = {}
		for i, damage in u.beatDamage do
			beats[i] = damage * k
		end
		u.beatDamage = beats
	end
end

function Config.GetCrop(id: any): CropDef?
	if type(id) ~= "string" then
		return nil
	end
	return Config.Crops[id]
end

-- How many units one seed gives in all, before boosts.
function Config.PlantUnits(crop: CropDef): number
	return (crop.picks or 1) * crop.harvestQuantity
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

-- D-111: an egg's odds at this dice luck, as fractions that add up to 1 (in catalogue order).
-- Every pet above the egg's lowest rarity gets luck times its chance; the pets of the lowest
-- rarity keep at least Config.FightLuck.lowestFloor of their normal share.
function Config.EggOddsWithLuck(egg: EggDef, luck: number): { { pet: string, chance: number } }
	local rank = {}
	for i, r in ipairs(Config.PetRarities) do
		rank[r.id] = i
	end
	local function rankOf(pet: string): number
		local def = Config.Pets[pet]
		return def and rank[def.rarity] or 1
	end
	local lowest = math.huge
	for _, o in ipairs(egg.odds) do
		lowest = math.min(lowest, rankOf(o.pet))
	end
	local a, b = 0, 0
	for _, o in ipairs(egg.odds) do
		if rankOf(o.pet) <= lowest then
			a += o.weight
		else
			b += o.weight
		end
	end
	local k = math.max(1, luck)
	local f = Config.FightLuck.lowestFloor
	if a > 0 and b > 0 and a / (a + b * k) < f * a / (a + b) then
		k = math.max(1, ((a + b) / f - a) / b)
	end
	local total = a + b * (if b > 0 then k else 1)
	local out = {}
	for _, o in ipairs(egg.odds) do
		local w = if rankOf(o.pet) <= lowest then o.weight else o.weight * k
		table.insert(out, { pet = o.pet, chance = w / total })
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

-- Stage 22 (SUCCESS_PLAN B6, "What each Player Level opens"): what the Level panel shows. The
-- real gates are the crop, egg, Harvester, expansion and steal levels themselves; this list
-- only names them. `soon` = comes in an update (Animal Farm, D-079), shown but never opened.
export type LevelUnlock = { level: number, picture: string, text: string, soon: boolean? }
Config.LevelUnlocks = {} :: { LevelUnlock }
do
	local list = Config.LevelUnlocks
	local function add(level: number, picture: string, text: string, soon: boolean?)
		table.insert(list, { level = level, picture = picture, text = text, soon = soon })
	end
	for _, id in ipairs(Config.CropOrder) do
		local c = Config.Crops[id]
		if c.level > 1 then
			add(c.level, "🌱", c.displayName .. " seeds" .. (if c.nightOnly then " (ripens in Glow Time)" else ""))
		end
	end
	for _, id in ipairs(Config.EggOrder) do
		local e = Config.Eggs[id]
		if e.level > 1 then
			add(e.level, "🥚", e.name)
		end
	end
	for rarity, price in pairs(Config.HarvesterPrices) do
		add(price.level, "🧺", rarity .. " Harvesters")
	end
	for _, level in ipairs(Config.TraitCards.milestones) do
		add(level, "🃏", "Pick a trait card")
	end
	for _, t in ipairs(Config.Expansion) do
		add(t.level, "🧱", string.format("%s (%d Coins)", t.name, t.coins))
	end
	for i = 2, #Config.Punches.tiers do
		local level = (i - 1) * Config.FightLuck.perLevels
		add(level, "👊", string.format("%s: egg luck up to x%.1f", Config.Punches.tiers[i].name, Config.MaxLuck(level)))
	end
	add(Config.Steal.minLevel, "🏃", "Stealing ripe crops (and being stolen from)")
	add(Config.FreeFighter.level, "🐕", "One free fighting pet")
	add(25, "🐄", "Animal Farm (coming in an update)", true)
	table.sort(list, function(a, b)
		if a.level ~= b.level then
			return a.level < b.level
		end
		return a.text < b.text
	end)
end

return Config
