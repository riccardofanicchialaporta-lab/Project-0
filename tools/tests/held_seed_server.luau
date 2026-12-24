-- D-137 a seed is planted only from the hand, the seed bar, and all 8 land steps. Server, one player, test store. Paste into execute_luau (Server).
local HS = game:GetService("HttpService")
local p = game.Players:GetPlayers()[1]
local h = game.ServerStorage.GameplayTestHook
local Land = require(game.ReplicatedStorage.Shared.Gameplay.FarmLand)
local Config = require(game.ReplicatedStorage.Shared.Gameplay.Config)
local pass, fails = 0, {}
local function check(name, ok, info) if ok then pass += 1 else table.insert(fails, name .. " [" .. tostring(info) .. "]") end end
local function data() for _ = 1, 20 do local s = h:Invoke("Data", p) if s then return HS:JSONDecode(s) end task.wait(0.2) end end
h:Invoke("ResetProfile", p) task.wait(2) h:Invoke("TutorialSkip", p) task.wait(0.6)
local plot = p:GetAttribute("CropPlotId")
local lot = workspace.NightgardenMap.CropFarmDistrict[string.format("CropPlot_%02d", plot)]
local function stand(x, z) p.Character:PivotTo(Land.World(lot, x, z, 4)) task.wait(0.35) end
local function plants() local n = 0 for _ in data().farming.tiles do n += 1 end return n end
local function plant(x, z) task.wait(0.3) local was = plants() h:Invoke("PlantReal", p, plot, x, z) return plants() - was end
local function hold(id) return h:Invoke("Hold", p, id) end
local function held() return (h:Invoke("Held", p)) end
local function bar() return select(2, h:Invoke("Held", p)) end
hold("") h:Invoke("SetLevel", p, 40)
for _, id in Config.CropOrder do h:Invoke("GiveSeeds", p, id, 3) end
stand(-43, -5)
check("no seed in the hand: refused", plant(-36, -5) == 0)
for name, id in { text = "Nothing", number = 5, table = {}, bool = true, nan = 0 / 0 } do check("hold refused: " .. name, not hold(id).ok and held() == nil) end
check("hold works", hold("Thornberry").ok and held() == "Thornberry" and p:GetAttribute("HeldSeed") == "Thornberry", held())
check("plants what is held", plant(-36, -5) == 1 and data().farming.seeds.Thornberry == 2, data().farming.seeds.Thornberry)
check("put away", hold("").ok and held() == nil and p:GetAttribute("HeldSeed") == "" and plant(-28, -5) == 0)
-- the bar: 5 places, they stay
local list = bar()
check("the bar has 5 different seeds", #list == 5, #list)
for _, id in list do hold(id) end
check("the places stay while you change", table.concat(bar(), ",") == table.concat(list, ","), table.concat(bar(), ","))
local new for _, id in Config.CropOrder do if not table.find(list, id) then new = id break end end
hold(new) local now, moved = bar(), 0
for i = 1, 5 do if now[i] ~= list[i] then moved += 1 end end
check("a sixth takes only the oldest place", moved == 1 and table.find(now, new) == 1, table.concat(now, ","))
-- the last seed empties the hand
hold("Thornberry") local left = data().farming.seeds.Thornberry local n = 0
for i = 1, left do n += plant(-20 - i * 8, 3) end
check("the last seed empties the hand", n == left and held() == nil and p:GetAttribute("HeldSeed") == "", tostring(n) .. " " .. tostring(held()))
check("no seeds of it: not held", hold("Thornberry").code == "no_seeds")
-- an old save
local before = data().farming h:Invoke("Rejoin", p, 5, "oldSeeds") task.wait(2.5) local after = data().farming
local same = after.expansionTier == before.expansionTier for id, k in before.seeds do same = same and after.seeds[id] == k end for k in before.tiles do same = same and after.tiles[k] ~= nil end
check("an old save keeps seeds and plants", same and type(after.recentSeeds) == "table" and #bar() == 5, #bar())
check("nothing in the hand after joining", held() == nil and p:GetAttribute("HeldSeed") == "", p:GetAttribute("HeldSeed"))
-- all eight land steps
plot = p:GetAttribute("CropPlotId") lot = workspace.NightgardenMap.CropFarmDistrict[string.format("CropPlot_%02d", plot)]
local count = plants()
for step, e in Config.Expansion do
	h:Invoke("SetLevel", p, e.level - 1) h:Invoke("SetCoins", p, e.coins) task.wait(0.55)
	check(e.name .. " needs its Level", h:Invoke("BuyLand", p, step).code == "level")
	h:Invoke("SetLevel", p, e.level) h:Invoke("SetCoins", p, e.coins - 1) task.wait(0.55)
	check(e.name .. " needs its Coins", h:Invoke("BuyLand", p, step).code == "coins")
	h:Invoke("SetCoins", p, e.coins) task.wait(0.55)
	local r = h:Invoke("BuyLand", p, step)
	check(e.name .. " opens", r.ok and lot:GetAttribute("Beds") == e.bed and data().economy.coins == 0, r.code)
	local x, z = Land.BedCentre(e.bed) stand(x, z) hold("Emberroot") h:Invoke("GiveSeeds", p, "Emberroot", 1)
	check(e.name .. " takes a plant", plant(x, z) == 1)
end
check("no plant was lost", plants() == count + 8, plants())
return string.format("held_seed: %d passed, %d failed\n%s", pass, #fails, table.concat(fails, "\n"))
