--!strict
-- Stage 13 combat on the player's device: the entry point (COMBAT_DESIGN.md, combat contract).
-- Start it once from GameplayClient:
--     require(script.Parent.Combat.CombatClient).Start({ preferredInput = ..., panels = Panels, ... })
-- It joins three parts:  CombatInput (controls)  CombatHud (bars, buttons, lessons)  CombatFx (effects).
--
-- Display and requests only. The server decides every hit, block, cooldown and reward; this
-- file reads what the server says (remotes CombatState and CombatFx, player attributes
-- Health, MaxHealth, InCombat, Downed, Blocking, BattlePet, InvulnerableUntil) and sends the
-- player's presses with the Combat remote.
--
-- Everything here is optional: on a server without the Combat remotes it warns once and does
-- nothing, and the rest of the game keeps working (Panels keeps its own "hit the thief").
--
-- Where controls are live (checked about 10 times a second while fighting, else 2 to 3):
--   Strike:                 in a fight, in the test yard, in the Wilds, or with a thief nearby
--   Block, Pet move, Moon:  in a fight, in the test yard or in the Wilds
--   Breakout:               only while knocked down
--   The bars show in a fight and in the yard only.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Gameplay = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Gameplay:WaitForChild("Config")) :: any

local Fx = require(script.Parent:WaitForChild("CombatFx"))
local Hud = require(script.Parent:WaitForChild("CombatHud"))
local Input = require(script.Parent:WaitForChild("CombatInput"))

local C: any = Config.Combat or {}
local M: any = Config.Movement or {}

local Combat = {}

type Rect = { x1: number, x2: number, z1: number, z2: number }

local started = false
local ready = false
local active = false -- something combat-related is on screen: check often
local wasHud = false
local recentUntil = 0 -- os.clock: an effect that involved me keeps the controls live this long
local dodgeReadyAt = 0 -- server time
local thiefNear: (() -> boolean)? = nil
local tutorialActive: (() -> boolean)? = nil

-- What the server last said (CombatState). Times are workspace:GetServerTimeNow() seconds.
local state = {
	health = 110,
	maxHealth = 110,
	inCombat = false,
	blocking = false,
	downUntil = 0,
	immuneUntil = 0,
	petMoveReadyAt = 0,
	breakoutReadyAt = 0,
	bond = 0,
	moonbondUntil = 0,
	ultimateReady = false,
	class = "Balanced",
	pet = "",
	comboStep = 0,
}

local view: Hud.View = {
	show = false,
	strike = false,
	thiefNear = false,
	carrying = false,
	health = 110,
	maxHealth = 110,
	bond = 0,
	moonReady = false,
	moonActive = false,
	moonLeft = 0,
	ultimateReady = false,
	dodgeWait = 0,
	slideWait = 0,
	petWait = 0,
	hasPet = false,
	blocking = false,
	downed = false,
	breakoutReady = true,
}

-- The movement system's own cooldowns (dodge, slide) for the fight bar; 0 if it is missing.
local movement: any = nil
local function moveWait(kind: string): number
	if not movement then
		local module = script.Parent.Parent:FindFirstChild("MovementInput")
		local ok, m = pcall(function()
			return if module then require(module) :: any else nil
		end)
		movement = if ok and m then m else false
	end
	if movement and movement.Wait then
		local ok, w = pcall(movement.Wait, kind)
		if ok and type(w) == "number" and w == w then
			return w
		end
	end
	return 0
end

local function num(v: any, fallback: number): number
	if type(v) == "number" and v == v and math.abs(v) ~= math.huge then
		return v
	end
	return fallback
end

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

-- The device in use: "KeyboardAndMouse", "Gamepad" or "Touch" (never TouchEnabled).
local function ownPreferredInput(): string
	local ok, kind = pcall(function(): string
		local value = (UserInputService :: any).PreferredInput
		local kinds = (Enum :: any).PreferredInput
		if value == kinds.Touch then
			return "Touch"
		elseif value == kinds.Gamepad then
			return "Gamepad"
		end
		return "KeyboardAndMouse"
	end)
	if ok and type(kind) == "string" then
		return kind
	end
	return "KeyboardAndMouse"
end
local preferredInput: () -> string = ownPreferredInput

----------------------------------------------------------------------------------------------
-- Where am I? The same rectangles as the server's Zones module, used only to decide which
-- controls and bars to show. Whether a hit counts is always the server's decision.
----------------------------------------------------------------------------------------------
local wildsRects: { Rect } = {}
local zonesAt = -math.huge
local zoneInterval = 5
local yardModel: Model? = nil
local yardCFrame: CFrame? = nil
local yardSize = Vector3.zero
local dummies: { Model } = {}
local dummiesAt = -math.huge

