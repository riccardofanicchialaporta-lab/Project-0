-- datamodel: Server of a THREE player test. Start it from Edit (UseTestStore must be true):
--   task.spawn(function() game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(3, "stage17") end)
-- then run this in the new Studio instance whose focused datamodel is Server (list_roblox_studios).
-- Stage 17: the Arena (Casual 1v1): the line, saying no, challenges, rounds, overtime, ties, the third
-- player outside, prizes, Battle Recovery, rematch, going back, and leaving (the LAST part: one quits).
local H = game:GetService("HttpService")
local Players = game:GetService("Players")
local hook = game:GetService("ServerStorage").GameplayTestHook
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local A, D = Config.Arena, Config.Duel
local list = Players:GetPlayers()
table.sort(list, function(x, y) return x.Name < y.Name end)
local a, b, c = list[1], list[2], list[3]
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
end
local function call(...) return hook:Invoke(...) end
local function data(p) return H:JSONDecode(call("Data", p)) end
local function code(r) return type(r) == "table" and (tostring(r.ok) .. "/" .. tostring(r.code)) or tostring(r) end
local function root(p) return p.Character.HumanoidRootPart end
local function untilTrue(f, seconds)
	local t = os.clock()
	while os.clock() - t < seconds do
		if f() then return true end
		task.wait(0.05)
	end
	return f()
end
-- Pauses for screenshots: only when _G.look17 = true. Continue with _G.hold17 = nil.
local function look(name, seconds)
	if _G.look17 then
		_G.hold17 = name
		untilTrue(function() return _G.hold17 == nil end, seconds)
		_G.hold17 = nil
	end
end
local function arena(p) return call("Arena", p) end
local function act(p, what, id) task.wait(0.22) return call("ArenaAct", p, what, id) end
local function phase(p, want, seconds) return untilTrue(function() return arena(p).phase == want end, seconds or 8) end
local district = workspace.NightgardenMap.ArenaDistrict
local pad = district.Queue_Casual.Position
local function toPad(p, dz) p.Character:PivotTo(CFrame.new(pad + Vector3.new(0, 4, dz))) end
-- ends the round: the loser has 1 health and is hit by the winner with real strikes
local function winRound(w, l)
	if not untilTrue(function() return arena(w).live end, 9) then return false end
	local n = arena(w).round
	call("CombatSet", l, "health", 1)
	local t = os.clock()
	while os.clock() - t < 15 and arena(w).phase == "fight" and arena(w).round == n do
		local centre = arena(w).centre
		l.Character:PivotTo(CFrame.new(centre + Vector3.new(0, 3.2, 3)))
		w.Character:PivotTo(CFrame.lookAt(centre + Vector3.new(0, 3.2, -1), centre + Vector3.new(0, 3.2, 3)))
		task.wait(0.15)
		call("CombatAct", w, "strike", Vector3.zAxis)
		task.wait(0.45)
	end
	return arena(w).phase ~= "fight"
end
local function bothYes(x, y)
	if not untilTrue(function() return arena(x).found ~= nil and arena(y).found ~= nil end, 4) then return false end
	look("found", 12)
	local r1 = act(x, "accept", arena(x).found)
	local r2 = act(y, "accept", arena(y).found)
	if not (r1.ok and r2.ok) then table.insert(out, "  accept: " .. code(r1) .. " " .. tostring(r1.message) .. " / " .. code(r2) .. " " .. tostring(r2.message)) end
	return phase(x, "intro", 3) or arena(x).phase == "fight"
end
local function atPlace(p, pos) return (root(p).Position - pos) * Vector3.new(1, 0, 1) end

local function main()
for _, p in ipairs(list) do
	if call("ResetProfile", p) ~= true then error("STOPPED: real saving is on.") end
