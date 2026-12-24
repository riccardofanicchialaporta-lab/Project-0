-- datamodel: Server (during a playtest, one player). Stage 14: the catalogue, the four eggs, the
-- free Level 5 fighter, the Battle Pet, the save (version 7) and bad input.
-- It RESETS the test player's data, so it stops unless the in-memory store is on
-- (ServerStorage attribute UseTestStore = true before the playtest starts).
local Players = game:GetService("Players")
local H = game:GetService("HttpService")
local hook = game:GetService("ServerStorage").GameplayTestHook
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local C = Config.Combat
local p = Players:GetPlayers()[1]
if hook:Invoke("Persistent") then
	return "STOPPED: this playtest uses the real save. Set ServerStorage.UseTestStore = true first."
end
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	if not ok or info ~= nil then
		table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
	end
end
local function data() -- waits until the data is loaded (after a reset or a rejoin)
	for _ = 1, 60 do
		local ok, d = pcall(function() return H:JSONDecode(hook:Invoke("Data", p)) end)
		if ok and type(d) == "table" and d.pets then return d end
		task.wait(0.1)
	end
	error("the data did not load")
end
local function shown() data() return H:JSONDecode(hook:Invoke("State", p)) end
local function slow(action, ...) task.wait(0.22) return hook:Invoke(action, p, ...) end -- petAction: 0.2 s
local function code(r) return type(r) == "table" and r.code or tostring(r) end
local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end
local function reset(record) hook:Invoke("ResetProfile", p, record) return data() end