local function rectOf(part: BasePart): Rect
	local cf, size = part.CFrame, part.Size
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	local hx = (math.abs(r.X) * size.X + math.abs(u.X) * size.Y + math.abs(l.X) * size.Z) / 2
	local hz = (math.abs(r.Z) * size.X + math.abs(u.Z) * size.Y + math.abs(l.Z) * size.Z) / 2
	return { x1 = cf.X - hx, x2 = cf.X + hx, z1 = cf.Z - hz, z2 = cf.Z + hz }
end

local function readZones(nowClock: number)
	zonesAt = nowClock
	local rects: { Rect } = {}
	local map = workspace:FindFirstChild("NightgardenMap")
	if map then
		for _, child in ipairs(map:GetChildren()) do
			if string.find(child.Name, "Wilds", 1, true) then
				for _, d in ipairs(child:GetDescendants()) do
					if d:IsA("BasePart") and string.sub(d.Name, 1, 11) == "CombatZone_" then
						table.insert(rects, rectOf(d))
					end
				end
			end
		end
	end
	local fromMap = #rects > 0
	if not fromMap then
		local z: any = C.zones or {}
		local i, o = num(z.wildsInner, 560), num(z.wildsOuter, 630)
		rects = {
			{ x1 = -o, x2 = o, z1 = -o, z2 = -i },
			{ x1 = -o, x2 = o, z1 = i, z2 = o },
			{ x1 = -o, x2 = -i, z1 = -i, z2 = i },
			{ x1 = i, x2 = o, z1 = -i, z2 = i },
		}
	end
	wildsRects = rects

	local yardName = if C.yard and type(C.yard.modelName) == "string" then C.yard.modelName else "CombatTestYard"
	local found = workspace:FindFirstChild(yardName)
	if found and found:IsA("Model") then
		yardModel = found
		local cf, size = found:GetBoundingBox()
		yardCFrame, yardSize = cf, size
	else
		yardModel = nil
		yardCFrame = nil
	end
	zoneInterval = if fromMap and yardModel then 30 else 5
end

local function inWilds(p: Vector3): boolean
	for _, r in ipairs(wildsRects) do
		if p.X >= r.x1 and p.X <= r.x2 and p.Z >= r.z1 and p.Z <= r.z2 then
			return true
		end
	end
	return false
end

local function inYard(p: Vector3): boolean
	local cf = yardCFrame
	if not cf then
		return false
	end
	local l = cf:PointToObjectSpace(p)
	return math.abs(l.X) <= yardSize.X / 2 and math.abs(l.Z) <= yardSize.Z / 2 and l.Y > -yardSize.Y / 2 - 6 and l.Y < yardSize.Y / 2 + 60
end

-- Training dummies (for the aim help): models in the yard, or tagged or named as dummies.
local function readDummies(nowClock: number)
	dummiesAt = nowClock
	local list: { Model } = {}
	local seen: { [Instance]: boolean } = {}
	local function consider(inst: Instance, byName: boolean)
		if not inst:IsA("Model") or seen[inst] or Players:GetPlayerFromCharacter(inst) then
			return
		end
		if inst:FindFirstChildOfClass("Humanoid") or (byName and string.find(string.lower(inst.Name), "dummy", 1, true)) then
			seen[inst] = true
			table.insert(list, inst)
		end
	end
	for _, tagged in ipairs(CollectionService:GetTagged("CombatDummy")) do
		consider(tagged, false)
	end
	for _, tagged in ipairs(CollectionService:GetTagged("CombatGuardian")) do -- Stage 14
		if tagged:IsA("Model") and not seen[tagged] and tagged:GetAttribute("GuardOf") ~= player.UserId then
			seen[tagged] = true
			table.insert(list, tagged)
		end
	end
	local yard = yardModel
	if yard then
		for _, d in ipairs(yard:GetDescendants()) do
			consider(d, true)
		end
	end
	for _, child in ipairs(workspace:GetChildren()) do
		if string.find(string.lower(child.Name), "dummy", 1, true) then
			consider(child, true)
		end
	end
	dummies = list
end

