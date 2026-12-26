--!nonstrict
-- D-152: two things your hands do on the farm. Picking: one press takes a ripe fruit of a plant that stays,
-- keep it down and you go on with the next ripe fruit around you. The shovel (the last place of the seed bar):
-- the plant under the pointer, or the one before you, gets a red ring; hold the button and it is dug up.
-- The server decides both (Pull.Pick, Crops.DigUp).
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local FarmLand = require(Shared:WaitForChild("FarmLand")) :: any
local SeedBar = require(script.Parent:WaitForChild("SeedBar")) :: any
local Sounds = require(script.Parent:WaitForChild("Sounds")) :: any

local M = {}
local player = Players.LocalPlayer
local REACH, AGAIN, DIG = 10, 0.27, 0.5 -- studs, seconds between two picks, seconds to hold the shovel button
local pickRemote: RemoteEvent
local digRemote: RemoteEvent
local mayHarvest: (Instance) -> boolean

local function root(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function lots(): { Instance }
	local map = Workspace:FindFirstChild("NightgardenMap")
	local d = map and map:FindFirstChild("CropFarmDistrict")
	return if d then d:GetChildren() else {}
end

------------------------------------------------------------------------------------------
-- Picking
------------------------------------------------------------------------------------------
local lastPick = 0
local holding: ProximityPrompt? = nil
local function pick(tile: Instance)
	lastPick = os.clock()
	pickRemote:FireServer(tile:GetAttribute("PlotId"), tile:GetAttribute("TileIndex"))
end
local function ripeNear(): Instance?
	local r = root()
	local best, found = REACH, nil
	for _, lot in ipairs(if r then lots() else {}) do
		if FarmLand.Outside(lot, (r :: BasePart).Position) <= 0 and mayHarvest(lot) then
			local folder = lot:FindFirstChild("PlantingTiles")
			for _, tile in ipairs(folder and folder:GetChildren() or {}) do
				if tile:GetAttribute("Fruits") and tile:GetAttribute("Ready") == true then
					local far = (tile.Position - (r :: BasePart).Position).Magnitude
					if far < best then
						best, found = far, tile
					end
				end
			end
		end
	end
	return found
end
local function down(prompt: ProximityPrompt): boolean
	return UserInputService:IsKeyDown(prompt.KeyboardKeyCode) or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, prompt.GamepadKeyCode)
end

------------------------------------------------------------------------------------------
-- The shovel
------------------------------------------------------------------------------------------
local ring: Part, spot: Part, prompt: ProximityPrompt, tool: Model? = nil :: any, nil :: any, nil :: any, nil
local aim: Instance? = nil

local function build()
	ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.12, 7, 7)
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Material, ring.Color, ring.Transparency = Enum.Material.Neon, Color3.fromRGB(255, 72, 72), 1
	ring.Parent = Workspace.CurrentCamera
	spot = Instance.new("Part")
	spot.Name = "DigHere"
	spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch, spot.Transparency, spot.Size = true, false, false, false, 1, Vector3.one
	prompt = Instance.new("ProximityPrompt")
	prompt.Name, prompt.ActionText, prompt.HoldDuration = "DigPrompt", "Dig up", DIG
	prompt.MaxActivationDistance, prompt.RequiresLineOfSight, prompt.Enabled = REACH + 4, false, false
	prompt.Parent = spot
	spot.Parent = Workspace
	prompt.Triggered:Connect(function()
		if aim then
			digRemote:FireServer(aim:GetAttribute("PlotId"), aim:GetAttribute("TileIndex"))
			Sounds.Play("plant", 0.8)
		end
	end)
end

local function dropTool()
	if tool then
		tool:Destroy()
		tool = nil
	end
end
local function holdTool()
	local c = player.Character
	local hand = c and (c:FindFirstChild("RightHand") or c:FindFirstChild("Right Arm")) :: BasePart?
	if tool and tool:GetAttribute("Hand") ~= nil and tool.Parent == c then
		return
	end
	dropTool()
	if not hand then
		return
	end
	local m = Instance.new("Model")
	m.Name = "Shovel"
	m:SetAttribute("Hand", true)
	local function add(size: Vector3, at: CFrame, color: Color3, material: Enum.Material)
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material = size, color, material
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
		p.CFrame = hand.CFrame * CFrame.new(0, -0.2, -0.4) * CFrame.Angles(math.rad(-70), 0, 0) * at
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = hand, p
		w.Parent = p
		p.Parent = m
	end
	add(Vector3.new(0.3, 4, 0.3), CFrame.new(0, 0.4, 0), Color3.fromRGB(168, 108, 60), Enum.Material.Wood)
	add(Vector3.new(1.1, 0.3, 0.35), CFrame.new(0, 2.4, 0), Color3.fromRGB(235, 80, 70), Enum.Material.SmoothPlastic)
	add(Vector3.new(1.3, 1.5, 0.2), CFrame.new(0, -2.2, 0), Color3.fromRGB(196, 206, 222), Enum.Material.Metal)
	add(Vector3.new(0.8, 0.5, 0.2), CFrame.new(0, -3.1, 0), Color3.fromRGB(196, 206, 222), Enum.Material.Metal)
	m.Parent = c
	tool = m
