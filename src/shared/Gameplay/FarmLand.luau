--!strict
-- D-130: the shape of one farm, for the server and for every screen. A farm is 160 by 180 studs with ten
-- beds of soil, two in a row on both sides of a path. You own the first two; each Level and Coin step adds
-- one. A plant can stand anywhere on a bed you own, a little apart from the others.
-- All places here are "farm places": studs from the hidden part Starter_60x60 of the lot (x to the side,
-- z away from the gate). Only numbers, no game state: safe to use anywhere.
local L = {}

L.beds = 10
L.startBeds = 2
L.perBed = 12 -- plants that fit on each bed you own (D-153; 8 before)
L.half = Vector2.new(31, 13) -- half a bed
L.edge = 2.6 -- studs a plant keeps from the edge of its bed
L.gap = 5 -- studs between two plants
L.top = 1.22 -- the top of the soil above the middle of Starter_60x60
L.lot = { x0 = -80, x1 = 80, z0 = -40, z1 = 140 } -- the fence
L.reach = 17 -- studs from your body to the soil you plant

function L.BedCentre(bed: number): (number, number)
	return if bed % 2 == 1 then -43 else 43, -5 + 31 * ((bed - 1) // 2)
end

-- The bed this farm place is on (with room to the edge), among the first `beds`; or nil.
function L.BedAt(x: number, z: number, beds: number, edge: number?): number?
	local e = (edge or L.edge) - 0.001 -- the server rounds a place to 0.1: the very edge still counts
	for bed = 1, math.min(beds, L.beds) do
		local cx, cz = L.BedCentre(bed)
		if math.abs(x - cx) <= L.half.X - e and math.abs(z - cz) <= L.half.Y - e then
			return bed
		end
	end
	return nil
end

-- Where plant number `index` stood when a bed held 8: for saved plants without a place of their own.
function L.OldSpot(index: number): (number, number)
	local cx, cz = L.BedCentre((index - 1) // 8 + 1)
	local k = (index - 1) % 8
	return cx + (k % 4 - 1.5) * 15, cz + (k // 4 - 0.5) * 13
end

-- The usual place of plant number `index` (four by three on each bed), for a plant without its own place.
function L.Spot(index: number): (number, number)
	local bed = (index - 1) // L.perBed + 1
	local k = (index - 1) % L.perBed
	local cx, cz = L.BedCentre(bed)
	return cx + (k % 4 - 1.5) * 15, cz + (k // 4 - 1) * 9
end

export type Place = { x: number, z: number }

-- May a plant stand here? `taken`: the places of the plants that are there.
function L.Free(x: number, z: number, beds: number, taken: { Place }): boolean
	if x ~= x or z ~= z or not L.BedAt(x, z, beds) then
		return false
	end
	for _, p in ipairs(taken) do
		if (p.x - x) ^ 2 + (p.z - z) ^ 2 < L.gap * L.gap - 0.01 then
			return false
		end
	end
	return true
end

-- The free place nearest to (x, z), at most `far` studs away; or nil.
function L.Nearest(x: number, z: number, beds: number, taken: { Place }, far: number): (number?, number?)
	if L.Free(x, z, beds, taken) then
		return x, z
	end
	for ring = 1, math.ceil(far / 1.6) do
		local r = ring * 1.6
		local n = math.max(6, math.floor(r * 2.2))
		for i = 0, n - 1 do
			local a = i / n * 2 * math.pi
			local px, pz = x + math.cos(a) * r, z + math.sin(a) * r
			if L.Free(px, pz, beds, taken) then
				return px, pz
			end
		end
	end
	return nil, nil
end

function L.Base(lot: Instance?): BasePart?
	local b = lot and lot:FindFirstChild("Starter_60x60", true)
	return if b and b:IsA("BasePart") then b else nil
end

-- The place and turn of the farm. The server writes it on the lot, because a far farm's parts may not be
-- on this device yet (streaming).
function L.Frame(lot: Instance?): CFrame?
	local known = lot and lot:GetAttribute("Frame")
	if typeof(known) == "CFrame" then
		return known
	end
	local base = L.Base(lot)
	return if base then base.CFrame else nil
end

-- The world place of a farm place (on top of the soil), or nil without a farm.
function L.World(lot: Instance?, x: number, z: number, up: number?): CFrame?
	local base = L.Frame(lot)
	return if base then base * CFrame.new(x, L.top + (up or 0), z) else nil
end

function L.Local(lot: Instance?, at: Vector3): (number?, number?)
	local base = L.Frame(lot)
	if not base then
		return nil, nil
	end
	local p = base:PointToObjectSpace(at)
	return p.X, p.Z
end

-- Studs from the fence of this farm: 0 inside it. (math.huge without a farm.)
function L.Outside(lot: Instance?, at: Vector3): number
	local x, z = L.Local(lot, at)
	if not x or not z then
		return math.huge
	end
	local dx = math.max(L.lot.x0 - x, x - L.lot.x1, 0)
	local dz = math.max(L.lot.z0 - z, z - L.lot.z1, 0)
	return math.sqrt(dx * dx + dz * dz)
end

-- The middle of the whole farm, on the grass.
function L.Centre(lot: Instance?): Vector3?
	local base = L.Frame(lot)
	return if base then (base * CFrame.new((L.lot.x0 + L.lot.x1) / 2, 0, (L.lot.z0 + L.lot.z1) / 2)).Position else nil
end

-- Where someone who may not be here is put: just outside the nearest side of the fence.
function L.PushOut(lot: Instance?, at: Vector3, studs: number): Vector3?
	local base = L.Frame(lot)
	local x, z = L.Local(lot, at)
	if not base or not x or not z then
		return nil
	end
	local ways = {
		{ z - L.lot.z0, x, L.lot.z0 - studs },
		{ x - L.lot.x0, L.lot.x0 - studs, z },
		{ L.lot.x1 - x, L.lot.x1 + studs, z },
	} -- never over the back fence: the Wilds are there
	table.sort(ways, function(a, b)
		return a[1] < b[1]
	end)
	return (base * CFrame.new(ways[1][2], 4, ways[1][3])).Position
end

return L
