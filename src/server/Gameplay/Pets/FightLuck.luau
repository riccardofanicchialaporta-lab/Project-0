--!strict
-- D-123: Fight Luck. Fighting fills a bar that makes the next egg luckier. The server counts
-- everything: the client only sees the player attribute "FightLuck" (0 to 1000).
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Clock = require(Gameplay.Data.Clock)
local Net = require(Gameplay.Net)
local Log = require(Gameplay.Log)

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
function FightLuck.Hit(player: Player, beaten: boolean)
	add(player, if beaten then F.dummyWin else F.hit, F.hitLimit)
end

-- The end of a real 1v1 (raid duel or Arena): only called when both landed a hit. Nobody can fill
-- the bar by losing to a friend again and again: the same two players count once per pairSeconds,
-- and a player gets it perDay times a day (saved, so changing server does not help).
-- `loserLeft`: somebody who walks out gets nothing, the one who stayed still does.
function FightLuck.Result(winner: Player?, loser: Player?, loserLeft: boolean?)
	if winner and loser then
		local a, b = math.min(winner.UserId, loser.UserId), math.max(winner.UserId, loser.UserId)
		local key, now = a .. ":" .. b, os.clock()
		if (paid[key] or 0) > now then
			return
		end
		paid[key] = now + F.pairSeconds
		for k, t in pairs(paid) do
			if t <= now then
				paid[k] = nil
			end
		end
	end
	local today = Clock.Now() // 86400
	local function pay(player: any, amount: number)
		local profile = if typeof(player) == "Instance" and player.Parent then Bridge.GetWritable(player) else nil
		if not profile then
			return
		end
		local mine = profile.social.arena
		if mine.luckDay ~= today then
			mine.luckDay, mine.lucky = today, 0
		end
		if mine.lucky >= F.perDay then
			return
		end
		local got = add(player, amount, F.full)
		if got > 0 then
			mine.lucky += 1
			Net.Tell(player, string.format("Egg Luck +%d%%", math.floor(got / F.full * 100 + 0.5)))
			Log.Info("FightLuck", "u%d +%d", player.UserId, got)
		end
	end
	pay(winner, F.win)
	if not loserLeft then
		pay(loser, F.lose)
	end
end

return FightLuck
