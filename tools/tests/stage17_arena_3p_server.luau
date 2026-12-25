-- datamodel: Server of a test with 2, 3 or 4 real players. Start it from Edit (UseTestStore must be true):
--   task.spawn(function() game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(4, "arena") end)
-- then run this in the new Studio instance whose focused datamodel is Server (list_roblox_studios).
-- The Arena with real people (circles and 2v2: user, 2026-12-24). It starts in the background, about 2 minutes;
-- read _G.arenaPlayers. 2 players: the 1v1, prizes, a step out in the countdown, one leaves for good (LAST part).
-- 3: also a watcher who is kept off the court and cannot hit. 3 or 4: also the 2v2 (with 3 a still body fills the 4th circle).
local H = game:GetService("HttpService")
local Players = game:GetService("Players")
local hook = game:GetService("ServerStorage").GameplayTestHook
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local A, D = Config.Arena, Config.Duel
local list = Players:GetPlayers()
table.sort(list, function(x, y) return x.Name < y.Name end)
local a, b, c, d = list[1], list[2], list[3], list[4]
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
end
local function call(...) return hook:Invoke(...) end
local function data(p) return H:JSONDecode(call("Data", p)) end
local function root(p) return p.Character.HumanoidRootPart end
local function untilTrue(f, seconds)
	local t = os.clock()
	while os.clock() - t < seconds do
		local got = f()
		if got then return got end
		task.wait(0.05)
	end
	return f()
end
local function arena(p) return call("Arena", p) end
local function phase(p, want, seconds) return untilTrue(function() return arena(p).phase == want end, seconds or 8) end
local function to(p, at) p.Character:PivotTo(CFrame.new(at + Vector3.new(0, 3.2, 0))) end
local function live(p, round) return untilTrue(function() local s = arena(p) return s.live and s.round == round end, 10) end
local function circle(court, k) return arena(a).courts[court].circles[k] end
-- w hits l (1 health left) until l is down
local function beat(w, l)
	call("CombatSet", l, "health", 1)
	untilTrue(function()
		if (l:GetAttribute("Health") or 0) <= 0 or arena(w).phase ~= "fight" then return true end
		local centre = arena(w).centre
		local at = centre + Vector3.new(9, 3.2, 3)
		if l:IsA("Player") then l.Character:PivotTo(CFrame.new(at)) else at = l.HumanoidRootPart.Position end
		w.Character:PivotTo(CFrame.lookAt(at - Vector3.new(0, 0, 3.6), at))
		task.wait(0.15)
		call("CombatAct", w, "strike", Vector3.zAxis)
		task.wait(0.3)
		return false
	end, 12)
	return (l:GetAttribute("Health") or 0) <= 0 or arena(w).phase ~= "fight"
end