-- Who could be hit right now: other standing players and dummies close by (aim help only).
local function targets(): { BasePart }
	local out: { BasePart } = {}
	local mine = player.Character
	local myRoot = mine and mine:FindFirstChild("HumanoidRootPart")
	if not myRoot or not myRoot:IsA("BasePart") then
		return out
	end
	local origin = myRoot.Position
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other:GetAttribute("Downed") ~= true then
			local character = other.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and (root.Position - origin).Magnitude <= 14 then
				table.insert(out, root)
			end
		end
	end
	for _, dummy in ipairs(dummies) do
		if dummy.Parent then
			local root: any = dummy:FindFirstChild("HumanoidRootPart") or dummy.PrimaryPart or dummy:FindFirstChildWhichIsA("BasePart")
			if root and root:IsA("BasePart") and (root.Position - origin).Magnitude <= 14 then
				table.insert(out, root)
			end
		end
	end
	return out
end

----------------------------------------------------------------------------------------------
-- What the server says about me
----------------------------------------------------------------------------------------------
local function isDowned(): boolean
	local attribute = player:GetAttribute("Downed")
	if type(attribute) == "boolean" then
		return attribute
	end
	return state.downUntil > serverNow()
end

local function petId(): string
	local pet = state.pet
	if pet == "" then
		local attribute = player:GetAttribute("BattlePet")
		if type(attribute) == "string" then
			pet = attribute
		end
	end
	return pet
end

local function hasPet(): boolean
	local pet = petId()
	return pet ~= "" and string.lower(pet) ~= "none"
end

local function moonUsable(): boolean
	local moonActive = state.moonbondUntil > serverNow()
	return (not moonActive and state.bond >= 0.999) or (moonActive and state.ultimateReady)
end

local function strikeGap(): number
	local classes: any = C.classes
	local class = classes and classes[state.class]
	return num(class and class.interval, 0.25)
end

----------------------------------------------------------------------------------------------
-- The check: which controls are live, and what the HUD shows
----------------------------------------------------------------------------------------------
local function refresh()
	if not ready then
		return
	end
	local nowClock = os.clock()
	local now = serverNow()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local position: Vector3? = if root and root:IsA("BasePart") then root.Position else nil

	if nowClock - zonesAt > zoneInterval then
		readZones(nowClock)
	end
	local yard = position ~= nil and inYard(position)
	local wilds = position ~= nil and inWilds(position)
	-- a Guardian close by that is not mine: I may have to fight it, so the controls are live
	local guardianNear = false
	if position then
		for _, tagged in ipairs(CollectionService:GetTagged("CombatGuardian")) do
			local body = tagged:IsA("Model") and tagged.PrimaryPart
			if body and tagged:GetAttribute("GuardOf") ~= player.UserId and (body.Position - position).Magnitude <= 45 then
				guardianNear = true
				break
			end
		end
	end
	if (yard and nowClock - dummiesAt > 5) or (guardianNear and nowClock - dummiesAt > 1) then
		readDummies(nowClock)
	end

	local fighting = player:GetAttribute("InCombat") == true or state.inCombat or nowClock < recentUntil
	local downed = isDowned()
	local carrying = player:GetAttribute("CarryingFrom") ~= nil
	local near = false
	local nearCheck = thiefNear
	if nearCheck then
		near = nearCheck() == true
	end
	-- the owner whose farm is raided can fight too (Panels sets this while the raid is on)
	local raided = player:GetAttribute("FarmRaided") == true
	local hudOn = fighting or yard or guardianNear
	local fightControls = fighting or yard or wilds or guardianNear or raided
	local strikeOn = fightControls or near

	Input.SetMode(strikeOn and not downed, fightControls and not downed, downed)

	local moonActive = state.moonbondUntil > now
	view.show = hudOn
	view.strike = strikeOn and not downed
	view.thiefNear = near
	view.carrying = carrying
	view.health = state.health
	view.maxHealth = state.maxHealth
	view.bond = state.bond
	view.moonActive = moonActive
	view.moonLeft = math.max(0, state.moonbondUntil - now)
	view.moonReady = not moonActive and state.bond >= 0.999
	view.ultimateReady = state.ultimateReady
	view.dodgeWait = math.max(0, dodgeReadyAt - now, moveWait("Dodge"))
	view.slideWait = moveWait("Slide")
	view.petWait = math.max(0, state.petMoveReadyAt - now)
	view.hasPet = hasPet()
	view.blocking = state.blocking or player:GetAttribute("Blocking") == true or Input.IsBlocking()
	view.downed = downed
	view.breakoutReady = now >= state.breakoutReadyAt
	Hud.Render(view)

	-- First-time lessons (TUTORIAL.md "Stealing, defending and fighting"); once per session.
	local guide = tutorialActive
	local guideBusy = guide ~= nil and guide() == true
	if not guideBusy then
		if hudOn and not wasHud then
			Hud.Lesson("combo")
		end
		if view.moonReady and view.hasPet then
			Hud.Lesson("moonbond")
		end
	end
	if downed and view.breakoutReady then
		Hud.Lesson("breakout", true)
	end
	wasHud = hudOn
	active = strikeOn or downed
