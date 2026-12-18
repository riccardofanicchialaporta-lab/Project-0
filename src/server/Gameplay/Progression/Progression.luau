--!strict
-- Stage 6: permanent Player Level, XP (with an anti-farming cap), level rewards granted
-- exactly once, unlock flags derived from level, and the one-time Welcome Boost.
-- There is no Rebirth and no level reset (GDD 10.1).
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Net = require(Gameplay.Net)

local Progression = {}

-- XP earned in the current one-minute window, per player (anti-farming cap)
local xpWindow: { [Player]: { start: number, counts: { [string]: number } } } = {}

function Progression.IsBoostActive(player: Player): boolean
	local profile = Bridge.Get(player)
	return profile ~= nil and profile.progression.welcomeBoost.remaining > 0
end

-- Gives the one-time Welcome Boost to a profile that has never had it. Never again after that.
-- (Keyed on the saved flag, not on "new profile", so a crash before the first save can't lose it.)
function Progression.OnJoin(player: Player, _isNew: boolean)
	local profile = Bridge.GetWritable(player)
	if not profile then
		return
	end
	local boost = profile.progression.welcomeBoost
	if not boost.granted then
		boost.granted = true
		boost.remaining = Config.WelcomeBoost.seconds
		Bridge.MarkDirty(player)
		Net.Tell(player, "Welcome Boost! For 10 minutes of play: 2x crop growth, 2x XP, +50% harvests and sales.")
	end
end

-- Counts the boost down by real seconds while the player is online (so it pauses offline).
function Progression.TickBoost(player: Player, dt: number)
	local profile = Bridge.GetWritable(player)
	if not profile then
		return
	end
	local boost = profile.progression.welcomeBoost
	if boost.remaining > 0 then
		boost.remaining = math.max(0, boost.remaining - dt)
		Bridge.MarkDirty(player)
		if boost.remaining == 0 then
			Net.Tell(player, "Your Welcome Boost has ended.")
			Net.MarkStateDirty(player)
		end
	end
end

function Progression.IsUnlocked(player: Player, unlock: string): boolean
	local profile = Bridge.Get(player)
	if not profile then
		return false
	end
	for level, reward in pairs(Config.LevelRewards) do
		if reward.unlock == unlock and profile.progression.level >= level then
			return true
		end
	end
	return false
end

function Progression.NextReward(level: number): (number?, string?)
	local best: number? = nil
	for l in pairs(Config.LevelRewards) do
		if l > level and (best == nil or l < best) then
			best = l
		end
	end
	if best then
		return best, Config.DescribeReward(Config.LevelRewards[best])
	end
	return nil, nil
end

-- Grants every level reward not yet granted, exactly once (tracked in rewardsGrantedThrough).
local function grantRewards(player: Player, profile: any): { string }
	local granted = {}
	local p = profile.progression
	for level = p.rewardsGrantedThrough + 1, p.level do
		local reward = Config.LevelRewards[level]
		if reward then
			if reward.coins then
				profile.economy.coins = math.min(profile.economy.coins + reward.coins, Config.MaxCoins)
			end
			if reward.seeds then
				for cropId, n in pairs(reward.seeds) do
					if Config.GetCrop(cropId) then
						profile.farming.seeds[cropId] = math.min((profile.farming.seeds[cropId] or 0) + n, Config.MaxSeeds)
					end
				end
			end
			table.insert(granted, string.format("Level %d: %s", level, Config.DescribeReward(reward)))
		end
		p.rewardsGrantedThrough = level
	end
	return granted
end

-- Adds XP for a legitimate action. Applies the Welcome Boost. Anti-farming (Stage 9B, B1):
-- each limited reason (plant, harvest, tug help) gives XP only so many times per minute, so
-- long crops can give big XP without a flat XP-per-minute cap. Returns the XP actually added.
function Progression.AddXp(player: Player, base: number, reason: string): number
	local profile = Bridge.GetWritable(player)
	if not profile or type(base) ~= "number" or base <= 0 or base ~= base then
		return 0
	end
	local amount = math.floor(base * (Progression.IsBoostActive(player) and Config.WelcomeBoost.xp or 1))
	local now = os.clock()
	local w = xpWindow[player]
	if not w or now - w.start >= 60 then
		w = { start = now, counts = {} }
		xpWindow[player] = w
	end
	local limit = (Config.Xp.perMinuteLimit :: any)[reason]
	if limit then
		local n = w.counts[reason] or 0
		if n >= limit then
			return 0
		end
		w.counts[reason] = n + 1
	end
	if amount <= 0 then
		return 0
	end

	local p = profile.progression
	if p.level >= Config.MaxLevel then
		return 0
	end
	p.xp += amount
	local levelsGained = 0
	while p.level < Config.MaxLevel and p.xp >= Config.XpToNext(p.level) do
		p.xp -= Config.XpToNext(p.level)
		p.level += 1
		levelsGained += 1
	end
	if p.level >= Config.MaxLevel then
		p.xp = 0
	end
	if levelsGained > 0 then
		local granted = grantRewards(player, profile)
		local msg = string.format("Level up! You are now Level %d.", p.level)
		if #granted > 0 then
			msg ..= " Rewards: " .. table.concat(granted, "; ")
		end
		Net.Tell(player, msg)
	end
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	return amount
end

function Progression.Forget(player: Player)
	xpWindow[player] = nil
end

return Progression
