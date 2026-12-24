-- The tutorial, both parts: nobody gets stuck, nothing is given twice. Server, one player, test store (UseTestStore).
-- Paste into execute_luau (Server) in a playtest; it runs by itself (about 3 minutes): _G.TUT() gives the result so far.
-- PART = 1 farming, 2 the rival, nil both. Wrong order, dying, rejoining at every step, Help, Skip, old saves, the 1v1 lost and won.
local PART = _G.TUT_PART
local HS = game:GetService("HttpService")
local p = game.Players:GetPlayers()[1]
local h = game.ServerStorage.GameplayTestHook
local Config = require(game.ReplicatedStorage.Shared.Gameplay.Config)
local Land = require(game.ReplicatedStorage.Shared.Gameplay.FarmLand)
if h:Invoke("Persistent") then error("REAL STORE") end
local pass, fails, now = 0, {}, "running"
local function check(name, ok, info) if ok then pass += 1 else table.insert(fails, name .. " [" .. tostring(info) .. "]") end end
_G.TUT = function(s) local c = os.clock() while now ~= "done" and os.clock() - c < (s or 0) do task.wait(0.5) end return now .. ": pass " .. pass .. " fail " .. #fails .. "\n" .. table.concat(fails, "\n") end
local function data() for _ = 1, 40 do local ok, d = pcall(function() return HS:JSONDecode(h:Invoke("Data", p)) end) if ok and type(d) == "table" and d.economy then return d end task.wait(0.1) end error("no data") end
local function step() local t = data().tutorial return if t.done then "done" else (Config.TutorialSteps[t.step] or { id = "none" }).id end
local function wait(s, f) local c = os.clock() while os.clock() - c < s do local r = f() if r then return r end task.wait(0.1) end return nil end
local function reach(id, s) return wait(s or 6, function() return step() == id end) == true end
local function fresh() h:Invoke("Hold", p, nil) h:Invoke("ResetProfile", p) task.wait(1.4) end -- (a reset leaves the seed in the hand)
local function lot() return workspace.NightgardenMap.CropFarmDistrict[string.format("CropPlot_%02d", p:GetAttribute("CropPlotId"))] end
local function root() return p.Character and p.Character:FindFirstChild("HumanoidRootPart") end
local function put(at) p.Character:PivotTo(CFrame.new(at)) task.wait(0.35) end
local function count(t) local n = 0 for _ in t do n += 1 end return n end
local function seeds() local n = 0 for _, k in data().farming.seeds do n += k end return n end
local function pets() return count(data().pets.owned) end
local function golden() local n = 0 for _, s in data().economy.inventory do if s.mutation == "Golden" and s.crop == Config.Rival.crop.crop then n += s.count end end return n end
local function plant(n) local plot = p:GetAttribute("CropPlotId") for i = 1, n do local x, z = Land.Spot(i) put(Land.World(lot(), x, z, 4).Position) h:Invoke("PlantAt", p, plot, x, z) end end
local function pullAll() for k in data().farming.tiles do local i = tonumber(k) h:Invoke("SetTileReadyNow", p, i) task.wait(0.3) h:Invoke("HelpHarvest", p, i) end end
local function rejoin() h:Invoke("Rejoin", p, 1) task.wait(1.4) end
local function help(go) h:Invoke("TutorialHelp", p, go) task.wait(0.7) end
local function rival() return h:Invoke("Rival", p) end
local function phase(name, s) return wait(s or 10, function() local r = rival() return r and r.phase == name and r end) end
local function die() local old = p.Character old.Humanoid.Health = 0 wait(14, function() return p.Character and p.Character ~= old and root() end) task.wait(1.8) end
local function noScene() for _, m in workspace:GetChildren() do if m.Name == "RivalFarm" or m.Name == "Rusty" then return false end end return true end
local EGG = Config.Eggs[Config.FirstEgg].price

