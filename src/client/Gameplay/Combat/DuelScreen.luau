--!strict
-- Stage 15 (COMBAT_DESIGN 6, "Making it clear"): everything a raid duel shows on the screen.
--   rules card   the thief, before the very first theft: confirmed once
--   offer card   the owner, 8 seconds after a theft: Fight 1v1 / No, I'll chase
--   versus       both, before the fight: names, pets, classes, what is at stake, 3-2-1
--   clock        time left, then OVERTIME
--   result       who won, where the crop went, how long the farm is safe
-- Stage 17: Arena matches use the same countdown, clock and result card (messages with arena = true),
-- plus the score between rounds and the Rematch and Leave buttons.
-- Display only. The server (Combat/Duels, Combat/Arena) decides everything; a button sends its name and the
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
local UiKit = require(script.Parent.Parent:WaitForChild("UiKit")) :: any
local Sounds = require(script.Parent.Parent:WaitForChild("Sounds"))
local Icons = require(script.Parent.Parent:WaitForChild("Icons")) :: any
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
local arenaRemote: RemoteEvent?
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
local againButton: TextButton
local leaveButton: TextButton
local again = false -- Rematch was pressed
local between = false -- an Arena match, between two rounds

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
	againButton.Text = if again then "Waiting..." elseif result and result.bot then (if result.won == true and result.again ~= result.foe then "NEXT: " .. string.upper(tostring(result.again)) else "FIGHT AGAIN!") .. keyHint(YES) else "REMATCH!" .. keyHint(YES)
	leaveButton.Text = (if result and result.lesson then "Go on" else "Leave") .. keyHint(NO)
end

-- The raid card (Panels) makes room while the offer is up.
local function setOffer(o: any)
	offer = o
	offerCard.Visible = o ~= nil
	player:SetAttribute("DuelOffer", if o then true else nil) -- on this device only
	if o then
		layout()
		offerTitle.Text = string.format("%s stole your\n%s!", tostring(o.thief), tostring(o.crop))
		offerNote.Text = if o.lesson then "Beat him in a 1v1!" elseif o.first then "You will be moved to a small arena. If you lose, you only lose this crop." else "Winner takes the crop!"
		offerRing.Size = UDim2.new(1, -28, 0, 8)
		pop(offerCard)
		Sounds.Play("round", 1.15)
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

local function describe(side: any, bot: boolean?): string
	if bot then
		return tostring(side.class) .. " bot"
	elseif side.lines then -- a team of the 2v2: both with their pets
		return tostring(side.lines)
	end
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

-- The Arena's big sign and the score above the court hang behind the enemy's bar: the two who fight
-- do not see them (everybody else does).
local function showSigns(on: boolean)
	local map = workspace:FindFirstChild("NightgardenMap")
	local district = map and map:FindFirstChild("ArenaDistrict")
	for _, holder in ipairs(if district then district:GetChildren() else {}) do
		local sign = if string.sub(holder.Name, 1, 6) == "Label_" then holder:FindFirstChildWhichIsA("BillboardGui", true) else nil
		if sign then
			sign.Enabled = on
		end
	end
	for i = 1, 3 do
		local court = workspace:FindFirstChild("ArenaCourt_" .. i)
		local score = court and court:FindFirstChild("Score")
		local sign = score and score:FindFirstChildWhichIsA("BillboardGui")
		if sign then
			sign.Enabled = on
		end
	end
end

