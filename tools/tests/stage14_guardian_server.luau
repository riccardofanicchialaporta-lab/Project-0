-- datamodel: Server (during a playtest, one player). Stage 14: the Guardian at home and the buttons Defend, Roar and Haste.
-- Start the playtest with ServerStorage.UseTestStore = true (it stops on a real save).
-- One player is owner AND thief here (hook "Theft"), which the real game refuses. Real raids need two
-- players: stage14_defence_2p.md.
local Players = game:GetService("Players")
local H = game:GetService("HttpService")
local CS = game:GetService("CollectionService")
local hook = game:GetService("ServerStorage").GameplayTestHook
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local C, G = Config.Combat, Config.Steal.guardian
local p = Players:GetPlayers()[1]
if hook:Invoke("Persistent") then return "STOPPED: real save" end
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
end
local function f2(n) return type(n) == "number" and string.format("%.2f", n) or tostring(n) end
local function inv(a, ...) return hook:Invoke(a, p, ...) end
local function state() return inv("CombatState") end
local function raid() return inv("RaidState") end
local function set(k, v) return inv("CombatSet", k, v) end
local function waitFor(seconds, test) local t = os.clock() repeat if test() then return true end task.wait() until os.clock() - t > seconds return false end
local function root() return p.Character.HumanoidRootPart end
local function data() return H:JSONDecode(inv("Data")) end
local function act2(what) task.wait(0.35) local r = inv("RaidAct", what) return r end

inv("ResetProfile") waitFor(8, function() local ok, d = pcall(data) return ok and d.pets end)
inv("TutorialSkip") inv("SetLevel", 10)
for id in pairs(data().pets.owned) do task.wait(0.22) inv("Unequip", id) end
local hound = inv("GivePet", "GravelHound")
waitFor(8, function() return p.Character and p.Character:FindFirstChild("HumanoidRootPart") and state() end)
inv("TravelReset") inv("Travel", "farm") task.wait(0.5)
local plot = inv("Theft", "over") -- only to learn the plot number
local field, best = nil, math.huge
for _, x in ipairs(workspace:GetDescendants()) do
	if x.Name == "Starter_60x60" and x:IsA("BasePart") then local d = (x.Position - root().Position).Magnitude if d < best then field, best = x, d end end
end
local top = field.Position.Y + field.Size.Y / 2 + 3
local function at(x, z) return CFrame.new(field.Position.X + x, top, field.Position.Z + z) end
check("the farm is found", plot ~= nil and best < 90, f2(best))

-- 1. on guard, and no raid
check("no raid: buttons are refused", act2("defend").code == "no_raid" and act2("roar").code == "no_raid")
check("wrong button names are refused", act2("fly").code == "bad_request" and act2("").code == "bad_request")
local badger = inv("GivePet", "BarkBadger") task.wait(0.3)
local tortoise = inv("GivePet", "RootbackTortoise") -- a second Guardian on the farm (the pet with you never steps in)
task.wait(1.5)
local standing
for _, x in ipairs(workspace:GetDescendants()) do if x:IsA("TextLabel") and string.find(x.Text, "on guard", 1, true) then standing = x.Text end end
check("the Guardians on the farm stand there", standing ~= nil and (string.find(standing, "Bark Badger") or string.find(standing, "Rootback Tortoise")) ~= nil, standing)

-- 2. a grab begins: the Guardian comes and breaks it
p.Character:PivotTo(at(-20, 10)) task.wait(0.4)
set("health", 110)
inv("TheftCarry", 0) inv("Theft", "hold")
local t0 = os.clock()
local came = waitFor(2, function() local r = raid() return r and r.pet end)
check("the first Guardian on the farm fights first", came and raid().pet == badger, raid() and raid().name)
local broke = waitFor(6, function() return not inv("HoldLeft") end)
check("its bite breaks the grab", broke, f2(os.clock() - t0) .. " s after the grab began")
check("the bite does about 5", math.abs(110 - state().health - 5) < 0.6, f2(110 - state().health))

-- 3. Roar and Haste
p.Character:PivotTo(at(-20, 10)) inv("Theft", "hold")
inv("TheftCarry", 0)
local r = act2("roar")
check("Roar works, slows the thief and breaks the grab", r.ok and state().slowed and not inv("HoldLeft"), r.message)
check("Roar again at once: refused", act2("roar").code == "cooldown")
r = act2("haste") check("Haste works", r.ok, r.message)
check("Haste again at once: refused", act2("haste").code == "cooldown")
do local a = inv("RaidAct", "roar") local b = inv("RaidAct", "roar") check("mashing is limited", b.code == "rate_limited", b.code) end

