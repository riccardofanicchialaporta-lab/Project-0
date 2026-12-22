-- datamodel: Server (during a playtest with ServerStorage.UseTestStore = true, set BEFORE Play).
-- D-127: the five Arena bots. About 60 seconds, one player. What fights pay: fight_rewards_server.luau.
-- Run it after the tutorial is skipped and the first popups are gone. It resets the test profile.
-- Returns one PASS / FAIL line per check.
local Config = require(game.ReplicatedStorage.Shared.Gameplay.Config)
local hook = game.ServerStorage.GameplayTestHook
local p = game.Players:GetPlayers()[1]
local B, X = Config.ArenaBots, Config.FightXp
local out, fails = {}, 0
local function check(name, ok, detail)
	if not ok then
		fails += 1
	end
	table.insert(out, (if ok then "PASS " else "FAIL ") .. name .. (if detail then ": " .. tostring(detail) else ""))
end
local function data() -- can be busy for a moment (saving)
	for _ = 1, 40 do
		local ok, d = pcall(function()
			return game.HttpService:JSONDecode(hook:Invoke("Data", p))
		end)
		if ok and type(d) == "table" then
			return d
		end
		task.wait(0.1)
	end
	error("no data")
end
local function total() -- all XP ever, counted over the Levels
	local d = data().progression
	local sum = d.xp
	for level = 1, d.level - 1 do
		sum += Config.XpToNext(level)
	end
	return sum
end
local function bot()
	return hook:Invoke("Bot", p)
end
local function waitFor(seconds, test)
	local t = os.clock()
	while os.clock() - t < seconds do
		local got = test()
		if got then
			return got
		end
		task.wait(0.05)
	end
	return nil
end
local function phase(name, seconds)
	return waitFor(seconds, function()
		local b = bot()
		return b and b.phase == name and b
	end)
end

hook:Invoke("ResetProfile", p)
task.wait(0.5)
hook:Invoke("TutorialSkip", p)
task.wait(0.5)
hook:Invoke("ArenaReset", p)

-- the numbers
local rising = true
for id = 2, #B.list do
	rising = rising and B.list[id].xp > B.list[id - 1].xp and B.list[id].luck > B.list[id - 1].luck and B.list[id].health >= B.list[id - 1].health
end
check("five bots, harder pays more", #B.list == 5 and rising)
check("a player pays more than the hardest bot", Config.KoXp(10) * 2 > Config.BotXp(5, 10), Config.KoXp(10) * 2 .. " > " .. Config.BotXp(5, 10))

-- bad requests
check("a wrong bot number is refused", not hook:Invoke("ArenaAct", p, "bot", 6).ok and not hook:Invoke("ArenaAct", p, "bot", "1").ok and not hook:Invoke("ArenaAct", p, "bot", 1.5).ok)
local spot = workspace.NightgardenMap.ArenaDistrict.ArenaPromptSpot.Position
p.Character:PivotTo(CFrame.new(spot + Vector3.new(-300, 6, 0)))
task.wait(1)
check("only at the Arena", hook:Invoke("ArenaAct", p, "bot", 1).code == "far")
local home = CFrame.new(spot + Vector3.new(-6, 2, 0))
p.Character:PivotTo(home)
task.wait(1.2)

-- a win against bot 1, at Level 1
local start = total()
local asked = hook:Invoke("ArenaAct", p, "bot", 1)
check("bot 1 starts at Level 1", asked.ok, asked.message)
local b = phase("intro", 12)
check("the fight is prepared", b ~= nil)
check("nobody is hit before it starts", b and not b.live)
check("a second fight at once is refused", not hook:Invoke("ArenaAct", p, "bot", 2).ok)
b = phase("fight", 8)
check("the fight begins", b and b.live)
local from = b and b.at
task.wait(2.5)
b = bot()
check("the bot comes to you", b and from and (b.at - from).Magnitude > 4, b and from and math.floor((b.at - from).Magnitude) .. " studs")
check("it stands on the floor", b and math.abs(b.at.Y - b.centre.Y) < 7, b and b.at.Y - b.centre.Y)
local swung = waitFor(14, function()
	local s = hook:Invoke("CombatState", p)
	return s and s.health < s.maxHealth
end)
check("the bot can hit", swung)
hook:Invoke("CombatSet", p, "health", 110)
local function strikeUntilOver(seconds)
	return waitFor(seconds, function()
		local now = bot()
		if not now or now.phase ~= "fight" then
			return now
		end
		local root = p.Character.HumanoidRootPart
		local to = (now.at - root.Position) * Vector3.new(1, 0, 1)
		if to.Magnitude > 6 or to.Magnitude < 2 then
			p.Character:PivotTo(CFrame.lookAt(Vector3.new(now.at.X, root.Position.Y, now.at.Z) - to.Unit * 4, Vector3.new(now.at.X, root.Position.Y, now.at.Z)))
		end
		hook:Invoke("CombatSet", p, "health", 110)
		hook:Invoke("CombatAct", p, "strike", to.Unit)
		task.wait(0.12)
		return nil
	end)
end
hook:Invoke("BotSet", p, "health", 6)
b = strikeUntilOver(12)
check("the bot is knocked out", b and b.phase == "over" and b.won == true, b and b.phase)
local gain = total() - start
local boost = gain / Config.BotXp(1, 1)
check("XP for bot 1", boost == 1 or math.abs(boost - Config.WelcomeBoost.xp) < 0.1, gain .. " XP")
check("Egg Luck for bot 1", data().pets.luck >= B.list[1].luck, data().pets.luck)
check("the win is counted once", data().social.arena.bots == 1, data().social.arena.bots)
check("no Arena win from a bot", data().social.arena.wins == 0)

-- the button: the next, harder one
hook:Invoke("ArenaAct", p, "rematch")
b = phase("intro", 12)
check("after a win comes the harder bot", b and b.id == 2, b and b.id)
b = phase("fight", 8)

-- a loss without a fight pays nothing; health from before comes back
local before = total()
hook:Invoke("CombatSet", p, "health", 1)
b = phase("over", 25)
check("a bot can win", b and b.won == false, b and tostring(b.won))
check("losing without hitting pays nothing", total() == before, total() - before)
hook:Invoke("ArenaAct", p, "rematch")
b = phase("intro", 12)
check("after a loss the same bot again", b and b.id == 2, b and b.id)
b = phase("fight", 8)

-- the time is up: the healthier one wins
hook:Invoke("CombatSet", p, "health", 110)
hook:Invoke("BotSet", p, "health", 20)
hook:Invoke("BotSet", p, "time", 0.1)
b = phase("over", 3)
check("time up: more health wins", b and b.won == true, b and tostring(b.won))
hook:Invoke("ArenaAct", p, "exit")
local gone = waitFor(6, function()
	return bot() == nil
end)
check("leaving ends it", gone)
local root = p.Character.HumanoidRootPart
check("back at the Arena board", (root.Position - home.Position).Magnitude < 8, math.floor((root.Position - home.Position).Magnitude) .. " studs away")
check("free to move, no fight left", not root.Anchored and p:GetAttribute("InDuel") == nil and p:GetAttribute("BotFight") == nil)
check("the court is gone", workspace:FindFirstChild("BotCourt_1") == nil and workspace:FindFirstChild("Thistle") == nil)

table.insert(out, 1, string.format("%d checks, %d failed", #out, fails))
return table.concat(out, "\n")
