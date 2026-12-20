-- datamodel: Server (during a playtest, one player). The fight feel rules (D-100): the three
-- endings, the air ball (D-104), Meteor, Full Bloom timing, wall hits, straw bodies, limits. Takes about 1.5 minutes.
-- Needs ServerStorage.UseTestStore = true. Not covered: player against player, looks, lunge feel.
local hook = game:GetService("ServerStorage").GameplayTestHook
if game:GetService("ServerStorage"):GetAttribute("UseTestStore") ~= true then return "STOPPED: real save" end
local C = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config).Combat
local p = game:GetService("Players"):GetPlayers()[1]
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
end
local function f2(n) return type(n) == "number" and string.format("%.2f", n) or tostring(n) end
local info = hook:Invoke("CombatYard", p)
local d = workspace.CombatTestYard.Dummy_Stand
local function state() return hook:Invoke("CombatState", p) end
local function set(k, v) return hook:Invoke("CombatSet", p, k, v) end
local aim = Vector3.zAxis
local function act(a) return hook:Invoke("CombatAct", p, a, aim) end
local function hp() return d:GetAttribute("Health") end
-- waits for a condition, not for a fixed time
local function waitFor(seconds, test)
	local t = os.clock()
	while not test() do
		if os.clock() - t > seconds then return false end
		task.wait()
	end
	return true
end

