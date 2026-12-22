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
pullAll() check("pull -> plant", reach("plant"), step())
rejoin() check("rejoin at plant", step() == "plant", step())
plant(3) check("three seeds -> grow", reach("grow"), step())
rejoin() check("rejoin at grow", step() == "grow", step())
pullAll() check("all pulled -> sell", reach("sell"), step())
rejoin() check("rejoin at sell: the trader is there", step() == "sell" and lot():FindFirstChild("TutorialTrader") ~= nil, step())
local r = sell() check("the trader buys", r.ok and pets() == 1, r.code)
check("sell -> gift", step() == "gift" or step() == "shop", step())
rejoin() check("rejoin at gift goes on to the shop", reach("shop", 10), step())
check("the present is given once", pets() == 1, pets())
rejoin() check("rejoin at shop", step() == "shop", step())
r = h:Invoke("BuySeeds", p, "Emberroot", 1) check("shop -> home", r.ok and reach("home"), step())
rejoin() check("rejoin at home", step() == "home", step())
plant(1) plant(5) check("home -> loop", reach("loop") or step() == "done", step())
rejoin() check("rejoin at loop: the session ends", reach("done", 12), step())
rejoin() check("it stays finished", step() == "done" and pets() == 1, step())

-- 2. skipping
fresh() h:Invoke("TutorialSkip", p) task.wait(0.6) h:Invoke("TutorialSkip", p) task.wait(0.3)
check("skip ends it, one present", step() == "done" and pets() == 1, pets())

-- 3. everything planted at once, the slow seeds may go on growing
fresh() pullAll() reach("plant") plant(6)
check("six seeds -> grow", reach("grow"), step())
for i = 1, 3 do local k for key, t in data().farming.tiles do if not k or t.readyAt < data().farming.tiles[k].readyAt then k = key end end h:Invoke("SetTileReadyNow", p, tonumber(k)) task.wait(0.3) h:Invoke("HelpHarvest", p, tonumber(k)) end
check("the fast ones are enough, no wait of two minutes", reach("sell", 8), step())

-- 4. sold at the Market before the trader
h:Invoke("SellAll", p) task.wait(0.3) r = sell()
check("nothing left to sell: the present still comes", r.ok and pets() == 1, r.code)

-- 5. at the shop without Coins
check("on to the shop", reach("shop", 12), step())
h:Invoke("SetCoins", p, 0) h:Invoke("GiveSeeds", p, "Emberroot", -seeds())
check("no Coins and no seeds: free seeds, go home", reach("home", 9) and seeds() > 0, step() .. " " .. seeds())

-- 6. a full farm at "go home and plant"
h:Invoke("GiveSeeds", p, "Emberroot", 30) h:Invoke("SetTutorial", p, 5)
for i = 1, 16 do h:Invoke("TryPlant", p, p:GetAttribute("CropPlotId"), i, "Emberroot") local x, z = Land.Spot(math.min(16, i + 1)) stand(x, z) end
h:Invoke("SetTutorial", p, 7) check("a full farm does not block the end", reach("loop", 6) or step() == "done", step())

-- 7. dying
fresh()
local old = p.Character old.Humanoid.Health = 0
local c = os.clock() while (p.Character == old or not p.Character) and os.clock() - c < 12 do task.wait(0.2) end task.wait(1.2)
local x, z = Land.Local(lot(), p.Character:GetPivot().Position)
check("after dying: on the own farm, same step", step() == "pull" and Land.Outside(lot(), p.Character:GetPivot().Position) <= 0, step() .. " " .. tostring(x) .. " " .. tostring(z))

-- 8. the Help button does each step
local function help() h:Invoke("TutorialHelp", p) task.wait(0.7) end
help() check("help: pull", reach("plant", 4), step())
for _ = 1, 3 do help() end check("help: plant", reach("grow", 4), step())
ripen() for _ = 1, 3 do help() end check("help: pull them all", reach("sell", 5), step())
help() local t = lot():FindFirstChild("TutorialTrader") check("help: beside the trader", t and (t.PrimaryPart.Position - p.Character:GetPivot().Position).Magnitude < 12)
sell() reach("shop", 12) help()
local pad = workspace.NightgardenMap.ServiceRow.SeedShop.ServicePoint_Reserved
check("help: at the Seed Shop", (pad.Position - p.Character:GetPivot().Position).Magnitude < 14, (pad.Position - p.Character:GetPivot().Position).Magnitude)
h:Invoke("BuySeeds", p, "Emberroot", 1) reach("home") help() check("help: plant at home", reach("loop", 4), step())
check("and it ends", reach("done", 12), step())
help() check("help does nothing afterwards", step() == "done")
return "pass " .. pass .. " fail " .. #fails .. "\n" .. table.concat(fails, "\n")
