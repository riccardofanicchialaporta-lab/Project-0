-- datamodel: Server (during a playtest, one player, test store). D-152: plants that stay and grow fruit again, picking, the shovel, old and broken saves.
return function()
local HS = game:GetService("HttpService")
local p = game.Players:GetPlayers()[1]
local h = game.ServerStorage.GameplayTestHook
if h:Invoke("Persistent") then return "STOPPED: real save" end
local Land = require(game.ReplicatedStorage.Shared.Gameplay.FarmLand)
local Config = require(game.ReplicatedStorage.Shared.Gameplay.Config)
local out, pass, fail = {}, 0, 0
local function check(name, ok, info) if ok then pass += 1 else fail += 1 end table.insert(out, (ok and "PASS " or "FAIL ") .. name .. " [" .. tostring(info) .. "]") end
local function data() for _ = 1, 30 do local s = h:Invoke("Data", p) if s then return HS:JSONDecode(s) end task.wait(0.2) end end
local function fresh() h:Invoke("ResetProfile", p) task.wait(2) h:Invoke("TutorialSkip", p) h:Invoke("SetLevel", p, 40, false) h:Invoke("SetBoost", p, 0) h:Invoke("World", p, false, nil, 600) task.wait(0.5) end
fresh()
local plot = p:GetAttribute("CropPlotId")
local lot = workspace.NightgardenMap.CropFarmDistrict[string.format("CropPlot_%02d", plot)]
local function stand(x, z) p.Character:PivotTo(Land.World(lot, x, z, 4)) task.wait(0.35) end
local function part(i) return lot.PlantingTiles:FindFirstChild("Tile_" .. i) end
local function tile(i, change) return h:Invoke("Tile", p, i, change) end
local function bag(crop) local n = 0 for _, s in data().economy.inventory do if s.crop == crop then n += s.count end end return n end
local function plant(crop, x, z) h:Invoke("GiveSeeds", p, crop, 1) task.wait(0.3) local before = data().farming.tiles local r = h:Invoke("PlantAt", p, plot, x, z, crop) for k in data().farming.tiles do if not before[k] then return tonumber(k), r end end return nil, r end
stand(-43, -5)
for _, crop in { "Thornberry", "Moonpepper", "Glassmelon", "Wyrmvine" } do
	local def = Config.Crops[crop]
	check(crop .. ": 3 fruits, 9 picks, one each", def.fruits == 3 and def.picks == 9 and def.harvestQuantity == 1 and Config.PlantUnits(def) == 9)
	check(crop .. ": a seed pays back about as before (sale / price 3.4 to 1.9)", Config.PlantUnits(def) * def.sellPrice / def.seedPrice > 1.8, string.format("%.2f", 9 * def.sellPrice / def.seedPrice))
