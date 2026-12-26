--!strict
-- Stage 9C (SUCCESS_PLAN A4, A5, A8, A9): Field Guide, daily gift, three daily tasks, stats
-- for leaderboards, friend boost, Farm Worth and the "while you were away" card.
-- Every reward is granted by the server in the same step that sets its claimed flag, with
-- no yields in between, so it can be claimed once only (a profile is open on one server at
-- a time). Other modules report events here; this module never calls them back.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Clock = require(Gameplay.Data.Clock)
local Net = require(Gameplay.Net)
local Analytics = require(Gameplay.Analytics)
local Log = require(Gameplay.Log)

local Social = {}

export type Result = { ok: boolean, code: string, message: string }
local function fail(code: string, message: string): Result
	return { ok = false, code = code, message = message }
end

-- Set by GameplayService (avoids a require loop): gives a pet, returns its id or nil.
Social.GrantPet = nil :: ((player: Player, species: string) -> string?)?

function Social.Today(): number
	return Clock.Now() // 86400
end

------------------------------------------------------------------------------------------
-- Rewards
------------------------------------------------------------------------------------------
export type Reward = { coins: number?, seeds: { [string]: number }?, pet: string? }

function Social.Describe(r: Reward): string
	local parts = {}
	if r.coins then
		table.insert(parts, string.format("%d Coins", r.coins))
	end
	if r.seeds then
		for _, cropId in ipairs(Config.CropOrder) do
			local n = r.seeds[cropId]
			if n then
				table.insert(parts, string.format("%d %s seed%s", n, Config.Crops[cropId].displayName, n == 1 and "" or "s"))
			end
		end
	end
	if r.pet then
		local def = Config.GetPet(r.pet)
		table.insert(parts, def and (def.rarity .. " pet: " .. def.name) or r.pet)
	end
	return table.concat(parts, ", ")
end

-- A pet reward needs a free place in the collection. Checked BEFORE a claim is marked, so
-- a full collection can never swallow the pet: the player makes room and claims again.
local function roomFor(profile: Bridge.Profile, r: Reward): boolean
	if not r.pet then
		return true
	end
	local owned = 0
	for _ in pairs(profile.pets.owned) do
		owned += 1
	end
	return Social.GrantPet ~= nil and owned < Config.MaxPets
end
local PETS_FULL = "Your pet collection is full. Make room, then claim this reward."

-- Applies a reward to a writable profile. No yields.
local function grant(player: Player, profile: Bridge.Profile, r: Reward)
	if r.coins then
		profile.economy.coins = math.min(profile.economy.coins + r.coins, Config.MaxCoins)
	end
	if r.seeds then
		for cropId, n in pairs(r.seeds) do
			if Config.GetCrop(cropId) then
				profile.farming.seeds[cropId] = math.min((profile.farming.seeds[cropId] or 0) + n, Config.MaxSeeds)
			end
		end
	end
	if r.pet and Social.GrantPet then
		Social.GrantPet(player, r.pet)
	end
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
end

------------------------------------------------------------------------------------------
-- Daily gift and tasks
------------------------------------------------------------------------------------------
local function taskDef(id: string): any
	for _, t in ipairs(Config.DailyTasks.pool) do
		if t.id == id then
			return t
		end
	end
	return nil
end

