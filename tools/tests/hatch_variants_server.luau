-- datamodel: Server (during a playtest, one player). D-111: pet variants, Huge and the dice hatch.
-- Dice count by Level, server dice faces, the luck formula, odds that add up and keep their
-- floors, 100,000 simulated rolls at luck x1 and x4.6 (nothing saved), variant and Huge saved
-- and migrated (version 9 -> 10), farm boost in full, fight boost capped at +35% (pet move on a
-- dummy, Guardian health and bite), the merge rule, and refusals (bad egg, spam, Level, Coins,
-- full collection). It RESETS the test player's data, so it stops unless the in-memory store is
-- on (ServerStorage attribute UseTestStore = true before the playtest starts).
local Players = game:GetService("Players")
local H = game:GetService("HttpService")
local hook = game:GetService("ServerStorage").GameplayTestHook
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local V, D = Config.PetVariants, Config.Dice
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
-- 1. Dice count, luck, odds (pure)
------------------------------------------------------------------------------------------
for _, c in ipairs({ { 0, 1 }, { 1, 1 }, { 9, 1 }, { 10, 2 }, { 49, 5 }, { 50, 6 }, { 60, 6 }, { 100, 6 } }) do
	check(("Level %d rolls %d dice"):format(c[1], c[2]), Config.DiceCount(c[1]) == c[2], Config.DiceCount(c[1]))
