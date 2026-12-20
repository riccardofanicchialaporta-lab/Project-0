--!strict
-- Small solid things that fly off a hit (D-100), all local parts from fixed pools:
--   Needles  thin bright splinters, gone in a blink (the "crack" of a hit)
--   Petals   flower petals in the Battle Pet's colour that tumble down: our own look
--   Rocks    chunks in the colour of the ground they come from; Crater also pushes a ring of
--            them up out of the floor, which sinks back a second later
-- They are moved here by hand (no physics, nothing can touch them), and only while some fly.
local Assets = require(script.Parent:WaitForChild("FxAssets")) :: any
local World = require(script.Parent:WaitForChild("FxWorld")) :: any

local FxDebris = {}

local WHITE = Color3.new(1, 1, 1)
local SIZES = { needle = 26, petal = 44, rock = 34 }

type Bit = {
	part: Part,
	active: boolean,
	position: Vector3,
	velocity: Vector3,
	turn: CFrame,
	axis: Vector3,
	spin: number, -- radians per second
	bornAt: number,
	life: number,
	gravity: number,
	drag: number, -- share of the speed lost per second
	floor: number?, -- rocks stop here
	rise: number?, -- a crater stone: comes up this far, waits, sinks again
	along: boolean, -- points where it flies
	fadeFrom: number, -- share of its life after which it fades
}
type Pool = { bits: { Bit }, next: number }

local built = 0
local pools: { [string]: Pool } = {}
local parts: { BasePart } = {} -- reused every frame for the one bulk move
local frames: { CFrame } = {}

local function build(kind: string, count: number, parent: Instance): Pool
	local bits: { Bit } = {}
	for i = 1, count do
		local part = World.Part(kind .. i, parent)
		if kind == "needle" then
			part.Material = Enum.Material.Neon
			part.Size = Vector3.new(0.1, 0.1, 2)
		elseif kind == "petal" then
			part.Material = Enum.Material.SmoothPlastic
			part.Size = Vector3.new(0.42, 0.07, 0.62)
			local mesh = Instance.new("SpecialMesh") -- a flat egg: reads as a petal
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		table.insert(bits, {
			part = part,
			active = false,
			position = Vector3.zero,
			velocity = Vector3.zero,
			turn = CFrame.identity,
			axis = Vector3.yAxis,
			spin = 0,
			bornAt = 0,
			life = 1,
			gravity = 0,
			drag = 0,
			floor = nil,
			rise = nil,
			along = false,
			fadeFrom = 0.5,
		})
	end
	return { bits = bits, next = 1 }
end

local function ensure()
	local folder, _, generation = World.Get()
	if built == generation then
		return
	end
	built = generation
	pools = {}
	for kind, count in pairs(SIZES) do
		pools[kind] = build(kind, count, folder)
	end
end

local function place(bit: Bit, age: number): CFrame
	local rise = bit.rise
	if rise then
		-- up in a blink, still for a while, then slowly back into the ground
		local up = if age < 0.08 then age / 0.08 elseif age < bit.life * 0.7 then 1 else 1 - (age - bit.life * 0.7) / (bit.life * 0.3)
		return CFrame.new(bit.position + Vector3.new(0, rise * (up - 1), 0)) * bit.turn
	end
	if bit.along and bit.velocity.Magnitude > 0.1 then
		return CFrame.lookAlong(bit.position, bit.velocity, if math.abs(bit.velocity.Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis)
	end
	return CFrame.new(bit.position) * CFrame.fromAxisAngle(bit.axis, bit.spin * age) * bit.turn
end

local wake = World.Register(function(dt: number, now: number): boolean
	dt = math.min(dt, 0.1)
	table.clear(parts)
	table.clear(frames)
	for _, pool in pairs(pools) do
		for _, bit in ipairs(pool.bits) do
			if bit.active then
				local age = now - bit.bornAt
				if age >= bit.life then
					bit.active = false
					bit.part.Transparency = 1
				else
					if not bit.rise then
						bit.velocity = bit.velocity * math.exp(-bit.drag * dt) - Vector3.new(0, bit.gravity * dt, 0)
						bit.position += bit.velocity * dt
						local floor = bit.floor
						if floor and bit.position.Y < floor then
							bit.position = Vector3.new(bit.position.X, floor, bit.position.Z)
							-- one small hop, then it lies there
							local v = bit.velocity
							bit.velocity = if v.Y < -14 then Vector3.new(v.X * 0.5, -v.Y * 0.3, v.Z * 0.5) else Vector3.zero
							if bit.velocity == Vector3.zero then
								bit.turn = CFrame.fromAxisAngle(bit.axis, bit.spin * age) * bit.turn
								bit.spin = 0
								bit.gravity = 0
								bit.floor = nil
							end
						end
					end
					local faded = math.clamp((age / bit.life - bit.fadeFrom) / (1 - bit.fadeFrom), 0, 1)
					if faded > 0 then
						bit.part.Transparency = faded
					end
					table.insert(parts, bit.part)
					table.insert(frames, place(bit, age))
				end
			end
		end
	end
	if #parts == 0 then
		return false
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	return true
end) :: () -> ()

local function take(kind: string, position: Vector3, velocity: Vector3, life: number): Bit
	local pool = pools[kind]
	local bit = pool.bits[pool.next]
	pool.next = pool.next % #pool.bits + 1
	bit.active = true
	bit.position = position
	bit.velocity = velocity
	bit.bornAt = os.clock()
	bit.life = life
	bit.turn = CFrame.Angles(math.random() * 6.28, math.random() * 6.28, math.random() * 6.28)
	bit.axis = (Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) + Vector3.new(0, 0.01, 0)).Unit
	bit.spin = 0
	bit.gravity = 0
	bit.drag = 0
	bit.floor = nil
	bit.rise = nil
	bit.along = false
	bit.fadeFrom = 0.5
	return bit
