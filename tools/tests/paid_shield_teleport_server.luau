-- datamodel: Server (playtest, one player, test store). D-147 and D-148: the paid Farm Shield (30 minutes, saved, runs only
-- while its owner is here) and the Teleport Pass. No real purchase: receipts are fake tables given to the real handler and
-- Roblox's answer about the pass is faked. Not covered: a second player at the shield (stage9d covers the refusal reasons).
local H = game:GetService("HttpService")
local h = game.ServerStorage.GameplayTestHook
if h:Invoke("Persistent") then return "STOPPED: real saving is on." end
local p = game.Players:GetPlayers()[1]
local Config = require(game.ReplicatedStorage.Shared.Gameplay.Config)
local pass, fails = 0, {}
local function check(name, ok, info) if ok then pass += 1 else table.insert(fails, "FAIL " .. name .. " [" .. tostring(info) .. "]") end end
local function data() for _ = 1, 60 do local ok, d = pcall(function() return H:JSONDecode(h:Invoke("Data", p)) end) if ok and type(d) == "table" and d.store then return d end task.wait(0.1) end error("no data") end
local function shop(what, a, b) return h:Invoke("Shop", p, what, a, b) end
local function go(where) h:Invoke("TravelReset", p) return h:Invoke("Travel", p, where) end
local function buy(key) task.wait(1.1) return shop("Buy", key).code end
local function info() return h:Invoke("PlotInfo", p) end
local function near(a, b, by) return type(a) == "number" and math.abs(a - b) <= (by or 5) end
local function tick() h:Invoke("StealTick", p) task.wait(0.2) end
local PRODUCT = 9100009
local function receipt(id, who) return shop("Receipt", { PurchaseId = id, PlayerId = who or p.UserId, ProductId = PRODUCT, CurrencySpent = 1, CurrencyType = Enum.CurrencyType.Robux }) end
local function fresh(record) h:Invoke("ResetProfile", p, record) task.wait(1.5) data() h:Invoke("TutorialSkip", p) h:Invoke("StealReset", p) h:Invoke("CombatSet", p, "foughtAgo", 999) task.wait(0.4) end
fresh() shop("ResetIds")

-- the Teleport Pass
check("a new player has no pass and no shield", data().store.teleportPass == false and data().store.shield == 0)
for _, where in { "spawn", "arena", "market" } do
	local at = p.Character:GetPivot().Position local r = go(where)
	check("no pass: " .. where .. " refused, nobody moved", r.ok == false and r.code == "pass" and (p.Character:GetPivot().Position - at).Magnitude < 3, r.code)
end
check("no pass: your own farm is free", go("farm").ok == true)
check("id 0: not on sale", buy("TeleportPass") == "not_available")
check("a purchase Roblox does not confirm gives nothing", shop("PassEvent", false, "TeleportPass") ~= true and data().store.teleportPass == false)
check("no answer from Roblox gives nothing", shop("PassEvent", "error", "TeleportPass") ~= true and data().store.teleportPass == false)
shop("PassJoin", false, "TeleportPass") check("joining without it gives nothing", data().store.teleportPass == false)
shop("PassJoin", true, "TeleportPass") check("joining with it (bought on the website) gives it", data().store.teleportPass == true)
shop("Teleport", false) check("taken away again (test)", data().store.teleportPass == false)
check("a confirmed purchase gives it at once", shop("PassEvent", true, "TeleportPass") == true and data().store.teleportPass == true)
check("it gives nothing else", data().store.sellAnywhere == false and data().pets.extraSlots == 0)
task.wait(0.3) check("the screen is told", H:JSONDecode(h:Invoke("State", p)).store.teleport == true)
check("it is not sold twice", buy("TeleportPass") == "owned")
for _, where in { "spawn", "arena", "market" } do local r = go(where) check("with the pass: " .. where, r.ok == true, r.code) end
h:Invoke("CombatSet", p, "foughtAgo", 1) check("with the pass: still not right after a fight", go("spawn").code == "busy") h:Invoke("CombatSet", p, "foughtAgo", 999)

