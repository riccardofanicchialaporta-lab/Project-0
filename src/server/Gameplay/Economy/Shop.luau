--!strict
-- Stage 24B (SUCCESS_PLAN B9, D-114): the Robux shop. Guaranteed items only:
--   * the fifth pet slot (a game pass, D-073), once per player;
--   * Sell Anywhere (a game pass): the Bag's button sells from everywhere, at the stall's prices;
--   * an exact fighter pet (Guardian or Raider, D-086), one of each per player;
--   * an exact Harvester pet (also sold for Coins), one of each;
--   * looks (one product per price, the exact look is picked first, like the pets), bundles with fixed
--     visible content, and the Season Pass (Shared/Gameplay/Cosmetics says what is inside).
-- A paid pick stays saved until it is used: for the same price or anything cheaper, also a second copy (D-119).
-- A bundle part the player already owns becomes a pick of that price, so nothing paid is ever lost.
--   * the Teleport Pass (a game pass, D-148): the Plaza and Arena buttons;
--   * the Farm Shield (D-147): 30 minutes, only while you play; the free 60-second one stays.
-- Never sold: Coins, random eggs, luck, theft, Bond speed, rating, trait cards.
-- Bought pets are always Normal (D-111).
--
-- How a pet purchase works. Products are per rarity, so the server first records the exact pet
-- the player picked (store.pending), then shows the Roblox prompt. Roblox then calls
-- ProcessReceipt. That handler:
--   1. returns NotProcessedYet when the player is not here or their data is not loaded;
--   2. returns PurchaseGranted at once for a PurchaseId already granted (saved in the profile);
--   3. grants the chosen pet (or, if that pet is no longer possible, a "pick" of that rarity the
--      player spends later), records the PurchaseId in the same step, then SAVES;
--   4. returns PurchaseGranted only after the save worked. If it failed, NotProcessedYet: Roblox
--      asks again later, and the PurchaseId already in the data stops a second grant.
-- Profiles are session-locked (ProfileStore), so two servers can never grant the same receipt.
-- Product ids live in Config.Shop. An id of 0 means "not created yet": never prompted.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Clock = require(Gameplay.Data.Clock)
local Net = require(Gameplay.Net)
local Pets = require(Gameplay.Pets.Pets)
local Facts = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Cosmetics)
local Cosmetics = require(Gameplay.Economy.Cosmetics)
local Season = require(Gameplay.Economy.Season)
local Analytics = require(Gameplay.Analytics)
local Log = require(Gameplay.Log)

local Shop = {}

export type Result = { ok: boolean, code: string, message: string }
local function fail(code: string, message: string): Result
	return { ok = false, code = code, message = message }
end

local S = Config.Shop
local SLOT_KEY = "FifthPetSlot"

-- product key -> id, and id -> key (ids can be replaced in Studio tests only)
local ids: { [string]: number } = {}
local keyOfId: { [number]: string } = {}
local function rebuildIds()
	table.clear(keyOfId)
	for key, def in pairs(S.products) do
		ids[key] = ids[key] or def.id
	end
	for key, def in pairs(S.passes) do
		ids[key] = ids[key] or def.id
	end
	for key, id in pairs(ids) do
		if id ~= 0 and S.products[key] then
			keyOfId[id] = key
		end
	end
end
rebuildIds()

-- PurchaseIds granted on this server whose save has not worked yet -> the buyer's UserId
-- (cleared when that player leaves: their final save decides, and Roblox asks again on rejoin)
local unsaved: { [string]: number } = {}
local failSaveForTests = false
local testWait: number? = nil

local function save(player: Player): boolean
	if failSaveForTests then
		return false
	end
	return Bridge.Save(player)
end

local function decision(granted: boolean): Enum.ProductPurchaseDecision
	return if granted then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

function Shop.Available(key: string): boolean
	return (ids[key] or 0) ~= 0
end