local function main()
	for _, p in ipairs(list) do
		if call("ResetProfile", p) ~= true then error("STOPPED: real saving is on.") end
	end
	untilTrue(function() for _, p in ipairs(list) do if not call("Data", p) or not p:GetAttribute("CropPlotId") then return false end end return true end, 12)
	task.wait(0.5)
	call("ArenaReset", a)
	for _, p in ipairs(list) do call("TutorialSkip", p) call("SetLevel", p, 6) end
	task.wait(0.5)

	-- 1. two real players in the circles of court 1
	to(a, circle(1, 1)) to(b, circle(1, 2))
	check("both circles green", untilTrue(function() return arena(a).circle == "1:1" and arena(b).circle == "1:2" end, 2))
	check("the countdown runs", untilTrue(function() return arena(a).courts[1].starts end, 1))
	task.wait(1) to(b, circle(1, 2) + Vector3.new(12, 0, 0)) task.wait(0.5)
	check("one steps out: it stops, the other keeps the circle", not arena(a).courts[1].starts and arena(a).circle == "1:1" and arena(b).circle == nil)
	call("CombatSet", a, "health", 70)
	if c then to(c, arena(a).courts[1].centre) end
	local coinsA, coinsB = data(a).economy.coins, data(b).economy.coins
	to(b, circle(1, 2))
	check("the match starts", phase(a, "intro", A.circleSeconds + 2) and arena(b).phase == "intro" and arena(a).team ~= arena(b).team)
	check("no teleport and no hits in the countdown", call("Travel", a, "farm").code == "busy" and call("CombatAct", a, "strike", nil) == false)
	check("a's farm is safe meanwhile", type(call("StealBlocker", b, a:GetAttribute("CropPlotId"))) == "string")
	live(a, 1)
	local centre = arena(a).centre
	check("both on their marks, whole", math.abs((root(a).Position - centre).Z - A.court.startStuds) < 4 and math.abs((root(b).Position - centre).Z + A.court.startStuds) < 4 and call("CombatState", a).health == 110, tostring(root(a).Position - centre))
	if c then
		check("the watcher was moved off the court", math.max(math.abs(root(c).Position.X - centre.X), math.abs(root(c).Position.Z - centre.Z)) > A.court.size / 2, tostring(root(c).Position - centre))
		to(c, root(a).Position + Vector3.new(0, 0, 3)) call("CombatAct", c, "strike", -Vector3.zAxis) task.wait(0.4)
		check("the watcher cannot hit", call("CombatState", a).health == 110)
	end
	check("a wins round 1", beat(a, b) and phase(a, "between", 2) and arena(a).mine == 1 and arena(b).theirs == 1)
	live(a, 2)
	check("b wins round 2", beat(b, a) and phase(a, "between", 2) and arena(a).theirs == 1)
	live(a, 3)
	call("ArenaSkip", a, D.fightSeconds + D.closeSeconds / 2) task.wait(0.6)
	check("overtime: the walls came in", arena(a).half < A.court.size / 2 - 5, arena(a).half)
	to(a, centre + Vector3.new(60, 1, 0)) task.wait(0.5)
	check("nobody stays outside the walls", math.abs(root(a).Position.X - centre.X) < arena(a).half + 2, root(a).Position.X - centre.X)
	check("a wins 2 : 1", beat(a, b) and phase(a, "over", 3) and arena(a).mine == 2 and arena(a).theirs == 1)
	local da, db = data(a), data(b)
	check("prizes " .. A.prizes.win.coins .. " and " .. A.prizes.lose.coins, da.economy.coins - coinsA == A.prizes.win.coins and db.economy.coins - coinsB == A.prizes.lose.coins, (da.economy.coins - coinsA) .. " and " .. (db.economy.coins - coinsB))
	check("one win saved, no rating", da.social.arena.wins == 1 and db.social.arena.wins == 0 and da.social.arena.rating == nil)
	check("both are back beside their circles", untilTrue(function() return arena(a).phase == nil and arena(b).phase == nil end, A.resultSeconds + 4) and (root(a).Position - circle(1, 1)).Magnitude < 16 and (root(b).Position - circle(1, 2)).Magnitude < 16 and not root(a).Anchored)
	check("never a free heal (70 plus the 4 seconds of the countdown)", call("CombatState", a).health <= 95, call("CombatState", a).health)

	-- 2. at once again: no waiting, no second prize. Both fall together: a tie
	to(a, circle(1, 1)) to(b, circle(1, 2))
	check("again at once, by the circles", phase(a, "intro", A.circleSeconds + 2))
	live(a, 1)
	call("CombatSet", a, "health", 2) call("CombatSet", b, "health", 2)
	call("ArenaSkip", a, D.fightSeconds + D.closeSeconds + 1)
	check("both fall together: the round is played again", phase(a, "between", 6) and arena(a).mine == 0 and arena(a).theirs == 0)
	live(a, 2) beat(b, a) live(a, 3) beat(b, a)
	check("b wins, and the same two get no second prize", phase(b, "over", 3) and arena(b).mine == 2 and data(b).economy.coins == db.economy.coins and data(b).social.arena.wins == 0)
	untilTrue(function() return arena(a).phase == nil end, A.resultSeconds + 4)

	-- 3. the 2v2: a and c against b and d (or a still body)
	if c then
		call("ArenaReset", a)
		if not d then call("ArenaStandIn", a, 3, 4, "Dan", true) end
		to(a, circle(3, 1)) to(c, circle(3, 2)) to(b, circle(3, 3)) if d then to(d, circle(3, 4)) end
		check("2v2 starts", phase(a, "intro", A.circleSeconds + 2) and arena(c).team == arena(a).team and arena(b).team ~= arena(a).team)
		live(a, 1)
		local dan: any = d
		if not dan then for _, m in ipairs(workspace:GetChildren()) do if m:IsA("Model") and m:GetAttribute("DuelTeam") then dan = m end end end
		for _ = 1, 5 do
			local at = arena(a).centre + Vector3.new(9, 3.2, 8)
			c.Character:PivotTo(CFrame.new(at)) a.Character:PivotTo(CFrame.lookAt(at - Vector3.new(0, 0, 3.4), at)) task.wait(0.15)
			call("CombatAct", a, "strike", Vector3.zAxis) task.wait(0.3)
		end
		check("partners cannot hurt each other", call("CombatState", c).health == 110, call("CombatState", c).health)
		beat(a, b) task.wait(0.4)
		check("b is beaten, the partner still stands: it goes on", arena(a).phase == "fight" and arena(b).phase == "fight")
		beat(c, dan)
		check("both beaten: round to a and c", phase(a, "between", 2) and arena(a).mine == 1 and arena(c).mine == 1 and arena(b).theirs == 1)
		live(a, 2)
		c:LoadCharacterAsync() task.wait(1.5)
		check("c is gone (new body) and free, a fights on alone", arena(c).phase == nil and c:GetAttribute("InDuel") == nil and arena(a).phase == "fight", arena(a).phase)
		beat(a, b) beat(a, dan)
		check("a wins it alone", phase(a, "over", 3) and arena(a).mine == 2)
		untilTrue(function() return arena(a).phase == nil end, A.resultSeconds + 4)
	end

	-- 4. somebody quits during a fight
	call("ArenaReset", a)
	local wins = data(a).social.arena.wins
	task.wait(0.5) to(a, circle(2, 1)) to(b, circle(2, 2))
	phase(a, "intro", A.circleSeconds + 2) live(a, 1) beat(a, b)
	b:Kick("test")
	check("b quits: a wins", phase(a, "over", 5) and data(a).social.arena.wins == wins + 1, data(a).social.arena.wins)
	check("a is free, the court is open", untilTrue(function() return arena(a).phase == nil end, A.resultSeconds + 4) and workspace:FindFirstChild("ArenaCourt_2") == nil and arena(a).free == 3)
end
_G.arenaPlayers = "running"
task.spawn(function()
	local ok, err = pcall(main)
	if not ok then fail += 1 table.insert(out, "ERROR " .. tostring(err)) end
	_G.arenaPlayers = string.format("%d players: %d passed, %d failed\n%s", #list, pass, fail, table.concat(out, "\n"))
end)
return "started with " .. #list .. " players"
