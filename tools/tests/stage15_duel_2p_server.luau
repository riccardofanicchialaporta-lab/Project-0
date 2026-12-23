-- datamodel: Server of a TWO or THREE player test (three also tests an owner who leaves). Start it from Edit (UseTestStore must be true):
--   task.spawn(function() game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(3, "stage15") end)
-- then run this in the new Studio instance whose focused datamodel is Server (list_roblox_studios).
-- Stage 15: real steals between two players, thief speed (30% slower), the offer, the raid duel
-- (owner wins, thief wins, overtime, tie, leaving), prizes, protection, ban, Raid Recovery, hidden name.
local Land = require(game:GetService("ReplicatedStorage").Shared.Gameplay.FarmLand) local function soil(l, i) local cf = Land.World(l, Land.Spot(i)) return { CFrame = cf, Position = cf.Position } end -- D-130: the usual place of plant i
local H = game:GetService("HttpService")
local Players = game:GetService("Players")
local hook = game:GetService("ServerStorage").GameplayTestHook
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local D, S, M = Config.Duel, Config.Steal, Config.Movement
local list = Players:GetPlayers()
table.sort(list, function(a, b) return a.Name < b.Name end)
local owner, thief = list[1], list[2]
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
end
local function call(...) return hook:Invoke(...) end
local function data(p) return H:JSONDecode(call("Data", p)) end
local function code(r) return type(r) == "table" and (tostring(r.ok) .. "/" .. tostring(r.code)) or tostring(r) end
local function root(p) return p.Character.HumanoidRootPart end
local function hum(p) return p.Character:FindFirstChildOfClass("Humanoid") end
local function near(a, b, e) return math.abs(a - b) <= (e or 0.15) end
local function untilTrue(f, seconds)
	local t = os.clock()
	while os.clock() - t < seconds do
		if f() then return true end
		task.wait(0.05)
	end
	return f()
end
local function bag(p) local n = 0 for _, s in pairs(data(p).economy.inventory) do n += s.count end return n end

local function main()
for _, p in ipairs(list) do
	if call("ResetProfile", p) ~= true then error("STOPPED: real saving is on.") end
end
untilTrue(function() return call("Data", owner) ~= nil and call("Data", thief) ~= nil and owner:GetAttribute("CropPlotId") and thief:GetAttribute("CropPlotId") end, 10)
for _, p in ipairs(list) do
	call("TutorialSkip", p)
	call("SetLevel", p, 10)
	call("GiveSeeds", p, "Emberroot", 10)
	call("StealReset", p)
	call("CombatSet", p, "own", true)
end
local plot = owner:GetAttribute("CropPlotId")
local lot = workspace.NightgardenMap.CropFarmDistrict:FindFirstChild(string.format("CropPlot_%02d", plot))
local tile = soil(lot, 1)
local function ripe()
	if not data(owner).farming.tiles["1"] then
		tile = soil(lot, 1)
		call("TryPlant", owner, plot, 1, "Emberroot")
		owner.Character:PivotTo(tile.CFrame + Vector3.new(0, 4, 3))
		task.wait(0.3)
		call("TryPlant", owner, plot, 1, "Emberroot")
	end
	call("SetTileMutation", owner, 1, "None", "Giant")
	call("SetTileReadyNow", owner, 1)
	local part = lot.PlantingTiles:FindFirstChild("Tile_1")
	if part then tile = { CFrame = part.CFrame } end -- D-132: the first ripe crop stands at Config.Tutorial.ripeSpot, not at spot 1
	return data(owner).farming.tiles["1"] ~= nil
end
local function stand(p) p.Character:PivotTo(tile.CFrame + Vector3.new(0, 4, -4)) task.wait(0.4) end
local function grab()
	call("StealReset", thief)
	stand(thief)
	call("StealHold", thief, plot, 1)
	task.wait(S.holdSeconds + 0.1)
	return call("StealTry", thief, plot, 1)
end
-- after a duel: standing at their own farm, alive, free to move, and still there a moment later
local function homeAgain(name)
	untilTrue(function() return call("Duel", owner).phase == nil end, 9)
	local bodies = { owner.Character, thief.Character }
	task.wait(1.5)
	for i, p in ipairs({ owner, thief }) do
		local part = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local land = workspace.NightgardenMap.CropFarmDistrict:FindFirstChild(string.format("CropPlot_%02d", p:GetAttribute("CropPlotId")))
		local far = part and ((part.Position - land:GetPivot().Position) * Vector3.new(1, 0, 1)).Magnitude or math.huge
		check(name .. ": " .. (if i == 1 then "owner" else "thief") .. " is really home", part ~= nil and not part.Anchored and hum(p).Health > 0 and p.Character == bodies[i] and far < 80 and math.abs(part.Position.Y) < 60, math.floor(far))
	end
