-- datamodel: Server of a test with 2 real players. Start it from Edit (UseTestStore must be true):
--   task.spawn(function() game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "pvp") end)
-- then run this in the new Studio instance whose focused datamodel is Server (list_roblox_studios).
-- The combat timer (user, 2026-12-24; server Combat/HitTimer): a hit starts 15 s for both, a new hit starts them
-- again, a miss does nothing, border and teleports are closed, a thief gets home, a knockout or a duel ends it.
-- It runs in the background, about 80 s; read _G.pvpTimer.
local H = game:GetService("HttpService")
local Players = game:GetService("Players")
local hook = game:GetService("ServerStorage").GameplayTestHook
local Shared = game:GetService("ReplicatedStorage").Shared.Gameplay
local Config = require(Shared.Config)
local Land = require(Shared.FarmLand)
local list = Players:GetPlayers()
table.sort(list, function(x, y) return x.Name < y.Name end)
local a, b = list[1], list[2]
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
end
local function call(...) return hook:Invoke(...) end
local function data(p) return H:JSONDecode(call("Data", p)) end
local function root(p) return p.Character.HumanoidRootPart end
local function untilTrue(f, seconds)
	local t = os.clock()
	while os.clock() - t < seconds do
		local got = f()
		if got then return got end
		task.wait(0.05)
	end
	return f()
end
local function left(p) return call("CombatState", p).timerLeft end
local function hold(p) return call("CombatState", p).timerHold end
local function near(x, y, e) return math.abs(x - y) <= e end
local function code(r) return type(r) == "table" and tostring(r.ok) .. "/" .. tostring(r.code) or tostring(r) end
local zones = H:JSONDecode(Shared:GetAttribute("Zones"))
local inner = Config.Combat.zones.wildsInner
for _, r in ipairs(zones.wilds) do if r[3] > 0 then inner = r[3] end end -- the southern belt's inner border

-- an open place of the Wilds, 14 studs behind the border
local params = RaycastParams.new()
params.RespectCanCollide = true
local function clear(x)
	for dx = -10, 10, 5 do
		for z = inner - 26, inner + 24, 5 do
			local hit = workspace:Raycast(Vector3.new(x + dx, 40, z), Vector3.new(0, -60, 0), params)
			if not hit or hit.Position.Y > 1.4 then return false end
		end
	end
	return true
end
local X = 0
for x = -400, 400, 10 do if clear(x) then X = x break end end
local function at(p, x, z, lookZ)
	p.Character:PivotTo(CFrame.lookAt(Vector3.new(x, 4, z), Vector3.new(x, 4, lookZ or z + 5)))
end
local function strike(p, dir) call("CombatSet", p, "cooldowns") return call("CombatAct", p, "strike", dir) end
local function calm() -- both free, whole, standing apart in the Wilds
	untilTrue(function() return left(a) == 0 and left(b) == 0 end, 17)
	for _, p in ipairs(list) do call("CombatSet", p, "health", 110) end
end
local function hit(from, to) -- one real punch in the Wilds
	for _ = 1, 6 do
		local before = left(to)
		at(from, X, inner + 14) at(to, X, inner + 18, inner + 14)
		task.wait(0.35)
		strike(from, Vector3.zAxis)
		if untilTrue(function() return left(to) > before + 0.02 or left(to) > 14.7 end, 0.6) then return true end
		task.wait(0.4)
	end
	return false
end

