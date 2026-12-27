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
local FarmLand = require(Shared:WaitForChild("FarmLand")) :: any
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
local StorePanels = require(script.Parent:WaitForChild("StorePanels")) -- Stage 24B: Codes
local PetMenu = require(script.Parent:WaitForChild("PetMenu")) :: any -- D-123: Eggs, Pets and Shop
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
require(script.Parent:WaitForChild("Music")).Start()
local HudColumn = require(script.Parent:WaitForChild("HudColumn")) -- D-124
local BagPanel = require(script.Parent:WaitForChild("BagPanel")) :: any
local Icons = require(script.Parent:WaitForChild("Icons")) :: any
local PetBodies = require(script.Parent:WaitForChild("PetBodies")) -- D-123: real pets in the world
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
local function play(name: string, volume: number?)
	Sounds.Play(name, 1, volume)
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
	elseif player:GetAttribute("InFight") == true or player:GetAttribute("InDuel") == true then
		notify(text) -- the corner: the middle belongs to the fight
	else
		require(script.Parent:WaitForChild("ShopMoments")).Toast(text, UiKit.BLUE)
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
	local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	for _, lot in ipairs(d:GetChildren()) do
		if body and FarmLand.Outside(lot, (body :: BasePart).Position) > 40 then
			continue -- nothing here is in reach (up to 120 plants on each of 16 farms)
		end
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
				local harvest = tile:FindFirstChild("HarvestPrompt") :: ProximityPrompt?
				local stealPrompt = tile:FindFirstChild("StealPrompt") :: ProximityPrompt?
				local unlocked = tile:GetAttribute("Unlocked") == true
				local ready = tile:GetAttribute("Ready") == true
				-- other players can help with a Giant crop's tug once the owner starts it
				local tug = tile:GetAttribute("Tug") == true
				local helping = not mine and not helper and tug
				if harvest then
					harvest.Enabled = unlocked and ready and (mine or helper or helping) and player:GetAttribute("Shovel") ~= true
					harvest.ActionText = tile:GetAttribute("Fruits") and "Pick" or helping and "Help pull!"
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
			local _ = flat
			farmFar = FarmLand.Outside(lot, root.Position) > 0
			-- not across a fight, unless you must run home with a crop
			-- only while it helps: for new players, and when you must run home with a crop
			-- (the first session has its own path of light)
			b.Enabled = farmFar and ((myLevel < 4 and not FightScreen.Fighting() and player:GetAttribute("InTutorial") ~= true) or player:GetAttribute("CarryingFrom") ~= nil)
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
-- HUD: the purse corner at the bottom left; on a phone at the top left, clear of the thumbstick
------------------------------------------------------------------------------------------
local corner3 = make("Frame", { Name = "PurseCorner", Size = UDim2.new(0, HudColumn.WIDTH, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, gui)
local column = make("Frame", {
	Name = "Column",
	Size = UDim2.new(0, HudColumn.WIDTH, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
}, corner3)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, column)

-- What is in it: HudColumn (D-124).

-- Menu: the button that is only there when it can be used (Ward), which Panels adds: top right under
-- the event pill, on a phone under the side tiles.
local menuCorner = make("Frame", { Name = "MenuCorner", Size = UDim2.fromOffset(200, 0), BackgroundTransparency = 1 }, gui)
local menu = make("Frame", { Name = "Menu", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, menuCorner)
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, menu)
local function placeMenu()
	local low = TopMenu.Low()
	corner3.AnchorPoint = Vector2.new(0, if low then 0 else 1)
	corner3.Position = if low then UDim2.fromOffset(14, 6) else UDim2.new(0, 16, 1, -14)
	menuCorner.AnchorPoint = Vector2.new(if low then 0 else 1, 0)
	menuCorner.Position = if low then UDim2.fromOffset(508, 18) else UDim2.new(1, -14, 0, 76)
	menuCorner.Size = UDim2.fromOffset(if low then 200 else 262, 0)
end
placeMenu()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeMenu)
-- Panels adds its tiles with this (Daily, Field Guide, Friends, Top players, Level).
local function topButton(def: any): TextButton
	return TopMenu.Add(def)
end

-- Teleport tiles (D-097, now in the top-left menu; Arena added in Stage 24A): the server
-- decides if the trip is allowed and says why not.
local TravelRemote = Remotes:WaitForChild("Travel") :: RemoteEvent
local StoreRemote = Remotes:WaitForChild("Store") :: RemoteEvent
local travelReadyAt = 0
local hasTeleport = false -- the Teleport Pass (D-148)
local TRAVEL = {
	{ id = "farm", icon = "🏡", label = "Farm", tip = "Go to my farm", order = 1 },
	{ id = "spawn", icon = "⛲", label = "Plaza", tip = "Go to the plaza", order = 2 },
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
			if place.id ~= "farm" and not hasTeleport then -- Roblox's window for the pass; the server says so when it is not on sale
				StoreRemote:FireServer("buy", "TeleportPass")
				return
			end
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

-- Side panels open in the middle, under the top-left menu, each with a close button. Only one is
-- open. They take the room there is: smaller on a phone (and scroll), bigger on a big screen.
local PANEL_TOP = 6 -- just under Roblox's top row
local PANEL_WIDTH = 640
local sidePanels: { Frame } = {}
local PANEL_COLOR = {
	Inventory = Color3.fromRGB(64, 176, 84), Daily = Color3.fromRGB(255, 146, 50), FieldGuide = Color3.fromRGB(40, 176, 140),
	FarmHelpers = Color3.fromRGB(64, 140, 246), Leaderboards = Color3.fromRGB(148, 88, 244), LevelPanel = Color3.fromRGB(240, 164, 36),
	Settings = Color3.fromRGB(96, 112, 206), HelpBook = Color3.fromRGB(52, 164, 226), Codes = Color3.fromRGB(240, 84, 156),
}
local PANEL_ICON = { Inventory = "bag", Daily = "daily", FieldGuide = "guide", FarmHelpers = "farmcrew", Leaderboards = "top", LevelPanel = "level", Settings = "settings", HelpBook = "help", Codes = "codes" }
local function anyPanelOpen()
	local open = false
	for _, p in ipairs(sidePanels) do
		open = open or p.Visible
	end
	player:SetAttribute("PanelOpen", open or nil) -- the key guide makes room
	gui.DisplayOrder = if open then 7 else 0 -- over the phone's HIT and Dash buttons while a panel is open
	UiKit.Blur("panel", open)
end
-- While a window is open only that window counts: everything else steps back.
local function quiet()
	local on = player:GetAttribute("PanelOpen") == true or player:GetAttribute("PopupOpen") == true
	corner3.Visible, menuCorner.Visible = not on, not on
	TopMenu.Quiet(on)
	local pill = gui:FindFirstChild("WorldPillHolder")
	if pill and pill:IsA("GuiObject") then
		pill.Visible = not on
	end
end
player:GetAttributeChangedSignal("PanelOpen"):Connect(quiet)
player:GetAttributeChangedSignal("PopupOpen"):Connect(quiet)
local function sidePanel(name: string, title: string, _color: Color3?, height: number?): (Frame, ScrollingFrame)
	local frame = make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0),
		Visible = false,
		Active = true, -- a click on the panel is not a punch (Stage 13: the mouse strikes)
	}, gui)
	table.insert(sidePanels, frame)
	local pop = make("UIScale", {}, frame)
	local base = 1
	local function fitPanel()
		local s = math.max(0.01, uiScale.Scale)
		local w, h = gui.AbsoluteSize.X / s, gui.AbsoluteSize.Y / s
		base = math.clamp((h - PANEL_TOP) / 640, 1, 1.5)
		local high = math.min((height or 300) + 70, (h - PANEL_TOP - 8) / base)
		frame.Size = UDim2.fromOffset(math.min(PANEL_WIDTH, (w - 20) / base), high)
		frame.Position = UDim2.new(0.5, 0, 0, PANEL_TOP + math.max(0, (h - PANEL_TOP - 8 - high * base) * 0.35))
		pop.Scale = base
	end
	fitPanel()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPanel)
	uiScale:GetPropertyChangedSignal("Scale"):Connect(fitPanel)
	UiKit.Window(frame, PANEL_COLOR[name] or Color3.fromRGB(70, 104, 246))
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		anyPanelOpen()
		if frame.Visible then
			pop.Scale = base * 0.9
			UiKit.Tween(pop, 0.22, { Scale = base }, Enum.EasingStyle.Back)
		end
	end)
	Icons.Make(frame, PANEL_ICON[name] or "level", { Position = UDim2.fromOffset(-20, -30), Size = UDim2.fromOffset(108, 108), Rotation = -8, ZIndex = 3 })
	UiKit.Text(frame, title, 38, { Position = UDim2.new(0, 94, 0, 8), Size = UDim2.new(1, -160, 0, 50), TextTruncate = Enum.TextTruncate.AtEnd }, true):SetAttribute("Skinned", true)
	local close = UiKit.Button(frame, "X", UiKit.RED, { Name = "Close", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -16, 0, 16), Size = UDim2.fromOffset(60, 64), ZIndex = 4 }, function()
		frame.Visible = false
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(frame) then
			GuiService.SelectedObject = nil
		end
	end)
	local list = make("ScrollingFrame", {
		Name = "List",
		Position = UDim2.new(0, 16, 0, 74),
		Size = UDim2.new(1, -32, 1, -96),
		BackgroundColor3 = UiKit.INK,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
	}, frame)
	corner(list, 14)
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, list)
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	return frame, list
end
local invPanel = BagPanel.Init({ sidePanel = sidePanel, commas = commas })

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
			close = which:FindFirstChild("Close") or (if which.Name == "PetMenu" then PetMenu.Close else nil)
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
TopMenu.Add({ id = "bag", icon = "🎒", label = "Bag", tip = "My crops", key = Enum.KeyCode.I, side = true, order = 12, onClick = function()
	togglePanel(invPanel)
end })
TopMenu.Add({ id = "pets", icon = "🐾", label = "Pets", tip = "My pets", key = Enum.KeyCode.P, side = true, order = 13, onClick = function()
	PetMenu.Toggle("Pets")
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
	if player:GetAttribute("HatchScene") then
		return -- an egg is opening: no menu behind it
	end
	-- Stage 24A: close a panel with Esc (Roblox also opens its own menu on Esc), with B on a
	-- controller while the selection is in our menus, or with a click or tap on the world.
	if key == Enum.KeyCode.Escape then
		closeTop()
		return
	end
	if key == Enum.KeyCode.ButtonB then
		local selected = GuiService.SelectedObject
		-- an open window always closes, wherever the selection is (it can sit on a sign in the world)
		if player:GetAttribute("PanelOpen") == true or selected and (selected:IsDescendantOf(gui) or selected:FindFirstAncestor("PetMenuGui")) then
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
		PetMenu.Toggle("Pets")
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
		TopMenu.ToggleMore(false)
	elseif which == "Pets" then
		PetMenu.Toggle("Pets", true)
	elseif which == "Eggs" then
		PetMenu.Toggle("Eggs", true)
	elseif which == "Harvesters" then
		PetMenu.Toggle("Harvesters", true)
	elseif which == "Arena" then
		togglePanel(nil) -- the board is a card of its own (Combat/ArenaScreen)
		TopMenu.ToggleMore(false)
	end
end)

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
		TextSize = 17,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
	}, list)
