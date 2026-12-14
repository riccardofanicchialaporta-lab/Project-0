--!strict
-- The ONLY place farming reads/writes player data (see docs/STAGE2_STAGE3_CONTRACT.md).
-- TEMPORARY storage until Stage 2's profile system is merged: a DataStore with no session
-- locking, test data only. When Studio API access is off, data is kept in memory for this
-- server only and nothing persists.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local CropDefinitions = require(game:GetService("ReplicatedStorage").Shared.Farming.CropDefinitions)

local STORE_NAME = "Nightgarden_Stage3Temp_v1"
local DATA_VERSION = 1
local AUTOSAVE_SECONDS = 60
local MAX_SEEDS = 9999

local Adapter = {}

export type FarmingData = {
	version: number,
	starterSeedsGranted: boolean,
	seeds: { [string]: number },
	tiles: { [string]: { crop: string, plantedAt: number } },
}

type Session = { data: FarmingData, dirty: boolean, readOnly: boolean }

local sessions: { [Player]: Session } = {}
local memoryStore: { [number]: FarmingData } = {}
local store: DataStore? = nil
local persistent = true

local function keyFor(userId: number): string
	return "u_" .. tostring(userId)
end

local function defaultData(): FarmingData
	return { version = DATA_VERSION, starterSeedsGranted = false, seeds = {}, tiles = {} }
end

local function deepCopy(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local c = {}
	for k, v in pairs(t) do
		c[k] = deepCopy(v)
	end
	return c
end

-- Never trust stored data blindly: rebuild a clean table from known fields only.
local function normalize(raw: any): FarmingData
	local data = defaultData()
	if type(raw) ~= "table" then
		return data
	end
	data.starterSeedsGranted = raw.starterSeedsGranted == true
	if type(raw.seeds) == "table" then
		for cropId, n in pairs(raw.seeds) do
			if type(cropId) == "string" and CropDefinitions.Get(cropId) and type(n) == "number" and n == n then
				data.seeds[cropId] = math.clamp(math.floor(n), 0, MAX_SEEDS)
			end
		end
	end
	if type(raw.tiles) == "table" then
		for idx, tile in pairs(raw.tiles) do
			local i = tonumber(idx)
			if
				i
				and i >= 1
				and i <= CropDefinitions.TilesPerStarterPlot
				and i == math.floor(i)
				and type(tile) == "table"
				and type(tile.crop) == "string"
				and CropDefinitions.Get(tile.crop)
				and type(tile.plantedAt) == "number"
			then
				data.tiles[tostring(i)] = { crop = tile.crop, plantedAt = math.floor(tile.plantedAt) }
			end
		end
	end
	return data
end

local function isApiAccessError(err: any): boolean
	local s = tostring(err)
	return string.find(s, "Studio access to APIs is not allowed", 1, true) ~= nil
		or string.find(s, "Error code: 7", 1, true) ~= nil
end

do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		persistent = false
		warn("[Farming] DataStore unavailable; farming data will NOT persist:", result)
	end
end

function Adapter.IsPersistent(): boolean
	return persistent
end

-- Loads (or creates) a player's farming data. Returns the session's data, and whether it is
-- read-only (load failed: the player can see but not change their farm, and nothing is saved).
function Adapter.Load(player: Player): (FarmingData, boolean)
	if sessions[player] then
		return sessions[player].data, sessions[player].readOnly
	end
	local raw: any = nil
	local readOnly = false
	if persistent and store then
		local loaded = false
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return (store :: DataStore):GetAsync(keyFor(player.UserId))
			end)
			if ok then
				raw = result
				loaded = true
				break
			elseif isApiAccessError(result) then
				persistent = false
				warn("[Farming] Studio API access is off; farming data kept in memory only (not saved).")
				break
			else
				warn(string.format("[Farming] Load attempt %d failed for %d: %s", attempt, player.UserId, tostring(result)))
				task.wait(attempt)
			end
		end
		if persistent and not loaded then
			readOnly = true
		end
	end
	if not persistent then
		raw = memoryStore[player.UserId]
	end
	local session: Session = { data = normalize(raw), dirty = false, readOnly = readOnly }
	sessions[player] = session
	return session.data, readOnly
end

function Adapter.Get(player: Player): FarmingData?
	local s = sessions[player]
	return s and s.data or nil
end

function Adapter.IsReadOnly(player: Player): boolean
	local s = sessions[player]
	return s == nil or s.readOnly
end

function Adapter.MarkDirty(player: Player)
	local s = sessions[player]
	if s and not s.readOnly then
		s.dirty = true
	end
end

function Adapter.Save(player: Player): boolean
	local s = sessions[player]
	if not s or s.readOnly then
		return false
	end
	if not persistent or not store then
		memoryStore[player.UserId] = deepCopy(s.data)
		s.dirty = false
		return true
	end
	local snapshot = deepCopy(s.data)
	local ok, err = pcall(function()
		(store :: DataStore):UpdateAsync(keyFor(player.UserId), function()
			return snapshot
		end)
	end)
	if ok then
		s.dirty = false
	else
		warn(string.format("[Farming] Save failed for %d: %s", player.UserId, tostring(err)))
	end
	return ok
end

-- Saves and forgets the session (player left).
function Adapter.Release(player: Player)
	if sessions[player] then
		Adapter.Save(player)
		sessions[player] = nil
	end
end

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_SECONDS)
		for player, s in pairs(sessions) do
			if s.dirty then
				task.spawn(Adapter.Save, player)
			end
		end
	end
end)

game:BindToClose(function()
	if RunService:IsStudio() and not persistent then
		return
	end
	local pending = 0
	for player in pairs(sessions) do
		pending += 1
		task.spawn(function()
			Adapter.Save(player)
			pending -= 1
		end)
	end
	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)

return Adapter
