-- datamodel: Server (during a playtest, one player). Fix plan section 2: the two places "Your farm" and "With you",
-- old saves, and the borrowed fighter. Start with ServerStorage.UseTestStore = true (it stops on a real save).
local Players = game:GetService("Players")
local H = game:GetService("HttpService")
local hook = game:GetService("ServerStorage").GameplayTestHook
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local p = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
repeat task.wait(0.1) until p.Character and hook:Invoke("CombatState", p)
if hook:Invoke("Persistent") then return "STOPPED: real save" end
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	if not ok then table.insert(out, "FAIL " .. name .. (info ~= nil and (": " .. tostring(info)) or "")) end
end
local function data()
	for _ = 1, 60 do
		local ok, d = pcall(function() return H:JSONDecode(hook:Invoke("Data", p)) end)
		if ok and type(d) == "table" and d.pets then return d end
		task.wait(0.1)
	end
	error("no data")
end
local function inv(a, ...) return hook:Invoke(a, p, ...) end
local function place(id, where, swap) task.wait(0.22) return inv("Place", id, where, swap) end
local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end
local function waitFor(s, t) local c = os.clock() repeat if t() then return true end task.wait(0.05) until os.clock() - c > s return false end
local function farm() return table.concat(data().pets.equipped, ",") end
inv("ResetProfile") data() inv("TutorialSkip")
for id in pairs(data().pets.owned) do place(id, "store") end

