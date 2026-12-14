--!strict
-- Stage 3 farming entry point: assigns farms, grants starter seeds, handles planting prompts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local sharedFarming = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Farming")
local CropDefinitions = require(sharedFarming.CropDefinitions)
local Adapter = require(script.Parent.FarmingDataAdapter)
local FarmPlots = require(script.Parent.FarmPlots)
local Planting = require(script.Parent.Planting)

-- server -> client feedback only; there is no client -> server remote
local notice = sharedFarming:FindFirstChild("FarmingNotice") :: RemoteEvent?
if not notice then
	local r = Instance.new("RemoteEvent")
	r.Name = "FarmingNotice"
	r.Parent = sharedFarming
	notice = r
end

local function tell(player: Player, text: string)
	(notice :: RemoteEvent):FireClient(player, text)
end

-- Seed count on the player, so a HUD (Stage 2's shell) can show it. Display only.
local function publishSeeds(player: Player)
	local data = Adapter.Get(player)
	local crop = CropDefinitions.FirstCrop
	player:SetAttribute("Seeds_" .. crop, data and (data.seeds[crop] or 0) or 0)
end

FarmPlots.BuildAllTiles()

local function onPlayerAdded(player: Player)
	local data, readOnly = Adapter.Load(player)
	if player.Parent ~= Players then
		Adapter.Release(player)
		return
	end
	if not readOnly and not data.starterSeedsGranted then
		for cropId, n in pairs(CropDefinitions.StarterSeeds) do
			data.seeds[cropId] = (data.seeds[cropId] or 0) + n
		end
		data.starterSeedsGranted = true
		Adapter.MarkDirty(player)
		Adapter.Save(player)
	end
	publishSeeds(player)
	local plotId = FarmPlots.Assign(player)
	if not plotId then
		tell(player, "All farms on this server are taken. You can still explore.")
		return
	end
	FarmPlots.RenderFarm(plotId, data.tiles)
	player:SetAttribute("CropPlotId", plotId)
	local crop = CropDefinitions.FirstCrop
	local msg = string.format("Your farm: Crop Plot %02d. %s seeds: %d", plotId, crop, data.seeds[crop] or 0)
	if readOnly then
		msg ..= " (farm data failed to load: planting paused)"
	elseif not Adapter.IsPersistent() then
		msg ..= " (test mode: progress is not saved)"
	end
	tell(player, msg)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(player)
	FarmPlots.Release(player)
	Planting.Forget(player)
	Adapter.Release(player)
end)

game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, player)
	if prompt.Name ~= "PlantPrompt" then
		return
	end
	local tile = prompt.Parent
	if not tile or not tile:IsA("BasePart") then
		return
	end
	local result = Planting.TryPlant(player, tile:GetAttribute("PlotId"), tile:GetAttribute("TileIndex"), CropDefinitions.FirstCrop)
	if result.ok then
		publishSeeds(player)
	end
	tell(player, result.message)
end)

-- Studio-only test harness. Lives in ServerStorage, which clients cannot see or call.
if RunService:IsStudio() then
	local hook = Instance.new("BindableFunction")
	hook.Name = "FarmingTestHook"
	hook.OnInvoke = function(action: string, player: Player, ...: any): any
		if action == "TryPlant" then
			local r = Planting.TryPlant(player, ...)
			if r.ok then
				publishSeeds(player)
			end
			return r
		elseif action == "Data" then
			local d = Adapter.Get(player)
			return d and HttpService:JSONEncode(d) or nil
		elseif action == "Persistent" then
			return Adapter.IsPersistent()
		elseif action == "Rejoin" then
			-- same steps as leaving and joining again (same server)
			FarmPlots.Release(player)
			Planting.Forget(player)
			Adapter.Release(player)
			onPlayerAdded(player)
			return FarmPlots.PlotOf(player)
		end
		return nil
	end
	hook.Parent = game:GetService("ServerStorage")
end
