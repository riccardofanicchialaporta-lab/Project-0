--!strict
-- Client side of the gameplay stages: notices, a native HUD (next step, Coins, seeds,
-- level/XP, Welcome Boost, next reward, Worker pets, next expansion), floating +Coins/+XP
-- feedback with simple sounds, a beam that leads the player to their own farm, the crop
-- inventory with favourites, the pet collection, the hatch banner, the farm expansion
-- confirmation dialog, and which planting prompts apply to this player.
-- Display only: every action is decided by the server. Placeholder UI (no ForgeGUI).
-- Sized for touch (44 px buttons), keyboard (C = crops, P = pets) and gamepad (dialog focus).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local Remotes = Shared:WaitForChild("Remotes")
local NoticeRemote = Remotes:WaitForChild("Notice") :: RemoteEvent
local StateRemote = Remotes:WaitForChild("State") :: RemoteEvent
local OfferRemote = Remotes:WaitForChild("ExpansionOffer") :: RemoteEvent
local FavoriteRemote = Remotes:WaitForChild("ToggleFavorite") :: RemoteEvent
local AnswerRemote = Remotes:WaitForChild("ExpansionAnswer") :: RemoteEvent
local PetActionRemote = Remotes:WaitForChild("PetAction") :: RemoteEvent
local OpenPanelRemote = Remotes:WaitForChild("OpenPanel") :: RemoteEvent
local FirstFiveMinutes = require(script.Parent:WaitForChild("FirstFiveMinutes"))
local FarmWorld = require(script.Parent:WaitForChild("FarmWorld"))

local BUTTON_H = 44 -- minimum touch target
local ROW_BUTTON_H = 40

