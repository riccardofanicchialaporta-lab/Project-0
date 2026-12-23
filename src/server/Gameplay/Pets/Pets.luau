--!strict
-- Stage 8: eggs, hatching, the pet collection, equip/unequip and lock.
-- Every pet is created on the server by a server-side roll; the client only asks to hatch,
-- equip, unequip or lock, and every request is checked here against saved data.
-- Buying and hatching happen in one step with no yields between the checks, the Coin
-- charge and the new pet, so a hatch is all-or-nothing and cannot be repeated by spamming.
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local SignLook = require(game:GetService("ReplicatedStorage").Shared.Gameplay.SignLook)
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

local function isEquipped(pets: Bridge.PetsData, id: string): boolean
	return table.find(pets.equipped, id) ~= nil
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

-- Stage 14: the pet that fights beside this player, as (pet id, pet, definition). The marked
-- one if it is out, otherwise the first Guardian or Raider that is out. nil: no fighter out.
function Pets.BattlePet(pets: Bridge.PetsData, resting: ((id: string) -> boolean)?): (string?, Bridge.Pet?, Config.PetDef?)
	local function fighter(id: string): (Bridge.Pet?, Config.PetDef?)
		local pet = pets.owned[id]
		local def = pet and Config.GetPet(pet.species)
		if pet and def and def.class and not (resting and resting(id)) then
			return pet, def
		end
		return nil, nil
	end
	if pets.battle ~= "" and isEquipped(pets, pets.battle) then
		local pet, def = fighter(pets.battle)
		if pet then
			return pets.battle, pet, def
		end
	end
	for _, id in ipairs(pets.equipped) do
		local pet, def = fighter(id)
		if pet then
			return id, pet, def
		end
	end
	return nil, nil, nil
end

-- Every Guardian that is out, in the order they guard the farm: the ones that stay at home
-- first, the one that fights beside the player last.
function Pets.Guardians(pets: Bridge.PetsData): { string }
	local battle = Pets.BattlePet(pets)
	local out, last = {}, nil
	for _, id in ipairs(pets.equipped) do
		local pet = pets.owned[id]
		local def = pet and Config.GetPet(pet.species)
		if def and def.role == "Guardian" then
			if id == battle then
				last = id
			else
				table.insert(out, id)
			end
		end
	end
	if last then
		table.insert(out, last)
	end
	return out
end

-- Marks an owned, equipped Guardian or Raider as the Battle Pet. The caller refuses it during
-- a fight (Combat.Busy).
function Pets.SetBattle(player: Player, petId: any): Result
	if not Net.Allow(player, "petAction") then
		return fail("rate_limited", "Slow down a little.")
	end
	if type(petId) ~= "string" or #petId > 12 then
		return fail("bad_request", "That pet doesn't exist.")
	end
	local profile = Bridge.GetWritable(player)
	local pet = profile and profile.pets.owned[petId]
	if not profile or not pet then
		return fail("not_owned", "That pet doesn't exist.")
	end
	local def = Config.GetPet(pet.species) :: Config.PetDef
	if not def.class then
		return fail("no_fighter", def.name .. " is a farm pet. Only Guardians and Raiders fight.")
	end
	if not isEquipped(profile.pets, petId) then
		return fail("not_equipped", "Equip " .. def.name .. " first.")
	end
	profile.pets.battle = petId
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Pets.RefreshFollowers(player)
	return { ok = true, code = "battle", message = def.name .. " fights beside you now." }
end