-- Can this profile get this pet from this product? `atReceipt`: the Level was checked before
-- the prompt and never goes down, so it is not checked again once the player has paid.
-- `again`: a second copy is fine (a paid pick is used, D-119).
local function check(profile: Bridge.Profile, product: Config.ShopProduct, species: any, atReceipt: boolean?, again: boolean?): (boolean, string, string)
	if product.kind == "look" then
		local item = Facts.Get(species)
		if not item or item.price ~= product.robux then
			return false, "bad_look", "That look is not sold here."
		elseif profile.looks.owned[item.id] then
			return false, "owned", string.format("You already have %s.", item.name)
		end
		return true, "ok", ""
	end
	local def = Config.GetPet(species)
	if not def then
		return false, "bad_pet", "Pick a pet first."
	end
	if def.rarity ~= product.rarity then
		return false, "bad_pet", "That pet is not in this group."
	end
	local level = profile.progression.level
	if product.kind == "fighter" then
		if def.role ~= "Guardian" and def.role ~= "Raider" then
			return false, "bad_pet", "Only Guardians and Raiders are sold here."
		end
		local need = Config.FighterBuyLevel(def.id)
		if not atReceipt and level < need then
			return false, "level", string.format("%s needs Player Level %d. You are Level %d.", def.name, need, level)
		end
		if profile.store.fighters[def.id] and not again then
			return false, "owned", string.format("You already bought %s. There is one of each.", def.name)
		end
	elseif product.kind == "harvester" then
		local price = Config.HarvesterPrices[def.rarity]
		if def.role ~= "Harvester" or not price then
			return false, "bad_pet", "That Harvester doesn't exist."
		end
		if not atReceipt and level < price.level then
			return false, "level", string.format("%s needs Player Level %d. You are Level %d.", def.name, price.level, level)
		end
		for _, pet in pairs(profile.pets.owned) do
			if pet.species == def.id and not again then
				return false, "owned", string.format("You already have %s. There is one of each.", def.name)
			end
		end
	else
		return false, "bad_request", "That can't be bought."
	end
	if Pets.Count(profile) >= Config.MaxPets then
		return false, "full", string.format("Your pet collection is full (%d). Make room first.", Config.MaxPets)
	end
	return true, "ok", ""
end

-- Gives the pet and marks it bought. No yields. Returns the pet id or nil.
local function givePet(player: Player, profile: Bridge.Profile, product: Config.ShopProduct, species: string): string?
	local id = Pets.GrantBought(player, species)
	if id and product.kind == "fighter" then
		profile.store.fighters[species] = true
	end
	return id
end

-- Can this paid pick become this pet or look? Any pick: the same price or cheaper, also a second pet.
local function checkPick(profile: Bridge.Profile, pickKey: string, id: any): (boolean, string, string, Config.ShopProduct?)
	local pick = S.products[pickKey]
	if not pick or (profile.store.credits[pickKey] or 0) < 1 then
		return false, "no_pick", "You don't have that pick.", nil
	end
	local own: Config.ShopProduct? = nil
	local item, def = Facts.Get(id), Config.GetPet(id)
	if pick.kind == "look" and item and item.price then
		own = S.products["Look" .. item.price]
	elseif (pick.kind == "fighter" or pick.kind == "harvester") and def then
		own = S.products[(if def.role == "Harvester" then "Harvester" else "Fighter") .. def.rarity]
	end
	if not own then
		return false, "bad_pick", "That pick can't be used for this.", nil
	elseif own.robux > pick.robux then
		return false, "too_dear", "Your pick is for something cheaper.", nil
	end
	local ok, code, message = check(profile, own, id, false, true)
	return ok, code, message, own
end

-- May this bundle be sold to this player? Every part they already own becomes a pick, so it is only
-- sold while each of those picks can still become a look they don't have.
local function bundleOffer(profile: Bridge.Profile, bundle: Facts.Bundle): (boolean, string)
	local after = table.clone(profile.looks.owned)
	local picks: { number } = {}
	for key, n in pairs(profile.store.credits) do
		if S.products[key].kind == "look" then
			for _ = 1, math.min(n, 30) do
				table.insert(picks, S.products[key].robux)
			end
		end
	end
	local missing = 0
	for _, id in ipairs(bundle.looks) do
		if not after[id] then
			missing += 1
			after[id] = true
		elseif Facts.Items[id].price then
			table.insert(picks, Facts.Items[id].price :: number)
		end
	end
	if missing == 0 then
		return false, "owned"
	end
	return Facts.PicksFit(picks, after), "blocked"