local function commas(n: number): string
	local out = tostring(math.floor(n))
	repeat
		local k
		out, k = string.gsub(out, "^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return out
end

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

local function corner(parent: Instance, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
end

local gui = make("ScreenGui", { Name = "GameplayHUD", ResetOnSpawn = false, IgnoreGuiInset = false }, player:WaitForChild("PlayerGui"))
local uiScale = make("UIScale", { Scale = 1 }, gui)
local function updateScale()
	local camera = workspace.CurrentCamera
	local vy = camera and camera.ViewportSize.Y or 720
	uiScale.Scale = vy < 500 and 0.82 or (vy > 1300 and 1.2 or 1) -- small phones / big screens
end
updateScale()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

------------------------------------------------------------------------------------------
-- Sounds and floating feedback
------------------------------------------------------------------------------------------
-- Built-in Studio sounds (placeholders until the final audio pass).
local SOUND_IDS = {
	plant = "rbxasset://sounds/clickfast.wav",
	harvest = "rbxasset://sounds/electronicpingshort.wav",
	coins = "rbxasset://sounds/electronicpingshort.wav",
	levelUp = "rbxasset://sounds/victory.wav",
	hatch = "rbxasset://sounds/victory.wav",
}
local sounds: { [string]: Sound } = {}
for name, id in pairs(SOUND_IDS) do
	sounds[name] = make("Sound", { Name = "Fx_" .. name, SoundId = id, Volume = 0.5 }, SoundService)
end
sounds.harvest.PlaybackSpeed = 1.3
local function play(name: string)
	local s = sounds[name]
	if s then
		SoundService:PlayLocalSound(s)
	end
end

local fxLayer = make("Frame", {
	Name = "Fx",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 0.72, 0),
	Size = UDim2.new(0, 460, 0, 10),
	BackgroundTransparency = 1,
}, gui)
local floating = 0
local function floatText(text: string, color: Color3)
	floating += 1
	local slot = (floating - 1) % 4
	local label = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -slot * 30),
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		TextColor3 = color,
		TextStrokeTransparency = 0.3,
		Font = Enum.Font.GothamBold,
		TextSize = 22,
		TextWrapped = true,
		Text = text,
	}, fxLayer)
	local info = TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(label, info, { Position = label.Position - UDim2.new(0, 0, 0, 60), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.9, function()
		label:Destroy()
		floating -= 1
	end)
end

------------------------------------------------------------------------------------------
-- Notices: problems and important news as notifications; routine successes as floating text.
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
-- A hit pushes you. Only the player's own device can push its character (it runs the physics),
-- so the server sends the push here; what the hit costs you is decided on the server.
local KnockbackRemote = Remotes:WaitForChild("Knockback") :: RemoteEvent
KnockbackRemote.OnClientEvent:Connect(function(velocity)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and typeof(velocity) == "Vector3" then
		root.AssemblyLinearVelocity = velocity
	end
end)

NoticeRemote.OnClientEvent:Connect(function(text, kind)
	if type(text) ~= "string" then
		return
	end
	if kind == "success" then
		floatText(text, Color3.fromRGB(170, 255, 170))
	else
		notify(text)
	end
end)

------------------------------------------------------------------------------------------
-- Prompts: show only the ones that apply to this player's own farm.
------------------------------------------------------------------------------------------
local function district(): Instance?
	local map = workspace:FindFirstChild("NightgardenMap")
	return map and map:FindFirstChild("CropFarmDistrict")
end

local function myLot(): Instance?
	local d = district()
	local myPlot = player:GetAttribute("CropPlotId")
	if not d or myPlot == nil then
		return nil
	end
	for _, lot in ipairs(d:GetChildren()) do
		if lot:GetAttribute("PlotId") == myPlot then
			return lot
		end
	end
	return nil
end

local function refreshPrompts()
	local d = district()
	if not d then
		return
	end
	local myPlot = player:GetAttribute("CropPlotId")
	for _, lot in ipairs(d:GetChildren()) do
		local mine = myPlot ~= nil and lot:GetAttribute("PlotId") == myPlot
		local tiles = lot:FindFirstChild("PlantingTiles")
		if tiles then
			for _, tile in ipairs(tiles:GetChildren()) do
				local plant = tile:FindFirstChild("PlantPrompt") :: ProximityPrompt?
				local harvest = tile:FindFirstChild("HarvestPrompt") :: ProximityPrompt?
				local unlocked = tile:GetAttribute("Unlocked") == true
				if plant then
					plant.Enabled = mine and unlocked and tile:GetAttribute("Occupied") ~= true
					plant.ActionText = FarmWorld.PlantText()
				end
				if harvest then
					-- other players can help with a Giant crop's tug once the owner starts it
					local tug = tile:GetAttribute("Tug") == true
					local helping = not mine and tug
					harvest.Enabled = unlocked and tile:GetAttribute("Ready") == true and (mine or helping)
					harvest.ActionText = helping and "Help pull!"
						or (tug and string.format("Pull %d/%d", (tile:GetAttribute("TugCount") or 0) + 1, Config.Pull.tugPulls) or "Pull")
				end
			end
		end
		local trader = lot:FindFirstChild("TutorialTrader")
		local tp = trader and trader:FindFirstChild("SellToTrader", true) :: ProximityPrompt?
		if tp then
			tp.Enabled = mine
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
-- Beam to the player's own farm (shown while they are far from it)
------------------------------------------------------------------------------------------
local beam: Beam? = nil
local beamTarget: Attachment? = nil
local farmFar = true
task.spawn(function()
	while true do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local lot = myLot()
		local soil = lot and lot:FindFirstChild("Starter_60x60", true) :: BasePart?
		if root and soil then
			if not beamTarget or beamTarget.Parent ~= soil then
				if beamTarget then
					beamTarget:Destroy()
				end
				beamTarget = make("Attachment", { Name = "FarmBeamTarget", Position = Vector3.new(0, 6, 0) }, soil)
			end
			local a0 = root:FindFirstChild("FarmBeamFrom") :: Attachment?
			if not a0 then
				a0 = make("Attachment", { Name = "FarmBeamFrom" }, root)
			end
			if not beam or beam.Parent ~= root then
				beam = make("Beam", {
					Name = "FarmBeam",
					Color = ColorSequence.new(Color3.fromRGB(120, 255, 140)),
					Transparency = NumberSequence.new(0.35, 0.6),
					Width0 = 1.2,
					Width1 = 1.2,
					FaceCamera = true,
					LightEmission = 1,
					Segments = 1,
				}, root)
			end
			local b = beam :: Beam
			b.Attachment0 = a0
			b.Attachment1 = beamTarget
			local flat = Vector3.new(root.Position.X - soil.Position.X, 0, root.Position.Z - soil.Position.Z)
			farmFar = flat.Magnitude > 70
			b.Enabled = farmFar
		else
			if beam then
				beam.Enabled = false
			end
			farmFar = true
		end
		task.wait(0.5)
	end
end)

------------------------------------------------------------------------------------------
-- HUD (left side, vertically centred: clear of the chat window and the touch thumbstick)
------------------------------------------------------------------------------------------
local column = make("Frame", {
	Name = "Column",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.48, 0),
	Size = UDim2.new(0, 290, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
}, gui)
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, column)

