--!strict
-- Part 7 of the finish plan: every look a player can wear or put on the farm, the bundles, and what the
-- season gives. Only facts, for the server and for every screen. Looks never change a fight.
--   price = 79 | 149 | 249: sold alone for Robux (products Look79, Look149, Look249)
--   earn  = { stat, at }:   a gift for playing (the server checks it by itself)
--   from  = "season" | "pass" | a bundle key: only given there
local C = {}

export type Item = { id: string, slot: string, name: string, says: string, price: number?, earn: { stat: string, at: number, text: string }?, from: string? }
export type Reward = { coins: number?, seeds: { [string]: number }?, look: string?, boost: number? }

C.Slots = {
	{ id = "trail", name = "Trail", place = "you" },
	{ id = "aura", name = "Steps", place = "you" },
	{ id = "title", name = "Title", place = "you" },
	{ id = "hatch", name = "Hatching", place = "pets" },
	{ id = "pet", name = "Pet wear", place = "pets" },
	{ id = "fence", name = "Fence", place = "farm" },
	{ id = "gate", name = "Gate", place = "farm" },
	{ id = "yard", name = "Yard", place = "farm" },
	{ id = "guard", name = "Scarecrow", place = "farm" },
}
C.Places = { { id = "you", name = "For you" }, { id = "pets", name = "For your pets and eggs" }, { id = "farm", name = "For your farm" } }

C.List = {
	{ id = "LeafTrail", slot = "trail", name = "Leaf Trail", says = "Leaves swirl up behind you.", earn = { stat = "level", at = 5, text = "Reach Level 5" } },
	{ id = "SparkTrail", slot = "trail", name = "Spark Trail", says = "Golden sparks behind every step.", price = 79 },
	{ id = "SunTrail", slot = "trail", name = "Sunset Trail", says = "Three ribbons of evening light.", price = 149 },
	{ id = "CometTrail", slot = "trail", name = "Comet Trail", says = "Run like a falling star.", from = "pass" },
	{ id = "FlowerSteps", slot = "aura", name = "Flower Steps", says = "Flowers open where you walk.", price = 79 },
	{ id = "Fireflies", slot = "aura", name = "Fireflies", says = "Little lights keep you company.", from = "season" },
	{ id = "StormRing", slot = "aura", name = "Storm Ring", says = "A ring of thunder around your feet.", price = 149 },
	{ id = "GreenThumb", slot = "title", name = "Green Thumb", says = "For real crop collectors.", earn = { stat = "crops", at = 30, text = "Find 30 kinds of crops" } },
	{ id = "PetFriend", slot = "title", name = "Pet Friend", says = "For real pet collectors.", earn = { stat = "pets", at = 25, text = "Find 25 different pets" } },
	{ id = "ArenaStar", slot = "title", name = "Arena Star", says = "For winners in the Arena.", earn = { stat = "arena", at = 25, text = "Win 25 Arena fights" } },
	{ id = "Supporter", slot = "title", name = "Supporter", says = "Thank you for helping the game grow.", from = "BundleSupporter" },
	{ id = "FirstHarvest", slot = "title", name = "First Harvest", says = "You were there in the first season.", from = "pass" },
	{ id = "GoldRain", slot = "hatch", name = "Gold Rain", says = "Gold falls when your egg opens.", price = 79 },
	{ id = "Fireworks", slot = "hatch", name = "Fireworks", says = "A small show for every new pet.", price = 149 },
	{ id = "PetalStorm", slot = "hatch", name = "Petal Storm", says = "Petals spin around your new pet.", from = "pass" },
	{ id = "StrawHat", slot = "pet", name = "Straw Hats", says = "A farm hat for all your pets.", earn = { stat = "level", at = 10, text = "Reach Level 10" } },
	{ id = "BowTie", slot = "pet", name = "Bow Ties", says = "Your pets, ready for a party.", price = 79 },
	{ id = "RoyalCrown", slot = "pet", name = "Royal Crowns", says = "A crown for all your pets.", price = 149 },
	{ id = "FlowerCrown", slot = "pet", name = "Flower Crowns", says = "Fresh flowers for all your pets.", from = "season" },
	{ id = "WhiteFence", slot = "fence", name = "White Fence", says = "Clean white wood around your farm.", price = 79 },
	{ id = "GoldFence", slot = "fence", name = "Golden Fence", says = "Dark wood with golden caps.", price = 149 },
	{ id = "CrystalFence", slot = "fence", name = "Crystal Fence", says = "Ice blue crystal around your farm.", from = "pass" },
	{ id = "FlowerGate", slot = "gate", name = "Flower Gate", says = "Your gate, full of flowers.", price = 149 },
	{ id = "Fountain", slot = "yard", name = "Fountain", says = "Running water beside your gate.", price = 249 },
	{ id = "FoxStatue", slot = "yard", name = "Golden Fox", says = "A golden statue beside your gate.", from = "pass" },
	{ id = "PumpkinGuard", slot = "guard", name = "Pumpkin Guard", says = "A new head for your scarecrow.", price = 79 },
	{ id = "KnightGuard", slot = "guard", name = "Knight Guard", says = "Your scarecrow in full armour.", price = 149 },
} :: { Item }

