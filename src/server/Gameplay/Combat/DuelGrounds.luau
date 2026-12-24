--!strict
-- Stage 15 (COMBAT_DESIGN 6, D-084): the closed ground of a raid duel. Built when a duel starts and
-- removed when it ends, high above and far outside the map, so nobody else meets it. 90 x 90 studs,
-- empty in the middle, with 2 low walls, 1 ramp, 1 platform and 3 trees. Both sides are mirror
-- images. Placeholder parts (no final art). Only the two fighters load it (PersistentPerPlayer).
-- In overtime DuelGrounds.Close moves the walls in and sinks the props.
-- Stage 17: the Arena's courts are the same ground, smaller, with low walls, on the Arena's floor (`court`).
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)

local DuelGrounds = {}

local D = Config.Duel
local FLOOR = 2 -- thickness

export type Ground = {
	model: Model,
	centre: Vector3, -- on the floor
	walls: { { part: BasePart, dir: Vector3 } },
	props: { { part: BasePart, home: CFrame } },
	half: number, -- from the centre to a wall, now
	size: number, -- at the start, inside the walls
	thick: number, -- of a wall
	startStuds: number,
	name: string,
}

-- stands: this court floats alone, so the clients put seats and a crowd around it (CourtCrowd)
export type Court = { name: string, centre: Vector3, size: number, thick: number, wallHeight: number, startStuds: number, stands: boolean?, floor: Color3?, big: boolean? }
type Prop = { kind: string, x: number, z: number }
-- The fighters start at (0, -startStuds) and (0, +startStuds). Every layout is the same seen from
-- both sides: each prop lies on the middle line z = 0 or has a twin at -z.
-- floor: grass, sand or cobble; trim: the glowing edge; wall: under it (bright, like the plaza: D-125).
type Layout = { name: string, floor: Color3, trim: Color3, wall: Color3, props: { Prop } }
local LAYOUTS: { Layout } = {
	{
		name = "Meadow Well",
		floor = Color3.fromRGB(128, 205, 96),
		trim = Color3.fromRGB(110, 200, 255),
		wall = Color3.fromRGB(236, 224, 200),
		props = {
			{ kind = "low", x = 14, z = 15 }, { kind = "low", x = 14, z = -15 },
			{ kind = "platform", x = -34, z = 0 }, { kind = "ramp", x = -22, z = 0 },
			{ kind = "tree", x = 30, z = 20 }, { kind = "tree", x = 30, z = -20 }, { kind = "tree", x = 36, z = 0 },
		},
	},
	{
		name = "Old Orchard",
		floor = Color3.fromRGB(112, 190, 90),
		trim = Color3.fromRGB(255, 120, 110),
		wall = Color3.fromRGB(190, 135, 90),
		props = {
			{ kind = "lowSide", x = 20, z = 15 }, { kind = "lowSide", x = 20, z = -15 },
			{ kind = "platform", x = 36, z = 0 }, { kind = "ramp", x = 24, z = 0 },
			{ kind = "tree", x = -18, z = 26 }, { kind = "tree", x = -18, z = -26 }, { kind = "tree", x = -32, z = 0 },
		},
	},
	{
		name = "Ember Court",
		floor = Color3.fromRGB(226, 182, 118),
		trim = Color3.fromRGB(255, 150, 70),
		wall = Color3.fromRGB(214, 116, 84),
		props = {
			{ kind = "low", x = -20, z = 20 }, { kind = "low", x = -20, z = -20 },
			{ kind = "platform", x = -36, z = 0 }, { kind = "ramp", x = -24, z = 0 },
			{ kind = "tree", x = 24, z = 30 }, { kind = "tree", x = 24, z = -30 }, { kind = "tree", x = 30, z = 0 },
		},
	},
}
DuelGrounds.Count = #LAYOUTS
local COURT: Layout = {
	name = "Arena",
	floor = Color3.fromRGB(226, 180, 112), -- sand
	trim = Color3.fromRGB(255, 215, 90),
	wall = Color3.fromRGB(222, 84, 78),
	props = {
		{ kind = "low", x = 17, z = 13 }, { kind = "low", x = 17, z = -13 },
		{ kind = "low", x = -17, z = 13 }, { kind = "low", x = -17, z = -13 },
		{ kind = "lowSide", x = 27, z = 0 }, { kind = "lowSide", x = -27, z = 0 },
	},
}
-- the 2v2 court: more room, more cover, nothing high (everybody around can watch)
local BIG_COURT: { Prop } = {
	{ kind = "low", x = 22, z = 16 }, { kind = "low", x = 22, z = -16 },
	{ kind = "low", x = -22, z = 16 }, { kind = "low", x = -22, z = -16 },
	{ kind = "lowSide", x = 35, z = 0 }, { kind = "lowSide", x = -35, z = 0 }, { kind = "lowSide", x = 0, z = 0 },
}

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- `slot` 1 to Config.Duel.maxAtOnce: each duel has its own place. `viewers` load it for sure.
-- With `court` it stands there instead (the slot and the layout do not count then).
function DuelGrounds.Build(slot: number, layoutIndex: number, viewers: { Player }, court: Court?): Ground
	local layout = if court then COURT else LAYOUTS[layoutIndex]
	local centre = if court then court.centre else D.origin + Vector3.new(D.spacing * (slot - 1), 0, 0)
	local groundSize = if court then court.size else D.size
	local thick = if court then court.thick else D.wallThickness
	local seenHeight = if court then court.wallHeight else D.wallHeight
	local startStuds = if court then court.startStuds else D.startStuds
	local floorColor = if court and court.floor then court.floor else layout.floor
	local at = CFrame.new(centre)
	local half = groundSize / 2
	local model = Instance.new("Model")
	model.Name = if court then court.name else "DuelGround_" .. slot
	model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	if not court or court.stands then
		model:SetAttribute("Size", groundSize)
		model:SetAttribute("Thick", thick)
		model:SetAttribute("WallHeight", seenHeight)
		model:SetAttribute("Accent", layout.wall)
		model:SetAttribute("Stands", true)
	end

	local floor = part(model, "Floor", Vector3.new(groundSize + 2 * thick, FLOOR, groundSize + 2 * thick), at * CFrame.new(0, -FLOOR / 2, 0), floorColor)
	-- mown stripes, then flat marks: the middle, and the two starting places
	for i = -2, 2 do
		local stripe = part(model, "Stripe" .. i, Vector3.new(groundSize / 10, 0.02, groundSize), at * CFrame.new(i * groundSize / 5, 0.01, 0), floorColor:Lerp(Color3.new(1, 1, 1), 0.14))
		stripe.CanCollide, stripe.CanQuery, stripe.CanTouch = false, false, false
		stripe.CastShadow = false
	end
	for i, spec in ipairs({ { 0, 0, 22 }, { 0, startStuds, 8 }, { 0, -startStuds, 8 } }) do
		local ring = part(model, "Mark" .. i, Vector3.new(0.1, spec[3], spec[3]), at * CFrame.new(spec[1], 0.03, spec[2]) * CFrame.Angles(0, 0, math.pi / 2), floorColor:Lerp(Color3.new(1, 1, 1), 0.35))
		ring.Shape = Enum.PartType.Cylinder
		ring.CanCollide, ring.CanQuery, ring.CanTouch = false, false, false
	end
	model.PrimaryPart = floor

	local walls = {}
	for i, dir in ipairs({ Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis }) do
		-- The part is as high as the flight of an uppercut, so nobody leaves over the top. Its lower
		-- piece is what you see; the rest is invisible.
		local long = groundSize + 2 * thick
		local size = if dir.X ~= 0 then Vector3.new(thick, D.guardHeight, long) else Vector3.new(long, D.guardHeight, thick)
		local wall = part(model, "Wall" .. i, size, at * CFrame.new(dir * (half + thick / 2) + Vector3.new(0, D.guardHeight / 2, 0)), layout.trim)
		wall.Transparency = 1
		table.insert(walls, { part = wall :: BasePart, dir = dir })
		for _, look in ipairs({ { name = "Face", height = seenHeight, y = seenHeight / 2, grow = 0 }, { name = "Trim", height = 0.6, y = seenHeight, grow = 0.3 } }) do
			local seen = part(model, "Wall" .. i .. look.name, Vector3.new(size.X + look.grow, look.height, size.Z + look.grow), wall.CFrame * CFrame.new(0, look.y - D.guardHeight / 2, 0), if look.name == "Trim" then layout.trim else layout.wall)
			seen.Material = Enum.Material.SmoothPlastic
			seen.CanCollide, seen.CanQuery, seen.CanTouch = false, false, false
			table.insert(walls, { part = seen :: BasePart, dir = dir })
		end
	end

	local props = {}
	local function prop(name: string, size: Vector3, offset: CFrame, color: Color3): Part
		local p = part(model, name, size, at * offset, color)
		table.insert(props, { part = p :: BasePart, home = p.CFrame })
		return p
	end
	local stone = Color3.fromRGB(242, 236, 222)
	local straw, band = Color3.fromRGB(244, 204, 98), Color3.fromRGB(206, 120, 62)
	-- a row of hay bales with two bands each; the bands are looks only
	local function hay(size: Vector3, x: number, z: number)
		prop("LowWall", size, CFrame.new(x, size.Y / 2, z), straw)
		local along = size.X > size.Z
		for _, t in ipairs({ -0.36, -0.12, 0.12, 0.36 }) do
			local b = prop("Band", if along then Vector3.new(0.5, size.Y + 0.12, size.Z + 0.12) else Vector3.new(size.X + 0.12, size.Y + 0.12, 0.5), CFrame.new(x + (if along then t * size.X else 0), size.Y / 2, z + (if along then 0 else t * size.Z)), band)
			b.CanCollide, b.CanQuery, b.CanTouch = false, false, false
		end
	end
	for _, def in ipairs(if court and court.big then BIG_COURT else layout.props) do
		local x, z = def.x, def.z
		if def.kind == "low" then
			hay(Vector3.new(12, 3.5, 2), x, z)
		elseif def.kind == "lowSide" then
			hay(Vector3.new(2, 3.5, 12), x, z)
		elseif def.kind == "platform" then
			prop("Platform", Vector3.new(14, 4, 14), CFrame.new(x, 2, z), stone)
		elseif def.kind == "ramp" then
			-- a wedge rises toward its own +Z; that side is turned to the platform
			local ramp = Instance.new("WedgePart")
			ramp.Name = "Ramp"
			ramp.Size = Vector3.new(14, 4, 10)
			ramp.CFrame = at * CFrame.new(x, 2, z) * CFrame.Angles(0, if x < 0 then -math.pi / 2 else math.pi / 2, 0)
			ramp.Color = stone
			ramp.Anchored = true
			ramp.Material = Enum.Material.SmoothPlastic
			ramp.Parent = model
			table.insert(props, { part = ramp :: BasePart, home = ramp.CFrame })
		elseif def.kind == "tree" then
			prop("Trunk", Vector3.new(2, 12, 2), CFrame.new(x, 6, z), Color3.fromRGB(150, 98, 62))
			for _, ball in ipairs({ { 9, 0, 14.5, 0 }, { 6.5, 3, 12.5, 1.5 }, { 6, -2.8, 13, -1.5 } }) do
				local leaves = prop("Leaves", Vector3.one * ball[1], CFrame.new(x + ball[2], ball[3], z + ball[4]), Color3.fromRGB(94, 196, 84))
				leaves.Shape = Enum.PartType.Ball
				leaves.CanCollide, leaves.CanQuery, leaves.CanTouch = false, false, false
			end
		end
	end

	model.Parent = workspace
	for _, player in ipairs(viewers) do
		model:AddPersistentPlayer(player)
	end
	return { model = model, centre = centre, walls = walls, props = props, half = half, name = layout.name, size = groundSize, thick = thick, startStuds = startStuds }
