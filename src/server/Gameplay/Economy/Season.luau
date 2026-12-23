--!strict
-- Finish plan part 7: the season (8 weeks, 30 levels, a free row and a row for the pass).
--   * points come from normal play; each kind of action has its own daily limit (Config.SeasonRules)
--   * a reward and its "claimed" mark change in one step without waits, so nothing is given twice
--   * the pass opens the whole pass row, also the levels reached before it was bought
--   * after the end, everything earned but not claimed is given by itself (at once, or at the next join)
--     and the next season starts at zero
-- Time is the server's own (Clock). The screen only shows it.
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Shared = game:GetService("ReplicatedStorage").Shared.Gameplay
local Config = require(Shared.Config)
local Facts = require(Shared.Cosmetics)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Clock = require(Gameplay.Data.Clock)
local Net = require(Gameplay.Net)
local Social = require(Gameplay.Social.Social)
local Progression = require(Gameplay.Progression.Progression)
local Cosmetics = require(Gameplay.Economy.Cosmetics)
local Analytics = require(Gameplay.Analytics)
local Log = require(Gameplay.Log)

local Season = {}
export type Result = { ok: boolean, code: string, message: string }
local function fail(code: string, message: string): Result
	return { ok = false, code = code, message = message }
end

local R = Config.SeasonRules
local list: { Config.SeasonDef } = Config.Seasons -- Studio tests put their own here
local ROWS = { { track = "free", mark = "free" }, { track = "pass", mark = "paid" } }

local function endOf(s: Config.SeasonDef): number
	return s.start + s.weeks * 7 * 86400
end
function Season.Current(): Config.SeasonDef?
	local now = Clock.Now()
	for _, s in ipairs(list) do
		if now >= s.start and now < endOf(s) then
			return s
		end
	end
	return nil
