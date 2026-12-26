--!strict
-- Stage 13 combat input, through Roblox's Input Action System (COMBAT_DESIGN.md section 7).
-- This is the ONE strike input of the game (it took over Panels' Stage 9D "hit the thief").
-- The player only ASKS: every press goes to the server as Combat(action, aim) and the server
-- decides what happens (combat contract). Nothing valuable is decided here.
--
--   Action     Keyboard + mouse   Controller   Phone
--   Strike     Left click         RT           big HIT button     (hold = keep hitting)
--              (the click is off while a phone screen is the preferred input)
--   Block      F (hold)           LB (hold)    BLOCK button (hold)
--   Attack 1   1                  RB           round button 1     (the pet that is with you)
--   Attack 2   2                  Y            round button 2
--   Attack 3   3                  X            round button 3
--   Ultimate   4                  D-pad up     round button 4     (when its ring is full)
--   Breakout   Q                  B            ROLL UP! button    (only while knocked down)
--
-- The ending of a combo (D-100) is chosen with the last press (Config.Combat.comboLength):
--   standing             finisher: both palms push a ball of air that stuns them (D-104)
--   Jump HELD            uppercut: they go up (sent as "strikeUp"), also when you have left the ground
--   in the air, Jump let go   downslam: into the ground
-- A last press inside the Full Bloom window is a Full Bloom. A held button repeats faster than
-- that window, so it never blooms by itself: let go after the hit before and press on the glint.
--
-- No clashes:
--   * Three input contexts. "Strike" is on everywhere (D-104): with nobody there it is a punch in
--     the air. In the hub it hits nobody. Menus, buttons and cards keep their clicks. "Fight" (Block and the pet's attacks) is on only where a fight
--     can happen, so in the hub F and 1 to 4 do nothing. 5 to 9 are the seeds (SeedBar). "Downed" (Breakout) is on
--     only while the player's Downed attribute is true.
--   * Q and controller B belong to the movement Dodge (MovementInput, context priority 500,
--     Sink). The Downed context has priority 600 and Sink, so while knocked down the same
--     press is a Breakout and never also a Dodge. At all other times this file ignores Q and B.
--   * If a ProximityPrompt that uses the controller's X or Y is on screen, the prompt wins.
--   * Space, Ctrl, C, Shift, the right stick and the menu keys (I P T B H L V) are never bound here.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local StarterPlayer = game:GetService("StarterPlayer")
local UserInputService = game:GetService("UserInputService")

local Lunge = require(script.Parent:WaitForChild("FxLunge")) :: any

local player = Players.LocalPlayer

local Input = {}

export type Options = {
	combat: RemoteEvent?, -- Combat(action, aim)
	legacyStrike: RemoteEvent?, -- the old Strike() remote, used only if Combat is missing
	-- The server's own times, so the first picture of a move is the right one:
	windup: (move: string, comboStep: number, bloom: boolean) -> number, -- seconds until it lands
	recovery: (move: string, missed: boolean) -> number, -- seconds before the next one after that
	buffer: number, -- a press this early still counts (the server remembers it)
	followThrough: () -> number, -- after a combo hit lands: seconds before the next one starts
	bloomFrom: number, -- Full Bloom: the last press this long after the hit before it started ...
	bloomTo: number, -- ... up to this
	lungeStuds: number, -- a strike carries you at most this far ...
	lungeStop: number, -- ... and never closer than this
	mayStep: () -> boolean, -- the small step of a punch at nobody: only where fighting goes on
	whiff: number, -- a hit at nobody before the last: this little wait, and the combo goes on
	reach: () -> number,
	risen: () -> BasePart?, -- somebody my uppercut sent up, who may be hit once more (Meteor)
	comboLength: number, -- hits in the combo; the last one is the ending
	comboReset: number, -- a longer pause starts the combo again at the first hit
	aimDegrees: number, -- aim help cone for phones and controllers
	buttons: { strike: GuiButton, block: GuiButton, attacks: { GuiButton }, breakout: GuiButton },
	preferredInput: () -> string,
	targets: () -> { BasePart }, -- who could be hit right now (for the gentle aim help)
	carrying: () -> boolean,
	downed: () -> boolean,
	attackReady: (slot: number) -> (boolean, boolean), -- a pet is with you; this attack (4: the ultimate) is ready
	notReady: (slot: number) -> (),
	breakoutReady: () -> boolean,
	-- show the wind-up at once; `seconds` until it lands
	onStrike: (move: string, comboStep: number, seconds: number, aim: Vector3?, bloom: boolean) -> (),
	onDrop: () -> (), -- the punch of a dash was called off
	onBlock: (on: boolean) -> (),
	note: (text: string) -> (),
}

local PRIORITY = 400 -- above Roblox's own character (150) and camera (100) controls
local DOWNED_PRIORITY = 600 -- above the movement context (500): Q / B is Breakout while down
local MIN_TAP_GAP = 0.12 -- fastest useful tapping; the server buffers a press that is a little early
local QUEUE_SECONDS = 0.7 -- the server forgets a buffered press that is older than this
local AIR_STUDS = 1.5 -- feet higher than this above the ground: in the air (same as the server)
local SMALL_STEP = 1.5 -- studs forward when nobody is in front
local SYNC_WAIT = 0.35 -- after my own punch the server's combo step is still the old one for a moment
-- Gentle aim help (COMBAT_DESIGN 7): phones and controllers turn toward a target within
-- 10 studs and 35 degrees; keyboard + mouse gets less. A strike looks further, as far as the
-- lunge can carry it (reach + lungeStuds), inside the same angles.
local AIM = {
	assisted = { range = 10, degrees = 35, turn = 1 },
	pc = { range = 10, degrees = 18, turn = 0.5 },
	lesson = { range = 16, degrees = 180, turn = 1 }, -- the tutorial's fight: every attack turns to Rusty, he runs circles round a beginner
}

local DASH_DEGREES = 32 -- a dash forward goes to somebody this close to its way

local options: Options
local built = false
local strikeContext: InputContext
local fightContext: InputContext
local downedContext: InputContext
local strikeAction: InputAction
local mouseAction: InputAction
local scripted: { [string]: InputBinding } = {}
local strikeButtons: { [Instance]: boolean } = {}
local shownPrompts: { [ProximityPrompt]: boolean } = {}

local held = false
local holdToken = 0
local blocking = false
local lastStrike = -math.huge
local lastAttack: { number } = { -math.huge, -math.huge, -math.huge, -math.huge }
local lastBreakout = -math.huge
local comboStep = 0
local comboAt = -math.huge -- when the last hit of the combo lands
local landsAt = -math.huge -- when my latest attack lands
local freeAt = -math.huge -- when the next one can start
local lastMove = "strike"
local thirdStart: number? = nil -- when the hit before the last started, while the last would be the very next press
-- A press that came early: its move starts when the follow-through of the one before is over.
type Plan = { up: boolean, bloom: boolean }
local plan: Plan? = nil
local jumpAction: InputAction? = nil

----------------------------------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------------------------------
local function myCharacter(): (Model?, BasePart?, Humanoid?)
	local model = player.Character
	if not model then
		return nil, nil, nil
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and hum and hum.Health > 0 then
		return model, root, hum
	end
	return nil, nil, nil
end

local function busyWithUi(): boolean
	return UserInputService:GetFocusedTextBox() ~= nil or GuiService.SelectedObject ~= nil or GuiService.MenuIsOpen
end

-- A mouse click on a button or a panel is not a punch (the HIT buttons themselves are fine).
local function pointerOnUi(): boolean
	if options.preferredInput() ~= "KeyboardAndMouse" then
		return false
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return false
	end
	local onUi = false
	pcall(function()
		local inset = GuiService:GetGuiInset()
		local at = UserInputService:GetMouseLocation() - inset
		for _, object in ipairs(playerGui:GetGuiObjectsAtPosition(at.X, at.Y)) do
			if strikeButtons[object] then
				onUi = false
				return
			end
			if object:IsA("GuiButton") or object:IsA("TextBox") or object.Active then
				onUi = true
				return
			end
		end
	end)
	return onUi
end

local function send(action: string, aim: Vector3?): boolean
	local combat = options.combat
	if combat then
		combat:FireServer(action, aim)
		return true
	end
	local legacy = options.legacyStrike
	if action == "strike" and legacy then
		legacy:FireServer()
		return true
	end
	return false
end

local function flatUnit(v: Vector3): Vector3?
	local f = Vector3.new(v.X, 0, v.Z)
	if f.Magnitude < 0.05 then
		return nil
	end
	return f.Unit
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.RespectCanCollide = true

-- The same test as the server's: more than AIR_STUDS of air under the feet.
local function airborne(model: Model, root: BasePart, hum: Humanoid): boolean
	groundParams.FilterDescendantsInstances = { model }
	local standing = root.Size.Y / 2 + hum.HipHeight
	return workspace:Raycast(root.Position, Vector3.new(0, -(standing + AIR_STUDS), 0), groundParams) == nil
end

-- Roblox's own jump action knows Space, controller A and the phone's jump button.
local function findJumpAction(): InputAction?
	local found = jumpAction
	if found and found.Parent then
		return found
	end
	for _, holder in ipairs({ player:FindFirstChild("PlayerScripts") :: any, StarterPlayer:FindFirstChild("StarterPlayerScripts") :: any, StarterPlayer :: any }) do
		local module = holder and holder:FindFirstChild("PlayerModule")
		local contexts = module and module:FindFirstChild("InputContexts")
		local character = contexts and contexts:FindFirstChild("CharacterContext")
		local jump = character and character:FindFirstChild("JumpAction")
		if jump and jump:IsA("InputAction") then
			jumpAction = jump
			return jump
		end
	end
	return nil
end

local function jumpHeld(hum: Humanoid): boolean
	local action = findJumpAction()
	if action then
		local ok, down = pcall(function()
			return action:GetState()
		end)
		if ok and down == true then
			return true
		end
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
		return true
	end
	for _, pad in ipairs(UserInputService:GetConnectedGamepads()) do
		if UserInputService:IsGamepadButtonDown(pad, Enum.KeyCode.ButtonA) then
			return true
		end
	end
	-- older player scripts (phones): they keep Humanoid.Jump true while the button is held
	return action == nil and hum.Jump
end

-- With shift lock the camera decides where the body looks.
local function facingLocked(): boolean
	return player:GetAttribute("ShiftLock") == true
end

-- Where the attack goes: where the player steers or faces, gently turned toward a target
-- that is close and nearly in front. Returns a flat unit vector (the server checks it again) and
-- that target, if there is one.
-- `way`: the direction of a dash, instead of where they steer.
local function aimDirection(range: number, way: Vector3?): (Vector3?, BasePart?)
	local model, root, hum = myCharacter()
	if not model or not root or not hum then
		return nil, nil
	end
	local look = flatUnit(root.CFrame.LookVector) or -Vector3.zAxis
	-- (with the Character Controller Library Humanoid.MoveDirection stays zero: its manager knows)
	local manager = model:FindFirstChildOfClass("ControllerManager")
	local steering = if manager then manager.MovingDirection else hum.MoveDirection
	-- walking backward with shift lock still hits forward
	local dir = way or (if facingLocked() then look else flatUnit(steering) or look)
	local pc = options.preferredInput() == "KeyboardAndMouse"
	local lesson = player:GetAttribute("InTutorial") == true
	local help = if lesson then AIM.lesson elseif pc then AIM.pc else AIM.assisted
	local degrees = if way then DASH_DEGREES elseif pc or lesson then help.degrees else options.aimDegrees
	local best: Vector3? = nil
	local bestPart: BasePart? = nil
	local bestScore = math.huge
	for _, part in ipairs(options.targets()) do
		local to = part.Position - root.Position
		local across = Vector3.new(to.X, 0, to.Z)
		local distance = across.Magnitude
		if distance > 0.5 and distance <= math.max(help.range, range) and math.abs(to.Y) <= 8 then
			local unit = across.Unit
			local angle = math.deg(math.acos(math.clamp(dir:Dot(unit), -1, 1)))
			if angle <= degrees then
				local score = angle + distance * 2
				if score < bestScore then
					bestScore = score
					best = unit
					bestPart = part
				end
			end
		end
	end
	if not best then
		return dir, nil
	end
	return flatUnit(dir:Lerp(best, help.turn)) or best, bestPart
end

local function promptUses(keyboard: Enum.KeyCode, gamepad: Enum.KeyCode): boolean
	for prompt in pairs(shownPrompts) do
		if not prompt.Parent or not prompt.Enabled then
			shownPrompts[prompt] = nil
		elseif prompt.KeyboardKeyCode == keyboard or prompt.GamepadKeyCode == gamepad then
			return true
		end
	end
	return false
end

----------------------------------------------------------------------------------------------
-- The actions
----------------------------------------------------------------------------------------------
-- What the server will most likely make of this press: the move and the combo step. The same
-- order as the server's startAttack. `at`: when the attack can start.
local function likelyMove(model: Model, root: BasePart, hum: Humanoid, at: number): (string, number)
	local inAir = airborne(model, root, hum)
	local LAST = options.comboLength
	local step = if at - comboAt > options.comboReset then 1 else comboStep % options.comboLength + 1
	if inAir and options.risen() then
		return "meteor", 1
	elseif step == LAST and jumpHeld(hum) then
		return "uppercut", LAST
	elseif inAir and step == LAST then
		return "downslam", LAST
	elseif inAir then
		return "slam", 1
	elseif step == LAST then
		return "finisher", LAST
	end
	return "strike", step
end

-- The move starts now: show it, and be carried to the target.
local function startMove(up: boolean, bloomPress: boolean)
	local model, root, hum = myCharacter()
	if not model or not root or not hum or options.downed() or blocking or player:GetAttribute("Stunned") == true then
		return
	end
	local now = os.clock()
	local move, step = likelyMove(model, root, hum, now)
	if up and step == options.comboLength then
		move = "uppercut"
	elseif move == "uppercut" then
		move = "finisher" -- Jump was not held when the button was pressed
	end
	local aim, target = aimDirection(options.reach() + options.lungeStuds)
	if move == "meteor" then
		local risen = options.risen()
		target = risen
		aim = (if risen then flatUnit(risen.Position - root.Position) else nil) or aim
	end
	local bloom = bloomPress and step == options.comboLength
	local seconds = options.windup(move, step, bloom)
	landsAt = now + seconds
	comboAt = landsAt
	lastMove = move
	if move == "strike" or step == options.comboLength then
		comboStep = step
	else
		comboStep = 0 -- a Slam or Meteor ends the combo
	end
	freeAt = landsAt + (if move == "strike" then options.followThrough() else options.recovery(move, false))
	thirdStart = if move == "strike" and step == options.comboLength - 1 then now else nil
	if aim then
		Lunge.Go(aim, target, if target then options.lungeStuds elseif options.mayStep() then SMALL_STEP else 0, options.lungeStop, not facingLocked())
	end
	options.onStrike(move, step, seconds, aim, bloom)
end

-- A dash forward ends in a punch (D-127; the server starts its own at the same moment). Returns the way
-- to go, who it goes to and how far from them it stops; nil: this one is only a dash.
function Input.DashPunch(dir: Vector3): (Vector3?, BasePart?, number?)
	local model = if built then myCharacter() else nil
	local now = os.clock()
	if not model or not strikeContext.Enabled or options.carrying() or options.downed() or blocking or now < landsAt or player:GetAttribute("Stunned") == true then
		return nil
	elseif lastMove ~= "strike" and now < freeAt then
		return nil -- still swinging out of a big hit
	end
	local aim, target = aimDirection(options.reach() + options.lungeStuds, dir)
	local seconds = options.windup("dash", 1, false)
	Lunge.Stop()
	plan = nil
	thirdStart = nil
	comboStep = 0 -- ends the combo
	landsAt = now + seconds
	comboAt = landsAt
	lastMove = "dash"
	freeAt = landsAt + options.recovery("dash", false)
	options.onStrike("dash", 1, seconds, aim or dir, false)
	return (if target then aim else nil) or dir, target, options.lungeStop
end

-- The dash was jumped out of or refused: its punch does not come.
function Input.DropDashPunch()
	if built and lastMove == "dash" and os.clock() < landsAt then
		comboStep = 0
		landsAt = -math.huge
		freeAt = os.clock()
		options.onDrop()
	end
end

local function strikeOnce(first: boolean): boolean
	local model, root, hum = myCharacter()
	if not model or not root or not hum or busyWithUi() or options.downed() or blocking then
		return false
	end
	local now = os.clock()
	if now - lastStrike < MIN_TAP_GAP then
		return false
	end
	if options.carrying() then
		if first then
			options.note("Hands full! Run home!")
		end
		return false
	end
	lastStrike = now
	local startsAt = math.max(now, freeAt)
	local move = likelyMove(model, root, hum, startsAt)
	local aim = aimDirection(options.reach() + options.lungeStuds)
	if move == "meteor" then
		local risen = options.risen()
		aim = (if risen then flatUnit(risen.Position - root.Position) else nil) or aim
	end
	local up = move == "uppercut"
	if not send(if up then "strikeUp" else "strike", aim) then
		return false
	end
	local waiting = plan
	if waiting then
		waiting.up, waiting.bloom = up, false -- the server also keeps only the newest press
		return true
	end
	local since = thirdStart
	thirdStart = nil -- only the very next press can bloom
	-- Pressed so early that the server will not remember it, or while stunned: nothing to show.
	local wait = startsAt - now
	if wait > (if now < landsAt then QUEUE_SECONDS else options.buffer) + 0.05 or player:GetAttribute("Stunned") == true then
		return true
	end
	local bloom = since ~= nil and now - since >= options.bloomFrom and now - since <= options.bloomTo
	if wait <= 0.005 then
		startMove(up, bloom)
		return true
	end
	local mine: Plan = { up = up, bloom = bloom }
	plan = mine
	task.delay(wait, function()
		if plan == mine then
			plan = nil
			startMove(mine.up, mine.bloom)
		end
	end)
	return true
end

local function onStrikePressed()
	if pointerOnUi() then
		return
	end
	held = true
	holdToken += 1
	local token = holdToken
	strikeOnce(true)
	-- Holding continues the combo to the last hit: phones need no fast tapping.
	task.spawn(function()
		while true do
			-- not before the server would remember it: while a move swings through that is a little longer
			task.wait(math.max(0.1, freeAt - os.clock() - options.buffer + 0.1))
			if not held or token ~= holdToken then
				return
			end
			if not plan then
				strikeOnce(false)
			end
		end
	end)
end

local function onStrikeReleased()
	held = false
end

local function blockEnd()
	if not blocking then
		return
	end
	blocking = false
	send("blockEnd", nil)
	options.onBlock(false)
end

local function blockStart()
	if blocking then
		return
	end
	local model = myCharacter()
	if not model or busyWithUi() or options.downed() then
		return
	end
	if options.carrying() then
		options.note("Hands full! Run home!")
		return
	end
	if promptUses(Enum.KeyCode.F, Enum.KeyCode.ButtonL1) then
		return
	end
	if send("blockStart", (aimDirection(0))) then
		blocking = true
		options.onBlock(true)
	end
end

-- The pet's attacks 1 to 3 and its ultimate (4).
local PADS = { Enum.KeyCode.ButtonR1, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonX, Enum.KeyCode.DPadUp }
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four }
local function attack(slot: number)
	local model = myCharacter()
	if not model or busyWithUi() or options.downed() then
		return
	end
	if options.preferredInput() == "Gamepad" and promptUses(Enum.KeyCode.Unknown, PADS[slot]) then
		return -- a prompt is using this button right now
	end
	local now = os.clock()
	if now - lastAttack[slot] < 0.3 then
		return
	end
	local has, isReady = options.attackReady(slot)
	if not has then
		options.note("Take a fighter with you first!")
		return
	end
	if slot == 4 and options.carrying() then
		options.note("Hands full! Run home!")
		return
	end
	if not isReady then
		options.notReady(slot)
		return
	end
	lastAttack[slot] = now
	local aim, target = aimDirection(0)
	if aim then
		Lunge.Go(aim, target, 0, options.lungeStop, not facingLocked()) -- only turns
	end
	send(if slot == 4 then "ultimate" else "attack" .. slot, aim)
end

local function breakout()
	if not options.downed() or not options.breakoutReady() then
		return
	end
	local now = os.clock()
	if now - lastBreakout < 0.3 then
		return
	end
	lastBreakout = now
	send("breakout", nil)
end

----------------------------------------------------------------------------------------------
-- Input Action System
----------------------------------------------------------------------------------------------
local function makeContext(name: string, priority: number, sink: boolean): InputContext
	local context = Instance.new("InputContext")
	context.Name = name
	context.Priority = priority
	context.Sink = sink
	context.Enabled = false
	return context
end

local function makeAction(context: InputContext, name: string, keyboard: Enum.KeyCode?, gamepad: Enum.KeyCode, button: GuiButton): InputAction
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	if keyboard then
		local keyboardBinding = Instance.new("InputBinding")
		keyboardBinding.Name = "KeyboardBinding"
		keyboardBinding.KeyCode = keyboard
		keyboardBinding.Parent = action
	end
	local gamepadBinding = Instance.new("InputBinding")
	gamepadBinding.Name = "GamepadBinding"
	gamepadBinding.KeyCode = gamepad
	gamepadBinding.Parent = action
	local touchBinding = Instance.new("InputBinding")
	touchBinding.Name = "TouchBinding"
	touchBinding.UIButton = button
	touchBinding.Parent = action
	-- For the tutorial and tests (Input.Press). Guarded: without it the real controls still work.
	pcall(function()
		local scriptBinding = Instance.new("InputBinding")
		scriptBinding.Name = "ScriptBinding"
		local anyBinding: any = scriptBinding
		anyBinding.Type = (Enum :: any).InputBindingType.Scriptable
		scriptBinding.Parent = action
		scripted[name] = scriptBinding
	end)
	action.Parent = context
	return action
end

local function build()
	local b = options.buttons
	strikeContext = makeContext("NightgardenStrike", PRIORITY, false)
	fightContext = makeContext("NightgardenFight", PRIORITY, false)
	downedContext = makeContext("NightgardenDowned", DOWNED_PRIORITY, true)

	strikeAction = makeAction(strikeContext, "Strike", nil, Enum.KeyCode.ButtonR2, b.strike)
	strikeButtons[b.strike] = true
	strikeAction.Pressed:Connect(onStrikePressed)
	strikeAction.Released:Connect(onStrikeReleased)
	-- The mouse click is its own action, switched off on phones: there a touch on the screen
	-- (camera, thumbstick) must never count as a punch. Only the HIT button does.
	mouseAction = Instance.new("InputAction")
	mouseAction.Name = "StrikeMouse"
	mouseAction.Type = Enum.InputActionType.Bool
	local mouseBinding = Instance.new("InputBinding")
	mouseBinding.Name = "MouseBinding"
	mouseBinding.KeyCode = Enum.KeyCode.MouseLeftButton
	mouseBinding.Parent = mouseAction
	mouseAction.Enabled = options.preferredInput() ~= "Touch"
	mouseAction.Pressed:Connect(function()
		if player:GetAttribute("PlantClick") ~= true then -- (that click plants a seed: FarmPlanting)
			onStrikePressed()
		end
	end)
	mouseAction.Released:Connect(onStrikeReleased)
	mouseAction.Parent = strikeContext

	local blockAction = makeAction(fightContext, "Block", Enum.KeyCode.F, Enum.KeyCode.ButtonL1, b.block)
	blockAction.Pressed:Connect(blockStart)
	blockAction.Released:Connect(blockEnd)
	for slot = 1, 4 do
		makeAction(fightContext, if slot == 4 then "Ultimate" else "Attack" .. slot, KEYS[slot], PADS[slot], b.attacks[slot]).Pressed:Connect(function()
			attack(slot)
		end)
	end
	makeAction(downedContext, "Breakout", Enum.KeyCode.Q, Enum.KeyCode.ButtonB, b.breakout).Pressed:Connect(breakout)

	strikeContext.Parent = script
	fightContext.Parent = script
	downedContext.Parent = script

	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
		shownPrompts[prompt] = true
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
		shownPrompts[prompt] = nil
	end)