-- A wall between the camera and the fight is see-through: in overtime the ground gets smaller than
-- the distance of the camera.
local function clearView()
	showSigns(false)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not camera or not root or not root:IsA("BasePart") then
		return
	end
	for _, ground in ipairs(workspace:GetChildren()) do
		if not (string.match(ground.Name, "^DuelGround_%d") or string.match(ground.Name, "^ArenaCourt_%d") or string.match(ground.Name, "^BotCourt_%d")) then
			continue
		end
		local floor = ground and ground:FindFirstChild("Floor")
		if ground and floor and floor:IsA("BasePart") and math.max(math.abs(floor.Position.X - root.Position.X), math.abs(floor.Position.Z - root.Position.Z)) < D.size / 2 + 5 then
			for i = 1, 4 do
				local wall = ground:FindFirstChild("Wall" .. i)
				if wall and wall:IsA("BasePart") then
					local across = (wall.Position - floor.Position) * Vector3.new(1, 0, 1)
					local out = across.Unit
					local behind = (camera.CFrame.Position - floor.Position):Dot(out) > across.Magnitude - math.min(wall.Size.X, wall.Size.Z) / 2 - 1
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
	between, again = false, false
	versus.Visible, clock.Visible = false, false
	duel = d
	shownCount, faced, overtimeShown = -1, false, false
	layout()
	local left, right = d.me or {}, d.foe or {}
	sides[1].name.Text = if d.team then "YOUR TEAM" else "YOU"
	sides[1].info.Text = describe(left)
	sides[2].name.Text = if d.team then "OTHER TEAM" else tostring(right.name or "?")
	sides[2].info.Text = describe(right, d.bot ~= nil)
	stake.Text = "WINNER TAKES THE CROP\n" .. tostring(d.crop or "")
	if d.arena then
		stake.Text = if (tonumber(d.round) or 1) > 1
			then string.format("ROUND %d\nYou %d : %d %s", d.round, d.mine, d.theirs, if d.team then "them" else tostring(right.name or "?"))
			elseif d.lesson then "FIGHT FOR THE CROP!\n" .. tostring(d.crop or "")
			elseif d.bot then "BEAT THE BOT\nOne round, winner takes the XP"
			else "FRIENDLY FIGHT\nFirst to win 2 rounds"
	end
	count.Text = ""
	showBars(false)
	dark(true, math.max(0.1, (tonumber(d.moveAt) or 0) - now()))
end

-- An Arena round is over, the match goes on.
local function roundOver(m: any)
	duel = nil
	between = true
	clock.Visible = false
	for _, s in ipairs(sides) do
		(s.name.Parent :: Frame).Visible = false
	end
	stake.Visible = true
	stake.Text = string.format("%s\nYou %d : %d %s", if m.won == true then "YOU WIN THE ROUND!" elseif m.won == false then tostring(m.foe) .. " wins the round" else "Both down! Once more", m.mine, m.theirs, tostring(m.foe))
	count.Text = ""
	versus.Visible = true
	pop(versus)
	Sounds.Play(if m.won == true then "roundWon" else "lose")
end

local function finishArena(r: any)
	resultTitle.Text = if r.won == true then "YOU WIN!" elseif r.won == false then "YOU LOST" else "DRAW!"
	resultTitle.TextColor3 = if r.won == true then GOLD elseif r.won == false then Color3.fromRGB(255, 150, 140) else WHITE
	if r.lesson then -- the rival of the tutorial: the crop stays either way
		resultText.RichText = false
		resultText.Text = if r.won == true then "The " .. tostring(r.crop) .. " is yours!" else "You keep the " .. tostring(r.crop) .. " anyway.\nTry again?"
		return
	end
	if r.bot then
		local won = r.won == true
		local text = { if won then "You beat " .. tostring(r.foe) .. "!" elseif r.won == false then tostring(r.foe) .. " was too strong this time." else "The time is up. Nobody was ahead." }
		if r.why == "time" and r.won ~= nil then
			text[1] = if won then "Time! You had more health left." else "Time! " .. tostring(r.foe) .. " had more health left."
		end
		if (tonumber(r.xp) or 0) > 0 then
			table.insert(text, string.format('<font size="30" color="#FFD76E"><b>+%d XP</b></font>', r.xp))
		end
		if (tonumber(r.luck) or 0) > 0 then
			table.insert(text, string.format("Egg Luck +%d%%", math.floor(r.luck * 100 + 0.5)))
		end
		if type(r.prize) == "string" then -- D-128: the top rank's egg; it opens after you leave
			table.insert(text, 1, string.format('<font size="26" color="#8CFF78"><b>YOU WON A %s!</b></font>', string.upper(r.prize)))
			text[2] = "It opens when you leave the court."
		elseif #text == 1 and r.won == false then
			table.insert(text, "Land more hits to earn XP, even if you lose.")
		end
		resultText.RichText = true
		resultText.Text = table.concat(text, "\n")
		return
	end
	resultText.RichText = false
	local lines = { string.format("You %d : %d %s", r.mine, r.theirs, tostring(r.foe)) }
	if r.why == "left" then
		table.insert(lines, if r.won == true then (if r.team then "The other team gave up." else "The other player gave up.") else "The match was stopped.")
	end
	if (tonumber(r.coins) or 0) > 0 or (tonumber(r.xp) or 0) > 0 then
		local coins, xp = tonumber(r.coins) or 0, tonumber(r.xp) or 0
		table.insert(lines, (if coins > 0 then string.format("+%d Coins", coins) else "") .. (if coins > 0 and xp > 0 then "   " else "") .. (if xp > 0 then string.format("+%d XP", xp) else ""))
	else
		table.insert(lines, "No prize this time, just for fun.")
	end
	table.insert(lines, string.format("Arena wins: %d", tonumber(r.wins) or 0))
	table.insert(lines, "Again? Step into a circle!")
	resultText.Text = table.concat(lines, "\n")
