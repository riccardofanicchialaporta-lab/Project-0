-- datamodel: Server (during a playtest, one player). Stage 14: all ultimates: damage by rarity (D-150: 25 Common to 38 Mythic), a warning of
-- 0.7 s or more, over in 2.5 s after the cutscene (D-149: Epic and up), nobody hurt during the cutscene,
-- Start the playtest with ServerStorage.UseTestStore = true (it stops on a real save).
-- and no damage when avoided as the pet list says. About 4 minutes. Not covered: the three that are
-- jumped over (Pack by jumping, Ring, Quake), because a dummy cannot jump.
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
local look = (stand.Root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
local right = look:Cross(Vector3.yAxis)
local away = if (homes[blocker].Position - homes[swing].Position):Dot(right) > 0 then 1 else -1
local function waitFor(seconds, test) local t = os.clock() repeat if test() then return true end task.wait() until os.clock() - t > seconds return false end
local function place(d, dist, side, behind)
	local home = homes[d].Position
	local pos = Vector3.new(home.X, info.door.Y, home.Z) + look * (behind and -dist or dist) + right * (side or 0)
	aim = behind and look or -look
	p.Character:PivotTo(CFrame.lookAt(pos, pos + aim))
	task.wait(0.35)
end
local function quiet(d)
	waitFor(10, function() return hp(d) >= 45 and not d:GetAttribute("Downed") and not d:GetAttribute("Stunned") and (d.Root.Position - homes[d].Position).Magnitude < 0.6 end)
	task.wait(0.55)
end
local function watch(d)
	local rec = { drops = {}, t0 = os.clock(), sum = 0 }
	local last = hp(d)
	local a = d:GetAttributeChangedSignal("Health"):Connect(function()
		local h = hp(d)
		if h < last then table.insert(rec.drops, { t = os.clock() - rec.t0, d = last - h }) rec.sum += last - h end
		last = h
	end)
	function rec.stop() a:Disconnect() end
	function rec.list() local l = {} for _, x in ipairs(rec.drops) do table.insert(l, x.d) end return table.concat(l, ",") end
	return rec
end
-- Ram from behind the dummy: there is room in that direction
set("pet", "CopperGoat") set("cooldowns", true) quiet(stand) place(stand, 5, 0, true)
do
	local ok, far = act("attack2"), 0
	waitFor(1.1, function() far = math.max(far, (stand.Root.Position - homes[stand].Position).Magnitude) return false end)
	check("Ram: pushes 24 studs when there is room", ok and far >= 20, f2(far))
end
-- how to get out of each one, as its `avoid` text says. nil: a jump, which a dummy cannot do.
local unseen = game:GetService("ServerStorage").CombatEffectsUnseen -- D-134: the server shapes are unseen now, each device draws them
local dodge = {
	Pack = "side", Charge = "side", Line = "side", Wave = "block", Passes = "block", Flurry = "block",
	Rebound = "move", Copies = "move", Crash = "move", Dive = "move", Rain = "move", Pull = "move",
}
-- presses the key; returns when the cutscene is over (nobody may lose health in it)
local function fire(ult, d)
	set("bond", 1)
	local was = hp(d)
	local ok = act("ultimate")
	local scene = C.scenes[C.pets[state().pet].rarity] or 0
	if ok and scene > 0 then
		local t, held, safe = os.clock(), true, true
		repeat
			task.wait()
			local left = scene - (os.clock() - t)
			if left > 0.1 and os.clock() - t > 0.1 and not p.Character.HumanoidRootPart.Anchored then held = false end
			if hp(d) < was then safe = false end
		until left <= 0
		task.wait(0.05)
		check(ult.name .. ": the fight stands still in its cutscene, then goes on", held and safe and not p.Character.HumanoidRootPart.Anchored, f2(scene))
		return ok, 0.05
	end
	return ok, 0
end
for i, petId in ipairs(C.allPets) do
	if _G.ULT_PART and (_G.ULT_PART == 1) ~= (i <= #C.allPets / 2) then continue end -- 48 ultimates now: about 3 minutes each half
	if _G.ULT_KIND and C.ultimates[C.pets[petId].ultimate].kind ~= _G.ULT_KIND then continue end
	if C.ultimates[C.pets[petId].ultimate].surprise then continue end -- the 12 surprises: surprises_server.luau
	local pet = C.pets[petId]
	local ult = C.ultimates[pet.ultimate]
	local dist = ult.kind == "Flurry" and 6 or 10
	-- 1. it lands
	set("pet", petId) set("cooldowns", true) quiet(stand) place(stand, dist)
	local rec = watch(stand)
	local started, late = fire(ult, stand)
	rec.t0 = os.clock() - late
	local total = ult.windup + ult.show
	task.wait(total + 0.35)
	rec.stop()
	local want = C.ultimateDamage[pet.rarity]
	local first, last = rec.drops[1], rec.drops[#rec.drops]
	check(ult.name .. " (" .. ult.kind .. ", " .. pet.rarity .. ") hits for about " .. want, started and math.abs(rec.sum - want) <= 1.6, rec.list())
	check(ult.name .. " warns first and is over in time", first ~= nil and ult.windup >= 0.7 and first.t >= ult.windup - 0.05 and last.t <= 2.65 and total <= 2.5, first and f2(first.t) .. " to " .. f2(last.t))
	-- 2. it can be avoided
	local way = dodge[ult.kind]
	if way then
		set("pet", petId)
		local target = way == "block" and blocker or stand
		quiet(target)
		local side = way == "side" and (ult.kind == "Pack" and 3.5 or ult.laneHalfWidth + 2.5) * away or 0
		place(target, dist, side)
		if way == "block" then waitFor(3, function() return blocker:GetAttribute("Blocking") end) end
		local known = {}
		for _, x in ipairs(unseen:GetDescendants()) do if x.Name == "Marker" then known[x] = true end end
		local r = watch(target)
		local ok, after = fire(ult, target)
		local t0 = os.clock() - after
		if way == "move" then
			local home = homes[stand]
			local function at(offset) stand.Root.CFrame = home + offset end
			if ult.kind == "Rain" then
				waitFor(total + 0.3, function()
					local a = (os.clock() - t0) * 2 -- walking speed 16, in a circle of 8
					at(right * 8 * (math.cos(a) - 1) + look * 8 * math.sin(a)) return false
				end)
			elseif ult.kind == "Rebound" then
				for i = 1, ult.beats do
					task.wait(math.max(0, t0 + ult.windup + (i - 1) * ult.gap - 0.08 - os.clock()))
					at(right * (i % 2 == 1 and 9 or 0) + look * (i == 3 and 9 or 0))
				end
			elseif ult.kind == "Copies" then
				task.wait(0.5)
				local sum, n = Vector3.zero, 0
				for _, x in ipairs(unseen:GetDescendants()) do if x.Name == "Marker" and not known[x] then sum += x.Position n += 1 end end
				local toReal = n > 0 and ((sum / n - home.Position) * Vector3.new(1, 0, 1)).Unit or look
				check("Nine Shadows: footprints show the real one", n == 5, n)
				task.wait(math.max(0, t0 + ult.windup - 0.15 - os.clock()))
				at(toReal:Cross(Vector3.yAxis) * 5)
			else
				task.wait(math.max(0, t0 + ult.windup - 0.3 - os.clock()))
				at(look * ((ult.radius or 8) + 3) * -0.2 + right * -away * ((ult.radius or 8) + 3))
			end
		end
		task.wait(math.max(0, t0 + total + 0.35 - os.clock()))
		r.stop()
		if way == "move" then stand.Root.CFrame = homes[stand] end
		check(ult.name .. " avoided: " .. ult.avoid, ok and r.sum == 0, "damage " .. (r.sum == 0 and "0" or r.list()))
	end
end
table.insert(out, 1, string.format("stage14 ultimates: %d passed, %d failed", pass, fail))
return table.concat(out, "\n")
