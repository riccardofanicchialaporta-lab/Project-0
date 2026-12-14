--!strict
-- Client side of the gameplay stages: shows notices, a simple native HUD (Coins, seeds,
-- level/XP, Welcome Boost, next reward), the crop inventory with favourites, the farm
-- expansion confirmation dialog, and which planting prompts apply to this player.
-- Display only: every action is decided by the server. Placeholder UI (no ForgeGUI).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Remotes")
local NoticeRemote = Remotes:WaitForChild("Notice") :: RemoteEvent
local StateRemote = Remotes:WaitForChild("State") :: RemoteEvent
local OfferRemote = Remotes:WaitForChild("ExpansionOffer") :: RemoteEvent
local FavoriteRemote = Remotes:WaitForChild("ToggleFavorite") :: RemoteEvent
local AnswerRemote = Remotes:WaitForChild("ExpansionAnswer") :: RemoteEvent
local PetActionRemote = Remotes:WaitForChild("PetAction") :: RemoteEvent
local PetHatchedRemote = Remotes:WaitForChild("PetHatched") :: RemoteEvent
local OpenPanelRemote = Remotes:WaitForChild("OpenPanel") :: RemoteEvent

------------------------------------------------------------------------------------------
-- Notices
------------------------------------------------------------------------------------------
local function notify(text: string)
	for _ = 1, 10 do
		local ok = pcall(function()
			StarterGui:SetCore("SendNotification", { Title = "Nightgarden", Text = text, Duration = 6 })
		end)
		if ok then
			return
		end
		task.wait(0.5)
	end
end
NoticeRemote.OnClientEvent:Connect(function(text)
	if type(text) == "string" then
		notify(text)
	end
end)

------------------------------------------------------------------------------------------
-- Prompts: show only the ones that apply to this player's own farm.
------------------------------------------------------------------------------------------
local function refreshPrompts()
	local district = workspace:FindFirstChild("NightgardenMap")
	district = district and district:FindFirstChild("CropFarmDistrict")
	if not district then
		return
	end
	local myPlot = player:GetAttribute("CropPlotId")
	for _, lot in ipairs(district:GetChildren()) do
		local tiles = lot:FindFirstChild("PlantingTiles")
		if tiles then
			local mine = myPlot ~= nil and lot:GetAttribute("PlotId") == myPlot
			for _, tile in ipairs(tiles:GetChildren()) do
				local plant = tile:FindFirstChild("PlantPrompt") :: ProximityPrompt?
				local harvest = tile:FindFirstChild("HarvestPrompt") :: ProximityPrompt?
				local unlocked = tile:GetAttribute("Unlocked") == true
				if plant then
					plant.Enabled = mine and unlocked and tile:GetAttribute("Occupied") ~= true
				end
				if harvest then
					harvest.Enabled = mine and unlocked and tile:GetAttribute("Ready") == true
				end
			end
		end
	end
end
task.spawn(function()
	while true do
		refreshPrompts()
		task.wait(0.4)
	end
end)

------------------------------------------------------------------------------------------
-- HUD
------------------------------------------------------------------------------------------
local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local i = Instance.new(className)
	for k, v in pairs(props) do
		(i :: any)[k] = v
	end
	if parent then
		i.Parent = parent
	end
	return i
end

local gui = make("ScreenGui", { Name = "GameplayHUD", ResetOnSpawn = false, IgnoreGuiInset = false }, player:WaitForChild("PlayerGui"))

local panel = make("Frame", {
	Name = "Panel",
	Position = UDim2.new(0, 12, 0, 12),
	Size = UDim2.new(0, 270, 0, 176),
	BackgroundColor3 = Color3.fromRGB(20, 26, 34),
	BackgroundTransparency = 0.2,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, panel)
make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8) }, panel)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, panel)

local function line(order: number, size: number?): TextLabel
	return make("TextLabel", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, size or 18),
		BackgroundTransparency = 1,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamMedium,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		Text = "",
	}, panel)
end

