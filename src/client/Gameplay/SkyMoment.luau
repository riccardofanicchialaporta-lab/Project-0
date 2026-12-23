--!nonstrict
-- Somebody hatched a Mythic pet: for a few seconds it rises over the horizon, as big as a mountain, with one
-- line of words. Everybody on the server sees it. Calm: no flash, no shaking, nothing over the middle of the
-- screen. During a fight it waits; the hatcher sees it after their own hatching scene.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Here = script.Parent
local ClientSettings = require(Here:WaitForChild("ClientSettings"))
local FightScreen = require(Here:WaitForChild("Combat"):WaitForChild("FightScreen"))
local PetKit = require(Here:WaitForChild("Looks"):WaitForChild("PetKit"))
local PetLooks = require(Here.Looks:WaitForChild("PetLooks"))
local UiKit = require(Here:WaitForChild("UiKit"))
local Remotes = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Remotes")

local M = {}
local player = Players.LocalPlayer
local new = UiKit.New
local SECONDS, FAR, TALL = 6, 300, 84
local gui = nil
local running = false

local function smooth(k)
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

local function words(name, pet)
	if gui then
		gui:Destroy()
	end
	gui = new("ScreenGui", { Name = "NG_SkyMoment", ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 6 }, player:WaitForChild("PlayerGui"))
	local holder = new("Frame", { Name = "Words", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -90), Size = UDim2.fromOffset(520, 74) }, gui)
	local scale = new("UIScale", { Scale = math.clamp(workspace.CurrentCamera.ViewportSize.X / 900, 0.62, 1) }, holder)
	UiKit.Text(holder, name .. " hatched", 20, { TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
	UiKit.Text(holder, string.upper(pet), 34, { Position = UDim2.fromOffset(0, 26), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Color3.fromRGB(255, 140, 175), TextScaled = false }, true)
	UiKit.Tween(holder, 0.6, { Position = UDim2.new(0.5, 0, 0, 58) }, Enum.EasingStyle.Quint)
	return holder, scale
end

-- `hold`: for pictures, it stands still at this second
function M.Show(fx, hold)
	if running then
		return
	end
	running = true
	local holder = words(tostring(fx.name), tostring(fx.pet))
	local folder = new("Folder", { Name = "NG_SkyMomentWorld" }, workspace)
	local connection
	local function over()
		if connection then
			connection:Disconnect()
		end
		folder:Destroy()
		if gui then
			gui:Destroy()
			gui = nil
		end
		running = false
	end
	local camera = workspace.CurrentCamera
	if not PetLooks.Looks[fx.species] or ClientSettings.Get("lowEffects") == true or not camera then
		task.delay(SECONDS, over) -- only the words
		return SECONDS
	end
	local pet = PetLooks.Build(fx.species, 1, fx.variant)
	pet:ScaleTo(pet:GetScale() * TALL / 10)
	for _, p in ipairs(pet:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		end
	end
	pet.Parent = folder
	local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.05 then look.Unit else -Vector3.zAxis
	local right = look:Cross(Vector3.yAxis)
	local eye = camera.CFrame.Position
	local base = eye + (look * 0.98 + right * 0.2).Unit * FAR
	-- a wheel of slow golden rays behind it
	local rays = {}
	for i = 1, 12 do
		local p = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = if i % 2 == 0 then Color3.fromRGB(255, 226, 130) else Color3.fromRGB(255, 160, 190), Size = Vector3.new(if i % 2 == 0 then 9 else 6, 60, 1), Transparency = 1 }, folder)
		rays[i] = p
	end
	local t0 = os.clock()
	connection = RunService.RenderStepped:Connect(function()
		local t = hold or os.clock() - t0
		if t > SECONDS then
			over()
			return
		end
		local up = smooth(t / 1.6) * (1 - smooth((t - SECONDS + 1.3) / 1.3))
		local at = base + Vector3.yAxis * (-TALL - 30 + (TALL + 42) * up)
		local to = (eye - at) * Vector3.new(1, 0, 1)
		PetKit.Pose(pet, CFrame.lookAlong(at, -to.Unit) * CFrame.Angles(0, 0.45, 0), t, 0)
		local centre = at + Vector3.yAxis * TALL * 0.55 - to.Unit * 45
		for i, p in ipairs(rays) do
			local a = i / 12 * 2 * math.pi + t * 0.16
			p.CFrame = CFrame.lookAlong(centre, to.Unit) * CFrame.Angles(0, 0, a) * CFrame.new(0, 84, 0)
			p.Transparency = 1 - 0.55 * up
		end
		if t > SECONDS - 0.7 and holder.Parent then
			holder.Position = UDim2.new(0.5, 0, 0, 58 - 160 * smooth((t - SECONDS + 0.7) / 0.7))
		end
	end)
	return SECONDS
end

function M.Start()
	Remotes:WaitForChild("Reveal").OnClientEvent:Connect(function(fx)
		if type(fx) ~= "table" or fx.kind ~= "mythic" or type(fx.name) ~= "string" or type(fx.pet) ~= "string" then
			return
		end
		task.spawn(function()
			if fx.userId == player.UserId then
				task.wait(1) -- their own scene starts now; the sky keeps the secret until it is over
			end
			local stop = os.clock() + 90
			while (workspace:FindFirstChild("NG_HatchScene") or running) and os.clock() < stop do
				task.wait(0.3)
			end
			if os.clock() < stop then
				FightScreen.After("mythicSky", function()
					return M.Show(fx)
				end)
			end
		end)
	end)
end

return M
