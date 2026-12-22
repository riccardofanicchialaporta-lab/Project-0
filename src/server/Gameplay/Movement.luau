--!strict
-- Stage 12 shared movement, server side. The player's device runs its own character (Roblox
-- physics), so it starts double jumps, dodges and dash-jumps itself and tells the server
-- (remote "Move"). The server decides whether each move counted:
--   1. Same rules as the device (shared/Gameplay/Abilities/MoveRules): cooldowns, once per air
--      time, no dash-jump while carrying a stolen crop (dodge: 4 s cooldown), nothing while
--      knocked down or stunned. A refused move is sent back.
--   2. Distance check: a player may only cover walk speed x tolerance, plus the reach of moves the
--      server approved. Going further (speed hack, a move the server refused) puts them back.
--      Running ("SprintOn" / "SprintOff") only sets the attribute "Sprinting"; Combat sets the speed.
--   3. Height check: no higher above the last ground than jump + approved double jump, also
--      when arriving on a roof. Hover check: nobody stays in the air without coming down.
--      NOTE: there are no ladders or deep water in the map today. A tall ladder or swimming
--      needs an exception here first, or climbers and swimmers are put back as "hover".
-- For Stage 13: the player attribute "InvulnerableUntil" (workspace:GetServerTimeNow() seconds)
-- is set by an approved dodge; use Movement.IsInvulnerable(player). The character attribute
-- "MoveFx" ("Dodge:12:L", the way it goes) tells every device to show the move. Every knockback should call
-- Movement.Allow(player, studs) first (once is enough, also right after a knockdown).
-- Also here (D-094): the Character Controller Library's Sprint and Crouch stay switched off.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Gameplay = ReplicatedStorage.Shared.Gameplay
local Config = require(Gameplay.Config)
local Rules = require(Gameplay.Abilities.MoveRules)
local Log = require(script.Parent.Log)

local Movement = {}

local M = Config.Movement
local S = M.server
local SETUP_TIMEOUT = 15
local EDGE_OFFSETS = { Vector3.new(0.8, 0, 0), Vector3.new(-0.8, 0, 0), Vector3.new(0, 0, 0.8), Vector3.new(0, 0, -0.8) }
local WARN_GAP = 5 -- seconds between log lines for one player

type PState = {
	rules: Rules.State,
	character: Model?,
	root: BasePart?,
	hum: Humanoid?,
	params: RaycastParams,
	teleported: RBXScriptConnection?,
	lastPos: Vector3,
	flatSpeed: number,
	budget: number, -- studs the player may still move on the flat
	anchor: CFrame?, -- last place that was fine; a player who breaks a check goes back here
	anchorAt: number,
	onGround: boolean,
	groundedAt: number,
	groundY: number,
	airSince: number, -- 0 on the ground; else when this stretch in the air started
	airY: number, -- height at that moment
	cap: number, -- last budget limit seen (when it drops, e.g. picking up a crop, the budget is cut)
	unsettledUntil: number, -- after a put-back
	suspect: boolean, -- too far at the last step: put back if it is still so at this one
	lastFlat: number, -- the last step, for the log
	lastFrom: Vector3,
	allow: number, -- studs the server itself granted for a push (Movement.Allow), kept apart
	allowUntil: number, -- ... and only good until this time
	awaitAirUntil: number, -- after a double jump: ignore "on the ground" until seen in the air
	graceUntil: number,
	graceFrom: Vector3, -- where the server put the player (spawn, teleport, put-back)
	graceStart: number,
	inGrace: boolean,
	tokens: number,
	tokenAt: number,
	serial: number,
	putBacks: number,
	lastWarn: number,
}

local states: { [Player]: PState } = {}
local remote: RemoteEvent
-- Set by Combat: an approved move and its way. "F": a dash forward that ends in a punch (D-127).
Movement.OnMove = nil :: ((player: Player, kind: string, way: string) -> ())?

local WAYS: { [string]: boolean } = { N = true, F = true, B = true, L = true, R = true }
local VALID: { [string]: boolean } = {}
for _, kind in ipairs(Rules.Kinds) do
	VALID[kind] = true
