-- datamodel: Server of a THREE player test. Start it from Edit (UseTestStore must be true):
--   task.spawn(function() game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(3, "stage23") end)
-- then run this in the new Studio instance whose focused datamodel is Server (list_roblox_studios).
-- Stage 23 (SUCCESS_PLAN B7, A7, D-112): friends on your farm. Invite, accept, no thanks, block,
-- invites that run out, spam limits, Helper and Manager rights, the 4-helper limit, remove and
-- send away in the middle of an action, a stale prompt, helpers never steal from or earn for
-- themselves on the farm they help, and the owner leaving (the LAST part: the owner quits).
local Land = require(game:GetService("ReplicatedStorage").Shared.Gameplay.FarmLand) local function soil(l, i) local cf = Land.World(l, Land.Spot(i)) return { CFrame = cf, Position = cf.Position } end -- D-130: the usual place of plant i
local H = game:GetService("HttpService")
local Players = game:GetService("Players")
local hook = game:GetService("ServerStorage").GameplayTestHook
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local R = Config.FarmRoles
local list = Players:GetPlayers()
table.sort(list, function(x, y) return x.Name < y.Name end)
local a, b, c = list[1], list[2], list[3] -- a owns the farm; b and c are friends
local out, pass, fail = {}, 0, 0
local r2
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
end
local function call(...) return hook:Invoke(...) end
local function data(p) return H:JSONDecode(call("Data", p)) end
local function code(r) return type(r) == "table" and (tostring(r.ok) .. "/" .. tostring(r.code)) or tostring(r) end
local function is(r, c0) return type(r) == "table" and r.code == c0 end
local function root(p) return p.Character.HumanoidRootPart end
-- every role request waits out the server's own limit (roles 0.5 s, answers 0.3 s)
local function role(p, action, target, roleName, owner)
	task.wait(0.6)
	return call("RoleDo", p, action, target, roleName, owner)
end
local function answer(p, id, accept)
	task.wait(0.4)
	return call("RoleAnswer", p, id, accept)
end
local function snap(p) return H:JSONDecode(call("RoleSnapshot", p)) end
local function roleOf(owner, p) return call("RoleOf", owner, p) end
local function bag(p) local n = 0 for _, s in pairs(data(p).economy.inventory) do n += s.count end return n end
-- invite and accept in one go (the asker may be a Manager of `owner`)
local function join(asker, target, roleName, owner)
	local r = role(asker, "invite", target, roleName, owner)
	local id = call("RoleOpenInvite", target)
	local r2 = id and answer(target, id, true)
	return r.ok and r2 and r2.ok, code(r) .. " " .. code(r2)
end
local function clearRoles()
	for uid in pairs(data(a).farming.roles) do
		call("SetRoleRaw", a, uid, nil)
	end
	call("RolePassTime", a, 3600) -- old invites, gaps, "no thanks" and sent-away times end
end

local function main()
for _, p in ipairs(list) do
	if call("ResetProfile", p) ~= true then error("STOPPED: real saving is on.") end
end
local t0 = os.clock()
while os.clock() - t0 < 10 and not (call("Data", a) and call("Data", b) and call("Data", c) and a:GetAttribute("CropPlotId") and b:GetAttribute("CropPlotId")) do task.wait(0.1) end
for _, p in ipairs(list) do
	call("TutorialSkip", p)
	call("SetLevel", p, 10)
	call("StealReset", p)
end
call("GiveSeeds", a, "Emberroot", 20)
call("PlantSeed", a, "Emberroot")
call("RolePassTime", a, 3600)
local plot = a:GetAttribute("CropPlotId")
local lot = workspace.NightgardenMap.CropFarmDistrict:FindFirstChild(string.format("CropPlot_%02d", plot))
-- a new farm starts with a crop on some tiles: use the first empty starter tile
local T = 1
for i = 1, 9 do if data(a).farming.tiles[tostring(i)] == nil then T = i break end end
local U = T
for i = T + 1, 9 do if data(a).farming.tiles[tostring(i)] == nil then U = i break end end
local tile = soil(lot, T)
local centre = lot:FindFirstChild("Starter_60x60", true).Position
local function onFarm(p) p.Character:PivotTo(tile.CFrame + Vector3.new(0, 4, -4)) task.wait(0.3) end
local function flat(p) return ((root(p).Position - centre) * Vector3.new(1, 0, 1)).Magnitude end
local function outside(p) return Land.Outside(lot, root(p).Position) end