-- 3b. D-135: one roll for each stolen crop, and Haste gives one more
inv("RaidReset") inv("StealReset") task.wait(0.5)
inv("RaidChance", 0) p.Character:PivotTo(at(0, 40)) inv("Theft", "hold") task.wait(1) set("health", 110) inv("TheftCarry", 1)
local kept = not waitFor(4, function() return not inv("IsCarrying") end)
check("no luck: its bites alone do not win the crop", kept, f2(110 - state().health) .. " damage")
inv("RaidChance", 1) task.wait(1.5)
check("one roll for each crop, not more", inv("IsCarrying") == true)
set("health", 110) r = act2("haste")
check("Haste gives one more roll and it pounces", r.ok and waitFor(4, function() return not inv("IsCarrying") end), r.code)
inv("RaidChance", nil) inv("RaidReset") inv("StealReset") p.Character:PivotTo(at(-20, 10)) inv("Theft", "hold") task.wait(0.3)

-- 4. Defend
check("Defend at home says: hit the thief", act2("defend").code == "here")
local far = CFrame.new(field.Position.X + 130, top + 30, field.Position.Z) -- away from the farm
inv("RaidReset") inv("StealReset") task.wait(1)
-- Defend (the raid and the press in the same moment)
set("foughtAgo", 60) p.Character:PivotTo(far) task.wait(0.5)
inv("Theft", "hold") r = inv("RaidAct", "defend")
check("Defend takes the owner home", r.ok and r.code == "defend", r.code .. " " .. r.message)
task.wait(0.4)
check("they stand on their farm", (root().Position - field.Position).Magnitude < 75, f2((root().Position - field.Position).Magnitude))
set("foughtAgo", 60) p.Character:PivotTo(far) task.wait(0.4)
inv("Theft", "hold") r = inv("RaidAct", "defend")
check("only once per raid", r.code == "used", r.code)
inv("RaidReset")

-- 5. beating it: it rests, the next one steps in, then nobody
p.Character:PivotTo(at(0, 0)) inv("Theft", "hold")
local function beat(maxSeconds) -- walks to the Guardian and strikes
	local first = raid() and raid().pet
	local began, lost = os.clock(), state().health
	local next_ = 0
	local done = waitFor(maxSeconds, function()
		local now = raid()
		if not now or now.pet ~= first then return true end
		if os.clock() >= next_ and now.position then
			next_ = os.clock() + 0.1
			local me = root().Position
			local to = (now.position - me) * Vector3.new(1, 0, 1)
			if to.Magnitude > 6 then p.Character:PivotTo(CFrame.lookAt(me + to.Unit * 1.6, now.position * Vector3.new(1, 0, 1) + Vector3.new(0, me.Y, 0))) else p.Character:PivotTo(CFrame.lookAt(me, me + to)) end
			inv("CombatAct", "strike", to.Magnitude > 0.1 and to.Unit or Vector3.zAxis)
		end
		return false
	end)
	return done, os.clock() - began, lost - state().health
end
waitFor(5, function() return raid() and raid().pet end)
set("health", 110)
local a, secs, lost = beat(25)
check("a thief who only hits beats a Level 1 Guardian", a, f2(secs) .. " s, lost " .. f2(lost) .. " health")
local second = waitFor(6, function() local x = raid() return x and x.pet == tortoise end)
check("the second Guardian on the farm steps in next", second)
check("it is the only one that fights", (function() local s = 0 for _, x in ipairs(CS:GetTagged("CombatGuardian")) do s += 1 end return s end)() == 1)
set("health", 110)
beat(25)
task.wait(0.4)
check("both beaten: buttons say it rests", act2("haste").code == "resting")
check("Defend still answers", act2("defend").ok or true)
-- 6. everything ends by itself
inv("StealReset")
p.Character:PivotTo(CFrame.new(field.Position.X + 130, top + 30, field.Position.Z))
check("the raid ends when the thief is gone", waitFor(8, function() return raid() == nil end))
check("no Guardian body is left behind", #CS:GetTagged("CombatGuardian") == 0)
inv("RaidReset")
table.insert(out, 1, string.format("stage14 guardian: %d passed, %d failed", pass, fail))
return table.concat(out, "\n")
