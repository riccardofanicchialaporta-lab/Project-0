-- datamodel: Server (during a playtest with ServerStorage.UseTestStore = true, set BEFORE Play). One player, about 75 seconds.
-- User, 2026-12-24: joining the Arena by circles, and the 2v2. Three stand-ins (still bodies) play the others; real
-- people: stage17_arena_3p_server.luau (2, 3 or 4 players). Resets the test profile. Starts in the background:
-- run it, wait, then read _G.arenaCircles.
local Config = require(game.ReplicatedStorage.Shared.Gameplay.Config)
local hook, Http = game.ServerStorage.GameplayTestHook, game:GetService("HttpService")
local p = game.Players:GetPlayers()[1]
local A, D = Config.Arena, Config.Duel
local out, fails = {}, 0
local function check(name, ok, detail)
	if not ok then fails += 1 end
	table.insert(out, (if ok then "PASS " else "FAIL ") .. name .. (if detail ~= nil then ": " .. tostring(detail) else ""))
end
local function call(...) return hook:Invoke(...) end
local function data()
	for _ = 1, 40 do
		local ok, d = pcall(function() return Http:JSONDecode(call("Data", p)) end)
		if ok and type(d) == "table" and d.economy then return d end
		task.wait(0.1)
	end
	error("no data")
end
local function wait4(seconds, test)
	local t = os.clock()
	while os.clock() - t < seconds do
		local got = test()
		if got then return got end
		task.wait(0.05)
	end
	return test()
end
local function arena() return call("Arena", p) end
local function root() return p.Character.HumanoidRootPart end
local function to(pos) p.Character:PivotTo(CFrame.new(pos + Vector3.new(0, 3.2, 0))) end
local function phase(name, seconds) return wait4(seconds or 6, function() return arena().phase == name end) end
local function live(round) return wait4(9, function() local a = arena() return a.live and a.round == round end) end
local district = workspace.NightgardenMap.ArenaDistrict
local function ring(c, k) return district["Court_" .. c]["Circle_" .. k] end
local function green(c, k) local col = ring(c, k).Color return col.G > 0.8 and col.R < 0.5 end