end
untilTrue(function() return call("Data", a) and call("Data", b) and call("Data", c) and c:GetAttribute("CropPlotId") end, 12)
call("ArenaReset", a)
for i, p in ipairs(list) do call("TutorialSkip", p) call("CombatSet", p, "own", true) toPad(p, i * 5 - 10) end
task.wait(0.6)
check("two courts, one board with a prompt", arena(a).courts == 2 and district:FindFirstChild("ArenaPromptSpot") and district.ArenaPromptSpot.ArenaPrompt:GetAttribute("GameplayService") == "OpenArena")

-- 1. who may join
check("Level 1 is refused", act(a, "join").code == "not_allowed")
for _, p in ipairs(list) do call("SetLevel", p, 6) end
check("nonsense refused", act(a, "win", 1).code == "bad_request" and act(a, "challenge", 0 / 0).code == "bad_request" and act(a, "challenge", "x").code == "bad_request" and act(a, "accept", 1).code == "gone" and act(a, "rematch").code == "gone")
check("no challenge to yourself or to nobody", act(a, "challenge", a.UserId).code == "gone" and act(a, "challenge", 123).code == "gone")
a.Character:PivotTo(CFrame.new(0, 6, 60)) task.wait(0.4)
check("far from the Arena: refused", act(a, "join").code == "far")
toPad(a, -5) task.wait(0.4)

-- 2. pets: a fighter for a and b
local petOf = {}
for _, p in ipairs({ a, b }) do
	call("GivePet", p, "AshCrow")
	for id, pet in pairs(data(p).pets.owned) do if pet.species == "AshCrow" then petOf[p] = id end end
	call("Equip", p, petOf[p]) task.wait(0.25) call("Battle", p, petOf[p])
end
untilTrue(function() return a:GetAttribute("BattlePet") == "AshCrow" and b:GetAttribute("BattlePet") == "AshCrow" end, 3)

-- 3. the line, and No
check("join works, joining twice does not", act(a, "join").ok and act(a, "join").code == "in_line" and arena(a).queued)
task.wait(1.2)
check("alone in line: no match", arena(a).found == nil)
check("leave the line", act(a, "leave").ok and not arena(a).queued and act(a, "leave").code == "not_in_line")
act(a, "join") act(b, "join")
check("two in line find each other", untilTrue(function() return arena(a).found ~= nil and arena(a).found == arena(b).found end, 3))
check("a wrong number is refused", act(a, "accept", arena(a).found + 7).code == "gone")
check("the third player cannot answer for them", act(c, "accept", arena(a).found).code == "gone")
act(b, "decline", arena(b).found)
check("No: b left the line, a is still in it", arena(a).queued and not arena(b).queued and arena(a).found == nil)
act(b, "join") task.wait(1.3)
check("after a No these two are not asked again at once", arena(a).found == nil)
call("ArenaReset", a)