local coinsLabel = line(1)
coinsLabel.Font = Enum.Font.GothamBold
coinsLabel.TextColor3 = Color3.fromRGB(255, 215, 90)
local seedsLabel = line(2)
local levelLabel = line(3)
local barBack = make("Frame", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = Color3.fromRGB(60, 66, 80), BorderSizePixel = 0 }, panel)
local barFill = make("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(120, 200, 255), BorderSizePixel = 0 }, barBack)
local rewardLabel = line(5, 30)
rewardLabel.TextSize = 13
rewardLabel.TextColor3 = Color3.fromRGB(200, 210, 225)
local boostLabel = line(6)
boostLabel.TextColor3 = Color3.fromRGB(140, 255, 160)
local workerLabel = line(7, 30)
workerLabel.TextSize = 13
workerLabel.TextColor3 = Color3.fromRGB(255, 200, 140)

local invButton = make("TextButton", {
	Name = "InventoryButton",
	Position = UDim2.new(0, 12, 0, 194),
	Size = UDim2.new(0, 130, 0, 30),
	BackgroundColor3 = Color3.fromRGB(60, 90, 60),
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	Text = "Crops (0)",
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 6) }, invButton)

local invFrame = make("ScrollingFrame", {
	Name = "Inventory",
	Position = UDim2.new(0, 12, 0, 230),
	Size = UDim2.new(0, 300, 0, 240),
	BackgroundColor3 = Color3.fromRGB(20, 26, 34),
	BackgroundTransparency = 0.15,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollBarThickness = 6,
	Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, invFrame)
make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6) }, invFrame)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, invFrame)

------------------------------------------------------------------------------------------
-- Stage 8/9: pet collection panel (equip / unequip / lock). Display only: every button just
-- asks the server, which checks ownership, slots and rate limits.
------------------------------------------------------------------------------------------
local petButton = make("TextButton", {
	Name = "PetsButton",
	Position = UDim2.new(0, 152, 0, 194),
	Size = UDim2.new(0, 130, 0, 30),
	BackgroundColor3 = Color3.fromRGB(110, 70, 120),
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	Text = "Pets (0)",
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 6) }, petButton)
local petFrame = make("ScrollingFrame", {
	Name = "PetCollection",
	Position = UDim2.new(0, 12, 0, 230),
	Size = UDim2.new(0, 340, 0, 260),
	BackgroundColor3 = Color3.fromRGB(26, 20, 34),
	BackgroundTransparency = 0.15,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollBarThickness = 6,
	Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, petFrame)
make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6) }, petFrame)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, petFrame)

invButton.MouseButton1Click:Connect(function()
	invFrame.Visible = not invFrame.Visible
	if invFrame.Visible then
		petFrame.Visible = false
	end
end)
petButton.MouseButton1Click:Connect(function()
	petFrame.Visible = not petFrame.Visible
	if petFrame.Visible then
		invFrame.Visible = false
	end
end)
OpenPanelRemote.OnClientEvent:Connect(function(which)
	if which == "Pets" then
		petFrame.Visible = true
		invFrame.Visible = false
	end
end)

local EFFECT_NAMES = {
	growth = "faster growth",
	size = "bigger crops",
	yield = "chance of +1 crop",
	mutation = "more mutations",
	sell = "higher sale value",
}

