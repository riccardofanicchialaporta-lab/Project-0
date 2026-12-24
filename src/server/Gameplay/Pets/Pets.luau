--!strict
-- Stage 8: eggs, hatching, the pet collection, equip/unequip and lock.
-- Every pet is created on the server by a server-side roll; the client only asks to hatch,
-- equip, unequip or lock, and every request is checked here against saved data.
-- Buying and hatching happen in one step with no yields between the checks, the Coin
-- charge and the new pet, so a hatch is all-or-nothing and cannot be repeated by spamming.
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local FarmLand = require(game:GetService("ReplicatedStorage").Shared.Gameplay.FarmLand)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Clock = require(Gameplay.Data.Clock)
local Social = require(Gameplay.Social.Social)
local Net = require(Gameplay.Net)
local Analytics = require(Gameplay.Analytics)
local Log = require(Gameplay.Log)
local Badges = require(Gameplay.Social.Badges)
local RaidRest = require(script.Parent.RaidRest)
local BattlePet = require(Gameplay.Combat.BattlePet)
local WorkerEffects = require(script.Parent.WorkerEffects)

local Pets = {}

local rng = Random.new()

export type Result = { ok: boolean, code: string, message: string, pet: string?, charge: number?, luck: number?, variant: string?, huge: boolean? }
local function fail(code: string, message: string): Result
	return { ok = false, code = code, message = message }
end

local function count(t: { [any]: any }): number
	local n = 0
	for _ in pairs(t) do
		n += 1
	end
	return n
end