end

----------------------------------------------------------------------------------------------
-- API
----------------------------------------------------------------------------------------------
-- Returns false (and binds nothing) if the Input Action System could not be set up.
function Input.Init(o: Options): boolean
	if built then
		return true
	end
	options = o
	local ok, err = pcall(build)
	if not ok then
		warn("[Combat] input could not be set up: " .. tostring(err))
		for _, name in ipairs({ "NightgardenStrike", "NightgardenFight", "NightgardenDowned" }) do
			local leftover = script:FindFirstChild(name)
			if leftover then
				leftover:Destroy()
			end
		end
		return false
	end
	built = true
	return true
end

-- Which groups of controls are live right now (called about 10 times a second; cheap).
function Input.SetMode(strike: boolean, fight: boolean, downed: boolean)
	if not built then
		return
	end
	if game:GetService("Players").LocalPlayer:GetAttribute("Cutscene") then -- a cutscene: no key does anything
		strike, fight, downed = false, false, false
	end
	if strikeContext.Enabled ~= strike then
		strikeContext.Enabled = strike
		if not strike then
			held = false
		end
	end
	if fightContext.Enabled ~= fight then
		fightContext.Enabled = fight
		if not fight then
			blockEnd()
		end
	end
	if downedContext.Enabled ~= downed then
		downedContext.Enabled = downed
	end
	local mouse = options.preferredInput() ~= "Touch"
	if mouseAction.Enabled ~= mouse then
		mouseAction.Enabled = mouse
	end
	if downed then
		held = false
	end