end

-- Gives a whole bundle (no yields): the looks, a pick for each part already owned, and the growth boost.
local function giveBundle(player: Player, profile: Bridge.Profile, bundle: Facts.Bundle): ({ string }, number)
	local new, picks = {}, 0
	for _, id in ipairs(bundle.looks) do
		local price = Facts.Items[id].price
		if Cosmetics.Give(player, profile, id) then
			table.insert(new, id)
		elseif price then
			local key = "Look" .. price
			profile.store.credits[key] = (profile.store.credits[key] or 0) + 1
			picks += 1
		end
	end
	if bundle.boost then
		Cosmetics.AddBoost(player, profile, bundle.boost)
	end
	return new, picks
end

local function trimReceipts(store: Bridge.StoreData)
	local n, oldestId, oldestAt = 0, nil :: string?, math.huge
	for id, at in pairs(store.receipts) do
		n += 1
		if at < oldestAt then
			oldestId, oldestAt = id, at
		end
	end
	if n > S.maxReceipts and oldestId then
		store.receipts[oldestId] = nil
	end
end

------------------------------------------------------------------------------------------
-- Receipts
------------------------------------------------------------------------------------------
local function processReceipt(info: { [string]: any }): (boolean, string)
	local player = Players:GetPlayerByUserId(tonumber(info.PlayerId) or 0)
	if not player then
		return false, "player not here"
	end
	if Bridge.IsClosing() then
		return false, "server closing" -- the last save may already be done; the next server grants it
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return false, "data not loaded (or already saved for the last time)"
	end
	local pid = tostring(info.PurchaseId or "")
	if #pid == 0 or #pid > 64 then
		return false, "bad purchase id"
	end
	local store = profile.store
	if store.receipts[pid] then
		if unsaved[pid] then
			-- granted here before, but that save failed: it must be saved before we say yes
			if save(player) then
				unsaved[pid] = nil
				return true, "saved now"
			end
			return false, "save failed again"
		end
		return true, "already granted"
	end
	local key = keyOfId[tonumber(info.ProductId) or 0]
	local product = key and S.products[key]
	if not key or not product then
		Log.Warn("Shop", "u%d: receipt for unknown product %s; not granted", player.UserId, tostring(info.ProductId))
		return false, "unknown product"
	end

	-- grant and record in one step (no yields)
	local species: string? = nil
	local moment: { [string]: any }? = nil -- what the player's screen celebrates (looks, bundles, the pass)
	if product.kind == "bundle" then
		local bundle = Facts.BundleOf(key) :: Facts.Bundle
		local new, picks = giveBundle(player, profile, bundle)
		moment = { kind = "bought", key = key, looks = new, picks = picks, boost = bundle.boost }
	elseif product.kind == "season" then
		moment = { kind = "bought", key = key, season = true, saved = not Season.GivePass(player, profile) }
	elseif product.kind == "shield" then
		store.shield += product.seconds :: number
		moment = { kind = "bought", key = key, shield = product.seconds }
		if Shop.OnShield then
			local ok, err = pcall(Shop.OnShield, player) -- (no yields; the seconds are saved whatever happens here)
			if not ok then
				Log.Warn("Shop", "u%d: shield saved but not up yet: %s", player.UserId, tostring(err))
			end
		end
	else
		local pending = store.pending
		store.pending = nil
		if pending and pending.key == key and Clock.Now() - pending.at <= S.pendingSeconds and check(profile, product, pending.species, true) then
			if product.kind == "look" then
				if Cosmetics.Give(player, profile, pending.species) then
					species = pending.species
					moment = { kind = "bought", key = key, looks = { pending.species } }
				end
			elseif givePet(player, profile, product, pending.species) then
				species = pending.species
			end
		end
	end
	if not species and not moment then
		-- a paid pick is never dropped (no cap here; the save keeps up to 10,000)
		store.credits[key] = (store.credits[key] or 0) + 1
		if store.credits[key] > 100 then
			Log.Warn("Shop", "u%d: %d unused %s picks", player.UserId, store.credits[key], key)
		end
	end
	unsaved[pid] = player.UserId -- set before the receipt, so a recorded receipt is never taken as saved
	store.receipts[pid] = Clock.Now()
	trimReceipts(store)
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)

	-- save, and only then say yes
	if not save(player) then
		Log.Warn("Shop", "u%d: purchase %s granted but not saved yet; Roblox will ask again", player.UserId, pid)
		return false, "save failed"
	end
	unsaved[pid] = nil
	Log.Info("Shop", "u%d bought %s (%s), purchase %s", player.UserId, key, species or "a pick", pid)
	Analytics.Funnel(player, "Shop", 3, "Bought")
	Analytics.Event(player, "ShopBought", 1, "Item - " .. key)
	if moment then
		Net.Store:FireClient(player, moment)
	elseif species then
		Pets.ShowBought(player, species)
		local def = Config.GetPet(species) :: Config.PetDef
		Net.Tell(player, string.format("Thank you! %s is yours.", def.name), "success")
	elseif product.kind == "look" then
		Net.Tell(player, "Thank you! Your pick is saved. Choose your look in the Shop.")
	else
		Net.Tell(player, string.format("Thank you! You have a %s pick. Choose your pet in the Shop.", product.rarity))
	end
	return true, if species then "granted " .. species else "granted a pick"