end
for _, crop in { "Emberroot", "Duskgrain", "Stormgourd", "Voidbloom" } do check(crop .. ": still one harvest", Config.Crops[crop].fruits == nil and Config.PlantUnits(Config.Crops[crop]) == 2) end
local a, r = plant("Thornberry", -45, -5)
check("planted", a ~= nil and r.ok, r.code)
local t = tile(a)
check("three fruits, nine picks", t.left == 9 and #t.more == 2 and t.slot == 1, t.left)
check("full-grown when the first fruit is ripe, the others later", t.adultAt == t.readyAt and t.more[1].readyAt > t.readyAt and t.more[2].readyAt > t.more[1].readyAt, t.more[2].readyAt - t.plantedAt)
task.wait(1.2)
check("size and look of unripe fruit stay secret", part(a):GetAttribute("Fruits"):match("^1,%d+,%d+,,;2,%d+,%d+,,;3,%d+,%d+,,$") ~= nil and part(a):GetAttribute("SizeId") == nil, part(a):GetAttribute("Fruits"))
check("one press picks (no hold)", part(a).HarvestPrompt.HoldDuration == 0)
r = h:Invoke("TryHarvest", p, plot, a) check("unripe is refused", not r.ok and r.code == "not_ready_crop", r.code)
tile(a, { readyAt = os.time() - 1, size = "Large", mutation = "Golden", adultAt = os.time() - 1 }) task.wait(1.3)
check("a ripe fruit shows its size and look", part(a):GetAttribute("Fruits"):find("Large,Golden", 1, true) ~= nil and part(a):GetAttribute("Ready") == true, part(a):GetAttribute("Fruits"))
local before = data()
r = h:Invoke("TryHarvest", p, plot, a) t = tile(a)
local after = data()
check("one Golden fruit in the bag", r.ok and r.quantity == 1 and bag("Thornberry") == 1 and after.economy.inventory["Thornberry|Large|Golden"] ~= nil, r.message)
check("the plant stays, 8 left", t ~= nil and t.left == 8 and #t.more == 2, t and t.left)
local new for _, f in { t, t.more[1], t.more[2] } do if f.slot == 1 then new = f end end
check("a new fruit grows there, `regrow` times the growing time", new and math.abs(new.readyAt - new.plantedAt - Config.Crops.Thornberry.growSeconds * Config.Crops.Thornberry.regrow) <= 1, new and new.readyAt - new.plantedAt)
check("the first to ripen is in front", t.readyAt <= t.more[1].readyAt and t.readyAt <= t.more[2].readyAt)
local gained = (after.progression.level - before.progression.level) * 1e6 + after.progression.xp - before.progression.xp
check("a fruit gives half a harvest's XP", gained == (Config.HarvestXp("Thornberry") + Config.Xp.mutationBonus) // 2, gained)
-- worth of the farm: every ripe fruit counts
h:Invoke("SetTileReadyNow", p, a) t = tile(a)
local sum = 0 for _, f in { t, t.more[1], t.more[2] } do sum += Config.UnitValue("Thornberry", f.size, f.mutation) end
task.wait(2.5) check("Farm Worth counts all ripe fruits", lot:GetAttribute("FarmWorth") == nil or math.abs(lot:GetAttribute("FarmWorth") - sum) <= 1, tostring(lot:GetAttribute("FarmWorth")) .. " / " .. sum)
-- a thief takes one and it comes back
local took = h:Invoke("TakeFruit", p, a) t = tile(a)
check("a thief takes one fruit, the plant stays", took.stays and t.left == 7 and #t.more == 2, t.left)
check("it comes back to its place", h:Invoke("GiveBack", p, a, took.fruit) == true and tile(a).left == 8 and #tile(a).more == 2)
local seen = {} t = tile(a) for _, f in { t, t.more[1], t.more[2] } do seen[f.slot] = true end check("three different places", seen[1] and seen[2] and seen[3])
check("never more fruit than the plant had", (function() local x = tile(a, { left = 9 }) return h:Invoke("GiveBack", p, a, took.fruit) == false end)())
tile(a, { left = 8 })
-- saved and loaded
local old = data() h:Invoke("Rejoin", p, 5) task.wait(2.5) local d = data()
local o, n = old.farming.tiles[tostring(a)], d.farming.tiles[tostring(a)]
check("a rejoin keeps every fruit", n and n.left == o.left and #n.more == #o.more and n.size == o.size and n.more[1].size == o.more[1].size and n.more[1].mutation == o.more[1].mutation and n.more[2].readyAt == o.more[2].readyAt and n.adultAt == o.adultAt)
-- pick it empty
stand(-45, -2)
local had, picks, guard = bag("Thornberry"), 0, 0
while tile(a) and guard < 20 do guard += 1 h:Invoke("SetTileReadyNow", p, a) task.wait(0.27) if h:Invoke("TryHarvest", p, plot, a).ok then picks += 1 end end
check("nine picks in all, then the plant is gone", picks == 8 and bag("Thornberry") == had + 8 and tile(a) == nil, picks .. " picks, bag +" .. bag("Thornberry") - had)
task.wait(0.3) check("its part is gone", part(a) == nil)
-- the shovel
local b = plant("Wyrmvine", -45, -5)
stand(43, 20) task.wait(0.5) r = h:Invoke("DigUp", p, plot, b) check("dig: too far", not r.ok and r.code == "too_far", r.code)
stand(-45, -2) task.wait(0.5)
for name, bad in { nan = 0 / 0, text = "x", half = 1.5, zero = 0, big = 1e9 } do r = h:Invoke("DigUp", p, plot, bad) check("dig refused: " .. name, not r.ok and tile(b) ~= nil, r.code) end
r = h:Invoke("DigUp", p, plot + 1, b) check("dig: not my farm", not r.ok, r.code) task.wait(0.5)
h:Invoke("SetTileReadyNow", p, b) r = h:Invoke("DigUp", p, plot, b) check("dig: ripe fruit is safe", not r.ok and r.code == "ripe" and tile(b) ~= nil, r.code) task.wait(0.5)
local x = tile(b) local later = os.time() + 500 x = tile(b, { readyAt = later, more = { { slot = 2, plantedAt = os.time(), readyAt = later, size = "Normal", mutation = "None" } } })
local s0, bag0 = data().farming.seeds.Wyrmvine or 0, bag("Wyrmvine")
r = h:Invoke("DigUp", p, plot, b) check("dig: the plant is gone, nothing back", r.ok and tile(b) == nil and (data().farming.seeds.Wyrmvine or 0) == s0 and bag("Wyrmvine") == bag0, r.code)
task.wait(0.5) r = h:Invoke("DigUp", p, plot, b) check("dig: empty soil", not r.ok and r.code == "empty", r.code)
-- rain makes every fruit faster
local c = plant("Moonpepper", -45, -5) t = tile(c) local r1, r2 = t.readyAt, t.more[2].readyAt
h:Invoke("World", p, false, "SoftRain", 60) task.wait(6) t = tile(c)
check("Soft Rain: all fruits grow faster", r1 - t.readyAt >= 1 and r2 - t.more[2].readyAt >= 1 and t.adultAt < t.born + 1500, (r1 - t.readyAt) .. ", " .. (r2 - t.more[2].readyAt)) h:Invoke("World", p, false, nil, 600)
-- away for long: only the first hours count, for every fruit
tile(c, { readyAt = os.time() + 1000, adultAt = os.time() + 1000 }) t = tile(c)
local left1, left2 = t.readyAt - os.time(), t.more[2].readyAt - os.time()
h:Invoke("Rejoin", p, Config.OfflineGrowthCapSeconds + 5000) task.wait(2.5) t = tile(c)
check("the offline limit moves every fruit alike", t and math.abs((t.more[2].readyAt - t.readyAt) - (left2 - left1)) <= 2 and t.adultAt == t.readyAt, t and (t.more[2].readyAt - t.readyAt) .. " / " .. (left2 - left1))
-- a save from before D-152, and a broken one
h:Invoke("Save", p) local rec = HS:JSONDecode(h:Invoke("Record", p)) rec.lock = nil
local now = os.time()
rec.data.farming.tiles = {
	["1"] = { crop = "Glassmelon", plantedAt = now - 100, readyAt = now - 50, size = "Giant", mutation = "Frozen", x = -45, z = -5 },
	["2"] = { crop = "Thornberry", plantedAt = now, readyAt = now + 50, size = "Normal", mutation = "None", x = -30, z = -5, slot = 99, left = 1e12, born = "x", adultAt = {}, more = { "x", { slot = 1 }, { slot = 1, readyAt = "z" }, { slot = 2, size = "Huge", mutation = "Hax" }, { slot = 3 }, { slot = 3 } } },
	["3"] = { crop = "Emberroot", plantedAt = now, readyAt = now + 50, size = "Normal", mutation = "None", x = -60, z = -5, left = 50, more = { { slot = 2 } } },
	["4"] = { crop = "Wyrmvine", plantedAt = now, readyAt = now + 50, size = "Normal", mutation = "None", x = -60, z = 3, slot = 2, left = 1, more = { { slot = 1 }, { slot = 3 } } },
}
h:Invoke("ResetProfile", p, HS:JSONEncode(rec)) task.wait(2.5) d = data().farming.tiles
check("an old plant keeps its ripe crop and gets all fruits", d["1"] and d["1"].size == "Giant" and d["1"].mutation == "Frozen" and d["1"].left == 9 and #d["1"].more == 2, d["1"] and d["1"].left)
check("broken numbers are cleaned", d["2"] and d["2"].left == 9 and d["2"].slot >= 1 and d["2"].slot <= 3 and #d["2"].more <= 2 and d["2"].more[1].size == "Normal" and d["2"].more[1].mutation == "None", HS:JSONEncode(d["2"] and d["2"].more))
check("a normal crop never gets fruits", d["3"] and d["3"].left == nil and d["3"].more == nil)
check("no more fruits than picks left", d["4"] and d["4"].left == 1 and #d["4"].more == 0, d["4"] and #d["4"].more)
stand(-45, -2) r = h:Invoke("TryHarvest", p, plot, 1) check("the old plant can be picked and stays", r.ok and tile(1) ~= nil and tile(1).left == 8, r.message)
return pass .. " passed, " .. fail .. " failed\n" .. table.concat(out, "\n")
end