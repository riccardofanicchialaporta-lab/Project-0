--!strict
-- Stage 13 combat HUD (COMBAT_DESIGN.md section 7). Shown only during a fight and in the
-- test yard: health, dodge, pet move and the Bond bar. The Moonbond button appears when the
-- bar is full, the "Roll up!" prompt while knocked down. Placeholder UI (no ForgeGUI).
-- Display only: this file never talks to the server. CombatInput binds the buttons made here.
--
-- Layout follows UserInputService.PreferredInput (given by the caller), never TouchEnabled:
--   Keyboard / controller: bars and a row of five move slots at the bottom centre (D-098):
--   Dodge, Slide, Block, Pet, Moon. A used move's slot darkens from the top and counts down;
--   the dark part shrinks as the move gets ready. No "ready in" text line any more.
--   Phone: small bars at the bottom centre and round buttons on the right, placed around
--   Roblox's jump button (J) and the movement buttons (Dodge left of J, Slide above Dodge):
--       Block  64 px  right above J
--       HIT    96 px  above Block
--       PET    64 px  left of HIT
--       MOON   64 px  above PET (only when the Bond bar is full)
-- Lessons (TUTORIAL.md, D-088): at most 7 words, the key or button shown with them, each
-- shown once per session (not saved yet).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

local Hud = {}

export type Buttons = { strike: TextButton, block: TextButton, pet: TextButton, moon: TextButton, breakout: TextButton }
export type Options = {
	preferredInput: () -> string, -- "KeyboardAndMouse" | "Gamepad" | "Touch"
	shakeOn: boolean,
	onShake: (on: boolean) -> (),
	moonSeconds: number?, -- how long the spirit stays (COMBAT_DESIGN 5.3: 8 s)
}
export type View = {
	show: boolean, -- bars and fight buttons (a fight, or the yard)
	strike: boolean, -- the phone HIT button (also for a thief nearby)
	thiefNear: boolean,
	carrying: boolean,
	health: number,
	maxHealth: number,
	bond: number, -- 0..1
	moonReady: boolean, -- bar full: press to call the spirit
	moonActive: boolean, -- spirit is out
	moonLeft: number, -- seconds of spirit left
	ultimateReady: boolean,
	dodgeWait: number, -- seconds until the dodge is ready
	slideWait: number?, -- seconds until the slide is ready
	petWait: number,
	hasPet: boolean,
	blocking: boolean,
	downed: boolean,
	breakoutReady: boolean,
}

local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(16, 18, 30)
local MOON = Color3.fromRGB(215, 230, 255)
local GOLD = Color3.fromRGB(255, 215, 90)
local GAP = 14 -- pixels between phone buttons (the movement buttons use the same)
local SMALL = 64 -- phone button size (same as the movement buttons)
local BIG = 96 -- the phone HIT button
local LESSON_SECONDS = 4

local LESSONS: { [string]: { text: string, action: string } } = {
	combo = { text = "Hit, hit, hit, BOOM!", action = "Strike" },
	block = { text = "Hold to block!", action = "Block" },
	slam = { text = "He blocks? Jump and hit!", action = "Jump" },
	breakout = { text = "Roll up fast!", action = "Breakout" },
	moonbond = { text = "Your pet is ready. GO BIG!", action = "Moonbond" },
}
-- What to press, shown as a small key picture next to the words (phones light up the button).
local KEYS: { [string]: { [string]: string } } = {
	KeyboardAndMouse = { Strike = "Click", Block = "F", Jump = "Space", Breakout = "Q", Moonbond = "G", PetMove = "R", Dodge = "Q", Slide = "C" },
	Gamepad = { Strike = "RT", Block = "LB", Jump = "A", Breakout = "B", Moonbond = "Pad up", PetMove = "Y", Dodge = "B", Slide = "R3" },
}

type Chip = { frame: Frame, key: TextLabel, cover: Frame, secs: TextLabel, total: number, last: number }
local SLOT = 64 -- keyboard/controller move slot, pixels
local SLOT_GAP = 6
type WarnSlot = { frame: Frame, stamp: number }

