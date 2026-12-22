--!strict
-- D-123: Fight Luck. Fighting fills a bar that makes the next egg luckier. The server counts
-- everything: the client only sees the player attribute "FightLuck" (0 to 1000).
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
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

-- The end of a real 1v1 (raid duel or Arena). Nobody can fill the bar by losing to a friend
-- again and again: the same two players count once per pairSeconds.
function FightLuck.Result(winner: Player?, loser: Player?)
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
	for player, amount in pairs({ [winner or false] = F.win, [loser or false] = F.lose } :: { [any]: number }) do
		if typeof(player) == "Instance" and player.Parent then
			local got = add(player :: any, amount, F.full)
			if got > 0 then
				Net.Tell(player :: any, string.format("Egg Luck +%d%%", math.floor(got / F.full * 100 + 0.5)))
				Log.Info("FightLuck", "u%d +%d", (player :: any).UserId, got)
			end
		end
	end
end

return FightLuck
