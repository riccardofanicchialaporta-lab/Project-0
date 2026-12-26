--!strict
-- Stages 3–4 (+ Stage 5 harvest): planting, server-time growth, sizes and mutations,
-- offline growth with a cap, and harvesting exactly once.
-- Growth is defined by server timestamps saved on the tile (plantedAt, readyAt), so it is
-- the same for every client and across rejoins, and client clocks cannot change it.
-- Size and mutation are rolled once at planting (so rejoining cannot re-roll them) and the
-- mutation is only shown when the crop is mature.
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Clock = require(Gameplay.Data.Clock)
local Net = require(Gameplay.Net)
local Analytics = require(Gameplay.Analytics)
local Cosmetics = require(Gameplay.Economy.Cosmetics)
local Progression = require(Gameplay.Progression.Progression)
local Traits = require(Gameplay.Progression.Traits)
local Economy = require(Gameplay.Economy.Economy)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local FarmLand = require(game:GetService("ReplicatedStorage").Shared.Gameplay.FarmLand)
local WorkerEffects = require(Gameplay.Pets.WorkerEffects)
local World = require(Gameplay.Farming.World)
local Social = require(Gameplay.Social.Social)
local FarmRoles = require(Gameplay.Social.FarmRoles)
local Badges = require(Gameplay.Social.Badges)

local Crops = {}

-- Set by the tutorial (Stage 9A): seconds a planting takes for this player instead of the
-- normal time, or nil. Decided on the server when the seed goes in.
Crops.PlantSecondsOverride = nil :: ((player: Player) -> number?)?

local MAX_DISTANCE = 14 -- studs from a crop to the character (prompt range is 10)
local PLANT_DISTANCE = FarmLand.reach + 4 -- studs from the soil to the character, with room for lag
local rng = Random.new()
local plantedThisSession: { [Player]: boolean } = {}

export type Result = {
	ok: boolean,
	code: string,
	message: string,
	bonusCoins: number?,
	-- what a harvest put in the bag (Stage 16: the Harvester needs it)
	crop: string?,
	size: string?,
	mutation: string?,
	quantity: number?,
}
-- Stage 16: a Harvester pet is doing this for the farm's owner. It goes through the same
-- checks and the same one-step change as a hand pull or planting; only the rate limit and
-- the "stand close" check are skipped (the caller, Pets/Harvesters, keeps its own pace), and
-- it gives no XP or task progress unless Config.Harvester.givesXp is on.
export type Auto = { seedBack: number?, golden: number?, growth: number? }
local function fail(code: string, message: string): Result
	return { ok = false, code = code, message = message }
end

-- Size weight after a Worker size bonus: sizes above Normal become more likely.
-- perks: Level 15 powers (size1 = Colossal x1.25, size3 = never Small).
function Crops.SizeWeight(index: number, sizeBonus: number, perks: { [string]: boolean }?): number
	local s = Config.Sizes[index]
	local w = index > 2 and s.weight * (1 + sizeBonus) or s.weight
	if perks and perks.size1 and s.id == "Colossal" then
		w *= 1.25
	end
	if perks and perks.size3 and s.id == "Small" then
		w = 0
	end
	return w
end

local function rollSize(sizeBonus: number, perks: { [string]: boolean }?): string
	local total = 0
	for i in ipairs(Config.Sizes) do
		total += Crops.SizeWeight(i, sizeBonus, perks)
	end
	local pick = rng:NextNumber() * total
	for i, s in ipairs(Config.Sizes) do
		pick -= Crops.SizeWeight(i, sizeBonus, perks)
		if pick < 0 then
			return s.id
		end
	end
	return "Normal"
end

local function rollMutation(mutationBonus: number): string
	local r = rng:NextNumber()
	for _, m in ipairs(Config.Mutations) do
		r -= m.chance * (1 + mutationBonus)
		if r < 0 then
			return m.id
		end
	end
	return "None"
end

-- A mutation picked by the normal relative chances (night rolls, Level 15 power).
local function pickMutation(): string
	local total = 0
	for _, m in ipairs(Config.Mutations) do
		total += m.chance
	end
	local r = rng:NextNumber() * total
	for _, m in ipairs(Config.Mutations) do
		r -= m.chance
		if r < 0 then
			return m.id
		end
	end
	return Config.Mutations[1].id
end

Crops.RollMutation, Crops.PickMutation = rollMutation, pickMutation -- for Pets/WorkerSpecials

