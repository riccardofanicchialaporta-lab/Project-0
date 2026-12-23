-- datamodel: Server (during a playtest, one player). D-111, D-123: pet variants, Huge and hatching
-- with the Fight Luck bar. Luck by Level and bar, a hatch empties the bar (a refused one keeps it),
-- what fills it (hits stop at half, results fill it, the same two players count once in 10 minutes),
-- the save step 11 -> 12, odds that add up and keep their
-- floors, 100,000 simulated rolls at luck x1 and x4.6 (nothing saved), variant and Huge saved
-- and migrated (version 9 -> 10), farm boost in full, fight boost capped at +35% (pet move on a
-- dummy, Guardian health and bite), the merge rule, and refusals (bad egg, spam, Level, Coins,
-- full collection). It RESETS the test player's data, so it stops unless the in-memory store is
-- on (ServerStorage attribute UseTestStore = true before the playtest starts).
local Players = game:GetService("Players")
local H = game:GetService("HttpService")
local hook = game:GetService("ServerStorage").GameplayTestHook
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local V, F = Config.PetVariants, Config.FightLuck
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
local function data()
	for _ = 1, 60 do
		local ok, d = pcall(function() return H:JSONDecode(hook:Invoke("Data", p)) end)
		if ok and type(d) == "table" and d.pets then return d end
		task.wait(0.1)
	end
	error("the data did not load")
end
local function shown() data() return H:JSONDecode(hook:Invoke("State", p)) end
local function code(r) return type(r) == "table" and r.code or tostring(r) end
local function reset(record) hook:Invoke("ResetProfile", p, record) return data() end
local function near(a, b, e) return type(a) == "number" and math.abs(a - b) < (e or 1e-6) end
local function hatch(egg, forced) task.wait(1.05) return hook:Invoke("Hatch", p, egg, forced) end
local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end
local function f2(n) return type(n) == "number" and string.format("%.3f", n) or tostring(n) end

------------------------------------------------------------------------------------------
-- 1. Luck, odds (pure)
------------------------------------------------------------------------------------------
for _, c in ipairs({ { 0, 1.6 }, { 1, 1.6 }, { 9, 1.6 }, { 10, 2.2 }, { 49, 4 }, { 50, 4.6 }, { 60, 4.6 }, { 100, 4.6 } }) do
	check(("a full bar at Level %d is x%.1f"):format(c[1], c[2]), near(Config.LuckOf(c[1], F.full), c[2]), nil)