end

function Shop.ProcessReceipt(info: { [string]: any }): Enum.ProductPurchaseDecision
	local ok, granted, why = pcall(processReceipt, info)
	if not ok then
		Log.Error("Shop", "receipt failed: %s", tostring(granted))
		return decision(false)
	end
	if not granted then
		Log.Info("Shop", "receipt %s not processed yet: %s", tostring(info.PurchaseId), tostring(why))
	end
	return decision(granted :: boolean)
end

-- The player left: forget their unsaved purchase ids (Roblox asks again when they rejoin).
function Shop.Forget(player: Player)
	for pid, userId in pairs(unsaved) do
		if userId == player.UserId then
			unsaved[pid] = nil
		end
	end
end

------------------------------------------------------------------------------------------
-- The game passes: the fifth pet slot and Sell Anywhere
------------------------------------------------------------------------------------------
local function grantSlot(player: Player): boolean
	local profile = Bridge.GetWritable(player)
	if not profile then
		return false
	end
	local max = Config.PetSlotsMax - Config.PetSlots
	profile.store.slotPass = true
	if profile.pets.extraSlots >= max then
		return true
	end
	profile.pets.extraSlots = max
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	task.spawn(save, player)
	Pets.RefreshFollowers(player)
	Net.Tell(player, "Thank you! You can now have 5 pets out.", "success")
	Log.Info("Shop", "u%d: fifth pet slot granted", player.UserId)
	return true
end

local function grantSellAnywhere(player: Player): boolean
	local profile = Bridge.GetWritable(player)
	if not profile then
		return false
	end
	if profile.store.sellAnywhere then
		return true
	end
	profile.store.sellAnywhere = true
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	task.spawn(save, player)
	Net.Tell(player, "Thank you! Your bag now sells from anywhere.", "success")
	Log.Info("Shop", "u%d: Sell Anywhere granted", player.UserId)
	return true
end

-- May this player's Bag sell away from the stall? (Seen as owned by Roblox, now or on an earlier visit.)
function Shop.SellsAnywhere(player: Player): boolean
	local profile = Bridge.Get(player)
	return profile ~= nil and profile.store.sellAnywhere == true
end

local function grantTeleport(player: Player): boolean
	local profile = Bridge.GetWritable(player)
	if not profile then
		return false
	end
	if profile.store.teleportPass then
		return true
	end
	profile.store.teleportPass = true
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	task.spawn(save, player)
	Net.Tell(player, "Thank you! You can now teleport to the Plaza and the Arena.", "success")
	Log.Info("Shop", "u%d: Teleport Pass granted", player.UserId)
	return true
