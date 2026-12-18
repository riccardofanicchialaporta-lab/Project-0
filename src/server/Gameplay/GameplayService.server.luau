--!strict
-- Entry point for the gameplay stages (2–9). Wires players, prompts, remotes and the
-- 1-second tick together. Game rules live in the modules; this script only routes.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")

local Gameplay = script.Parent
local Config = require(ReplicatedStorage.Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Clock = require(Gameplay.Data.Clock)
local Net = require(Gameplay.Net)
local Movement = require(Gameplay.Movement)
local Progression = require(Gameplay.Progression.Progression)
local Economy = require(Gameplay.Economy.Economy)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local Crops = require(Gameplay.Farming.Crops)
local Expansion = require(Gameplay.Farming.Expansion)
local Pets = require(Gameplay.Pets.Pets)
local WorkerEffects = require(Gameplay.Pets.WorkerEffects)
local ProfileStore = require(Gameplay.Data.ProfileStore)
local Pull = require(Gameplay.Farming.Pull)
local World = require(Gameplay.Farming.World)
local Tutorial = require(Gameplay.Tutorial.FirstSession)
local Log = require(Gameplay.Log)

local SERVICE_PROMPT_RANGE = 12

FarmPlots.BuildAllTiles()
Movement.Start()

------------------------------------------------------------------------------------------
-- Service prompts at the Seed Shop, the two Selling Market counters and the Farm
-- Expansion stall. They sit on the stalls' reserved service pads from the Stage 1 map.
------------------------------------------------------------------------------------------
local function servicePad(stallName: string): BasePart?
	local map = workspace:WaitForChild("NightgardenMap")
	for _, model in ipairs({ map:FindFirstChild("ServiceRow"), map:FindFirstChild("MarketSquare") }) do
		local stall = model and model:FindFirstChild(stallName)
		local pad = stall and stall:FindFirstChild("ServicePoint_Reserved")
		if pad and pad:IsA("BasePart") then
			return pad
		end
	end
	warn("[Gameplay] Stall not found: " .. stallName)
	return nil
end

local function servicePrompt(pad: BasePart, name: string, action: string, object: string, kind: string, extra: { [string]: any }?)
	local old = pad:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = 0.2
	p.MaxActivationDistance = SERVICE_PROMPT_RANGE
	p.RequiresLineOfSight = false
	p:SetAttribute("GameplayService", kind)
	if extra then
		for k, v in pairs(extra) do
			p:SetAttribute(k, v)
		end
	end
	p.Parent = pad
	return p
end

do
	-- Stage 9B: one prompt opens the Seed Shop panel (four crops with changing stock); the
	-- panel sends Net.BuySeeds, which is checked here and in Economy.BuySeeds.
	local seedPad = servicePad("SeedShop")
	if seedPad then
		servicePrompt(seedPad, "OpenShop", "Open Seed Shop", "Seed Shop", "OpenShop")
	end
	for _, name in ipairs({ "SellingMarket_West", "SellingMarket_East" }) do
		local pad = servicePad(name)
		if pad then
			servicePrompt(pad, "SellAll", "Sell all crops", "Selling Market (keeps favourites)", "SellAll")
		end
	end
	local upgradePad = servicePad("FarmUpgrade")
	if upgradePad then
		servicePrompt(upgradePad, "ExpandFarm", "Expand Crop Farm", "Farm Expansion", "ExpandFarm")
	end
	-- Stage 8: the egg is bought and hatched at the Egg / Pet Shop; its odds are shown on a
	-- board above the counter before anyone buys (GDD 9.7: show reward odds clearly).
	local eggPad = servicePad("EggPetShop")
	local egg = Config.Eggs[Config.FirstEgg]
	if eggPad and egg then
		servicePrompt(eggPad, "HatchEgg", string.format("Buy & hatch (%d Coins)", egg.price), egg.name, "HatchEgg", { Egg = egg.id })
		local old = eggPad:FindFirstChild("EggOdds")
		if old then
			old:Destroy()
		end
		local lines = { egg.name .. " — odds" }
		for _, o in ipairs(Config.EggPercents(egg)) do
			local def = Config.GetPet(o.pet) :: Config.PetDef
			table.insert(lines, string.format("%s (%s): %.0f%%", def.name, def.rarity, o.percent))
		end
		local bb = Instance.new("BillboardGui")
		bb.Name = "EggOdds"
		bb.Size = UDim2.fromScale(16, 9)
		bb.StudsOffset = Vector3.new(0, 9, 0)
		bb.MaxDistance = 80
		bb.LightInfluence = 0
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundColor3 = Color3.fromRGB(30, 28, 20)
		t.BackgroundTransparency = 0.15
		t.TextColor3 = Color3.new(1, 1, 1)
		t.TextScaled = true
		t.Font = Enum.Font.GothamMedium
		t.Text = table.concat(lines, "\n")
		t.Parent = bb
		bb.Parent = eggPad
	end
	local collectionPad = servicePad("PetCollection")
	if collectionPad then
		servicePrompt(collectionPad, "OpenPets", "Open pet collection", "Pets", "OpenPets")
	end
	-- The plaza's tutorial board: how the farming loop works, in plain steps.
	local map = workspace:FindFirstChild("NightgardenMap")
	local board = map and map:FindFirstChild("Board_WELCOME_TUTORIAL_BOARD", true)
	if board and board:IsA("BasePart") then
		local old = board:FindFirstChild("TutorialText")
		if old then
			old:Destroy()
		end
		for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
			local sg = Instance.new("SurfaceGui")
			sg.Name = "TutorialText"
			sg.Face = face
			sg.LightInfluence = 0
			sg.PixelsPerStud = 40
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundColor3 = Color3.fromRGB(28, 34, 46)
			t.TextColor3 = Color3.new(1, 1, 1)
			t.TextScaled = true
			t.Font = Enum.Font.GothamMedium
			t.TextXAlignment = Enum.TextXAlignment.Left
			t.Text = table.concat({
				"HOW TO FARM",
				"1. Follow the green beam to your Crop Plot.",
				"2. Hold E on soil to plant a seed.",
				"3. When a crop says Ready!, hold E to harvest.",
				"4. Sell crops at the Market Square (north).",
				"5. Buy seeds (west), hatch pets (south).",
				"Level up to expand your farm!",
			}, "\n")
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft, pad.PaddingRight = UDim.new(0.04, 0), UDim.new(0.04, 0)
			pad.PaddingTop, pad.PaddingBottom = UDim.new(0.05, 0), UDim.new(0.05, 0)
			pad.Parent = t
			t.Parent = sg
			sg.Parent = board
		end
	end
end

------------------------------------------------------------------------------------------
-- State pushed to each player's own UI (display only; the server never reads it back).
------------------------------------------------------------------------------------------
local function snapshot(player: Player): { [string]: any }?
	local profile = Bridge.Get(player)
	if not profile then
		return nil
	end
	local p = profile.progression
	local inventory = {}
	for key, s in pairs(profile.economy.inventory) do
		table.insert(inventory, {
			key = key,
			crop = s.crop,
			size = s.size,
			mutation = s.mutation,
			count = s.count,
			favorite = s.favorite,
			unitValue = Config.UnitValue(s.crop, s.size, s.mutation),
		})
	end
	table.sort(inventory, function(a, b)
		return a.unitValue > b.unitValue
	end)
	local nextLevel, nextText = Progression.NextReward(p.level)
	local nextTier = Config.Expansion[profile.farming.expansionTier + 1]
	local farm = Crops.FarmSummary(player)
	return {
		coins = profile.economy.coins,
		seeds = table.clone(profile.farming.seeds),
		inventory = inventory,
		level = p.level,
		xp = p.xp,
		xpToNext = Config.XpToNext(p.level),
		maxLevel = p.level >= Config.MaxLevel,
		nextRewardLevel = nextLevel,
		nextRewardText = nextText,
		boostRemaining = p.welcomeBoost.remaining,
		expansionTier = profile.farming.expansionTier,
		nextExpansion = nextTier and { name = nextTier.name, level = nextTier.level, coins = nextTier.coins, addedTiles = #nextTier.tiles } or nil,
		farm = farm,
		plotId = FarmPlots.PlotOf(player),
		readOnly = Bridge.IsReadOnly(player),
		persistent = Bridge.IsPersistent(),
		pets = Pets.Snapshot(player),
		petSlots = Bridge.PetSlots(profile),
		equippedCount = #profile.pets.equipped,
		maxPets = Config.MaxPets,
		workerEffects = WorkerEffects.Describe(WorkerEffects.For(player)),
		settings = table.clone(profile.settings),
		shop = (function()
			local items, restockAt = Economy.ShopStock(player)
			return { items = items, restockAt = restockAt }
		end)(),
		plantSeed = profile.farming.plantSeed,
		seedToPlant = Economy.SeedToPlant(player),
		tutorial = Tutorial.State(player),
		streak = Pull.StreakOf(player),
	}
end

local function pushState(player: Player)
	local s = snapshot(player)
	if s then
		Net.State:FireClient(player, s)
	end
end

------------------------------------------------------------------------------------------
-- Join / leave
------------------------------------------------------------------------------------------
local joined: { [Player]: boolean } = {}

-- Soft-lock guard: no seeds, nothing planted, no crops to sell and not enough Coins for a
-- seed means the player can never farm again, so give them a few seeds (rate-limited).
local lastRescue: { [Player]: number } = {}
local function rescueIfStuck(player: Player)
	local profile = Bridge.GetWritable(player)
	if not profile or not FarmPlots.PlotOf(player) then
		return
	end
	local cheapest = math.huge
	for _, crop in pairs(Config.Crops) do
		cheapest = math.min(cheapest, crop.seedPrice)
	end
	if profile.economy.coins >= cheapest or next(profile.farming.tiles) ~= nil or next(profile.economy.inventory) ~= nil then
		return
	end
	for _, n in pairs(profile.farming.seeds) do
		if n > 0 then
			return
		end
	end
	local now = os.clock()
	if lastRescue[player] and now - lastRescue[player] < Config.RescueCooldownSeconds then
		return
	end
	lastRescue[player] = now
	for cropId, n in pairs(Config.RescueSeeds) do
		profile.farming.seeds[cropId] = (profile.farming.seeds[cropId] or 0) + n
	end
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Net.Tell(player, "Out of seeds and Coins? Here are a few free seeds to get your farm going again.")
end


local function onPlayerAdded(player: Player)
	local profile, readOnly, isNew = Bridge.Load(player)
	if not player.Parent then
		Bridge.Release(player)
		return
	end
	Progression.OnJoin(player, isNew) -- before the first save, so the boost is saved with the seeds
	if not readOnly then
		if not profile.farming.starterSeedsGranted then
			for cropId, n in pairs(Config.StarterSeeds) do
				profile.farming.seeds[cropId] = (profile.farming.seeds[cropId] or 0) + n
			end
			profile.farming.starterSeedsGranted = true
			Bridge.MarkDirty(player)
			task.spawn(Bridge.Save, player) -- save the one-time grant straight away
		end
		Crops.ApplyOfflineCap(player)
	end

	Pets.Watch(player)

	local plotId = FarmPlots.Assign(player)
	if plotId then
		player:SetAttribute("CropPlotId", plotId)
		FarmPlots.ApplyExpansion(plotId, profile.farming.expansionTier)
		Crops.RenderFarm(player)
	end
	joined[player] = true
	Tutorial.OnJoin(player)
	rescueIfStuck(player)
	pushState(player)
	-- first-time players start on their own farm, facing the ripe crop (A1)
	if Tutorial.IsActive(player) then
		local function place(character: Model)
			character:WaitForChild("HumanoidRootPart", 5)
			task.wait(0.2)
			Tutorial.PlaceOnFarm(player, character)
		end
		if player.Character then
			task.spawn(place, player.Character)
		end
		local conn
		conn = player.CharacterAdded:Connect(function(character)
			if not Tutorial.IsActive(player) then
				conn:Disconnect()
				return
			end
			place(character)
		end)
	end

	local notes = {}
	if plotId and Tutorial.IsActive(player) then
		notes = {} -- the tutorial speaks for itself: no wall of notices on the first visit
	elseif plotId then
		table.insert(notes, string.format("Your farm is Crop Plot %d: follow the green beam to it.", plotId))
		local farm = Crops.FarmSummary(player)
		if farm.ready > 0 then
			table.insert(notes, string.format("%d crop%s grew while you were away and %s ready to harvest!", farm.ready, farm.ready == 1 and "" or "s", farm.ready == 1 and "is" or "are"))
		end
	else
		table.insert(notes, "All farms on this server are taken; you can still explore.")
	end
	if readOnly then
		table.insert(notes, "Your saved data couldn't load, so changes are paused. Try rejoining.")
	elseif not Bridge.IsPersistent() then
		table.insert(notes, "(Test mode: progress is not saved.)")
	end
	if #notes > 0 then
		Net.Tell(player, table.concat(notes, " "))
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(player)
	joined[player] = nil
	FarmPlots.Release(player)
	Expansion.Forget(player)
	Progression.Forget(player)
	Pets.Forget(player)
	Pull.Forget(player)
	Crops.Forget(player)
	Tutorial.Forget(player)
	lastRescue[player] = nil
	Net.Forget(player)
	Bridge.Release(player)
end)

------------------------------------------------------------------------------------------
-- Prompts: everything is re-checked on the server; the prompt only says what was asked.
------------------------------------------------------------------------------------------
local function report(player: Player, result: { ok: boolean, code: string, message: string })
	if result.message ~= "" and result.code ~= "rate_limited" then
		Net.Tell(player, result.message, result.ok and "success" or "info")
	end
	if result.ok then
		rescueIfStuck(player)
	end
	Net.MarkStateDirty(player)
end

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, player: Player)
	if not joined[player] then
		return
	end
	local tile = prompt.Parent
	if tile and tile:IsA("BasePart") and tile:GetAttribute("TileIndex") then
		local plotId, index = tile:GetAttribute("PlotId"), tile:GetAttribute("TileIndex")
		if prompt.Name == "PlantPrompt" then
			local seed = Economy.SeedToPlant(player)
			local r = seed and Crops.TryPlant(player, plotId, index, seed)
				or { ok = false, code = "no_seeds", message = "You have no seeds. Buy some at the Seed Shop (west side of the hub plaza)." }
			report(player, r)
			if r.ok then
				Tutorial.OnPlanted(player)
			end
		end
		-- HarvestPrompt: harvesting is the Perfect Pull (PullStart / PullRelease below).
		-- Holding it all the way to the end fires Triggered, which counts as letting go.
		if prompt.Name == "HarvestPrompt" then
			local r = Pull.Release(player, plotId, index)
			if r then
				report(player, r)
				local owner = FarmPlots.OwnerOf(plotId)
				if r.ok and r.code ~= "tug" and owner then
					Tutorial.OnHarvested(owner)
				end
			end
		end
		return
	end
	local kind = prompt:GetAttribute("GameplayService")
	if kind == nil then
		return
	end
	local pad = prompt.Parent
	if not (pad and pad:IsA("BasePart") and Net.IsNear(player, pad.Position, SERVICE_PROMPT_RANGE + 6)) then
		Net.Tell(player, "Move closer.")
		return
	end
	if kind == "OpenShop" then
		Net.OpenPanel:FireClient(player, "Shop")
	elseif kind == "Trader" then
		report(player, Tutorial.SellToTrader(player, pad.Parent))
	elseif kind == "SellAll" then
		report(player, Economy.SellAll(player))
	elseif kind == "ExpandFarm" then
		report(player, Expansion.RequestOffer(player))
	elseif kind == "HatchEgg" then
		report(player, Pets.Hatch(player, prompt:GetAttribute("Egg")))
	elseif kind == "OpenPets" then
		Net.OpenPanel:FireClient(player, "Pets")
	end