-- 4. the match, while a is on their farm and c stands on the court
call("CombatSet", a, "health", 70)
local plot = workspace.NightgardenMap.CropFarmDistrict:FindFirstChild(string.format("CropPlot_%02d", a:GetAttribute("CropPlotId")))
local farmAt = plot:GetPivot().Position + Vector3.new(0, 6, 0)
a.Character:PivotTo(CFrame.new(farmAt)) task.wait(0.6)
local aFrom, bFrom = root(a).Position, root(b).Position
local middle = district.MatchFloor.Position + Vector3.new(0, 4, A.court.offsets[1])
c.Character:PivotTo(CFrame.new(middle))
local coinsA, coinsB, xpA = data(a).economy.coins, data(b).economy.coins, data(a).progression.xp
check("both say yes: the match starts (a came from the farm)", bothYes(a, b))
check("no teleport, no second line, no hits in the countdown", call("Travel", a, "farm").code == "busy" and act(a, "join").code == "in_line" and call("CombatAct", a, "strike", nil) == false)
check("a's farm is safe meanwhile", type(call("StealBlocker", b, a:GetAttribute("CropPlotId"))) == "string")
untilTrue(function() return arena(a).live end, 8)
local centre = arena(a).centre
check("both on their marks on the court", math.abs((root(a).Position - centre).Z - A.court.startStuds) < 3 and math.abs((root(b).Position - centre).Z + A.court.startStuds) < 3 and math.abs((root(a).Position - centre).Y) < 6, tostring(root(a).Position))
check("full health for both", call("CombatState", a).health == 110 and call("CombatState", b).health == 110)
check("the third player was moved off the court", math.abs(root(c).Position.X - centre.X) > A.court.size / 2, tostring(root(c).Position))
look("fight", 12)
-- c comes close again and strikes: nothing happens
c.Character:PivotTo(CFrame.lookAt(root(a).Position + Vector3.new(0, 0, 3), root(a).Position)) call("CombatAct", c, "strike", -Vector3.zAxis) task.wait(0.5)
check("the third player cannot hit a fighter", call("CombatState", a).health == 110)
check("a wins round 1", winRound(a, b) and arena(a).mine == 1 and arena(a).theirs == 0, arena(a).phase)
look("round", 2)
check("round 2 starts by itself, both healthy again", untilTrue(function() return arena(a).round == 2 and arena(a).live end, 10) and call("CombatState", b).health == 110 and call("CombatState", b).lost ~= true, call("CombatState", b).health)
check("b wins round 2", winRound(b, a) and arena(a).mine == 1 and arena(a).theirs == 1)
-- round 3: overtime
untilTrue(function() return arena(a).round == 3 and arena(a).live end, 10)
call("ArenaSkip", a, D.fightSeconds + D.closeSeconds / 2)
task.wait(0.6)
look("overtime", 8)
check("overtime: the walls came in", arena(a).half < A.court.size / 2 - 5, arena(a).half)
root(a).Parent:PivotTo(CFrame.new(centre + Vector3.new(60, 4, 0))) task.wait(0.5)
check("nobody stays outside the walls", math.abs(root(a).Position.X - centre.X) < arena(a).half + 2, root(a).Position.X - centre.X)
check("a wins the match 2 : 1", winRound(a, b) and phase(a, "over", 2) and arena(a).mine == 2 and arena(a).theirs == 1, arena(a).phase)
local da, db = data(a), data(b)
check("prizes: winner " .. A.prizes.win.coins .. ", loser " .. A.prizes.lose.coins, da.economy.coins - coinsA == A.prizes.win.coins and db.economy.coins - coinsB == A.prizes.lose.coins, (da.economy.coins - coinsA) .. " and " .. (db.economy.coins - coinsB))
check("XP and the win are saved, the loser has no win", (da.progression.xp > xpA or da.progression.level > 6) and da.social.arena.wins == 1 and db.social.arena.wins == 0 and da.social.arena.paid == 1)
check("no rating anywhere", da.social.arena.rating == nil and da.progression.rating == nil)
check("the beaten pet rests about 3 minutes", math.abs(arena(b).rest - A.recoverySeconds) < 5 and arena(a).rest == 0, arena(b).rest)

look("result", 11)