end
-- May this player use the Plaza and Arena teleports?
function Shop.CanTeleport(player: Player): boolean
	local profile = Bridge.Get(player)
	return profile ~= nil and profile.store.teleportPass == true
end

-- GameplayService puts Steal's start in here: a bought shield goes up at once.
Shop.OnShield = nil :: ((Player) -> ())?

local SELL_KEY, TELEPORT_KEY = "SellAnywhere", "TeleportPass"
local GRANT: { [string]: (Player) -> boolean } = { [SLOT_KEY] = grantSlot, [SELL_KEY] = grantSellAnywhere, [TELEPORT_KEY] = grantTeleport }
local function ownsPass(profile: Bridge.Profile, key: string): boolean
	if key == SLOT_KEY then
		return profile.pets.extraSlots >= Config.PetSlotsMax - Config.PetSlots
	end
	return if key == TELEPORT_KEY then profile.store.teleportPass else profile.store.sellAnywhere
end

-- The "purchase finished" event of a game pass can be sent by a cheater's own device, so it is only a hint:
-- Roblox is asked, and only its answer gives the slot. A real purchase can take a few seconds to show there.
local owns = function(userId: number, passId: number): boolean
	return MarketplaceService:UserOwnsGamePassAsync(userId, passId)
end
local asking: { [string]: boolean } = {} -- one question at a time for each player and pass
local function confirmPass(player: Player, key: string, passId: number): boolean
	local mark = player.UserId .. key
	if asking[mark] then
		return false
	end
	asking[mark] = true
	local got = false
	for try = 1, 5 do
		local ok, has = pcall(owns, player.UserId, passId)
		if not player.Parent then
			break
		end
		if ok and has == true then
			got = GRANT[key](player)
			break
		end
		task.wait(testWait or 2 * try)
	end
	asking[mark] = nil
	return got
end

-- On join: a pass bought on another server, on the website or while the data was not loaded
-- is applied now. What was granted before stays saved, even if Roblox cannot be asked.
local function checkOnJoin(player: Player, key: string, passId: number)
	for try = 1, 3 do -- again only when Roblox did not answer
		local ok, has = pcall(owns, player.UserId, passId)
		if not player.Parent then
			return
		elseif ok then
			if has == true then
				GRANT[key](player)
			end
			return
		end
		Log.Warn("Shop", "u%d: %s check failed: %s", player.UserId, key, tostring(has))
		task.wait(testWait or 4 * try)
	end
end
function Shop.OnJoin(player: Player)
	for key in pairs(GRANT) do
		local passId = ids[key] or 0
		if passId ~= 0 then
			task.spawn(checkOnJoin, player, key, passId)
		end
	end
end

------------------------------------------------------------------------------------------
-- Requests from the client
------------------------------------------------------------------------------------------
function Shop.Opened(player: Player)
	if Net.Allow(player, "shopOpen") then
		Analytics.Funnel(player, "Shop", 1, "Shop opened")
	end
end

local function usePick(player: Player, profile: Bridge.Profile, pickKey: string, id: any): Result
	local ok, code, message, own = checkPick(profile, pickKey, id)
	if not ok or not own then
		return fail(code, message)
	end
	-- the pick and what it becomes, in one step (no yields)
	local isLook = own.kind == "look"
	if isLook then
		Cosmetics.Give(player, profile, id)
	elseif not givePet(player, profile, own, id) then
		return fail("full", "There is no room for that pet. Make room first.")
	end
	local left = profile.store.credits[pickKey] - 1
	profile.store.credits[pickKey] = if left > 0 then left else nil
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	task.spawn(save, player)
	Log.Info("Shop", "u%d used a %s pick on %s", player.UserId, pickKey, id)
	if isLook then
		Net.Store:FireClient(player, { kind = "bought", key = pickKey, looks = { id } })
		return { ok = true, code = "picked", message = "" }
	end
	Pets.ShowBought(player, id)
	return { ok = true, code = "picked", message = (Config.GetPet(id) :: Config.PetDef).name .. " is yours!" }
end

