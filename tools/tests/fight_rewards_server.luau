-- datamodel: Server (during a playtest with ServerStorage.UseTestStore = true, set BEFORE Play).
-- D-126: XP and Egg Luck of fights, their daily limits, and Lucky Punches. About 45 seconds, one player.
-- It resets the test profile. Returns one PASS / FAIL line per check.
local Config = require(game.ReplicatedStorage.Shared.Gameplay.Config)
local hook = game.ServerStorage.GameplayTestHook
local p = game.Players:GetPlayers()[1]
local B, X, F, P = Config.ArenaBots, Config.FightXp, Config.FightLuck, Config.Punches
local out, fails = {}, 0
local function check(name, ok, detail)
	if not ok then
		fails += 1
	end
	table.insert(out, (if ok then "PASS " else "FAIL ") .. name .. (if detail then ": " .. tostring(detail) else ""))
end
local function data()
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
local function total(d)
	local sum = d.progression.xp
	for level = 1, d.progression.level - 1 do
		sum += Config.XpToNext(level)
	end
	return sum
end
-- the XP and Egg Luck that one call pays
local function pays(...)
	local a = data()
	hook:Invoke("FightLuck", p, ...)
	local b = data()
	return total(b) - total(a), b.pets.luck - a.pets.luck, a.progression.level
end
hook:Invoke("ResetProfile", p)
task.wait(0.5)
hook:Invoke("TutorialSkip", p)

-- the Welcome Boost doubles XP for a new player: measured once, then used for every check
local W = Config.WelcomeBoost.xp

local id = 900000
local function win()
	id += 1
	return pays("win", id) -- against another pretend player (Level 1) each time
end
local xp, luck = win()
local ko = Config.KoXp(1)
check("a won 1v1 pays the knockout and the win", xp == ko * 2 * W or xp == ko * 2, xp .. " XP (Level 1)")
check("... and Egg Luck", luck == F.win, luck)
local boosted = if xp == ko * 2 * W then W else 1
check("the same player again pays nothing", (pays("win", id)) == 0)
id += 1
xp = pays("lose", id)
check("a lost 1v1 pays half", xp == math.floor(ko * X.lossShare) * boosted, xp)
for _ = 3, F.perDay do
	win()
end
hook:Invoke("FightLuck", p, "set", 0)
xp, luck = win()
check("after " .. F.perDay .. " fights a day: a quarter of the XP", math.abs(xp - ko * 2 * X.tiredShare * boosted) <= 2, xp)
check("... and no Egg Luck", luck == 0, luck)

xp = pays("guardian", 20)
check("the Guardian of a Level 20 farm", math.abs(xp - Config.KoXp(20) * X.guardianShare * boosted) <= 2, xp)

for bot = 1, #B.list do
	local level
	hook:Invoke("FightLuck", p, "set", 0)
	xp, luck, level = pays("bot", bot, true)
	check(B.list[bot].name, math.abs(xp - Config.BotXp(bot, level) * boosted) <= 2 and luck == math.min(B.list[bot].luck, F.full), xp .. " XP, " .. luck .. " Egg Luck at Level " .. level)
end
local level
xp, luck, level = pays("bot", 5, false)
check("a lost bot fight pays a little, no luck", math.abs(xp - Config.BotXp(5, level) * B.lossShare * boosted) <= 2, xp)
for _ = #B.list + 1, B.perDay do
	pays("bot", 1, true)
end
hook:Invoke("FightLuck", p, "set", 0)
xp, luck, level = pays("bot", 5, true)
check("after " .. B.perDay .. " bot wins a day: a quarter of the XP", math.abs(xp - Config.BotXp(5, level) * X.tiredShare * boosted) <= 2, xp .. " of " .. Config.BotXp(5, level) * boosted)
check("... and no Egg Luck", luck == 0, luck)
hook:Invoke("FightLuck", p, "set", F.full - 1)
check("the bar never passes full", data().pets.luck <= F.full)
check("the day's count is saved", data().social.arena.bots == B.perDay and data().social.arena.lucky == F.perDay)

-- Lucky Punches: as often as shown, each adds its luck
hook:Invoke("SetLevel", p, 30)
hook:Invoke("SetCoins", p, 1e6)
local rolls, lucky, wrong, failed = 0, 0, 0, ""
for _ = 1, 30 do
	task.wait(1.05)
	hook:Invoke("FightLuck", p, "set", F.full)
	local r = hook:Invoke("Hatch", p, Config.EggOrder[1])
	if type(r) == "table" and r.ok then
		rolls += Config.PunchCount(F.full)
		local n = (r.luck - Config.LuckOf(30, F.full)) / P.luckyLuck
		lucky += math.floor(n + 0.5)
		if math.abs(n - math.floor(n + 0.5)) > 1e-6 or n < -1e-6 or n > Config.PunchCount(F.full) + 1e-6 then
			wrong += 1
		end
	else
		failed = tostring(type(r) == "table" and r.code)
	end
end
local share, want = if rolls > 0 then lucky / rolls else -1, Config.LuckyChance(30)
check("each lucky punch adds +" .. P.luckyLuck .. " luck", rolls > 0 and wrong == 0, rolls .. " punches " .. failed)
check("lucky punches come as often as shown", rolls >= 100 and math.abs(share - want) < 0.1, string.format("%.1f%%, shown %.1f%%", share * 100, want * 100))
check("hatching empties the bar", data().pets.luck == 0)

table.insert(out, 1, string.format("%d checks, %d failed", #out, fails))
return table.concat(out, "\n")