local options: Options
local gui: ScreenGui? = nil
local container: Frame
local barBox: Frame
local healthFill: Frame
local healthText: TextLabel
local bondFill: Frame
local chipRow: Frame
local chips: { [string]: Chip } = {}
local shakeButton: TextButton
local flashFrame: Frame
local hint: Frame
local hintKey: TextLabel
local hintText: TextLabel
local buttons: Buttons
local petCover: Frame
local petSecs: TextLabel
local warns: { WarnSlot } = {}
local warnIndex = 1

local shakeOn = true
local lastKind = ""
local renders = 0
local hidden = true
local lessonSeen: { [string]: boolean } = {}
local lessonQueue: { string } = {}
local hintStamp = 0
local hintBusyUntil = 0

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

local function setText(label: TextLabel | TextButton, text: string)
	if label.Text ~= text then
		label.Text = text
	end
end

----------------------------------------------------------------------------------------------
-- Building
----------------------------------------------------------------------------------------------
local function cover(parent: GuiObject, round: boolean): (Frame, TextLabel)
	local c = make("Frame", {
		Name = "Cover",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		Visible = false,
		ZIndex = parent.ZIndex + 1,
	}, parent)
	make("UICorner", { CornerRadius = if round then UDim.new(1, 0) else UDim.new(0, 8) }, c)
	local t = make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		Text = "",
		ZIndex = parent.ZIndex + 2,
	}, c)
	return c, t
end

