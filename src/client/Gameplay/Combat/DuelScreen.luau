--!strict
-- Stage 15 (COMBAT_DESIGN 6, "Making it clear"): everything a raid duel shows on the screen.
--   rules card   the thief, before the very first theft: confirmed once
--   offer card   the owner, 8 seconds after a theft: Fight 1v1 / No, I'll chase
--   versus       both, before the fight: names, pets, classes, what is at stake, 3-2-1
--   clock        time left, then OVERTIME
--   result       who won, where the crop went, how long the farm is safe
-- Display only. The server (Combat/Duels) decides everything; a button sends its name and the
-- offer's number. Doing nothing never starts a duel. Placeholder native UI (no ForgeGUI).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Gameplay = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Gameplay:WaitForChild("Config")) :: any
local D = Config.Duel

local DuelScreen = {}

local WHITE = Color3.new(1, 1, 1)
local NIGHT = Color3.fromRGB(20, 20, 42)
local RED = Color3.fromRGB(205, 60, 50)
local GREY = Color3.fromRGB(78, 82, 100)
local GREEN = Color3.fromRGB(50, 140, 80)
local GOLD = Color3.fromRGB(255, 215, 110)
local OWNER_BLUE = Color3.fromRGB(70, 130, 230)
local YES = { key = Enum.KeyCode.Y, pad = Enum.KeyCode.DPadLeft, padName = "D-pad left" }
local NO = { key = Enum.KeyCode.U, pad = Enum.KeyCode.DPadRight, padName = "D-pad right" }

local started = false
local preferredInput: () -> string
local duelRemote: RemoteEvent
local settingRemote: RemoteEvent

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

local function tick(speed: number, volume: number)
	local s = make("Sound", { SoundId = "rbxasset://sounds/volume_slider.ogg", PlaybackSpeed = speed, Volume = volume }, SoundService)
	s:Play()
	task.delay(2, function()
		s:Destroy()
	end)
end

local gui: ScreenGui
local scale: UIScale
local fade: Frame
local offerCard: Frame
local offerTitle: TextLabel
local offerNote: TextLabel
local offerRing: Frame
local yesButton: TextButton
local noButton: TextButton
local rulesCard: Frame
local rulesButton: TextButton
local versus: Frame
local sides: { { name: TextLabel, info: TextLabel } } = {}
local stake: TextLabel
local count: TextLabel
local clock: TextLabel
local resultCard: Frame
local resultTitle: TextLabel
local resultText: TextLabel

local offer: any = nil
local duel: any = nil
local result: any = nil
local shownCount = -1
local faced = false
local overtimeShown = false

