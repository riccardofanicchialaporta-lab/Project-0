-- datamodel: Server (during a playtest with ServerStorage.UseTestStore = true, set BEFORE Play).
-- D-128: raising the Arena bots with Coins, and the egg for beating the last rank. About 45 seconds, one
-- player. Skip the tutorial and close the first popups before. It resets the test profile.
local Config = require(game.ReplicatedStorage.Shared.Gameplay.Config)
local hook = game.ServerStorage.GameplayTestHook
local p = game.Players:GetPlayers()[1]
local out, fails = {}, 0
local function check(n, ok, d)
	if not ok then fails += 1 end
	table.insert(out, (if ok then "PASS " else "FAIL ") .. n .. (if d ~= nil then ": " .. tostring(d) else ""))
end
local function data()
	for _ = 1, 40 do
		local ok, d = pcall(function() return game.HttpService:JSONDecode(hook:Invoke("Data", p)) end)
		if ok and type(d) == "table" then return d end
		task.wait(0.1)
	end
	error("no data")
end
local function act(what, id)
	task.wait(1.1) -- the server drops buttons pressed too fast
	return hook:Invoke("ArenaAct", p, what, id)
end
local function owned()
	local n = 0
	for _ in data().pets.owned do n += 1 end
	return n
end
local function phase(name, seconds)
	local t = os.clock()
	repeat
		task.wait(0.1)
		local b = hook:Invoke("Bot", p)
		if b and b.phase == name then return b end
	until os.clock() - t > seconds
	return nil
end
local function win() -- against the bot that stands there now
	phase("fight", 15)
	hook:Invoke("CombatSet", p, "health", 110)
	hook:Invoke("BotSet", p, "health", 10)
	hook:Invoke("BotSet", p, "time", 0.1)
	return phase("over", 4)
end

hook:Invoke("ResetProfile", p)
task.wait(0.5)
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetLevel", p, 5)
local at = CFrame.new(workspace.NightgardenMap.ArenaDistrict.ArenaPromptSpot.Position + Vector3.new(-6, 2, 0))
p.Character:PivotTo(at)
task.wait(1.3)

hook:Invoke("SetCoins", p, 299)
local r = act("upgrade", 1)
check("too few Coins", r.code == "coins" and data().economy.coins == 299, r.message)
hook:Invoke("SetCoins", p, 1000)
r = act("upgrade", 1)
check("Bronze costs 300", r.ok and data().economy.coins == 700 and data().social.arena.botRanks[1] == 2, data().economy.coins)
check("the device knows it", p:GetAttribute("BotRanks") == "21111", p:GetAttribute("BotRanks"))
local bad = act("upgrade", 0).code .. act("upgrade", 2.5).code .. act("upgrade", "1").code .. act("upgrade", 6).code
check("bad numbers refused", bad == string.rep("bad_request", 4), bad)
p.Character:PivotTo(CFrame.new(0, 5, 0))
r = act("upgrade", 1)
check("only at the Arena", r.code == "far", r.code)
p.Character:PivotTo(at)
task.wait(1)
hook:Invoke("SetCoins", p, 1e6)
for _ = 1, 3 do act("upgrade", 1) end
check("to the top: 900 + 2,400 + 6,000", data().social.arena.botRanks[1] == 5 and data().economy.coins == 1e6 - 9300, 1e6 - data().economy.coins)
r = act("upgrade", 1)
check("no rank above the top", r.code == "max" and data().economy.coins == 1e6 - 9300, r.code)

local pets, luck, coins = owned(), data().pets.luck, data().economy.coins
act("bot", 1)
local b = phase("fight", 15)
check("a Cosmic Sprout is tougher", b and b.maxHealth == math.floor(70 * 1.75 + 0.5), b and b.maxHealth)
r = act("upgrade", 2)
check("no upgrade during a fight", not r.ok, r.code)
b = win()
check("won", b and b.won)
check("an egg was won", owned() == pets + 1 and data().social.arena.botEggs[1] > 0, owned() - pets)
check("it is free and keeps the Egg Luck bar", data().economy.coins == coins and data().pets.luck > luck, data().pets.luck)
check("shown as won today", p:GetAttribute("BotEggs") == "10000", p:GetAttribute("BotEggs"))
act("exit")
task.wait(4)
act("bot", 1)
b = win()
check("one egg a day", b and b.won and owned() == pets + 1, owned() - pets)
act("exit")
task.wait(4)
act("bot", 2)
b = win()
check("no egg below the last rank", b and b.won and owned() == pets + 1)
act("exit")

-- saved and loaded, and broken numbers cleaned
task.wait(4)
hook:Invoke("Rejoin", p)
task.wait(1)
check("the ranks are saved", data().social.arena.botRanks[1] == 5 and data().social.arena.botRanks[2] == 1, table.concat(data().social.arena.botRanks))

table.insert(out, 1, string.format("%d checks, %d failed", #out, fails))
return table.concat(out, "\n")
