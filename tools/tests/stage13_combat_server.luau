-- datamodel: Server (during a playtest, one player). Stage 13 combat against the three training
-- dummies in the test yard. Presses go through the hook's CombatAct: the same path as the
-- Combat remote. Dummy health and state are read from the dummy models' attributes.
-- Checks: combo damage per class, pet hit, block 30% and guard break, Slam breaks a block,
-- the dummy's strike / slam on the player, Perfect Guard, the 45-damage combo cap, helpless
-- never above 2 s, healing after 8 s, the hub is safe, Grip, Ash Step, Moonbond, both ultimates.
-- Takes about 2.5 minutes. Not covered: player against player (needs 2 players), Wilds, chase.
local Players = game:GetService("Players")
local hook = game:GetService("ServerStorage").GameplayTestHook
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local C = Config.Combat
local p = Players:GetPlayers()[1]
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
end
local function near(a, b, tolerance) return type(a) == "number" and math.abs(a - b) <= tolerance end
local function f2(n) return type(n) == "number" and string.format("%.2f", n) or tostring(n) end

local yard = workspace:FindFirstChild("CombatTestYard")
local info = hook:Invoke("CombatYard", p)
if not yard or not info then
	return "STOPPED: the test yard is not built."
end
local stand, blocker, swing = yard.Dummy_Stand, yard.Dummy_Block, yard.Dummy_Swing
local function state() return hook:Invoke("CombatState", p) end
local function set(key, value) return hook:Invoke("CombatSet", p, key, value) end
local aim = Vector3.xAxis
local function act(action) return hook:Invoke("CombatAct", p, action, aim) end
local function hp(d) return d:GetAttribute("Health") end

-- start: everything quiet and whole
set("pet", "none")
set("class", "Balanced")
set("bond", 0)
set("health", C.maxHealth)
set("wallHits", false) -- D-100: a launch into the yard wall adds a hit (tested in stage20)
act("blockEnd")
p.Character:PivotTo(CFrame.new(info.door))
do
	local t = os.clock()
	repeat task.wait(0.2) until (hp(stand) == C.dummies.health and hp(blocker) == C.dummies.health and hp(swing) == C.dummies.health and not stand:GetAttribute("Downed")) or os.clock() - t > 10
	task.wait(1)
end
local homes = { [stand] = stand.Root.Position, [blocker] = blocker.Root.Position, [swing] = swing.Root.Position }
local look = stand.Root.CFrame.LookVector * Vector3.new(1, 0, 1)
look = look.Unit
local right = look:Cross(Vector3.yAxis)
-- the side of a dummy that is away from the Swinging Dummy (so it does not join in)
local away = if (homes[blocker] - homes[swing]):Dot(right) > 0 then 1 else -1

-- Puts the player `dist` studs in front of a dummy, facing it. `up` lifts them into the air.
local function place(d, dist, side, up, noWait)
	local home = homes[d]
	local pos = Vector3.new(home.X, info.door.Y, home.Z) + look * dist + right * (side or 0) + Vector3.new(0, up or 0, 0)
	local target = Vector3.new(home.X, pos.Y, home.Z)
	p.Character:PivotTo(CFrame.lookAt(pos, target))
	aim = (target - pos).Unit
	if not noWait then task.wait(0.5) end
	return pos
end
local function settle(d)
	local t = os.clock()
	repeat
		task.wait(0.1)
	until (hp(d) == C.dummies.health and not d:GetAttribute("Downed") and not d:GetAttribute("Stunned") and (d.Root.Position - homes[d]).Magnitude < 0.6) or os.clock() - t > 10
	task.wait(0.7) -- the helpless count, immunity and the player's combo are over too
