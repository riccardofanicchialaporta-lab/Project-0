-- The first session: nobody gets stuck. Server, one player, test store. Paste into execute_luau (Server) in a playtest.
-- Skipping, wrong order, dying, rejoining at every step, no Coins, no seeds, a full farm, the Help button.
local HS = game:GetService("HttpService")
local p = game.Players:GetPlayers()[1]
local h = game.ServerStorage.GameplayTestHook
local Config = require(game.ReplicatedStorage.Shared.Gameplay.Config)
local Land = require(game.ReplicatedStorage.Shared.Gameplay.FarmLand)
local pass, fails = 0, {}
local function check(name, ok, info) if ok then pass += 1 else table.insert(fails, name .. " [" .. tostring(info) .. "]") end end
local function data() for _ = 1, 40 do local ok, d = pcall(function() return HS:JSONDecode(h:Invoke("Data", p)) end) if ok and type(d) == "table" and d.economy then return d end task.wait(0.1) end error("no data") end
local function step() local t = data().tutorial return if t.done then "done" else Config.TutorialSteps[t.step].id end
local function reach(id, s) local c = os.clock() while os.clock() - c < (s or 6) do if step() == id then return true end task.wait(0.15) end return false end
local function fresh() h:Invoke("ResetProfile", p) task.wait(1.2) end
local function lot() return workspace.NightgardenMap.CropFarmDistrict[string.format("CropPlot_%02d", p:GetAttribute("CropPlotId"))] end
local function stand(x, z) p.Character:PivotTo(Land.World(lot(), x, z, 4)) task.wait(0.3) end
local function ripen() for k in data().farming.tiles do h:Invoke("SetTileReadyNow", p, tonumber(k)) end end
local function pullAll() for k in data().farming.tiles do local i = tonumber(k) h:Invoke("SetTileReadyNow", p, i) task.wait(0.3) h:Invoke("HelpHarvest", p, i) end end
local function plant(n) local plot = p:GetAttribute("CropPlotId") stand(-43, -5) for i = 1, n do h:Invoke("PlantAt", p, plot, -58 + (i - 1) % 5 * 7, -10 + (i - 1) // 5 * 7) task.wait(0.27) end end
local function sell() local t = lot():FindFirstChild("TutorialTrader") if t then p.Character:PivotTo(t.PrimaryPart.CFrame * CFrame.new(0, 1, 6)) task.wait(0.4) end return h:Invoke("TraderSell", p) end
local function pets() local n = 0 for _ in data().pets.owned do n += 1 end return n end
local function seeds() local n = 0 for _, k in data().farming.seeds do n += k end return n end
local function rejoin() h:Invoke("Rejoin", p, 1) task.wait(1) end

-- 1. the normal way, leaving and coming back at every step
fresh()
check("starts at pull with a ripe crop", step() == "pull" and next(data().farming.tiles) ~= nil, step())
rejoin() check("rejoin at pull", step() == "pull" and next(data().farming.tiles) ~= nil, step())
pullAll() check("pull -> sell", reach("sell"), step())
rejoin() check("rejoin at sell: the trader is there", step() == "sell" and lot():FindFirstChild("TutorialTrader") ~= nil, step())
local r = sell() check("the trader buys -> shop, no pet yet", r.ok and reach("shop") and pets() == 0, r.code .. " " .. step())
check("the trader is gone and pays once", lot():FindFirstChild("TutorialTrader") == nil and not h:Invoke("TraderSell", p).ok)
rejoin() check("rejoin at shop", step() == "shop", step())
r = h:Invoke("BuySeeds", p, "Emberroot", 1) check("shop -> home", r.ok and reach("home"), step())
rejoin() check("rejoin at home", step() == "home", step())
plant(1) check("home -> the first pet", reach("gift", 3) or step() == "done", step())
check("the first seeds grow in 10 s", (function() for _, t in data().farming.tiles do if t.readyAt - t.plantedAt > Config.Tutorial.firstPlantSeconds + 1 then return false end end return true end)())
rejoin() check("rejoin at the pet: it ends, one pet", reach("done", 9) and pets() == 1, step() .. " " .. pets())
rejoin() check("it stays finished", step() == "done" and pets() == 1, step())

-- 2. skipping at once
fresh() h:Invoke("TutorialSkip", p) task.wait(0.6) h:Invoke("TutorialSkip", p) task.wait(0.3)
check("skip ends it, one present", step() == "done" and pets() == 1, pets())

-- 3. everything planted before anything else
fresh() plant(6) pullAll()
check("planting first is no problem", reach("sell") or step() == "shop", step())

-- 4. sold at the Market before the trader
fresh() pullAll() reach("sell") h:Invoke("SellAll", p)
check("nothing left for the trader: on to the shop", reach("shop", 8), step())

-- 5. at the shop without Coins, then at home without seeds
h:Invoke("SetCoins", p, 0) h:Invoke("GiveSeeds", p, "Emberroot", -seeds())
check("no Coins and no seeds: free seeds, go home", reach("home", 9) and seeds() > 0, step() .. " " .. seeds())
h:Invoke("GiveSeeds", p, "Emberroot", -seeds()) task.wait(4)
check("the same at home", step() == "home" and seeds() > 0, step() .. " " .. seeds())
h:Invoke("GiveSeeds", p, "Emberroot", -seeds()) h:Invoke("SetCoins", p, 500)
check("seeds gone, Coins left: back to the shop", reach("shop", 6), step())

-- 6. a full farm at "plant it"
h:Invoke("GiveSeeds", p, "Emberroot", 30)
for i = 1, 16 do local x, z = Land.Spot(i) stand(x, z) h:Invoke("TryPlant", p, p:GetAttribute("CropPlotId"), i, "Emberroot") end
h:Invoke("SetTutorial", p, 7) check("a full farm does not block the end", reach("done", 12), step())

-- 7. saves from the older, longer first session
for old = 2, 8 do
	fresh() h:Invoke("SetCoins", p, 100) h:Invoke("SetTutorial", p, old) rejoin()
	local s = step()
	check("old step " .. old .. " goes on", (old <= 3 and s == "shop") or (old == 4 and (s == "sell" or s == "shop")) or (old == 6 and s == "shop") or (old == 7 and s == "home") or ((old == 5 or old == 8) and reach("done", 9)), s)
end

-- 8. dying
fresh()
local old = p.Character old.Humanoid.Health = 0
local c = os.clock() while (p.Character == old or not p.Character) and os.clock() - c < 12 do task.wait(0.2) end task.wait(1.2)
check("after dying: on the own farm, same step", step() == "pull" and Land.Outside(lot(), p.Character:GetPivot().Position) <= 0, step())

-- 9. the Help button does each step; "go" only travels
local function help(go) h:Invoke("TutorialHelp", p, go) task.wait(0.7) end
help() check("help: pull", reach("sell", 4), step())
help() local t = lot():FindFirstChild("TutorialTrader") check("help: beside the trader", t and (t.PrimaryPart.Position - p.Character:GetPivot().Position).Magnitude < 12)
sell() reach("shop", 5) help("go")
local pad = workspace.NightgardenMap.ServiceRow.SeedShop.ServicePoint_Reserved
check("go: at the Seed Shop", (pad.Position - p.Character:GetPivot().Position).Magnitude < 14, (pad.Position - p.Character:GetPivot().Position).Magnitude)
h:Invoke("BuySeeds", p, "Emberroot", 1) reach("home") help("go")
check("go: at home, not planted for you", step() == "home" and Land.Outside(lot(), p.Character:GetPivot().Position) <= 0, step())
help() check("help: plants", reach("gift", 3) or step() == "done", step())
check("and it ends", reach("done", 9) and pets() == 1, step())
help() check("help does nothing afterwards", step() == "done")
return "pass " .. pass .. " fail " .. #fails .. "\n" .. table.concat(fails, "\n")
