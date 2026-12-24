--!strict
-- The fight HUD (COMBAT_DESIGN.md section 7, redesigned in D-100). Shown only during a fight and
-- in the test yard. The colours and words of the menus (UiKit), the pet's colour, and gold for
-- one thing only: the Full Bloom. The middle third of the screen stays free, except for short
-- moments (K.O., Full Bloom, Roll up).
--   Top centre     the enemy: name, pet, health
--   Bottom centre  you: health, small slots (hit, dash, block) and your pet's four attacks (AttackBar)
--   Right          combo counter; phone buttons
-- Display only: this file never talks to the server. CombatInput binds the buttons made here.
--
-- Layout follows UserInputService.PreferredInput (given by the caller), never TouchEnabled:
--   Keyboard / controller: the pet's four slots in the middle, the health bar above them, the small slots
--   on their left (in the middle when no pet is with you).
--   Phone: a small bar at the bottom centre and round buttons on the right, placed around
--   Roblox's jump button (J) and the movement button (Dodge left of J):
--       Block  64 px  right above J
--       HIT    96 px  above Block (outside a fight: small, dark, a fist, where Block is in a fight)
--       1 2    54 px each, two and two, left of HIT
--       3 4
-- Lessons (TUTORIAL.md, D-088): at most 7 words, the key or button shown with them, each
-- shown once per session (not saved yet).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config")) :: any
local C: any = Config.Combat or {}
local FightScreen = require(script.Parent:WaitForChild("FightScreen"))
local ClientSettings = require(script.Parent.Parent:WaitForChild("ClientSettings"))
local UiKit = require(script.Parent.Parent:WaitForChild("UiKit")) :: any
local AttackBar = require(script.Parent:WaitForChild("AttackBar")) :: any
local Icons = require(script.Parent.Parent:WaitForChild("Icons")) :: any

local Hud = {}

export type Buttons = { strike: TextButton, block: TextButton, attacks: { GuiButton }, breakout: TextButton }
export type Options = {
	preferredInput: () -> string, -- "KeyboardAndMouse" | "Gamepad" | "Touch"
	shakeOn: boolean,
	onShake: (on: boolean) -> (),
}
export type Target = {
	name: string,
	health: number,
	maxHealth: number,
	pet: string?, -- pet id (Config.Combat.pets) or a name to show
	model: Instance?, -- only to see that it is another enemy
}
export type Combo = { hits: number, damage: number, at: number? }
export type View = {
	show: boolean, -- bars and fight buttons (a fight, or the yard)
	strike: boolean, -- the phone HIT button (everywhere)
	thiefNear: boolean,
	carrying: boolean,
	health: number,
	maxHealth: number,
	attacks: boolean, -- the pet's attacks (a fight, or a place where one can start)
	petId: string, -- the pet that is with you, or ""
	bond: number, -- 0..1: the charge of its ultimate
	ultimateReady: boolean,
	attackWaits: { number }, -- seconds until each of the three is ready
	dodgeWait: number, -- seconds until the dodge is ready
	blocking: boolean,
	downed: boolean,
	breakoutReady: boolean,
	target: Target?, -- who I fight; nil: nobody
	combo: Combo?, -- my running chain of hits
	bloomOpen: boolean?, -- a press right now is a Full Bloom
}

local WHITE = Color3.new(1, 1, 1)
local INDIGO = UiKit.INK
local SLOT_COLOR = UiKit.CARD
local RIM = UiKit.LINE
local MOON = Color3.fromRGB(225, 234, 255)
local GOLD = Color3.fromRGB(255, 212, 84)
local HURT = Color3.fromRGB(255, 58, 72)
local ENEMY = Color3.fromRGB(244, 84, 112)
local HEALTHY = Color3.fromRGB(104, 222, 164)
local WARNED = Color3.fromRGB(240, 176, 72)
local CHIP = Color3.fromRGB(255, 238, 222) -- health just lost, before it drains away
local HIT = Color3.fromRGB(206, 52, 80)
local BLOCKING = Color3.fromRGB(58, 128, 204)
local SPIRIT = Color3.fromRGB(122, 108, 200) -- the ROLL UP! button

local GAP = 14 -- pixels between phone buttons (the movement buttons use the same)
local SMALL = 64 -- phone button size (same as the movement buttons)
local BIG = 96 -- the phone HIT button in a fight ...
local CALM = 62 -- ... and outside one
local SLOT = 46 -- the small slots of keyboard and controller, pixels
local SLOT_GAP = 6
local ROW_WIDTH = 3 * SLOT + 2 * SLOT_GAP
local LESSON_SECONDS = 4
local LOW_HEALTH = 0.3 -- the bar pulses red from here down
local COMBO_SECONDS = 2.5 -- a combo number nobody adds to is gone after this

local LESSONS: { [string]: { text: string, action: string } } = {
	block = { text = "Hold to block!", action = "Block" },
	slam = { text = "He blocks? Jump and hit!", action = "Jump" },
	petAttack = { text = "Your pet has three attacks!", action = "Attack1" },
	moonbond = { text = "Your pet is ready. GO BIG!", action = "Ultimate" },
}
local YARD_LESSONS: { string } = {}
-- What to press, shown as a small key picture next to the words (phones also light up the button).
local KEYS: { [string]: { [string]: string } } = {
	KeyboardAndMouse = { Strike = "Click", Block = "F", Jump = "Space", Breakout = "Q", Dodge = "Q", Attack1 = "1", Attack2 = "2", Attack3 = "3", Ultimate = "4" },
	Gamepad = { Strike = "RT", Block = "LB", Jump = "A", Breakout = "B", Dodge = "B", Attack1 = "RB", Attack2 = "Y", Attack3 = "X", Ultimate = "Pad up" },
	Touch = { Strike = "HIT", Block = "BLOCK", Jump = "JUMP" },
}

