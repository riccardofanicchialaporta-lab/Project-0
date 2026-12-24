-- datamodel: Server (during a playtest, one player). Stage 14, D-135: how often the Guardian wins alone against a
-- thief who just leaves with a crop, walking and running. Start with ServerStorage.UseTestStore = true.
-- Wanted (the user, 2026-12-23): pet Level 1 about 5 to 7%, Level 15 about 25 to 30%.
-- _G.CHANCE (optional): runs, beds, hold, gaits, pets = {{species, level}}, chance = 1 makes it pounce every time.
-- Long runs: start it with task.spawn and read _G.OUT ("END" is the last line), about 5 s for each chase.
_G.OUT = {}
local want, out = _G.CHANCE or { runs = 6, chance = 1, pets = { { "BarkBadger", 1 } } }, _G.OUT
local Players = game:GetService("Players")
local H = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local hook = game:GetService("ServerStorage"):WaitForChild("GameplayTestHook", 20)
local Shared = game:GetService("ReplicatedStorage").Shared.Gameplay
local Config = require(Shared.Config)
local FarmLand = require(Shared.FarmLand)
local G = Config.Steal.guardian
local RUNS, BEDS = want.runs or 24, want.beds or 6
local p = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
if hook:Invoke("Persistent") then return "STOPPED: real save" end
local function inv(a, ...) return hook:Invoke(a, p, ...) end
local function waitFor(seconds, test) local t = os.clock() repeat if test() then return true end task.wait() until os.clock() - t > seconds return false end
local function data() return H:JSONDecode(inv("Data")) end
waitFor(15, function() local ok, d = pcall(data) return ok and d.pets and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and inv("CombatState") end)
local function root() return p.Character.HumanoidRootPart end
inv("RaidChance", want.chance)
inv("TutorialSkip") inv("SetLevel", 10)
inv("TravelReset") inv("Travel", "farm") task.wait(0.5)
local field, best = nil, math.huge
for _, x in ipairs(workspace:GetDescendants()) do
	if x.Name == "Starter_60x60" and x:IsA("BasePart") then local d = (x.Position - root().Position).Magnitude if d < best then field, best = x, d end end
end
if best > 90 then return "not at the farm: " .. best end
local lot = field.Parent
while lot and FarmLand.Outside(lot, field.Position) ~= 0 do lot = lot.Parent end
local function chase(i, speed)
	inv("RaidReset") inv("StealReset") inv("CombatSet", "health", 110) inv("CombatSet", "foughtAgo", 60)
	local bed = (i - 1) % BEDS + 1 -- crops of every bed in turn; the way out is the gate
	local x, z = FarmLand.Spot((bed - 1) * FarmLand.perBed + 1 + (i * 5) % FarmLand.perBed)
	local out3 = field.CFrame.LookVector
	p.Character:PivotTo(field.CFrame * CFrame.new(x, field.Size.Y / 2 + 4, z)) task.wait(0.2)
	inv("Theft", "hold") task.wait(want.hold or Config.Steal.holdSeconds)
	inv("CombatSet", "health", 110)
	if not inv("TheftCarry", 1) then return nil end
	local last, bites, t0 = 110, 0, os.clock()
	local dropped = false
	while os.clock() - t0 < 20 do
		local dt = RunService.Heartbeat:Wait()
		local s = inv("CombatState")
		if s.health < last - 0.5 then bites += 1 end
		last = s.health
		if not inv("IsCarrying") then dropped = true break end
		if not s.helpless then p.Character:PivotTo(p.Character:GetPivot() + out3 * speed * dt) end
		if FarmLand.Outside(lot, root().Position) > G.leash then break end
	end
	return { bites = bites, dropped = dropped, t = os.clock() - t0 }
end
for _, setup in ipairs(want.pets) do
	local species, level = setup[1], setup[2]
	for id in pairs(data().pets.owned) do task.wait(0.22) inv("Unequip", id) end
	local id = inv("GivePet", species) inv("SetPetLevel", id, level, 0) task.wait(0.3) inv("Place", id, "farm")
	for _, gait in ipairs(want.gaits or { { "walk", 16.8 }, { "run", 25.2 } }) do
		local n, wins, bites, secs, list = 0, 0, 0, 0, {}
		for i = 1, RUNS do
			local x = chase(i, gait[2])
			if x then n += 1 wins += x.dropped and 1 or 0 bites += x.bites secs += x.t table.insert(list, x.bites .. (x.dropped and string.format("*%.1fs", x.t) or "")) end
		end
		table.insert(out, string.format("%s L%d %s: %d chases, won %d, %.2f bites, %.1f s; bites %s (* = won back, after)", species, level, gait[1], n, wins, bites / n, secs / n, table.concat(list, " ")))
	end
end
inv("RaidChance", nil) inv("RaidReset") inv("StealReset")
table.insert(out, "END")
return table.concat(out, "\n")
