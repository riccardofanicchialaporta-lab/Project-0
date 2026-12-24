-- datamodel: Server (during a playtest, one player, ServerStorage.UseTestStore = true).
-- Stage 24B (D-114): codes, the weekly Harvest Moon, the Robux shop receipts, and analytics.
-- Uses the Studio-only hook and the in-memory store; it RESETS the test player's data. Never
-- real data. Real Robux purchases are not made: receipts are fake tables given to the real
-- ProcessReceipt handler, and product ids are fake numbers set only inside this test.
local Players = game:GetService("Players")
local H = game:GetService("HttpService")
local hook = game:GetService("ServerStorage").GameplayTestHook
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
if hook:Invoke("Persistent") then
	return "STOPPED: this playtest uses the real save. Set ServerStorage.UseTestStore = true first."
end
local p = Players:GetPlayers()[1]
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
		if ok and type(d) == "table" and d.store then return d end
		task.wait(0.1)
	end
	error("the data did not load")
end
local function code(r) return type(r) == "table" and r.code or tostring(r) end
local function reset(record)
	hook:Invoke("ResetProfile", p, record)
	local d = data()
	hook:Invoke("TutorialSkip", p)
	return d
end
local function redeem(text) task.wait(2.05) return hook:Invoke("Code", p, text) end -- code: one try every 2 s
local function shop(what, a, b) return hook:Invoke("Shop", p, what, a, b) end
local function receipt(pid, productId, playerId)
	return shop("Receipt", { PurchaseId = pid, PlayerId = playerId or p.UserId, ProductId = productId, CurrencySpent = 1, CurrencyType = Enum.CurrencyType.Robux })
end
local function countSpecies(d, sp)
	local n = 0
	for _, pet in pairs(d.pets.owned) do if pet.species == sp then n += 1 end end
	return n
end
local function petOf(d, sp)
	for _, pet in pairs(d.pets.owned) do if pet.species == sp then return pet end end
end
local function spyHas(kind, name, field)
	for _, e in ipairs(hook:Invoke("Spy", p) or {}) do
		if e[1] == kind and e[3] == name and (field == nil or e[4] == field or e[5] == field or e[6] == field) then return true end
	end
	return false
end

hook:Invoke("Spy", p, true) -- analytics calls are written down from here
local d = reset()

------------------------------------------------------------------------------------------
-- 1. Codes
------------------------------------------------------------------------------------------
check("clean: spaces and case", hook:Invoke("CodeClean", p, "  moonRise ") == "MOONRISE")
check("clean: too long", hook:Invoke("CodeClean", p, string.rep("A", 21)) == nil)
check("clean: odd characters", hook:Invoke("CodeClean", p, "MOON-RISE") == nil and hook:Invoke("CodeClean", p, "") == nil and hook:Invoke("CodeClean", p, 5) == nil)
local coins0 = data().economy.coins
local r = redeem("MOONRISE")
check("a valid code works", code(r) == "redeemed" and data().economy.coins == coins0 + 500, code(r) .. " " .. tostring(r.message))
check("the same code twice is refused", code(redeem("MOONRISE")) == "used" and data().economy.coins == coins0 + 500)
check("lower case and spaces work (seeds code)", code(redeem("  firstseeds ")) == "redeemed" and (data().farming.seeds.Duskgrain or 0) >= 5)
check("a wrong code is refused", code(redeem("NOTACODE")) == "bad_code")
hook:Invoke("CodeAdd", p, "OLDMOON", { coins = 100, expires = 1000 })
check("an expired code is refused", code(redeem("OLDMOON")) == "expired")
check("too long is refused", code(redeem(string.rep("X", 30))) == "bad_code")
check("not a text is refused", code(redeem({ "MOONRISE" })) == "bad_code")
task.wait(2.05)
hook:Invoke("CodeAdd", p, "SPAMTEST", { coins = 7, expires = 1814400000 })
local s1 = hook:Invoke("Code", p, "SPAMTEST")
local s2 = hook:Invoke("Code", p, "SPAMTEST")
check("spam: the second try at once is slowed down", code(s1) == "redeemed" and code(s2) == "rate_limited", code(s1) .. "/" .. code(s2))
check("used codes are in the save", data().store.codes.MOONRISE == true and data().store.codes.FIRSTSEEDS == true)
check("analytics: CodeRedeemed and a Coins source", spyHas("event", "CodeRedeemed", "Code - MOONRISE") and spyHas("economy", "Source", "TimedReward"))

