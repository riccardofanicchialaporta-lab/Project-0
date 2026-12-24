--!strict
-- Stage 5: Coins, harvested-crop inventory (stacks with favourites), selling at the
-- Market Square and buying seeds at the Seed Shop. All checks and changes happen here,
-- with no yields between a check and the change it guards.
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Net = require(Gameplay.Net)
local Progression = require(Gameplay.Progression.Progression)
local Traits = require(Gameplay.Progression.Traits)
local WorkerEffects = require(Gameplay.Pets.WorkerEffects)
local Clock = require(Gameplay.Data.Clock)
local Social = require(Gameplay.Social.Social)
local Analytics = require(Gameplay.Analytics)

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
	Social.OnCrop(player, crop, size, mutation) -- Field Guide entry and best-crop stat
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	return true
end

-- The Welcome Boost, the friend boost (A8: +10% per friend in the server, up to +30%) and the
-- Fair Price trait (Stage 22).
local function saleBoost(player: Player): number
	return (Progression.IsBoostActive(player) and Config.WelcomeBoost.sellIncome or 1) * (1 + Social.FriendBoost(player)) * (1 + Traits.Value(player, "FairPrice"))
end
Economy.SaleBoost = saleBoost -- Stage 22: for tests

-- Coins for `count` units of one stack at the Market (not rounded): the unit value with the
-- Worker sell power for that crop and the Level 15 sale powers, times the boosts.
local function priceOf(player: Player, stack: Bridge.Stack, count: number, perks: { [string]: boolean }, boost: number, sellBonus: number): number
	local perkBonus = ((perks.sell1 and stack.mutation ~= "None") and 0.05 or 0)
		+ ((perks.sell2 and (stack.size == "Giant" or stack.size == "Colossal")) and 0.05 or 0)
	-- Prism Unicorn: a mutated Voidbloom gets the Workers' sale bonus twice
	if stack.crop == "Voidbloom" and stack.mutation ~= "None" and sellBonus > 0 and WorkerEffects.Out(player).PrismUnicorn then
		sellBonus *= 2
	end
	return Config.UnitValue(stack.crop, stack.size, stack.mutation) * count * (1 + sellBonus + perkBonus) * boost
end

function Economy.PriceForTests(player: Player, crop: string, size: string, mutation: string): number
	return priceOf(player, { crop = crop, size = size, mutation = mutation, count = 1, favorite = false }, 1, {}, 1, WorkerEffects.For(player, crop).sell)
end

-- Stage 16 (Sunsack Pelican): sells `count` units of one stack at once for `share` of the
-- Market price. Favourites are never sold. One step, no yields. Returns the Coins paid.
function Economy.SellUnits(player: Player, key: string, count: number, share: number): number
	local profile = Bridge.GetWritable(player)
	if not profile or count < 1 or count ~= math.floor(count) or not (share > 0 and share <= 1) then
		return 0
	end
	local stack = profile.economy.inventory[key]
	if not stack or stack.favorite or stack.count < count then
		return 0
	end
	local total = math.floor(priceOf(player, stack, count, WorkerEffects.Perks(player), saleBoost(player), WorkerEffects.For(player, stack.crop).sell) * share)
	stack.count -= count
	if stack.count <= 0 then
		profile.economy.inventory[key] = nil
	end
	profile.economy.coins = math.min(profile.economy.coins + total, Config.MaxCoins)
	Social.AddStat(player, "coinsEarned", total) -- counts for the leaderboard, not for daily tasks
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	return total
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
	local perks = WorkerEffects.Perks(player) -- Level 15 sale powers (Stage 10)
	local sellBonus: { [string]: number } = {} -- per crop: Worker sell power, favourites stronger
	local boost = saleBoost(player)
	for key, stack in pairs(profile.economy.inventory) do
		if stack.favorite then
			kept += stack.count
		else
			if not sellBonus[stack.crop] then
				sellBonus[stack.crop] = WorkerEffects.For(player, stack.crop).sell
			end
			total += priceOf(player, stack, stack.count, perks, boost, sellBonus[stack.crop])
			units += stack.count
			table.insert(sold, key)
		end
	end
	if units == 0 then
		return fail("nothing", kept > 0 and "Nothing to sell (favourites are kept)." or "You have no crops to sell.")
	end
	local firstSale = perks.sell3 and Social.UsePerk(player, "sell3")
	if firstSale then
		total *= 1.10
	end
	total = math.floor(total)
	for _, key in ipairs(sold) do
		profile.economy.inventory[key] = nil
	end
	profile.economy.coins = math.min(profile.economy.coins + total, Config.MaxCoins)
	Social.OnSold(player, total)
	Analytics.Coins(player, "Source", total, profile.economy.coins, "Shop", "SellCrops") -- Stage 24B
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	local msg = string.format("Sold %d crops for %d Coins.", units, total)
	if kept > 0 then
		msg ..= string.format(" Kept %d favourites.", kept)
	end
	return { ok = true, code = "sold", message = msg }
