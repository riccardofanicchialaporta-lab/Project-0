--!strict
-- Stage 16: Harvester pets at work (PET_CATALOGUE.md section 4, D-089).
-- A Harvester that is out pulls ripe crops on its owner's OWN Crop Farm, at its own pace,
-- while the owner is in the game (the service calls Step only for players who are here).
-- Everything is decided here on the server; the client only sees the result.
--
-- Safety: every pull goes through Crops.TryHarvest and every replanting through
-- Crops.TryPlant, the same one-step paths as a hand pull and a hand planting, so a crop can
-- never be copied or lost and every ownership and data check still runs. Only the rate
-- limit and the "stand close" check are skipped; the pace is kept here instead.
--
-- What a Harvester leaves alone (Stage 16 choices, provisional until the user approves them):
--   * Giant and Colossal crops, unless its own power names them (they stay a tug by hand);
--   * a crop that is being tugged, or that a thief is holding on;
--   * a kind of crop the owner marked as a favourite in the bag (kept for hand pulling);
--   * everything, while the bag is full (Config.Harvester.bagLimit).
-- It never gets a Perfect Pull, gives no sale bonus, and (givesXp = false) no XP.
local Debris = game:GetService("Debris")
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Clock = require(Gameplay.Data.Clock)
local Net = require(Gameplay.Net)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local Crops = require(Gameplay.Farming.Crops)
local Economy = require(Gameplay.Economy.Economy)
local Steal = require(Gameplay.Stealing.Steal)
local Pets = require(Gameplay.Pets.Pets)

local Harvesters = {}

-- state: "working" | "idle" (nothing ripe) | "left" (only crops it leaves for the owner are
-- ripe: favourite kinds, Giant crops, a tug, a crop a thief holds) | "bagFull" | "off" (no
-- farm, or the save is read-only)
type Work = { petId: string, nextAt: number, state: string, pulled: number, coins: number, toldAt: number }
local work: { [Player]: Work } = {}

type Candidate = { index: number, readyAt: number, value: number, special: boolean, big: boolean, distance: number }

local function isBig(size: string): boolean
	return size == "Giant" or size == "Colossal"
end

-- The plants nearest to plant `index`, in the order a sweep takes them (free planting has no rows).
local function sweep(profile: Bridge.Profile, index: number): { number }
	local first = profile.farming.tiles[tostring(index)]
	if not first then
		return {}
	end
	local x, z = Crops.PlaceOf(index, first)
	local list = {}
	for key, tile in pairs(profile.farming.tiles) do
		local other = tonumber(key)
		if other and other ~= index then
			local ox, oz = Crops.PlaceOf(other, tile)
			table.insert(list, { index = other, d = (ox - x) ^ 2 + (oz - z) ^ 2 })
		end
	end
	table.sort(list, function(a, b)
		if a.d ~= b.d then
			return a.d < b.d
		end
		return a.index < b.index
	end)
	local out = {}
	for _, item in ipairs(list) do
		table.insert(out, item.index)
	end
	return out
end

-- Crops in the bag, all stacks together.
function Harvesters.BagCount(profile: Bridge.Profile): number
	local n = 0
	for _, stack in pairs(profile.economy.inventory) do
		n += stack.count
	end
	return n
end

-- The most one pull of this crop can add to the bag (Welcome Boost, +1 Worker, +1 power).
local function maxGain(crop: Config.CropDef): number
	return math.floor(crop.harvestQuantity * math.max(1, Config.WelcomeBoost.harvestQuantity)) + 2
end

local function setState(player: Player, def: Config.PetDef, w: Work, state: string)
	if w.state == state then
		return
	end
	local before = w.state
	w.state = state
	Net.MarkStateDirty(player)
	if state == "bagFull" then
		Net.Tell(player, string.format("Your bag is full (%d crops). %s is resting. Sell at the Market!", Config.Harvester.bagLimit, def.name))
	elseif before == "bagFull" and state == "working" then
		Net.Tell(player, def.name .. " is back at work.", "success")
	end
end

