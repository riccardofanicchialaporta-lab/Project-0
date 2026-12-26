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
--   Strike:                 everywhere (D-104), not while carrying a crop outside a fight. In the hub
--                           it hits nobody (attribute "CombatSafe")
--   Block, Pet move, Moon:  in a fight, in the test yard or in the Wilds
--   Breakout:               only while knocked down
--   The bars show in a fight and in the yard only.
-- While they show, the player attribute "InFight" is true on this device: the farm HUD, cards and
-- popups stay away (FightScreen).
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
local Crowd = require(script.Parent:WaitForChild("CourtCrowd"))
local ClientSettings = require(script.Parent.Parent:WaitForChild("ClientSettings"))

local C: any = Config.Combat or {}
local M: any = Config.Movement or {}

local Combat = {}

local TARGET_SECONDS = 6 -- the enemy's bar stays this long after the last hit between us
local COMBO_SECONDS = 3
local MET_SECONDS = 10 -- a hit between us in the last seconds: the server lets us fight
local LEAVE_SECONDS = 1.5 -- the fight screen counts as over this long after the bars go
local TIERS = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6 }

type Rect = { x1: number, x2: number, z1: number, z2: number }

local started = false
local ready = false
local active = false -- something combat-related is on screen: check often
local wasHud = false
local stepping = false -- a punch at nobody takes a small step: only where fighting goes on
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
	attackReadyAt = { 0, 0, 0 },
	breakoutReadyAt = 0,
	bond = 0,
	ultimateReady = false,
	class = "Balanced",
	pet = "",
	comboStep = 0,
}

-- The last enemy, my combo, and who flies after my uppercut (from the CombatFx messages).
local enemy: { who: Instance, model: Model?, at: number }? = nil
local risen: { model: Model, untilTime: number }? = nil
local met: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any -- forgetting one is harmless
local barsGoneAt = 0 -- os.clock when the bars went; 0: they show, or it is all over

