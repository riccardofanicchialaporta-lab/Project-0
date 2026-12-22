--!strict
-- D-123: Fight Luck. Fighting fills a bar that makes the next egg luckier. The server counts
-- everything: the client only sees the player attribute "FightLuck" (0 to 1000).
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Clock = require(Gameplay.Data.Clock)
local Net = require(Gameplay.Net)
local Log = require(Gameplay.Log)
local Progression = require(Gameplay.Progression.Progression)

local FightLuck = {}
local F = Config.FightLuck
local paid: { [string]: number } = {} -- two players -> when their fights count again

function FightLuck.Show(player: Player)
	local profile = Bridge.Get(player)
	player:SetAttribute("FightLuck", if profile then profile.pets.luck else 0)
end

-- Adds to the bar, never above `limit`. Returns what was really added.
local function add(player: Player, amount: number, limit: number): number
	local profile = Bridge.GetWritable(player)
	if not profile then
		return 0
	end
	local before = profile.pets.luck
	local after = math.max(before, math.min(before + amount, limit, F.full))
	if after ~= before then
		profile.pets.luck = after
		Bridge.MarkDirty(player)
		FightLuck.Show(player)
	end
	return after - before
end

-- A hit that landed on a dummy, a Guardian or a player; `beaten`: it was the last one.
function FightLuck.Hit(player: Player, beaten: boolean, dummy: boolean?)
	add(player, if beaten then F.dummyWin else F.hit, F.hitLimit)
	if beaten and dummy then
		Progression.AddXp(player, Config.FightXp.dummy, "dummy")
	end
end

-- D-127: the end of a fight against an Arena bot. Returns the XP and the part of the bar really added.
-- After perDay wins a day only a part of the XP is left and no Egg Luck.
function FightLuck.Bot(player: Player, id: number, won: boolean): (number, number)
	local profile = Bridge.GetWritable(player)
	local def, B = Config.ArenaBots.list[id], Config.ArenaBots
	if not profile or not def then
		return 0, 0
	end
	local mine, today = profile.social.arena, Clock.Now() // 86400
	if mine.botDay ~= today then
		mine.botDay, mine.bots = today, 0
	end
	local tired = mine.bots >= B.perDay
	local rank = mine.botRanks[id]
	local xp = Config.BotXp(id, profile.progression.level, rank) * (if won then 1 else B.lossShare) * (if tired then Config.FightXp.tiredShare else 1)
	local luck = if won and not tired then add(player, math.floor(def.luck * Config.BotRanks[rank].xp), F.full) else 0
	if won and not tired then
		mine.bots += 1
	end
	Bridge.MarkDirty(player)
	local got = Progression.AddXp(player, math.floor(xp), "bot")
	Net.MarkStateDirty(player)
	return got, luck
end

-- A thief who beats the farm's Guardian.
function FightLuck.Guardian(player: Player, ownerLevel: number)
	Progression.AddXp(player, math.floor(Config.KoXp(ownerLevel) * Config.FightXp.guardianShare), "guardian")
end

-- The end of a real 1v1 (raid duel or Arena): only called when both landed a hit. Nobody can fill
-- the bar by losing to a friend again and again: the same two players count once per pairSeconds,
-- and a player gets it perDay times a day (saved, so changing server does not help).
-- `world`: a knockout out in the world, not a match: one KoXp, and it has its own waiting time.
-- `loserLeft`: somebody who walks out gets nothing, the one who stayed still does.
-- Also pays the XP (D-126) for the knockouts each one made. Returns the XP each player really got.
function FightLuck.Result(winner: Player?, loser: Player?, loserLeft: boolean?, winnerKos: number?, loserKos: number?, world: boolean?): { [Player]: number }
	local got: { [Player]: number } = {}
	if winner and loser then
		local a, b = math.min(winner.UserId, loser.UserId), math.max(winner.UserId, loser.UserId)
		local key, now = (if world then "world:" else "") .. a .. ":" .. b, os.clock()
		if (paid[key] or 0) > now then
			return got
		end
		paid[key] = now + F.pairSeconds
		for k, t in pairs(paid) do
			if t <= now then
				paid[k] = nil
			end
		end
	end
	local today = Clock.Now() // 86400
	local function levelOf(player: any): number
		local profile = if typeof(player) == "Instance" then Bridge.Get(player) else nil
		return if profile then profile.progression.level else 1
	end
	local levels = { winner = levelOf(winner), loser = levelOf(loser) } -- before anybody levels up
	local function pay(player: any, amount: number, xp: number)
		local profile = if typeof(player) == "Instance" and player.Parent then Bridge.GetWritable(player) else nil
		if not profile then
			return
		end
		local mine = profile.social.arena
		if mine.luckDay ~= today then
			mine.luckDay, mine.lucky = today, 0
		end
		local tired = mine.lucky >= F.perDay
		if not tired then
			mine.lucky += 1
			Bridge.MarkDirty(player)
			local added = add(player, amount, F.full)
			if added > 0 then
				Net.Tell(player, string.format("Egg Luck +%d%%", math.floor(added / F.full * 100 + 0.5)))
			end
		end
		got[player] = Progression.AddXp(player, math.floor(xp * (if tired then Config.FightXp.tiredShare else 1)), "fight")
		Net.MarkStateDirty(player)
		Log.Info("FightLuck", "u%d 1v1: %d XP%s", player.UserId, got[player], if tired then " (daily limit)" else "")
	end
	local forWinner, forLoser = Config.KoXp(levels.loser), Config.KoXp(levels.winner)
	pay(winner, F.win, forWinner * ((winnerKos or 1) + (if world then 0 else 1)))
	if not loserLeft then
		pay(loser, F.lose, forLoser * ((loserKos or 0) + Config.FightXp.lossShare))
	end
	return got
end

return FightLuck
