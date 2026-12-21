--!strict
-- Stage 22 (SUCCESS_PLAN B6, GAME_DESIGN 11): trait cards at Player Levels 10, 20, 30, 40, 50.
-- The server deals three cards for the lowest milestone the player reached and has not chosen
-- yet, and saves them, so leaving and joining again never deals new ones. The client can only
-- send the number (1-3) of a card from that saved offer. Each trait has three ranks.
-- Rules for dealing: at least one new trait while any is left, at most two upgrades of owned
-- traits, never a trait at its top rank, never the same card twice.
-- Reset: takes every trait back and deals again from the first milestone. The first reset is
-- free, then Config.TraitCards.resetCoins. Never sold for Robux.
-- Effects are read by the systems they change through Traits.Value. Fairness: none of them
-- counts inside a raid duel or the Arena (those callers check it; COMBAT_DESIGN 6 "Strength").
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Net = require(Gameplay.Net)
local Analytics = require(Gameplay.Analytics)

local T = Config.TraitCards
local Traits = {}

export type Result = { ok: boolean, code: string, message: string }

local rng = Random.new()

local function fail(code: string, message: string): Result
	return { ok = false, code = code, message = message }
end

-- The effect of one trait for this player: 0 without it. (A fraction for % traits, seconds for
-- the others; see Config.TraitCards.)
function Traits.Value(player: Player?, id: string): number
	if not player then
		return 0
	end
	local profile = Bridge.Get(player)
	local def = T.traits[id]
	if not profile or not def then
		return 0
	end
	local rank = profile.progression.traits[id] or 0
	return if rank > 0 then def.ranks[math.min(rank, T.maxRank)] else 0
end

function Traits.Rank(player: Player, id: string): number
	local profile = Bridge.Get(player)
	return profile and profile.progression.traits[id] or 0
end

-- Pure: three cards for a player who owns `owned` (id -> rank). `random(n)` gives 1..n.
function Traits.Deal(owned: { [string]: number }, random: (number) -> number): { string }
	local fresh, ups = {}, {}
	for _, id in ipairs(T.order) do
		local rank = owned[id] or 0
		if rank == 0 then
			table.insert(fresh, id)
		elseif rank < T.maxRank then
			table.insert(ups, id)
		end
	end
	local function take(list: { string }): string
		return table.remove(list, random(#list)) :: string
	end
	local choices = {}
	-- how many upgrades: 0 to 2, and at most 2 when no new trait is left
	local upCount = math.min(#ups, if #fresh > 0 then random(3) - 1 else 2)
	for _ = 1, upCount do
		table.insert(choices, take(ups))
	end
	while #choices < 3 and #fresh > 0 do
		table.insert(choices, take(fresh))
	end
	-- not enough new ones left: fill with upgrades, still never more than two
	local upsIn = upCount
	while #choices < 3 and #ups > 0 and upsIn < 2 do
		table.insert(choices, take(ups))
		upsIn += 1
	end
	-- shuffle, so the new one is not always in the same place
	for i = #choices, 2, -1 do
		local j = random(i)
		choices[i], choices[j] = choices[j], choices[i]
	end
	return choices
end

-- The lowest milestone reached and not chosen yet, or nil.
local function openMilestone(p: Bridge.ProgressionData): number?
	for _, level in ipairs(T.milestones) do
		if p.level >= level and not table.find(p.traitPicks, level) then
			return level
		end
	end
	return nil
end

-- Deals an offer if a milestone is open and none is waiting. Safe to call any time.
function Traits.Ensure(player: Player): boolean
	local profile = Bridge.GetWritable(player)
	if not profile then
		return false
	end
	local p = profile.progression
	local level = openMilestone(p)
	if not level then
		if p.traitOffer then
			p.traitOffer = nil
			Bridge.MarkDirty(player)
		end
		return false
	end
	if p.traitOffer and p.traitOffer.level == level then
		return false
	end
	local choices = Traits.Deal(p.traits, function(n: number): number
		return rng:NextInteger(1, n)
	end)
	if #choices == 0 then
		return false
	end
	p.traitOffer = { level = level, choices = choices }
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Net.Tell(player, string.format("Level %d: pick a trait card! Open the Level panel (K).", level))
	return true
end

-- The player picks card number `index` (1-3) of the saved offer.
function Traits.Pick(player: Player, index: any): Result
	if not Net.IsInt(index, 1, 3) then
		return fail("bad_input", "Pick one of the three cards.")
	end
	if not Net.Allow(player, "trait") then
		return fail("rate_limited", "")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("read_only", "Your data can't be changed right now.")
	end
	local p = profile.progression
	local offer = p.traitOffer
	if not offer or table.find(p.traitPicks, offer.level) or p.level < offer.level then
		return fail("no_offer", "There is no trait card to pick right now.")
	end
	local id = offer.choices[index]
	local def = id and T.traits[id]
	if not def then
		return fail("bad_input", "Pick one of the three cards.")
	end
	local rank = p.traits[id] or 0
	if rank >= T.maxRank then
		return fail("max_rank", def.name .. " is already at its top rank.")
	end
	-- one step: the rank, the milestone and the offer change together
	p.traits[id] = rank + 1
	table.insert(p.traitPicks, offer.level)
	table.sort(p.traitPicks)
	p.traitOffer = nil
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Traits.Ensure(player) -- an old save may have more than one milestone open
	Analytics.Event(player, "TraitPicked", 1, "Trait - " .. id, "Rank - " .. (rank + 1), string.format("Level - %03d", offer.level)) -- Stage 24B
	return { ok = true, code = "picked", message = string.format("%s is now rank %d!", def.name, rank + 1) }
end

-- The price of the next reset (0 while the free one is unused).
function Traits.ResetPrice(profile: Bridge.Profile): number
	return if profile.progression.traitResets < T.freeResets then 0 else T.resetCoins
end

function Traits.Reset(player: Player): Result
	if not Net.Allow(player, "trait") then
		return fail("rate_limited", "")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("read_only", "Your data can't be changed right now.")
	end
	local p = profile.progression
	if #p.traitPicks == 0 then
		return fail("nothing", "You have no trait cards to reset yet.")
	end
	local price = Traits.ResetPrice(profile)
	if profile.economy.coins < price then
		return fail("coins", string.format("A reset costs %d Coins. You have %d.", price, math.floor(profile.economy.coins)))
	end
	-- one step: Coins, traits, picks and the count change together
	profile.economy.coins -= price
	p.traits = {}
	p.traitPicks = {}
	p.traitOffer = nil
	p.traitResets += 1
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Traits.Ensure(player)
	return { ok = true, code = "reset", message = if price > 0 then string.format("Traits reset for %d Coins. Pick again!", price) else "Free reset used. Pick your traits again!" }
end

-- What the client shows.
function Traits.Snapshot(player: Player): any
	local profile = Bridge.Get(player)
	if not profile then
		return nil
	end
	local p = profile.progression
	local owned = {}
	for _, id in ipairs(T.order) do
		if (p.traits[id] or 0) > 0 then
			table.insert(owned, { id = id, rank = p.traits[id] })
		end
	end
	local nextMilestone: number? = nil
	for _, level in ipairs(T.milestones) do
		if level > p.level then
			nextMilestone = level
			break
		end
	end
	return {
		owned = owned,
		offer = if p.traitOffer then { level = p.traitOffer.level, choices = table.clone(p.traitOffer.choices) } else nil,
		picks = #p.traitPicks,
		resetPrice = Traits.ResetPrice(profile),
		nextMilestone = nextMilestone,
	}
end

return Traits