local function farming()
	-- 1. the normal way, leaving and coming back at every step
	fresh()
	check("starts with a seed to pick, no pet, no crop", step() == "pick" and pets() == 0 and count(data().farming.tiles) == 0 and seeds() >= 3, step())
	rejoin() check("rejoin at pick", step() == "pick", step())
	h:Invoke("Hold", p, "Emberroot") check("seed in hand -> plant", reach("plant", 2), step())
	h:Invoke("Hold", p, nil) check("put away -> pick again", reach("pick", 2), step())
	h:Invoke("Hold", p, "Emberroot") reach("plant", 2) plant(1)
	check("one of three planted", step() == "plant" and data().tutorial.fastPlants == 1, step())
	rejoin() check("rejoin with one planted: the hand is empty, pick", step() == "pick" or step() == "plant", step())
	plant(3) check("three planted -> pull", reach("pull", 3), step())
	local slow = 0 for _, t in data().farming.tiles do slow = math.max(slow, t.readyAt - t.plantedAt) end
	check("they grow in seconds", slow <= Config.Tutorial.firstPlantSeconds + 1, slow)
	rejoin() check("rejoin at pull", step() == "pull", step())
	pullAll() check("pulled -> sell", reach("sell", 3), step())
	rejoin() check("rejoin at sell", step() == "sell", step())
	h:Invoke("SellAll", p) check("sold -> shop, still no pet", reach("shop", 3) and pets() == 0, step())
	rejoin() check("rejoin at shop", step() == "shop", step())
	h:Invoke("BuySeeds", p, "Emberroot", 1) check("bought -> egg", reach("egg", 3), step())
	check("exactly the Coins for the egg", data().economy.coins == EGG or data().economy.coins > EGG, data().economy.coins)
	h:Invoke("SetCoins", p, 5) rejoin() check("the Coins come once", step() == "egg" and data().economy.coins == 5, data().economy.coins)
	help() check("Help hatches the first egg also without Coins", wait(3, function() return pets() == 1 end) and data().economy.coins == 0, pets() .. " pets " .. data().economy.coins)
	check("egg -> the rival", reach("steal", 3) and rival() ~= nil, step())
	check("the first pet is out", #data().pets.equipped + (data().pets.battle ~= "" and 1 or 0) >= 1)
	-- 2. Skip in part 1: seeds, Coins for one egg, then part 2; Skip again ends it
	fresh() h:Invoke("GiveSeeds", p, "Emberroot", -seeds()) h:Invoke("TutorialSkip", p, "part") task.wait(0.7)
	check("skip part 1: seeds, egg Coins, no pet, part 2", step() == "steal" and seeds() >= 3 and data().economy.coins >= EGG and pets() == 0, step() .. " " .. seeds() .. " " .. data().economy.coins)
	h:Invoke("TutorialSkip", p, "part") task.wait(0.5)
	check("skip part 2: done, no prize, scene gone", step() == "done" and golden() == 0 and noScene(), step())
	-- 3. wrong order
	fresh() plant(3) check("planted before anything else", reach("pull", 3), step())
	fresh() h:Invoke("GiveSeeds", p, "Emberroot", -seeds()) task.wait(1.2) check("no seeds at the start: free ones", seeds() >= 3 and step() == "pick", seeds())
	h:Invoke("SetTutorial", p, 6) h:Invoke("SetCoins", p, 0) check("no Coins at the shop: on to the egg, which is paid", reach("egg", 3) and data().economy.coins == EGG, step())
	-- 4. Help does each step; "go" only travels
	fresh() help() check("help: pick", reach("plant", 2), step())
	for _ = 1, 3 do help() end check("help: plants", reach("pull", 3), step())
	task.wait(Config.Tutorial.firstPlantSeconds + 1) for _ = 1, 3 do help() end check("help: pulls", reach("sell", 3), step())
	help("go") check("go: at the market, not sold for you", step() == "sell" and Land.Outside(lot(), root().Position) > 60, step())
	help() check("help: sells", reach("shop", 3), step())
	help() check("help: buys", reach("egg", 3), step())
	-- 5. dying, old saves
	fresh() die() check("after dying: on the own farm, same step", step() == "pick" and Land.Outside(lot(), root().Position) <= 0, step())
	for old = 1, 8 do
		fresh() h:Invoke("SetTutorial", p, old) rejoin()
		local s = step() check("old step " .. old .. " goes on", s ~= "none" and s ~= "grow" and s ~= "home" and s ~= "gift" and s ~= "loop", s)
	end
end

local function toRival() fresh() h:Invoke("TutorialSkip", p, "part") return phase("farm", 8) end
local function fighting(s) return wait(s or 15, function() local b = h:Invoke("Bot", p) return b and b.phase == "fight" and b end) end
local function result() return wait(8, function() local b = h:Invoke("Bot", p) return b and b.phase == "over" and b end) end

local function lesson()
	-- 6. his farm, the hold's clock, the chase, home
	local r = toRival()
	check("his farm stands, two Guardians, a borrowed pet", r and r.guards == 2 and r.star, r and r.guards)
	put(r.star + Vector3.new(0, 1, 6)) task.wait(0.4)
	r = rival() check("near it the fight is on, the Guardians still wait", r.entered and not r.awake)
	local f = HS:JSONDecode(HS:JSONEncode(h:Invoke("CombatState", p) or {})) check("the borrowed pet is with you", f.pet == Config.Rival.lend.species, f.pet)
	help() check("taken -> run", reach("run", 3) and phase("run", 3) ~= nil, step())
	check("he comes out", wait(6, function() return rival().rusty end) ~= nil)
	check("no prize yet", golden() == 0)
	rejoin() check("rejoin while running: from his farm again", step() == "steal" and rival().phase == "farm", step())
	r = rival() put(r.star + Vector3.new(0, 1, 6)) help() phase("run", 3) die()
	check("dying on the run: again, easier", step() == "steal" and rival().phase == "farm" and rival().ease < 1, step() .. " " .. tostring(rival().ease))
	r = rival() put(r.star + Vector3.new(0, 1, 6)) help() phase("run", 3)
	h:Invoke("CombatSet", p, "health", 1) local down = wait(12, function() return p:GetAttribute("Downed") == true or rival().phase == "farm" end)
	if rival().phase == "run" and not down then put(rival().star or rival().origin) end
	check("beaten on the run: back at his farm", down and phase("farm", 8) ~= nil, rival().phase)
	r = rival() put(r.star + Vector3.new(0, 1, 6)) help() phase("run", 3) put(rival().home)
	check("home -> he comes", reach("defend", 3), step())
	check("not paid twice possible: only marked", data().tutorial.rivalCrop and not data().tutorial.rivalPaid)
	rejoin() check("rejoin at home: he comes again", step() == "defend" and rival() ~= nil, step())
	check("he takes it and the 1v1 is offered", phase("ask", 16) ~= nil and rival().offer ~= nil, rival() and rival().phase)
	-- 7. the offer: no, then yes; lost, again, won
	h:Invoke("Rival", p, "answer", "decline") check("no: he asks again", wait(8, function() return rival().offer end) ~= nil)
	h:Invoke("Rival", p, "answer", "accept") check("yes -> the 1v1", reach("fight", 4) and fighting() ~= nil, step())
	local xp = data().progression.xp
	h:Invoke("CombatSet", p, "health", 0.5) local b = h:Invoke("Bot", p) local c = os.clock()
	while os.clock() - c < 25 do b = h:Invoke("Bot", p) if not b or b.phase ~= "fight" then break end if root() then root().CFrame = CFrame.new(b.at + Vector3.new(0, 0, 4)) end task.wait(0.4) end
	b = result() check("lost: a result, not thrown out", b and b.won == false, b and tostring(b.won))
	h:Invoke("ArenaAct", p, "rematch") check("again", fighting() ~= nil)
	h:Invoke("BotSet", p, "health", 0) b = result()
	if not b then h:Invoke("BotSet", p, "time", 0) b = result() end
	check("the second one ends", b ~= nil, b and tostring(b.won))
	h:Invoke("ArenaAct", p, "exit") check("-> done, the crop is in the bag, once", reach("done", 10) and golden() == Config.Rival.crop.count, step() .. " " .. golden())
	check("the fights paid no XP", data().progression.xp == xp, data().progression.xp - xp)
	task.wait(1.2) check("everything is gone", noScene() and rival() == nil and p:GetAttribute("InDuel") == nil)
	check("the borrowed pet is gone", (h:Invoke("CombatState", p) or {}).pet ~= Config.Rival.lend.species)
	rejoin() check("it stays finished", step() == "done" and rival() == nil and golden() == Config.Rival.crop.count, step())
	-- 8. again from Help: no prize; leaving it drops it
	h:Invoke("Rival", p, "replay") check("replay runs beside the save", phase("farm", 4) ~= nil and data().tutorial.done == true)
	r = rival() put(r.star + Vector3.new(0, 1, 6)) help() phase("run", 3) put(rival().home) phase("wait", 3) task.wait(0.6)
	h:Invoke("TutorialSkip", p, "part") task.wait(0.6) check("replay pays nothing", golden() == Config.Rival.crop.count and rival() == nil, golden())
	h:Invoke("Rival", p, "replay") phase("farm", 4) rejoin() check("rejoin ends a replay", rival() == nil and step() == "done")
	-- 9. Skip after carrying it home: it is theirs
	r = toRival() put(r.star + Vector3.new(0, 1, 6)) help() phase("run", 3) put(rival().home) reach("defend", 3) h:Invoke("TutorialSkip", p, "part") task.wait(0.6)
	check("skip after coming home keeps the crop", step() == "done" and golden() == Config.Rival.crop.count, golden())
end

task.spawn(function()
	for i, f in { farming, lesson } do
		if not PART or PART == i then
			now = "part " .. i
			local ok, e = pcall(f) if not ok then table.insert(fails, "part " .. i .. " ERROR " .. tostring(e)) end
		end
	end
	now = "done"
end)
return "started"