------------------------------------------------------------------------------------------
-- 2. Harvest Moon: the schedule (UTC), pure
------------------------------------------------------------------------------------------
local SAT = 1797703200 -- Saturday 2026-12-19 18:00:00 UTC
local SUN = 1797732000 -- Sunday 2026-12-20 02:00:00 UTC
local WEEK = 7 * 86400
local function moon(t) return hook:Invoke("MoonAt", p, t) end
local m = moon(SAT)
check("Saturday 18:00 UTC: on, ends 18:30, next Sunday 02:00", m[1] == true and m[2] == SAT and m[3] == SAT + 1800 and m[4] == SUN, H:JSONEncode(m))
m = moon(SAT - 1)
check("Saturday 17:59:59: off, next is 18:00", m[1] == false and m[2] == SAT, H:JSONEncode(m))
check("Saturday 18:29:59: on", moon(SAT + 1799)[1] == true)
m = moon(SAT + 1800)
check("Saturday 18:30: off, next Sunday 02:00", m[1] == false and m[2] == SUN, H:JSONEncode(m))
m = moon(SUN)
check("Sunday 02:00 UTC: on, next is the next Saturday", m[1] == true and m[3] == SUN + 1800 and m[4] == SAT + WEEK, H:JSONEncode(m))
check("Sunday 02:29:59 on, 02:30 off", moon(SUN + 1799)[1] == true and moon(SUN + 1800)[1] == false)
m = moon(SAT - 18 * 3600 - 60) -- Friday 23:59
check("Friday 23:59: off, next Saturday 18:00", m[1] == false and m[2] == SAT, H:JSONEncode(m))
m = moon(SUN + 34 * 3600) -- Monday 12:00
check("Monday 12:00: off, next Saturday 18:00", m[1] == false and m[2] == SAT + WEEK, H:JSONEncode(m))
check("a week later the same times", moon(SAT + WEEK)[1] == true and moon(SUN + WEEK + 600)[1] == true and moon(SAT + WEEK - 3600)[1] == false)
local w = hook:Invoke("WorldAt", p, SAT + 600)
check("during the moon it is night (a longer night)", w.night == true and w.moon == true and w.phaseEnds >= SAT + 1800, H:JSONEncode(w))
local count = 0
for t = SUN + 34 * 3600, SUN + 34 * 3600 + WEEK - 1, 60 do if moon(t)[1] then count += 1 end end
check("exactly 2 x 30 minutes a week", count == 60, count)

------------------------------------------------------------------------------------------
-- 3. Harvest Moon: effects (online owner)
------------------------------------------------------------------------------------------
local plot = p:GetAttribute("CropPlotId")
local tiles = {}
for i, spot in ipairs(Config.TileLayout) do if spot.tier <= 0 then table.insert(tiles, i) end end
hook:Invoke("GiveSeeds", p, Config.FirstCrop, 50)
for _, i in ipairs(tiles) do hook:Invoke("AutoPlant", p, plot, i, Config.FirstCrop) end
local readyBefore = {}
for _, i in ipairs(tiles) do readyBefore[i] = data().farming.tiles[tostring(i)].readyAt end
hook:Invoke("World", p, false, nil, 300, true) -- force: day clock, but the Harvest Moon is on
task.wait(1.2)
check("the moon is shown to clients", workspace:GetAttribute("NG_Moon") == true and workspace:GetAttribute("NG_Night") == true and type(workspace:GetAttribute("NG_MoonEnds")) == "number")
hook:Invoke("ApplyWorldNow", p, 1)
d = data()
local rolled, growing, unharmed = 0, 0, true
local nowT = hook:Invoke("Now", p)
for _, i in ipairs(tiles) do
	local t = d.farming.tiles[tostring(i)]
	if t and t.readyAt > nowT then
		growing += 1
		if t.moonRoll and t.moonRoll > 0 then rolled += 1 end
	end
	if not t or t.readyAt > readyBefore[i] then unharmed = false end
