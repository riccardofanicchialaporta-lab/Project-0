--!strict
-- Stage 13: where fighting is allowed (COMBAT_DESIGN 6.5). Three kinds of place:
--   safe   the hub: nobody can hit or be hit there
--   wilds  the marked belt around the map: everyone inside can be hit
--   yard   the test yard beside the Arena: everyone inside can be hit
-- The rectangles are read once from the map (Workspace.NightgardenMap). If the map has no zone
-- parts, the numbers in Config.Combat.zones are used instead.
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)

local Zones = {}

type Rect = { x1: number, x2: number, z1: number, z2: number }

-- Until the map has been read (and if reading it ever fails) the numbers from Config are
-- used, so the hub is safe from the first moment.
local Z = Config.Combat.zones
local safe: { Rect } = { { x1 = -Z.hubHalf, x2 = Z.hubHalf, z1 = -Z.hubHalf, z2 = Z.hubHalf } }
local wilds: { Rect } = {
	{ x1 = -Z.wildsOuter, x2 = Z.wildsOuter, z1 = -Z.wildsOuter, z2 = -Z.wildsInner },
	{ x1 = -Z.wildsOuter, x2 = Z.wildsOuter, z1 = Z.wildsInner, z2 = Z.wildsOuter },
	{ x1 = -Z.wildsOuter, x2 = -Z.wildsInner, z1 = -Z.wildsInner, z2 = Z.wildsInner },
	{ x1 = Z.wildsInner, x2 = Z.wildsOuter, z1 = -Z.wildsInner, z2 = Z.wildsInner },
}
local yardCFrame: CFrame? = nil
local yardHalfX, yardHalfZ = 0, 0
local source = { safe = "config", wilds = "config" }

-- The flat rectangle a part covers (its world bounding box seen from above).
function Zones.RectOf(part: BasePart): Rect
	local cf, size = part.CFrame, part.Size
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	local hx = (math.abs(r.X) * size.X + math.abs(u.X) * size.Y + math.abs(l.X) * size.Z) / 2
	local hz = (math.abs(r.Z) * size.X + math.abs(u.Z) * size.Y + math.abs(l.Z) * size.Z) / 2
	return { x1 = cf.X - hx, x2 = cf.X + hx, z1 = cf.Z - hz, z2 = cf.Z + hz }
end

local function inside(list: { Rect }, p: Vector3): boolean
	for _, r in ipairs(list) do
		if p.X >= r.x1 and p.X <= r.x2 and p.Z >= r.z1 and p.Z <= r.z2 then
			return true
		end
	end
	return false
end

local function collect(model: Instance?, prefix: string): { Rect }
	local out: { Rect } = {}
	if model then
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and string.sub(d.Name, 1, #prefix) == prefix then
				table.insert(out, Zones.RectOf(d))
			end
		end
	end
	return out
end

function Zones.Init(map: Instance?)
	if not map then
		return
	end
	-- safe areas: the green overlays of the Stage 1 map; the Wilds: its marked belt
	local safeModel: Instance? = nil
	local wildsModel: Instance? = nil
	for _, child in ipairs(map:GetChildren()) do
		if string.find(child.Name, "SafeZone", 1, true) then
			safeModel = child
		elseif string.find(child.Name, "Wilds", 1, true) then
			wildsModel = child
		end
	end
	local foundSafe = collect(safeModel, "Safe_")
	if #foundSafe > 0 then
		safe = foundSafe
		source.safe = "map"
	end
	local foundWilds = collect(wildsModel, "CombatZone_")
	if #foundWilds > 0 then
		wilds = foundWilds
		source.wilds = "map"
	end
end

-- Where the zone rectangles came from ("map" or "config"), for the test hook.
function Zones.Source(): { [string]: string }
	return source
end

-- The yard is a box that may be turned: `cf` is its middle on the ground, sizes are the inside.
function Zones.SetYard(cf: CFrame, sizeX: number, sizeZ: number)
	yardCFrame = cf
	yardHalfX, yardHalfZ = sizeX / 2, sizeZ / 2
end

function Zones.InYard(p: Vector3): boolean
	local cf = yardCFrame
	if not cf then
		return false
	end
	local l = cf:PointToObjectSpace(p)
	return math.abs(l.X) <= yardHalfX and math.abs(l.Z) <= yardHalfZ and l.Y > -4 and l.Y < 80
end

function Zones.InWilds(p: Vector3): boolean
	return inside(wilds, p)
end

-- The yard wins over a safe rectangle, in case it ever stands inside one.
function Zones.IsSafe(p: Vector3): boolean
	return inside(safe, p) and not Zones.InYard(p)
end

-- "yard" | "wilds" | "safe" | "" for one position.
function Zones.Of(p: Vector3): string
	if Zones.InYard(p) then
		return "yard"
	elseif inside(safe, p) then
		return "safe"
	elseif inside(wilds, p) then
		return "wilds"
	end
	return ""
end

return Zones
