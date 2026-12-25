-- datamodel: Server (playtest, one player, test store). The Sell Anywhere game pass: who may sell where, never in a fight,
-- and ownership only from Roblox's own answer (faked here; no real purchase is made).
local H = game:GetService("HttpService")
local h = game.ServerStorage.GameplayTestHook
if h:Invoke("Persistent") then return "STOPPED: real saving is on." end
local p = game.Players:GetPlayers()[1]
local Config = require(game.ReplicatedStorage.Shared.Gameplay.Config)
local Land = require(game.ReplicatedStorage.Shared.Gameplay.FarmLand)
local pass, fails = 0, {}
local function check(name, ok, info) if ok then pass += 1 else table.insert(fails, "FAIL " .. name .. " [" .. tostring(info) .. "]") end end
local function data() for _ = 1, 60 do local ok, d = pcall(function() return H:JSONDecode(h:Invoke("Data", p)) end) if ok and type(d) == "table" and d.store then return d end task.wait(0.1) end error("no data") end
local function shop(what, a, b) return h:Invoke("Shop", p, what, a, b) end
local function crops() local n = 0 for _, s in data().economy.inventory do n += s.count end return n end
local function lot() return workspace.NightgardenMap.CropFarmDistrict[string.format("CropPlot_%02d", p:GetAttribute("CropPlotId"))] end
local function atFarm() local x, z = Land.Spot(1) p.Character:PivotTo(Land.World(lot(), x + 4, z + 4, 4)) task.wait(0.4) end
local market = workspace.NightgardenMap.MarketSquare
local pad = (market:FindFirstChild("SellingMarket_West") or market.SellingMarket_East).ServicePoint_Reserved
local function atStall() p.Character:PivotTo(CFrame.new(pad.Position + Vector3.new(0, 4, 0))) task.wait(0.4) end
local function give() -- one ripe normal crop, pulled
	atFarm() h:Invoke("GiveSeeds", p, "Emberroot", 1) h:Invoke("TryPlant", p, p:GetAttribute("CropPlotId"), 1, "Emberroot") task.wait(0.3)
	h:Invoke("SetTileMutation", p, 1, "None", "Normal") h:Invoke("SetTileReadyNow", p, 1) task.wait(1.2)
	h:Invoke("TryHarvest", p, p:GetAttribute("CropPlotId"), 1) task.wait(0.3) return crops()
end
local function sell() -- code, Coins for one crop
	task.wait(0.6) local n, was = crops(), data().economy.coins local r = h:Invoke("SellBag", p)
	return r.code, (data().economy.coins - was) / math.max(1, n)
end
h:Invoke("ResetProfile", p) task.wait(2) h:Invoke("TutorialSkip", p) task.wait(0.6) shop("ResetIds")
check("a new player does not own it", data().store.sellAnywhere == false)
-- not an owner
local n = give() check("a crop to sell", n > 0, n)
local code = sell() check("no pass, far away: refused, crops kept", code == "need_pass" and crops() == n, code)
atStall() local stallPrice code, stallPrice = sell() check("no pass, at the stall: sold", code == "sold" and crops() == 0 and stallPrice > 0, code)
-- ownership
task.wait(1.1) check("id 0: not on sale, no window", shop("Buy", "SellAnywhere").code == "not_available")
check("'purchase finished' that Roblox does not confirm gives nothing", shop("PassEvent", false, "SellAnywhere") ~= true and data().store.sellAnywhere == false)
check("no answer from Roblox gives nothing", shop("PassEvent", "error", "SellAnywhere") ~= true and data().store.sellAnywhere == false)
shop("PassJoin", false, "SellAnywhere") check("joining without the pass gives nothing", data().store.sellAnywhere == false)
shop("PassJoin", true, "SellAnywhere") check("joining with the pass (bought on the website) gives it", data().store.sellAnywhere == true)
shop("TakeSellAnywhere") check("taken away again (test)", data().store.sellAnywhere == false)
check("a confirmed purchase gives it at once", shop("PassEvent", true, "SellAnywhere") == true and data().store.sellAnywhere == true and data().pets.extraSlots == 0, data().pets.extraSlots)
check("the screen is told", H:JSONDecode(h:Invoke("State", p)).store.sellAnywhere == true)
task.wait(1.1) check("it is not sold twice", shop("Buy", "SellAnywhere").code == "owned")
-- an owner
n = give() local price
for name, a in { combat = { "CombatUntil", workspace:GetServerTimeNow() + 30 }, match = { "InDuel", true }, downed = { "Downed", true }, carrying = { "CarryingFrom", 1 } } do
	local was = p:GetAttribute(a[1]) p:SetAttribute(a[1], a[2]) local r = h:Invoke("SellBag", p) p:SetAttribute(a[1], was)
	check("owner refused: " .. name, r.code == name and crops() == n, r.code)
end
p:SetAttribute("CombatUntil", workspace:GetServerTimeNow() - 1)
code, price = sell() p:SetAttribute("CombatUntil", nil)
check("owner, far away, fight over: sold at the stall's price", code == "sold" and crops() == 0 and math.abs(price - stallPrice) < 0.51, code .. " " .. price .. " / " .. stallPrice)
give() atStall() code, price = sell() check("owner at the stall: the same price", code == "sold" and math.abs(price - stallPrice) < 0.51, code .. " " .. price)
-- leaving and coming back
h:Invoke("Save", p) h:Invoke("Rejoin", p, 5) task.wait(2.5)
check("after a rejoin: still an owner", data().store.sellAnywhere == true)
n = give() code = sell() check("... and still sells far away", n > 0 and code == "sold", code)
-- a save from before the pass
h:Invoke("Save", p) local rec = H:JSONDecode(h:Invoke("Record", p)) rec.lock = nil rec.data.store.sellAnywhere = nil
h:Invoke("ResetProfile", p, H:JSONEncode(rec)) task.wait(2.5) check("an old save loads without it, nothing else lost", data().store.sellAnywhere == false and data().economy.coins == rec.data.economy.coins, data().economy.coins)
shop("ResetIds")
return string.format("sell_anywhere: %d passed, %d failed\n%s", pass, #fails, table.concat(fails, "\n"))