end
check("each growing crop got its one Harvest Moon roll (ripe ones need none)", growing > 0 and rolled == growing, rolled .. "/" .. growing)
check("never harms: every crop still there, never slower", unharmed)
-- many moons, to see the chances (each new forced moon is a new roll)
local hits, moonlit, rolls = 0, 0, 0
for k = 1, 150 do
	hook:Invoke("World", p, false, nil, 200 + k, true)
	for _, i in ipairs(tiles) do hook:Invoke("SetTileMutation", p, i, "None", "Normal") end
	hook:Invoke("ApplyWorldNow", p, 1)
	d = data()
	for _, i in ipairs(tiles) do
		rolls += 1
		local mu = d.farming.tiles[tostring(i)].mutation
		if mu ~= "None" then hits += 1 end
		if mu == "Moonlit" then moonlit += 1 end
	end
	if k % 25 == 0 then task.wait() end
end
local rate = hits / rolls
check(("more mutations: about %d%% of rolls hit"):format(Config.HarvestMoon.mutationChance * 100), rate > 0.05 and rate < 0.11, ("%d/%d = %.3f"):format(hits, rolls, rate))
check("about half of the hits are Moonlit", hits > 0 and moonlit / hits > 0.3 and moonlit / hits < 0.7, moonlit .. "/" .. hits)
-- a Moonlit crop goes into the Field Guide
hook:Invoke("SetTileMutation", p, tiles[1], "Moonlit", "Normal")
hook:Invoke("SetTileReadyNow", p, tiles[1])
hook:Invoke("AutoHarvest", p, plot, tiles[1])
d = data()
check("a Moonlit crop is a new Field Guide entry", d.social.guide.crops[Config.FirstCrop .. "|Normal|Moonlit"] == true)
task.wait(1.2)
check("analytics: HarvestMoonJoined once", spyHas("event", "HarvestMoonJoined"))
hook:Invoke("World", p, nil, nil, 0, nil) -- back to the real clock
task.wait(1.2)
check("after the moon: off again", workspace:GetAttribute("NG_Moon") == false)
-- normal nights never give Moonlit
local plainMoonlit = 0
for k = 1, 60 do
	hook:Invoke("World", p, true, nil, 300 + k, false)
	for _, i in ipairs(tiles) do hook:Invoke("SetTileMutation", p, i, "None", "Normal") end
	hook:Invoke("ApplyWorldNow", p, 1)
	d = data()
	for _, i in ipairs(tiles) do
		local t = d.farming.tiles[tostring(i)]
		if t and t.mutation == "Moonlit" then plainMoonlit += 1 end
	end
end
check("a normal night never gives Moonlit", plainMoonlit == 0, plainMoonlit)
hook:Invoke("World", p, nil, nil, 0, nil)

------------------------------------------------------------------------------------------
-- 4. Shop: id 0 never prompts
------------------------------------------------------------------------------------------
d = reset()
hook:Invoke("SetLevel", p, 50, false)
shop("ResetIds")
task.wait(1.05)
check("id 0: a fighter is not on sale, no prompt", code(shop("Buy", "FighterCommon", "GravelHound")) == "not_available")
task.wait(1.05)
check("id 0: the fifth slot is not on sale, no prompt", code(shop("Buy", "FifthPetSlot")) == "not_available")
local st = H:JSONDecode(hook:Invoke("State", p))
check("the shop shows every item as not available", st.store and st.store.available.FighterRare == false and st.store.available.FifthPetSlot == false and st.store.slot == false and st.store.available.SellAnywhere == false and st.store.sellAnywhere == false)
task.wait(1.05)
check("an unknown product key is refused", code(shop("Buy", "Coins1000")) == "bad_request")
task.wait(1.05)
check("spam: a second buy at once is slowed down", code(shop("Buy", "FighterCommon", "GravelHound")) == "not_available" and code(shop("Buy", "FighterCommon", "GravelHound")) == "rate_limited")