local function main()
	call("ResetProfile", p) task.wait(0.5) call("TutorialSkip", p) task.wait(0.5) call("ArenaReset", p)
	local a = arena()
	check("three courts: 1v1, 1v1, 2v2", #a.courts == 3 and a.courts[1].mode == 1 and a.courts[2].mode == 1 and a.courts[3].mode == 2 and #a.courts[3].circles == 4 and a.free == 3)
	local c1, c3 = a.courts[1].circles, a.courts[3].circles
	to(c1[1]) task.wait(0.5)
	check("below Level " .. A.minLevel .. " the circle stays free", arena().circle == nil and not green(1, 1))
	call("SetLevel", p, 6) task.wait(0.4)
	check("step in: green, with your name", wait4(1, function() return arena().circle == "1:1" end) and green(1, 1) and arena().courts[1].names[1] == p.DisplayName and ring(1, 1):FindFirstChild("BillboardGui", true).Title.Text == p.DisplayName, arena().circle)
	check("it says what is missing", wait4(1, function() return arena().courts[1].info == "1 more player" end), arena().courts[1].info)
	to(c1[1] + Vector3.new(12, 0, 0)) task.wait(0.4)
	check("step out: free again", arena().circle == nil and not green(1, 1) and p:GetAttribute("ArenaCircle") == nil)
	-- one player per circle
	call("ArenaStandIn", p, 1, 1, "Ann")
	to(c1[1]) task.wait(0.4)
	check("a taken circle cannot be taken again", arena().circle == nil and arena().courts[1].names[1] == "Ann")
	-- countdown, and stepping out stops it
	to(c1[2])
	check("all circles taken: the countdown starts", wait4(1, function() return arena().courts[1].starts end))
	check("everybody can read it", wait4(1, function() return string.sub(arena().courts[1].info, 1, 9) == "Starts in" end), arena().courts[1].info)
	task.wait(1.5) to(c1[2] + Vector3.new(12, 0, 0)) task.wait(0.4)
	check("stepping out stops it", not arena().courts[1].starts and arena().phase == nil)
	task.wait(1.6)
	check("and no match starts later", arena().phase == nil)
	call("ArenaStandIn", p, 1, 1, nil)
	check("nonsense from a client is refused", call("ArenaAct", p, "go", 9).code == "bad_request" and (task.wait(0.25) or true) and call("ArenaAct", p, "join").code == "bad_request" and call("ArenaAct", p, "go", 0 / 0).code == "bad_request")
	task.wait(0.4)
	check("the card brings you beside a free circle", call("ArenaAct", p, "go", 3).ok and wait4(1, function() return ((root().Position - c3[1]) * Vector3.new(1, 0, 1)).Magnitude < 14 end) and arena().circle == nil, ((root().Position - c3[1]) * Vector3.new(1, 0, 1)).Magnitude)

	-- 2v2: I and Ben against Cat and Dan
	local before = data()
	local names = { [2] = "Ben", [3] = "Cat", [4] = "Dan" }
	for k, name in pairs(names) do call("ArenaStandIn", p, 3, k, name, true) end
	to(c3[1])
	check("2v2: the match starts after the countdown", phase("intro", A.circleSeconds + 2), arena().phase)
	local mates = {}
	for _, m in ipairs(workspace:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("DuelTeam") then table.insert(mates, m) end
	end
	table.sort(mates, function(x, y) return x:GetAttribute("DuelTeam") < y:GetAttribute("DuelTeam") end)
	local ben, cat, dan = mates[1], mates[2], mates[3]
	check("one beside me, two against me", #mates == 3 and p:GetAttribute("DuelTeam") == 31 and ben:GetAttribute("DuelTeam") == 31 and cat:GetAttribute("DuelTeam") == 32 and dan:GetAttribute("DuelTeam") == 32)
	check("the fight begins", live(1))
	check("everybody on their own mark", (root().Position - ben.PrimaryPart.Position).Magnitude > 18 and (root().Position - arena().centre).Magnitude > 20)
	local function strike(target, seconds, untilTrue)
		return wait4(seconds, function()
			if untilTrue() then return true end
			local at = target.HumanoidRootPart.Position
			p.Character:PivotTo(CFrame.lookAt(at + Vector3.new(0, 0, 3.4), at))
			call("CombatAct", p, "strike", -Vector3.zAxis)
			task.wait(0.15)
			return false
		end)
	end
	local full = ben:GetAttribute("Health")
	strike(ben, 2.5, function() return false end)
	check("I cannot hurt my partner", ben:GetAttribute("Health") == full, ben:GetAttribute("Health"))
	check("I can hurt the others", strike(cat, 4, function() return cat:GetAttribute("Health") < cat:GetAttribute("MaxHealth") end), cat:GetAttribute("Health"))
	local function beat(target)
		call("CombatSet", target, "health", 1)
		return strike(target, 6, function() return target:GetAttribute("Health") <= 0 or arena().phase ~= "fight" end)
	end
	beat(cat) task.wait(0.4)
	check("one of them is beaten: the round goes on", cat:GetAttribute("Health") <= 0 and arena().phase == "fight", arena().phase)
	beat(dan) task.wait(0.3)
	check("both beaten: the round is ours", arena().phase == "between" and arena().mine == 1 and arena().theirs == 0, arena().phase)
	check("round 2: everybody is whole again", live(2) and cat:GetAttribute("Health") == cat:GetAttribute("MaxHealth"), cat:GetAttribute("Health"))
	-- I fall first (overtime drains), Ben goes on alone, then he falls too
	call("CombatSet", p, "health", 2)
	call("ArenaSkip", p, D.fightSeconds + D.closeSeconds + 1)
	check("I am beaten, my partner fights on", wait4(4, function() return (p:GetAttribute("Health") or 1) <= 0 end) and arena().phase == "fight", arena().phase)
	_G.arenaSpectate = true
	task.wait(1.2)
	call("CombatSet", ben, "health", 1)
	check("both of us beaten: their round", phase("between", 3) and arena().theirs == 1, arena().theirs)
	check("round 3 on a court of full size", live(3) and arena().half == A.bigCourt.size / 2, arena().half)
	beat(cat) beat(dan)
	check("we win 2 : 1", phase("over", 3) and arena().mine == 2 and arena().theirs == 1, arena().phase)
	local after = data()
	check("Coins and the win are counted", after.economy.coins - before.economy.coins == A.prizes.win.coins and after.social.arena.wins == before.social.arena.wins + 1, after.economy.coins - before.economy.coins)
	check("back beside the circle, free", wait4(A.resultSeconds + 4, function() return arena().phase == nil end) and ((root().Position - c3[1]) * Vector3.new(1, 0, 1)).Magnitude < 14 and p:GetAttribute("InDuel") == nil and p:GetAttribute("DuelTeam") == nil and not root().Anchored and arena().circle == nil, ((root().Position - c3[1]) * Vector3.new(1, 0, 1)).Magnitude)
	check("the ground and the stand-ins are gone", workspace:FindFirstChild("ArenaCourt_3") == nil and ben.Parent == nil and arena().free == 3)

	-- 1v1: a new body in the middle of a match gives it up
	call("ArenaStandIn", p, 2, 2, "Eve", true)
	to(a.courts[2].circles[1])
	check("1v1 starts too", phase("intro", A.circleSeconds + 2))
	live(1)
	p:LoadCharacterAsync()
	check("a reset ends it", phase("over", 4) or arena().phase == "leaving", arena().phase)
	check("free again", wait4(A.resultSeconds + 4, function() return arena().phase == nil end) and p:GetAttribute("InDuel") == nil and arena().free == 3)
	check("no second prize against the same people", data().economy.coins == after.economy.coins)
end
_G.arenaCircles = "running"
task.spawn(function()
	local ok, err = pcall(main)
	if not ok then table.insert(out, "ERROR " .. tostring(err)) fails += 1 end
	_G.arenaCircles = string.format("%d checks, %d failed\n%s", #out, fails, table.concat(out, "\n"))
end)
return "started"