type Bar = { back: Frame, fill: Frame, chip: Frame, stroke: UIStroke, shown: number, drain: Tween? }
type Sweep = { frame: Frame, gradient: UIGradient, tween: Tween? }
type Chip = {
	frame: Frame,
	holder: Frame,
	scale: UIScale,
	stroke: UIStroke,
	key: TextLabel,
	cover: Frame,
	secs: TextLabel,
	total: number,
	last: number,
}
type WarnSlot = { frame: Frame, arrow: TextLabel, stamp: number }

local options: Options
local gui: ScreenGui? = nil
local container: Frame
local containerScale: UIScale
local containerHome = UDim2.new(0.5, 0, 1, -12)
local barBox: Frame
local healthBar: Bar
local healthText: TextLabel
local chipRow: Frame
local chips: { [string]: Chip } = {}
local flashFrame: Frame
local edges: { Frame } = {}
local targetBox: Frame
local targetScale: UIScale
local targetName: TextLabel
local targetPet: TextLabel
local targetHealth: TextLabel
local targetBar: Bar
local targetMark: Frame
local comboBox: Frame
local comboScale: UIScale
local comboNumber: TextLabel
local comboWord: TextLabel
local comboDamage: TextLabel
local bloomWord: TextLabel
local bloomScale: UIScale
local koBox: Frame
local koScale: UIScale
local koBig: TextLabel
local koSmall: TextLabel
local hint: Frame
local hintKey: TextLabel
local hintText: TextLabel
local buttons: Buttons
local strikeSweep: Sweep
local touchSweep: Sweep
local strikeIcon: any
local calmStrike = false
local warns: { WarnSlot } = {}
local warnIndex = 1

local shakeOn = true
local lastKind = ""
local renders = 0
local hidden = true
local wasShown = false
local lastHealth = 0
local lowPulse: Tween? = nil
local withPet = false -- the small slots stand beside the pet's
local targetOut = true
local targetStamp = 0
local targetKey: any = nil
local comboHits = 0
local comboAt: number? = nil
local comboSeenAt = 0
local comboShown = false
local comboStamp = 0
local goldUntil = 0
local bloomStamp = 0
local bloomCue = false
local koStamp = 0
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

local function tween(object: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, delay: number?): Tween
	local t = TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay or 0), goal)
	t:Play()
	return t
end

-- Jumps to `from` and springs back to 1.
local function pop(scale: UIScale, from: number, seconds: number?)
	scale.Scale = from
	tween(scale, seconds or 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
end

local function label(parent: Instance, name: string, font: Enum.Font, size: number, color: Color3, props: { [string]: any }): TextLabel
	local l: TextLabel = make("TextLabel", { Name = name, BackgroundTransparency = 1, FontFace = if font == Enum.Font.GothamBlack then UiKit.BIG else UiKit.HEAVY, TextSize = size, TextColor3 = color, Text = "" }, nil)
	for k, v in pairs(props) do
		(l :: any)[k] = v
	end
	l.Parent = parent
	return l
end

-- A dark line around big letters, so they read on grass, snow and neon alike.
local function outline(l: TextLabel, thickness: number): UIStroke
	return make("UIStroke", { Color = INDIGO, Thickness = thickness, LineJoinMode = Enum.LineJoinMode.Round }, l)
end

local function petOf(id: string?): (string, Color3)
	if not id or id == "" then
		return "", MOON
	end
	local def = C.pets and C.pets[id]
	if def then
		local color = if typeof(def.color) == "Color3" then def.color:Lerp(WHITE, 0.3) else MOON
		return tostring(def.name), color
	end
	return id, MOON
end

----------------------------------------------------------------------------------------------
-- Building
----------------------------------------------------------------------------------------------
local function makeBar(parent: Instance, name: string, position: UDim2, size: UDim2, radius: number, color: Color3): Bar
	local back = make("Frame", { Name = name, Position = position, Size = size, BackgroundColor3 = INDIGO, BackgroundTransparency = 0.1, ZIndex = 2 }, parent)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, back)
	local stroke = make("UIStroke", { Color = RIM, Thickness = 1 }, back)
	local chip = make("Frame", { Name = "Chip", Size = UDim2.fromScale(1, 1), BackgroundColor3 = CHIP, BorderSizePixel = 0, ZIndex = 1 }, back)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, chip)
	local fill = make("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 2 }, back)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, fill)
	-- a little light from above, so the bar does not look like a flat box
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(176, 176, 196)) }, fill)
	return { back = back, fill = fill, chip = chip, stroke = stroke, shown = 1, drain = nil }
end

-- A loss: the colour drops at once and the pale part follows a moment later.
local function setBar(bar: Bar, fraction: number, instant: boolean?)
	if bar.shown == fraction and not instant then
		return
	end
	local lost = fraction < bar.shown
	bar.shown = fraction
	local size = UDim2.fromScale(fraction, 1)
	local drain = bar.drain
	if drain then
		drain:Cancel()
		bar.drain = nil
	end
	if instant then
		tween(bar.fill, 0, { Size = size })
		bar.fill.Size = size
		bar.chip.Size = size
	elseif lost then
		tween(bar.fill, 0.06, { Size = size })
		bar.drain = tween(bar.chip, 0.35, { Size = size }, nil, 0.35)
	else
		tween(bar.fill, 0.2, { Size = size })
		bar.chip.Size = size
	end