------------------------------------------------------------------------------------------
-- 5. Shop: the checks before a prompt (Level, rarity, role, one of each)
------------------------------------------------------------------------------------------
hook:Invoke("SetLevel", p, 1, false)
check("Level 1 may buy a Meadow Egg fighter", shop("Check", "FighterCommon", "GravelHound") == "ok")
check("Level rule: a Tide Egg fighter needs Level 15", shop("Check", "FighterRare", "ShellguardCrab") == "level" and Config.FighterBuyLevel("ShellguardCrab") == 15)
hook:Invoke("SetLevel", p, 15, false)
check("... and is fine at Level 15", shop("Check", "FighterRare", "ShellguardCrab") == "ok")
check("wrong rarity for the product is refused", shop("Check", "FighterCommon", "ShellguardCrab") == "bad_pet")
check("a Worker is not a fighter", shop("Check", "FighterCommon", "DuskRabbit") == "bad_pet")
check("a made-up pet is refused", shop("Check", "FighterCommon", "Dragon") == "bad_pet")
local hv
for _, id in ipairs(Config.HarvesterOrder) do if Config.Pets[id].rarity == "Rare" then hv = id break end end
check("Harvester Level rule (Robux too)", shop("Check", "HarvesterRare", hv) == "level")

------------------------------------------------------------------------------------------
-- 6. Receipts
------------------------------------------------------------------------------------------
hook:Invoke("SetLevel", p, 50, false)
local RARE, HARV = 9100001, 9100002
shop("SetId", "FighterRare", RARE)
shop("SetId", "HarvesterRare", HARV)
shop("Pending", "FighterRare", "ShellguardCrab")
check("a fake receipt is granted", receipt("T-1", RARE) == "PurchaseGranted")
d = data()
local crab = petOf(d, "ShellguardCrab")
check("the exact chosen pet was given, Normal and normal size", crab and crab.variant == "Normal" and crab.huge == false and crab.locked == true, crab and H:JSONEncode(crab))
check("the purchase id is saved; the fighter counts as bought", d.store.receipts["T-1"] ~= nil and d.store.fighters.ShellguardCrab == true and d.store.pending == nil)
local rec = H:JSONDecode(hook:Invoke("Record", p))
check("it was SAVED before saying yes", rec.data.store.receipts["T-1"] ~= nil and countSpecies(rec.data, "ShellguardCrab") == 1)
check("the same purchase id again: granted, nothing new", receipt("T-1", RARE) == "PurchaseGranted" and countSpecies(data(), "ShellguardCrab") == 1)
check("one of each: the same fighter can't be chosen again", shop("Check", "FighterRare", "ShellguardCrab") == "owned")
check("an unknown product is refused (not granted)", receipt("T-2", 424242) == "NotProcessedYet" and data().store.receipts["T-2"] == nil)
check("a player who is not here: NotProcessedYet", receipt("T-3", RARE, 1) == "NotProcessedYet")
-- the chosen pet was lost (another server, a long wait): a paid pick instead
check("no pet chosen: granted as a paid pick", receipt("T-4", RARE) == "PurchaseGranted" and data().store.credits.FighterRare == 1)
task.wait(1.05)
local used = shop("Buy", "FighterRare", "NightHeron")
d = data()
check("the paid pick gives the chosen pet without a new prompt", code(used) == "picked" and countSpecies(d, "NightHeron") == 1 and d.store.credits.FighterRare == nil, code(used))
-- the save fails: NotProcessedYet, and the next try grants nothing twice
shop("Pending", "FighterRare", "RiptideEel")
shop("FailSave", true)
check("save failed: NotProcessedYet", receipt("T-5", RARE) == "NotProcessedYet")
shop("FailSave", false)
check("asked again after the save works: granted", receipt("T-5", RARE) == "PurchaseGranted")
check("... and the pet was given once only", countSpecies(data(), "RiptideEel") == 1)
-- a Harvester
shop("Pending", "HarvesterRare", hv)
check("a Harvester receipt gives that exact Harvester", receipt("T-6", HARV) == "PurchaseGranted" and petOf(data(), hv) ~= nil and petOf(data(), hv).variant == "Normal")
check("one of each Harvester", shop("Check", "HarvesterRare", hv) == "owned")
check("analytics: the Shop funnel's Bought step and ShopBought", spyHas("funnel", "Shop", 3) and spyHas("event", "ShopBought", "Item - FighterRare"))
shop("Opened")
check("analytics: Shop opened (funnel step 1)", spyHas("funnel", "Shop", 1))