-- "Silver Stag pulled 3 crops." At most once every few seconds, so it never floods.
local function flushNotice(player: Player, def: Config.PetDef, w: Work, now: number)
	if w.pulled > 0 and now - w.toldAt >= Config.Harvester.noticeSeconds then
		local text = string.format("%s pulled %d crop%s.", def.name, w.pulled, w.pulled == 1 and "" or "s")
		if w.coins > 0 then
			text ..= string.format(" Sold for %d Coins.", w.coins)
		end
		Net.Tell(player, text, "success")
		w.pulled, w.coins, w.toldAt = 0, 0, now
	end
end

-- A small flash over the soil in the pet's colour, so the owner sees where it worked.
local function flash(at: Vector3, color: Color3)
	local p = Instance.new("Part")
	p.Name = "HarvesterFlash"
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(2.5, 2.5, 2.5)
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.25
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Position = at + Vector3.new(0, 3, 0)
	p.Parent = workspace
	Debris:AddItem(p, 0.5)
end

-- Would this Harvester sell this crop at once (Sunsack Pelican: normal crops only)?
local function sellsAtOnce(h: Config.HarvesterDef, size: string, mutation: string): boolean
	return h.sellShare ~= nil and mutation == "None" and not isBig(size)
end

-- The ripe crops this Harvester may take now, best first; whether a full bag held any back;
-- and whether it left any for the owner. Reads only; nothing changes here.
local function candidates(player: Player, profile: Bridge.Profile, plotId: number, h: Config.HarvesterDef): ({ Candidate }, boolean, boolean)
	local now = Clock.Now()
	local full = Harvesters.BagCount(profile) >= Config.Harvester.bagLimit
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local list: { Candidate } = {}
	local heldBack, left = false, false
	for index in ipairs(Config.TileLayout) do
		local tile = profile.farming.tiles[tostring(index)]
		local crop = tile and Config.GetCrop(tile.crop)
		local part = tile and FarmPlots.GetTile(plotId, index)
		if tile and crop and part and now >= tile.readyAt then
			local big = isBig(tile.size)
			local stack = profile.economy.inventory[Bridge.StackKey(tile.crop, tile.size, tile.mutation)]
			if big and not h.giants then
				left = true -- Giant crops stay a tug by hand
			elseif part:GetAttribute("Tug") == true then
				left = true -- a tug is going on
			elseif Steal.IsHeld(plotId, index) then
				left = true -- a thief is holding on: the Harvester does not snatch it away
			elseif stack and stack.favorite then
				left = true -- a favourite kind: kept for hand pulling
			elseif (full and not sellsAtOnce(h, tile.size, tile.mutation)) or (stack ~= nil and stack.count + maxGain(crop) > Config.MaxStack) then
				heldBack = true
			else
				table.insert(list, {
					index = index,
					readyAt = tile.readyAt,
					value = Config.UnitValue(tile.crop, tile.size, tile.mutation) * crop.harvestQuantity,
					special = tile.mutation ~= "None" or big,
					big = big,
					distance = root and (root.Position - part.Position).Magnitude or index,
				})
			end
		end
	end
	local order = h.order
	table.sort(list, function(a, b)
		if order == "nearest" and a.distance ~= b.distance then
			return a.distance < b.distance
		elseif order == "special" and a.special ~= b.special then
			return a.special
		elseif order == "big" and a.big ~= b.big then
			return a.big
		end
		if (order == "valuable" or order == "special" or order == "big") and a.value ~= b.value then
			return a.value > b.value
		end
		if a.readyAt ~= b.readyAt then
			return a.readyAt < b.readyAt -- ripe the longest first
		end
		return a.index < b.index
	end)
	return list, heldBack, left
end

