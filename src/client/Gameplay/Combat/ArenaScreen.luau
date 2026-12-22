--!strict
-- Stage 17: the Arena's own cards (Casual 1v1).
--   board   opened at the Arena board: five bots (D-127), find a fight, your fighter, players you can challenge
--   pill    "Looking for a fight" while you wait in line; you may go on farming
--   found   an opponent is there (or challenges you): Fight! / Not now
-- The match itself (countdown, clock, rounds, result) is shown by DuelScreen.
-- Display only: the server (Combat/Arena) decides everything; a button sends its name and one number.
-- Placeholder native UI (no ForgeGUI).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local Gameplay = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Gameplay:WaitForChild("Config")) :: any
local UiKit = require(script.Parent.Parent:WaitForChild("UiKit")) :: any
local A = Config.Arena

local ArenaScreen = {}

local WHITE = Color3.new(1, 1, 1)
local SOFT = Color3.fromRGB(215, 220, 240)
local NIGHT = Color3.fromRGB(24, 22, 48)
local ROW = Color3.fromRGB(44, 42, 76)
local GOLD = Color3.fromRGB(255, 215, 110)
local GREEN = Color3.fromRGB(50, 140, 80)
local RED = Color3.fromRGB(205, 60, 50)
local GREY = Color3.fromRGB(78, 82, 100)
local BLUE = Color3.fromRGB(60, 105, 190)
local YES = { key = Enum.KeyCode.Y, pad = Enum.KeyCode.DPadLeft, padName = "D-pad left" }
local NO = { key = Enum.KeyCode.U, pad = Enum.KeyCode.DPadRight, padName = "D-pad right" }
local CLOSE_STUDS = 26 -- walking away closes the board

local started = false
local ctx: any
local remote: RemoteEvent
local petAction: RemoteEvent

local gui: ScreenGui
local scale: UIScale
local board: Frame
local mainButton: TextButton
local statusText: TextLabel
local winsText: TextLabel
local petText: TextLabel
local petButton: TextButton
local peopleList: Frame
local botRows: { TextLabel } = {}
local botNames: { TextLabel } = {}
local pill: Frame
local pillText: TextLabel
local foundCard: Frame
local foundTitle: TextLabel
local foundInfo: TextLabel
local foundRing: Frame
local yesButton: TextButton
local noButton: TextButton

local status: any = { queued = false, waiting = 0, free = 2, courts = 2, wins = 0, level = 1, restUntil = 0, people = {} }
local pets: { any } = {}
local found: any = nil
local queuedAt = 0
local boardSpot: BasePart? = nil
local lastPeople = "?"