end

local function moveRemote(): RemoteEvent
	local folder = Gameplay:FindFirstChild("Remotes")
	if not folder then
		local f = Instance.new("Folder")
		f.Name = "Remotes"
		f.Parent = Gameplay
		folder = f
	end
	local found = (folder :: Instance):FindFirstChild("Move")
	if found and found:IsA("RemoteEvent") then
		return found
	end
	local made = Instance.new("RemoteEvent")
	made.Name = "Move"
	made.Parent = folder
	return made
end

-- False for "not a number" and endless positions, which would switch every check off.
local function sane(v: Vector3): boolean
	return v.Magnitude < 1e6
end

-- The most distance a player can have saved up. Shorter while carrying a stolen crop: a carrier
-- on a slow connection may be put back now and then, but cannot jump far ahead.
local function budgetCap(player: Player, walk: number): number
	local seconds = if player:GetAttribute("CarryingFrom") ~= nil then S.carryBudgetSeconds else S.budgetSeconds
	return walk * S.speedTolerance * seconds + S.budgetSlack
end

local function onGroundAt(pos: Vector3, reach: number, params: RaycastParams): boolean
	local down = Vector3.new(0, -reach, 0)
	if workspace:Raycast(pos, down, params) then
		return true
	end
	for _, offset in ipairs(EDGE_OFFSETS) do -- standing on a ledge: the middle ray can miss
		if workspace:Raycast(pos + offset, down, params) then
			return true
		end
	end
	return false
end

-- Start measuring again from where the character is now (spawn, or the server moved it).
local function rebase(s: PState, grace: number)
	local root = s.root
	if not root or not sane(root.Position) then
		return
	end
	s.lastPos = root.Position
	s.groundY = root.Position.Y
	s.airSince = 0
	s.airY = root.Position.Y
	s.anchor = root.CFrame
	s.anchorAt = os.clock()
	s.flatSpeed = 0
	s.budget = if s.budget >= 0 then s.budget else 0 -- also turns "not a number" into 0
	s.graceUntil = math.max(s.graceUntil, os.clock() + grace)
	s.graceFrom = root.Position
	s.graceStart = os.clock()
	s.inGrace = true
	s.suspect = false
end

local function putBack(player: Player, s: PState, why: string, now: number)
	s.putBacks += 1
	s.unsettledUntil = now + S.teleportGrace + 0.5
	s.budget = 0
	s.allow = 0
	if now - s.lastWarn >= WARN_GAP then
		s.lastWarn = now
		Log.Warn("Movement", "%d moved too far (%s: %.1f studs in one step, from %s to %s); put back %d time(s)", player.UserId, why, s.lastFlat, tostring(s.lastFrom), tostring(s.lastPos), s.putBacks)
	end
	local character, anchor = s.character, s.anchor
	if S.enforce and character and anchor then
		character:PivotTo(anchor)
		rebase(s, S.teleportGrace)
		remote:FireClient(player, "PutBack", why)
	else
		rebase(s, 0)
	end
	local root = s.root
	if root and not sane(root.Position) then
		-- could not be put anywhere sensible: measure from nothing, so every step ends here again
		s.flatSpeed = 0
		s.budget = 0
	end
end