end
local function crops() -- this farm's one Giant crop is always in exactly one place
	local n = data(owner).farming.tiles["1"] and 1 or 0
	return n
end

-- 1. the rules card, then a real steal
check("setup: a ripe Giant crop", ripe())
local r = grab()
check("first steal ever: the rules card comes first", r.ok == false and r.code == "rules" and crops() == 1, code(r))
call("Lesson", thief, "duelRules", true)
local crow = call("GivePet", thief, "AshCrow")
crow = type(crow) == "string" and crow or nil
for id, pet in pairs(data(thief).pets.owned) do if pet.species == "AshCrow" then crow = id end end
call("Equip", thief, crow)
call("SetPetLevel", thief, crow, 15, 3)
task.wait(0.5)
r = grab()
check("the steal works", r.ok == true, code(r))
check("the crop left the farm and is carried", crops() == 0 and call("IsCarrying", thief) == true)

-- 2. 30% slower, walking and running
thief.Character:PivotTo(tile.CFrame + Vector3.new(0, 4, -4))
thief:SetAttribute("Sprinting", false)
check("thief walks at 70%", untilTrue(function() return near(hum(thief).WalkSpeed, M.walkSpeed * 0.7) end, 1.5), hum(thief).WalkSpeed)
thief:SetAttribute("Sprinting", true)
check("thief runs at 70%", untilTrue(function() if thief:GetAttribute("Sprinting") ~= true then thief:SetAttribute("Sprinting", true) end return near(hum(thief).WalkSpeed, M.sprintSpeed * 0.7) end, 2), hum(thief).WalkSpeed)
thief:SetAttribute("Sprinting", false)
check("the owner keeps the normal speed", near(hum(owner).WalkSpeed, M.walkSpeed) or near(hum(owner).WalkSpeed, M.sprintSpeed) or near(hum(owner).WalkSpeed, M.safeWalkSpeed), hum(owner).WalkSpeed)

-- 3. the offer, and bad answers
local d = call("Duel", owner)
check("the owner has an offer, the thief has none", d.offer ~= nil and call("Duel", thief).offer == nil)
check("wrong number refused", call("DuelAct", owner, "accept", d.offer + 99).code == "gone")
task.wait(0.35)
check("nonsense refused", call("DuelAct", owner, "accept", 0 / 0).code == "bad_request" and call("DuelAct", owner, "win", d.offer).code == "bad_request")
check("the thief cannot accept for the owner", call("DuelAct", thief, "accept", d.offer).code == "gone")
local coinsBefore, xpBefore = data(owner).economy.coins, data(owner).progression.xp
call("CombatSet", owner, "health", 80)
r = call("DuelAct", owner, "accept", d.offer)
check("accepting starts the duel", r.ok == true, code(r))
d = call("Duel", owner)
check("both are in it, hits do not count yet", d.phase == "intro" and d.live == false and owner:GetAttribute("InDuel") and thief:GetAttribute("InDuel"))
check("the thief's hands are free, the crop is nowhere else", call("IsCarrying", thief) == false and crops() == 0 and bag(thief) == 0)
check("the farm is protected meanwhile", call("PlotInfo", owner).protectedLeft > 100)
check("no teleport out of a duel", call("Travel", owner, "farm").code == "busy")
check("no strike during the countdown", call("CombatAct", owner, "strike", nil) == false)
untilTrue(function() return call("Duel", owner).live end, 8)
local a, b = root(owner), root(thief)
check("both stand at their starting places", math.abs((a.Position - d.centre).Z - D.startStuds) < 3 and math.abs((b.Position - d.centre).Z + D.startStuds) < 3, d.ground .. " " .. tostring(a.Position))
check("full health for both", call("CombatState", owner).health == 110 and call("CombatState", thief).health == 110, call("CombatState", owner).health)
check("thief at normal speed in the duel", untilTrue(function() return near(hum(thief).WalkSpeed, M.walkSpeed) end, 2), hum(thief).WalkSpeed)

