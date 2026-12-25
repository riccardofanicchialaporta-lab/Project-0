--!strict
-- Stage 12 shared movement on the player's device: double jump, dodge (ground burst / air dash),
-- side jump and dash-jump. The move starts here at once and the server is told (remote "Move");
-- the server checks the same rules (shared MoveRules) and puts back anyone who goes further.
-- Start it once from GameplayClient:  require(script.Parent:WaitForChild("MovementInput")).Start()
--
-- Controls (COMBAT_DESIGN 7), through Roblox's Input Action System:
--   Jump / double jump: Space, controller A, the standard phone jump button (Roblox's JumpAction)
--   Dodge ("Dash" on screen):  Q, controller B, a phone button, in the direction you hold. Forward it
--       ends in a punch; sideways the body slides over, back it is a backflip, and you keep facing where
--       the camera looks (D-101, D-127)
--   Side dash: A twice or D twice, on the ground or in the air: the dodge to that side (D-104)
--   Run:   W twice (keep moving), press left stick, or push the phone stick all the way (D-101)
--   Dash-jump: Jump during a ground dodge
-- F (Block), 1 to 4 (the pet's attacks), 5 to 9 (seeds), R, I and P are left alone. Shift is shift lock (ShiftLock).
-- The keys are only taken while they can do something: not while a menu or panel has the
-- focus, not while knocked down (Q / B is then the Breakout) or stunned.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local UserInputService = game:GetService("UserInputService")

local Gameplay = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Gameplay:WaitForChild("Config")) :: any
local Rules = require(Gameplay:WaitForChild("Abilities"):WaitForChild("MoveRules"))
local Looks = require(script.Parent:WaitForChild("MoveLooks"))

local M = Config.Movement
local player = Players.LocalPlayer

local KEYS: { [string]: { keyboard: Enum.KeyCode, gamepad: Enum.KeyCode? } } = {
	Dodge = { keyboard = Enum.KeyCode.Q, gamepad = Enum.KeyCode.ButtonB },
}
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
	target: BasePart?, -- a dash forward goes to them and stops in front of them
	stopAt: number,
}
local MovementInput = {}
-- Set by the fight controls (D-127). Punch(dir): a dash forward began; shows the punch and gives the
-- way to go, who it goes to and how far from them it ends, or nil: only a dash. Drop: the punch is off.
MovementInput.Punch = nil :: ((dir: Vector3) -> (Vector3?, BasePart?, number?))?
MovementInput.Drop = nil :: (() -> ())?

local rules = Rules.New()
local char: Char? = nil
local active: Active? = nil
local remote: RemoteEvent
local started = false

local gui: ScreenGui
local hintLabel: TextLabel
local buttons: { [string]: TextButton } = {}
local dashIcon: any
local UiKit = require(script.Parent:WaitForChild("UiKit")) :: any
local Icons = require(script.Parent:WaitForChild("Icons")) :: any
local hintStamp = 0
local lastJump = 0
local movesContext: InputContext

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function prefersTouch(): boolean
	return (UserInputService :: any).PreferredInput == (Enum :: any).PreferredInput.Touch
end