end

local function makeSweep(parent: GuiObject, corner: UDim): Sweep
	local frame = make("Frame", { Name = "Sweep", Size = UDim2.fromScale(1, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0, Visible = false, ZIndex = 5 }, parent)
	make("UICorner", { CornerRadius = corner }, frame)
	local gradient = make("UIGradient", {
		Rotation = 20,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.9),
			NumberSequenceKeypoint.new(0.5, 0.05),
			NumberSequenceKeypoint.new(0.7, 0.9),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, frame)
	return { frame = frame, gradient = gradient, tween = nil }
end

local function playSweep(s: Sweep)
	local running = s.tween
	if running then
		running:Cancel()
	end
	s.frame.Visible = true
	s.gradient.Offset = Vector2.new(-0.8, 0)
	local t = TweenService:Create(s.gradient, TweenInfo.new(0.22, Enum.EasingStyle.Linear), { Offset = Vector2.new(0.8, 0) })
	s.tween = t
	t.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			s.frame.Visible = false
		end
	end)
	t:Play()
end

local function roundButton(parent: Instance, name: string, text: string, size: number, color: Color3): TextButton
	local b = make("TextButton", {
		Name = name,
		Text = text,
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.2,
		TextColor3 = WHITE,
		FontFace = UiKit.BIG,
		TextSize = if size >= 90 then 26 else 16,
		TextWrapped = true,
		Visible = false,
		Active = true,
		ZIndex = 3,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
	make("UIStroke", { Name = "Ring", Color = UiKit.LINE, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	return b
end

-- One simple shape of a move picture; x and y are the middle, inside a 32 x 32 box.
local function shape(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, radius: number, rotation: number?): Frame
	local f = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Rotation = rotation or 0,
		ZIndex = 3,
	}, parent)
	if radius > 0 then
		make("UICorner", { CornerRadius = UDim.new(0, radius) }, f)
	end
	return f
end

local function drawIcon(box: Frame, kind: string)
	if kind == "Strike" then -- a burst: two squares make a star
		shape(box, 16, 16, 20, 20, MOON, 2)
		shape(box, 16, 16, 20, 20, MOON, 2, 45)
		shape(box, 16, 16, 9, 9, ENEMY, 5)
	elseif kind == "Dodge" then -- two arrow heads
		for i = 0, 1 do
			shape(box, 10 + i * 11, 11, 14, 5, MOON, 2, 45)
			shape(box, 10 + i * 11, 20, 14, 5, MOON, 2, -45)
		end
	elseif kind == "Block" then -- a shield
		shape(box, 16, 10, 24, 14, MOON, 3)
		shape(box, 16, 17, 17, 17, MOON, 3, 45)
		shape(box, 16, 15, 4, 16, BLOCKING, 2)
		shape(box, 16, 13, 14, 4, BLOCKING, 2)
	end
end

local function makeChip(name: string, caption: string, order: number): Chip
	-- the holder keeps its place in the row while the slot inside pops
	local holder = make("Frame", { Name = name, LayoutOrder = order, Size = UDim2.fromOffset(SLOT, SLOT), BackgroundTransparency = 1, ZIndex = 2 }, chipRow)
	local frame = make("Frame", {
		Name = "Slot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = SLOT_COLOR,
		BackgroundTransparency = 0.1,
		ZIndex = 2,
	}, holder)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, frame)
	local scale = make("UIScale", { Scale = 1 }, frame)
	local stroke = make("UIStroke", { Color = UiKit.LINE, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
	local box = make("Frame", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(32, 32), BackgroundTransparency = 1, ZIndex = 3 }, frame)
	make("UIScale", { Scale = 0.8 }, box)
	drawIcon(box, name)
	UiKit.Text(frame, caption, 12, { Name = "Caption", Position = UDim2.new(0, -6, 1, 2), Size = UDim2.new(1, 12, 0, 14), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = UiKit.SOFT, ZIndex = 4 })
	-- the dark part: hangs from the top and shrinks as the move gets ready
	local cover = make("Frame", {
		Name = "Cover",
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = Color3.fromRGB(6, 4, 18),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 5,
	}, frame)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, cover)
	local secs = UiKit.Text(frame, "", 18, { Name = "Seconds", Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 6 }, true)
	-- the key stays readable while the slot is dark
	local key = UiKit.Text(frame, "", 12, { Name = "Key", Position = UDim2.fromOffset(5, 1), Size = UDim2.fromOffset(40, 15), ZIndex = 7 })
	return { frame = frame, holder = holder, scale = scale, stroke = stroke, key = key, cover = cover, secs = secs, total = 0, last = 0 }
end

local function buildOwnBars(screen: ScreenGui)
	container = make("Frame", { Name = "Bars", AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, screen)
	containerScale = make("UIScale", { Scale = 1 }, container)
	barBox = make("Frame", { Name = "Box", BackgroundTransparency = 1, ZIndex = 2 }, container)
	healthBar = makeBar(barBox, "Health", UDim2.new(), UDim2.new(1, 0, 0, 22), 8, HEALTHY)
	healthText = label(healthBar.back, "Text", Enum.Font.GothamBlack, 18, WHITE, { Size = UDim2.fromScale(1, 1), ZIndex = 4 })
	outline(healthText, 2)
	chipRow = make("Frame", { Name = "Chips", Size = UDim2.fromOffset(ROW_WIDTH, SLOT), BackgroundTransparency = 1, ZIndex = 2 }, container)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, SLOT_GAP),
	}, chipRow)
	chips.Strike = makeChip("Strike", "Hit", 1)
	chips.Dodge = makeChip("Dodge", "Dash", 2)
	chips.Block = makeChip("Block", "Block", 3)
	strikeSweep = makeSweep(chips.Strike.frame, UDim.new(0, 10))