-- one side hits the other with real strikes until they are out
local function beat(winner, loser, health)
	if health then call("CombatSet", loser, "health", health) end
	local t = os.clock()
	while os.clock() - t < 70 and call("Duel", winner).phase == "fight" do
		local w, l = root(winner), root(loser)
		local dir = (l.Position - w.Position) * Vector3.new(1, 0, 1)
		if dir.Magnitude > 7 or dir.Magnitude < 1 then
			local c = call("Duel", winner).centre
			loser.Character:PivotTo(CFrame.new(c + Vector3.new(8, 3.2, 3)))
			winner.Character:PivotTo(CFrame.lookAt(c + Vector3.new(8, 3.2, -2), c + Vector3.new(8, 3.2, 3)))
			task.wait(0.15)
			dir = Vector3.zAxis
		end
		call("CombatAct", winner, "strike", dir.Unit)
		task.wait(0.12)
	end
	return call("Duel", winner).phase
end
-- XP is only for a real fight (D-123): the thief must have hit back at least once
local function hitOnce(from, to)
	local t = os.clock()
	while os.clock() - t < 10 and call("CombatState", to).health >= 110 do
		local c = call("Duel", from).centre
		to.Character:PivotTo(CFrame.new(c + Vector3.new(8, 3.2, 3)))
		from.Character:PivotTo(CFrame.lookAt(c + Vector3.new(8, 3.2, -2), c + Vector3.new(8, 3.2, 3)))
		task.wait(0.15)
		call("CombatAct", from, "strike", Vector3.zAxis)
		task.wait(0.4)
	end
	return call("CombatState", to).health < 110
end
check("the thief hits back once", hitOnce(thief, owner), call("CombatState", owner).health)
beat(owner, thief, 110)
check("real hits decide it (110 health)", call("Duel", owner).phase == "over")
local dd = data(owner)
check("owner won: the crop is back on its tile", crops() == 1 and bag(thief) == 0)
check("owner won: Coins and XP", dd.economy.coins > coinsBefore and (dd.progression.xp ~= xpBefore), dd.economy.coins - coinsBefore)
check("owner won: counted for today", dd.social.duels.wins == 1)
check("Raid Recovery: Ash Crow rests 5 minutes", call("PetRest", thief, crow) > 290, call("PetRest", thief, crow))
check("ended: both home, ground gone", untilTrue(function() return call("Duel", owner).count == 0 end, 8) and owner:GetAttribute("InDuel") == nil and not workspace:FindFirstChild("DuelGround_1"))
task.wait(0.3)
check("no free heal: the owner has at most the 80 from before", call("CombatState", owner).health <= 80.5, call("CombatState", owner).health)
check("the thief has 30 health", near(call("CombatState", thief).health, 30, 1), call("CombatState", thief).health)
check("the farm is safe for 5 minutes", near(call("PlotInfo", owner).protectedLeft, D.protectSeconds, 12), call("PlotInfo", owner).protectedLeft)
homeAgain("after round 1")
local why = call("StealBlocker", thief, plot)
check("a beaten thief cannot steal", type(why) == "string" and string.find(why, "lost a duel") ~= nil, why)
check("the resting pet does not fight beside them", untilTrue(function() return call("CombatState", thief).pet == "" end, 3), call("CombatState", thief).pet)

-- 4. the thief wins
check("second round: ripe crop", ripe())
r = grab()
d = call("Duel", owner)
check("steal again after the reset", r.ok and d.offer ~= nil, code(r))
local seeds = data(owner).farming.seeds.Emberroot or 0
local had = bag(thief)
r = call("DuelAct", owner, "accept", d.offer)
untilTrue(function() return call("Duel", owner).live end, 8)
beat(thief, owner, 20)
check("thief won: the crop is in the bag, once", crops() == 0 and bag(thief) > had, bag(thief) - had)
check("thief won: the owner got the seed back", (data(owner).farming.seeds.Emberroot or 0) == seeds + 1)
homeAgain("after round 2")

