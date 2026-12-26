--!strict
-- Entry point for the gameplay stages (2–13). Wires players, prompts, remotes and the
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
local Traits = require(Gameplay.Progression.Traits)
local Economy = require(Gameplay.Economy.Economy)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local Crops = require(Gameplay.Farming.Crops)
local Expansion = require(Gameplay.Farming.Expansion)
local Pets = require(Gameplay.Pets.Pets)
local FightLuck = require(Gameplay.Pets.FightLuck)
local WorkerEffects = require(Gameplay.Pets.WorkerEffects)
local Harvesters = require(Gameplay.Pets.Harvesters)
local Badges = require(Gameplay.Social.Badges)
local WorkerSpecials = require(Gameplay.Pets.WorkerSpecials)
local ProfileStore = require(Gameplay.Data.ProfileStore)
local Pull = require(Gameplay.Farming.Pull)
local World = require(Gameplay.Farming.World)
local Tutorial = require(Gameplay.Tutorial.FirstSession)
local Social = require(Gameplay.Social.Social)
local FarmRoles = require(Gameplay.Social.FarmRoles)
local Steal = require(Gameplay.Stealing.Steal)
local Combat = require(Gameplay.Combat.Combat)
local Guardians = require(Gameplay.Combat.Guardians)
local Duels = require(Gameplay.Combat.Duels)
local Arena = require(Gameplay.Combat.Arena)
local RaidRest = require(Gameplay.Pets.RaidRest)
local Travel = require(Gameplay.Travel)
local CharacterAnimations = require(Gameplay.CharacterAnimations)
local Analytics = require(Gameplay.Analytics)
local Shop = require(Gameplay.Economy.Shop) -- Stage 24B
local Codes = require(Gameplay.Social.Codes) -- Stage 24B
local Cosmetics = require(Gameplay.Economy.Cosmetics) -- finish plan part 7: looks
local Season = require(Gameplay.Economy.Season) -- finish plan part 7
local Log = require(Gameplay.Log)

local SERVICE_PROMPT_RANGE = 12
local CARRYING_REASON = "Take the crop home first." -- no shop and no selling while carrying a stolen crop (A6)

FarmPlots.BuildAllTiles()
Movement.Start()
Social.GrantPet = Pets.GrantGift -- pet rewards (Field Guide); set here to avoid a require loop
-- shutdown: carried crops go home before the last saves copy anyone's data
ProfileStore.BeforeShutdown = Steal.ReturnAll
-- Stage 13: one combat controller. Steal hands the Strike button and the carrier's walk speed
-- over to it (set here to avoid a require loop). Combat.Start builds the test yard beside the
-- Arena in its own thread and runs the one combat loop.
Steal.IsSettled = Movement.IsSettled
Steal.CombatStrike = function(attacker: Player)
	Combat.Act(attacker, "strike", nil)
end
Steal.RefreshSpeed = Combat.RefreshSpeed
Combat.Start()
CharacterAnimations.Start() -- our own walk/run/fight animations (D-098)

------------------------------------------------------------------------------------------
-- Service prompts at the Seed Shop, the Sell stall and the Farm
-- Expansion stall. They sit on the stalls' reserved service pads from the Stage 1 map.
------------------------------------------------------------------------------------------
local function servicePad(stallName: string, quiet: boolean?): BasePart?
	local map = workspace:WaitForChild("NightgardenMap")
	for _, model in ipairs({ map:FindFirstChild("ServiceRow"), map:FindFirstChild("MarketSquare") }) do
		local stall = model and model:FindFirstChild(stallName)
		local pad = stall and stall:FindFirstChild("ServicePoint_Reserved")
		if pad and pad:IsA("BasePart") then
			return pad
		end
	end
	if not quiet then
		warn("[Gameplay] Stall not found: " .. stallName)
	end
	return nil
end
-- The one place in the game where crops are sold (D-137): the Sell stall on the plaza.
local function sellPad(): BasePart?
	return servicePad("SellingMarket_West", true) or servicePad("SellingMarket_East")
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
	local market = sellPad()
	if market then
		servicePrompt(market, "SellAll", "Sell all crops", "Keeps your favourites", "SellAll")
	end
	local upgradePad = servicePad("FarmUpgrade")
	if upgradePad then
		servicePrompt(upgradePad, "ExpandFarm", "Open a new field", "More Land", "ExpandFarm")
	end
	-- Stages 8 and 14: the Egg / Pet Shop sells four eggs. The prompt opens a panel that shows
	-- every egg with its price, its Level and the chance of every pet BEFORE anyone buys
	-- (GDD 9.7). The panel sends PetAction("hatch", egg), checked in Pets.Hatch.
	local eggPad = servicePad("EggPetShop")
	if eggPad then
		local oldPrompt = eggPad:FindFirstChild("HatchEgg")
		if oldPrompt then
			oldPrompt:Destroy()
		end
		servicePrompt(eggPad, "OpenEggs", "See the eggs", "Pet eggs", "OpenEggs")
	end
	-- Stage 16, D-129: the Harvester shop has a store of its own on the plaza.
	local harvestPad = servicePad("HarvesterShop")
	if harvestPad then
		harvestPad.Name = "HarvesterShopPoint"
		servicePrompt(harvestPad, "OpenHarvesters", "See Harvester pets", "Harvester Shop", "OpenHarvesters")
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
			-- the look of the game's windows (D-124): white rounded letters with a dark edge on the wood
			local lines = {
				{ "HOW TO PLAY", Color3.fromRGB(255, 226, 96), 0.19 },
				{ "1  Go home and plant your seeds", Color3.new(1, 1, 1), 0.135 },
				{ "2  Pull the ripe crops out", Color3.new(1, 1, 1), 0.135 },
				{ "3  Sell them here on the plaza", Color3.new(1, 1, 1), 0.135 },
				{ "4  Buy better seeds and hatch pets", Color3.new(1, 1, 1), 0.135 },
				{ "5  Fight at the Arena: lots of XP!", Color3.fromRGB(150, 255, 130), 0.135 },
			}
			local y = 0.05
			for _, line in ipairs(lines) do
				local t = Instance.new("TextLabel")
				t.Position = UDim2.fromScale(0.05, y)
				t.Size = UDim2.fromScale(0.9, line[3] :: number)
				t.BackgroundTransparency = 1
				t.TextColor3 = line[2] :: Color3
				t.TextScaled = true
				t.FontFace = Font.new("rbxasset://fonts/families/BuilderExtended.json", Enum.FontWeight.ExtraBold)
				t.TextXAlignment = if y < 0.1 then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
				t.Text = line[1] :: string
				local edge = Instance.new("UIStroke")
				edge.Thickness = 4
				edge.Color = Color3.fromRGB(52, 30, 24)
				edge.LineJoinMode = Enum.LineJoinMode.Round
				edge.Parent = t
				t.Parent = sg
				y += (line[3] :: number) + 0.015
			end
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
		nextExpansion = nextTier and { tier = nextTier.tier, bed = nextTier.bed, name = nextTier.name, level = nextTier.level, coins = nextTier.coins, addedTiles = nextTier.adds } or nil,
		farm = farm,
		plotId = FarmPlots.PlotOf(player),
		readOnly = Bridge.IsReadOnly(player),
		persistent = Bridge.IsPersistent(),
		pets = Pets.Snapshot(player),
		petPlaces = Pets.Places(player), -- { farm, farmMax, with, lent = { species, name, level }? }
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
		heldSeed = Economy.HeldSeed(player), -- D-137
		seedBar = Economy.SeedBar(player),
		tutorial = Tutorial.State(player),
		streak = Pull.StreakOf(player),
		-- Stages 9C, 9D and 11
		social = Social.Snapshot(player),
		roles = FarmRoles.Snapshot(player),
		ward = Steal.PlotInfo(FarmPlots.PlotOf(player)),
		carrying = Steal.IsCarrying(player),
		-- Stage 14: may still pick the free fighter (the tutorial comes first)
		fighterOffer = not Bridge.IsReadOnly(player) and not Tutorial.IsActive(player) and Pets.FreeFighterOpen(profile),
		-- Stage 16
		harvester = Harvesters.Status(player),
		bagCount = Harvesters.BagCount(profile),
		-- Stage 22: trait cards, what the next Level opens, and powers the client shows
		traits = Traits.Snapshot(player),
		nextUnlock = (function()
			local at, list = Progression.NextUnlocks(p.level)
			return at and { level = at, items = list } or nil
		end)(),
		pullWindow = { Pull.Window(Traits.Value(player, "SteadyPull")) },
		store = Shop.Snapshot(player), -- Stage 24B: the Robux shop
		looks = Cosmetics.Snapshot(player),
		season = Season.Snapshot(player),
		grabFaster = Steal.GrabFaster(player),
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
local moonSeen: { [Player]: number } = {} -- Stage 24B: the Harvest Moon each player was online for
-- Studio tests only (set through the test hook): players whose Harvester the tick skips, so
-- a test can step it by hand.
local harvesterHold: { [Player]: boolean } = {}