end

------------------------------------------------------------------------------------------
-- Crops in the bag: BagPanel. Pets, eggs, Harvesters and the Robux shop: PetMenu (D-123).
------------------------------------------------------------------------------------------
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
		local tile = ({ traits = "level", egg = "pets", merge = "pets", luck = "pets", fightBots = "arena" })[id]
		if tile then
			TopMenu.GlowOne(tile, 6)
		end
	end,
	closePanels = function()
		togglePanel(nil)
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
	preferredInput = preferredInput,
	myLot = myLot,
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
		local limit = make("UISizeConstraint", {}, pill)
		local function fit()
			local scale = math.max(0.01, uiScale.Scale)
			local reserved = 0
			local combat = player.PlayerGui:FindFirstChild("CombatHUD")
			local hit = combat and combat:FindFirstChild("Strike")
			if hit and hit:IsA("GuiObject") and hit.Visible and hit.AbsolutePosition.Y < pill.AbsolutePosition.Y + pill.AbsoluteSize.Y + 12 then -- only when it is beside the pill
				reserved = math.max(0, gui.AbsoluteSize.X - hit.AbsolutePosition.X) / scale
			end
			pad.PaddingRight = UDim.new(0, reserved)
			local free = gui.AbsoluteSize.X / scale * 0.4 - reserved
			limit.MaxSize = Vector2.new(math.max(140, free), math.huge)
		end
		fit()
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			fit()
			task.delay(0.6, fit) -- the HIT button finds its new place a moment later
		end)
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
	})
	if not okStore then
		warn("[GameplayClient] StorePanels.Init failed: " .. tostring(errStore))
	end
	local okPets, errPets = pcall(PetMenu.Init, {
		register = function(frame: Frame)
			table.insert(sidePanels, frame)
			frame:GetPropertyChangedSignal("Visible"):Connect(anyPanelOpen)
		end,
		togglePanel = togglePanel,
		rarityColor = rarityColor,
		commas = commas,
		lesson = FirstFiveMinutes.Lesson,
		hot = function(id: string, on: boolean)
			TopMenu.SetHot(id, on, if on then "A season gift is ready!" else nil)
		end,
		preferredInput = preferredInput,
		openChoice = function(info: any)
			Panels.OpenChoice(info)
		end,
		openFighterChoice = function()
			Panels.OpenFighterChoice()
		end,
	})
	if not okPets then
		warn("[GameplayClient] PetMenu.Init failed: " .. tostring(errPets))
	end
	PetBodies.Init()
	-- D-129, D-130: the farms (plants, fields, planting, the sign at the next field) and the moving map
	for _, name in ipairs({ "PhoneMode", "CosmeticsWorld", "FarmView", "FieldSign", "WorldMotion", "FarmPlanting", "FarmHands", "HeldSeed", "RecordCrop", "WorkerPowers", "SkyMoment", "WatchStrip" }) do
		task.spawn(function()
			local ok, err = pcall(function()
				local module = require(script.Parent:WaitForChild(name)) :: any
				module.Start(function(lot: Instance): boolean -- (FarmPlanting and FarmHands ask) may I plant and pick on this farm?
					local id = lot:GetAttribute("PlotId")
					local role = id and Panels.RolesByPlot()[id]
					return id ~= nil and (id == player:GetAttribute("CropPlotId") or role == "Helper" or role == "Manager")
				end)
			end)
			if not ok then
				warn("[GameplayClient] " .. name .. " did not start: " .. tostring(err))
			end
		end)
	end
	TopMenu.Add({ id = "shop", icon = "🛍️", label = "Shop", tip = "Shop", side = true, order = 11, onClick = function()
		PetMenu.Toggle("Shop")
	end })
	TopMenu.Add({ id = "codes", icon = "🎟️", label = "Codes", tip = "Use a code", more = true, order = 46, onClick = function()
		StorePanels.Toggle("Codes")
	end })
