--!strict
-- Stage 24B (SUCCESS_PLAN B9, D-114): the Robux shop. Guaranteed items only:
--   * the fifth pet slot (a game pass, D-073), once per player;
--   * an exact fighter pet (Guardian or Raider, D-086), one of each per player;
--   * an exact Harvester pet (also sold for Coins), one of each.
-- Never sold: Coins, random eggs, luck, theft, protection, Bond speed, rating, trait cards.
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
local function check(profile: Bridge.Profile, product: Config.ShopProduct, species: any, atReceipt: boolean?): (boolean, string, string)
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
		if profile.store.fighters[def.id] then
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
			if pet.species == def.id then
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
	local pending = store.pending
	store.pending = nil
	local species: string? = nil
	if pending and pending.key == key and Clock.Now() - pending.at <= S.pendingSeconds and check(profile, product, pending.species, true) then
		if givePet(player, profile, product, pending.species) then
			species = pending.species
		end
	end
	if not species then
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
	if species then
		Pets.ShowBought(player, species)
		local def = Config.GetPet(species) :: Config.PetDef
		Net.Tell(player, string.format("Thank you! %s is yours.", def.name), "success")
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
-- The fifth pet slot (a game pass)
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

-- On join: a pass bought on another server, on the website or while the data was not loaded
-- is applied now. The saved slot (pets.extraSlots) stays even if Roblox cannot be asked.
function Shop.OnJoin(player: Player)
	local passId = ids[SLOT_KEY] or 0
	if passId == 0 then
		return
	end
	task.spawn(function()
		local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
		if ok and owns == true and player.Parent then
			grantSlot(player)
		elseif not ok then
			Log.Warn("Shop", "u%d: pass check failed: %s", player.UserId, tostring(owns))
		end
	end)
end

------------------------------------------------------------------------------------------
-- Requests from the client
------------------------------------------------------------------------------------------
function Shop.Opened(player: Player)
	if Net.Allow(player, "shopOpen") then
		Analytics.Funnel(player, "Shop", 1, "Shop opened")
	end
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
		if profile.pets.extraSlots >= Config.PetSlotsMax - Config.PetSlots then
			return fail("owned", "You already have the fifth pet slot.")
		end
		local id = ids[key] or 0
		if id == 0 then
			return fail("not_available", "This is not on sale yet.")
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
	local can, code, message = check(profile, p, species)
	if not can then
		return fail(code, message)
	end
	-- a pick already paid for (its receipt came when the chosen pet was not possible)
	if (profile.store.credits[key] or 0) > 0 then
		if not givePet(player, profile, p, species) then
			return fail("full", "There is no room for that pet. Make room first.")
		end
		profile.store.credits[key] -= 1
		if profile.store.credits[key] <= 0 then
			profile.store.credits[key] = nil
		end
		Bridge.MarkDirty(player)
		task.spawn(save, player)
		Pets.ShowBought(player, species)
		Log.Info("Shop", "u%d used a %s pick on %s", player.UserId, key, species)
		local def = Config.GetPet(species) :: Config.PetDef
		return { ok = true, code = "picked", message = def.name .. " is yours!" }
	end
	local id = ids[key] or 0
	if id == 0 then
		return fail("not_available", "This is not on sale yet.")
	end
	profile.store.pending = { key = key, species = species, at = Clock.Now() }
	Bridge.MarkDirty(player)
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
	return {
		available = available,
		fighters = table.clone(profile.store.fighters),
		credits = table.clone(profile.store.credits),
		slot = profile.pets.extraSlots >= Config.PetSlotsMax - Config.PetSlots,
	}
end

function Shop.Init()
	MarketplaceService.ProcessReceipt = Shop.ProcessReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		if purchased and passId ~= 0 and passId == ids[SLOT_KEY] then
			Analytics.Funnel(player, "Shop", 3, "Bought")
			if not grantSlot(player) then
				Log.Warn("Shop", "u%d: pass bought while data not loaded; applied on the next join", player.UserId)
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
	elseif what == "Buy" then -- (key, species): the real request path (an id of 0 never prompts)
		return player and Shop.Buy(player, a, b)
	elseif what == "Opened" then
		return player and Shop.Opened(player)
	end
	return nil
end

return Shop