end

local function refreshSafely()
	local ok, err = pcall(refresh)
	if not ok then
		warn("[Combat] check failed: " .. tostring(err))
	end
end

local function onState(s: any)
	if type(s) ~= "table" then
		return
	end
	state.maxHealth = math.max(1, num(s.maxHealth, state.maxHealth))
	state.health = math.clamp(num(s.health, state.health), 0, state.maxHealth)
	if type(s.inCombat) == "boolean" then
		state.inCombat = s.inCombat
	end
	if type(s.blocking) == "boolean" then
		state.blocking = s.blocking
	end
	state.downUntil = num(s.downUntil, 0)
	state.immuneUntil = num(s.immuneUntil, 0)
	state.petMoveReadyAt = num(s.petMoveReadyAt, 0)
	state.breakoutReadyAt = num(s.breakoutReadyAt, 0)
	state.bond = math.clamp(num(s.bond, state.bond), 0, 1)
	state.moonbondUntil = num(s.moonbondUntil, 0)
	state.ultimateReady = s.ultimateReady == true
	if type(s.class) == "string" then
		state.class = s.class
	end
	state.pet = if type(s.pet) == "string" then s.pet else ""
	if type(s.comboStep) == "number" then
		state.comboStep = num(s.comboStep, 0)
		Input.SyncStep(state.comboStep)
	end
	refreshSafely()
end

local function onHealthAttribute()
	state.maxHealth = math.max(1, num(player:GetAttribute("MaxHealth"), state.maxHealth))
	state.health = math.clamp(num(player:GetAttribute("Health"), state.health), 0, state.maxHealth)
end

local function onFxEvent(name: string)
	if name == "involved" then
		recentUntil = os.clock() + num(C.hudSeconds, 8)
		active = true
	elseif name == "gotHit" then
		Hud.Lesson("block")
	elseif name == "blocked" then
		Hud.Lesson("slam")
	elseif name == "downed" then
		Hud.Lesson("breakout", true)
	end
end

