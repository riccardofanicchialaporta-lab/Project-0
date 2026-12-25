-- datamodel: Server (playtest, one player, ServerStorage.UseTestStore = true). Finish plan part 7: looks,
-- bundles, paid picks and the season. RESETS the test player. Fake product ids and receipts only.
local H, hook = game:GetService("HttpService"), game:GetService("ServerStorage").GameplayTestHook
local p = game:GetService("Players"):GetPlayers()[1]
local SG = game:GetService("ReplicatedStorage").Shared.Gameplay
local C, F = require(SG.Config), require(SG.Cosmetics)
if hook:Invoke("Persistent") then return "STOPPED: real save. Set ServerStorage.UseTestStore = true first." end
local out, pass, fail = {}, 0, 0
local function check(n, ok, i) if ok then pass += 1 else fail += 1 end if not ok then table.insert(out, "FAIL " .. n .. (i ~= nil and ": " .. tostring(i) or "")) end end
local function data() for _ = 1, 60 do local ok, d = pcall(function() return H:JSONDecode(hook:Invoke("Data", p)) end) if ok and type(d) == "table" and d.season then return d end task.wait(0.1) end error("no data") end
local function shop(w, a, b) return hook:Invoke("Shop", p, w, a, b) end
local function season(w, a, b) return hook:Invoke("Season", p, w, a, b) end
local function code(r) return type(r) == "table" and r.code or tostring(r) end
local function buy(k, s) task.wait(1.05) return code(shop("Buy", k, s)) end
local function pick(k, s) task.wait(1.05) return code(shop("UsePick", k, s)) end
local function claim(t, l) task.wait(0.35) return code(season("Claim", t, l)) end
local function receipt(pid, id) return shop("Receipt", { PurchaseId = pid, PlayerId = p.UserId, ProductId = id }) end
local function reset(rec) hook:Invoke("ResetProfile", p, rec) data() task.wait(0.6) hook:Invoke("TutorialSkip", p) return data() end -- (skipping is limited: twice a second)
local function record() hook:Invoke("Save", p) local r = H:JSONDecode(hook:Invoke("Record", p)) r.lock = nil return r end
local function count(d, sp) local n = 0 for _, x in pairs(d.pets.owned) do if x.species == sp then n += 1 end end return n end
local now = hook:Invoke("Now", p)
local DAY = 86400
local ids = { Look79 = 9200079, Look149 = 9200149, Look249 = 9200249, BundleStarter = 9200001, BundleFarmer = 9200002, BundleSupporter = 9200004, SeasonPass = 9200399, FighterMythic = 9201999, FighterRare = 9200250, HarvesterRare = 9200400 }

-- the lists themselves
for _, b in F.Bundles do check("bundle price is under its parts: " .. b.key, C.Shop.products[b.key].robux < F.AloneTotal(b)) for _, id in b.looks do check("bundle part exists " .. id, F.Items[id] ~= nil) end end
for _, item in F.List do check("slot of " .. item.id, F.SlotOf[item.slot] ~= nil and (item.price ~= nil or item.earn ~= nil or item.from ~= nil) and (not item.price or C.Shop.products["Look" .. item.price] ~= nil)) end
for l = 1, C.SeasonRules.levels do
	check("free reward " .. l, F.RewardOf(1, "free", l) ~= nil)
	local r = F.RewardOf(1, "pass", l)
	check("the pass never gives Coins or seeds " .. l, r == nil or (r.coins == nil and r.seeds == nil))
end

season("List", { { id = 1, name = "Test", start = now - 10 * DAY, weeks = 8 } })
local d = reset()
check("new player: no looks", next(d.looks.owned) == nil and d.looks.boost == 0)