-- The lists of who is here (Farm panel) and the friend boost depend on everyone present.
local function markEveryoneDirty()
	for p in pairs(joined) do
		Net.MarkStateDirty(p)
	end
end

local function withCommas(n: number): string
	local text = tostring(math.floor(n))
	while true do
		local replaced, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
		text = replaced
		if count == 0 then
			return text
		end
	end
end

-- The sign above a farm (A9): the owner, Farm Worth (ripe crops in the ground) and a shield
-- while the farm cannot be stolen from. The same facts go on the lot as attributes
-- (FarmWorth: number, Shield: boolean) for any client that wants to show them.
local function refreshSign(player: Player)
	local plotId = FarmPlots.PlotOf(player)
	if not plotId then
		return
	end
	local worth = Social.FarmWorth(player)
	local shield = Steal.IsWarded(plotId) or Steal.IsProtected(plotId)
	FarmPlots.SetSign(plotId, string.format("%s%s's Farm\nFarm Worth: %s Coins", shield and "Shielded: " or "", player.DisplayName, withCommas(worth)))
	local lot = FarmPlots.GetLot(plotId)
	if lot then
		if lot:GetAttribute("FarmWorth") ~= worth then
			lot:SetAttribute("FarmWorth", worth)
		end
		if lot:GetAttribute("Shield") ~= shield then
			lot:SetAttribute("Shield", shield)
		end
	end
end

-- Other players' clients need each player's level to know whether stealing can be offered.
local function refreshLevel(player: Player)
	local profile = Bridge.Get(player)
	if profile then -- (setting the same value again does nothing)
		player:SetAttribute("Level", profile.progression.level)
		player:SetAttribute("FightLuck", profile.pets.luck) -- D-123
		Arena.TellBots(player) -- D-128
	end
end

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
	-- Time away, for the "while you were away" card. Read NOW: every save stamps lastSeenAt
	-- with the current time, and the first save can start a few lines below.
	local lastSeenAt = profile.farming.lastSeenAt
	local awaySeconds = (not readOnly and not isNew and lastSeenAt > 0) and math.max(0, Clock.Now() - lastSeenAt) or 0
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

	local plotId = FarmPlots.Assign(player)
	if plotId then
		Pets.RefreshFollowers(player) -- the Workers and the Harvester stand on the farm
		player:SetAttribute("CropPlotId", plotId)
		FarmPlots.ApplyExpansion(plotId, profile.farming.expansionTier)
		Crops.RenderFarm(player)
		Steal.Joined(player) -- a Ward (or its recharge) from before a rejoin still counts
	end
	joined[player] = true
	Combat.Watch(player) -- Stage 13: health 110 for the session, Balanced class, no pet; sends CombatState
	Tutorial.OnJoin(player)
	if not readOnly then
		if profile.farming.expansionTier >= #Config.Expansion then
			Badges.Give(player, "AllFields") -- (bought before there were badges, or while Roblox was busy)
		end
		Shop.OnJoin(player) -- Stage 24B: a fifth-slot pass bought elsewhere is applied now
		Season.Step(player) -- a season that ended while away: its open rewards are given now
	end
	Cosmetics.Show(player)
	rescueIfStuck(player)
	-- Stages 9C-11: roles shown to every client, level and sign, friends, leaderboards
	FarmRoles.RefreshAttributes()
	refreshLevel(player)
	refreshSign(player)
	task.spawn(function()
		-- asks Roblox who is friends with whom (slow): never on the join path itself
		local ok, err = pcall(Social.LoadFriends, player)
		if not ok then
			Log.Warn("Social", "friend check failed: %s", tostring(err))
		end
		markEveryoneDirty() -- the friend boost of this player and of their friends changed
	end)
	markEveryoneDirty() -- everyone's Farm panel lists the players who are here
	pushState(player)
	Net.Leaders:FireClient(player, Social.Tops())
	local returnCard: { [string]: any }? = nil
	if awaySeconds > 0 and not Tutorial.IsActive(player) then
		returnCard = Social.ReturnCard(player, awaySeconds)
		if returnCard then
			Net.Comeback:FireClient(player, returnCard)
		end
	end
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
		if farm.ready > 0 and not returnCard then -- the return card already says it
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
	local wasJoined = joined[player] == true
	joined[player] = nil
	-- Stage 9D: a crop this player carries, and any crop carried away from their farm, goes
	-- home now, while both players' data is still open (before FarmPlots and Bridge release).
	-- Stage 15: leaving a duel counts as losing it, so that is decided first.
	Duels.Forget(Combat, player)
	Arena.Forget(Combat, player)
	Steal.Forget(player)
	Combat.Forget(player)
	Travel.Forget(player)
	Harvesters.Forget(player)
	harvesterHold[player] = nil
	if wasJoined then
		-- Final leaderboard scores. Publish reads the data before its first wait, so it is
		-- started here, before the release; its own thread means it never delays the save.
		task.spawn(function()
			local ok, err = pcall(Social.Publish, player, true)
			if not ok then
				Log.Warn("leaderboard", "final publish failed: %s", tostring(err))
			end
		end)
	end
	FarmPlots.Release(player)
	FarmRoles.Forget(player)
	FarmRoles.RefreshAttributes() -- after the farm is released: helpers lose this farm at once
	Social.Forget(player)
	Expansion.Forget(player)
	Progression.Forget(player)
	Pets.Forget(player)
	Pull.Forget(player)
	Crops.Forget(player)
	Economy.ForgetHand(player)
	Tutorial.Forget(player)
	Badges.Forget(player)
	Analytics.Forget(player)
	moonSeen[player] = nil
	Shop.Forget(player)
	Cosmetics.Forget(player)
	lastRescue[player] = nil
	Net.Forget(player)
	markEveryoneDirty()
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