----------------------------------------------------------------------------------------------
-- Start
----------------------------------------------------------------------------------------------
local function begin(ctx: any, combat: RemoteEvent, fxRemote: Instance?, stateRemote: Instance?)
	if type(ctx) == "table" then
		if type(ctx.preferredInput) == "function" then
			preferredInput = ctx.preferredInput
		end
		if type(ctx.tutorialActive) == "function" then
			tutorialActive = ctx.tutorialActive
		end
	end

	local pets: any = C.pets or {}
	local ultimates: any = C.ultimates or {}
	local petMoves: any = C.petMoves or {}
	Fx.Init({
		onWarn = Hud.Warn,
		onFlash = Hud.Flash,
		onEvent = onFxEvent,
		petColor = function(id: string): Color3?
			local pet = pets[id]
			if pet and typeof(pet.color) == "Color3" then
				return pet.color:Lerp(Color3.new(1, 1, 1), 0.35) -- brighter, so the glow reads at night
			end
			return nil
		end,
		ultimateWindup = function(id: string): number?
			local pet = pets[id]
			local ultimate = pet and ultimates[pet.ultimate]
			return if ultimate and type(ultimate.windup) == "number" then ultimate.windup else nil
		end,
		moveName = function(id: string): string?
			id = string.gsub(id, "^ult:", "")
			local def = petMoves[id] or ultimates[id]
			return if def and type(def.name) == "string" then def.name else nil
		end,
	})
	if type(C.slam) == "table" then
		Fx.Timing.slam = num(C.slam.windup, Fx.Timing.slam)
	end
	if type(C.dashStrike) == "table" then
		Fx.Timing.dash = num(C.dashStrike.windup, Fx.Timing.dash)
	end
	Fx.Timing.strike = num(C.firstHitWindup, Fx.Timing.strike)
	Fx.Timing.finisher = Fx.Timing.strike

	local buttons = Hud.Init({
		preferredInput = function(): string
			return preferredInput()
		end,
		shakeOn = true,
		onShake = Fx.SetShake,
		moonSeconds = if type(C.moonbond) == "table" then num(C.moonbond.seconds, 8) else 8,
	})

	local inputOk = Input.Init({
		combat = combat,
		legacyStrike = nil,
		strikeGap = strikeGap,
		finisherWait = num(C.finisherRecovery, 0.45),
		comboReset = num(C.comboResetSeconds, 0.9),
		aimDegrees = if type(C.hit) == "table" then num(C.hit.aimHelpDegrees, 35) else 35,
		buttons = buttons,
		preferredInput = function(): string
			return preferredInput()
		end,
		targets = targets,
		carrying = function(): boolean
			return player:GetAttribute("CarryingFrom") ~= nil
		end,
		downed = isDowned,
		petReady = function(): (boolean, boolean)
			return hasPet(), serverNow() >= state.petMoveReadyAt
		end,
		moonReady = moonUsable,
		breakoutReady = function(): boolean
			return serverNow() >= state.breakoutReadyAt
		end,
		onStrike = Fx.LocalWindup,
		onBlock = Fx.LocalBlock,
		note = Hud.Note,
	})

	-- Panels hands its "hit the thief" button and its thief check over: one strike input.
	local panels = if type(ctx) == "table" then ctx.panels else nil
	if inputOk and type(panels) == "table" and type(panels.HandOffStrike) == "function" then
		local ok, hand = pcall(panels.HandOffStrike)
		if ok and type(hand) == "table" then
			if type(hand.isNear) == "function" then
				thiefNear = hand.isNear
			end
			if typeof(hand.button) == "Instance" and hand.button:IsA("GuiButton") then
				Input.AdoptStrikeButton(hand.button)
			end
		end
	end

	if fxRemote and fxRemote:IsA("RemoteEvent") then
		fxRemote.OnClientEvent:Connect(function(fx: any)
			local ok, err = pcall(Fx.OnServer, fx)
			if not ok then
				warn("[Combat] effect failed: " .. tostring(err))
			end
		end)
	else
		warn("[Combat] this server has no CombatFx remote: hits will show no effects")
	end
	if stateRemote and stateRemote:IsA("RemoteEvent") then
		stateRemote.OnClientEvent:Connect(onState)
	else
		warn("[Combat] this server has no CombatState remote: bars use attributes only")
	end

	onHealthAttribute()
	player:GetAttributeChangedSignal("Health"):Connect(onHealthAttribute)
	player:GetAttributeChangedSignal("MaxHealth"):Connect(onHealthAttribute)
	for _, name in ipairs({ "InCombat", "Downed", "Blocking", "CarryingFrom" }) do
		player:GetAttributeChangedSignal(name):Connect(refreshSafely)
	end
	-- The movement system sets InvulnerableUntil when a dodge is approved: the dodge is ready
	-- again one cooldown after it began.
	player:GetAttributeChangedSignal("InvulnerableUntil"):Connect(function()
		local value = player:GetAttribute("InvulnerableUntil")
		if type(value) == "number" and value == value then
			local dodge: any = M.dodge or {}
			dodgeReadyAt = value - num(dodge.invulnerableSeconds, 0.15) + num(dodge.cooldown, 2.5)
		end
	end)
	player.CharacterAdded:Connect(function()
		Fx.Reset()
		Input.Reset()
		recentUntil = 0
		refreshSafely()
	end)

	ready = true
	task.spawn(function()
		local warned = false -- report a fault once, not ten times a second
		while true do
			local ok, err = pcall(refresh)
			if not ok and not warned then
				warned = true
				warn("[Combat] check failed: " .. tostring(err))
			end
			task.wait(if active then 0.1 else 0.4)
		end
	end)
end

function Combat.Start(ctx: any)
	if started then
		return
	end
	started = true
	task.spawn(function()
		local remotes = Gameplay:WaitForChild("Remotes", 15)
		local combat = remotes and remotes:WaitForChild("Combat", 10)
		if not remotes or not combat or not combat:IsA("RemoteEvent") then
			warn("[Combat] this server has no Combat remote: fight controls stay off")
			return
		end
		local fxRemote = remotes:WaitForChild("CombatFx", 3)
		local stateRemote = remotes:WaitForChild("CombatState", 3)
		local ok, err = pcall(begin, ctx, combat, fxRemote, stateRemote)
		if not ok then
			warn("[Combat] did not start: " .. tostring(err))
		end
	end)
end

-- The device changed (GameplayClient may call this; the HUD also notices by itself).
function Combat.OnInput()
	if ready then
		Hud.Layout()
		refreshSafely()
	end
end

-- Same as pressing / releasing a control ("Strike" | "Block" | "PetMove" | "Moonbond" |
-- "Breakout"); for the tutorial and tests. Works only while that control is live.
function Combat.Press(name: string, down: boolean?)
	if ready then
		Input.Press(name, down)
	end
end

-- For tests: what the client believes right now (read only).
function Combat.Debug(): any
	return { ready = ready, active = active, state = table.clone(state), view = table.clone(view) }
end

return Combat