local panel = make("Frame", {
	Name = "Panel",
	LayoutOrder = 1,
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = Color3.fromRGB(20, 26, 34),
	BackgroundTransparency = 0.2,
}, column)
corner(panel, 8)
make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, panel)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, panel)

local function line(order: number, textSize: number?): TextLabel
	return make("TextLabel", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamMedium,
		TextSize = textSize or 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		Text = "",
	}, panel)
end

local goalLabel = line(0, 15)
goalLabel.Font = Enum.Font.GothamBold
goalLabel.TextColor3 = Color3.fromRGB(130, 220, 255)
local coinsLabel = line(1, 17)
coinsLabel.Font = Enum.Font.GothamBold
coinsLabel.TextColor3 = Color3.fromRGB(255, 215, 90)
local seedsLabel = line(2)
local levelLabel = line(3)
local barBack = make("Frame", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = Color3.fromRGB(60, 66, 80), BorderSizePixel = 0 }, panel)
local barFill = make("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(120, 200, 255), BorderSizePixel = 0 }, barBack)
local rewardLabel = line(5, 13)
rewardLabel.TextColor3 = Color3.fromRGB(200, 210, 225)
local boostLabel = line(6, 13)
boostLabel.TextColor3 = Color3.fromRGB(140, 255, 160)
local workerLabel = line(7, 13)
workerLabel.TextColor3 = Color3.fromRGB(255, 200, 140)
local expansionLabel = line(8, 13)

local buttonRow = make("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, BUTTON_H), BackgroundTransparency = 1 }, column)
local keyHints = UserInputService.KeyboardEnabled
local function hudButton(text: string, x: number, color: Color3): TextButton
	local b = make("TextButton", {
		Position = UDim2.new(x, x > 0 and 3 or 0, 0, 0),
		Size = UDim2.new(0.5, -3, 1, 0),
		BackgroundColor3 = color,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		Text = text,
	}, buttonRow)
	corner(b, 8)
	return b
end
local invButton = hudButton("Crops", 0, Color3.fromRGB(60, 90, 60))
local petButton = hudButton("Pets", 0.5, Color3.fromRGB(110, 70, 120))

-- Side panels open to the right of the column, each with a close button.
local function sidePanel(name: string, title: string, color: Color3): (Frame, ScrollingFrame)
	local frame = make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 312, 0.48, 0),
		Size = UDim2.new(0, 340, 0, 300),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.12,
		Visible = false,
	}, gui)
	corner(frame, 8)
	make("TextLabel", {
		Position = UDim2.new(0, 12, 0, 0),
		Size = UDim2.new(1, -64, 0, BUTTON_H),
		BackgroundTransparency = 1,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = title,
	}, frame)
	local close = make("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -4, 0, 2),
		Size = UDim2.new(0, BUTTON_H - 4, 0, BUTTON_H - 4),
		BackgroundColor3 = Color3.fromRGB(90, 60, 60),
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		Text = "X",
	}, frame)
	corner(close, 8)
	close.MouseButton1Click:Connect(function()
		frame.Visible = false
	end)
	local list = make("ScrollingFrame", {
		Name = "List",
		Position = UDim2.new(0, 0, 0, BUTTON_H + 2),
		Size = UDim2.new(1, 0, 1, -(BUTTON_H + 6)),
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
	}, frame)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 12) }, list)
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	return frame, list
end
local invPanel, invList = sidePanel("Inventory", "Your crops", Color3.fromRGB(20, 26, 34))
local petPanel, petList = sidePanel("PetCollection", "Your pets", Color3.fromRGB(26, 20, 34))

