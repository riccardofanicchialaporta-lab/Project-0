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
--   Pet move   R                  Y            PET button
--   Moonbond   G                  D-pad up     MOON button (appears when the bar is full)
--   Breakout   Q                  B            ROLL UP! button    (only while knocked down)
--
-- No clashes:
--   * Three input contexts. "Strike" is on only where a hit can count (a fight, the yard, a
--     thief nearby). "Fight" (Block, Pet move, Moonbond) is on only in a fight or the yard, so
--     in the hub R stays with the shop prompts and F, G do nothing. "Downed" (Breakout) is on
--     only while the player's Downed attribute is true.
--   * Q and controller B belong to the movement Dodge (MovementInput, context priority 500,
--     Sink). The Downed context has priority 600 and Sink, so while knocked down the same
--     press is a Breakout and never also a Dodge. At all other times this file ignores Q and B.
--   * If a ProximityPrompt that uses R (or controller Y) is on screen, the prompt wins.
--   * Space, Ctrl, C, Shift, the right stick and the menu keys (I P T B H L V) are never bound here.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

local Input = {}

export type Options = {
	combat: RemoteEvent?, -- Combat(action, aim)
	legacyStrike: RemoteEvent?, -- the old Strike() remote, used only if Combat is missing
	strikeGap: () -> number, -- seconds between two hits of the combo (by fighting class)
	finisherWait: number, -- seconds the attacker cannot act after a fourth hit
	comboReset: number, -- a longer pause starts the combo again at the first hit
	aimDegrees: number, -- aim help cone for phones and controllers
	buttons: { strike: GuiButton, block: GuiButton, pet: GuiButton, moon: GuiButton, breakout: GuiButton },
	preferredInput: () -> string,
	targets: () -> { BasePart }, -- who could be hit right now (for the gentle aim help)
	carrying: () -> boolean,
	downed: () -> boolean,
	petReady: () -> (boolean, boolean), -- has a fighting pet, its move is ready
	moonReady: () -> boolean,
	breakoutReady: () -> boolean,
	onStrike: (move: string, comboStep: number) -> (), -- show the wind-up at once
	onBlock: (on: boolean) -> (),
	note: (text: string) -> (),
}

local PRIORITY = 400 -- above Roblox's own character (150) and camera (100) controls
local DOWNED_PRIORITY = 600 -- above the movement context (500): Q / B is Breakout while down
local MIN_TAP_GAP = 0.12 -- fastest useful tapping; the server buffers a press that is a little early
local DASH_SPEED = 75 -- flat speed that looks like a dodge (walk 50, dodge 80): Dash Strike
-- Gentle aim help (COMBAT_DESIGN 7): phones and controllers turn toward a target within
-- 10 studs and 35 degrees; keyboard + mouse gets less.
local AIM = {
	assisted = { range = 10, degrees = 35, turn = 1 },
	pc = { range = 10, degrees = 18, turn = 0.5 },
}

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
local lastPet = -math.huge
local lastMoon = -math.huge
local lastBreakout = -math.huge
local comboStep = 0
local comboAt = -math.huge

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

local function airborne(model: Model, hum: Humanoid): boolean
	local manager = model:FindFirstChildOfClass("ControllerManager")
	if manager then
		local controller = manager.ActiveController
		return controller ~= nil and controller:IsA("AirController")
	end
	return hum.FloorMaterial == Enum.Material.Air
end