end

-- Rematch or Leave, on the Arena's result card.
local function choose(what: string)
	local r = result
	if r and r.bot and not r.back and arenaRemote then
		if what == "rematch" then
			if again or not againButton.Visible then
				return
			end
			again = true
			againButton.BackgroundColor3 = GREY
			layout()
		end
		arenaRemote:FireServer(what)
	end
end

local function finish(r: any)
	showBars(true)
	versus.Visible = false
	clock.Visible = false
	duel = nil
	result = r
	between, again = false, false
	againButton.Visible = r.arena == true and r.rematch == true
	againButton.BackgroundColor3 = GREEN
	leaveButton.Visible = r.bot ~= nil -- (a match between players ends by itself: the circles are the rematch)
	-- alone it is the one thing to press: green, in the middle
	local alone = not againButton.Visible
	leaveButton.Position = if alone then UDim2.new(0.25, 0, 1, -72) else UDim2.new(0.58, 2, 1, -72)
	leaveButton.Size = if alone then UDim2.new(0.5, 0, 0, 58) else UDim2.new(0.42, -16, 0, 58)
	leaveButton.BackgroundColor3 = if alone then GREEN else GREY
	resultCard.Size = UDim2.fromOffset(480, if r.bot then 268 else 232)
	resultText.Size = UDim2.new(1, -32, 1, if r.bot then -152 else -84)
	if r.arena then
		finishArena(r)
		layout()
		resultCard.Visible = true
		pop(resultCard)
		Sounds.Play(if r.won == true then "win" else "lose")
		if r.won == true then
			Sounds.Play("cheer")
		end
		return
	end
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
	if (tonumber(r.xp) or 0) > 0 and not (r.owner and won and (tonumber(r.coins) or 0) > 0) then
		table.insert(lines, string.format("+%d XP", r.xp))
	end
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
	Sounds.Play(if won then "win" else "lose")
end

local function over()
	showBars(true)
	duel, result = nil, nil
	between, again = false, false
	showSigns(true)
	versus.Visible, clock.Visible, resultCard.Visible = false, false, false
	dark(false, 0.5)
end