-- 1 looks
check("id 0: not on sale", buy("Look79", "SparkTrail") == "not_available")
for k, id in ids do shop("SetId", k, id) end
check("wrong price product refused", buy("Look79", "SunTrail") == "bad_look")
check("a pet in a look product refused", buy("Look79", "GravelHound") == "bad_look")
check("a season look is not sold", buy("Look149", "CometTrail") == "bad_look")
check("bad types", buy("Look79", { 1 }) == "bad_look" and buy({}, 0 / 0) == "bad_request")
shop("Pending", "Look79", "SparkTrail")
check("look receipt", receipt("L1", ids.Look79) == "PurchaseGranted")
d = data()
check("look owned and worn at once", d.looks.owned.SparkTrail and d.looks.worn.trail == "SparkTrail" and p:GetAttribute("Look_trail") == "SparkTrail")
check("saved before yes", H:JSONDecode(hook:Invoke("Record", p)).data.looks.owned.SparkTrail == true)
check("same PurchaseId twice", receipt("L1", ids.Look79) == "PurchaseGranted" and next(data().store.credits) == nil)
check("buying an owned look refused", buy("Look79", "SparkTrail") == "owned")
shop("Pending", "Look79", "SparkTrail") -- paid twice at the same moment
check("bought twice: the second one becomes a pick", receipt("L2", ids.Look79) == "PurchaseGranted" and data().store.credits.Look79 == 1)
check("pick: not for a dearer look", pick("Look79", "SunTrail") == "too_dear")
check("pick: not for an owned look", pick("Look79", "SparkTrail") == "owned")
check("pick: not for a pet", pick("Look79", "GravelHound") == "bad_pick")
check("pick: not for a season look", pick("Look79", "CometTrail") == "bad_pick")
check("pick: a pick you don't have", pick("Look149", "SunTrail") == "no_pick")
check("pick used", pick("Look79", "BowTie") == "picked" and data().looks.owned.BowTie and data().store.credits.Look79 == nil)
-- leaving in the middle: the choice is saved, the receipt comes after the rejoin
shop("Pending", "Look149", "SunTrail") hook:Invoke("Save", p) hook:Invoke("Rejoin", p) data()
check("left during the purchase: granted on return", receipt("L3", ids.Look149) == "PurchaseGranted" and data().looks.owned.SunTrail == true)
shop("Pending", "Look149", "GoldFence") shop("FailSave", true)
check("failed save: not yet", receipt("L4", ids.Look149) == "NotProcessedYet")
shop("FailSave", false)
check("... then granted once", receipt("L4", ids.Look149) == "PurchaseGranted" and data().looks.owned.GoldFence == true and next(data().store.credits) == nil)

-- 2 wearing
local function wear(s, id) task.wait(0.2) return code(hook:Invoke("Wear", p, s, id)) end
check("wear owned", wear("trail", "SunTrail") == "worn" and p:GetAttribute("Look_trail") == "SunTrail")
check("wear not owned", wear("hatch", "Fireworks") == "not_owned" and p:GetAttribute("Look_hatch") == nil)
check("wear wrong slot", wear("fence", "SunTrail") == "bad_request")
check("wear bad types", wear(5, "SunTrail") == "bad_request" and wear("trail", 0 / 0) == "bad_request" and wear("trail", { "x" }) == "bad_request" and wear("nope", "") == "bad_request")
check("take off", wear("trail", "") == "worn" and p:GetAttribute("Look_trail") == nil)

