--!strict
-- Brings the straw dummies to life on this screen (D-100): normal standing, the raised
-- guard, lying down and getting up. The server only says what a dummy is doing (attributes
-- "Pose" = "stand" | "air" | "down" and "Blocking"); which clip that is, is decided here.
-- Being hit and swinging are played by CombatFx, at the moment of the hit.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config")) :: any

local FxDummies = {}

local TRIES = 20 -- the rig and the clips can arrive a little after the dummy itself
local TRY_GAP = 0.5

local started = false
local bound: { [Model]: { RBXScriptConnection } } = {}

local function watch(model: Model, Anims: any)
	if bound[model] then
		return
	end
	local dummies: any = Config.Combat and Config.Combat.dummies
	-- the server already lays the whole body down: a lying clip on top would turn it twice
	-- (an Arena bot's root stays upright, like a player's)
	local lies = dummies ~= nil and dummies.rootLies == true and model:GetAttribute("Bot") == nil
	local lastPose = "stand"

	local function update(): boolean
		local value = model:GetAttribute("Pose")
		local pose = if type(value) == "string" then value else "stand"
		local before = lastPose
		lastPose = pose
		if pose ~= "stand" then
			Anims.StopOn(model, "StandIdle", 0.05)
			Anims.StopOn(model, "Block", 0.05)
			if pose == "down" and before ~= "down" and not lies then
				Anims.DownOn(model)
			end
			return true
		end
		if before ~= "stand" and not lies then
			Anims.StopOn(model, "KnockedDown", 0.1)
			Anims.PlayOn(model, "GetUp", 0.1)
		end
		if model:GetAttribute("Blocking") == true then
			return Anims.PlayOn(model, "Block", 0.1)
		end
		Anims.StopOn(model, "Block", 0.1)
		return Anims.PlayOn(model, "StandIdle", 0.2)
	end

	bound[model] = {
		model:GetAttributeChangedSignal("Pose"):Connect(update),
		model:GetAttributeChangedSignal("Blocking"):Connect(update),
	}
	task.spawn(function()
		for _ = 1, TRIES do
			if not bound[model] or update() then
				return
			end
			task.wait(TRY_GAP)
		end
	end)
end

function FxDummies.Start(Anims: any)
	if started or not Anims then
		return
	end
	started = true
	local function add(item: Instance)
		if item:IsA("Model") then
			watch(item, Anims)
		end
	end
	CollectionService:GetInstanceAddedSignal("CombatDummy"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("CombatDummy"):Connect(function(item)
		local connections = bound[item :: any]
		if connections then
			bound[item :: any] = nil
			for _, connection in ipairs(connections) do
				connection:Disconnect()
			end
		end
	end)
	for _, item in ipairs(CollectionService:GetTagged("CombatDummy")) do
		add(item)
	end
end

return FxDummies
