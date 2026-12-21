-- datamodel: Server (during a playtest, one player). Stage 16 Harvester pets.
-- Checks: buying (Level, Coins, bad names, exactly once, one of each), one Harvester out at a
-- time, no merging, pulling ripe crops into the bag exactly once at the pet's pace, no XP and
-- no bonus Coins, what it leaves alone (favourite kinds, Giant crops, a crop being tugged),
-- the full-bag pause, stopping when put away, the pull path refusing another farm and bad
-- requests, the special powers (replant, sell, Giant first, line, whole farm, night speed),
-- old saves and a rejoin. Takes about 1 minute.
-- NOT covered (needs 2 players): a crop a thief is holding, another player's farm with a real
-- owner, 16 players at once. Uses the Studio-only hook and the in-memory store. Never real data.
local H = game:GetService("HttpService")
local hook = game:GetService("ServerStorage").GameplayTestHook
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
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
		if type(d) == "table" and d.farming and d.economy then return d end
		task.wait(0.25)
	end
end
local function code(r) return type(r) == "table" and (tostring(r.ok) .. "/" .. tostring(r.code)) or tostring(r) end
local function refused(r, c) return type(r) == "table" and r.ok == false and r.code == c end

if hook:Invoke("ResetProfile", p) ~= true then
	return "STOPPED: real saving is on. Turn off Studio access to API services to run this test."
end
data()
hook:Invoke("TutorialSkip", p)
hook:Invoke("SetBoost", p, 0) -- no Welcome Boost: one pull gives exactly the crop's own amount
for _, id in ipairs(data().pets.equipped) do
	hook:Invoke("Unequip", p, id) -- no Worker pets: no extra crops, no sale bonus
	task.wait(0.25)
end

local CROP = "Emberroot"
local PER_PULL = Config.Crops[CROP].harvestQuantity
local KEY = CROP .. "|Normal|None"
local plot = p:GetAttribute("CropPlotId")
local lot = workspace.NightgardenMap.CropFarmDistrict:FindFirstChild(string.format("CropPlot_%02d", plot))
local T = {} -- the tiles a new farm has
for i, spot in ipairs(Config.TileLayout) do
	if spot.tier <= 0 then table.insert(T, i) end
end
local function part(i) return lot.PlantingTiles:FindFirstChild("Tile_" .. i) end

-- The server's own tick leaves this player's Harvester alone, so only this test's steps make
-- it act. (This script has its own copy of Config, so it cannot change the server's numbers:
-- the hook does that.) The night test lets the server's tick work at the real pace.
local function hold(on) hook:Invoke("HarvesterHold", p, on) end
local realLimit = hook:Invoke("HarvesterBagLimit", p)

local function bag()
	local n, d = 0, data()
	for _, s in pairs(d.economy.inventory) do n += s.count end
	return n, d
end
local function stack(key)
	local s = data().economy.inventory[key]
	return s and s.count or 0
end
local function planted(d) -- tiles that hold a crop, as a set and a count
	local set, n = {}, 0
	for _, i in ipairs(T) do
		if d.farming.tiles[tostring(i)] then set[i] = true n += 1 end
	end
	return set, n
end
local function ripe(d)
	local now, n = hook:Invoke("Now", p), 0
	for _, i in ipairs(T) do
		local t = d.farming.tiles[tostring(i)]
		if t and t.readyAt <= now then n += 1 end
	end
	return n
end
-- every tile gets a ripe, normal crop
local function fill()
	local d = data()
	for _, i in ipairs(T) do
		if not d.farming.tiles[tostring(i)] then hook:Invoke("AutoPlant", p, plot, i, CROP) end
		hook:Invoke("SetTileMutation", p, i, "None", "Normal")
		hook:Invoke("SetTileReadyNow", p, i)
		part(i):SetAttribute("Tug", nil)
	end
end
local function step() return hook:Invoke("HarvesterStep", p, false, true) end -- acts now
local function tick() return hook:Invoke("HarvesterStep", p, false, false) end -- keeps its pace
local function petId(species)
	for id, pet in pairs(data().pets.owned) do
		if pet.species == species then return id end
	end
end
local function harvestersOut(d)
	local n = 0
	for _, id in ipairs(d.pets.equipped) do
		local def = Config.Pets[d.pets.owned[id].species]
		if def and def.role == "Harvester" then n += 1 end
	end
	return n
