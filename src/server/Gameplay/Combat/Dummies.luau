--!strict
-- Stage 13: the three training dummies of the test yard. They teach the guessing game
-- (COMBAT_DESIGN 3): Strike beats Slam, Block beats Strike, Slam beats Block.
--   Stand  just stands: practise the combo
--   Block  always blocks and turns to face you: only a Slam (or six hits) gets through
--   Swing  swings slowly, a Strike and a Slam in turn: block the Strike, hit first to stop the Slam
-- A dummy is a fighter like a player (Combat.luau holds its health and state). This module
-- only builds the model, shows its state, flies it when it is launched, and decides when it swings.
-- The body is a person made of straw (a normal R15 rig, so every device can animate it). It is
-- welded to one anchored, invisible part, "Root", and the server moves only that part. If the rig
-- cannot be made, plain blocks are used instead.
-- Attribute "Pose" on the model, for the animations: "stand" | "air" | "down". In "down" the Root
-- itself lies on its back (Config.Combat.dummies.rootLies), so a lying animation is not needed.
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local SignLook = require(game:GetService("ReplicatedStorage").Shared.Gameplay.SignLook)
local Log = require((script:FindFirstAncestor("Gameplay") :: Instance).Log)
local Zones = require(script.Parent.Zones)

local Dummies = {}

local C = Config.Combat
local D = C.dummies
local BODY_HEIGHT = 5
local LIE_HEIGHT = 0.9 -- the Root's middle above the ground when lying
local RIG_WAIT = 10 -- seconds to wait for the rig before using blocks
local GROUP = "StrawDummies" -- collision group of the rig's parts: touches nothing
local STRAW = Color3.fromRGB(222, 192, 112)
local SACK = Color3.fromRGB(196, 158, 96)
local HAT = Color3.fromRGB(234, 205, 120)
local ROPE = Color3.fromRGB(120, 84, 48)

Dummies.StandingHeight = BODY_HEIGHT / 2