-- (pickKey, id): spend a paid pick on this pet or look. Never opens a Roblox window.
function Shop.UsePick(player: Player, pickKey: any, id: any): Result
	if not Net.Allow(player, "shopBuy") then
		return fail("rate_limited", "Slow down a little.")
	end
	if not Net.IsText(pickKey, 40) or not Net.IsText(id, 40) then
		return fail("bad_request", "That can't be done.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your data isn't loaded, so the shop is paused. Try rejoining.")
	end
	return usePick(player, profile, pickKey, id)
end

-- (key, species): buy this product; for a pet product, this exact pet. Prompts Roblox's own
-- purchase window. Nothing is granted here except with a pick already paid for.
function Shop.Buy(player: Player, key: any, species: any): Result
	if not Net.Allow(player, "shopBuy") then
		return fail("rate_limited", "Slow down a little.")
	end
	if type(key) ~= "string" or #key > 40 then
		return fail("bad_request", "That can't be bought.")
	end
	local product = S.products[key]
	local pass = S.passes[key]
	if not product and not pass then
		return fail("bad_request", "That can't be bought.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your data isn't loaded, so the shop is paused. Try rejoining.")
	end
	if pass then
		if ownsPass(profile, key) then
			return fail("owned", string.format("You already have %s.", if key == SLOT_KEY then "the fifth pet slot" else pass.name))
		end
		local id = ids[key] or 0
		if id == 0 then
			return fail("not_available", if key == TELEPORT_KEY then "Walk there! The Teleport Pass is not on sale yet." else "Not available yet.")
		end
		local ok, err = pcall(MarketplaceService.PromptGamePassPurchase, MarketplaceService, player, id)
		if not ok then
			Log.Warn("Shop", "u%d: pass prompt failed: %s", player.UserId, tostring(err))
			return fail("prompt_failed", "The shop couldn't open. Try again soon.")
		end
		Analytics.Funnel(player, "Shop", 2, "Prompt shown")
		return { ok = true, code = "prompted", message = "" }
	end

	local p = product :: Config.ShopProduct
	local picksPet = false
	if p.kind == "bundle" then
		local can, why = bundleOffer(profile, Facts.BundleOf(key) :: Facts.Bundle)
		if not can then
			return fail(why, if why == "owned" then "You already have everything in it." else "You already have too much of this pack.")
		end
	elseif p.kind == "season" then
		local can, why, message = Season.PassOffer(player, profile)
		if not can then
			return fail(why, message)
		end
	elseif p.kind == "shield" then
		if profile.progression.level < Config.Steal.minLevel then
			return fail("too_early", string.format("Nobody can steal from you before Level %d.", Config.Steal.minLevel))
		elseif profile.store.shield > S.maxShieldSeconds then
			return fail("owned", "Your shield is already up for hours.")
		end
	else
		picksPet = true
		local can, code, message = check(profile, p, species)
		if not can then
			return fail(code, message)
		end
		-- a pick already paid for (its receipt came when the chosen one was not possible)
		if (profile.store.credits[key] or 0) > 0 then
			return usePick(player, profile, key, species)
		end
	end
	local id = ids[key] or 0
	if id == 0 then
		return fail("not_available", "This is not on sale yet.")
	end
	if picksPet then
		profile.store.pending = { key = key, species = species, at = Clock.Now() }
		Bridge.MarkDirty(player)
	end
	local ok, err = pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, player, id)
	if not ok then
		Log.Warn("Shop", "u%d: product prompt failed: %s", player.UserId, tostring(err))
		return fail("prompt_failed", "The shop couldn't open. Try again soon.")
	end
	Analytics.Funnel(player, "Shop", 2, "Prompt shown")
	return { ok = true, code = "prompted", message = "" }
end

-- What the client shows: which items can be bought, what this player already has.
function Shop.Snapshot(player: Player): { [string]: any }?
	local profile = Bridge.Get(player)
	if not profile then
		return nil
	end
	local available = {}
	for key in pairs(ids) do
		available[key] = Shop.Available(key)
	end
	local bundles = {}
	for _, b in ipairs(Facts.Bundles) do
		local can, why = bundleOffer(profile, b)
		bundles[b.key] = if can then "yes" else why
	end
	return {
		bundles = bundles,
		available = available,
		fighters = table.clone(profile.store.fighters),
		credits = table.clone(profile.store.credits),
		slot = ownsPass(profile, SLOT_KEY),
		sellAnywhere = ownsPass(profile, SELL_KEY),
		teleport = ownsPass(profile, TELEPORT_KEY),
	}