-- Where the attack goes: where the player steers or faces, gently turned toward a target
-- that is close and nearly in front. Returns a flat unit vector (the server checks it again).
local function aimDirection(turn: boolean): Vector3?
	local model, root, hum = myCharacter()
	if not model or not root or not hum then
		return nil
	end
	local dir = flatUnit(hum.MoveDirection) or flatUnit(root.CFrame.LookVector) or -Vector3.zAxis
	local pc = options.preferredInput() == "KeyboardAndMouse"
	local help = if pc then AIM.pc else AIM.assisted
	local degrees = if pc then help.degrees else options.aimDegrees
	local best: Vector3? = nil
	local bestScore = math.huge
	for _, part in ipairs(options.targets()) do
		local to = part.Position - root.Position
		local flat = Vector3.new(to.X, 0, to.Z)
		local distance = flat.Magnitude
		if distance > 0.5 and distance <= help.range and math.abs(to.Y) <= 8 then
			local unit = flat.Unit
			local angle = math.deg(math.acos(math.clamp(dir:Dot(unit), -1, 1)))
			if angle <= degrees then
				local score = angle + distance * 2
				if score < bestScore then
					bestScore = score
					best = unit
				end
			end
		end
	end
	if not best then
		return dir
	end
	local aimed = flatUnit(dir:Lerp(best, help.turn)) or best
	if turn and not root.Anchored then
		local manager = model:FindFirstChildOfClass("ControllerManager")
		if manager then
			manager.FacingDirection = aimed
		end
		root.CFrame = CFrame.lookAt(root.Position, root.Position + aimed)
	end
	return aimed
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
local function strikeOnce(first: boolean): boolean
	local model, root, hum = myCharacter()
	if not model or not root or not hum or busyWithUi() or options.downed() then
		return false
	end
	local now = os.clock()
	if now - lastStrike < math.max(MIN_TAP_GAP, options.strikeGap() - 0.08) then
		return false
	end
	if options.carrying() then
		if first then
			options.note("Hands full! Run home!")
		end
		return false
	end
	lastStrike = now
	if not send("strike", aimDirection(true)) then
		return false
	end
	-- What it will most likely be, for the wind-up shown at once. The server decides the real move.
	local move = "strike"
	local step = 1
	local v = root.AssemblyLinearVelocity
	if airborne(model, hum) then
		move = "slam"
		comboStep = 0
	elseif Vector3.new(v.X, 0, v.Z).Magnitude > DASH_SPEED then
		move = "dash"
		comboStep = 0
	else
		step = if now - comboAt > options.comboReset then 1 else comboStep % 4 + 1
		comboStep = step
		comboAt = now
		if step == 4 then
			move = "finisher"
		end
	end
	options.onStrike(move, step)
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
	-- Holding continues the combo to the fourth hit: phones need no fast tapping.
	task.spawn(function()
		while true do
			task.wait(if comboStep == 4 then options.finisherWait + 0.05 else options.strikeGap() + 0.02)
			if not held or token ~= holdToken then
				return
			end
			strikeOnce(false)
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
	if send("blockStart", aimDirection(false)) then
		blocking = true
		options.onBlock(true)
	end
end

local function petMove()
	local model = myCharacter()
	if not model or busyWithUi() or options.downed() then
		return
	end
	if promptUses(Enum.KeyCode.R, Enum.KeyCode.ButtonY) then
		return -- a shop or stand prompt is using this key right now
	end
	local now = os.clock()
	if now - lastPet < 0.5 then
		return
	end
	local has, ready = options.petReady()
	if not has then
		options.note("Pick a fighting pet first!")
		return
	end
	if not ready then
		return
	end
	lastPet = now
	send("petMove", aimDirection(true))
end

local function moonbond()
	local model = myCharacter()
	if not model or busyWithUi() or not options.moonReady() then
		return
	end
	local now = os.clock()
	if now - lastMoon < 0.5 then
		return
	end
	lastMoon = now
	send("moonbond", aimDirection(false))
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
	mouseAction.Pressed:Connect(onStrikePressed)
	mouseAction.Released:Connect(onStrikeReleased)
	mouseAction.Parent = strikeContext

	local blockAction = makeAction(fightContext, "Block", Enum.KeyCode.F, Enum.KeyCode.ButtonL1, b.block)
	blockAction.Pressed:Connect(blockStart)
	blockAction.Released:Connect(blockEnd)
	makeAction(fightContext, "PetMove", Enum.KeyCode.R, Enum.KeyCode.ButtonY, b.pet).Pressed:Connect(petMove)
	makeAction(fightContext, "Moonbond", Enum.KeyCode.G, Enum.KeyCode.DPadUp, b.moon).Pressed:Connect(moonbond)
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

-- The server's combo step (CombatState.comboStep) keeps the shown hand or foot in step.
function Input.SyncStep(step: number)
	if step == step and step >= 0 and step <= 4 then
		local s = math.floor(step)
		if s ~= comboStep then
			comboStep = s
			comboAt = os.clock()
		end
	end
end

function Input.IsBlocking(): boolean
	return blocking
end

-- New character: nothing is held any more.
function Input.Reset()
	held = false
	holdToken += 1
	blocking = false
	comboStep = 0
end

-- Same as pressing / releasing the control ("Strike" | "Block" | "PetMove" | "Moonbond" |
-- "Breakout"); for the tutorial and tests. Only works while that control's group is live.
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