-- 1. invite and accept
local r = role(a, "invite", b, "Helper")
check("invite: the owner invites b as Helper", r.ok and r.code == "invited", code(r))
local id = call("RoleOpenInvite", b)
check("invite: b has an open invite", type(id) == "string", id)
check("answer: a wrong id is refused", is(answer(b, "99999", true), "expired"))
check("answer: a strange answer is refused", is(answer(b, id, 7), "bad_request"))
check("answer: c cannot answer b's invite", is(answer(c, id, true), "expired") and call("RoleOpenInvite", b) == id)
r = answer(b, id, true)
check("accept: b is now a Helper", r.ok and r.code == "accepted" and roleOf(a, b) == "Helper", code(r))
check("accept: b's screen knows the farm", tostring(b:GetAttribute("FarmRoles")):find(plot .. ":Helper", 1, true) ~= nil, b:GetAttribute("FarmRoles"))
local s = snap(a)
check("owner's list: 1 helper, the join is written down", s.helpers == 1 and s.log[1] and s.log[1].text:find("joined as Helper", 1, true) ~= nil, s.log[1] and s.log[1].text)
check("helper's list: the farm with its role", snap(b).helping[1] and snap(b).helping[1].role == "Helper")
check("answer twice: the used invite is gone", is(answer(b, id, true), "expired"))

-- 2. what a Helper may and may not do
onFarm(b)
local seedsA, seedsB, coinsB, bagB = data(a).farming.seeds.Emberroot or 0, data(b).farming.seeds.Emberroot or 0, data(b).economy.coins, bag(b)
r = call("TryPlant", b, plot, T, "Emberroot")
check("helper plants with the owner's seeds", r.ok and (data(a).farming.seeds.Emberroot or 0) == seedsA - 1 and (data(b).farming.seeds.Emberroot or 0) == seedsB, code(r))
check("the crop is on the owner's farm data", data(a).farming.tiles[tostring(T)] ~= nil)
call("SetTileReadyNow", a, T)
local bagA = bag(a)
for _ = 1, 4 do -- (a giant crop needs three pulls: "tug")
	call("PullStart", b, plot, T)
	task.wait(0.3)
	r = call("PullRelease", b, plot, T)
	if not is(r, "tug") then break end
	task.wait(0.6)
end
check("helper pulls: the crop goes to the owner's bag", type(r) == "table" and r.ok and bag(a) > bagA and data(a).farming.tiles[tostring(T)] == nil, code(r))
check("helper gains nothing of the owner's (Coins, bag, seeds)", data(b).economy.coins == coinsB and bag(b) == bagB and (data(b).farming.seeds.Emberroot or 0) == seedsB)
call("RoleTick", a)
check("owner's list says what the helper did", (function() for _, l in ipairs(snap(a).log) do if l.text:find("pulled 1", 1, true) and l.text:find("planted 1", 1, true) then return true end end return false end)())
check("helper cannot invite for the farm", is(role(b, "invite", c, "Helper", a), "not_manager"))
check("helper cannot remove anyone", is(role(b, "revoke", b, nil, a), "not_manager"))
check("helper cannot send anyone away", is(role(b, "kick", c, nil, a), "not_manager"))
call("StealReset", a)
local wardBefore = H:JSONDecode(call("State", a)).ward.wardLeft or 0
call("Ward", b)
check("helper cannot raise the owner's Ward", (H:JSONDecode(call("State", a)).ward.wardLeft or 0) == wardBefore, wardBefore)
call("StealReset", b)
call("TryPlant", a, plot, 2, "Emberroot")
call("SetTileReadyNow", a, 2)
local blocker = call("StealBlocker", b, plot)
check("helper cannot steal from the farm they help", type(blocker) == "string" and blocker:find("help on this farm", 1, true) ~= nil, blocker)

