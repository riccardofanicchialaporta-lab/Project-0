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

export type Court = { name: string, centre: Vector3, size: number, thick: number, wallHeight: number, startStuds: number }
type Prop = { kind: string, x: number, z: number }
-- The fighters start at (0, -startStuds) and (0, +startStuds). Every layout is the same seen from
-- both sides: each prop lies on the middle line z = 0 or has a twin at -z.
type Layout = { name: string, floor: Color3, trim: Color3, props: { Prop } }
local LAYOUTS: { Layout } = {
	{
		name = "Moonwell",
		floor = Color3.fromRGB(62, 70, 104),
		trim = Color3.fromRGB(150, 190, 255),
		props = {
			{ kind = "low", x = 14, z = 15 }, { kind = "low", x = 14, z = -15 },
			{ kind = "platform", x = -34, z = 0 }, { kind = "ramp", x = -22, z = 0 },
			{ kind = "tree", x = 30, z = 20 }, { kind = "tree", x = 30, z = -20 }, { kind = "tree", x = 36, z = 0 },
		},
	},
	{
		name = "Old Orchard",
		floor = Color3.fromRGB(58, 84, 66),
		trim = Color3.fromRGB(150, 235, 170),
		props = {
			{ kind = "lowSide", x = 20, z = 15 }, { kind = "lowSide", x = 20, z = -15 },
			{ kind = "platform", x = 36, z = 0 }, { kind = "ramp", x = 24, z = 0 },
			{ kind = "tree", x = -18, z = 26 }, { kind = "tree", x = -18, z = -26 }, { kind = "tree", x = -32, z = 0 },
		},
	},
	{
		name = "Ember Court",
		floor = Color3.fromRGB(92, 66, 70),
		trim = Color3.fromRGB(255, 180, 120),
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
	floor = Color3.fromRGB(84, 76, 120),
	trim = Color3.fromRGB(255, 215, 110),
	props = {
		{ kind = "low", x = 17, z = 13 }, { kind = "low", x = 17, z = -13 },
		{ kind = "low", x = -17, z = 13 }, { kind = "low", x = -17, z = -13 },
		{ kind = "tree", x = 27, z = 0 }, { kind = "tree", x = -27, z = 0 },
	},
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
	local at = CFrame.new(centre)
	local half = groundSize / 2
	local model = Instance.new("Model")
	model.Name = if court then court.name else "DuelGround_" .. slot
	model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer

	local floor = part(model, "Floor", Vector3.new(groundSize + 2 * thick, FLOOR, groundSize + 2 * thick), at * CFrame.new(0, -FLOOR / 2, 0), layout.floor)
	floor.Material = Enum.Material.Slate
	-- flat marks: the middle, and the two starting places
	for i, spec in ipairs({ { 0, 0, 22 }, { 0, startStuds, 8 }, { 0, -startStuds, 8 } }) do
		local ring = part(model, "Mark" .. i, Vector3.new(0.1, spec[3], spec[3]), at * CFrame.new(spec[1], 0.03, spec[2]) * CFrame.Angles(0, 0, math.pi / 2), layout.floor:Lerp(layout.trim, 0.35))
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
			local seen = part(model, "Wall" .. i .. look.name, Vector3.new(size.X + look.grow, look.height, size.Z + look.grow), wall.CFrame * CFrame.new(0, look.y - D.guardHeight / 2, 0), if look.name == "Trim" then layout.trim else layout.floor:Lerp(Color3.new(0, 0, 0), 0.25))
			seen.Material = if look.name == "Trim" then Enum.Material.Neon else Enum.Material.Slate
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
	local stone = layout.floor:Lerp(Color3.new(1, 1, 1), 0.25)
	for _, def in ipairs(layout.props) do
		local x, z = def.x, def.z
		if def.kind == "low" then
			prop("LowWall", Vector3.new(12, 3.5, 2), CFrame.new(x, 1.75, z), stone)
		elseif def.kind == "lowSide" then
			prop("LowWall", Vector3.new(2, 3.5, 12), CFrame.new(x, 1.75, z), stone)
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
			prop("Trunk", Vector3.new(2, 12, 2), CFrame.new(x, 6, z), Color3.fromRGB(96, 72, 58))
			local leaves = prop("Leaves", Vector3.new(9, 9, 9), CFrame.new(x, 14, z), layout.trim:Lerp(Color3.fromRGB(60, 110, 80), 0.6))
			leaves.Shape = Enum.PartType.Ball
			leaves.CanCollide, leaves.CanQuery, leaves.CanTouch = false, false, false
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

-- Where fighter `side` (1 or -1) starts, facing the other one.
function DuelGrounds.Start(g: Ground, side: number): CFrame
	local at = g.centre + Vector3.new(0, 3.2, g.startStuds * side)
	return CFrame.lookAt(at, Vector3.new(g.centre.X, at.Y, g.centre.Z))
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
