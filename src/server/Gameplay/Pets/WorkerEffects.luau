--!strict
-- Stage 9: what a player's equipped Worker pets do to their Crop Farm.
-- Computed on the server from SAVED data only (the equipped list), never from the client.
-- Same-effect Workers stack with diminishing returns, then each effect is capped
-- (Config.WorkerDiminishing, Config.WorkerCaps), so no number of pets can run away.
-- Effects are applied at the moment they matter and stored with the result:
--   growth, size, mutation -> when a crop is planted (saved on the tile)
--   yield                  -> when a crop is harvested
--   sell                   -> when crops are sold
-- so unequipping later never changes a crop that already exists.
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local RaidRest = require(script.Parent.RaidRest)

local WorkerEffects = {}

export type Effects = { growth: number, size: number, yield: number, mutation: number, sell: number }

function WorkerEffects.None(): Effects
	return { growth = 0, size = 0, yield = 0, mutation = 0, sell = 0 }
end

-- Pure: the effects of a list of pet species on one crop. Every Worker helps every crop; on
-- its favourite crop its value counts Config.WorkerFavoriteMult times (D-089). With no crop
-- given (HUD summary) the plain values are used.
-- Each entry is a species id, or { species, level, variant?, huge? } (Stage 10: each level
-- above 1 adds Config.PetMerge.levelBonus of the starting value; D-111: a variant or Huge pet
-- adds its whole farm boost on top). The caps below still hold.
function WorkerEffects.Compute(species: { any }, cropId: string?): Effects
	local byEffect: { [string]: { number } } = {}
	for _, entry in ipairs(species) do
		local id = type(entry) == "table" and entry.species or entry
		local level = type(entry) == "table" and entry.level or 1
		local def = Config.GetPet(id)
		if def and def.role == "Worker" and (Config.WorkerCaps :: any)[def.effect] then
			local list = byEffect[def.effect]
			if not list then
				list = {}
				byEffect[def.effect] = list
			end
			local value = def.value * (1 + Config.PetMerge.levelBonus * (level - 1))
			if type(entry) == "table" then
				value *= 1 + Config.PetBoost(entry.variant, entry.huge, "farm") -- D-111: the whole boost
			end
			table.insert(list, (cropId ~= nil and def.crop == cropId) and value * Config.WorkerFavoriteMult or value)
		end
	end
	local out = WorkerEffects.None()
	for effect, values in pairs(byEffect) do
		table.sort(values, function(a, b)
			return a > b
		end)
		local total, weight = 0, 1
		for _, v in ipairs(values) do
			total += v * weight
			weight *= Config.WorkerDiminishing
		end
		(out :: any)[effect] = math.min(total, (Config.WorkerCaps :: any)[effect])
	end
	return out
end

local function equippedSpecies(player: Player): { any }
	local profile = Bridge.Get(player)
	local species = {}
	if profile then
		for _, id in ipairs(profile.pets.equipped) do
			local pet = profile.pets.owned[id]
			if pet then
				table.insert(species, { id = id, species = pet.species, level = pet.level, choice = pet.choice, variant = pet.variant, huge = pet.huge })
			end
		end
	end
	return species
end

-- Level 15 powers of the pets on the farm, as a set like { growth1 = true, sell3 = true }. Guardians
-- there and the Raider that goes with the player count too ({ guardian1, raider2 ... }): those work in farm raids only (Stage 14).
function WorkerEffects.Perks(player: Player): { [string]: boolean }
	local out = {}
	local list = equippedSpecies(player)
	local profile = Bridge.Get(player)
	local with = profile and profile.pets.owned[profile.pets.battle]
	local withDef = with and Config.GetPet(with.species)
	if profile and with and withDef and withDef.role == "Raider" then -- (a Guardian's power is for the farm it stands on)
		table.insert(list, { id = profile.pets.battle, species = with.species, level = with.level, choice = with.choice })
	end
	for _, e in ipairs(list) do
		local def = Config.GetPet(e.species)
		if def and def.role ~= "Harvester" and e.level >= Config.PetMerge.maxLevel and e.choice > 0 and RaidRest.Left(player, e.id) <= 0 then
			out[def.effect .. e.choice] = true
		end
	end
	return out
end

-- The species that are out now, as a set (Pets/WorkerSpecials).
function WorkerEffects.Out(player: Player): { [string]: boolean }
	local out = {}
	for _, e in ipairs(equippedSpecies(player)) do
		out[e.species] = true
	end
	return out
end

-- Lagoon Koi (Stage 14): an extra crop is always Large or bigger while it is out.
function WorkerEffects.BigExtra(player: Player): boolean
	for _, e in ipairs(equippedSpecies(player)) do
		if Config.BigExtraPets[e.species] then
			return true
		end
	end
	return false
end

-- The effects of this player's currently equipped pets (on cropId, if given).
function WorkerEffects.For(player: Player, cropId: string?): Effects
	return WorkerEffects.Compute(equippedSpecies(player), cropId)
end

-- Does an equipped Worker love this crop? (A heart shows on its tiles.)
function WorkerEffects.Loves(player: Player, cropId: string): boolean
	for _, e in ipairs(equippedSpecies(player)) do
		local def = Config.GetPet(e.species)
		if def and def.role == "Worker" and def.crop == cropId then
			return true
		end
	end
	return false
end

-- Readable lines such as "+10% faster growth", for the HUD.
function WorkerEffects.Describe(e: Effects): { string }
	local out = {}
	for _, effect in ipairs({ "growth", "size", "yield", "mutation", "sell" }) do
		local v = (e :: any)[effect]
		if v > 0 then
			local text = string.format("+%d%% %s", math.floor(v * 100 + 0.5), Config.WorkerEffectNames[effect])
			if v >= (Config.WorkerCaps :: any)[effect] - 1e-9 then
				text ..= " (max)"
			end
			table.insert(out, text)
		end
	end
	return out
end

return WorkerEffects