-- 3. Managers
local ok3, info3 = join(a, c, "Manager")
check("c joins as Manager", ok3 and roleOf(a, c) == "Manager", info3)
check("manager's list shows the farm's crew", (function() local h = snap(c).helping[1] return h and h.role == "Manager" and h.helpers == 2 end)())
r = role(c, "revoke", b, nil, a)
check("manager removes a Helper", r.ok and roleOf(a, b) == nil, code(r))
call("RolePassTime", a, 20) -- the 15 s gap between invites to the same player
r = role(c, "invite", b, "Helper", a)
local idM = call("RoleOpenInvite", b)
r2 = answer(b, idM, true)
check("manager invites a Helper; it counts on the owner's farm", r.ok and r2.ok and roleOf(a, b) == "Helper", code(r) .. " " .. code(r2))
check("manager cannot make a Manager", is(role(c, "invite", b, "Manager", a), "owner_only"))
check("helper cannot remove the manager", is(role(b, "revoke", c, nil, a), "not_manager"))
check("manager cannot invite the owner", is(role(c, "invite", a, "Helper", a), "no_player"))
check("manager cannot send the owner away", is(role(c, "kick", a, nil, a), "no_player"))
check("only the owner changes a Manager: c cannot move itself", is(role(c, "invite", c, "Helper", a), "no_player"))
call("RolePassTime", a, 20)
r = role(a, "invite", c, "Helper")
local idDown = call("RoleOpenInvite", c)
r2 = answer(c, idDown, true)
check("the owner can change a Manager to Helper", r.ok and r2.ok and roleOf(a, c) == "Helper", code(r) .. " " .. code(r2))
-- a Manager's invite ends if they lose the role before it is answered
call("SetRoleRaw", a, tostring(c.UserId), "Manager")
role(a, "revoke", b)
call("RolePassTime", a, 20)
r = role(c, "invite", b, "Visitor", a)
local idLost = call("RoleOpenInvite", b)
call("SetRoleRaw", a, tostring(c.UserId), "Helper")
check("a Manager's invite ends when they stop being Manager", r.ok and is(answer(b, idLost, true), "expired") and roleOf(a, b) == nil)

-- 4. at most 4 helpers (Helpers and Managers); Visitors count on their own
clearRoles()
call("SetRoleRaw", a, "-101", "Helper")
call("SetRoleRaw", a, "-102", "Helper")
call("SetRoleRaw", a, "-103", "Manager")
call("SetRoleRaw", a, tostring(c.UserId), "Helper")
check("4 helpers: inviting a fifth is refused", is(role(a, "invite", b, "Helper"), "full"))
check("4 helpers: a Visitor still fits", (join(a, b, "Visitor")) and roleOf(a, b) == "Visitor")
check("4 helpers: moving a Visitor up is refused", is(role(a, "invite", b, "Helper"), "full"))
call("SetRoleRaw", a, "-103", nil)
call("RolePassTime", a, 20)
r = role(a, "invite", b, "Helper")
local idFull = call("RoleOpenInvite", b)
call("SetRoleRaw", a, "-104", "Helper")
check("the limit is checked again when the friend says yes", r.ok and is(answer(b, idFull, true), "full") and roleOf(a, b) == "Visitor")
check("owner's list counts 4 / 4", snap(a).helpers == 4 and snap(a).maxHelpers == R.maxHelpers)