------------------------------------------------------------------------------------------
-- Followers: a small placeholder ball per equipped pet, welded beside the character.
------------------------------------------------------------------------------------------
-- one spot per slot (4 base slots + the Robux slot, D-073), so followers never overlap
local FOLLOW_OFFSETS = {
	-- beside the player, never straight behind: a pet there would fill the camera (D-123)
	Vector3.new(4.4, 0.5, 1),
	Vector3.new(-4.4, 0.5, 1),
	Vector3.new(7.4, 0.5, 3.4),
	Vector3.new(-7.4, 0.5, 3.4),
	Vector3.new(10.2, 0.5, 1.2),
}
-- when each Worker effect takes hold (WorkerEffects header), said when the pet is equipped
local EFFECT_TIMING = {
	growth = "Crops you plant from now on grow faster.",
	size = "Crops you plant from now on grow bigger.",
	mutation = "Crops you plant from now on mutate more often.",
	yield = "Your harvests can give an extra crop.",
	sell = "Your crops sell for more at the Market.",
}

function Pets.RefreshFollowers(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root then
		return
	end
	local old = character:FindFirstChild("NightgardenPets")
	if old then
		old:Destroy()
	end
	local profile = Bridge.Get(player)
	if not profile or #profile.pets.equipped == 0 then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "NightgardenPets"
	local battle = Pets.BattlePet(profile.pets)
	for slot, id in ipairs(profile.pets.equipped) do
		local pet = profile.pets.owned[id]
		local def = pet and Config.GetPet(pet.species)
		-- the Battle Pet has its own body (Combat/BattlePet), and the other Guardians stand on
		-- the farm (Combat/Guardians), so neither is shown a second time here
		if def and id ~= battle and def.role ~= "Guardian" then
			local ball = Instance.new("Part")
			ball.Name = "Pet_" .. id
			ball.Shape = Enum.PartType.Ball
			ball.Size = Vector3.new(1.8, 1.8, 1.8) * (if pet.huge then Config.PetVariants.huge.scale else 1)
			ball.Color = def.color
			ball.Material = Enum.Material.SmoothPlastic
			ball.CanCollide = false
			ball.CanQuery = false
			ball.CanTouch = false
			ball.Massless = true
			ball.CFrame = root.CFrame * CFrame.new(FOLLOW_OFFSETS[slot] or Vector3.new(0, 1, 3))
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = ball
			weld.Parent = ball
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(120, 22)
			bb.StudsOffset = Vector3.new(0, if pet.huge then 4.4 else 2.4, 0)
			bb.MaxDistance = 60
			bb.PlayerToHideFrom = player -- your own pets: you know them, and the names lay over your screen
			bb.Parent = ball
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 1)
			SignLook.Dress(t, nil, 2)
			t.TextScaled = true
			t.Text = Config.PetTitle(def.name, pet.variant, pet.huge)
			t.Parent = bb
			BattlePet.Dress({ ball }, pet.variant)
			BattlePet.Mark(ball, pet.species, pet.variant, if pet.huge then Config.PetVariants.huge.scale else 1, true)
			ball.Parent = folder
		end
	end
	folder.Parent = character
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
	if #profile.pets.equipped < Bridge.PetSlots(profile) then
		table.insert(profile.pets.equipped, id)
	end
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
	if #profile.pets.equipped < Bridge.PetSlots(profile) and not (def.role == "Harvester" and Pets.HarvesterOut(profile.pets)) then
		table.insert(profile.pets.equipped, id)
	end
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
	local out = isEquipped(profile.pets, id)
	return {
		ok = true,
		code = "fighter",
		message = out and (def.name .. " is yours! It fights beside you.") or (def.name .. " is yours! Your pet slots are full: put it out in your pet list."),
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
	local out = false
	if #profile.pets.equipped < Bridge.PetSlots(profile) and not Pets.HarvesterOut(profile.pets) then
		table.insert(profile.pets.equipped, id) -- straight to work if a slot is free
		out = true
	end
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
-- Equip / unequip / lock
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

function Pets.Equip(player: Player, petId: any): Result
	if not Net.Allow(player, "petAction") then
		return fail("rate_limited", "Slow down a little.")
	end
	local profile, pet, err = ownedPet(player, petId)
	if err then
		return err
	end
	local pets = (profile :: Bridge.Profile).pets
	if isEquipped(pets, petId) then
		return fail("already", "That pet is already equipped.")
	end
	local slots = Bridge.PetSlots(profile :: Bridge.Profile)
	if #pets.equipped >= slots then
		return fail("slots", string.format("All %d pet slots are full. Unequip a pet first.", slots))
	end
	local def = Config.GetPet((pet :: Bridge.Pet).species) :: Config.PetDef
	if def.role == "Harvester" then
		local _, other = Pets.HarvesterOut(pets)
		if other then
			return fail("one_harvester", string.format("Only one Harvester works at a time. Put %s away first.", other.name))
		end
	end
	table.insert(pets.equipped, petId)
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Pets.RefreshFollowers(player)
	if def.role == "Harvester" then
		return { ok = true, code = "equipped", message = def.name .. " is out. It pulls ripe crops on your farm while you are in the game." }
	end
	if def.role == "Guardian" then
		return { ok = true, code = "equipped", message = def.name .. " guards your farm. It fights thieves while you are in the game." }
	elseif def.role == "Raider" then
		return { ok = true, code = "equipped", message = def.name .. " is out. It fights with its own move." }
	end
	local timing = EFFECT_TIMING[def.effect]
	return { ok = true, code = "equipped", message = def.name .. " is helping on your farm." .. (timing and (" " .. timing) or "") }
end

function Pets.Unequip(player: Player, petId: any): Result
	if not Net.Allow(player, "petAction") then
		return fail("rate_limited", "Slow down a little.")
	end
	local profile, _pet, err = ownedPet(player, petId)
	if err then
		return err
	end
	local pets = (profile :: Bridge.Profile).pets
	local index = table.find(pets.equipped, petId)
	if not index then
		return fail("not_equipped", "That pet isn't equipped.")
	end
	table.remove(pets.equipped, index)
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Pets.RefreshFollowers(player)
	return { ok = true, code = "unequipped", message = "" }
end

-- "Best for farming" / "Best for fighting" (PET_CATALOGUE 6): puts the best of your own pets out.
--   farm   your best Harvester, then the Workers that together fill the most of the effect limits
--   fight  your strongest Guardians and Raiders; the strongest one fights beside you
-- Free places keep the pets that were out before. Changes nothing but the list of pets that are out.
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

	local out: { string } = {}
	if goal == "fight" then
		for i = 1, math.min(slots, #fighters) do
			out[i] = fighters[i].id
		end
		if #out == 0 then
			return fail("none", "You have no fighter yet. Guardians and Raiders hatch from eggs.")
		end
	else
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
	end
	for _, id in ipairs(pets.equipped) do
		local pet = pets.owned[id]
		local def = pet and Config.GetPet(pet.species)
		if #out < slots and def and not table.find(out, id) and not (goal == "farm" and def.role == "Harvester") then
			table.insert(out, id)
		end
	end
	pets.equipped = out
	if goal == "fight" then
		pets.battle = out[1]
	end
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Pets.RefreshFollowers(player)
	return { ok = true, code = "best", message = if goal == "farm" then "Your best farm pets are out!" else "Your strongest fighters are out!" }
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
		if id ~= targetId and pet.species == species and pet.level == 1 and not pet.locked and not isEquipped(pets, id) and pet.variant == "Normal" and not pet.huge then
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
	local battle = Pets.BattlePet(profile.pets)
	for id, pet in pairs(profile.pets.owned) do
		local def = Config.GetPet(pet.species) :: Config.PetDef
		table.insert(list, {
			battle = id == battle,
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
			equipped = isEquipped(profile.pets, id),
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

-- Followers come back every time the character respawns (one watcher per player).
local watching: { [Player]: RBXScriptConnection } = {}
function Pets.Watch(player: Player)
	if not watching[player] then
		watching[player] = player.CharacterAdded:Connect(function()
			task.defer(Pets.RefreshFollowers, player)
		end)
	end
	if player.Character then
		Pets.RefreshFollowers(player)
	end
end

function Pets.Forget(player: Player)
	local c = watching[player]
	if c then
		c:Disconnect()
		watching[player] = nil
	end
end

return Pets