-- 3 bundles
check("bundle: bad id has no window", buy("BundleNope") == "bad_request")
check("starter with two owned parts is still offered", H:JSONDecode(hook:Invoke("State", p)).store.bundles.BundleStarter == "yes")
check("bundle receipt", receipt("B1", ids.BundleStarter) == "PurchaseGranted")
d = data()
check("bundle: new part, and a pick for each owned part", d.looks.owned.PumpkinGuard and d.store.credits.Look79 == 2, H:JSONEncode(d.store.credits))
check("bundle: same PurchaseId", receipt("B1", ids.BundleStarter) == "PurchaseGranted" and data().store.credits.Look79 == 2)
check("bundle: owned now", buy("BundleStarter") == "owned")
check("farmer bundle", receipt("B2", ids.BundleFarmer) == "PurchaseGranted" and data().looks.boost > 7100 and data().looks.owned.Fountain)
check("growth boost works", hook:Invoke("GrowSpeed", p) == 1.25)
check("supporter", receipt("B3", ids.BundleSupporter) == "PurchaseGranted" and data().looks.owned.Supporter and data().store.credits.Look149 == 2)
shop("Credits", { Look79 = 9 })
check("a bundle whose picks could not be used is not sold", buy("BundleFighter") == "blocked" or H:JSONDecode(hook:Invoke("State", p)).store.bundles.BundleFighter == "blocked")
shop("Credits", {})

-- 4 paid pet picks (D-119)
hook:Invoke("SetLevel", p, 50, false)
shop("Pending", "FighterRare", "ShellguardCrab") receipt("P1", ids.FighterRare)
shop("Credits", { FighterRare = 2, FighterMythic = 1 })
check("a second copy with a pick", pick("FighterRare", "ShellguardCrab") == "picked" and count(data(), "ShellguardCrab") == 2)
check("a cheaper pet with a pick", pick("FighterMythic", "GravelHound") == "picked" and count(data(), "GravelHound") >= 1)
local dear for id, x in C.Pets do if x.role == "Raider" and x.rarity == "Epic" then dear = id end end
check("not a dearer pet", pick("FighterRare", dear) == "too_dear" and data().store.credits.FighterRare == 1)
hook:Invoke("SetLevel", p, 1, false)
check("too low a Level: the pick stays", pick("FighterRare", "ShellguardCrab") == "level" and data().store.credits.FighterRare == 1)
check("pick bad types", pick({}, 5) == "bad_request")