end

-- The plant that would be dug up: under the pointer, else the nearest one before you. Never a ripe one.
local function aimed(): Instance?
	local r = root()
	local lot: Instance? = nil
	for _, l in ipairs(if r then lots() else {}) do
		if l:GetAttribute("OwnerUserId") == player.UserId then
			lot = l
		end
	end
	if not r or not lot or FarmLand.Outside(lot, r.Position) > 0 then
		return nil
	end
	local at, wide = r.Position + r.CFrame.LookVector * 3, REACH
	local cam, base = Workspace.CurrentCamera, FarmLand.Frame(lot)
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and cam and base then
		local m = UserInputService:GetMouseLocation()
		local ray = cam:ViewportPointToRay(m.X, m.Y)
		if ray.Direction.Y < -0.02 then
			local hit = ray.Origin + ray.Direction * ((base.Position.Y + FarmLand.top + 1 - ray.Origin.Y) / ray.Direction.Y)
			if (hit - r.Position).Magnitude < REACH + 6 then
				at, wide = hit, 6
			end
		end
	end
	local folder, best, found = lot:FindFirstChild("PlantingTiles"), wide, nil
	for _, tile in ipairs(folder and folder:GetChildren() or {}) do
		if tile:GetAttribute("Crop") and (tile.Position - r.Position).Magnitude < REACH + 3 then
			local far = ((tile.Position - at) * Vector3.new(1, 0, 1)).Magnitude
			if far < best then
				best, found = far, tile
			end
		end
	end
	return found
end

function M.Start(may: (Instance) -> boolean)
	mayHarvest = may
	local remotes = Shared:WaitForChild("Remotes")
	pickRemote = remotes:WaitForChild("Pick") :: RemoteEvent
	digRemote = remotes:WaitForChild("Dig") :: RemoteEvent
	build()
	ProximityPromptService.PromptTriggered:Connect(function(p)
		local tile = p.Parent
		if p.Name == "HarvestPrompt" and tile and tile:GetAttribute("Fruits") then
			holding = p
			if os.clock() - lastPick >= AGAIN then
				pick(tile)
			end
		end
	end)
	ProximityPromptService.PromptTriggerEnded:Connect(function(p)
		if holding == p and not down(p) then
			holding = nil
		end
	end)
	local wait = 0
	RunService.Heartbeat:Connect(function(dt)
		if holding and os.clock() - lastPick >= AGAIN then
			if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch and not down(holding) then
				holding = nil
			else
				local tile = ripeNear()
				if tile then
					pick(tile)
				end
			end
		end
		wait += dt
		if wait >= 0.08 then
			wait = 0
			local on = SeedBar.Shovel() and player:GetAttribute("InCombat") ~= true and player:GetAttribute("InFight") ~= true and player:GetAttribute("CarryingFrom") == nil and player:GetAttribute("Downed") ~= true
			aim = if on then aimed() else nil
			if on then
				holdTool()
			else
				dropTool()
			end
			local ripe = aim ~= nil and aim:GetAttribute("Ready") == true
			prompt.Enabled = aim ~= nil and not ripe
			ring.Color = if ripe then Color3.fromRGB(150, 150, 160) else Color3.fromRGB(255, 72, 72)
			if aim then
				local crop = Config.Crops[aim:GetAttribute("Crop")]
				prompt.ObjectText = crop and crop.displayName or ""
				spot.CFrame = aim.CFrame * CFrame.new(0, 2.4, 0)
			end
		end
		if aim then
			ring.CFrame = aim.CFrame * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.pi / 2)
			local s = 7 + math.sin(os.clock() * 6) * 0.4
			ring.Size = Vector3.new(0.12, s, s)
			ring.Transparency = 0.45
		elseif ring.Transparency < 1 then
			ring.Transparency = 1
		end
	end)
end

return M
