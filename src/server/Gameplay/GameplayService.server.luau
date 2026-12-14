--!strict
-- Entry point for the gameplay stages (3–7). Wires players, prompts, remotes and the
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
local Progression = require(Gameplay.Progression.Progression)
local Economy = require(Gameplay.Economy.Economy)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local Crops = require(Gameplay.Farming.Crops)
local Expansion = require(Gameplay.Farming.Expansion)

local SERVICE_PROMPT_RANGE = 12

FarmPlots.BuildAllTiles()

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
	local seedPad = servicePad("SeedShop")
	if seedPad then
		local crop = Config.Crops[Config.FirstCrop]
		for i, amount in ipairs(Config.SeedShopAmounts) do
			local prompt = servicePrompt(
				seedPad,
				"BuySeeds_" .. amount,
				string.format("Buy %d (%d Coins)", amount, crop.seedPrice * amount),
				crop.displayName .. " seeds",
				"BuySeeds",
				{ Crop = crop.id, Amount = amount }
			)
			prompt.KeyboardKeyCode = i == 1 and Enum.KeyCode.E or Enum.KeyCode.R
			prompt.GamepadKeyCode = i == 1 and Enum.KeyCode.ButtonX or Enum.KeyCode.ButtonY
			prompt.UIOffset = Vector2.new(0, (i - 1) * 72)
		end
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
		nextExpansion = nextTier and { name = nextTier.name, level = nextTier.level, coins = nextTier.coins } or nil,
		plotId = FarmPlots.PlotOf(player),
		readOnly = Bridge.IsReadOnly(player),
		persistent = Bridge.IsPersistent(),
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

	local plotId = FarmPlots.Assign(player)
	if plotId then
		player:SetAttribute("CropPlotId", plotId)
		FarmPlots.ApplyExpansion(plotId, profile.farming.expansionTier)
		Crops.RenderFarm(player)
	end
	joined[player] = true
	pushState(player)

	local notes = {}
	if plotId then
		table.insert(notes, string.format("Your farm is Crop Plot %d.", plotId))
	else
		table.insert(notes, "All farms on this server are taken; you can still explore.")
	end
	if readOnly then
		table.insert(notes, "Your saved data couldn't load, so changes are paused. Try rejoining.")
	elseif not Bridge.IsPersistent() then
		table.insert(notes, "(Test mode: progress is not saved.)")
	end
	Net.Tell(player, table.concat(notes, " "))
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
	Net.Forget(player)
	Bridge.Release(player)
end)

------------------------------------------------------------------------------------------
-- Prompts: everything is re-checked on the server; the prompt only says what was asked.
------------------------------------------------------------------------------------------
local function report(player: Player, result: { ok: boolean, code: string, message: string })
	if result.message ~= "" and result.code ~= "rate_limited" then
		Net.Tell(player, result.message)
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
			report(player, Crops.TryPlant(player, plotId, index, Config.FirstCrop))
		elseif prompt.Name == "HarvestPrompt" then
			report(player, Crops.TryHarvest(player, plotId, index))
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
	if kind == "BuySeeds" then
		report(player, Economy.BuySeeds(player, prompt:GetAttribute("Crop"), prompt:GetAttribute("Amount")))
	elseif kind == "SellAll" then
		report(player, Economy.SellAll(player))
	elseif kind == "ExpandFarm" then
		report(player, Expansion.RequestOffer(player))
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
task.spawn(function()
	while true do
		task.wait(1)
		local now = os.clock()
		local dt = now - lastTick
		lastTick = now
		for player in pairs(joined) do
			Progression.TickBoost(player, dt)
			Crops.RenderFarm(player)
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
			return Economy.BuySeeds(player, a, b)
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
