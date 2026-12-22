--!strict
-- D-128: how an Arena bot looks at each rank (Config.BotRanks). Looks only. Used by the server for the
-- bot you fight and by each player's device for the five that stand at the Arena (BotRow).
--   BotLooks.Rank(model, rank) -- once, on a freshly dressed body (Bots.dress names the parts)
local Config = require(script.Parent.Config)

local BotLooks = {}

-- these parts take the rank's metal; the clothes, the plate and the helmet keep the bot's own colours
local ARMOUR = { Glove = true, Belt = true, Shoulder = true, Band = true, CrownBand = true, CrownPoint = true, Crest = true, Horn = true, Leaf = true, Bloom = true }
local rgb = Color3.fromRGB

local function add(model: Model, to: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3, shape: Enum.PartType?, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size, p.Color = size, color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
	p.CFrame = to.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0 = to, p, offset
	weld.Parent = p
	p.Parent = model
	return p
end

local function sparkle(to: BasePart, color: Color3, rate: number)
	local e = Instance.new("ParticleEmitter")
	e.Name = "RankSparkle"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.8
	e.Rate = rate
	e.Lifetime = NumberRange.new(0.8, 1.6)
	e.Speed = NumberRange.new(0.6, 2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.32), NumberSequenceKeypoint.new(1, 0) })
	e.Parent = to
end

function BotLooks.Rank(model: Model, rank: number)
	local look = Config.BotRanks[rank]
	model:SetAttribute("Rank", rank)
	local chest = model:FindFirstChild("UpperTorso")
	if not look or rank <= 1 or not chest or not chest:IsA("BasePart") then
		return
	end
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and ARMOUR[p.Name] then
			p.Color = look.color
			p.Material = Enum.Material.SmoothPlastic
			p.Reflectance = if rank == 3 then 0.1 elseif rank == 4 then 0.05 else 0
		end
	end
	local c = chest.Size
	-- a medal in the rank's metal, bigger each time
	local s = 0.55 + rank * 0.1
	add(model, chest, "Medal", Vector3.new(0.14, s, s), CFrame.new(0, 0.12, -c.Z / 2 - 0.24) * CFrame.Angles(0, math.pi / 2, 0), look.light, Enum.PartType.Cylinder)
	add(model, chest, "MedalStar", Vector3.new(0.16, s * 0.45, s * 0.45), CFrame.new(0, 0.12, -c.Z / 2 - 0.26) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi / 4, 0, 0), look.color)
	if rank >= 3 then -- guards on the arms
		for _, name in ipairs({ "LeftLowerArm", "RightLowerArm" }) do
			local arm = model:FindFirstChild(name)
			if arm and arm:IsA("BasePart") then
				add(model, arm, "Bracer", Vector3.new(arm.Size.X + 0.16, arm.Size.Y * 0.55, arm.Size.Z + 0.16), CFrame.new(), look.color)
			end
		end
	end
	if rank == 4 then
		sparkle(chest, look.light, 5)
	elseif rank == 5 then
		-- the night sky in a body: deep blue, bright edges and a ring of light
		for _, p in ipairs(model:GetChildren()) do
			if p:IsA("BasePart") then
				if p.Name == "Eye" then
					p.Color, p.Material = rgb(120, 245, 255), Enum.Material.Neon
				elseif p.Name:find("Arm") or p.Name:find("Leg") or p.Name:find("Torso") or p.Name == "Head" or p.Name:find("Foot") then
					p.Color = if p.Name == "Head" then rgb(84, 58, 168) else rgb(56, 38, 124)
				elseif p.Name == "Plate" or p.Name == "Helmet" then
					p.Color = rgb(38, 26, 92)
				elseif p.Name == "Cape" then
					p.Color = rgb(206, 66, 214)
				elseif p.Name == "CrownBand" or p.Name == "CrownPoint" or p.Name == "Belt" or p.Name == "Crest" then
					p.Color = rgb(255, 206, 70)
				end
			end
		end
		for i = 0, 15 do
			local a = i / 16 * 2 * math.pi
			local r = c.X * 1.25
			add(model, chest, "Ring", Vector3.new(r * 0.42, 0.14, 0.2), CFrame.Angles(0.35, 0, 0.3) * CFrame.new(math.sin(a) * r, -0.3, math.cos(a) * r) * CFrame.Angles(0, a, 0), if i % 2 == 0 then rgb(255, 120, 230) else rgb(255, 214, 90), nil, true)
		end
		for i, at in ipairs({ Vector3.new(-0.4, 0.45, 0), Vector3.new(0.35, 0.3, 0), Vector3.new(-0.15, -0.5, 0), Vector3.new(0.45, -0.35, 0) }) do
			add(model, chest, "Star", Vector3.one * (0.12 + i % 2 * 0.05), CFrame.new(at.X * c.X * 0.8, at.Y * c.Y, -c.Z / 2 - 0.02), rgb(255, 255, 255), Enum.PartType.Ball, true)
		end
		sparkle(chest, look.light, 9)
	end
end

return BotLooks