-- 5. rematch: a new match, no second prize
check("one Rematch is not enough", act(a, "rematch").ok and arena(a).phase == "over")
act(b, "rematch")
check("both: the next match starts 0 : 0", phase(a, "intro", 2) and arena(a).mine == 0 and arena(a).round == 1)
untilTrue(function() return arena(a).live end, 9)
check("the court has its full size again", arena(a).half == A.court.size / 2, arena(a).half)
check("a tie: both fall together, the round is played again", (function()
	call("CombatSet", a, "health", 2) call("CombatSet", b, "health", 2)
	call("ArenaSkip", a, D.fightSeconds + D.closeSeconds + 1)
	return untilTrue(function() return arena(a).phase == "between" end, 6) and arena(a).mine == 0 and arena(a).theirs == 0
end)(), arena(a).mine)
untilTrue(function() return arena(a).round == 2 and arena(a).live end, 10)
check("b wins twice", winRound(b, a) and untilTrue(function() return arena(a).round == 3 and arena(a).live end, 10) and winRound(b, a) and phase(b, "over", 2))
check("the same two again: no prize, no counted win", data(a).economy.coins == da.economy.coins and data(b).economy.coins == db.economy.coins and data(b).social.arena.wins == 0)
act(a, "exit")
check("leaving: both are free", untilTrue(function() return arena(a).phase == nil and arena(b).phase == nil end, 5) and arena(a).free == 2 and district.Parent.Parent:FindFirstChild("ArenaCourt_1") == nil)
task.wait(1.5)
check("a is back on the farm, b at the pad", atPlace(a, aFrom).Magnitude < 6 and atPlace(b, bFrom).Magnitude < 6 and not root(a).Anchored and not root(b).Anchored, string.format("%.1f %.1f y %.1f", atPlace(a, aFrom).Magnitude, atPlace(b, bFrom).Magnitude, root(a).Position.Y))
check("never a free heal", call("CombatState", a).health <= 75, call("CombatState", a).health)
toPad(a, -5) task.wait(0.5)
check("a beaten pet may not fight again yet", act(a, "join").code == "not_allowed" and act(b, "join").code == "not_allowed")
call("ArenaReset", a)

-- 6. challenges
toPad(c, 5) task.wait(0.4)
call("DuelOffers", c, false)
check("somebody who does not want to be asked is not asked", act(a, "challenge", c.UserId).code == "busy")
call("DuelOffers", c, true)
check("a challenge reaches c", act(a, "challenge", c.UserId).ok and arena(c).found ~= nil and arena(c).phase == nil)
check("c without a pet says yes and it starts", act(c, "accept", arena(c).found).ok and phase(c, "intro", 2))
check("a reset ends the match: the other one wins", (function()
	untilTrue(function() return arena(a).live end, 9)
	c:LoadCharacterAsync()
	return untilTrue(function() return arena(a).phase == "over" end, 4)
end)())
check("nobody fought: no prize", data(a).economy.coins == da.economy.coins and data(a).social.arena.wins == 1)
act(a, "exit") untilTrue(function() return arena(a).phase == nil and arena(c).phase == nil end, 6)
task.wait(1)
check("c is free again in the new body", c.Character ~= nil and not root(c).Anchored and c:GetAttribute("InDuel") == nil and root(c).Position.Y > -5, tostring(root(c).Position))
check("asking again at once is refused", (function() toPad(a, -5) toPad(c, 5) task.wait(0.5) return act(a, "challenge", c.UserId).code end)() == "cooldown")

-- 7. rejoining
check("wins are kept after rejoining", (function() call("Save", a) call("Rejoin", a, 5) untilTrue(function() return call("Data", a) ~= nil end, 8) return data(a).social.arena.wins end)() == 1)

look("before quitting", 120)
-- 8. somebody quits during a fight
call("ArenaReset", a)
task.wait(1) toPad(a, -5) toPad(b, 0) task.wait(0.6)
check("another challenge", act(a, "challenge", b.UserId).ok and act(b, "accept", arena(b).found).ok and phase(a, "intro", 3))
winRound(a, b)
b:Kick("test")
check("b quits: a wins and gets the prize", untilTrue(function() return arena(a).phase == "over" end, 5) and data(a).social.arena.wins == 2, data(a).social.arena.wins)
check("no rematch with nobody", act(a, "rematch").code == "alone")
task.wait(2)
check("there is time to read the result", arena(a).phase == "over")
act(a, "exit")
check("a is free, the court is gone", untilTrue(function() return arena(a).phase == nil end, 5) and workspace:FindFirstChild("ArenaCourt_1") == nil and arena(a).free == 2)
end

local ok, err = pcall(main)
_G.hold17 = nil
if not ok then table.insert(out, "ERROR " .. tostring(err)) end
return string.format("%d passed, %d failed\n%s", pass, fail, table.concat(out, "\n"))