end)

------------------------------------------------------------------------------------------
-- Client -> server remotes (validated in the modules)
------------------------------------------------------------------------------------------
Net.ToggleFavorite.OnServerEvent:Connect(function(player, key)
	if joined[player] then
		local r = Economy.ToggleFavorite(player, key)
		if not r.ok and r.code ~= "rate_limited" then
			Net.Tell(player, r.message)
		end
	end
end)

Net.PetAction.OnServerEvent:Connect(function(player, action, petId)
	if not joined[player] then
		return
	end
	local r
	if action == "equip" then
		r = Pets.Equip(player, petId)
	elseif action == "unequip" then
		r = Pets.Unequip(player, petId)
	elseif action == "lock" then
		r = Pets.ToggleLock(player, petId)
	else
		return
	end
	if r.message ~= "" and r.code ~= "rate_limited" then
		Net.Tell(player, r.message)
	end
end)

-- Perfect Pull: the client only says when the hold started and ended; the server times it.
Net.PullStart.OnServerEvent:Connect(function(player, plotId, tileIndex)
	if joined[player] then
		Pull.Start(player, plotId, tileIndex)
	end
end)

Net.PullRelease.OnServerEvent:Connect(function(player, plotId, tileIndex)
	if not joined[player] then
		return
	end
	local r = Pull.Release(player, plotId, tileIndex)
	if r then
		report(player, r)
		if r.ok and r.code ~= "tug" then
			local owner = type(plotId) == "number" and FarmPlots.OwnerOf(plotId)
			if owner then
				Tutorial.OnHarvested(owner)
			end
		end
	end
end)

