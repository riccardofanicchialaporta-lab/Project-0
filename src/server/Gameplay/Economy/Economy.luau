--!strict
-- Stage 5: Coins, harvested-crop inventory (stacks with favourites), selling at the
-- Market Square and buying seeds at the Seed Shop. All checks and changes happen here,
-- with no yields between a check and the change it guards.
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Net = require(Gameplay.Net)
local Progression = require(Gameplay.Progression.Progression)
local WorkerEffects = require(Gameplay.Pets.WorkerEffects)

local Economy = {}

export type Result = { ok: boolean, code: string, message: string }
local function fail(code: string, message: string): Result
	return { ok = false, code = code, message = message }
end

-- Adds harvested units to the player's inventory. Returns false if it could not.
function Economy.AddCrop(player: Player, crop: string, size: string, mutation: string, count: number): boolean
	local profile = Bridge.GetWritable(player)
	if not profile or count <= 0 then
		return false
	end
	local key = Bridge.StackKey(crop, size, mutation)
	local stack = profile.economy.inventory[key]
	if stack then
		stack.count = math.min(stack.count + count, Config.MaxStack)
	else
		profile.economy.inventory[key] = { crop = crop, size = size, mutation = mutation, count = count, favorite = false }
	end
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	return true
end

-- Sells every non-favourite stack. Favourites are always kept.
function Economy.SellAll(player: Player): Result
	if not Net.Allow(player, "sell") then
		return fail("rate_limited", "Slow down a little.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your data isn't loaded, so selling is paused.")
	end
	local total, units, kept = 0, 0, 0
	local sold = {}
	for key, stack in pairs(profile.economy.inventory) do
		if stack.favorite then
			kept += stack.count
		else
			total += Config.UnitValue(stack.crop, stack.size, stack.mutation) * stack.count
			units += stack.count
			table.insert(sold, key)
		end
	end
	if units == 0 then
		return fail("nothing", kept > 0 and "Nothing to sell (favourites are kept)." or "You have no crops to sell.")
	end
	local multiplier = 1 + WorkerEffects.For(player).sell
	if Progression.IsBoostActive(player) then
		multiplier *= Config.WelcomeBoost.sellIncome
	end
	total = math.floor(total * multiplier)
	for _, key in ipairs(sold) do
		profile.economy.inventory[key] = nil
	end
	profile.economy.coins = math.min(profile.economy.coins + total, Config.MaxCoins)
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	local msg = string.format("Sold %d crops for %d Coins.", units, total)
	if kept > 0 then
		msg ..= string.format(" Kept %d favourites.", kept)
	end
	return { ok = true, code = "sold", message = msg }
end

function Economy.BuySeeds(player: Player, cropId: any, amount: any): Result
	local crop = Config.GetCrop(cropId)
	if not crop then
		return fail("bad_crop", "Unknown seed.")
	end
	if type(amount) ~= "number" or table.find(Config.SeedShopAmounts, amount) == nil then
		return fail("bad_amount", "You can't buy that amount.")
	end
	if not Net.Allow(player, "buy") then
		return fail("rate_limited", "Slow down a little.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your data isn't loaded, so the shop is paused.")
	end
	local cost = crop.seedPrice * amount
	local have = profile.farming.seeds[crop.id] or 0
	if have + amount > Config.MaxSeeds then
		return fail("too_many", "You can't carry more of those seeds.")
	end
	if profile.economy.coins < cost then
		return fail("no_coins", string.format("You need %d Coins (you have %d).", cost, profile.economy.coins))
	end
	profile.economy.coins -= cost
	profile.farming.seeds[crop.id] = have + amount
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	return {
		ok = true,
		code = "bought",
		message = string.format("Bought %d %s seed%s for %d Coins.", amount, crop.displayName, amount == 1 and "" or "s", cost),
	}
end

function Economy.ToggleFavorite(player: Player, key: any): Result
	if type(key) ~= "string" or #key > 64 then
		return fail("bad_request", "That item doesn't exist.")
	end
	if not Net.Allow(player, "favorite") then
		return fail("rate_limited", "Slow down a little.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your data isn't loaded.")
	end
	local stack = profile.economy.inventory[key]
	if not stack then
		return fail("no_item", "That item doesn't exist.")
	end
	stack.favorite = not stack.favorite
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	return { ok = true, code = stack.favorite and "favorited" or "unfavorited", message = "" }
end

-- Coins spent on something else (farm expansion). Caller has already checked eligibility.
function Economy.TrySpend(player: Player, amount: number): boolean
	local profile = Bridge.GetWritable(player)
	if not profile or amount < 0 or profile.economy.coins < amount then
		return false
	end
	profile.economy.coins -= amount
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	return true
end

return Economy
