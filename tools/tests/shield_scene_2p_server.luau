-- datamodel: Server of a TWO player test (start it as stage15_duel_2p does; UseTestStore on). D-147: the bought shield stops a
-- real thief and lets the owner in; D-149: the cutscene holds BOTH fighters, nobody is hit in it, then both can act.
-- On each client run first: _G.scenes=0 game.Players.LocalPlayer.PlayerGui.ChildAdded:Connect(function(g) if g.Name=="CutsceneGui" then _G.scenes+=1 end end)
local h = game.ServerStorage.GameplayTestHook
if h:Invoke("Persistent") then return "STOPPED: real saving is on." end
local C = require(game.ReplicatedStorage.Shared.Gameplay.Config).Combat
local Land = require(game.ReplicatedStorage.Shared.Gameplay.FarmLand)
local list = game.Players:GetPlayers() table.sort(list, function(a, b) return a.Name < b.Name end)
local a, b = list[1], list[2]
local pass, fails = 0, {}
local function check(name, ok, info) if ok then pass += 1 else table.insert(fails, "FAIL " .. name .. " [" .. tostring(info) .. "]") end end
local function call(...) return h:Invoke(...) end
local function root(p) return p.Character.HumanoidRootPart end
for _, p in { a, b } do call("ResetProfile", p) task.wait(1.5) call("TutorialSkip", p) call("SetLevel", p, 10) call("StealReset", p) end
task.wait(1)
-- the shield
local plot = a:GetAttribute("CropPlotId")
local lot = workspace.NightgardenMap.CropFarmDistrict[string.format("CropPlot_%02d", plot)]
local spot = Land.World(lot, Land.Spot(1)) + Vector3.new(0, 4, 0)
call("GiveSeeds", a, "Emberroot", 3) a.Character:PivotTo(spot) task.wait(0.5) call("TryPlant", a, plot, 1, "Emberroot") call("SetTileMutation", a, 1, "None", "Normal") call("SetTileReadyNow", a, 1)
b.Character:PivotTo(spot + Vector3.new(3, 0, 0)) task.wait(0.6)
local before = call("StealBlocker", b, plot)
check("without a shield the thief may steal", before == nil, before)
call("Shop", a, "SetId", "FarmShield", 9100009)
check("the owner buys one", call("Shop", a, "Receipt", { PurchaseId = "P-1", PlayerId = a.UserId, ProductId = 9100009, CurrencySpent = 1, CurrencyType = Enum.CurrencyType.Robux }) == "PurchaseGranted")
task.wait(1.5)
local why = call("StealBlocker", b, plot)
check("now the thief may not", type(why) == "string", why)
call("StealHold", b, plot, 1) task.wait(2.6)
local r = call("StealTry", b, plot, 1)
check("a full hold is refused too", r.ok == false, r.code)
check("the thief is outside, the owner still inside", Land.Outside(lot, root(b).Position) > 0 and Land.Outside(lot, root(a).Position) <= 1, string.format("%.1f %.1f", Land.Outside(lot, root(b).Position), Land.Outside(lot, root(a).Position)))
check("only the buyer has it", call("PlotInfo", a).paid == true and call("PlotInfo", b).paid == false)
-- the cutscene
local info = call("CombatYard", a)
local yard = workspace.CombatTestYard
local mid = info.door
for _, d in { yard.Dummy_Stand, yard.Dummy_Block, yard.Dummy_Swing } do d:SetAttribute("KeepOut", true) end
local function face(p, at, to) p.Character:PivotTo(CFrame.lookAt(at, to)) end
local at1, at2 = mid, mid + Vector3.new(0, 0, 9)
for _, p in { a, b } do call("CombatSet", p, "own", true) call("CombatSet", p, "class", "Balanced") end
for _, pet in { "SmokePanther", "EclipseWolf" } do
	local seconds = C.scenes[C.pets[pet].rarity]
	face(a, at1, at2) face(b, at2, at1) task.wait(0.8)
	call("CombatSet", a, "pet", pet) call("CombatSet", a, "cooldowns", true) call("CombatSet", a, "health", 110) call("CombatSet", b, "health", 110) call("CombatSet", a, "foughtAgo", 1) call("CombatSet", b, "foughtAgo", 1) call("CombatSet", a, "bond", 1) task.wait(0.2)
	face(a, at1, at2) face(b, at2, at1)
	local ok = call("CombatAct", a, "ultimate", Vector3.new(0, 0, 1))
	check(pet .. ": starts", ok == true)
	task.wait(0.4)
	check(pet .. ": both stand still", root(a).Anchored and root(b).Anchored)
	check(pet .. ": the other one cannot hit in it", not call("CombatAct", b, "strike", Vector3.new(0, 0, -1)))
	task.wait(seconds - 0.55)
	check(pet .. ": nobody lost health in it", call("CombatState", b).health == 110 and call("CombatState", a).health == 110, call("CombatState", b).health)
	task.wait(0.45)
	check(pet .. ": both are free", not root(a).Anchored and not root(b).Anchored)
	check(pet .. ": the other one can block right after", call("CombatAct", b, "blockStart") == true) call("CombatAct", b, "blockEnd")
	task.wait(3)
	check(pet .. ": then it hits", call("CombatState", b).health < 110, call("CombatState", b).health)
	task.wait(1.5)
end
call("Shop", a, "ResetIds") call("StealReset", a)
table.insert(fails, 1, string.format("shield and cutscene, two players: %d passed, %d failed", pass, #fails))
return table.concat(fails, "\n")