-- New day: pick today's three tasks (the same for this player all day, on any server).
local function ensureTasks(player: Player, social: Bridge.SocialData): boolean
	local today = Social.Today()
	if social.tasks.day == today and #social.tasks.list == Config.DailyTasks.count then
		return false
	end
	local pool = {}
	for _, t in ipairs(Config.DailyTasks.pool) do
		table.insert(pool, t.id)
	end
	local rng = Random.new((player.UserId % 1000003) * 31 + today)
	local list = {}
	for _ = 1, math.min(Config.DailyTasks.count, #pool) do
		table.insert(list, table.remove(pool, rng:NextInteger(1, #pool)))
	end
	social.tasks = { day = today, list = list, progress = {}, claimed = {} }
	return true
end

-- Finish plan part 7: Season listens here to what players do (set there: no require loop).
Social.OnActivity = nil :: ((player: Player, what: string, amount: number) -> ())?

-- Counts progress on a daily task ("plant", "harvest", "perfect", "earn", "sell", "hatch").
function Social.Task(player: Player, id: string, amount: number)
	if Social.OnActivity then
		Social.OnActivity(player, id, amount)
	end
	local profile = Bridge.GetWritable(player)
	if not profile or amount <= 0 then
		return
	end
	local social = profile.social
	ensureTasks(player, social)
	if not table.find(social.tasks.list, id) or social.tasks.claimed[id] then
		return
	end
	local def = taskDef(id)
	local before = social.tasks.progress[id] or 0
	if before >= def.goal then
		return
	end
	local now = math.min(before + amount, def.goal)
	social.tasks.progress[id] = now
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	if now >= def.goal then
		Net.Tell(player, "Daily task done! Claim your reward in Daily.", "success")
	end
end

function Social.ClaimDaily(player: Player): Result
	if not Net.Allow(player, "claim") then
		return fail("rate_limited", "Slow down a little.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your data isn't loaded.")
	end
	local d = profile.social.daily
	local today = Social.Today()
	if d.lastDay >= today then
		return fail("claimed", "You already took today's gift. Come back tomorrow!")
	end
	-- a missed day pauses the row: the next gift is simply the next one (never reset)
	local n = d.streak % #Config.DailyGifts + 1
	local reward = Config.DailyGifts[n]
	if not roomFor(profile, reward) then
		return fail("pets_full", PETS_FULL)
	end
	-- the claimed mark and the gift, in one step with no yields
	d.lastDay = today
	d.streak = n
	grant(player, profile, reward)
	Log.Info("daily", "%d claimed day %d", player.UserId, n)
	Analytics.Event(player, "DailyGiftClaimed", 1, "Day - " .. n)
	return { ok = true, code = "claimed", message = string.format("Day %d gift: %s!", n, Social.Describe(reward)) }
end

function Social.ClaimTask(player: Player, id: any): Result
	if type(id) ~= "string" or #id > 40 then
		return fail("bad_request", "That task doesn't exist.")
	end
	if not Net.Allow(player, "claim") then
		return fail("rate_limited", "Slow down a little.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your data isn't loaded.")
	end
	local social = profile.social
	ensureTasks(player, social)
	local def = taskDef(id)
	if not def or not table.find(social.tasks.list, id) then
		return fail("bad_request", "That isn't one of today's tasks.")
	end
	if social.tasks.claimed[id] then
		return fail("claimed", "You already claimed that task.")
	end
	if (social.tasks.progress[id] or 0) < def.goal then
		return fail("not_done", "Finish the task first.")
	end
	if not roomFor(profile, def.reward) then
		return fail("pets_full", PETS_FULL)
	end
	social.tasks.claimed[id] = true
	grant(player, profile, def.reward)
	Log.Info("daily", "%d claimed task %s", player.UserId, id)
	Analytics.Event(player, "DailyTaskClaimed", 1, "Task - " .. id)
	if Social.OnActivity then
		Social.OnActivity(player, "daily", 1)
	end
	return { ok = true, code = "claimed", message = "Task reward: " .. Social.Describe(def.reward) }
end

------------------------------------------------------------------------------------------
-- Field Guide
------------------------------------------------------------------------------------------
local function count(t: { [string]: boolean }): number
	local n = 0
	for _ in pairs(t) do
		n += 1
	end
	return n
end

function Social.CropEntriesTotal(): number
	return #Config.CropOrder * #Config.Sizes * (#Config.Mutations + 1)
end

function Social.OnCrop(player: Player, crop: string, size: string, mutation: string)
	local profile = Bridge.GetWritable(player)
	if not profile then
		return
	end
	local key = Bridge.StackKey(crop, size, mutation)
	local value = Config.UnitValue(crop, size, mutation)
	local stats = profile.social.stats
	if value > stats.bestCrop then
		stats.bestCrop = value
		Bridge.MarkDirty(player)
	end
	if not profile.social.guide.crops[key] then
		profile.social.guide.crops[key] = true
		Bridge.MarkDirty(player)
		Net.MarkStateDirty(player)
		local name = (size ~= "Normal" and (size .. " ") or "") .. (mutation ~= "None" and (mutation .. " ") or "") .. crop
		Net.Tell(player, "First " .. name .. "!", "success")
	end
end

function Social.OnPet(player: Player, species: string)
	local profile = Bridge.GetWritable(player)
	if profile and Config.GetPet(species) and not profile.social.guide.pets[species] then
		profile.social.guide.pets[species] = true
		Bridge.MarkDirty(player)
		Net.MarkStateDirty(player)
	end
end

-- key: "crop:5", "pet:10" or "egg:MeadowEgg"
function Social.ClaimGuide(player: Player, key: any): Result
	if type(key) ~= "string" or #key > 40 then
		return fail("bad_request", "That reward doesn't exist.")
	end
	if not Net.Allow(player, "claim") then
		return fail("rate_limited", "Slow down a little.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your data isn't loaded.")
	end
	local guide = profile.social.guide
	if guide.claimed[key] then
		return fail("claimed", "You already claimed that reward.")
	end
	local kind, arg = string.match(key, "^(%a+):(%w+)$")
	local reward: Reward? = nil
	if kind == "crop" or kind == "pet" then
		local have = count(kind == "crop" and guide.crops or guide.pets)
		for _, m in ipairs(kind == "crop" and Config.FieldGuide.cropRewards or Config.FieldGuide.petRewards) do
			if tostring(m.at) == arg then
				if have < m.at then
					return fail("not_done", string.format("Find %d different %s first (you have %d).", m.at, kind == "crop" and "crops" or "pets", have))
				end
				reward = m.reward
			end
		end
	elseif kind == "egg" then
		local egg = Config.GetEgg(arg)
		if egg then
			for _, o in ipairs(egg.odds) do
				if not guide.pets[o.pet] then
					return fail("not_done", "Find every pet from the " .. egg.name .. " first.")
				end
			end
			reward = Config.FieldGuide.eggSetReward
		end
	end
	if not reward then
		return fail("bad_request", "That reward doesn't exist.")
	end
	if not roomFor(profile, reward) then
		return fail("pets_full", PETS_FULL)
	end
	guide.claimed[key] = true
	grant(player, profile, reward)
	Log.Info("guide", "%d claimed %s", player.UserId, key)
	Analytics.Event(player, "GuideRewardClaimed", 1, "Reward - " .. key)
	return { ok = true, code = "claimed", message = "Field Guide reward: " .. Social.Describe(reward) }
end

------------------------------------------------------------------------------------------
-- Sales, friends, Farm Worth
------------------------------------------------------------------------------------------
local friendsOf: { [Player]: { [number]: boolean } } = {}

-- Called once per join (yields: IsFriendsWith is a web call), off the main path.
function Social.LoadFriends(player: Player)
	local set = {}
	friendsOf[player] = set
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			local ok, yes = pcall(player.IsFriendsWith, player, other.UserId)
			if ok and yes then
				set[other.UserId] = true
				local theirs = friendsOf[other]
				if theirs then
					theirs[player.UserId] = true
				end
			end
		end
	end
end

function Social.FriendsHere(player: Player): number
	local set = friendsOf[player]
	local n = 0
	if set then
		for _, other in ipairs(Players:GetPlayers()) do
			if set[other.UserId] then
				n += 1
			end
		end
	end
	return n
end

function Social.FriendBoost(player: Player): number
	return math.min(Social.FriendsHere(player) * Config.FriendBoost.perFriend, Config.FriendBoost.max)
end

function Social.OnSold(player: Player, coins: number)
	local profile = Bridge.GetWritable(player)
	if profile and coins > 0 then
		profile.social.stats.coinsEarned = math.min(profile.social.stats.coinsEarned + coins, Config.MaxCoins)
		Bridge.MarkDirty(player)
	end
	Social.Task(player, "sell", 1)
	Social.Task(player, "earn", coins)
end

function Social.AddStat(player: Player, stat: string, amount: number)
	local profile = Bridge.GetWritable(player)
	if profile and (profile.social.stats :: any)[stat] ~= nil then
		(profile.social.stats :: any)[stat] += amount
		Bridge.MarkDirty(player)
	end
end

-- Value of the ripe crops in the ground (A9).
function Social.FarmWorth(player: Player): number
	local profile = Bridge.Get(player)
	if not profile then
		return 0
	end
	local now, total = Clock.Now(), 0
	for _, tile in pairs(profile.farming.tiles) do
		local crop = Config.GetCrop(tile.crop)
		for _, f in ipairs(Bridge.Fruits(tile)) do
			if now >= f.readyAt then
				total += Config.UnitValue(tile.crop, f.size, f.mutation) * (crop and crop.harvestQuantity or 1)
			end
		end
	end
	return total
end

------------------------------------------------------------------------------------------
-- Snapshot for the client and the "while you were away" card
------------------------------------------------------------------------------------------
function Social.Snapshot(player: Player): { [string]: any }?
	local profile = Bridge.GetWritable(player)
	if not profile then
		return nil
	end
	local social = profile.social
	if ensureTasks(player, social) then
		Bridge.MarkDirty(player)
	end
	local tasks = {}
	for _, id in ipairs(social.tasks.list) do
		local def = taskDef(id)
		table.insert(tasks, {
			id = id,
			text = string.format(def.text, def.goal),
			progress = social.tasks.progress[id] or 0,
			goal = def.goal,
			claimed = social.tasks.claimed[id] == true,
			reward = Social.Describe(def.reward),
		})
	end
	local today = Social.Today()
	local nextGift = social.daily.streak % #Config.DailyGifts + 1
	return {
		dailyReady = social.daily.lastDay < today,
		dailyDay = nextGift,
		dailyNext = Social.Describe(Config.DailyGifts[nextGift]),
		secondsToTomorrow = (today + 1) * 86400 - Clock.Now(),
		tasks = tasks,
		guide = {
			crops = social.guide.crops,
			pets = social.guide.pets,
			claimed = social.guide.claimed,
			cropTotal = Social.CropEntriesTotal(),
		},
		stats = table.clone(social.stats),
		friendBoost = Social.FriendBoost(player),
	}
end

-- Built on join: what grew while the player was away and the best find.
function Social.ReturnCard(player: Player, awaySeconds: number): { [string]: any }?
	if awaySeconds < Config.ReturnCardMinAway then
		return nil
	end
	local profile = Bridge.Get(player)
	if not profile then
		return nil
	end
	local now = Clock.Now()
	local ready, best, bestName = 0, 0, nil
	for _, tile in pairs(profile.farming.tiles) do
		for _, f in ipairs(Bridge.Fruits(tile)) do
			if now >= f.readyAt then
				ready += 1
				local v = Config.UnitValue(tile.crop, f.size, f.mutation)
				if v > best then
					best = v
					bestName = (f.size ~= "Normal" and (f.size .. " ") or "") .. (f.mutation ~= "None" and (f.mutation .. " ") or "") .. tile.crop
				end
			end
		end
	end
	return {
		awayMinutes = math.floor(awaySeconds / 60),
		capped = awaySeconds > Config.OfflineGrowthCapSeconds,
		ready = ready,
		best = bestName,
		bestValue = best,
		dailyReady = profile.social.daily.lastDay < Social.Today(),
	}
end

------------------------------------------------------------------------------------------
-- Leaderboards (OrderedDataStore). Weekly and all-time, global. Failures (for example Studio
-- with API access off) only mean no board; they never touch player data.
------------------------------------------------------------------------------------------
local lastPublished: { [Player]: number } = {}
local tops: { [string]: { { name: string, value: number } } } = {}
local stores: { [string]: OrderedDataStore } = {}
local available = true

local function store(name: string): OrderedDataStore?
	if not available then
		return nil
	end
	if not stores[name] then
		local ok, s = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, Config.Leaderboards.store, name)
		if not ok then
			available = false
			return nil
		end
		stores[name] = s
	end
	return stores[name]
end

local function week(): number
	return Clock.Now() // (7 * 86400)
end

-- Sends this player's scores (yields). Private servers don't count (A8), and neither does a
-- Studio test session that runs on the in-memory store (test numbers stay off the boards).
-- Reads the profile before its first yield, so a call started just before the player's data
-- is released still sends their final scores.
function Social.Publish(player: Player, force: boolean?)
	if game.PrivateServerId ~= "" or not available or not Bridge.IsPersistent() then
		return
	end
	local t = os.clock()
	if not force and lastPublished[player] and t - lastPublished[player] < Config.Leaderboards.publishSeconds then
		return
	end
	lastPublished[player] = t
	local profile = Bridge.Get(player)
	if not profile then
		return
	end
	for _, b in ipairs(Config.Leaderboards.boards) do
		local value = math.floor((profile.social.stats :: any)[b.id] or 0)
		for _, name in ipairs({ b.id .. "_all", b.id .. "_w" .. week() }) do
			local s = store(name)
			if s and value > 0 then
				local ok, err = pcall(function()
					s:UpdateAsync(tostring(player.UserId), function(old)
						return math.max(tonumber(old) or 0, value)
					end)
				end)
				if not ok then
					Log.Warn("leaderboard", "publish failed: %s", tostring(err))
					if string.find(tostring(err), "Studio", 1, true) then
						available = false
					end
					return
				end
			end
		end
	end
end

-- Reads the top lists (yields). Names are looked up once and cached.
local names: { [number]: string } = {}
function Social.RefreshTops()
	if not available then
		return
	end
	for _, b in ipairs(Config.Leaderboards.boards) do
		for _, suffix in ipairs({ "_all", "_w" .. week() }) do
			local s = store(b.id .. suffix)
			if not s then
				return
			end
			local ok, pages = pcall(s.GetSortedAsync, s, false, Config.Leaderboards.top)
			if not ok then
				Log.Warn("leaderboard", "read failed: %s", tostring(pages))
				if string.find(tostring(pages), "Studio", 1, true) then
					available = false
				end
				return
			end
			local list = {}
			for _, entry in ipairs((pages :: any):GetCurrentPage()) do
				local uid = tonumber(entry.key) or 0
				if not names[uid] then
					local okName, n = pcall(Players.GetNameFromUserIdAsync, Players, uid)
					names[uid] = okName and n or "Player"
				end
				table.insert(list, { name = names[uid], value = entry.value })
			end
			tops[b.id .. (suffix == "_all" and "_all" or "_week")] = list
		end
	end
end

function Social.Tops(): { [string]: any }
	return { available = available, lists = tops }
end

-- Once-a-day Level 15 powers: true (and marks it used) if not used yet today.
function Social.UsePerk(player: Player, id: string): boolean
	local profile = Bridge.GetWritable(player)
	if not profile then
		return false
	end
	local perks = profile.social.perks
	local today = Social.Today()
	if perks.day ~= today then
		perks.day = today
		perks.used = {}
	end
	if perks.used[id] then
		return false
	end
	perks.used[id] = true
	Bridge.MarkDirty(player)
	return true
end

function Social.Forget(player: Player)
	friendsOf[player] = nil
	lastPublished[player] = nil
	for _, set in pairs(friendsOf) do
		set[player.UserId] = nil
	end
end

return Social