----------------------------------------------------------------------------------------------
-- Looks only: a short trail here; leans, flips, rings and poses in MoveLooks
----------------------------------------------------------------------------------------------
-- Thin lines of wind behind the body. (One tall trail showed as a white sheet, D-127.)
local LINES = { { 0.15, 1.35, 0.16 }, { -0.55, 0.35, 0.12 }, { 0.6, -0.5, 0.12 }, { -0.2, -1.6, 0.16 } } -- across, up, thick
local lineStamp: { [BasePart]: number } = setmetatable({}, { __mode = "k" }) :: any
local function showTrail(root: BasePart)
	local lines = root:FindFirstChild("MoveLines")
	if not lines then
		local folder = Instance.new("Folder")
		folder.Name = "MoveLines"
		for _, line in ipairs(LINES) do
			local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
			top.Name, bottom.Name = "MoveLineTop", "MoveLineBottom"
			top.Position = Vector3.new(line[1], line[2] + line[3] / 2, 0)
			bottom.Position = Vector3.new(line[1], line[2] - line[3] / 2, 0)
			top.Parent, bottom.Parent = root, root
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1 = top, bottom
			trail.Lifetime = 0.22
			trail.LightEmission = 0.8
			trail.FaceCamera = true
			trail.Color = ColorSequence.new(Color3.fromRGB(235, 245, 255))
			trail.Transparency = NumberSequence.new(0.25, 1)
			trail.WidthScale = NumberSequence.new(1, 0)
			trail.Enabled = false
			trail.Parent = folder
		end
		folder.Parent = root
		lines = folder
	end
	local stamp = os.clock()
	lineStamp[root] = stamp
	local function set(on: boolean)
		for _, trail in ipairs((lines :: Instance):GetChildren()) do
			if trail:IsA("Trail") then
				trail.Enabled = on
			end
		end
	end
	set(true)
	task.delay(M.trailSeconds, function()
		if root.Parent and lineStamp[root] == stamp then
			set(false)
		end
	end)
end

-- "forward" | "back" | "side": a move seen from where the body looks.
local function wayOf(look: Vector3, dir: Vector3): string
	local l = flat(look)
	local dot = if l.Magnitude > 0.01 then l.Unit:Dot(dir) else 1
	return if dot > 0.5 then "forward" elseif dot < -0.5 then "back" else "side"
end

-- The same with left and right apart: "F" | "B" | "L" | "R".
local function sideOf(look: Vector3, dir: Vector3): string
	local way = wayOf(look, dir)
	if way == "side" then
		return if look:Cross(Vector3.yAxis):Dot(dir) > 0 then "R" else "L"
	end
	return if way == "back" then "B" else "F"
end

-- flips: a dash back and the dash-jump
local function showMove(model: Model, kind: string, dir: Vector3, flips: boolean, look: Vector3?)
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		if kind ~= "DoubleJump" then
			showTrail(root)
		end
		Looks.Show(model, kind, dir, flips, look)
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

-- After a side dash the body keeps looking ahead until it stands up straight again; only then it turns
-- the way you walk. (Turning while it still leaned over looked like a dive, D-127.)
local WALL_STUDS = 2.2 -- from the middle of the body; a frame of a dash is about 1.3
local TURN_AFTER = 0.16
local turnAt = 0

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
	local along = a.face:Dot(a.dir)
	if a.kind == "Dodge" and ((not stop and math.abs(along) < 0.6) or a.target) then
		c.hold.Enabled = true -- (a dash to somebody: facing them until the punch has landed)
		turnAt = os.clock() + TURN_AFTER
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

-- The punch of a dash that is stopped or jumped out of does not come.
local function dropPunch()
	local drop = MovementInput.Drop
	if drop then
		drop()
	end
end