Net.TutorialAction.OnServerEvent:Connect(function(player, action)
	if joined[player] and action == "skip" then
		Tutorial.Skip(player)
	end
end)

local SETTINGS = { easyPull = true, lowEffects = true, seenReveal = true }
Net.SetSetting.OnServerEvent:Connect(function(player, name, value)
	if not joined[player] or type(name) ~= "string" then
		return
	end
	local seed = name == "plantSeed" and Config.GetCrop(value)
	if not seed and not (SETTINGS[name] and type(value) == "boolean") then
		return
	end
	if not Net.Allow(player, "setting") then
		return
	end
	local profile = Bridge.GetWritable(player)
	if profile then
		if seed then
			profile.farming.plantSeed = seed.id
		else
			(profile.settings :: any)[name] = value
		end
		Bridge.MarkDirty(player)
		Net.MarkStateDirty(player)
	end
end)

-- Stage 9B: buying from the Seed Shop panel. The player must stand at the shop.
local function nearSeedShop(player: Player): boolean
	local pad = servicePad("SeedShop")
	return pad ~= nil and Net.IsNear(player, pad.Position, SERVICE_PROMPT_RANGE + 12)
end
Net.BuySeeds.OnServerEvent:Connect(function(player, cropId, amount)
	if not joined[player] then
		return
	end
	if not nearSeedShop(player) then
		report(player, { ok = false, code = "too_far", message = "Walk to the Seed Shop to buy seeds." })
		return
	end
	local r = Economy.BuySeeds(player, cropId, amount)
	report(player, r)
	if r.ok then
		Tutorial.OnBought(player)
	end
end)

