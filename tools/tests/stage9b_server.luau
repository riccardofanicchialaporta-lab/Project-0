-- datamodel: Server (during a playtest, one player). Stage 9B checks: four crops, shop stock,
-- level locks, stock surviving rejoin, Worker favourite crops, harvest XP, night / weather.
-- Uses the Studio-only test hook and the in-memory store (ResetProfile). Never real data.
local Land = require(game:GetService("ReplicatedStorage").Shared.Gameplay.FarmLand) local function soil(l, i) local cf = Land.World(l, Land.Spot(i)) return { CFrame = cf, Position = cf.Position } end -- D-130: the usual place of plant i
local H = game:GetService("HttpService")
local hook = game:GetService("ServerStorage").GameplayTestHook
local p = game:GetService("Players"):GetPlayers()[1]
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (" — " .. tostring(info)) or ""))
end
local function data()
	for _ = 1, 40 do
		local raw = hook:Invoke("Data", p)
		local d = raw and H:JSONDecode(raw)
		if type(d) == "table" and d.farming then return d end
		task.wait(0.25)
	end
end
local function item(stock, crop) for _, it in ipairs(stock.items) do if it.crop == crop then return it end end end
local plot = p:GetAttribute("CropPlotId")
local lot = workspace.NightgardenMap.CropFarmDistrict:FindFirstChild(string.format("CropPlot_%02d", plot))
-- SAFETY: ResetProfile only works with the in-memory test store. If it refuses, Studio is using
-- REAL saves (API access on), so stop before changing anything.
if hook:Invoke("ResetProfile", p) ~= true then
	return "STOPPED: real saving is on. Turn off Studio access to API services to run this test."
end
data()
hook:Invoke("TutorialSkip", p)
-- shop stock
local s1, s2 = hook:Invoke("ShopStock", p), hook:Invoke("ShopStock", p)
check("stock is the same when asked twice", H:JSONEncode(s1) == H:JSONEncode(s2))
check("Emberroot always in stock, no limit", item(s1, "Emberroot").inStock and item(s1, "Emberroot").left == nil)
check("restock time is in the future, within 5 min", s1.restockAt > os.time() and s1.restockAt - os.time() <= 300)
hook:Invoke("SetCoins", p, 100000)
task.wait(0.4)
local r = hook:Invoke("BuySeeds", p, "Duskgrain", 1)
check("Duskgrain locked at Level 1", r and not r.ok and r.code == "locked", r and r.message)
task.wait(0.4)
r = hook:Invoke("BuySeeds", p, "Emberroot", 11)
check("more than 10 per buy refused", r and not r.ok and r.code == "bad_amount")
task.wait(0.4)
r = hook:Invoke("BuySeeds", p, "Emberroot", 0.5)
check("fraction refused", r and not r.ok and r.code == "bad_amount")
hook:Invoke("SetLevel", p, 10)
local bought = {}
for _, crop in ipairs({ "Duskgrain", "Thornberry", "Stormgourd" }) do
	local it = item(hook:Invoke("ShopStock", p), crop)
	task.wait(0.4)
	r = hook:Invoke("BuySeeds", p, crop, 1)
	if it.inStock then
		check(crop .. " in stock: buy 1 works", r and r.ok, r and r.message)
		bought[crop] = (it.left or 0) - 1
		task.wait(0.4)
		if bought[crop] >= 10 then -- at most 10 per buy: bring the stock below 10 first
			hook:Invoke("BuySeeds", p, crop, bought[crop] - 8)
			bought[crop] = 8
			task.wait(0.4)
		end
		local over = hook:Invoke("BuySeeds", p, crop, bought[crop] + 1)
		check(crop .. ": buying more than is left refused", over and not over.ok and (over.code == "not_enough_stock" or over.code == "out_of_stock"), over and over.message)
	else
		check(crop .. " sold out: buy refused with restock time", r and not r.ok and r.code == "out_of_stock" and string.find(r.message, "New stock in") ~= nil, r and r.message)
	end
end
-- rejoin keeps seeds and what was bought this window
local before = data()
hook:Invoke("Rejoin", p, 3)
local after = data()
local function seedList(d) -- sorted: JSON key order can change
	local l = {}
	for k, v in pairs(d.farming.seeds) do table.insert(l, k .. "=" .. v) end
	table.sort(l)
	return table.concat(l, ",")
