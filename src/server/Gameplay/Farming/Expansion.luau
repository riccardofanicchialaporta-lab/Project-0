--!strict
-- Stage 7: Crop Farm expansion. A player asks at the Farm Expansion stall, sees a
-- confirmation dialog with the price and what they get, and only a confirmed, still-valid
-- offer is charged. Both the Player Level and the Coin requirement must be met.
-- Buying adds land; it never touches existing crops or data.
local HttpService = game:GetService("HttpService")

local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Net = require(Gameplay.Net)
local Progression = require(Gameplay.Progression.Progression)
local Economy = require(Gameplay.Economy.Economy)
local FarmPlots = require(Gameplay.Farming.FarmPlots)

local Expansion = {}

type Offer = { id: string, tier: number, expires: number }
local offers: { [Player]: Offer } = {}

export type Result = { ok: boolean, code: string, message: string }
local function fail(code: string, message: string): Result
	return { ok = false, code = code, message = message }
end

local function nextTier(player: Player): Config.ExpansionTier?
	local profile = Bridge.Get(player)
	if not profile then
		return nil
	end
	return Config.Expansion[profile.farming.expansionTier + 1]
end

-- Why the player can't buy this tier right now, or nil if they can.
local function blocker(player: Player, tier: Config.ExpansionTier): (string?, string?)
	local profile = Bridge.GetWritable(player)
	if not profile then
		return "not_ready", "Your data isn't loaded, so purchases are paused."
	end
	if not FarmPlots.PlotOf(player) then
		return "no_farm", "You don't have a farm on this server."
	end
	if profile.progression.level < tier.level or not Progression.IsUnlocked(player, tier.unlock) then
		return "level", string.format("%s needs Player Level %d (you are Level %d). Planting and harvesting earn XP.", tier.name, tier.level, profile.progression.level)
	end
	if profile.economy.coins < tier.coins then
		return "coins", string.format("%s costs %d Coins (you have %d).", tier.name, tier.coins, profile.economy.coins)
	end
	return nil, nil
end

-- Called when the player uses the Farm Expansion stall prompt.
function Expansion.RequestOffer(player: Player): Result
	if not Net.Allow(player, "expansionOffer") then
		return fail("rate_limited", "Slow down a little.")
	end
	local tier = nextTier(player)
	if not tier then
		return fail("maxed", "Your Crop Farm is fully expanded.")
	end
	local code, why = blocker(player, tier)
	if code then
		return fail(code :: string, why :: string)
	end
	local offer = { id = HttpService:GenerateGUID(false), tier = tier.tier, expires = os.clock() + Config.ExpansionOfferSeconds }
	offers[player] = offer
	Net.ExpansionOffer:FireClient(player, {
		offerId = offer.id,
		name = tier.name,
		coins = tier.coins,
		level = tier.level,
		addedTiles = #tier.tiles,
		seconds = Config.ExpansionOfferSeconds,
	})
	return { ok = true, code = "offered", message = "" }
end

-- Called when the client answers the confirmation dialog. Everything is checked again.
function Expansion.Answer(player: Player, offerId: any, accept: any): Result
	if type(offerId) ~= "string" or #offerId > 64 or type(accept) ~= "boolean" then
		return fail("bad_request", "That offer isn't valid.")
	end
	if not Net.Allow(player, "expansionAnswer") then
		return fail("rate_limited", "Slow down a little.")
	end
	local offer = offers[player]
	if not offer or offer.id ~= offerId then
		return fail("no_offer", "That offer isn't valid any more.")
	end
	offers[player] = nil -- one answer per offer
	if not accept then
		return fail("declined", "Expansion not bought.")
	end
	if os.clock() > offer.expires then
		return fail("expired", "That offer expired. Ask at the Farm Expansion stall again.")
	end
	local tier = nextTier(player)
	if not tier or tier.tier ~= offer.tier then
		return fail("changed", "That expansion is no longer available.")
	end
	local code, why = blocker(player, tier)
	if code then
		return fail(code :: string, why :: string)
	end
	-- apply (no yields since the checks)
	if not Economy.TrySpend(player, tier.coins) then
		return fail("coins", "Not enough Coins.")
	end
	local profile = Bridge.GetWritable(player) :: Bridge.Profile
	profile.farming.expansionTier = tier.tier
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	FarmPlots.ApplyExpansion(FarmPlots.PlotOf(player) :: number, tier.tier)
	return {
		ok = true,
		code = "bought",
		message = string.format("Bought %s: +%d planting tiles. Your crops are untouched.", tier.name, #tier.tiles),
	}
end

function Expansion.Forget(player: Player)
	offers[player] = nil
end

return Expansion