local function step(player: Player, s: PState, now: number, dt: number)
	local root, hum = s.root, s.hum
	if not root or not hum or not root.Parent or hum.Health <= 0 then
		return
	end
	local pos = root.Position
	if not sane(pos) or not sane(s.lastPos) then
		putBack(player, s, "position", now)
		return
	end
	local walk = hum.WalkSpeed
	if not (walk >= 0 and walk < 1e4) then
		walk = 0
	end
	-- somebody on the ground (walk speed 0) still rolls and slides a little: that is no cheating
	local allow = math.max(walk, S.minSpeed) * S.speedTolerance
	local cap = budgetCap(player, walk)
	if cap < s.cap then
		s.budget = math.min(s.budget, cap) -- slowed down or carrying now: nothing saved up from before
	end
	s.cap = cap
	-- the height allowed above the last ground, worked out before a landing gives the air jumps back
	local riseCap = hum.JumpHeight * 1.25 + s.rules.airJumps * M.doubleJump.height * 1.15 + S.riseSlack
	local rise = pos.Y - s.groundY
	local flat = Vector3.new(pos.X - s.lastPos.X, 0, pos.Z - s.lastPos.Z).Magnitude
	s.lastFlat, s.lastFrom = flat, s.lastPos
	s.lastPos = pos
	if dt > 0 then
		s.flatSpeed += (flat / dt - s.flatSpeed) * math.min(1, dt * 10)
	end
	local reach = root.Size.Y / 2 + hum.HipHeight + S.groundReach
	local hit = onGroundAt(pos, reach, s.params)
	local checking = now >= s.graceUntil -- during the grace the device may not know about a teleport yet
	if checking and s.inGrace then
		-- ... but afterwards the player must still be within walking distance of that place
		s.inGrace = false
		local away = Vector3.new(pos.X - s.graceFrom.X, 0, pos.Z - s.graceFrom.Z).Magnitude
		if not (away <= allow * (now - s.graceStart) + S.budgetSlack) then
			putBack(player, s, "teleport", now)
			return
		end
	end
	if hit then
		if checking and not (rise <= riseCap + flat) then
			putBack(player, s, "height", now) -- arrived on a roof (walking up a ramp passes: flat counts)
			return
		end
		s.onGround = true
		s.groundedAt = now
		s.groundY = pos.Y
		s.airSince = 0
		if now >= s.awaitAirUntil then
			Rules.Landed(s.rules)
		end
	else
		s.onGround = false
		s.awaitAirUntil = 0
		if s.airSince == 0 then
			s.airSince = now
			s.airY = pos.Y
		end
	end
	if not checking then
		return
	end
	if s.budget < cap then
		s.budget = math.min(cap, s.budget + allow * dt)
	elseif s.budget > cap then
		s.budget = math.max(cap, s.budget - S.extraDrain * dt) -- approved moves cannot be saved up
	end
	s.budget -= flat
	if s.budget < 0 and s.allow > 0 and now <= s.allowUntil then
		-- a push the server granted: it does not drain and survives the cut of a knockdown
		local use = math.min(s.allow, -s.budget)
		s.allow -= use
		s.budget += use
	end
	if not (s.budget >= 0) then
		-- When the SERVER moves a player, the signal that says so (`teleported` below) comes after
		-- this step: so the first time only take note. The next step is a put-back.
		if s.suspect then
			putBack(player, s, "speed", now)
		else
			s.suspect = true
		end
		return
	end
	s.suspect = false
	if not hit and not (rise <= riseCap) then
		putBack(player, s, "height", now)
	elseif not hit and now - s.airSince >= S.hoverSeconds then
		-- gravity brings everyone down: still not lower after this long means hovering or air jumps
		if not (pos.Y < s.airY - S.hoverDrop) then
			putBack(player, s, "hover", now)
		else
			s.airSince = now
			s.airY = pos.Y
		end
	elseif hit and s.budget >= cap * S.anchorBudget and now - s.anchorAt >= 0.5 then
		s.anchor = root.CFrame
		s.anchorAt = now
	end
end