local function toggle(which: Frame, other: Frame)
	which.Visible = not which.Visible
	if which.Visible then
		other.Visible = false
	end
end
invButton.MouseButton1Click:Connect(function()
	toggle(invPanel, petPanel)
end)
petButton.MouseButton1Click:Connect(function()
	toggle(petPanel, invPanel)
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.C then
		toggle(invPanel, petPanel)
	elseif input.KeyCode == Enum.KeyCode.P then
		toggle(petPanel, invPanel)
	end
end)
OpenPanelRemote.OnClientEvent:Connect(function(which)
	if which == "Shop" then
		FarmWorld.OpenShop()
		petPanel.Visible = false
		invPanel.Visible = false
	elseif which == "Pets" then
		petPanel.Visible = true
		invPanel.Visible = false
	end
end)

local function rowButton(parent: Instance, text: string, x: number, w: number, color: Color3): TextButton
	local b = make("TextButton", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(1, x, 0.5, 0),
		Size = UDim2.new(0, w, 0, ROW_BUTTON_H),
		BackgroundColor3 = color,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		Text = text,
	}, parent)
	corner(b, 8)
	return b
end

local function rarityColor(rarity: string): Color3
	for _, r in ipairs(Config.PetRarities) do
		if r.id == rarity then
			return r.color
		end
	end
	return Color3.new(1, 1, 1)
end

local function clearList(list: ScrollingFrame)
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("Frame") or c:IsA("TextLabel") then
			c:Destroy()
		end
	end
end

local function note(list: ScrollingFrame, order: number, text: string, color: Color3, bold: boolean?)
	make("TextLabel", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		TextColor3 = color,
		Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
		TextSize = 14,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
	}, list)
end

------------------------------------------------------------------------------------------
-- Pet collection (equip / unequip / lock). Rebuilt only when something it shows changes:
-- state pushes arrive every second while the Welcome Boost runs, and rebuilding each time
-- would swallow clicks on the buttons.
------------------------------------------------------------------------------------------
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
	clearList(petList)
	note(petList, 0, string.format("Equipped %d / %d · swap any pet at any time", s.equippedCount or 0, s.petSlots or 0), Color3.fromRGB(230, 210, 255), true)
	local pets = s.pets or {}
	if #pets == 0 then
		note(petList, 1, string.format("No pets yet. Buy and hatch a Meadow Egg (%s Coins) at the Egg / Pet Shop, south of the plaza.", commas(Config.Eggs[Config.FirstEgg].price)), Color3.fromRGB(200, 200, 200))
		return
	end
	for i, pet in ipairs(pets) do
		local row = make("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, ROW_BUTTON_H + 4), BackgroundTransparency = 1 }, petList)
		local effectName = Config.WorkerEffectNames[pet.effect] or pet.effect
		make("TextLabel", {
			Size = UDim2.new(1, -140, 1, 0),
			BackgroundTransparency = 1,
			TextColor3 = rarityColor(pet.rarity),
			Font = pet.equipped and Enum.Font.GothamBold or Enum.Font.Gotham,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Text = string.format(
				"%s%s · %s\n+%d%% %s%s",
				pet.equipped and "✔ " or "",
				pet.name,
				pet.rarity,
				math.floor(pet.value * 100 + 0.5),
				effectName,
				pet.crop and string.format(" · ♥ %s ×%.1f", pet.crop, Config.WorkerFavoriteMult) or ""
			),
		}, row)
		local id = pet.id
		local eq = rowButton(row, pet.equipped and "Unequip" or "Equip", -136, 86, pet.equipped and Color3.fromRGB(110, 70, 60) or Color3.fromRGB(50, 120, 70))
		eq.MouseButton1Click:Connect(function()
			PetActionRemote:FireServer(pet.equipped and "unequip" or "equip", id)
		end)
		local lock = rowButton(row, pet.locked and "🔒" or "🔓", -44, 42, pet.locked and Color3.fromRGB(160, 120, 30) or Color3.fromRGB(70, 70, 80))
		lock.MouseButton1Click:Connect(function()
			PetActionRemote:FireServer("lock", id)
		end)
	end
end

------------------------------------------------------------------------------------------
-- Crop inventory (same rebuild-only-on-change guard as the pet panel)
------------------------------------------------------------------------------------------
local lastInvSignature: string? = nil
local function renderInventory(items: { any })
	local parts = {}
	for _, item in ipairs(items) do
		table.insert(parts, string.format("%s:%d:%s", item.key, item.count, tostring(item.favorite)))
	end
	local signature = table.concat(parts, "|")
	if signature == lastInvSignature then
		return
	end
	lastInvSignature = signature
	clearList(invList)
	if #items == 0 then
		note(invList, 0, "No crops yet. Harvest ripe crops on your farm, then sell them at the Market Square (north of the plaza).", Color3.fromRGB(200, 200, 200))
		return
	end
	note(invList, 0, "★ = favourite: kept when you Sell All.", Color3.fromRGB(200, 210, 225))
	for i, item in ipairs(items) do
		local row = make("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, ROW_BUTTON_H + 2), BackgroundTransparency = 1 }, invList)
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
			Size = UDim2.new(1, -50, 1, 0),
			BackgroundTransparency = 1,
			TextColor3 = item.mutation ~= "None" and Color3.fromRGB(255, 225, 120) or Color3.new(1, 1, 1),
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Text = string.format("%d× %s · %s each", item.count, desc, commas(item.unitValue)),
		}, row)
		local star = rowButton(row, item.favorite and "★" or "☆", -44, 42, item.favorite and Color3.fromRGB(200, 160, 30) or Color3.fromRGB(70, 70, 80))
		star.TextSize = 18
		local key = item.key
		star.MouseButton1Click:Connect(function()
			FavoriteRemote:FireServer(key)
		end)
	end