end
-- Records a dummy's health drops and state changes, with times.
local function watch(d)
	local rec = { drops = {}, ev = {}, t0 = os.clock() }
	local last = hp(d)
	local conns = {}
	table.insert(conns, d:GetAttributeChangedSignal("Health"):Connect(function()
		local h = hp(d)
		if h < last then table.insert(rec.drops, { t = os.clock() - rec.t0, d = last - h, h = h }) end
		last = h
	end))
	for _, name in ipairs({ "Stunned", "Downed", "Blocking" }) do
		table.insert(conns, d:GetAttributeChangedSignal(name):Connect(function()
			table.insert(rec.ev, { t = os.clock() - rec.t0, name = name, on = d:GetAttribute(name) == true, drops = #rec.drops })
		end))
	end
	function rec.stop() for _, c in ipairs(conns) do c:Disconnect() end end
	function rec.list() local l = {} for _, x in ipairs(rec.drops) do table.insert(l, tostring(x.d)) end return table.concat(l, ",") end
	function rec.first(name, on, after) for _, e in ipairs(rec.ev) do if e.name == name and e.on == on and e.t >= (after or 0) then return e end end end
	return rec
end
-- The last hit pushes the dummy a few studs (D-104): step after it, as a player's lunge would.
local function follow(d)
	local me, it = p.Character:GetPivot().Position, d.Root.Position
	local to = (it - me) * Vector3.new(1, 0, 1)
	if to.Magnitude > 6.5 then
		local pos = me + to.Unit * (to.Magnitude - 5)
		p.Character:PivotTo(CFrame.lookAt(pos, Vector3.new(it.X, pos.Y, it.Z)))
		aim = to.Unit
	end
end
-- Presses Strike 10 times a second until the dummy has lost health `n` times (or time is up).
local function strikeUntil(rec, n, seconds, each)
	local t, nextPress = os.clock(), 0
	while os.clock() - t < seconds and #rec.drops < n do
		if os.clock() - t >= nextPress then
			act("strike")
			nextPress += 0.1
		end
		if each and each() then break end
		task.wait()
	end
end

local LAST = C.comboLength
local function listOf(cls, last) local l = table.clone(cls.hits) table.insert(l, last) return table.concat(l, ",") end
------------------------------------------------------------------------------------------
-- 1. The whole combo of each class (COMBAT_DESIGN 3.1), on the Straw Dummy
------------------------------------------------------------------------------------------
for _, id in ipairs(C.classOrder) do
	local cls = C.classes[id]
	set("class", id)
	settle(stand)
	place(stand, 5)
	local rec = watch(stand)
	strikeUntil(rec, LAST, 5)
	local listed = rec.list()
	task.wait(1)
	rec.stop()
	-- the last hit stuns for 0.8 s, less when the whole combo would pass the helpless limit (D-105)
	local ball, free = rec.drops[LAST], nil
	if ball then free = rec.first("Stunned", false, ball.t) end
	local stun = free and free.t - ball.t
	local most = ball and math.min(C.airBall.stunSeconds, C.fairness.maxHelplessSeconds - (ball.t - rec.drops[1].t))
	local want = listOf(cls, C.fourthDamage)
	check(id .. " combo damage is " .. want, listed == want, listed)
	if #rec.drops >= LAST then
		local gap = (rec.drops[3].t - rec.drops[1].t) / 2
		check(id .. " time between hits is about " .. cls.interval .. " s", near(gap, cls.interval, 0.06), f2(gap))
		check(id .. " last hit stuns on the feet for " .. f2(most) .. " s, no knockdown", near(stun, most, 0.1) and stun > 0.4 and rec.first("Downed", true) == nil, f2(stun))
	end
end
set("class", "Balanced")
-- with a Battle Pet the fourth hit also has the pet's light hit, and fills the Bond bar
set("pet", "GravelHound")
settle(stand)
place(stand, 5)
do
	local rec = watch(stand)
	strikeUntil(rec, LAST, 5)
	task.wait(0.25)
	rec.stop()
	local want = listOf(C.classes.Balanced, C.fourthDamage + C.petHitDamage)
	check("with a Battle Pet the last hit is 12 + 3", rec.list() == want, rec.list())
	check("a last hit fills the Bond bar by 0.2", near(state().bond, C.bond.fourthHit, 0.001), state().bond)
end
set("pet", "none")

------------------------------------------------------------------------------------------
-- 2. Block: 30% damage, breaks on hit C.block.breakHits. Slam breaks it at once.
------------------------------------------------------------------------------------------
settle(blocker)
place(blocker, 5, away * 2)
do
	local t = os.clock()
	repeat task.wait(0.1) until blocker:GetAttribute("Blocking") or os.clock() - t > 3
	check("the Blocking Dummy holds its block", blocker:GetAttribute("Blocking") == true)
	local rec = watch(blocker)
	strikeUntil(rec, C.block.breakHits, 12)
	task.wait(1.4)
	rec.stop()
	-- what the label should show after each blocked hit (health is rounded up on the label)
	local h, want, got = C.dummies.health, {}, {}
	local hits = C.classes.Balanced.hits
	for i = 1, C.block.breakHits do
		local step = (i - 1) % LAST + 1
		local dmg = if step == LAST then C.fourthDamage else hits[step]
		h -= math.floor(dmg * C.block.damageRatio * 10 + 0.5) / 10
		table.insert(want, tostring(math.ceil(h - 1e-6)))
	end
	for i = 1, math.min(C.block.breakHits, #rec.drops) do table.insert(got, tostring(rec.drops[i].h)) end -- one more hit lands on the broken block
	check("blocked hits take 30%: health " .. table.concat(want, ","), table.concat(got, ",") == table.concat(want, ","), table.concat(got, ","))
	local broke = rec.first("Stunned", true)
	check("the block breaks on hit " .. C.block.breakHits .. " (not before)", broke ~= nil and broke.drops == C.block.breakHits, broke and broke.drops)
	local dropped = rec.first("Blocking", false)
	check("a broken block is down", dropped ~= nil and dropped.drops == C.block.breakHits, dropped and dropped.drops)
	local back = broke and rec.first("Stunned", false, broke.t)
	check("guard break stuns for about 1 s", broke ~= nil and back ~= nil and near(back.t - broke.t, C.block.brokenSeconds, 0.15), broke and back and f2(back.t - broke.t))
end
settle(blocker)
do
	local t = os.clock()
	repeat task.wait(0.1) until blocker:GetAttribute("Blocking") or os.clock() - t > 3
	local rec = watch(blocker)
	place(blocker, 4, away * 2, 7, true) -- in the air: Strike becomes a Slam
	local started = act("strike")
	local t1 = os.clock()
	repeat task.wait() until #rec.drops > 0 or os.clock() - t1 > 1.5
	local landed = os.clock() - t1
	task.wait(0.2)
	rec.stop()
	check("Slam: a Strike in the air starts", started == true)
	check("Slam does full damage through a block (12, not 3.6)", rec.list() == tostring(C.slam.damage), rec.list())
	check("Slam lands after its wind-up (0.45 s)", near(landed, C.slam.windup, 0.12), f2(landed))
	local broke = rec.first("Stunned", true)
	check("Slam breaks the block at once", broke ~= nil and rec.first("Blocking", false) ~= nil)
end

------------------------------------------------------------------------------------------
-- 3. The Swinging Dummy hits the player: normal block, Slam, Perfect Guard
------------------------------------------------------------------------------------------
do
	local label = swing.Root.Label:FindFirstChildOfClass("TextLabel")
	local function nextKind() return string.find(label.Text, "SLAM") and "slam" or "strike" end
	local flips, lastKind = {}, nextKind()
	local conn = label:GetPropertyChangedSignal("Text"):Connect(function()
		local k = nextKind()
		if k ~= lastKind then
			table.insert(flips, { t = os.clock(), started = lastKind }) -- the label moves on when a swing starts
			lastKind = k
		end
	end)
	local function awaitStart(kind, after, timeout)
		local t = os.clock()
		while os.clock() - t < timeout do
			for _, f in ipairs(flips) do
				if f.started == kind and f.t > after then return f end
			end
			task.wait()
		end
	end
	local function burnSlam() -- let a Slam start, then step out of its reach
		local t = os.clock() -- the Slam can start the moment the player arrives
		place(swing, 6, 0, 0, true)
		local f = awaitStart("slam", t, 5)
		place(stand, 6)
		task.wait(1.3)
		return f
	end
	settle(swing)
	if nextKind() == "slam" then burnSlam() end
	set("health", C.maxHealth)
	-- a strike on a block that was raised early: 30%
	local t0 = os.clock()
	place(swing, 6, 0, 0, true)
	task.wait(0.15)
	act("blockStart")
	local s1 = awaitStart("strike", t0, 6)
	check("the Swinging Dummy starts a strike", s1 ~= nil)
	if s1 then
		task.wait(math.max(0, s1.t + 1.25 - os.clock()))
		local want = C.maxHealth - C.dummies.swing.strikeDamage * C.block.damageRatio
		check("blocking the dummy's strike takes 30% (6 becomes 1.8)", near(state().health, want, 0.05), state().health)
		check("the player is shown as blocking", p:GetAttribute("Blocking") == true and state().blocking == true)
		act("blockEnd")
		-- the Slam that follows, not blocked: 10 damage and a knockdown of 1 s
		local h1 = state().health
		local s2 = awaitStart("slam", s1.t, 5)
		check("the Swinging Dummy starts a Slam 3 s later", s2 ~= nil and near(s2.t - s1.t, C.dummies.swing.everySeconds, 0.45), s2 and f2(s2.t - s1.t))
		if s2 then
			local downAt, upAt
			local tEnd = s2.t + 2.6
			while os.clock() < tEnd do
				local down = p:GetAttribute("Downed") == true
				if down and not downAt then downAt = os.clock() end
				if downAt and not down and not upAt then upAt = os.clock() end
				task.wait()
			end
			check("the dummy's Slam does 10 damage", near(h1 - state().health, C.dummies.swing.slamDamage, 0.05), f2(h1 - state().health))
			check("the Slam lands about 0.9 s after it starts", downAt ~= nil and near(downAt - s2.t, C.dummies.swing.windup - 0.1, 0.2), downAt and f2(downAt - s2.t))
			check("knocked down, then up again after 1 s", downAt ~= nil and upAt ~= nil and near(upAt - downAt, C.getUpSeconds, 0.15), downAt and upAt and f2(upAt - downAt))
			check("the player's longest helpless time is at most 2 s", state().longestHelpless <= C.fairness.maxHelplessSeconds + 0.001, f2(state().longestHelpless))
			-- Perfect Guard on the next strike: block pressed just before it lands
			local done = false
			local after = s2.t
			for attempt, delay in ipairs({ 0.72, 0.66, 0.78 }) do
				place(swing, 6, 0, 0, true)
				local rec = watch(swing)
				local h2 = state().health
				local s3 = awaitStart("strike", after, 6)
				if not s3 then
					rec.stop()
					check("Perfect Guard: a strike to guard against", false, "no strike started")
					break
				end
				task.wait(math.max(0, s3.t + delay - os.clock()))
				local pressed = act("blockStart")
				task.wait(0.5)
				act("blockEnd")
				rec.stop()
				local lost = h2 - state().health
				local stagger = rec.first("Stunned", true)
				if pressed and lost < 0.01 and stagger then
					done = true
					check("Perfect Guard: no damage and the attacker staggers", true, string.format("try %d, block pressed %.2f s after the swing showed, damage %.1f", attempt, delay, lost))
					break
				end
				table.insert(out, string.format("NOTE Perfect Guard try %d (press at +%.2f s): damage %.1f, stagger %s", attempt, delay, lost, tostring(stagger ~= nil)))
				local burned = burnSlam() -- the Slam after it: step out, then try the next strike
				after = burned and burned.t or os.clock()
			end
			if not done then check("Perfect Guard: no damage and the attacker staggers", false, "not reached in 3 tries") end
		end
	end
	act("blockEnd")
	conn:Disconnect()
end

------------------------------------------------------------------------------------------
-- 4. Fairness: one combo takes at most 45; helpless never above 2 s
------------------------------------------------------------------------------------------
set("health", C.maxHealth)
settle(stand)
place(stand, 5)
do
	local rec = watch(stand)
	local chain, most, seen, lastT, reachedAt = 0, 0, 0, nil, nil
	-- plain combos are let go by the helpless limit before they get there (D-107): last hits in a row
	set("comboStep", LAST - 1)
	strikeUntil(rec, 99, 12, function()
		follow(stand)
		while seen < #rec.drops do
			seen += 1
			set("comboStep", LAST - 1)
			local x = rec.drops[seen]
			if lastT and x.t - lastT > C.fairness.comboWindowSeconds then chain = 0 end
			chain += x.d
			lastT = x.t
			most = math.max(most, chain)
			if chain >= C.fairness.comboDamageCap and not reachedAt then reachedAt = x.t end
		end
		return reachedAt ~= nil or hp(stand) <= 40 -- stop pressing
	end)
	local n = #rec.drops
	-- keep pressing: the dummy was set free and cannot be hit for 0.5 s
	local t = os.clock()
	while os.clock() - t < 0.42 do
		act("strike")
		task.wait(0.1)
	end
	rec.stop()
	check("hits in a row reach the 45 limit", reachedAt ~= nil, rec.list())
	check("one combo never takes more than 45", most <= C.fairness.comboDamageCap, most)
	check("at the limit the target is safe for a moment (no hit in 0.4 s)", reachedAt ~= nil and #rec.drops == n, #rec.drops - n)
end
-- helpless: a full combo, then Grip (a 1 s hold) just as the dummy gets up. The hold must be
-- cut short so that the dummy is never helpless for more than 2 s in a row.
set("pet", "GravelHound")
set("cooldowns", true)
settle(stand)
task.wait(1.5)
place(stand, 5)
do
	local rec = watch(stand)
	local gripAt, gripOk
	-- a whole combo with a Full Bloom, which still knocks down: at the speed of D-108 about 2.7 s, so
	-- roughly 0.6 s of the hold still fits under the limit
	set("comboStep", 0)
	set("bloomGap", (C.bloom.from + C.bloom.to) / 2)
	strikeUntil(rec, LAST, 6)
	local down = rec.first("Downed", true)
	if down then
		task.wait(math.max(0, rec.t0 + down.t + C.getUpSeconds - C.petMoves.Grip.windup + 0.06 - os.clock()))
		gripOk = act("petMove")
		gripAt = os.clock() - rec.t0
	end
	task.wait(2.2)
	rec.stop()
	-- join the helpless times; a gap under 0.4 s still counts as "in a row"
	local stun, downNow, since, runStart, lastEnd, longest = false, false, nil, nil, nil, 0
	local stunAfterUp, room = 0, nil
	local upAt = down and rec.first("Downed", false, down.t)
	for _, e in ipairs(rec.ev) do
		local was = stun or downNow
		if e.name == "Stunned" then stun = e.on elseif e.name == "Downed" then downNow = e.on end
		local is = stun or downNow
		if is and not was then
			since = e.t
			if not lastEnd or e.t - lastEnd > C.fairness.helplessGapSeconds then runStart = e.t end
		elseif was and not is then
			lastEnd = e.t
			longest = math.max(longest, e.t - runStart)
			if upAt and since >= upAt.t - 0.01 then stunAfterUp, room = math.max(stunAfterUp, e.t - since), C.fairness.maxHelplessSeconds - (since - runStart) end
		end
	end
	check("Grip was used as the dummy got up", gripOk == true and upAt ~= nil and gripAt ~= nil, gripAt and upAt and string.format("pressed %.2f, up %.2f", gripAt, upAt.t))
	-- exactly what the limit leaves, and clearly less than a full hold
	check("the 1 s hold is cut short by the helpless limit", room ~= nil and near(stunAfterUp, room, 0.1) and stunAfterUp < C.petMoves.Grip.holdSeconds - 0.2, f2(stunAfterUp) .. " of " .. f2(room))
	check("helpless in a row is never above 2 s (and the limit was reached)", longest <= C.fairness.maxHelplessSeconds + 0.12 and longest >= C.fairness.maxHelplessSeconds - 0.15, f2(longest))
end

------------------------------------------------------------------------------------------
-- 5. Pet moves: Grip (also through a block) and Ash Step
------------------------------------------------------------------------------------------
set("cooldowns", true)
settle(blocker)
place(blocker, 6, away * 2)
do
	local t = os.clock()
	repeat task.wait(0.1) until blocker:GetAttribute("Blocking") or os.clock() - t > 3
	local bond0 = state().bond
	local rec = watch(blocker)
	local used = act("petMove")
	task.wait(0.1)
	local again = act("petMove")
	task.wait(1.9)
	rec.stop()
	local on = rec.first("Stunned", true)
	local off = on and rec.first("Stunned", false, on.t)
	check("Grip: the pet move starts", used == true)
	check("Grip: holds the target after its 0.3 s wind-up", on ~= nil and near(on.t, C.petMoves.Grip.windup, 0.12), on and f2(on.t))
	check("Grip: the hold lasts 1 s", on ~= nil and off ~= nil and near(off.t - on.t, C.petMoves.Grip.holdSeconds, 0.12), on and off and f2(off.t - on.t))
	check("Grip: a block does not stop it, and it does no damage", #rec.drops == 0 and hp(blocker) == C.dummies.health, rec.list())
	check("Grip: fills the Bond bar by 0.1", near(state().bond - bond0, C.bond.petMove, 0.001), state().bond - bond0)
	check("Grip: cannot be used again at once", again == false)
	local wait = state().petMoveReadyAt - workspace:GetServerTimeNow()
	check("Grip: ready again after 13 s (Balanced class)", near(wait, C.classes.Balanced.petMoveCooldown - 2, 0.4), f2(wait + 2))
end
set("pet", "AshCrow")
set("cooldowns", true)
settle(stand)
do
	local from = place(stand, 6)
	local used = act("petMove")
	local far, backwards = 0, true
	local t = os.clock()
	while os.clock() - t < 1.5 do
		local delta = (p.Character:GetPivot().Position - from) * Vector3.new(1, 0, 1)
		if delta.Magnitude > far then
			far = delta.Magnitude
			backwards = delta.Unit:Dot(-aim) > 0.9
		end
		task.wait()
	end
	local cloud = game:GetService("ServerStorage").CombatEffectsUnseen:FindFirstChild("AshCloud") -- D-134: the server shapes are unseen now, each device draws the look
	check("Ash Step: the pet move starts", used == true)
	check("Ash Step: the player jumps back about 16 studs", far >= 10 and far <= 24 and backwards, f2(far))
	check("Ash Step: leaves a cloud where they stood", cloud ~= nil and (cloud.Position - from).Magnitude < 4, cloud and f2((cloud.Position - from).Magnitude))
	check("Ash Step: hurts nobody", hp(stand) == C.dummies.health)
end

------------------------------------------------------------------------------------------
-- 6. Moonbond and the two ultimates
------------------------------------------------------------------------------------------
local function ultimate(petId, name, blockedToo)
	set("pet", petId)
	set("cooldowns", true)
	local t = os.clock()
	repeat task.wait(0.1) until state().moonbondUntil == 0 or os.clock() - t > 10
	settle(stand)
	if blockedToo then settle(blocker) end
	place(stand, 10)
	set("bond", 0)
	task.wait(0.5)
	check(name .. ": Moonbond does not start with an empty Bond bar", act("moonbond") == false)
	set("bond", 1)
	local started = act("moonbond")
	local s = state()
	check(name .. ": Moonbond starts with a full bar, lasts 8 s", started == true and near(s.moonbondUntil - workspace:GetServerTimeNow(), C.moonbond.seconds, 0.3) and s.ultimateReady == true and s.bond == 0, f2(s.moonbondUntil - workspace:GetServerTimeNow()))
	task.wait(0.3)
	local rec = watch(stand)
	local recB = blockedToo and watch(blocker)
	local fired = act("moonbond")
	task.wait(2)
	rec.stop()
	local ult = C.ultimates[C.pets[petId].ultimate]
	check(name .. ": the second press fires the ultimate", fired == true and state().ultimateReady == false)
	check(name .. ": hits for " .. ult.damage, rec.list() == tostring(ult.damage), rec.list())
	local hit = rec.drops[1]
	check(name .. ": lands after the " .. ult.windup .. " s warning", hit ~= nil and hit.t >= ult.windup - 0.03 and hit.t <= ult.windup + 0.45, hit and f2(hit.t))
	check(name .. ": knocks the target down", rec.first("Downed", true) ~= nil)
	check(name .. ": cannot be fired twice", act("moonbond") == false)
	if recB then
		recB.stop()
		check(name .. ": a block stops the wave (the Blocking Dummy takes 0)", #recB.drops == 0, recB.list())
	end
end
ultimate("GravelHound", "Pack of Stone", false)
ultimate("AshCrow", "Murder of Crows", true)

------------------------------------------------------------------------------------------
-- 7. Healing starts 8 s after the last hit, 4% a second
------------------------------------------------------------------------------------------
set("pet", "none")
do
	local t = os.clock()
	repeat task.wait(0.1) until state().moonbondUntil == 0 or os.clock() - t > 10
end
settle(stand)
place(stand, 5)
do
	local rec = watch(stand)
	strikeUntil(rec, 1, 2)
	rec.stop()
	local hitAt = os.clock()
	set("health", 60)
	local riseAt, atSeven
	local steps, last = {}, 60
	while os.clock() - hitAt < 12 do
		local h = state().health
		local dt = os.clock() - hitAt
		if dt <= 7.6 then atSeven = h end
		if h ~= last then
			riseAt = riseAt or dt
			table.insert(steps, { t = dt, d = h - last })
			last = h
		end
		task.wait()
	end
	check("no healing in the first 7.6 s after a hit", atSeven == 60, atSeven)
	check("healing starts 8 s after the last hit", riseAt ~= nil and near(riseAt, C.regen.delaySeconds + 0.3, 0.45), riseAt and f2(riseAt))
	-- 4% of 110 a second, given about every half second. Each step is worth the real time
	-- that passed since the step before, so the rate is exact even when a tick runs late.
	local rate = C.maxHealth * C.regen.fractionPerSecond
	local stepOk, worst = #steps >= 5, 0
	for i = 2, #steps do
		local off = math.abs(steps[i].d - rate * (steps[i].t - steps[i - 1].t))
		worst = math.max(worst, off)
		stepOk = stepOk and off <= 0.35 and steps[i].d >= rate * C.regen.stepSeconds - 0.01
	end
	local perSecond = #steps >= 5 and (last - 60 - steps[1].d) / (steps[#steps].t - steps[1].t)
	check("each healing step matches the real time that passed", stepOk, string.format("%d steps, worst %.2f off", #steps, worst))
	check("healing is 4% a second (4.4 health, within 0.15)", perSecond and near(perSecond, rate, 0.15), perSecond and f2(perSecond))
end

------------------------------------------------------------------------------------------
-- 8. The hub is safe: punches hit nobody (D-104: they are only for show), no pet move
------------------------------------------------------------------------------------------
set("health", C.maxHealth)
set("pet", "GravelHound")
set("cooldowns", true)
task.wait(1)
place(stand, 5)
check("in the yard a Strike starts", act("strike") == true)
check("in the yard the player's zone is shown as yard", p:GetAttribute("CombatZone") == "yard", p:GetAttribute("CombatZone"))
task.wait(1.2)
do
	local zones = workspace.NightgardenMap:FindFirstChild("SafeZones_PROVISIONAL", true)
	local hub
	for _, z in ipairs(zones and zones:GetDescendants() or {}) do
		if z:IsA("BasePart") and (not hub or string.find(string.lower(z.Name), "hub")) then hub = z end
	end
	if hub then
		local ground = workspace:Raycast(Vector3.new(hub.Position.X, 300, hub.Position.Z), Vector3.new(0, -600, 0))
		p.Character:PivotTo(CFrame.new(hub.Position.X, (ground and ground.Position.Y or hub.Position.Y) + 5, hub.Position.Z))
		task.wait(1)
		set("foughtAgo", 60)
		set("comboStep", 0)
		task.wait(0.3)
		check("in the hub the player is marked safe", p:GetAttribute("CombatSafe") == true)
		check("in the hub a Strike starts (" .. hub.Name .. ")", act("strike") == true)
		local most = 0
		for _ = 1, LAST - 1 do
			local want = most + 1
			local t = os.clock()
			repeat
				task.wait()
				if state().comboStep == want and not state().busy then break end
			until os.clock() - t > 1.2
			most = math.max(most, state().comboStep)
			if want < LAST - 1 then act("strike") end
		end
		check("punching the air carries the combo on to the hit before the last", most == LAST - 1, most)
		local fourth = act("strike")
		task.wait(0.1)
		local before = state().comboStep
		task.wait(0.5)
		check("the next air punch is the last hit: the combo is over", fourth and before == LAST - 1 and state().comboStep == 0, before .. " then " .. state().comboStep)
		check("air punches are no fight", p:GetAttribute("InCombat") == false and state().health == C.maxHealth)
		check("air punches do not slow you down", p.Character.Humanoid.WalkSpeed >= Config.Movement.safeWalkSpeed - 0.5, p.Character.Humanoid.WalkSpeed)
		act("strike")
		task.wait(0.05)
		check("in the hub a pet move is refused", act("petMove") == false)
		set("bond", 1)
		act("moonbond")
		task.wait(0.2)
		check("in the hub an ultimate is refused", act("moonbond") == false and state().ultimateReady == true)
		check("in the hub no combat zone is shown", p:GetAttribute("CombatZone") == nil, p:GetAttribute("CombatZone"))
	else
		check("a hub safe zone exists on the map", false)
	end
end
-- leave things tidy
set("wallHits", true)
set("pet", "none")
set("bond", 0)
set("health", C.maxHealth)
p.Character:PivotTo(CFrame.new(info.door))

return pass .. " passed, " .. fail .. " failed\n" .. table.concat(out, "\n")
