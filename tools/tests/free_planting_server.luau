-- D-130 free planting and farm land. Server, one player, test store. Paste into execute_luau (Server) during a playtest.
local HS = game:GetService("HttpService")
local p = game.Players:GetPlayers()[1]
local h = game.ServerStorage.GameplayTestHook
local Land = require(game.ReplicatedStorage.Shared.Gameplay.FarmLand)
local Config = require(game.ReplicatedStorage.Shared.Gameplay.Config)
local pass, fails = 0, {}
local function check(name, ok, info) if ok then pass += 1 else table.insert(fails, name .. " [" .. tostring(info) .. "]") end end
local function data() for _ = 1, 20 do local s = h:Invoke("Data", p) if s then return HS:JSONDecode(s) end task.wait(0.2) end end
h:Invoke("ResetProfile", p) task.wait(3) h:Invoke("TutorialSkip", p) h:Invoke("GiveSeeds", p, "Emberroot", 6) task.wait(1)
local plot = p:GetAttribute("CropPlotId")
local lot = workspace.NightgardenMap.CropFarmDistrict[string.format("CropPlot_%02d", plot)]
local function stand(x, z) p.Character:PivotTo(Land.World(lot, x, z, 4)) task.wait(0.35) end
local function plant(x, z) task.wait(0.28) return h:Invoke("PlantAt", p, plot, x, z, "Emberroot") end
local function parts() local n = 0 for _, t in lot.PlantingTiles:GetChildren() do if t:GetAttribute("TileIndex") then n += 1 end end return n end
check("a new farm has 2 fields", lot:GetAttribute("Beds") == 2, lot:GetAttribute("Beds"))
check("a new farm is empty (D-137)", parts() == 0, parts())
stand(-43, -5)
local before = data()
local r = plant(-40.33, -4.18)
local d = data()
local found for k, t in d.farming.tiles do if t.x and math.abs(t.x + 40.3) < 0.01 and math.abs(t.z + 4.2) < 0.01 then found = k end end
check("plants exactly where asked", r.ok and found ~= nil, r.code)
check("one seed is used", d.farming.seeds.Emberroot == before.farming.seeds.Emberroot - 1, d.farming.seeds.Emberroot)
check("its part is at that place", (function() for _, t in lot.PlantingTiles:GetChildren() do if t:GetAttribute("X") == -40.3 then return (t.Position - Land.World(lot, -40.3, -4.2).Position).Magnitude < 0.1 end end end)())
local r2 = plant(-40.3, -4.2)
local close = 0 local list = {} for _, t in data().farming.tiles do if t.x then table.insert(list, t) end end
for i, a in list do for j = i + 1, #list do if (a.x - list[j].x) ^ 2 + (a.z - list[j].z) ^ 2 < (Land.gap - 0.2) ^ 2 then close += 1 end end end
check("never two plants in one place", close == 0, r2.code)
for name, a in { nan = { 0 / 0, 0 }, inf = { math.huge, 0 }, text = { "a", 1 }, far = { 5000, 0 }, path = { 0, 0 }, wild = { -43, 26 }, outside = { -43, -60 }, edge = { -43 + 30.5, -5 } } do
	local x = plant(a[1], a[2]) check("refused: " .. name, not x.ok, x.code) end
stand(43, -5)
local x = plant(-60, -5) check("refused: too far away", not x.ok and x.code == "too_far", x.code)
task.wait(0.3) h:Invoke("PlantAt", p, plot, 40, -5, "Emberroot") local fast = h:Invoke("PlantAt", p, plot, 50, -5, "Emberroot") check("refused: too fast", not fast.ok and fast.code == "rate_limited", fast.code)
-- fill the farm
h:Invoke("SetCoins", p, 100000)
for _ = 1, 6 do task.wait(1.1) h:Invoke("BuySeeds", p, "Emberroot", 5) end
local seeds = data().farming.seeds.Emberroot
local taken = function() local out = {} for k, t in data().farming.tiles do local tx, tz = t.x, t.z if not tx then tx, tz = Land.Spot(tonumber(k)) end table.insert(out, { x = tx, z = tz }) end return out end
local n = 0
for bed = 1, 2 do local cx, cz = Land.BedCentre(bed) for i = -1, 1 do stand(cx + i * 18, cz) for _ = 1, 9 do local t = taken() if #t >= 24 or (data().farming.seeds.Emberroot or 0) < 1 then break end local fx, fz = Land.Nearest(cx + i * 18, cz, 2, t, 12) if fx then plant(fx, fz) n += 1 end end end end
local count = #taken()
check("24 plants fit on 2 fields (seeds " .. seeds .. ")", count == 24, count)
stand(-43, -5) local full = plant(-50, 3) check("refused: the land is full", not full.ok and (full.code == "full" or full.code == "no_seeds"), full.code)
-- land
h:Invoke("SetLevel", p, 1) h:Invoke("SetCoins", p, 5000)
local l = h:Invoke("BuyLand", p, 1) check("field 3 needs Level 3", not l.ok and l.code == "level", l.code)
h:Invoke("SetLevel", p, 4) h:Invoke("SetCoins", p, 100) task.wait(0.6)
l = h:Invoke("BuyLand", p, 1) check("field 3 needs Coins", not l.ok and l.code == "coins", l.code)
h:Invoke("SetCoins", p, 5000) task.wait(0.6)
l = h:Invoke("BuyLand", p, 2) check("no step can be skipped", not l.ok, l.code) task.wait(0.6)
l = h:Invoke("BuyLand", p, 0 / 0) check("not a number is refused", not l.ok, l.code) task.wait(0.6)
l = h:Invoke("BuyLand", p, 1) check("field 3 opens", l.ok, l.code)
check("it costs its price", data().economy.coins == 5000 - Config.Expansion[1].coins, data().economy.coins)
check("the farm shows 3 fields", lot:GetAttribute("Beds") == 3, lot:GetAttribute("Beds"))
task.wait(0.6) l = h:Invoke("BuyLand", p, 1) check("the same field is not sold twice", not l.ok, l.code)
stand(-43, 26) local r3 = plant(-43, 26) check("field 3 takes plants", r3.ok, r3.code)
-- saved and loaded again
local old = data() h:Invoke("Rejoin", p, 5) task.wait(3) local new = data()
local same = true for k, t in old.farming.tiles do local u = new.farming.tiles[k] if not u or u.x ~= t.x or u.z ~= t.z then same = false end end
check("every plant is at its place after a rejoin", same and new.farming.expansionTier == 1, new.farming.expansionTier)
-- a save from before D-130
h:Invoke("Save", p) local rec = HS:JSONDecode(h:Invoke("Record", p)) rec.lock = nil rec.schemaVersion = 12
local f = rec.data.farming f.landVersion = nil f.expansionTier = 2
f.tiles = { ["1"] = { crop = "Emberroot", plantedAt = 1, readyAt = 2, size = "Normal", mutation = "None" }, ["18"] = { crop = "Emberroot", plantedAt = 1, readyAt = 2, size = "Large", mutation = "None" } }
h:Invoke("ResetProfile", p, HS:JSONEncode(rec)) task.wait(3) local c = data()
check("old land becomes new fields", c.farming.expansionTier == 3 and lot:GetAttribute("Beds") == 5, c.farming.expansionTier)
check("old plants are still there", c.farming.tiles["1"] ~= nil and c.farming.tiles["18"] ~= nil and parts() == 2, parts())
return "pass " .. pass .. " fail " .. #fails .. "\n" .. table.concat(fails, "\n")
