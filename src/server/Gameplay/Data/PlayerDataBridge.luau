--!strict
-- The ONLY place gameplay reads/writes player data (docs/STAGE2_STAGE3_CONTRACT.md).
-- TEMPORARY storage until Stage 2's profile system is merged: one DataStore entry per
-- player, no session locking, test data only. When Studio API access is off, data is kept
-- in memory for this server only and nothing persists.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Clock = require(Gameplay.Data.Clock)

local STORE_NAME = "Nightgarden_GameplayTemp_v1"
local AUTOSAVE_SECONDS = 60

export type Tile = { crop: string, plantedAt: number, readyAt: number, size: string, mutation: string }
export type FarmingData = {
	version: number,
	starterSeedsGranted: boolean,
	seeds: { [string]: number },
	expansionTier: number,
	lastSeenAt: number,
	tiles: { [string]: Tile },
}
export type Stack = { crop: string, size: string, mutation: string, count: number, favorite: boolean }
export type EconomyData = { version: number, coins: number, inventory: { [string]: Stack } }
export type ProgressionData = {
	version: number,
	level: number,
	xp: number,
	rewardsGrantedThrough: number,
	welcomeBoost: { granted: boolean, remaining: number },
}
export type Profile = { farming: FarmingData, economy: EconomyData, progression: ProgressionData }

type Session = { profile: Profile, dirty: boolean, readOnly: boolean, isNew: boolean }

local Bridge = {}

local sessions: { [Player]: Session } = {}
local pendingSave: { [number]: boolean } = {} -- userId -> a leave-save is still in flight
local memoryStore: { [number]: any } = {}
local store: DataStore? = nil
local persistent = true

local function keyFor(userId: number): string
	return "u_" .. tostring(userId)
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

local function int(n: any, lo: number, hi: number, default: number): number
	if type(n) ~= "number" or n ~= n or n == math.huge or n == -math.huge then
		return default
	end
	return math.clamp(math.floor(n), lo, hi)
end

function Bridge.StackKey(crop: string, size: string, mutation: string): string
	return crop .. "|" .. size .. "|" .. mutation
end

