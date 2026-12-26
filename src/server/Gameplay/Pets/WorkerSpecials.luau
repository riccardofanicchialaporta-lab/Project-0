--!strict
-- What the Legendary and Mythic Workers do besides their power (PET_CATALOGUE.md section 2, Config.WorkerSpecials).
-- Once a second for online owners, from saved data only. When a power was last used is saved with the farm, so
-- putting the pet away, rejoining or another server never makes it ready sooner.
--   Aurora Reindeer  in Glow Time, every 15 minutes: one growing Glassmelon is ripe at once
--   Ashborn Phoenix  every 10 minutes: one growing Wyrmvine is ripe at once
--   Moonmother Moth  once each Glow Time: one Voidbloom is sure to mutate
--   Glowcap Opossum  a Voidbloom that ripens without a mutation gets one second try
--   Prism Unicorn    mutated Voidbloom shines in seven colours (its double sale bonus: Economy)
--   Lagoon Koi       its extra crop is Large or bigger (Crops.TryHarvest)
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Clock = require(Gameplay.Data.Clock)
local Net = require(Gameplay.Net)
local Crops = require(Gameplay.Farming.Crops)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local World = require(Gameplay.Farming.World)
local WorkerEffects = require(script.Parent.WorkerEffects)

local WorkerSpecials = {}

local LEAST = 10 -- seconds: a crop that is ripe sooner than this is not worth the power

-- The growing plant of this crop that would take longest.
-- (On a plant that stays: the fruit that would take longest.)
local function longest(profile: Bridge.Profile, crop: string, now: number): (number?, any)
	local index: number?, best: any = nil, nil
	for key, tile in pairs(profile.farming.tiles) do
		if tile.crop == crop then
			for _, f in ipairs(Bridge.Fruits(tile)) do
				if f.readyAt - now > LEAST and (not best or f.readyAt > best.readyAt) then
					index, best = tonumber(key), f
				end
			end
		end
	end
	return index, best
end

local function show(player: Player, plotId: number, index: number, id: string, text: string)
	local part = FarmPlots.GetTile(plotId, index)
	if part then
		Net.ShowPower(id, part.Position)
	end
	Net.Tell(player, text, "success")
end

function WorkerSpecials.Step(player: Player, world: World.State)
	local out = WorkerEffects.Out(player)
	local plotId = FarmPlots.PlotOf(player)
	local profile = if plotId then Bridge.GetWritable(player) else nil
	if not profile or not plotId then
		return
	end
	local now = Clock.Now()
	local used = profile.farming.specials
	local changed = false
	for id, def in pairs(Config.WorkerSpecials) do
		if not out[id] then
			continue
		end
		local pet = Config.GetPet(id) :: Config.PetDef
		local crop = pet.crop
		if def.seconds and (not def.glow or world.night) and now - (used[id] or 0) >= def.seconds then
			local index, tile = longest(profile, crop, now)
			if index and tile then
				used[id] = now
				tile.readyAt = now
				tile.plantedAt = math.min(tile.plantedAt, now)
				local plant = profile.farming.tiles[tostring(index)]
				if plant.adultAt then
					plant.adultAt = math.min(plant.adultAt, now)
				end
				Crops.Settle(plant)
				changed = true
				show(player, plotId, index, id, string.format("%s ripened your %s at once!", pet.name, crop))
			end
		elseif id == "MoonmotherMoth" and world.night and used[id] ~= world.nightIndex then
			-- a growing one if there is one: its look stays a surprise until it is ripe
			local pickKey: string?, pick: Bridge.Tile? = nil, nil
			for key, tile in pairs(profile.farming.tiles) do
				if tile.crop == crop and tile.mutation == "None" and (not pick or tile.readyAt > pick.readyAt) then
					pickKey, pick = key, tile
				end
			end
			if pickKey and pick then
				used[id] = world.nightIndex
				pick.mutation = Crops.PickMutation()
				changed = true
				show(player, plotId, tonumber(pickKey) :: number, id, "Moonmother Moth landed: this Voidbloom is special!")
			end
		elseif id == "GlowcapOpossum" then
			for key, tile in pairs(profile.farming.tiles) do
				for _, f in ipairs(if tile.crop == crop then Bridge.Fruits(tile) else {}) do
					if now >= f.readyAt and f.mutation == "None" and not f.retried then
						f.retried = true
						changed = true
						f.mutation = Crops.RollMutation(WorkerEffects.For(player, crop).mutation)
						if f.mutation ~= "None" then
							show(player, plotId, tonumber(key) :: number, id, "Glowcap Opossum's second try worked: " .. f.mutation .. "!")
						end
					end
				end
			end
		end
	end
	-- the unicorn's colours: an attribute that every screen can see
	local prism = out.PrismUnicorn == true
	for key, tile in pairs(profile.farming.tiles) do
		if tile.crop == "Voidbloom" then
			local part = FarmPlots.GetTile(plotId, tonumber(key) :: number)
			local shines = if prism and tile.mutation ~= "None" and now >= tile.readyAt then true else nil
			if part and part:GetAttribute("Prism") ~= shines then
				part:SetAttribute("Prism", shines)
			end
		end
	end
	if changed then
		Bridge.MarkDirty(player)
		Net.MarkStateDirty(player)
	end
end

return WorkerSpecials
