--!strict
-- Stage 9A: Perfect Pull (SUCCESS_PLAN A2). Hold to pull a ripe crop; let go inside the glow
-- for a Perfect Pull. The client only says "start" and "let go": the server times the hold,
-- decides Perfect, keeps the streak and pays the bonus. A miss is a normal harvest.
-- Giant and Colossal crops take a tug of several pulls, and anyone nearby can help pull.
-- Helpers get a little XP, never the crop.
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Net = require(Gameplay.Net)
local Progression = require(Gameplay.Progression.Progression)
local Traits = require(Gameplay.Progression.Traits)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local Crops = require(Gameplay.Farming.Crops)
local Social = require(Gameplay.Social.Social)
local FarmRoles = require(Gameplay.Social.FarmRoles)

local Pull = {}

local MAX_DISTANCE = 14
local STALE_SECONDS = 5 -- a "start" with no "let go" for this long is forgotten

type Active = { plotId: number, tile: number, t0: number }
type Tug = { owner: Player, count: number, expires: number, helpers: { [Player]: boolean } }

local active: { [Player]: Active } = {}
local streak: { [Player]: number } = {}
local tugs: { [string]: Tug } = {}

export type Result = { ok: boolean, code: string, message: string }

local function tileOk(plotId: any, tileIndex: any): boolean
	return type(plotId) == "number"
		and type(tileIndex) == "number"
		and tileIndex == math.floor(tileIndex)
		and tileIndex >= 1
		and tileIndex <= #Config.TileLayout
end

local function tugKey(plotId: number, tileIndex: number): string
	return plotId .. ":" .. tileIndex
end

local function liveTug(plotId: number, tileIndex: number): Tug?
	local key = tugKey(plotId, tileIndex)
	local tug = tugs[key]
	if tug and (os.clock() > tug.expires or not tug.owner.Parent) then
		tugs[key] = nil
		local part = FarmPlots.GetTile(plotId, tileIndex)
		if part then
			part:SetAttribute("Tug", nil)
			part:SetAttribute("TugCount", nil)
		end
		return nil
	end
	return tug
end

-- Pure (Stage 22): the glow from..to for a player whose Steady Pull trait makes it `widen`
-- (a fraction of its width) wider, half on each side.
function Pull.Window(widen: number?): (number, number)
	local P = Config.Pull
	local extra = (P.perfectTo - P.perfectFrom) * math.clamp(widen or 0, 0, 1) / 2
	return P.perfectFrom - extra, P.perfectTo + extra
end

-- Pure: what a hold of `held` seconds is worth. Returns (perfect, bonus share, new streak).
function Pull.Judge(held: number, easy: boolean, currentStreak: number, widen: number?): (boolean, number, number)
	local P = Config.Pull
	local from, to = Pull.Window(widen)
	if easy then
		if held >= P.easyMinHold then
			return false, P.easyBonus, currentStreak
		end
		return false, 0, currentStreak
	end
	if held >= from - P.lagTolerance and held <= to + P.lagTolerance then
		local s = currentStreak + 1
		return true, math.min(P.perfectBonus + (s - 1) * P.streakStep, P.maxBonus), s
	end
	return false, 0, 0
end

-- The player started holding on a ripe crop: their own, or a Giant one being tugged nearby.
function Pull.Start(player: Player, plotId: any, tileIndex: any)
	if not tileOk(plotId, tileIndex) or not Net.Allow(player, "pullStart") then
		return
	end
	local part = FarmPlots.GetTile(plotId, tileIndex)
	if not part or part:GetAttribute("Ready") ~= true or part:GetAttribute("Fruits") ~= nil or not Net.IsNear(player, part.Position, MAX_DISTANCE) then
		return -- (a fruit is picked, not pulled: Pull.Pick)
	end
	local owner = FarmPlots.OwnerOf(plotId)
	if owner ~= player and not liveTug(plotId, tileIndex) and not FarmRoles.Can(owner, player, "harvest") then
		return -- others can only help during a tug, unless they are a Helper or Manager (Stage 11)
	end
	active[player] = { plotId = plotId, tile = tileIndex, t0 = os.clock() }
end