end
local function buy(species) return hook:Invoke("BuyHarvester", p, species) end
-- puts this Harvester out instead of the one that is out, and lets its first wait begin
local function switchTo(species)
	local d = data()
	for _, id in ipairs(d.pets.equipped) do
		hook:Invoke("Unequip", p, id)
		task.wait(0.25)
	end
	local r = hook:Invoke("Equip", p, petId(species))
	task.wait(0.25)
	tick()
	return r
end

local ok, err = pcall(function()
	------------------------------------------------------------------------------------------
	-- 1. Buying
	------------------------------------------------------------------------------------------
	hold(true)
	local price = Config.HarvesterPrices.Rare
	local pets0 = 0
	for _ in pairs(data().pets.owned) do pets0 += 1 end
	local function petCount() local n = 0 for _ in pairs(data().pets.owned) do n += 1 end return n end
	hook:Invoke("SetCoins", p, price.coins * 4)
	local r = buy("SilverStag")
	check("buy below Level 30: refused, and the reason names the Level", refused(r, "level") and string.find(r.message, "Level 30") ~= nil, code(r) .. " " .. tostring(r and r.message))
	check("buy below the Level: no Coins taken, no pet given", data().economy.coins == price.coins * 4 and petCount() == pets0)
	task.wait(1.1)
	hook:Invoke("SetLevel", p, price.level)
	hook:Invoke("SetCoins", p, price.coins - 1)
	r = buy("SilverStag")
	check("buy with 1 Coin too few: refused, and the reason names the price", refused(r, "coins") and string.find(r.message, "250,000") ~= nil, code(r) .. " " .. tostring(r and r.message))
	check("buy with too few Coins: no Coins taken, no pet given", data().economy.coins == price.coins - 1 and petCount() == pets0)
	local badOk, badInfo = true, ""
	for i, b in ipairs({ "DuskRabbit", "Nope", 5, {}, false, string.rep("x", 500), 0 / 0 }) do
		local br = buy(b)
		if not refused(br, "bad_pet") then badOk = false badInfo ..= i .. ":" .. code(br) .. " " end
	end
	check("7 bad names (a Worker pet, unknown, number, table, false, long text, NaN): all refused", badOk and petCount() == pets0, badInfo)
	task.wait(1.1)
	hook:Invoke("SetCoins", p, price.coins + 100000)
	r = buy("SilverStag")
	local d = data()
	local stag = petId("SilverStag")
	check("buy at Level 30 with the Coins: works", r and r.ok and r.code == "bought", code(r))
	check("the price is taken exactly (250,000)", d.economy.coins == 100000, d.economy.coins)
	check("one Silver Stag is in the collection, locked, Level 1", petCount() == pets0 + 1 and stag ~= nil and d.pets.owned[stag].locked == true and d.pets.owned[stag].level == 1)
	check("it is put out at once (a pet slot was free)", table.find(d.pets.equipped, stag) ~= nil and harvestersOut(d) == 1)
	r = buy("SilverStag")
	check("a second buy at once is rate limited", refused(r, "rate_limited"), code(r))
	task.wait(1.1)
	hook:Invoke("SetCoins", p, price.coins * 2)
	r = buy("SilverStag")
	check("buying the same Harvester again: refused (one of each)", refused(r, "owned"), code(r))
	check("bought exactly once: still one Stag, no more Coins taken", petCount() == pets0 + 1 and data().economy.coins == price.coins * 2, data().economy.coins)
	task.wait(1.1)
	hook:Invoke("SetCoins", p, 30000000)
	r = buy("LanternRaccoon")
	check("an Epic Harvester at Level 30: refused (needs Level 35)", refused(r, "level"), code(r))
	task.wait(1.1)
	hook:Invoke("SetLevel", p, 50)
	for _, species in ipairs({ "LanternRaccoon", "HarvestMoose", "TwilightLemur", "SunsackPelican", "ScythewingEagle", "MidasOx" }) do
		r = buy(species)
		if not (r and r.ok) then check("buy " .. species, false, code(r)) end
		task.wait(1.1)
	end
	d = data()
	local spent = 30000000 - d.economy.coins
	local want = Config.HarvesterPrices.Epic.coins * 2 + Config.HarvesterPrices.Rare.coins + Config.HarvesterPrices.Legendary.coins * 2 + Config.HarvesterPrices.Mythic.coins
	check("six more Harvesters at Level 50: each price taken exactly", spent == want and petCount() == pets0 + 7, spent .. " of " .. want)
	check("only one Harvester is out: the new ones wait in the collection", harvestersOut(d) == 1 and #d.pets.equipped == 1)
	r = hook:Invoke("Equip", p, petId("LanternRaccoon"))
	check("putting a second Harvester out: refused, with the reason", refused(r, "one_harvester") and string.find(r.message, "Silver Stag") ~= nil, code(r) .. " " .. tostring(r and r.message))
	check("still only one Harvester out", harvestersOut(data()) == 1)
	task.wait(0.6)
	r = hook:Invoke("Merge", p, stag)
	check("a Harvester cannot be merged", refused(r, "no_merge"), code(r))
	local st = H:JSONDecode(hook:Invoke("State", p))
	local shown
	for _, pet in ipairs(st.pets) do
		if pet.id == stag then shown = pet end
	end
	check("the pet list data shows it as a Harvester", shown ~= nil and shown.role == "Harvester" and shown.species == "SilverStag" and shown.equipped == true and shown.merge == nil)

	------------------------------------------------------------------------------------------
	-- 2. Pulling: exactly once, at its pace, no XP, no bonus
	------------------------------------------------------------------------------------------
	hook:Invoke("GiveSeeds", p, CROP, 500)
	fill()
	hook:Invoke("Unequip", p, stag)
	local none = tick() == nil -- put away: its work is forgotten
	task.wait(0.25)
	hook:Invoke("Equip", p, stag)
	local s = tick()
	local _, n = planted(data())
	check("just put out: it waits one turn first, nothing pulled", none and n == #T and s and s.state == "idle", n .. " " .. tostring(s and s.state))
	d = data()
	local xp0, level0, coins0, seeds0 = d.progression.xp, d.progression.level, d.economy.coins, d.farming.seeds[CROP]
	-- stand on the last tile: the Silver Stag takes the nearest crop first
	local far = T[#T]
	p.Character:PivotTo(part(far).CFrame + Vector3.new(0, 4, 0))
	task.wait(0.5)
	s = step()
	d = data()
	local set
	set, n = planted(d)
	check("one step pulls one ripe crop into the bag", n == #T - 1 and stack(KEY) == PER_PULL and s and s.state == "working", n .. " left, bag " .. stack(KEY))
	check("Silver Stag: the nearest crop went first", set[far] == nil)
	s = tick()
	_, n = planted(data())
	check("it keeps its pace: no second crop before its time", n == #T - 1, n)
	step()
	_, n = planted(data())
	check("the next step pulls one more, each crop in the bag exactly once", n == #T - 2 and bag() == PER_PULL * 2, n .. " left, bag " .. bag())
	d = data()
	check("its pulls give no XP and no Coins", d.progression.xp == xp0 and d.progression.level == level0 and d.economy.coins == coins0, d.progression.xp - xp0)
	check("it does not use seeds (the Stag does not replant)", d.farming.seeds[CROP] == seeds0, d.farming.seeds[CROP] - seeds0)
	st = H:JSONDecode(hook:Invoke("State", p))
	check("the screen data has its status and the bag count", type(st.harvester) == "table" and st.harvester.petId == stag and st.harvester.state == "working" and st.bagCount == PER_PULL * 2, st.harvester and st.harvester.state)

	------------------------------------------------------------------------------------------
	-- 3. What it leaves alone: favourite kinds, Giant crops, a tug
	------------------------------------------------------------------------------------------
	r = hook:Invoke("ToggleFavorite", p, KEY)
	fill()
	s = step()
	step()
	_, n = planted(data())
	check("a favourite kind is left on the farm, and the status says so", r and r.ok and n == #T and stack(KEY) == PER_PULL * 2 and s.state == "left", n .. " " .. tostring(s.state))
	hook:Invoke("SetTileMutation", p, T[2], "Golden", "Normal")
	step()
	set, n = planted(data())
	check("a crop of another kind (Golden) is still pulled", n == #T - 1 and set[T[2]] == nil and stack(CROP .. "|Normal|Golden") == PER_PULL, n)
	task.wait(0.25)
	hook:Invoke("ToggleFavorite", p, KEY)
	fill()
	hook:Invoke("SetTileMutation", p, T[1], "None", "Giant")
	hook:Invoke("SetTileMutation", p, T[2], "None", "Colossal")
	part(T[3]):SetAttribute("Tug", true) -- a tug is going on at this crop
	for _ = 1, #T + 1 do step() end
	set, n = planted(data())
	check("Giant and Colossal crops and a crop being tugged are left", n == 3 and set[T[1]] and set[T[2]] and set[T[3]], n)
	part(T[3]):SetAttribute("Tug", nil)
	s = step()
	set, n = planted(data())
	check("when the tug is over that crop is pulled", n == 2 and set[T[3]] == nil, n)
	s = step()
	check("only Giant crops left: it waits (they are yours to tug)", s.state == "left", s.state)

	------------------------------------------------------------------------------------------
	-- 4. Bag full: it pauses, hand pulling still works, selling starts it again
	------------------------------------------------------------------------------------------
	fill()
	local limit = bag() + PER_PULL
	hook:Invoke("HarvesterBagLimit", p, limit)
	step()
	local full = bag()
	_, n = planted(data())
	s = step()
	local _, n2 = planted(data())
	check("bag full: it pauses and pulls nothing more", full == limit and n2 == n and s.state == "bagFull" and bag() == full, s.state .. " bag " .. bag())
	st = H:JSONDecode(hook:Invoke("State", p))
	check("bag full: the screen data says so", st.harvester.state == "bagFull" and st.bagCount == full, st.harvester.state)
	local mine
	for _, i in ipairs(T) do
		if data().farming.tiles[tostring(i)] then mine = i break end
	end
	p.Character:PivotTo(part(mine).CFrame + Vector3.new(0, 4, 0))
	task.wait(0.6)
	r = hook:Invoke("TryHarvest", p, plot, mine)
	check("bag full: you can still pull by hand", r and r.ok and bag() == full + PER_PULL, code(r))
	r = hook:Invoke("SellAll", p)
	s = step()
	check("after selling it works again", r and r.ok and s.state == "working" and bag() == PER_PULL, code(r) .. " " .. s.state .. " bag " .. bag())
	hook:Invoke("HarvesterBagLimit", p, realLimit)

	------------------------------------------------------------------------------------------
	-- 5. Put away: it stops. The pull path refuses other farms and bad requests.
	------------------------------------------------------------------------------------------
	fill()
	hook:Invoke("Unequip", p, stag)
	task.wait(0.25)
	s = step()
	local s2 = step()
	_, n = planted(data())
	check("put away: it stops at once, no status", s == nil and s2 == nil and n == #T and hook:Invoke("HarvesterStatus", p) == nil, n)
	local other = plot % 16 + 1
	local bag0 = bag()
	r = hook:Invoke("AutoHarvest", p, other, T[1])
	local r2 = hook:Invoke("AutoPlant", p, other, T[1], CROP)
	check("the pull path refuses another farm (pull and replant)", r and r.ok == false and r2 and r2.ok == false, code(r) .. " " .. code(r2))
	local badPull = true
	local info = ""
	for i, b in ipairs({ { plot, 0 / 0 }, { plot, 1.5 }, { "1", 1 }, { plot, 999 }, { plot, 0 }, { math.huge, 1 }, { nil, nil } }) do
		local br = hook:Invoke("AutoHarvest", p, b[1], b[2])
		local bp = hook:Invoke("AutoPlant", p, b[1], b[2], CROP)
		if not (br and br.ok == false and bp and bp.ok == false) then badPull = false info ..= i .. ":" .. code(br) .. "," .. code(bp) .. " " end
	end
	check("7 bad pull requests (NaN, fraction, text, out of range, nil): all refused", badPull and bag() == bag0, info)
	r = hook:Invoke("AutoHarvest", p, plot, T[1])
	r2 = hook:Invoke("AutoHarvest", p, plot, T[1])
	check("the same crop cannot be pulled twice", r and r.ok and r2 and r2.ok == false and bag() == bag0 + PER_PULL, code(r) .. " then " .. code(r2))
	r = hook:Invoke("AutoPlant", p, plot, T[1], CROP)
	r2 = hook:Invoke("AutoHarvest", p, plot, T[1])
	check("a crop that is not ripe is refused", r and r.ok and r2 and r2.ok == false, code(r) .. " then " .. code(r2))
	check("a locked tile (not unlocked yet) is refused", #Config.TileLayout > #T and hook:Invoke("AutoPlant", p, plot, #Config.TileLayout, CROP).ok == false)

	------------------------------------------------------------------------------------------
	-- 6. Special powers
	------------------------------------------------------------------------------------------
	-- Lantern Raccoon: replants if you have the seed
	switchTo("LanternRaccoon")
	fill()
	local seedsA = data().farming.seeds[CROP]
	bag0 = bag()
	step()
	d = data()
	_, n = planted(d)
	check("Lantern Raccoon: pulls one crop and plants it again with your seed", n == #T and ripe(d) == #T - 1 and d.farming.seeds[CROP] == seedsA - 1 and bag() == bag0 + PER_PULL, string.format("%d planted, %d ripe, seeds %d", n, ripe(d), d.farming.seeds[CROP] - seedsA))
	hook:Invoke("GiveSeeds", p, CROP, -9999)
	step()
	d = data()
	_, n = planted(d)
	check("Lantern Raccoon: with no seed it only pulls", n == #T - 1 and (d.farming.seeds[CROP] or 0) == 0, n)
	hook:Invoke("GiveSeeds", p, CROP, 500)

	-- Sunsack Pelican: sells normal crops for 90%, keeps special ones
	switchTo("SunsackPelican")
	fill()
	bag0, d = bag()
	coins0 = d.economy.coins
	step()
	d = data()
	local gain = d.economy.coins - coins0
	local wantGain = math.floor(Config.UnitValue(CROP, "Normal", "None") * PER_PULL * 0.9)
	check("Sunsack Pelican: a normal crop is sold for 90% and does not stay in the bag", gain == wantGain and bag() == bag0, gain .. " of " .. wantGain)
	for _, i in ipairs(T) do hook:Invoke("SetTileMutation", p, i, "Golden", "Normal") end
	coins0 = data().economy.coins
	local golden0 = stack(CROP .. "|Normal|Golden")
	step()
	check("Sunsack Pelican: a Golden crop is kept, not sold", data().economy.coins == coins0 and stack(CROP .. "|Normal|Golden") == golden0 + PER_PULL)

	-- Scythewing Eagle: four at once, Giant crops first
	switchTo("ScythewingEagle")
	fill()
	hook:Invoke("SetTileMutation", p, T[#T], "None", "Giant")
	step()
	set, n = planted(data())
	check("Scythewing Eagle: four crops in one step, the Giant one among them", n == #T - 4 and set[T[#T]] == nil and stack(CROP .. "|Giant|None") == PER_PULL, n)

	-- Harvest Moose: three in a straight line
	switchTo("HarvestMoose")
	fill()
	step()
	set, n = planted(data())
	local gone, sameLine, first = {}, true, nil
	for _, i in ipairs(T) do
		if not set[i] then
			table.insert(gone, i)
			local spot = Config.TileLayout[i]
			first = first or spot
			sameLine = sameLine and spot.part == first.part and (spot.offset.Z == first.offset.Z or spot.offset.X == first.offset.X)
		end
	end
	check("Harvest Moose: up to three crops, all in one line", #gone >= 2 and #gone <= 3 and sameLine, table.concat(gone, ","))

	-- Midas Ox: the whole farm at once
	switchTo("MidasOx")
	fill()
	bag0 = bag()
	step()
	_, n = planted(data())
	check("Midas Ox: the whole farm in one step, every crop once", n == 0 and bag() == bag0 + PER_PULL * #T, n .. " left, bag +" .. (bag() - bag0))

	-- Twilight Lemur: the server's own tick does the work, twice as fast at night
	hold(false)
	local function run(night)
		hook:Invoke("World", p, night, nil, 30)
		switchTo("TwilightLemur")
		fill()
		local t0 = os.clock()
		repeat task.wait(0.1) local _, c = planted(data()) until c < #T or os.clock() - t0 > 6
		local started = os.clock() - t0
		task.wait(4.5)
		local _, left = planted(data())
		return #T - 1 - left, started
	end
	local byDay, dayStart = run(false)
	local byNight = run(true)
	hook:Invoke("World", p, nil, nil, 0)
	check("Twilight Lemur: the server's own tick pulls the first crop after its 2 s wait", dayStart >= 1.5 and dayStart <= 4, string.format("%.1f s", dayStart))
	check("Twilight Lemur by day: 1 crop every 2 s (2 more in 4.5 s)", byDay == 2, byDay)
	check("Twilight Lemur at night: twice as fast (4 more in 4.5 s)", byNight >= 4 and byNight <= 5, byNight)
	hold(true)

	------------------------------------------------------------------------------------------
	-- 7. Saved data: a rejoin, an old save, a broken save
	------------------------------------------------------------------------------------------
	-- Stage 23 fix (D-111 gap): a Rainbow Harvester's FIRST wait is shortened by its farm boost too
	do
		hook:Invoke("Save", p)
		local rr = H:JSONDecode(hook:Invoke("Record", p))
		rr.lock = nil
		rr.data.pets.owned[petId("SilverStag")].variant = "Rainbow"
		hook:Invoke("ResetProfile", p, H:JSONEncode(rr))
		data()
		switchTo("SilverStag")
		local hs = hook:Invoke("HarvesterStatus", p)
		local interval = Config.Pets.SilverStag.harvest.interval
		local want = interval / (1 + Config.PetBoost("Rainbow", false, "farm"))
		check("Rainbow Harvester: the first wait is shortened by its farm boost", hs and math.abs(hs.nextIn - want) < 0.5, hs and string.format("%.2f s (want %.2f, plain %.2f)", hs.nextIn, want, interval))
		rr.data.pets.owned[petId("SilverStag")].variant = "Normal"
		hook:Invoke("ResetProfile", p, H:JSONEncode(rr))
		data()
	end

	switchTo("SilverStag")
	hook:Invoke("Rejoin", p, 0)
	d = data()
	local hs = hook:Invoke("HarvesterStatus", p)
	check("rejoin: the Harvester is still out, and waits one turn again", harvestersOut(d) == 1 and table.find(d.pets.equipped, petId("SilverStag")) ~= nil and (hs == nil or hs.state == "idle"), hs and hs.state)
	hook:Invoke("Save", p)
	local rec = H:JSONDecode(hook:Invoke("Record", p))
	check("a new save is written as the current version", rec.schemaVersion >= 7 and type(rec.data.settings.lessons) == "table", rec.schemaVersion)
	local coinsSaved, petsSaved = rec.data.economy.coins, petCount()
	-- an old (version 4) save: no lessons, and two Harvesters out (must be cleaned to one)
	rec.lock = nil
	rec.schemaVersion = 4
	rec.data.settings.lessons = nil
	rec.data.pets.equipped = { petId("SilverStag"), petId("LanternRaccoon") }
	hook:Invoke("ResetProfile", p, H:JSONEncode(rec))
	d = data()
	check("a version 4 save loads: Coins, Level and pets are kept", d.economy.coins == coinsSaved and d.progression.level == 50 and petCount() == petsSaved, d.economy.coins)
	check("a version 4 save gets the lessons list", type(d.settings.lessons) == "table" and next(d.settings.lessons) == nil)
	check("two Harvesters out in a save: cleaned to one, both still owned", harvestersOut(d) == 1 and petId("SilverStag") ~= nil and petId("LanternRaccoon") ~= nil, harvestersOut(d))
	hook:Invoke("Save", p)
	rec = H:JSONDecode(hook:Invoke("Record", p))
	check("it is saved again as the current version", rec.schemaVersion >= 7, rec.schemaVersion)
	-- a save from before Stage 16 (no Harvesters), and a save with wrong lesson values
	rec.lock = nil
	rec.schemaVersion = 4
	rec.data.settings.lessons = nil
	for id, pet in pairs(rec.data.pets.owned) do
		if Config.Pets[pet.species].role == "Harvester" then rec.data.pets.owned[id] = nil end
	end
	rec.data.pets.equipped = {}
	hook:Invoke("ResetProfile", p, H:JSONEncode(rec))
	d = data()
	check("a save with no Harvesters loads, and nothing is out", petCount() == petsSaved - 7 and harvestersOut(d) == 0 and hook:Invoke("HarvesterStatus", p) == nil, petCount())
	hook:Invoke("Save", p)
	rec = H:JSONDecode(hook:Invoke("Record", p))
	rec.lock = nil
	rec.data.settings.lessons = { ward = true, bogus = true, daily = "yes", merge = false }
	hook:Invoke("ResetProfile", p, H:JSONEncode(rec))
	d = data()
	local kept = {}
	for k, v in pairs(d.settings.lessons) do table.insert(kept, k .. "=" .. tostring(v)) end
	check("wrong lesson values in a save are cleaned (only ward stays)", #kept == 1 and d.settings.lessons.ward == true, table.concat(kept, " "))
end)

-- leave things as they were
hold(false)
hook:Invoke("HarvesterBagLimit", p, realLimit)
hook:Invoke("World", p, nil, nil, 0)
if not ok then
	check("the test ran to the end", false, err)
end
hook:Invoke("ResetProfile", p)
return pass .. " passed, " .. fail .. " failed\n" .. table.concat(out, "\n")