end
function Season.LevelOf(points: number): number
	return math.min(1 + points // R.perLevel, R.levels)
end

-- Gives one reward (no yields).
local function grant(player: Player, profile: Bridge.Profile, r: Facts.Reward)
	if r.coins then
		profile.economy.coins = math.min(profile.economy.coins + r.coins, Config.MaxCoins)
		Analytics.Coins(player, "Source", r.coins, profile.economy.coins, "TimedReward", "Season")
	end
	for cropId, n in pairs(r.seeds or {}) do
		if Config.GetCrop(cropId) then
			profile.farming.seeds[cropId] = math.min((profile.farming.seeds[cropId] or 0) + n, Config.MaxSeeds)
		end
	end
	if r.look then
		Cosmetics.Give(player, profile, r.look)
	end
	if r.boost then
		Cosmetics.AddBoost(player, profile, r.boost)
	end
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
end

-- Everything reached and not claimed: marks it and gives it, in one step. Returns the rewards given.
local function claimOpen(player: Player, profile: Bridge.Profile): { Facts.Reward }
	local d = profile.season
	local given = {}
	for _, row in ipairs(ROWS) do
		if row.track == "free" or d.pass then
			local marks: { [string]: boolean } = (d :: any)[row.mark]
			for level = 1, Season.LevelOf(d.points) do
				local r = Facts.RewardOf(d.id, row.track, level)
				if r and not marks[tostring(level)] then
					marks[tostring(level)] = true
					grant(player, profile, r)
					table.insert(given, r)
				end
			end
		end
	end
	return given
end

-- The season changed since this player's points were written: pay what is open, then start clean.
-- Returns true when the points belong to the season that runs now.
local function roll(player: Player, profile: Bridge.Profile): boolean
	local now = Season.Current()
	local d = profile.season
	local id = if now then now.id else 0
	if d.id ~= id and d.id ~= 0 then
		-- An older server that does not know this season yet (or a start day that was moved) must never
		-- erase the points and the paid pass: it leaves them alone.
		local known: Config.SeasonDef? = nil
		for _, s in ipairs(list) do
			if s.id == d.id then
				known = s
			end
		end
		if not known or Clock.Now() < known.start then
			return false
		end
	end
	if d.id ~= id then
		if d.id ~= 0 then
			local given = claimOpen(player, profile)
			if #given > 0 then
				Net.Tell(player, string.format("The season is over. You got your last %d reward%s!", #given, if #given == 1 then "" else "s"))
				Net.Store:FireClient(player, { kind = "season", rewards = given, over = true })
			end
			Log.Info("Season", "u%d: season %d ended at level %d, %d rewards given", player.UserId, d.id, Season.LevelOf(d.points), #given)
		end
		profile.season = { version = 1, id = id, points = 0, pass = false, free = {}, paid = {}, day = 0, today = {} }
		Bridge.MarkDirty(player)
		Net.MarkStateDirty(player)
	end
	-- a pass paid for when it could not be used waits for the next season
	local waiting = profile.store.credits.SeasonPass or 0
	if now and waiting > 0 and not profile.season.pass then
		profile.season.pass = true
		profile.store.credits.SeasonPass = if waiting > 1 then waiting - 1 else nil
		Bridge.MarkDirty(player)
		Net.MarkStateDirty(player)
		Net.Tell(player, "Your saved Season Pass is now open for this season!")
	end
	return id ~= 0
end

-- On join and every second: cheap when nothing changed.
function Season.Step(player: Player)
	local profile = Bridge.GetWritable(player)
	if profile then
		roll(player, profile)
	end
end

function Season.Add(player: Player, what: string, times: number)
	local rule = R.points[what]
	local profile = Bridge.GetWritable(player)
	if not rule or not profile or not (times > 0) then
		return
	end
	local live = roll(player, profile)
	local d = profile.season
	local top = (R.levels - 1) * R.perLevel
	if not live or d.points >= top then
		return
	end
	local today = Clock.Now() // 86400
	if d.day ~= today then
		d.day, d.today = today, {}
	end
	local had = d.today[what] or 0
	local add = math.min(math.floor(rule[1] * times), rule[2] - had, top - d.points)
	if add <= 0 then
		return
	end
	local before = Season.LevelOf(d.points)
	d.today[what] = had + add
	d.points += add
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	local after = Season.LevelOf(d.points)
	if after > before then
		Net.Store:FireClient(player, { kind = "seasonLevel", level = after })
		Analytics.Event(player, "SeasonLevel", after, "Season - " .. d.id)
	end
end

local function open(player: Player): (Bridge.Profile?, Result?)
	if not Net.Allow(player, "claim") then
		return nil, fail("rate_limited", "Slow down a little.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return nil, fail("not_ready", "Your data isn't loaded.")
	end
	if not roll(player, profile) then
		return nil, fail("no_season", "There is no season right now.")
	end
	return profile, nil
end

function Season.Claim(player: Player, track: any, level: any): Result
	if (track ~= "free" and track ~= "pass") or not Net.IsInt(level, 1, R.levels) then
		return fail("bad_request", "That reward doesn't exist.")
	end
	local profile, bad = open(player)
	if not profile then
		return bad :: Result
	end
	local d = profile.season
	local r = Facts.RewardOf(d.id, track, level)
	if not r then
		return fail("bad_request", "That reward doesn't exist.")
	elseif track == "pass" and not d.pass then
		return fail("no_pass", "This one is part of the Season Pass.")
	elseif level > Season.LevelOf(d.points) then
		return fail("not_reached", string.format("Reach season level %d first.", level))
	end
	local marks = if track == "free" then d.free else d.paid
	if marks[tostring(level)] then
		return fail("claimed", "You already have that reward.")
	end
	marks[tostring(level)] = true
	grant(player, profile, r)
	Net.Store:FireClient(player, { kind = "season", rewards = { r } })
	return { ok = true, code = "claimed", message = "" }
end

function Season.ClaimAll(player: Player): Result
	local profile, bad = open(player)
	if not profile then
		return bad :: Result
	end
	local given = claimOpen(player, profile)
	if #given == 0 then
		return fail("nothing", "Nothing to claim yet.")
	end
	Net.Store:FireClient(player, { kind = "season", rewards = given })
	return { ok = true, code = "claimed", message = "" }
end

-- May this player buy the pass now?
function Season.PassOffer(player: Player, profile: Bridge.Profile): (boolean, string, string)
	local live = roll(player, profile)
	local s = Season.Current()
	if not s or not live then
		return false, "no_season", "There is no season right now."
	elseif profile.season.pass then
		return false, "owned", "You already have this Season Pass."
	elseif endOf(s) - Clock.Now() < R.stopSellingDays * 86400 then
		return false, "too_late", "This season is almost over, so the pass is not sold any more."
	end
	return true, "ok", ""
end

-- The pass was paid (called by the receipt handler; no yields). When it can't be used now it is kept for
-- the next season. Returns true when it is open now.
function Season.GivePass(player: Player, profile: Bridge.Profile): boolean
	local live = roll(player, profile)
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	if not live or profile.season.pass then
		profile.store.credits.SeasonPass = (profile.store.credits.SeasonPass or 0) + 1
		return false
	end
	profile.season.pass = true
	return true
end

function Season.Snapshot(player: Player): any
	local profile = Bridge.Get(player)
	local s = Season.Current()
	if not profile then
		return nil
	elseif not s or profile.season.id ~= s.id then
		return { id = 0 }
	end
	local d = profile.season
	return {
		id = s.id,
		name = s.name,
		ends = endOf(s),
		points = d.points,
		level = Season.LevelOf(d.points),
		pass = d.pass,
		free = table.clone(d.free),
		paid = table.clone(d.paid),
		selling = endOf(s) - Clock.Now() >= R.stopSellingDays * 86400,
	}
end

function Season.Init()
	Social.OnActivity = function(player: Player, what: string, amount: number)
		Season.Add(player, what, if what == "earn" then 0 else amount)
		if what == "hatch" then
			player:SetAttribute("HatchedAt", workspace:GetServerTimeNow()) -- others see this player's hatching look
		end
	end
	Progression.OnXp = function(player: Player, reason: string)
		if reason == "bot" or reason == "fight" or reason == "guardian" then
			Season.Add(player, "fight", 1)
		end
	end
end

-- Studio tests only
function Season.TestApi(what: string, player: Player, a: any, b: any): any
	if not game:GetService("RunService"):IsStudio() then
		return nil
	elseif what == "List" then -- (seasons or nil)
		list = a or Config.Seasons
		return true
	elseif what == "Add" then
		return Season.Add(player, a, b)
	elseif what == "Points" then
		local profile = Bridge.GetWritable(player)
		if profile then
			roll(player, profile)
			profile.season.points = a
			Net.MarkStateDirty(player)
		end
		return true
	elseif what == "Step" then
		return Season.Step(player)
	elseif what == "Claim" then
		return Season.Claim(player, a, b)
	elseif what == "ClaimAll" then
		return Season.ClaimAll(player)
	elseif what == "Snapshot" then
		return Season.Snapshot(player)
	end
	return nil
end

return Season
