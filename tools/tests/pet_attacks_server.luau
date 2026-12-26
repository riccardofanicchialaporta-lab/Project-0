-- datamodel: Server (during a playtest, one player, UseTestStore on). Every one of the 180 pet attacks, once.
-- About 7 minutes: run it with task.spawn, read _G.OUT. _G.ATK = { from = 1, to = 60 } picks a part of the
-- pets (alphabetical), _G.ATK_KIND one kind. First the table itself (budget, names, words), then each attack
-- on the training dummies: it must do its damage and its effect, and nothing else may break.
local Players = game:GetService("Players")
local hook = game:GetService("ServerStorage"):WaitForChild("GameplayTestHook", 20)
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local A = require(game:GetService("ReplicatedStorage").Shared.Gameplay.PetAttacks)
local C = Config.Combat
local p = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
repeat task.wait(0.1) until p.Character and p.Character:FindFirstChild("HumanoidRootPart") and hook:Invoke("CombatState", p)
if hook:Invoke("Persistent") then _G.OUT = "STOPPED: real save" return _G.OUT end
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 table.insert(out, "FAIL " .. name .. (info ~= nil and (": " .. tostring(info)) or "")) end
end
local function f1(n) return string.format("%.1f", n) end

-- 1. the table
local names, trios, low, high = {}, {}, { 99, 99, 99 }, { 0, 0, 0 }
for _, s in ipairs(A.names) do
	local kinds = {}
	for slot = 1, 3 do
		local a = A.list[A.of[s][slot]]
		check(a.id .. " name is its own", names[a.name] == nil, a.name)
		names[a.name] = true
		check(a.id .. " at most 8 words", select(2, a.says:gsub("%S+", "")) <= 8, a.says)
		check(a.id .. " cooldown", a.cooldown == ({ 4, 7.5, 11.5 })[slot])
		low[slot], high[slot] = math.min(low[slot], a.budget), math.max(high[slot], a.budget)
		check(a.id .. " budget", math.abs(a.budget - A.BUDGET[slot]) <= ({ 0.6, 2.1, 0.7 })[slot], f1(a.budget))
		check(a.id .. " damage under the limit", a.damage <= 17.5, a.damage)
		check(a.id .. " can be seen coming", a.damage < 6 or a.windup >= 0.4, a.windup)
		table.insert(kinds, a.kind)
	end
	local key = table.concat(kinds, "+")
	check(s .. " has its own three", C.pets[s] ~= nil and #C.pets[s].attacks == 3)
	trios[key] = (trios[key] or 0) + 1
end
check("60 pets", #A.names == 60 and #C.allPets == 60, #A.names .. " and " .. #C.allPets)
table.insert(out, string.format("budget: key 1 %.1f to %.1f, key 2 %.1f to %.1f, key 3 %.1f to %.1f", low[1], high[1], low[2], high[2], low[3], high[3]))
local same = {} for key, n in pairs(trios) do if n > 1 then table.insert(same, key .. " x" .. n) end end
table.insert(out, "same three kinds (other numbers and looks): " .. (if #same == 0 then "none" else table.concat(same, ", ")))

-- 2. each attack
local yard = workspace:WaitForChild("CombatTestYard", 20)
local info = hook:Invoke("CombatYard", p)
local stand = yard.Dummy_Stand
local home = stand.Root.Position
local look = (stand.Root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
local function state() return hook:Invoke("CombatState", p) end
local function set(key, value) return hook:Invoke("CombatSet", p, key, value) end
local fx, ended = {}, {}
local range = _G.ATK or { from = 1, to = 60 }
local tried = 0
for i, s in ipairs(A.names) do
	if i < range.from or i > range.to then continue end
	set("pet", s) set("class", "Fast")
	for slot = 1, 3 do
		local a = A.list[A.of[s][slot]]
		if _G.ATK_KIND and a.kind ~= _G.ATK_KIND then continue end
		tried += 1
		local dist = if a.kind == "cloud" or a.kind == "trap" then a.distance else math.clamp(a.reach * 0.6, 4, 12)
		local pos = Vector3.new(home.X, info.door.Y, home.Z) + look * dist
		p.Character:PivotTo(CFrame.lookAt(pos, pos - look))
		set("health", 110) set("bond", 0) set("cooldowns", true)
		task.wait(0.15)
		set("dummies", true)
		local sum, stunned, downed, far, near, slowed, hits = 0, false, false, 0, 99, false, 0
		local last = stand:GetAttribute("Health")
		local c1 = stand:GetAttributeChangedSignal("Health"):Connect(function()
			local h = stand:GetAttribute("Health")
			if h < last then sum += last - h hits += 1 end
			last = h
		end)
		local ok = hook:Invoke("CombatAct", p, "attack" .. slot, -look)
		local cooling = state().attackReadyAt[slot] - workspace:GetServerTimeNow()
		local again = hook:Invoke("CombatAct", p, "attack" .. slot, -look)
		local during = state()
		local total = a.windup + 0.55 + (a.beats - 1) * (a.gap or 0)
		if a.kind == "orbit" or a.kind == "cloud" then total += a.seconds
		elseif a.kind == "upheaval" then total += a.seconds
		elseif a.kind == "charge" or a.kind == "line" or a.kind == "ring" then total += a.beats * dist * 2 / a.speed + (if a.beats > 1 then a.beats * a.distance / a.speed else 0)
		elseif a.kind == "spit" then total += dist / a.speed
		elseif a.kind == "hold" and a.push then total += a.hold
		elseif a.kind == "ambush" then total += 0.1 end
		local t0 = os.clock()
		while os.clock() - t0 < total do
			local r = stand.Root.Position
			far = math.max(far, ((r - home) * Vector3.new(1, 0, 1)).Magnitude)
			near = math.min(near, ((r - pos) * Vector3.new(1, 0, 1)).Magnitude)
			stunned = stunned or stand:GetAttribute("Stunned") == true
			downed = downed or stand:GetAttribute("Downed") == true
			slowed = slowed or (hook:Invoke("CombatState", stand) or {}).slowed == true
			task.wait()
		end
		c1:Disconnect()
		local now = state()
		local why = {}
		if not ok then table.insert(why, "did not start") end
		if again then table.insert(why, "started twice") end
		if math.abs(cooling - a.cooldown) > 0.3 then table.insert(why, "cooldown " .. f1(cooling)) end
		if a.damage > 0 then
			local want = a.damage * (1 + C.rarityBonus[C.pets[s].rarity])
			if math.abs(sum - want) > math.max(1.01, want * 0.06) then table.insert(why, "damage " .. f1(sum) .. " not " .. f1(want) .. " in " .. hits .. " hits") end
			if now.bond <= 0 then table.insert(why, "no charge") end
		elseif sum > 0 then table.insert(why, "damage " .. f1(sum) .. " not 0") end
		if a.down and not downed then table.insert(why, "nobody fell") end
		if (a.hold or 0) > 0 and not stunned then table.insert(why, "holds nobody") end
		if a.slow and not slowed then table.insert(why, "slows nobody") end
		if a.push and a.push >= 6 and far < math.min(a.push * 0.5, 3) then table.insert(why, "pushed " .. f1(far)) end
		local k = a.kind
		if k == "pull" and dist > a.to + 2 and near > a.to + 2.5 then table.insert(why, "pulled to " .. f1(near)) end
		if k == "guard" and not during.guard then table.insert(why, "no guard") end
		if k == "buff" and not during.flare then table.insert(why, "no flare") end
		if k == "barrier" then
			local wall = workspace:FindFirstChild("PetWall", true)
			if not wall then table.insert(why, "no wall") else wall:Destroy() end
		end
		local me = p.Character.HumanoidRootPart.Position
		local moved = ((me - pos) * Vector3.new(1, 0, 1))
		if (k == "slip" or k == "ambush") and moved:Dot(-look) < dist then table.insert(why, "not behind: " .. f1(moved:Dot(-look))) end
		if k == "retreat" and moved:Dot(look) < 3 then table.insert(why, "moved back " .. f1(moved:Dot(look))) end
		check(string.format("%s %s (%s)", s, a.name, k), #why == 0, table.concat(why, ", "))
		_G.OUT = string.format("running: %d tried, %d failed\n%s", tried, fail, table.concat(out, "\n"))
	end
end
table.insert(out, 1, string.format("pet attacks: %d passed, %d failed, %d attacks used", pass, fail, tried))
_G.OUT = "DONE " .. table.concat(out, "\n")
return _G.OUT
