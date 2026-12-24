--!nonstrict
-- D-137: a seed that somebody holds is seen: a small pouch in the crop's colour with a mini crop on top,
-- in the right hand of every player near you (server: the player attribute HeldSeed). Looks only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Here = script.Parent
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config")) :: any
local FarmView = require(Here:WaitForChild("FarmView")) :: any
local SeedBar = require(Here:WaitForChild("SeedBar")) :: any

local M = {}
local me = Players.LocalPlayer
local SEE = 110 -- studs
local HANDS = CFrame.new(0, -0.25, -0.75) -- before the hand
local shown: { [Player]: { model: Model, crop: string, hand: BasePart } } = {}

local function part(m: Model, size: Vector3, at: CFrame, color: Color3, material: Enum.Material)
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color, p.Material = size, at, color, material
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
end

local function build(crop: string, hand: BasePart): Model?
	local top = FarmView.Make(crop)
	if not top then
		return nil -- the models are still on their way
	end
	local m = Instance.new("Model")
	m.Name = "HeldSeed"
	local cloth = SeedBar.Color(crop):Lerp(Color3.fromRGB(120, 84, 52), 0.35)
	part(m, Vector3.new(0.95, 0.85, 0.8), CFrame.new(0, 0, 0), cloth, Enum.Material.Fabric)
	part(m, Vector3.new(0.72, 0.16, 0.6), CFrame.new(0, 0.48, 0), Color3.fromRGB(255, 214, 120), Enum.Material.SmoothPlastic)
	local high = top:GetExtentsSize().Y
	top:ScaleTo((top:GetAttribute("Base") or 1) * 1.15 / math.max(high, 0.1))
	top:PivotTo(CFrame.new(0, 0.55, 0))
	for _, p in ipairs(top:GetChildren()) do
		if p:IsA("BasePart") then
			p.Parent = m
		end
	end
	top:Destroy()
	local place = hand.CFrame * HANDS
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
			p.CFrame = place * p.CFrame
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = hand, p
			w.Parent = p
			p.Anchored = false
		end
	end
	m.Parent = Workspace.CurrentCamera
	return m
end

local function drop(player: Player)
	local s = shown[player]
	if s then
		shown[player] = nil
		s.model:Destroy()
	end
end

local function check(player: Player)
	local crop = if player == me then SeedBar.Held() or "" else player:GetAttribute("HeldSeed")
	local c = player.Character
	local hand = c and (c:FindFirstChild("RightHand") or c:FindFirstChild("Right Arm")) :: BasePart?
	local cam = Workspace.CurrentCamera
	local free = type(crop) == "string"
		and Config.GetCrop(crop) ~= nil
		and hand ~= nil
		and cam ~= nil
		and (hand.Position - cam.CFrame.Position).Magnitude < SEE
		and player:GetAttribute("CarryingFrom") == nil
		and player:GetAttribute("InDuel") ~= true
		and player:GetAttribute("BotFight") == nil
		and player:GetAttribute("Downed") ~= true
		and player:GetAttribute("InCombat") ~= true
		and (c :: Model):GetAttribute("InCombat") ~= true
		and (player ~= me or (player:GetAttribute("InFight") ~= true and player:GetAttribute("HatchScene") == nil))
	local s = shown[player]
	if s and (not free or s.crop ~= crop or s.hand ~= hand or not hand:IsDescendantOf(Workspace)) then
		drop(player)
		s = nil
	end
	if free and not s then
		local model = build(crop, hand :: BasePart)
		if model then
			shown[player] = { model = model, crop = crop, hand = hand :: BasePart }
			if player == me then
				FarmView.Burst((hand :: BasePart).Position, SeedBar.Color(crop), "light", 6)
			end
		end
	end
end

function M.Start()
	SeedBar.OnChange(function()
		check(me)
	end)
	Players.PlayerRemoving:Connect(drop)
	task.spawn(function()
		while true do
			for _, player in ipairs(Players:GetPlayers()) do
				check(player)
			end
			task.wait(0.3)
		end
	end)
end

return M
