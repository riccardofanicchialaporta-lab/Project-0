--!strict
-- Stage 13: the fighting pet's placeholder body (a few grey parts, no art yet).
-- It follows its player while a test pet is picked, stands beside the target during a fight,
-- jumps onto the target for a hold (Grip), and gets a large glowing shape around it during
-- Moonbond ("grows into a huge spirit"). The server owns it; two constraints pull it to the
-- place the server sets 10 times a second, so it moves smoothly without per-frame code.
-- Looks only: every hit the pet makes is decided in Combat.luau.
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local SignLook = require(game:GetService("ReplicatedStorage").Shared.Gameplay.SignLook)
local CollectionService = game:GetService("CollectionService")

local BattlePet = {}

-- D-111: the look of a pet variant on its parts (placeholder looks, no art). Set once when the
-- body is made; nothing runs per frame on the server. Disco and Rainbow get a tag, and each
-- player's own screen changes their colours in one shared loop, only for pets near the camera.
local sparkle = ColorSequence.new(Color3.fromRGB(255, 250, 200), Color3.fromRGB(255, 255, 255))
function BattlePet.Dress(parts: { BasePart }, variant: string?)
	local v = Config.GetVariant(variant)
	if not v or v.look == "none" then
		return
	end
	for i, p in ipairs(parts) do
		p:SetAttribute("PetVariant", v.id)
		if v.look == "sparkle" then
			p.Color = p.Color:Lerp(v.color, 0.35)
			p.Material = Enum.Material.SmoothPlastic
			p.Reflectance = 0.15
		elseif v.look == "metal" then
			p.Color = p.Color:Lerp(v.color, 0.8)
			p.Material = Enum.Material.Metal
			p.Reflectance = 0.35
		elseif v.look == "glass" then
			p.Color = p.Color:Lerp(v.color, 0.8)
			p.Material = Enum.Material.Glass
			p.Transparency = 0.25
			p.Reflectance = 0.2
		else -- disco, rainbow
			p.Material = Enum.Material.Neon
			p.Color = v.color
			p:SetAttribute("PetCycle", v.look)
			CollectionService:AddTag(p, "PetVariantCycle")
		end
		if i == 1 and v.look ~= "metal" then
			-- a few slow sparkles on the main part (Shiny, Diamond, Ruby, Disco, Rainbow)
			local e = Instance.new("ParticleEmitter")
			e.Name = "VariantSparkle"
			e.Color = if v.look == "sparkle" then sparkle else ColorSequence.new(v.color)
			e.LightEmission = 1
			e.Size = NumberSequence.new(0.25, 0)
			e.Lifetime = NumberRange.new(0.6, 1)
			e.Speed = NumberRange.new(0.5, 1.5)
			e.SpreadAngle = Vector2.new(180, 180)
			e.Rate = if v.look == "sparkle" then 4 else 2.5
			e.Parent = p
		end
	end
end

-- D-123: tells every screen which pet this body is; PetBodies (client) shows the real model there.
-- follow: it walks behind its player by itself. size: 1, or bigger for a Huge pet.
function BattlePet.Mark(body: BasePart, species: string, variant: string?, size: number, follow: boolean)
	body:SetAttribute("Species", species)
	body:SetAttribute("Variant", variant or "Normal")
	body:SetAttribute("Size", size)
	body:SetAttribute("Follow", follow or nil)
	CollectionService:AddTag(body, "PetBody")
end

type Pet = {
	model: Model,
	body: BasePart,
	move: AlignPosition,
	turn: AlignOrientation,
	spirit: BasePart?,
	lungeTo: Vector3?,
	lungeUntil: number,
	label: TextLabel,
}

local pets: { [any]: Pet } = {}
local folder: Folder? = nil

local function home(): Folder
	local f = folder
	if not f or not f.Parent then
		local made = Instance.new("Folder")
		made.Name = "CombatPets"
		made.Parent = workspace
		folder = made
		f = made
	end
	return f :: Folder
end