-- Grow time for a crop planted now, after the Welcome Boost, the Worker growth bonus and the
-- Green Hands trait (Stage 22; a fraction, multiplies with the Workers, not added to their cap).
function Crops.GrowSeconds(crop: Config.CropDef, boosted: boolean, growthBonus: number, traitBonus: number?): number
	local seconds = crop.growSeconds
	if boosted then
		seconds /= Config.WelcomeBoost.growthSpeed
	end
	return math.max(1, math.floor(seconds / (1 + growthBonus) / (1 + (traitBonus or 0))))
end

-- Plants that stay (D-152). -----------------------------------------------------------------------------
local FRUIT_FIELDS = { "slot", "plantedAt", "readyAt", "size", "mutation", "nightRoll", "weatherRoll", "moonRoll", "retried" }

-- Puts the fruit that is ripe first in front again (after times changed).
local function settle(tile: any)
	for _, f in ipairs(tile.more or {}) do
		if f.readyAt < tile.readyAt then
			for _, name in ipairs(FRUIT_FIELDS) do
				tile[name], f[name] = f[name], tile[name]
			end
		end
	end
end
Crops.Settle = settle

-- Growing time of this crop for this farmer right now, with every boost that is on.
local function growFor(player: Player, crop: Config.CropDef, effects: any): number
	local seconds = Crops.GrowSeconds(crop, Progression.IsBoostActive(player), effects.growth, Traits.Value(player, "GreenHands"))
	return math.max(1, math.floor(seconds / Cosmetics.GrowSpeed(player))) -- the growth boost (season, Farmer Pack)
end

-- A new fruit starts to grow on place `slot` of the plant.
local function newFruit(owner: Player, crop: Config.CropDef, slot: number, now: number): any
	local effects = WorkerEffects.For(owner, crop.id)
	local seconds = math.max(1, math.floor(growFor(owner, crop, effects) * (crop.regrow or 1)))
	return { slot = slot, plantedAt = now, readyAt = now + seconds, size = rollSize(effects.size, WorkerEffects.Perks(owner)), mutation = rollMutation(effects.mutation) }
end

-- Takes the crop, or the fruit that is ripe first, off plant `key`. Gives back what was taken and
-- whether the plant stays. The caller has checked everything. One step, no yields.
function Crops.TakeFruit(owner: Player, key: string, now: number): (any, boolean)
	local tiles = (Bridge.GetWritable(owner) :: Bridge.Profile).farming.tiles
	local tile = tiles[key] :: any
	local crop = Config.GetCrop(tile.crop) :: Config.CropDef
	local taken = table.clone(tile)
	taken.more = nil
	if not crop.fruits or (tile.left or 1) <= 1 then
		tiles[key] = nil
		return taken, false
	end
	tile.left -= 1
	local rest, used = tile.more or {}, {}
	for _, f in ipairs(rest) do
		used[f.slot] = true
	end
	for slot = 1, crop.fruits do
		if not used[slot] and #rest < math.min(crop.fruits, tile.left) then
			table.insert(rest, newFruit(owner, crop, slot, now))
		end
	end
	local first = table.remove(rest, 1)
	for _, name in ipairs(FRUIT_FIELDS) do
		tile[name] = first[name]
	end
	tile.more = rest
	settle(tile)
	return taken, true
end

-- A stolen fruit comes home: back on its own plant when that still stands and its place holds nothing
-- ripe. False: the caller must keep it somewhere else.
function Crops.GiveBack(owner: Player, index: number, crop: string, fruit: any, now: number): boolean
	local profile = Bridge.GetWritable(owner)
	local tile = profile and profile.farming.tiles[tostring(index)] :: any
	local def = Config.GetCrop(crop)
	if not tile or not def or not def.fruits or not def.picks or tile.crop ~= crop or tile.x ~= fruit.x or tile.z ~= fruit.z or (tile.left or 1) >= def.picks then
		return false
	end
	local all, here = Bridge.Fruits(tile), nil
	for _, f in ipairs(all) do
		if f.slot == fruit.slot then
			here = f
		end
	end
	if here and now >= here.readyAt then
		return false
	end
	if not here then
		here = {}
		tile.more = tile.more or {}
		table.insert(tile.more, here)
	end
	here.slot, here.size, here.mutation = fruit.slot, fruit.size, fruit.mutation
	here.plantedAt, here.readyAt = math.min(fruit.plantedAt, now - 1), math.min(fruit.readyAt, now)
	here.nightRoll, here.weatherRoll, here.moonRoll, here.retried = nil, nil, nil, true
	tile.left = (tile.left or 1) + 1
	settle(tile)
	return true
end