end

FirstFiveMinutes.Init({
	gui = gui,
	column = column,
	make = make,
	corner = corner,
	floatText = floatText,
	myLot = myLot,
	rarityColor = rarityColor,
})
FarmWorld.Init({
	gui = gui,
	make = make,
	corner = corner,
	commas = commas,
	tutorialActive = FirstFiveMinutes.TutorialActive,
})

------------------------------------------------------------------------------------------
-- "Next step" guidance, chosen from the player's own state
------------------------------------------------------------------------------------------
local function sum(t: { [any]: any }?, field: string?): number
	local n = 0
	for _, v in pairs(t or {}) do
		n += field and (v :: any)[field] or v
	end
	return n
end

local function mmss(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function nextStep(s: { [string]: any }): string
	local farm = s.farm or {}
	local seeds = sum(s.seeds)
	local crops = sum(s.inventory, "count")
	local coins = s.coins or 0
	local seedPrice = Config.Crops[Config.FirstCrop].seedPrice
	local beamHint = farmFar and " Follow the green beam." or ""
	if s.readOnly then
		return "Your data didn't load, so changes are paused. Try rejoining."
	end
	if not s.plotId then
		return "Every farm on this server is taken. You can still explore."
	end
	if (farm.ready or 0) > 0 then
		return string.format("Next: pull %d ripe crop%s on your farm. Let go in the glow!%s", farm.ready, farm.ready == 1 and "" or "s", beamHint)
	end
	local exp = s.nextExpansion
	if exp and s.level >= exp.level and coins >= exp.coins then
		return "You can expand your farm! Visit Farm Expansion, west side of the plaza."
	end
	if (farm.free or 0) > 0 and seeds > 0 then
		return "Next: plant seeds on your farm (hold E on empty soil)." .. beamHint
	end
	if crops > 0 and ((farm.planted or 0) == 0 or seeds == 0) then
		return string.format("Next: sell your %d crop%s at the Market Square (north of the plaza).", crops, crops == 1 and "" or "s")
	end
	if seeds == 0 and (farm.free or 0) > 0 and coins >= seedPrice then
		return "Next: buy seeds at the Seed Shop (west side of the plaza)."
	end
	if (farm.planted or 0) > 0 then
		local tip = ""
		if #(s.pets or {}) == 0 and coins >= Config.Eggs[Config.FirstEgg].price then
			tip = " Meanwhile: hatch a pet egg (south of the plaza)."
		end
		return string.format("Crops growing: next one ready in %s.%s", mmss(farm.nextReadyIn or 0), tip)
	end
	return "Next: buy seeds at the Seed Shop (west side of the plaza)."
end

-- The Farm Expansion stall prompt shows the next tier's requirements before it is used.
local function expansionPrompts(): { ProximityPrompt }
	local out = {}
	local map = workspace:FindFirstChild("NightgardenMap")
	if map then
		for _, d in ipairs(map:GetDescendants()) do
			if d:IsA("ProximityPrompt") and d:GetAttribute("GameplayService") == "ExpandFarm" then
				table.insert(out, d)
			end
		end
	end
	return out
end
local cachedExpansionPrompts: { ProximityPrompt } = {}

------------------------------------------------------------------------------------------
-- State updates: HUD text plus floating feedback for what changed
------------------------------------------------------------------------------------------
local lastState: { [string]: any }? = nil
local function feedback(prev: { [string]: any }, s: { [string]: any })
	local dCoins = (s.coins or 0) - (prev.coins or 0)
	local prevCrops, crops = sum(prev.inventory, "count"), sum(s.inventory, "count")
	if dCoins > 0 then
		floatText("+" .. commas(dCoins) .. " Coins", Color3.fromRGB(255, 215, 90))
		play("coins")
	elseif dCoins < 0 then
		floatText("−" .. commas(-dCoins) .. " Coins", Color3.fromRGB(220, 220, 220))
	end
	if crops > prevCrops then
		floatText("+" .. (crops - prevCrops) .. " crops", Color3.fromRGB(170, 255, 170))
		play("harvest")
	end
	local prevFarm, farm = prev.farm or {}, s.farm or {}
	if (farm.planted or 0) + (farm.ready or 0) > (prevFarm.planted or 0) + (prevFarm.ready or 0) then
		play("plant")
	end
	if (s.level or 0) > (prev.level or 0) then
		floatText("LEVEL " .. s.level .. "!", Color3.fromRGB(130, 220, 255))
		play("levelUp")
		local flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(130, 220, 255), BackgroundTransparency = 0.4, BorderSizePixel = 0 }, column)
		TweenService:Create(flash, TweenInfo.new(1.2), { BackgroundTransparency = 1 }):Play()
		task.delay(1.3, function()
			flash:Destroy()
		end)
	elseif (s.xp or 0) > (prev.xp or 0) then
		floatText("+" .. ((s.xp or 0) - (prev.xp or 0)) .. " XP", Color3.fromRGB(130, 200, 255))
	end