-- 5. no thanks, block, spam, invites that run out, bad requests
clearRoles()
r = role(a, "invite", c, "Helper")
r2 = answer(c, call("RoleOpenInvite", c), false)
check("no thanks: nothing changes", r.ok and r2.ok and r2.code == "declined" and roleOf(a, c) == nil)
check("no thanks: asking again at once waits", is(role(a, "invite", c, "Helper"), "wait"))
call("RolePassTime", a, R.declineWaitSeconds + 1)
r = role(a, "invite", c, "Visitor")
check("after the wait the farm may ask again", r.ok, code(r))
check("asking the same player again at once is refused", is(role(a, "invite", c, "Helper"), "wait"))
call("RolePassTime", a, R.inviteSeconds + 1)
check("an unanswered invite runs out", call("RoleOpenInvite", c) == nil)
check("bad request: a role that does not exist", is(role(a, "invite", b, "King"), "bad_request"))
check("bad request: not a number", role(a, "invite", "x", "Helper") == nil)
check("bad request: NaN", role(a, "invite", 0 / 0, "Helper") == nil)
check("bad request: infinity", role(a, "invite", math.huge, "Helper") == nil)
check("bad request: half a farm id", role(b, "invite", c, "Helper", 1.5) == nil)
check("bad request: a farm that does not exist", is(role(b, "invite", c, "Helper", 424242), "no_farm"))
check("bad request: an answer id too long", is(answer(c, string.rep("9", 40), true), "bad_request"))
check("spam: a second request inside 0.5 s is refused", (function() task.wait(0.6) call("RoleDo", a, "revoke", -777) return is(call("RoleDo", a, "revoke", -777), "rate_limited") end)())

-- 6. removed in the middle of a pull, and a stale prompt
clearRoles()
join(a, b, "Helper")
onFarm(b)
call("TryPlant", b, plot, T, "Emberroot")
call("SetTileReadyNow", a, T)
call("PullStart", b, plot, T)
role(a, "revoke", b)
bagA = bag(a)
r = call("PullRelease", b, plot, T)
check("removed mid-pull: the pull does nothing", (r == nil or (type(r) == "table" and not r.ok)) and data(a).farming.tiles[tostring(T)] ~= nil and bag(a) == bagA, code(r))
r = call("TryPlant", b, plot, U, "Emberroot")
check("stale prompt: planting after removal is refused", is(r, "not_owner") and data(a).farming.tiles[tostring(U)] == nil, code(r))
check("stale prompt: b's screen lost the farm", not tostring(b:GetAttribute("FarmRoles")):find(plot .. ":", 1, true), b:GetAttribute("FarmRoles"))