Net.ExpansionAnswer.OnServerEvent:Connect(function(player, offerId, accept)
	if joined[player] then
		local r = Expansion.Answer(player, offerId, accept)
		if r.code ~= "declined" then
			report(player, r)
		end
	end
end)

------------------------------------------------------------------------------------------
-- Tick: boost countdown, growth visuals, batched state pushes.
------------------------------------------------------------------------------------------
local lastTick = os.clock()
local lastShopWindow = 0
task.spawn(function()
	while true do
		task.wait(1)
		local now = os.clock()
		local dt = now - lastTick
		lastTick = now
		local world = World.Now()
		World.Publish(world)
		local shopWindow = Economy.ShopWindow(Clock.Now())
		local restocked = shopWindow ~= lastShopWindow
		lastShopWindow = shopWindow
		for player in pairs(joined) do
			Progression.TickBoost(player, dt)
			Crops.ApplyWorld(player, world, dt) -- online owners only (A5.4)
			Crops.RenderFarm(player)
			if restocked then
				Net.MarkStateDirty(player) -- new Seed Shop stock
			end
			if Progression.IsBoostActive(player) then
				Net.MarkStateDirty(player) -- keep the boost timer moving on screen
			end
		end
		for _, player in ipairs(Net.TakeDirty()) do
			if joined[player] then
				pushState(player)
			end
		end
	end
end)

