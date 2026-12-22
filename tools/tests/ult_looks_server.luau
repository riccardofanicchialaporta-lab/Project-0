-- datamodel: Server (during a playtest, one player; UseTestStore = true). Finish plan part 6: fires every ultimate
-- (or the ids in LIST) at the straw dummy, about 3.4 s each, and the 16 pet moves when MOVES = true.
-- Run ult_looks_client.luau first: it notes what arrived and compares the drawn times with the hits.
local LIST, MOVES = nil, false
local Players = game:GetService("Players")
local hook = game:GetService("ServerStorage"):WaitForChild("GameplayTestHook", 20)
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local C = Config.Combat
local p = Players:GetPlayers()[1]
if hook:Invoke("Persistent") then return "STOPPED: real save" end
local yard = workspace:WaitForChild("CombatTestYard", 20)
local info = hook:Invoke("CombatYard", p)
local stand = yard.Dummy_Stand
local home = stand.Root.Position
local look = (stand.Root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
local function place(dist)
	local pos = Vector3.new(home.X, info.door.Y, home.Z) + look * dist
	p.Character:PivotTo(CFrame.lookAt(pos, pos - look))
end
local function set(k, v) return hook:Invoke("CombatSet", p, k, v) end
local rows, seen = {}, {}
for id, pet in pairs(C.pets) do
	local key = if MOVES then pet.move else pet.ultimate
	if not seen[key] and (not LIST or table.find(LIST, key)) then
		seen[key] = true
		table.insert(rows, { pet = id, key = key })
	end
end
table.sort(rows, function(a, b) return a.key < b.key end)
task.spawn(function()
	for _, r in ipairs(rows) do
		set("pet", r.pet)
		set("health", 100)
		place(9)
		task.wait(0.5)
		set("cooldowns", true)
		workspace:SetAttribute("UltTest", r.key)
		if MOVES then
			hook:Invoke("CombatAct", p, "petMove", -look)
			task.wait(2.2)
		else
			set("bond", 1)
			hook:Invoke("CombatAct", p, "moonbond", -look)
			task.wait(0.35)
			hook:Invoke("CombatAct", p, "moonbond", -look)
			task.wait(2.9)
		end
	end
	workspace:SetAttribute("UltTest", "done")
end)
return #rows .. " started"