-- 5 the season
d = reset()
check("season starts at level 1", d.season.id == 1 and d.season.points == 0 and season("Snapshot").level == 1)
local c0 = d.economy.coins
check("claim level 1", claim("free", 1) == "claimed" and data().economy.coins == c0 + 250)
check("claim twice", claim("free", 1) == "claimed" and data().economy.coins == c0 + 250 and #season("ClaimAll").message > 0)
check("a level not reached", claim("free", 2) == "not_reached")
check("the pass row without the pass", claim("pass", 1) == "no_pass" and data().looks.owned.FirstHarvest == nil)
check("claim bad types", claim("free", 0) == "bad_request" and claim("free", 1.5) == "bad_request" and claim("free", 0 / 0) == "bad_request" and claim("free", "1") == "bad_request" and claim("gold", 1) == "bad_request" and claim("free", 31) == "bad_request" and claim("free", math.huge) == "bad_request")
season("Add", "harvest", 30)
check("points", data().season.points == 150)
season("Add", "harvest", 1e9)
check("the daily limit", data().season.points == 500)
season("Add", "nonsense", 5) season("Add", "harvest", 0 / 0) season("Add", "harvest", -5)
check("bad points do nothing", data().season.points == 500)
season("Points", 9 * 600)
check("level 10", season("Snapshot").level == 10)
check("pass receipt", receipt("S1", ids.SeasonPass) == "PurchaseGranted" and data().season.pass == true)
check("same receipt again", receipt("S1", ids.SeasonPass) == "PurchaseGranted" and (data().store.credits.SeasonPass or 0) == 0)
check("late buyer gets earlier pass gifts", claim("pass", 1) == "claimed" and data().looks.owned.FirstHarvest)
check("pass: buying again refused", buy("SeasonPass") == "owned")
receipt("S2", ids.SeasonPass)
check("paid twice: kept for the next season", data().store.credits.SeasonPass == 1)
task.wait(0.4)
check("claim all", code(season("ClaimAll")) == "claimed")
d = data()
check("claim all gave everything up to 10", d.looks.owned.Fireflies and d.looks.owned.PetalStorm and d.season.free["10"] and d.season.paid["10"] and not d.season.free["11"] and d.looks.boost > 0)
-- the end, with open rewards, while away
season("Points", 21 * 600) -- level 22: 11 to 22 are open
hook:Invoke("Save", p)
local rec = record()
local coins = rec.data.economy.coins
season("List", { { id = 1, name = "Test", start = now - 57 * DAY, weeks = 8 }, { id = 2, name = "Next", start = now - DAY, weeks = 8 } })
d = reset(H:JSONEncode(rec))
check("season over: open rewards given at the next join", d.economy.coins == coins + 1500 + 2000 + 2500 + 3000 + 3500 + 4000, d.economy.coins - coins)
check("... pass looks too", d.looks.owned.CrystalFence and d.looks.owned.FoxStatue and d.looks.owned.FlowerCrown and not d.looks.owned.CometTrail)
check("the next season starts clean, and the saved pass opens it", d.season.id == 2 and d.season.points == 0 and next(d.season.free) == nil and d.season.pass == true and (d.store.credits.SeasonPass or 0) == 0)
season("Step") hook:Invoke("Rejoin", p)
check("nothing given twice", data().economy.coins == d.economy.coins)
season("List", { { id = 2, name = "Next", start = now - 55 * DAY, weeks = 8 } })
d = reset()
check("last days: the pass is not sold", buy("SeasonPass") == "too_late")
-- a server that does not know the running season (an old version) must leave points and pass alone
season("Points", 700)
season("List", {})
season("Step") season("Add", "harvest", 5)
check("unknown season: points kept, nothing to claim", claim("free", 1) == "no_season" and data().season.id == 2 and data().season.points == 700)
season("List", { { id = 2, name = "Next", start = now + DAY, weeks = 8 } })
season("Step")
check("start day moved to later: points kept", data().season.id == 2 and data().season.points == 700)
season("List", { { id = 2, name = "Next", start = now - 57 * DAY, weeks = 8 } })
season("Step")
check("no season: nothing to claim, no points", claim("free", 1) == "no_season" and data().season.id == 0)
season("Add", "harvest", 5)
check("no season: still zero", data().season.points == 0)

-- 6 gifts for playing, old and broken saves
hook:Invoke("SetLevel", p, 10, false)
task.wait(12)
d = data()
check("Level gifts come by themselves", d.looks.owned.LeafTrail and d.looks.owned.StrawHat, H:JSONEncode(d.looks.owned))
rec = record() rec.schemaVersion = 13 rec.data.looks = nil rec.data.season = nil
d = reset(H:JSONEncode(rec))
check("a version 13 save opens", d.looks.boost == 0 and d.season.points == 0 and d.progression.level == 10)
check("... and is saved with the newest version", record().schemaVersion == require(game.ServerScriptService:FindFirstChild("Schema", true)).Version)
rec = record()
rec.data.looks = { owned = { SunTrail = true, FromTheFuture = true, BowTie = "yes" }, worn = { trail = "SunTrail", pet = "BowTie", fence = "SunTrail" }, boost = -5 }
rec.data.season = { id = "x", points = 1e99, pass = 1, free = { ["1"] = true, ["99"] = true, ["01"] = true }, today = { harvest = 1e9, bad = 5 } }
d = reset(H:JSONEncode(rec))
check("broken looks cleaned, unknown paid look kept", d.looks.owned.SunTrail and d.looks.owned.FromTheFuture and not d.looks.owned.BowTie and d.looks.worn.trail == "SunTrail" and d.looks.worn.pet == nil and d.looks.worn.fence == nil and d.looks.boost == 0)
check("broken season cleaned", d.season.id == 0 and d.season.pass == false)
season("List") shop("ResetIds")
return ("%d passed, %d failed\n%s"):format(pass, fail, table.concat(out, "\n"))