end

-- D-100: during a fight the farm HUD slides away and popups wait (Combat/FightScreen).
FightScreen.Slide(column, UDim2.fromOffset(-420, 0), true)
FightScreen.Slide(menu, UDim2.fromOffset(0, -300), true)
do -- the top-left menu goes up and away too (D-100, Stage 24A)
	local row, _, side = TopMenu.Frames()
	FightScreen.Slide(row, UDim2.fromOffset(0, -160), true)
	FightScreen.Slide(side, UDim2.fromOffset(-420, 0), true)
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

UiKit.Skin(gui) -- one look for every panel, also the ones built later (D-124)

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

HudColumn.Build(column, {
	commas = commas,
	mmss = mmss,
	openEggs = function()
		PetMenu.Toggle("Eggs", true)
	end,
	openLevel = function()
		Panels.Toggle("Level")
	end,
})
HudColumn.Place(TopMenu.Low())
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	HudColumn.Place(TopMenu.Low())
end)

-- The next useful thing: a few words and a picture. From Level 10 on only what can be done right now.
local function nextStep(s: { [string]: any }): (string, string)
	local farm = s.farm or {}
	local seeds = sum(s.seeds)
	local crops = sum(s.inventory, "count")
	local coins, level = s.coins or 0, s.level or 1
	local seedPrice = Config.Crops[Config.FirstCrop].seedPrice
	if s.readOnly then
		return "Your data did not load. Please rejoin.", "alarm"
	end
	if not s.plotId then
		return "All farms are taken. Look around!", "plaza"
	end
	if (farm.ready or 0) > 0 then
		return string.format("Pull %d ripe crop%s!", farm.ready, farm.ready == 1 and "" or "s"), "hand"
	end
	local exp = s.nextExpansion
	if exp and level >= exp.level and coins >= exp.coins then
		return "Open a new field!", "field"
	end
	if (farm.free or 0) > 0 and seeds > 0 then
		return "Plant your seeds!", "sprout"
	end
	if crops > 0 and ((farm.planted or 0) == 0 or seeds == 0) then
		return string.format("Sell %d crop%s!", crops, crops == 1 and "" or "s"), "market"
	end
	local egg = Config.Eggs[Config.FirstEgg].price
	if coins >= egg + seedPrice * 4 and #(s.pets or {}) <= 1 then
		return "Open an egg! A new friend!", "egg"
	end
	if seeds == 0 and (farm.free or 0) > 0 and coins >= seedPrice then
		return "Buy seeds at the Seed Shop!", "seeds"
	end
	if exp and level >= exp.level and level >= 10 then
		return string.format("Save %s Coins for %s!", commas(exp.coins - coins), string.lower(exp.name)), "field"
	end
	if level >= 10 then
		return "", "clock"
	end
	if level >= 2 then
		return "Growing! Fight a bot in the Arena.", "arena"
	end
	return string.format("Growing! Ripe in %s.", mmss(farm.nextReadyIn or 0)), "clock"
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
local function refreshMenuText(s: { [string]: any })
	local keys = preferredInput() == "KeyboardAndMouse"
	-- with a Harvester out the bag has a limit for it (Stage 16), so show how full it is
	local limit = type(s.harvester) == "table" and Config.Harvester and tonumber(Config.Harvester.bagLimit) or nil
	local _ = keys -- the key shows on the tile's corner (TopMenu)
	local inBag = sum(s.inventory, "count")
	TopMenu.SetCaption("bag", if limit and inBag >= limit then "Full!" else "Bag") -- no numbers on the tiles (user, 2026-12-26)
	hasTeleport = type(s.store) == "table" and s.store.teleport == true
	TopMenu.SetLock("spawn", not hasTeleport)
	TopMenu.SetLock("arena", not hasTeleport)
	TopMenu.OnInput()
