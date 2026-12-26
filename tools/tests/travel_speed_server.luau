-- datamodel: Server (during a playtest, one player). D-097: walk speed by zone and the teleport
-- buttons. Teleports go through the hook's "Travel": the same path as the Travel remote.
-- Checks: 32 in the safe hub, 16 outside, each teleport lands in the right place, the wait
-- between teleports, refusals (bad name, carrying, fight), no movement put-back after a teleport.
-- NOT covered: the thief speed, 30% slower (stage15_duel_2p_server.luau).
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local hook = ServerStorage.GameplayTestHook
local moveHook = ServerStorage:FindFirstChild("MovementTestHook")
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local p = Players:GetPlayers()[1]
hook:Invoke("Shop", p, "Teleport", true) -- D-148: with the Teleport Pass (without it: paid_shield_teleport)
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
end
local function root() return p.Character and p.Character:FindFirstChild("HumanoidRootPart") end
local function hum() return p.Character and p.Character:FindFirstChildOfClass("Humanoid") end
local function settle() task.wait(1.2) return hum().WalkSpeed end
local function go(where)
	hook:Invoke("TravelReset", p)
	return hook:Invoke("Travel", p, where)
end
local function putBacks() return moveHook and moveHook:Invoke(p) and moveHook:Invoke(p).putBacks or 0 end
local M = Config.Movement
hook:Invoke("CombatSet", p, "foughtAgo", 999)

-- speeds by zone
local r = go("spawn")
check("teleport to spawn works", r and r.ok, r and r.message)
check("spawn is in the plaza", (root().Position * Vector3.new(1, 0, 1)).Magnitude < 75, root().Position)
check("safe hub speed is " .. M.safeWalkSpeed, settle() == M.safeWalkSpeed, hum().WalkSpeed)
local before = putBacks()
r = go("farm")
check("teleport to farm works", r and r.ok, r and r.message)
local plotPos
for _, lot in ipairs(workspace:GetDescendants()) do
	if lot.Name == "Starter_60x60" and lot:IsA("BasePart") and (lot.Position - root().Position).Magnitude < 40 then
		plotPos = lot.Position
	end
end
check("farm spot is beside a starter field", plotPos ~= nil, root().Position)
check("outside speed is " .. M.walkSpeed, settle() == M.walkSpeed, hum().WalkSpeed)
r = go("market")
check("teleport to market works", r and r.ok, r and r.message)
local nearCounter = false
for _, name in ipairs({ "SellingMarket_West" }) do -- the one Sell stall (user, 2026-12-24)
	local c = workspace.NightgardenMap.MarketSquare[name].ServicePoint_Reserved -- D-129: the new map has the pad, no counter part
	if (c.Position - root().Position).Magnitude < 12 then
		nearCounter = true
	end
end
check("market spot is at a counter", nearCounter, root().Position)
r = go("arena")
check("teleport to the Arena works", r and r.ok, r and r.message)
check("it lands on the way to the gate", (root().Position - workspace.NightgardenMap.ArenaDistrict.ArrivalSpot.Position).Magnitude < 8, root().Position)
check("the Arena is safe: speed " .. M.safeWalkSpeed, settle() == M.safeWalkSpeed, hum().WalkSpeed)
r = go("market")
check("market is safe: speed " .. M.safeWalkSpeed, settle() == M.safeWalkSpeed, hum().WalkSpeed)
task.wait(1.5)
check("no movement put-back after teleports", putBacks() == before, putBacks() - before)

-- refusals
r = hook:Invoke("Travel", p, "farm")
check("second teleport waits", r and not r.ok and r.code == "cooldown", r and r.message)
r = go("moon")
check("unknown place refused", r and not r.ok and r.code == "bad_place")
p:SetAttribute("CarryingFrom", 1)
r = go("farm")
p:SetAttribute("CarryingFrom", nil)
check("carrying a stolen crop refused", r and not r.ok and r.code == "carrying", r and r.message)
hook:Invoke("CombatSet", p, "foughtAgo", 1)
r = go("farm")
check("refused right after a fight", r and not r.ok and r.code == "busy", r and r.message)
hook:Invoke("CombatSet", p, "foughtAgo", Config.Travel.fightSeconds + 1)
r = go("spawn")
check("allowed again after " .. Config.Travel.fightSeconds .. " s", r and r.ok, r and r.message)
hook:Invoke("TravelReset", p)

table.insert(out, 1, string.format("travel_speed: %d passed, %d failed", pass, fail))
return table.concat(out, "\n")