end

function Shop.Init()
	MarketplaceService.ProcessReceipt = Shop.ProcessReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		for key in pairs(GRANT) do
			if purchased and passId ~= 0 and passId == ids[key] then
				if confirmPass(player, key, passId) then
					Analytics.Funnel(player, "Shop", 3, "Bought")
				else
					Log.Warn("Shop", "u%d: a pass purchase was reported but Roblox does not confirm it yet; checked again on the next join", player.UserId)
				end
			end
		end
	end)
end

------------------------------------------------------------------------------------------
-- Studio tests only
------------------------------------------------------------------------------------------
function Shop.TestApi(what: string, player: Player?, a: any, b: any): any
	if not RunService:IsStudio() then
		return nil
	end
	if what == "SetId" then -- (key, id): pretend this product exists (never prompts in tests)
		ids[a] = b
		rebuildIds()
		return true
	elseif what == "ResetIds" then
		table.clear(ids)
		rebuildIds()
		return true
	elseif what == "Receipt" then -- (receipt table): run the real handler
		return Shop.ProcessReceipt(a).Name
	elseif what == "FailSave" then
		failSaveForTests = a == true
		return true
	elseif what == "Pending" then -- (key, species): what Buy records before the prompt
		local profile = player and Bridge.GetWritable(player)
		if profile then
			profile.store.pending = { key = a, species = b, at = Clock.Now() }
			return true
		end
		return false
	elseif what == "Check" then -- (key, species): the checks Buy makes, without prompting
		local profile = player and Bridge.GetWritable(player)
		local product = S.products[a]
		if not profile or not product then
			return "no"
		end
		local ok, code = check(profile, product, b)
		return if ok then "ok" else code
	elseif what == "GrantSlot" then -- the pass-bought path
		return player and grantSlot(player)
	elseif what == "PassEvent" or what == "PassJoin" then -- (does Roblox say this player owns it?, key): the reported purchase or the join check
		local real, key = owns, if type(b) == "string" then b else SLOT_KEY
		owns = function()
			if a == "error" then
				error("test: no answer")
			end
			return a == true
		end
		testWait = 0
		local got: any = nil
		if player and what == "PassJoin" then
			checkOnJoin(player, key, 1)
		elseif player then
			got = confirmPass(player, key, 1)
		end
		owns, testWait = real, nil
		return got
	elseif what == "TakeSellAnywhere" then -- the player does not own the pass (tests only)
		local profile = player and Bridge.GetWritable(player)
		if profile then
			profile.store.sellAnywhere = false
			Net.MarkStateDirty(player :: Player)
		end
		return true
	elseif what == "Teleport" then -- (does the player own the Teleport Pass?) (tests only)
		local profile = player and Bridge.GetWritable(player)
		if profile then
			profile.store.teleportPass = a == true
			Net.MarkStateDirty(player :: Player)
		end
		return true
	elseif what == "Shield" then -- (seconds?): sets or reads the bought seconds (tests only)
		local profile = player and Bridge.GetWritable(player)
		if profile and type(a) == "number" then
			profile.store.shield = a
		end
		return profile and profile.store.shield
	elseif what == "UsePick" then -- (pickKey, id): the real request path
		return player and Shop.UsePick(player, a, b)
	elseif what == "Credits" then -- (table): paid picks
		local profile = player and Bridge.GetWritable(player)
		if profile then
			profile.store.credits = a
			Net.MarkStateDirty(player :: Player)
		end
		return true
	elseif what == "Buy" then -- (key, species): the real request path (an id of 0 never prompts)
		return player and Shop.Buy(player, a, b)
	elseif what == "Opened" then
		return player and Shop.Opened(player)
	end
	return nil
end

return Shop
