--!strict
-- Stage 2: the saved player-data schema version and its migrations.
--
-- Every saved record carries `schemaVersion`. When the shape of saved data changes:
--   1. raise Schema.Version by one;
--   2. add Migrations[old] = function(data) ... end that upgrades data from `old` to `old + 1`;
--   3. never edit an old migration once it has shipped.
-- On load, migrations run in order from the record's version up to Schema.Version. A record
-- written by a NEWER version than this server understands is opened read-only, so an old
-- server can never overwrite data it does not understand.
--
-- The contents of each section (farming, economy, progression, pets) are cleaned by the
-- normalizers in PlayerDataBridge, which rebuild them from known fields only.
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)

local Schema = {}

Schema.Version = 15

function Schema.NewData(now: number): { [string]: any }
	return { meta = { createdAt = now } }
end

Schema.Migrations = {
	-- v1 -> v2 (Stage 8): the pet collection section was added.
	[1] = function(data: { [string]: any }): { [string]: any }
		if type(data.pets) ~= "table" then
			data.pets = { version = 1, nextId = 1, owned = {}, equipped = {} }
		end
		return data
	end,
	-- v2 -> v3 (Stage 9A): first-session tutorial and player settings. Players who already
	-- played before the tutorial existed skip it (TUTORIAL.md section 7).
	[2] = function(data: { [string]: any }): { [string]: any }
		if type(data.tutorial) ~= "table" then
			data.tutorial = { version = 1, step = 0, done = true }
		end
		return data
	end,
	-- v3 -> v4 (Stage 9C): Field Guide, daily gift and tasks, stats. The Field Guide starts
	-- with what the player already has, so old players don't lose credit for past finds.
	[3] = function(data: { [string]: any }): { [string]: any }
		if type(data.social) ~= "table" then
			local crops, pets = {}, {}
			local inv = type(data.economy) == "table" and data.economy.inventory
			if type(inv) == "table" then
				for key in pairs(inv) do
					if type(key) == "string" then
						crops[key] = true
					end
				end
			end
			local owned = type(data.pets) == "table" and data.pets.owned
			if type(owned) == "table" then
				for _, pet in pairs(owned) do
					if type(pet) == "table" and type(pet.species) == "string" then
						pets[pet.species] = true
					end
				end
			end
			data.social = { version = 1, guide = { crops = crops, pets = pets, claimed = {} } }
		end
		return data
	end,
	-- v4 -> v5 (Stage 16): Harvester pets and Glim's later lessons. Old players have no
	-- Harvester, so nothing is added to their pets; the list of lessons they have seen starts
	-- empty. Anything odd in an old record (a second Harvester out at once, unknown lesson
	-- names) is cleaned by the normalizers in PlayerDataBridge when the record loads.
	[4] = function(data: { [string]: any }): { [string]: any }
		if type(data.settings) ~= "table" then
			data.settings = { version = 1 }
		end
		if type(data.settings.lessons) ~= "table" then
			data.settings.lessons = {}
		end
		return data
	end,
	-- v5 -> v6 (Stage 14): Guardian and Raider pets. `battle` is the pet id marked to fight
	-- beside the player ("" = the first fighter that is out); `freeFighter` is true once the
	-- free Level 5 fighter was given. Nobody has it yet, so old players are offered it too.
	[5] = function(data: { [string]: any }): { [string]: any }
		if type(data.pets) == "table" then
			data.pets.battle = ""
			data.pets.freeFighter = false
		end
		return data
	end,
	-- v6 -> v7 (Stage 15): the "duel offers" setting (on) and the count of duel prizes today.
	[6] = function(data: { [string]: any }): { [string]: any }
		if type(data.settings) == "table" then
			data.settings.duelOffers = true
		end
		if type(data.social) == "table" then
			data.social.duels = { day = 0, wins = 0 }
		end
		return data
	end,
	-- v7 -> v8 (Stage 17): Arena matches that gave a prize today, and lifetime Arena wins.
	[7] = function(data: { [string]: any }): { [string]: any }
		if type(data.social) == "table" then
			data.social.arena = { day = 0, paid = 0, wins = 0 }
		end
		return data
	end,
	-- v8 -> v9 (Stage 22): trait cards. Nobody has any yet: an old player who is already past a
	-- milestone (Level 10, 20, ...) is offered those cards after loading, one at a time.
	[8] = function(data: { [string]: any }): { [string]: any }
		if type(data.progression) == "table" then
			data.progression.traits = {}
			data.progression.traitPicks = {}
			data.progression.traitResets = 0
		end
		return data
	end,
	-- v9 -> v10 (D-111): pet variants and Huge. Every pet that already exists is Normal and not
	-- Huge. Unknown or broken values are cleaned to the same by the pet normalizer on load.
	[9] = function(data: { [string]: any }): { [string]: any }
		local owned = type(data.pets) == "table" and data.pets.owned
		if type(owned) == "table" then
			for _, pet in pairs(owned) do
				if type(pet) == "table" then
					pet.variant = "Normal"
					pet.huge = false
				end
			end
		end
		return data
	end,
	-- v10 -> v11 (Stage 24B, D-114): codes, Robux purchases and the Moonlit look. The new
	-- `store` section starts empty. Raising the version keeps older servers read-only for this
	-- record, so they can never drop purchase ids or Moonlit crops they do not understand.
	[10] = function(data: { [string]: any }): { [string]: any }
		if type(data.store) ~= "table" then
			data.store = { version = 1, codes = {}, receipts = {}, fighters = {}, credits = {} }
		end
		return data
	end,
	-- v11 -> v12 (D-123): the Fight Luck bar replaces the dice. Old players start with a full bar.
	[11] = function(data: { [string]: any }): { [string]: any }
		if type(data.pets) == "table" then
			data.pets.luck = 1000
		end
		return data
	end,
	-- v12 -> v13 (D-128, D-130): the bots' ranks (paid with Coins) and free planting. An older server
	-- would drop both, so it must open these records read-only. PlayerDataBridge fills in the rest;
	-- land bought before is turned into the new steps there (farming.landVersion).
	[12] = function(data: { [string]: any }): { [string]: any }
		return data
	end,
	-- v13 -> v14 (finish plan part 7): looks (owned, worn, growth boost) and the season. Both start empty.
	-- Raising the version keeps older servers from dropping looks that were paid for.
	[13] = function(data: { [string]: any }): { [string]: any }
		if type(data.looks) ~= "table" then
			data.looks = { version = 1, owned = {}, worn = {}, boost = 0 }
		end
		if type(data.season) ~= "table" then
			data.season = { version = 1, id = 0, points = 0, pass = false, free = {}, paid = {}, day = 0, today = {} }
		end
		return data
	end,
	-- v14 -> v15 (fix plan section 2): two places instead of shared slots. `equipped` is now the farm list and
	-- `battle` the one pet that goes with the player (never in both). The old Battle Pet (the marked one if it
	-- was out, else the first fighter that was out) goes with the player; the others stay on the farm in their
	-- order, except Raiders: those wait in the collection. No pet is touched itself.
	[14] = function(data: { [string]: any }): { [string]: any }
		local pets = data.pets
		if type(pets) ~= "table" or type(pets.equipped) ~= "table" or type(pets.owned) ~= "table" then
			return data
		end
		local function kind(id: any): any
			local pet = if type(id) == "string" then pets.owned[id] else nil
			return if type(pet) == "table" then Config.GetPet(pet.species) else nil
		end
		local function fights(id: any): boolean
			local def = kind(id)
			return def ~= nil and def.class ~= nil
		end
		local with = ""
		if fights(pets.battle) and table.find(pets.equipped, pets.battle) then
			with = pets.battle
		else
			for _, id in ipairs(pets.equipped) do
				if fights(id) then
					with = id
					break
				end
			end
		end
		local farm = {}
		for _, id in ipairs(pets.equipped) do
			local def = kind(id)
			if id ~= with and def and def.role ~= "Raider" then
				table.insert(farm, id)
			end
		end
		pets.equipped, pets.battle = farm, with
		return data
	end,
} :: { [number]: ({ [string]: any }) -> { [string]: any } }

-- Upgrades `data` from version `from` to Schema.Version. Returns the upgraded data.
function Schema.Migrate(data: any, from: number): { [string]: any }
	if type(data) ~= "table" then
		data = {}
	end
	if type(data.meta) ~= "table" then
		data.meta = {}
	end
	for v = math.max(1, math.floor(from)), Schema.Version - 1 do
		local step = Schema.Migrations[v]
		if step then
			data = step(data)
		end
	end
	return data
end

return Schema