-- toward: the side of a side dash; nil: where the player steers. Returns the way for the server.
local function begin(kind: string, c: Char, ctx: Rules.Context, now: number, toward: Vector3?): string?
	if kind == "DoubleJump" then
		if active then
			finish()
		end
		local v = c.root.AssemblyLinearVelocity
		c.root.AssemblyLinearVelocity = Vector3.new(v.X, math.sqrt(2 * workspace.Gravity * M.doubleJump.height), v.Z)
		showMove(c.model, kind, wishDir(c), true)
		return nil
	end
	local dir: Vector3
	local previous = active
	if kind == "DashJump" and previous then
		dir = previous.dir
	else
		dir = toward or wishDir(c)
	end
	local a: Active
	local face = dir
	local way = "N"
	local target: BasePart?, stopAt: number = nil, 0
	if kind == "Dodge" then
		-- Back and sideways you keep looking where the camera looks. With no direction held it goes
		-- forward, where the body looks.
		local camera = workspace.CurrentCamera
		local ahead = if camera then flat(camera.CFrame.LookVector) else Vector3.zero
		if (toward or steering(c).Magnitude > 0.1) and ahead.Magnitude > 0.01 and wayOf(ahead, dir) ~= "forward" then
			face = ahead.Unit
			way = sideOf(face, dir)
			if way == "B" and ctx.grounded then
				local v = c.root.AssemblyLinearVelocity
				c.root.AssemblyLinearVelocity = Vector3.new(v.X, M.dodge.hopUp, v.Z)
			end
		end
		a = { kind = kind, dir = dir, face = face, startedAt = now, seconds = M.dodge.seconds, from = M.dodge.speed, to = M.dodge.speed, air = not ctx.grounded, stopAt = 0 }
	else
		dropPunch()
		a = { kind = kind, dir = dir, face = face, startedAt = now, seconds = M.dashJump.seconds, from = M.dashJump.speed, to = M.dashJump.speed, air = false, stopAt = 0 }
	end
	showMove(c.model, kind, dir, way == "B" or kind == "DashJump", face)
	local punch = MovementInput.Punch
	if kind == "Dodge" and way == "N" and punch then
		local aim: Vector3?, stop: number? = nil, nil
		aim, target, stop = punch(dir)
		if aim then
			way = "F"
			a.dir, a.face, a.target, a.stopAt = aim, aim, target, stop or stopAt
		end
	end
	active = a
	drive(c, a, a.from)
	return way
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
	if kind == "Dodge" and reason == "carrying" then -- jump presses stay quiet
		hint("You can't dash while carrying a crop")
	end
end

----------------------------------------------------------------------------------------------
-- Starting moves
----------------------------------------------------------------------------------------------
local function try(kind: string, toward: Vector3?): boolean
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
	remote:FireServer(kind, begin(kind, c, ctx, now, toward))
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

-- A wall right ahead. Pushed into it at full force the body bounced back and spun round (D-127), so a
-- move ends there. Slopes are fine; so is a step low enough to walk up.
local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
wallParams.RespectCanCollide = true
local function wallAhead(c: Char, a: Active): boolean
	wallParams.FilterDescendantsInstances = { c.model }
	local at = c.root.Position + Vector3.new(0, -0.3, 0)
	local hit = workspace:Blockcast(CFrame.lookAt(at, at + a.dir), Vector3.new(1.6, 3.2, 0.4), a.dir * WALL_STUDS, wallParams)
	return hit ~= nil and math.abs(hit.Normal.Y) < 0.5
end

-- A dash forward with somebody ahead keeps going to them and stops in front of them.
local function follow(c: Char, a: Active): boolean -- true: there
	local target = a.target
	if not target or not target.Parent then
		return false
	end
	local to = flat(target.Position - c.root.Position)
	if to.Magnitude <= a.stopAt then
		return true
	end
	a.dir, a.face = to.Unit, to.Unit
	return false
end

-- A twice or D twice: a dodge to that side of the screen, on the ground or in the air.
local function sideJump(side: number)
	local camera = workspace.CurrentCamera
	local right = if camera then flat(camera.CFrame.RightVector) else Vector3.zero
	if right.Magnitude > 0.01 and movesContext.Enabled and not busyWithUi() then
		try("Dodge", right.Unit * side)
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
		if a and a.kind == "Dodge" and not a.air then
			try("DashJump")
		end
	else
		try("DoubleJump")
	end
end