-- A launch that is going on (Combat's Flight, and where it started).
type Flight = {
	plan: any,
	t0: number,
	from: Vector3,
	turn: CFrame, -- facing: back turned to where it flies
	lieY: number,
	drop: number, -- makes the curve end exactly at lieY
	ends: number, -- seconds after t0
}

export type Dummy = {
	id: string,
	name: string,
	hint: string,
	hints: { string }?,
	model: Model,
	root: BasePart,
	shield: BasePart,
	label: TextLabel,
	home: CFrame, -- the root when standing at its spot
	pose: string, -- "stand" | "air" | "down"
	flight: Flight?,
	tween: Tween?,
	pushTo: Vector3?,
	movingUntil: number,
	hop: number,
	nextSwingAt: number,
	swingIndex: number,
	nextThinkAt: number,
	shown: string,
	fighter: any?, -- set by Combat
}

local all: { Dummy } = {}

-- A part fixed to `to` (the Root, or a limb of the rig).
local function piece(model: Model, to: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CFrame = to.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1 = to, p
	weld.C0 = offset
	weld.Parent = p
	p.Parent = model
	return p
end

local function setPose(d: Dummy, pose: string)
	d.pose = pose
	d.model:SetAttribute("Pose", pose)
	d.root.CanCollide = pose == "stand" -- a flying or lying dummy never shoves a player
end

------------------------------------------------------------------------------------------
-- The straw person
------------------------------------------------------------------------------------------
local rigTried = false
local rigTemplate: Model? = nil

-- The bare rig, made once and copied for every dummy. Yields; nil if Roblox cannot make it now.
local function straw(): Model?
	if rigTried then
		return rigTemplate
	end
	rigTried = true
	local done = false
	task.spawn(function()
		local ok, made = pcall(function()
			local look = Instance.new("HumanoidDescription")
			look.HeadColor, look.TorsoColor = STRAW, SACK
			look.LeftArmColor, look.RightArmColor = STRAW, STRAW
			look.LeftLegColor, look.RightLegColor = STRAW, STRAW
			return (Players :: any):CreateHumanoidModelFromDescriptionAsync(look, Enum.HumanoidRigType.R15)
		end)
		if ok and typeof(made) == "Instance" and made:IsA("Model") then
			rigTemplate = made
		else
			Log.Warn("Combat", "the straw dummies use plain blocks: %s", tostring(made))
		end
		done = true
	end)
	local t = os.clock()
	while not done and os.clock() - t < RIG_WAIT do
		task.wait(0.05)
	end
	pcall(function()
		PhysicsService:RegisterCollisionGroup(GROUP)
	end)
	pcall(function()
		for _, group in ipairs(PhysicsService:GetRegisteredCollisionGroups()) do
			PhysicsService:CollisionGroupSetCollidable(GROUP, group.name, false)
		end
	end)
	return rigTemplate
end

-- Puts a copy of the rig into `model`, welded to `root`. False: nothing was changed.
local function dress(model: Model, root: BasePart): boolean
	local template = straw()
	if not template then
		return false
	end
	local rig = template:Clone()
	local hum = rig:FindFirstChildOfClass("Humanoid")
	local hrp = rig:FindFirstChild("HumanoidRootPart")
	local head = rig:FindFirstChild("Head")
	local waist = rig:FindFirstChild("LowerTorso")
	if not hum or not (hrp and hrp:IsA("BasePart")) or not (head and head:IsA("BasePart")) or not (waist and waist:IsA("BasePart")) then
		rig:Destroy()
		return false
	end
	for _, x in ipairs(rig:GetDescendants()) do
		if x:IsA("BaseScript") or x:IsA("Clothing") or x:IsA("ShirtGraphic") or x:IsA("Accessory") then
			x:Destroy()
		elseif x:IsA("BasePart") then
			x.Anchored = false
			x.CanCollide, x.CanQuery, x.CanTouch, x.Massless = false, false, false, true
			pcall(function()
				x.CollisionGroup = GROUP
			end)
			x.Color = if string.find(x.Name, "Torso") then SACK elseif string.find(x.Name, "Hand") or string.find(x.Name, "Foot") then ROPE else STRAW
			x.Material = Enum.Material.Fabric
		end
	end
	-- it only stands there: no walking, falling or dying of its own
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	hum.EvaluateStateMachine = false
	if not hum:FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = hum -- devices play their animations through it
	end
	-- feet on the ground: the rig's own middle is a little above the Root's
	local offset = CFrame.new(0, hum.HipHeight + hrp.Size.Y / 2 - BODY_HEIGHT / 2, 0)
	hrp.Transparency = 1
	rig.PrimaryPart = hrp
	rig:PivotTo(root.CFrame * offset * hrp.PivotOffset)
	local weld = Instance.new("Weld")
	weld.Name = "ToRoot"
	weld.Part0, weld.Part1 = root, hrp
	weld.C0 = offset
	weld.Parent = hrp
	-- the parts go straight into the dummy's model: one model, one Humanoid
	for _, child in ipairs(rig:GetChildren()) do
		child.Parent = model
	end
	rig:Destroy()

	local top = head.Size.Y / 2
	local onSide = CFrame.Angles(0, 0, math.pi / 2)
	local brim = piece(model, head, "HatBrim", Vector3.new(0.18, 2.5, 2.5), CFrame.new(0, top - 0.12, 0) * onSide, HAT)
	local crown = piece(model, head, "HatCrown", Vector3.new(0.6, 1.3, 1.3), CFrame.new(0, top + 0.25, 0) * onSide, HAT)
	local band = piece(model, head, "HatBand", Vector3.new(0.18, 1.36, 1.36), CFrame.new(0, top + 0.05, 0) * onSide, ROPE)
	for _, p in ipairs({ brim, crown, band }) do
		p.Shape = Enum.PartType.Cylinder
		p.Material = Enum.Material.Fabric
	end
	local belt = piece(model, waist, "RopeBelt", Vector3.new(waist.Size.X + 0.12, 0.28, waist.Size.Z + 0.12), CFrame.new(0, waist.Size.Y / 2, 0), ROPE)
	local knot = piece(model, waist, "RopeKnot", Vector3.new(0.3, 0.6, 0.15), CFrame.new(0.3, waist.Size.Y / 2 - 0.25, -waist.Size.Z / 2 - 0.1), ROPE)
	belt.Material, knot.Material = Enum.Material.Fabric, Enum.Material.Fabric
	return true
end

-- The plain body, if there is no rig.
local function blocks(model: Model, root: BasePart)
	root.Transparency = 0
	local head = piece(model, root, "Head", Vector3.new(1.9, 1.9, 1.9), CFrame.new(0, BODY_HEIGHT / 2 + 0.95, 0), STRAW)
	head.Shape = Enum.PartType.Ball
	piece(model, root, "Face", Vector3.new(1.1, 0.5, 0.3), CFrame.new(0, BODY_HEIGHT / 2 + 1, -0.9), Color3.fromRGB(70, 55, 40))
	piece(model, root, "Arms", Vector3.new(5.4, 0.8, 0.8), CFrame.new(0, 1.2, 0), STRAW)
end

-- Limp limbs while flying (looks only). Combat/Ragdoll may be missing.
local ragdollModule: any = nil
local function limp(d: Dummy, on: boolean)
	if not ragdollModule then
		local found = script.Parent and script.Parent:FindFirstChild("Ragdoll")
		if not found then
			return
		end
		local ok, loaded = pcall(function()
			return (require :: any)(found)
		end)
		ragdollModule = if ok and type(loaded) == "table" then loaded else {}
	end
	local act = if on then ragdollModule.Start else ragdollModule.Stop
	if act then
		pcall(act, d.model)
	end
end

-- `spot` is on the yard floor, facing the way the dummy should look.
function Dummies.Create(parent: Instance, def: { id: string, name: string, hint: string, hints: { string }? }, spot: CFrame): Dummy
	local model = Instance.new("Model")
	model.Name = "Dummy_" .. def.id
	local home = spot * CFrame.new(0, BODY_HEIGHT / 2, 0)
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(2.6, BODY_HEIGHT, 1.6)
	root.Color = STRAW
	root.Material = Enum.Material.SmoothPlastic
	root.TopSurface = Enum.SurfaceType.Smooth
	root.BottomSurface = Enum.SurfaceType.Smooth
	root.Anchored = true
	root.Transparency = 1
	root.CFrame = home
	root.Parent = model
	model.PrimaryPart = root
	local ok, dressed = pcall(dress, model, root)
	if not ok or not dressed then
		for _, child in ipairs(model:GetChildren()) do
			if child ~= root then
				child:Destroy() -- whatever was put on before it failed
			end
		end
		if not ok then
			Log.Warn("Combat", "the straw body failed, plain blocks instead: %s", tostring(dressed))
		end
		blocks(model, root)
	end
	local shield = piece(model, root, "Shield", Vector3.new(3.6, 4.2, 0.4), CFrame.new(0, 0.2, -1.5), Color3.fromRGB(90, 150, 255))
	shield.Material = Enum.Material.ForceField
	shield.Transparency = 1

	local bb = Instance.new("BillboardGui")
	bb.Name = "Label"
	bb.Size = UDim2.fromScale(6.6, 2.2)
	bb.StudsOffset = Vector3.new(0, BODY_HEIGHT / 2 + 3.4, 0)
	bb.MaxDistance = 70
	bb.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.TextScaled = true
	SignLook.Dress(label, nil, 2.5)
	label.Text = def.name
	label.Parent = bb
	bb.Parent = root

	model:SetAttribute("DummyKind", def.id)
	model:SetAttribute("Pose", "stand")
	CollectionService:AddTag(model, "CombatDummy")
	model.Parent = parent
	local d: Dummy = {
		id = def.id,
		name = def.name,
		hint = def.hint,
		hints = def.hints,
		model = model,
		root = root,
		shield = shield,
		label = label,
		home = home,
		pose = "stand",
		flight = nil,
		tween = nil,
		pushTo = nil,
		movingUntil = 0,
		hop = 0,
		nextSwingAt = 0,
		swingIndex = 1,
		nextThinkAt = 0,
		shown = "",
		fighter = nil,
	}
	table.insert(all, d)
	return d
end

local function slide(d: Dummy, to: CFrame, seconds: number, style: Enum.EasingStyle)
	if d.tween then
		d.tween:Cancel()
	end
	local tween = TweenService:Create(d.root, TweenInfo.new(seconds, style, Enum.EasingDirection.Out), { CFrame = to })
	d.tween = tween
	d.movingUntil = os.clock() + seconds
	tween:Play()
end

local function cancelTween(d: Dummy)
	d.hop += 1 -- a hop in progress is over
	if d.tween then
		d.tween:Cancel()
		d.tween = nil
	end
end

-- Knocked down without a launch (a Slam): lies on its back where it is; if it was just pushed, it
-- slides there lying down.
local function layDown(d: Dummy)
	local floorY = d.home.Y - BODY_HEIGHT / 2
	local facing = d.root.CFrame.Rotation
	local function lying(p: Vector3): CFrame
		if not D.rootLies then
			return CFrame.new(p.X, d.home.Y, p.Z) * facing
		end
		return CFrame.new(p.X, floorY + LIE_HEIGHT, p.Z) * facing * CFrame.Angles(math.pi / 2, 0, 0)
	end
	cancelTween(d)
	d.root.CFrame = lying(d.root.Position)
	local to = d.pushTo
	d.pushTo = nil
	if to then
		slide(d, lying(to), 0.3, Enum.EasingStyle.Quad)
	end
end

-- Thrown by a combo's ending. `plan` is Combat's Flight: a real arc, one small bounce, a skid, and
-- a stop at a wall. Dummies.Step moves it every frame.
function Dummies.Launch(d: Dummy, plan: any, now: number)
	cancelTween(d)
	d.pushTo = nil
	local from = d.root.Position
	local lieY = (plan.landY or d.home.Y - BODY_HEIGHT / 2) + (if D.rootLies then LIE_HEIGHT else BODY_HEIGHT / 2)
	local air = plan.air
	local reached = from.Y + plan.up * air - workspace.Gravity * air * air / 2
	d.flight = {
		plan = plan,
		t0 = now,
		from = from,
		turn = CFrame.lookAt(Vector3.zero, -plan.dir),
		lieY = lieY,
		drop = lieY - reached,
		ends = math.max(air + C.knockback.skidSeconds, (plan.wallAt or 0) + 0.3),
	}
	d.movingUntil = math.huge -- until it stands at its spot again
	setPose(d, "air")
	limp(d, true)
end

local function endFlight(d: Dummy)
	d.flight = nil
	d.movingUntil = 0
	limp(d, false)
end

local function easeOut(u: number): number
	local v = 1 - math.clamp(u, 0, 1)
	return 1 - v * v
end

-- Every frame, from Combat's loop. Does nothing while nobody flies.
function Dummies.Step(now: number)
	for _, d in ipairs(all) do
		local fl = d.flight
		if fl then
			local plan = fl.plan
			local air: number = plan.air
			local t = math.min(now - fl.t0, fl.ends)
			local skid = math.clamp((t - air) / C.knockback.skidSeconds, 0, 1)
			local y: number
			if t < air then
				y = math.max(fl.lieY, fl.from.Y + plan.up * t - workspace.Gravity * t * t / 2 + fl.drop * (t / air))
			else
				y = fl.lieY + D.bounceStuds * 4 * skid * (1 - skid)
			end
			-- along the ground: steady in the air, slowing down in the skid
			local along: number = if t < air then plan.airStuds * t / air else plan.airStuds + (plan.fullStuds - plan.airStuds) * easeOut(skid)
			along = math.min(along, plan.studs)
			local wallAt: number? = plan.wallAt
			if wallAt and t >= wallAt then
				-- bounces off the wall a little, so that it does not lie inside it
				along = plan.studs - C.wall.rebound * easeOut((t - wallAt) / 0.3)
			end
			local tilt = if D.rootLies then math.pi / 2 * math.clamp(t / math.max(air, 0.15), 0, 1) ^ 2 else 0
			local at = fl.from + plan.dir * along
			d.root.CFrame = CFrame.new(at.X, y, at.Z) * fl.turn * CFrame.Angles(tilt, 0, 0)
			if now - fl.t0 >= fl.ends then
				endFlight(d)
				setPose(d, "down") -- Dummies.Show stands it up as soon as its fighter is free
			end
		end
	end
end

-- Pushed or pulled without a launch (Ram, Lash): as far as the yard allows (never through the wall).
function Dummies.Push(d: Dummy, dir: Vector3, studs: number)
	local from = d.root.Position
	local reach = 0
	for s = studs, 2, -2 do
		if Zones.InYard(from + dir * (s + 2.5)) then
			reach = s
			break
		end
	end
	if reach <= 0 then
		return
	end
	if d.pose == "air" then
		return
	elseif d.pose == "down" then
		slide(d, d.root.CFrame + dir * reach, 0.3, Enum.EasingStyle.Quad) -- already lying: just slides
	else
		d.pushTo = from + dir * reach -- Dummies.Show lays it down in a moment and slides it there
	end
end

function Dummies.Reset(d: Dummy)
	d.pushTo = nil
end

-- Studio tests: standing at its spot at once.
function Dummies.Home(d: Dummy)
	cancelTween(d)
	d.hop += 1
	d.flight, d.pushTo, d.movingUntil = nil, nil, 0
	setPose(d, "stand")
	d.root.CFrame = d.home
	d.nextSwingAt = os.clock() + 3
end

-- Shows the fighter's state on the model: label, shield, standing or lying.
function Dummies.Show(d: Dummy, f: any, now: number)
	local hint = d.hint
	local hints = d.hints
	if hints and #hints > 0 then
		hint = hints[math.floor(now / D.hintSeconds) % #hints + 1]
	end
	if d.id == "Swing" then
		local nextKind = D.swing.pattern[d.swingIndex]
		hint = if nextKind == "slam" then "Next: SLAM. Hit me first!" else "Next: STRIKE. Block it!"
	end
	local text = string.format("%s\n%d / %d\n%s", d.name, math.ceil(f.health), f.maxHealth, hint)
	if text ~= d.shown then
		d.shown = text
		d.label.Text = text
	end
	local wantShield = if f.blocking then 0.35 else 1
	if d.shield.Transparency ~= wantShield then
		d.shield.Transparency = wantShield
	end
	local down = f.down or f.lostUntil > 0
	if down and d.pose == "stand" then
		setPose(d, "down")
		layDown(d)
	elseif not down and d.pose ~= "stand" then
		if d.flight then
			endFlight(d) -- set free in the air
		end
		setPose(d, "stand")
		d.pushTo = nil
		slide(d, d.home, 0.5, Enum.EasingStyle.Quad) -- gets up and walks back to its spot
	elseif not down and d.pushTo then
		-- pushed or pulled while on its feet (Ram, Lash): slides there, then walks back
		local to = d.pushTo
		d.pushTo = nil
		d.hop += 1
		local id = d.hop
		slide(d, CFrame.new(to.X, d.home.Y, to.Z) * d.root.CFrame.Rotation, 0.3, Enum.EasingStyle.Quad)
		d.movingUntil = now + 1.6
		task.delay(1.2, function()
			if d.hop == id and d.pose == "stand" then
				slide(d, d.home, 0.4, Enum.EasingStyle.Quad)
			end
		end)
	end
end

local function nearestPlayer(from: Vector3): (Vector3?, number)
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and Zones.InYard(root.Position) then
			local distance = (root.Position - from).Magnitude
			if distance < bestDistance then
				best, bestDistance = root.Position, distance
			end
		end
	end
	return best, bestDistance
end

-- A slow jump for the Slam, so it reads as a jump attack: up, then down as the hit lands.
local function hop(d: Dummy, seconds: number)
	d.hop += 1
	local id = d.hop
	local ground = d.root.CFrame
	slide(d, ground + Vector3.new(0, 4, 0), seconds * 0.55, Enum.EasingStyle.Quad)
	d.movingUntil = os.clock() + seconds
	local tween = d.tween :: Tween
	tween.Completed:Once(function()
		if d.hop == id and d.pose == "stand" then
			slide(d, ground, seconds * 0.45, Enum.EasingStyle.Sine)
		end
	end)
end

-- Called 10 times a second by Combat; each dummy thinks every thinkSeconds.
function Dummies.Think(core: any, now: number)
	for _, d in ipairs(all) do
		local f = d.fighter
		if f and now >= d.nextThinkAt and d.root.Parent then
			d.nextThinkAt = now + D.thinkSeconds
			if d.id ~= "Stand" and d.pose == "stand" and now >= d.movingUntil and core.Ready(f, now) then
				local pos = d.root.Position
				local target, distance = nearestPlayer(pos)
				if target and distance <= 45 then
					local across = Vector3.new(target.X - pos.X, 0, target.Z - pos.Z)
					if across.Magnitude > 0.5 and not f.pending then
						d.root.CFrame = CFrame.lookAt(pos, pos + across) -- turn to face the player
					end
					if d.id == "Swing" and distance <= D.swing.reach + 5 and now >= d.nextSwingAt and across.Magnitude > 0.5 then
						local kind = D.swing.pattern[d.swingIndex]
						local damage = if kind == "slam" then D.swing.slamDamage else D.swing.strikeDamage
						if core.DummyAttack(f, kind, across.Unit, D.swing.windup, damage, D.swing.reach) then
							d.nextSwingAt = now + D.swing.everySeconds
							d.swingIndex = d.swingIndex % #D.swing.pattern + 1
							if kind == "slam" then
								hop(d, D.swing.windup)
							end
						end
					end
				end
				if d.id == "Block" then
					core.DummyBlock(f, true)
				end
			end
		end
	end
end

return Dummies