-- A device says it started a move. Only the kind is sent; everything else is the server's view.
-- way: "F" forward with a punch, "N" forward without, "L" | "R" | "B" seen from the body. For the other
-- screens and for the punch; the player's place and speed never depend on it.
local function onRequest(player: Player, kind: any, way: any)
	local s = states[player]
	if not s then
		return
	end
	local now = os.clock()
	s.tokens = math.min(S.requestsPerSecond, s.tokens + (now - s.tokenAt) * S.requestsPerSecond)
	s.tokenAt = now
	if s.tokens < 1 then
		return -- spam: dropped without an answer
	end
	s.tokens -= 1
	if kind == "SprintOn" or kind == "SprintOff" then
		-- only a wish: Combat decides the speed (slower in a fight, with a stolen crop, when hit)
		player:SetAttribute("Sprinting", kind == "SprintOn")
		return
	end
	if type(kind) ~= "string" or not VALID[kind] then
		return
	end
	local character, root, hum = s.character, s.root, s.hum
	if not character or not root or not hum or hum.Health <= 0 or player.Character ~= character then
		return
	end
	local ctx: Rules.Context = {
		grounded = if kind == "Dodge" then s.onGround else now - s.groundedAt <= S.groundMemory,
		carrying = player:GetAttribute("CarryingFrom") ~= nil,
		downed = player:GetAttribute("Downed") == true,
		stunned = player:GetAttribute("Stunned") == true,
		dodgeCooldown = Rules.DodgeCooldown(player),
		speed = s.flatSpeed,
		walkSpeed = hum.WalkSpeed,
		slack = S.cooldownSlack,
		lenient = true,
	}
	local ok, reason, wait = Rules.Check(s.rules, kind, now, ctx)
	if not ok then
		remote:FireClient(player, "Refused", kind, reason or "", wait or 0)
		return
	end
	Rules.Commit(s.rules, kind, now, ctx)
	if kind == "DoubleJump" then
		s.awaitAirUntil = now + 0.6
	elseif kind == "Dodge" then
		player:SetAttribute("InvulnerableUntil", workspace:GetServerTimeNow() + M.dodge.invulnerableSeconds)
	end
	local reach, seconds = Rules.Reach(kind)
	if reach > 0 then
		local cap = budgetCap(player, hum.WalkSpeed)
		local extra = math.max(0, reach - hum.WalkSpeed * seconds) + S.movePad
		s.budget = math.min(s.budget + extra, cap + S.extraBudget)
	end
	s.serial += 1
	local known = if type(way) == "string" and WAYS[way] then way else "N"
	character:SetAttribute("MoveFx", kind .. ":" .. s.serial .. ":" .. known)
	local tell = Movement.OnMove
	if tell then
		tell(player, kind, known)
	end
end

local function disable(abilities: Instance, name: string)
	local ability = abilities:WaitForChild(name, SETUP_TIMEOUT)
	local state = ability and ability:WaitForChild("SyncedState", SETUP_TIMEOUT)
	if not state then
		return
	end
	-- the library fills in its own defaults while it starts, so keep it off if it flips back
	local function keepOff()
		if state:GetAttribute("Enabled") ~= false then
			state:SetAttribute("Enabled", false)
		end
	end
	state:GetAttributeChangedSignal("Enabled"):Connect(keepOff)
	keepOff()
end

-- With the old Humanoid movement there is no AbilityManagerActor and this does nothing.
local function disableLibraryAbilities(character: Model)
	local actor = character:WaitForChild("AbilityManagerActor", SETUP_TIMEOUT)
	local abilities = actor and actor:WaitForChild("Abilities", SETUP_TIMEOUT)
	if not abilities then
		return
	end
	for _, name in ipairs(M.disabledAbilities) do
		task.spawn(disable, abilities, name)
	end
end

local function bind(player: Player, character: Model)
	task.spawn(disableLibraryAbilities, character)
	local root = character:WaitForChild("HumanoidRootPart", SETUP_TIMEOUT)
	local hum = character:WaitForChild("Humanoid", SETUP_TIMEOUT)
	local s = states[player]
	if not s or player.Character ~= character then
		return
	end
	if not root or not root:IsA("BasePart") or not hum or not hum:IsA("Humanoid") then
		return
	end
	-- measure from where the character really stands: wait until it is in the world
	-- (until then the checks still look at the old character, which is gone, and do nothing)
	local deadline = os.clock() + SETUP_TIMEOUT
	while not character:IsDescendantOf(workspace) and os.clock() < deadline do
		task.wait()
	end
	RunService.Heartbeat:Wait()
	if states[player] ~= s or player.Character ~= character then
		return
	end
	if s.teleported then
		s.teleported:Disconnect()
	end
	s.character, s.root, s.hum = character, root, hum
	s.params.FilterDescendantsInstances = { character }
	s.budget = 0
	s.cap = budgetCap(player, hum.WalkSpeed)
	Rules.Landed(s.rules)
	rebase(s, S.spawnGrace)
	-- fires when the SERVER moves the character (tutorial, hub), never for the player's own walking
	s.teleported = root:GetPropertyChangedSignal("CFrame"):Connect(function()
		rebase(s, S.teleportGrace)
	end)
