-- datamodel: Server (during a playtest, one player). Stages 9C, 10 and 11:
-- daily gift, daily tasks and Field Guide rewards are given once only (also after a rejoin);
-- an invalid pet merge uses up nothing, a valid one uses the right copies and Coins;
-- farm roles: what one player can check (refusals). Invite / answer / revoke need 2 players.
-- Uses the Studio-only test hook and the in-memory store (ResetProfile). Never real data.
-- Note: it moves the test clock forward by one day (only inside this playtest).
local Land = require(game:GetService("ReplicatedStorage").Shared.Gameplay.FarmLand) local function soil(l, i) local cf = Land.World(l, Land.Spot(i)) return { CFrame = cf, Position = cf.Position } end -- D-130: the usual place of plant i
local H = game:GetService("HttpService")
local hook = game:GetService("ServerStorage").GameplayTestHook
local p = game:GetService("Players"):GetPlayers()[1]
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
end
local function data()
	for _ = 1, 40 do
		local raw = hook:Invoke("Data", p)
		local d = raw and H:JSONDecode(raw)
		if type(d) == "table" and d.social and d.pets then return d end
		task.wait(0.25)
	end
end
-- every request waits out the server's own rate limits (claim 0.3 s, merge 0.5 s, roles 0.5 s)
local function call(action, a, b)
	task.wait(0.6)
	return hook:Invoke(action, p, a, b)
end
local function coins() return data().economy.coins end
local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end
local function code(r) return type(r) == "table" and (tostring(r.ok) .. "/" .. tostring(r.code)) or tostring(r) end
local function refused(r, c) return type(r) == "table" and r.ok == false and r.code == c end

if hook:Invoke("ResetProfile", p) ~= true then
	return "STOPPED: real saving is on. Turn off Studio access to API services to run this test."
end
data()
hook:Invoke("TutorialSkip", p)
local plot = p:GetAttribute("CropPlotId")
local lot = workspace.NightgardenMap.CropFarmDistrict:FindFirstChild(string.format("CropPlot_%02d", plot))

------------------------------------------------------------------------------------------
-- Stage 9C: daily gift
------------------------------------------------------------------------------------------
local c0 = coins()
local r = call("ClaimDaily")
check("daily gift: first claim works", r and r.ok, code(r))
check("daily gift: day 1 gives 100 Coins", coins() - c0 == 100, coins() - c0)
r = call("ClaimDaily")
check("daily gift: second claim the same day refused", refused(r, "claimed"), code(r))
check("daily gift: refused claim gives nothing", coins() - c0 == 100, coins() - c0)
hook:Invoke("Rejoin", p, 5)
data()
r = call("ClaimDaily")
check("daily gift: still refused after a rejoin", refused(r, "claimed"), code(r))
check("daily gift: no Coins after the rejoin", coins() - c0 == 100, coins() - c0)
check("daily gift: the row is saved", data().social.daily.streak == 1, data().social.daily.streak)

