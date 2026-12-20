--!strict
-- Stage 12 shared movement on the player's device: double jump, dodge (ground burst / air dash),
-- slide and dash-jump. The move starts here at once and the server is told (remote "Move");
-- the server checks the same rules (shared MoveRules) and puts back anyone who goes further.
-- Start it once from GameplayClient:  require(script.Parent:WaitForChild("MovementInput")).Start()
--
-- Controls (COMBAT_DESIGN 7), through Roblox's Input Action System:
--   Jump / double jump: Space, controller A, the standard phone jump button (Roblox's JumpAction)
--   Dodge ("Dash" on screen):  Q, controller B, a phone button, in the direction you hold. Forward it is
--       a roll; sideways and back a small flip while you keep facing where the camera looks (D-101)
--   Slide: C or Left Ctrl, press right stick, a phone button that appears while running
--   Run:   W twice (keep moving), press left stick, or push the phone stick all the way (D-101)
--   Dash-jump: Jump during a forward ground dodge or a slide
-- R (shop prompts, later Pet move), F (Block), G, I and P are left alone. Shift is shift lock (ShiftLock).
-- The keys are only taken while they can do something: not while a menu or panel has the
-- focus, not while knocked down (Q / B is then the Breakout) or stunned, and the right-stick press only
-- while a slide is possible (otherwise it stays Roblox's camera zoom).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local UserInputService = game:GetService("UserInputService")

local Gameplay = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Gameplay:WaitForChild("Config")) :: any
local Rules = require(Gameplay:WaitForChild("Abilities"):WaitForChild("MoveRules"))

local M = Config.Movement
local player = Players.LocalPlayer

local KEYS: { [string]: { keyboard: Enum.KeyCode, keyboard2: Enum.KeyCode?, gamepad: Enum.KeyCode? } } = {
	Dodge = { keyboard = Enum.KeyCode.Q, gamepad = Enum.KeyCode.ButtonB },
	Slide = { keyboard = Enum.KeyCode.LeftControl, keyboard2 = Enum.KeyCode.C },
}
local SLIDE_STICK = Enum.KeyCode.ButtonR3 -- in its own context, see buildInput
local JUMP_REPEAT = 0.1 -- fallback only: jump requests closer together than this are one held press
local INPUT_PRIORITY = 500 -- above Roblox's own character (150) and camera (100) controls
local DRIVE_FORCE = 1e6
local HINT_SECONDS = 1.4

type Char = {
	model: Model,
	root: BasePart,
	hum: Humanoid,
	manager: ControllerManager?,
	drive: LinearVelocity,
	push: Attachment, -- where the drive pushes: the centre of weight
	hold: AlignOrientation, -- keeps the body upright and facing the right way during a move
}
type Active = {
	kind: string,
	dir: Vector3, -- flat unit direction
	face: Vector3, -- where the body looks meanwhile
	startedAt: number,
	seconds: number,
	from: number, -- speed at the start
	to: number, -- speed at the end
	air: boolean, -- an air dash holds its height
}
type Spin = {
	joint: any,
	startedAt: number,
	seconds: number,
	axis: Vector3,
	angle: number, -- full turn for a flip, small for the slide lean
	lean: boolean,
	base: CFrame?,
	wrote: CFrame?,
}

local MovementInput = {}

local rules = Rules.New()
local char: Char? = nil
local active: Active? = nil
local spins: { [Model]: Spin } = {}
local remote: RemoteEvent
local started = false

local gui: ScreenGui
local hintLabel: TextLabel
local buttons: { [string]: TextButton } = {}
local hintStamp = 0
local lastJump = 0
local movesContext: InputContext
local stickContext: InputContext

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function prefersTouch(): boolean
	return (UserInputService :: any).PreferredInput == (Enum :: any).PreferredInput.Touch
end

----------------------------------------------------------------------------------------------
-- Looks only: a short trail, a flip on air moves, a lean back while sliding
----------------------------------------------------------------------------------------------
local function showTrail(root: BasePart)
	local trail = root:FindFirstChild("MoveTrail") :: Trail?
	if not trail then
		local top = Instance.new("Attachment")
		top.Name = "MoveTrailTop"
		top.Position = Vector3.new(0, 1.2, 0)
		top.Parent = root
		local bottom = Instance.new("Attachment")
		bottom.Name = "MoveTrailBottom"
		bottom.Position = Vector3.new(0, -1.6, 0)
		bottom.Parent = root
		local made = Instance.new("Trail")
		made.Name = "MoveTrail"
		made.Attachment0 = top
		made.Attachment1 = bottom
		made.Lifetime = 0.25
		made.LightEmission = 0.6
		made.FaceCamera = true
		made.Color = ColorSequence.new(Color3.fromRGB(200, 225, 255))
		made.Transparency = NumberSequence.new(0.5, 1)
		made.Enabled = false
		made.Parent = root
		trail = made
	end
	local t = trail :: Trail
	local stamp = os.clock()
	t:SetAttribute("Stamp", stamp)
	t.Enabled = true
	task.delay(M.trailSeconds, function()
		if t.Parent and t:GetAttribute("Stamp") == stamp then
			t.Enabled = false
		end
	end)
end

-- The joint between the invisible root part and the body: turning it turns only what you see.
local function bodyJoint(model: Model): Instance?
	local lower = model:FindFirstChild("LowerTorso")
	if not lower then
		return nil
	end
	for _, child in ipairs(lower:GetChildren()) do
		if child.Name == "Root" and (child:IsA("Motor6D") or child:IsA("AnimationConstraint")) then
			return child
		end
	end
	return nil
end

-- "forward" | "back" | "side": a move seen from where the body looks.
local function wayOf(look: Vector3, dir: Vector3): string
	local l = flat(look)
	local dot = if l.Magnitude > 0.01 then l.Unit:Dot(dir) else 1
	return if dot > 0.5 then "forward" elseif dot < -0.5 then "back" else "side"
end

-- The torso is solid: upside down near the ground it would scrape along and shove you away.
local function torsoSolid(model: Model, on: boolean)
	if model ~= player.Character then
		return
	end
	for _, name in ipairs({ "UpperTorso", "LowerTorso" }) do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			part.CanCollide = on
		end
	end
end

-- flips: a dash in the air, or sideways / back on the ground
local function showMove(model: Model, kind: string, dir: Vector3, flips: boolean, look: Vector3?)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	showTrail(root)
	local joint = bodyJoint(model)
	if not joint then
		return
	end
	local now = os.clock()
	if kind == "Slide" then
		spins[model] = { joint = joint, startedAt = now, seconds = M.slide.seconds, axis = Vector3.xAxis, angle = math.rad(28), lean = true }
	elseif kind == "DoubleJump" or kind == "DashJump" then
		spins[model] = { joint = joint, startedAt = now, seconds = M.flipSeconds, axis = Vector3.xAxis, angle = -2 * math.pi, lean = false }
	elseif kind == "Dodge" and flips then
		-- side jump: roll toward the side; forward or back: flip that way
		local facing = flat(look or root.CFrame.LookVector)
		local frame = if facing.Magnitude > 0.01 then CFrame.lookAt(Vector3.zero, facing) else root.CFrame.Rotation
		local localDir = frame:VectorToObjectSpace(dir)
		local axis, angle = Vector3.xAxis, -2 * math.pi
		if math.abs(localDir.X) > math.abs(localDir.Z) then
			axis, angle = Vector3.zAxis, if localDir.X > 0 then -2 * math.pi else 2 * math.pi
		elseif localDir.Z > 0 then
			angle = 2 * math.pi
		end
		spins[model] = { joint = joint, startedAt = now, seconds = M.flipSeconds, axis = axis, angle = angle, lean = false }
	end
	local spin = spins[model]
	if spin and not spin.lean then
		torsoSolid(model, false)
	end
end

local function updateSpins(now: number)
	for model, spin in pairs(spins) do
		local joint = spin.joint
		local t = (now - spin.startedAt) / spin.seconds
		-- the animation writes the joint every frame; if nothing did, keep turning from our own start
		local current: CFrame = joint.Transform
		-- (compared with a little room: the joint does not always give back the exact numbers, and
		-- then every frame would add the turn once more and leave the body lying on its back)
		local ours = spin.wrote ~= nil and spin.base ~= nil and current:FuzzyEq(spin.wrote, 1e-3)
		local base = if ours then spin.base :: CFrame else current
		if t >= 1 or not joint.Parent then
			if joint.Parent and ours then
				joint.Transform = base
			end
			spins[model] = nil
			torsoSolid(model, true)
		else
			local amount = if spin.lean then math.min(1, t * 6, (1 - t) * 6) else t * t * (3 - 2 * t)
			local turned = base * CFrame.fromAxisAngle(spin.axis, spin.angle * amount)
			joint.Transform = turned
			spin.base, spin.wrote = base, turned
		end
	end
end

----------------------------------------------------------------------------------------------
-- The character
----------------------------------------------------------------------------------------------
local function onGround(c: Char): boolean
	local manager = c.manager or c.model:FindFirstChildOfClass("ControllerManager")
	c.manager = manager
	if manager then
		local controller = manager.ActiveController
		return controller ~= nil and controller:IsA("GroundController")
	end
	return c.hum.FloorMaterial ~= Enum.Material.Air -- old Humanoid movement
end

-- No moves while dead, seated, swimming or climbing.
local function canMove(c: Char): boolean
	if c.hum.Health <= 0 or c.hum.Sit or c.root.Anchored or not c.root.Parent then
		return false
	end
	local controller = c.manager and c.manager.ActiveController
	if controller and (controller:IsA("SwimController") or controller:IsA("ClimbController")) then
		return false
	end
	return true
end

local function context(c: Char): Rules.Context
	return {
		grounded = onGround(c),
		carrying = player:GetAttribute("CarryingFrom") ~= nil,
		downed = player:GetAttribute("Downed") == true,
		stunned = player:GetAttribute("Stunned") == true,
		dodgeCooldown = Rules.DodgeCooldown(player),
		speed = flat(c.root.AssemblyLinearVelocity).Magnitude,
		walkSpeed = c.hum.WalkSpeed,
	}
end

-- The direction keys or stick right now. With the Character Controller Library
-- Humanoid.MoveDirection always stays zero: its ControllerManager knows.
local function steering(c: Char): Vector3
	local manager = c.manager or c.model:FindFirstChildOfClass("ControllerManager")
	c.manager = manager
	return flat(if manager then manager.MovingDirection else c.hum.MoveDirection)
end

-- Where the player is steering; with no direction held, where the character faces.
local function wishDir(c: Char): Vector3
	local wish = steering(c)
	if wish.Magnitude > 0.1 then
		return wish.Unit
	end
	local look = flat(c.root.CFrame.LookVector)
	return if look.Magnitude > 0.01 then look.Unit else -Vector3.zAxis
end

local function drive(c: Char, a: Active, speed: number)
	local d = c.drive
	-- Pushed at its middle the body tips over (its weight sits lower) and lands on its back:
	-- push at the centre of weight, and hold it upright.
	c.push.Position = c.root.CFrame:PointToObjectSpace(c.root.AssemblyCenterOfMass)
	c.hold.CFrame = CFrame.lookAt(Vector3.zero, a.face)
	c.hold.Enabled = true
	if a.air then
		d.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		d.VectorVelocity = a.dir * speed
	else
		d.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		d.PrimaryTangentAxis = Vector3.xAxis
		d.SecondaryTangentAxis = Vector3.zAxis
		d.PlaneVelocity = Vector2.new(a.dir.X, a.dir.Z) * speed
	end
	d.Enabled = true
end

-- End the move. The burst speed is not kept: back to walking speed (or nearly still).
local function finish(stop: boolean?)
	local c, a = char, active
	active = nil
	if not c then
		return
	end
	c.drive.Enabled = false
	c.hold.Enabled = false
	if not a then
		return
	end
	local v = c.root.AssemblyLinearVelocity
	local held = steering(c).Magnitude > 0.1
	local keep = if stop then 0 elseif held then c.hum.WalkSpeed else M.exitSpeed
	local f = flat(v)
	if f.Magnitude > keep then
		local out = if keep > 0 then f.Unit * keep else Vector3.zero
		c.root.AssemblyLinearVelocity = Vector3.new(out.X, v.Y, out.Z)
	end
end

local function begin(kind: string, c: Char, ctx: Rules.Context, now: number)
	if kind == "DoubleJump" then
		if active then
			finish()
		end
		local v = c.root.AssemblyLinearVelocity
		c.root.AssemblyLinearVelocity = Vector3.new(v.X, math.sqrt(2 * workspace.Gravity * M.doubleJump.height), v.Z)
		showMove(c.model, kind, wishDir(c), true)
		return
	end
	local dir: Vector3
	local previous = active
	if kind == "DashJump" and previous then
		dir = previous.dir
	elseif kind == "Slide" then
		local moving = flat(c.root.AssemblyLinearVelocity)
		dir = if moving.Magnitude > 1 then moving.Unit else wishDir(c)
	else
		dir = wishDir(c)
	end
	local a: Active
	local face = dir
	local flips = kind == "DashJump"
	if kind == "Dodge" then
		-- Back and sideways you keep looking where the camera looks. With no direction held it goes
		-- forward, where the body looks.
		local camera = workspace.CurrentCamera
		local ahead = if camera then flat(camera.CFrame.LookVector) else Vector3.zero
		if steering(c).Magnitude > 0.1 and ahead.Magnitude > 0.01 then
			local way = wayOf(ahead, dir)
			if way ~= "forward" then
				face = ahead.Unit
				flips = true
				if ctx.grounded then
					local v = c.root.AssemblyLinearVelocity
					c.root.AssemblyLinearVelocity = Vector3.new(v.X, M.dodge.hopUp, v.Z)
				end
			end
		end
		flips = flips or not ctx.grounded
		a = { kind = kind, dir = dir, face = face, startedAt = now, seconds = M.dodge.seconds, from = M.dodge.speed, to = M.dodge.speed, air = not ctx.grounded }
	elseif kind == "Slide" then
		a = { kind = kind, dir = dir, face = face, startedAt = now, seconds = M.slide.seconds, from = M.slide.startSpeed, to = M.slide.endSpeed, air = false }
	else
		a = { kind = kind, dir = dir, face = face, startedAt = now, seconds = M.dashJump.seconds, from = M.dashJump.speed, to = M.dashJump.speed, air = false }
	end
	active = a
	drive(c, a, a.from)
	showMove(c.model, kind, dir, flips, face)
	local anims = script.Parent:FindFirstChild("CharacterAnims")
	if anims then
		pcall(function()
			local A = require(anims) :: any
			A.Move(kind, flips)
		end)
	end
end

----------------------------------------------------------------------------------------------
-- Hints: why a move did not start
----------------------------------------------------------------------------------------------
local function hint(text: string)
	if not hintLabel then
		return
	end
	hintStamp += 1
	local stamp = hintStamp
	hintLabel.Text = text
	hintLabel.Visible = true
	task.delay(HINT_SECONDS, function()
		if hintStamp == stamp then
			hintLabel.Visible = false
		end
	end)
end

-- Cooldowns are not explained here: the fight bar at the bottom shows them (D-098).
local function explain(kind: string, reason: string?, _wait: number?)
	if kind ~= "Dodge" and kind ~= "Slide" then
		return -- jump presses stay quiet
	end
	if reason == "carrying" then
		hint("You can't " .. (if kind == "Dodge" then "dash" else "slide") .. " while carrying a crop")
	elseif reason == "slow" then
		hint("Run first, then slide")
	end
end

----------------------------------------------------------------------------------------------
-- Starting moves
----------------------------------------------------------------------------------------------
local function try(kind: string): boolean
	local c = char
	if not c or not canMove(c) then
		return false
	end
	local now = os.clock()
	local ctx = context(c)
	local ok, reason, wait = Rules.Check(rules, kind, now, ctx)
	if not ok then
		explain(kind, reason, wait)
		return false
	end
	Rules.Commit(rules, kind, now, ctx)
	remote:FireServer(kind)
	begin(kind, c, ctx, now)
	return true
end

local function busyWithUi(): boolean
	return UserInputService:GetFocusedTextBox() ~= nil or GuiService.SelectedObject ~= nil or GuiService.MenuIsOpen
end

local function onPress(kind: string)
	if not busyWithUi() then
		try(kind)
	end
end

-- Jump was pressed (any device). Roblox does the normal jump; this adds the two extra ones.
local function onJump()
	local c = char
	if not c or not canMove(c) then
		return
	end
	local a = active
	if onGround(c) then
		if a and (a.kind == "Slide" or (a.kind == "Dodge" and not a.air)) then
			try("DashJump")
		end
	else
		try("DoubleJump")
	end
end

local function update()
	local now = os.clock()
	updateSpins(now)
	local c = char
	if not c then
		return
	end
	local grounded = onGround(c)
	if grounded then
		Rules.Landed(rules)
	end
	local a = active
	if not a then
		return
	end
	local t = now - a.startedAt
	if player:GetAttribute("Downed") == true or player:GetAttribute("Stunned") == true then
		finish(true) -- knocked down or stunned: the move ends on the spot
	elseif t >= a.seconds or not canMove(c) or (a.kind ~= "Dodge" and player:GetAttribute("CarryingFrom") ~= nil) then
		finish() -- (a carrier may dodge, but not slide or dash-jump)
	elseif a.kind == "Slide" and not grounded then
		finish() -- slid off an edge
	else
		drive(c, a, a.from + (a.to - a.from) * (t / a.seconds))
	end
end

local function onServer(what: any, kind: any, reason: any, wait: any)
	if what == "Refused" and type(kind) == "string" then
		local a = active
		if a and a.kind == kind then
			finish(true)
		end
		if type(reason) == "string" then
			explain(kind, reason, if type(wait) == "number" then wait else nil)
		end
	elseif what == "Refill" then
		Rules.RefillDodge(rules)
	elseif what == "PutBack" then
		finish(true)
		local c = char
		if c then
			c.root.AssemblyLinearVelocity = Vector3.zero
		end
	end
end

local function bind(model: Model)
	char = nil
	active = nil
	local root = model:WaitForChild("HumanoidRootPart", 15)
	local hum = model:WaitForChild("Humanoid", 15)
	if player.Character ~= model or not root or not root:IsA("BasePart") or not hum or not hum:IsA("Humanoid") then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "MoveAttachment"
	attachment.Parent = root
	local upright = Instance.new("Attachment")
	upright.Name = "MoveUpright"
	upright.Parent = root
	local hold = Instance.new("AlignOrientation")
	hold.Name = "MoveHold"
	hold.Mode = Enum.OrientationAlignmentMode.OneAttachment
	hold.Attachment0 = upright
	hold.MaxTorque = DRIVE_FORCE
	hold.Responsiveness = 200
	hold.Enabled = false
	hold.Parent = root
	local d = Instance.new("LinearVelocity")
	d.Name = "MoveDrive"
	d.Attachment0 = attachment
	d.RelativeTo = Enum.ActuatorRelativeTo.World
	d.MaxForce = DRIVE_FORCE
	d.Enabled = false
	d.Parent = root
	Rules.Landed(rules)
	char = { model = model, root = root, hum = hum, manager = model:FindFirstChildOfClass("ControllerManager"), drive = d, push = attachment, hold = hold }
end

----------------------------------------------------------------------------------------------
-- Other players: the server says which move they made (character attribute "MoveFx")
----------------------------------------------------------------------------------------------
local function watchOther(other: Player)
	local function onCharacter(model: Model)
		model:GetAttributeChangedSignal("MoveFx"):Connect(function()
			local value = model:GetAttribute("MoveFx")
			local kind = if type(value) == "string" then string.match(value, "^(%a+):") else nil
			local root = model:FindFirstChild("HumanoidRootPart")
			local hum = model:FindFirstChildOfClass("Humanoid")
			if not kind or not root or not root:IsA("BasePart") or not hum then
				return
			end
			local moving = flat(root.AssemblyLinearVelocity)
			local dir = if moving.Magnitude > 1 then moving.Unit else flat(root.CFrame.LookVector).Unit
			local state = hum:GetState()
			local air = state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping
			showMove(model, kind, dir, air or wayOf(root.CFrame.LookVector, dir) ~= "forward")
		end)
	end
	other.CharacterAdded:Connect(onCharacter)
	if other.Character then
		onCharacter(other.Character)
	end
end

----------------------------------------------------------------------------------------------
-- Phone buttons and the hint line
----------------------------------------------------------------------------------------------
local function buildGui()
	gui = Instance.new("ScreenGui")
	gui.Name = "MoveControls"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5

	hintLabel = Instance.new("TextLabel")
	hintLabel.Name = "Hint"
	hintLabel.AnchorPoint = Vector2.new(0.5, 1)
	hintLabel.Position = UDim2.new(0.5, 0, 1, -190) -- above the fight bar
	hintLabel.Size = UDim2.fromOffset(300, 30)
	hintLabel.BackgroundColor3 = Color3.fromRGB(16, 18, 30)
	hintLabel.BackgroundTransparency = 0.3
	hintLabel.TextColor3 = Color3.new(1, 1, 1)
	hintLabel.Font = Enum.Font.GothamMedium
	hintLabel.TextSize = 16
	hintLabel.Visible = false
	hintLabel.Parent = gui
	local hintCorner = Instance.new("UICorner")
	hintCorner.CornerRadius = UDim.new(0, 8)
	hintCorner.Parent = hintLabel

	for _, name in ipairs({ "Dodge", "Slide" }) do
		local button = Instance.new("TextButton")
		button.Name = name
		button.Text = if name == "Dodge" then "Dash" else name
		button.Size = UDim2.fromOffset(M.touchButtonSize, M.touchButtonSize)
		button.BackgroundColor3 = Color3.fromRGB(24, 28, 48)
		button.BackgroundTransparency = 0.35
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Font = Enum.Font.GothamBold
		button.TextSize = 15
		button.Visible = false
		button.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = button
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(200, 225, 255)
		stroke.Transparency = 0.4
		stroke.Thickness = 2
		stroke.Parent = button
		buttons[name] = button
	end
	gui.Parent = player:WaitForChild("PlayerGui")
end

-- Dodge sits left of Roblox's jump button, Slide above Dodge.
local function layoutButtons()
	local size = M.touchButtonSize
	local gap = 14
	local touchGui = (player :: any).PlayerGui:FindFirstChild("TouchGui")
	local frame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	local jump = frame and frame:FindFirstChild("JumpButton")
	if jump and jump:IsA("GuiObject") and jump.AbsoluteSize.X > 0 then
		local x = jump.AbsolutePosition.X - size - gap
		local y = jump.AbsolutePosition.Y + jump.AbsoluteSize.Y - size
		buttons.Dodge.Position = UDim2.fromOffset(x, y)
		buttons.Slide.Position = UDim2.fromOffset(x, y - size - gap)
	else
		buttons.Dodge.Position = UDim2.new(1, -95 - size - gap, 1, -20 - size)
		buttons.Slide.Position = UDim2.new(1, -95 - size - gap, 1, -20 - 2 * size - gap)
	end
end

-- Which keys the moves take right now, and which phone buttons show.
local function refresh()
	local touch = prefersTouch()
	local c = char
	local now = os.clock()
	local ctx = if c then context(c) else nil
	local blocked = busyWithUi() or (ctx ~= nil and (ctx.downed == true or ctx.stunned == true))
	local a = active
	-- a slide is possible while running, and the control stays for the slide itself
	local slide = c ~= nil and ctx ~= nil and ((a ~= nil and a.kind == "Slide") or (canMove(c) and (Rules.Check(rules, "Slide", now, ctx))))
	movesContext.Enabled = not blocked
	stickContext.Enabled = slide and not blocked
	buttons.Dodge.Visible = touch and not blocked
	buttons.Slide.Visible = touch and slide and not blocked
	if not touch or not c or not ctx then
		return
	end
	layoutButtons()
	local dodgeReady = Rules.Check(rules, "Dodge", now, ctx)
	buttons.Dodge.BackgroundTransparency = if dodgeReady then 0.35 else 0.75
	buttons.Dodge.TextTransparency = if dodgeReady then 0 else 0.5
end

----------------------------------------------------------------------------------------------
-- Input Action System
----------------------------------------------------------------------------------------------
local function buildInput()
	local function binding(name: string, parent: Instance): InputBinding
		local made = Instance.new("InputBinding")
		made.Name = name
		made.Parent = parent
		return made
	end
	local function action(name: string, parent: Instance): InputAction
		local made = Instance.new("InputAction")
		made.Name = name
		made.Type = Enum.InputActionType.Bool
		made.Pressed:Connect(function()
			onPress(name)
		end)
		made.Parent = parent
		return made
	end
	local moves = Instance.new("InputContext")
	moves.Name = "NightgardenMoves"
	moves.Priority = INPUT_PRIORITY
	moves.Sink = true -- Ctrl, C, Q and B belong to these moves while this context is on
	for name, keys in pairs(KEYS) do
		local made = action(name, moves)
		binding("KeyboardBinding", made).KeyCode = keys.keyboard
		if keys.keyboard2 then
			binding("KeyboardBinding2", made).KeyCode = keys.keyboard2
		end
		if keys.gamepad then
			binding("GamepadBinding", made).KeyCode = keys.gamepad
		end
		binding("TouchBinding", made).UIButton = buttons[name]
		-- for the tutorial and tests: ScriptBinding:Fire(true)
		local scripted = binding("ScriptBinding", made);
		(scripted :: any).Type = (Enum :: any).InputBindingType.Scriptable
	end
	moves.Parent = script
	movesContext = moves
	-- The right-stick press is Roblox's camera zoom. It is a slide only while a slide can start
	-- (running on the ground) or is going on: refresh() switches this context on and off.
	local stick = Instance.new("InputContext")
	stick.Name = "NightgardenSlideStick"
	stick.Priority = INPUT_PRIORITY
	stick.Sink = true
	stick.Enabled = false
	binding("GamepadBinding", action("Slide", stick)).KeyCode = SLIDE_STICK
	stick.Parent = script
	stickContext = stick
end

----------------------------------------------------------------------------------------------
-- Running (D-101). The device only asks; the server sets the speed (attribute "Sprinting" = heard).
----------------------------------------------------------------------------------------------
local wantRun = false
local askedAt = -math.huge

local function run(on: boolean)
	if wantRun ~= on then
		wantRun = on
		askedAt = -math.huge
	end
end

-- 10 times a second, from refresh(): stop when standing still, and ask again if an answer got lost.
local fullSince = 0
local stillSince = 0
local function refreshRun(c: Char?, now: number)
	local steer = if c then steering(c).Magnitude else 0
	if steer > 0.1 then
		stillSince = now
	elseif now - stillSince > 0.15 then
		run(false)
	end
	if prefersTouch() then
		if steer < 0.95 then
			fullSince = now
			if steer < 0.7 then
				run(false)
			end
		elseif now - fullSince >= M.touchSprintSeconds then
			run(true)
		end
	end
	if (player:GetAttribute("Sprinting") == true) ~= wantRun and now - askedAt > 0.5 then
		askedAt = now
		remote:FireServer(if wantRun then "SprintOn" else "SprintOff")
	end
end

local function hookRun()
	local lastTap = -math.huge
	-- (not "processed": Roblox's own walking has already used W)
	UserInputService.InputBegan:Connect(function(input)
		if busyWithUi() then
			return
		end
		if input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.Up then
			local now = os.clock()
			if now - lastTap <= M.sprintTapSeconds then
				stillSince = now
				run(true)
				refreshRun(char, now) -- ask at once
			end
			lastTap = now
		elseif input.KeyCode == Enum.KeyCode.ButtonL3 then
			stillSince = os.clock()
			run(not wantRun)
			refreshRun(char, os.clock())
		end
	end)
end

-- Roblox's own jump action fires once per press for Space, controller A and the phone jump button.
local function findJumpAction(): InputAction?
	for _, holder in ipairs({ StarterPlayer :: Instance, player:FindFirstChild("PlayerScripts") :: Instance }) do
		local module = holder and holder:FindFirstChild("PlayerModule")
		local contexts = module and module:FindFirstChild("InputContexts")
		local character = contexts and contexts:FindFirstChild("CharacterContext")
		local jump = character and character:FindFirstChild("JumpAction")
		if jump and jump:IsA("InputAction") then
			return jump
		end
	end
	return nil
end

local function hookJump(forceFallback: boolean?)
	local jump: InputAction? = nil
	if not forceFallback then
		for _ = 1, 20 do
			jump = findJumpAction()
			if jump then
				break
			end
			task.wait(0.25)
		end
	end
	if jump then
		jump.Pressed:Connect(onJump)
		return
	end
	-- Fallback when Roblox's player scripts do not use the Input Action System: the jump request.
	-- While the jump key is held the request repeats, so only a request after a pause is a press.
	UserInputService.JumpRequest:Connect(function()
		local now = os.clock()
		local fresh = now - lastJump > JUMP_REPEAT
		lastJump = now
		if fresh then
			onJump()
		end
	end)
end

----------------------------------------------------------------------------------------------
function MovementInput.Start(options: { jumpFallback: boolean? }?)
	if started or script:GetAttribute("Started") then
		return
	end
	started = true
	script:SetAttribute("Started", true)
	remote = Gameplay:WaitForChild("Remotes"):WaitForChild("Move") :: RemoteEvent
	buildGui()
	buildInput()
	task.spawn(hookJump, options and options.jumpFallback)
	hookRun()
	remote.OnClientEvent:Connect(onServer)
	player.CharacterAdded:Connect(bind)
	if player.Character then
		task.spawn(bind, player.Character)
	end
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			watchOther(other)
		end
	end
	Players.PlayerAdded:Connect(function(other)
		if other ~= player then
			watchOther(other)
		end
	end)
	RunService.PreSimulation:Connect(update)
	task.spawn(function()
		while true do
			refresh()
			refreshRun(char, os.clock())
			task.wait(0.1)
		end
	end)
end

-- Seconds until `kind` ("Dodge" | "Slide") may start again; 0 when ready. For the fight bar.
function MovementInput.Wait(kind: string): number
	local c = char
	return math.max(0, Rules.Wait(rules, kind, os.clock(), if c then context(c) else nil))
end

-- Same as pressing the key ("Dodge" | "Slide" | "Jump"); for the tutorial.
function MovementInput.Press(kind: string)
	if kind == "Jump" then
		onJump()
	elseif (KEYS :: any)[kind] then
		onPress(kind)
	end
end

return MovementInput