------------------------------------------------------------------------------------------
-- 7. The fifth pet slot
------------------------------------------------------------------------------------------
check("slot: 4 before", H:JSONDecode(hook:Invoke("State", p)).petSlots == Config.PetSlots)
check("slot: a purchase that Roblox does not confirm gives nothing", shop("PassEvent", false) ~= true and data().pets.extraSlots == 0)
check("slot: a confirmed purchase gives it", shop("PassEvent", true) == true)
task.wait(0.2)
check("slot: 5 after the pass", H:JSONDecode(hook:Invoke("State", p)).petSlots == Config.PetSlotsMax and data().pets.extraSlots == 1)
shop("GrantSlot")
check("slot: a second grant changes nothing", data().pets.extraSlots == 1)
task.wait(1.05)
check("slot: buying it again is refused", code(shop("Buy", "FifthPetSlot")) == "owned")

------------------------------------------------------------------------------------------
-- 8. Everything stays after leaving and coming back
------------------------------------------------------------------------------------------
hook:Invoke("Save", p)
hook:Invoke("Rejoin", p)
d = data()
check("after rejoin: slot, fighters, receipts and codes are kept", d.pets.extraSlots == 1 and d.store.fighters.ShellguardCrab == true and d.store.receipts["T-1"] ~= nil and countSpecies(d, "ShellguardCrab") == 1)
check("after rejoin: the old purchase id is still granted once", receipt("T-1", RARE) == "PurchaseGranted" and countSpecies(data(), "ShellguardCrab") == 1)
-- an old save (version 10, no store section) loads with an empty store
rec = H:JSONDecode(hook:Invoke("Record", p))
rec.lock = nil
rec.schemaVersion = 10
rec.data.store = nil
d = reset(H:JSONEncode(rec))
check("old save (v10): store starts empty, pets kept", type(d.store.receipts) == "table" and next(d.store.receipts) == nil and countSpecies(d, "ShellguardCrab") == 1)
hook:Invoke("Save", p)
check("old save is written in the newest version", H:JSONDecode(hook:Invoke("Record", p)).schemaVersion >= 14)
-- a broken store is cleaned
rec = H:JSONDecode(hook:Invoke("Record", p))
rec.lock = nil
rec.data.store = { codes = { MOONRISE = true, [string.rep("Z", 50)] = true }, receipts = { ok = 5, bad = "x" }, fighters = { Dragon = true, GravelHound = true }, credits = { FighterRare = 2, Coins = 9, FighterEpic = -1 }, pending = { key = "Nope", species = "GravelHound" } }
d = reset(H:JSONEncode(rec))
local s = d.store
check("broken store cleaned", s.codes.MOONRISE == true and s.receipts.ok == 5 and s.receipts.bad == nil and s.fighters.GravelHound == true and s.fighters.Dragon == nil and s.credits.FighterRare == 2 and s.credits.Coins == nil and s.credits.FighterEpic == nil and s.pending == nil, H:JSONEncode(s))