local function main()
	for _, p in ipairs(list) do
		if call("ResetProfile", p) ~= true then error("STOPPED: real saving is on.") end
	end
	untilTrue(function() for _, p in ipairs(list) do if not call("Data", p) or not p:GetAttribute("CropPlotId") then return false end end return true end, 12)
	for _, p in ipairs(list) do
		call("TutorialSkip", p) call("SetLevel", p, 10) call("StealReset", p) call("CombatSet", p, "own", true)
		call("GiveSeeds", p, "Emberroot", 10)
	end
	task.wait(1)

	-- 1. a miss does nothing
	at(a, X, inner + 14) at(b, X, inner + 54)
	task.wait(0.5)
	for _ = 1, 3 do strike(a, Vector3.zAxis) task.wait(0.4) end
	check("a miss starts no timer", left(a) == 0 and left(b) == 0 and a:GetAttribute("CombatUntil") == nil and b:GetAttribute("CombatUntil") == nil)
	check("the symbol's zone is on in the Wilds", untilTrue(function() return a:GetAttribute("CombatZone") == "wilds" end, 1))

	-- 2. a hit starts it for both, a new one starts it again, a miss does not
	check("a hit lands", hit(a, b))
	check("15 seconds for both", near(left(a), 15, 1) and near(left(b), 15, 1), string.format("%.1f %.1f", left(a), left(b)))
	check("both are held in the Wilds", hold(a) == "wilds" and hold(b) == "wilds" and a:GetAttribute("CombatHold") == "wilds")
	check("the screens know when it ends", near(b:GetAttribute("CombatUntil") - workspace:GetServerTimeNow(), left(b), 0.3))
	at(b, X, inner + 54)
	task.wait(3)
	local ua, ub = a:GetAttribute("CombatUntil"), b:GetAttribute("CombatUntil")
	at(a, X, inner + 14)
	for _ = 1, 3 do strike(a, Vector3.zAxis) task.wait(0.4) end
	check("a miss does not start it again", a:GetAttribute("CombatUntil") == ua and b:GetAttribute("CombatUntil") == ub, string.format("%.1f left", left(a)))
	check("the other one hits back: 15 again for both", hit(b, a) and near(left(a), 15, 1) and near(left(b), 15, 1) and a:GetAttribute("CombatUntil") > ua and b:GetAttribute("CombatUntil") > ub, string.format("%.1f %.1f", left(a), left(b)))

	-- 3. no way out
	for _, where in ipairs({ "farm", "spawn", "arena" }) do
		call("TravelReset", a)
		local r = call("Travel", a, where)
		check("no teleport: " .. where, r.ok == false and r.code == "busy", r.message)
	end
	local health = call("CombatState", b).health
	at(b, X, inner + 8, inner)
	task.wait(0.4)
	local minZ, ys, lastZ, jump = math.huge, {}, nil, 0
	local t0 = os.clock()
	while os.clock() - t0 < 3 do -- walks at the border
		b.Character.Humanoid:MoveTo(Vector3.new(X, 3, inner - 60))
		local p = root(b).Position
		minZ = math.min(minZ, p.Z)
		table.insert(ys, p.Y)
		if lastZ and os.clock() - t0 > 1.5 then jump = math.max(jump, math.abs(p.Z - lastZ)) end
		lastZ = p.Z
		task.wait()
	end
	b.Character.Humanoid:MoveTo(root(b).Position)
	table.sort(ys)
	check("walking stops at the border", minZ >= inner - 1.1 and root(b).Position.Z < inner + 4, string.format("nearest %.2f, border %.0f", minZ, inner))
	check("no bouncing there", jump < 0.6 and ys[#ys] - ys[1] < 0.8, string.format("steps %.2f, up and down %.2f", jump, ys[#ys] - ys[1]))
	check("no damage from it", call("CombatState", b).health >= health - 0.01)
	at(b, X, inner - 9)
	check("past the border: put back at once", untilTrue(function() return root(b).Position.Z >= inner - 1.1 end, 1), string.format("%.1f", root(b).Position.Z))
	task.wait(0.4)
	check("... and stays there", root(b).Position.Z >= inner - 1.1 and root(b).Position.Z < inner + 6, string.format("%.1f", root(b).Position.Z))

	-- 4. it runs out by itself
	check("it ends after 15 quiet seconds", untilTrue(function() return left(a) == 0 and left(b) == 0 and a:GetAttribute("CombatUntil") == nil and a:GetAttribute("CombatHold") == nil end, 16))
	at(b, X, inner - 9)
	task.wait(0.6)
	check("free again: the border is open", root(b).Position.Z < inner - 5, string.format("%.1f", root(b).Position.Z))
	call("TravelReset", b)
	task.wait(0.5)
	check("free again: teleports work", call("Travel", b, "spawn").ok == true)

	-- 5. a knockout ends it for the one who lies there
	calm()
	hit(a, b)
	call("CombatSet", b, "health", 1)
	for _ = 1, 6 do -- (hit() looks at the timer, and that is over at once)
		at(a, X, inner + 14) at(b, X, inner + 18, inner + 14)
		task.wait(0.35)
		strike(a, Vector3.zAxis)
		if untilTrue(function() return b:GetAttribute("Downed") == true end, 0.6) then break end
	end
	check("knocked out: no timer", untilTrue(function() return b:GetAttribute("Downed") == true end, 2) and left(b) == 0 and b:GetAttribute("CombatUntil") == nil)
	check("... and home again after it", untilTrue(function() return b:GetAttribute("Downed") ~= true end, 8) ~= nil)

	-- 6. a chase for a crop: the thief gets home, never into the hub
	call("StealReset", a) call("StealReset", b)
	call("Lesson", b, "duelRules", true)
	local plot = a:GetAttribute("CropPlotId")
	local farms = workspace.NightgardenMap.CropFarmDistrict
	local lot = farms:FindFirstChild(string.format("CropPlot_%02d", plot))
	local home = farms:FindFirstChild(string.format("CropPlot_%02d", b:GetAttribute("CropPlotId")))
	local spot = Land.World(lot, Land.Spot(1)).Position
	a.Character:PivotTo(CFrame.new(spot + Vector3.new(0, 4, 3)))
	task.wait(0.6)
	call("TryPlant", a, plot, 1, "Emberroot")
	call("SetTileReadyNow", a, 1)
	local part = lot.PlantingTiles:FindFirstChild("Tile_1")
	if part then spot = part.Position end
	b.Character:PivotTo(CFrame.new(spot + Vector3.new(0, 4, -4)))
	task.wait(1.6)
	call("StealHold", b, plot, 1)
	task.wait(Config.Steal.holdSeconds + 0.1)
	local r = call("StealTry", b, plot, 1)
	check("the steal works", r.ok == true, code(r))
	-- on open ground between the hub and the farms, the owner hits him
	local z0 = zones.safe[1][4]
	for _, s in ipairs(zones.safe) do if s[1] <= 0 and s[2] >= 0 then z0 = s[4] end end
	local function open(p, z, look) p.Character:PivotTo(CFrame.lookAt(Vector3.new(6, 4, z), Vector3.new(6, 4, look))) end
	for _ = 1, 6 do
		if left(b) > 0 then break end
		open(b, z0 + 44, z0) open(a, z0 + 48, z0)
		task.wait(0.35)
		strike(a, -Vector3.zAxis)
		task.wait(0.5)
	end
	check("the owner's hit starts it, outside the Wilds too", left(a) > 13 and left(b) > 13 and hold(b) == "", string.format("%.1f %.1f %s", left(a), left(b), tostring(hold(b))))
	check("he still carries it", call("IsCarrying", b) == true)
	call("TravelReset", b)
	check("the thief cannot teleport", call("Travel", b, "farm").ok == false)
	open(b, z0 - 12, z0 - 40)
	check("the hub is closed for the thief", untilTrue(function() return root(b).Position.Z > z0 - 1.1 end, 1), string.format("%.1f, border %.0f", root(b).Position.Z, z0))
	open(a, z0 - 12, z0 - 40)
	check("... and for the owner", untilTrue(function() return root(a).Position.Z > z0 - 1.1 end, 1), string.format("%.1f", root(a).Position.Z))
	-- through the Wilds and out again, with the crop
	at(b, X, inner + 8, inner)
	check("in the Wilds he is held like everybody", untilTrue(function() return hold(b) == "wilds" end, 1))
	at(b, X, inner - 9)
	task.wait(0.5)
	check("but a carrier may run out for home", root(b).Position.Z < inner - 5 and hold(b) == "", string.format("%.1f", root(b).Position.Z))
	local count = 0
	for _, s in pairs(data(b).economy.inventory) do count += s.count end
	b.Character:PivotTo(CFrame.new(Land.World(home, Land.Spot(1)).Position + Vector3.new(0, 4, 0)))
	local arrived = untilTrue(function() return call("IsCarrying", b) == false end, 6)
	local after = 0
	for _, s in pairs(data(b).economy.inventory) do after += s.count end
	check("the thief delivers the crop with the timer running", arrived and after > count and left(b) > 0, string.format("%d to %d, %.1f s left", count, after, left(b)))

	-- 7. a raid duel takes over
	calm()
	call("StealReset", a) call("StealReset", b)
	task.wait(1)
	call("TryPlant", a, plot, 2, "Emberroot")
	local two = Land.World(lot, Land.Spot(2)).Position
	a.Character:PivotTo(CFrame.new(two + Vector3.new(0, 4, 3)))
	task.wait(1.6)
	call("TryPlant", a, plot, 2, "Emberroot")
	call("SetTileReadyNow", a, 2)
	b.Character:PivotTo(CFrame.new(two + Vector3.new(0, 4, -4)))
	task.wait(1.6)
	call("StealHold", b, plot, 2)
	task.wait(Config.Steal.holdSeconds + 0.1)
	r = call("StealTry", b, plot, 2)
	for _ = 1, 6 do
		if left(b) > 0 or not r.ok then break end
		open(b, z0 + 44, z0) open(a, z0 + 48, z0)
		task.wait(0.35)
		strike(a, -Vector3.zAxis)
		task.wait(0.5)
	end
	local timed = left(b) > 0
	local offer = call("Duel", a).offer
	local accepted = offer and call("DuelAct", a, "accept", offer)
	check("the 1v1 starts in the middle of the chase", timed and accepted and accepted.ok == true, tostring(timed) .. " " .. code(accepted) .. " " .. code(r))
	check("... and the timer is over for both", left(a) == 0 and left(b) == 0 and a:GetAttribute("CombatUntil") == nil and b:GetAttribute("CombatUntil") == nil)
end

_G.pvpTimer = "running"
task.spawn(function()
	local ok, err = xpcall(main, debug.traceback)
	if not ok then check("the test ran to its end", false, err) end
	_G.pvpTimer = string.format("%d passed, %d failed\n%s", pass, fail, table.concat(out, "\n"))
end)
return "started: read _G.pvpTimer"