-- The player let go. Returns nil when there was nothing to judge.
function Pull.Release(player: Player, plotId: any, tileIndex: any): Result?
	local a = active[player]
	if not a or a.plotId ~= plotId or a.tile ~= tileIndex then
		return nil
	end
	active[player] = nil
	local held = os.clock() - a.t0
	if held > STALE_SECONDS then
		return nil
	end
	local owner = FarmPlots.OwnerOf(a.plotId)
	if not owner then
		return nil
	end
	local profile = Bridge.Get(player)
	local easy = profile ~= nil and profile.settings.easyPull
	local perfect, bonus, newStreak = Pull.Judge(held, easy, streak[player] or 0, Traits.Value(player, "SteadyPull"))
	if player == owner then
		streak[player] = newStreak
	end

	if Crops.IsTug(a.plotId, a.tile) then
		local tug = liveTug(a.plotId, a.tile)
		if not tug then
			-- a Helper or Manager may start the tug on the owner's farm too (Stage 11)
			if player ~= owner and not FarmRoles.Can(owner, player, "harvest") then
				return nil
			end
			tug = { owner = owner, count = 0, expires = 0, helpers = {} }
			tugs[tugKey(a.plotId, a.tile)] = tug
		end
		local t = tug :: Tug
		t.count += 1
		t.expires = os.clock() + Config.Pull.tugSeconds
		if player ~= owner and not t.helpers[player] then
			t.helpers[player] = true
			Progression.AddXp(player, Config.Pull.helperXp, "tug_help")
			Net.Tell(player, "You helped pull a giant crop! +XP", "success")
		end
		local part = FarmPlots.GetTile(a.plotId, a.tile)
		if t.count < Config.Pull.tugPulls then
			if part then
				part:SetAttribute("Tug", true)
				part:SetAttribute("TugCount", t.count)
			end
			Net.PullResult:FireClient(player, { perfect = perfect, streak = streak[player] or 0, bonusCoins = 0, tug = t.count, tugPulls = Config.Pull.tugPulls })
			if player ~= owner then
				Net.PullResult:FireClient(owner, { perfect = false, streak = streak[owner] or 0, bonusCoins = 0, tug = t.count, tugPulls = Config.Pull.tugPulls })
			end
			return { ok = true, code = "tug", message = "" } -- the ring's "Pull 1 of 3!" already says it
		end
		tugs[tugKey(a.plotId, a.tile)] = nil
		if player ~= owner then
			bonus = 0 -- the Perfect bonus is only for the owner's own pull
		end
	elseif player ~= owner then
		if not FarmRoles.Can(owner, player, "harvest") then
			return nil
		end
		bonus = 0 -- the Perfect bonus is only for the owner's own pull
	end

	local result = Crops.TryHarvest(owner, a.plotId, a.tile, { bonus = bonus, skipNear = player ~= owner })
	if result.ok then
		if perfect and player == owner then
			Social.Task(owner, "perfect", 1)
		end
		Net.PullResult:FireClient(owner, { perfect = perfect and player == owner, streak = streak[owner] or 0, bonusCoins = result.bonusCoins or 0 })
		if player ~= owner then
			FarmRoles.Note(owner, player, "pulled")
		end
	end
	return result
end

-- One press takes one ripe fruit of a plant that stays (D-152): your own, or a friend's when you are a
-- Helper or Manager there. The fruit always goes to the farm's owner.
function Pull.Pick(player: Player, plotId: any, tileIndex: any): Result?
	if not tileOk(plotId, tileIndex) or not Net.Allow(player, "pick") then
		return nil
	end
	local part, owner = FarmPlots.GetTile(plotId, tileIndex), FarmPlots.OwnerOf(plotId)
	if not part or not owner or part:GetAttribute("Fruits") == nil or not Net.IsNear(player, part.Position, MAX_DISTANCE) then
		return nil
	end
	if owner ~= player and not FarmRoles.Can(owner, player, "harvest") then
		return nil
	end
	local result = Crops.TryHarvest(owner, plotId, tileIndex, { skipNear = player ~= owner })
	if result.ok and player ~= owner then
		FarmRoles.Note(owner, player, "pulled")
	end
	return result
end

function Pull.StreakOf(player: Player): number
	return streak[player] or 0
end

function Pull.Forget(player: Player)
	active[player] = nil
	streak[player] = nil
	for key, tug in pairs(tugs) do
		if tug.owner == player then
			tugs[key] = nil
		end
		tug.helpers[player] = nil
	end
end

return Pull