------------------------------------------------------------------------------------------
-- Studio-only test hook (never exists in a live server).
------------------------------------------------------------------------------------------
if RunService:IsStudio() then
	local hook = ServerStorage:FindFirstChild("GameplayTestHook") :: BindableFunction?
	if hook then
		hook:Destroy()
	end
	local old = ServerStorage:FindFirstChild("FarmingTestHook")
	if old then
		old:Destroy()
	end
	local h = Instance.new("BindableFunction")
	h.Name = "GameplayTestHook"
	h.OnInvoke = function(action: string, player: Player?, a: any, b: any, c: any): any
		if action == "Persistent" then
			return Bridge.IsPersistent()
		elseif action == "AdvanceClock" then
			Clock.AdvanceForTests(a)
			return Clock.Now()
		elseif action == "Now" then
			return Clock.Now()
		elseif action == "Backend" then
			return ProfileStore.BackendName()
		elseif action == "Log" then
			return Log.Recent(a)
		elseif action == "WorkerCompute" then
			return WorkerEffects.Compute(a, b)
		elseif action == "RollEgg" then
			return Pets.RollEgg(Config.Eggs[a], b)
		end
		if not player then
			return nil
		end
		if action == "Data" then
			return HttpService:JSONEncode(Bridge.Get(player))
		elseif action == "State" then
			return HttpService:JSONEncode(snapshot(player))
		elseif action == "TryPlant" then
			return Crops.TryPlant(player, a, b, c)
		elseif action == "TryHarvest" then
			return Crops.TryHarvest(player, a, b)
		elseif action == "BuySeeds" then
			local r = Economy.BuySeeds(player, a, b)
			if r.ok then
				Tutorial.OnBought(player) -- same as the real Seed Shop prompt
			end
			return r
		elseif action == "TryPlantReal" then
			local r = Crops.TryPlant(player, a, b, Economy.SeedToPlant(player) or Config.FirstCrop) -- same as the real plant prompt
			if r.ok then
				Tutorial.OnPlanted(player)
			end
			return r
		elseif action == "SellAll" then
			return Economy.SellAll(player)
		elseif action == "ToggleFavorite" then
			return Economy.ToggleFavorite(player, a)
		elseif action == "AddXp" then
			return Progression.AddXp(player, a, "test")
		elseif action == "RequestOffer" then
			local r = Expansion.RequestOffer(player)
			return r
		elseif action == "Answer" then
			return Expansion.Answer(player, a, b)
		elseif action == "SetCoins" then
			local profile = Bridge.GetWritable(player)
			if profile and type(a) == "number" then
				profile.economy.coins = a
				Net.MarkStateDirty(player)
				return true
			end
			return false
		elseif action == "SetBoost" then
			local profile = Bridge.GetWritable(player)
			if profile and type(a) == "number" then
				profile.progression.welcomeBoost.remaining = a
				return true
			end
			return false
		elseif action == "SetTileMutation" then
			local profile = Bridge.GetWritable(player)
			local t = profile and profile.farming.tiles[tostring(a)]
			if t and (b == "None" or Config.GetMutation(b)) and Config.GetSize(c) then
				t.mutation = b
				t.size = c
				return true
			end
			return false
		elseif action == "Rejoin" then
			-- simulate leave + rejoin with the same stored data; `a` = seconds spent offline
			joined[player] = nil
			FarmPlots.Release(player)
			Expansion.Forget(player)
			Bridge.Release(player)
			if type(a) == "number" then
				Clock.AdvanceForTests(a)
			end
			onPlayerAdded(player)
			return true
		elseif action == "Rescue" then
			lastRescue[player] = nil
			rescueIfStuck(player)
			return HttpService:JSONEncode(Bridge.Get(player).farming.seeds)
		elseif action == "FarmSummary" then
			return HttpService:JSONEncode(Crops.FarmSummary(player))
		elseif action == "Hatch" then
			return Pets.Hatch(player, a, b)
		elseif action == "Equip" then
			return Pets.Equip(player, a)
		elseif action == "Unequip" then
			return Pets.Unequip(player, a)
		elseif action == "Lock" then
			return Pets.ToggleLock(player, a)
		elseif action == "Effects" then
			return WorkerEffects.For(player, a)
		elseif action == "World" then -- (night: bool?, weather: id?, seconds)
			World.ForceForTests(a, b, c or 60)
			return World.Now()
		elseif action == "ShopStock" then
			local items, restockAt = Economy.ShopStock(player)
			return { items = items, restockAt = restockAt }
		elseif action == "SetLevel" then
			local profile = Bridge.GetWritable(player)
			if profile and type(a) == "number" then
				profile.progression.level = math.clamp(math.floor(a), 1, Config.MaxLevel)
				profile.progression.rewardsGrantedThrough = math.max(profile.progression.rewardsGrantedThrough, profile.progression.level)
				Net.MarkStateDirty(player)
			end
			return profile and profile.progression.level
		elseif action == "PlantSeed" then
			local profile = Bridge.GetWritable(player)
			if profile and Config.GetCrop(a) then
				profile.farming.plantSeed = a
			end
			return Economy.SeedToPlant(player)
		elseif action == "GiveSeeds" then
			local profile = Bridge.GetWritable(player)
			if profile and Config.GetCrop(a) and type(b) == "number" then
				profile.farming.seeds[a] = math.clamp((profile.farming.seeds[a] or 0) + math.floor(b), 0, Config.MaxSeeds)
				Net.MarkStateDirty(player)
			end
			return profile and profile.farming.seeds[a]

		elseif action == "GrowSeconds" then
			local crop = Config.GetCrop(a) or Config.Crops[Config.FirstCrop]
			return Crops.GrowSeconds(crop, Progression.IsBoostActive(player), WorkerEffects.For(player, crop.id).growth)
		elseif action == "Save" then
			return Bridge.Save(player)
		elseif action == "IsReadOnly" then
			return Bridge.IsReadOnly(player)
		elseif action == "Record" then
			local mock = ProfileStore.MockForTests()
			return mock and HttpService:JSONEncode(mock.Peek(ProfileStore.KeyFor(player.UserId))) or nil
		elseif action == "PokeRecord" then
			local mock = ProfileStore.MockForTests()
			if mock then
				mock.Poke(ProfileStore.KeyFor(player.UserId), HttpService:JSONDecode(a))
				return true
			end
			return false
		elseif action == "FailNext" then
			local mock = ProfileStore.MockForTests()
			if mock then
				mock.FailNext(a)
				return true
			end
			return false
		elseif action == "StoreSettings" then
			ProfileStore.KickOnLostSession = a == true
			ProfileStore.LockRetrySeconds = type(b) == "number" and b or 5
			return true
		elseif action == "SessionId" then
			return ProfileStore.SessionId
		elseif action == "PullStart" then
			Pull.Start(player, a, b)
			return true
		elseif action == "PullRelease" then
			return Pull.Release(player, a, b)
		elseif action == "Judge" then
			return { Pull.Judge(a, b == true, c or 0) }
		elseif action == "Tutorial" then
			return HttpService:JSONEncode(Bridge.Get(player).tutorial)
		elseif action == "TraderSell" then
			local plot = FarmPlots.PlotOf(player)
			local lot = plot and FarmPlots.GetLot(plot)
			return Tutorial.SellToTrader(player, lot and lot:FindFirstChild("TutorialTrader"))
		elseif action == "TutorialSkip" then
			Tutorial.Skip(player)
			return true
		elseif action == "SetTileReadyNow" then
			local profile = Bridge.GetWritable(player)
			local t = profile and profile.farming.tiles[tostring(a)]
			if t then
				t.readyAt = Clock.Now()
				Crops.RenderFarm(player)
				return true
			end
			return false
		elseif action == "ResetProfile" then
			joined[player] = nil
			FarmPlots.Release(player)
			Expansion.Forget(player)
			local ok = Bridge.ResetTestProfile(player)
			onPlayerAdded(player)
			return ok
		end
		return nil
	end
	h.Parent = ServerStorage
end