local function roundButton(parent: Instance, name: string, text: string, size: number, color: Color3): TextButton
	local b = make("TextButton", {
		Name = name,
		Text = text,
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.25,
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBold,
		TextSize = if size >= 90 then 22 else 15,
		TextWrapped = true,
		Visible = false,
		Active = true,
		ZIndex = 3,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
	make("UIStroke", { Name = "Ring", Color = WHITE, Transparency = 0.3, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	return b
end

local function makeChip(name: string, caption: string, order: number): Chip
	local frame = make("Frame", {
		Name = name,
		LayoutOrder = order,
		Size = UDim2.fromOffset(SLOT, SLOT),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.15,
		ClipsDescendants = true,
		ZIndex = 2,
	}, chipRow)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, frame)
	make("UIStroke", { Color = WHITE, Transparency = 0.6, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
	-- the dark part: hangs from the top and shrinks as the move gets ready
	local c = make("Frame", {
		Name = "Cover",
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 3,
	}, frame)
	local key = make("TextLabel", {
		Name = "Key",
		Position = UDim2.fromOffset(6, 3),
		Size = UDim2.new(1, -12, 0, 16),
		BackgroundTransparency = 1,
		TextColor3 = GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBlack,
		TextSize = 13,
		Text = "",
		ZIndex = 4,
	}, frame)
	make("TextLabel", {
		Name = "Caption",
		Position = UDim2.new(0, 0, 1, -22),
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		Text = caption,
		ZIndex = 4,
	}, frame)
	local secs = make("TextLabel", {
		Name = "Seconds",
		Position = UDim2.fromOffset(0, 14),
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundTransparency = 1,
		TextColor3 = WHITE,
		TextStrokeTransparency = 0.4,
		Font = Enum.Font.GothamBlack,
		TextSize = 22,
		Text = "",
		Visible = false,
		ZIndex = 5,
	}, frame)
	return { frame = frame, key = key, cover = c, secs = secs, total = 0, last = 0 }
end

local function build()
	local screen: ScreenGui = make("ScreenGui", { Name = "CombatHUD", ResetOnSpawn = false, DisplayOrder = 6, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	gui = screen

	flashFrame = make("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1 }, screen)

	container = make("Frame", { Name = "Bars", AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, screen)
	barBox = make("Frame", { Name = "Box", BackgroundColor3 = DARK, BackgroundTransparency = 0.3, ZIndex = 2 }, container)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, barBox)
	local healthBack = make("Frame", {
		Name = "Health",
		Position = UDim2.fromOffset(8, 6),
		Size = UDim2.new(1, -16, 0, 18),
		BackgroundColor3 = Color3.fromRGB(50, 30, 34),
		ZIndex = 2,
	}, barBox)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, healthBack)
	healthFill = make("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(90, 200, 110), ZIndex = 2 }, healthBack)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, healthFill)
	healthText = make("TextLabel", {
		Name = "Text",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		TextColor3 = WHITE,
		TextStrokeTransparency = 0.4,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		Text = "",
		ZIndex = 3,
	}, healthBack)
	local bondBack = make("Frame", {
		Name = "Bond",
		Position = UDim2.fromOffset(8, 28),
		Size = UDim2.new(1, -16, 0, 7),
		BackgroundColor3 = Color3.fromRGB(44, 40, 26),
		ZIndex = 2,
	}, barBox)
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, bondBack)
	bondFill = make("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD, ZIndex = 2 }, bondBack)
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, bondFill)

	chipRow = make("Frame", { Name = "Chips", Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, -52, 0, SLOT), BackgroundTransparency = 1, ZIndex = 2 }, container)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, SLOT_GAP),
	}, chipRow)
	chips.Dodge = makeChip("Dodge", "Dodge", 1)
	chips.Slide = makeChip("Slide", "Slide", 2)
	chips.Block = makeChip("Block", "Block", 3)
	chips.PetMove = makeChip("PetMove", "Pet", 4)
	chips.Moonbond = makeChip("Moonbond", "Moon", 5)

	shakeButton = make("TextButton", {
		Name = "Shake",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.2,
		TextColor3 = WHITE,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextWrapped = true,
		Text = "",
		ZIndex = 2,
	}, container)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, shakeButton)
	shakeButton.Activated:Connect(function()
		shakeOn = not shakeOn
		setText(shakeButton, if shakeOn then "Shake\non" else "Shake\noff")
		options.onShake(shakeOn)
	end)

	local strike = roundButton(screen, "Strike", "HIT", BIG, Color3.fromRGB(210, 60, 60))
	local block = roundButton(screen, "Block", "BLOCK", SMALL, Color3.fromRGB(50, 110, 170))
	local pet = roundButton(screen, "PetMove", "PET", SMALL, Color3.fromRGB(60, 130, 90))
	local moon = roundButton(screen, "Moonbond", "MOON", SMALL, Color3.fromRGB(120, 110, 190))
	petCover, petSecs = cover(pet, true)
	local breakout: TextButton = make("TextButton", {
		Name = "Breakout",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(240, 64),
		BackgroundColor3 = Color3.fromRGB(230, 170, 40),
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBlack,
		TextSize = 24,
		Text = "ROLL UP!",
		Visible = false,
		Active = true,
		ZIndex = 5,
	}, screen)
	make("UICorner", { CornerRadius = UDim.new(0, 16) }, breakout)
	make("UIStroke", { Name = "Ring", Color = WHITE, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, breakout)
	buttons = { strike = strike, block = block, pet = pet, moon = moon, breakout = breakout }

	hint = make("Frame", {
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromOffset(0, 48),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.15,
		Visible = false,
		ZIndex = 6,
	}, screen)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, hint)
	make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, hint)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	}, hint)
	hintKey = make("TextLabel", {
		Name = "Key",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(0, 32),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = WHITE,
		TextColor3 = DARK,
		Font = Enum.Font.GothamBlack,
		TextSize = 18,
		Text = "",
		ZIndex = 6,
	}, hint)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, hintKey)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, hintKey)
	hintText = make("TextLabel", {
		Name = "Words",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 32),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBold,
		TextSize = 22,
		Text = "",
		ZIndex = 6,
	}, hint)

	for i = 1, 3 do
		local frame = make("Frame", {
			Name = "Warn" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(40, 40),
			BackgroundColor3 = Color3.fromRGB(220, 50, 50),
			Visible = false,
			ZIndex = 7,
		}, screen)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, frame)
		make("UIStroke", { Color = WHITE, Thickness = 2 }, frame)
		make("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			TextColor3 = WHITE,
			Font = Enum.Font.GothamBlack,
			TextSize = 26,
			Text = "!",
			ZIndex = 7,
		}, frame)
		table.insert(warns, { frame = frame, stamp = 0 })
	end

	screen.Parent = player:WaitForChild("PlayerGui")