------------------------------------------------------------------------------------------
-- 9. Analytics: each funnel fires, nothing errors
------------------------------------------------------------------------------------------
hook:Invoke("SetCoins", p, 100000)
hook:Invoke("GiveSeeds", p, Config.FirstCrop, 10)
plot = p:GetAttribute("CropPlotId")
if not data().farming.tiles[tostring(tiles[2])] then hook:Invoke("AutoPlant", p, plot, tiles[2], Config.FirstCrop) end
hook:Invoke("SetTileReadyNow", p, tiles[2])
hook:Invoke("AutoHarvest", p, plot, tiles[2])
hook:Invoke("AutoPlant", p, plot, tiles[2], Config.FirstCrop)
hook:Invoke("FlushCounts", p)
check("analytics: crop loop counts (planted, harvested)", spyHas("event", "CropsPlanted") and spyHas("event", "CropsHarvested"))
task.wait(1.05)
hook:Invoke("SellAll", p)
check("analytics: selling is a Coins source", spyHas("economy", "Source", "Shop"))
task.wait(1.05)
local hatch = hook:Invoke("Hatch", p, Config.FirstEgg)
check("analytics: a hatch with luck, rarity and variant", code(hatch) == "hatched" and spyHas("event", "PetHatched") and spyHas("economy", "Sink", "Shop"), code(hatch))
local lvl = data().progression.level
hook:Invoke("AddXp", p, Config.XpToNext(lvl) + 1)
check("analytics: LevelUp", spyHas("event", "LevelUp"))
hook:Invoke("SetLevel", p, 10)
task.wait(0.6)
hook:Invoke("Traits", p)
task.wait(0.6)
local picked = hook:Invoke("TraitPick", p, 1)
check("analytics: TraitPicked", code(picked) == "picked" and spyHas("event", "TraitPicked"), code(picked))
local spy = hook:Invoke("Spy", p) or {}
local logLines = hook:Invoke("Log", p, 400) or {}
local analyticsErrors = 0
for _, line in ipairs(logLines) do if string.find(tostring(line), "Analytics", 1, true) and string.find(tostring(line), "failed", 1, true) then analyticsErrors += 1 end end
check("no analytics call failed (pcall'd; Studio does not record them)", analyticsErrors == 0, #spy .. " calls seen")
------------------------------------------------------------------------------------------
-- 10. Review fixes (D-114): saves one at a time, nothing after the last save, paid picks kept,
--     codes server-only
------------------------------------------------------------------------------------------
d = reset()
hook:Invoke("SetCoins", p, 111)
hook:Invoke("Save", p)
hook:Invoke("MockSlow", p, 1)
hook:Invoke("SaveAsync", p) -- a slow save of 111 starts
task.wait(0.2)
hook:Invoke("SetCoins", p, 222)
local t0 = os.clock()
local savedOk = hook:Invoke("Save", p) -- must wait for the slow one, then write 222
local waited = os.clock() - t0
task.wait(1.2)
rec = H:JSONDecode(hook:Invoke("Record", p))
check("two saves at once: the newer data is the one kept", savedOk == true and rec.data.economy.coins == 222 and waited > 0.6, ("coins %s, waited %.2f s"):format(tostring(rec.data.economy.coins), waited))

hook:Invoke("SetLevel", p, 50, false)
shop("SetId", "FighterRare", RARE)
shop("Pending", "FighterRare", "ShellguardCrab")
check("the last save (as at shutdown) works", hook:Invoke("ReleaseForTests", p) == true)
local petsBefore = countSpecies(data(), "ShellguardCrab")
check("after the last save: a receipt is NOT granted", receipt("T-20", RARE) == "NotProcessedYet")
d = data()
check("... nothing given, nothing recorded", countSpecies(d, "ShellguardCrab") == petsBefore and d.store.receipts["T-20"] == nil and (d.store.credits.FighterRare or 0) == 0)
check("after the last save: saving again is refused", hook:Invoke("Save", p) == false)
check("after the last save: the data cannot change", hook:Invoke("SetCoins", p, 5) == false)
check("after the last save: a code gives nothing", code(redeem("MOONRISE")) ~= "redeemed")

rec = H:JSONDecode(hook:Invoke("Record", p))
rec.lock = nil
rec.data.store.credits = { FighterRare = 100 }
rec.data.store.pending = nil -- (the choice made before the last save would be used first)
d = reset(H:JSONEncode(rec))
shop("SetId", "FighterRare", RARE)
check("a paid pick over 100 is kept, not dropped", receipt("T-21", RARE) == "PurchaseGranted" and data().store.credits.FighterRare == 101, data().store.credits.FighterRare)
hook:Invoke("Save", p)
hook:Invoke("Rejoin", p)
check("... and still 101 after a rejoin", data().store.credits.FighterRare == 101, data().store.credits.FighterRare)

shop("FailSave", true)
check("save fails: not granted yet", receipt("T-22", RARE) == "NotProcessedYet")
shop("FailSave", false)
hook:Invoke("Rejoin", p) -- leaving saves it; the unsaved mark is forgotten
check("after leaving and coming back: granted once, no second pick", receipt("T-22", RARE) == "PurchaseGranted" and data().store.credits.FighterRare == 102, data().store.credits.FighterRare)

local leaked = Config.Codes.list ~= nil
for _, inst in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do
	if inst:IsA("LuaSourceContainer") and string.find(inst.Source, "MOONRISE", 1, true) then leaked = true end
end
check("the codes are not in any file players receive", not leaked)

hook:Invoke("Spy", p, false)
shop("ResetIds")

return ("%d passed, %d failed\n%s"):format(pass, fail, table.concat(out, "\n"))
