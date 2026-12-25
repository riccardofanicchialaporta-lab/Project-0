--!nonstrict
-- The Arena on the screen (user, 2026-12-24: you join by standing in a circle; there is no waiting line).
--   card   opened at the sign before the gate: how the circles work, and two buttons that bring you there
--   pill   while you stand in a circle: how many are missing, then 3, 2, 1
-- The circles, names and words over the courts are the server's (Combat/Arena). The match itself is shown by
-- DuelScreen, the four fighters of a 2v2 by TeamBar. Display only: a button sends its name and one number.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local Here = script.Parent.Parent
local Gameplay = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Gameplay:WaitForChild("Config")) :: any
local UiKit = require(Here:WaitForChild("UiKit")) :: any
local Sounds = require(Here:WaitForChild("Sounds")) :: any

local ArenaScreen = {}
local new, Text = UiKit.New, UiKit.Text
local CENTER = { TextXAlignment = Enum.TextXAlignment.Center }
local CLOSE_STUDS = 26 -- walking away closes the card

local started = false
local ctx: any
local remote: RemoteEvent
local card: any = nil
local firstButton: TextButton? = nil
local pill: Frame
local pillText: TextLabel
local pillScale: UIScale
local shown = ""
local hiddenBoard: BillboardGui? = nil

local function sign(): BasePart?
	local map = workspace:FindFirstChild("NightgardenMap")
	local district = map and map:FindFirstChild("ArenaDistrict")
	local spot = district and district:FindFirstChild("ArenaPromptSpot")
	return if spot and spot:IsA("BasePart") then spot else nil
end
local function away(part: BasePart?): number
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if part and root then (root.Position - part.Position).Magnitude else math.huge
end

local function closeCard()
	if card and card.root.Visible then
		card.root.Visible = false
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(card.root) then
			GuiService.SelectedObject = nil
		end
	end
end

-- A little court seen from above: the ground, the middle line and its circles.
local function picture(parent: Instance, color: Color3, two: boolean)
	local field = new("Frame", { Position = UDim2.fromOffset(14, 48), Size = UDim2.new(1, -28, 0, 116), BackgroundColor3 = color }, parent)
	UiKit.Round(field, 12)
	new("UIStroke", { Color = UiKit.INK, Thickness = 4 }, field)
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 3, 1, -12), BackgroundColor3 = UiKit.WHITE, BackgroundTransparency = 0.45, BorderSizePixel = 0 }, field)
	for i, x in ipairs({ 0.22, 0.78 }) do
		for k, y in ipairs(if two then { 0.28, 0.72 } else { 0.5 }) do
			local taken = i == 1 or (two and k == 1)
			local size = if two then 42 else 58
			local ring = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(size, size), BackgroundColor3 = if taken then UiKit.GREEN else color, BackgroundTransparency = if taken then 0 else 0.4 }, field)
			UiKit.Round(ring, 40)
			new("UIStroke", { Color = UiKit.WHITE, Thickness = 3 }, ring)
		end
	end
end

local function build()
	card = UiKit.Popup("ArenaCard", 600, 408, UiKit.PURPLE, 1.1)
	local w = card.window
	UiKit.Art.Make(w, UiKit.Art.Icon("arena"), { Position = UDim2.fromOffset(-26, -38), Size = UDim2.fromOffset(138, 138), Rotation = -6 })
	Text(w, "Arena", 48, { Position = UDim2.fromOffset(118, 14), Size = UDim2.new(1, -200, 0, 58) }, true)
	local x = UiKit.Button(w, "X", UiKit.RED, { Name = "Close", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -18, 0, 16), Size = UDim2.fromOffset(70, 76) }, closeCard)
	x.ZIndex += 1
	local how = Text(w, "Stand in a circle. All green? The fight starts!", 21, { Position = UDim2.fromOffset(20, 86), Size = UDim2.new(1, -40, 0, 30) })
	how.TextXAlignment = Enum.TextXAlignment.Center
	for i, def in ipairs({ { "1 v 1", Color3.fromRGB(58, 176, 168), 1 }, { "2 v 2", Color3.fromRGB(150, 116, 226), 3 } }) do
		local side = new("Frame", { Name = "Court" .. i, Position = UDim2.fromOffset(22 + (i - 1) * 283, 124), Size = UDim2.fromOffset(273, 236) }, w)
		UiKit.Plate(side, def[2], 18, 4)
		Text(side, def[1], 26, { Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 34), TextXAlignment = CENTER.TextXAlignment }, true)
		picture(side, def[2], i == 2)
		local b = UiKit.Button(side, "Take me there", UiKit.GREEN, { Name = "Go", Position = UDim2.fromOffset(14, 176), Size = UDim2.fromOffset(245, 50) }, function()
			remote:FireServer("go", def[3])
			closeCard()
		end)
		firstButton = firstButton or b
	end
	Text(w, "Win Coins, XP and Egg Luck. You lose nothing.", 17, { Position = UDim2.fromOffset(20, 368), Size = UDim2.new(1, -40, 0, 26), TextColor3 = UiKit.SOFT, TextXAlignment = CENTER.TextXAlignment })

	local gui = new("ScreenGui", { Name = "ArenaScreen", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	pill = new("Frame", { Name = "InCircle", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.2, 0), Size = UDim2.fromOffset(280, 46), Visible = false }, gui)
	UiKit.Plate(pill, UiKit.GREEN, 23, 4)
	pillScale = new("UIScale", {}, pill)
	pillText = Text(pill, "", 22, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER.TextXAlignment }, true)
