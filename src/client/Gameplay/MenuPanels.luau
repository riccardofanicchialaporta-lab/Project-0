--!strict
-- Stage 24A (D-113): two side panels opened from the top-left menu.
--   Settings  sound and music volume, easy pull, camera shake, reduce flashing, low effects,
--             bigger text, the key guide, 1v1 fight offers and farm invites. Saved by the server.
--   Help      every lesson as a picture and its words; any of them can be shown again
--             (TUTORIAL.md section 6, "Help book").
-- Display only. The server checks and saves each setting (GameplayService SetSetting).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config")) :: any
local ClientSettings = require(script.Parent:WaitForChild("ClientSettings"))
local Icons = require(script.Parent:WaitForChild("Icons")) :: any

local M = {}

local ON = Color3.fromRGB(50, 120, 70)
local OFF = Color3.fromRGB(50, 60, 75)
local SOFT = Color3.fromRGB(200, 210, 225)

-- Pictures first (TUTORIAL.md: "Pictures for sound, shaking, easy pull and duel offers").
local TOGGLES = {
	{ name = "easyPull", picture = "hand", label = "Easy pull (no timing, +10%)" },
	{ name = "cameraShake", picture = "shake", label = "Camera shake in fights" },
	{ name = "reduceFlashing", picture = "eye", label = "Fewer flashes" },
	{ name = "lowEffects", picture = "sprout", label = "Low effects (slow phones)" },
	{ name = "largeText", picture = "text", label = "Bigger text and buttons" },
	{ name = "keyGuide", picture = "keys", label = "Key guide (first levels)" },
	{ name = "duelOffers", picture = "arena", label = "Ask me to fight 1v1" },
	{ name = "farmInvites", picture = "farmcrew", label = "Farm invites from players" },
}
local VOLUMES = {
	{ name = "soundVolume", picture = "sound", label = "Sound" },
	{ name = "musicVolume", picture = "music", label = "Music" },
}

local UiKit = require(script.Parent:WaitForChild("UiKit")) :: any
local ctx: any = nil
local refreshers: { () -> () } = {}

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	return ctx.make(className, props, parent)
end

local function toggleRow(list: Instance, order: number, def: any)
	local b = make("TextButton", {
		Name = "Set_" .. def.name,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = OFF,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
	}, list)
	ctx.corner(b, 8)
	make("UIPadding", { PaddingLeft = UDim.new(0, 54) }, b)
	Icons.Make(b, def.picture, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -48, 0.5, 0), Size = UDim2.fromOffset(40, 40) })
	local function refresh()
		local on = ClientSettings.Get(def.name) == true
		b.Text = string.format("%s: %s", def.label, on and "ON" or "OFF")
		b.BackgroundColor3 = on and UiKit.GREEN or UiKit.GREY
	end
	b.Activated:Connect(function()
		ClientSettings.Set(def.name, not (ClientSettings.Get(def.name) == true))
	end)
	refresh()
	table.insert(refreshers, refresh)
end

local function volumeRow(list: Instance, order: number, def: any)
	local frame = make("Frame", { Name = "Set_" .. def.name, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = OFF }, list)
	ctx.corner(frame, 8)
	Icons.Make(frame, def.picture, { Position = UDim2.fromOffset(6, 2), Size = UDim2.fromOffset(40, 40) })
	local label = make("TextLabel", {
		Position = UDim2.fromOffset(54, 0),
		Size = UDim2.new(1, -164, 1, 0),
		BackgroundTransparency = 1,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
	}, frame)
	local function step(name: string, text: string, x: number, delta: number)
		local b = make("TextButton", {
			Name = name,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, x, 0.5, 0),
			Size = UDim2.fromOffset(44, 40),
			BackgroundColor3 = Color3.fromRGB(70, 80, 110),
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBlack,
			TextSize = 20,
			Text = text,
		}, frame)
		ctx.corner(b, 8)
		b.Activated:Connect(function()
			local v = math.clamp((tonumber(ClientSettings.Get(def.name)) or 0) + delta, 0, ClientSettings.VolumeMax)
			ClientSettings.Set(def.name, v)
		end)
	end
	step("Down", "–", -52, -1)
	step("Up", "+", -2, 1)
	local function refresh()
		local v = tonumber(ClientSettings.Get(def.name)) or 0
		label.Text = string.format("%s: %d", def.label, v)
	end
	refresh()
	table.insert(refreshers, refresh)
end

local settingsPanel: Frame
local helpPanel: Frame
local helpList: ScrollingFrame

local function renderHelp()
	ctx.clearList(helpList)
	local old = helpList:FindFirstChild("Rival") -- (clearList leaves buttons)
	if old then
		old:Destroy()
	end
	-- part 2 of the tutorial, whenever they like (server Tutorial.Replay)
	local rival = make("TextButton", { Name = "Rival", LayoutOrder = -1, Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = Color3.fromRGB(74, 176, 84), TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 17, Text = "Play the rival lesson" }, helpList)
	ctx.corner(rival, 8)
	rival.Activated:Connect(function()
		ctx.togglePanel(nil)
		game:GetService("ReplicatedStorage").Shared.Gameplay.Remotes.TutorialAction:FireServer("rival")
	end)
	ctx.note(helpList, 0, "Tap Show to see a hint again.", SOFT)
	local ids = {}
	for id in pairs(Config.Lessons) do
		table.insert(ids, id)
	end
	table.sort(ids)
	for i, id in ipairs(ids) do
		local def = Config.Lessons[id]
		local row = make("Frame", { Name = "Lesson_" .. id, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = Color3.fromRGB(40, 46, 60) }, helpList)
		ctx.corner(row, 8)
		Icons.Make(row, def.icon, { Position = UDim2.fromOffset(6, 3), Size = UDim2.fromOffset(42, 42) })
		make("TextLabel", {
			Position = UDim2.fromOffset(52, 0),
			Size = UDim2.new(1, -124, 1, 0),
			BackgroundTransparency = 1,
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamMedium,
			TextSize = 14,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = def.words,
		}, row)
		local show = make("TextButton", {
			Name = "Show",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -4, 0.5, 0),
			Size = UDim2.fromOffset(64, 40),
			BackgroundColor3 = Color3.fromRGB(70, 90, 140),
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			Text = "Show",
		}, row)
		ctx.corner(show, 8)
		show.Activated:Connect(function()
			ctx.togglePanel(nil)
			ctx.replay(id)
		end)
	end
	ctx.note(helpList, #ids + 1, "Coming in an update: Ranked fights and the Animal Farm.", SOFT)
end

function M.Init(c: any)
	ctx = c
	local list
	settingsPanel, list = ctx.sidePanel("Settings", "Settings", Color3.fromRGB(24, 26, 40), 520)
	local order = 0
	for _, def in ipairs(VOLUMES) do
		order += 1
		volumeRow(list, order, def)
	end
	for _, def in ipairs(TOGGLES) do
		order += 1
		toggleRow(list, order, def)
	end
	helpPanel, helpList = ctx.sidePanel("HelpBook", "Help: all lessons", Color3.fromRGB(22, 30, 40), 460)
	ClientSettings.Changed:Connect(function()
		for _, f in ipairs(refreshers) do
			f()
		end
	end)
end

function M.Toggle(which: string)
	if which == "Settings" then
		ctx.togglePanel(settingsPanel)
		if settingsPanel.Visible then
			ctx.lesson("settings") -- the first time: "Make the game feel right for you!"
		end
	elseif which == "Help" then
		ctx.togglePanel(helpPanel)
		if helpPanel.Visible then
			renderHelp()
		end
	end
end

return M
