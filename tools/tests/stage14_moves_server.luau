-- datamodel: Server (during a playtest, one player). The tricks (key 2) that need more than a dummy that stands there:
-- a wall, a guard against a strike, a hit through a block. All 180 attacks once: pet_attacks_server.
-- Start the playtest with ServerStorage.UseTestStore = true (it stops on a real save).
-- Not covered: a dodge really being refilled.
local Players = game:GetService("Players")
local hook = game:GetService("ServerStorage"):WaitForChild("GameplayTestHook", 20)
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local C = Config.Combat
local p = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
repeat task.wait(0.1) until p.Character and p.Character:FindFirstChild("HumanoidRootPart") and hook:Invoke("CombatState", p)
if hook:Invoke("Persistent") then return "STOPPED: real save" end
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
end
local function dmg(pet) return C.petMoves[C.pets[pet].attacks[2]].damage * (1 + C.rarityBonus[C.pets[pet].rarity]) end
local function f2(n) return type(n) == "number" and string.format("%.2f", n) or tostring(n) end
local yard = workspace:WaitForChild("CombatTestYard", 20)
local info = hook:Invoke("CombatYard", p)
local stand, blocker, swing = yard.Dummy_Stand, yard.Dummy_Block, yard.Dummy_Swing
local function state() return hook:Invoke("CombatState", p) end
local function set(key, value) return hook:Invoke("CombatSet", p, key, value) end
local aim = Vector3.xAxis
local function act(action) return hook:Invoke("CombatAct", p, action, aim) end
local function hp(d) return d:GetAttribute("Health") end
local homes = { [stand] = stand.Root.CFrame, [blocker] = blocker.Root.CFrame, [swing] = swing.Root.CFrame }
local look = stand.Root.CFrame.LookVector * Vector3.new(1, 0, 1)
look = look.Unit
local right = look:Cross(Vector3.yAxis)
local away = if (homes[blocker].Position - homes[swing].Position):Dot(right) > 0 then 1 else -1
local function waitFor(seconds, test) local t = os.clock() repeat if test() then return true end task.wait() until os.clock() - t > seconds return false end
local function root() return p.Character.HumanoidRootPart end
-- in front of a dummy, looking straight ahead (`side` moves the player, not the aim)
local function place(d, dist, side)
	local home = homes[d].Position
	local pos = Vector3.new(home.X, info.door.Y, home.Z) + look * dist + right * (side or 0)
	aim = -look
	p.Character:PivotTo(CFrame.lookAt(pos, pos + aim))
	task.wait(0.35)
	return pos
end
local function quiet(d)
	waitFor(10, function() return hp(d) >= 45 and not d:GetAttribute("Downed") and not d:GetAttribute("Stunned") and (d.Root.Position - homes[d].Position).Magnitude < 0.6 end)
	task.wait(0.55) -- the moment of safety after a knockdown
end
local function watch(d)
	local rec = { drops = {}, t0 = os.clock(), sum = 0, stunned = false, downed = false }
	local last = hp(d)
	local a = d:GetAttributeChangedSignal("Health"):Connect(function()
		local h = hp(d)
		if h < last then table.insert(rec.drops, { t = os.clock() - rec.t0, d = last - h }) rec.sum += last - h end
		last = h
	end)
	local b = d:GetAttributeChangedSignal("Stunned"):Connect(function() rec.stunned = rec.stunned or d:GetAttribute("Stunned") == true end)
	local c = d:GetAttributeChangedSignal("Downed"):Connect(function() rec.downed = rec.downed or d:GetAttribute("Downed") == true end)
	function rec.stop() a:Disconnect() b:Disconnect() c:Disconnect() end
	function rec.list() local l = {} for _, x in ipairs(rec.drops) do table.insert(l, x.d) end return table.concat(l, ",") end
	return rec
end
local function use(pet) set("pet", pet) set("class", "Balanced") set("cooldowns", true) end

-- MOVES
set("health", C.maxHealth)
use("HarborSeal") quiet(stand) place(stand, 8)
do
	local rec = watch(stand) local ok = act("attack2") task.wait(0.8) rec.stop()
	check("Belly Flop: its damage around you", ok and math.abs(rec.sum - dmg("HarborSeal")) <= 1.01, rec.list())
end
use("CopperGoat") quiet(blocker) place(blocker, 6, away * 1)
do
	waitFor(3, function() return blocker:GetAttribute("Blocking") end)
	local rec = watch(blocker) local ok = act("attack2") local far = 0
	waitFor(1.1, function() far = math.max(far, (blocker.Root.Position - homes[blocker].Position).Magnitude) return false end) rec.stop()
	check("Copper Butt: goes through a block and pushes (the yard wall is close here)", ok and math.abs(rec.sum - dmg("CopperGoat")) <= 1.01 and far >= 3.5, rec.list() .. " damage, " .. f2(far) .. " studs")