-- 1. a new pet settles by itself; then the rules of both places
local hound = inv("GivePet", "GravelHound")
local crow = inv("GivePet", "AshCrow")
local d = data()
check("the first fighter goes with you, a second Raider waits", d.pets.battle == hound and #d.pets.equipped == 0, d.pets.battle .. " / " .. farm())
local w = {} for i, s in ipairs({ "TwigSquirrel", "DuskRabbit", "CloverHen" }) do w[i] = inv("GivePet", s) end
local badger = inv("GivePet", "BarkBadger")
check("the farm takes 3 Workers and a Guardian", farm() == table.concat({ w[1], w[2], w[3], badger }, ","), farm())
local bee = inv("GivePet", "EmberBee")
local r = place(bee, "farm") check("a fifth pet: full", r.code == "full" and #data().pets.equipped == 4, r.code)
r = place(bee, "farm", w[2]) check("swap: it takes that place", r.ok and farm() == table.concat({ w[1], bee, w[3], badger }, ","), r.code .. " " .. farm())
r = place(crow, "farm") check("a Raider cannot stand on the farm", r.code == "raider" and r.message == "Raiders go with you.", r.code)
r = place(bee, "with") check("a Worker cannot go with you", r.code == "farm_only", r.code)
r = place(crow, "with") check("with you is taken: full", r.code == "full", r.code)
r = place(badger, "with", hound) d = data()
check("a Guardian of the farm goes with you: the two trade places", r.ok and d.pets.battle == badger and farm() == table.concat({ w[1], bee, w[3], hound }, ","), farm())
r = place(crow, "with", badger) d = data()
check("a Raider from the collection: the old one goes to the collection", r.ok and d.pets.battle == crow and #d.pets.equipped == 4 and not table.find(d.pets.equipped, badger))
check("never in both places", not table.find(d.pets.equipped, d.pets.battle))
r = place(crow, "farm", hound) check("no Raider on the farm, also with a swap", r.code == "raider" and data().pets.battle == crow, r.code)
r = place(crow, "store") check("put away", r.ok and data().pets.battle == "")
for _, bad in ipairs({ { "999", "farm" }, { 5, "farm" }, { hound, "moon" }, { hound, 5 }, { hound, nil }, { string.rep("9", 400), "with" } }) do
	r = place(bad[1], bad[2]) check("nonsense is refused", not r.ok, r.code)
end
r = place(badger, "with", "999") check("a wrong swap id does no harm (the place is free)", r.ok and data().pets.battle == badger)
r = place(hound, "with", "999") check("a wrong swap id when it is full: full", r.code == "full", r.code)
inv("CombatSet", "foughtAgo", 0)
r = place(badger, "store") check("not during a fight", r.code == "fighting" and data().pets.battle == badger, r.code)
inv("CombatSet", "foughtAgo", 60)
-- 2. one Harvester
inv("SetLevel", 60) inv("SetCoins", 1e11)
place(w[1], "store")
local h1 = inv("BuyHarvester", "SilverStag").pet task.wait(1.05)
local h2 = inv("BuyHarvester", "OrbitBeaver").pet
check("the first Harvester works at once, the second waits", table.find(data().pets.equipped, h1) ~= nil and not table.find(data().pets.equipped, h2))
place(bee, "store")
r = place(h2, "farm") check("one Harvester at a time", r.code == "one_harvester", r.code)
r = place(h2, "farm", h1) check("... but they can swap", r.ok and table.find(data().pets.equipped, h2) ~= nil and not table.find(data().pets.equipped, h1), r.code)
-- 3. what the menu gets
local s = H:JSONDecode(inv("State"))
check("the state says how full both places are", s.petPlaces.farm == #data().pets.equipped and s.petPlaces.farmMax == Config.PetSlots and s.petPlaces.with == 1, H:JSONEncode(s.petPlaces))
local seen = {} for _, x in ipairs(s.pets) do seen[x.id] = x.place or "none" end
check("each pet tells its place", seen[badger] == "with" and seen[hound] == "farm" and seen[crow] == "none", H:JSONEncode(seen))
-- 4. the farm: the Guardian there is on duty, not the one with you; farm pets stand there
local onFarm = workspace.FarmPets:FindFirstChild(tostring(p.UserId))
check("Workers and Harvester have a place on the farm", onFarm ~= nil and #onFarm:GetChildren() == #data().pets.equipped - 1, onFarm and #onFarm:GetChildren())
check("nothing is tied to the player", p.Character:FindFirstChild("NightgardenPets") == nil)
inv("RaidReset") inv("Theft", "hold")
check("the Guardian of the farm answers a thief", waitFor(3, function() local x = inv("RaidState") return x and x.pet == hound end))
inv("RaidReset") inv("StealReset")
place(hound, "store") inv("Theft", "hold") task.wait(1.5)
check("the pet with you does not step in at home", (inv("RaidState") or {}).pet == nil)
inv("RaidReset") inv("StealReset")
-- 5. best pets
r = inv("EquipBest", "farm") task.wait(0.25) d = data()
check("best for farming: no Raider, one Harvester, four at most", r.ok and #d.pets.equipped <= 4 and not table.find(d.pets.equipped, crow), farm())
inv("SetPetLevel", crow, 9) task.wait(0.25)
r = inv("EquipBest", "fight") task.wait(0.25)
check("best for fighting: the strongest goes with you", r.ok and data().pets.battle == crow, r.code)
-- 6. the borrowed fighter
local before = H:JSONEncode(data().pets)
inv("CombatSet", "own") inv("CombatSet", "foughtAgo", 60)
check("only a fighter can be lent", inv("Lend", "TwigSquirrel", 5) == false and inv("Lend", "Nobody", 5) == false)
check("Lend works", inv("Lend", "FurnaceLion", 7) == true)
check("it fights beside you at once", waitFor(2, function() local c = inv("CombatState") return c.petId == "lent" and c.pet == "FurnaceLion" and c.petLevel == 7 end))
check("its id is no pet: not placed, merged or locked", not place("lent", "farm").ok and not inv("Merge", "lent").ok and not place("lent", "store").ok)
check("nothing is saved", H:JSONEncode(data().pets) == before)
s = H:JSONDecode(inv("State")) check("the menu is told", s.petPlaces.lent and s.petPlaces.lent.species == "FurnaceLion")
inv("CombatSet", "foughtAgo", 1) inv("Lend", nil)
check("EndLend: your own pet is back, also right after a fight", waitFor(2, function() return inv("CombatState").petId == crow end), inv("CombatState").petId)
-- 7. old saves (version 14 and older)
inv("Save")
local rec = H:JSONDecode(inv("Record")) rec.lock = nil
local function load(name, equipped, battle, extra, wantFarm, wantWith, version)
	local x = H:JSONDecode(H:JSONEncode(rec))
	x.schemaVersion = version or 14
	x.data.pets.owned, x.data.pets.nextId = {}, 20
	local kinds = { "GravelHound", "AshCrow", "TwigSquirrel", "BarkBadger", "RiptideEel", "SilverStag", "PermafrostMammoth" }
	for i, k in ipairs(kinds) do x.data.pets.owned[tostring(i)] = { species = k, level = i, locked = i == 2, obtainedAt = 5, choice = 0, variant = i == 5 and "Ruby" or "Normal", huge = i == 4 } end
	x.data.pets.equipped, x.data.pets.battle, x.data.pets.extraSlots = equipped, battle, extra
	inv("ResetProfile", H:JSONEncode(x)) local n = data().pets
	local kept = count(n.owned) == #kinds
	local v = version == 5 -- (saves this old had no variants and no Huge pets)
	for i, k in ipairs(kinds) do local o = n.owned[tostring(i)] kept = kept and o ~= nil and o.species == k and o.level == i and o.locked == (i == 2) and (v or (o.huge == (i == 4) and o.variant == (i == 5 and "Ruby" or "Normal"))) end
	check(name .. ": all pets kept", kept)
	check(name .. ": places", table.concat(n.equipped, ",") == wantFarm and n.battle == wantWith, table.concat(n.equipped, ",") .. " + " .. tostring(n.battle))
	check(name .. ": the bought place stays", n.extraSlots == (extra or 0), n.extraSlots)
end
load("marked Battle Pet", { "3", "1", "2", "4" }, "4", 0, "3,1", "4")
load("no mark: the first fighter", { "3", "2", "1", "6" }, "", 0, "3,1,6", "2")
load("a mark on a pet that was not out", { "3", "1" }, "7", 0, "3", "1")
load("five places, two Raiders", { "5", "2", "1", "3", "6" }, "2", 1, "1,3,6", "2")
load("only farm pets", { "3", "6" }, "", 0, "3,6", "")
load("nothing out", {}, "", 1, "", "")
load("nonsense", { "3", "3", "99", "3", "1" }, "banana", 0, "3", "1")
load("version 5", { "3", "2", "1" }, nil, nil, "3,1", "2", 5)
load("a new save stays as it is", { "3", "1" }, "2", 1, "3,1", "2", 15)
load("a new save with a pet in both places", { "3", "1", "2", "5" }, "1", 0, "3", "1", 15)
inv("ResetProfile")
table.insert(out, 1, string.format("pet_places: %d passed, %d failed", pass, fail))
return table.concat(out, "\n")
