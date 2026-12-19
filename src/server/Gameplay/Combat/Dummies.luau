--!strict
-- Stage 13: the three training dummies of the test yard. They teach the guessing game
-- (COMBAT_DESIGN 3): Strike beats Slam, Block beats Strike, Slam beats Block.
--   Stand  just stands: practise the four hits
--   Block  always blocks and turns to face you: only a Slam (or six hits) gets through
--   Swing  swings slowly, a Strike and a Slam in turn: block the Strike, hit first to stop the Slam
-- A dummy is a fighter like a player (Combat.luau holds its health and state). This module
-- only builds the placeholder model, shows its state, and decides when it swings.
-- The server owns and moves the models (anchored), so their knockback is done here.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Zones = require(script.Parent.Zones)

local Dummies = {}

local C = Config.Combat
local D = C.dummies
local BODY_HEIGHT = 5
local STRAW = Color3.fromRGB(222, 192, 112)

export type Dummy = {
	id: string,
	name: string,
	hint: string,
	model: Model,
	root: BasePart,
	shield: BasePart,
	label: TextLabel,
	home: CFrame, -- the root when standing at its spot
	pose: string, -- "stand" | "down"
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

local function piece(model: Model, root: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CFrame = root.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = root, p
	weld.Parent = p
	p.Parent = model
	return p
end

-- `spot` is on the yard floor, facing the way the dummy should look.
function Dummies.Create(parent: Instance, def: { id: string, name: string, hint: string }, spot: CFrame): Dummy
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
	root.CFrame = home
	root.Parent = model
	model.PrimaryPart = root
	local head = piece(model, root, "Head", Vector3.new(1.9, 1.9, 1.9), CFrame.new(0, BODY_HEIGHT / 2 + 0.95, 0), STRAW)
	head.Shape = Enum.PartType.Ball
	piece(model, root, "Face", Vector3.new(1.1, 0.5, 0.3), CFrame.new(0, BODY_HEIGHT / 2 + 1, -0.9), Color3.fromRGB(70, 55, 40))
	piece(model, root, "Arms", Vector3.new(5.4, 0.8, 0.8), CFrame.new(0, 1.2, 0), STRAW)
	local shield = piece(model, root, "Shield", Vector3.new(3.6, 4.2, 0.4), CFrame.new(0, 0.2, -1.5), Color3.fromRGB(90, 150, 255))
	shield.Material = Enum.Material.ForceField
	shield.Transparency = 1

	local bb = Instance.new("BillboardGui")
	bb.Name = "Label"
	bb.Size = UDim2.fromScale(9, 3)
	bb.StudsOffset = Vector3.new(0, BODY_HEIGHT / 2 + 4, 0)
	bb.MaxDistance = 70
	bb.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
	label.BackgroundTransparency = 0.3
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Text = def.name
	label.Parent = bb
	bb.Parent = root

	model:SetAttribute("DummyKind", def.id)
	CollectionService:AddTag(model, "CombatDummy")
	model.Parent = parent
	local d: Dummy = {
		id = def.id,
		name = def.name,
		hint = def.hint,
		model = model,
		root = root,
		shield = shield,
		label = label,
		home = home,
		pose = "stand",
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

-- Lying on its back where it is; if it was just knocked away, it slides there lying down.
local function layDown(d: Dummy)
	local floorY = d.home.Y - BODY_HEIGHT / 2
	local facing = d.root.CFrame.Rotation
	local function lying(p: Vector3): CFrame
		return CFrame.new(p.X, floorY + 0.9, p.Z) * facing * CFrame.Angles(math.pi / 2, 0, 0)
	end
	d.hop += 1 -- a hop in progress is over
	if d.tween then
		d.tween:Cancel()
		d.tween = nil
	end
	d.root.CFrame = lying(d.root.Position)
	local to = d.pushTo
	d.pushTo = nil
	if to then
		slide(d, lying(to), 0.3, Enum.EasingStyle.Quad)
	end
end

-- Knocked away by a fourth hit: as far as the yard allows (never through the wall).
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
	if d.pose == "down" then
		slide(d, d.root.CFrame + dir * reach, 0.3, Enum.EasingStyle.Quad) -- already lying: just slides
	else
		d.pushTo = from + dir * reach -- Dummies.Show lays it down in a moment and slides it there
	end
end

function Dummies.Reset(d: Dummy)
	d.pushTo = nil
end

-- Shows the fighter's state on the model: label, shield, standing or lying.
function Dummies.Show(d: Dummy, f: any, now: number)
	local hint = d.hint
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
	if down and d.pose ~= "down" then
		d.pose = "down"
		layDown(d)
	elseif not down and d.pose == "down" then
		d.pose = "stand"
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