end

StateRemote.OnClientEvent:Connect(function(s)
	if type(s) ~= "table" then
		return
	end
	if lastState then
		feedback(lastState, s)
	end
	lastState = s
	FirstFiveMinutes.OnState(s)
	FarmWorld.OnState(s)
	goalLabel.Text = nextStep(s)
	goalLabel.Visible = not FirstFiveMinutes.TutorialActive() -- one instruction at a time
	coinsLabel.Text = "Coins: " .. commas(s.coins or 0)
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
	rewardLabel.Visible = s.nextRewardLevel ~= nil
	rewardLabel.Text = s.nextRewardLevel and string.format("Next reward at Level %d: %s", s.nextRewardLevel, s.nextRewardText or "") or ""
	local boost = s.boostRemaining or 0
	boostLabel.Visible = boost > 0
	if boost > 0 then
		boostLabel.Text = string.format("Welcome Boost: %s left (2x growth & XP, +50%% harvests & sales)", mmss(boost))
	end
	local effects = s.workerEffects or {}
	workerLabel.Text = #effects > 0 and ("Worker pets: " .. table.concat(effects, ", ")) or "Worker pets: none equipped"
	local farm = s.farm or {}
	local exp = s.nextExpansion
	if exp then
		local ready = s.level >= exp.level and (s.coins or 0) >= exp.coins
		expansionLabel.Text = string.format("Next farm expansion: Level %d · %s Coins (%d → %d tiles)", exp.level, commas(exp.coins), farm.unlocked or 0, (farm.unlocked or 0) + exp.addedTiles)
		expansionLabel.TextColor3 = ready and Color3.fromRGB(140, 255, 160) or Color3.fromRGB(190, 195, 210)
	else
		expansionLabel.Text = string.format("Farm fully expanded (%d tiles)", farm.unlocked or 0)
		expansionLabel.TextColor3 = Color3.fromRGB(190, 195, 210)
	end
	if #cachedExpansionPrompts == 0 then
		cachedExpansionPrompts = expansionPrompts()
	end
	for _, prompt in ipairs(cachedExpansionPrompts) do
		prompt.ObjectText = exp and string.format("Next: Level %d · %s Coins", exp.level, commas(exp.coins)) or "Fully expanded"
	end
	invButton.Text = string.format("Crops (%d)%s", sum(s.inventory, "count"), keyHints and " [C]" or "")
	petButton.Text = string.format("Pets (%d)%s", #(s.pets or {}), keyHints and " [P]" or "")
	if FirstFiveMinutes.TutorialActive() then
		-- one thing at a time (TUTORIAL.md section 3): only Coins, seeds and Level stay
		for _, label in ipairs({ rewardLabel, boostLabel, workerLabel, expansionLabel }) do
			label.Visible = false
		end
	else
		workerLabel.Visible = true
		expansionLabel.Visible = true
	end
	renderInventory(s.inventory or {})
	renderPets(s)
end)

------------------------------------------------------------------------------------------
-- Farm expansion confirmation dialog
------------------------------------------------------------------------------------------
local dialog = make("Frame", {
	Name = "ExpansionDialog",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0, 360, 0, 190),
	BackgroundColor3 = Color3.fromRGB(24, 30, 40),
	Visible = false,
}, gui)
corner(dialog, 10)
local dialogText = make("TextLabel", {
	Position = UDim2.new(0, 14, 0, 12),
	Size = UDim2.new(1, -28, 0, 110),
	BackgroundTransparency = 1,
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamMedium,
	TextSize = 16,
	TextWrapped = true,
	Text = "",
}, dialog)
local function dialogButton(text: string, x: number, color: Color3): TextButton
	local b = make("TextButton", {
		Position = UDim2.new(x, x < 0.5 and 14 or -14, 1, -(BUTTON_H + 12)),
		AnchorPoint = Vector2.new(x < 0.5 and 0 or 1, 0),
		Size = UDim2.new(0.5, -21, 0, BUTTON_H),
		BackgroundColor3 = color,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 17,
		Text = text,
	}, dialog)
	corner(b, 8)
	return b