local function now(): number
	return workspace:GetServerTimeNow()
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
local function round(parent: Instance, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
end
local function words(parent: Instance, props: { [string]: any }): TextLabel
	local label = make("TextLabel", { BackgroundTransparency = 1, TextColor3 = WHITE, Font = Enum.Font.GothamBold, TextSize = 18, TextWrapped = true, Text = "" }, nil)
	for k, v in pairs(props) do
		label[k] = v
	end
	label.Parent = parent
	return label
end
local function button(parent: Instance, name: string, position: UDim2, size: UDim2, color: Color3, text: string, onPress: () -> ()): TextButton
	local b = make("TextButton", { Name = name, Position = position, Size = size, BackgroundColor3 = color, TextColor3 = WHITE, Font = Enum.Font.GothamBlack, TextSize = 20, TextWrapped = true, Text = text }, parent)
	round(b, 10)
	b.Activated:Connect(onPress)
	return b
end
local function tick(speed: number, volume: number)
	local s = make("Sound", { SoundId = "rbxasset://sounds/volume_slider.ogg", PlaybackSpeed = speed, Volume = volume }, SoundService)
	s:Play()
	task.delay(2, function()
		s:Destroy()
	end)
end
local function pop(card: GuiObject)
	local s = card:FindFirstChildOfClass("UIScale") :: UIScale?
	if s then
		s.Scale = 0.7
		TweenService:Create(s, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end
local function mmss(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end
local function keyHint(def: any): string
	local kind = ctx.preferredInput()
	return if kind == "KeyboardAndMouse" then "  [" .. def.key.Name .. "]" elseif kind == "Gamepad" then "\n" .. def.padName else ""
end

-- The pets that can stand beside you: out with you, and fighters.
local function fighters(): ({ any }, number)
	local list, at = {}, 0
	for _, pet in ipairs(pets) do
		local def = Config.Pets[pet.species]
		if pet.equipped and def and def.class then
			table.insert(list, pet)
		end
	end
	table.sort(list, function(a, b)
		return tostring(a.id) < tostring(b.id)
	end)
	for i, pet in ipairs(list) do
		if pet.battle then
			at = i
		end
	end
	return list, at
end

local function layout()
	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	scale.Scale = math.clamp(math.min(size.X / 860, size.Y / 470), 0.5, if size.Y > 1300 then 1.25 else 1)
	yesButton.Text = "FIGHT!" .. keyHint(YES)
	noButton.Text = "Not now" .. keyHint(NO)
end

local function renderPeople()
	local parts = {}
	for _, p in ipairs(status.people) do
		table.insert(parts, p.id .. "/" .. p.name .. "/" .. p.level)
	end
	local text = table.concat(parts, "|")
	if text == lastPeople then
		return -- rebuilding would swallow a click
	end
	lastPeople = text
	for _, child in ipairs(peopleList:GetChildren()) do
		if not child:IsA("UIGridLayout") then
			child:Destroy()
		end
	end
	for _, p in ipairs(status.people) do
		local id = p.id
		local b = button(peopleList, "Player", UDim2.new(), UDim2.new(), BLUE, string.format("⚔️ %s\nLevel %d", p.name, p.level), function()
			remote:FireServer("challenge", id)
		end)
		b.TextSize = 15
	end
	if #status.people == 0 then
		words(peopleList, { TextSize = 15, TextColor3 = SOFT, Font = Enum.Font.GothamMedium, Text = "Nobody else is here yet." })
	end
end

local function render()
	local s = status
	local open = (tonumber(s.level) or 1) >= A.minLevel
	local rest = (tonumber(s.restUntil) or 0) - now()
	mainButton.Text = if not open then string.format("Opens at Level %d", A.minLevel) elseif s.queued then "Leave the line" else "FIND A FIGHT"
	mainButton.BackgroundColor3 = if not open then GREY elseif s.queued then RED else GREEN
	winsText.Text = string.format("🏆 %d win%s", s.wins, if s.wins == 1 then "" else "s")
	statusText.Text = if s.queued
		then "You are in line. Go on farming, we call you!"
		elseif s.waiting > 0 then string.format("%d waiting now. Jump in!", s.waiting)
		elseif s.free <= 0 then "Both courts are busy. Watch, or get in line!"
		else "Best of 3 rounds. Small prizes for both."
	local list, at = fighters()
	local pet = list[at]
	if pet then
		local def = Config.Pets[pet.species]
		petText.Text = string.format("Your fighter: %s\n%s", pet.name, if rest > 0 then "resting " .. mmss(rest) else def.class .. " · " .. pet.rarity)
		petText.TextColor3 = if rest > 0 then Color3.fromRGB(255, 200, 110) else WHITE
	else
		petText.Text = "No fighting pet with you.\nYou can fight alone."
		petText.TextColor3 = SOFT
	end
	petButton.Visible = #list > 1
	for id, row in ipairs(botRows) do
		local rank = Config.BotRankOf(player:GetAttribute("BotRanks"), id)
		row.Text = string.format("+%d XP", Config.BotXp(id, tonumber(s.level) or 1, rank))
		botNames[id].Text = (if rank > 1 then Config.BotRanks[rank].name .. " " else "") .. Config.ArenaBots.list[id].name
		botNames[id].TextColor3 = if rank > 1 then Config.BotRanks[rank].light else WHITE
	end
	pill.Visible = s.queued == true and player:GetAttribute("InDuel") ~= true and found == nil
	renderPeople()
end

local function closeBoard()
	if board.Visible then
		board.Visible = false
		boardSpot = nil
		remote:FireServer("close")
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(board) then
			GuiService.SelectedObject = nil
		end
	end
end

local function openBoard()
	if board.Visible or player:GetAttribute("InDuel") == true then
		return
	end
	local map = workspace:FindFirstChild("NightgardenMap")
	local district = map and map:FindFirstChild("ArenaDistrict")
	local spot = district and district:FindFirstChild("ArenaPromptSpot")
	boardSpot = if spot and spot:IsA("BasePart") then spot else nil
	layout()
	render()
	board.Visible = true
	pop(board)
	remote:FireServer("open")
	if ctx.preferredInput() == "Gamepad" then
		GuiService.SelectedObject = board:FindFirstChild("Bot1", true) :: GuiObject?
	end
end

local function setFound(f: any)
	found = f
	foundCard.Visible = f ~= nil
	if f then
		closeBoard()
		layout()
		yesButton.Visible, noButton.Visible = not f.asked, not f.asked
		if f.asked then
			foundTitle.Text = "Waiting for " .. tostring(f.name) .. "..."
			foundInfo.Text = "You asked for a friendly 1v1."
		else
			foundTitle.Text = if f.challenge then tostring(f.name) .. " wants to fight!" else "Opponent found: " .. tostring(f.name)
			foundInfo.Text = string.format("Level %d · %s\nFriendly 1v1, best of 3. You lose nothing.", tonumber(f.level) or 1, if type(f.pet) == "string" then f.pet .. " (" .. tostring(f.class) .. ")" else "no fighting pet")
			tick(1.4, 0.8)
		end
		pop(foundCard)
	end
	render()
end

local function answer(what: string)
	local f = found
	if f and not f.asked and not f.said then
		remote:FireServer(what, f.id)
	end
end

local function build()
	gui = make("ScreenGui", { Name = "ArenaScreen", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 28, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	local holder = make("Frame", { Name = "Cards", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	scale = make("UIScale", { Scale = 1 }, holder)
	local function card(name: string, size: UDim2, position: UDim2, stroke: Color3): Frame
		local f = make("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = size, BackgroundColor3 = NIGHT, Visible = false, Active = true }, holder)
		UiKit.Window(f, stroke)
		make("UIScale", { Scale = 1 }, f)
		return f
	end

	board = card("Board", UDim2.fromOffset(812, 432), UDim2.fromScale(0.5, 0.5), Color3.fromRGB(236, 74, 92))
	words(board, { Position = UDim2.fromOffset(18, 10), Size = UDim2.fromOffset(300, 40), TextSize = 30, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "⚔️ ARENA" })
	words(board, { Position = UDim2.fromOffset(200, 16), Size = UDim2.fromOffset(330, 28), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, Text = "Win XP and Egg Luck. Lose nothing!" })
	winsText = words(board, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -72, 0, 16), Size = UDim2.fromOffset(170, 28), TextSize = 17, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right })
	button(board, "Close", UDim2.new(1, -58, 0, 10), UDim2.fromOffset(46, 44), GREY, "X", closeBoard)

	-- left: the bots, from easy to hard
	local left = make("Frame", { Name = "Bots", Position = UDim2.fromOffset(14, 62), Size = UDim2.fromOffset(384, 356), BackgroundTransparency = 1 }, board)
	words(left, { Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 26), TextSize = 18, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Text = "FIGHT A BOT" })
	for id, def in ipairs(Config.ArenaBots.list) do
		local row = button(left, "Bot" .. id, UDim2.fromOffset(0, 30 + (id - 1) * 65), UDim2.new(1, 0, 0, 59), def.color, "", function()
			remote:FireServer("bot", id)
		end)
		botNames[id] = words(row, { Position = UDim2.fromOffset(16, 5), Size = UDim2.new(1, -140, 0, 28), TextSize = 22, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Text = def.name })
		words(row, { Position = UDim2.fromOffset(16, 32), Size = UDim2.new(1, -140, 0, 20), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Text = string.rep("★", id) .. string.rep("☆", 5 - id) .. "  " .. def.level })
		botRows[id] = words(row, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(120, 34), TextSize = 23, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Right, Text = "" })
	end

	-- right: real players
	local right = make("Frame", { Name = "Players", Position = UDim2.fromOffset(412, 62), Size = UDim2.fromOffset(386, 356), BackgroundTransparency = 1 }, board)
	words(right, { Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 26), TextSize = 18, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Text = "FIGHT A PLAYER  (most XP!)" })
	mainButton = button(right, "Main", UDim2.fromOffset(0, 30), UDim2.new(1, 0, 0, 62), GREEN, "FIND A FIGHT", function()
		remote:FireServer(if status.queued then "leave" else "join")
	end)
	mainButton.TextSize = 26
	statusText = words(right, { Position = UDim2.fromOffset(4, 94), Size = UDim2.new(1, -8, 0, 36), TextSize = 14, Font = Enum.Font.GothamMedium, TextColor3 = SOFT })
	local petRow = make("Frame", { Position = UDim2.fromOffset(0, 134), Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = ROW }, right)
	round(petRow, 10)
	petText = words(petRow, { Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -130, 1, -8), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left })
	petButton = button(petRow, "Change", UDim2.new(1, -112, 0.5, -22), UDim2.fromOffset(104, 44), BLUE, "Change", function()
		local list, at = fighters()
		local nextPet = list[at % math.max(1, #list) + 1]
		if nextPet then
			petAction:FireServer("battle", nextPet.id)
		end
	end)
	petButton.TextSize = 16
	words(right, { Position = UDim2.fromOffset(4, 198), Size = UDim2.new(1, -8, 0, 24), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Text = "Or challenge somebody here:" })
	peopleList = make("Frame", { Name = "People", Position = UDim2.fromOffset(0, 226), Size = UDim2.new(1, 0, 0, 126), BackgroundTransparency = 1 }, right)
	make("UIGridLayout", { CellSize = UDim2.new(1 / 3, -6, 0, 58), CellPadding = UDim2.fromOffset(8, 8) }, peopleList)

	-- small, at the top, so the farm stays playable
	pill = make("Frame", { Name = "Waiting", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 92), Size = UDim2.fromOffset(330, 48), BackgroundColor3 = NIGHT, BackgroundTransparency = 0.1, Visible = false, Active = true }, gui)
	round(pill, 24)
	make("UIStroke", { Color = GOLD, Thickness = 2 }, pill)
	pillText = words(pill, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -110, 1, 0), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left })
	local leave = button(pill, "Leave", UDim2.new(1, -90, 0, 2), UDim2.fromOffset(86, 44), GREY, "Leave", function()
		remote:FireServer("leave")
	end)
	leave.TextSize = 15
	round(leave, 22)

	foundCard = card("Found", UDim2.fromOffset(460, 212), UDim2.fromScale(0.5, 0.3), Color3.fromRGB(148, 88, 244))
	foundTitle = words(foundCard, { Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 34), TextSize = 23, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false })
	foundInfo = words(foundCard, { Position = UDim2.fromOffset(12, 48), Size = UDim2.new(1, -24, 0, 48), TextSize = 16, Font = Enum.Font.GothamMedium, TextColor3 = SOFT })
	yesButton = button(foundCard, "Yes", UDim2.fromOffset(14, 106), UDim2.new(0.58, -20, 0, 68), GREEN, "", function()
		answer("accept")
	end)
	noButton = button(foundCard, "No", UDim2.new(0.58, 2, 0, 106), UDim2.new(0.42, -16, 0, 68), GREY, "", function()
		answer("decline")
	end)
	noButton.TextSize = 16
	foundRing = make("Frame", { Name = "TimeLeft", Position = UDim2.fromOffset(14, 186), Size = UDim2.new(1, -28, 0, 8), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, foundCard)
	round(foundRing, 4)
	UiKit.Skin(gui) -- D-124
	gui.Parent = player:WaitForChild("PlayerGui")
	layout()
end

local function onMessage(m: any)
	if type(m) ~= "table" then
		return
	end
	if m.kind == "status" then
		if m.queued and not status.queued then
			queuedAt = os.clock()
			if board.Visible then
				tick(1.5, 0.6)
			end
		end
		status = m
		render()
	elseif m.kind == "found" then
		setFound(m)
	elseif m.kind == "asked" then
		m.asked = true
		setFound(m)
	elseif m.kind == "accepted" then
		if found then
			found.said = true
			yesButton.Visible, noButton.Visible = false, false
			foundInfo.Text = "Ready! Waiting for " .. tostring(found.name) .. "..."
		end
	elseif m.kind == "foundGone" then
		setFound(nil)
	end
end

local lastSlow = 0
local function step()
	local f = found
	if f then
		local left = (tonumber(f.untilTime) or 0) - now()
		foundRing.Size = UDim2.new(math.clamp(left / math.max(1, tonumber(f.seconds) or 15), 0, 1), -28, 0, 8)
		-- a thief at your farm asks first (DuelScreen uses the same place and keys)
		foundCard.Visible = player:GetAttribute("DuelOffer") ~= true
		if left <= -2 then
			setFound(nil)
		end
	end
	if os.clock() - lastSlow < 0.25 then
		return
	end
	lastSlow = os.clock()
	if pill.Visible then
		pillText.Text = "Looking for a fight... " .. mmss(os.clock() - queuedAt)
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if board.Visible then
		if (tonumber(status.restUntil) or 0) > now() - 1 then
			render()
		end
		if boardSpot and root and root:IsA("BasePart") and (root.Position - boardSpot.Position).Magnitude > CLOSE_STUDS then
			closeBoard()
		end
	end
end

-- The first time somebody stands before the Arena: "Fight for fun. Lose nothing!"
local function watchLesson()
	while task.wait(2) do
		local map = workspace:FindFirstChild("NightgardenMap")
		local district = map and map:FindFirstChild("ArenaDistrict")
		local spot = district and district:FindFirstChild("ArenaPromptSpot")
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if spot and spot:IsA("BasePart") and root and root:IsA("BasePart") and (spot.Position - root.Position).Magnitude < 45 and not ctx.tutorialActive() then
			ctx.lesson("arena") -- shown once, ever
			return
		end
	end
end

-- context: { preferredInput, tutorialActive, lesson }
function ArenaScreen.Start(context: any)
	if started then
		return
	end
	started = true
	ctx = context
	local remotes = Gameplay:WaitForChild("Remotes")
	local r, pet, state, open = remotes:WaitForChild("Arena", 15), remotes:WaitForChild("PetAction", 15), remotes:WaitForChild("State", 15), remotes:WaitForChild("OpenPanel", 15)
	if not (r and r:IsA("RemoteEvent") and pet and pet:IsA("RemoteEvent")) then
		warn("[ArenaScreen] this server has no Arena remote: no matches")
		return
	end
	remote, petAction = r, pet
	build()
	remote.OnClientEvent:Connect(function(m: any)
		local ok, err = pcall(onMessage, m)
		if not ok then
			warn("[ArenaScreen] " .. tostring(err))
		end
	end);
	(state :: RemoteEvent).OnClientEvent:Connect(function(s: any)
		if type(s) == "table" and type(s.pets) == "table" then
			pets = s.pets
			if board.Visible then
				render()
			end
		end
	end);
	(open :: RemoteEvent).OnClientEvent:Connect(function(which: any)
		if which == "Arena" then
			openBoard()
		else
			closeBoard()
		end
	end)
	player:GetAttributeChangedSignal("InDuel"):Connect(function()
		if player:GetAttribute("InDuel") == true then
			closeBoard()
			setFound(nil)
		end
		render()
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed or not found or UserInputService:GetFocusedTextBox() or player:GetAttribute("DuelOffer") == true then
			return
		end
		if input.KeyCode == YES.key or input.KeyCode == YES.pad then
			answer("accept")
		elseif input.KeyCode == NO.key or input.KeyCode == NO.pad then
			answer("decline")
		end
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	RunService.Heartbeat:Connect(function()
		if found or board.Visible or pill.Visible then
			step()
		end
	end)
	task.spawn(watchLesson)
end

-- For tests (read only).
-- Stage 24A: one panel at a time; a menu panel opening closes the board.
function ArenaScreen.Close()
	if board then
		closeBoard()
	end
end

function ArenaScreen.Debug(): any
	return { board = board and board.Visible, pill = pill and pill.Visible, found = found ~= nil, main = mainButton and mainButton.Text, status = statusText and statusText.Text }
end

return ArenaScreen