end

-- `share` 0 to 1: how far the walls have come in (1: smallSize).
function DuelGrounds.Close(g: Ground, share: number)
	share = math.clamp(share, 0, 1)
	local half = (g.size + (D.smallSize - g.size) * share) / 2
	for _, w in ipairs(g.walls) do
		local p = w.part
		local out = g.centre + w.dir * (half + g.thick / 2)
		p.CFrame = CFrame.new(if w.dir.X ~= 0 then out.X else p.Position.X, p.Position.Y, if w.dir.Z ~= 0 then out.Z else p.Position.Z)
	end
	g.half = half
	-- the props are gone before the walls reach them
	local down = 19 * math.min(1, share / D.sinkShare)
	if #g.props > 0 then
		for _, prop in ipairs(g.props) do
			prop.part.CFrame = prop.home - Vector3.new(0, down, 0)
		end
		if share >= D.sinkShare then
			for _, prop in ipairs(g.props) do
				prop.part:Destroy()
			end
			table.clear(g.props)
		end
	end
end

-- Where fighter `side` (1 or -1) starts, facing the other one. across: studs beside the middle (2v2).
function DuelGrounds.Start(g: Ground, side: number, across: number?): CFrame
	local at = g.centre + Vector3.new(across or 0, 3.2, g.startStuds * side)
	return CFrame.lookAt(at, Vector3.new(at.X, at.Y, g.centre.Z))
end

-- nil while `p` is inside; otherwise the nearest good place (through a wall, under the floor).
function DuelGrounds.Outside(g: Ground, p: Vector3): Vector3?
	local x, y, z = p.X - g.centre.X, p.Y - g.centre.Y, p.Z - g.centre.Z
	local room = g.half + 1.5
	if math.abs(x) <= room and math.abs(z) <= room and y > -4 and y < D.guardHeight + 10 then
		return nil
	end
	local keep = g.half - 3
	return g.centre + Vector3.new(math.clamp(x, -keep, keep), 3.5, math.clamp(z, -keep, keep))
end

return DuelGrounds
