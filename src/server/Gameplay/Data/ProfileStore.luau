--!strict
-- Stage 2 player-data store: one DataStore record per player, session-locked and versioned.
--
-- Record shape (key "u_<UserId>" in Nightgarden_PlayerData_v1):
--   { schemaVersion = n, data = {...}, lock = { session = guid, at = os.time() } | nil,
--     savedAt = t, createdAt = t }
--
-- Session locking (duplicate-session protection):
--   * Loading takes the lock with UpdateAsync. If another live server holds it, we wait and
--     retry; a lock not refreshed for LOCK_STALE_SECONDS (a crashed server) is taken over, and
--     after LOCK_WAIT_ATTEMPTS tries (about 2 minutes, long enough for the old server's
--     final save even when DataStore requests are throttled) the lock is taken over anyway.
--   * Every save checks that the lock is still ours. If another server has taken it, this
--     server stops saving that player (never overwrites the newer session) and kicks them
--     with a message, so one player can never have two live copies of their data.
--   * Leaving saves and releases the lock. Autosave refreshes the lock every minute.
-- Failure handling: load errors retry, then the player plays READ-ONLY (nothing changes,
-- nothing is saved) rather than risk overwriting good data with defaults. Save errors keep
-- the profile dirty so the next autosave retries.
-- In Studio with API access off, MockDataStore stands in (same code path, nothing persists).
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Data = script.Parent
local Schema = require(Data.Schema)
local MockDataStore = require(Data.MockDataStore)
local Log = require(Data.Parent.Log)

local STORE_NAME = "Nightgarden_PlayerData_v1"
local LOCK_STALE_SECONDS = 300
local LOCK_WAIT_ATTEMPTS = 24
local LOCK_RETRY_SECONDS = 5
local LOAD_ERROR_ATTEMPTS = 3
local AUTOSAVE_SECONDS = 60
local RELEASE_WAIT_SECONDS = 30

export type Profile = {
	userId: number,
	data: { [string]: any },
	readOnly: boolean,
	isNew: boolean,
	dirty: boolean,
	lost: boolean,
	released: boolean,
	saving: boolean?, -- a save of this profile is in flight (one at a time)
}

local Store = {}
Store.SessionId = HttpService:GenerateGUID(false)
Store.KickOnLostSession = true -- the test suite turns this off so the test player stays
Store.BeforeSave = nil :: ((Player, { [string]: any }) -> ())?
Store.BeforeShutdown = nil :: (() -> ())? -- runs first on shutdown, before the last saves (Steal returns carried crops)
local closing = false -- the server is shutting down (BindToClose started)
Store.LockRetrySeconds = LOCK_RETRY_SECONDS -- shortened by tests

local profiles: { [Player]: Profile } = {}
local pendingRelease: { [number]: boolean } = {}
local backend: any = nil
local usingMock = false

do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	-- Studio only: the attribute ServerStorage.UseTestStore = true forces the in-memory store,
	-- so tests can run while Studio API access is on without touching real saves.
	-- Live servers never read it (IsStudio is false there).
	if RunService:IsStudio() and game:GetService("ServerStorage"):GetAttribute("UseTestStore") == true then
		backend, usingMock = MockDataStore, true
		Log.Warn("Data", "UseTestStore is on: using the in-memory store (nothing persists)")
	elseif ok then
		backend = result
	elseif RunService:IsStudio() then
		backend, usingMock = MockDataStore, true
		Log.Warn("Data", "DataStore unavailable in Studio; using in-memory store (nothing persists)")
	else
		Log.Warn("Data", "DataStore unavailable: %s", tostring(result))
	end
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

local function isStudioApiOff(err: any): boolean
	if not RunService:IsStudio() then
		return false
	end
	local text = tostring(err)
	return string.find(text, "API access is not enabled", 1, true) ~= nil
		or string.find(text, "Studio access to APIs is not allowed", 1, true) ~= nil
		or string.find(text, "StudioAccessToApisNotAllowed", 1, true) ~= nil
		-- API access switched on but this Studio session isn't authorised for the place's
		-- DataStores (seen 2026-12-15): treat like API access off. Studio only.
		or string.find(text, "HTTP 401", 1, true) ~= nil
		or string.find(text, "HTTP 403", 1, true) ~= nil
end