-- Growth state of a saved tile at server time `now`.
function Crops.StateOf(tile: Bridge.Tile, now: number): (string, number)
	local total = math.max(1, tile.readyAt - tile.plantedAt)
	local progress = math.clamp((now - tile.plantedAt) / total, 0, 1)
	if now >= tile.readyAt then
		return "Mature", 1
	end
	local stage = "Seed"
	for _, s in ipairs(Config.GrowthStages) do
		if progress >= s.from and s.name ~= "Mature" then
			stage = s.name
		end
	end
	return stage, progress
end

-- Where plant number `index` stands on its farm: its own place, or the usual one.
function Crops.PlaceOf(index: number, tile: Bridge.Tile): (number, number)
	if tile.x and tile.z then
		return tile.x, tile.z
	end
	return FarmLand.Spot(index)
end

-- The places of all plants of this farm.
local function placesOf(profile: Bridge.Profile): { FarmLand.Place }
	local out = {}
	for key, tile in pairs(profile.farming.tiles) do
		local x, z = Crops.PlaceOf(tonumber(key) or 1, tile)
		table.insert(out, { x = x, z = z })
	end
	return out
end

-- Free soil for a plant that comes back (a stolen crop): its own place, else the nearest one.
function Crops.RoomFor(owner: Player, index: number, x: number?, z: number?): (number?, number?)
	local profile = Bridge.Get(owner)
	if not profile then
		return nil, nil
	end
	local sx, sz = FarmLand.Spot(index)
	return FarmLand.Nearest(x or sx, z or sz, FarmLand.startBeds + profile.farming.expansionTier, placesOf(profile), 60)
end

-- Draws one saved plant (or takes it away) on the owner's farm.
local function render(plotId: number, index: number, tile: Bridge.Tile?, now: number)
	local part = FarmPlots.GetTile(plotId, index)
	if not tile then
		if part then
			FarmPlots.ClearTile(part)
		end
		return
	end
	local x, z = Crops.PlaceOf(index, tile)
	if part and (part:GetAttribute("X") ~= x or part:GetAttribute("Z") ~= z) then
		FarmPlots.ClearTile(part) -- another plant with the same number
		part = nil
	end
	part = part or FarmPlots.MakeTile(plotId, index, x, z)
	if not part then
		return
	end
	local crop = Config.GetCrop(tile.crop) :: Config.CropDef
	local stage = Crops.StateOf(tile, now)
	local fruits: string? = nil
	local star: any = tile -- the ripe crop or fruit that is worth a light in the sky
	if crop.fruits then
		-- "place,from,to,size,look;..." for every fruit; size and look only of the ripe ones
		local words = {}
		local all = Bridge.Fruits(tile)
		table.sort(all, function(a, b)
			return a.slot < b.slot
		end)
		for _, f in ipairs(all) do
			local ripe = now >= f.readyAt
			table.insert(words, string.format("%d,%d,%d,%s,%s", f.slot, f.plantedAt, f.readyAt, if ripe then f.size else "", if ripe and f.mutation ~= "None" then f.mutation else ""))
			if ripe and (Config.Reveal.lightpillarSizes[f.size] or Config.Reveal.lightpillarMutations[f.mutation]) then
				star = f
			end
		end
		fruits = table.concat(words, ";")
	end
	local mutation = Config.GetMutation(star.mutation)
	-- Reveals (Stage 9A): size and mutation are only made public when the crop is ripe, so clients
	-- can burst it open then; a Colossal or Rainbow crop raises a Lightpillar for everyone.
	local mature = stage == "Mature"
	FarmPlots.ShowCrop(part, {
		crop = tile.crop,
		plantedAt = tile.plantedAt,
		readyAt = tile.readyAt,
		stage = stage,
		size = if mature then tile.size else nil,
		mutation = if mature and tile.mutation ~= "None" then tile.mutation else nil,
		fav = tile.fav,
		fruits = fruits,
		born = tile.born,
		grown = tile.adultAt,
		left = tile.left,
	})
	local pillar = mature and (Config.Reveal.lightpillarSizes[star.size] or Config.Reveal.lightpillarMutations[star.mutation])
	local light = part:FindFirstChild("Lightpillar")
	if light and not pillar then
		light:Destroy() -- that fruit was picked, the plant stays
		part:SetAttribute("PillarAnnounced", nil)
	elseif pillar and not light then
		FarmPlots.ShowLightpillar(part, mutation and mutation.tint or crop.matureColor)
		local owner = FarmPlots.OwnerOf(plotId)
		if owner and not part:GetAttribute("PillarAnnounced") then
			part:SetAttribute("PillarAnnounced", true)
			local what = (star.size ~= "Normal" and (star.size .. " ") or "") .. (star.mutation ~= "None" and (star.mutation .. " ") or "") .. crop.displayName
			Net.Announce(string.format("%s grew a %s! Look for the light.", owner.DisplayName, what))
		end
	end