-- Which tiles one action takes: the best `tiles` candidates, or (line) the best one and the
-- ripe ones around it, nearest first.
local function pick(list: { Candidate }, h: Config.HarvesterDef, profile: Bridge.Profile): { number }
	local out = {}
	if #list == 0 then
		return out
	end
	if h.line then
		local ready = {}
		for _, c in ipairs(list) do
			ready[c.index] = true
		end
		table.insert(out, list[1].index)
		for _, index in ipairs(sweep(profile, list[1].index)) do
			if #out < h.tiles and ready[index] then
				table.insert(out, index)
			end
		end
	else
		for i = 1, math.min(h.tiles, #list) do
			table.insert(out, list[i].index)
		end
	end
	return out
end

-- One tick for one online player. `night` comes from the world clock.
function Harvesters.Step(player: Player, night: boolean)
	local profile = Bridge.Get(player)
	local petId: string?, def: Config.PetDef? = nil, nil
	if profile then
		petId, def = Pets.HarvesterOut(profile.pets)
	end
	local h = def and def.harvest
	if not profile or not petId or not def or not h then
		if work[player] then
			work[player] = nil -- put away: it stops at once
			Net.MarkStateDirty(player)
		end
		return
	end
	local now = os.clock()
	local w = work[player]
	if not w or w.petId ~= petId then
		-- just put out: it waits one full turn first, so swapping pets in and out is never faster.
		-- That turn is shortened by its variant's farm boost too, like every later turn (D-111).
		local firstWait = h.interval / (1 + Pets.Boost(profile.pets.owned[petId], "farm"))
		w = { petId = petId, nextAt = now + firstWait, state = "idle", pulled = 0, coins = 0, toldAt = now }
		work[player] = w
		Net.MarkStateDirty(player)
	end
	flushNotice(player, def, w, now)
	if now < w.nextAt then
		return
	end
	local plotId = FarmPlots.PlotOf(player)
	if not plotId or Bridge.IsReadOnly(player) then
		setState(player, def, w, "off")
		return
	end
	local list, heldBack, left = candidates(player, profile, plotId, h)
	local picks = pick(list, h, profile)
	if #picks == 0 then
		setState(player, def, w, if heldBack then "bagFull" elseif left then "left" else "idle")
		return -- nothing to do: it looks again next tick and starts as soon as a crop is ripe
	end
	local limit = Config.Harvester.bagLimit
	local done = 0
	for _, index in ipairs(picks) do
		local tile = profile.farming.tiles[tostring(index)]
		-- the bag fills up while a big sweep runs: stop taking what would go into it
		if tile and (Harvesters.BagCount(profile) < limit or sellsAtOnce(h, tile.size, tile.mutation)) then
			local x, z = Crops.PlaceOf(index, tile)
			local soil = FarmPlots.GetTile(plotId, index)
			local at = soil and soil.Position
			local r = Crops.TryHarvest(player, plotId, index, { auto = { seedBack = h.seedBack, golden = h.golden } })
			if r.ok and r.crop and r.size and r.mutation and r.quantity then
				done += 1
				w.pulled += 1
				if at then
					flash(at, def.color)
				end
				if h.sellShare and sellsAtOnce(h, r.size, r.mutation) then
					w.coins += Economy.SellUnits(player, Bridge.StackKey(r.crop, r.size, r.mutation), r.quantity, h.sellShare)
				end
				if h.replant and (profile.farming.seeds[r.crop] or 0) > 0 then
					Crops.TryPlant(player, plotId, index, r.crop, { growth = h.replantGrowth }, { x = x, z = z })
				end
			end
		end
	end
	if done > 0 then
		setState(player, def, w, "working")
		local speed = if night and h.nightSpeed then h.nightSpeed else 1
		-- D-111: a variant or Huge Harvester works faster by its whole farm boost
		speed *= 1 + Pets.Boost(profile.pets.owned[petId], "farm")
		w.nextAt = now + h.interval / speed
	else
		setState(player, def, w, Harvesters.BagCount(profile) >= limit and "bagFull" or "idle")
	end
end

-- For the owner's screen: which pet is out and what it is doing.
function Harvesters.Status(player: Player): { [string]: any }?
	local w = work[player]
	if not w then
		return nil
	end
	return { petId = w.petId, state = w.state, nextIn = w.nextAt - os.clock() }
end

function Harvesters.Forget(player: Player)
	work[player] = nil
end

-- Studio tests only: the next Step acts at once (the pace itself is tested with real time).
function Harvesters.SkipWaitForTests(player: Player)
	local w = work[player]
	if w and game:GetService("RunService"):IsStudio() then
		w.nextAt = 0
	end
end

return Harvesters