-- Stage 9D: the server times the steal hold itself. This only says "the hold began"; the
-- tile comes from the prompt's own (server-made) attributes, never from the client.
ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt: ProximityPrompt, player: Player)
	if not joined[player] or prompt.Name ~= "StealPrompt" then
		return
	end
	local tile = prompt.Parent
	if tile and tile:IsA("BasePart") and tile:GetAttribute("TileIndex") then
		Steal.HoldBegan(player, tile:GetAttribute("PlotId"), tile:GetAttribute("TileIndex"))
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, player: Player)
	if not joined[player] then
		return
	end
	local tile = prompt.Parent
	if tile and tile:IsA("BasePart") and tile:GetAttribute("TileIndex") then
		local plotId, index = tile:GetAttribute("PlotId"), tile:GetAttribute("TileIndex")
		if prompt.Name == "StealPrompt" then
			report(player, Steal.Try(player, plotId, index))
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
	if (kind == "OpenShop" or kind == "SellAll") and Steal.IsCarrying(player) then
		Net.Tell(player, CARRYING_REASON)
		return
	end
	if kind == "OpenShop" then
		Net.OpenPanel:FireClient(player, "Shop")
	elseif kind == "SellAll" then
		report(player, Economy.SellAll(player))
	elseif kind == "ExpandFarm" then
		report(player, Expansion.RequestOffer(player))
	elseif kind == "OpenEggs" then
		Net.OpenPanel:FireClient(player, "Eggs")
	elseif kind == "OpenPets" then
		Net.OpenPanel:FireClient(player, "Pets")
	elseif kind == "OpenHarvesters" then
		Net.OpenPanel:FireClient(player, "Harvesters")
	elseif kind == "OpenArena" then
		Net.OpenPanel:FireClient(player, "Arena")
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

-- Stage 16: a Harvester is bought standing at its shop point (the same rule as seeds).
local harvesterShopPoint: BasePart? = nil -- found once, so request spam cannot make the server search the map
local function nearHarvesterShop(player: Player): boolean
	local point = harvesterShopPoint
	if not point or not point.Parent then
		local map = workspace:FindFirstChild("NightgardenMap")
		local found = map and map:FindFirstChild("HarvesterShopPoint", true)
		point = if found and found:IsA("BasePart") then found else nil
		harvesterShopPoint = point
	end
	return point ~= nil and Net.IsNear(player, point.Position, SERVICE_PROMPT_RANGE + 12)
end

-- Stage 14: an egg is hatched standing at the egg counter (the same rule).
local eggPadPart: BasePart? = nil
local function nearEggShop(player: Player): boolean
	local pad = eggPadPart
	if not pad or not pad.Parent then
		pad = servicePad("EggPetShop")
		eggPadPart = pad
	end
	return pad ~= nil and Net.IsNear(player, pad.Position, SERVICE_PROMPT_RANGE + 12)
end

Pets.Busy = Combat.Busy
Net.PetAction.OnServerEvent:Connect(function(player, action, petId, choice, swapWithId)
	if not joined[player] or type(action) ~= "string" then
		return
	end
	local r
	if action == "place" then -- (petId, "farm" | "with" | "store", swapWithId?)
		r = Pets.Place(player, petId, choice, swapWithId)
	elseif action == "equip" then
		r = Pets.Equip(player, petId)
	elseif action == "unequip" then
		r = Pets.Unequip(player, petId)
	elseif action == "best" then -- `petId` is "farm" or "fight"
		r = Pets.EquipBest(player, petId)
	elseif action == "lock" then
		r = Pets.ToggleLock(player, petId)
	elseif action == "merge" then -- Stage 10; Pets.Merge checks the pet, the copies and the Coins
		report(player, Pets.Merge(player, petId))
		return
	elseif action == "buyHarvester" then -- Stage 16; `petId` is the species. Only at the shop.
		if Steal.IsCarrying(player) then
			report(player, { ok = false, code = "carrying", message = CARRYING_REASON })
		elseif not nearHarvesterShop(player) then
			report(player, { ok = false, code = "too_far", message = "Walk to the Harvester Shop (Egg / Pet Shop) to buy." })
		else
			report(player, Pets.BuyHarvester(player, petId))
		end
		return
	elseif action == "hatch" then -- Stage 14; `petId` is the egg
		if Steal.IsCarrying(player) then
			report(player, { ok = false, code = "carrying", message = CARRYING_REASON })
		elseif not nearEggShop(player) then
			report(player, { ok = false, code = "too_far", message = "Walk to the Egg / Pet Shop to hatch an egg." })
		else
			report(player, Pets.Hatch(player, petId))
		end
		return
	elseif action == "battle" then
		report(player, Pets.SetBattle(player, petId))
		return
	elseif action == "freeFighter" then -- `petId` is the species
		report(player, Pets.ChooseFreeFighter(player, petId))
		return
	elseif action == "choose" then
		-- the Level 15 choice is 1, 2 or 3; a client may send the number or its text
		local n: any = choice
		if type(choice) == "string" then
			n = #choice <= 2 and tonumber(choice) or nil
		end
		report(player, Pets.Choose(player, petId, n))
		return
	else
		return
	end
	if r.message ~= "" and r.code ~= "rate_limited" then
		Net.Tell(player, r.message)
	end
end)