local function update()
	local now = os.clock()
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
		if c.hold.Enabled and (now >= turnAt or player:GetAttribute("Stunned") == true or player:GetAttribute("Downed") == true) then
			c.hold.Enabled = false
		end
		return
	end
	local t = now - a.startedAt
	if player:GetAttribute("Downed") == true or player:GetAttribute("Stunned") == true then
		finish(true) -- knocked down or stunned: the move ends on the spot
	elseif t >= a.seconds or not canMove(c) or (a.kind ~= "Dodge" and player:GetAttribute("CarryingFrom") ~= nil) then
		finish() -- (a carrier may dodge, but not dash-jump)
	elseif follow(c, a) or wallAhead(c, a) then
		finish(true)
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
		if kind == "Dodge" then
			dropPunch()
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
			local kind: string?, flip: string? = nil, nil
			if type(value) == "string" then
				kind, flip = string.match(value, "^(%a+):%d+:?(%a*)")
			end
			local root = model:FindFirstChild("HumanoidRootPart")
			local hum = model:FindFirstChildOfClass("Humanoid")
			if not kind or not root or not root:IsA("BasePart") or not hum then
				return
			end
			local look = flat(root.CFrame.LookVector)
			look = if look.Magnitude > 0.01 then look.Unit else -Vector3.zAxis
			local right = look:Cross(Vector3.yAxis)
			local dir = if flip == "B" then -look elseif flip == "R" then right elseif flip == "L" then -right else look
			showMove(model, kind, dir, flip == "B" or kind == "DashJump", look)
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

	for _, name in ipairs({ "Dodge" }) do
		local button = Instance.new("TextButton")
		button.Name = name
		button.Text = ""
		button.Size = UDim2.fromOffset(M.touchButtonSize, M.touchButtonSize)
		button.BackgroundColor3 = UiKit.INK
		button.BackgroundTransparency = 0.35
		dashIcon = Icons.Make(button, "run", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(38, 38) })
		button.Visible = false
		button.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = button
		local stroke = Instance.new("UIStroke")
		stroke.Color = UiKit.LINE
		stroke.Thickness = 1
		stroke.Parent = button
		UiKit.Dress(button)
		buttons[name] = button
	end
	gui.Parent = player:WaitForChild("PlayerGui")
end

-- Dodge sits left of Roblox's jump button.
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
	else
		buttons.Dodge.Position = UDim2.new(1, -95 - size - gap, 1, -20 - size)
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
	movesContext.Enabled = not blocked
	buttons.Dodge.Visible = touch and not blocked
	if not touch or not c or not ctx then
		return
	end
	layoutButtons()
	local dodgeReady = Rules.Check(rules, "Dodge", now, ctx)
	buttons.Dodge.BackgroundTransparency = if dodgeReady then 0.35 else 0.75
	dashIcon.ImageTransparency = if dodgeReady then 0 else 0.5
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
	moves.Sink = true -- Q and B belong to these moves while this context is on
	for name, keys in pairs(KEYS) do
		local made = action(name, moves)
		binding("KeyboardBinding", made).KeyCode = keys.keyboard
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
	local lastSide: { [Enum.KeyCode]: number } = {}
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
		elseif input.KeyCode == Enum.KeyCode.A or input.KeyCode == Enum.KeyCode.D then
			local now = os.clock()
			local other = if input.KeyCode == Enum.KeyCode.A then Enum.KeyCode.D else Enum.KeyCode.A
			lastSide[other] = nil -- left, right, left is dodging about, not a double tap
			if now - (lastSide[input.KeyCode] or -math.huge) <= M.sideTapSeconds then
				lastSide[input.KeyCode] = nil
				sideJump(if input.KeyCode == Enum.KeyCode.A then -1 else 1)
			else
				lastSide[input.KeyCode] = now
			end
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
	Looks.Start()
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

-- Seconds until `kind` ("Dodge") may start again; 0 when ready. For the fight bar.
function MovementInput.Wait(kind: string): number
	local c = char
	return math.max(0, Rules.Wait(rules, kind, os.clock(), if c then context(c) else nil))
end

-- Same as pressing the key ("Dodge" | "Jump" | "SideLeft" | "SideRight"); for the tutorial and tests.
function MovementInput.Press(kind: string)
	if kind == "Jump" then
		onJump()
	elseif kind == "SideLeft" or kind == "SideRight" then
		sideJump(if kind == "SideLeft" then -1 else 1)
	elseif (KEYS :: any)[kind] then
		onPress(kind)
	end
end

return MovementInput
