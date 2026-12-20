--!strict
-- Stage 15 (D-032): Raid Recovery. A Raider pet whose raid failed rests for a few minutes: it does
-- not fight beside its player and its Level 15 raid power is off. Guardians never rest here.
-- Kept by UserId while this server lives, so leaving and coming back does not end the rest.
local RaidRest = {}

local rests: { [number]: { [string]: number } } = {} -- user id -> pet id -> os.clock() when rested

function RaidRest.Left(player: Player, petId: string): number
	local mine = rests[player.UserId]
	return if mine then math.max(0, (mine[petId] or 0) - os.clock()) else 0
end

function RaidRest.Start(player: Player, petId: string, seconds: number)
	local mine = rests[player.UserId]
	if not mine then
		mine = {}
		rests[player.UserId] = mine
	end
	mine[petId] = os.clock() + seconds
end

-- Now and then: forget the rests that are over, so the list never grows without end.
function RaidRest.Sweep()
	local now = os.clock()
	for userId, mine in pairs(rests) do
		for petId, untilTime in pairs(mine) do
			if untilTime <= now then
				mine[petId] = nil
			end
		end
		if next(mine) == nil then
			rests[userId] = nil
		end
	end
end

function RaidRest.ResetForTests(player: Player)
	rests[player.UserId] = nil
end

return RaidRest
