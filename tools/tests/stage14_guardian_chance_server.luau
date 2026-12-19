-- datamodel: Server (during a playtest, one player). Stage 14: how often the Guardian wins alone against a thief who just walks out with a crop.
-- Start the playtest with ServerStorage.UseTestStore = true (it stops on a real save).
-- Wanted (the user, 2026-12-19): a very low chance. Level 1 about 1 in 10, Level 15 about 1 in 5.
local Players = game:GetService("Players")
local H = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local hook = game:GetService("ServerStorage"):WaitForChild("GameplayTestHook", 20)
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local G = Config.Steal.guardian
local p = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
if hook:Invoke("Persistent") then return "STOPPED: real save" end
local out = {}
local function inv(a, ...) return hook:Invoke(a, p, ...) end
local function waitFor(seconds, test) local t = os.clock() repeat if test() then return true end task.wait() until os.clock() - t > seconds return false end
local function data() return H:JSONDecode(inv("Data")) end
waitFor(15, function() local ok, d = pcall(data) return ok and d.pets and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and inv("CombatState") end)
local function root() return p.Character.HumanoidRootPart end
inv("TutorialSkip") inv("SetLevel", 10)
inv("TravelReset") inv("Travel", "farm") task.wait(0.5)
local field, best = nil, math.huge
for _, x in ipairs(workspace:GetDescendants()) do
	if x.Name == "Starter_60x60" and x:IsA("BasePart") then local d = (x.Position - root().Position).Magnitude if d < best then field, best = x, d end end
end
if best > 90 then return "not at the farm: " .. best end
local top = field.Position.Y + field.Size.Y / 2 + 3
local function run(x)
	inv("RaidReset") inv("StealReset") inv("CombatSet", "health", 110) inv("CombatSet", "foughtAgo", 60)
	p.Character:PivotTo(CFrame.new(field.Position.X + x, top, field.Position.Z)) task.wait(0.2)
	inv("Theft", "hold") task.wait(Config.Steal.holdSeconds)
	inv("CombatSet", "health", 110)
	if not inv("TheftCarry", 1) then return nil end
	local last, bites, hurt, t0 = 110, 0, 0, os.clock()
	local dropped = false
	while os.clock() - t0 < 16 do
		local dt = RunService.Heartbeat:Wait()
		local s = inv("CombatState")
		if s.health < last - 0.5 then bites += 1 hurt += last - s.health end
		last = s.health
		if not inv("IsCarrying") then dropped = true break end
		if not s.helpless then p.Character:PivotTo(p.Character:GetPivot() + Vector3.new(0, 0, -p.Character.Humanoid.WalkSpeed * dt)) end
		if ((root().Position - field.Position) * Vector3.new(1, 0, 1)).Magnitude > G.leash + 3 then break end
	end
	return { bites = bites, hurt = hurt, dropped = dropped, t = os.clock() - t0 }
end
for _, setup in ipairs({ { "BarkBadger", 1, 10 }, { "HarborSeal", 15, 14 } }) do
	for id in pairs(data().pets.owned) do task.wait(0.22) inv("Unequip", id) end
	local id = inv("GivePet", setup[1]) inv("SetPetLevel", id, setup[2], setup[2] == 15 and 3 or 0)
	local per = G.snatchChance + G.snatchPerLevel * (setup[2] - 1)
	local n, wins, bites, hurt, secs, chance, list = 0, 0, 0, 0, 0, 0, {}
	for i = 1, setup[3] do
		local x = run(-20 + (i * 13) % 40)
		if x then n += 1 wins += x.dropped and 1 or 0 bites += x.bites hurt += x.hurt secs += x.t chance += 1 - (1 - per) ^ x.bites table.insert(list, string.format("%.0f%s", x.hurt, x.dropped and "*" or "")) end
	end
	table.insert(out, string.format("%s Level %d: %d walks, won %d, average %.1f bites, %.1f damage, %.1f s; by the numbers %.0f%%; damage each time %s (* = dropped)", setup[1], setup[2], n, wins, bites / n, hurt / n, secs / n, 100 * chance / n, table.concat(list, " ")))
end
inv("RaidReset") inv("StealReset")
return table.concat(out, "\n")