act("blockEnd")
set("pet", "none") set("class", "Balanced") set("health", C.maxHealth)
p.Character:PivotTo(CFrame.new(info.door))
waitFor(10, function() return hp() == C.dummies.health and d:GetAttribute("Pose") == "stand" end)
local home = d.Root.Position
local look = (d.Root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
local side = look:Cross(Vector3.yAxis)
local function settle()
	local ok = waitFor(14, function()
		return hp() == C.dummies.health and not d:GetAttribute("Downed") and not d:GetAttribute("Stunned") and (d.Root.Position - home).Magnitude < 0.6
	end)
	task.wait(0.8) -- the helpless count, immunity and the player's combo are over too
	return ok
end
local function place(dir, up)
	local target = Vector3.new(home.X, info.door.Y, home.Z)
	local pos = target - dir * 4.5 + Vector3.new(0, up or 0, 0)
	p.Character:PivotTo(CFrame.lookAt(pos, Vector3.new(target.X, pos.Y, target.Z)))
	aim = dir
end
-- one ending: the last hit of a combo, with health drops, height, distance and pose recorded
local function ending(action, dir, up, gap, walls)
	settle()
	set("wallHits", walls == true)
	place(dir, up)
	task.wait(if up then 0.05 else 0.5)
	set("comboStep", C.comboLength - 1)
	if gap then set("bloomGap", gap) end
	local r = { drops = {}, top = 0, far = 0, poses = {}, down = nil, up = nil, stun = nil, free = nil }
	local last = hp()
	local t0 = os.clock()
	r.started = act(action)
	while os.clock() - t0 < 2.8 and not r.up and not (r.free and not r.down) do -- done as soon as the dummy is free again
		local h = hp()
		if h < last then table.insert(r.drops, last - h) r.hitAt = r.hitAt or os.clock() - t0 end
		last = h
		local delta = d.Root.Position - home
		r.top = math.max(r.top, delta.Y)
		r.far = math.max(r.far, (delta * Vector3.new(1, 0, 1)).Magnitude)
		r.poses[tostring(d:GetAttribute("Pose"))] = true
		local isDown = d:GetAttribute("Downed") == true
		if isDown and not r.down then r.down = os.clock() end
		if r.down and not isDown then r.up = os.clock() end
		local isStunned = d:GetAttribute("Stunned") == true
		if isStunned and not r.stun then r.stun = os.clock() end
		if r.stun and not isStunned and not r.free then r.free = os.clock() end
		task.wait()
	end
	r.list = table.concat(r.drops, ",")
	r.seconds = r.down and r.up and r.up - r.down
	r.stunned = r.stun and r.free and r.free - r.stun
	r.last = state().lastEnding
	return r
end

-- bodies
local joints = 0
for _, x in ipairs(d:GetDescendants()) do if x:IsA("AnimationConstraint") then joints += 1 end end
check("the Straw Dummy has a real body with joints", joints >= 14 and d:FindFirstChildWhichIsA("Animator", true) ~= nil, joints)
check("the dummy stands", d:GetAttribute("Pose") == "stand", d:GetAttribute("Pose"))

local params = RaycastParams.new()
params.FilterDescendantsInstances = { p.Character, d }
params.RespectCanCollide = true
local function freeRoom(v)
	local hit = workspace:Raycast(home, v * 60, params)
	return if hit then hit.Distance else 60
end
local open, best = side, 0
for _, v in ipairs({ side, -side, look, -look }) do
	if freeRoom(v) > best then best, open = freeRoom(v), v end
end
table.insert(out, "NOTE free room behind the dummy: " .. f2(best))

-- the three endings
local r = ending("strike", open)
check("air ball: 12 damage", r.list == tostring(C.fourthDamage), r.list)
check("air ball: stuns about 0.8 s", r.stunned and math.abs(r.stunned - C.airBall.stunSeconds) < 0.15, f2(r.stunned))
check("air ball: on its feet, never down or in the air", r.down == nil and not r.poses.air and not r.poses.down)
check("air ball: a small push only", r.far > 2 and r.far < C.airBall.pushStuds + 1.5 and r.top < 1.5, "far " .. f2(r.far) .. " top " .. f2(r.top))
check("air ball: named finisher", r.last == "finisher", r.last)
-- how far it reaches: `dist` studs away, `off` degrees beside the line
local function ballFrom(dist, off)
	settle()
	set("wallHits", false)
	local target = Vector3.new(home.X, info.door.Y, home.Z)
	local pos = target + open * dist
	local straight = -open
	aim = CFrame.Angles(0, math.rad(off or 0), 0):VectorToWorldSpace(straight)
	p.Character:PivotTo(CFrame.lookAt(pos, pos + aim))
	task.wait(0.5)
	set("comboStep", C.comboLength - 1)
	local h = hp()
	act("strike")
	waitFor(0.8, function() return hp() < h end)
	return h - hp()
end
local punch = C.classes.Balanced.reach
if best > punch + C.airBall.reach + 4 then
	set("comboStep", 0)
	check("air ball: hits beyond punch reach", ballFrom(punch + C.airBall.reach - 1.5) == C.fourthDamage)
	check("air ball: not beyond its own reach", ballFrom(punch + C.airBall.reach + 2) == 0)
	check("air ball: not beside its line", ballFrom(punch + C.airBall.reach - 2, 25) == 0)
else
	check("enough room in the yard to test the air ball's reach", false, f2(best))
end

r = ending("strikeUp", open)
check("uppercut: 10 damage", r.list == tostring(C.uppercut.damage), r.list)
check("uppercut: rises about 14 studs, not away", math.abs(r.top - C.uppercut.rise) < 2 and r.far < 3, "top " .. f2(r.top) .. " far " .. f2(r.far))
check("uppercut: named", r.last == "uppercut", r.last)

r = ending("strike", open, 6)
check("down slam: 12 damage", r.list == tostring(C.downslam.damage), r.list)
check("down slam: stays where it stood", r.far < 3, f2(r.far))
check("down slam: named", r.last == "downslam", r.last)

-- Full Bloom
local MID = (C.bloom.from + C.bloom.to) / 2 -- the middle of the Full Bloom window
r = ending("strike", open, nil, MID)
check("bloom: 15 damage", r.list == tostring(C.fourthDamage + C.bloom.damage), r.list)
check("bloom: still flies back and leaves the ground", r.far > 5 and r.top > 3, "far " .. f2(r.far) .. " top " .. f2(r.top))
check("bloom: goes through the air and down poses", r.poses.air == true and r.poses.down == true)
check("bloom: down about 1 s", r.seconds and math.abs(r.seconds - C.getUpSeconds) < 0.15, f2(r.seconds))
check("bloom: named", r.last == "finisher+bloom", r.last)
check("bloom: quicker wind-up", r.hitAt and r.hitAt < C.bloom.windup + 0.1, f2(r.hitAt))
for _, gap in ipairs({ C.bloom.from - 0.1, C.bloom.to + 0.1 }) do
	r = ending("strike", open, nil, gap)
	check("no bloom at " .. gap .. " s", r.list == tostring(C.fourthDamage) and r.last == "finisher", r.list)
end
-- real presses: the last one in the window after the one before
settle()
place(open)
task.wait(0.5)
do
	-- spaced like a player's: pressing every frame would also leave buffered presses behind
	local every = C.classes.Balanced.interval + 0.06
	act("strike")
	task.wait(C.firstHitWindup + 0.06)
	for i = 2, C.comboLength - 1 do
		act("strike")
		if i < C.comboLength - 1 then task.wait(every) end
	end
	local t = os.clock()
	local ready = false
	-- the window counts from the START of hit 5, which waits for the follow-through of hit 4
	repeat
		task.wait()
		local s5 = state()
		ready = ready or s5.bloomReady
	until (s5.comboStep == C.comboLength - 1 and s5.sinceThirdPress >= MID) or os.clock() - t > 3
	act("strike")
	waitFor(1, function() return d:GetAttribute("Downed") == true end)
	check("real presses: 1 to 5, wait, 6 = bloom", state().lastEnding == "finisher+bloom" and ready, state().lastEnding)
end
-- mashing never blooms
for _, every in ipairs({ 0.05, 0.12, 0.2 }) do
	settle()
	set("comboStep", 0)
	place(open)
	task.wait(0.5)
	local t = os.clock()
	local whole = hp()
	local all = C.fourthDamage
	for _, n in ipairs(C.classes.Balanced.hits) do all += n end
	while os.clock() - t < 6 and whole - hp() < all do act("strike") task.wait(every) end
	check("mashing every " .. every .. " s never blooms", state().lastEnding == "finisher", state().lastEnding)
end

-- Meteor: up with the target, hit it once in the air
settle()
set("wallHits", false)
place(open)
task.wait(0.5)
do
	set("comboStep", C.comboLength - 1)
	act("strikeUp")
	local follow = waitFor(1, function() return state().canMeteor end)
	check("after an uppercut the attacker may follow", follow)
	local h1 = hp()
	task.wait(0.15) -- let it rise
	local pos = d.Root.Position - open * 4
	p.Character:PivotTo(CFrame.lookAt(pos, pos + open))
	p.Character.HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
	act("strike")
	waitFor(0.6, function() return hp() < h1 end)
	check("meteor: 8 damage", h1 - hp() == C.meteor.damage, h1 - hp())
	check("meteor: named", state().lastEnding == "meteor", state().lastEnding)
	check("meteor: only once per rise", state().canMeteor == false)
	local h2 = hp()
	act("strike")
	task.wait(0.4) -- long enough for a wrong hit to land
	check("no more hits while it lies there", hp() == h2, h2 - hp())
end

-- wall: towards the nearest wall
do
	local near, dir = 14, nil
	for _, v in ipairs({ side, -side, look, -look }) do
		local room = freeRoom(v)
		if room < near and room > 3 then near, dir = room, v end
	end
	if dir then
		r = ending("strike", dir, nil, MID, true) -- a Full Bloom: only that launches now
		check("wall hit: 15, then 4 more", r.list == "15,4", r.list .. " (wall at " .. f2(near) .. ")")
		check("wall hit: 0.4 s longer on the ground", r.seconds and r.seconds > C.getUpSeconds + 0.2 and r.seconds < C.fairness.maxHelplessSeconds + 0.1, f2(r.seconds))
		check("wall hit: stops before the wall", r.far < near, f2(r.far))
	else
		check("a wall near the Straw Dummy", false)
	end
end

-- no endless stun: strikes without a pause, always close, and how long the dummy is helpless in a row
do
	settle()
	set("wallHits", false)
	set("comboStep", 0)
	local runStart, freeAt, longest = nil, -math.huge, 0
	local t, nextPress = os.clock(), 0
	while os.clock() - t < 12 and hp() > 12 do
		local now = os.clock()
		local it = d.Root.Position
		local me = p.Character:GetPivot().Position
		local to = (it - me) * Vector3.new(1, 0, 1)
		if to.Magnitude > 6.5 or to.Magnitude < 1 then
			local pos = Vector3.new(it.X, info.door.Y, it.Z) - open * 4.5
			p.Character:PivotTo(CFrame.lookAt(pos, pos + open))
			aim = open
		else
			aim = to.Unit
		end
		if now >= nextPress then act("strike") nextPress = now + 0.1 end
		if d:GetAttribute("Stunned") or d:GetAttribute("Downed") then
			if not runStart or now - freeAt > C.fairness.helplessGapSeconds then runStart = now end
			freeAt = now
			longest = math.max(longest, now - runStart)
		end
		task.wait()
	end
	check("strikes without a pause never hold it longer than the limit in a row", longest > 0.8 and longest <= C.fairness.maxHelplessSeconds + 0.15, f2(longest))
end

-- bad input
check("an unknown action is refused", hook:Invoke("CombatAct", p, "strikeDown", aim) == false)
check("a broken aim is survived", (pcall(function() hook:Invoke("CombatAct", p, "strikeUp", Vector3.new(0 / 0, 0, 1 / 0)) end)))
check("the dummy goes home afterwards", settle(), f2((d.Root.Position - home).Magnitude))
check("never helpless above the limit", state().longestHelpless <= C.fairness.maxHelplessSeconds + 0.001, f2(state().longestHelpless))
set("wallHits", true)
set("health", C.maxHealth)
return pass .. " passed, " .. fail .. " failed\n" .. table.concat(out, "\n")