end

local function show(bit: Bit)
	bit.part.CFrame = place(bit, 0)
	bit.part.Transparency = 0
end

-- A direction inside a cone of `degrees` around `direction`.
local function inCone(direction: Vector3, degrees: number): Vector3
	local tilt = math.rad(degrees) * math.sqrt(math.random())
	local around = math.random() * 2 * math.pi
	local frame = World.Along(Vector3.zero, direction)
	return (frame * CFrame.Angles(0, around, 0) * CFrame.Angles(tilt, 0, 0)).UpVector
end

----------------------------------------------------------------------------------------------
-- API
----------------------------------------------------------------------------------------------
function FxDebris.Prepare()
	ensure()
end

function FxDebris.Needles(position: Vector3, direction: Vector3, color: Color3, count: number, speed: number, length: number, spread: number)
	ensure()
	for i = 1, Assets.Count(count) do
		local way = inCone(direction, spread)
		local bit = take("needle", position + way * 0.6, way * speed * (0.6 + math.random() * 0.4), 0.1 + math.random() * 0.1)
		bit.along = true
		bit.drag = 9
		bit.fadeFrom = 0.4
		bit.part.Color = if i % 3 == 0 then color else color:Lerp(WHITE, 0.7)
		bit.part.Size = Vector3.new(0.09, 0.09, length * (0.6 + math.random() * 0.6))
		show(bit)
	end
	wake()
end

function FxDebris.Petals(position: Vector3, direction: Vector3, color: Color3, count: number, speed: number, spread: number)
	ensure()
	for i = 1, Assets.Count(count) do
		local bit = take("petal", position, inCone(direction, spread) * speed * (0.35 + math.random() * 0.65), 0.7 + math.random() * 0.7)
		bit.gravity = 13
		bit.drag = 3.2 -- bursts out, then floats down
		bit.spin = 5 + math.random() * 9
		bit.fadeFrom = 0.65
		-- mostly the pet's colour, some nearly white like moonlit blossom
		bit.part.Color = color:Lerp(WHITE, if i % 3 == 0 then 0.75 else 0.15)
		show(bit)
	end
	wake()
end

function FxDebris.Rocks(position: Vector3, direction: Vector3, color: Color3, material: Enum.Material, count: number, speed: number, spread: number, floor: number?)
	ensure()
	for _ = 1, Assets.Count(count) do
		local size = 0.3 + math.random() * 0.6
		local bit = take("rock", position, inCone(direction, spread) * speed * (0.5 + math.random() * 0.5), 0.9 + math.random() * 0.5)
		bit.gravity = 95
		bit.spin = 8 + math.random() * 10
		bit.floor = if floor then floor + size * 0.3 else nil
		bit.fadeFrom = 0.8
		bit.part.Size = Vector3.new(size, size * 0.8, size * 1.1)
		bit.part.Color = color
		bit.part.Material = material
		show(bit)
	end
	wake()
end

-- Stones pushed up in a circle, leaning outward.
function FxDebris.Crater(position: Vector3, radius: number, color: Color3, material: Enum.Material, count: number, seconds: number)
	ensure()
	local n = Assets.Count(count)
	local start = math.random() * 2 * math.pi
	for i = 1, n do
		local angle = start + (i + math.random() * 0.4) / n * 2 * math.pi
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local size = radius * (0.2 + math.random() * 0.16)
		local bit = take("rock", position + out * radius * (0.85 + math.random() * 0.25), Vector3.zero, seconds * (0.85 + math.random() * 0.3))
		bit.rise = size
		bit.turn = CFrame.lookAlong(Vector3.zero, out) * CFrame.Angles(math.rad(-20 - math.random() * 25), 0, math.rad(math.random(-15, 15)))
		bit.fadeFrom = 0.97
		bit.part.Size = Vector3.new(size * 1.5, size, size * 0.8)
		bit.part.Color = color:Lerp(Color3.new(0, 0, 0), math.random() * 0.2)
		bit.part.Material = material
		show(bit)
	end
	wake()
end

return FxDebris