-- 5. overtime: walls, props, health runs out; a tie goes to the owner
check("third round: ripe crop", ripe())
r = grab()
d = call("Duel", owner)
r = call("DuelAct", owner, "accept", d.offer)
untilTrue(function() return call("Duel", owner).live end, 8)
call("DuelSkip", owner, D.fightSeconds)
task.wait(3)
d = call("Duel", owner)
check("overtime: the walls move in", d.half < 44 and d.half > 35, d.half)
call("DuelSkip", owner, 12)
task.wait(0.4)
d = call("Duel", owner)
check("overtime: the props are gone", d.props == 0 and d.half < 30, d.half)
call("DuelSkip", owner, 16)
task.wait(0.6)
d = call("Duel", owner)
local function inside(p) local o = root(p).Position - d.centre return math.abs(o.X) <= d.half + 1.6 and math.abs(o.Z) <= d.half + 1.6 end
check("overtime: 20 x 20 at the end, both inside", near(d.half, 10, 0.2) and inside(owner) and inside(thief), d.half)
call("CombatSet", owner, "health", 6)
call("CombatSet", thief, "health", 6)
check("health runs out: it ends by itself", untilTrue(function() return call("Duel", owner).phase == "over" end, 6))
check("both fell: the owner wins", crops() == 1)
homeAgain("after overtime")

-- 6. settings, the name, the chase drop, no answer
call("DuelOffers", owner, false)
ripe()
r = grab()
check("duel offers switched off: no offer", r.ok and call("Duel", owner).offer == nil)
call("DuelOffers", owner, true)
-- chase: the owner knocks the crop out of the thief's hands
call("StealReset", owner)
local back = false
local t = os.clock()
while os.clock() - t < 10 and call("IsCarrying", thief) do
	local w, l = root(owner), root(thief)
	if (w.Position - l.Position).Magnitude > 6 then
		owner.Character:PivotTo(CFrame.lookAt(l.Position + Vector3.new(0, 0, 5), l.Position))
		task.wait(0.1)
	end
	call("CombatAct", owner, "strike", ((root(thief).Position - root(owner).Position) * Vector3.new(1, 0, 1)).Unit)
	task.wait(0.12)
end
check("the chase still works: the crop goes home", crops() == 1 and not call("IsCarrying", thief))
check("Raid Recovery after a failed chase too", call("PetRest", thief, crow) > 290, call("PetRest", thief, crow))
task.wait(9) -- until both are out of the fight
call("HidePet", thief, "AshCrow", true)
ripe()
r = grab()
check("a hiding pet hides the name", r.ok and call("ShownName", thief) == "An unknown raider", call("ShownName", thief))
check("the offer is there", call("Duel", owner).offer ~= nil)
check("no answer: the offer ends by itself", untilTrue(function() return call("Duel", owner).offer == nil end, D.offerSeconds + 2))
check("... and no duel started", call("Duel", owner).count == 0 and call("IsCarrying", thief) == true)
call("HidePet", thief, "AshCrow", false)

-- 7. leaving the game in a duel counts as losing it
thief.Character:PivotTo(workspace.NightgardenMap.CropFarmDistrict:FindFirstChild(string.format("CropPlot_%02d", thief:GetAttribute("CropPlotId"))):GetPivot() + Vector3.new(0, 5, 0))
check("the thief reaches home: the crop is delivered", untilTrue(function() return not call("IsCarrying", thief) end, 5))
ripe()
r = grab()
if not r.ok then task.wait(1.5) r = grab() end -- the movement check may put a teleported test player back once
d = call("Duel", owner)
r = call("DuelAct", owner, "accept", d.offer)
check("leaving: the duel starts", r.ok == true, code(r))
untilTrue(function() return call("Duel", owner).live end, 8)
local winsBefore = data(owner).social.duels.wins
thief:Kick("test")
check("the thief left: the crop is back and the owner won", untilTrue(function() return crops() == 1 end, 8) and data(owner).social.duels.wins == winsBefore + 1)
if list[3] then
	thief = list[3]
	call("Lesson", thief, "duelRules", true)
	homeAgain("after the thief left")
	ripe()
	r = grab()
	d = call("Duel", owner)
	r = call("DuelAct", owner, "accept", d.offer)
	check("a third player: the duel starts", r.ok == true, code(r))
	untilTrue(function() return call("Duel", owner).live end, 8)
	local before3 = bag(thief)
	owner:Kick("test")
	check("the owner left: the thief has the crop, once", untilTrue(function() return bag(thief) > before3 end, 8), bag(thief) - before3)
	owner = thief
	homeAgain("after the owner left")
	check("no duel ground is left", not workspace:FindFirstChild("DuelGround_1") and not workspace:FindFirstChild("DuelGround_2"))
end
end
local ok, err = xpcall(main, debug.traceback)
check("the test ran to its end", ok, if ok then nil else err)
table.insert(out, 1, string.format("stage15_duel_2p: %d passed, %d failed", pass, fail))
return table.concat(out, "\n")
