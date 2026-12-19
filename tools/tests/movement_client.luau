-- datamodel: Client (during a playtest). Stage 12 movement test. Takes about 75 seconds.
-- It presses the real inputs itself (the Input Action System's scriptable bindings), measures
-- the character, and listens to what the server answers. Nothing is saved.
-- Run it on flat open ground, not carrying anything. It returns one PASS / FAIL line per check.
-- Carry test: first run on the SERVER
--     local p = game.Players:GetPlayers()[1]  p:SetAttribute("CarryingFrom", 1)
--     p.Character.Humanoid.WalkSpeed = 30
-- then run this file: it only checks that dodge and slide are refused and that forcing a dash
-- anyway puts the player back. Afterwards clear both on the server (nil, 50).
-- The last four checks need a helper on the SERVER first (it lives only in the playtest);
-- without it they are reported as SKIP:
--     local f = Instance.new("RemoteFunction")  f.Name = "NG_TestHelper"  f.Parent = game.ReplicatedStorage
--     f.OnServerInvoke = function(p, what)
--         local hook = game.ServerStorage:FindFirstChild("MovementTestHook")
--         if what == "state" then return hook and hook:Invoke(p) end
--         if what == "respawn" then p:LoadCharacter() return true end
--         if what == "slow" then -- what picking up a crop does to the walk speed
--             local hum = p.Character.Humanoid  local was = hum.WalkSpeed
--             hum.WalkSpeed = was * 0.6  task.wait(0.2)
--             local state = hook and hook:Invoke(p)
--             hum.WalkSpeed = was  return state
--         end
--         local r = Instance.new("Part")  r.Name = "NG_TestRoof"  r.Anchored = true
--         r.Size = Vector3.new(30, 1, 30)
--         r.Position = p.Character:GetPivot().Position + Vector3.new(0, 40, 0)  r.Parent = workspace
--         return true
--     end
-- Numbers expected come from Config.Movement, so the test follows tuning changes.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Gameplay = game:GetService("ReplicatedStorage").Shared.Gameplay
local Config = require(Gameplay.Config)
local Rules = require(Gameplay.Abilities.MoveRules)
local M = Config.Movement

local player = Players.LocalPlayer
local character = player.Character
local root = character and character:FindFirstChild("HumanoidRootPart")
local hum = character and character:FindFirstChildOfClass("Humanoid")
if not root or not hum then
	return "no character"
end
local module = player.PlayerScripts.Gameplay:FindFirstChild("MovementInput")
if not module then
	return "MovementInput is not installed"
end
require(module).Start() -- does nothing when the game already started it
local moves = module:WaitForChild("NightgardenMoves", 5)
local remote = Gameplay.Remotes:WaitForChild("Move", 5)
local controls = game:GetService("StarterPlayer").PlayerModule.InputContexts.CharacterContext
local moveBinding = controls.MoveAction.ClickToMoveScriptableBinding
local jumpBinding = controls.JumpAction.ClickToMoveScriptableBinding
if not moves or not remote then
	return "movement did not start"
end

local results, fails, skips = {}, 0, 0
local function check(name, ok, detail)
	if not ok then
		fails += 1
	end
	table.insert(results, (if ok then "PASS " else "FAIL ") .. name .. ": " .. detail)
end
local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- what the server says
local refused, putBacks, fx, invulnerable = {}, 0, {}, {}
local backReasons = {} -- why the server put the player back, in order
local connections = {
	remote.OnClientEvent:Connect(function(what, kind, reason, wait)
		if what == "Refused" then
			table.insert(refused, { kind = kind, reason = reason, wait = wait })
		elseif what == "PutBack" then
			putBacks += 1
			table.insert(backReasons, tostring(kind))
		end
	end),
	character:GetAttributeChangedSignal("MoveFx"):Connect(function()
		table.insert(fx, character:GetAttribute("MoveFx"))
	end),
	player:GetAttributeChangedSignal("InvulnerableUntil"):Connect(function()
		table.insert(invulnerable, (player:GetAttribute("InvulnerableUntil") or 0) - workspace:GetServerTimeNow())
	end),
}
local function shown(kind) -- moves of this kind the server approved
	local n = 0
	for _, value in ipairs(fx) do
		if string.sub(value, 1, #kind + 1) == kind .. ":" then
			n += 1
		end
	end
	return n
end
-- Send a request straight to the server (as a changed device would) and return its refusal.
local function askServer(kind)
	local n = #refused
	remote:FireServer(kind)
	local t0 = os.clock()
	while os.clock() - t0 < 1 do
		if #refused > n then
			return refused[#refused]
		end
		task.wait()
	end
	return nil
end
-- The reasons of the put-backs after the first `from` ones, e.g. "speed, speed".
local function reasonsSince(from, only)
	local list, n = {}, 0
	for i = from + 1, #backReasons do
		table.insert(list, backReasons[i])
		if backReasons[i] == only then
			n += 1
		end
	end
	return if #list > 0 then table.concat(list, ", ") else "none", n
end
local function reasonOf(answer)
	return if answer then tostring(answer.reason) else "no answer (approved)"
end

-- inputs. Running picks the side with the most free room, so the test stays in one area.
local SIDES = { Vector2.new(0, 1), Vector2.new(0, -1), Vector2.new(1, 0), Vector2.new(-1, 0) }
local rayParams = RaycastParams.new()
rayParams.FilterDescendantsInstances = { character }
rayParams.RespectCanCollide = true
local function room(side)
	local camera = workspace.CurrentCamera.CFrame
	local dir = flat(camera.LookVector).Unit * side.Y + flat(camera.RightVector).Unit * side.X
	local hit = workspace:Raycast(root.Position, dir * 500, rayParams)
	return if hit then hit.Distance else 500
end
local function run(on)
	local best, most = Vector2.zero, -1
	for _, side in ipairs(SIDES) do
		local free = room(side)
		if on and free > most then
			best, most = side, free
		end
	end
	moveBinding:Fire(best)
	return most
end
local function jump()
	jumpBinding:Fire(true)
	task.wait(0.1)
	jumpBinding:Fire(false)
end
local function tap(name)
	local binding = moves[name].ScriptBinding
	binding:Fire(true)
	task.wait(0.05)
	binding:Fire(false)
end
-- Watch the character for `seconds`: top flat speed, height gained, flat distance, lowest height.
-- `steps` ({ { seconds from the start, function }, ... }) are done while watching.
local function sample(seconds, steps)
	local t0, start = os.clock(), root.Position
	local peak, top, low, nextStep = 0, 0, 0, 1
	while os.clock() - t0 < seconds do
		while steps and steps[nextStep] and os.clock() - t0 >= steps[nextStep][1] do
			task.spawn(steps[nextStep][2])
			nextStep += 1
		end
		Run.PostSimulation:Wait()
		peak = math.max(peak, flat(root.AssemblyLinearVelocity).Magnitude)
		top = math.max(top, root.Position.Y - start.Y)
		low = math.min(low, root.Position.Y - start.Y)
	end
	return peak, top, flat(root.Position - start).Magnitude, low
end
local function finish()
	run(false)
	for _, c in ipairs(connections) do
		c:Disconnect()
	end
	table.insert(results, 1, string.format("%s: %d checks, %d failed, %d skipped", if fails > 0 then "FAILED" elseif skips > 0 then "PASS WITH SKIPS" else "ALL PASS", #results, fails, skips))
	return table.concat(results, "\n")
end
local walk = hum.WalkSpeed
local function tapDodge()
	tap("Dodge")
end
local function tapSlide()
	tap("Slide")
end
-- Turn the character toward the side with the most room (a standing dodge goes where it faces).
local function face()
	local free = run(true)
	task.wait(0.25)
	run(false)
	sample(0.6)
	return free
end

-- Forcing a burst the server did not approve (what a changed device would do).
local function cheatDash(speed, seconds)
	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = attachment
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	push.PrimaryTangentAxis = Vector3.xAxis
	push.SecondaryTangentAxis = Vector3.zAxis
	local look = flat(root.CFrame.LookVector).Unit
	push.PlaneVelocity = Vector2.new(look.X, look.Z) * speed
	push.MaxForce = 1e6
	push.Parent = root
	local before, start = putBacks, root.Position
	task.wait(seconds)
	push:Destroy()
	attachment:Destroy()
	task.wait(1.2)
	return putBacks - before, flat(root.Position - start).Magnitude
end

----------------------------------------------------------------------------------------------
if player:GetAttribute("CarryingFrom") ~= nil then
	-- Carry test (see the top of this file)
	task.wait(1)
	check("carry: server refuses dodge", reasonOf(askServer("Dodge")) == "carrying", "server said " .. reasonOf(refused[#refused]))
	check("carry: server refuses slide", reasonOf(askServer("Slide")) == "carrying", "server said " .. reasonOf(refused[#refused]))
	local before = shown("Dodge")
	local _, _, moved = sample(0.4, { { 0, tapDodge } })
	check("carry: the Dodge key does nothing", shown("Dodge") == before and moved < 3, string.format("moved %.1f studs", moved))
	run(true)
	local peak = sample(1.5)
	run(false)
	check("carry: walking stays slow", peak <= walk + 1.5, string.format("top speed %.1f at walk speed %d", peak, walk))
	face()
	local backs, net = cheatDash(80, 1.5)
	check("carry: forcing a dash is put back", backs >= 1 and net < 80 * 1.5 * 0.6, string.format("put back %d time(s), ended %.1f studs away instead of %.0f", backs, net, 80 * 1.5))
	-- a blink over what the slowed walk allows (the server sees a blink spread over up to
	-- about 0.4 s, so "over" means more than the saved-up distance plus 0.6 s of walking)
	task.wait(2)
	face()
	local before, start = putBacks, root.Position
	local blink = walk * M.server.speedTolerance * (M.server.carryBudgetSeconds + 0.6) + M.server.budgetSlack + 10
	root.CFrame += flat(root.CFrame.LookVector).Unit * blink
	task.wait(2)
	local away = flat(root.Position - start).Magnitude
	check("carry: a blink is put back", putBacks > before and away < 10, string.format("blinked %.0f studs; put back %d time(s) (%s); ended %.1f studs away", blink, putBacks - before, (reasonsSince(before)), away))
	return finish()
end

-- pure rules (no character needed)
do
	local s = Rules.New()
	local air = { grounded = false, carrying = false, speed = walk, walkSpeed = walk }
	local ground = { grounded = true, carrying = false, speed = walk, walkSpeed = walk }
	local carrying = { grounded = true, carrying = true, speed = walk, walkSpeed = walk }
	Rules.Commit(s, "Dodge", 0, air)
	local okAgain, why = Rules.Check(s, "Dodge", 100, air)
	Rules.Landed(s)
	local okLanded = Rules.Check(s, "Dodge", 100, air)
	check("rules: one air dash per air time", not okAgain and why == "used" and okLanded == true, "second air dash: " .. tostring(why) .. "; after landing: " .. tostring(okLanded))
	local c1, c2, c3 = Rules.Check(s, "Dodge", 200, carrying), Rules.Check(s, "Slide", 200, carrying), Rules.Check(s, "DoubleJump", 200, { grounded = false, carrying = true, speed = 0, walkSpeed = walk })
	check("rules: carrying blocks dodge and slide, not the double jump", not c1 and not c2 and c3 == true, string.format("dodge %s, slide %s, double jump %s", tostring(c1), tostring(c2), tostring(c3)))
	local _, whyJump = Rules.Check(s, "DashJump", 300, ground)
	check("rules: no dash-jump without a dodge or slide", whyJump == "window", tostring(whyJump))
end

task.wait(0.5)
-- 1. normal speed
local freeRoom = run(true)
local speed1 = sample(1.5)
run(false)
sample(0.6)
check("normal speed", math.abs(speed1 - walk) <= 1.5, string.format("top speed %.1f (walk speed %d); free room at the start %.0f studs", speed1, walk, freeRoom))

-- 2. normal jump, no double jump by itself
local _, jumpTop = sample(1.1, { { 0, jump } })
check("normal jump", jumpTop > hum.JumpHeight - 1.5 and jumpTop < hum.JumpHeight + 1.5 and shown("DoubleJump") == 0, string.format("height %.1f (JumpHeight %.1f), double jumps %d", jumpTop, hum.JumpHeight, shown("DoubleJump")))

-- 3. double jump: once only
local third
local _, doubleTop = sample(2, {
	{ 0, jump },
	{ 0.3, jump },
	{ 0.65, jump }, -- third press: nothing
	{ 0.7, function()
		third = askServer("DoubleJump") -- and straight to the server: refused
	end },
})
check("double jump works", doubleTop > jumpTop + 4 and shown("DoubleJump") == 1, string.format("height %.1f against %.1f for one jump; server approved %d", doubleTop, jumpTop, shown("DoubleJump")))
check("double jump once per air time", reasonOf(third) == "used" and doubleTop < hum.JumpHeight + M.doubleJump.height + 2, string.format("third jump: server said %s; height stayed %.1f", reasonOf(third), doubleTop))
sample(0.5)

-- 4. dodge on the ground, standing still
face()
local dodgeAt = os.clock()
local dodgesBefore = shown("Dodge")
local dodgePeak, _, dodgeDist = sample(M.dodge.seconds, { { 0, tapDodge } })
local _, _, dodgeDrift = sample(0.6)
local reach = M.dodge.speed * M.dodge.seconds
check("dodge burst", math.abs(dodgeDist - reach) <= 4 and dodgeDrift <= 8, string.format("%.1f studs in %.2f s (expected %.0f), top speed %.1f, %.1f more while stopping", dodgeDist, M.dodge.seconds, reach, dodgePeak, dodgeDrift))
local window = invulnerable[#invulnerable]
check("dodge: cannot-be-hit window set by the server", shown("Dodge") == dodgesBefore + 1 and window ~= nil and window > 0 and window <= M.dodge.invulnerableSeconds + 0.01, string.format("InvulnerableUntil was %.3f s ahead of server time when it arrived (window %.2f s)", window or -1, M.dodge.invulnerableSeconds))
local _, _, again = sample(0.3, { { 0, tapDodge } }) -- again at once: on cooldown
local cooling = askServer("Dodge")
check("dodge cooldown", again < 2 and shown("Dodge") == dodgesBefore + 1 and reasonOf(cooling) == "cooldown", string.format("second press moved %.1f studs; server said %s, %.1f s left (cooldown %.1f s)", again, reasonOf(cooling), cooling and cooling.wait or -1, M.dodge.cooldown))

-- 5. slide: only while running
local slidesBefore = shown("Slide")
tap("Slide")
sample(0.3)
check("slide needs a run-up", shown("Slide") == slidesBefore, "standing still: slides approved " .. (shown("Slide") - slidesBefore))
run(true)
sample(0.8)
local slidePeak, _, slideDist = sample(M.slide.seconds, { { 0, tapSlide } })
local afterSlide = sample(0.5)
local slideReach = (M.slide.startSpeed + M.slide.endSpeed) / 2 * M.slide.seconds
check("slide", shown("Slide") == slidesBefore + 1 and math.abs(slidePeak - M.slide.startSpeed) <= 4 and math.abs(slideDist - slideReach) <= 6, string.format("%.1f studs in %.1f s (expected %.0f), top speed %.1f", slideDist, M.slide.seconds, slideReach, slidePeak))
check("slide ends at normal speed", afterSlide <= walk + 1.5, string.format("top speed in the half second after: %.1f", afterSlide))
tap("Slide")
sample(0.2)
local slideCooling = askServer("Slide")
check("slide cooldown", shown("Slide") == slidesBefore + 1 and reasonOf(slideCooling) == "cooldown", string.format("server said %s, %.1f s left (cooldown %.1f s)", reasonOf(slideCooling), slideCooling and slideCooling.wait or -1, M.slide.cooldown))
run(false)

-- 6. dodge again after its cooldown
sample(0.6)
face()
task.wait(math.max(0, M.dodge.cooldown + 0.1 - (os.clock() - dodgeAt)))
dodgeAt = os.clock()
local _, _, dodge2 = sample(M.dodge.seconds, { { 0, tapDodge } })
check("dodge ready again after the cooldown", math.abs(dodge2 - reach) <= 4 and shown("Dodge") == dodgesBefore + 2, string.format("%.1f studs", dodge2))
sample(0.6)

-- 7. dash-jump: Jump during a slide
task.wait(M.slide.cooldown)
run(true)
sample(0.8)
task.spawn(tapSlide)
task.wait(0.25)
local leapPeak, leapTop, leapDist = sample(0.54, { { 0, jump } }) -- 0.54 s: one normal jump's time in the air
sample(1)
run(false)
check("dash-jump", shown("DashJump") == 1 and math.abs(leapPeak - M.dashJump.speed) <= 4 and leapTop > hum.JumpHeight - 1.5 and leapDist > walk * 0.54 + 3, string.format("top speed %.1f (expected %d), rose %.1f, %.1f studs in the air against %.1f for a running jump", leapPeak, M.dashJump.speed, leapTop, leapDist, walk * 0.54))
sample(0.5)
local noChain = askServer("DashJump")
check("dash-jump cannot be repeated", reasonOf(noChain) == "window" or reasonOf(noChain) == "air", "server said " .. reasonOf(noChain))

-- 8. air dash: Dodge in the air holds its height
face()
task.wait(math.max(0, M.dodge.cooldown + 0.1 - (os.clock() - dodgeAt)))
task.spawn(jump)
task.wait(0.3)
local _, airTop, airDist, airLow = sample(M.dodge.seconds, { { 0, tapDodge } })
check("air dash", shown("Dodge") == dodgesBefore + 3 and math.abs(airDist - reach) <= 4 and airTop - airLow < 1.5, string.format("%.1f studs sideways, height changed %.1f", airDist, airTop - airLow))
sample(1.5)

-- 9. carrying (this device's own check; the server's check is the carry test above)
task.wait(M.dodge.cooldown)
player:SetAttribute("CarryingFrom", 1)
local carryBefore = shown("Dodge")
local _, _, carried = sample(0.3, { { 0, tapDodge } })
player:SetAttribute("CarryingFrom", nil)
check("carrying: Dodge key does nothing", shown("Dodge") == carryBefore and carried < 2, string.format("moved %.1f studs", carried))

-- 10. still 50, Sprint and Crouch still off, nobody was put back
run(true)
local speed2 = sample(1.5)
run(false)
sample(0.6)
check("normal speed afterwards", math.abs(speed2 - walk) <= 1.5, string.format("top speed %.1f", speed2))
local abilities = character:FindFirstChild("Abilities", true)
local off = {}
for _, name in ipairs(M.disabledAbilities) do
	local ability = abilities and abilities:FindFirstChild(name)
	local state = ability and ability:FindFirstChild("SyncedState")
	table.insert(off, name .. "=" .. (if not ability then "absent" elseif state and state:GetAttribute("Enabled") == false then "off" else "ON"))
end
local offText = table.concat(off, ", ")
check("Sprint and Crouch off", not string.find(offText, "ON"), offText)
check("fair play was never put back", putBacks == 0, putBacks .. " put-backs, refusals: " .. #refused)

-- 11. a changed device: forced speed and forced height are put back
face()
local backs, net = cheatDash(120, 2)
check("speed hack is put back", backs >= 1 and net < 120, string.format("put back %d time(s); ended %.1f studs away instead of 240", backs, net))
task.wait(1.5)
local before, ground = putBacks, root.Position.Y
local highest = 0
local t0 = os.clock()
while os.clock() - t0 < 2 do
	Run.PreSimulation:Wait()
	local v = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(v.X, 40, v.Z)
	highest = math.max(highest, root.Position.Y - ground)
end
task.wait(1.5)
check("fly hack is put back", putBacks > before and highest < 60, string.format("put back %d time(s) (%s); reached %.1f studs instead of 80", putBacks - before, (reasonsSince(before)), highest))

-- 12. a changed device moves itself 120 studs in one go
task.wait(1.5)
face()
do
	local from, start = putBacks, root.Position
	root.CFrame += flat(root.CFrame.LookVector).Unit * 120
	task.wait(2)
	local away = flat(root.Position - start).Magnitude
	check("device teleport is put back", putBacks > from and away < 10, string.format("put back %d time(s) (%s); ended %.1f studs away instead of 120", putBacks - from, (reasonsSince(from)), away))
end

-- 13. hovering 10 studs up for 5 s while asking for air jumps all the time
task.wait(1.5)
do
	local from, floor = putBacks, root.Position.Y
	local jumps = shown("DoubleJump")
	local started, sum, n, nextAsk = os.clock(), 0, 0, 0
	while os.clock() - started < 5 do
		Run.PreSimulation:Wait()
		local y = root.Position.Y - floor
		root.AssemblyLinearVelocity = Vector3.new(0, math.clamp((10 - y) * 8, -30, 30), 0)
		sum += y
		n += 1
		if os.clock() >= nextAsk then
			nextAsk = os.clock() + 0.35
			remote:FireServer("DoubleJump")
		end
	end
	task.wait(1.5)
	local reasons, hovers = reasonsSince(from, "hover")
	local airJumps = shown("DoubleJump") - jumps
	check("hover is put back", hovers >= 1 and airJumps <= (putBacks - from) + 1, string.format("5 s at a mean height of %.1f studs: put back %d time(s) (%s); air jumps approved %d of %d asked", sum / math.max(n, 1), putBacks - from, reasons, airJumps, math.ceil(5 / 0.35)))
end

-- 14 to 17 need the server helper (see the top of this file)
local helper = game:GetService("ReplicatedStorage"):FindFirstChild("NG_TestHelper")
if not helper then
	skips += 4
	for _, name in ipairs({ "unused dodges are not saved up", "slowing down cuts the saved-up distance", "teleport onto a roof", "respawn" }) do
		table.insert(results, "SKIP " .. name .. ": no server helper")
	end
	return finish()
end

-- 14. saved-up moves: dodges the server approved but the device never made must not add up.
-- (A blink cannot test this: the server sees a blink spread over up to about 0.4 s. So the
-- helper reads the distance the server has saved up for this player.)
task.wait(M.dodge.cooldown + 1.5)
do
	local approved = shown("Dodge")
	local rest = helper:InvokeServer("state")
	remote:FireServer("Dodge")
	local fresh = helper:InvokeServer("state")
	for _ = 1, 3 do -- the extra distance is gone again within 0.15 s: catch it while it is there
		local again = helper:InvokeServer("state")
		if fresh and again and again.budget > fresh.budget then
			fresh = again
		end
	end
	task.wait(M.dodge.cooldown + 0.1)
	remote:FireServer("Dodge")
	task.wait(1)
	local later = helper:InvokeServer("state")
	if not rest or not fresh or not later then
		check("unused dodges are not saved up", false, "the server has no MovementTestHook")
	else
		check("unused dodges are not saved up", shown("Dodge") == approved + 2 and fresh.budget > rest.cap and later.budget <= later.cap + 0.01, string.format("saved-up distance: %.1f standing (limit %.1f), %.1f right after an unused dodge, %.1f one second after the second one", rest.budget, rest.cap, fresh.budget, later.budget))
	end
	-- 15. picking up a crop slows the walk: nothing saved up at full speed may be kept
	local slowed = helper:InvokeServer("slow")
	if not later or not slowed then
		check("slowing down cuts the saved-up distance", false, "the server has no MovementTestHook")
	else
		check("slowing down cuts the saved-up distance", slowed.cap < later.cap and slowed.budget <= slowed.cap + 0.01, string.format("%.1f at walk speed %d; 0.2 s after slowing to %d: %.1f (limit %.1f)", later.budget, walk, walk * 0.6, slowed.budget, slowed.cap))
	end
end

-- 16. a changed device puts itself on a roof 40 studs straight up
task.wait(1.5)
do
	helper:InvokeServer("roof")
	local roof = workspace:WaitForChild("NG_TestRoof", 5)
	if not roof then
		check("teleport onto a roof is put back", false, "the roof did not appear")
	else
		task.wait(0.5)
		local from, floor = putBacks, root.Position.Y
		local standing = root.Size.Y / 2 + hum.HipHeight
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = root.CFrame.Rotation + Vector3.new(root.Position.X, roof.Position.Y + roof.Size.Y / 2 + standing, root.Position.Z)
		task.wait(0.15)
		local reached = root.Position.Y - floor
		task.wait(2)
		local reasons, heights = reasonsSince(from, "height")
		check("teleport onto a roof is put back", heights >= 1 and root.Position.Y - floor < 3, string.format("stood %.1f studs up on the roof; put back %d time(s) (%s); now %.1f studs above the start", reached, putBacks - from, reasons, root.Position.Y - floor))
	end
end

-- 17. respawn: nobody is put back for spawning, and the moves work on the new character
task.wait(1.5)
do
	local from = putBacks
	local fresh
	local added = player.CharacterAdded:Connect(function(model)
		fresh = model
	end)
	task.spawn(function()
		helper:InvokeServer("respawn")
	end)
	local t0 = os.clock()
	while not fresh and os.clock() - t0 < 8 do
		task.wait(0.1)
	end
	added:Disconnect()
	local newRoot = fresh and fresh:WaitForChild("HumanoidRootPart", 5)
	if not newRoot then
		check("respawn", false, "no new character")
	else
		task.wait(4)
		local quiet = putBacks - from
		local floor, top = newRoot.Position.Y, 0
		task.spawn(function()
			jump()
			task.wait(0.2)
			jump()
		end)
		local t1 = os.clock()
		while os.clock() - t1 < 1.9 do
			Run.PostSimulation:Wait()
			top = math.max(top, newRoot.Position.Y - floor)
		end
		local said = tostring(fresh:GetAttribute("MoveFx"))
		check("respawn", quiet == 0 and putBacks == from and top > jumpTop + 4 and string.sub(said, 1, 11) == "DoubleJump:", string.format("put-backs in the 4 s after spawning: %d; double jump on the new character %.1f studs, server said %s", quiet, top, said))
	end
end
return finish()
