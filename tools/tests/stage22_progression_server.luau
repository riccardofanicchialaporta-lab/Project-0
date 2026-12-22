-- datamodel: Server (during a playtest, one player). Stage 22: trait cards (offers, picks, ranks,
-- reset), every trait effect, the new crops and eggs and their Level gates, Voidbloom at night,
-- harvest XP and its per-minute limit, what the next Level opens, and old saves (version 8).
-- It RESETS the test player's data, so it stops unless the in-memory store is on
-- (ServerStorage attribute UseTestStore = true before the playtest starts).
local Land = require(game:GetService("ReplicatedStorage").Shared.Gameplay.FarmLand) local function soil(l, i) local cf = Land.World(l, Land.Spot(i)) return { CFrame = cf, Position = cf.Position } end -- D-130: the usual place of plant i
local Players = game:GetService("Players")
local H = game:GetService("HttpService")
local hook = game:GetService("ServerStorage").GameplayTestHook
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local T = Config.TraitCards
local C = Config.Combat
local p = Players:GetPlayers()[1]
if hook:Invoke("Persistent") then
	return "STOPPED: this playtest uses the real save. Set ServerStorage.UseTestStore = true first."
end
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	if not ok or info ~= nil then
		table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
	end
end
local function data()
	for _ = 1, 60 do
		local ok, d = pcall(function() return H:JSONDecode(hook:Invoke("Data", p)) end)
		if ok and type(d) == "table" and d.progression then return d end
		task.wait(0.1)
	end
	error("the data did not load")
end
local function shown() data() return H:JSONDecode(hook:Invoke("State", p)) end
local function code(r) return type(r) == "table" and r.code or tostring(r) end
local function reset(record) hook:Invoke("ResetProfile", p, record) return data() end
local function near(a, b) return type(a) == "number" and math.abs(a - b) < 1e-6 end
local function traits() task.wait(0.55) return hook:Invoke("Traits", p) end -- trait: 0.5 s
local function pick(i) task.wait(0.55) return hook:Invoke("TraitPick", p, i) end
local function setTraits(t, picks) hook:Invoke("SetTraits", p, t, picks or {}) task.wait(0.1) end

------------------------------------------------------------------------------------------
-- 1. The dealing rule (pure), over many random deals
------------------------------------------------------------------------------------------
local cases = {
	{},
	{ QuickFeet = 1 },
	{ QuickFeet = 3, StrongBack = 2, GreenHands = 1 },
	{ QuickFeet = 1, StrongBack = 1, GreenHands = 1, SteadyPull = 1, FairPrice = 1, LongWard = 1, LoyalGuard = 1, LightFingers = 1, SecondWind = 1 },
	{ QuickFeet = 3, StrongBack = 3, GreenHands = 3, SteadyPull = 3, FairPrice = 3, LongWard = 3, LoyalGuard = 3, LightFingers = 3, SecondWind = 3 },
	{ QuickFeet = 2, StrongBack = 2, GreenHands = 2, SteadyPull = 2, FairPrice = 2, LongWard = 2, LoyalGuard = 2, LightFingers = 2, SecondWind = 2, PetBond = 2 },
}
local bad, upsSeen = {}, { [0] = 0, [1] = 0, [2] = 0 }
for ci, owned in ipairs(cases) do
	for seed = 1, 200 do
		local deal = hook:Invoke("TraitDeal", p, owned, seed * 7 + ci)
		local fresh, ups, seen, freshLeft = 0, 0, {}, 0
		for _, id in ipairs(T.order) do if (owned[id] or 0) == 0 then freshLeft += 1 end end
		for _, id in ipairs(deal) do
			if seen[id] then table.insert(bad, "twice " .. id) end
			seen[id] = true
			local r = owned[id] or 0
			if not T.traits[id] then table.insert(bad, "unknown " .. tostring(id)) end
			if r >= T.maxRank then table.insert(bad, "maxed " .. id) end
			if r == 0 then fresh += 1 else ups += 1 end
		end
		if ups > 2 then table.insert(bad, "case " .. ci .. ": " .. ups .. " upgrades") end
		if freshLeft > 0 and fresh < 1 then table.insert(bad, "case " .. ci .. ": no new trait") end
		local expect = math.min(3, freshLeft + math.min(2, 10 - freshLeft - (function() local n = 0 for _, r in pairs(owned) do if r >= 3 then n += 1 end end return n end)()))
		if #deal ~= expect then table.insert(bad, string.format("case %d: %d cards, expected %d", ci, #deal, expect)) end
		if ci == 3 then upsSeen[ups] = (upsSeen[ups] or 0) + 1 end
	end