-- the Farm Shield: when it is sold
check("not before thieves can come (Level " .. Config.Steal.minLevel .. ")", buy("FarmShield") == "too_early")
h:Invoke("SetLevel", p, Config.Steal.minLevel) task.wait(0.3)
check("id 0: not on sale", buy("FarmShield") == "not_available")
shop("SetId", "FarmShield", PRODUCT)
local lot = workspace.NightgardenMap.CropFarmDistrict[string.format("CropPlot_%02d", p:GetAttribute("CropPlotId"))]
-- receipts
check("somebody who is not here: not granted", receipt("S-0", 1) == "NotProcessedYet" and data().store.shield == 0)
check("a receipt is granted", receipt("S-1") == "PurchaseGranted")
tick()
local i = info()
check("up for 30 minutes at once", near(i.wardLeft, 1800) and i.paid == true, i.wardLeft)
check("every device is told", near((lot:GetAttribute("WardUntil") or 0) - workspace:GetServerTimeNow(), 1800))
tick() local dome = lot:FindFirstChild("WardDome") check("a golden dome", dome ~= nil and dome.Color.R > 0.9 and dome.Color.B < 0.5, dome and dome.Color)
local rec = H:JSONDecode(h:Invoke("Record", p))
check("saved before saying yes", rec.data.store.receipts["S-1"] ~= nil and near(rec.data.store.shield, 1800), rec.data.store.shield)
check("the same purchase again: yes, but nothing new", receipt("S-1") == "PurchaseGranted" and near(info().wardLeft, 1800), info().wardLeft)
check("the free one waits meanwhile", h:Invoke("Ward", p).code == "up")
shop("FailSave", true) check("the save fails: not granted yet", receipt("S-2") == "NotProcessedYet") shop("FailSave", false)
check("asked again: granted", receipt("S-2") == "PurchaseGranted")
tick() check("... and added once: one hour", near(info().wardLeft, 3600, 8), info().wardLeft)
-- leaving and coming back
local before = info().wardLeft
h:Invoke("Rejoin", p, 600) data() task.wait(0.5) tick()
check("ten minutes away cost nothing", near(info().wardLeft, before, 8) and info().paid == true, info().wardLeft)
check("the old purchase is still granted once", receipt("S-1") == "PurchaseGranted" and near(info().wardLeft, before, 12), info().wardLeft)
-- the end
h:Invoke("StealReset", p) shop("Shield", 3) h:Invoke("Rejoin", p) data() task.wait(0.3) tick()
check("three seconds left: up", (info().wardLeft or 0) > 0 and info().paid == true, info().wardLeft)
task.wait(3.5) tick() tick()
lot = workspace.NightgardenMap.CropFarmDistrict[string.format("CropPlot_%02d", p:GetAttribute("CropPlotId"))]
check("then down, used up, dome gone", info().wardLeft == 0 and info().paid == false and data().store.shield == 0 and lot:FindFirstChild("WardDome") == nil, H:JSONEncode(info()))
local r = h:Invoke("Ward", p) i = info()
check("the free one works again: 60 seconds, ready 9 minutes after it", r.ok == true and near(i.wardLeft, 60, 2) and i.paid == false and near(i.wardReadyIn, 60 + Config.Steal.wardRechargeSeconds, 2), i.wardReadyIn)
-- not without end
shop("Shield", Config.Shop.maxShieldSeconds + 60)
check("no more while there are hours left", buy("FarmShield") == "owned")
-- strange saves
for name, v in { text = "x", minus = -50, huge = 1e300 } do
	local d = H:JSONDecode(h:Invoke("Record", p)) d.data.store.shield = v d.data.store.teleportPass = "yes"
	fresh(d) local s = data().store
	check("a strange save is repaired: " .. name, s.shield >= 0 and s.shield <= 1e6 and s.teleportPass == false, s.shield)
end
shop("ResetIds") fresh()
table.insert(fails, 1, string.format("paid shield and teleport: %d passed, %d failed", pass, #fails))
return table.concat(fails, "\n")