-- Runs one request against the backend. In Studio with API access off, switches to the
-- in-memory store once and retries there.
local function call(fn: (any) -> any): (boolean, any)
	if not backend then
		return false, "no DataStore"
	end
	local ok, result = pcall(fn, backend)
	if not ok and not usingMock and isStudioApiOff(result) then
		backend, usingMock = MockDataStore, true
		Log.Warn("Data", "Studio API access is off; using in-memory store (nothing persists)")
		ok, result = pcall(fn, backend)
	end
	return ok, result
end

local function keyFor(userId: number): string
	return "u_" .. tostring(userId)
end

function Store.IsPersistent(): boolean
	return backend ~= nil and not usingMock
end

function Store.BackendName(): string
	return usingMock and "memory (Studio test)" or (backend and "DataStore" or "none")
end

-- Loads the player's data and takes the session lock. Always returns a profile; if it is
-- read-only the player must not be allowed to change anything.
function Store.Load(player: Player): Profile
	local existing = profiles[player]
	if existing then
		return existing
	end
	local userId = player.UserId
	local key = keyFor(userId)

	-- never load older data than this server's own pending leave-save for the same user
	local waitUntil = os.clock() + RELEASE_WAIT_SECONDS
	while pendingRelease[userId] and os.clock() < waitUntil do
		task.wait(0.1)
	end

	local profile: Profile = { userId = userId, data = Schema.NewData(os.time()), readOnly = true, isNew = false, dirty = false, lost = false, released = false }
	if pendingRelease[userId] then
		Log.Warn("Data", "u%d: previous save still in flight; read-only", userId)
		profiles[player] = profile
		return profile
	end

	local errors, lockedTries, steal = 0, 0, false
	while player.Parent do
		local status, record, holder = "error", nil :: any, nil :: any
		local now = os.time()
		local ok, err = call(function(ds)
			return ds:UpdateAsync(key, function(old: any)
				if old == nil then
					status = "new"
					record = { schemaVersion = Schema.Version, data = Schema.NewData(now), lock = { session = Store.SessionId, at = now }, savedAt = now, createdAt = now }
					return record
				end
				if type(old) ~= "table" or type(old.data) ~= "table" then
					status = "corrupt"
					return nil -- never overwrite data we cannot read
				end
				if type(old.schemaVersion) == "number" and old.schemaVersion > Schema.Version then
					status = "newer"
					return nil
				end
				local lock = old.lock
				if type(lock) == "table" and lock.session ~= Store.SessionId and not steal then
					if type(lock.at) == "number" and now - lock.at < LOCK_STALE_SECONDS then
						status, holder = "locked", lock.session
						return nil
					end
				end
				old.lock = { session = Store.SessionId, at = now }
				status, record = "ok", old
				return old
			end)
		end)
		if not ok then
			errors += 1
			Log.Warn("Data", "u%d: load attempt %d failed: %s", userId, errors, tostring(err))
			if errors >= LOAD_ERROR_ATTEMPTS then
				break
			end
			task.wait(errors)
		elseif status == "locked" then
			lockedTries += 1
			Log.Info("Data", "u%d: data open in another server (%s), waiting (%d)", userId, tostring(holder), lockedTries)
			if lockedTries >= LOCK_WAIT_ATTEMPTS then
				steal = true
				Log.Warn("Data", "u%d: taking over the session lock", userId)
			end
			task.wait(Store.LockRetrySeconds)
		elseif status == "corrupt" or status == "newer" then
			Log.Warn("Data", "u%d: saved data is %s; opening read-only", userId, status)
			break
		elseif type(record) ~= "table" then
			-- the transform never ran (should not happen): treat it as a failed attempt
			errors += 1
			Log.Warn("Data", "u%d: load returned no record (attempt %d)", userId, errors)
			if errors >= LOAD_ERROR_ATTEMPTS then
				break
			end
			task.wait(errors)
		else
			local from = type(record.schemaVersion) == "number" and record.schemaVersion or 1
			profile.data = Schema.Migrate(record.data, from)
			profile.readOnly = false
			profile.isNew = status == "new"
			Log.Info("Data", "u%d: loaded (%s, schema v%d -> v%d)", userId, status, from, Schema.Version)
			break
		end
	end
	profiles[player] = profile
	return profile
end

function Store.Get(player: Player): Profile?
	return profiles[player]
end

function Store.MarkDirty(player: Player)
	local p = profiles[player]
	if p and not p.readOnly then
		p.dirty = true
	end
end

-- True once the server has started shutting down.
function Store.IsClosing(): boolean
	return closing
end