end

----------------------------------------------------------------------------------------------
-- Layout
----------------------------------------------------------------------------------------------
-- Roblox's jump button as (x, y, width, height) inside this gui; a usual phone guess if it
-- cannot be found (the movement buttons use the same guess).
local function jumpRect(screen: ScreenGui): (number, number, number, number)
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	local touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
	local frame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	local jump = frame and frame:FindFirstChild("JumpButton")
	if jump and jump:IsA("GuiObject") and jump.AbsoluteSize.X > 0 then
		local origin = screen.AbsolutePosition
		return jump.AbsolutePosition.X - origin.X, jump.AbsolutePosition.Y - origin.Y, jump.AbsoluteSize.X, jump.AbsoluteSize.Y
	end
	local size = screen.AbsoluteSize
	return size.X - 95, size.Y - 90, 70, 70
end

local function layoutTouch()
	local screen = gui
	if not screen then
		return
	end
	local jx, jy, jw = jumpRect(screen)
	local right = jx + jw
	local blockY = jy - GAP - SMALL
	local strikeX = right - BIG
	local strikeY = blockY - GAP - BIG
	local petX = strikeX - GAP - SMALL
	local petY = strikeY + (BIG - SMALL) / 2
	buttons.block.Position = UDim2.fromOffset(right - SMALL, blockY)
	buttons.strike.Position = UDim2.fromOffset(strikeX, strikeY)
	buttons.pet.Position = UDim2.fromOffset(petX, petY)
	local moonY = petY - GAP - SMALL
	if moonY >= 4 then
		buttons.moon.Position = UDim2.fromOffset(petX, moonY)
	else
		buttons.moon.Position = UDim2.fromOffset(petX - GAP - SMALL, petY) -- very small screens
	end
end

function Hud.Layout()
	if not gui then
		return
	end
	local kind = options.preferredInput()
	lastKind = kind
	local touch = kind == "Touch"
	if touch then
		container.Position = UDim2.new(0.5, 0, 1, -84) -- above the seed bar
		container.Size = UDim2.fromOffset(264, 44)
		barBox.Position = UDim2.fromOffset(0, 2)
		barBox.Size = UDim2.new(1, -52, 0, 40)
		chipRow.Visible = false
		buttons.breakout.Position = UDim2.fromScale(0.5, 0.5)
		setText(buttons.breakout, "ROLL UP!")
		layoutTouch()
	else
		container.Position = UDim2.new(0.5, 0, 1, -72) -- at the bottom, just above the seed bar
		container.Size = UDim2.fromOffset(5 * SLOT + 4 * SLOT_GAP + 52, 46 + SLOT)
		barBox.Position = UDim2.fromOffset(0, 0)
		barBox.Size = UDim2.new(1, -52, 0, 40)
		chipRow.Visible = true
		buttons.breakout.Position = UDim2.fromScale(0.5, 0.6)
		local keys = KEYS[kind] or KEYS.KeyboardAndMouse
		setText(buttons.breakout, "[ " .. keys.Breakout .. " ]  ROLL UP!")
		setText(chips.Dodge.key, keys.Dodge)
		setText(chips.Slide.key, keys.Slide)
		setText(chips.Block.key, keys.Block)
		setText(chips.PetMove.key, keys.PetMove)
		setText(chips.Moonbond.key, keys.Moonbond)
	end
	setText(shakeButton, if shakeOn then "Shake\non" else "Shake\noff")
end

----------------------------------------------------------------------------------------------
-- Lessons and short notes
----------------------------------------------------------------------------------------------
local function buttonFor(action: string): GuiObject?
	if action == "Strike" then
		return buttons.strike
	elseif action == "Block" then
		return buttons.block
	elseif action == "Breakout" then
		return buttons.breakout
	elseif action == "Moonbond" then
		return buttons.moon
	elseif action == "PetMove" then
		return buttons.pet
	end
	return nil
end

