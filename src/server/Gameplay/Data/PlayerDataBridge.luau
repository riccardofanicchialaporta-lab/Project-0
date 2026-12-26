--!strict
-- The ONLY place gameplay reads/writes player data. Stage 2 (D-068): storage, session
-- locking, schema versions and migrations live in ProfileStore; this bridge gives gameplay
-- its sections (farming, economy, progression, pets) cleaned by the normalizers below.
local RunService = game:GetService("RunService")

local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Cosmetics = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Cosmetics)
local FarmLand = require(game:GetService("ReplicatedStorage").Shared.Gameplay.FarmLand)
local Clock = require(Gameplay.Data.Clock)
local ProfileStore = require(Gameplay.Data.ProfileStore)

-- nightRoll / weatherRoll: the night or weather window whose extra mutation roll this crop
-- already had (Stage 9B), so it gets at most one each. fav: a Worker loves this crop.
-- D-152: a plant that stays (Config fruits) bears several fruits. The one that is ripe first is described by
-- the tile's own fields (readyAt, size, mutation ...), the others stand in `more`. left: fruits this plant
-- still gives, the ones on it included. born / adultAt: when the plant went in and when it is full-grown.
export type Fruit = {
	slot: number,
	plantedAt: number,
	readyAt: number,
	size: string,
	mutation: string,
	nightRoll: number?,
	weatherRoll: number?,
	moonRoll: number?,
	retried: boolean?,
}
export type Tile = {
	slot: number?,
	left: number?,
	born: number?,
	adultAt: number?,
	more: { Fruit }?,
	crop: string,
	plantedAt: number,
	readyAt: number,
	size: string,
	mutation: string,
	nightRoll: number?,
	weatherRoll: number?,
	moonRoll: number?, -- Stage 24B: the Harvest Moon (its start time) whose roll this crop had
	retried: boolean?, -- Glowcap Opossum gave it its second try
	fav: boolean?,
	x: number?, -- D-130: where it stands on the farm (FarmLand); nil: the usual place of its number
	z: number?,
}
export type FarmingData = {
	version: number,
	landVersion: number, -- D-130: 2 = expansionTier counts the new fields
	starterSeedsGranted: boolean,
	seeds: { [string]: number },
	expansionTier: number,
	lastSeenAt: number,
	tiles: { [string]: Tile },
	plantSeed: string, -- the seed held last
	recentSeeds: { string }, -- D-137: the seed bar, at most 5 crops in their places
	shopWindow: number, -- Seed Shop stock window the counts below belong to
	shopBought: { [string]: number }, -- seeds bought in that window, per crop
	roles: { [string]: string }, -- Stage 11: userId -> "Visitor" | "Helper" | "Manager"
	specials: { [string]: number }, -- pet species -> when its special power was last used (Unix time, or which Glow Time)
}
export type Stack = { crop: string, size: string, mutation: string, count: number, favorite: boolean }
export type EconomyData = { version: number, coins: number, inventory: { [string]: Stack } }
export type ProgressionData = {
	version: number,
	level: number,
	xp: number,
	rewardsGrantedThrough: number,
	welcomeBoost: { granted: boolean, remaining: number },
	-- Stage 22: trait cards. traits: id -> rank (1-3). traitPicks: milestone levels already
	-- chosen. traitOffer: the three cards the server dealt for the next open milestone (saved, so
	-- rejoining never deals new ones). traitResets: resets used (the first is free).
	traits: { [string]: number },
	traitPicks: { number },
	traitOffer: { level: number, choices: { string } }?,
	traitResets: number,
}
-- choice: the permanent Level 15 choice (1-3), 0 = not chosen (Stage 10)
-- variant: a Config.PetVariants id ("Normal" = none), huge: the bigger size (D-111, save v10)
export type Pet = { species: string, level: number, locked: boolean, obtainedAt: number, choice: number, variant: string, huge: boolean }
export type PetsData = {
	version: number,
	nextId: number, -- pet ids are "1", "2", ... and are never reused
	owned: { [string]: Pet },
	equipped: { string }, -- the pets on the farm: ids, at most Bridge.PetSlots(profile), no repeats, no Raiders
	-- extra farm places the player owns beyond Config.PetSlots (0 or 1: the Robux slot, D-073).
	-- Only the server grants it (Stage 24 purchase); never set from a client request.
	extraSlots: number,
	battle: string, -- the one pet that goes with the player (a Guardian or Raider), "" = none; never in `equipped`
	freeFighter: boolean, -- the free Level 5 fighter was given (once, ever)
	luck: number, -- D-123: the Fight Luck bar, 0 to Config.FightLuck.full
	-- pets of a species this server version doesn't know (added by a newer update): kept
	-- untouched and saved back, so hopping to an older server never deletes them
	unknown: { [string]: any },
}
-- Stage 9A. step: index into Config.TutorialSteps (0 = not started). Every gift is a flag
-- set by the server in the same step as the gift, so rejoining can never repeat one.
export type TutorialData = {
	version: number,
	step: number,
	done: boolean,
	ripeGiven: boolean,
	traderPaid: boolean,
	giftGiven: boolean,
	fastPlants: number,
	harvests: number,
	farmDone: boolean, -- part 1 is over (done or skipped)
	eggGift: boolean, -- the Coins for the first egg were given
	rivalCrop: boolean, -- the rival's crop was carried home: it is theirs, also after a skip
	rivalPaid: boolean, -- ... and it is in the bag
}
-- lessons: Glim's later lessons this player has seen (Config.Lessons ids), so each shows once.
export type SettingsData = {
	version: number,
	easyPull: boolean,
	lowEffects: boolean,
	seenReveal: boolean,
	duelOffers: boolean,
	-- Stage 24A (D-113): missing in older saves, so cleaning fills in the defaults (no migration)
	farmInvites: boolean,
	keyGuide: boolean,
	cameraShake: boolean,
	reduceFlashing: boolean,
	largeText: boolean,
	soundVolume: number,
	musicVolume: number,
	lessons: { [string]: boolean },
}
-- Stage 9C. Days are UTC day numbers (Clock.Now() // 86400). Every claim is a flag set in the
-- same step as the reward, and a profile is only open on one server at a time (session lock),
-- so nothing can be claimed twice, not even on two servers.
export type SocialData = {
	version: number,
	daily: { lastDay: number, streak: number },
	tasks: { day: number, list: { string }, progress: { [string]: number }, claimed: { [string]: boolean } },
	guide: { crops: { [string]: boolean }, pets: { [string]: boolean }, claimed: { [string]: boolean } },
	stats: { coinsEarned: number, bestCrop: number, recovered: number, stolen: number },
	perks: { day: number, used: { [string]: boolean } }, -- Level 15 once-a-day perks
	duels: { day: number, wins: number }, -- Stage 15: prizes for won raid duels today
	arena: { day: number, paid: number, wins: number, luckDay: number, lucky: number, botDay: number, bots: number, botRanks: { number }, botEggs: { number } }, -- (D-127: bots beaten today for full XP) Stage 17: matches that gave a prize today, lifetime wins; D-123: 1v1s that gave Egg Luck today
}
-- Stage 24B (D-114). codes: used codes (upper case) -> true. receipts: PurchaseId -> Unix time
-- granted (a receipt seen again is never granted twice). fighters: species bought with Robux
-- (one of each). credits: product key -> paid picks still to choose (the receipt came but the
-- chosen pet was lost or no longer possible). pending: the pet chosen before the last prompt.
-- slotPass: the fifth-slot pass was seen as owned (pets.extraSlots holds the slot itself).
-- sellAnywhere: the Sell Anywhere pass was seen as owned (only Roblox's own answer sets it, Economy/Shop).
export type StoreData = {
	version: number,
	codes: { [string]: boolean },
	receipts: { [string]: number },
	fighters: { [string]: boolean },
	credits: { [string]: number },
	pending: { key: string, species: string, at: number }?,
	slotPass: boolean,
	sellAnywhere: boolean,
	teleportPass: boolean, -- the Teleport Pass was seen as owned (the same rule)
	shield: number, -- seconds left of a bought Farm Shield; they run only while the player is in the game
}
-- Finish plan part 7. owned: look id -> true (an id this server does not know is kept: it may be paid for).
-- worn: slot -> look id. boost: seconds of faster growth left, they run while the player is here.
export type LooksData = { version: number, owned: { [string]: boolean }, worn: { [string]: string }, boost: number }
-- id: the season these points belong to (0 = none). free, paid: claimed levels ("1", "2", ...) of the free
-- row and of the pass row. today: points got today from each kind of action (day: UTC day number).
export type SeasonData = {
	version: number,
	id: number,
	points: number,
	pass: boolean,
	free: { [string]: boolean },
	paid: { [string]: boolean },
	day: number,
	today: { [string]: number },
}
export type Profile = {
	looks: LooksData,
	season: SeasonData,
	farming: FarmingData,
	economy: EconomyData,
	progression: ProgressionData,
	pets: PetsData,
	tutorial: TutorialData,
	settings: SettingsData,
	social: SocialData,
	store: StoreData,
}

local Bridge = {}

local function int(n: any, lo: number, hi: number, default: number): number
	if type(n) ~= "number" or n ~= n or n == math.huge or n == -math.huge then
		return default
	end
	return math.clamp(math.floor(n), lo, hi)
end

function Bridge.StackKey(crop: string, size: string, mutation: string): string
	return crop .. "|" .. size .. "|" .. mutation
end

-- D-130: a saved farm place, or nil when it is not a sane number.
local function place(v: any): number?
	return if type(v) == "number" and v == v and math.abs(v) <= 200 then v else nil
end

-- Never trust stored data: rebuild clean sections from known fields only.
-- The other fruits of a plant that stays (D-152). A plant saved before that gets all its fruits.
local function normalizeFruits(tile: Tile, t: any, crop: any)
	local most, picks = crop.fruits, crop.picks
	tile.born = int(t.born, 0, 2 ^ 40, tile.plantedAt)
	tile.adultAt = int(t.adultAt, 0, 2 ^ 40, tile.readyAt)
	tile.slot = int(t.slot, 1, most, 1)
	tile.more = {}
	local more = tile.more :: { Fruit }
	if type(t.left) ~= "number" then
		tile.left = picks
		for slot = 2, most do
			local later = tile.readyAt + math.floor(crop.growSeconds * 0.15 * (slot - 1))
			table.insert(more, { slot = slot, plantedAt = tile.plantedAt, readyAt = later, size = "Normal", mutation = "None" })
		end
		return
	end
	tile.left = int(t.left, 1, picks, 1)
	local used = { [tile.slot :: number] = true }
	for _, f in ipairs(if type(t.more) == "table" then t.more else {}) do
		local slot = if type(f) == "table" then int(f.slot, 0, most, 0) else 0
		if slot >= 1 and not used[slot] and #more + 1 < math.min(most, tile.left :: number) then
			used[slot] = true
			local plantedAt = int(f.plantedAt, 0, 2 ^ 40, tile.plantedAt)
			table.insert(more, {
				slot = slot,
				plantedAt = plantedAt,
				readyAt = int(f.readyAt, plantedAt, 2 ^ 40, plantedAt + crop.growSeconds),
				size = Config.GetSize(f.size) and f.size or "Normal",
				mutation = Config.GetMutation(f.mutation) and f.mutation or "None",
				nightRoll = type(f.nightRoll) == "number" and int(f.nightRoll, 0, 2 ^ 40, 0) or nil,
				weatherRoll = type(f.weatherRoll) == "number" and int(f.weatherRoll, 0, 2 ^ 40, 0) or nil,
				moonRoll = type(f.moonRoll) == "number" and int(f.moonRoll, 0, 2 ^ 40, 0) or nil,
				retried = f.retried == true or nil,
			})
		end
	end
end

-- D-154: growing times got shorter. A plant from before never waits longer than a new one would.
local function shorten(f: any, crop: any)
	if not crop.nightOnly then
		local most = math.floor(crop.growSeconds * (if crop.fruits then math.max(crop.regrow or 1, 1.3) else 1))
		f.readyAt = math.min(f.readyAt, f.plantedAt + most)
	end
end

local function normalizeFarming(raw: any): FarmingData
	local d: FarmingData = {
		version = 2,
		landVersion = 2,
		starterSeedsGranted = false,
		seeds = {},
		expansionTier = 0,
		lastSeenAt = 0,
		tiles = {},
		plantSeed = Config.FirstCrop,
		recentSeeds = {},
		shopWindow = 0,
		shopBought = {},
		roles = {},
		specials = {},
	}
	if type(raw) ~= "table" then
		return d
	end
	if type(raw.specials) == "table" then
		for id in pairs(Config.WorkerSpecials) do
			if type(raw.specials[id]) == "number" then
				d.specials[id] = int(raw.specials[id], 0, 2 ^ 40, 0)
			end
		end
	end
	d.plantSeed = Config.GetCrop(raw.plantSeed) and raw.plantSeed or Config.FirstCrop
	for _, id in ipairs(if type(raw.recentSeeds) == "table" then raw.recentSeeds else {}) do
		if #d.recentSeeds < 5 and Config.GetCrop(id) and not table.find(d.recentSeeds, id) then
			table.insert(d.recentSeeds, id)
		end
	end
	d.shopWindow = int(raw.shopWindow, 0, 2 ^ 40, 0)
	if type(raw.roles) == "table" then
		-- Stage 23 (B7): at most 4 Helpers and Managers and 10 Visitors; extra ones are dropped
		local helpers, visitors = 0, 0
		for uid, role in pairs(raw.roles) do
			local id = tonumber(uid)
			if id and id == id and math.abs(id) <= 2 ^ 53 then
				if (role == "Helper" or role == "Manager") and helpers < Config.FarmRoles.maxHelpers then
					d.roles[tostring(math.floor(id))] = role
					helpers += 1
				elseif role == "Visitor" and visitors < Config.FarmRoles.maxVisitors then
					d.roles[tostring(math.floor(id))] = role
					visitors += 1
				end
			end
		end
	end
	if type(raw.shopBought) == "table" then
		for cropId, n in pairs(raw.shopBought) do
			if Config.GetCrop(cropId) then
				d.shopBought[cropId] = int(n, 0, 1000, 0)
			end
		end
	end
	d.starterSeedsGranted = raw.starterSeedsGranted == true
	d.expansionTier = int(raw.expansionTier, 0, #Config.Expansion, 0)
	if raw.landVersion ~= 2 then
		d.expansionTier = Config.OldLand[d.expansionTier] or 0 -- land bought before D-130: never less room
	end
	d.lastSeenAt = int(raw.lastSeenAt, 0, 2 ^ 40, 0)
	if type(raw.seeds) == "table" then
		for cropId, n in pairs(raw.seeds) do
			if Config.GetCrop(cropId) then
				d.seeds[cropId] = int(n, 0, Config.MaxSeeds, 0)
			end
		end
	end
	if type(raw.tiles) == "table" then
		for idx, t in pairs(raw.tiles) do
			local i = tonumber(idx)
			if i and i == math.floor(i) and i >= 1 and i <= #Config.TileLayout and type(t) == "table" then
				local crop = Config.GetCrop(t.crop)
				if crop and type(t.plantedAt) == "number" and t.plantedAt == t.plantedAt then
					local plantedAt = int(t.plantedAt, 0, 2 ^ 40, 0)
					-- v1 tiles (Stage 3) had no readyAt/size/mutation: migrate to defaults
					local readyAt = int(t.readyAt, plantedAt, 2 ^ 40, plantedAt + crop.growSeconds)
					local tile: Tile = {
						crop = crop.id,
						plantedAt = plantedAt,
						readyAt = readyAt,
						size = Config.GetSize(t.size) and t.size or "Normal",
						mutation = Config.GetMutation(t.mutation) and t.mutation or "None",
						nightRoll = type(t.nightRoll) == "number" and int(t.nightRoll, 0, 2 ^ 40, 0) or nil,
						weatherRoll = type(t.weatherRoll) == "number" and int(t.weatherRoll, 0, 2 ^ 40, 0) or nil,
						moonRoll = type(t.moonRoll) == "number" and int(t.moonRoll, 0, 2 ^ 40, 0) or nil,
						retried = t.retried == true or nil,
						fav = t.fav == true or nil,
						x = place(t.x),
						z = place(t.z),
					}
					if (not tile.x or not tile.z) and i <= 80 then
						tile.x, tile.z = FarmLand.OldSpot(i) -- from before D-130: it stays where it stood
					end
					if crop.fruits and crop.picks then
						normalizeFruits(tile, t, crop)
					end
					for _, f in ipairs(Bridge.Fruits(tile)) do
						shorten(f, crop)
					end
					if tile.adultAt then
						tile.adultAt = math.min(tile.adultAt, (tile.born or tile.plantedAt) + crop.growSeconds)
					end
					d.tiles[tostring(i)] = tile
				end
			end
		end
	end
	return d
end

-- All fruits of a plant, the first one to ripen in front (for a normal crop: the crop itself).
function Bridge.Fruits(tile: any): { any }
	local out = { tile }
	for _, f in ipairs(tile.more or {}) do
		table.insert(out, f)
	end
	return out
end

local function normalizeEconomy(raw: any): EconomyData
	local d: EconomyData = { version = 1, coins = 0, inventory = {} }
	if type(raw) ~= "table" then
		return d
	end
	d.coins = int(raw.coins, 0, Config.MaxCoins, 0)
	if type(raw.inventory) == "table" then
		for _, s in pairs(raw.inventory) do
			if
				type(s) == "table"
				and Config.GetCrop(s.crop)
				and Config.GetSize(s.size)
				and (s.mutation == "None" or Config.GetMutation(s.mutation))
			then
				local count = int(s.count, 0, Config.MaxStack, 0)
				if count > 0 then
					local key = Bridge.StackKey(s.crop, s.size, s.mutation)
					local existing = d.inventory[key]
					if existing then
						existing.count = math.min(existing.count + count, Config.MaxStack)
					else
						d.inventory[key] =
							{ crop = s.crop, size = s.size, mutation = s.mutation, count = count, favorite = s.favorite == true }
					end
				end
			end
		end
	end
	return d
end

local function normalizeProgression(raw: any): ProgressionData
	local d: ProgressionData = {
		version = 1,
		level = 1,
		xp = 0,
		rewardsGrantedThrough = 1,
		welcomeBoost = { granted = false, remaining = 0 },
		traits = {},
		traitPicks = {},
		traitOffer = nil,
		traitResets = 0,
	}
	if type(raw) ~= "table" then
		return d
	end
	d.level = int(raw.level, 1, Config.MaxLevel, 1)
	d.xp = int(raw.xp, 0, Config.XpToNext(d.level), 0)
	d.rewardsGrantedThrough = int(raw.rewardsGrantedThrough, 1, d.level, 1)
	if type(raw.welcomeBoost) == "table" then
		d.welcomeBoost.granted = raw.welcomeBoost.granted == true
		d.welcomeBoost.remaining = int(raw.welcomeBoost.remaining, 0, Config.WelcomeBoost.seconds, 0)
	end
	-- Stage 22: only known traits and milestones survive, ranks 1-3, never more picks than
	-- milestones reached, never more ranks in all than picks.
	local T = Config.TraitCards
	local picks: { number } = {}
	if type(raw.traitPicks) == "table" then
		for _, level in ipairs(T.milestones) do
			if level <= d.level and table.find(raw.traitPicks, level) then
				table.insert(picks, level)
			end
		end
	end
	d.traitPicks = picks
	local budget = #picks
	if type(raw.traits) == "table" then
		for _, id in ipairs(T.order) do
			local rank = int(raw.traits[id], 0, T.maxRank, 0)
			rank = math.min(rank, budget)
			if rank > 0 then
				d.traits[id] = rank
				budget -= rank
			end
		end
	end
	local offer = raw.traitOffer
	if type(offer) == "table" and type(offer.choices) == "table" and table.find(T.milestones, offer.level) and offer.level <= d.level and not table.find(picks, offer.level) then
		local choices = {}
		for i = 1, 3 do
			local id = offer.choices[i]
			if type(id) == "string" and T.traits[id] and not table.find(choices, id) then
				table.insert(choices, id)
			end
		end
		if #choices > 0 then
			d.traitOffer = { level = offer.level, choices = choices }
		end
	end
	d.traitResets = int(raw.traitResets, 0, 1e6, 0)
	return d
end

local function normalizePets(raw: any): PetsData
	local d: PetsData = { version = 1, nextId = 1, owned = {}, equipped = {}, unknown = {}, extraSlots = 0, battle = "", freeFighter = false, luck = 0 }
	if type(raw) ~= "table" then
		return d
	end
	d.luck = int(raw.luck, 0, Config.FightLuck.full, 0)
	d.nextId = int(raw.nextId, 1, 2 ^ 40, 1)
	local count, unknownCount = 0, 0
	local function take(id: any, pet: any)
		local n = tonumber(id)
		if not (n and n == math.floor(n) and n >= 1 and type(pet) == "table" and type(pet.species) == "string") then
			return
		end
		local key = tostring(n)
		if d.owned[key] or d.unknown[key] then
			return
		end
		if Config.GetPet(pet.species) then
			if count >= Config.MaxPets then
				return
			end
			count += 1
			d.owned[key] = {
				species = pet.species,
				level = int(pet.level, 1, 15, 1),
				locked = pet.locked == true,
				obtainedAt = int(pet.obtainedAt, 0, 2 ^ 40, 0),
				choice = int(pet.level, 1, 15, 1) >= 15 and int(pet.choice, 0, 3, 0) or 0,
				variant = if Config.GetVariant(pet.variant) then pet.variant else "Normal", -- D-111
				huge = pet.huge == true,
			}
		elseif #pet.species <= 40 and unknownCount < Config.MaxPets then
			unknownCount += 1
			d.unknown[key] = pet -- a species from a newer update: keep it as it is
		else
			return
		end
		if n >= d.nextId then
			d.nextId = n + 1 -- never hand out an id that is already used
		end
	end
	for _, list in ipairs({ raw.owned, raw.unknown }) do
		if type(list) == "table" then
			for id, pet in pairs(list) do
				take(id, pet)
			end
		end
	end
	d.extraSlots = int(raw.extraSlots, 0, Config.PetSlotsMax - Config.PetSlots, 0)
	local function kind(id: any): any
		return if type(id) == "string" and d.owned[id] then Config.GetPet(d.owned[id].species) else nil
	end
	local with = kind(raw.battle)
	d.battle = if with and with.class then raw.battle else ""
	local slots = Config.PetSlots + d.extraSlots
	if type(raw.equipped) == "table" then
		local seen = { [d.battle] = true } -- a pet is in one place only
		local harvesterOut = false -- Stage 16: only one Harvester works at a time
		for _, id in ipairs(raw.equipped) do
			local def = kind(id)
			if def and not seen[id] and #d.equipped < slots and def.role ~= "Raider" and not (def.role == "Harvester" and harvesterOut) then
				harvesterOut = harvesterOut or def.role == "Harvester"
				seen[id] = true
				table.insert(d.equipped, id)
			end
		end
	end
	d.freeFighter = raw.freeFighter == true
	return d
end

local function normalizeTutorial(raw: any): TutorialData
	local d: TutorialData = { version = 1, step = 0, done = false, ripeGiven = false, traderPaid = false, giftGiven = false, fastPlants = 0, harvests = 0, farmDone = false, eggGift = false, rivalCrop = false, rivalPaid = false }
	if type(raw) ~= "table" then
		return d
	end
	d.done = raw.done == true
	d.step = int(raw.step, 0, #Config.TutorialSteps, 0)
	d.ripeGiven = raw.ripeGiven == true
	d.traderPaid = raw.traderPaid == true
	d.giftGiven = raw.giftGiven == true
	d.fastPlants = int(raw.fastPlants, 0, Config.Tutorial.firstPlantCount, 0)
	d.harvests = int(raw.harvests, 0, 1000, 0)
	d.farmDone, d.eggGift = raw.farmDone == true, raw.eggGift == true
	d.rivalCrop, d.rivalPaid = raw.rivalCrop == true, raw.rivalPaid == true
	return d
end

local function normalizeSettings(raw: any): SettingsData
	local d: SettingsData = {
		version = 1,
		easyPull = false,
		lowEffects = false,
		seenReveal = false,
		duelOffers = true,
		farmInvites = true,
		keyGuide = true,
		cameraShake = true,
		reduceFlashing = false,
		largeText = false,
		soundVolume = Config.SettingsDefaultVolume.sound,
		musicVolume = Config.SettingsDefaultVolume.music,
		lessons = {},
	}
	if type(raw) ~= "table" then
		return d
	end
	d.easyPull = raw.easyPull == true
	d.lowEffects = raw.lowEffects == true
	d.seenReveal = raw.seenReveal == true
	d.duelOffers = raw.duelOffers ~= false
	d.farmInvites = raw.farmInvites ~= false
	d.keyGuide = raw.keyGuide ~= false
	d.cameraShake = raw.cameraShake ~= false
	d.reduceFlashing = raw.reduceFlashing == true
	d.largeText = raw.largeText == true
	d.soundVolume = int(raw.soundVolume, 0, Config.SettingsVolumeMax, d.soundVolume)
	d.musicVolume = int(raw.musicVolume, 0, Config.SettingsVolumeMax, d.musicVolume)
	if type(raw.lessons) == "table" then
		for id in pairs(Config.Lessons) do -- known lessons only
			if raw.lessons[id] == true then
				d.lessons[id] = true
			end
		end
	end
	return d
end

local function flags(raw: any, valid: (string) -> boolean, max: number): { [string]: boolean }
	local out, n = {}, 0
	if type(raw) == "table" then
		for k, v in pairs(raw) do
			if v == true and type(k) == "string" and n < max and valid(k) then
				out[k] = true
				n += 1
			end
		end
	end
	return out
end

local function validCropKey(k: string): boolean
	local c, sz, m = string.match(k, "^(%w+)|(%w+)|(%w+)$")
	return c ~= nil and Config.GetCrop(c) ~= nil and Config.GetSize(sz) ~= nil and (m == "None" or Config.GetMutation(m) ~= nil)
end

local function normalizeSocial(raw: any): SocialData
	local d: SocialData = {
		version = 1,
		daily = { lastDay = 0, streak = 0 },
		tasks = { day = 0, list = {}, progress = {}, claimed = {} },
		guide = { crops = {}, pets = {}, claimed = {} },
		stats = { coinsEarned = 0, bestCrop = 0, recovered = 0, stolen = 0 },
		perks = { day = 0, used = {} },
		duels = { day = 0, wins = 0 },
		arena = { day = 0, paid = 0, wins = 0, luckDay = 0, lucky = 0, botDay = 0, bots = 0, botRanks = {}, botEggs = {} },
	}
	for id = 1, #Config.ArenaBots.list do
		d.arena.botRanks[id], d.arena.botEggs[id] = 1, 0
	end
	if type(raw) ~= "table" then
		return d
	end
	if type(raw.daily) == "table" then
		d.daily.lastDay = int(raw.daily.lastDay, 0, 2 ^ 31, 0)
		d.daily.streak = int(raw.daily.streak, 0, #Config.DailyGifts, 0)
	end
	local taskIds = {}
	for _, t in ipairs(Config.DailyTasks.pool) do
		taskIds[t.id] = true
	end
	if type(raw.tasks) == "table" then
		d.tasks.day = int(raw.tasks.day, 0, 2 ^ 31, 0)
		if type(raw.tasks.list) == "table" then
			for _, id in ipairs(raw.tasks.list) do
				if taskIds[id] and #d.tasks.list < Config.DailyTasks.count and not table.find(d.tasks.list, id) then
					table.insert(d.tasks.list, id)
				end
			end
		end
		if type(raw.tasks.progress) == "table" then
			for id, n in pairs(raw.tasks.progress) do
				if taskIds[id] then
					d.tasks.progress[id] = int(n, 0, 1e9, 0)
				end
			end
		end
		d.tasks.claimed = flags(raw.tasks.claimed, function(k) return taskIds[k] == true end, 10)
	end
	if type(raw.guide) == "table" then
		d.guide.crops = flags(raw.guide.crops, validCropKey, 1000)
		d.guide.pets = flags(raw.guide.pets, function(k) return Config.GetPet(k) ~= nil end, 1000)
		d.guide.claimed = flags(raw.guide.claimed, function(k) return #k <= 40 end, 200)
	end
	if type(raw.stats) == "table" then
		for _, k in ipairs({ "coinsEarned", "bestCrop", "recovered", "stolen" }) do
			(d.stats :: any)[k] = int(raw.stats[k], 0, Config.MaxCoins, 0)
		end
	end
	if type(raw.perks) == "table" then
		d.perks.day = int(raw.perks.day, 0, 2 ^ 31, 0)
		d.perks.used = flags(raw.perks.used, function(k) return #k <= 20 end, 20)
	end
	if type(raw.duels) == "table" then
		d.duels.day = int(raw.duels.day, 0, 2 ^ 31, 0)
		d.duels.wins = int(raw.duels.wins, 0, 1000, 0)
	end
	if type(raw.arena) == "table" then
		d.arena.day = int(raw.arena.day, 0, 2 ^ 31, 0)
		d.arena.paid = int(raw.arena.paid, 0, 1000, 0)
		d.arena.wins = int(raw.arena.wins, 0, 1e9, 0)
		d.arena.luckDay = int(raw.arena.luckDay, 0, 2 ^ 31, 0)
		d.arena.lucky = int(raw.arena.lucky, 0, 1000, 0)
		d.arena.botDay = int(raw.arena.botDay, 0, 2 ^ 31, 0)
		d.arena.bots = int(raw.arena.bots, 0, 1000, 0)
		for id = 1, #Config.ArenaBots.list do -- D-128: the rank of each bot, and the day of its last egg
			d.arena.botRanks[id] = int(if type(raw.arena.botRanks) == "table" then raw.arena.botRanks[id] else nil, 1, #Config.BotRanks, 1)
			d.arena.botEggs[id] = int(if type(raw.arena.botEggs) == "table" then raw.arena.botEggs[id] else nil, 0, 2 ^ 31, 0)
		end
	end
	return d
end

local function normalizeStore(raw: any): StoreData
	local d: StoreData = { version = 1, codes = {}, receipts = {}, fighters = {}, credits = {}, pending = nil, slotPass = false, sellAnywhere = false, teleportPass = false, shield = 0 }
	if type(raw) ~= "table" then
		return d
	end
	d.codes = flags(raw.codes, function(k)
		return #k <= Config.Codes.maxLength
	end, Config.Codes.maxSaved)
	if type(raw.receipts) == "table" then
		-- keep the newest ones when there are too many
		local list = {}
		for id, at in pairs(raw.receipts) do
			if type(id) == "string" and #id <= 64 and type(at) == "number" and at == at then
				table.insert(list, { id = id, at = int(at, 0, 2 ^ 40, 0) })
			end
		end
		table.sort(list, function(a, b)
			return a.at > b.at
		end)
		for i = 1, math.min(#list, Config.Shop.maxReceipts) do
			d.receipts[list[i].id] = list[i].at
		end
	end
	d.fighters = flags(raw.fighters, function(k)
		return Config.GetPet(k) ~= nil
	end, 200)
	if type(raw.credits) == "table" then
		for key, n in pairs(raw.credits) do
			if type(key) == "string" and Config.Shop.products[key] then
				local v = int(n, 0, 10000, 0) -- paid picks are never dropped (D-114)
				if v > 0 then
					d.credits[key] = v
				end
			end
		end
	end
	local p = raw.pending
	if type(p) == "table" and type(p.key) == "string" and Config.Shop.products[p.key] and (Config.GetPet(p.species) or Cosmetics.Get(p.species)) then
		d.pending = { key = p.key, species = p.species, at = int(p.at, 0, 2 ^ 40, 0) }
	end
	d.slotPass = raw.slotPass == true
	d.sellAnywhere = raw.sellAnywhere == true
	d.teleportPass = raw.teleportPass == true
	local shield = tonumber(raw.shield)
	d.shield = if shield and shield == shield then math.clamp(shield, 0, 1e6) else 0
	return d
end

local function normalizeLooks(raw: any): LooksData
	local d: LooksData = { version = 1, owned = {}, worn = {}, boost = 0 }
	if type(raw) ~= "table" then
		return d
	end
	d.owned = flags(raw.owned, function(k)
		return #k <= 40
	end, 1000)
	if type(raw.worn) == "table" then
		for slot, id in pairs(raw.worn) do
			local item = Cosmetics.Get(id)
			if item and item.slot == slot and d.owned[item.id] then
				d.worn[slot] = item.id
			end
		end
	end
	d.boost = int(raw.boost, 0, Config.SeasonRules.maxBoostSeconds, 0)
	return d
end

local function normalizeSeason(raw: any): SeasonData
	local d: SeasonData = { version = 1, id = 0, points = 0, pass = false, free = {}, paid = {}, day = 0, today = {} }
	if type(raw) ~= "table" then
		return d
	end
	local R = Config.SeasonRules
	d.id = int(raw.id, 0, 1e6, 0)
	d.points = int(raw.points, 0, R.levels * R.perLevel, 0)
	d.pass = raw.pass == true
	local function level(k: string): boolean
		local n = tonumber(k)
		return n ~= nil and n % 1 == 0 and n >= 1 and n <= R.levels and tostring(n) == k
	end
	d.free, d.paid = flags(raw.free, level, R.levels), flags(raw.paid, level, R.levels)
	d.day = int(raw.day, 0, 2 ^ 31, 0)
	if type(raw.today) == "table" then
		for what, rule in pairs(R.points) do
			local n = int(raw.today[what], 0, rule[2], 0)
			if n > 0 then
				d.today[what] = n
			end
		end
	end
	return d
end

-- Cleans every section in place inside the stored data table.
local function normalizeInto(data: { [string]: any })
	data.farming = normalizeFarming(data.farming)
	data.economy = normalizeEconomy(data.economy)
	data.progression = normalizeProgression(data.progression)
	data.pets = normalizePets(data.pets)
	data.tutorial = normalizeTutorial(data.tutorial)
	data.settings = normalizeSettings(data.settings)
	data.social = normalizeSocial(data.social)
	data.store = normalizeStore(data.store)
	data.looks = normalizeLooks(data.looks)
	data.season = normalizeSeason(data.season)
end

ProfileStore.BeforeSave = function(_player: Player, data: { [string]: any })
	if type(data.farming) == "table" then
		data.farming.lastSeenAt = Clock.Now()
	end
end

-- How many pets this player can have out at once: the shared base slots plus any slot
-- they bought (D-073).
function Bridge.PetSlots(profile: Profile): number
	return Config.PetSlots + profile.pets.extraSlots
end

function Bridge.IsPersistent(): boolean
	return ProfileStore.IsPersistent()
end

-- Loads (or creates) a player's profile. Returns the profile, whether it is read-only
-- (load failed or the data is open elsewhere: the player can look but not change anything,
-- and nothing is saved), and whether it is a brand-new profile (Welcome Boost, starter seeds).
function Bridge.Load(player: Player): (Profile, boolean, boolean)
	local p = ProfileStore.Load(player)
	normalizeInto(p.data)
	return p.data :: any, p.readOnly, p.isNew
end

function Bridge.Get(player: Player): Profile?
	local p = ProfileStore.Get(player)
	return p and (p.data :: any) or nil
end

-- The profile, but only if it may be changed (loaded, not read-only, and not yet released:
-- after the final save nothing more would be written, so nothing may change).
function Bridge.GetWritable(player: Player): Profile?
	local p = ProfileStore.Get(player)
	if p and not p.readOnly and not p.released then
		return p.data :: any
	end
	return nil
end

function Bridge.IsReadOnly(player: Player): boolean
	local p = ProfileStore.Get(player)
	return p == nil or p.readOnly
end

function Bridge.MarkDirty(player: Player)
	ProfileStore.MarkDirty(player)
end

function Bridge.Save(player: Player): boolean
	return ProfileStore.Save(player)
end

-- The server is shutting down: purchases wait for the next server.
function Bridge.IsClosing(): boolean
	return ProfileStore.IsClosing()
end

-- Final save and session-lock release (player left).
function Bridge.Release(player: Player)
	ProfileStore.Release(player)
end

-- Studio in-memory mode only: forget a test player's saved data so first-session flows
-- can be retested. Can never touch a real saved profile.
function Bridge.ResetTestProfile(player: Player): boolean
	if not RunService:IsStudio() then
		return false
	end
	return ProfileStore.ResetForTests(player)
end

return Bridge