local function piece(model: Model, body: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CFrame = body.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = body, p
	weld.Parent = p
	p.Parent = model
	return p
end

-- Gives `key` (a fighter) the pet `def`, or takes the pet away (def = nil).
-- Stage 14: `at` places a pet that has no player beside it (a Guardian at home), `scale` its size.
-- D-111: `variant` its look; a Huge pet is Config.PetVariants.huge.scale times bigger.
function BattlePet.Set(key: any, def: Config.CombatPet?, ownerRoot: BasePart?, at: CFrame?, scale: number?, variant: string?, huge: boolean?)
	local old = pets[key]
	if old then
		pets[key] = nil
		old.model:Destroy()
	end
	local start = at or (ownerRoot and ownerRoot.CFrame * CFrame.new(3.5, -1.2, 2.5))
	if not def or not start then
		return
	end
	local k = (scale or 1) * (if huge then Config.PetVariants.huge.scale else 1)
	local model = Instance.new("Model")
	model.Name = "BattlePet_" .. def.id
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(1.8, 1.6, 3.2) * k
	body.Color = def.color
	body.Material = Enum.Material.SmoothPlastic
	body.CanCollide, body.CanQuery, body.CanTouch = false, false, false
	body.CFrame = start
	body.Parent = model
	model.PrimaryPart = body
	piece(model, body, "Head", Vector3.new(1.3, 1.3, 1.3) * k, CFrame.new(0, 0.7 * k, -1.9 * k), def.color)
	if def.role == "Raider" then
		piece(model, body, "Wings", Vector3.new(4.2, 0.2, 1.5) * k, CFrame.new(0, 0.7 * k, 0.2 * k), def.color)
	else
		piece(model, body, "Tail", Vector3.new(0.4, 0.4, 1.5) * k, CFrame.new(0, 0.5 * k, 2.2 * k), def.color)
	end
	local attachment = Instance.new("Attachment")
	attachment.Parent = body
	local move = Instance.new("AlignPosition")
	move.Mode = Enum.PositionAlignmentMode.OneAttachment
	move.Attachment0 = attachment
	move.Position = body.Position
	move.MaxForce = 1e6
	move.MaxVelocity = 160
	move.Responsiveness = 35
	move.Parent = body
	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = attachment
	turn.CFrame = start.Rotation
	turn.MaxTorque = 1e6
	turn.Responsiveness = 30
	turn.Parent = body

	local bb = Instance.new("BillboardGui")
	bb.PlayerToHideFrom = if ownerRoot and not at then game:GetService("Players"):GetPlayerFromCharacter(ownerRoot.Parent) else nil -- (you know your own pet)
	bb.Size = UDim2.fromOffset(130, 22)
	bb.StudsOffset = Vector3.new(0, 3.4 * k, 0)
	bb.MaxDistance = 60
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	SignLook.Dress(t, nil, 2)
	t.TextScaled = true
	t.Text = Config.PetTitle(def.name, variant, huge)
	t.Parent = bb
	bb.Parent = body
	local parts = { body }
	for _, c in ipairs(model:GetChildren()) do
		if c:IsA("BasePart") and c ~= body then
			table.insert(parts, c)
		end
	end
	BattlePet.Dress(parts, variant)
	BattlePet.Mark(body, def.id, variant, k, false)
	if type(key) == "table" and typeof(key.inst) == "Instance" then
		-- whose pet this is, for the screens (its attacks are drawn there)
		local owner = Instance.new("ObjectValue")
		owner.Name = "Owner"
		owner.Value = key.inst
		owner.Parent = body
	end

	model.Parent = home()
	pcall(function()
		body:SetNetworkOwner(nil) -- the server moves it
	end)
	pets[key] = { model = model, body = body, move = move, turn = turn, spirit = nil, lungeTo = nil, lungeUntil = 0, label = t }
end

-- Stage 14, for a pet the server walks itself (Combat/Guardians).
function BattlePet.Body(key: any): (Model?, BasePart?, TextLabel?)
	local pet = pets[key]
	if pet and pet.body.Parent then
		return pet.model, pet.body, pet.label
	end
	return nil, nil, nil
end

function BattlePet.Walk(key: any, goal: Vector3, look: Vector3?, speed: number)
	local pet = pets[key]
	if not pet or not pet.body.Parent then
		return
	end
	pet.move.MaxVelocity = speed
	pet.move.Position = goal
	local flatLook = if look then Vector3.new(look.X, 0, look.Z) else Vector3.zero
	if flatLook.Magnitude > 0.1 then
		pet.turn.CFrame = CFrame.lookAt(Vector3.zero, flatLook)
	end
end

-- The pet jumps to `position` and stays there for `seconds` (Grip holds the enemy).
function BattlePet.Lunge(key: any, position: Vector3, seconds: number)
	local pet = pets[key]
	if pet then
		pet.lungeTo = position
		pet.lungeUntil = os.clock() + seconds
	end
end

-- Where the pet should be now. `targetPosition` is the fighter being fought, if any.
function BattlePet.Step(key: any, ownerRoot: BasePart, targetPosition: Vector3?, spirit: boolean, now: number)
	local pet = pets[key]
	if not pet or not pet.body.Parent then
		return
	end
	local owner = ownerRoot.Position
	local goal: Vector3
	local look = ownerRoot.CFrame.LookVector
	local lunge = pet.lungeTo
	if lunge and now < pet.lungeUntil then
		goal = lunge
	elseif targetPosition then
		-- beside the target, on the side that keeps it out of the line between the fighters
		local across = Vector3.new(targetPosition.X - owner.X, 0, targetPosition.Z - owner.Z)
		local side = if across.Magnitude > 0.5 then across.Unit:Cross(Vector3.yAxis) else ownerRoot.CFrame.RightVector
		goal = targetPosition + side * 3.5 - Vector3.new(0, 1.2, 0)
		if across.Magnitude > 0.5 then
			look = across.Unit
		end
	else
		goal = (ownerRoot.CFrame * CFrame.new(3.5, -1.2, 2.5)).Position
	end
	if (pet.body.Position - goal).Magnitude > 80 then
		pet.body.CFrame = CFrame.new(goal) -- the player was moved far away: the pet goes along
		pet.body.AssemblyLinearVelocity = Vector3.zero
	end
	pet.move.Position = goal
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude > 0.1 then
		pet.turn.CFrame = CFrame.lookAt(Vector3.zero, flatLook)
	end
	local glow = pet.spirit
	if spirit and not glow then
		local made = piece(pet.model, pet.body, "Spirit", Vector3.new(8, 8, 8), CFrame.new(0, 1.8, 0), Color3.fromRGB(190, 215, 255))
		pet.spirit = made
		made.Material = Enum.Material.Neon
		made.Transparency = 0.55
		made.Shape = Enum.PartType.Ball
	elseif not spirit and glow then
		glow:Destroy()
		pet.spirit = nil
	end
end

return BattlePet