-- (any: the HUD's View type has more optional fields than are set here)
local view: any = {
	show = false,
	strike = false,
	thiefNear = false,
	carrying = false,
	health = 110,
	maxHealth = 110,
	bond = 0,
	ultimateReady = false,
	attacks = false,
	petId = "",
	attackWaits = { 0, 0, 0 },
	dodgeWait = 0,
	blocking = false,
	downed = false,
	breakoutReady = true,
	target = nil, -- { name, health, maxHealth, pet?, model? }
	combo = nil, -- { hits, damage, at }
	bloomOpen = false,
}

-- The movement system's own cooldown (dodge) for the fight bar; 0 if it is missing.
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

-- The fighting clips; nil if the module is missing.
local animsModule: any = nil
local function anims(): any
	if animsModule == nil then
		local module = script.Parent.Parent:FindFirstChild("CharacterAnims")
		local ok, m = pcall(function()
			return if module then require(module) :: any else nil
		end)
		animsModule = if ok and m then m else false
	end
	return if animsModule then animsModule else nil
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

-- Everybody close by who can fight: other players, dummies and Guardians that are not mine.
local function around(range: number): { Fx.Target }
	local out: { Fx.Target } = {}
	local mine = player.Character
	local myRoot = mine and mine:FindFirstChild("HumanoidRootPart")
	if not myRoot or not myRoot:IsA("BasePart") then
		return out
	end
	local origin = myRoot.Position
	local myTeam = player:GetAttribute("DuelTeam")
	local function consider(who: Instance, model: Model?)
		if myTeam ~= nil and who:GetAttribute("DuelTeam") == myTeam then
			return -- my partner in a 2v2: never a target
		end
		local root: any = model and (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart"))
		if model and root and root:IsA("BasePart") and (root.Position - origin).Magnitude <= range then
			table.insert(out, { who = who, model = model, root = root })
		end
	end
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			consider(other, other.Character)
		end
	end
	for _, dummy in ipairs(dummies) do
		if dummy.Parent then
			consider(dummy, dummy)
		end
	end
	return out
end

-- Who could be hit right now, standing (aim help and lunge only).
local function targets(): { BasePart }
	local out: { BasePart } = {}
	if player:GetAttribute("CombatSafe") == true then
		return out -- nobody can be hit in the hub: no turning and no lunge toward them
	end
	for _, t in ipairs(around(16)) do
		if t.who:GetAttribute("Downed") ~= true then
			table.insert(out, t.root)
		end
	end
	return out
end

-- Will the server let me hit them? A careful guess, only for showing my own hit at once
-- (the rules are in the server's canHit). When unsure: no, and the hit shows when the server says.
local function mayHit(t: Fx.Target): boolean
	if os.clock() - (met[t.model] or -math.huge) < MET_SECONDS then
		return true
	end
	local myTeam = player:GetAttribute("DuelTeam")
	if type(myTeam) == "number" then -- a 2v2: the two of the other team
		local team = t.who:GetAttribute("DuelTeam")
		return type(team) == "number" and team ~= myTeam and team // 10 == myTeam // 10
	end
	local myZone = player:GetAttribute("CombatZone")
	if CollectionService:HasTag(t.model, "CombatGuardian") then
		return false -- only a thief may fight it: wait for the first real hit
	elseif not t.who:IsA("Player") then
		return myZone == "yard" or t.who:GetAttribute("BotFor") == player.UserId -- the dummies' place; my Arena bot
	end
	local zone = t.who:GetAttribute("CombatZone")
	if myZone == "yard" or zone == "yard" then
		return myZone == zone
	end
	return myZone == "wilds" and zone == "wilds"
end

local function predictable(): { Fx.Target }
	local out: { Fx.Target } = {}
	if player:GetAttribute("CombatSafe") == true then
		return out
	end
	for _, t in ipairs(around(22)) do
		if mayHit(t) then
			table.insert(out, t)
		end
	end
	return out
end

-- Somebody my uppercut sent up, close enough to be hit once more in the air.
local function risenTarget(): BasePart?
	local r = risen
	if not r then
		return nil
	end
	if os.clock() > r.untilTime or not r.model.Parent then
		risen = nil
		return nil
	end
	for _, t in ipairs(around(22)) do
		if t.model == r.model then
			return t.root
		end
	end
	return nil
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

local function strikeGap(): number
	local classes: any = C.classes
	local class = classes and classes[state.class]
	return num(class and class.interval, 0.5)
end

-- Press to hit; the rest of strikeGap is the follow-through.
local function swingTime(): number
	local classes: any = C.classes
	local class = classes and classes[state.class]
	return num(class and class.swing, 0.2)
end

-- "InFight" (this device only): on with the bars, off a moment after them.
local function updateInFight(bars: boolean, nowClock: number)
	local on = player:GetAttribute("InFight") == true
	if bars then
		barsGoneAt = 0
		if not on then
			player:SetAttribute("InFight", true)
		end
	elseif on then
		if barsGoneAt == 0 then
			barsGoneAt = nowClock
		elseif nowClock - barsGoneAt >= LEAVE_SECONDS then
			barsGoneAt = 0
			player:SetAttribute("InFight", false)
		end
	end
end

local function nameOf(who: any): string
	if typeof(who) ~= "Instance" then
		return ""
	end
	if who:IsA("Player") then
		return who.DisplayName
	end
	local kind = who:GetAttribute("DummyKind")
	local list = C.dummies and C.dummies.list
	if kind and type(list) == "table" then
		for _, def in ipairs(list) do
			if def.id == kind then
				return def.name
			end
		end
	end
	local bot = Config.ArenaBots.list[who:GetAttribute("Bot")]
	if bot then
		return bot.name
	end
	local pet = who:GetAttribute("BattlePet")
	local def = if type(pet) == "string" and C.pets then C.pets[pet] else nil
	return if def then def.name else who.Name
end

-- Signs in the world that would cover the fight: the names over your own pets, and the board over
-- the dummy whose bar is already at the top or that is right in front of the camera. Switched off on this
-- device only, and back after.
local SIGN_NEAR = 13 -- studs
local quiet: { [BillboardGui]: boolean } = {}
local function quietSigns()
	local want: { [BillboardGui]: boolean } = {}
	if player:GetAttribute("InFight") == true then
		for _, holder in ipairs({ workspace:FindFirstChild("CombatPets") } :: { any }) do
			if typeof(holder) == "Instance" then
				for _, x in ipairs(holder:GetDescendants()) do
					if x:IsA("BillboardGui") then
						local text = x:FindFirstChildOfClass("TextLabel")
						-- a guarding pet's sign tells its health or that it is on guard: that one stays
						if text and not string.find(text.Text, "[%d%(\n]") then
							want[x] = true
						end
					end
				end
			end
		end
		-- an Arena bot you fight: its name already stands over its health at the top
		local botRoot = enemy ~= nil and enemy.model and enemy.model:FindFirstChild("HumanoidRootPart")
		local botBoard = botRoot and botRoot:FindFirstChild("Label")
		if botBoard and botBoard:IsA("BillboardGui") then
			want[botBoard] = true
		end
		local camera = workspace.CurrentCamera
		for _, model in ipairs(CollectionService:GetTagged("CombatDummy")) do
			local root = model:FindFirstChild("Root")
			local board = root and root:FindFirstChild("Label")
			if root and root:IsA("BasePart") and board and board:IsA("BillboardGui") then
				local near = camera ~= nil and (camera.CFrame.Position - root.Position).Magnitude < SIGN_NEAR
				if near or (enemy ~= nil and enemy.model == model) then
					want[board] = true
				end
			end
		end
	end
	for sign in pairs(quiet) do
		if not want[sign] then
			sign.Enabled = true
			quiet[sign] = nil
		end
	end
	for sign in pairs(want) do
		if not quiet[sign] then
			quiet[sign] = true
			sign.Enabled = false
		end
	end
end

-- The enemy's bar and the combo counter, kept in step with what is known now.
local function updateEnemy(nowClock: number)
	local e = enemy
	-- in a duel there is one enemy, and their bar always shows
	local foeId = player:GetAttribute("DuelFoe")
	local foe = if type(foeId) == "number" then Players:GetPlayerByUserId(foeId) else nil
	if foe then
		e = { who = foe, model = foe.Character, at = nowClock }
		enemy = e
	elseif player:GetAttribute("BotFight") ~= nil then
		for _, model in ipairs(dummies) do
			if model.Parent and model:GetAttribute("BotFor") == player.UserId then
				e = { who = model, model = model, at = nowClock } :: any
				enemy = e
			end
		end
	end
	if e and (nowClock - e.at > TARGET_SECONDS or not e.who.Parent) then
		enemy = nil
		e = nil
	end
	if not e then
		view.target = nil
	else
		local shown: any = view.target
		if not shown or shown.model ~= e.model then
			shown = { name = nameOf(e.who), health = 1, maxHealth = 1, pet = nil, model = e.model }
			view.target = shown
		end
		local pet = e.who:GetAttribute("BattlePet")
		shown.pet = if type(pet) == "string" and pet ~= "" then pet else nil
		shown.maxHealth = math.max(1, num(e.who:GetAttribute("MaxHealth"), shown.maxHealth))
		shown.health = math.clamp(num(e.who:GetAttribute("Health"), shown.health), 0, shown.maxHealth)
	end
	local combo: any = view.combo
	if combo and nowClock - combo.at > COMBO_SECONDS then
		view.combo = nil
	end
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
	if (yard and nowClock - dummiesAt > 5) or ((guardianNear or player:GetAttribute("BotFight") ~= nil) and nowClock - dummiesAt > 1) then
		readDummies(nowClock)
	end

	-- (the attribute is always up to date; the last state message can be from the middle of the fight)
	local inCombat = player:GetAttribute("InCombat")
	if type(inCombat) ~= "boolean" then
		inCombat = state.inCombat
	end
	local fighting = inCombat or nowClock < recentUntil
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
	local strikeOn = fightControls or near or not carrying -- punch anywhere (D-104)
	stepping = fightControls or near

	Input.SetMode(strikeOn and not downed, fightControls and not downed, downed)

	view.show = hudOn
	view.attacks = fightControls and hasPet() and not downed
	view.petId = petId()
	view.strike = strikeOn and not downed
	view.thiefNear = near
	view.carrying = carrying
	view.health = state.health
	view.maxHealth = state.maxHealth
	view.bond = state.bond
	view.ultimateReady = state.ultimateReady
	view.dodgeWait = math.max(0, dodgeReadyAt - now, moveWait("Dodge"))
	for slot = 1, 3 do
		view.attackWaits[slot] = math.max(0, state.attackReadyAt[slot] - now)
	end
	view.blocking = state.blocking or player:GetAttribute("Blocking") == true or Input.IsBlocking()
	view.downed = downed
	-- (beaten in an Arena match: no rolling up, you wait for the next round)
	view.breakoutReady = now >= state.breakoutReadyAt and not (state.health <= 0 and player:GetAttribute("DuelTeam") ~= nil)
	updateEnemy(nowClock)
	updateInFight(hudOn, nowClock)
	quietSigns()
	Hud.Render(view)

	-- First-time lessons (TUTORIAL.md "Stealing, defending and fighting"); once per session.
	local guide = tutorialActive
	local guideBusy = guide ~= nil and guide() == true
	if not guideBusy then
		if hudOn and not wasHud then
			Hud.Lesson("combo")
		end
		if hudOn and view.attacks then
			Hud.Lesson("petAttack")
		end
		if view.ultimateReady and view.attacks then
			Hud.Lesson("moonbond")
		end
	end
	if downed and view.breakoutReady then
		Hud.Lesson("breakout", true)
	end
	wasHud = hudOn
	active = fightControls or near or downed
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
	for slot = 1, 3 do
		state.attackReadyAt[slot] = num(type(s.attackReadyAt) == "table" and s.attackReadyAt[slot] or nil, 0)
	end
	state.breakoutReadyAt = num(s.breakoutReadyAt, 0)
	state.bond = math.clamp(num(s.bond, state.bond), 0, 1)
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
	elseif name == "missed" then
		Input.Missed()
	elseif name == "broken" then
		Input.Broken()
	elseif name == "downed" then
		Hud.Lesson("breakout", true)
	end
end

local function onBloomWindow(on: boolean)
	view.bloomOpen = on
	if (Hud :: any).BloomCue then
		(Hud :: any).BloomCue(on)
	end
end

-- What the HUD needs from a CombatFx message: the enemy, my combo, a Full Bloom, a K.O.
local function onFxForHud(fx: any)
	if type(fx) ~= "table" then
		return
	end
	local kind = fx.kind
	if kind ~= "hit" and kind ~= "block" and kind ~= "perfect" and kind ~= "guardBreak" and kind ~= "wall" and kind ~= "knockdown" then
		return
	end
	local mine = fx.attacker == player
	local onMe = fx.target == player
	if not mine and not onMe then
		return
	end
	local H = Hud :: any
	local now = os.clock()
	local other: any = if mine then fx.target else fx.attacker
	if typeof(other) == "Instance" and other ~= player then
		local model: Model? = if other:IsA("Player") then other.Character elseif other:IsA("Model") then other else nil
		enemy = { who = other, model = model, at = now }
		if model then
			met[model] = now
		end
		updateEnemy(now)
		local shown: any = view.target
		if shown and mine and type(fx.health) == "number" then
			-- the message is newer than the attributes on their way
			shown.maxHealth = math.max(1, num(fx.maxHealth, shown.maxHealth))
			shown.health = math.clamp(num(fx.health, shown.health), 0, shown.maxHealth)
		end
		if mine and model and kind == "hit" and type(fx.launch) == "table" then
			local launch = fx.launch
			if launch.kind == "up" then
				local meteor: any = C.meteor or {}
				risen = { model = model, untilTime = now + num(launch.seconds, 0.8) + num(meteor.graceSeconds, 0.2) }
			else
				risen = nil -- once per rise
			end
		end
	end
	if mine and (kind == "hit" or kind == "wall") and type(fx.combo) == "number" then
		view.combo = { hits = num(fx.combo, 1), damage = num(fx.total, 0), at = now }
	end
	Hud.Render(view) -- at once: the counter punches with the hit
	if mine and kind == "hit" and fx.bloom == true and H.BloomHit then
		H.BloomHit()
	end
	if kind == "knockdown" and fx.move == "defeat" and H.KO then
		H.KO(mine, nameOf(other))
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
		petTier = function(id: string): number?
			local pet = pets[id]
			return if pet then (TIERS :: any)[pet.rarity] else nil
		end,
		targets = predictable,
		class = function(): string
			return state.class
		end,
		OnBloomWindow = onBloomWindow,
	})
	-- How long each move takes, the same numbers as the server's startAttack.
	local function part(name: string, key: string, fallback: number): number
		local def: any = C[name]
		return num(type(def) == "table" and def[key] or nil, fallback)
	end
	local function windup(move: string, comboStep: number, bloom: boolean): number
		local seconds: number
		if move == "slam" then
			seconds = part("slam", "windup", 0.45)
		elseif move == "dash" then
			seconds = part("dashStrike", "windup", 0.2)
		elseif move == "downslam" then
			seconds = part("downslam", "windup", 0.3)
		elseif move == "meteor" then
			seconds = part("meteor", "windup", 0.15)
		elseif move == "strike" and comboStep == 1 then
			seconds = num(C.firstHitWindup, 0.2)
		else
			seconds = swingTime()
		end
		return if bloom then math.min(seconds, part("bloom", "windup", 0.15)) else seconds
	end
	local function recovery(move: string, missed: boolean): number
		local name = if move == "dash" then "dashStrike" else move
		if missed then
			return part(name, "missRecovery", num(C.missRecovery, 0.4))
		end
		return part(name, "recovery", num(C.finisherRecovery, 0.45))
	end
	Fx.Timing.strike = num(C.firstHitWindup, Fx.Timing.strike)
	Fx.Timing.slam = windup("slam", 1, false)
	Fx.Timing.dash = windup("dash", 1, false)

	local buttons = Hud.Init({
		preferredInput = function(): string
			return preferredInput()
		end,
		-- Stage 24A: the switch is the "Camera shake" setting, saved by the server
		shakeOn = ClientSettings.Get("cameraShake") ~= false,
		onShake = function(on: boolean)
			ClientSettings.Set("cameraShake", on)
		end,
	})

	Fx.SetShake(ClientSettings.Get("cameraShake") ~= false)
	ClientSettings.Changed:Connect(function(name, value)
		if name == "cameraShake" then
			Fx.SetShake(value == true)
			Hud.SetShake(value == true)
		end
	end)

	local inputOk = Input.Init({
		combat = combat,
		legacyStrike = nil,
		followThrough = function(): number
			return math.max(0, strikeGap() - swingTime())
		end,
		windup = windup,
		recovery = recovery,
		buffer = if type(C.rate) == "table" then num(C.rate.bufferSeconds, 0.35) else 0.35,
		bloomFrom = part("bloom", "from", 0.65),
		bloomTo = part("bloom", "to", 0.85),
		lungeStuds = part("lunge", "studs", 5),
		lungeStop = part("lunge", "stopAt", 4),
		reach = function(): number
			local class = C.classes and C.classes[state.class]
			return num(class and class.reach, 8)
		end,
		mayStep = function(): boolean
			return stepping and player:GetAttribute("CombatSafe") ~= true
		end,
		whiff = num(C.whiffRecovery, 0.12),
		risen = risenTarget,
		comboLength = num(C.comboLength, 6),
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
		attackReady = function(slot: number): (boolean, boolean)
			-- (a little early is fine: the message needs a moment too)
			return hasPet(), if slot == 4 then state.ultimateReady else serverNow() >= state.attackReadyAt[slot] - 0.05
		end,
		notReady = Hud.Nudge,
		breakoutReady = function(): boolean
			return serverNow() >= state.breakoutReadyAt
		end,
		onStrike = Fx.LocalWindup,
		onDrop = Fx.LocalDrop,
		onBlock = Fx.LocalBlock,
		note = Hud.Note,
	})

	-- D-127: a dash forward ends in a punch
	local movement = script.Parent.Parent:FindFirstChild("MovementInput")
	if inputOk and movement then
		local Moving = require(movement) :: any
		Moving.Punch = Input.DashPunch
		Moving.Drop = Input.DropDashPunch
	end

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

	Crowd.Start()
	task.spawn(function()
		(require(script.Parent:WaitForChild("BotRow")) :: any).Start()
	end)
	if fxRemote and fxRemote:IsA("RemoteEvent") then
		fxRemote.OnClientEvent:Connect(function(fx: any)
			if type(fx) == "table" and fx.target ~= nil then
				Crowd.Cheer()
			end
			local ok, err = pcall(Fx.OnServer, fx)
			if not ok then
				warn("[Combat] effect failed: " .. tostring(err))
			end
			local okHud, errHud = pcall(onFxForHud, fx)
			if not okHud then
				warn("[Combat] fight HUD failed: " .. tostring(errHud))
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
		risen = nil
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
		task.spawn(function()
			(require(script.Parent:WaitForChild("PvpZone")) :: any).Start() -- the PvP symbol and the border of a fight
		end)
		local fxRemote = remotes:WaitForChild("CombatFx", 3)
		if fxRemote and fxRemote:IsA("RemoteEvent") then
			(require(script.Parent:WaitForChild("FxSurprises")) :: any).Init(fxRemote) -- Legendary and Mythic ultimates
		end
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

-- Same as pressing / releasing a control ("Strike" | "Block" | "Attack1" to "Attack3" |
-- "Ultimate" | "Breakout"); for the tutorial and tests. Works only while that control is live.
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