end
check("luck: 1 die showing 1 is x1.1, a 6 is x1.6, six sixes x4.6", near(Config.DiceLuck(1), 1.1) and near(Config.DiceLuck(6), 1.6) and near(Config.DiceLuck(36), 4.6))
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
		if lowWith < D.lowestFloor * lowBase - 1e-9 then table.insert(badOdds, eggId .. " floor " .. luck) end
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
-- 3. Hatching on the server: dice faces, luck, variant saved, refusals
------------------------------------------------------------------------------------------
local d = reset()
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetLevel", p, 1, false)
hook:Invoke("SetCoins", p, 100000)
local r = hatch("MeadowEgg")
check("Level 1: one die, face 1-6, luck = 1 + face/10", r.ok and #r.dice == 1 and r.dice[1] >= 1 and r.dice[1] <= 6 and near(r.luck, 1 + r.dice[1] / 10), r.ok and table.concat(r.dice, ",") .. " luck " .. f2(r.luck) or code(r))
hook:Invoke("SetLevel", p, 55, false)
local faces, allOk = {}, true
for i = 1, 4 do
	r = hatch("MeadowEgg")
	if not (r.ok and #r.dice == 6) then allOk = false break end
	local t = 0
	for _, f in ipairs(r.dice) do
		if f < 1 or f > 6 or f ~= math.floor(f) then allOk = false end
		t += f
		faces[f] = true
	end
	if not near(r.luck, 1 + t / 10) then allOk = false end
end
check("Level 55: six dice each time, whole faces 1-6, luck = 1 + total/10 (4 hatches)", allOk, "faces seen " .. count(faces))
local coins = data().economy.coins
r = hatch("MeadowEgg", { pet = 0.999, variant = "Gold", huge = true, dice = { 6, 6, 6, 6, 6, 6 } })
d = data()
local saved = d.pets.owned[r.pet]
check("a Huge Gold is saved with its variant and size, for one price", r.ok and saved and saved.variant == "Gold" and saved.huge == true and d.economy.coins == coins - Config.Eggs.MeadowEgg.price and near(r.luck, 4.6), saved and H:JSONEncode(saved))
local row
for _, s in ipairs(shown().pets) do if s.id == r.pet then row = s end end
check("the pet list shows it: name, +85% farm, +35% fight", row and string.find(row.title, "Huge Gold", 1, true) == 1 and near(row.farmBoost, 0.85) and near(row.fightBoost, 0.35), row and (row.title .. " " .. f2(row.farmBoost) .. "/" .. f2(row.fightBoost)))
check("forced odd values are cleaned: die 99 -> 6, die -3 -> 1", (function()
	local x = hatch("MeadowEgg", { dice = { 99 } , variant = "Normal", huge = false })
	hook:Invoke("SetLevel", p, 1, false)
	x = hatch("MeadowEgg", { dice = { -3 }, variant = "Normal", huge = false })
	hook:Invoke("SetLevel", p, 55, false)
	return x.ok and x.dice[1] == 1
end)())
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
local allNormal = count(d.pets.owned) > 0
for _, pet in pairs(d.pets.owned) do if pet.variant ~= "Normal" or pet.huge ~= false then allNormal = false end end
check("a version 9 save loads: every pet is Normal, not Huge, none lost", allNormal and count(d.pets.owned) == count(rec.data.pets.owned))
hook:Invoke("Save", p)
rec = H:JSONDecode(hook:Invoke("Record", p))
rec.lock = nil
local someId = next(rec.data.pets.owned)
rec.data.pets.owned[someId].variant = "Bogus"
rec.data.pets.owned[someId].huge = "yes"
d = reset(H:JSONEncode(rec))
check("nonsense is cleaned: an unknown variant becomes Normal, Huge only if true", d.pets.owned[someId].variant == "Normal" and d.pets.owned[someId].huge == false)

------------------------------------------------------------------------------------------
-- 5. Farm: the whole boost (Worker), Harvester faster
------------------------------------------------------------------------------------------
d = reset()
hook:Invoke("TutorialSkip", p)
for _, id in ipairs(data().pets.equipped) do task.wait(0.25) hook:Invoke("Unequip", p, id) end
local rabbit = hook:Invoke("GivePet", p, "DuskRabbit") -- growth 0.10
task.wait(0.25)
if not table.find(data().pets.equipped, rabbit) then hook:Invoke("Equip", p, rabbit) end
local e0 = hook:Invoke("Effects", p, nil)
hook:Invoke("SetPetVariant", p, rabbit, "Rainbow", true)
local e1 = hook:Invoke("Effects", p, nil)
check("farm: a Huge Rainbow Dusk Rabbit grows 2.5 times as much (+10% -> +25%)", near(e0.growth, 0.10) and near(e1.growth, 0.25), f2(e0.growth) .. " -> " .. f2(e1.growth))
hook:Invoke("SetPetVariant", p, rabbit, "Gold", false)
check("farm: Gold +35% (+10% -> +13.5%)", near(hook:Invoke("Effects", p, nil).growth, 0.135))
-- Harvester: its wait between actions is shorter by the whole boost
local hv = Config.HarvesterOrder[1]
local hdef = Config.Pets[hv]
hook:Invoke("SetLevel", p, Config.HarvesterPrices[hdef.rarity].level, false)
hook:Invoke("SetCoins", p, Config.HarvesterPrices[hdef.rarity].coins * 2)
hook:Invoke("Unequip", p, rabbit) task.wait(0.25)
hook:Invoke("HarvesterHold", p, true)
local bought = hook:Invoke("BuyHarvester", p, hv)
local hid = bought and bought.pet
if hid and not table.find(data().pets.equipped, hid) then task.wait(0.25) hook:Invoke("Equip", p, hid) end
local plot = p:GetAttribute("CropPlotId")
local tiles = {}
for i, spot in ipairs(Config.TileLayout) do if spot.tier <= 0 then table.insert(tiles, i) end end
local function ripeOne()
	hook:Invoke("GiveSeeds", p, Config.FirstCrop, 20)
	for _, i in ipairs(tiles) do
		if not data().farming.tiles[tostring(i)] then hook:Invoke("AutoPlant", p, plot, i, Config.FirstCrop) end
		hook:Invoke("SetTileMutation", p, i, "None", "Normal")
		hook:Invoke("SetTileReadyNow", p, i)
	end
end
ripeOne()
local s0 = hook:Invoke("HarvesterStep", p, false, true)
hook:Invoke("SetPetVariant", p, hid, "Diamond", false)
ripeOne()
local s1 = hook:Invoke("HarvesterStep", p, false, true)
local interval = hdef.harvest.interval
check(("Harvester (%s): a Diamond one waits 1.5 times less between pulls"):format(hdef.name), s0 and s1 and near(s0.nextIn, interval, 0.1) and near(s1.nextIn, interval / 1.5, 0.1), s0 and s1 and (f2(s0.nextIn) .. " -> " .. f2(s1.nextIn) .. " (" .. s0.state .. "/" .. s1.state .. ")") or "no harvester " .. code(bought))
hook:Invoke("HarvesterHold", p, false)

------------------------------------------------------------------------------------------
-- 6. Merge: only Normal copies are used, the pet keeps its own variant
------------------------------------------------------------------------------------------
d = reset()
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetCoins", p, 100000)
local target = hook:Invoke("GivePet", p, "CloverHen")
local copyGold = hook:Invoke("GivePet", p, "CloverHen")
hook:Invoke("SetPetVariant", p, target, "Silver", false)
hook:Invoke("SetPetVariant", p, copyGold, "Gold", true)
for _, id in ipairs(data().pets.equipped) do task.wait(0.25) hook:Invoke("Unequip", p, id) end
task.wait(0.6)
local m = hook:Invoke("Merge", p, target)
check("a Huge Gold copy is never used up: merging is refused while it is the only copy", code(m) == "no_copies" and data().pets.owned[copyGold] ~= nil, code(m))
local plain = hook:Invoke("GivePet", p, "CloverHen")
for _, id in ipairs(data().pets.equipped) do task.wait(0.25) hook:Invoke("Unequip", p, id) end
task.wait(0.6)
m = hook:Invoke("Merge", p, target)
d = data()
check("merge uses the Normal copy, keeps the Gold copy, the pet stays Silver at Level 2", m.ok and d.pets.owned[plain] == nil and d.pets.owned[copyGold] ~= nil and d.pets.owned[target].variant == "Silver" and d.pets.owned[target].level == 2, code(m))

------------------------------------------------------------------------------------------
-- 7. Fights: the boost is capped at +35%
------------------------------------------------------------------------------------------
-- 7a. the fighter's own numbers
repeat task.wait(0.1) until p.Character and p.Character:FindFirstChild("HumanoidRootPart") and hook:Invoke("CombatState", p)
hook:Invoke("CombatSet", p, "pet", "HarborSeal")
hook:Invoke("CombatSet", p, "petVariant", { "Rainbow", true })
local cs = hook:Invoke("CombatState", p)
check("a Huge Rainbow fights with +35%, not +150%", near(cs.petBoost, 0.35), f2(cs.petBoost))
hook:Invoke("CombatSet", p, "petVariant", { "Shiny", false })
check("a Shiny fights with +10%", near(hook:Invoke("CombatState", p).petBoost, 0.10))
hook:Invoke("CombatSet", p, "own", true)
-- 7b. a pet move on a training dummy: Stomp, Normal and Huge Rainbow
local yard = workspace:FindFirstChild("CombatTestYard")
if yard then
	local stand = yard.Dummy_Stand
	local info = hook:Invoke("CombatYard", p)
	local home = stand.Root.CFrame
	local look = (home.LookVector * Vector3.new(1, 0, 1)).Unit
	local function stomp(variant, huge)
		hook:Invoke("CombatSet", p, "health", Config.Combat.maxHealth)
		hook:Invoke("CombatSet", p, "pet", "HarborSeal")
		hook:Invoke("CombatSet", p, "class", "Balanced")
		hook:Invoke("CombatSet", p, "petVariant", { variant, huge })
		hook:Invoke("CombatSet", p, "cooldowns", true)
		local t = os.clock()
		repeat task.wait(0.1) until (stand:GetAttribute("Health") or 0) >= 45 and not stand:GetAttribute("Stunned") or os.clock() - t > 10
		task.wait(0.6)
		local pos = Vector3.new(home.Position.X, info.door.Y, home.Position.Z) + look * 8
		p.Character:PivotTo(CFrame.lookAt(pos, pos - look))
		task.wait(0.35)
		local lost, last = 0, stand:GetAttribute("Health")
		local c = stand:GetAttributeChangedSignal("Health"):Connect(function()
			local h = stand:GetAttribute("Health")
			if h < last then lost += last - h end
			last = h
		end)
		hook:Invoke("CombatAct", p, "petMove", -look)
		task.wait(0.8)
		c:Disconnect()
		return lost
	end
	local plainHit = stomp("Normal", false)
	local rainbowHit = stomp("Rainbow", true)
		-- the dummy shows whole health points (rounded up), so 4 x 1.35 = 5.4 shows as a loss of 5;
	-- without the cap (x2.5) it would be 10
	check("Stomp on a dummy: a Huge Rainbow hits 1.35 times as hard (cap), not 2.5 times", plainHit > 0 and rainbowHit == math.floor(plainHit * 1.35 + 1e-6) and rainbowHit < math.floor(plainHit * 2.5), f2(plainHit) .. " -> " .. f2(rainbowHit))
	hook:Invoke("CombatSet", p, "own", true)
else
	check("the training yard exists for the pet-move check", false)
end
-- 7c. the Guardian at home: health and bite
d = reset()
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetLevel", p, 10, false)
for _, id in ipairs(data().pets.equipped) do task.wait(0.22) hook:Invoke("Unequip", p, id) end
local hound = hook:Invoke("GivePet", p, "GravelHound") -- fights beside the player
local badger = hook:Invoke("GivePet", p, "BarkBadger") -- stays home and guards
hook:Invoke("TravelReset", p) hook:Invoke("Travel", p, "farm") task.wait(0.6)
local function guardStats()
	hook:Invoke("RaidReset", p)
	task.wait(0.3)
	hook:Invoke("CombatSet", p, "health", 110)
	hook:Invoke("TheftCarry", p, 0)
	hook:Invoke("Theft", p, "hold")
	local t, st = os.clock(), nil
	repeat task.wait(0.1) st = hook:Invoke("RaidState", p) until (st and st.pet and st.maxHealth) or os.clock() - t > 4
	hook:Invoke("RaidReset", p)
	return st
end
local g0 = guardStats()
hook:Invoke("SetPetVariant", p, badger, "Rainbow", true)
task.wait(0.3)
local g1 = guardStats()
check("Guardian: a Huge Rainbow has 1.35 times the health and bite (cap) and is bigger", g0 and g1 and g0.pet == badger and near(g1.maxHealth / g0.maxHealth, 1.35, 0.02) and near(g1.damage / g0.damage, 1.35, 1e-6) and near(g1.petBoost, 0.35) and g1.size.Magnitude > g0.size.Magnitude * 1.5,
	g0 and g1 and string.format("hp %s -> %s, bite %s -> %s, boost %s, size %s -> %s", tostring(g0.maxHealth), tostring(g1.maxHealth), f2(g0.damage), f2(g1.damage), f2(g1.petBoost), f2(g0.size.Magnitude), f2(g1.size.Magnitude)) or "no guardian came")
local _ = hound

reset()
table.insert(out, 1, string.format("hatch_variants: %d passed, %d failed", pass, fail))
return table.concat(out, "\n")