local function mmss(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

-- The clock's plate: wide for the long lines; on a phone left of the attack buttons.
local clockLook = ""
local function fitClock(long: boolean)
	local camera = workspace.CurrentCamera
	local low = camera ~= nil and camera.ViewportSize.Y < 480
	local look = tostring(low) .. tostring(long)
	if look == clockLook then
		return
	end
	clockLook = look
	clock.AnchorPoint = Vector2.new(if low then 1 else 0.5, 0)
	clock.Position = if low then UDim2.new(0.5, 70, 0, 116) else UDim2.new(0.5, 0, 0, 122)
	clock.Size = if low then UDim2.fromOffset(if long then 290 else 140, 36) else UDim2.fromOffset(if long then 440 else 250, 44)
	clock.TextSize = if low then (if long then 16 else 22) elseif long then 23 else 28
end

-- Look at the opponent when the fade opens.
local function faceFoe(at: CFrame?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	if root and root:IsA("BasePart") and camera then
		local look = if at then at.LookVector else root.CFrame.LookVector -- (the body may still turn)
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
	if duel or result or between then
		clearView()
	end
	local d = duel
	if d then
		local untilLive = d.liveAt - t
		if t >= d.moveAt + 0.35 and not faced then
			faced = true
			faceFoe(if typeof(d.at) == "CFrame" then d.at else nil)
			versus.Visible = true
			pop(versus)
			dark(false, 0.4)
		end
		if untilLive > 0 then
			local n = math.ceil(untilLive)
			if versus.Visible and n ~= shownCount and n <= D.countdownSeconds then
				shownCount = n
				count.Text = tostring(n)
				Sounds.Play("count")
			end
		else
			if shownCount ~= 0 then
				shownCount = 0
				showBars(true)
				count.Text = "FIGHT!"
				Sounds.Play("round")
			end
			versus.Visible = untilLive > -0.7
			for _, s in ipairs(sides) do
				s.name.Parent.Visible = false
			end
			stake.Visible = false
			clock.Visible = true
			fitClock(t >= d.overtimeAt)
			if t < d.overtimeAt then
				local left = d.overtimeAt - t
				clock.Text = if d.arena and not d.bot then string.format("%d : %d   %s", d.mine, d.theirs, mmss(left)) else mmss(left)
				clock.TextColor3 = if left <= 10 then Color3.fromRGB(255, 170, 120) else WHITE
			elseif t < d.closedAt then
				if not overtimeShown then
					overtimeShown = true
					Sounds.Play("round", 1.3) -- overtime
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
	if r and (r.back or not r.arena) and not r.darkened and t >= (tonumber(r.backAt) or 0) - 0.5 then
		r.darkened = true
		dark(true, 0.45)
	end
end

local function build()
	gui = make("ScreenGui", { Name = "DuelScreen", ResetOnSpawn = false, IgnoreGuiInset = true, ClipToDeviceSafeArea = false, DisplayOrder = 30, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	fade = make("Frame", { Name = "Fade", Position = UDim2.fromOffset(-160, -120), Size = UDim2.new(1, 320, 1, 240), BackgroundColor3 = Color3.fromRGB(8, 8, 20), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1 }, gui)
	local holder = make("Frame", { Name = "Cards", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, gui)
	scale = make("UIScale", { Scale = 1 }, holder)

	local function card(name: string, size: UDim2, position: UDim2, stroke: Color3): Frame
		local f = make("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = size, BackgroundColor3 = NIGHT, Visible = false, Active = true }, holder)
		UiKit.Window(f, stroke)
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
	offerCard = card("Offer", UDim2.fromOffset(460, 212), UDim2.fromScale(0.5, 0.3), Color3.fromRGB(148, 88, 244))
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
	rulesCard = card("Rules", UDim2.fromOffset(460, 290), UDim2.fromScale(0.5, 0.45), Color3.fromRGB(64, 140, 246))
	words(rulesCard, { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 34), TextSize = 22, Text = "Stealing: how it works" })
	for i, row in ipairs({ { "basket", "Take a ripe crop and run home with it." }, { "arena", "The owner can challenge you to a 1v1." }, { "top", "Win: you keep the crop." }, { "sprout", "Lose: the crop goes back." } }) do
		Icons.Make(rulesCard, row[1], { Position = UDim2.fromOffset(18, 28 + i * 36), Size = UDim2.fromOffset(34, 34), ZIndex = 3 })
		words(rulesCard, { Position = UDim2.fromOffset(64, 28 + i * 36), Size = UDim2.new(1, -80, 0, 32), TextSize = 17, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, Text = row[2] })
	end
	rulesButton = button(rulesCard, "Ok", UDim2.new(0.5, -110, 1, -70), UDim2.fromOffset(220, 58), GREEN, closeRules)

	-- before the fight
	versus = make("Frame", { Name = "Versus", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(540, 250), BackgroundTransparency = 1, Visible = false }, holder)
	make("UIScale", { Scale = 1 }, versus)
	for i = 1, 2 do
		local f = make("Frame", { AnchorPoint = Vector2.new(if i == 1 then 0 else 1, 0), Position = UDim2.fromScale(if i == 1 then 0 else 1, 0), Size = UDim2.fromOffset(210, 112), BackgroundColor3 = NIGHT, BackgroundTransparency = 0.1 }, versus)
		UiKit.Window(f, if i == 1 then OWNER_BLUE else RED)
		sides[i] = {
			name = words(f, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 36), TextSize = 22, TextScaled = false, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false }),
			info = words(f, { Position = UDim2.fromOffset(8, 60), Size = UDim2.new(1, -16, 0, 46), TextSize = 16, Font = Enum.Font.GothamMedium }),
		}
	end
	stake = words(versus, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(520, 50), TextSize = 21, TextColor3 = GOLD, TextStrokeTransparency = 0.3 })
	count = words(versus, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.68), Size = UDim2.fromOffset(520, 84), TextSize = 76, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.2 })

	-- under the enemy's bar
	clock = words(gui, { Name = "Clock", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 122), Size = UDim2.fromOffset(250, 44), TextSize = 28, Font = Enum.Font.GothamBlack, BackgroundTransparency = 0, BackgroundColor3 = UiKit.INK, Visible = false, ZIndex = 2 })
	round(clock, 16)
	make("UIScale", { Scale = 1 }, clock)

	resultCard = card("Result", UDim2.fromOffset(480, 226), UDim2.fromScale(0.5, 0.36), Color3.fromRGB(148, 88, 244))
	resultTitle = words(resultCard, { Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 0, 56), TextSize = 44, Font = Enum.Font.GothamBlack })
	againButton = button(resultCard, "Rematch", UDim2.new(0, 14, 1, -72), UDim2.new(0.58, -20, 0, 58), GREEN, function()
		choose("rematch")
	end)
	leaveButton = button(resultCard, "Leave", UDim2.new(0.58, 2, 1, -72), UDim2.new(0.42, -16, 0, 58), GREY, function()
		choose("exit")
	end)
	againButton.Visible, leaveButton.Visible = false, false
	resultText = words(resultCard, { Position = UDim2.fromOffset(16, 74), Size = UDim2.new(1, -32, 1, -84), TextSize = 18, Font = Enum.Font.GothamMedium, LineHeight = 1.15 })
	UiKit.Skin(gui) -- D-124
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
			(s.name.Parent :: Frame).Visible = not m.arena or m.round == 1
		end
		stake.Visible = true
		begin(m)
	elseif m.kind == "round" then
		roundOver(m)
	elseif m.kind == "rematch" then
		if result and result.arena and not again then
			againButton.Text = tostring(m.name) .. " wants a rematch!" .. keyHint(YES)
			againButton.BackgroundColor3 = Color3.fromRGB(190, 130, 30)
			pop(resultCard)
			Sounds.Play("pop")
		end
	elseif m.kind == "back" then
		if result then
			result.back, result.backAt, result.darkened = true, m.backAt, nil
		end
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
	local arena = remotes:WaitForChild("Arena", 5)
	arenaRemote = if arena and arena:IsA("RemoteEvent") then arena else nil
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
		elseif result and result.arena and yes then
			choose("rematch")
		elseif result and result.arena and no then
			choose("exit")
		end
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	RunService.PreRender:Connect(function()
		if offer or duel or result or between then
			step()
		end
	end)
end

-- For tests (read only).
function DuelScreen.Debug(): any
	return { offer = offer ~= nil, rules = rulesCard and rulesCard.Visible, duel = duel ~= nil, result = result and result.won, dark = fade and fade.BackgroundTransparency, clock = clock and clock.Text }
end

return DuelScreen