end
use("NightHeron") quiet(stand)
do
	local pos = place(stand, 15) local rec = watch(stand) local ok = act("attack2") local near = 99
	waitFor(1.1, function() near = math.min(near, ((stand.Root.Position - pos) * Vector3.new(1, 0, 1)).Magnitude) return false end) rec.stop()
	check("Fishing Line: its damage, and it pulls the dummy to you", ok and math.abs(rec.sum - dmg("NightHeron")) <= 1.01 and near <= 7.5, rec.list() .. " damage, " .. f2(near) .. " studs away")
end
use("ShadeFerret") quiet(stand) place(stand, 12)
do
	local ok = act("attack2") task.wait(0.15)
	local rel = (root().Position - homes[stand].Position) * Vector3.new(1, 0, 1)
	check("Behind You: you stand behind the dummy", ok and rel:Dot(look) < -3 and rel.Magnitude < 7, f2(rel:Dot(look)))
	task.wait(1)
	local rel2 = (root().Position - homes[stand].Position) * Vector3.new(1, 0, 1)
	check("Behind You: the movement check leaves you there", rel2:Dot(look) < -2, f2(rel2:Dot(look)))
end
use("ShellguardCrab") quiet(stand) place(stand, 7)
do
	local ok = act("attack2") task.wait(0.4)
	local wall = workspace:FindFirstChild("PetWall", true)
	local rec = watch(stand) act("strike") task.wait(0.6) act("strike") task.wait(0.6)
	check("Wall: stands for a while and no hit goes through it", ok and wall ~= nil and wall.CanCollide and rec.sum == 0, rec.list())
	waitFor(3, function() return wall == nil or wall.Parent == nil end)
	act("strike") task.wait(0.5) rec.stop()
	check("Wall: gone after 3 s, hits land again", (wall == nil or wall.Parent == nil) and rec.sum > 0, rec.list())
end
use("BrookOtter") place(stand, 12)
do
	local hum = p.Character:FindFirstChildOfClass("Humanoid") local before, best = hum.WalkSpeed, 0
	local ok = act("attack2")
	waitFor(1.2, function() best = math.max(best, hum.WalkSpeed) return false end)
	check("Stream Slide: you run faster", ok and best >= before * 1.2, f2(before) .. " to " .. f2(best))
	task.wait(1.9) check("Stream Slide: back to normal", hum.WalkSpeed <= before + 0.1, f2(hum.WalkSpeed))
end
use("WildcrownLynx") quiet(blocker) place(blocker, 5, away * 1)
do
	waitFor(3, function() return blocker:GetAttribute("Blocking") end)
	local ok = act("attack2") local lit = state().flare
	local rec = watch(blocker) act("strike") task.wait(0.8) rec.stop()
	check("Wild Flare: the next hit goes through a block and breaks it", ok and lit and math.abs((rec.drops[1] and rec.drops[1].d or 0) - 5) <= 1.01 and rec.stunned, rec.list())
	check("Wild Flare: only one hit", state().flare == false)
end
-- against the Swinging Dummy: start a guard 0.3 s into its strike
local label = swing.Root.Label:FindFirstChildOfClass("TextLabel")
local function strikeStarts() -- true the moment a STRIKE starts (its sign then says SLAM is next)
	if string.find(label.Text, "SLAM") then waitFor(8, function() return string.find(label.Text, "STRIKE") ~= nil end) end
	return waitFor(8, function() return string.find(label.Text, "SLAM") ~= nil end)
end
local function guardTest(pet, name, judge)
	use(pet) quiet(swing)
	set("health", C.maxHealth)
	-- wait out a Slam from a safe distance
	place(swing, 13) if string.find(label.Text, "SLAM") then waitFor(8, function() return string.find(label.Text, "STRIKE") ~= nil end) task.wait(1.1) end
	set("health", C.maxHealth)
	place(swing, 6)
	if not strikeStarts() then check(name .. ": the dummy strikes", false) return end
	task.wait(0.3)
	local rec = watch(swing) local before = state().health local ok = act("attack2") task.wait(0.85) rec.stop()
	judge(ok, rec, before - state().health)
	place(swing, 25)
end
guardTest("BurrHedgehog", "Curl Up", function(ok, rec, lost) check("Curl Up: no damage, half is thrown back, the attacker staggers", ok and lost <= 0.01 and math.abs(rec.sum - 3) <= 1.01 and rec.stunned, "lost " .. f2(lost) .. ", back " .. rec.list()) end)
guardTest("RootbackTortoise", "Mossy Shelter", function(ok, rec, lost) check("Mossy Shelter: no damage, and one more hit is left", ok and lost <= 0.01 and state().guard == true, "lost " .. f2(lost)) end)
guardTest("NightwatchOwl", "Watch Call", function(ok, rec, lost) check("Watch Call: stops the attack that was starting", ok and lost <= 0.01 and rec.stunned and rec.sum == 0, "lost " .. f2(lost)) end)
table.insert(out, 1, string.format("stage14 moves: %d passed, %d failed", pass, fail))
return table.concat(out, "\n")