end
local buyButton = dialogButton("Buy", 0, Color3.fromRGB(50, 130, 70))
local cancelButton = dialogButton("Cancel", 1, Color3.fromRGB(110, 60, 60))
local currentOffer: string? = nil

local function closeDialog()
	dialog.Visible = false
	local selected = GuiService.SelectedObject
	if selected and selected:IsDescendantOf(dialog) then
		GuiService.SelectedObject = nil
	end
end
local function answer(accept: boolean)
	local id = currentOffer
	currentOffer = nil
	closeDialog()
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

local function gamepadInUse(): boolean
	local ok, isPad = pcall(function()
		return (UserInputService :: any).PreferredInput == (Enum :: any).PreferredInput.Gamepad
	end)
	if ok then
		return isPad == true
	end
	return UserInputService.GamepadEnabled and not UserInputService.MouseEnabled
end

OfferRemote.OnClientEvent:Connect(function(offer)
	if type(offer) ~= "table" or type(offer.offerId) ~= "string" then
		return
	end
	currentOffer = offer.offerId
	local now = lastState and lastState.farm and lastState.farm.unlocked or 0
	local added = tonumber(offer.addedTiles) or 0
	dialogText.Text = string.format(
		"Buy %s for %s Coins?\nYour farm grows from %d to %d planting tiles. Your crops are kept.",
		tostring(offer.name),
		commas(tonumber(offer.coins) or 0),
		now,
		now + added
	)
	dialog.Visible = true
	if gamepadInUse() then
		GuiService.SelectedObject = buyButton
	end
	local id = offer.offerId
	task.delay(tonumber(offer.seconds) or 30, function()
		if currentOffer == id then
			currentOffer = nil
			closeDialog()
		end
	end)
end)