local function pulse(button: GuiObject?)
	local stroke = button and button:FindFirstChild("Ring")
	if stroke and stroke:IsA("UIStroke") then
		stroke.Thickness = 2
		local info = TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 5, true)
		TweenService:Create(stroke, info, { Thickness = 7 }):Play()
	end
end

local function showHint(text: string, action: string?, seconds: number)
	hintStamp += 1
	local stamp = hintStamp
	local kind = options.preferredInput()
	local keys = KEYS[kind]
	local key: string? = if action and keys then keys[action] else nil
	hintKey.Visible = key ~= nil
	hintKey.Text = key or ""
	hintText.Text = text
	hint.Visible = true
	hintBusyUntil = os.clock() + seconds
	if kind == "Touch" and action then
		pulse(buttonFor(action))
	end
	task.delay(seconds, function()
		if hintStamp ~= stamp then
			return
		end
		hint.Visible = false
		local nextId = table.remove(lessonQueue, 1)
		local nextLesson = nextId and LESSONS[nextId]
		if nextLesson then
			showHint(nextLesson.text, nextLesson.action, LESSON_SECONDS)
		end
	end)
end

-- A first-time lesson: "combo" | "block" | "slam" | "breakout" | "moonbond". Once per session.
function Hud.Lesson(id: string, urgent: boolean?)
	local lesson = LESSONS[id]
	if not gui or not lesson or lessonSeen[id] then
		return
	end
	lessonSeen[id] = true
	if os.clock() < hintBusyUntil and not urgent then
		table.insert(lessonQueue, id)
		return
	end
	showHint(lesson.text, lesson.action, LESSON_SECONDS)
end

-- A short line such as "Hands full! Run home!". Never covers a lesson.
function Hud.Note(text: string)
	if not gui or os.clock() < hintBusyUntil then
		return
	end
	showHint(text, nil, 1.6)
end

----------------------------------------------------------------------------------------------
-- Warnings and flashes
----------------------------------------------------------------------------------------------
-- An attack is coming from somewhere the camera does not show: a red "!" on that side.
function Hud.Warn(position: Vector3, seconds: number)
	local screen = gui
	local camera = workspace.CurrentCamera
	if not screen or not camera then
		return
	end
	local rel = camera.CFrame:PointToObjectSpace(position)
	local dir = Vector2.new(rel.X, -rel.Y)
	if rel.Z > 0 then
		dir = Vector2.new(rel.X, math.abs(rel.Y) + rel.Z * 0.5) -- behind you: low on the screen
	end
	if dir.Magnitude < 0.01 then
		dir = Vector2.new(0, 1)
	end
	dir = dir.Unit
	local size = screen.AbsoluteSize
	local radius = math.min(size.X, size.Y) * 0.36
	local slot = warns[warnIndex]
	warnIndex = warnIndex % #warns + 1
	slot.stamp += 1
	local stamp = slot.stamp
	slot.frame.Position = UDim2.fromOffset(size.X / 2 + dir.X * radius, size.Y / 2 + dir.Y * radius)
	slot.frame.Visible = true
	task.delay(math.clamp(seconds, 0.2, 2) + 0.3, function()
		if slot.stamp == stamp then
			slot.frame.Visible = false
		end
	end)
end

