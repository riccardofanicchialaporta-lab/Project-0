-- datamodel: Server (during a playtest, one player, UseTestStore on). The rules around the pet attacks:
-- what is refused, cooldowns, the ultimate on key 4, carrying, a trait, and that Guardians and bots use
-- their own pet's attacks. About 2 minutes: task.spawn it and read _G.OUT.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local hook = game:GetService("ServerStorage"):WaitForChild("GameplayTestHook", 20)
local Config = require(RS.Shared.Gameplay.Config)
local C = Config.Combat
local p = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
repeat task.wait(0.1) until p.Character and p.Character:FindFirstChild("HumanoidRootPart") and hook:Invoke("CombatState", p)
if hook:Invoke("Persistent") then _G.OUT = "STOPPED: real save" return _G.OUT end
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
	_G.OUT = table.concat(out, "\n")
end
local function state() return hook:Invoke("CombatState", p) end
local function set(k, v) return hook:Invoke("CombatSet", p, k, v) end
local yard = workspace:WaitForChild("CombatTestYard", 20)
local info = hook:Invoke("CombatYard", p)
local stand = yard.Dummy_Stand
local home = stand.Root.Position
local look = (stand.Root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
local function act(what, aim) return hook:Invoke("CombatAct", p, what, if aim == nil then -look else aim) end
local function place(dist)
	local pos = Vector3.new(home.X, info.door.Y, home.Z) + look * dist
	p.Character:PivotTo(CFrame.lookAt(pos, pos - look))
	task.wait(0.2)
end
local function fresh(pet)
	if pet then set("pet", pet) end
	set("class", "Fast") set("health", 110) set("cooldowns", true) set("dummies", true)
end

-- refusals
place(6) fresh("GravelHound")
check("only the names that exist", not act("attack0") and not act("attack4") and not act("petMove") and not act("moonbond") and not act("attack") and not act(1))
check("a bad aim is refused", not act("attack1", Vector3.new(0 / 0, 0, 0)) and not act("attack1", Vector3.new(900, 0, 0)) and not act("attack1", "north"))
task.wait(1)
check("attack 1 works", act("attack1"))
check("not again at once", not act("attack1"))
task.wait(0.8)
check("another one meanwhile", act("attack2"))
local s, now = state(), workspace:GetServerTimeNow()
check("the client is told all three", #s.attackReadyAt == 3 and s.attackReadyAt[1] > now and s.attackReadyAt[2] > s.attackReadyAt[1] and s.attackReadyAt[3] <= now)
task.wait(1.7)
fresh()
act("attack1") -- busy for about 0.65 s; only the last bufferSeconds (0.35 s) count
task.wait(0.42)
local early = act("attack2")
task.wait(0.5)
check("one at a time; a press a moment early waits for the pet", not early and state().attackReadyAt[2] > workspace:GetServerTimeNow())
task.wait(1)
set("cooldowns", true) act("attack1") task.wait(3.2) -- (D-150: attack 1 rests 4 s)
check("still resting after 3.2 s", not act("attack1"))
task.wait(0.95)
check("ready after 4 s", act("attack1"))
task.wait(1)
set("pet", "none") set("cooldowns", true)
check("no pet with you: nothing", not act("attack1") and not act("attack2") and not act("attack3") and not act("ultimate"))
fresh("GravelHound") task.wait(0.5)
local n = 0
for _ = 1, 60 do set("cooldowns", true) if act("attack1") then n += 1 end end
check("a flood of requests is cut off", n < 30, n .. " of 60")
task.wait(2)
local before = p.Character:GetPivot()
fresh("GravelHound")
local safe = workspace:FindFirstChild("NightgardenMap") and workspace:FindFirstChildWhichIsA("SpawnLocation", true)
if safe then
	p.Character:PivotTo(safe.CFrame + Vector3.new(0, 5, 0)) task.wait(0.4)
	if p:GetAttribute("CombatSafe") == true then
		check("not in a safe place", not act("attack1"))
	else
		table.insert(out, "NOTE the spawn is not a safe zone here: that rule was not tested")
	end
	p.Character:PivotTo(before) task.wait(0.3)
end

-- the ultimate
place(8) fresh("GravelHound") task.wait(0.4)
set("bond", 0.9)
check("no ultimate below a full charge", not act("ultimate") and state().ultimateReady == false)
set("bond", 1)
check("the client is told it is ready", state().ultimateReady == true)
local ult = C.ultimates[C.pets.GravelHound.ultimate]
local hp = stand:GetAttribute("Health")
check("key 4: one press is enough", act("ultimate"))
check("the charge is used up", state().bond < 0.01 and not act("ultimate"))
check("the attacks rest until after it", not act("attack1") and not act("attack3"))
task.wait(ult.windup + ult.show + 0.4)
check("it hits", stand:GetAttribute("Health") < hp, hp .. " to " .. stand:GetAttribute("Health"))

-- charge: a full bar takes several attacks, never one
place(6) fresh("GravelHound") set("bond", 0) task.wait(0.3)
act("attack1") task.wait(0.8)
check("attack 1 charges 4%", math.abs(state().bond - C.bond.petAttack[1]) < 0.005, state().bond)

-- the trait (Stage 22)
local T = hook:Invoke("TraitTimes", p)
check("no trait: the whole cooldown", T and math.abs(T.petMove - 1) < 0.001, T and T.petMove)

-- who else uses them: `f` is their body; counts which of the three they used in `seconds`
local function uses(f, seconds)
	local last, n = {}, { 0, 0, 0 }
	local t = os.clock()
	while os.clock() - t < seconds and f.Parent do
		local ok, s = pcall(function() return hook:Invoke("CombatState", f) end)
		if ok and s then
			for slot = 1, 3 do
				if s.attackReadyAt[slot] > (last[slot] or 0) + 1 then n[slot] += 1 last[slot] = s.attackReadyAt[slot] end
			end
		end
		set("health", 110)
		task.wait(0.1)
	end
	return n
end
-- a Guardian of a farm (this player raids their own farm)
if _G.RULES_GUARD ~= false then
	set("own")
	hook:Invoke("TutorialSkip", p)
	hook:Invoke("SetLevel", p, 10)
	local H = game:GetService("HttpService")
	local data = H:JSONDecode(hook:Invoke("Data", p))
	for id in pairs(data.pets.owned) do task.wait(0.22) hook:Invoke("Unequip", p, id) end
	local id = hook:Invoke("AddPet", p, "BarkBadger")
	task.wait(0.3)
	local placed = hook:Invoke("Place", p, id, "farm")
	hook:Invoke("TravelReset", p) hook:Invoke("Travel", p, "farm") task.wait(0.6)
	hook:Invoke("RaidReset", p) hook:Invoke("StealReset", p) hook:Invoke("RaidChance", p, 0)
	hook:Invoke("Theft", p, "hold")
	local guard
	local t = os.clock()
	repeat task.wait(0.1)
		for _, m in game:GetService("CollectionService"):GetTagged("CombatGuardian") do if m:GetAttribute("GuardOf") == p.UserId then guard = m end end
	until guard or os.clock() - t > 8
	check("a Guardian comes", guard ~= nil, placed and placed.code)
	if guard then
		hook:Invoke("TheftCarry", p, 1)
		-- 8 s: longer than any thief needs to leave a farm (whoever stands there for 20 s does drop it, by damage)
		local n = uses(guard, 8)
		check("they do not win the crop back by themselves (chance 0)", hook:Invoke("IsCarrying", p) == true)
		for slot, k in uses(guard, 12) do n[slot] += k end
		check("a Guardian uses its own attacks, not only one", (n[1] > 0 and 1 or 0) + (n[2] > 0 and 1 or 0) + (n[3] > 0 and 1 or 0) >= 2, table.concat(n, " "))
	end
	hook:Invoke("RaidChance", p, nil) hook:Invoke("RaidReset", p) hook:Invoke("StealReset", p)
end
-- the bots
for id = 1, 5 do
	if _G.RULES_BOTS and not table.find(_G.RULES_BOTS, id) then continue end
	hook:Invoke("ArenaReset", p)
	p.Character:PivotTo(CFrame.new(workspace.NightgardenMap.ArenaDistrict.ArenaPromptSpot.Position + Vector3.new(-6, 2, 0))) task.wait(1.2)
	local r = hook:Invoke("ArenaAct", p, "bot", id)
	local t = os.clock()
	repeat task.wait(0.1) until (hook:Invoke("Bot", p) or {}).live or os.clock() - t > 14
	local body
	for _, m in workspace:GetChildren() do if m:GetAttribute("BotFor") == p.UserId then body = m end end
	if not body then check("bot " .. id .. " fights", false, r and r.code) continue end
	local n = uses(body, 14)
	local sum = n[1] + n[2] + n[3]
	check("bot " .. id .. (if id == 1 then " has no pet" else " uses its pet's attacks"), if id == 1 then sum == 0 else sum >= 1, (body:GetAttribute("BattlePet") or "none") .. " " .. table.concat(n, " "))
	hook:Invoke("BotSet", p, "health", 1) hook:Invoke("BotSet", p, "time", 0)
	t = os.clock()
	repeat task.wait(0.2) until (hook:Invoke("Bot", p) or { phase = "over" }).phase == "over" or os.clock() - t > 8
	task.wait(0.3)
	hook:Invoke("ArenaAct", p, "exit")
	t = os.clock()
	repeat task.wait(0.2) until hook:Invoke("Bot", p) == nil or os.clock() - t > 10
end
table.insert(out, 1, string.format("pet attack rules: %d passed, %d failed", pass, fail))
_G.OUT = "DONE " .. table.concat(out, "\n")
return _G.OUT