end
check("rejoin keeps seeds", seedList(before) == seedList(after))
local same = true
for crop, left in pairs(bought) do
	local it = item(hook:Invoke("ShopStock", p), crop)
	same = same and ((it.left or 0) == left)
end
check("rejoin keeps the stock you already bought", same)
-- seed choice
hook:Invoke("GiveSeeds", p, "Thornberry", 2)
check("chosen seed is planted", hook:Invoke("PlantSeed", p, "Thornberry") == "Thornberry")
-- favourite crops (pure)
local fe = hook:Invoke("WorkerCompute", p, { "DuskRabbit" }, "Emberroot")
local ne = hook:Invoke("WorkerCompute", p, { "DuskRabbit" }, "Duskgrain")
check("favourite crop x1.5 (Dusk Rabbit on Emberroot 15%)", math.abs(fe.growth - 0.15) < 1e-9, fe.growth)
check("other crops get the plain power (10%)", math.abs(ne.growth - 0.10) < 1e-9, ne.growth)
local capped = hook:Invoke("WorkerCompute", p, { "EmberBee", "EmberBee", "EmberBee", "EmberBee" }, "Emberroot")
check("stacking still capped (mutation limit 150%)", capped.mutation <= 1.5 + 1e-9, capped.mutation)
-- harvest XP by crop
local d = data()
local lvl, xp = d.progression.level, d.progression.xp
hook:Invoke("PlantSeed", p, "Stormgourd")
hook:Invoke("GiveSeeds", p, "Stormgourd", 1)
hook:Invoke("SetBoost", p, 0) -- the Welcome Boost would double XP
local tile = soil(lot, 3) -- tile 1 holds the tutorial's free ripe crop
p.Character:PivotTo(tile.CFrame + Vector3.new(0, 4, 0))
task.wait(0.5)
r = hook:Invoke("TryPlant", p, plot, 3, "Stormgourd")
check("Stormgourd planted", r and r.ok, r and r.message)
hook:Invoke("SetTileMutation", p, 3, "None", "Normal")
hook:Invoke("SetTileReadyNow", p, 3)
task.wait(0.5)
local d0 = data()
r = hook:Invoke("TryHarvest", p, plot, 3)
local d1 = data()
local gained = (d1.progression.level - d0.progression.level) * 1e6 + d1.progression.xp - d0.progression.xp
check("Stormgourd harvest gives 42 XP", r and r.ok and gained == 42, gained)
-- night: one extra roll per night, marked on the tile
p.Character:PivotTo(soil(lot, 2).CFrame + Vector3.new(0, 4, 0))
task.wait(0.5)
r = hook:Invoke("TryPlant", p, plot, 2, "Thornberry")
check("Thornberry planted for night test", r and r.ok, r and r.message)
hook:Invoke("World", p, true, nil, 30)
task.wait(2.2)
local t2 = data().farming.tiles["2"]
check("night marks the crop's roll", t2 and t2.nightRoll ~= nil)
check("workspace says night", workspace:GetAttribute("NG_Night") == true)
-- weather
hook:Invoke("World", p, false, "Storm", 30)
task.wait(2.2)
t2 = data().farming.tiles["2"]
check("storm marks the crop's roll", t2 and t2.weatherRoll ~= nil)
check("workspace says Storm", workspace:GetAttribute("NG_Weather") == "Storm")
local readyBefore = t2 and t2.readyAt or 0
hook:Invoke("World", p, false, "SoftRain", 30)
task.wait(4.2)
t2 = data().farming.tiles["2"]
check("Soft Rain makes crops grow faster (~2 s sooner after 4 s)", t2 and readyBefore - t2.readyAt >= 1, t2 and readyBefore - t2.readyAt)
hook:Invoke("World", p, nil, nil, 0)
task.wait(1.2)
-- pure world clock
local w = hook:Invoke("World", p, nil, nil, 0)
check("world clock: phase end in the future", w.phaseEnds > os.time())
return pass .. " passed, " .. fail .. " failed\n" .. table.concat(out, "\n")