local function smallButton(parent: Instance, text: string, x: number, w: number, color: Color3): TextButton
	local b = make("TextButton", {
		Position = UDim2.new(1, x, 0, 2),
		Size = UDim2.new(0, w, 0, 26),
		BackgroundColor3 = color,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		Text = text,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
	return b
end

-- Rebuilt only when something it shows changes: state pushes arrive every second while the
-- Welcome Boost runs, and rebuilding each time would swallow clicks on the buttons.
local lastPetSignature = ""
local function renderPets(s: { [string]: any })
	local parts = { tostring(s.equippedCount), tostring(s.petSlots), tostring(s.maxPets) }
	for _, p in ipairs(s.pets or {}) do
		table.insert(parts, string.format("%s:%s:%s:%s:%s", p.id, tostring(p.level), tostring(p.locked), tostring(p.equipped), tostring(p.name)))
	end
	local signature = table.concat(parts, "|")
	if signature == lastPetSignature then
		return
	end
	lastPetSignature = signature
	for _, c in ipairs(petFrame:GetChildren()) do
		if c:IsA("Frame") or c:IsA("TextLabel") then
			c:Destroy()
		end
	end
	make("TextLabel", {
		LayoutOrder = 0,
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		TextColor3 = Color3.fromRGB(230, 210, 255),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.format("Equipped %d / %d · Hatch eggs at the Egg / Pet Shop", s.equippedCount or 0, s.petSlots or 0),
	}, petFrame)
	local pets = s.pets or {}
	if #pets == 0 then
		make("TextLabel", {
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(200, 200, 200),
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextWrapped = true,
			Text = "No pets yet. Buy and hatch a Meadow Egg at the Egg / Pet Shop (south of the plaza).",
		}, petFrame)
		return
	end
	for i, pet in ipairs(pets) do
		local row = make("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 }, petFrame)
		local effect = string.format("+%d%% %s", math.floor(pet.value * 100 + 0.5), EFFECT_NAMES[pet.effect] or pet.effect)
		make("TextLabel", {
			Size = UDim2.new(1, -118, 1, 0),
			BackgroundTransparency = 1,
			TextColor3 = pet.equipped and Color3.fromRGB(170, 255, 170) or Color3.new(1, 1, 1),
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Text = string.format("%s · %s %s\n%s", pet.name, pet.rarity, pet.role, effect),
		}, row)
		local id = pet.id
		local eq = smallButton(row, pet.equipped and "Unequip" or "Equip", -114, 76, pet.equipped and Color3.fromRGB(110, 70, 60) or Color3.fromRGB(50, 120, 70))
		eq.MouseButton1Click:Connect(function()
			PetActionRemote:FireServer(pet.equipped and "unequip" or "equip", id)
		end)
		local lock = smallButton(row, pet.locked and "🔒" or "🔓", -34, 32, pet.locked and Color3.fromRGB(160, 120, 30) or Color3.fromRGB(70, 70, 80))
		lock.MouseButton1Click:Connect(function()
			PetActionRemote:FireServer("lock", id)
		end)
	end
end

-- hatch announcement (placeholder: a banner, no animation yet)
local hatchBanner = make("TextLabel", {
	Name = "HatchBanner",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.35, 0),
	Size = UDim2.new(0, 420, 0, 60),
	BackgroundColor3 = Color3.fromRGB(40, 30, 60),
	BackgroundTransparency = 0.1,
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold,
	TextSize = 24,
	Visible = false,
	Text = "",
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, hatchBanner)
local hatchToken = 0
PetHatchedRemote.OnClientEvent:Connect(function(info)
	if type(info) ~= "table" then
		return
	end
	hatchToken += 1
	local mine = hatchToken
	hatchBanner.Text = string.format("You hatched a %s %s!", tostring(info.rarity), tostring(info.name))
	hatchBanner.Visible = true
	task.delay(3, function()
		if hatchToken == mine then
			hatchBanner.Visible = false
		end
	end)
end)

local function renderInventory(items: { any })
	for _, c in ipairs(invFrame:GetChildren()) do
		if c:IsA("Frame") or (c:IsA("TextLabel") and c.Name == "Empty") then
			c:Destroy()
		end
	end
	if #items == 0 then
		make("TextLabel", {
			Name = "Empty",
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(200, 200, 200),
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextWrapped = true,
			Text = "No crops yet. Harvest ripe crops, then sell them at the Market Square.",
		}, invFrame)
		return
	end
	for i, item in ipairs(items) do
		local row = make("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1 }, invFrame)
		local desc = item.crop
		local extra = {}
		if item.size ~= "Normal" then
			table.insert(extra, item.size)
		end
		if item.mutation ~= "None" then
			table.insert(extra, item.mutation)
		end
		if #extra > 0 then
			desc ..= " (" .. table.concat(extra, ", ") .. ")"
		end
		make("TextLabel", {
			Size = UDim2.new(1, -36, 1, 0),
			BackgroundTransparency = 1,
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = string.format("%d× %s · %d each", item.count, desc, item.unitValue),
		}, row)
		local star = make("TextButton", {
			Position = UDim2.new(1, -30, 0, 0),
			Size = UDim2.new(0, 28, 0, 28),
			BackgroundColor3 = item.favorite and Color3.fromRGB(200, 160, 30) or Color3.fromRGB(70, 70, 80),
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 16,
			Text = item.favorite and "★" or "☆",
		}, row)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, star)
		local key = item.key
		star.MouseButton1Click:Connect(function()
			FavoriteRemote:FireServer(key)
		end)
	end
end

local lastBoost = 0
StateRemote.OnClientEvent:Connect(function(s)
	if type(s) ~= "table" then
		return
	end
	coinsLabel.Text = string.format("Coins: %d", s.coins or 0)
	local seedParts = {}
	for crop, n in pairs(s.seeds or {}) do
		table.insert(seedParts, string.format("%s seeds: %d", crop, n))
	end
	seedsLabel.Text = #seedParts > 0 and table.concat(seedParts, " · ") or "No seeds"
	if s.maxLevel then
		levelLabel.Text = string.format("Level %d (max)", s.level)
		barFill.Size = UDim2.new(1, 0, 1, 0)
	else
		levelLabel.Text = string.format("Level %d · XP %d / %d", s.level, s.xp, s.xpToNext)
		barFill.Size = UDim2.new(math.clamp(s.xp / math.max(1, s.xpToNext), 0, 1), 0, 1, 0)
	end
	if s.nextRewardLevel then
		rewardLabel.Text = string.format("Next reward at Level %d: %s", s.nextRewardLevel, s.nextRewardText or "")
	else
		rewardLabel.Text = ""
	end
	lastBoost = s.boostRemaining or 0
	if lastBoost > 0 then
		boostLabel.Text = string.format("Welcome Boost: %d:%02d left", lastBoost // 60, math.floor(lastBoost) % 60)
		boostLabel.Visible = true
	else
		boostLabel.Visible = false
	end
	if s.readOnly then
		boostLabel.Text = "Data not loaded: changes paused"
		boostLabel.TextColor3 = Color3.fromRGB(255, 120, 120)
		boostLabel.Visible = true
	end
	local total = 0
	for _, item in ipairs(s.inventory or {}) do
		total += item.count
	end
	invButton.Text = string.format("Crops (%d)", total)
	renderInventory(s.inventory or {})
	petButton.Text = string.format("Pets (%d)", #(s.pets or {}))
	local effects = s.workerEffects or {}
	workerLabel.Text = #effects > 0 and ("Worker pets: " .. table.concat(effects, ", ")) or "Worker pets: none equipped"
	renderPets(s)
end)

------------------------------------------------------------------------------------------
-- Farm expansion confirmation dialog
------------------------------------------------------------------------------------------
local dialog = make("Frame", {
	Name = "ExpansionDialog",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0, 340, 0, 170),
	BackgroundColor3 = Color3.fromRGB(24, 30, 40),
	Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, dialog)
local dialogText = make("TextLabel", {
	Position = UDim2.new(0, 14, 0, 12),
	Size = UDim2.new(1, -28, 0, 96),
	BackgroundTransparency = 1,
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamMedium,
	TextSize = 16,
	TextWrapped = true,
	Text = "",
}, dialog)
local function dialogButton(text: string, x: number, color: Color3): TextButton
	local b = make("TextButton", {
		Position = UDim2.new(x, x < 0.5 and 14 or -14, 1, -50),
		AnchorPoint = Vector2.new(x < 0.5 and 0 or 1, 0),
		Size = UDim2.new(0.5, -21, 0, 38),
		BackgroundColor3 = color,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		Text = text,
	}, dialog)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
	return b
end
local buyButton = dialogButton("Buy", 0, Color3.fromRGB(50, 130, 70))
local cancelButton = dialogButton("Cancel", 1, Color3.fromRGB(110, 60, 60))
local currentOffer: string? = nil

local function answer(accept: boolean)
	local id = currentOffer
	currentOffer = nil
	dialog.Visible = false
	if id then
		AnswerRemote:FireServer(id, accept)
	end
end
buyButton.MouseButton1Click:Connect(function()
	answer(true)
end)
cancelButton.MouseButton1Click:Connect(function()
	answer(false)
end)

OfferRemote.OnClientEvent:Connect(function(offer)
	if type(offer) ~= "table" or type(offer.offerId) ~= "string" then
		return
	end
	currentOffer = offer.offerId
	dialogText.Text = string.format(
		"Buy %s for %d Coins?\nAdds %d planting tiles. Your crops are kept.",
		tostring(offer.name),
		tonumber(offer.coins) or 0,
		tonumber(offer.addedTiles) or 0
	)
	dialog.Visible = true
	local id = offer.offerId
	task.delay(tonumber(offer.seconds) or 30, function()
		if currentOffer == id then
			currentOffer = nil
			dialog.Visible = false
		end
	end)
end)