end

-- Panels' "hit the thief" button now presses this Strike action (one strike input, not two).
function Input.AdoptStrikeButton(button: GuiButton)
	if not built or strikeButtons[button] then
		return
	end
	local binding = Instance.new("InputBinding")
	binding.Name = "ThiefButtonBinding"
	binding.UIButton = button
	binding.Parent = strikeAction
	strikeButtons[button] = true
end

-- The server's combo step (CombatState.comboStep) keeps the shown hand or foot in step. Not right
-- after a punch of mine: the message on its way still tells the step before it.
function Input.SyncStep(step: number)
	if step == step and step >= 0 and step <= options.comboLength and os.clock() > landsAt + SYNC_WAIT then
		comboStep = math.floor(step)
	end
end

local function restart(waitSeconds: number)
	comboStep = 0
	thirdStart = nil
	plan = nil
	landsAt = -math.huge
	freeAt = os.clock() + waitSeconds
end

-- My attack hit nothing. The hits before the last carry the combo on after a very short wait; after anything
-- else the combo starts again, with a short opening.
function Input.Missed()
	if lastMove == "strike" then
		if os.clock() >= landsAt then -- (else the next punch is already on its way)
			freeAt = math.max(freeAt, landsAt + options.whiff)
		end
		return
	end
	restart(math.max(0, options.recovery(lastMove, true) - player:GetNetworkPing()))
end

-- I was hit, or met a Perfect Guard: whatever I was doing is over.
function Input.Broken()
	restart(0)
	Lunge.Stop()
end

function Input.IsBlocking(): boolean
	return blocking
end

-- New character: nothing is held any more.
function Input.Reset()
	held = false
	holdToken += 1
	blocking = false
	restart(0)
	Lunge.Stop()
end

-- Same as pressing / releasing the control ("Strike" | "Block" | "Attack1" to "Attack3" |
-- "Ultimate" | "Breakout"); for the tutorial and tests. Only works while that control's group is live.
function Input.Press(name: string, down: boolean?)
	local binding: any = scripted[name]
	if not built or not binding then
		return
	end
	pcall(function()
		binding:Fire(down ~= false)
	end)
end

return Input