end
local function feedback(prev: { [string]: any }, s: { [string]: any })
	local dCoins = (s.coins or 0) - (prev.coins or 0)
	local prevCrops, crops = sum(prev.inventory, "count"), sum(s.inventory, "count")
	if dCoins > 0 then
		floatText("+" .. commas(dCoins) .. " Coins", Color3.fromRGB(255, 215, 90))
		play("coins", if type(s.harvester) == "table" and dCoins < 5000 then 0.1 else nil)
	elseif dCoins < 0 then
		floatText("−" .. commas(-dCoins) .. " Coins", Color3.fromRGB(220, 220, 220))
	end
	if crops > prevCrops then
		floatText("+" .. (crops - prevCrops) .. " crops", Color3.fromRGB(170, 255, 170))
		play("harvest", if type(s.harvester) == "table" then 0.1 else nil) -- a Harvester pet works all day: softly
	end
	if (s.level or 0) > (prev.level or 0) then
		FirstFiveMinutes.LevelUp(prev.level or 0, s.level)
		play("levelUp")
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
	local tutorialOn = FirstFiveMinutes.TutorialActive()
	local exp = s.nextExpansion
	local goal, goalIcon = nextStep(s)
	HudColumn.State(s, { goal = goal, icon = goalIcon, tutorial = tutorialOn })
	if #cachedExpansionPrompts == 0 then
		cachedExpansionPrompts = expansionPrompts()
	end
	for _, prompt in ipairs(cachedExpansionPrompts) do
		prompt.ObjectText = exp and string.format("Next: Level %d · %s Coins", exp.level, commas(exp.coins)) or "All fields are open"
	end
	refreshMenuText(s)
	-- New players see only the tiles for things they have met (TUTORIAL.md section 3, rule 4).
	for _, id in ipairs({ "farm", "spawn", "market", "arena", "help", "shop", "codes" }) do -- shop, codes: Stage 24B
		TopMenu.SetShown(id, not tutorialOn)
	end
	local step = type(s.tutorial) == "table" and (tonumber(s.tutorial.step) or 0) + (if s.tutorial.part == 2 then 6 else 0) or 0
	TopMenu.SetShown("bag", not tutorialOn or step >= 2) -- after the first crop
	TopMenu.SetShown("pets", not tutorialOn or step >= 5) -- after the first pet
	BagPanel.OnState(s.inventory or {}, s.store)
	local okPets, errPets = pcall(PetMenu.OnState, s)
	if not okPets then
		warn("[GameplayClient] PetMenu.OnState failed: " .. tostring(errPets))
	end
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
	Size = UDim2.new(0, 400, 0, 236),
	BackgroundColor3 = Color3.fromRGB(24, 30, 40),
	Visible = false,
}, gui)
UiKit.Window(dialog, Color3.fromRGB(64, 176, 84), 40)
Icons.Make(dialog, "field", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(96, 96) })
local dialogText = make("TextLabel", {
	Position = UDim2.new(0, 18, 0, 58),
	Size = UDim2.new(1, -36, 0, 106),
	BackgroundTransparency = 1,
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamMedium,
	TextSize = 20,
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
		"Open %s for %s Coins?\nYour farm grows from %d to %d plants.",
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