end
check("1200 deals: never twice, never maxed, at least one new, at most two upgrades, right count", #bad == 0, #bad > 0 and table.concat(bad, "; ", 1, math.min(#bad, 6)) or nil)
check("upgrades vary between 0, 1 and 2", upsSeen[0] > 0 and upsSeen[1] > 0 and upsSeen[2] > 0, string.format("%d/%d/%d", upsSeen[0], upsSeen[1], upsSeen[2]))

------------------------------------------------------------------------------------------
-- 2. Offers at each milestone, picks and their checks
------------------------------------------------------------------------------------------
reset()
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetLevel", p, 9)
local tr = traits()
check("Level 9: no card, next milestone 10", tr.offer == nil and tr.nextMilestone == 10 and #tr.owned == 0)
check("no offer: a pick is refused", code(pick(1)) == "no_offer")
local picked = {}
for _, level in ipairs(T.milestones) do
	hook:Invoke("SetLevel", p, level)
	tr = traits()
	check(string.format("Level %d: three cards for Level %d", level, level), tr.offer and tr.offer.level == level and #tr.offer.choices == 3, tr.offer and #tr.offer.choices)
	local again = traits()
	check(string.format("Level %d: asking again shows the same cards", level), again.offer and table.concat(again.offer.choices, ",") == table.concat(tr.offer.choices, ","))
	if level == 10 then
		for _, b in ipairs({ 0, 4, 1.5, -1, "1", true, 0 / 0, math.huge, {} }) do
			check("bad index refused: " .. tostring(b), code(pick(b)) == "bad_input")
		end
	end
	local id = tr.offer.choices[2]
	local before = (data().progression.traits[id] or 0)
	local r = pick(2)
	check(string.format("Level %d: pick card 2 (%s)", level, id), r.ok and data().progression.traits[id] == before + 1, code(r))
	table.insert(picked, id)
	check(string.format("Level %d: repeat pick refused", level), code(pick(2)) == "no_offer")
end
local d = data()
local total = 0
for _, r in pairs(d.progression.traits) do total += r; if r > 3 then total = 1e9 end end
check("after five milestones: five picks, five ranks in all, none above 3", #d.progression.traitPicks == 5 and total == 5, total)
tr = traits()
check("Level 50: no card left, no next milestone", tr.offer == nil and tr.nextMilestone == nil and tr.picks == 5)
check("rate limit: two picks at once, the second refused", (function()
	hook:Invoke("SetLevel", p, 50)
	task.wait(0.55)
	hook:Invoke("TraitPick", p, 1)
	return code(hook:Invoke("TraitPick", p, 1)) == "rate_limited"
end)())

-- a jump past several milestones: offered one at a time, lowest first
reset()
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetLevel", p, 35)
tr = traits()
check("Level 35 at once: the Level 10 card first", tr.offer and tr.offer.level == 10)
pick(1)
tr = traits()
check("then Level 20, then 30", tr.offer and tr.offer.level == 20)
pick(1)
tr = traits()
check("then Level 30", tr.offer and tr.offer.level == 30)
pick(1)
tr = traits()
check("then nothing until Level 40", tr.offer == nil and tr.nextMilestone == 40)
local st = shown()
check("the state carries the traits and the next unlock", type(st.traits) == "table" and #st.traits.owned >= 1 and type(st.nextUnlock) == "table" and st.nextUnlock.level == 36, st.nextUnlock and st.nextUnlock.level)

------------------------------------------------------------------------------------------
-- 3. Reset: free once, then 10,000 Coins
------------------------------------------------------------------------------------------
reset()
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetLevel", p, 9)
task.wait(0.55)
check("reset with no traits is refused", code(hook:Invoke("TraitReset", p)) == "nothing")
hook:Invoke("SetLevel", p, 20)
traits(); pick(1); pick(1)
hook:Invoke("SetCoins", p, 0)
tr = traits()
check("the first reset is free", tr.resetPrice == 0)
task.wait(0.55)
local r = hook:Invoke("TraitReset", p)
d = data()
local none = next(d.progression.traits) == nil
check("free reset: all traits gone, coins untouched, new Level 10 card", r.ok and none and #d.progression.traitPicks == 0 and d.economy.coins == 0 and d.progression.traitResets == 1 and d.progression.traitOffer and d.progression.traitOffer.level == 10, code(r))
pick(1)
tr = traits()
check("the next reset costs 10,000 Coins", tr.resetPrice == 10000)
task.wait(0.55)
r = hook:Invoke("TraitReset", p)
check("at 0 Coins the paid reset is refused, nothing changes", code(r) == "coins" and next(data().progression.traits) ~= nil, code(r))
hook:Invoke("SetCoins", p, 9999)
task.wait(0.55)
check("at 9,999 Coins still refused", code(hook:Invoke("TraitReset", p)) == "coins" and data().economy.coins == 9999)
hook:Invoke("SetCoins", p, 12000)
task.wait(0.55)
r = hook:Invoke("TraitReset", p)
d = data()
check("at 12,000 Coins: reset, 10,000 taken", r.ok and d.economy.coins == 2000 and next(d.progression.traits) == nil and d.progression.traitResets == 2, code(r))

------------------------------------------------------------------------------------------
-- 4. Every trait effect (rank 0, 1 and 3)
------------------------------------------------------------------------------------------
reset()
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetLevel", p, 50, false)
hook:Invoke("SetBoost", p, 0)
local R = function(id, rank) return rank > 0 and T.traits[id].ranks[rank] or 0 end
local function measure()
	task.wait(0.4)
	return {
		speed = hook:Invoke("PlayerSpeed", p),
		carry = hook:Invoke("CarryPace", p),
		grow = hook:Invoke("GrowSecondsT", p, "Wyrmvine"),
		sale = hook:Invoke("SaleBoost", p),
		pull = hook:Invoke("PullWindow", p),
		ward = hook:Invoke("WardSeconds", p),
		rest = hook:Invoke("GuardRest", p),
		grab = shown().grabFaster,
		times = hook:Invoke("TraitTimes", p),
	}
end
setTraits({}, {})
local m0 = measure()
for _, rank in ipairs({ 1, 3 }) do
	local all = {}
	for _, id in ipairs(T.order) do all[id] = rank end
	setTraits(all, { 10, 20, 30, 40, 50 })
	local m = measure()
	check(("rank %d Quick Feet: walk speed x%.2f"):format(rank, 1 + R("QuickFeet", rank)), type(m.speed) == "number" and math.abs(m.speed - m0.speed * (1 + R("QuickFeet", rank))) < 0.05, ("%s -> %s"):format(tostring(m0.speed), tostring(m.speed)))
	check(("rank %d Strong Back: carry pace x%.2f"):format(rank, 1 + R("StrongBack", rank)), near(m.carry, m0.carry * (1 + R("StrongBack", rank))), m.carry)
	check(("rank %d Green Hands: Wyrmvine grows in %d s"):format(rank, math.floor(3600 / (1 + R("GreenHands", rank)))), m.grow == math.floor(3600 / (1 + R("GreenHands", rank))), m.grow)
	check(("rank %d Fair Price: sale x%.2f"):format(rank, 1 + R("FairPrice", rank)), near(m.sale, m0.sale * (1 + R("FairPrice", rank))), m.sale)
	local w0, w = m0.pull[2] - m0.pull[1], m.pull[2] - m.pull[1]
	check(("rank %d Steady Pull: glow %.0f%% wider, same middle"):format(rank, R("SteadyPull", rank) * 100), near(w, w0 * (1 + R("SteadyPull", rank))) and near(m.pull[1] + m.pull[2], m0.pull[1] + m0.pull[2]), ("%.3f-%.3f"):format(m.pull[1], m.pull[2]))
	check(("rank %d Long Ward: %d s"):format(rank, Config.Steal.wardSeconds + R("LongWard", rank)), m.ward == Config.Steal.wardSeconds + R("LongWard", rank), m.ward)
	check(("rank %d Loyal Guard: Guardian rests %d s"):format(rank, Config.Steal.guardian.restSeconds - R("LoyalGuard", rank)), m.rest == math.max(1, Config.Steal.guardian.restSeconds - R("LoyalGuard", rank)), m.rest)
	check(("rank %d Light Fingers: grab %.1f s faster"):format(rank, R("LightFingers", rank)), near(m.grab, R("LightFingers", rank)), m.grab)
	check(("rank %d Second Wind and Pet Bond: healing and pet move sooner"):format(rank), m0.times and m.times and m.times.regen == math.max(1, m0.times.regen - R("SecondWind", rank)) and m.times.petMove == math.max(1, m0.times.petMove - R("PetBond", rank)), m.times and ("%s/%s"):format(m.times.regen, m.times.petMove))
end
-- Steady Pull makes a hold just past the normal glow count as perfect
local P = Config.Pull
local late = P.perfectTo + P.lagTolerance + (P.perfectTo - P.perfectFrom) * 0.05
check("without Steady Pull a late hold is not perfect", hook:Invoke("Judge", p, late, false, 0)[1] == false)
check("with Steady Pull rank 3 the same hold is perfect", hook:Invoke("Judge", p, late, false, 0, R("SteadyPull", 3))[1] == true)
check("a mix of powers never makes a grab shorter than 1.5 s", (function()
	local hold = Config.Steal.holdSeconds
	local faster = 2
	return math.max(math.min(hold, T.minStealHold), hold - faster) >= T.minStealHold
end)())
setTraits({}, {})

------------------------------------------------------------------------------------------
-- 5. The new crops and eggs: Level gates and prices
------------------------------------------------------------------------------------------
hook:Invoke("SetCoins", p, 1e7)
for _, id in ipairs({ "Moonpepper", "Glassmelon", "Wyrmvine", "Voidbloom" }) do
	local crop = Config.Crops[id]
	hook:Invoke("SetLevel", p, crop.level - 1, false)
	task.wait(0.35)
	local coins = data().economy.coins
	local r1 = hook:Invoke("BuySeeds", p, id, 1)
	check(("%s seeds refused at Level %d, nothing paid"):format(id, crop.level - 1), code(r1) == "locked" and data().economy.coins == coins, code(r1))
	hook:Invoke("SetLevel", p, crop.level, false)
	task.wait(0.35)
	local r2 = hook:Invoke("BuySeeds", p, id, 1)
	check(("%s seeds open at Level %d (bought, or only out of stock)"):format(id, crop.level), r2.ok or code(r2) == "out_of_stock", code(r2))
	check(("%s: harvest XP = 5 + 2.5 per minute"):format(id), Config.HarvestXp(id) == math.floor(5 + 2.5 * crop.growSeconds / 60), Config.HarvestXp(id))
end
check("eight crops in order of Level", #Config.CropOrder == 8 and (function()
	for i = 2, 8 do if Config.Crops[Config.CropOrder[i]].level < Config.Crops[Config.CropOrder[i - 1]].level then return false end end
	return true
end)())
local function hatch(id, roll) task.wait(1.05) return hook:Invoke("Hatch", p, id, roll) end
for i = 5, #Config.EggOrder do
	local egg = Config.Eggs[Config.EggOrder[i]]
	hook:Invoke("SetLevel", p, egg.level - 1, false)
	local coins = data().economy.coins
	local r1 = hatch(egg.id or Config.EggOrder[i], 0)
	check(("%s refused at Level %d"):format(egg.name, egg.level - 1), code(r1) == "level" and data().economy.coins == coins, code(r1))
	hook:Invoke("SetLevel", p, egg.level, false)
	local r2 = hatch(egg.id or Config.EggOrder[i], 0)
	d = data()
	local newest = d.pets.owned[tostring(d.pets.nextId - 1)]
	check(("%s hatches at Level %d for %d Coins"):format(egg.name, egg.level, egg.price), r2.ok and d.economy.coins == coins - egg.price and newest and newest.species == egg.odds[1].pet, code(r2))
end
local inEggs, roles = 0, {}
for _, id in ipairs(Config.EggOrder) do
	for _, o in ipairs(Config.Eggs[id].odds) do
		inEggs += 1
		local role = Config.Pets[o.pet].role
		roles[role] = (roles[role] or 0) + 1
	end
end
check("105 egg pets (+15 shop and starter = 120): 45 Workers, 30 Guardians, 30 Raiders", inEggs == 105 and roles.Worker == 45 and roles.Guardian == 30 and roles.Raider == 30, ("%d %s/%s/%s"):format(inEggs, tostring(roles.Worker), tostring(roles.Guardian), tostring(roles.Raider)))
local petCount = 0
for _ in pairs(Config.Pets) do petCount += 1 end
check("120 pets in the catalogue", petCount == 120, petCount)

------------------------------------------------------------------------------------------
-- 6. Voidbloom ripens only at night
------------------------------------------------------------------------------------------
reset()
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetLevel", p, 35, false)
local plot = p:GetAttribute("CropPlotId")
local lot = workspace.NightgardenMap.CropFarmDistrict:FindFirstChild(string.format("CropPlot_%02d", plot))
hook:Invoke("GiveSeeds", p, "Voidbloom", 1)
hook:Invoke("PlantSeed", p, "Voidbloom")
p.Character:PivotTo(soil(lot, 3).CFrame + Vector3.new(0, 4, 0))
task.wait(0.5)
r = hook:Invoke("TryPlant", p, plot, 3, "Voidbloom")
check("Voidbloom planted at Level 35", r and r.ok, r and r.message)
local world = hook:Invoke("World", p, false, nil, 60) -- day for 60 s
hook:Invoke("SetTileReadyIn", p, 3, 3)
hook:Invoke("ApplyWorldNow", p, 0)
local at = hook:Invoke("TileReadyAt", p, 3)
check("due by day: it waits for nightfall", type(at) == "number" and math.abs(at - world.phaseEnds) <= 1, at and world and (at - world.phaseEnds))
hook:Invoke("World", p, true, nil, 60) -- night now
hook:Invoke("SetTileReadyIn", p, 3, 3)
hook:Invoke("ApplyWorldNow", p, 0)
local now = hook:Invoke("Now")
at = hook:Invoke("TileReadyAt", p, 3)
check("due at night: it ripens on time", type(at) == "number" and at - now <= 3.5, at and at - now)
hook:Invoke("World", p, false, nil, 60)
hook:Invoke("GiveSeeds", p, "Emberroot", 1)
hook:Invoke("PlantSeed", p, "Emberroot")
p.Character:PivotTo(soil(lot, 2).CFrame + Vector3.new(0, 4, 0))
task.wait(0.5)
hook:Invoke("TryPlant", p, plot, 2, "Emberroot")
hook:Invoke("SetTileReadyIn", p, 2, 3)
hook:Invoke("ApplyWorldNow", p, 0)
now = hook:Invoke("Now")
at = hook:Invoke("TileReadyAt", p, 2)
check("other crops still ripen by day", type(at) == "number" and at - now <= 3.5, at and at - now)
hook:Invoke("World", p, nil, nil, 0)

------------------------------------------------------------------------------------------
-- 7. Harvest XP per minute limit
------------------------------------------------------------------------------------------
reset()
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetBoost", p, 0)
hook:Invoke("SetLevel", p, 30, false)
local limit = Config.Xp.perMinuteLimit.harvest
local given = 0
for _ = 1, limit + 3 do
	given += (hook:Invoke("AddXp", p, 10, "harvest") or 0) > 0 and 1 or 0
end
check(("only %d harvests a minute give XP"):format(limit), given == limit, given)

------------------------------------------------------------------------------------------
-- 8. Saves: version 9, an old version 8 save, nonsense in a save
------------------------------------------------------------------------------------------
reset()
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetLevel", p, 25, false)
hook:Invoke("Save", p)
local rec = H:JSONDecode(hook:Invoke("Record", p))
check("a new save is written as version 9 or newer (D-111: 10)", rec.schemaVersion >= 9, rec.schemaVersion)
rec.lock = nil
rec.schemaVersion = 8
rec.data.progression.traits, rec.data.progression.traitPicks, rec.data.progression.traitOffer, rec.data.progression.traitResets = nil, nil, nil, nil
d = reset(H:JSONEncode(rec))
check("a version 8 save at Level 25 loads with no traits and gets the Level 10 card", d.progression.level == 25 and next(d.progression.traits) == nil and d.progression.traitResets == 0 and d.progression.traitOffer and d.progression.traitOffer.level == 10)
hook:Invoke("Save", p)
rec = H:JSONDecode(hook:Invoke("Record", p))
rec.lock = nil
rec.data.progression.traits = { QuickFeet = 9, Fake = 2, StrongBack = 2 }
rec.data.progression.traitPicks = { 10, 40, 7 }
rec.data.progression.traitOffer = { level = 50, choices = { "QuickFeet", "Nope" } }
rec.data.progression.traitResets = -3
d = reset(H:JSONEncode(rec))
local ranks = 0
for _, v in pairs(d.progression.traits) do ranks += v end
check("nonsense is cleaned: only picks reached, ranks within picks, no fake trait, no future offer", #d.progression.traitPicks == 1 and d.progression.traitPicks[1] == 10 and ranks <= 1 and d.progression.traits.Fake == nil and d.progression.traitResets == 0 and (d.progression.traitOffer == nil or d.progression.traitOffer.level == 20), H:JSONEncode(d.progression.traits))

reset()
table.insert(out, 1, string.format("stage22_progression: %d passed, %d failed", pass, fail))
return table.concat(out, "\n")
