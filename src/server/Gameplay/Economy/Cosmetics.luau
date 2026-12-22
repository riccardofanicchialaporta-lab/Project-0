--!strict
-- Finish plan part 7: the looks a player owns and wears, and the growth boost of the season and the Farmer
-- Pack. What somebody wears stands on the player as attributes ("Look_trail" = "SunTrail"), so every screen
-- can draw it (client CosmeticsWorld). Looks never change a fight. Gifts for playing are found here too.
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Shared = game:GetService("ReplicatedStorage").Shared.Gameplay
local Config = require(Shared.Config)
local Facts = require(Shared.Cosmetics)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Net = require(Gameplay.Net)
local Log = require(Gameplay.Log)

local Cosmetics = {}
export type Result = { ok: boolean, code: string, message: string }

-- Writes what this player wears where every screen can read it.
function Cosmetics.Show(player: Player)
	local profile = Bridge.Get(player)
	for _, slot in ipairs(Facts.Slots) do
		local id = profile and profile.looks.worn[slot.id]
		if player:GetAttribute("Look_" .. slot.id) ~= id then
			player:SetAttribute("Look_" .. slot.id, id)
		end
	end
end

-- Gives a look (no yields). It is put on at once when its place is empty. Returns false when it was owned.
function Cosmetics.Give(player: Player, profile: Bridge.Profile, id: string): boolean
	local item = Facts.Get(id)
	if not item or profile.looks.owned[id] then
		return false
	end
	profile.looks.owned[id] = true
	if not profile.looks.worn[item.slot] then
		profile.looks.worn[item.slot] = id
		Cosmetics.Show(player)
	end
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Log.Info("Looks", "u%d got %s", player.UserId, id)
	return true
end

-- id "" takes it off.
function Cosmetics.Wear(player: Player, slot: any, id: any): Result
	if not Net.IsText(slot, 20) or not Net.IsText(id, 40) or not Facts.SlotOf[slot] then
		return { ok = false, code = "bad_request", message = "" }
	end
	if not Net.Allow(player, "wear") then
		return { ok = false, code = "rate_limited", message = "" }
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return { ok = false, code = "not_ready", message = "Your data isn't loaded." }
	end
	if id ~= "" then
		local item = Facts.Get(id)
		if not item or item.slot ~= slot then
			return { ok = false, code = "bad_request", message = "" }
		elseif not profile.looks.owned[id] then
			return { ok = false, code = "not_owned", message = "You don't have that look yet." }
		end
	end
	profile.looks.worn[slot] = if id ~= "" then id else nil
	Cosmetics.Show(player)
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	return { ok = true, code = "worn", message = "" }
end

function Cosmetics.AddBoost(player: Player, profile: Bridge.Profile, seconds: number)
	profile.looks.boost = math.min(profile.looks.boost + seconds, Config.SeasonRules.maxBoostSeconds)
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
end

-- How much faster crops planted now are ready (1 = normal).
function Cosmetics.GrowSpeed(player: Player): number
	local profile = Bridge.Get(player)
	return if profile and profile.looks.boost > 0 then 1 + Config.SeasonRules.growBoost else 1
end

local function count(t: { [string]: boolean }): number
	local n = 0
	for _ in pairs(t) do
		n += 1
	end
	return n
end
local function stat(profile: Bridge.Profile, name: string): number
	if name == "level" then
		return profile.progression.level
	elseif name == "crops" then
		return count(profile.social.guide.crops)
	elseif name == "pets" then
		return count(profile.social.guide.pets)
	elseif name == "arena" then
		return profile.social.arena.wins
	end
	return 0
end

-- Gifts for playing: given by itself as soon as they are earned.
function Cosmetics.CheckEarned(player: Player)
	local profile = Bridge.GetWritable(player)
	if not profile or not profile.tutorial.done then
		return -- the first lessons come first
	end
	for _, item in ipairs(Facts.List) do
		local e = item.earn
		if e and not profile.looks.owned[item.id] and stat(profile, e.stat) >= e.at then
			Cosmetics.Give(player, profile, item.id)
			Net.Store:FireClient(player, { kind = "earned", looks = { item.id } })
			return -- one moment at a time; the next one a few seconds later
		end
	end
end

local waited: { [Player]: number } = {}
function Cosmetics.Step(player: Player, dt: number)
	local profile = Bridge.GetWritable(player)
	if not profile then
		return
	end
	local looks = profile.looks
	if looks.boost > 0 then
		looks.boost = math.max(0, looks.boost - dt)
		Bridge.MarkDirty(player)
		if looks.boost == 0 then
			Net.Tell(player, "Your growth boost has ended.")
			Net.MarkStateDirty(player)
		end
	end
	waited[player] = (waited[player] or 0) + dt
	if waited[player] >= 5 then
		waited[player] = 0
		Cosmetics.CheckEarned(player)
	end
end

function Cosmetics.Snapshot(player: Player): any
	local profile = Bridge.Get(player)
	if not profile then
		return nil
	end
	return { owned = table.clone(profile.looks.owned), worn = table.clone(profile.looks.worn), boost = math.ceil(profile.looks.boost), arena = profile.social.arena.wins }
end

function Cosmetics.Forget(player: Player)
	waited[player] = nil
end

return Cosmetics
