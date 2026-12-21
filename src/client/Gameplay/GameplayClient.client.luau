--!strict
-- Client side of the gameplay stages: notices, a native HUD (next step, Coins, seeds,
-- level/XP, Welcome Boost, next reward, Worker pets, next expansion), floating +Coins/+XP
-- feedback with simple sounds, a beam that leads the player to their own farm, the crop
-- inventory with favourites, the pet collection, the hatch banner, the farm expansion
-- confirmation dialog, and which planting, pulling and stealing prompts apply to this player
-- (own farm, farms where the player is a Helper or Manager, and farms that can be stolen from).
-- The Stage 9C-11 panels (Daily, Field Guide, leaderboards, helpers, Ward, Strike) are in Panels.
-- Display only: every action is decided by the server. Placeholder UI (no ForgeGUI).
-- Sized for touch (44 px buttons), keyboard (I crops, P pets, T daily, B guide, H helpers,
-- L leaderboards, K Level, V Ward) and gamepad (dialog focus, D-pad up opens the menu). The
-- device in use comes from UserInputService.PreferredInput and can change while playing.
-- Stage 24A (D-113): the buttons live in a small menu in the top-left corner (TopMenu); the
-- left column keeps only what is used every minute (next step, Coins, seeds, Level).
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
local FightScreen = require(script.Parent:WaitForChild("Combat"):WaitForChild("FightScreen"))
local RagdollClient = require(script.Parent:WaitForChild("RagdollClient"))
local ClientSettings = require(script.Parent:WaitForChild("ClientSettings"))
local TopMenu = require(script.Parent:WaitForChild("TopMenu"))
local MenuPanels = require(script.Parent:WaitForChild("MenuPanels"))
local StorePanels = require(script.Parent:WaitForChild("StorePanels")) -- Stage 24B: Shop and Codes
-- Panels is new (Stages 9C-11). If it is missing or fails to load, the rest of the HUD (the
-- core loop) still runs: a stand-in with the same functions does nothing.
local Panels: any = nil
do
	local ok, result = pcall(function(): any
		return require(script.Parent:WaitForChild("Panels", 10) :: any)
	end)
	if ok and type(result) == "table" then
		Panels = result
	else
		warn("[GameplayClient] Panels did not load: " .. tostring(result))
		local function nothing() end
		Panels = {
			Init = nothing,
			OnState = nothing,
			OnInput = nothing,
			Toggle = nothing,
			Ward = nothing,
			OpenChoice = nothing,
			RolesByPlot = function(): { [number]: string }
				return {}
			end,
		}
	end
end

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

-- The device the player is using right now: "KeyboardAndMouse", "Gamepad" or "Touch".
-- Roblox decides it (UserInputService.PreferredInput); it changes when the player switches.
local function preferredInput(): string
	local ok, kind = pcall(function(): string
		local value = (UserInputService :: any).PreferredInput
		local kinds = (Enum :: any).PreferredInput
		if value == kinds.Touch then
			return "Touch"
		elseif value == kinds.Gamepad then
			return "Gamepad"
		end
		return "KeyboardAndMouse"
	end)
	if ok and type(kind) == "string" then
		return kind
	end
	return "KeyboardAndMouse"
end

local gui = make("ScreenGui", { Name = "GameplayHUD", ResetOnSpawn = false, IgnoreGuiInset = false }, player:WaitForChild("PlayerGui"))
local uiScale = make("UIScale", { Scale = 1 }, gui)
local function updateScale()
	local camera = workspace.CurrentCamera
	local vy = camera and camera.ViewportSize.Y or 720
	local base = vy < 500 and 0.82 or (vy > 1300 and 1.2 or 1) -- small phones / big screens
	uiScale.Scale = base * (if ClientSettings.Get("largeText") then ClientSettings.LargeTextScale else 1)
end
updateScale()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end
ClientSettings.Changed:Connect(function(name)
	if name == "largeText" then
		updateScale()
	end
end)
TopMenu.Init(gui, function(): string
	return preferredInput()
end)

------------------------------------------------------------------------------------------
-- Sounds and floating feedback
------------------------------------------------------------------------------------------
-- Built-in Studio sounds (placeholders until the final audio pass). Only files that ship
-- with Studio are used (content/sounds); the pitch makes each cue sound different.
local SOUND_IDS: { [string]: { id: string, speed: number, volume: number } } = {
	plant = { id = "rbxasset://sounds/volume_slider.ogg", speed = 0.8, volume = 0.6 },
	harvest = { id = "rbxasset://sounds/volume_slider.ogg", speed = 1.4, volume = 0.6 },
	coins = { id = "rbxasset://sounds/volume_slider.ogg", speed = 2, volume = 0.6 },
	levelUp = { id = "rbxasset://sounds/action_get_up.mp3", speed = 1.35, volume = 0.6 },
	hatch = { id = "rbxasset://sounds/action_get_up.mp3", speed = 1, volume = 0.6 },
}
local sounds: { [string]: Sound } = {}
for name, def in pairs(SOUND_IDS) do
	sounds[name] = make("Sound", { Name = "Fx_" .. name, SoundId = def.id, Volume = def.volume, PlaybackSpeed = def.speed }, SoundService)
