--!strict
-- Server-side planting rules. Every check happens here; the client only triggers a prompt.
-- No yields between the checks and the write, so one request cannot interleave with another.
local CropDefinitions = require(game:GetService("ReplicatedStorage").Shared.Farming.CropDefinitions)
local Adapter = require(script.Parent.FarmingDataAdapter)
local FarmPlots = require(script.Parent.FarmPlots)

local Planting = {}

local MIN_INTERVAL = 0.25 -- seconds between plant requests per player
local MAX_DISTANCE = 14 -- studs from tile centre to character root (prompt range is 10)
local lastRequest: { [Player]: number } = {}

export type Result = { ok: boolean, code: string, message: string }

local function fail(code: string, message: string): Result
	return { ok = false, code = code, message = message }
end

function Planting.TryPlant(player: Player, plotId: any, tileIndex: any, cropId: any): Result
	-- type and bounds checks (values come from the tile's attributes, but check anyway)
	if type(plotId) ~= "number" or type(tileIndex) ~= "number" or type(cropId) ~= "string" then
		return fail("bad_request", "That can't be planted.")
	end
	if tileIndex ~= math.floor(tileIndex) or tileIndex < 1 or tileIndex > CropDefinitions.TilesPerStarterPlot then
		return fail("bad_request", "That can't be planted.")
	end
	if not CropDefinitions.Get(cropId) then
		return fail("bad_crop", "Unknown crop.")
	end

	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < MIN_INTERVAL then
		return fail("rate_limited", "Slow down a little.")
	end
	lastRequest[player] = now

	if FarmPlots.OwnerOf(plotId) ~= player then
		return fail("not_owner", "This isn't your farm.")
	end
	local data = Adapter.Get(player)
	if not data then
		return fail("not_loaded", "Your farm is still loading.")
	end
	if Adapter.IsReadOnly(player) then
		return fail("read_only", "Your farm data couldn't load, so planting is paused. Try rejoining.")
	end

	local tile = FarmPlots.GetTile(plotId, tileIndex)
	if not tile then
		return fail("no_tile", "That soil doesn't exist.")
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (root.Position - tile.Position).Magnitude > MAX_DISTANCE then
		return fail("too_far", "Move closer to the soil.")
	end

	local key = tostring(tileIndex)
	if data.tiles[key] then
		return fail("occupied", "This soil already has a crop.")
	end
	local have = data.seeds[cropId] or 0
	if have < 1 then
		return fail("no_seeds", string.format("You have no %s seeds.", cropId))
	end

	-- apply (atomic: no yields above)
	data.seeds[cropId] = have - 1
	data.tiles[key] = { crop = cropId, plantedAt = os.time() }
	Adapter.MarkDirty(player)
	FarmPlots.RenderTile(tile, cropId)
	return {
		ok = true,
		code = "planted",
		message = string.format("Planted %s. %s seeds left: %d", cropId, cropId, data.seeds[cropId]),
	}
end

function Planting.Forget(player: Player)
	lastRequest[player] = nil
end

return Planting