end

-- Redraws a player's whole farm (on join, rejoin and every tick).
-- Counts for the player's own HUD: crops growing, crops ready, empty unlocked tiles, and
-- seconds until the next crop is ready (nil when nothing is growing).
function Crops.FarmSummary(player: Player): { planted: number, ready: number, free: number, unlocked: number, nextReadyIn: number? }
	local out = { planted = 0, ready = 0, free = 0, unlocked = 0, nextReadyIn = nil :: number? }
	local profile = Bridge.Get(player)
	if not profile then
		return out
	end
	local now = Clock.Now()
	for index, spot in ipairs(Config.TileLayout) do
		if spot.tier <= profile.farming.expansionTier then
			out.unlocked += 1
			local tile = profile.farming.tiles[tostring(index)]
			if not tile then
				out.free += 1
			elseif now >= tile.readyAt then
				out.ready += 1
			else
				out.planted += 1
				local left = tile.readyAt - now
				if not out.nextReadyIn or left < out.nextReadyIn then
					out.nextReadyIn = left
				end
			end
		end
	end
	return out
end

function Crops.RenderFarm(player: Player)
	local plotId = FarmPlots.PlotOf(player)
	local profile = Bridge.Get(player)
	if not plotId or not profile then
		return
	end
	local now = Clock.Now()
	for index = 1, #Config.TileLayout do
		render(plotId, index, profile.farming.tiles[tostring(index)], now)
	end
end

-- Offline growth cap: crops grow while the owner is away, but at most
-- Config.OfflineGrowthCapSeconds of offline time counts. Called once when data loads.
function Crops.ApplyOfflineCap(player: Player)
	local profile = Bridge.GetWritable(player)
	if not profile then
		return
	end
	local farming = profile.farming
	local now = Clock.Now()
	if farming.lastSeenAt <= 0 or now <= farming.lastSeenAt then
		return -- first visit, or the server clock went backwards: change nothing
	end
	local offline = now - farming.lastSeenAt
	local excess = offline - Config.OfflineGrowthCapSeconds
	if excess <= 0 then
		return
	end
	local changed = false
	for _, tile in pairs(farming.tiles) do
		if tile.adultAt and tile.adultAt > farming.lastSeenAt then
			tile.adultAt += excess
			tile.born = (tile.born or tile.plantedAt) + excess
		end
		for _, f in ipairs(Bridge.Fruits(tile)) do
			if f.readyAt > farming.lastSeenAt then -- was still growing when they left
				f.readyAt += excess
				f.plantedAt += excess
				changed = true
			end
		end
		settle(tile)
	end
	if changed then
		Bridge.MarkDirty(player)
	end
end

local function tileIndexOk(i: any): boolean
	return type(i) == "number" and i == math.floor(i) and i >= 1 and i <= #Config.TileLayout
end

local function tierOfTile(index: number): number
	return Config.TileLayout[index].tier
end

-- A free number for one more plant, or nil when every number of the owner's land is used.
function Crops.FreeIndex(owner: Player): number?
	local profile = Bridge.Get(owner)
	if profile then
		for index, spot in ipairs(Config.TileLayout) do
			if spot.tier <= profile.farming.expansionTier and not profile.farming.tiles[tostring(index)] then
				return index
			end
		end
	end
	return nil
end

-- Free planting (D-130): the seed goes in at this farm place. x and z come from a client: anything.
function Crops.PlantAt(player: Player, plotId: any, x: any, z: any, cropId: any): Result
	local owner = type(plotId) == "number" and FarmPlots.OwnerOf(plotId) or nil
	if not owner or type(x) ~= "number" or type(z) ~= "number" or x ~= x or z ~= z or math.abs(x) > 1000 or math.abs(z) > 1000 then
		return fail("bad_request", "That can't be planted.")
	end
	if owner ~= player and not FarmRoles.Can(owner, player, "plant") then
		return fail("not_owner", "This isn't your farm.")
	end
	local index = Crops.FreeIndex(owner)
	if not index then
		return fail("full", "Your land is full. Pull crops or open a new field!")
	end
	-- a tenth of a stud is close enough, and keeps the save small
	return Crops.TryPlant(player, plotId, index, cropId, nil, { x = math.round(x * 10) / 10, z = math.round(z * 10) / 10 })
end