-- Pure: which pet an egg gives for a roll r in [0, 1), at this luck (D-111; nil = x1).
-- The first pet of the list comes first, so r = 0 always gives it.
function Pets.RollEgg(egg: Config.EggDef, r: number, luck: number?): string
	local odds = Config.EggOddsWithLuck(egg, luck or 1)
	local pick = r
	for _, o in ipairs(odds) do
		pick -= o.chance
		if pick < 0 then
			return o.pet
		end
	end
	return odds[#odds].pet
end

-- Pure (D-111): which variant a roll r in [0, 1) gives at this luck. Normal comes first.
function Pets.RollVariant(r: number, luck: number): string
	local odds = Config.VariantOdds(luck)
	local pick = r
	for _, o in ipairs(odds) do
		pick -= o.chance
		if pick < 0 then
			return o.id
		end
	end
	return "Normal"
end

-- Pure (D-111): is it Huge? (a roll r in [0, 1))
function Pets.RollHuge(r: number, luck: number): boolean
	return r < Config.HugeChance(luck)
end

-- D-111: a pet's variant boost for "farm" (all of it) or "fight" (capped).
function Pets.Boost(pet: Bridge.Pet?, context: string): number
	if not pet then
		return 0
	end
	return Config.PetBoost(pet.variant, pet.huge, context)
end

-- Two places (fix plan section 2): "farm" (pets.equipped) and "with" (pets.battle). nil: in the collection.
function Pets.PlaceOf(pets: Bridge.PetsData, id: string): string?
	if id ~= "" and pets.battle == id then
		return "with"
	end
	return if table.find(pets.equipped, id) then "farm" else nil
end

-- 1234567 -> "1,234,567" (Harvester prices are long numbers)
local function commas(n: number): string
	local s = tostring(math.floor(n))
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,")))
	return (string.gsub(out, "^,", ""))
end

-- The Harvester that is out (Stage 16: at most one), as (pet id, its definition).
function Pets.HarvesterOut(pets: Bridge.PetsData): (string?, Config.PetDef?)
	for _, id in ipairs(pets.equipped) do
		local pet = pets.owned[id]
		local def = pet and Config.GetPet(pet.species)
		if def and def.role == "Harvester" then
			return id, def
		end
	end
	return nil, nil
end

-- The saved pet that goes with this player, as (pet id, pet, definition). nil: none (or it rests).
function Pets.BattlePet(pets: Bridge.PetsData, resting: ((id: string) -> boolean)?): (string?, Bridge.Pet?, Config.PetDef?)
	local id = pets.battle
	local pet = if id ~= "" then pets.owned[id] else nil
	local def = pet and Config.GetPet(pet.species)
	if pet and def and def.class and not (resting and resting(id)) then
		return id, pet, def
	end
	return nil, nil, nil
end

-- A borrowed fighter (the bot tutorial): it goes with the player instead of their own pet. Never saved, and
-- in no list of pets, so it cannot be merged, sold, locked or put on the farm.
Pets.LENT = "lent" -- its id in a fight; never a real pet id
local lent: { [Player]: Bridge.Pet } = {}
function Pets.Lend(player: Player, species: string, level: number?): boolean
	local def = Config.GetPet(species)
	if not def or not def.class or player.Parent == nil then
		return false
	end
	lent[player] = { species = species, level = math.clamp(math.floor(level or 1), 1, Config.PetMerge.maxLevel), locked = true, obtainedAt = 0, choice = 0, variant = "Normal", huge = false }
	Net.MarkStateDirty(player)
	return true
end
function Pets.EndLend(player: Player)
	if lent[player] then
		lent[player] = nil
		Net.MarkStateDirty(player)
	end
end
function Pets.Lent(player: Player): Bridge.Pet?
	return lent[player]
end

-- The pet that fights beside this player now: the borrowed one, else their own (not one that rests).
function Pets.With(player: Player): (string?, Bridge.Pet?, Config.PetDef?)
	local borrowed = lent[player]
	if borrowed then
		return Pets.LENT, borrowed, Config.GetPet(borrowed.species)
	end
	local profile = Bridge.Get(player)
	if not profile then
		return nil, nil, nil
	end
	return Pets.BattlePet(profile.pets, function(id)
		return RaidRest.Left(player, id) > 0
	end)
end

-- Every Guardian on the farm, in the order they guard it. The pet that goes with the player is not at home.
function Pets.Guardians(pets: Bridge.PetsData): { string }
	local out = {}
	for _, id in ipairs(pets.equipped) do
		local pet = pets.owned[id]
		local def = pet and Config.GetPet(pet.species)
		if def and def.role == "Guardian" then
			table.insert(out, id)
		end
	end
	return out
end

------------------------------------------------------------------------------------------
-- The Workers and the Harvester on the farm: one unseen part per pet at its place beside the path. Each
-- screen draws the real pet there and lets it stroll about (client PetBodies, "Roam"): nothing moves on the
-- server. Guardians have bodies of their own (Combat/Guardians).
------------------------------------------------------------------------------------------
local HOMES = { { -9, -14 }, { 9, -14 }, { -9, 6 }, { 9, 6 }, { -9, 26 } } -- farm places (FarmLand)
-- when each Worker effect takes hold (WorkerEffects header), said when the pet is equipped
local EFFECT_TIMING = {
	growth = "Crops you plant from now on grow faster.",
	size = "Crops you plant from now on grow bigger.",
	mutation = "Crops you plant from now on mutate more often.",
	yield = "Your harvests can give an extra crop.",
	sell = "Your crops sell for more at the Market.",
}

local bodies: Folder? = nil
function Pets.RefreshFollowers(player: Player)
	local home = bodies
	if not home or not home.Parent then
		local made = Instance.new("Folder")
		made.Name = "FarmPets"
		made.Parent = workspace
		bodies, home = made, made
	end
	local name = tostring(player.UserId)
	local old = (home :: Folder):FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local profile, plotId = Bridge.Get(player), FarmPlots.PlotOf(player)
	local lot = plotId and FarmPlots.GetLot(plotId)
	if not profile or not lot or player.Parent == nil then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	for slot, id in ipairs(profile.pets.equipped) do
		local pet = profile.pets.owned[id]
		local def = pet and Config.GetPet(pet.species)
		local spot = HOMES[slot] or HOMES[1]
		local at = FarmLand.World(lot, spot[1], spot[2], 1)
		if def and at and def.role ~= "Guardian" then
			local body = Instance.new("Part")
			body.Name = "Pet_" .. id
			body.Size = Vector3.one
			body.Transparency = 1
			body.Anchored = true
			body.CanCollide, body.CanQuery, body.CanTouch = false, false, false
			body.CFrame = at
			local owner = Instance.new("ObjectValue") -- its hat or bow (client CosmeticsWorld)
			owner.Name = "Owner"
			owner.Value = player
			owner.Parent = body
			body:SetAttribute("Roam", true)
			BattlePet.Mark(body, pet.species, pet.variant, if pet.huge then Config.PetVariants.huge.scale else 1)
			body.Parent = folder
		end
	end
	folder.Parent = home
end

-- A new pet goes straight to work if its place is free: a fighter goes with the player, else a Guardian, a
-- Worker or the one Harvester onto the farm. Returns "farm", "with" or nil (it waits in the collection).
local function settle(profile: Bridge.Profile, id: string): string?
	local pets = profile.pets
	local def = Config.GetPet(pets.owned[id].species) :: Config.PetDef
	if def.class and pets.battle == "" then
		pets.battle = id
		return "with"
	end
	if def.role ~= "Raider" and #pets.equipped < Bridge.PetSlots(profile) and not (def.role == "Harvester" and Pets.HarvesterOut(pets)) then
		table.insert(pets.equipped, id)
		return "farm"
	end
	return nil
end

------------------------------------------------------------------------------------------
-- Hatching
------------------------------------------------------------------------------------------
-- D-111, D-123: the pet, its variant and Huge are all rolled here, by the server, in the same step
-- as the Coin charge and the use of the Fight Luck bar (no yields), so one payment gives exactly
-- one pet. The client only gets the result to show it. `forced` exists for Studio tests only (the
-- test hook): a number fixes the pet roll (Normal, not Huge), a table fixes { pet, variant, huge }.
local open: (player: Player, profile: any, egg: any, charge: number, forced: any?, free: boolean) -> (Result, { [string]: any })
function Pets.Hatch(player: Player, eggId: any, forced: any?): Result
	local egg = Config.GetEgg(eggId)
	if not egg then
		return fail("bad_egg", "Unknown egg.")
	end
	if not Net.Allow(player, "hatch") then
		return fail("rate_limited", "Slow down a little.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your data isn't loaded, so hatching is paused.")
	end
	if profile.progression.level < egg.level then
		return fail("level", string.format("The %s needs Player Level %d.", egg.name, egg.level))
	end
	if count(profile.pets.owned) >= Config.MaxPets then
		return fail("full", string.format("Your pet collection is full (%d). Merge or make room first.", Config.MaxPets))
	end
	if profile.economy.coins < egg.price then
		return fail("coins", string.format("The %s costs %d Coins. You have %d.", egg.name, egg.price, profile.economy.coins))
	end

	local answer, card = open(player, profile, egg, profile.pets.luck, forced, false)
	Net.PetHatched:FireClient(player, card)
	return answer
end

-- D-128: an egg won, not bought: free, always with the luck of a full bar, and the player's own bar
-- stays. The pet is given now; the card is for Pets.Reveal, when the player has time to watch.
-- A full collection gets the egg's price in Coins instead (nil card).
function Pets.Prize(player: Player, eggId: string): (boolean, { [string]: any }?)
	local egg, profile = Config.GetEgg(eggId), Bridge.GetWritable(player)
	if not egg or not profile then
		return false, nil
	end
	if count(profile.pets.owned) >= Config.MaxPets then
		profile.economy.coins = math.min(profile.economy.coins + egg.price, Config.MaxCoins)
		Bridge.MarkDirty(player)
		Net.MarkStateDirty(player)
		Net.Tell(player, string.format("Your pet collection is full, so you get %s Coins for the egg.", commas(egg.price)))
		Analytics.Coins(player, "Source", egg.price, profile.economy.coins, "Gameplay", "PrizeEgg")
		return true, nil
	end
	local _, card = open(player, profile, egg, Config.FightLuck.full, nil, true)
	return true, card
end
function Pets.Reveal(player: Player, card: { [string]: any })
	Net.PetHatched:FireClient(player, card)
end

-- The roll and the gift, in one step without yields. `free`: a prize egg.
open = function(player: Player, profile: any, egg: any, charge: number, forced: any?, free: boolean): (Result, { [string]: any })
	-- roll: the pet, its variant and Huge, with the luck of the bar (all on the server)
	local f = if type(forced) == "table" then forced else nil
	local level = profile.progression.level
	local baseLuck = Config.LuckOf(level, charge)
	-- D-126: each punch may be a Lucky Punch; this is rolled first, and it counts for the pet
	local lucky: { number } = {}
	for i = 1, Config.PunchCount(charge) do
		if f and i <= (tonumber(f.lucky) or 0) or forced == nil and rng:NextNumber() < Config.LuckyChance(level) then
			table.insert(lucky, i)
		end
	end
	local luck = baseLuck + #lucky * Config.Punches.luckyLuck
	local petRoll = if type(forced) == "number" then forced elseif f and type(f.pet) == "number" then f.pet else rng:NextNumber()
	local species = Pets.RollEgg(egg, petRoll, luck)
	local variant: string
	local huge: boolean
	if type(forced) == "number" then
		variant, huge = "Normal", false
	elseif f then
		variant = if Config.GetVariant(f.variant) then f.variant else Pets.RollVariant(rng:NextNumber(), luck)
		huge = if type(f.huge) == "boolean" then f.huge else Pets.RollHuge(rng:NextNumber(), luck)
	else
		variant = Pets.RollVariant(rng:NextNumber(), luck)
		huge = Pets.RollHuge(rng:NextNumber(), luck)
	end
	local def = Config.GetPet(species) :: Config.PetDef
	local vdef = Config.GetVariant(variant) :: Config.VariantDef

	-- apply: charge and grant together (no yields)
	local id = tostring(profile.pets.nextId)
	if not free then
		profile.economy.coins -= egg.price
		profile.pets.luck = 0
		player:SetAttribute("FightLuck", 0)
	end
	local isNew = not profile.social.guide.pets[species]
	profile.pets.nextId += 1
	profile.pets.owned[id] = { species = species, level = 1, locked = false, obtainedAt = Clock.Now(), choice = 0, variant = variant, huge = huge }
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	local title = Config.PetTitle(def.name, variant, huge)
	local card = {
		free = free,
		name = def.name,
		title = title,
		rarity = def.rarity,
		color = def.color,
		egg = egg.id,
		species = species,
		price = egg.price,
		isNew = isNew,
		charge = charge,
		luck = luck,
		baseLuck = baseLuck,
		lucky = lucky,
		tier = Config.PunchTier(level),
		variant = variant,
		huge = huge,
		farmBoost = Config.PetBoost(variant, huge, "farm"),
		fightBoost = Config.PetBoost(variant, huge, "fight"),
	}
	Social.OnPet(player, species)
	Social.Task(player, "hatch", 1)
	local V = Config.PetVariants
	Badges.Give(player, "FirstHatch")
	if def.rarity == "Legendary" or def.rarity == "Mythic" then
		Badges.Give(player, def.rarity .. "Hatch")
	end
	if def.rarity == "Mythic" then
		-- everybody sees it in the sky (client SkyMoment); the hatcher after their own scene
		Net.Reveal:FireAllClients({ kind = "mythic", userId = player.UserId, name = player.DisplayName, pet = title, species = species, variant = variant })
	elseif Config.Reveal.announcePetRarities[def.rarity] or V.announce[variant] or (huge and V.announceHuge) then
		Net.Announce(string.format("%s hatched a %s %s!", player.DisplayName, def.rarity, title))
	end
	Log.Info("Pets", "u%d hatched %s %s%s (%s) from %s, bar %d luck %.1f", player.UserId, variant, huge and "huge " or "", species, id, egg.id, charge, luck)
	if variant ~= "Normal" or huge then
		Analytics.Event(player, "PetVariant", 1, "Variant - " .. variant, if huge then "Huge" else "Normal size")
	end
	-- Stage 24B: every hatch, with the luck (whole numbers), rarity and variant, and the Coins spent
	Analytics.Event(player, "PetHatched", 1, "Luck - " .. math.floor(luck), "Rarity - " .. def.rarity, "Variant - " .. variant .. (if huge then " Huge" else ""))
	if not free then
		Analytics.Coins(player, "Sink", egg.price, profile.economy.coins, "Shop", "Egg-" .. egg.id)
	end
	return {
		ok = true,
		code = "hatched",
		message = string.format("You hatched a %s %s!%s", def.rarity, title, if vdef.boost > 0 or huge then string.format(" (+%d%% farm)", math.floor(Config.PetBoost(variant, huge, "farm") * 100 + 0.5)) else ""),
		pet = id,
		charge = charge,
		luck = luck,
		variant = variant,
		huge = huge,
	}, card
end

-- A fixed, free pet (the tutorial trader's gift). The caller sets its own once-only flag in
-- the same step, with no yields in between. Equips it straight away if a slot is free.
function Pets.GrantGift(player: Player, species: string): string?
	local def = Config.GetPet(species)
	local profile = Bridge.GetWritable(player)
	if not def or not profile or count(profile.pets.owned) >= Config.MaxPets then
		return nil
	end
	local id = tostring(profile.pets.nextId)
	profile.pets.nextId += 1
	profile.pets.owned[id] = { species = species, level = 1, locked = false, obtainedAt = Clock.Now(), choice = 0, variant = "Normal", huge = false }
	settle(profile, id)
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Net.PetHatched:FireClient(player, { name = def.name, species = def.id, rarity = def.rarity, color = def.color, gift = true })
	Social.OnPet(player, species)
	Pets.RefreshFollowers(player)
	Log.Info("Pets", "u%d got gift %s (%s)", player.UserId, species, id)
	return id
end

-- Stage 24B (D-114): a pet bought with Robux. Always the Normal variant and normal size
-- (D-111: luck is never sold), locked so it is never merged away by mistake. Goes out at once
-- if a slot is free (a Harvester only if no other Harvester is out). The caller (Shop) has
-- checked the species and room, and records the receipt in the same step. Returns the pet id.
function Pets.GrantBought(player: Player, species: string): string?
	local def = Config.GetPet(species)
	local profile = Bridge.GetWritable(player)
	if not def or not profile or count(profile.pets.owned) >= Config.MaxPets then
		return nil
	end
	local id = tostring(profile.pets.nextId)
	profile.pets.nextId += 1
	profile.pets.owned[id] = { species = species, level = 1, locked = true, obtainedAt = Clock.Now(), choice = 0, variant = "Normal", huge = false }
	settle(profile, id)
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Social.OnPet(player, species)
	Log.Info("Pets", "u%d got bought pet %s (%s)", player.UserId, species, id)
	return id
end

-- Shown after the purchase is saved (the Shop calls it once the save worked).
function Pets.ShowBought(player: Player, species: string)
	local def = Config.GetPet(species)
	if def then
		Net.PetHatched:FireClient(player, { name = def.name, species = def.id, rarity = def.rarity, color = def.color, bought = true })
		Pets.RefreshFollowers(player)
	end
end

-- Pure: how many pets the player owns (the collection limit is Config.MaxPets).
function Pets.Count(profile: Bridge.Profile): number
	return count(profile.pets.owned)
end

-- Stage 14: may this player still pick the free Level 5 fighter?
function Pets.FreeFighterOpen(profile: Bridge.Profile): boolean
	return not profile.pets.freeFighter and profile.progression.level >= Config.FreeFighter.level
end

-- The free fighter (COMBAT_DESIGN 5.1): one exact pet of the two, once per player, ever. The
-- flag and the pet change in the same step, with no yields, so it can't be taken twice.
function Pets.ChooseFreeFighter(player: Player, species: any): Result
	if not Net.Allow(player, "petAction") then
		return fail("rate_limited", "Slow down a little.")
	end
	if type(species) ~= "string" or not table.find(Config.FreeFighter.choices, species) then
		return fail("bad_request", "Pick one of the two fighters.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your data isn't loaded.")
	end
	if profile.pets.freeFighter then
		return fail("already", "You already picked your free fighter.")
	end
	if profile.progression.level < Config.FreeFighter.level then
		return fail("level", string.format("You pick a free fighter at Level %d.", Config.FreeFighter.level))
	end
	local id = Pets.GrantGift(player, species)
	if not id then
		return fail("full", string.format("Your pet collection is full (%d). Make room first.", Config.MaxPets))
	end
	profile.pets.freeFighter = true
	Bridge.MarkDirty(player)
	Analytics.Event(player, "FreeFighter", 1, "Pet - " .. species)
	local def = Config.GetPet(species) :: Config.PetDef
	local place = Pets.PlaceOf(profile.pets, id)
	return {
		ok = true,
		code = "fighter",
		message = def.name .. (if place == "with" then " is yours! It fights beside you." elseif place == "farm" then " is yours! It guards your farm." else " is yours! Find it in your pets."),
		pet = id,
	}
end

------------------------------------------------------------------------------------------
-- Stage 16: buying a Harvester (PET_CATALOGUE.md section 4, D-089)
------------------------------------------------------------------------------------------
-- The exact pet, never random, for Coins, at its Player Level. One of each per player. Every
-- check comes first; the Coins and the new pet change in one step with no yields, so a
-- purchase happens once or not at all. The caller checks that the player is at the shop.
-- Robux buying is not built (Config.Harvester.robuxOnSale).
function Pets.BuyHarvester(player: Player, species: any): Result
	local def = Config.GetPet(species)
	local price = def and Config.HarvesterPrices[def.rarity]
	if not def or def.role ~= "Harvester" or not def.harvest or not price then
		return fail("bad_pet", "That Harvester doesn't exist.")
	end
	if not Net.Allow(player, "harvesterBuy") then
		return fail("rate_limited", "Slow down a little.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your data isn't loaded, so the shop is paused.")
	end
	if profile.progression.level < price.level then
		return fail("level", string.format("%s needs Player Level %d. You are Level %d.", def.name, price.level, profile.progression.level))
	end
	for _, pet in pairs(profile.pets.owned) do
		if pet.species == def.id then
			return fail("owned", string.format("You already have %s. There is one of each.", def.name))
		end
	end
	if count(profile.pets.owned) >= Config.MaxPets then
		return fail("full", string.format("Your pet collection is full (%d).", Config.MaxPets))
	end
	if profile.economy.coins < price.coins then
		return fail("coins", string.format("%s costs %s Coins. You have %s.", def.name, commas(price.coins), commas(profile.economy.coins)))
	end

	-- apply: charge and grant together (no yields)
	local id = tostring(profile.pets.nextId)
	profile.economy.coins -= price.coins
	profile.pets.nextId += 1
	profile.pets.owned[id] = { species = def.id, level = 1, locked = true, obtainedAt = Clock.Now(), choice = 0, variant = "Normal", huge = false }
	local out = settle(profile, id) ~= nil -- straight to work if a place is free
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Net.PetHatched:FireClient(player, { name = def.name, species = def.id, rarity = def.rarity, color = def.color, bought = true })
	Social.OnPet(player, def.id)
	Pets.RefreshFollowers(player)
	if Config.Reveal.announcePetRarities[def.rarity] then
		Net.Announce(string.format("%s got the %s %s!", player.DisplayName, def.rarity, def.name))
	end
	Log.Info("Pets", "u%d bought harvester %s (%s) for %d coins", player.UserId, def.id, id, price.coins)
	Analytics.Event(player, "HarvesterBought", 1, "Rarity - " .. def.rarity, "Pet - " .. def.id)
	return {
		ok = true,
		code = "bought",
		message = string.format("You got %s! %s", def.name, out and "It is out and working." or "Put it out in your pet list (Pets)."),
		pet = id,
	}
end

------------------------------------------------------------------------------------------
-- The two places, and lock
------------------------------------------------------------------------------------------
local function ownedPet(player: Player, petId: any): (Bridge.Profile?, Bridge.Pet?, Result?)
	if type(petId) ~= "string" or #petId > 12 then
		return nil, nil, fail("bad_request", "That pet doesn't exist.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return nil, nil, fail("not_ready", "Your data isn't loaded.")
	end
	local pet = profile.pets.owned[petId]
	if not pet then
		return nil, nil, fail("not_owned", "That pet doesn't exist.")
	end
	return profile, pet, nil
end

-- Is the player in a fight? Set by GameplayService (Combat.Busy). The pet with you cannot change then.
Pets.Busy = function(_player: Player): boolean
	return false
end

-- Puts a pet in a place. `swapWithId`: the pet that makes room. If the two just trade places, both stay out.
local function put(player: Player, petId: any, where: string, swapWithId: any): Result
	local prof, pet, err = ownedPet(player, petId)
	if err then
		return err
	end
	local profile = prof :: Bridge.Profile
	local pets = profile.pets
	local def = Config.GetPet((pet :: Bridge.Pet).species) :: Config.PetDef
	local now = Pets.PlaceOf(pets, petId)
	if (where == "store" and not now) or where == now then
		return fail("already", if now == "with" then def.name .. " is with you already." elseif now then def.name .. " is on your farm already." else "")
	end
	local swap: string? = if type(swapWithId) == "string" and swapWithId ~= petId and Pets.PlaceOf(pets, swapWithId) == where then swapWithId else nil
	local message = ""
	local oldName: string? = nil
	if swap then
		oldName = (Config.GetPet(pets.owned[swap].species) :: Config.PetDef).name
	end
	if (where == "with" or now == "with") and Pets.Busy(player) then
		return fail("fighting", "You can't change your fighter during a fight.")
	end
	if where == "with" then
		if not def.class then
			return fail("farm_only", def.name .. " works on your farm.")
		end
		if pets.battle ~= "" and not swap then
			return fail("full", "One pet goes with you. Swap it?")
		end
		local at = table.find(pets.equipped, petId)
		if at then
			table.remove(pets.equipped, at)
			local old = swap and Config.GetPet(pets.owned[swap].species)
			if swap and old and old.role ~= "Raider" then
				table.insert(pets.equipped, at, swap)
			end
		end
		pets.battle = petId
		message = def.name .. " goes with you now."
	elseif where == "farm" then
		if def.role == "Raider" then
			return fail("raider", "Raiders go with you.")
		end
		if def.role == "Harvester" then
			local otherId, other = Pets.HarvesterOut(pets)
			if other and otherId ~= swap then
				return fail("one_harvester", string.format("Only one Harvester works at a time. Put %s away first.", other.name))
			end
		end
		if not swap and #pets.equipped >= Bridge.PetSlots(profile) then
			return fail("full", "Your farm is full. Swap a pet?")
		end
		local at = #pets.equipped + 1
		if swap then
			at = table.find(pets.equipped, swap) :: number
			table.remove(pets.equipped, at)
		end
		if now == "with" then
			local old = swap and Config.GetPet(pets.owned[swap].species)
			pets.battle = if swap and old and old.class then swap else ""
		end
		table.insert(pets.equipped, at, petId)
		message = def.name
			.. (if def.role == "Guardian" then " guards your farm." elseif def.role == "Harvester" then " pulls your ripe crops." else " helps on your farm. " .. (EFFECT_TIMING[def.effect] or ""))
	else -- store
		if now == "with" then
			pets.battle = ""
		else
			table.remove(pets.equipped, table.find(pets.equipped, petId) :: number)
		end
	end
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Pets.RefreshFollowers(player)
	return { ok = true, code = if where == "store" then "stored" else where, message = message, pet = petId, swapped = oldName } :: any
end

-- The menu's request: `where` is "farm", "with" or "store". Codes: "farm" | "with" | "stored" (done), "full"
-- (send swapWithId), "raider" | "farm_only" (wrong place), "one_harvester", "fighting", "already",
-- "not_owned", "bad_request", "rate_limited", "not_ready".
function Pets.Place(player: Player, petId: any, where: any, swapWithId: any): Result
	if where ~= "farm" and where ~= "with" and where ~= "store" then
		return fail("bad_request", "That can't be done.")
	end
	if not Net.Allow(player, "petAction") then
		return fail("rate_limited", "Slow down a little.")
	end
	return put(player, petId, where, swapWithId)
end

-- The older calls. Equip: a Raider goes with the player (in place of the one there), the others to the farm.
function Pets.Equip(player: Player, petId: any): Result
	if not Net.Allow(player, "petAction") then
		return fail("rate_limited", "Slow down a little.")
	end
	local prof, pet, err = ownedPet(player, petId)
	if err then
		return err
	end
	local pets = (prof :: Bridge.Profile).pets
	local def = Config.GetPet((pet :: Bridge.Pet).species) :: Config.PetDef
	if Pets.PlaceOf(pets, petId) then
		return fail("already", "That pet is out already.")
	end
	return put(player, petId, if def.role == "Raider" then "with" else "farm", if def.role == "Raider" then pets.battle else nil)
end
function Pets.Unequip(player: Player, petId: any): Result
	return Pets.Place(player, petId, "store", nil)
end
-- This Guardian or Raider goes with the player, in place of the one there.
function Pets.SetBattle(player: Player, petId: any): Result
	local profile = Bridge.Get(player)
	return Pets.Place(player, petId, "with", profile and profile.pets.battle)
end

-- "Best for farming" / "Best for fighting" (PET_CATALOGUE 6): puts the best of your own pets out.
--   farm   on the farm: your best Harvester, then the Workers that together fill the most of the effect
--          limits, then the pets that were there, then your strongest Guardians
--   fight  your strongest Guardian or Raider goes with you
local RANK: { [string]: number } = {}
for i, r in ipairs(Config.PetRarities) do
	RANK[r.id] = i
end
function Pets.EquipBest(player: Player, goal: any): Result
	if goal ~= "farm" and goal ~= "fight" then
		return fail("bad_request", "That can't be done.")
	end
	if not Net.Allow(player, "petAction") then
		return fail("rate_limited", "Slow down a little.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your data isn't loaded.")
	end
	local pets, slots = profile.pets, Bridge.PetSlots(profile)
	type Entry = { id: string, pet: Bridge.Pet, def: Config.PetDef, power: number }
	local fighters: { Entry }, workers: { Entry }, harvesters: { Entry } = {}, {}, {}
	for id, pet in pairs(pets.owned) do
		local def = Config.GetPet(pet.species)
		if def then
			local grown = 1 + Config.PetMerge.levelBonus * (pet.level - 1)
			local e = { id = id, pet = pet, def = def, power = 0 }
			if def.class then
				e.power = (RANK[def.rarity] or 0) * 10 * (1 + Pets.Boost(pet, "fight")) + pet.level
				table.insert(fighters, e)
			elseif def.role == "Harvester" then
				e.power = (RANK[def.rarity] or 0) + grown
				table.insert(harvesters, e)
			elseif def.role == "Worker" then
				table.insert(workers, e)
			end
		end
	end
	local function strongest(a: Entry, b: Entry): boolean
		return if a.power ~= b.power then a.power > b.power else (tonumber(a.id) or 0) < (tonumber(b.id) or 0)
	end
	table.sort(fighters, strongest)
	table.sort(harvesters, strongest)
	table.sort(workers, function(a, b)
		return (tonumber(a.id) or 0) < (tonumber(b.id) or 0)
	end)

	if goal == "fight" then
		local best = fighters[1]
		if not best then
			return fail("none", "You have no fighter yet. Guardians and Raiders hatch from eggs.")
		end
		if pets.battle == best.id then
			return { ok = true, code = "best", message = best.def.name .. " is your strongest. It is with you." }
		end
		return put(player, best.id, "with", pets.battle)
	end
	local out: { string } = {}
	if harvesters[1] then
		table.insert(out, harvesters[1].id)
	end
	-- one Worker after the other: always the one that adds the most to what is there
	local team: { any } = {}
	local before = 0
	while #out < slots and #workers > 0 do
		local best, bestSum = nil :: number?, before + 1e-6
		for i, e in ipairs(workers) do
			table.insert(team, { species = e.pet.species, level = e.pet.level, variant = e.pet.variant, huge = e.pet.huge })
			local sum = 0
			for effect, v in pairs(WorkerEffects.Compute(team) :: any) do
				sum += v / (Config.WorkerCaps :: any)[effect]
			end
			table.remove(team)
			if sum > bestSum then
				best, bestSum = i, sum
			end
		end
		if not best then
			break
		end
		local e = table.remove(workers, best) :: Entry
		table.insert(team, { species = e.pet.species, level = e.pet.level, variant = e.pet.variant, huge = e.pet.huge })
		table.insert(out, e.id)
		before = bestSum
	end
	if #out == 0 then
		return fail("none", "You have no farm pet yet. They hatch from the Meadow Egg.")
	end
	for _, id in ipairs(pets.equipped) do
		local def = Config.GetPet(pets.owned[id].species)
		if #out < slots and def and def.role ~= "Harvester" and not table.find(out, id) then
			table.insert(out, id)
		end
	end
	for _, e in ipairs(fighters) do
		if #out < slots and e.def.role == "Guardian" and e.id ~= pets.battle and not table.find(out, e.id) then
			table.insert(out, e.id)
		end
	end
	pets.equipped = out
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Pets.RefreshFollowers(player)
	return { ok = true, code = "best", message = "Your best farm pets are out!" }
end

-- Lock/favourite: protects the pet from being used up by future pet merging (Stage 10).
function Pets.ToggleLock(player: Player, petId: any): Result
	if not Net.Allow(player, "petAction") then
		return fail("rate_limited", "Slow down a little.")
	end
	local _profile, pet, err = ownedPet(player, petId)
	if err then
		return err
	end
	local p = pet :: Bridge.Pet
	p.locked = not p.locked
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	return { ok = true, code = p.locked and "locked" or "unlocked", message = "" }
end

------------------------------------------------------------------------------------------
-- Stage 10: merging and the Level 15 choice
------------------------------------------------------------------------------------------
-- Copies that may be used up to level `targetId`: same species, Level 1, not locked, not
-- equipped, not the target. Sorted by id so the oldest spare copies go first.
-- D-111: only Normal, not Huge copies are used up, so a rare variant is never lost by accident.
-- The merged pet keeps its own variant and size: merging never makes a variant.
local function spareCopies(pets: Bridge.PetsData, targetId: string, species: string): { string }
	local out = {}
	for id, pet in pairs(pets.owned) do
		if id ~= targetId and pet.species == species and pet.level == 1 and not pet.locked and not Pets.PlaceOf(pets, id) and pet.variant == "Normal" and not pet.huge then
			table.insert(out, id)
		end
	end
	table.sort(out, function(a, b)
		return (tonumber(a) or 0) < (tonumber(b) or 0)
	end)
	return out
end

function Pets.MergeInfo(profile: Bridge.Profile, petId: string): { [string]: any }?
	local pet = profile.pets.owned[petId]
	if not pet then
		return nil
	end
	local petDef = Config.GetPet(pet.species)
	if petDef and petDef.role == "Harvester" then
		return nil -- no copies exist, so a Harvester cannot be merged (Essence, later)
	end
	local newLevel = pet.level + 1
	return {
		maxed = pet.level >= Config.PetMerge.maxLevel,
		need = pet.level < Config.PetMerge.maxLevel and Config.CopiesForLevel(newLevel) or 0,
		have = #spareCopies(profile.pets, petId, pet.species),
		cost = Config.PetMerge.coinsPerLevel * newLevel,
	}
end

-- Merges spare Level 1 copies into `petId`: exactly one level up, or nothing at all.
-- Every check comes first; the change is one step with no yields, so an interrupted or
-- invalid merge uses up nothing.
function Pets.Merge(player: Player, petId: any): Result
	if not Net.Allow(player, "merge") then
		return fail("rate_limited", "Slow down a little.")
	end
	local profile, pet, err = ownedPet(player, petId)
	if err then
		return err
	end
	local prof, p = profile :: Bridge.Profile, pet :: Bridge.Pet
	local def = Config.GetPet(p.species) :: Config.PetDef
	if def.role == "Harvester" then
		return fail("no_merge", "Harvesters can't be merged: there is only one of each. They will level up with Essence later.")
	end
	if p.level >= Config.PetMerge.maxLevel then
		return fail("max", def.name .. " is already Level 15.")
	end
	local newLevel = p.level + 1
	local need = Config.CopiesForLevel(newLevel)
	local spare = spareCopies(prof.pets, petId, p.species)
	if #spare < need then
		return fail("no_copies", string.format("Level %d needs %d spare Level 1 %s (you have %d). Locked, equipped, variant and Huge pets are never used.", newLevel, need, def.name, #spare))
	end
	local cost = Config.PetMerge.coinsPerLevel * newLevel
	if prof.economy.coins < cost then
		return fail("no_coins", string.format("Merging costs %d Coins (you have %d).", cost, prof.economy.coins))
	end
	prof.economy.coins -= cost
	for i = 1, need do
		prof.pets.owned[spare[i]] = nil
	end
	p.level = newLevel
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Log.Info("Pets", "u%d merged %s (%s) to level %d using %d copies", player.UserId, p.species, petId, newLevel, need)
	Analytics.Event(player, "PetMerged", 1, string.format("Level - %02d", newLevel), "Rarity - " .. def.rarity)
	return {
		ok = true,
		code = "merged",
		message = newLevel >= Config.PetMerge.maxLevel and (def.name .. " reached Level 15! Choose its special power.")
			or string.format("%s is now Level %d.", def.name, newLevel),
	}
end

-- The permanent Level 15 choice (1-3). Can be made once only.
function Pets.Choose(player: Player, petId: any, choice: any): Result
	if not Net.Allow(player, "merge") then
		return fail("rate_limited", "Slow down a little.")
	end
	local _profile, pet, err = ownedPet(player, petId)
	if err then
		return err
	end
	local p = pet :: Bridge.Pet
	local def = Config.GetPet(p.species) :: Config.PetDef
	local options = Config.PetChoices[def.effect]
	if p.level < Config.PetMerge.maxLevel then
		return fail("not_max", def.name .. " must reach Level 15 first.")
	end
	if p.choice ~= 0 then
		return fail("chosen", def.name .. "'s choice is already made. It is permanent.")
	end
	if not options or type(choice) ~= "number" or choice ~= math.floor(choice) or choice < 1 or choice > #options then
		return fail("bad_request", "That choice doesn't exist.")
	end
	p.choice = choice
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Log.Info("Pets", "u%d chose power %d for %s (%s)", player.UserId, choice, p.species, petId)
	Analytics.Event(player, "PetPowerChosen", 1, "Power - " .. def.effect .. choice)
	return { ok = true, code = "chosen", message = def.name .. ": " .. options[choice] }
end

-- Snapshot of the collection for the player's own UI (display only).
function Pets.Snapshot(player: Player): { any }
	local profile = Bridge.Get(player)
	local list = {}
	if not profile then
		return list
	end
	local order = {}
	for i, r in ipairs(Config.PetRarities) do
		order[r.id] = i
	end
	for id, pet in pairs(profile.pets.owned) do
		local def = Config.GetPet(pet.species) :: Config.PetDef
		local place = Pets.PlaceOf(profile.pets, id)
		table.insert(list, {
			place = place, -- "farm" | "with" | nil
			battle = place == "with", -- (older names for the same)
			restUntil = if RaidRest.Left(player, id) > 0 then workspace:GetServerTimeNow() + RaidRest.Left(player, id) else 0, -- Raid Recovery
			id = id,
			species = def.id,
			name = def.name,
			title = Config.PetTitle(def.name, pet.variant, pet.huge), -- D-111
			variant = pet.variant,
			huge = pet.huge,
			farmBoost = Pets.Boost(pet, "farm"),
			fightBoost = Pets.Boost(pet, "fight"),
			rarity = def.rarity,
			role = def.role,
			effect = def.effect,
			value = def.value,
			crop = def.crop,
			level = pet.level,
			choice = pet.choice,
			choices = Config.PetChoices[def.effect],
			merge = Pets.MergeInfo(profile, id),
			locked = pet.locked,
			equipped = place ~= nil,
			rank = order[def.rarity] or 0,
		})
	end
	table.sort(list, function(a, b)
		if a.equipped ~= b.equipped then
			return a.equipped
		end
		if a.rank ~= b.rank then
			return a.rank > b.rank
		end
		return (tonumber(a.id) or 0) < (tonumber(b.id) or 0)
	end)
	return list
end

-- What the menu needs beside the list: how full both places are, and a borrowed fighter.
function Pets.Places(player: Player): { farm: number, farmMax: number, with: number, lent: any }?
	local profile = Bridge.Get(player)
	if not profile then
		return nil
	end
	local borrowed = lent[player]
	local def = borrowed and Config.GetPet(borrowed.species)
	return {
		farm = #profile.pets.equipped,
		farmMax = Bridge.PetSlots(profile),
		with = if profile.pets.battle ~= "" then 1 else 0,
		lent = if borrowed and def then { species = def.id, name = def.name, level = borrowed.level } else nil,
	}
end

function Pets.Forget(player: Player)
	lent[player] = nil
	local home = bodies
	local mine = home and home:FindFirstChild(tostring(player.UserId))
	if mine then
		mine:Destroy()
	end
end

return Pets
