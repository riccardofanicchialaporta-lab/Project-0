--!strict
-- Shows farming feedback and hides planting prompts the player can't use.
-- Cosmetic only: the server re-checks everything when a prompt is used.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local notice = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Farming"):WaitForChild("FarmingNotice") :: RemoteEvent

notice.OnClientEvent:Connect(function(text: string)
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = "Farm", Text = text, Duration = 4 })
	end)
end)

local function lotOf(tile: Instance): Instance?
	local folder = tile.Parent
	return folder and folder.Parent
end

local function refresh(prompt: ProximityPrompt)
	local tile = prompt.Parent
	if not tile then
		return
	end
	local lot = lotOf(tile)
	local mine = lot ~= nil and lot:GetAttribute("OwnerUserId") == player.UserId
	prompt.Enabled = mine and tile:GetAttribute("Occupied") ~= true
end

local function watch(prompt: Instance)
	if not prompt:IsA("ProximityPrompt") or prompt.Name ~= "PlantPrompt" then
		return
	end
	local tile = prompt.Parent :: Instance
	local lot = lotOf(tile)
	refresh(prompt)
	tile:GetAttributeChangedSignal("Occupied"):Connect(function()
		refresh(prompt)
	end)
	if lot then
		lot:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
			refresh(prompt)
		end)
	end
end

local district = workspace:WaitForChild("NightgardenMap"):WaitForChild("CropFarmDistrict")
for _, d in ipairs(district:GetDescendants()) do
	watch(d)
end
district.DescendantAdded:Connect(watch)