end

-- Seed Shop stock (Stage 9B, A5.5). Stock is decided from the player's id and the current
-- window, so it is the same after rejoining and on any server, and differs per player.
-- Only the count bought in the current window is saved.
function Economy.ShopWindow(now: number): number
	return now // Config.ShopStock.windowSeconds
end

export type StockItem = { crop: string, level: number, price: number, inStock: boolean, left: number? }
function Economy.ShopStock(player: Player): ({ StockItem }, number)
	local now = Clock.Now()
	local window = Economy.ShopWindow(now)
	local profile = Bridge.Get(player)
	local bought = (profile and profile.farming.shopWindow == window) and profile.farming.shopBought or {}
	local rng = Random.new((player.UserId % 1000003) * 7919 + window)
	local out = {}
	for _, cropId in ipairs(Config.CropOrder) do
		local crop = Config.Crops[cropId]
		local rule = Config.ShopStock.items[cropId]
		-- always draw the same numbers in the same order, so one crop never shifts another
		local roll, amountRoll = rng:NextNumber(), rng:NextNumber()
		local item: StockItem = { crop = cropId, level = crop.level, price = crop.seedPrice, inStock = false, left = 0 }
		if rule and roll < rule.chance then
			item.inStock = true
			if rule.min and rule.max then
				local amount = rule.min + math.floor(amountRoll * (rule.max - rule.min + 1))
				item.left = math.max(0, amount - (bought[cropId] or 0))
				item.inStock = item.left > 0
			else
				item.left = nil -- no limit
			end
		end
		table.insert(out, item)
	end
	return out, (window + 1) * Config.ShopStock.windowSeconds
end