C.Items = {} :: { [string]: Item }
C.SlotOf = {} :: { [string]: any }
for _, item in ipairs(C.List) do
	C.Items[item.id] = item
end
for _, slot in ipairs(C.Slots) do
	C.SlotOf[slot.id] = slot
end

function C.Get(id: any): Item?
	return if type(id) == "string" then C.Items[id] else nil
end

-- The product that sells this look alone, or nil.
function C.ProductOf(item: Item): string?
	return if item.price then "Look" .. item.price else nil
end

-- What is inside a bundle never changes and always stands on its card. A part you already own is replaced by
-- a pick: any look of the same price or cheaper. boost: seconds of faster growth.
export type Bundle = { key: string, says: string, looks: { string }, boost: number? }
C.Bundles = {
	{ key = "BundleStarter", says = "Three small things that everybody sees.", looks = { "SparkTrail", "BowTie", "PumpkinGuard" } },
	{ key = "BundleFarmer", says = "The most beautiful farm on the server.", looks = { "Fountain", "FlowerGate", "WhiteFence" }, boost = 7200 },
	{ key = "BundleFighter", says = "Looks only. It never makes you stronger.", looks = { "StormRing", "KnightGuard", "Fireworks" } },
	{ key = "BundleSupporter", says = "Help the game grow. The title is only here.", looks = { "Supporter", "GoldFence", "SunTrail" } },
} :: { Bundle }
function C.BundleOf(key: any): Bundle?
	for _, b in ipairs(C.Bundles) do
		if b.key == key then
			return b
		end
	end
	return nil
end
-- The real price of the parts that are also sold alone.
function C.AloneTotal(bundle: Bundle): number
	local sum = 0
	for _, id in ipairs(bundle.looks) do
		sum += C.Items[id].price or 0
	end
	return sum
end

-- Can `picks` (prices already paid) each still become a look this player does not have? `owned`: what they
-- have (or are about to get). Cheapest pick first: what fits a cheap pick fits every dearer one.
function C.PicksFit(picks: { number }, owned: { [string]: boolean }): boolean
	local prices = {}
	for _, item in ipairs(C.List) do
		if item.price and not owned[item.id] then
			table.insert(prices, item.price)
		end
	end
	table.sort(prices)
	local sorted = table.clone(picks)
	table.sort(sorted)
	for i, pick in ipairs(sorted) do
		if not prices[i] or prices[i] > pick then
			return false
		end
	end
	return true
end

------------------------------------------------------------------------------------------
-- The season: 30 levels, a free row and a row for the pass. Free: Coins, seeds, looks. Pass: looks and
-- faster growth only (never Coins, eggs, luck or fighting).
------------------------------------------------------------------------------------------
local M = 60
C.Rewards = {
	[1] = { -- season id
		free = {
			{ coins = 250 }, { seeds = { Emberroot = 10 } }, { coins = 500 }, { seeds = { Duskgrain = 5 } }, { coins = 750 },
			{ seeds = { Duskgrain = 8 } }, { coins = 1000 }, { seeds = { Thornberry = 3 } }, { coins = 1250 }, { look = "Fireflies" },
			{ coins = 1500 }, { seeds = { Thornberry = 5 } }, { coins = 2000 }, { seeds = { Duskgrain = 15 } }, { coins = 2500 },
			{ seeds = { Thornberry = 8 } }, { coins = 3000 }, { seeds = { Stormgourd = 2 } }, { coins = 3500 }, { look = "FlowerCrown" },
			{ coins = 4000 }, { seeds = { Stormgourd = 3 } }, { coins = 5000 }, { seeds = { Thornberry = 12 } }, { coins = 6000 },
			{ seeds = { Stormgourd = 5 } }, { coins = 7000 }, { seeds = { Stormgourd = 6 } }, { coins = 8000 }, { coins = 15000 },
		},
		pass = {
			[1] = { look = "FirstHarvest" }, [2] = { boost = 20 * M }, [4] = { boost = 20 * M }, [6] = { boost = 20 * M },
			[8] = { look = "PetalStorm" }, [10] = { boost = 30 * M }, [12] = { boost = 30 * M }, [14] = { boost = 30 * M },
			[15] = { look = "CrystalFence" }, [17] = { boost = 30 * M }, [19] = { boost = 45 * M }, [21] = { boost = 45 * M },
			[22] = { look = "FoxStatue" }, [24] = { boost = 60 * M }, [26] = { boost = 60 * M }, [28] = { boost = 60 * M },
			[30] = { look = "CometTrail" },
		},
	},
} :: { [number]: { [string]: { [number]: Reward } } }

function C.RewardOf(season: number, track: string, level: number): Reward?
	local s = C.Rewards[season]
	local row = s and s[track]
	return row and row[level]
end

return C
