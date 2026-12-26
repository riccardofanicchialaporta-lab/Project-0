-- datamodel: Server (playtest, one player, test store). D-149: the cutscene of a rare ultimate in a real fight (Arena bot 3):
-- both stand still and nobody is hit for its seconds, then both are free again, the clock of the fight stops nobody,
-- and leaving or dying in the middle leaves nobody frozen. Not covered: two real players (stage17_arena_3p).
local h = game.ServerStorage.GameplayTestHook
if h:Invoke("Persistent") then return "STOPPED: real saving is on." end
local p = game.Players:GetPlayers()[1]
local C = require(game.ReplicatedStorage.Shared.Gameplay.Config).Combat
local pass, fails = 0, {}
local function check(name, ok, info) if ok then pass += 1 else table.insert(fails, "FAIL " .. name .. " [" .. tostring(info) .. "]") end end
local function set(k, v) return h:Invoke("CombatSet", p, k, v) end
local function waitFor(s, f) local t = os.clock() repeat local r = f() if r then return r end task.wait() until os.clock() - t > s return nil end
local function root() return p.Character and p.Character:FindFirstChild("HumanoidRootPart") end
local function body() for _, m in workspace:GetChildren() do if m:GetAttribute("BotFor") == p.UserId then return m end end return nil end
h:Invoke("ResetProfile", p) task.wait(1) h:Invoke("TutorialSkip", p) h:Invoke("SetLevel", p, 20) task.wait(0.5) h:Invoke("ArenaReset", p)
local function fight(pet)
	h:Invoke("ArenaReset", p)
	p.Character:PivotTo(CFrame.new(workspace.NightgardenMap.ArenaDistrict.ArenaPromptSpot.Position + Vector3.new(-6, 2, 0))) task.wait(1.2)
	h:Invoke("ArenaAct", p, "bot", 3)
	local live = waitFor(16, function() local b = h:Invoke("Bot", p) return b and b.live end)
	set("pet", pet) set("health", 110) task.wait(0.4)
	return live and body()
end
local function leave() -- the time runs out, then the way out (before that nobody can leave a fight)
	h:Invoke("BotSet", p, "time", 0) waitFor(8, function() local b = h:Invoke("Bot", p) return b == nil or b.phase == "over" end) task.wait(0.3) h:Invoke("ArenaAct", p, "exit") waitFor(10, function() return h:Invoke("Bot", p) == nil end) task.wait(0.5) end
local function aim(b) local to = (b:GetPivot().Position - root().Position) * Vector3.new(1, 0, 1) return if to.Magnitude > 0.1 then to.Unit else Vector3.xAxis end
for _, pet in { "SmokePanther", "FurnaceLion", "EclipseWolf" } do
	local seconds = C.scenes[C.pets[pet].rarity]
	local b = fight(pet)
	check(pet .. ": the fight is on", b ~= nil) if not b then continue end
	p.Character:PivotTo(CFrame.lookAt(root().Position, root().Position + aim(b))) set("foughtAgo", 1) set("bond", 1) task.wait(0.1)
	local bot0 = waitFor(6, function() set("health", 110) return h:Invoke("CombatAct", p, "ultimate", aim(b)) end)
	check(pet .. ": the ultimate starts", bot0 == true)
	local t = os.clock() task.wait(0.15)
	local mine, its, me, it = root().Position, b:GetPivot().Position, h:Invoke("CombatState", p).health, (h:Invoke("CombatState", b) or {}).health
	local still = root().Anchored
	local acted = h:Invoke("CombatAct", p, "strike", aim(b))
	task.wait(math.max(0, seconds - 0.12 - (os.clock() - t)))
	check(pet .. ": both stand still for " .. seconds .. " s", still and root().Anchored and (root().Position - mine).Magnitude < 0.5 and (b:GetPivot().Position - its).Magnitude < 0.8, (b:GetPivot().Position - its).Magnitude)
	check(pet .. ": nobody is hit in it", h:Invoke("CombatState", p).health >= me and h:Invoke("CombatState", b).health >= it, it)
	check(pet .. ": no hitting in it", not acted)
	local freeAfter = waitFor(1.2, function() return not root().Anchored and os.clock() - t end)
	check(pet .. ": then the player is free", freeAfter ~= nil and freeAfter < seconds + 0.8, freeAfter)
	task.wait(3) set("health", 110)
	local from = b:GetPivot().Position
	check(pet .. ": and the bot fights on", waitFor(6, function() set("health", 110) return b.Parent == nil or (b:GetPivot().Position - from).Magnitude > 2 end) ~= nil)
	leave()
	check(pet .. ": nobody stays frozen after the fight", root() and not root().Anchored and p:GetAttribute("InDuel") == nil)
end
-- leaving in the middle
local b = fight("EclipseWolf")
if b then
	set("foughtAgo", 1) set("bond", 1) task.wait(0.1) h:Invoke("CombatAct", p, "ultimate", aim(b)) task.wait(0.8) leave()
	task.wait(2.2)
	check("leaving in the cutscene: free, no fight", root() and not root().Anchored and h:Invoke("Bot", p) == nil)
end
-- dying in the middle
b = fight("EclipseWolf")
if b then
	set("foughtAgo", 1) set("bond", 1) task.wait(0.1) h:Invoke("CombatAct", p, "ultimate", aim(b)) task.wait(0.6)
	p.Character.Humanoid.Health = 0
	waitFor(12, function() return root() and p.Character.Humanoid.Health > 0 and h:Invoke("CombatState", p) end) task.wait(3)
	check("dying in the cutscene: back and free", root() and not root().Anchored, root() and root().Anchored)
	leave()
end
table.insert(fails, 1, string.format("cutscenes in a fight: %d passed, %d failed", pass, #fails))
return table.concat(fails, "\n")