-- Never trust stored data: rebuild clean sections from known fields only.
local function normalizeFarming(raw: any): FarmingData
	local d: FarmingData = { version = 2, starterSeedsGranted = false, seeds = {}, expansionTier = 0, lastSeenAt = 0, tiles = {} }
	if type(raw) ~= "table" then
		return d
	end
	d.starterSeedsGranted = raw.starterSeedsGranted == true
	d.expansionTier = int(raw.expansionTier, 0, #Config.Expansion, 0)
	d.lastSeenAt = int(raw.lastSeenAt, 0, 2 ^ 40, 0)
	if type(raw.seeds) == "table" then
		for cropId, n in pairs(raw.seeds) do
			if Config.GetCrop(cropId) then
				d.seeds[cropId] = int(n, 0, Config.MaxSeeds, 0)
			end
		end
	end
	if type(raw.tiles) == "table" then
		for idx, t in pairs(raw.tiles) do
			local i = tonumber(idx)
			if i and i == math.floor(i) and i >= 1 and i <= #Config.TileLayout and type(t) == "table" then
				local crop = Config.GetCrop(t.crop)
				if crop and type(t.plantedAt) == "number" and t.plantedAt == t.plantedAt then
					local plantedAt = int(t.plantedAt, 0, 2 ^ 40, 0)
					-- v1 tiles (Stage 3) had no readyAt/size/mutation: migrate to defaults
					local readyAt = int(t.readyAt, plantedAt, 2 ^ 40, plantedAt + crop.growSeconds)
					d.tiles[tostring(i)] = {
						crop = crop.id,
						plantedAt = plantedAt,
						readyAt = readyAt,
						size = Config.GetSize(t.size) and t.size or "Normal",
						mutation = Config.GetMutation(t.mutation) and t.mutation or "None",
					}
				end
			end
		end
	end
	return d
end

local function normalizeEconomy(raw: any): EconomyData
	local d: EconomyData = { version = 1, coins = 0, inventory = {} }
	if type(raw) ~= "table" then
		return d
	end
	d.coins = int(raw.coins, 0, Config.MaxCoins, 0)
	if type(raw.inventory) == "table" then
		for _, s in pairs(raw.inventory) do
			if
				type(s) == "table"
				and Config.GetCrop(s.crop)
				and Config.GetSize(s.size)
				and (s.mutation == "None" or Config.GetMutation(s.mutation))
			then
				local count = int(s.count, 0, Config.MaxStack, 0)
				if count > 0 then
					local key = Bridge.StackKey(s.crop, s.size, s.mutation)
					local existing = d.inventory[key]
					if existing then
						existing.count = math.min(existing.count + count, Config.MaxStack)
					else
						d.inventory[key] =
							{ crop = s.crop, size = s.size, mutation = s.mutation, count = count, favorite = s.favorite == true }
					end
				end
			end
		end
	end
	return d
end

local function normalizeProgression(raw: any): ProgressionData
	local d: ProgressionData =
		{ version = 1, level = 1, xp = 0, rewardsGrantedThrough = 1, welcomeBoost = { granted = false, remaining = 0 } }
	if type(raw) ~= "table" then
		return d
	end
	d.level = int(raw.level, 1, Config.MaxLevel, 1)
	d.xp = int(raw.xp, 0, Config.XpToNext(d.level), 0)
	d.rewardsGrantedThrough = int(raw.rewardsGrantedThrough, 1, d.level, 1)
	if type(raw.welcomeBoost) == "table" then
		d.welcomeBoost.granted = raw.welcomeBoost.granted == true
		d.welcomeBoost.remaining = int(raw.welcomeBoost.remaining, 0, Config.WelcomeBoost.seconds, 0)
	end
	return d
end

local function normalize(raw: any): Profile
	if type(raw) ~= "table" then
		raw = {}
	end
	return {
		farming = normalizeFarming(raw.farming),
		economy = normalizeEconomy(raw.economy),
		progression = normalizeProgression(raw.progression),
	}
end

-- Only Studio with API access switched off may fall back to memory. On a live server a
-- DataStore error never switches storage off: the player becomes read-only instead.
local function isApiAccessError(err: any): boolean
	return RunService:IsStudio()
		and string.find(tostring(err), "Studio access to APIs is not allowed", 1, true) ~= nil
end

do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	elseif RunService:IsStudio() then
		persistent = false
		warn("[Gameplay] DataStore unavailable in Studio; player data will NOT persist:", result)
	else
		warn("[Gameplay] DataStore unavailable; players will be read-only:", result)
	end
end

function Bridge.IsPersistent(): boolean
	return persistent
end

-- Loads (or creates) a player's profile. Returns the profile, whether it is read-only
-- (load failed: the player can look but not change anything, and nothing is saved), and
-- whether it is a brand-new profile (used for the one-time Welcome Boost and starter seeds).
function Bridge.Load(player: Player): (Profile, boolean, boolean)
	local existing = sessions[player]
	if existing then
		return existing.profile, existing.readOnly, existing.isNew
	end
	local raw: any = nil
	local readOnly = false
	local waitUntil = os.clock() + 30
	while pendingSave[player.UserId] and os.clock() < waitUntil do
		task.wait(0.1) -- never load data older than the save from this user's last leave
	end
	if pendingSave[player.UserId] then
		readOnly = true
	elseif persistent and store then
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
				warn("[Gameplay] Studio API access is off; player data kept in memory only (not saved).")
				break
			else
				warn(string.format("[Gameplay] Load attempt %d failed for %d: %s", attempt, player.UserId, tostring(result)))
				task.wait(attempt)
			end
		end
		if persistent and not loaded then
			readOnly = true
		end
	end
	if persistent and not store then
		readOnly = true
	end
	if not persistent then
		raw = memoryStore[player.UserId]
	end
	local isNew = (raw == nil) and not readOnly
	local session: Session = { profile = normalize(raw), dirty = false, readOnly = readOnly, isNew = isNew }
	sessions[player] = session
	return session.profile, readOnly, isNew
end

function Bridge.Get(player: Player): Profile?
	local s = sessions[player]
	return s and s.profile or nil
end

-- The profile, but only if it may be changed (loaded and not read-only).
function Bridge.GetWritable(player: Player): Profile?
	local s = sessions[player]
	if s and not s.readOnly then
		return s.profile
	end
	return nil
end

function Bridge.IsReadOnly(player: Player): boolean
	local s = sessions[player]
	return s == nil or s.readOnly
end

function Bridge.MarkDirty(player: Player)
	local s = sessions[player]
	if s and not s.readOnly then
		s.dirty = true
	end
end

function Bridge.Save(player: Player): boolean
	local s = sessions[player]
	if not s or s.readOnly then
		return false
	end
	s.profile.farming.lastSeenAt = Clock.Now()
	local snapshot = deepCopy(s.profile)
	if not persistent or not store then
		memoryStore[player.UserId] = snapshot
		s.dirty = false
		return true
	end
	s.dirty = false -- changes made while this save is in flight mark it dirty again
	local ok, err = pcall(function()
		(store :: DataStore):UpdateAsync(keyFor(player.UserId), function()
			return snapshot
		end)
	end)
	if not ok then
		s.dirty = true
		warn(string.format("[Gameplay] Save failed for %d: %s", player.UserId, tostring(err)))
	end
	return ok
end

-- Saves and forgets the session (player left).
function Bridge.Release(player: Player)
	if not sessions[player] then
		return
	end
	local userId = player.UserId
	pendingSave[userId] = true
	for attempt = 1, 3 do
		if Bridge.Save(player) or sessions[player].readOnly then
			break
		end
		task.wait(attempt)
	end
	sessions[player] = nil
	pendingSave[userId] = nil
end

-- Studio-only: forget a test player's stored data so first-session flows can be retested.
-- Only works in memory mode, so it can never touch a real saved profile.
function Bridge.ResetTestProfile(player: Player): boolean
	if not RunService:IsStudio() or persistent then
		return false
	end
	memoryStore[player.UserId] = nil
	sessions[player] = nil
	return true
end

task.spawn(function()
	local ticks = 0
	while true do
		task.wait(AUTOSAVE_SECONDS)
		ticks += 1
		for player, s in pairs(sessions) do
			-- dirty profiles every minute; idle ones every 5 minutes to keep lastSeenAt fresh
			if s.dirty or ticks % 5 == 0 then
				task.spawn(Bridge.Save, player)
			end
		end
	end
end)

game:BindToClose(function()
	if not persistent then
		return
	end
	local pending = 0
	for player in pairs(sessions) do
		pending += 1
		task.spawn(function()
			Bridge.Save(player)
			pending -= 1
		end)
	end
	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)

return Bridge