------------------------------------------------------------------------------------------
-- Stage 9C: daily tasks
------------------------------------------------------------------------------------------
call("ClaimTask", "plant") -- makes today's list
local tasks = data().social.tasks
check("daily tasks: three tasks picked", #tasks.list == 3, table.concat(tasks.list, ","))
local pool = { plant = { 20, 100 }, harvest = { 20, 150 }, perfect = { 10, 150 }, earn = { 1000, 200 }, sell = { 3, 100 }, hatch = { 1, 150 } }
local id = tasks.list[1]
local other
for k in pairs(pool) do if not table.find(tasks.list, k) then other = k break end end
r = call("ClaimTask", id)
check("daily task: not finished, claim refused", refused(r, "not_done"), code(r))
r = call("ClaimTask", other)
check("daily task: a task that is not today's refused", refused(r, "bad_request"), code(r))
r = call("ClaimTask", 12)
check("daily task: a number as id refused", refused(r, "bad_request"), code(r))
hook:Invoke("TaskProgress", p, id, pool[id][1] + 5)
check("daily task: progress stops at the goal", data().social.tasks.progress[id] == pool[id][1], data().social.tasks.progress[id])
c0 = coins()
r = call("ClaimTask", id)
check("daily task: finished, claim works", r and r.ok, code(r))
check("daily task: reward is " .. pool[id][2] .. " Coins (" .. id .. ")", coins() - c0 == pool[id][2], coins() - c0)
r = call("ClaimTask", id)
check("daily task: second claim refused", refused(r, "claimed"), code(r))
hook:Invoke("TaskProgress", p, id, 50)
r = call("ClaimTask", id)
check("daily task: more progress does not allow a second claim", refused(r, "claimed"), code(r))
hook:Invoke("Rejoin", p, 5)
data()
r = call("ClaimTask", id)
check("daily task: still refused after a rejoin", refused(r, "claimed"), code(r))
check("daily task: Coins unchanged by refused claims", coins() - c0 == pool[id][2], coins() - c0)

------------------------------------------------------------------------------------------
-- Stage 9C: Field Guide reward (5 different crops -> 200 Coins)
------------------------------------------------------------------------------------------
hook:Invoke("GiveSeeds", p, "Emberroot", 10)
local tile = soil(lot, 2)
for _, t in ipairs(lot.PlantingTiles:GetChildren()) do if t:GetAttribute("TileIndex") == 2 then tile = t end end
p.Character:PivotTo(tile.CFrame + Vector3.new(0, 4, 0))
task.wait(0.5)
local function grow(mutation, size)
	local ok = true
	task.wait(0.3)
	local pr = hook:Invoke("TryPlant", p, plot, 2, "Emberroot")
	ok = ok and pr and pr.ok
	hook:Invoke("SetTileMutation", p, 2, mutation, size)
	hook:Invoke("SetTileReadyNow", p, 2)
	task.wait(0.3)
	local hr = hook:Invoke("TryHarvest", p, plot, 2)
	return ok and hr and hr.ok, code(pr) .. " " .. code(hr)
end
local grown = true
for _, combo in ipairs({ { "None", "Small" }, { "None", "Normal" }, { "None", "Large" }, { "Golden", "Small" } }) do
	local ok, info = grow(combo[1], combo[2])
	if not ok then grown = false check("field guide: growing " .. combo[1] .. " " .. combo[2], false, info) end
end
check("field guide: 4 different crops counted", grown and count(data().social.guide.crops) == 4, count(data().social.guide.crops))
r = call("ClaimGuide", "crop:5")
check("field guide: reward refused with 4 of 5", refused(r, "not_done"), code(r))
grow("None", "Small") -- one already found: still 4
check("field guide: the same crop twice counts once", count(data().social.guide.crops) == 4, count(data().social.guide.crops))
local ok5, info5 = grow("Golden", "Normal")
check("field guide: fifth crop counted", ok5 and count(data().social.guide.crops) == 5, info5)
c0 = coins()
r = call("ClaimGuide", "crop:5")
check("field guide: reward works with 5", r and r.ok, code(r))
check("field guide: reward is 200 Coins", coins() - c0 == 200, coins() - c0)
r = call("ClaimGuide", "crop:5")
check("field guide: second claim refused", refused(r, "claimed"), code(r))
hook:Invoke("Rejoin", p, 5)
data()
r = call("ClaimGuide", "crop:5")
check("field guide: still refused after a rejoin", refused(r, "claimed"), code(r))
check("field guide: Coins unchanged by refused claims", coins() - c0 == 200, coins() - c0)
r = call("ClaimGuide", "crop:15")
check("field guide: next reward not reached", refused(r, "not_done"), code(r))
r = call("ClaimGuide", "crop:999")
check("field guide: a reward that does not exist refused", refused(r, "bad_request"), code(r))
r = call("ClaimGuide", "egg:MeadowEgg")
check("field guide: egg set not complete refused", refused(r, "not_done"), code(r))

-- a new day: the next gift (day 2: 10 Emberroot seeds), once
local seeds0 = data().farming.seeds.Emberroot or 0
hook:Invoke("Rejoin", p, 86400)
data()
r = call("ClaimDaily")
check("daily gift: next day, claim works", r and r.ok, code(r))
check("daily gift: day 2 gives 10 Emberroot seeds", (data().farming.seeds.Emberroot or 0) - seeds0 == 10, (data().farming.seeds.Emberroot or 0) - seeds0)
r = call("ClaimDaily")
check("daily gift: day 2 second claim refused", refused(r, "claimed"), code(r))
check("daily tasks: a new day gives a fresh list (nothing claimed)", count(data().social.tasks.claimed) == 0 or data().social.tasks.day ~= tasks.day, data().social.tasks.day)

------------------------------------------------------------------------------------------
-- Stage 10: pet merging
------------------------------------------------------------------------------------------
local function pets() return data().pets end
local function give(species)
	local pid = hook:Invoke("GivePet", p, species)
	if table.find(pets().equipped, pid) then call("Unequip", pid) end
	return pid
end
local A = hook:Invoke("GivePet", p, "DuskRabbit") -- the pet to level up (stays equipped)
local B = hook:Invoke("GivePet", p, "DuskRabbit") -- a copy; GivePet equips it while a slot is free
check("merge setup: two Dusk Rabbits, both equipped", A and B and table.find(pets().equipped, A) and table.find(pets().equipped, B) and true or false)
local n0 = count(pets().owned) -- the two rabbits and the pet a new player already has
hook:Invoke("SetCoins", p, 1000)
local function same(nPets, nCoins) local d = data() return count(d.pets.owned) == nPets and d.economy.coins == nCoins, count(d.pets.owned) .. " pets, " .. d.economy.coins .. " Coins" end
r = call("Merge", A)
check("invalid merge (the copy is equipped): refused", refused(r, "no_copies"), code(r))
check("invalid merge (equipped): nothing used up", same(n0, 1000))
call("Unequip", B)
call("Lock", B)
r = call("Merge", A)
check("invalid merge (the copy is locked): refused", refused(r, "no_copies"), code(r))
check("invalid merge (locked): nothing used up", same(n0, 1000))
call("Lock", B) -- unlock
hook:Invoke("SetCoins", p, 199)
r = call("Merge", A)
check("invalid merge (199 Coins, costs 200): refused", refused(r, "no_coins"), code(r))
check("invalid merge (no Coins): nothing used up", same(n0, 199))
r = call("Merge", "999")
check("invalid merge (pet not owned): refused", refused(r, "not_owned"), code(r))
r = call("Merge", 5)
check("invalid merge (a number as id): refused", refused(r, "bad_request"), code(r))
check("invalid merges: still nothing used up", same(n0, 199))
local other1 = give("CloverHen") -- another kind: never used as a copy
local base = count(pets().owned)
hook:Invoke("SetCoins", p, 1000)
r = call("Merge", A)
check("valid merge: works", r and r.ok and r.code == "merged", code(r))
local d = data()
check("valid merge: Level 2", d.pets.owned[A] and d.pets.owned[A].level == 2, d.pets.owned[A] and d.pets.owned[A].level)
check("valid merge: the one copy is used", d.pets.owned[B] == nil and count(d.pets.owned) == base - 1, count(d.pets.owned))
check("valid merge: costs 200 Coins (100 x new level)", d.economy.coins == 800, d.economy.coins)
check("valid merge: a pet of another kind is not used", other1 == nil or d.pets.owned[other1] ~= nil)
r = call("Merge", A)
check("merge with no copy left: refused", refused(r, "no_copies"), code(r))
check("merge with no copy left: nothing used up", same(base - 1, 800))
-- up to Level 5: one copy each (300 + 400 + 500 Coins)
hook:Invoke("SetCoins", p, 5000)
for level = 3, 5 do
	give("DuskRabbit")
	r = call("Merge", A)
	if not (r and r.ok) then check("merge to Level " .. level, false, code(r)) end
end
d = data()
check("Levels 3 to 5: one copy and 100 x level Coins each", d.pets.owned[A].level == 5 and d.economy.coins == 5000 - 1200 and count(d.pets.owned) == base - 1, d.pets.owned[A].level .. " / " .. d.economy.coins .. " / " .. count(d.pets.owned))
-- Level 6 needs two copies
local C1 = give("DuskRabbit")
r = call("Merge", A)
check("Level 6 with one copy: refused", refused(r, "no_copies"), code(r))
check("Level 6 with one copy: nothing used up", same(base, 3800))
local C2 = give("DuskRabbit")
local C3 = give("DuskRabbit")
call("Lock", C1) -- the oldest copy is locked: the two others must be used
r = call("Merge", A)
d = data()
check("Level 6 with two free copies: works", r and r.ok and d.pets.owned[A].level == 6, code(r))
check("Level 6: exactly the two free copies are used, the locked one is kept", d.pets.owned[C1] ~= nil and d.pets.owned[C2] == nil and d.pets.owned[C3] == nil and count(d.pets.owned) == base, count(d.pets.owned))
check("Level 6: costs 600 Coins", d.economy.coins == 3200, d.economy.coins)
r = call("Choose", A, 1)
check("special power before Level 15: refused", refused(r, "not_max"), code(r))
hook:Invoke("Rejoin", p, 5)
d = data()
check("merge survives a rejoin (Level 6, copies gone, Coins)", d.pets.owned[A] and d.pets.owned[A].level == 6 and d.pets.owned[C2] == nil and d.economy.coins == 3200, d.pets.owned[A] and d.pets.owned[A].level)

------------------------------------------------------------------------------------------
-- Stage 11: farm roles (one player: only the refusals can be checked)
------------------------------------------------------------------------------------------
check("roles: you are Owner on your own farm", hook:Invoke("RoleOf", p, p) == "Owner", hook:Invoke("RoleOf", p, p))
r = call("RoleInvite", p, "Helper")
check("roles: inviting yourself refused", refused(r, "no_player"), code(r))
r = call("RoleInvite", p, "King")
check("roles: a role that does not exist refused", refused(r, "bad_request"), code(r))
r = call("RoleAnswer", "12345", true)
check("roles: answering an invite that does not exist refused", refused(r, "expired"), code(r))
r = call("RoleAnswer", 7, true)
check("roles: a number as invite id refused", refused(r, "bad_request"), code(r))
r = call("RoleRevoke", p)
check("roles: removing a role nobody has refused", refused(r, "no_role"), code(r))
check("roles: nothing was written", count(data().farming.roles) == 0, count(data().farming.roles))

return pass .. " passed, " .. fail .. " failed\n" .. table.concat(out, "\n")
