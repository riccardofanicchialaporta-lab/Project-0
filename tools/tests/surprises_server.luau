-- datamodel: Server (during a playtest, one player, test store). The 12 Legendary and Mythic ultimate surprises:
-- the damage of their rarity in all (D-150), after the cutscene a warning of 0.7 s or more, over in 2.5 s, no damage when avoided, nothing left behind.
-- About 4 minutes: call it in two halves with a global: _G.SURPRISE_PART = 1, then 2 (nil = all).
local Players = game:GetService("Players")
local hook = game:GetService("ServerStorage"):WaitForChild("GameplayTestHook", 20)
local C = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config).Combat
local p = Players:GetPlayers()[1]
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
local function set(key, value) return hook:Invoke("CombatSet", p, key, value) end
local aim = Vector3.xAxis
local function act(action) return hook:Invoke("CombatAct", p, action, aim) end
local function hp(d) return d:GetAttribute("Health") end
local function told() return hook:Invoke("Surprise", p) end
local homes = { [stand] = stand.Root.CFrame, [blocker] = blocker.Root.CFrame, [swing] = swing.Root.CFrame }
local look = (stand.Root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
local right = look:Cross(Vector3.yAxis)
local away = if (homes[blocker].Position - homes[swing].Position):Dot(right) > 0 then 1 else -1
local function waitFor(seconds, test) local t = os.clock() repeat if test() then return true end task.wait() until os.clock() - t > seconds return false end
local function place(d, dist)
	local home = homes[d].Position
	local pos = Vector3.new(home.X, info.door.Y, home.Z) + look * dist
	aim = -look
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
	local c = d:GetAttributeChangedSignal("Health"):Connect(function()
		local h = hp(d)
		if h < last then table.insert(rec.drops, { t = os.clock() - rec.t0, d = last - h }) rec.sum += last - h end
		last = h
	end)
	function rec.stop() c:Disconnect() end
	function rec.list() local l = {} for _, x in ipairs(rec.drops) do table.insert(l, x.d) end return table.concat(l, ",") end
	return rec
end
local function fire() -- returns when the cutscene is over
	set("foughtAgo", 1) set("bond", 1) task.wait(0.15) -- (a charge fades 30 s after a fight)
	local ok = act("ultimate")
	if ok then task.wait((C.scenes[C.pets[hook:Invoke("CombatState", p).pet].rarity] or 0) + 0.1) end
	return ok
end
local function to(at) local h = homes[stand] stand.Root.CFrame = CFrame.new(at.X, h.Position.Y, at.Z) * h.Rotation end
local function data(step, n)
	local got
	waitFor(3, function() local c = 0 for _, fx in told() do if fx.step == step then c += 1 if c == (n or 1) then got = fx end end end return got ~= nil end)
	return got and got.data, got and got.start
end
local function at(start, seconds) task.wait(math.max(0, start + seconds - workspace:GetServerTimeNow())) end
local function side(d) return d.way:Cross(Vector3.yAxis) end
local function sliceAt(d, k, r) local a = math.rad((k - 0.5) * 72) return d.centre + (d.way * math.cos(a) + side(d) * math.sin(a)) * r end
-- the way out of each one
local out_ = {
	SpiritHunt = function() local gone, last for i = 1, 3 do local d, s = data("spirits", i) if gone then at(s, gone) end gone = (d.launch + d.land) / 2 + 0.08 --[[ the one before must be past first, and the step goes to the side away from its path ]] local way = d.ways[d.real] local aside = way:Cross(Vector3.yAxis) * 6 if last then local function off(v) return math.abs((d.spot + v - last.spot):Cross(last.way).Y) end if off(-aside) > off(aside) then aside = -aside end end last = { spot = d.spot, way = way } to(d.spot + aside) end end,
	AgeOfIce = function() local d = data("ice") to(d.from + d.way * 8 + side(d) * -away * 6) end,
	RiddleOfLight = function() local d = data("riddle") to(d.from + d.way * 8 + side(d) * -away * 6) end,
	TotalEclipse = function() to(data("eclipse").real) end,
	FirstLight = function() to(data("sunrise").to) end,
	ConstellationCage = function() local d, s = data("stars") to(sliceAt(d, d.order[5], 5)) at(s, d.falls[1] + 0.05) to(sliceAt(d, d.order[1], 5)) end,
	ThunderCharge = function() local d = data("charge") to(d.from + d.way * 8 + side(d) * -away * 8) end,
	KingsBlaze = function() local d = data("roars") to(d.centre + side(d) * 10) end,
	DiamondCoil = function() local d = data("coil") to(d.centre + d.second * d.radius * 0.7) end,
	DesertSting = function() local d, s = data("cracks") to(d.from + d.way * 8 + side(d) * 3.5) at(s, d.launch + d.seconds + 0.06) to(d.from + d.way * 8 + side(d) * 7) end,
	LunarPasses = function() local d = data("passes") to(d.from + d.way * 8 + side(d) * -away * 8) local l = data("locked") to(l.spot + side(d) * -away * 10) end,
}
local list = {}
for _, id in ipairs(C.allPets) do if C.ultimates[C.pets[id].ultimate].surprise then table.insert(list, id) end end
check("there are 12 surprises", #list == 12, #list)
for i, petId in ipairs(list) do
	local part = _G.SURPRISE_PART
	if part and (part == 1) ~= (i <= 6) then continue end
	if _G.SURPRISE_ONLY and not table.find(_G.SURPRISE_ONLY, petId) then continue end
	local pet = C.pets[petId]
	local ult = C.ultimates[pet.ultimate]
	local want = C.ultimateDamage[pet.rarity]
	local total = ult.windup + ult.show
	set("health", 110) set("pet", petId) set("cooldowns", true) quiet(stand) place(stand, 10)
	local rec = watch(stand)
	local ok = fire()
	rec.t0 = os.clock() - 0.07
	task.wait(total + 0.3) rec.stop()
	local first, last = rec.drops[1], rec.drops[#rec.drops]
	check(ult.name .. ": " .. want .. " damage in all", ok and math.abs(rec.sum - want) <= 2, rec.list() .. " want " .. f2(want))
	check(ult.name .. ": warns first, over in 2.5 s", first and total <= 2.5 and first.t >= 0.67 and first.t >= ult.windup - 0.08 and last.t <= 2.6, first and f2(first.t) .. " to " .. f2(last.t))
	-- avoided
	set("health", 110) set("pet", petId) set("cooldowns", true)
	if ult.id == "RideOfShadows" then
		quiet(blocker) place(blocker, 10) waitFor(3, function() return blocker:GetAttribute("Blocking") end)
		local r = watch(blocker) fire() task.wait(total + 0.3) r.stop()
		check(ult.name .. " avoided: " .. ult.avoid, r.sum == 0, r.list())
	else
		quiet(stand) place(stand, 10)
		local r = watch(stand) fire()
		local s0 = os.clock()
		local good, err = pcall(out_[ult.id])
		task.wait(math.max(0, total + 0.3 - (os.clock() - s0))) r.stop()
		stand.Root.CFrame = homes[stand]
		check(ult.name .. " avoided: " .. ult.avoid, good and r.sum == 0, good and r.list() or err)
	end
	if ult.id == "RiddleOfLight" then
		set("health", 110) set("cooldowns", true) quiet(stand) place(stand, 10)
		local r = watch(stand) fire() r.t0 = os.clock() task.wait(0.3) set("health", 100)
		local d = data("beam") task.wait(1) r.stop()
		check("Riddle: hurt her and the beam answers at once", d and d.quick and r.drops[1] and r.drops[1].t >= 0.65 and r.drops[1].t < 1 and math.abs(r.sum - want) <= 2, r.drops[1] and f2(r.drops[1].t))
	elseif ult.id == "TotalEclipse" then
		set("cooldowns", true) quiet(stand) place(stand, 10)
		local r = watch(stand) fire() to(data("eclipse").fake) task.wait(total + 0.2) r.stop() stand.Root.CFrame = homes[stand]
		check("Total Eclipse: the light that flickers is false", math.abs(r.sum - want) <= 2, r.list())
	elseif ult.id == "ThunderCharge" then
		set("cooldowns", true) quiet(stand) place(stand, 10)
		local r = watch(stand) fire() local d, s = data("charge") to(d.from + d.way * 8 + side(d) * -away * 8) at(s, d.stop + 0.05) to(d.ends) task.wait(0.7) r.stop() stand.Root.CFrame = homes[stand]
		-- the charge ends outside the yard here, and nobody can be hit outside: in this place the right answer is 0
		check("Thunder Charge: nobody is hit outside the yard", r.sum == 0, r.list())
	elseif ult.id == "AgeOfIce" then
		set("cooldowns", true) quiet(stand) place(stand, 10) fire() task.wait(1.7)
		local n = 0 for _, x in workspace:GetDescendants() do if x.Name == "IceWall" then n += 1 end end
		task.wait(2.6)
		local after = workspace:FindFirstChild("IceWall", true)
		check("Age of Ice: the wall stands, then is gone", n >= 3 and after == nil, n)
	end
end
table.insert(out, 1, string.format("surprises: %d passed, %d failed", pass, fail))
return table.concat(out, "\n")