-- One save, already holding this profile's save slot.
local function saveNow(player: Player, p: Profile, release: boolean?): boolean
	if Store.BeforeSave then
		Store.BeforeSave(player, p.data)
	end
	local snapshot = deepCopy(p.data)
	p.dirty = false -- changes made while this save is in flight mark it dirty again
	local status = "error"
	local ok, err = call(function(ds)
		return ds:UpdateAsync(keyFor(p.userId), function(old: any)
			local mine = type(old) == "table" and type(old.lock) == "table" and old.lock.session == Store.SessionId
			if old ~= nil and not mine then
				status = "lost"
				return nil -- another server owns this data now: never overwrite it
			end
			local now = os.time()
			status = "ok"
			return {
				schemaVersion = Schema.Version,
				data = snapshot,
				lock = (not release) and { session = Store.SessionId, at = now } or nil,
				savedAt = now,
				createdAt = type(old) == "table" and old.createdAt or now,
			}
		end)
	end)
	if not ok then
		p.dirty = true
		Log.Warn("Data", "u%d: save failed: %s", p.userId, tostring(err))
		return false
	end
	if release then
		p.released = status == "ok"
	end
	if status == "lost" then
		p.lost, p.readOnly = true, true
		Log.Warn("Data", "u%d: session lost to another server; stopped saving", p.userId)
		if Store.KickOnLostSession and player.Parent then
			player:Kick("Your Nightgarden data was opened on another server. Please rejoin.")
		end
		return false
	end
	return true
end

-- Saves the player's data; with `release`, also gives up the session lock.
-- Returns true only when THIS call safely wrote the current data.
-- One save per profile at a time: a save asked for while another is in flight waits for it,
-- then writes the data as it is then (so an older snapshot can never land after a newer one).
-- After the release (player left, or the shutdown save) nothing more is written: false.
function Store.Save(player: Player, release: boolean?): boolean
	local p = profiles[player]
	if not p then
		return false
	end
	while p.saving do
		task.wait()
	end
	if p.readOnly or p.lost or p.released then
		return false
	end
	p.saving = true
	local ok, result = pcall(saveNow, player, p, release)
	p.saving = false
	if not ok then
		p.dirty = true
		Log.Warn("Data", "u%d: save errored: %s", p.userId, tostring(result))
		return false
	end
	return result :: boolean
end

-- Final save and lock release when the player leaves. Retries a few times.
function Store.Release(player: Player)
	local p = profiles[player]
	if not p then
		return
	end
	pendingRelease[p.userId] = true
	if not p.readOnly then
		for attempt = 1, 3 do
			if Store.Save(player, true) or p.lost or p.released then
				break
			end
			task.wait(attempt)
		end
		if not p.lost and not p.released then
			Log.Error("Data", "u%d: final save failed after 3 tries; this session's latest changes were not saved", p.userId)
		end
	end
	profiles[player] = nil
	pendingRelease[p.userId] = nil
end

-- Studio only: give up the session lock now, like the shutdown save, while the player stays
-- (the test suite checks that nothing can be granted or saved after it).
function Store.ReleaseForTests(player: Player): boolean
	if not RunService:IsStudio() then
		return false
	end
	return Store.Save(player, true)
end

-- Studio in-memory mode only: forget a test player's saved record entirely.
function Store.ResetForTests(player: Player): boolean
	if not (RunService:IsStudio() and usingMock) then
		return false
	end
	MockDataStore.Poke(keyFor(player.UserId), nil)
	profiles[player] = nil
	return true
end

-- Studio in-memory mode only: the raw backend, for the test suite.
function Store.MockForTests(): any
	if RunService:IsStudio() and usingMock then
		return MockDataStore
	end
	return nil
end

function Store.KeyFor(userId: number): string
	return keyFor(userId)
end

-- Autosave: every profile once a minute (also refreshes the session lock).
task.spawn(function()
	while true do
		task.wait(AUTOSAVE_SECONDS)
		for player, p in pairs(profiles) do
			if not p.readOnly then
				task.spawn(Store.Save, player)
			end
		end
	end
end)

game:BindToClose(function()
	closing = true -- from now on purchases wait (ProcessReceipt says "not yet")
	if Store.BeforeShutdown then
		pcall(Store.BeforeShutdown :: () -> ())
	end
	local pending = 0
	for player in pairs(profiles) do
		pending += 1
		task.spawn(function()
			local ok, err = pcall(Store.Save, player, true)
			if not ok then
				Log.Warn("Data", "shutdown save errored: %s", tostring(err))
			end
			pending -= 1
		end)
	end
	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)

return Store