-- `place`: where on the farm. Without it the plant goes to the usual place of its number, or beside it.
function Crops.TryPlant(player: Player, plotId: any, tileIndex: any, cropId: any, auto: Auto?, place: FarmLand.Place?): Result
	if type(plotId) ~= "number" or not tileIndexOk(tileIndex) or type(cropId) ~= "string" then
		return fail("bad_request", "That can't be planted.")
	end
	local crop = Config.GetCrop(cropId)
	if not crop then
		return fail("bad_crop", "Unknown crop.")
	end
	if not auto and not Net.Allow(player, "plant") then
		return fail("rate_limited", "Slow down a little.")
	end
	-- Stage 11: a Helper or Manager may plant on the owner's farm, with the owner's seeds.
	local actor = player
	local owner = FarmPlots.OwnerOf(plotId)
	if not owner or (owner ~= actor and (auto ~= nil or not FarmRoles.Can(owner, actor, "plant"))) then
		return fail("not_owner", "This isn't your farm.")
	end
	player = owner -- from here on, the farm's owner (their seeds, pets and boosts)
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your farm data isn't loaded, so planting is paused. Try rejoining.")
	end
	if tierOfTile(tileIndex) > profile.farming.expansionTier then
		return fail("locked", "That land isn't yours yet. Open the field first.")
	end
	local key = tostring(tileIndex)
	if profile.farming.tiles[key] then
		return fail("occupied", "This soil already has a crop.")
	end
	local beds, taken = FarmLand.startBeds + profile.farming.expansionTier, placesOf(profile)
	local x: number?, z: number? = nil, nil
	if place then
		if not FarmLand.BedAt(place.x, place.z, beds) then
			return fail("not_soil", "Plant on the soil of a field you own.")
		end
		if FarmLand.Free(place.x, place.z, beds, taken) then
			x, z = place.x, place.z
		else
			x, z = FarmLand.Nearest(place.x, place.z, beds, taken, 3) -- a plant went in beside it just before
		end
		if not x then
			return fail("no_room", "Too close to another plant.")
		end
	else
		local sx, sz = FarmLand.Spot(tileIndex)
		x, z = FarmLand.Nearest(sx, sz, beds, taken, 60)
	end
	local at = if x and z then FarmLand.World(FarmPlots.GetLot(plotId), x, z) else nil
	if not at or not x or not z then
		return fail("no_tile", "There is no free soil.")
	end
	if not auto and not Net.IsNear(actor, at.Position, PLANT_DISTANCE) then
		return fail("too_far", "Move closer to the soil.")
	end
	local have = profile.farming.seeds[crop.id] or 0
	if have < 1 then
		return fail("no_seeds", string.format("You have no %s seeds. Buy more at the Seed Shop on the plaza.", crop.displayName))
	end

	-- apply (no yields above, so this cannot interleave with another request)
	local now = Clock.Now()
	local effects = WorkerEffects.For(player, crop.id) -- decided now and saved with the crop
	local growSeconds = growFor(player, crop, effects)
	local override = Crops.PlantSecondsOverride and Crops.PlantSecondsOverride(player)
	if override then
		growSeconds = math.min(growSeconds, override)
	end
	if auto and auto.growth and auto.growth > 0 then
		growSeconds = math.max(1, math.floor(growSeconds / (1 + auto.growth))) -- the Harvester's own power
	end
	-- Level 15 powers (Stage 10). The once-a-day growth powers are kept for plantings made
	-- by hand: a Harvester's replanting never uses them up.
	local perks = WorkerEffects.Perks(player)
	local perkNote = ""
	if not auto then
		if perks.growth2 and Social.UsePerk(player, "growth2") then
			growSeconds = 0
			perkNote = " Your pet made it ripen at once!"
		elseif perks.growth3 and not plantedThisSession[player] and Social.UsePerk(player, "growth3") then
			growSeconds = math.max(1, growSeconds // 2)
			perkNote = " Your pet doubled its growth speed!"
		end
		plantedThisSession[player] = true
	end
	local mutation = rollMutation(effects.mutation)
	if not auto and perks.mutation3 and mutation == "None" and Social.UsePerk(player, "mutation3") then
		mutation = pickMutation()
	end
	profile.farming.seeds[crop.id] = have - 1
	local tile: any = {
		crop = crop.id,
		plantedAt = now,
		readyAt = now + growSeconds,
		size = rollSize(effects.size, perks),
		mutation = mutation,
		fav = WorkerEffects.Loves(player, crop.id) or nil,
		x = math.round(x * 10) / 10,
		z = math.round(z * 10) / 10,
	}
	if crop.fruits then -- a plant that stays: its fruits turn ripe one after the other
		tile.slot, tile.left, tile.born, tile.adultAt, tile.more = 1, crop.picks, now, now + growSeconds, {}
		for slot = 2, crop.fruits do
			local seconds = math.floor(growSeconds * (1 + 0.15 * (slot - 1)))
			table.insert(tile.more, { slot = slot, plantedAt = now, readyAt = now + seconds, size = rollSize(effects.size, perks), mutation = rollMutation(effects.mutation) })
		end
	end
	profile.farming.tiles[key] = tile
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	render(plotId, tileIndex, profile.farming.tiles[key], now)
	if not auto or Config.Harvester.givesXp then
		Progression.AddXp(actor, Config.Xp.plant, "plant")
		Social.Task(actor, "plant", 1)
	end
	FarmRoles.Note(owner, actor, "planted")
	Analytics.Count(owner, "CropsPlanted", "Crop - " .. crop.id) -- Stage 24B: crop loop, sent in batches
	return {
		ok = true,
		code = "planted",
		message = string.format("Planted %s. Ready in %d:%02d. Seeds left: %d%s", crop.displayName, growSeconds // 60, growSeconds % 60, have - 1, perkNote),
	}
end

-- Night and weather (Stage 9B, A5.2-4). Called every tick for ONLINE players only, so crops
-- of offline owners never get these effects. Changes only chances and speed, never harm.
local rainCarry: { [Player]: number } = {}
local NIGHT_WAIT_LEAD = 5 -- seconds before ripening that a night-only crop is checked (ticks are 1 s)

function Crops.ApplyWorld(player: Player, world: World.State, dt: number)
	local profile = Bridge.GetWritable(player)
	if not profile then
		return
	end
	local now = Clock.Now()
	local weather = world.weather
	local rainSeconds = 0
	if weather and weather.growthSpeed then
		local carry = (rainCarry[player] or 0) + math.clamp(dt, 0, 5) * (weather.growthSpeed - 1)
		rainSeconds = math.floor(carry)
		rainCarry[player] = carry - rainSeconds
	end
	local perks = WorkerEffects.Perks(player)
	local speed = (weather and weather.growthSpeed or 1) + ((world.night and perks.growth1) and 0.10 or 0)
	if speed > 1 and not (weather and weather.growthSpeed) then
		-- night growth power without rain: same carry as rain
		local carry = (rainCarry[player] or 0) + math.clamp(dt, 0, 5) * (speed - 1)
		rainSeconds = math.floor(carry)
		rainCarry[player] = carry - rainSeconds
	elseif weather and weather.growthSpeed and speed > weather.growthSpeed then
		local carry = (rainCarry[player] or 0) + math.clamp(dt, 0, 5) * 0.10
		local extra = math.floor(carry)
		rainCarry[player] = carry - extra
		rainSeconds += extra
	end
	local nightChance = Config.World.nightMutationChance + (perks.mutation2 and 0.01 or 0)
	local weatherMult = perks.mutation1 and 1.25 or 1
	local changed = false
	local function grow(tile: any, f: any) -- one crop, or one fruit of a plant that stays
		if rainSeconds > 0 then
			f.readyAt = math.max(now, f.readyAt - rainSeconds)
			changed = true
		end
		-- Stage 22: Voidbloom ripens only at night. One due by day waits for the dark.
		local def = Config.Crops[tile.crop]
		if def and def.nightOnly and not world.night and f.readyAt - now <= NIGHT_WAIT_LEAD and world.phaseEnds > f.readyAt then
			f.readyAt = world.phaseEnds
			changed = true
		end
		local bonus = 1 + WorkerEffects.For(player, tile.crop).mutation
		if world.night and f.nightRoll ~= world.nightIndex then
			f.nightRoll = world.nightIndex
			changed = true
			if f.mutation == "None" and rng:NextNumber() < nightChance * bonus then
				f.mutation = pickMutation()
			end
		end
		-- Stage 24B (D-114): the Harvest Moon gives each growing crop one bigger roll, and half
		-- of the hits are the Moonlit look, found only then. It only adds chances.
		if world.moon and f.moonRoll ~= world.moonIndex then
			f.moonRoll = world.moonIndex
			changed = true
			local H = Config.HarvestMoon
			if f.mutation == "None" and rng:NextNumber() < H.mutationChance * bonus then
				f.mutation = if rng:NextNumber() < H.moonlitShare then H.mutation else pickMutation()
			end
		end
		if weather and weather.mutation and f.weatherRoll ~= world.weatherIndex then
			f.weatherRoll = world.weatherIndex
			changed = true
			local m = Config.GetMutation(weather.mutation)
			if m and f.mutation == "None" and rng:NextNumber() < m.chance * (weather.mult or 1) * weatherMult * bonus then
				f.mutation = m.id
			end
		end
	end
	for _, tile in pairs(profile.farming.tiles) do
		if tile.adultAt and rainSeconds > 0 and now < tile.adultAt then
			tile.adultAt = math.max(now, tile.adultAt - rainSeconds)
		end
		if now < tile.readyAt then
			grow(tile, tile)
		end
		for _, f in ipairs(tile.more or {}) do
			if now < f.readyAt then
				grow(tile, f)
			end
		end
		settle(tile)
	end
	if changed then
		Bridge.MarkDirty(player)
	end
end

function Crops.Forget(player: Player)
	rainCarry[player] = nil
	plantedThisSession[player] = nil
end

-- Is this tile's crop Giant or larger (a tug of several pulls)? Pure read, no checks.
function Crops.IsTug(plotId: number, tileIndex: number): boolean
	local owner = FarmPlots.OwnerOf(plotId)
	local profile = owner and Bridge.Get(owner)
	local tile = profile and profile.farming.tiles[tostring(tileIndex)]
	return tile ~= nil and tile.more == nil and (tile.size == "Giant" or tile.size == "Colossal")
end

-- The best crop pulled on this server today stands on the plaza with its farmer's name (D-129).
local best = 0
function Crops.Record(player: Player, crop: string, size: string, mutation: string)
	local value = Config.UnitValue(crop, size, mutation)
	if value <= best then
		return
	end
	best = value
	local map = workspace:FindFirstChild("NightgardenMap")
	local stand = map and map:FindFirstChild("Art") and (map :: any).Art:FindFirstChild("Centre")
	if stand then
		stand:SetAttribute("Size", size)
		stand:SetAttribute("Mutation", if mutation ~= "None" then mutation else nil)
		stand:SetAttribute("Who", player.DisplayName)
		stand:SetAttribute("Crop", crop)
		stand:SetAttribute("Record", value) -- last: screens draw it when this one changes
	end
end

-- opts.bonus: extra share of the harvest's value paid in Coins at once (Perfect Pull).
-- opts.skipNear: the last pull of a group tug may come from a helper, so the owner may be away.
-- opts.auto: the owner's Harvester pet is pulling (Stage 16): never a bonus, see Auto above.
function Crops.TryHarvest(player: Player, plotId: any, tileIndex: any, opts: { bonus: number?, skipNear: boolean?, auto: Auto? }?): Result
	if type(plotId) ~= "number" or not tileIndexOk(tileIndex) then
		return fail("bad_request", "That can't be harvested.")
	end
	local auto = opts and opts.auto
	if not auto and not Net.Allow(player, "harvest") then
		return fail("rate_limited", "Slow down a little.")
	end
	if FarmPlots.OwnerOf(plotId) ~= player then
		return fail("not_owner", "This isn't your farm.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your farm data isn't loaded, so harvesting is paused.")
	end
	local part = FarmPlots.GetTile(plotId, tileIndex)
	if not part then
		return fail("no_tile", "That soil doesn't exist.")
	end
	if not (opts and opts.skipNear) and not auto and not Net.IsNear(player, part.Position, MAX_DISTANCE) then
		return fail("too_far", "Move closer to the crop.")
	end
	local key = tostring(tileIndex)
	local tile = profile.farming.tiles[key]
	if not tile then
		return fail("empty", "There's nothing growing here.")
	end
	local now = Clock.Now()
	if now < tile.readyAt then
		return fail("not_ready_crop", "This crop isn't ready yet.")
	end
	local crop = Config.GetCrop(tile.crop) :: Config.CropDef
	local quantity = crop.harvestQuantity
	local last = not crop.fruits or (tile.left or 1) <= 1 -- the plant goes with this pick
	if Progression.IsBoostActive(player) then
		local more = quantity * Config.WelcomeBoost.harvestQuantity
		quantity = math.floor(more)
		if crop.fruits and rng:NextNumber() < more - quantity then
			quantity += 1 -- one fruit and a half: every second fruit counts double
		end
	end
	local perks = WorkerEffects.Perks(player)
	-- a fruit is half of what a whole crop gives, so its extra is half as likely
	local bonusCrop = rng:NextNumber() < (WorkerEffects.For(player, crop.id).yield + (perks.yield1 and 0.05 or 0)) * (if crop.fruits then 0.5 else 1)
	-- Lagoon Koi: the extra crop is Large when the harvested one is smaller than that
	local extraSize: string? = nil
	if bonusCrop then
		if (tile.size == "Small" or tile.size == "Normal") and Config.GetSize("Large") and WorkerEffects.BigExtra(player) then
			extraSize = "Large"
			Net.ShowPower("LagoonKoi", part.Position)
		else
			quantity += 1
		end
	end
	local pullBonus = if auto then 0 else (opts and opts.bonus or 0) -- a Harvester never gets a Perfect Pull
	if perks.yield3 and pullBonus > 0 and rng:NextNumber() < 0.10 then
		quantity += 1 -- a Perfect Pull found one more
	end
	local seedBack = last and ((perks.yield2 and rng:NextNumber() < 0.10) or (auto ~= nil and auto.seedBack ~= nil and rng:NextNumber() < auto.seedBack))
	if auto and auto.golden and tile.mutation == "None" and rng:NextNumber() < auto.golden then
		tile.mutation = "Golden" -- the Harvester's own power; the tile is removed in the next step
	end

	-- apply: remove the crop first, then add it to the inventory (no yields in between)
	tile = Crops.TakeFruit(player, key, now)
	Economy.AddCrop(player, tile.crop, tile.size, tile.mutation, quantity)
	if extraSize then
		Economy.AddCrop(player, tile.crop, extraSize, tile.mutation, 1)
	end
	if seedBack then
		profile.farming.seeds[tile.crop] = math.min((profile.farming.seeds[tile.crop] or 0) + 1, Config.MaxSeeds)
	end
	local bonus = math.clamp(pullBonus, 0, Config.Pull.maxBonus)
	local bonusCoins = math.floor(Config.UnitValue(tile.crop, tile.size, tile.mutation) * quantity * bonus)
	if bonusCoins > 0 then
		profile.economy.coins = math.min(profile.economy.coins + bonusCoins, Config.MaxCoins)
	end
	Bridge.MarkDirty(player)
	render(plotId, tileIndex, profile.farming.tiles[key], now)
	if not auto or Config.Harvester.givesXp then
		local xp = Config.HarvestXp(tile.crop) + (tile.mutation ~= "None" and Config.Xp.mutationBonus or 0)
		Progression.AddXp(player, if crop.fruits then math.max(1, xp // 2) else xp, "harvest")
		Social.Task(player, "harvest", 1)
	end
	Analytics.Count(player, "CropsHarvested", "Crop - " .. tile.crop) -- Stage 24B: crop loop, sent in batches
	Crops.Record(player, tile.crop, tile.size, tile.mutation)
	if not auto then
		Badges.Give(player, "FirstHarvest")
	end

	-- short, it floats over the farm: "+3 Small Frozen Emberroot"
	local desc = (if tile.size ~= "Normal" then tile.size .. " " else "") .. (if tile.mutation ~= "None" then tile.mutation .. " " else "") .. crop.displayName
	return {
		ok = true,
		code = "harvested",
		message = string.format("+%d %s%s%s%s", quantity, desc, if extraSize then " and 1 " .. extraSize else "", if seedBack then " and a seed!" else "", if crop.fruits and last then " (last one!)" else ""),
		bonusCoins = bonusCoins,
		crop = tile.crop,
		size = tile.size,
		mutation = tile.mutation,
		quantity = quantity,
	}
end

-- D-152, the shovel: takes one of your own plants out of the soil. Nothing comes back. Never while there
-- is something ripe on it, so nobody digs up a prize by mistake.
function Crops.DigUp(player: Player, plotId: any, tileIndex: any): Result
	if type(plotId) ~= "number" or not tileIndexOk(tileIndex) then
		return fail("bad_request", "There is no plant.")
	end
	if not Net.Allow(player, "dig") then
		return fail("rate_limited", "Slow down a little.")
	end
	if FarmPlots.OwnerOf(plotId) ~= player then
		return fail("not_owner", "This isn't your farm.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your farm data isn't loaded.")
	end
	local part, key = FarmPlots.GetTile(plotId, tileIndex), tostring(tileIndex)
	local tile = profile.farming.tiles[key]
	if not part or not tile then
		return fail("empty", "There is no plant.")
	end
	if not Net.IsNear(player, part.Position, MAX_DISTANCE) then
		return fail("too_far", "Move closer to the plant.")
	end
	if Clock.Now() >= tile.readyAt then
		return fail("ripe", "Take the ripe crop first!")
	end
	profile.farming.tiles[key] = nil
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	render(plotId, tileIndex, nil, Clock.Now())
	return { ok = true, code = "dug", message = "Dug up the " .. (Config.GetCrop(tile.crop) :: Config.CropDef).displayName .. "." }
end

return Crops