end
check("an empty bar is x1 at any Level, half a bar at Level 50 is x2.8", near(Config.LuckOf(1, 0), 1) and near(Config.LuckOf(50, 0), 1) and near(Config.LuckOf(50, F.full / 2), 2.8))
check("odd bars are cleaned: -50 is x1, 9999 counts as full", near(Config.LuckOf(50, -50), 1) and near(Config.LuckOf(50, 9999), 4.6))
check("fight cap is +35%, Huge Rainbow is +150% on the farm", near(Config.PetBoost("Rainbow", true, "fight"), 0.35) and near(Config.PetBoost("Rainbow", true, "farm"), 1.5))
check("Shiny +10% farm and fight; Gold +35%; Normal 0; a broken name is 0", near(Config.PetBoost("Shiny", false, "fight"), 0.10) and near(Config.PetBoost("Gold", false, "farm"), 0.35) and Config.PetBoost("Normal", false, "farm") == 0 and Config.PetBoost("Bogus", "yes", "farm") == 0)
check("Huge alone: +50% farm, +35% fight", near(Config.PetBoost("Normal", true, "farm"), 0.5) and near(Config.PetBoost("Normal", true, "fight"), 0.35))
check("names: Huge Gold Lantern Fox", Config.PetTitle("Lantern Fox", "Gold", true) == "Huge Gold Lantern Fox" and Config.PetTitle("Dusk Rabbit", "Normal", false) == "Dusk Rabbit")
local badOdds = {}
for _, luck in ipairs({ 1, 1.1, 1.6, 2.3, 3.5, 4.6 }) do
	local vo, sum = Config.VariantOdds(luck), 0
	for _, o in ipairs(vo) do sum += o.chance end
	if not near(sum, 1, 1e-9) then table.insert(badOdds, "variants sum " .. luck) end
	if vo[1].id ~= "Normal" or vo[1].chance < V.normalFloor - 1e-9 then table.insert(badOdds, "normal floor " .. luck) end
	if Config.HugeChance(luck) > V.huge.maxChance / 100 + 1e-12 then table.insert(badOdds, "huge cap " .. luck) end
	for _, eggId in ipairs(Config.EggOrder) do
		local egg = Config.Eggs[eggId]
		local base, with = Config.EggOddsWithLuck(egg, 1), Config.EggOddsWithLuck(egg, luck)
		local s, lowBase, lowWith = 0, 0, 0
		local lowRarity = Config.Pets[egg.odds[1].pet].rarity
		for i, o in ipairs(with) do
			s += o.chance
			if Config.Pets[o.pet].rarity == lowRarity then lowBase += base[i].chance lowWith += o.chance end
		end
		if not near(s, 1, 1e-9) then table.insert(badOdds, eggId .. " sum " .. luck) end
		if lowWith < F.lowestFloor * lowBase - 1e-9 then table.insert(badOdds, eggId .. " floor " .. luck) end
		if luck > 1 and with[#with].chance < base[#base].chance - 1e-12 then table.insert(badOdds, eggId .. " rarest not helped " .. luck) end
		if hook:Invoke("RollEgg", nil, egg.id, 0, luck) ~= egg.odds[1].pet then table.insert(badOdds, eggId .. " r=0 " .. luck) end
	end
end
check("all 12 eggs and the variants at 6 luck values: odds add up to 1, floors hold, rarest helped, roll 0 = first pet", #badOdds == 0, #badOdds > 0 and table.concat(badOdds, ", ") or nil)
check("at luck x1 the egg odds are the catalogue odds", (function()
	for _, eggId in ipairs(Config.EggOrder) do
		local pct, w = Config.EggPercents(Config.Eggs[eggId]), Config.EggOddsWithLuck(Config.Eggs[eggId], 1)
		for i in ipairs(pct) do if not near(pct[i].percent / 100, w[i].chance, 1e-9) then return false end end
	end
	return true
end)())

------------------------------------------------------------------------------------------
-- 2. 100,000 rolls (server code, nothing saved) match the configured odds
------------------------------------------------------------------------------------------
local N = 100000
for _, luck in ipairs({ 1, 4.6 }) do
	local r = hook:Invoke("RollMany", nil, "MeadowEgg", luck, N)
	local worst, worstName = 0, ""
	local function compare(name, got, want)
		local tol = math.max(0.002, 4 * math.sqrt(want * (1 - want) / N))
		local off = math.abs(got / N - want) / tol
		if off > worst then worst, worstName = off, string.format("%s %.4f vs %.4f", name, got / N, want) end
	end
	for _, o in ipairs(Config.EggOddsWithLuck(Config.Eggs.MeadowEgg, luck)) do compare(o.pet, r.pets[o.pet] or 0, o.chance) end
	for _, o in ipairs(Config.VariantOdds(luck)) do compare(o.id, r.variants[o.id] or 0, o.chance) end
	compare("Huge", r.huge, Config.HugeChance(luck))
	check(("100,000 rolls at luck x%.1f match the odds (pets, variants, Huge)"):format(luck), worst <= 1, ("worst %s (%.2f of the allowed gap); Rainbow %d, Huge %d, Normal %d"):format(worstName, worst, r.variants.Rainbow or 0, r.huge, r.variants.Normal or 0))
end

------------------------------------------------------------------------------------------
-- 3. Hatching on the server: the bar, luck, variant saved, refusals
------------------------------------------------------------------------------------------
local function bar(what, n) return hook:Invoke("FightLuck", p, what, n) end
local NO_LUCKY = { lucky = 0 } -- D-126: a Lucky Punch adds luck by chance; off where the bar's own luck is measured
local d = reset()
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetLevel", p, 1, false)
hook:Invoke("SetCoins", p, 100000)
check("a new player starts with an empty bar", data().pets.luck == 0 and p:GetAttribute("FightLuck") == 0, data().pets.luck)
local r = hatch("MeadowEgg", NO_LUCKY)
check("empty bar: luck x1, no dice any more", r.ok and near(r.luck, 1) and r.dice == nil, r.ok and f2(r.luck) or code(r))
bar("set", F.full)
r = hatch("MeadowEgg", NO_LUCKY)
check("Level 1, full bar: luck x1.6, and the hatch empties the bar", r.ok and near(r.luck, 1.6) and data().pets.luck == 0 and p:GetAttribute("FightLuck") == 0, r.ok and f2(r.luck) or code(r))
hook:Invoke("SetLevel", p, 55, false)
bar("set", 500)
r = hatch("MeadowEgg", NO_LUCKY)
check("Level 55, half a bar: luck x2.8", r.ok and near(r.luck, 2.8), r.ok and f2(r.luck) or code(r))
-- what fills it
bar("set", 0)
local one = bar("hit", false)
local two = bar("hit", true)
check("a hit adds 15, the last hit on an opponent 60", one == F.hit and two == F.hit + F.dummyWin, one .. ", " .. two)
for _ = 1, 60 do bar("hit", true) end
check("hits alone stop at the hit limit", p:GetAttribute("FightLuck") == F.hitLimit, p:GetAttribute("FightLuck"))
check("a win adds 500 on top", bar("win", -101) == math.min(F.full, F.hitLimit + F.win))
bar("set", 0)
check("the same opponent again within 10 minutes counts nothing", bar("win", -101) == 0 and bar("lose", -101) == 0)
check("another opponent counts: a loss gives 200, a win 500", bar("lose", -102) == F.lose and bar("win", -103) == F.lose + F.win)
bar("set", 900)
check("the bar never goes above full", bar("win", -104) == F.full)
bar("set", 800)
check("hits never lower a bar that is above half", bar("hit", true) == 800)
-- a refused hatch keeps the bar
hook:Invoke("SetCoins", p, 10)
check("a refused hatch (no Coins) keeps the bar", code(hatch("MeadowEgg")) == "coins" and data().pets.luck == 800)
hook:Invoke("SetCoins", p, 100000)
bar("set", F.full)
local coins = data().economy.coins
r = hatch("MeadowEgg", { pet = 0.999, variant = "Gold", huge = true })
d = data()
local saved = d.pets.owned[r.pet]
check("a Huge Gold is saved with its variant and size, for one price", r.ok and saved and saved.variant == "Gold" and saved.huge == true and d.economy.coins == coins - Config.Eggs.MeadowEgg.price and near(r.luck, 4.6), saved and H:JSONEncode(saved))
local row
for _, s in ipairs(shown().pets) do if s.id == r.pet then row = s end end
check("the pet list shows it: name, +85% farm, +35% fight", row and string.find(row.title, "Huge Gold", 1, true) == 1 and near(row.farmBoost, 0.85) and near(row.fightBoost, 0.35), row and (row.title .. " " .. f2(row.farmBoost) .. "/" .. f2(row.fightBoost)))
-- refusals
check("an unknown egg is refused", code(hook:Invoke("Hatch", p, "NotAnEgg")) == "bad_egg" and code(hook:Invoke("Hatch", p, 42)) == "bad_egg")
task.wait(1.05)
coins = data().economy.coins
local before = count(data().pets.owned)
local a1 = hook:Invoke("Hatch", p, "MeadowEgg")
local a2 = hook:Invoke("Hatch", p, "MeadowEgg")
d = data()
check("a double click hatches once and charges once", a1.ok and code(a2) == "rate_limited" and count(d.pets.owned) == before + 1 and d.economy.coins == coins - Config.Eggs.MeadowEgg.price, code(a1) .. "/" .. code(a2))
hook:Invoke("SetLevel", p, 1, false)
check("an egg above your Level is refused", code(hatch("DuskEgg")) == "level")
hook:Invoke("SetCoins", p, 10)
check("too few Coins: refused, nothing changes", code(hatch("MeadowEgg")) == "coins" and data().economy.coins == 10)
hook:Invoke("SetCoins", p, 100000)
local n = count(data().pets.owned)
for _ = n + 1, Config.MaxPets do hook:Invoke("GivePet", p, "DuskRabbit") end
coins = data().economy.coins
local full = hatch("MeadowEgg")
check(("a full collection (%d) is refused and keeps the Coins"):format(Config.MaxPets), code(full) == "full" and data().economy.coins == coins and count(data().pets.owned) == Config.MaxPets, code(full))

------------------------------------------------------------------------------------------
-- 4. Saves: version 10, an old version 9 save, nonsense
------------------------------------------------------------------------------------------
d = reset()
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetCoins", p, 100000)
local g = hatch("MeadowEgg", { variant = "Ruby", huge = true })
hook:Invoke("Save", p)
local rec = H:JSONDecode(hook:Invoke("Record", p))
check("a new save is version 10 or newer (Stage 24B: 11) and keeps Ruby Huge", rec.schemaVersion >= 10 and rec.data.pets.owned[g.pet].variant == "Ruby" and rec.data.pets.owned[g.pet].huge == true, rec.schemaVersion)
rec.lock = nil
rec.schemaVersion = 9
for _, pet in pairs(rec.data.pets.owned) do pet.variant, pet.huge = nil, nil end
d = reset(H:JSONEncode(rec))
check("an old save (before 12) starts with a full bar", d.pets.luck == F.full, d.pets.luck)
local allNormal = count(d.pets.owned) > 0
for _, pet in pairs(d.pets.owned) do if pet.variant ~= "Normal" or pet.huge ~= false then allNormal = false end end
check("a version 9 save loads: every pet is Normal, not Huge, none lost", allNormal and count(d.pets.owned) == count(rec.data.pets.owned))
hook:Invoke("Save", p)
rec = H:JSONDecode(hook:Invoke("Record", p))
rec.lock = nil
local someId = next(rec.data.pets.owned)
rec.data.pets.owned[someId].variant = "Bogus"
rec.data.pets.owned[someId].huge = "yes"
rec.data.pets.luck = 1e9
d = reset(H:JSONEncode(rec))
check("nonsense is cleaned: an unknown variant becomes Normal, Huge only if true", d.pets.owned[someId].variant == "Normal" and d.pets.owned[someId].huge == false)
check("a nonsense bar is cleaned to at most full", type(d.pets.luck) == "number" and d.pets.luck >= 0 and d.pets.luck <= F.full, d.pets.luck)

reset()
table.insert(out, 1, string.format("hatch_variants: %d passed, %d failed", pass, fail))
return table.concat(out, "\n")