end

local function buildTarget(screen: ScreenGui)
	targetBox = make("Frame", { Name = "Target", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -160), Size = UDim2.fromOffset(380, 46), BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, screen)
	targetScale = make("UIScale", { Scale = 1 }, targetBox)
	targetMark = make("Frame", { Name = "Mark", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = MOON, Rotation = 45, BorderSizePixel = 0, ZIndex = 2 }, targetBox)
	targetName = label(targetBox, "Who", Enum.Font.GothamBlack, 18, WHITE, {
		Position = UDim2.fromOffset(18, 0),
		Size = UDim2.new(0.6, -18, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	outline(targetName, 2)
	targetPet = label(targetBox, "Pet", Enum.Font.GothamBold, 15, MOON, {
		Position = UDim2.fromScale(0.6, 0),
		Size = UDim2.new(0.4, 0, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	outline(targetPet, 2)
	targetBar = makeBar(targetBox, "Health", UDim2.fromOffset(0, 24), UDim2.new(1, 0, 0, 20), 7, ENEMY)
	targetHealth = label(targetBar.back, "Text", Enum.Font.GothamBlack, 15, WHITE, { Size = UDim2.fromScale(1, 1), ZIndex = 4 })
	outline(targetHealth, 2)
end

local function buildCombo(screen: ScreenGui)
	comboBox = make("Frame", { Name = "Combo", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(170, 118), BackgroundTransparency = 1, Visible = false, ZIndex = 3 }, screen)
	comboScale = make("UIScale", { Scale = 1 }, comboBox)
	comboNumber = label(comboBox, "Number", Enum.Font.GothamBlack, 72, WHITE, { Size = UDim2.new(1, 0, 0, 66) })
	outline(comboNumber, 4)
	comboWord = label(comboBox, "Word", Enum.Font.GothamBlack, 24, MOON, { Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 0, 26), Text = "HITS" })
	outline(comboWord, 3)
	comboDamage = label(comboBox, "Damage", Enum.Font.GothamBold, 17, CHIP, { Position = UDim2.fromOffset(0, 92), Size = UDim2.new(1, 0, 0, 20) })
	outline(comboDamage, 2)

	bloomWord = label(screen, "Bloom", Enum.Font.GothamBlack, 34, GOLD, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(300, 42),
		Rotation = -5,
		Text = "FULL BLOOM!",
		Visible = false,
		ZIndex = 4,
	})
	outline(bloomWord, 4)
	bloomScale = make("UIScale", { Scale = 1 }, bloomWord)
end

local function buildKo(screen: ScreenGui)
	koBox = make("Frame", { Name = "KO", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(600, 160), BackgroundTransparency = 1, Visible = false, ZIndex = 8 }, screen)
	koScale = make("UIScale", { Scale = 1 }, koBox)
	koBig = label(koBox, "Big", Enum.Font.GothamBlack, 110, MOON, { Size = UDim2.new(1, 0, 0, 110) })
	outline(koBig, 6)
	koSmall = label(koBox, "Small", Enum.Font.GothamBold, 24, WHITE, { Position = UDim2.fromOffset(0, 112), Size = UDim2.new(1, 0, 0, 30) })
	outline(koSmall, 3)
end

local function buildHint(screen: ScreenGui)
	-- the fighters are in the middle and stay free: at the top, on a phone above the buttons
	hint = make("Frame", {
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(0, 44),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = INDIGO,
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
	hintKey = label(hint, "Key", Enum.Font.GothamBlack, 18, INDIGO, {
		LayoutOrder = 1,
		Size = UDim2.fromOffset(0, 30),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 0,
		BackgroundColor3 = MOON,
		ZIndex = 6,
	})
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, hintKey)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, hintKey)
	hintText = label(hint, "Words", Enum.Font.GothamBold, 22, WHITE, { LayoutOrder = 2, Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 6 })
end

-- Red light from the four sides when a hit hurts you; the middle stays clear.
local function buildEdges(parent: Instance)
	local screen = make("ScreenGui", { Name = "CombatEdges", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 5 }, nil) -- (None: right to the edge of a phone with a notch)
	flashFrame = make("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1 }, screen)
	for _, e in ipairs({
		{ 0, 0, UDim2.fromScale(0.16, 1), 0 },
		{ 1, 0, UDim2.fromScale(0.16, 1), 180 },
		{ 0, 0, UDim2.fromScale(1, 0.18), 90 },
		{ 0, 1, UDim2.fromScale(1, 0.18), 270 },
	} :: { any }) do
		local f = make("Frame", {
			AnchorPoint = Vector2.new(e[1], e[2]),
			Position = UDim2.fromScale(e[1], e[2]),
			Size = e[3],
			BackgroundColor3 = HURT,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		}, screen)
		make("UIGradient", { Rotation = e[4], Transparency = NumberSequence.new(0, 1) }, f)
		table.insert(edges, f)
	end
	screen.Parent = parent
end

local function build()
	local playerGui = player:WaitForChild("PlayerGui")
	local screen: ScreenGui = make("ScreenGui", { Name = "CombatHUD", ResetOnSpawn = false, DisplayOrder = 6, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	gui = screen

	buildOwnBars(screen)
	buildTarget(screen)
	buildCombo(screen)
	buildKo(screen)
	buildHint(screen)
	buildEdges(playerGui)

	local strike = roundButton(screen, "Strike", "HIT", BIG, HIT)
	strikeIcon = Icons.Make(strike, "fist", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(38, 38), Visible = false, ZIndex = 4 })
	local block = roundButton(screen, "Block", "BLOCK", SMALL, BLOCKING)
	touchSweep = makeSweep(strike, UDim.new(1, 0))

	local breakout: TextButton = make("TextButton", {
		Name = "Breakout",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(240, 64),
		BackgroundColor3 = SPIRIT,
		TextColor3 = WHITE,
		FontFace = UiKit.BIG,
		TextSize = 24,
		Text = "ROLL UP!",
		Visible = false,
		Active = true,
		ZIndex = 9,
	}, screen)
	make("UICorner", { CornerRadius = UDim.new(0, 16) }, breakout)
	make("UIStroke", { Name = "Ring", Color = MOON, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, breakout)
	buttons = { strike = strike, block = block, attacks = AttackBar.Init(screen), breakout = breakout }

	for i = 1, 3 do
		local frame = make("Frame", {
			Name = "Warn" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(40, 40),
			BackgroundColor3 = HURT,
			Visible = false,
			ZIndex = 7,
		}, screen)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, frame)
		make("UIStroke", { Color = WHITE, Thickness = 2 }, frame)
		label(frame, "Mark", Enum.Font.GothamBlack, 26, WHITE, { Size = UDim2.fromScale(1, 1), Text = "!", ZIndex = 7 })
		local arrow = label(frame, "Arrow", Enum.Font.GothamBlack, 24, HURT, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(28, 28), Text = "▲", ZIndex = 7 })
		outline(arrow, 2)
		table.insert(warns, { frame = frame, arrow = arrow, stamp = 0 })
	end

	screen.Parent = playerGui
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

local function placeContainer(home: UDim2)
	if containerHome ~= home then
		containerHome = home
		container.Position = home
	end
end

local function layoutTouch()
	local screen = gui
	if not screen then
		return
	end
	local jx, jy, jw, jh = jumpRect(screen)
	local right = jx + jw
	local blockY = jy - GAP - SMALL
	local strikeX = right - BIG
	local strikeY = blockY - GAP - BIG
	buttons.block.Position = UDim2.fromOffset(right - SMALL, blockY)
	buttons.strike.Position = if calmStrike then UDim2.fromOffset(right - CALM, jy - GAP - CALM) else UDim2.fromOffset(strikeX, strikeY)
	-- the pet's attacks: 1 2 over 3 4, left of HIT
	local size, apart = AttackBar.TOUCH, 10
	local x2 = strikeX - GAP - size / 2
	local x1 = x2 - apart - size
	local y1 = jy + jh - SMALL - 12 - size - apart - size / 2 -- close above Dash, under the enemy's bar
	local y2 = y1 + size + apart
	AttackBar.Place(true, 1, { Vector2.new(x1, y1), Vector2.new(x2, y1), Vector2.new(x1, y2), Vector2.new(x2, y2) })
	-- the combo number stands on the left, above the thumbstick: the middle belongs to the fighters
	comboBox.Position = UDim2.fromScale(0.14, 0.3)
	bloomWord.Position = UDim2.new(0.14, 40, 0.3, 66)
	-- bars: bottom centre, but never under the Dodge button (its left edge is one button and a
	-- gap left of the jump button) nor the shake switch beside them
	local dodgeLeft = jx - GAP - SMALL
	local width = math.clamp(dodgeLeft - GAP - 52 - 12, 120, 220)
	container.Size = UDim2.fromOffset(width, 24)
	local middle = math.min(screen.AbsoluteSize.X / 2, dodgeLeft - GAP - 52 - width / 2)
	placeContainer(UDim2.new(0, math.floor(middle), 1, -10))
end

function Hud.Layout()
	local screen = gui
	if not screen then
		return
	end
	local kind = options.preferredInput()
	lastKind = kind
	local touch = kind == "Touch"
	local keys = KEYS[kind] or KEYS.KeyboardAndMouse
	local height = screen.AbsoluteSize.Y
	local scale = if touch then 1 elseif height > 1300 then 1.25 elseif height > 0 and height < 560 then 0.8 else 1
	containerScale.Scale = scale
	targetScale.Scale = scale
	barBox.Size = UDim2.new(1, 0, 0, 22)
	chipRow.Visible = not touch
	targetBox.Size = UDim2.fromOffset(if touch then 250 else 380, 46)
	comboNumber.TextSize = if touch then 52 else 72
	bloomWord.TextSize = if touch then 24 else 34
	hintText.TextSize = if touch then 18 else 22
	if touch then
		hint.AnchorPoint = Vector2.new(0.5, 1)
		hint.Position = UDim2.new(0.5, 0, 1, -66)
		buttons.breakout.Position = UDim2.fromScale(0.5, 0.5)
		setText(buttons.breakout, "ROLL UP!")
		layoutTouch()
	else
		local foot = AttackBar.FOOT
		if withPet then
			container.Size = UDim2.fromOffset(AttackBar.WIDTH, 22 + 10 + AttackBar.SLOT + foot)
			chipRow.Position = UDim2.new(0, -ROW_WIDTH - 16, 1, -foot - (AttackBar.SLOT + SLOT) / 2)
		else
			container.Size = UDim2.fromOffset(AttackBar.WIDTH, 22 + 8 + SLOT + foot)
			chipRow.Position = UDim2.new(0.5, -ROW_WIDTH / 2, 1, -foot - SLOT)
		end
		AttackBar.Place(false, scale)
		placeContainer(UDim2.new(0.5, 0, 1, -8))
		comboBox.Position = UDim2.fromScale(0.76, 0.4)
		bloomWord.Position = UDim2.new(0.76, 0, 0.4, 88)
		hint.AnchorPoint = Vector2.new(0.5, 0)
		hint.Position = UDim2.new(0.5, 0, 0, 66) -- under the enemy's bar: never over the fighters
		buttons.breakout.Position = UDim2.fromScale(0.5, 0.6)
		setText(buttons.breakout, "[ " .. keys.Breakout .. " ]  ROLL UP!")
		for action, chip in pairs(chips) do
			setText(chip.key, keys[action] or "")
		end
	end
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
	elseif action == "Ultimate" then
		return buttons.attacks[4]
	elseif action == "Attack1" then
		return buttons.attacks[1]
	end
	return nil
end

local function pulse(button: GuiObject?)
	local stroke = button and button:FindFirstChild("Ring")
	if stroke and stroke:IsA("UIStroke") then
		stroke.Thickness = 1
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

-- A first-time lesson: "combo" | "block" | "slam" | "breakout" | "petAttack" | "moonbond" | "endStand" |
-- "endJump" | "endAir" | "bloom". Once per session. The last four also come by themselves in
-- the test yard.
function Hud.Lesson(id: string, urgent: boolean?)
	local lesson = LESSONS[id]
	if not gui or not lesson or lessonSeen[id] or player:GetAttribute("LessonSeen_" .. id) == true then
		return
	end
	if player:GetAttribute("InTutorial") then
		return -- the tutorial's own line says what to press: one instruction at a time
	end
	lessonSeen[id] = true
	player:SetAttribute("LessonSeen_" .. id, true) -- FirstFiveMinutes has it saved: never again
	if os.clock() < hintBusyUntil and not urgent then
		table.insert(lessonQueue, id)
		return
	end
	showHint(lesson.text, lesson.action, LESSON_SECONDS)
end

-- A short line such as "Hands full! Run home!". Never covers a lesson.
function Hud.Note(text: string)
	if not gui or os.clock() < hintBusyUntil or player:GetAttribute("InTutorial") then
		return
	end
	showHint(text, nil, 1.6)
end

-- A combo just ended: in the yard that is the quiet moment for the next lesson.
local function nextYardLesson()
	if os.clock() < hintBusyUntil or #lessonQueue > 0 or not FightScreen.InYard() then
		return
	end
	for _, id in ipairs(YARD_LESSONS) do
		if not lessonSeen[id] and player:GetAttribute("LessonSeen_" .. id) ~= true then
			Hud.Lesson(id)
			return
		end
	end
end

----------------------------------------------------------------------------------------------
-- Warnings and flashes
----------------------------------------------------------------------------------------------
-- An attack is coming from somewhere the camera does not show: a red "!" with an arrow on that side.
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
	-- low on the screen, but never on your own health bar
	local lowest = math.max(size.Y / 2, container.AbsolutePosition.Y - screen.AbsolutePosition.Y - 46)
	slot.frame.Position = UDim2.fromOffset(size.X / 2 + dir.X * radius, math.min(size.Y / 2 + dir.Y * radius, lowest))
	slot.arrow.Position = UDim2.new(0.5, dir.X * 34, 0.5, dir.Y * 34)
	slot.arrow.Rotation = math.deg(math.atan2(dir.X, -dir.Y))
	slot.frame.Visible = true
	task.delay(math.clamp(seconds, 0.2, 2) + 0.3, function()
		if slot.stamp == stamp then
			slot.frame.Visible = false
		end
	end)
end

-- The shake switch shows the saved setting (Stage 24A).
function Hud.SetShake(on: boolean)
	shakeOn = on
end

function Hud.Flash(color: Color3, strength: number)
	if not gui then
		return
	end
	if ClientSettings.Get("reduceFlashing") then
		strength *= 0.3 -- "Fewer flashes": a soft tint, never a white-out
	end
	flashFrame.BackgroundColor3 = color
	flashFrame.BackgroundTransparency = 1 - math.clamp(strength, 0, 0.6)
	tween(flashFrame, 0.3, { BackgroundTransparency = 1 })
end

-- My own health went down: red edges, and the bar jolts (not with shaking switched off).
local function hurt(share: number)
	local strength = math.clamp(0.35 + share * 2.5, 0.35, 0.85)
	for _, edge in ipairs(edges) do
		edge.BackgroundTransparency = 1 - strength
		tween(edge, 0.5, { BackgroundTransparency = 1 })
	end
	if shakeOn then
		barBox.Position = UDim2.fromOffset(if math.random() < 0.5 then -9 else 9, 4)
		tween(barBox, 0.4, { Position = UDim2.new() }, Enum.EasingStyle.Elastic)
	end
end

----------------------------------------------------------------------------------------------
-- Short moments: Full Bloom and K.O.
----------------------------------------------------------------------------------------------
-- The gold cue while a press would be a Full Bloom. Render calls this from view.bloomOpen;
-- CombatClient may also call it itself, the window is only 0.2 s long.
function Hud.BloomCue(open: boolean)
	if not gui or open == bloomCue then
		return
	end
	bloomCue = open
	local ring = buttons.strike:FindFirstChild("Ring")
	if ring and ring:IsA("UIStroke") then
		ring.Color = if open then GOLD else RIM
	end
	local stroke = chips.Strike.stroke
	stroke.Color = if open then GOLD else RIM
	if open then
		playSweep(if lastKind == "Touch" then touchSweep else strikeSweep)
	end
end

-- My Full Bloom landed: the number turns gold and the words punch in beside it.
function Hud.BloomHit()
	if not gui then
		return
	end
	goldUntil = os.clock() + 1
	comboNumber.TextColor3 = GOLD
	bloomStamp += 1
	local stamp = bloomStamp
	bloomWord.Visible = true
	pop(bloomScale, 1.8, 0.2)
	task.delay(1, function()
		if bloomStamp == stamp then
			bloomWord.Visible = false
			comboNumber.TextColor3 = WHITE
		end
	end)
end

-- The end of a fight. won: `name` is down, a big "K.O.!" for 1.2 s. Lost: "Knocked out" and the
-- seconds until you stand up (`name`: who did it).
function Hud.KO(won: boolean, name: string)
	if not gui then
		return
	end
	koStamp += 1
	local stamp = koStamp
	local touch = lastKind == "Touch"
	koBig.TextSize = if won then (if touch then 80 else 110) else (if touch then 38 else 54)
	koBig.TextColor3 = if won then MOON else HURT
	setText(koBig, if won then "K.O.!" else "Knocked out")
	setText(koSmall, if won and name ~= "" then name .. " is down!" else "")
	koBox.Visible = true
	pop(koScale, if won then 2.2 else 1.3, 0.2)
	if won then
		task.delay(1.2, function()
			if koStamp == stamp then
				koBox.Visible = false
			end
		end)
		return
	end
	local began = os.clock()
	local seconds = if type(C.loseDownSeconds) == "number" then C.loseDownSeconds else 3
	local by = if name ~= "" then "by " .. name .. "   ·   " else ""
	task.spawn(function()
		while koStamp == stamp do
			local gone = os.clock() - began
			if gone >= seconds or (gone > 0.8 and player:GetAttribute("Downed") ~= true) then
				koBox.Visible = false -- on your feet again
				return
			end
			-- in an Arena match you stay down until the next round: no countdown then
			setText(koSmall, if player:GetAttribute("DuelTeam") ~= nil then "" else by .. string.format("up in %d", math.ceil(seconds - gone)))
			task.wait(0.1)
		end
	end)
end

----------------------------------------------------------------------------------------------
-- Drawing the current state (the caller runs this about 10 times a second while shown)
----------------------------------------------------------------------------------------------
local function waitText(wait: number): string
	return if wait >= 10 then string.format("%d", math.ceil(wait)) else string.format("%.1f", wait)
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
		setText(chip.secs, waitText(wait))
	elseif chip.total > 0 then
		chip.total, chip.last = 0, 0
		chip.cover.Visible = false
		chip.secs.Visible = false
		pop(chip.scale, 1.18) -- ready again
	end
end

-- Starts or stops an endless pulse. Returns the tween to keep.
local function setPulse(current: Tween?, on: boolean, object: Instance, rest: { [string]: any }, goal: { [string]: any }): Tween?
	if on == (current ~= nil) then
		return current
	end
	if current then
		current:Cancel()
	end
	for k, v in pairs(rest) do
		(object :: any)[k] = v
	end
	if not on then
		return nil
	end
	local t = TweenService:Create(object, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), goal)
	t:Play()
	return t
end

local function setLow(on: boolean)
	if on ~= (lowPulse ~= nil) then
		healthBar.stroke.Color = if on then HURT else RIM
		lowPulse = setPulse(lowPulse, on, healthBar.stroke, { Thickness = if on then 3 else 1, Transparency = 0 }, { Transparency = 0.8, Thickness = 6 })
	end
end

local function renderHealth(v: View, fresh: boolean)
	local maxHealth = math.max(1, v.maxHealth)
	local fraction = math.clamp(v.health / maxHealth, 0, 1)
	if not fresh and v.health < lastHealth - 0.5 then
		hurt((lastHealth - v.health) / maxHealth)
	end
	lastHealth = v.health
	setBar(healthBar, fraction, fresh)
	healthBar.fill.BackgroundColor3 = if fraction > 0.5 then HEALTHY elseif fraction > LOW_HEALTH then WARNED else HURT
	setText(healthText, string.format("%d", math.max(0, math.ceil(v.health))))
	setLow(fraction <= LOW_HEALTH and fraction > 0)
end

local function hideTarget(instant: boolean?)
	if targetOut then
		return
	end
	targetOut = true
	targetKey = nil
	targetStamp += 1
	local stamp = targetStamp
	if instant then
		targetBox.Visible = false
		return
	end
	tween(targetBox, 0.2, { Position = UDim2.new(0.5, 0, 0, -160) })
	task.delay(0.22, function()
		if targetStamp == stamp then
			targetBox.Visible = false
		end
	end)
end

local function renderTarget(t: Target?)
	if not t then
		hideTarget()
		return
	end
	local key: any = t.model or t.name
	local fresh = targetOut or key ~= targetKey
	targetKey = key
	if targetOut then
		targetOut = false
		targetStamp += 1
		targetBox.Visible = true
		targetBox.Position = UDim2.new(0.5, 0, 0, -160)
		tween(targetBox, 0.2, { Position = UDim2.new(0.5, 0, 0, 6) })
	end
	local petName, color = petOf(t.pet)
	setText(targetName, t.name)
	setText(targetPet, petName)
	targetPet.TextColor3 = color
	targetMark.BackgroundColor3 = color
	setBar(targetBar, math.clamp(t.health / math.max(1, t.maxHealth), 0, 1), fresh)
	setText(targetHealth, string.format("%d", math.max(0, math.ceil(t.health))))
end

local function hideCombo(instant: boolean?)
	local peak = comboHits
	comboHits, comboAt = 0, nil
	if comboShown then
		comboShown = false
		comboStamp += 1
		local stamp = comboStamp
		if instant then
			comboBox.Visible = false
		else
			tween(comboScale, 0.12, { Scale = 0 })
			task.delay(0.13, function()
				if comboStamp == stamp then
					comboBox.Visible = false
				end
			end)
		end
	end
	if peak >= 3 and not instant then
		nextYardLesson()
	end
end

local function renderCombo(combo: Combo?)
	local now = os.clock()
	if not combo or combo.hits < 1 then
		if comboHits > 0 then
			hideCombo()
		end
		return
	end
	local hits = combo.hits
	if hits ~= comboHits or combo.at ~= comboAt then
		if comboHits > 0 and hits < comboHits then
			hideCombo() -- a new chain began
		end
		comboHits, comboAt, comboSeenAt = hits, combo.at, now
		if hits >= 2 then
			comboShown = true
			comboStamp += 1
			comboBox.Visible = true
			setText(comboNumber, tostring(hits))
			setText(comboDamage, string.format("%d damage", math.floor(combo.damage + 0.5)))
			comboNumber.TextColor3 = if now < goldUntil then GOLD else WHITE
			-- every hit: bigger, and leaning to the other side
			local size = 1 + math.min(hits, 12) * 0.03
			local lean = 2 + math.min(hits, 10) * 0.6
			comboBox.Rotation = if hits % 2 == 0 then -lean else lean
			comboScale.Scale = size * 1.5
			tween(comboScale, 0.18, { Scale = size }, Enum.EasingStyle.Back)
		end
	elseif comboShown and now - comboSeenAt > COMBO_SECONDS then
		-- the same old chain is still reported: take it off, but remember it
		local oldHits, oldAt = comboHits, comboAt
		hideCombo()
		comboHits, comboAt = oldHits, oldAt
	end
end

-- The fight is over: stop everything that moves by itself.
local function putAway()
	setLow(false)
	hideTarget()
	hideCombo(true)
	Hud.BloomCue(false)
end

function Hud.Render(v: View)
	if not gui then
		return
	end
	local nothing = not v.show and not v.strike and not v.downed and not v.attacks and not AttackBar.Always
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

	local keys = KEYS[kind] or KEYS.KeyboardAndMouse
	AttackBar.Render({
		show = v.attacks,
		pet = v.petId,
		keys = { keys.Attack1, keys.Attack2, keys.Attack3, keys.Ultimate },
		waits = v.attackWaits,
		charge = v.bond,
		ready = v.ultimateReady,
		blocked = v.carrying,
	})
	local pet = C.pets[v.petId] ~= nil
	if pet ~= withPet then
		withPet = pet
		Hud.Layout()
	end
	container.Visible = v.show
	buttons.strike.Visible = touch and v.strike
	buttons.block.Visible = touch and v.show
	buttons.breakout.Visible = v.downed and v.breakoutReady

	-- outside a fight HIT is a small dark fist above Jump: the farm is calm
	local calm = touch and not v.show and not v.thiefNear and not v.attacks
	if calm ~= calmStrike then
		calmStrike = calm
		local size = if calm then CALM else BIG
		buttons.strike.Size = UDim2.fromOffset(size, size)
		buttons.strike.BackgroundColor3 = if calm then UiKit.INK else HIT
		strikeIcon.Visible = calm
		if touch then
			layoutTouch()
		end
	end
	if calm then
		setText(buttons.strike, "")
		buttons.strike.BackgroundTransparency = if v.carrying then 0.7 else 0.35
	elseif touch and v.strike then
		setText(buttons.strike, if v.thiefNear and not v.show then "HIT\nthe thief!" else "HIT")
		buttons.strike.TextSize = if v.thiefNear and not v.show then 17 else 26
		buttons.strike.BackgroundTransparency = if v.carrying then 0.7 else 0.2
	end
	if not v.show then
		if wasShown then
			wasShown = false
			putAway()
		end
		return
	end
	local fresh = not wasShown
	if fresh then
		wasShown = true
		container.Position = containerHome + UDim2.fromOffset(0, 180)
		tween(container, 0.2, { Position = containerHome })
	end

	renderHealth(v, fresh)
	renderTarget(v.target)
	renderCombo(v.combo)
	Hud.BloomCue(v.bloomOpen == true)

	if touch then
		local ring = buttons.block:FindFirstChild("Ring")
		if ring and ring:IsA("UIStroke") then
			ring.Thickness = if v.blocking then 4 else 1
		end
		buttons.block.BackgroundTransparency = if v.blocking then 0 else 0.2
	else
		setChip(chips.Dodge, v.dodgeWait)
		chips.Block.frame.BackgroundColor3 = if v.blocking then BLOCKING else SLOT_COLOR
	end
end

-- That attack (1 to 4) cannot be used now.
function Hud.Nudge(slot: number)
	AttackBar.Nudge(slot)
end

function Hud.Init(o: Options): Buttons
	options = o
	shakeOn = o.shakeOn
	if not gui then
		build()
		local screen = gui :: any
		screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(Hud.Layout)
	end
	Hud.Layout()
	return buttons
end

return Hud