end

local function openCard()
	if card.root.Visible or player:GetAttribute("InDuel") == true then
		return
	end
	card.root.Visible = true
	remote:FireServer("open")
	if ctx.preferredInput() == "Gamepad" then
		GuiService.SelectedObject = firstButton
	end
	task.spawn(function()
		local spot = sign()
		while card.root.Visible and spot and spot.Parent do
			if away(spot) > CLOSE_STUDS then
				closeCard()
			end
			task.wait(0.25)
		end
	end)
end

-- What the pill says about the court I stand on. The server writes Missing and StartsAt on the court.
local function look()
	local where = player:GetAttribute("ArenaCircle")
	local id = if type(where) == "string" then string.match(where, "^(%d+):") else nil
	local map = id and workspace:FindFirstChild("NightgardenMap")
	local district = map and map:FindFirstChild("ArenaDistrict")
	local court = district and district:FindFirstChild("Court_" .. id)
	local text = ""
	if court then
		local at, need = court:GetAttribute("StartsAt"), court:GetAttribute("Missing")
		if type(at) == "number" then
			text = "Starts in " .. math.max(1, math.ceil(at - workspace:GetServerTimeNow()))
		elseif type(need) == "number" and need > 0 then
			text = if need == 1 then "You are in!  1 more player" else "You are in!  " .. need .. " more players"
		else
			text = shown
		end
	end
	if text ~= shown then
		if shown == "" then
			Sounds.Play("pop", 1.2)
		elseif string.sub(text, 1, 6) == "Starts" then
			Sounds.Play("count")
			pillScale.Scale = 1.18
			UiKit.Tween(pillScale, 0.25, { Scale = 1 })
		end
		shown = text
		pillText.Text = text
		pill.Visible = text ~= ""
	end
	-- the board over my own court says the same: away with it while I read the pill
	local words = court and text ~= "" and court:FindFirstChild("Words")
	local board = words and words:FindFirstChildOfClass("BillboardGui")
	if (board or nil) ~= hiddenBoard then
		if hiddenBoard then
			hiddenBoard.MaxDistance = 150 -- (Enabled belongs to the server: off during a match)
		end
		hiddenBoard = board or nil
		if hiddenBoard then
			hiddenBoard.MaxDistance = 1
		end
	end
end

-- context: { preferredInput, tutorialActive }
function ArenaScreen.Start(context: any)
	if started then
		return
	end
	started = true
	ctx = context
	local remotes = Gameplay:WaitForChild("Remotes")
	local r, open = remotes:WaitForChild("Arena", 15), remotes:WaitForChild("OpenPanel", 15)
	if not r or not open then
		warn("[ArenaScreen] this server has no Arena remote: no matches")
		return
	end
	remote = r
	build()
	open.OnClientEvent:Connect(function(which: any)
		if which == "Arena" then
			openCard()
		else
			closeCard()
		end
	end)
	player:GetAttributeChangedSignal("InDuel"):Connect(closeCard)
	task.spawn(function()
		local ok, err = pcall(function()
			(require(script.Parent:WaitForChild("TeamBar")) :: any).Start()
		end)
		if not ok then
			warn("[ArenaScreen] no team bars: " .. tostring(err))
		end
	end)
	while true do
		look()
		task.wait(if shown ~= "" then 0.05 else 0.15)
	end
end

-- Stage 24A: one panel at a time; a menu panel opening closes the card.
function ArenaScreen.Close()
	closeCard()
end

-- For tests (read only).
function ArenaScreen.Debug(): any
	return { card = card ~= nil and card.root.Visible, pill = shown }
end

return ArenaScreen