function Hud.Flash(color: Color3, strength: number)
	if not gui then
		return
	end
	flashFrame.BackgroundColor3 = color
	flashFrame.BackgroundTransparency = 1 - math.clamp(strength, 0, 0.6)
	TweenService:Create(flashFrame, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
end

----------------------------------------------------------------------------------------------
-- Drawing the current state (the caller runs this about 10 times a second while shown)
----------------------------------------------------------------------------------------------
local function setWait(c: Frame, secs: TextLabel, wait: number)
	if wait > 0.05 then
		c.Visible = true
		setText(secs, if wait >= 10 then string.format("%d", math.ceil(wait)) else string.format("%.1f", wait))
	else
		c.Visible = false
	end
end

-- A move slot: the dark part's height is the share of the wait still left.
local function setChip(chip: Chip, wait: number)
	if wait > 0.05 then
		if wait > chip.last + 0.1 or chip.total <= 0 then
			chip.total = wait -- a new wait has begun: that is the full length
		end
		chip.last = wait
		chip.cover.Visible = true
		chip.cover.Size = UDim2.fromScale(1, math.clamp(wait / math.max(chip.total, 0.05), 0, 1))
		chip.secs.Visible = true
		setText(chip.secs, if wait >= 10 then string.format("%d", math.ceil(wait)) else string.format("%.1f", wait))
	else
		chip.total, chip.last = 0, 0
		chip.cover.Visible = false
		chip.secs.Visible = false
	end
end

function Hud.Render(v: View)
	if not gui then
		return
	end
	local nothing = not v.show and not v.strike and not v.downed
	if nothing and hidden then
		return
	end
	hidden = nothing
	local kind = options.preferredInput()
	if kind ~= lastKind then
		Hud.Layout()
	end
	local touch = kind == "Touch"
	renders += 1
	if touch and renders % 5 == 0 then
		layoutTouch() -- the jump button can appear late or move when the phone turns
	end

	container.Visible = v.show
	buttons.strike.Visible = touch and v.strike
	buttons.block.Visible = touch and v.show
	buttons.pet.Visible = touch and v.show and v.hasPet
	buttons.moon.Visible = touch and v.show and (v.moonReady or v.moonActive)
	buttons.breakout.Visible = v.downed and v.breakoutReady

	if touch and v.strike then
		setText(buttons.strike, if v.thiefNear and not v.show then "HIT\nthe thief!" else "HIT")
		buttons.strike.TextSize = if v.thiefNear and not v.show then 16 else 22
		buttons.strike.BackgroundTransparency = if v.carrying then 0.7 else 0.25
	end
	if not v.show then
		return
	end

	local maxHealth = math.max(1, v.maxHealth)
	local fraction = math.clamp(v.health / maxHealth, 0, 1)
	healthFill.Size = UDim2.fromScale(fraction, 1)
	healthFill.BackgroundColor3 = if fraction > 0.5
		then Color3.fromRGB(90, 200, 110)
		elseif fraction > 0.25 then Color3.fromRGB(230, 170, 60)
		else Color3.fromRGB(220, 70, 70)
	setText(healthText, string.format("%d", math.max(0, math.ceil(v.health))))

	if v.moonActive then
		bondFill.Size = UDim2.fromScale(math.clamp(v.moonLeft / math.max(1, options.moonSeconds or 8), 0, 1), 1)
		bondFill.BackgroundColor3 = MOON
	else
		bondFill.Size = UDim2.fromScale(math.clamp(v.bond, 0, 1), 1)
		bondFill.BackgroundColor3 = if v.moonReady then Color3.fromRGB(255, 245, 170) else GOLD
	end

	local moonWord = if v.moonActive and v.ultimateReady then "GO\nBIG!" else "MOON"
	if touch then
		setText(buttons.moon, moonWord)
		setWait(petCover, petSecs, v.petWait)
		local ringStroke = buttons.block:FindFirstChild("Ring")
		if ringStroke and ringStroke:IsA("UIStroke") then
			ringStroke.Color = if v.blocking then GOLD else WHITE
		end
		buttons.block.BackgroundTransparency = if v.blocking then 0 else 0.25
	else
		setChip(chips.Dodge, v.dodgeWait)
		setChip(chips.Slide, v.slideWait or 0)
		chips.PetMove.frame.Visible = v.hasPet
		setChip(chips.PetMove, v.petWait)
		chips.Block.frame.BackgroundColor3 = if v.blocking then Color3.fromRGB(50, 110, 170) else DARK
		chips.Moonbond.frame.Visible = v.moonReady or v.moonActive
		chips.Moonbond.frame.BackgroundColor3 = if v.moonActive then Color3.fromRGB(120, 110, 190) else Color3.fromRGB(150, 120, 30)
	end
end

function Hud.Init(o: Options): Buttons
	options = o
	shakeOn = o.shakeOn
	if not gui then
		build()
	end
	Hud.Layout()
	return buttons
end

return Hud