-- 7. sending away (A7: only visits)
call("RolePassTime", a, 20)
join(a, b, "Helper")
call("SetLevel", b, 1) -- below Level 5: b could not steal here, so b is a plain visitor
onFarm(b)
r = role(a, "kick", b)
task.wait(0.2)
check("send away: b loses the role and is moved off the farm", r.ok and roleOf(a, b) == nil and outside(b) > 0, code(r) .. " " .. math.floor(outside(b)))
onFarm(b)
call("StealTick", a)
check("send away: b is kept off while it lasts", outside(b) > 0, math.floor(outside(b)))
check("send away: listed for the owner", snap(a).away[1] ~= nil and snap(a).away[1].userId == b.UserId)
call("SetLevel", b, 10)
call("StealReset", a)
onFarm(b)
call("StealTick", a)
check("send away: fair stealing still works (Level 10, Ward down)", outside(b) <= 0 and call("StealBlocker", b, plot) == nil, call("StealBlocker", b, plot))
r = role(a, "letback", b)
check("let back: b may visit again", r.ok and #snap(a).away == 0, code(r))
check("let back twice is refused", is(role(a, "letback", b), "not_kicked"))
join(a, c, "Manager")
r = role(c, "kick", b, nil, a)
check("a Manager may send a visitor away", r.ok and #snap(a).away == 1, code(r))
check("a Manager cannot send itself away", is(role(c, "kick", c, nil, a), "no_player"))
call("RolePassTime", a, R.kickSeconds + 1)
check("send away ends after its time", #snap(a).away == 0)

-- 7b. block (lasts this visit, so it comes after every other use of c)
clearRoles()
role(a, "invite", c, "Helper")
r2 = answer(c, call("RoleOpenInvite", c), "block")
check("block: c says no and blocks the farm", r2.ok and r2.code == "blocked" and roleOf(a, c) == nil, code(r2))
call("RolePassTime", a, 3600)
check("block: the owner cannot invite c again", is(role(a, "invite", c, "Helper"), "blocked"))
call("SetRoleRaw", a, tostring(b.UserId), "Manager")
check("block: the farm's Manager cannot invite c either", is(role(b, "invite", c, "Helper", a), "blocked"))

-- 8. joined / left the farm, as the owner sees it
clearRoles()
join(a, b, "Helper")
b.Character:PivotTo(CFrame.new(centre + Vector3.new(0, 4, 160))) task.wait(0.2)
call("RoleTick", a)
onFarm(b)
call("RoleTick", a)
local came = snap(a).log[1]
b.Character:PivotTo(CFrame.new(centre + Vector3.new(0, 4, 160))) task.wait(0.2)
call("RoleTick", a)
local left = snap(a).log[1]
check("owner sees the helper come and go", came and came.text:find("came to your farm", 1, true) and left and left.text:find("left your farm", 1, true), (came and came.text or "?") .. " / " .. (left and left.text or "?"))

-- 9. saved roles are cleaned on load (old data with too many helpers)
call("Save", c)
local rec = H:JSONDecode(call("Record", c))
rec.lock = nil
rec.data.farming.roles = { ["1"] = "Helper", ["2"] = "Helper", ["3"] = "Manager", ["4"] = "Helper", ["5"] = "Helper", ["6"] = "Helper", ["7"] = "Visitor", ["x"] = "Helper", ["8"] = "King" }
call("ResetProfile", c, H:JSONEncode(rec))
local t1 = os.clock()
while os.clock() - t1 < 8 and not call("Data", c) do task.wait(0.1) end
local nh, nv = 0, 0
for _, rr in pairs(data(c).farming.roles) do if rr == "Visitor" then nv += 1 else nh += 1 end end
check("old save: at most 4 helpers kept, bad rows dropped", nh == R.maxHelpers and nv == 1, nh .. " helpers, " .. nv .. " visitors")

-- 10. the owner leaves in the middle of a helper's pull (LAST: a quits). Set _G.stage23NoQuit = true
-- to stop before this part (so the file can be run again in the same test session).
if _G.stage23NoQuit then return end
clearRoles()
join(a, b, "Helper")
onFarm(b)
call("TryPlant", b, plot, T, "Emberroot")
call("SetTileReadyNow", a, T)
call("PullStart", b, plot, T)
call("Save", a)
local before = bag(a)
local bBag = bag(b)
a:Kick("test")
task.wait(1.5)
r = call("PullRelease", b, plot, T)
check("owner left: the pull ends safely", r == nil or (type(r) == "table" and not r.ok), code(r))
r = call("TryPlant", b, plot, 4, "Emberroot")
check("owner left: the helper cannot act on the old farm", type(r) == "table" and not r.ok, code(r))
check("owner left: b's screen lost the farm", tostring(b:GetAttribute("FarmRoles")) == "", b:GetAttribute("FarmRoles"))
check("owner left: b gained nothing", bag(b) == bBag and data(b).economy.coins == coinsB, bag(b) .. " " .. data(b).economy.coins)
local saved = H:JSONDecode(call("Record", a))
local n = 0
for _, st in pairs(saved.data.economy.inventory) do n += st.count end
check("owner left: the owner's saved bag is whole", n == before, n .. " vs " .. before)
check("owner left: the role stays saved for next time", saved.data.farming.roles[tostring(b.UserId)] == "Helper")
end

local ok, err = pcall(main)
if not ok then table.insert(out, "ERROR " .. tostring(err)) end
return string.format("%d passed, %d failed\n%s", pass, fail, table.concat(out, "\n"))