local function pop(card: GuiObject)
	local s = card:FindFirstChildOfClass("UIScale") :: UIScale?
	if s then
		s.Scale = 0.7
		TweenService:Create(s, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

local function dark(on: boolean, seconds: number)
	TweenService:Create(fade, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { BackgroundTransparency = if on then 0 else 1 }):Play()
end

local function keyHint(def: any): string
	local kind = preferredInput()
	return if kind == "KeyboardAndMouse" then "  [" .. def.key.Name .. "]" elseif kind == "Gamepad" then "\n" .. def.padName else ""
end

local function layout()
	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	scale.Scale = math.clamp(math.min(size.X / 560, size.Y / 480), 0.55, if size.Y > 1300 then 1.25 else 1)
	yesButton.Text = "FIGHT 1v1" .. keyHint(YES)
	noButton.Text = "No, I'll chase" .. keyHint(NO)
	rulesButton.Text = "Got it!" .. keyHint(YES)
end

-- The raid card (Panels) makes room while the offer is up.
local function setOffer(o: any)
	offer = o
	offerCard.Visible = o ~= nil
	player:SetAttribute("DuelOffer", if o then true else nil) -- on this device only
	if o then
		layout()
		offerTitle.Text = string.format("%s stole your\n%s!", tostring(o.thief), tostring(o.crop))
		offerNote.Text = if o.first then "You will be moved to a small arena. If you lose, you only lose this crop." else "Winner takes the crop!"
		offerRing.Size = UDim2.new(1, -28, 0, 8)
		pop(offerCard)
		tick(1.2, 0.7)
	end
end

local function answer(what: string)
	local o = offer
	if o then
		duelRemote:FireServer(what, o.id)
		if what == "decline" then
			setOffer(nil)
		end
	end
end

local function closeRules()
	if rulesCard.Visible then
		rulesCard.Visible = false
		settingRemote:FireServer("lesson", "duelRules")
	end
end

local function describe(side: any): string
	if type(side.pet) == "string" then
		return string.format("with %s\n%s · %s", side.pet, tostring(side.rarity or ""), tostring(side.class))
	end
	return "no fighting pet\n" .. tostring(side.class)
end

-- The fight bars would lie under the names before the fight.
local function showBars(on: boolean)
	local bars = player:WaitForChild("PlayerGui"):FindFirstChild("CombatHUD")
	if bars and bars:IsA("ScreenGui") then
		bars.Enabled = on
	end
end

-- A wall between the camera and the fight is see-through: in overtime the ground gets smaller than
-- the distance of the camera.
local function clearView()
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not camera or not root or not root:IsA("BasePart") then
		return
	end
	for slot = 1, D.maxAtOnce do
		local ground = workspace:FindFirstChild("DuelGround_" .. slot)
		local floor = ground and ground:FindFirstChild("Floor")
		if ground and floor and floor:IsA("BasePart") and (floor.Position - root.Position).Magnitude < D.spacing / 2 then
			for i = 1, 4 do
				local wall = ground:FindFirstChild("Wall" .. i)
				if wall and wall:IsA("BasePart") then
					local across = (wall.Position - floor.Position) * Vector3.new(1, 0, 1)
					local out = across.Unit
					local behind = (camera.CFrame.Position - floor.Position):Dot(out) > across.Magnitude - D.wallThickness / 2 - 1
					for _, name in ipairs({ "Face", "Trim" }) do
						local seen = ground:FindFirstChild("Wall" .. i .. name)
						if seen and seen:IsA("BasePart") then
							seen.LocalTransparencyModifier = if behind then 0.88 else 0
						end
					end
				end
			end
		end
	end
end

local function begin(d: any)
	setOffer(nil)
	rulesCard.Visible = false
	resultCard.Visible = false
	result = nil
	duel = d
	shownCount, faced, overtimeShown = -1, false, false
	layout()
	local left, right = d.me or {}, d.foe or {}
	sides[1].name.Text = "YOU"
	sides[1].info.Text = describe(left)
	sides[2].name.Text = tostring(right.name or "?")
	sides[2].info.Text = describe(right)
	stake.Text = "WINNER TAKES THE CROP\n" .. tostring(d.crop or "")
	count.Text = ""
	showBars(false)
	dark(true, math.max(0.1, (tonumber(d.moveAt) or 0) - now()))
end

local function finish(r: any)
	showBars(true)
	versus.Visible = false
	clock.Visible = false
	duel = nil
	result = r
	local won = r.won == true
	resultTitle.Text = if won then "YOU WIN!" else "YOU LOST"
	resultTitle.TextColor3 = if won then GOLD else Color3.fromRGB(255, 150, 140)
	local lines = {}
	if r.why == "left" then
		table.insert(lines, "The other player left the game.")
	elseif r.why == "both" then
		table.insert(lines, "You both fell. Then the owner wins.")
	end
	local minutes = math.floor(D.protectSeconds / 60)
	if r.owner then
		table.insert(lines, if won then "Your " .. tostring(r.crop) .. " is back home!" else "The thief keeps the " .. tostring(r.crop) .. ".")
		if won and (tonumber(r.coins) or 0) > 0 then
			table.insert(lines, string.format("+%d Coins   +%d XP", r.coins, tonumber(r.xp) or 0))
		elseif not won then
			table.insert(lines, "You got the seed back. You lose nothing else.")
		end
		table.insert(lines, string.format("Your farm is safe for %d minutes.", minutes))
	else
		table.insert(lines, if won then "The " .. tostring(r.crop) .. " is in your bag!" else "The " .. tostring(r.crop) .. " went back to its farm.")
		if not won then
			table.insert(lines, string.format("You can steal again in %d minutes.", math.floor(D.thiefBanSeconds / 60)))
			if type(r.pet) == "string" then
				table.insert(lines, string.format("%s rests for %d minutes.", r.pet, math.floor(Config.Steal.raidRecoverySeconds / 60)))
			end
		end
	end
	resultText.Text = table.concat(lines, "\n")
	layout()
	resultCard.Visible = true
	pop(resultCard)
	tick(if won then 1.8 else 0.6, 0.8)
end

local function over()
	showBars(true)
	duel, result = nil, nil
	versus.Visible, clock.Visible, resultCard.Visible = false, false, false
	dark(false, 0.5)
end

local function mmss(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

-- Look at the opponent when the fade opens.
local function faceFoe()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	if root and root:IsA("BasePart") and camera then
		local look = root.CFrame.LookVector
		camera.CFrame = CFrame.lookAt(root.Position - look * 13 + Vector3.new(0, 6, 0), root.Position + look * 20)
	end
end

local function step()
	local t = now()
	local o = offer
	if o then
		local left = (tonumber(o.untilTime) or 0) - t
		if left <= 0 then
			setOffer(nil)
		else
			offerRing.Size = UDim2.new(math.clamp(left / math.max(1, tonumber(o.seconds) or 8), 0, 1), -28, 0, 8)
		end
	end
	if duel or result then
		clearView()
	end
	local d = duel
	if d then
		local untilLive = d.liveAt - t
		if t >= d.moveAt + 0.35 and not faced then
			faced = true
			faceFoe()
			versus.Visible = true
			pop(versus)
			dark(false, 0.4)
		end
		if untilLive > 0 then
			local n = math.ceil(untilLive)
			if versus.Visible and n ~= shownCount and n <= D.countdownSeconds then
				shownCount = n
				count.Text = tostring(n)
				tick(1, 0.8)
			end
		else
			if shownCount ~= 0 then
				shownCount = 0
				showBars(true)
				count.Text = "FIGHT!"
				tick(1.7, 1)
			end
			versus.Visible = untilLive > -0.7
			for _, s in ipairs(sides) do
				s.name.Parent.Visible = false
			end
			stake.Visible = false
			clock.Visible = true
			if t < d.overtimeAt then
				local left = d.overtimeAt - t
				clock.Text = mmss(left)
				clock.TextColor3 = if left <= 10 then Color3.fromRGB(255, 170, 120) else WHITE
			elseif t < d.closedAt then
				if not overtimeShown then
					overtimeShown = true
					tick(0.5, 1)
					pop(clock)
				end
				clock.Text = "OVERTIME! The walls close in"
				clock.TextColor3 = Color3.fromRGB(255, 120, 100)
			else
				clock.Text = "LAST MOMENTS! You both lose health"
				clock.TextColor3 = Color3.fromRGB(255, 90, 80)
			end
		end
	end
	local r = result
	if r and not r.darkened and t >= (tonumber(r.backAt) or 0) - 0.5 then
		r.darkened = true
		dark(true, 0.45)
	end
end

local function build()
	gui = make("ScreenGui", { Name = "DuelScreen", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	fade = make("Frame", { Name = "Fade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 8, 20), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1 }, gui)
	local holder = make("Frame", { Name = "Cards", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, gui)
	scale = make("UIScale", { Scale = 1 }, holder)

	local function card(name: string, size: UDim2, position: UDim2, stroke: Color3): Frame
		local f = make("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = size, BackgroundColor3 = NIGHT, Visible = false, Active = true }, holder)
		round(f, 14)
		make("UIStroke", { Color = stroke, Thickness = 3 }, f)
		make("UIScale", { Scale = 1 }, f)
		return f
	end
	local function button(parent: Instance, name: string, position: UDim2, size: UDim2, color: Color3, onPress: () -> ()): TextButton
		local b = make("TextButton", { Name = name, Position = position, Size = size, BackgroundColor3 = color, TextColor3 = WHITE, Font = Enum.Font.GothamBlack, TextSize = 20, TextWrapped = true, Text = "" }, parent)
		round(b, 10)
		b.Activated:Connect(onPress)
		return b
	end

	-- the owner's choice: high on the screen, so the farm stays visible
	offerCard = card("Offer", UDim2.fromOffset(460, 206), UDim2.fromScale(0.5, 0.3), RED)
	offerTitle = words(offerCard, { Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 52), TextSize = 21 })
	offerNote = words(offerCard, { Position = UDim2.fromOffset(12, 62), Size = UDim2.new(1, -24, 0, 40), TextSize = 15, Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(215, 220, 240) })
	yesButton = button(offerCard, "Fight", UDim2.fromOffset(14, 106), UDim2.new(0.58, -20, 0, 68), RED, function()
		answer("accept")
	end)
	noButton = button(offerCard, "Chase", UDim2.new(0.58, 2, 0, 106), UDim2.new(0.42, -16, 0, 68), GREY, function()
		answer("decline")
	end)
	noButton.TextSize = 16
	offerRing = make("Frame", { Name = "TimeLeft", Position = UDim2.fromOffset(14, 186), Size = UDim2.new(1, -28, 0, 8), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, offerCard)
	round(offerRing, 4)

	-- the thief's one card
	rulesCard = card("Rules", UDim2.fromOffset(460, 270), UDim2.fromScale(0.5, 0.45), GOLD)
	words(rulesCard, { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 34), TextSize = 22, Text = "Stealing: how it works" })
	for i, row in ipairs({ { "🥕", "Take a ripe crop and run home with it." }, { "⚔️", "The owner can challenge you to a 1v1." }, { "🏆", "Win: you keep the crop." }, { "↩️", "Lose: the crop goes back." } }) do
		words(rulesCard, { Position = UDim2.fromOffset(16, 14 + i * 36), Size = UDim2.fromOffset(40, 32), TextSize = 24, Text = row[1] })
		words(rulesCard, { Position = UDim2.fromOffset(64, 14 + i * 36), Size = UDim2.new(1, -80, 0, 32), TextSize = 17, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, Text = row[2] })
	end
	rulesButton = button(rulesCard, "Ok", UDim2.new(0.5, -110, 1, -70), UDim2.fromOffset(220, 58), GREEN, closeRules)

	-- before the fight
	versus = make("Frame", { Name = "Versus", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(540, 250), BackgroundTransparency = 1, Visible = false }, holder)
	make("UIScale", { Scale = 1 }, versus)
	for i = 1, 2 do
		local f = make("Frame", { AnchorPoint = Vector2.new(if i == 1 then 0 else 1, 0), Position = UDim2.fromScale(if i == 1 then 0 else 1, 0), Size = UDim2.fromOffset(210, 112), BackgroundColor3 = NIGHT, BackgroundTransparency = 0.1 }, versus)
		round(f, 12)
		make("UIStroke", { Color = if i == 1 then OWNER_BLUE else RED, Thickness = 3 }, f)
		sides[i] = {
			name = words(f, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 36), TextSize = 22, TextScaled = false, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false }),
			info = words(f, { Position = UDim2.fromOffset(8, 46), Size = UDim2.new(1, -16, 0, 58), TextSize = 16, Font = Enum.Font.GothamMedium }),
		}
	end
	stake = words(versus, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(520, 50), TextSize = 21, TextColor3 = GOLD, TextStrokeTransparency = 0.3 })
	count = words(versus, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.68), Size = UDim2.fromOffset(520, 84), TextSize = 76, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.2 })

	-- under the enemy's bar
	clock = words(gui, { Name = "Clock", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 122), Size = UDim2.fromOffset(420, 30), TextSize = 24, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.2, Visible = false, ZIndex = 2 })
	make("UIScale", { Scale = 1 }, clock)

	resultCard = card("Result", UDim2.fromOffset(480, 220), UDim2.fromScale(0.5, 0.36), GOLD)
	resultTitle = words(resultCard, { Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 0, 56), TextSize = 44, Font = Enum.Font.GothamBlack })
	resultText = words(resultCard, { Position = UDim2.fromOffset(16, 74), Size = UDim2.new(1, -32, 1, -84), TextSize = 18, Font = Enum.Font.GothamMedium, LineHeight = 1.15 })
	gui.Parent = player:WaitForChild("PlayerGui")
	layout()
