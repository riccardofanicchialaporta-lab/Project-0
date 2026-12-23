--!strict
-- Roblox badges (Config.Badges). The server gives one when the moment really happened. An id of 0 means the
-- badge does not exist on Roblox yet: then nothing is asked and nothing is shown. Roblox itself keeps who has
-- it; this server only remembers what it already asked, so one player is never asked twice in a visit.
local BadgeService = game:GetService("BadgeService")

local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Log = require(Gameplay.Log)

local Badges = {}
local asked: { [Player]: { [string]: boolean } } = {}

-- For the Studio tests: what was earned here, also without an id.
Badges.Earned = {} :: { string }

function Badges.Give(player: Player?, key: string)
	local def = Config.Badges[key]
	if not def or not player or not player.Parent then
		return
	end
	local mine = asked[player]
	if not mine then
		mine = {}
		asked[player] = mine
	end
	if mine[key] then
		return
	end
	mine[key] = true
	if #Badges.Earned < 50 then
		table.insert(Badges.Earned, key)
	end
	if def.id <= 0 then
		return
	end
	task.spawn(function() -- these calls wait on Roblox: never inside a step of the game
		for try = 1, 3 do
			local ok, err = pcall(function()
				if not BadgeService:UserHasBadgeAsync(player.UserId, def.id) and player.Parent then
					BadgeService:AwardBadgeAsync(player.UserId, def.id)
				end
			end)
			if ok or not player.Parent then
				return
			end
			if try == 3 then
				mine[key] = nil -- the next time it happens it is tried again
				Log.Warn("Badges", "%s for u%d: %s", key, player.UserId, tostring(err))
			else
				task.wait(5 * try)
			end
		end
	end)
end

function Badges.Forget(player: Player)
	asked[player] = nil
end

return Badges