------------------------------------------------------------------------------------------
-- 1. The catalogue
------------------------------------------------------------------------------------------
local roles, problems, inEggs = {}, {}, {}
for _, eggId in ipairs(Config.EggOrder) do
	local egg = Config.Eggs[eggId]
	local total = 0
	for _, o in ipairs(egg.odds) do
		total += o.weight
		local def = Config.Pets[o.pet]
		if not def then table.insert(problems, "no pet " .. o.pet) continue end
		if inEggs[o.pet] then table.insert(problems, o.pet .. " is in two eggs") end
		inEggs[o.pet] = true
		roles[def.role] = (roles[def.role] or 0) + 1
		if def.role == "Worker" then
			if def.value <= 0 or not Config.WorkerEffectNames[def.effect] then table.insert(problems, o.pet .. " has no farm power") end
			if def.class or (def.crop ~= "" and not Config.Crops[def.crop]) then table.insert(problems, o.pet .. " crop or class") end
		else
			local move, ult = C.petMoves[def.move or ""], C.ultimates[def.ultimate or ""]
			if not C.classes[def.class or ""] or not move or not ult or not C.pets[o.pet] then table.insert(problems, o.pet .. " fighter fields") end
			if move and (not move.says or #move.says == 0) then table.insert(problems, move.id .. " says nothing") end
		end
		if not C.rarityBonus[def.rarity] then table.insert(problems, o.pet .. " rarity") end
	end
	check(egg.name .. ": the chances add to 100", total == 100, total)
end
check("no mistakes in the pet list", #problems == 0, #problems > 0 and table.concat(problems, "; ") or nil)
check("Meadow Egg has 10 pets, the next seven 9, the last four 8 (Stage 22)", (function()
	for i, id in ipairs(Config.EggOrder) do
		if #Config.Eggs[id].odds ~= (i == 1 and 10 or i <= 8 and 9 or 8) then return false end
	end
	return #Config.EggOrder == 12
end)())
check("105 egg pets: 45 Workers, 30 Guardians, 30 Raiders (Stage 22)", count(inEggs) == 105 and roles.Worker == 45 and roles.Guardian == 30 and roles.Raider == 30, string.format("%d: %s/%s/%s", count(inEggs), tostring(roles.Worker), tostring(roles.Guardian), tostring(roles.Raider)))
local ultUsers, shared = {}, {}
for _, id in ipairs(C.allPets) do
	local u = C.pets[id].ultimate
	if ultUsers[u] then table.insert(shared, u) end
	ultUsers[u] = true
end
check("every fighter has its own ultimate", #shared == 0 and count(ultUsers) == #C.allPets, #C.allPets)
for _, eggId in ipairs(Config.EggOrder) do -- the exact roll, walked over 10,000 even steps
	local egg, got, off = Config.Eggs[eggId], {}, 0
	for i = 0, 9999 do
		local s = hook:Invoke("RollEgg", nil, eggId, (i + 0.5) / 10000)
		got[s] = (got[s] or 0) + 1
	end
	for _, o in ipairs(egg.odds) do off = math.max(off, math.abs((got[o.pet] or 0) - o.weight * 100)) end
	check(egg.name .. ": every pet comes out exactly as often as shown", off <= 1, off > 1 and off or nil)
end

------------------------------------------------------------------------------------------
-- 2. Eggs: Level, Coins, bad names
------------------------------------------------------------------------------------------
reset()
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetCoins", p, 1e6)
local function hatch(id, roll) task.wait(1.05) return hook:Invoke("Hatch", p, id, roll) end -- hatch: 1 s
for _, id in ipairs({ "DuskEgg", "ThicketEgg", "TideEgg" }) do
	local egg = Config.Eggs[id]
	hook:Invoke("SetLevel", p, egg.level - 1)
	local before = data().economy.coins
	local r = hatch(id, 0)
	check(egg.name .. ": refused one Level too early, nothing paid", code(r) == "level" and data().economy.coins == before, code(r))
	hook:Invoke("SetLevel", p, egg.level)
	r = hatch(id, 0)
	local d = data()
	local newest = d.pets.owned[tostring(d.pets.nextId - 1)]
	check(egg.name .. ": hatches at its Level for its price", r.ok and d.economy.coins == before - egg.price and newest.species == egg.odds[1].pet, newest and newest.species)
end
hook:Invoke("SetCoins", p, Config.Eggs.TideEgg.price - 1)
check("Tide Egg with one Coin too few is refused", code(hatch("TideEgg", 0)) == "coins" and data().economy.coins == Config.Eggs.TideEgg.price - 1)
for _, bad in ipairs({ "NoEgg", 5, true, "" }) do
	check("a wrong egg name is refused: " .. tostring(bad), code(hook:Invoke("Hatch", p, bad)) == "bad_egg")
end

------------------------------------------------------------------------------------------
-- 3. The free fighter
------------------------------------------------------------------------------------------
reset()
hook:Invoke("SetLevel", p, 5)
check("no offer while the tutorial runs", shown().fighterOffer == false)
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetLevel", p, 4)
check("Level 4: no offer", shown().fighterOffer == false)
check("Level 4: asking anyway is refused", code(slow("FreeFighter", "AshCrow")) == "level")
hook:Invoke("SetLevel", p, 5)
check("Level 5: the offer is there", shown().fighterOffer == true)
local gifts = data().pets.owned -- the tutorial's gift pet
local base = count(gifts)
for _, bad in ipairs({ "StormtideGull", "", 7, true, "gravelhound" }) do
	check("a wrong choice is refused: " .. tostring(bad), code(slow("FreeFighter", bad)) == "bad_request")
end
check("nothing was given for the wrong choices", count(data().pets.owned) == base)
hook:Invoke("Rejoin", p, 0)
check("not picked yet: offered again after a rejoin", shown().fighterOffer == true)
local r = slow("FreeFighter", "AshCrow")
local d = data()
local crowId = r.pet
check("the pick gives exactly that pet, Level 1, and it goes with you", r.ok and d.pets.owned[crowId].species == "AshCrow" and d.pets.owned[crowId].level == 1 and d.pets.battle == crowId, code(r))
check("a second pick is refused", code(slow("FreeFighter", "GravelHound")) == "already" and count(data().pets.owned) == base + 1)
hook:Invoke("Rejoin", p, 0)
check("after a rejoin: no second offer, no second pet", shown().fighterOffer == false and code(slow("FreeFighter", "GravelHound")) == "already" and count(data().pets.owned) == base + 1)

------------------------------------------------------------------------------------------
-- 4. The Battle Pet
------------------------------------------------------------------------------------------
local function fights(want) -- what fights beside the player (the server looks at it every frame)
	local s
	for _ = 1, 30 do
		s = hook:Invoke("CombatState", p)
		if s and s.petId == want then break end
		task.wait(0.1)
	end
	return s or {}
end
local s = fights(crowId)
check("the fighter with you fights beside you", s.petId == crowId, s.petId)
check("class: Ash Crow is Balanced", s.class == "Balanced", s.class)
local function give(species) return hook:Invoke("GivePet", p, species) end
local boar, worker = give("ThornbackBoar"), give("TwigSquirrel")
local eel, gull = give("RiptideEel"), give("StormtideGull")
d = data()
check("the farm fills by itself, one fighter with you", #d.pets.equipped >= 2 and d.pets.battle == crowId, #d.pets.equipped .. " + " .. tostring(d.pets.battle)) -- (places: pet_places_server)
check("a farm pet cannot go with you", code(slow("Battle", worker)) == "farm_only")
for _, bad in ipairs({ "999", 12, true, string.rep("9", 400) }) do
	check("a wrong pet id is refused", slow("Battle", bad).ok == false)
end
check("choosing the boar works", slow("Battle", boar).ok == true)
s = fights(boar)
check("the boar fights now, and its class comes with it (Heavy)", s.petId == boar and s.class == "Heavy", tostring(s.petId) .. " " .. tostring(s.class))
hook:Invoke("Rejoin", p, 0)
check("the choice is saved", data().pets.battle == boar and fights(boar).petId == boar)
slow("Unequip", boar)
task.wait(0.4)
check("put away: nobody is with you", hook:Invoke("CombatState", p).petId == nil or hook:Invoke("CombatState", p).petId == "", hook:Invoke("CombatState", p).petId)
slow("Battle", boar)
check("with you again", fights(boar).petId == boar)
hook:Invoke("SetPetLevel", p, boar, 15, 1)
task.wait(0.3)
s = fights(boar)
check("the pet's level counts", s.petLevel == 15, s.petLevel)

------------------------------------------------------------------------------------------
-- 5. Level 15 powers, and no farm power from fighters
------------------------------------------------------------------------------------------
slow("Place", boar, "farm") -- a Guardian's power counts on your farm, a Raider's when it is with you
slow("Place", crowId, "with")
local hold = hook:Invoke("HoldSeconds", p, "Normal")
check("Guardian choice 1: a grab takes 0.5 s longer", math.abs(hold.owner - (Config.Steal.holdSeconds + 0.5)) < 0.001, hold.owner)
hook:Invoke("SetPetLevel", p, crowId, 15, 2)
hold = hook:Invoke("HoldSeconds", p, "Normal")
check("Raider choice 2: the thief grabs 0.3 s faster", math.abs(hold.both - (Config.Steal.holdSeconds + 0.2)) < 0.001, hold.both)
local with = hook:Invoke("Effects", p, "Emberroot")
slow("Unequip", worker)
for id in pairs(gifts) do slow("Unequip", id) end
local without = hook:Invoke("Effects", p, "Emberroot")
check("fighters give no farm power, the Worker does", with.yield > 0 and without.yield == 0 and without.growth == 0 and without.sell == 0)

------------------------------------------------------------------------------------------
-- 6. Saves: version 7, an old version 5 save, and a save with nonsense in it
------------------------------------------------------------------------------------------
hook:Invoke("Save", p)
local rec = H:JSONDecode(hook:Invoke("Record", p))
check("a new save is written as the current version", rec.schemaVersion >= 7, rec.schemaVersion)
local owned, coins = count(rec.data.pets.owned), rec.data.economy.coins
rec.lock = nil
rec.schemaVersion = 5
rec.data.pets.battle, rec.data.pets.freeFighter = nil, nil
d = reset(H:JSONEncode(rec))
check("a version 5 save loads: pets, Level and Coins are kept", count(d.pets.owned) == owned and d.economy.coins == coins and d.progression.level == 5)
check("a version 5 player is offered the free fighter once", d.pets.freeFighter == false and d.pets.battle ~= "" and shown().fighterOffer == true) -- (the fighter that was out goes with you now)
hook:Invoke("Save", p)
rec = H:JSONDecode(hook:Invoke("Record", p))
rec.lock = nil
rec.data.pets.battle, rec.data.pets.freeFighter = worker, "yes"
d = reset(H:JSONEncode(rec))
check("nonsense in a save is cleaned (a farm pet as Battle Pet)", d.pets.battle == "" and d.pets.freeFighter == false)

reset()
table.insert(out, 1, string.format("stage14_pets: %d passed, %d failed", pass, fail))
return table.concat(out, "\n")