-- Perfect Pull: the client only says when the hold started and ended; the server times it.
-- A tile named by a client: whole numbers in range only (no NaN, infinity or fractions).
local function tileArgsOk(plotId: any, tileIndex: any): boolean
	return Net.IsInt(plotId, 1, 1000) and Net.IsInt(tileIndex, 1, #Config.TileLayout)
end

-- D-130, free planting: the client names a farm place; Crops.PlantAt checks all of it. Stage 11: a
-- Helper plants with the OWNER's seeds, so the owner's seed choice is used.
local function plantAsked(player: Player, plotId: any, x: any, z: any)
	if not joined[player] or not Net.IsInt(plotId, 1, 1000) or not Net.Allow(player, "plantAsk") then
		return
	end
	local owner = FarmPlots.OwnerOf(plotId)
	if not owner or (owner ~= player and not FarmRoles.Can(owner, player, "plant")) then
		return
	end
	local seed = if owner == player then Economy.HeldSeed(player) else Economy.SeedToPlant(owner)
	local r = if seed
		then Crops.PlantAt(player, plotId, x, z, seed)
		else {
			ok = false,
			code = "no_seeds",
			message = if owner == player then "Pick a seed in your bag first." else owner.DisplayName .. " has no seeds to plant.",
		}
	if not r.ok or string.find(r.message, "Your pet", 1, true) then
		report(player, r) -- a normal planting needs no words: you see it, and its time stands over it
	end
	if r.ok then
		if owner == player then
			Economy.HeldSeed(player) -- was it the last one? Then the hand is empty
		end
		Tutorial.OnPlanted(owner) -- the farm's owner: their tutorial watches their farm
	end
end
Net.Plant.OnServerEvent:Connect(plantAsked)

Net.Land.OnServerEvent:Connect(function(player, step)
	if joined[player] then
		report(player, Expansion.BuyNext(player, step))
	end
end)

Net.PullStart.OnServerEvent:Connect(function(player, plotId, tileIndex)
	if joined[player] and tileArgsOk(plotId, tileIndex) then
		Pull.Start(player, plotId, tileIndex)
	end
end)

Net.PullRelease.OnServerEvent:Connect(function(player, plotId, tileIndex)
	if not joined[player] or not tileArgsOk(plotId, tileIndex) then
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

Net.Pick.OnServerEvent:Connect(function(player, plotId, tileIndex)
	if not joined[player] or not tileArgsOk(plotId, tileIndex) then
		return
	end
	local r = Pull.Pick(player, plotId, tileIndex)
	if r and r.code ~= "rate_limited" and r.code ~= "not_ready_crop" then -- (holding the key asks a little early)
		report(player, r)
		local owner = r.ok and FarmPlots.OwnerOf(plotId)
		if owner then
			Tutorial.OnHarvested(owner)
		end
	end
end)

Net.Dig.OnServerEvent:Connect(function(player, plotId, tileIndex)
	if joined[player] and tileArgsOk(plotId, tileIndex) then
		report(player, Crops.DigUp(player, plotId, tileIndex))
	end
end)

Net.TutorialAction.OnServerEvent:Connect(function(player, action)
	if joined[player] and action == "skip" then
		Tutorial.Skip(player)
	elseif joined[player] and action == "help" then
		Tutorial.Help(player)
	elseif joined[player] and action == "go" then
		Tutorial.Help(player, nil, true)
	elseif joined[player] and action == "rival" then -- "Play the rival lesson" in Help
		Tutorial.Replay(player)
	end
end)

-- The Sell button of the bag: the same sale and prices as the prompt at the Sell stall. Away from the stall
-- only owners of the Sell Anywhere pass may use it. Never in a fight, a match, or with a stolen crop on the back.
local function sellFromBag(player: Player): Economy.Result
	if Steal.IsCarrying(player) or player:GetAttribute("CarryingFrom") ~= nil then
		return { ok = false, code = "carrying", message = CARRYING_REASON }
	elseif player:GetAttribute("Downed") == true then
		return { ok = false, code = "downed", message = "Get up first." }
	elseif player:GetAttribute("InDuel") == true or player:GetAttribute("BotFight") ~= nil then
		return { ok = false, code = "match", message = "Finish the match first." }
	end
	local untilTime = player:GetAttribute("CombatUntil")
	if type(untilTime) == "number" and untilTime > workspace:GetServerTimeNow() then
		return { ok = false, code = "combat", message = "You can't sell in a fight." }
	end
	local pad = sellPad()
	if Shop.SellsAnywhere(player) or (pad and Net.IsNear(player, pad.Position, SERVICE_PROMPT_RANGE + 6)) then
		return Economy.SellAll(player)
	end
	return { ok = false, code = "need_pass", message = "Sell at the Sell stall on the plaza." }
end
Net.SellAll.OnServerEvent:Connect(function(player)
	if joined[player] then
		report(player, sellFromBag(player))
	end
end)

local SETTINGS = { -- on/off settings
	easyPull = true,
	lowEffects = true,
	seenReveal = true,
	duelOffers = true,
	-- Stage 24A (D-113): the Settings panel
	farmInvites = true,
	keyGuide = true,
	cameraShake = true,
	reduceFlashing = true,
	largeText = true,
}
-- Stage 24A: whole numbers from 0 to Config.SettingsVolumeMax
local VOLUMES = { soundVolume = true, musicVolume = true }
local function volumeOk(name: string, value: any): boolean
	return VOLUMES[name] == true and type(value) == "number" and value == value and value >= 0 and value <= Config.SettingsVolumeMax and math.floor(value) == value
end
Net.SetSetting.OnServerEvent:Connect(function(player, name, value)
	if not joined[player] or type(name) ~= "string" then
		return
	end
	if name == "plantSeed" then -- D-137: a seed in the hand ("" = put it away)
		if (value == "" or Config.GetCrop(value)) and Net.Allow(player, "holdSeed") then
			local r = Economy.Hold(player, value)
			if not r.ok then
				Net.Tell(player, r.message)
			end
		end
		return
	end
	-- ("lesson", id): the player has seen one of Glim's later lessons (it can only be set)
	local lesson = name == "lesson" and type(value) == "string" and #value <= 24 and Config.Lessons[value] ~= nil
	if not lesson and not (SETTINGS[name] and type(value) == "boolean") and not volumeOk(name, value) then
		return
	end
	if not Net.Allow(player, "setting") then
		return
	end
	local profile = Bridge.GetWritable(player)
	if profile then
		if lesson then
			profile.settings.lessons[value] = true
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
	if Steal.IsCarrying(player) then
		report(player, { ok = false, code = "carrying", message = CARRYING_REASON })
		return
	end
	if not nearSeedShop(player) then
		report(player, { ok = false, code = "too_far", message = "Walk to the Seed Shop to buy seeds." })
		return
	end
	local keep = Tutorial.BuyBlock(player)
	local r = if keep then { ok = false, code = "egg_first", message = keep } else Economy.BuySeeds(player, cropId, amount)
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
-- Stages 9C, 9D, 10, 11: new client -> server remotes. Every argument is type-checked here
-- (wrong type, NaN, infinity, long text: dropped without an answer). Each request passes
-- exactly one Net.Allow rate limit, inside the module function it calls (calling it here as
-- well would use up the same allowance and refuse every request). The module then checks
-- ownership, distance and state against saved data. The client never sends an amount, a
-- price, a reward or a user id that is trusted: only what it would like to happen.
------------------------------------------------------------------------------------------
Net.Claim.OnServerEvent:Connect(function(player, kind, id)
	if not joined[player] or type(kind) ~= "string" then
		return
	end
	if kind == "daily" then
		report(player, Social.ClaimDaily(player))
	elseif kind == "task" and Net.IsText(id, 40) then
		report(player, Social.ClaimTask(player, id))
	elseif kind == "guide" and Net.IsText(id, 40) then
		report(player, Social.ClaimGuide(player, id))
	end
end)

-- Roles on MY farm. The target is looked up among the players in this server; a user id
-- from the client only names who to ask, it never grants anything by itself.
-- Stage 23: the owner, or a Manager of `ownerUserId`'s farm (FarmRoles checks the role live).
local function roleAction(player: Player, action: any, targetUserId: any, role: any, ownerUserId: any)
	-- Studio test players have negative ids, so the range allows them
	if type(action) ~= "string" or not Net.IsInt(targetUserId, -2 ^ 53, 2 ^ 53) then
		return nil
	end
	if ownerUserId ~= nil and not Net.IsInt(ownerUserId, -2 ^ 53, 2 ^ 53) then
		return nil
	end
	if action == "invite" and Net.IsText(role, 16) then
		return FarmRoles.Invite(player, targetUserId, role, ownerUserId)
	elseif action == "revoke" then
		return FarmRoles.Revoke(player, targetUserId, ownerUserId)
	elseif action == "kick" then
		local r = FarmRoles.Kick(player, targetUserId, ownerUserId)
		if r.ok then
			local owner = if ownerUserId == nil then player else Players:GetPlayerByUserId(ownerUserId)
			if owner then
				Steal.KeepOut(owner) -- moved off the farm at once, not at the next tick
			end
		end
		return r
	elseif action == "letback" then
		return FarmRoles.LetBack(player, targetUserId, ownerUserId)
	elseif action == "quit" then -- targetUserId: the owner of the farm to leave
		return FarmRoles.Quit(player, targetUserId)
	end
	return nil
end

Net.RoleAction.OnServerEvent:Connect(function(player, action, targetUserId, role, ownerUserId)
	if not joined[player] then
		return
	end
	local r = roleAction(player, action, targetUserId, role, ownerUserId)
	if r then
		report(player, r)
	end
end)

Net.RoleAnswer.OnServerEvent:Connect(function(player, id, accept)
	if not joined[player] or not Net.IsText(id, 12) or (type(accept) ~= "boolean" and accept ~= "block") then
		return
	end
	report(player, FarmRoles.Answer(player, id, accept))
end)

-- Stage 22: trait cards. ("pick", 1-3): a card of the offer the server saved; ("reset").
-- Traits checks the number, the offer, the rate limit and the Coins.
Net.Trait.OnServerEvent:Connect(function(player, action, index)
	if not joined[player] or not Net.IsText(action, 8) then
		return
	end
	if action == "pick" then
		report(player, Traits.Pick(player, index))
	elseif action == "reset" then
		report(player, Traits.Reset(player))
	end
end)

-- Stage 24B: the Robux shop and codes. Only names and a typed text arrive; the server decides.
Net.Store.OnServerEvent:Connect(function(player, action, a, b)
	if not joined[player] then
		return
	end
	if action == "open" then
		Shop.Opened(player)
	elseif action == "buy" then
		local result = Shop.Buy(player, a, b)
		if result.message ~= "" then
			report(player, result)
		end
	elseif action == "code" then
		report(player, Codes.Redeem(player, a))
	elseif action == "usePick" or action == "wear" or action == "claim" or action == "claimAll" then
		local result = if action == "usePick" then Shop.UsePick(player, a, b) elseif action == "wear" then Cosmetics.Wear(player, a, b) elseif action == "claim" then Season.Claim(player, a, b) else Season.ClaimAll(player)
		if result.message ~= "" then
			report(player, result)
		end
	end
end)

Net.Ward.OnServerEvent:Connect(function(player)
	if joined[player] then
		report(player, Steal.RaiseWard(player))
	end
end)

-- Stage 13 combat. A client sends only which button was pressed and the direction it faces.
-- Combat.Act checks the action name, the direction (a finite Vector3 of about length 1), its
-- own request limit, and then state, distance, angle, zone and cooldowns before anything
-- happens. A refused or missed press gives no answer; the fight itself is told through
-- CombatFx and CombatState.
Net.Combat.OnServerEvent:Connect(function(player, action, aim)
	if joined[player] and Net.IsText(action, 16) and (aim == nil or typeof(aim) == "Vector3") then
		Combat.Act(player, action, aim)
	end
end)

-- Teleport buttons. Only the place name comes from the client; Travel checks everything else.
Net.Travel.OnServerEvent:Connect(function(player, where)
	if joined[player] and Net.IsText(where, 8) then
		report(player, Travel.Go(player, where))
	end
end)

-- Stage 14: Defend, Roar and Haste while the own farm is raided. Only the button name is sent.
Net.Raid.OnServerEvent:Connect(function(player, what)
	if joined[player] and Net.IsText(what, 8) then
		report(player, Guardians.Act(Combat, player, what))
	end
end)

-- Stage 15: the owner's answer to "Fight 1v1". Only a button name and the offer's number are sent.
Net.Duel.OnServerEvent:Connect(function(player, what, id)
	if joined[player] and Net.IsText(what, 8) then
		if Tutorial.OnDuelAnswer(player, what, id) then
			return -- the rival of the tutorial
		end
		report(player, Duels.Act(Combat, player, what, id))
	end
end)

-- Stage 17: the Arena's buttons. Only a button name and one number are sent.
Net.Arena.OnServerEvent:Connect(function(player, what, id)
	if joined[player] and Net.IsText(what, 10) then
		report(player, Arena.Act(Combat, player, what, id))
	end
end)

-- The Stage 9D Strike button: the same as Combat("strike").
Net.Strike.OnServerEvent:Connect(function(player)
	if joined[player] then
		Combat.Act(player, "strike", nil)
	end
end)

------------------------------------------------------------------------------------------
-- Tick: boost countdown, growth visuals, batched state pushes.
------------------------------------------------------------------------------------------
-- Runs a Stage 9C-11 step so that an error in it can never stop the tick (which would
-- freeze growth and every screen). The warning is shown at most once every 30 seconds.
local lastStepWarning = -math.huge
local function safely(what: string, fn: any, ...: any)
	local ok, err = pcall(fn, ...)
	if not ok and os.clock() - lastStepWarning >= 30 then
		lastStepWarning = os.clock()
		Log.Warn("Tick", "%s failed: %s", what, tostring(err))
	end
end

local lastTick = os.clock()
local lastShopWindow = 0
local lastDay = Social.Today()
local lastNotesFlush = os.clock()
local lastCountsFlush = os.clock()
Shop.OnShield = Steal.StartPaid
Shop.Init() -- Stage 24B: the one ProcessReceipt handler
Season.Init()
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
			safely("season", Season.Step, player)
			safely("looks", Cosmetics.Step, player, dt)
			Crops.ApplyWorld(player, world, dt) -- online owners only (A5.4)
			safely("worker specials", WorkerSpecials.Step, player, world) -- Legendary and Mythic Workers
			if not harvesterHold[player] then
				safely("harvester", Harvesters.Step, player, world.night) -- Stage 16: online owners only
			end
			Crops.RenderFarm(player)
			if restocked then
				Net.MarkStateDirty(player) -- new Seed Shop stock
			end
			if Progression.IsBoostActive(player) then
				Net.MarkStateDirty(player) -- keep the boost timer moving on screen
			end
		end
		-- Stage 9D: deliveries, drops, the Ward. Stage 9C/11: signs, levels, helper notes.
		safely("Steal.Tick", Steal.Tick)
		for player in pairs(joined) do
			safely("farm sign", refreshSign, player)
			safely("level", refreshLevel, player)
			safely("steal prompts", Steal.SyncPrompts, player)
		end
		safely("FarmRoles.Tick", FarmRoles.Tick) -- Stage 23: invites that ran out, who came and left
		-- Stage 24B: who was online for the Harvest Moon (once per moon), and batched crop counts
		if world.moon then
			for player in pairs(joined) do
				if moonSeen[player] ~= world.moonIndex then
					moonSeen[player] = world.moonIndex
					Analytics.Event(player, "HarvestMoonJoined", 1)
				end
			end
		end
		if now - lastCountsFlush >= 300 then
			lastCountsFlush = now
			safely("Analytics.FlushCounts", Analytics.FlushCounts)
		end
		if now - lastNotesFlush >= 30 then
			lastNotesFlush = now
			safely("FarmRoles.FlushNotes", FarmRoles.FlushNotes)
		end
		-- a new day: the daily gift and tasks change for everyone (screens must show it)
		local today = Social.Today()
		if today ~= lastDay then
			lastDay = today
			markEveryoneDirty()
		end
		for _, player in ipairs(Net.TakeDirty()) do
			if joined[player] then
				safely("state push", pushState, player) -- one bad snapshot must never stop the tick
			end
		end
	end
end)

------------------------------------------------------------------------------------------
-- Leaderboards (Stage 9C). Their own slow loop: these calls wait on Roblox's data service,
-- so they must never sit in the tick. Any failure (for example Studio without API access)
-- only means the boards stay empty; nothing else is touched.
------------------------------------------------------------------------------------------
task.spawn(function()
	local lastRefresh = -math.huge
	while true do
		for _, player in ipairs(Players:GetPlayers()) do
			if joined[player] then
				-- Publish limits itself to one send per player every Config.Leaderboards.publishSeconds
				local ok, err = pcall(Social.Publish, player)
				if not ok then
					Log.Warn("leaderboard", "publish failed: %s", tostring(err))
				end
			end
		end
		if os.clock() - lastRefresh >= Config.Leaderboards.refreshSeconds then
			lastRefresh = os.clock()
			local ok, err = pcall(Social.RefreshTops)
			if not ok then
				Log.Warn("leaderboard", "refresh failed: %s", tostring(err))
			end
			Net.Leaders:FireAllClients(Social.Tops())
		end
		task.wait(30)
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
	h.OnInvoke = function(action: string, player: Player?, a: any, b: any, c: any, d: any): any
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
			return Pets.RollEgg(Config.Eggs[a], b, c)
		elseif action == "RollMany" then -- (eggId, luck, n): counts of pets, variants and Huge (D-111)
			local r = Random.new(12345)
			local pets, variants, huge = {}, {}, 0
			for _ = 1, math.clamp(math.floor(tonumber(c) or 0), 0, 200000) do
				local sp = Pets.RollEgg(Config.Eggs[a], r:NextNumber(), b)
				pets[sp] = (pets[sp] or 0) + 1
				local v = Pets.RollVariant(r:NextNumber(), b)
				variants[v] = (variants[v] or 0) + 1
				if Pets.RollHuge(r:NextNumber(), b) then
					huge += 1
				end
			end
			return { pets = pets, variants = variants, huge = huge }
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
		elseif action == "PlantAt" then -- (plotId, x, z, cropId?): the real free planting path
			local r = Crops.PlantAt(player, a, b, c, d or Economy.SeedToPlant(player) or Config.FirstCrop)
			if r.ok then
				Tutorial.OnPlanted(player)
			end
			return r
		elseif action == "BuyLand" then -- (step): the sign at the next field
			return Expansion.BuyNext(player, a)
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
		elseif action == "SellBag" then -- the real answer to the Bag's button
			return sellFromBag(player)
		elseif action == "ToggleFavorite" then
			return Economy.ToggleFavorite(player, a)
		elseif action == "AddXp" then
			return Progression.AddXp(player, a, if b == "harvest" then "harvest" else "test") -- b = "harvest": counts in the per-minute limit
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
			Duels.Forget(Combat, player)
			Arena.Forget(Combat, player)
			Steal.Forget(player) -- carried crops go home before the data is released
			Combat.Forget(player)
			Travel.Forget(player)
			Tutorial.Forget(player)
			Harvesters.Forget(player)
			FarmPlots.Release(player)
			Expansion.Forget(player)
			Shop.Forget(player)
			Economy.ForgetHand(player)
			if b == "oldSeeds" then -- a save from before D-137
				(Bridge.Get(player).farming :: any).recentSeeds = nil
			end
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
		elseif action == "Place" then -- (petId, "farm" | "with" | "store", swapWithId)
			return Pets.Place(player, a, b, c)
		elseif action == "Lend" then -- (species, level); nil ends it
			if a then
				return Pets.Lend(player, a, b)
			end
			Pets.EndLend(player)
			return true
		elseif action == "Equip" then
			return Pets.Equip(player, a)
		elseif action == "EquipBest" then
			return Pets.EquipBest(player, a)
		elseif action == "Unequip" then
			return Pets.Unequip(player, a)
		elseif action == "Battle" then
			return Pets.SetBattle(player, a)
		elseif action == "FreeFighter" then -- (species)
			return Pets.ChooseFreeFighter(player, a)
		elseif action == "SetPetLevel" then -- (petId, level, choice): test pets only
			local profile = Bridge.GetWritable(player)
			local pet = profile and profile.pets.owned[a]
			if pet then
				pet.level, pet.choice = b, c or 0
				Net.MarkStateDirty(player)
			end
			return pet ~= nil
		elseif action == "FightLuck" then -- (what, value): the Egg Luck bar (D-123); returns it
			local profile = Bridge.GetWritable(player)
			if a == "set" and profile then
				profile.pets.luck = math.clamp(tonumber(b) or 0, 0, Config.FightLuck.full)
				FightLuck.Show(player)
			elseif a == "hit" then
				FightLuck.Hit(player, b == true)
			elseif a == "win" then -- against a pretend player with user id b
				FightLuck.Result(player, { UserId = b } :: any)
			elseif a == "lose" then
				FightLuck.Result({ UserId = b } :: any, player)
			elseif a == "bot" then -- an Arena bot (its number b, won?)
				FightLuck.Bot(player, b, c == true)
			elseif a == "rank" and profile then -- a bot's rank, as "id:rank"
				local id, rank = string.match(tostring(b), "^(%d):(%d)$")
				profile.social.arena.botRanks[tonumber(id) :: number] = tonumber(rank)
				Arena.TellBots(player)
			elseif a == "guardian" then -- the Guardian of a farm (its owner's Level)
				FightLuck.Guardian(player, b)
			end
			return player:GetAttribute("FightLuck")
		elseif action == "SetPetVariant" then -- (petId, variant, huge): test pets only (D-111)
			local profile = Bridge.GetWritable(player)
			local pet = profile and profile.pets.owned[a]
			if pet and Config.GetVariant(b) then
				pet.variant, pet.huge = b, c == true
				Net.MarkStateDirty(player)
				Pets.RefreshFollowers(player)
				return true
			end
			return false
		elseif action == "Theft" then -- (stage): this player raids their own farm (one-player tests)
			local plotId = FarmPlots.PlotOf(player)
			if plotId then
				Guardians.OnTheft(a, player, player, plotId)
			end
			return plotId
		elseif action == "TheftCarry" then -- (tileIndex): ... and carries their own ripe crop
			return Steal.CarryForTests(player, a)
		elseif action == "RaidState" then
			return Guardians.Debug(player)
		elseif action == "RaidAct" then
			return Guardians.Act(Combat, player, a)
		elseif action == "RaidChance" then -- (chance or nil): how often the Guardian pounces (D-135)
			Guardians.ChanceForTests(a)
			return true
		elseif action == "RaidReset" then
			Guardians.ResetForTests(Combat, player)
			return true
		elseif action == "Duel" then
			return Duels.Debug(player)
		elseif action == "DuelAct" then -- (what, id)
			return Duels.Act(Combat, player, a, b)
		elseif action == "DuelSkip" then -- (seconds): the fight clock jumps forward
			Duels.SkipForTests(player, a)
			return true
		elseif action == "Arena" then
			return Arena.Debug(player)
		elseif action == "ArenaAct" then -- (what, id)
			return Arena.Act(Combat, player, a, b)
		elseif action == "ArenaStandIn" then -- (court, circle, "name" or nil[, with a body])
			return Arena.StandInForTests(a, b, c, d)
		elseif action == "ArenaSkip" then -- (seconds)
			Arena.SkipForTests(player, a)
			return true
		elseif action == "Bot" then
			return require(script.Parent.Combat.Bots).Debug(player)
		elseif action == "BotSet" then -- ("health" | "time", value)
			require(script.Parent.Combat.Bots).SetForTests(player, a, b)
			return true
		elseif action == "ArenaReset" then
			Arena.ResetForTests()
			return true
		elseif action == "Lesson" then -- (id, seen)
			local profile = Bridge.GetWritable(player)
			if profile and Config.Lessons[a] then
				profile.settings.lessons[a] = if b then true else nil
			end
			return profile ~= nil
		elseif action == "DuelOffers" then -- (on)
			local profile = Bridge.GetWritable(player)
			if profile then
				profile.settings.duelOffers = a == true
			end
			return profile ~= nil
		elseif action == "Setting" then -- Stage 24A: (name, value), checked like the remote; returns the saved value
			local profile = Bridge.GetWritable(player)
			if profile and ((SETTINGS[a] and type(b) == "boolean") or volumeOk(a, b)) then
				(profile.settings :: any)[a] = b
				Bridge.MarkDirty(player)
				Net.MarkStateDirty(player)
			end
			return profile and (profile.settings :: any)[a]
		elseif action == "PetRest" then -- (petId)
			return RaidRest.Left(player, a)
		elseif action == "ShownName" then
			return Steal.ShownName(player)
		elseif action == "HidePet" then -- (species, on): pretend this pet hides its player's name
			Config.Steal.hiddenPets[a] = if b then true else nil
			return true
		elseif action == "HoldLeft" then -- is a grab of this player still counting?
			return Steal.IsHoldingForTests(player)
		elseif action == "HoldSeconds" then -- (size): for this player as owner and as thief
			return { owner = Steal.HoldSeconds(player, a), both = Steal.HoldSeconds(player, a, player) }
		elseif action == "Lock" then
			return Pets.ToggleLock(player, a)
		elseif action == "Effects" then
			return WorkerEffects.For(player, a)
		elseif action == "World" then -- (night: bool?, weather: id?, seconds, moon: bool?)
			World.ForceForTests(a, b, c or 60, d)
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
				if b ~= false and player then
					Traits.Ensure(player :: Player) -- b = false: leave the trait cards alone
				end
			end
			return profile and profile.progression.level
		-- Stage 22 trait cards (the same paths as the remote)
		elseif action == "Traits" then
			return Traits.Snapshot(player :: Player)
		elseif action == "TraitPick" then
			return Traits.Pick(player :: Player, a)
		elseif action == "TraitReset" then
			return Traits.Reset(player :: Player)
		elseif action == "TraitDeal" then -- (owned, seed): the pure dealing rule
			local r = Random.new(tonumber(b) or 1)
			return Traits.Deal(type(a) == "table" and a or {}, function(n: number): number
				return r:NextInteger(1, n)
			end)
		elseif action == "TraitValue" then
			return Traits.Value(player, a)
		elseif action == "SetTraits" then -- (traits, picks): test only
			local profile = Bridge.GetWritable(player :: Player)
			if profile and type(a) == "table" and type(b) == "table" then
				profile.progression.traits = a
				profile.progression.traitPicks = b
				profile.progression.traitOffer = nil
				Net.MarkStateDirty(player :: Player)
			end
			return true
		elseif action == "WardSeconds" then
			return Config.Steal.wardSeconds + Traits.Value(player, "LongWard")
		elseif action == "CarryPace" then
			return Steal.CarryPaceFor(player :: Player)
		elseif action == "GrowSecondsT" then -- (crop): with the player's Green Hands
			local crop = Config.GetCrop(a) or Config.Crops[Config.FirstCrop]
			return Crops.GrowSeconds(crop, false, 0, Traits.Value(player, "GreenHands"))
		elseif action == "SaleBoost" then
			return Economy.SaleBoost(player :: Player)
		elseif action == "PullWindow" then
			return { Pull.Window(Traits.Value(player, "SteadyPull")) }
		elseif action == "PlayerSpeed" then
			local hum = player and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			return hum and hum.WalkSpeed
		elseif action == "TraitTimes" then -- healing delay and pet move cooldown (needs a character)
			return Combat.TraitTimes(player :: Player)
		elseif action == "GuardRest" then
			return Guardians.RestSeconds(player :: Player, nil)
		elseif action == "SetTileReadyIn" then -- (tile, seconds)
			local profile = Bridge.GetWritable(player :: Player)
			local t = profile and profile.farming.tiles[tostring(a)]
			if t and type(b) == "number" then
				t.readyAt = Clock.Now() + b
				return t.readyAt
			end
			return nil
		elseif action == "TileReadyAt" then
			local profile = Bridge.Get(player :: Player)
			local t = profile and profile.farming.tiles[tostring(a)]
			return t and t.readyAt
		elseif action == "ApplyWorldNow" then -- (dt)
			Crops.ApplyWorld(player :: Player, World.Now(), tonumber(a) or 1)
			return true
		elseif action == "PlantSeed" then
			local profile = Bridge.GetWritable(player)
			if profile and Config.GetCrop(a) then
				profile.farming.plantSeed = a
			end
			return Economy.SeedToPlant(player)
		elseif action == "Hold" then -- (cropId or nil): the real picking of a seed
			return Economy.Hold(player, a)
		elseif action == "PlantReal" then -- (plotId, x, z): exactly what the client's request does
			plantAsked(player, a, b, c)
		elseif action == "Held" then
			return Economy.HeldSeed(player), Economy.SeedBar(player)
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
		elseif action == "ReleaseForTests" then -- the shutdown save, while the player stays (D-114 fix)
			return ProfileStore.ReleaseForTests(player)
		elseif action == "MockSlow" then -- (seconds): the next in-memory save runs late
			local mock = ProfileStore.MockForTests()
			if mock and type(a) == "number" then
				mock.SlowNext(a)
				return true
			end
			return false
		elseif action == "SaveAsync" then -- a save started without waiting for it
			task.spawn(Bridge.Save, player)
			return true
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
			return { Pull.Judge(a, b == true, c or 0, d) }
		elseif action == "Tutorial" then
			return HttpService:JSONEncode(Bridge.Get(player).tutorial)
		elseif action == "TutorialSkip" then -- ("part": the real Skip button; nothing: both parts at once, no gifts)
			Tutorial.Skip(player, a ~= "part")
			return true
		elseif action == "Rival" then -- ("state" | "answer", what | "replay")
			if a == "answer" then
				local d = Tutorial.RivalDebug(player)
				return d ~= nil and Tutorial.OnDuelAnswer(player, b, d.offer)
			elseif a == "replay" then
				Tutorial.Replay(player)
			end
			return Tutorial.RivalDebug(player)
		elseif action == "TutorialHelp" then -- the "Help me!" button, without its waiting time
			Tutorial.Help(player, true, a == "go")
			return true
		elseif action == "SetTutorial" then -- (step)
			Bridge.GetWritable(player).tutorial.step = a
			return true
		elseif action == "HelpHarvest" then -- (tile): a pull that counts for the first session, from anywhere
			local r = Crops.TryHarvest(player, FarmPlots.PlotOf(player), a, { skipNear = true })
			if r.ok then
				Tutorial.OnHarvested(player)
			end
			return r
		elseif action == "SetTileReadyNow" then
			local profile = Bridge.GetWritable(player)
			local t = profile and profile.farming.tiles[tostring(a)]
			if t then
				t.readyAt = Clock.Now()
				if t.more then -- a plant that stays: all its fruits
					t.adultAt = Clock.Now()
					for _, f in ipairs(t.more) do
						f.readyAt = Clock.Now()
					end
				end
				Crops.RenderFarm(player)
				return true
			end
			return false
		elseif action == "ClaimDaily" then
			return Social.ClaimDaily(player)
		elseif action == "ClaimTask" then
			return Social.ClaimTask(player, a)
		elseif action == "ClaimGuide" then
			return Social.ClaimGuide(player, a)
		elseif action == "TaskProgress" then -- (taskId, amount)
			Social.Task(player, a, b)
			return true
		elseif action == "ReturnCard" then -- (seconds away)
			return Social.ReturnCard(player, a)
		elseif action == "Tops" then
			return Social.Tops()
		elseif action == "Merge" then
			return Pets.Merge(player, a)
		elseif action == "Choose" then
			return Pets.Choose(player, a, b)
		elseif action == "AddPet" then -- (species): the same without the scene on the screen
			local id = Pets.GrantBought(player, a)
			Pets.RefreshFollowers(player)
			return id
		elseif action == "GivePet" then -- (species): a free Level 1 copy, for merge tests
			return Pets.GrantGift(player, a)
		elseif action == "RoleInvite" then -- (target Player, role)
			return typeof(a) == "Instance" and a:IsA("Player") and FarmRoles.Invite(player, a.UserId, b) or nil
		elseif action == "RoleAnswer" then -- (invite id, accept)
			return FarmRoles.Answer(player, a, b)
		elseif action == "RoleRevoke" then -- (target Player)
			return typeof(a) == "Instance" and a:IsA("Player") and FarmRoles.Revoke(player, a.UserId) or nil
		elseif action == "RoleOf" then -- (actor Player): the actor's role on this player's farm
			return typeof(a) == "Instance" and a:IsA("Player") and FarmRoles.RoleOf(player, a) or nil
		elseif action == "RoleDo" then -- Stage 23: (action, target Player or user id, role, owner Player): like the remote
			local target = if typeof(b) == "Instance" and b:IsA("Player") then b.UserId else b
			local owner = if typeof(d) == "Instance" and d:IsA("Player") then d.UserId else d
			return roleAction(player, a, target, c, owner)
		elseif action == "RoleOpenInvite" then -- the newest open invite to this player (its id)
			return FarmRoles.TestOpenInvite(player)
		elseif action == "RolePassTime" then -- (seconds): invites, gaps, "no thanks", sent away
			FarmRoles.TestPassTime(a)
			FarmRoles.Tick()
			Steal.Tick()
			return true
		elseif action == "RoleTick" then
			FarmRoles.Tick()
			FarmRoles.FlushNotes()
			return true
		elseif action == "RoleSnapshot" then
			return HttpService:JSONEncode(FarmRoles.Snapshot(player))
		elseif action == "SetRoleRaw" then -- (user id, role or nil): writes the saved role directly
			local profile = Bridge.GetWritable(player)
			if profile then
				profile.farming.roles[tostring(a)] = b
				FarmRoles.RefreshAttributes()
			end
			return profile ~= nil
		elseif action == "StealHold" then -- (plotId, tileIndex)
			Steal.HoldBegan(player, a, b)
			return true
		elseif action == "StealTry" then -- (plotId, tileIndex)
			return Steal.Try(player, a, b)
		elseif action == "StealBlocker" then -- (plotId)
			return type(a) == "number" and Steal.Blocker(player, FarmPlots.OwnerOf(a), a) or nil
		elseif action == "Strike" then
			return Steal.Strike(player)
		elseif action == "CombatAct" then -- (action, aim): the same path as the Combat remote
			return Combat.Act(player, a, b)
		elseif action == "Badges" then -- what was earned on this server
			return Badges.Earned
		elseif action == "SpecialUsed" then -- (species, value): when its power was last used
			local profile = Bridge.GetWritable(player)
			if profile then
				profile.farming.specials[a] = b
			end
			return profile ~= nil
		elseif action == "Tile" then -- (tileIndex, changes): sets fields of one saved plant ("nil" takes one away)
			local profile = Bridge.GetWritable(player)
			local tile = profile and profile.farming.tiles[tostring(a)]
			for k, v in pairs(if tile and type(b) == "table" then b else {}) do
				(tile :: any)[k] = if v == "nil" then nil else v
			end
			return tile
		elseif action == "DigUp" then
			return Crops.DigUp(player, a, b)
		elseif action == "TakeFruit" then -- (tileIndex): what a thief does; gives { fruit, plant stays }
			local fruit, stays = Crops.TakeFruit(player, tostring(a), Clock.Now())
			Crops.RenderFarm(player)
			return { fruit = fruit, stays = stays }
		elseif action == "GiveBack" then -- (tileIndex, fruit): the stolen fruit comes home
			local ok = Crops.GiveBack(player, a, b.crop, b, Clock.Now())
			Crops.RenderFarm(player)
			return ok
		elseif action == "SellPrice" then -- (crop, size, mutation): Coins for one, with this player's pets
			return Economy.PriceForTests(player, a, b, c)
		elseif action == "Surprise" then -- what the last Legendary or Mythic surprise told the screens
			return require(script.Parent.Combat.Surprises).Told
		elseif action == "CombatState" then
			return Combat.Debug(player)
		elseif action == "CombatSet" then -- ("health" | "bond" | "class" | "pet" | "cooldowns", value)
			return Combat.SetForTests(player, a, b)
		elseif action == "CombatPick" then -- (pick): the fighter stand, without the distance check
			Combat.Pick(player, a, nil)
			return Combat.Debug(player)
		elseif action == "Travel" then -- (where): the same path as the teleport buttons
			return Travel.Go(player, a)
		elseif action == "TravelReset" then -- forget the wait between teleports
			Travel.Forget(player)
			return true
		elseif action == "CombatYard" then
			return Combat.YardInfo()
		elseif action == "Ward" then
			return Steal.RaiseWard(player)
		elseif action == "StealTick" then
			Steal.Tick()
			return true
		elseif action == "IsCarrying" then
			return Steal.IsCarrying(player)
		elseif action == "PlotInfo" then
			return Steal.PlotInfo(FarmPlots.PlotOf(player))
		elseif action == "StealReset" then
			Steal.ResetForTests()
			Duels.ResetForTests()
			RaidRest.ResetForTests(player)
			return true
		elseif action == "BuyHarvester" then -- (species): the shop's buy, without the distance check
			return Pets.BuyHarvester(player, a)
		elseif action == "HarvesterStep" then -- (night, skipWait): one tick of the Harvester, now
			if b == true then
				Harvesters.SkipWaitForTests(player)
			end
			Harvesters.Step(player, a == true)
			return Harvesters.Status(player)
		elseif action == "HarvesterStatus" then
			return Harvesters.Status(player)
		elseif action == "HarvesterHold" then -- (on): the server's own tick leaves this player's Harvester alone
			harvesterHold[player] = a == true or nil
			return true
		elseif action == "HarvesterBagLimit" then -- (crops?): sets the bag limit; returns the one before
			local before = Config.Harvester.bagLimit
			if type(a) == "number" and a == a and a >= 1 then
				Config.Harvester.bagLimit = math.floor(a)
			end
			return before
		elseif action == "AutoHarvest" then -- (plotId, tileIndex): the Harvester's pull path, as this player
			return Crops.TryHarvest(player, a, b, { auto = {} })
		elseif action == "AutoPlant" then -- (plotId, tileIndex, cropId): the Harvester's replant path
			return Crops.TryPlant(player, a, b, c, {})
		elseif action == "Shop" then -- Stage 24B: (what, a, b) see Shop.TestApi
			return Shop.TestApi(a, player, b, c)
		elseif action == "Season" then -- (what, a, b) see Season.TestApi
			return Season.TestApi(a, player :: Player, b, c)
		elseif action == "Wear" then -- (slot, lookId): the real request path
			return Cosmetics.Wear(player :: Player, a, b)
		elseif action == "GiveLook" then
			local profile = Bridge.GetWritable(player :: Player)
			return profile and Cosmetics.Give(player :: Player, profile, a)
		elseif action == "GrowSpeed" then
			return Cosmetics.GrowSpeed(player :: Player)
		elseif action == "Code" then -- (text): the real redeem path
			return Codes.Redeem(player :: Player, a)
		elseif action == "CodeAdd" then -- (name, def): a test-only code
			Codes.AddForTests(a, b)
			return true
		elseif action == "CodeClean" then
			return Codes.Clean(a)
		elseif action == "MoonAt" then -- (unix time): { on, start, ends, next }
			local on, start, ends, nextAt = World.MoonAt(a)
			return { on, start, ends, if nextAt == math.huge then -1 else nextAt }
		elseif action == "WorldAt" then -- (unix time): night and moon at that time
			local w = World.At(a)
			return { night = w.night, moon = w.moon, phaseEnds = w.phaseEnds, moonEnds = w.moonEnds }
		elseif action == "Spy" then -- (on: true/false/nil = read): analytics calls made since
			if a ~= nil then
				Analytics.SpyForTests(a == true)
			end
			return Analytics.SpyRead()
		elseif action == "FlushCounts" then
			Analytics.FlushCounts()
			return true
		elseif action == "ResetProfile" then
			joined[player] = nil
			Duels.Forget(Combat, player)
			Arena.Forget(Combat, player)
			Steal.Forget(player)
			Combat.Forget(player)
			Travel.Forget(player)
			Harvesters.Forget(player)
			FarmPlots.Release(player)
			Expansion.Forget(player)
			local ok = Bridge.ResetTestProfile(player)
			if ok and type(a) == "string" then
				-- (record JSON): start from this saved record instead of a new player, so a
				-- test can load a save written by an older version
				local mock = ProfileStore.MockForTests()
				if mock then
					mock.Poke(ProfileStore.KeyFor(player.UserId), HttpService:JSONDecode(a))
				end
			end
			onPlayerAdded(player)
			return ok
		end
		return nil
	end
	h.Parent = ServerStorage
end