end

local function watch(player: Player)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	states[player] = {
		rules = Rules.New(),
		character = nil,
		root = nil,
		hum = nil,
		params = params,
		teleported = nil,
		lastPos = Vector3.zero,
		suspect = false,
		unsettledUntil = 0,
		lastFlat = 0,
		lastFrom = Vector3.zero,
		flatSpeed = 0,
		budget = 0,
		anchor = nil,
		anchorAt = 0,
		onGround = false,
		groundedAt = -math.huge,
		groundY = 0,
		airSince = 0,
		airY = 0,
		cap = 0,
		allow = 0,
		allowUntil = 0,
		awaitAirUntil = 0,
		graceUntil = 0,
		graceFrom = Vector3.zero,
		graceStart = 0,
		inGrace = false,
		tokens = S.requestsPerSecond,
		tokenAt = os.clock(),
		serial = 0,
		putBacks = 0,
		lastWarn = -math.huge,
	}
	player.CharacterAdded:Connect(function(character)
		bind(player, character)
	end)
	if player.Character then
		task.spawn(bind, player, player.Character)
	end
end

local function forget(player: Player)
	local s = states[player]
	if s and s.teleported then
		s.teleported:Disconnect()
	end
	states[player] = nil
end

-- True while a dodge protects the player (Stage 13 hit checks).
-- false right after a jump that was too far: nothing may be handed over there (a stolen crop at home).
function Movement.IsSettled(player: Player): boolean
	local s = states[player]
	return s == nil or (not s.suspect and os.clock() >= s.unsettledUntil)
end

function Movement.IsInvulnerable(player: Player): boolean
	local untilTime = player:GetAttribute("InvulnerableUntil")
	return type(untilTime) == "number" and untilTime > workspace:GetServerTimeNow()
end

-- The dodge may be used again at once (Stage 14: Twin Leap). The device is told too, because it
-- runs the same rules.
function Movement.RefillDodge(player: Player)
	local s = states[player]
	if s then
		Rules.RefillDodge(s.rules)
		remote:FireClient(player, "Refill")
	end
end

-- Let the server push a player further than walking allows (a knockback, a launch). Call it
-- when the push is sent. The studs are kept apart from the walking budget: they do not drain,
-- a knockdown (walk speed 0) does not cut them, and what is unused is gone after allowSeconds.
function Movement.Allow(player: Player, studs: number)
	local s = states[player]
	if s and type(studs) == "number" and studs > 0 and studs < math.huge then
		local now = os.clock()
		if now > s.allowUntil then
			s.allow = 0
		end
		s.allow = math.min(s.allow + studs, S.allowMax)
		s.allowUntil = now + S.allowSeconds
	end
end

function Movement.Start()
	remote = moveRemote()
	if RunService:IsStudio() then
		-- Studio only, for tools/tests/movement_client.luau: what the server thinks of one player
		local hook = Instance.new("BindableFunction")
		hook.Name = "MovementTestHook"
		hook.OnInvoke = function(player: Player, what: string?, value: any)
			local s = states[player]
			local hum = s and s.hum
			if not s or not hum then
				return nil
			end
			if what == "allow" then
				Movement.Allow(player, value)
			end
			local cap = budgetCap(player, hum.WalkSpeed)
			return { budget = s.budget, cap = cap, allow = s.allow, airJumps = s.rules.airJumps, putBacks = s.putBacks }
		end
		hook.Parent = game:GetService("ServerStorage")
	end
	remote.OnServerEvent:Connect(onRequest)
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(forget)
	for _, player in ipairs(Players:GetPlayers()) do
		watch(player)
	end
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		for player, s in pairs(states) do
			step(player, s, now, dt)
		end
	end)
end

return Movement