end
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
-- RagdollClient does the push: a limp body is many loose parts and each one needs it.
RagdollClient.Init()
local KnockbackRemote = Remotes:WaitForChild("Knockback") :: RemoteEvent
KnockbackRemote.OnClientEvent:Connect(function(velocity)
	if typeof(velocity) == "Vector3" then
		RagdollClient.Push(velocity)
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
-- Prompts: show only the ones that apply to this player. Plant and Pull on the player's own
-- farm and on farms where they are a Helper or Manager (player attribute "FarmRoles"); Steal
-- on other players' ripe crops when the steal rules allow it. This only shows and hides:
-- the server checks every plant, pull and steal again.
------------------------------------------------------------------------------------------
local myLevel = 0 -- from the latest state update; only decides whether Steal is shown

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

-- seconds the player's own powers take off a grab: Level 15 Raider choice 2 and the Light
-- Fingers trait (Stage 22). The server sends it with every state update and checks the real time.
local grabFast = 0
local function grabFaster(): number
	return grabFast
end

local function refreshPrompts()
	local d = district()
	if not d then
		return
	end
	local myPlot = player:GetAttribute("CropPlotId")
	local roles = Panels.RolesByPlot()
	local steal = Config.Steal
	local now = workspace:GetServerTimeNow()
	local carrying = player:GetAttribute("CarryingFrom") ~= nil
	for _, lot in ipairs(d:GetChildren()) do
		local plotId = lot:GetAttribute("PlotId")
		local mine = myPlot ~= nil and plotId == myPlot
		local role: string? = nil
		if not mine and type(plotId) == "number" then
			role = roles[plotId]
		end
		local helper = role == "Helper" or role == "Manager" -- may plant and pull here
		-- Steal: another online player's farm where I have no role, both of us at the steal
		-- level (player attribute "Level"), I have a farm to carry it to, my hands are free,
		-- and the farm has no Ward up and is not protected (lot attributes "WardUntil", "Shield").
		local canSteal = false
		if steal and not mine and role == nil and myPlot ~= nil and not carrying and myLevel >= steal.minLevel then
			local ownerId = lot:GetAttribute("OwnerUserId")
			local owner: Player? = nil
			if type(ownerId) == "number" then
				owner = Players:GetPlayerByUserId(ownerId)
			end
			local wardUntil = lot:GetAttribute("WardUntil")
			local ownerLevel = owner and owner:GetAttribute("Level")
			canSteal = owner ~= nil
				and owner ~= player
				and lot:GetAttribute("Shield") ~= true
				and not (type(wardUntil) == "number" and wardUntil > now)
				and not (type(ownerLevel) == "number" and ownerLevel < steal.minLevel)
		end
		local tiles = lot:FindFirstChild("PlantingTiles")
		if tiles then
			for _, tile in ipairs(tiles:GetChildren()) do
				local plant = tile:FindFirstChild("PlantPrompt") :: ProximityPrompt?
				local harvest = tile:FindFirstChild("HarvestPrompt") :: ProximityPrompt?
				local stealPrompt = tile:FindFirstChild("StealPrompt") :: ProximityPrompt?
				local unlocked = tile:GetAttribute("Unlocked") == true
				local ready = tile:GetAttribute("Ready") == true
				-- other players can help with a Giant crop's tug once the owner starts it
				local tug = tile:GetAttribute("Tug") == true
				local helping = not mine and not helper and tug
				if plant then
					plant.Enabled = (mine or helper) and unlocked and tile:GetAttribute("Occupied") ~= true
					-- a helper plants the owner's seeds; the server picks which seed
					plant.ActionText = mine and FarmWorld.PlantText() or "Plant (helping)"
				end
				if harvest then
					harvest.Enabled = unlocked and ready and (mine or helper or helping)
					harvest.ActionText = helping and "Help pull!"
						or (tug and string.format("Pull %d/%d", (tile:GetAttribute("TugCount") or 0) + 1, Config.Pull.tugPulls) or "Pull")
				end
				if stealPrompt then
					stealPrompt.Enabled = canSteal and unlocked and ready and not tug
					-- Level 15 Raider choice 2: you grab faster (the server checks the real time)
					if stealPrompt.Enabled and grabFaster() > 0 then
						local normal = stealPrompt:GetAttribute("NormalHold")
						if type(normal) ~= "number" or stealPrompt.HoldDuration > normal then
							normal = stealPrompt.HoldDuration
							stealPrompt:SetAttribute("NormalHold", normal)
						end
						stealPrompt.HoldDuration = math.max(math.min(normal, Config.TraitCards.minStealHold), normal - grabFaster()) + 0.05
					end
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
			-- not across a fight, unless you must run home with a crop
			b.Enabled = farmFar and (not FightScreen.Fighting() or player:GetAttribute("CarryingFrom") ~= nil)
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
	Active = true, -- a click on the HUD text is not a punch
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

-- Menu: under the column only the context buttons that Panels adds (Ward). Every other
-- button is a tile of the top-left menu (TopMenu, Stage 24A).
local menu = make("Frame", { Name = "Menu", LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, column)
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, menu)
-- Panels adds its tiles with this (Daily, Field Guide, Friends, Top players, Level).
local function topButton(def: any): TextButton
	return TopMenu.Add(def)
end

-- Teleport tiles (D-097, now in the top-left menu; Arena added in Stage 24A): the server
-- decides if the trip is allowed and says why not.
local TravelRemote = Remotes:WaitForChild("Travel") :: RemoteEvent
local travelReadyAt = 0
local TRAVEL = {
	{ id = "farm", icon = "🏡", label = "Farm", tip = "Go to my farm", order = 1 },
	{ id = "spawn", icon = "⛲", label = "Spawn", tip = "Go to the plaza", order = 2 },
	{ id = "market", icon = "💰", label = "Market", tip = "Go sell crops", order = 3 },
	{ id = "arena", icon = "🏟️", label = "Arena", tip = "Go fight for fun", order = 4 },
}
for _, place in ipairs(TRAVEL) do
	TopMenu.Add({
		id = place.id,
		icon = place.icon,
		label = place.label,
		tip = place.tip,
		order = place.order,
		onClick = function()
			TravelRemote:FireServer(place.id)
			if os.clock() >= travelReadyAt then
				travelReadyAt = os.clock() + Config.Travel.cooldownSeconds -- looks only; the server keeps the real wait
			end
		end,
	})
end
task.spawn(function()
	local wasWaiting = nil
	while gui.Parent do
		local waiting = os.clock() < travelReadyAt
		if waiting ~= wasWaiting then
			wasWaiting = waiting
			for _, place in ipairs(TRAVEL) do
				TopMenu.SetDim(place.id, waiting)
			end
		end
		task.wait(0.25)
	end
end)

-- Side panels open under the top-left menu, right of the column, each with a close button.
-- Only one is open. Tall panels shrink to fit small screens (and scroll).
local PANEL_TOP = 76 -- just under the top-left menu row
local sidePanels: { Frame } = {}
local function sidePanel(name: string, title: string, color: Color3, height: number?): (Frame, ScrollingFrame)
	local frame = make("Frame", {
		Name = name,
		Position = UDim2.new(0, 312, 0, PANEL_TOP),
		Size = UDim2.new(0, 340, 1, -(PANEL_TOP + 12)),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.12,
		Visible = false,
		Active = true, -- a click on the panel is not a punch (Stage 13: the mouse strikes)
	}, gui)
	table.insert(sidePanels, frame)
	make("UISizeConstraint", { MaxSize = Vector2.new(340, height or 300) }, frame)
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
	close.Activated:Connect(function()
		frame.Visible = false
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(frame) then
			GuiService.SelectedObject = nil
		end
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
-- Stage 16: opened by the Harvester Shop prompt at the Egg / Pet Shop
local eggPanel, eggList = sidePanel("EggShop", "Pet eggs", Color3.fromRGB(20, 30, 36), 420) -- Stage 14
local harvPanel, harvList = sidePanel("HarvesterShop", "Harvester pets", Color3.fromRGB(34, 28, 16), 420)

-- The Arena board (Combat/ArenaScreen) once it has started: closed when a menu panel opens.
local arenaScreen: any = nil

-- Shows or hides one side panel and closes the others. `open` nil = switch.
-- Stage 24A: one panel at a time on the whole screen, so opening one also closes the More
-- list, the Seed Shop and the Arena board.
local function togglePanel(which: Frame?, open: boolean?)
	local show = false
	if which then
		show = if open == nil then not which.Visible else open
	end
	for _, p in ipairs(sidePanels) do
		p.Visible = p == which and show
	end
	if show then
		TopMenu.ToggleMore(false)
		FarmWorld.CloseShop()
		if arenaScreen and arenaScreen.Close then
			pcall(arenaScreen.Close)
		end
	end
	if preferredInput() == "Gamepad" then
		-- put the controller's selection on the open panel (or take it off a closed one)
		local close: Instance? = nil
		if which and show then
			close = which:FindFirstChild("Close")
		end
		if close and close:IsA("GuiObject") then
			GuiService.SelectedObject = close
		else
			local selected = GuiService.SelectedObject
			for _, p in ipairs(sidePanels) do
				if selected and selected:IsDescendantOf(p) then
					GuiService.SelectedObject = nil
				end
			end
		end
	end
end
TopMenu.Add({ id = "bag", icon = "🎒", label = "Bag", tip = "My crops", key = Enum.KeyCode.I, order = 5, onClick = function()
	togglePanel(invPanel)
end })
TopMenu.Add({ id = "pets", icon = "🐾", label = "Pets", tip = "My pets", key = Enum.KeyCode.P, order = 6, onClick = function()
	togglePanel(petPanel)
end })
TopMenu.OnOpenMore(function()
	togglePanel(nil) -- the More list is a panel too: one thing open at a time
end)

-- Closes whatever is open, the newest first. Returns true if something was closed.
local function closeTop(): boolean
	if TopMenu.MoreOpen() then
		TopMenu.ToggleMore(false)
		return true
	end
	for _, p in ipairs(sidePanels) do
		if p.Visible then
			togglePanel(nil)
			return true
		end
	end
	if FarmWorld.ShopOpen() then
		FarmWorld.CloseShop()
		return true
	end
	return false
end
-- Keyboard shortcuts. None of these keys is used by movement or by combat
-- (F, Q, R, G, Space; W twice runs, A or D twice jumps aside; Shift is shift lock).
local function onInput(key: Enum.KeyCode, inputType: Enum.UserInputType, processed: boolean)
	-- Stage 24A: close a panel with Esc (Roblox also opens its own menu on Esc), with B on a
	-- controller while the selection is in our menus, or with a click or tap on the world.
	if key == Enum.KeyCode.Escape then
		closeTop()
		return
	end
	if key == Enum.KeyCode.ButtonB then
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(gui) then
			closeTop()
		end
		return
	end
	if processed then
		return
	end
	if inputType == Enum.UserInputType.MouseButton1 then
		closeTop() -- a click outside the panel (on the world) closes it
		return
	end
	if key == Enum.KeyCode.DPadUp and not FightScreen.Fighting() then
		TopMenu.Focus() -- controller: jump to the top-left menu
		return
	end
	if key == Enum.KeyCode.I then
		togglePanel(invPanel)
	elseif key == Enum.KeyCode.P then
		togglePanel(petPanel)
	elseif key == Enum.KeyCode.T then
		Panels.Toggle("Daily")
	elseif key == Enum.KeyCode.B then
		Panels.Toggle("Guide")
	elseif key == Enum.KeyCode.H then
		Panels.Toggle("Farm")
	elseif key == Enum.KeyCode.L then
		Panels.Toggle("Top")
	elseif key == Enum.KeyCode.K then
		Panels.Toggle("Level") -- Stage 22
	elseif key == Enum.KeyCode.V then
		Panels.Ward()
	end
end
UserInputService.InputBegan:Connect(function(input, processed)
	onInput(input.KeyCode, input.UserInputType, processed)
end)
-- Studio only: lets tools/tests/stage24_ui_client.luau press tiles and keys through the same
-- functions as real input (scripts cannot click or press keys themselves).
if game:GetService("RunService"):IsStudio() then
	local hook = Instance.new("BindableFunction")
	hook.Name = "NG_UITest"
	hook.OnInvoke = function(what: string, a: any): any
		if what == "press" then
			return TopMenu.Press(a)
		elseif what == "key" then
			onInput((Enum.KeyCode :: any)[a], Enum.UserInputType.Keyboard, false)
		elseif what == "pad" then -- a controller button, with the selection on tile `b` (or none)
			onInput((Enum.KeyCode :: any)[a], Enum.UserInputType.Gamepad1, false)
		elseif what == "click" then -- a click on the world
			onInput(Enum.KeyCode.Unknown, Enum.UserInputType.MouseButton1, false)
		elseif what == "select" then
			GuiService.SelectedObject = TopMenu.Button(a)
		elseif what == "selected" then
			local sel = GuiService.SelectedObject
			return sel and sel.Name
		end
		return true
	end
	hook.Parent = gui
end
UserInputService.TouchTap:Connect(function(_, processed)
	if not processed then
		closeTop() -- a tap outside the panel (on the world) closes it; a camera drag does not
	end
end)
OpenPanelRemote.OnClientEvent:Connect(function(which)
	if which == "Shop" then
		FarmWorld.OpenShop()
		togglePanel(nil)
	elseif which == "Pets" then
		togglePanel(petPanel, true)
	elseif which == "Eggs" then
		togglePanel(eggPanel, true)
	elseif which == "Harvesters" then
		togglePanel(harvPanel, true)
	elseif which == "Arena" then
		togglePanel(nil) -- the board is a card of its own (Combat/ArenaScreen)
		TopMenu.ToggleMore(false)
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
-- Pet collection (equip / unequip / lock, and Stage 10: merge and the Level 15 choice).
-- Rebuilt only when something it shows changes: state pushes arrive every second while the
-- Welcome Boost runs, and rebuilding each time would swallow clicks on the buttons.
------------------------------------------------------------------------------------------
local function plural(n: number, one: string, many: string): string
	return n == 1 and one or many
end

-- Stage 16: what the Harvester that is out is doing (state comes from the server)
local HARVESTER_STATUS: { [string]: { text: string, color: Color3 } } = {
	working = { text = "Working: pulling your ripe crops.", color = Color3.fromRGB(150, 255, 170) },
	idle = { text = "Out: waiting for ripe crops.", color = Color3.fromRGB(225, 220, 240) },
	left = { text = "Out: the ripe crops are yours to pull (favourite or Giant).", color = Color3.fromRGB(225, 220, 240) },
	bagFull = { text = "Paused: your bag is full. Sell at the Market!", color = Color3.fromRGB(255, 200, 110) },
	off = { text = "Paused: your farm is not ready.", color = Color3.fromRGB(255, 200, 110) },
}

local lastPetSignature = ""
local function renderPets(s: { [string]: any })
	local coins = s.coins or 0
	local harvesterState = type(s.harvester) == "table" and tostring(s.harvester.state) or "-"
	local workers = table.concat(s.workerEffects or {}, ", ")
	local parts = { tostring(s.equippedCount), tostring(s.petSlots), tostring(s.maxPets), harvesterState, tostring(s.fighterOffer), workers }
	for _, p in ipairs(s.pets or {}) do
		local m = type(p.merge) == "table" and p.merge or nil
		table.insert(
			parts,
			string.format(
				"%s:%s:%s:%s:%s:%s:%s:%s:%s",
				p.id,
				tostring(p.title), -- D-111: variant and Huge are in the title
				tostring(p.battle),
				tostring((tonumber(p.restUntil) or 0) > 0),
				tostring(p.level),
				tostring(p.locked),
				tostring(p.equipped),
				tostring(p.name),
				tostring(p.choice),
				-- merge info, and whether the Coins are enough (not the Coins themselves)
				m and string.format("%s/%s/%s/%s/%s", tostring(m.maxed), tostring(m.need), tostring(m.have), tostring(m.cost), tostring(coins >= (tonumber(m.cost) or 0))) or "-"
			)
		)
	end
	local signature = table.concat(parts, "|")
	if signature == lastPetSignature then
		return
	end
	lastPetSignature = signature
	clearList(petList)
	note(petList, 0, string.format("Equipped %d / %d · swap any pet at any time", s.equippedCount or 0, s.petSlots or 0), Color3.fromRGB(230, 210, 255), true)
	-- Stage 24A: what the helping pets do now (was a line in the left column)
	note(petList, 0, workers ~= "" and ("Helping now: " .. workers) or "No pet is helping yet. Tap Equip.", Color3.fromRGB(255, 200, 140))
	if s.fighterOffer then
		local offer = make("Frame", { LayoutOrder = 0, Size = UDim2.new(1, 0, 0, BUTTON_H), BackgroundTransparency = 1 }, petList)
		local b = make("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(170, 125, 30),
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			Text = "Pick your free fighter!",
		}, offer)
		corner(b, 8)
		b.Activated:Connect(function()
			Panels.OpenFighterChoice()
		end)
	end
	local pets = s.pets or {}
	if #pets == 0 then
		note(petList, 1, string.format("No pets yet. Buy and hatch a Meadow Egg (%s Coins) at the Egg / Pet Shop, south of the plaza.", commas(Config.Eggs[Config.FirstEgg].price)), Color3.fromRGB(200, 200, 200))
		return
	end
	local levelBonus = Config.PetMerge and Config.PetMerge.levelBonus or 0
	local showedMergeTip = false
	for i, pet in ipairs(pets) do
		local level = tonumber(pet.level) or 1
		local merge = type(pet.merge) == "table" and pet.merge or nil -- nil on an older server
		if merge and not showedMergeTip then
			showedMergeTip = true
			note(petList, 1, "Two the same? Make one stronger! Merging uses up spare Level 1 copies. Locked and equipped pets are never used.", Color3.fromRGB(200, 200, 215))
		end
		local row = make("Frame", { LayoutOrder = i + 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, petList)
		make("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, row)
		local top = make("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, ROW_BUTTON_H + 4), BackgroundTransparency = 1 }, row)
		local effectName = Config.WorkerEffectNames[pet.effect] or pet.effect
		-- each level above 1 adds levelBonus of the starting value (same sum as the server)
		-- D-111: plus the whole variant boost (farm work counts all of it)
		local farmBoost, fightBoost = tonumber(pet.farmBoost) or 0, tonumber(pet.fightBoost) or 0
		local shownValue = pet.value * (1 + levelBonus * (level - 1)) * (1 + farmBoost)
		local shownName = type(pet.title) == "string" and pet.title or pet.name
		local variantDef = Config.GetVariant and Config.GetVariant(pet.variant)
		local boostText = if farmBoost > 0 then string.format("\n✨ +%d%% farm · +%d%% fight", math.floor(farmBoost * 100 + 0.5), math.floor(fightBoost * 100 + 0.5)) else ""
		-- Stage 16: a Harvester shows how it picks and what it is doing now
		local petDef = type(pet.species) == "string" and Config.Pets[pet.species] or nil
		local harvest = pet.role == "Harvester" and petDef and petDef.harvest or nil
		-- Stage 14: a fighter shows its class, pet move and ultimate
		local move = petDef and petDef.move and Config.Combat.petMoves[petDef.move] or nil
		local ultimate = petDef and petDef.ultimate and Config.Combat.ultimates[petDef.ultimate] or nil
		make("TextLabel", {
			Size = UDim2.new(1, -140, 1, 0),
			BackgroundTransparency = 1,
			TextColor3 = rarityColor(pet.rarity),
			Font = pet.equipped and Enum.Font.GothamBold or Enum.Font.Gotham,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			RichText = true,
			Text = (move and string.format("%s%s · %s · Lv %d\n%s · %s fighter", pet.equipped and "✔ " or "", shownName, pet.rarity, level, pet.role, petDef.class) or harvest and string.format("%s%s · %s · Harvester\nPulls %s", pet.equipped and "✔ " or "", shownName, pet.rarity, harvest.pace) or string.format(
				"%s%s · %s · Lv %d\n+%d%% %s%s",
				pet.equipped and "✔ " or "",
				shownName,
				pet.rarity,
				level,
				math.floor(shownValue * 100 + 0.5),
				effectName,
				(pet.crop and pet.crop ~= "") and string.format(" · ♥ %s ×%.1f", pet.crop, Config.WorkerFavoriteMult) or ""
			)) .. (if variantDef and variantDef.id ~= "Normal" then string.format('<font color="#%s">%s</font>', variantDef.color:ToHex(), boostText) else boostText),
		}, top)
		local rest = math.ceil((tonumber(pet.restUntil) or 0) - workspace:GetServerTimeNow())
		if rest > 0 then
			local words = top:FindFirstChildOfClass("TextLabel")
			if words then
				words.Text ..= string.format("\n💤 Rests after a failed raid (%d min)", math.ceil(rest / 60))
			end
		end
		local id = pet.id
		local eq = rowButton(top, pet.equipped and "Unequip" or "Equip", -136, 86, pet.equipped and Color3.fromRGB(110, 70, 60) or Color3.fromRGB(50, 120, 70))
		eq.MouseButton1Click:Connect(function()
			PetActionRemote:FireServer(pet.equipped and "unequip" or "equip", id)
		end)
		local lock = rowButton(top, pet.locked and "🔒" or "🔓", -44, 42, pet.locked and Color3.fromRGB(160, 120, 30) or Color3.fromRGB(70, 70, 80))
		lock.MouseButton1Click:Connect(function()
			PetActionRemote:FireServer("lock", id)
		end)
		if move and ultimate then
			local box = make("Frame", {
				LayoutOrder = 2,
				Size = UDim2.new(1, 0, 0, pet.equipped and ROW_BUTTON_H + 8 or 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Color3.fromRGB(60, 34, 34),
				BackgroundTransparency = 0.3,
			}, row)
			corner(box, 8)
			make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, box)
			make("TextLabel", {
				Size = UDim2.new(1, pet.equipped and -100 or -4, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(240, 220, 215),
				Font = Enum.Font.Gotham,
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				Text = string.format("%s: %s.\nUltimate: %s.%s", move.name, move.says, ultimate.name, pet.role == "Guardian" and "\nGuards your farm when it is out." or ""),
			}, box)
			if pet.equipped then
				local b = make("TextButton", {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, 0, 0, 0),
					Size = UDim2.new(0, 92, 0, ROW_BUTTON_H),
					BackgroundColor3 = pet.battle and Color3.fromRGB(170, 60, 50) or Color3.fromRGB(80, 84, 96),
					TextColor3 = Color3.new(1, 1, 1),
					Font = Enum.Font.GothamBold,
					TextSize = 13,
					TextWrapped = true,
					Text = pet.battle and "⚔ With you" or "Fight with me",
				}, box)
				corner(b, 8)
				b.Activated:Connect(function()
					if not pet.battle then
						PetActionRemote:FireServer("battle", id)
					end
				end)
			end
		end
		if harvest then
			local statusText, statusColor = "Resting. Put it out: it pulls ripe crops while you are in the game.", Color3.fromRGB(225, 220, 240)
			if pet.equipped then
				local status = HARVESTER_STATUS[harvesterState] or HARVESTER_STATUS.idle
				statusText, statusColor = status.text, status.color
			end
			local box = make("Frame", {
				LayoutOrder = 2,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Color3.fromRGB(58, 48, 26),
				BackgroundTransparency = 0.3,
			}, row)
			corner(box, 8)
			make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, box)
			make("TextLabel", {
				Size = UDim2.new(1, -4, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				TextColor3 = statusColor,
				Font = Enum.Font.Gotham,
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				Text = harvest.special .. ".\n" .. statusText,
			}, box)
		end
		if merge then
			-- Stage 10: what the next level costs and what is missing, or the Level 15 choice
			local text: string
			local buttonText: string? = nil
			local buttonColor = Color3.fromRGB(80, 84, 96)
			local onClick: (() -> ())? = nil
			if merge.maxed then
				local options = type(pet.choices) == "table" and pet.choices or {}
				local chosen = tonumber(pet.choice) or 0
				if options[chosen] then
					text = "★ Level 15 power: " .. tostring(options[chosen])
				elseif #options > 0 then
					text = "Level 15! Pick its power. It stays forever."
					buttonText = "Choose"
					buttonColor = Color3.fromRGB(170, 125, 30)
					onClick = function()
						Panels.OpenChoice({ id = id, name = pet.name, choices = options })
					end
				else
					text = "Level 15 (the highest level)"
				end
			else
				local need, have, cost = tonumber(merge.need) or 0, tonumber(merge.have) or 0, tonumber(merge.cost) or 0
				local missing = {}
				if have < need then
					table.insert(missing, string.format("%d more spare %s", need - have, plural(need - have, "copy", "copies")))
				end
				if coins < cost then
					table.insert(missing, commas(cost - coins) .. " more Coins")
				end
				text = string.format("Level %d: %s Coins + %d spare %s (you have %d)", level + 1, commas(cost), need, plural(need, "copy", "copies"), have)
				if #missing > 0 then
					text ..= "\nMissing: " .. table.concat(missing, ", ")
				end
				buttonText = "Merge"
				buttonColor = #missing == 0 and Color3.fromRGB(50, 120, 70) or Color3.fromRGB(80, 84, 96)
				-- a grey Merge can still be pressed: the server then says exactly what is missing
				onClick = function()
					PetActionRemote:FireServer("merge", id)
				end
			end
			local bottom = make("Frame", {
				LayoutOrder = 3,
				Size = UDim2.new(1, 0, 0, ROW_BUTTON_H + 8),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Color3.fromRGB(44, 36, 58),
				BackgroundTransparency = 0.3,
			}, row)
			corner(bottom, 8)
			make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, bottom)
			make("TextLabel", {
				Size = UDim2.new(1, buttonText and -94 or -4, 0, ROW_BUTTON_H),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(225, 220, 240),
				Font = Enum.Font.Gotham,
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				Text = text,
			}, bottom)
			if buttonText then
				local b = make("TextButton", {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, 0, 0, 0),
					Size = UDim2.new(0, 86, 0, ROW_BUTTON_H),
					BackgroundColor3 = buttonColor,
					TextColor3 = Color3.new(1, 1, 1),
					Font = Enum.Font.GothamBold,
					TextSize = 14,
					Text = buttonText,
				}, bottom)
				corner(b, 8)
				local click = onClick
				b.MouseButton1Click:Connect(function()
					if click then
						click()
					end
				end)
			end
		end
	end
end

------------------------------------------------------------------------------------------
-- Stage 14: the egg shop. Every egg shows its price, its Level and the chance of every pet
-- before anyone buys. Display only: the server checks the Level, the Coins and the distance.
------------------------------------------------------------------------------------------
local lastEggSignature = ""
local function renderEggShop(s: { [string]: any })
	if eggPanel.Visible then
		FirstFiveMinutes.Lesson("dice") -- D-111: "Roll dice. More luck!"
	end
	local level, coins = tonumber(s.level) or 0, tonumber(s.coins) or 0
	local found = type(s.social) == "table" and type(s.social.guide) == "table" and s.social.guide.pets or {}
	local parts = {}
	for _, eggId in ipairs(Config.EggOrder) do
		local egg = Config.Eggs[eggId]
		local n = 0
		for _, o in ipairs(egg.odds) do
			n += found[o.pet] and 1 or 0
		end
		table.insert(parts, string.format("%s:%s:%d", tostring(level >= egg.level), tostring(coins >= egg.price), n))
	end
	table.insert(parts, tostring(Config.DiceCount and Config.DiceCount(level) or 0))
	local signature = table.concat(parts, "|")
	if signature == lastEggSignature then
		return
	end
	lastEggSignature = signature
	clearList(eggList)
	note(eggList, 0, "Hatch a pet! Farm pets help your crops. Guardians and Raiders fight.", Color3.fromRGB(190, 230, 255), true)
	-- D-111: the dice and the variant chances, before anyone buys
	if Config.DiceCount and Config.PetVariants then
		local n = Config.DiceCount(level)
		local nextAt = if n < Config.Dice.max then (n * Config.Dice.perLevels) else nil
		local V = Config.PetVariants
		local chances = {}
		for _, id in ipairs(V.order) do
			local v = V.list[id]
			if v.chance > 0 then
				table.insert(chances, string.format("%s %s%% (+%d%%)", v.name, tostring(v.chance), math.floor(v.boost * 100 + 0.5)))
			end
		end
		note(
			eggList,
			0,
			string.format(
				"🎲 You roll %d %s before an egg opens%s. Each die adds luck: rarer pets and variants come more often.\nVariants at luck x1: %s · Huge %s%% (+%d%%). Fights count at most +%d%%.",
				n,
				n == 1 and "die" or "dice",
				nextAt and string.format(" (one more at Level %d)", nextAt) or "",
				table.concat(chances, " · "),
				tostring(V.huge.chance),
				math.floor(V.huge.boost * 100 + 0.5),
				math.floor(V.fightCap * 100 + 0.5)
			),
			Color3.fromRGB(230, 215, 255)
		)
	end
	for i, eggId in ipairs(Config.EggOrder) do
		local egg = Config.Eggs[eggId]
		local levelOk, coinsOk = level >= egg.level, coins >= egg.price
		local row = make("Frame", {
			LayoutOrder = i,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Color3.fromRGB(34, 48, 58),
			BackgroundTransparency = 0.3,
		}, eggList)
		corner(row, 8)
		make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, row)
		local lines = { string.format('<b><font size="16">%s</font></b>\n%s Coins%s', egg.name, commas(egg.price), levelOk and "" or string.format(" · Level %d", egg.level)) }
		for _, o in ipairs(Config.EggPercents(egg)) do
			local def = Config.GetPet(o.pet)
			if def then
				table.insert(lines, string.format('%s%.0f%%  <font color="#%s">%s</font> · %s', found[o.pet] and "✔ " or "", o.percent, rarityColor(def.rarity):ToHex(), def.name, def.role == "Worker" and "farm" or def.role))
			end
		end
		make("TextLabel", {
			Size = UDim2.new(1, -96, 0, BUTTON_H),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			TextColor3 = Color3.fromRGB(230, 235, 240),
			Font = Enum.Font.Gotham,
			TextSize = 13,
			RichText = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Text = table.concat(lines, "\n"),
		}, row)
		local b = make("TextButton", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.new(0, 88, 0, BUTTON_H),
			BackgroundColor3 = levelOk and coinsOk and Color3.fromRGB(50, 120, 70) or Color3.fromRGB(80, 84, 96),
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextWrapped = true,
			Text = levelOk and "Hatch" or "Level " .. egg.level,
		}, row)
		corner(b, 8)
		b.Activated:Connect(function()
			PetActionRemote:FireServer("hatch", eggId) -- a grey button still asks: the server says what is missing
		end)
	end
end

------------------------------------------------------------------------------------------
-- Stage 16: the Harvester Shop (PET_CATALOGUE.md section 4). Every row says what the pet
-- does, its price and the Level it needs. Buying is asked twice (Buy, then Sure?), because
-- the prices are large. Display only: the server checks the Level, the Coins, the shop
-- distance and "one of each". Robux buying is in the Shop panel (Stage 24B, StorePanels).
------------------------------------------------------------------------------------------
local lastHarvSignature = ""
local function renderHarvesterShop(s: { [string]: any })
	local order = Config.HarvesterOrder
	local prices = Config.HarvesterPrices
	local rules = Config.Harvester
	if type(order) ~= "table" or type(prices) ~= "table" or type(rules) ~= "table" then
		return -- an older Config: no shop
	end
	local level, coins = tonumber(s.level) or 0, tonumber(s.coins) or 0
	local owned: { [string]: boolean } = {}
	for _, pet in ipairs(s.pets or {}) do
		if type(pet.species) == "string" then
			owned[pet.species] = true
		end
	end
	local parts = {}
	for _, id in ipairs(order) do
		local def = Config.Pets[id]
		local price = def and prices[def.rarity]
		if def and price then
			table.insert(parts, string.format("%s:%s:%s:%s", id, tostring(owned[id] == true), tostring(level >= price.level), tostring(coins >= price.coins)))
		end
	end
	local signature = table.concat(parts, "|")
	if signature == lastHarvSignature then
		return
	end
	lastHarvSignature = signature
	clearList(harvList)
	note(harvList, 0, "It pulls crops for you!", Color3.fromRGB(255, 225, 150), true)
	note(
		harvList,
		1,
		string.format(
			"You get the exact pet you pick. One Harvester works at a time, in a pet slot, while you are in the game. It stops when your bag holds %d crops. It leaves Giant crops and your favourite crops for you, and your own Perfect Pulls still pay more.",
			tonumber(rules.bagLimit) or 0
		),
		Color3.fromRGB(215, 210, 195)
	)
	for i, id in ipairs(order) do
		local def = Config.Pets[id]
		local price = def and prices[def.rarity]
		local harvest = def and def.harvest
		if def and price and harvest then
			local row = make("Frame", {
				LayoutOrder = i + 1,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Color3.fromRGB(52, 44, 26),
				BackgroundTransparency = 0.3,
			}, harvList)
			corner(row, 8)
			make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, row)
			local levelOk, coinsOk = level >= price.level, coins >= price.coins
			make("TextLabel", {
				Size = UDim2.new(1, -96, 0, BUTTON_H),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				TextColor3 = Color3.fromRGB(235, 230, 215),
				Font = Enum.Font.Gotham,
				TextSize = 13,
				RichText = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				Text = string.format(
					'<b><font color="#%s">%s · %s</font></b>\nPulls %s. %s.\n%s Coins · Level %d%s\n%s',
					rarityColor(def.rarity):ToHex(),
					def.name,
					def.rarity,
					harvest.pace,
					harvest.special,
					commas(price.coins),
					price.level,
					levelOk and "" or string.format(" (you are Level %d)", level),
					if rules.robuxOnSale then string.format("or %d Robux in the Shop (More)", price.robux) else "Robux: coming later"
				),
			}, row)
			local text, color = "Buy", Color3.fromRGB(50, 120, 70)
			if owned[id] then
				text, color = "Owned", Color3.fromRGB(70, 70, 80)
			elseif not levelOk then
				text, color = "Level " .. price.level, Color3.fromRGB(80, 84, 96)
			elseif not coinsOk then
				color = Color3.fromRGB(80, 84, 96) -- can still be pressed: the server says what is missing
			end
			local b = make("TextButton", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 0, 0, 0),
				Size = UDim2.new(0, 88, 0, BUTTON_H),
				BackgroundColor3 = color,
				TextColor3 = Color3.new(1, 1, 1),
				Font = Enum.Font.GothamBold,
				TextSize = 14,
				TextWrapped = true,
				Text = text,
			}, row)
			corner(b, 8)
			if not owned[id] then
				local armedAt = 0
				b.Activated:Connect(function()
					if levelOk and coinsOk and os.clock() - armedAt > 4 then
						-- first press: ask once more, the price is large
						armedAt = os.clock()
						b.Text = "Sure?"
						b.BackgroundColor3 = Color3.fromRGB(170, 125, 30)
						task.delay(4, function()
							if b.Parent and b.Text == "Sure?" then
								b.Text, b.BackgroundColor3 = text, color
							end
						end)
						return
					end
					armedAt = 0
					b.Text, b.BackgroundColor3 = text, color
					PetActionRemote:FireServer("buyHarvester", id)
				end)
			end
		end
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
	-- Stage 24A: lessons about a menu button make that tile glow (a tile in More lights More)
	onLesson = function(id: string)
		local tile = ({ daily = "daily", guide = "guide", levels = "level", locked = "level", traits = "level", settings = "settings", helper = "farmcrew", crew = "farmcrew", arena = "arena", codes = "codes", shop = "shop" })[id]
		if tile then
			TopMenu.GlowOne(tile, 6)
		end
	end,
	-- Stage 24A: a lesson card waits while a menu panel or the More list is open
	menuOpen = function(): boolean
		if TopMenu.MoreOpen() then
			return true
		end
		for _, panel in ipairs(sidePanels) do
			if panel.Visible then
				return true
			end
		end
		return false
	end,
})
FarmWorld.Init({
	gui = gui,
	make = make,
	corner = corner,
	commas = commas,
	tutorialActive = FirstFiveMinutes.TutorialActive,
})
-- Stage 24A: the night and weather pill (FarmWorld) sits top right. It lives in a holder whose
-- right padding keeps it clear of the phone's big HIT button, and on a narrow screen it wraps
-- onto two lines instead of running into the top-left menu.
do
	local pill = gui:FindFirstChild("WorldPill")
	if pill and pill:IsA("TextLabel") then
		local holder = make("Frame", { Name = "WorldPillHolder", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
		local pad = make("UIPadding", {}, holder)
		pill.Parent = holder
		pill.TextWrapped = true
		pill.AutomaticSize = Enum.AutomaticSize.XY
		local limit = make("UISizeConstraint", {}, pill)
		local function fit()
			local scale = math.max(0.01, uiScale.Scale)
			local reserved = 0
			local combat = player.PlayerGui:FindFirstChild("CombatHUD")
			local hit = combat and combat:FindFirstChild("Strike")
			if hit and hit:IsA("GuiObject") and hit.Visible and hit.AbsolutePosition.Y < 140 then
				reserved = math.max(0, gui.AbsoluteSize.X - hit.AbsolutePosition.X) / scale
			end
			pad.PaddingRight = UDim.new(0, reserved)
			local row = TopMenu.Frames()
			local free = gui.AbsoluteSize.X / scale - reserved - (row.Position.X.Offset + row.AbsoluteSize.X / scale) - 30
			limit.MaxSize = Vector2.new(math.max(140, free), math.huge)
		end
		fit()
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		uiScale:GetPropertyChangedSignal("Scale"):Connect(fit)
		TopMenu.Frames():GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
			task.delay(0.5, fit) -- the HIT button shows or hides with the device
		end)
		task.delay(3, fit) -- the fight HUD starts a little later
		FightScreen.Slide(pill, UDim2.new(0.5, 0, 0, -180)) -- FightScreen.Init only finds it in the HUD itself
	end
end

-- If Panels fails to start, the rest of the HUD keeps working.
do
	local ok, err = pcall(Panels.Init, {
		gui = gui,
		menu = menu,
		make = make,
		corner = corner,
		commas = commas,
		floatText = floatText,
		note = note,
		clearList = clearList,
		sidePanel = sidePanel,
		togglePanel = togglePanel,
		topButton = topButton,
		topMenu = TopMenu,
		preferredInput = preferredInput,
		tutorialActive = FirstFiveMinutes.TutorialActive,
		lesson = FirstFiveMinutes.Lesson,
		revealing = FirstFiveMinutes.Revealing,
	})
	if not ok then
		warn("[GameplayClient] Panels.Init failed: " .. tostring(err))
	end
end

-- Stage 24A: Settings and the Help book (MenuPanels), in the More list of the top-left menu.
do
	local ok, err = pcall(MenuPanels.Init, {
		make = make,
		corner = corner,
		note = note,
		clearList = clearList,
		sidePanel = sidePanel,
		togglePanel = togglePanel,
		lesson = FirstFiveMinutes.Lesson,
		replay = FirstFiveMinutes.Replay,
	})
	if not ok then
		warn("[GameplayClient] MenuPanels.Init failed: " .. tostring(err))
	end
	TopMenu.Add({ id = "settings", icon = "⚙️", label = "Settings", tip = "Settings", more = true, order = 50, onClick = function()
		MenuPanels.Toggle("Settings")
	end })
	TopMenu.Add({ id = "help", icon = "❓", label = "Help", tip = "See lessons again", more = true, order = 60, onClick = function()
		MenuPanels.Toggle("Help")
	end })
	-- Stage 24B (D-114): the Robux shop and codes
	local okStore, errStore = pcall(StorePanels.Init, {
		make = make,
		corner = corner,
		note = note,
		clearList = clearList,
		sidePanel = sidePanel,
		togglePanel = togglePanel,
		lesson = FirstFiveMinutes.Lesson,
		rarityColor = rarityColor,
		commas = commas,
	})
	if not okStore then
		warn("[GameplayClient] StorePanels.Init failed: " .. tostring(errStore))
	end
	TopMenu.Add({ id = "shop", icon = "🛍️", label = "Shop", tip = "Shop: pets and a fifth slot", more = true, order = 45, onClick = function()
		StorePanels.Toggle("Shop")
	end })
	TopMenu.Add({ id = "codes", icon = "🎟️", label = "Codes", tip = "Use a code", more = true, order = 46, onClick = function()
		StorePanels.Toggle("Codes")
	end })
end

-- D-100: during a fight the farm HUD slides away and popups wait (Combat/FightScreen).
FightScreen.Slide(column, UDim2.new(0, -420, 0.48, 0), true)
do -- the top-left menu goes up and away too (D-100, Stage 24A)
	local row, more = TopMenu.Frames()
	FightScreen.Slide(row, UDim2.new(0, 10, 0, -160), true)
	FightScreen.Slide(more, UDim2.new(0, 10, 0, -600))
	FightScreen.OnChange(function(fighting: boolean)
		if fighting then
			TopMenu.ToggleMore(false)
		end
	end)
end
FightScreen.Slide(fxLayer, UDim2.new(0, 245, 0.6, 0)) -- server lines stay readable, at the left edge
FightScreen.Init({ gui = gui, sidePanels = sidePanels })

-- Stage 12 movement (double jump, dodge, side jump, dash-jump) and Stage 13 combat (controls, HUD,
-- effects). Both are optional: if one is missing or fails, the rest of the HUD keeps working.
local CombatClient: any = nil
task.spawn(function()
	local ok, err = pcall(function()
		local module = script.Parent:WaitForChild("MovementInput", 10)
		if not module then
			error("MovementInput not found")
		end
		local MovementInput = require(module) :: any
		MovementInput.Start()
	end)
	if not ok then
		warn("[GameplayClient] Movement did not start: " .. tostring(err))
	end
end)
task.spawn(function()
	local ok, err = pcall(function()
		local module = script.Parent:WaitForChild("ShiftLock", 10)
		if not module then
			error("ShiftLock not found")
		end
		local ShiftLock = require(module) :: any
		ShiftLock.Start()
	end)
	if not ok then
		warn("[GameplayClient] Shift lock did not start: " .. tostring(err))
	end
end)
task.spawn(function()
	local ok, err = pcall(function()
		(require(script.Parent:WaitForChild("KeyGuide")) :: any).Start()
	end)
	if not ok then
		warn("[GameplayClient] The key guide did not start: " .. tostring(err))
	end
end)
task.spawn(function()
	local ok, err = pcall(function()
		local folder = script.Parent:WaitForChild("Combat", 10)
		local module = folder and folder:WaitForChild("CombatClient", 10)
		if not module then
			error("Combat/CombatClient not found")
		end
		CombatClient = require(module) :: any
		CombatClient.Start({
			preferredInput = preferredInput,
			tutorialActive = FirstFiveMinutes.TutorialActive,
			panels = Panels,
		})
	end)
	if not ok then
		warn("[GameplayClient] Combat did not start: " .. tostring(err))
	end
end)

task.spawn(function() -- Stage 17: the Arena board, the waiting line and "opponent found"
	local ok, err = pcall(function()
		local folder = script.Parent:WaitForChild("Combat", 10) :: Instance
		arenaScreen = require(folder:WaitForChild("ArenaScreen", 10) :: ModuleScript) :: any
		arenaScreen.Start({
			preferredInput = preferredInput,
			tutorialActive = FirstFiveMinutes.TutorialActive,
			lesson = FirstFiveMinutes.Lesson,
		})
	end)
	if not ok then
		warn("[GameplayClient] The Arena screen did not start: " .. tostring(err))
	end
end)

task.spawn(function() -- Stage 15: the raid duel's cards, countdown and result
	local ok, err = pcall(function()
		local folder = script.Parent:WaitForChild("Combat", 10) :: Instance
		(require(folder:WaitForChild("DuelScreen", 10) :: ModuleScript) :: any).Start(preferredInput)
	end)
	if not ok then
		warn("[GameplayClient] The duel screen did not start: " .. tostring(err))
	end
end)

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
local menuTaught = false
local function refreshMenuText(s: { [string]: any })
	local keys = preferredInput() == "KeyboardAndMouse"
	-- with a Harvester out the bag has a limit for it (Stage 16), so show how full it is
	local limit = type(s.harvester) == "table" and Config.Harvester and tonumber(Config.Harvester.bagLimit) or nil
	local _ = keys -- the key shows on the tile's corner (TopMenu)
	TopMenu.SetCaption("bag", string.format("Bag %d%s", sum(s.inventory, "count"), limit and ("/" .. limit) or ""))
	TopMenu.SetCaption("pets", string.format("Pets %d", #(s.pets or {})))
	TopMenu.OnInput()
end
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
		FightScreen.Feedback(lastState, s, feedback)
	end
	lastState = s
	myLevel = tonumber(s.level) or 0
	ClientSettings.FromState(s.settings)
	grabFast = math.clamp(tonumber(s.grabFaster) or 0, 0, 2)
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
	-- Stage 22: the next goal, from the list of what each Level opens (the reward when nothing opens)
	local nu = s.nextUnlock
	if type(nu) == "table" and type(nu.items) == "table" and #nu.items > 0 then
		local names = {}
		for _, u in ipairs(nu.items) do
			table.insert(names, tostring(u.text))
		end
		rewardLabel.Text = string.format("Next at Level %d: %s", tonumber(nu.level) or 0, table.concat(names, ", "))
	else
		rewardLabel.Text = s.nextRewardLevel and string.format("Next reward at Level %d: %s", s.nextRewardLevel, s.nextRewardText or "") or ""
	end
	local boost = s.boostRemaining or 0
	boostLabel.Visible = boost > 0
	if boost > 0 then
		boostLabel.Text = string.format("Welcome Boost: %s left (2x growth & XP, +50%% harvests & sales)", mmss(boost))
	end
	local effects = s.workerEffects or {}
	workerLabel.Text = #effects > 0 and ("Worker pets: " .. table.concat(effects, ", ")) or "Worker pets: none equipped"
	local expansionReady = false
	local farm = s.farm or {}
	local exp = s.nextExpansion
	if exp then
		local ready = s.level >= exp.level and (s.coins or 0) >= exp.coins
		expansionReady = ready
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
	refreshMenuText(s)
	-- Stage 24A: the left column keeps what is used every minute. Worker pets are listed in
	-- the Pets panel; the next expansion shows here only once it can be bought.
	workerLabel.Visible = false
	local tutorialOn = FirstFiveMinutes.TutorialActive()
	if tutorialOn then
		-- one thing at a time (TUTORIAL.md section 3): only Coins, seeds and Level stay
		for _, label in ipairs({ rewardLabel, boostLabel, workerLabel, expansionLabel }) do
			label.Visible = false
		end
	else
		expansionLabel.Visible = expansionReady
	end
	-- New players see only the tiles for things they have met (TUTORIAL.md section 3, rule 4).
	for _, id in ipairs({ "farm", "spawn", "market", "arena", "help", "shop", "codes" }) do -- shop, codes: Stage 24B
		TopMenu.SetShown(id, not tutorialOn)
	end
	local pending = FirstFiveMinutes.LessonPending("topMenu")
	if not tutorialOn and not menuTaught and pending ~= nil then
		menuTaught = true
		if pending then
			FirstFiveMinutes.Lesson("topMenu") -- "Your buttons are up here!" (once, saved)
			task.delay(1, function()
				TopMenu.Glow(6)
			end)
		end
	end
	renderInventory(s.inventory or {})
	renderPets(s)
	renderEggShop(s)
	renderHarvesterShop(s)
	pcall(StorePanels.OnState, s) -- Stage 24B
	-- last, and guarded: the new snapshot keys (social, roles, ward, carrying) are optional
	local ok, err = pcall(Panels.OnState, s)
	if not ok then
		warn("[GameplayClient] Panels.OnState failed: " .. tostring(err))
	end
end)

-- The player switched device (keyboard + mouse, gamepad or touch): new key hints and layout.
pcall(function()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		if lastState then
			refreshMenuText(lastState)
		end
		local ok, err = pcall(Panels.OnInput)
		if not ok then
			warn("[GameplayClient] Panels.OnInput failed: " .. tostring(err))
		end
		if CombatClient then
			pcall(CombatClient.OnInput)
		end
	end)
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
	if preferredInput() == "Gamepad" then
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