function Economy.BuySeeds(player: Player, cropId: any, amount: any): Result
	local crop = Config.GetCrop(cropId)
	if not crop then
		return fail("bad_crop", "Unknown seed.")
	end
	if type(amount) ~= "number" or amount ~= math.floor(amount) or amount < 1 or amount > Config.ShopStock.maxPerBuy then
		return fail("bad_amount", "You can't buy that amount.")
	end
	if not Net.Allow(player, "buy") then
		return fail("rate_limited", "Slow down a little.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your data isn't loaded, so the shop is paused.")
	end
	if profile.progression.level < crop.level then
		return fail("locked", string.format("%s seeds unlock at Level %d.", crop.displayName, crop.level))
	end
	local stock, restockAt = Economy.ShopStock(player)
	local item: StockItem? = nil
	for _, it in ipairs(stock) do
		if it.crop == crop.id then
			item = it
		end
	end
	local secondsLeft = math.max(0, restockAt - Clock.Now())
	local restock = string.format("New stock in %d:%02d.", secondsLeft // 60, secondsLeft % 60)
	if not item or not item.inStock then
		return fail("out_of_stock", string.format("No %s seeds right now. %s", crop.displayName, restock))
	end
	if item.left and amount > item.left then
		return fail("not_enough_stock", string.format("Only %d %s seed%s left. %s", item.left, crop.displayName, item.left == 1 and "" or "s", restock))
	end
	local cost = crop.seedPrice * amount
	local have = profile.farming.seeds[crop.id] or 0
	if have + amount > Config.MaxSeeds then
		return fail("too_many", "You can't carry more of those seeds.")
	end
	if profile.economy.coins < cost then
		return fail("no_coins", string.format("You need %d Coins (you have %d). Sell crops at the Market.", cost, profile.economy.coins))
	end
	profile.economy.coins -= cost
	profile.farming.seeds[crop.id] = have + amount
	local window = Economy.ShopWindow(Clock.Now())
	if profile.farming.shopWindow ~= window then
		profile.farming.shopWindow = window
		profile.farming.shopBought = {}
	end
	profile.farming.shopBought[crop.id] = (profile.farming.shopBought[crop.id] or 0) + amount
	Analytics.Coins(player, "Sink", cost, profile.economy.coins, "Shop", "Seeds-" .. crop.id) -- Stage 24B
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	return {
		ok = true,
		code = "bought",
		message = string.format("Bought %d %s seed%s for %d Coins.", amount, crop.displayName, amount == 1 and "" or "s", cost),
	}
end

-- D-137: a seed is planted only while it is in the player's hand. It is picked in the bag or on the
-- seed bar (keys 5 to 9). The player attribute HeldSeed shows it to every screen ("" = empty hand).
local held: { [Player]: string } = {}
local usedAt: { [Player]: { [string]: number } } = {}
Economy.BAR = 5 -- places on the seed bar

local function show(player: Player, cropId: string?)
	held[player] = cropId
	if player:GetAttribute("HeldSeed") ~= (cropId or "") then
		player:SetAttribute("HeldSeed", cropId or "")
	end
end

-- The seed in the hand, or nil. The last one planted: the hand is empty again.
function Economy.HeldSeed(player: Player): string?
	local id = held[player]
	local profile = Bridge.Get(player)
	if id and (not profile or (profile.farming.seeds[id] or 0) < 1) then
		show(player, nil)
		return nil
	end
	return id
end

-- What is on the bar, in fixed places: the seeds used last, then others the player owns.
function Economy.SeedBar(player: Player): { string }
	local profile = Bridge.Get(player)
	local out: { string } = {}
	if not profile then
		return out
	end
	local seeds = profile.farming.seeds
	for _, id in ipairs(profile.farming.recentSeeds) do
		if (seeds[id] or 0) > 0 then
			table.insert(out, id)
		end
	end
	for _, id in ipairs(Config.CropOrder) do
		if #out >= Economy.BAR then
			break
		elseif (seeds[id] or 0) > 0 and not table.find(out, id) then
			table.insert(out, id)
		end
	end
	return out
end

-- Takes a seed in the hand; nil (or the same one again) puts it away.
function Economy.Hold(player: Player, cropId: any): Result
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your data isn't loaded.")
	end
	if cropId == nil or cropId == "" then
		show(player, nil)
		Net.MarkStateDirty(player)
		return { ok = true, code = "away", message = "" }
	end
	local crop = Config.GetCrop(cropId)
	if not crop then
		return fail("bad_crop", "Unknown seed.")
	elseif (profile.farming.seeds[crop.id] or 0) < 1 then
		return fail("no_seeds", string.format("You have no %s seeds.", crop.displayName))
	end
	local bar = Economy.SeedBar(player) -- the places as they are on screen now
	local used = usedAt[player] or {}
	usedAt[player] = used
	if not table.find(bar, crop.id) then
		if #bar < Economy.BAR then
			table.insert(bar, crop.id)
		else -- the one used longest ago makes room, the others keep their keys
			local oldest = 1
			for i, id in ipairs(bar) do
				if (used[id] or 0) < (used[bar[oldest]] or 0) then
					oldest = i
				end
			end
			bar[oldest] = crop.id
		end
	end
	used[crop.id] = os.clock()
	profile.farming.recentSeeds = bar
	profile.farming.plantSeed = crop.id
	show(player, crop.id)
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	return { ok = true, code = "held", message = "" }
end

function Economy.ForgetHand(player: Player)
	held[player], usedAt[player] = nil, nil
	player:SetAttribute("HeldSeed", "")
end

-- A seed this player owns: the chosen one, otherwise the first in shop order. A Helper plants with the
-- owner's seeds and gets this one; nil when there are none.
function Economy.SeedToPlant(player: Player): string?
	local profile = Bridge.Get(player)
	if not profile then
		return nil
	end
	local seeds = profile.farming.seeds
	if (seeds[profile.farming.plantSeed] or 0) > 0 then
		return profile.farming.plantSeed
	end
	for _, cropId in ipairs(Config.CropOrder) do
		if (seeds[cropId] or 0) > 0 then
			return cropId
		end
	end
	return nil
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