end

local function onMessage(m: any)
	if type(m) ~= "table" then
		return
	end
	if m.kind == "offer" then
		setOffer(m)
	elseif m.kind == "offerGone" then
		setOffer(nil)
	elseif m.kind == "rules" then
		if not rulesCard.Visible then
			layout()
			rulesCard.Visible = true
			pop(rulesCard)
		end
	elseif m.kind == "start" then
		for _, s in ipairs(sides) do
			(s.name.Parent :: Frame).Visible = true
		end
		stake.Visible = true
		begin(m)
	elseif m.kind == "result" then
		finish(m)
	elseif m.kind == "end" then
		over()
	end
end

function DuelScreen.Start(getInput: () -> string)
	if started then
		return
	end
	started = true
	preferredInput = getInput
	local remotes = Gameplay:WaitForChild("Remotes")
	local found, setting = remotes:WaitForChild("Duel", 15), remotes:WaitForChild("SetSetting", 15)
	if not (found and found:IsA("RemoteEvent") and setting and setting:IsA("RemoteEvent")) then
		warn("[DuelScreen] this server has no Duel remote: no duels")
		return
	end
	duelRemote, settingRemote = found, setting
	build()
	duelRemote.OnClientEvent:Connect(function(m: any)
		local ok, err = pcall(onMessage, m)
		if not ok then
			warn("[DuelScreen] " .. tostring(err))
			fade.BackgroundTransparency = 1 -- never leave the player in the dark
		end
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed or UserInputService:GetFocusedTextBox() then
			return
		end
		local yes = input.KeyCode == YES.key or input.KeyCode == YES.pad
		local no = input.KeyCode == NO.key or input.KeyCode == NO.pad
		if rulesCard.Visible and yes then
			closeRules()
		elseif offer and yes then
			answer("accept")
		elseif offer and no then
			answer("decline")
		end
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	RunService.PreRender:Connect(function()
		if offer or duel or result then
			step()
		end
	end)
end

-- For tests (read only).
function DuelScreen.Debug(): any
	return { offer = offer ~= nil, rules = rulesCard and rulesCard.Visible, duel = duel ~= nil, result = result and result.won, dark = fade and fade.BackgroundTransparency, clock = clock and clock.Text }
end

return DuelScreen
