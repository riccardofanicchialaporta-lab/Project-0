--!strict
-- Stage 17 (COMBAT_DESIGN 6, SUCCESS_PLAN B5, D-103): the Arena, Casual 1v1. Best of three on two
-- courts on the Arena's own floor, so everybody can watch. Nothing is at stake and no rating exists.
--
--   in   the board at the Arena: wait in line (you may go on farming), or challenge somebody who is
--        at the Arena. Both always have to say yes before anything happens.
--   out  back to the exact place you came from, with the lower of your health before and after.
--
-- The fight itself is the raid duel's: Combat treats a Match like a Duel (fields `live` and `phase`)
-- and the court is a smaller DuelGround. Here are only the rules around it.
-- Your own farm is safe while you fight (attribute "InDuel", Steal.Blocker).
local Players = game:GetService("Players")
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Net = require(Gameplay.Net)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Steal = require(Gameplay.Stealing.Steal)
local Social = require(Gameplay.Social.Social)
local Analytics = require(Gameplay.Analytics)
local Log = require(Gameplay.Log)
local DuelGrounds = require(script.Parent.DuelGrounds)
local FightLuck = require(Gameplay.Pets.FightLuck)
local Duels = require(script.Parent.Duels)
local Zones = require(script.Parent.Zones)
local Bots = require(script.Parent.Bots)

local Arena = {}

local C = Config.Combat
local D = Config.Duel
local A = Config.Arena

export type Result = { ok: boolean, code: string, message: string }
local function result(ok: boolean, code: string, message: string): Result
	return { ok = ok, code = code, message = message }
end
local DONE = result(true, "ok", "")

type Side = {
	player: Player,
	side: number,
	character: Model?,
	before: number, -- health when they came in
	after: number, -- health at the end of the match
	wins: number,
	fought: boolean, -- hit the other one at least once in this match
	petId: string?,
	from: CFrame?, -- where they go back to
	again: boolean,
	gone: boolean,
}
export type Match = {
	court: number,
	sides: { Side },
	ground: DuelGrounds.Ground,
	phase: string, -- "intro" | "fight" | "between" | "over" | "leaving" | "home"
	live: boolean, -- hits count (Combat.canHit)
	round: number,
	ties: number,
	rebuild: boolean, -- the walls came in: a fresh court for the next round
	moveAt: number,
	liveAt: number,
	overtimeAt: number,
	closedAt: number,
	nextAt: number, -- the end of "between", "over", "leaving" and "home"
	standAt: number, -- after the match the beaten player gets up
	winner: Side?,
}
type Found = { id: number, players: { Player }, yes: { [Player]: boolean }, challenge: boolean, untilTime: number }

local courts: { { centre: Vector3 } } = {}
local floorRect: { x1: number, x2: number, z1: number, z2: number }? = nil -- the whole Arena district
local lobby: CFrame? = nil
local SignLook = require(game:GetService("ReplicatedStorage").Shared.Gameplay.SignLook)
local signs: { { title: TextLabel, info: TextLabel } } = {}

local queue: { Player } = {}
local found: { [Player]: Found } = {}
local matches: { [number]: Match } = {}
local inMatch: { [Player]: Match } = {}
local watching: { [Player]: boolean } = {} -- has the board open
local lastStatus: { [Player]: string } = {}
local apart: { [string]: number } = {} -- pair: not matched again before this time
local challenged: { [string]: number } = {} -- "from>to"
local paidPair: { [string]: number } = {}
local rests: { [string]: number } = {} -- "user:pet": Battle Recovery, until
local nextId = 0

local function shared(t: number): number
	return workspace:GetServerTimeNow() + (t - os.clock())
end
local function pairKey(a: Player, b: Player): string
	return math.min(a.UserId, b.UserId) .. ":" .. math.max(a.UserId, b.UserId)
end
local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end
local function alive(player: Player): boolean
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	return player.Parent ~= nil and rootOf(player) ~= nil and hum ~= nil and hum.Health > 0
end
local function levelOf(player: Player): number
	local profile = Bridge.Get(player)
	return if profile then profile.progression.level else 0
end
local function atArena(player: Player): boolean
	local root, r = rootOf(player), floorRect
	return root ~= nil and r ~= nil and root.Position.X >= r.x1 - 12 and root.Position.X <= r.x2 + 12 and root.Position.Z >= r.z1 - 12 and root.Position.Z <= r.z2 + 12
end

local function freeCourts(): number
	local n = #courts
	for _ in pairs(matches) do
		n -= 1
	end
	local seen = {}
	for _, f in pairs(found) do
		if not seen[f] then
			seen[f] = true
			n -= 1
		end
	end
	return n
end

local function restLeft(player: Player, petId: string?): number
	return if petId then math.max(0, (rests[player.UserId .. ":" .. petId] or 0) - os.clock()) else 0
end

local function leaveQueue(player: Player): boolean
	local at = table.find(queue, player)
	if at then
		table.remove(queue, at)
	end
	return at ~= nil
end

------------------------------------------------------------------------------------------
-- Who may fight
------------------------------------------------------------------------------------------
-- Never changes by waiting a few seconds. nil: fine.
local function notAllowed(core: any, player: Player): string?
	if not Bridge.GetWritable(player) then
		return "Your data isn't loaded, so you can't fight right now. Try rejoining."
	end
	if levelOf(player) < A.minLevel then
		return string.format("The Arena opens at Level %d. You get a free fighter then too!", A.minLevel)
	end
	local rest = restLeft(player, core.PetOf(player))
	if rest > 0 then
		return string.format("Your fighter rests for %d:%02d. Pick another one, or come back soon.", rest // 60, math.floor(rest) % 60)
	end
	return nil
end

-- What has to end first. nil: ready this moment.
local function notReady(core: any, player: Player, other: Player): string?
	if inMatch[player] or player:GetAttribute("InDuel") or Bots.Has(player) then -- (a bot's court closes a second after InDuel ends)
		return "You are in a fight already."
	elseif not alive(player) then
		return "Wait until you are back on your feet."
	elseif Steal.IsCarrying(player) then
		return "Take the stolen crop home first."
	elseif Steal.IsRobbed(player) or Duels.HasOffer(player) then
		return "A thief is at your farm! Go and stop them first."
	end
	return core.DuelBlock(player, other)
end

------------------------------------------------------------------------------------------
-- Two players found each other: both must say yes
------------------------------------------------------------------------------------------
local function ask(core: any, a: Player, b: Player, challenge: boolean)
	local now = os.clock()
	nextId += 1
	local f: Found = { id = nextId, players = { a, b }, yes = {}, challenge = challenge, untilTime = now + A.answerSeconds }
	found[a], found[b] = f, f
	for i, player in ipairs(f.players) do
		local other = f.players[3 - i]
		if challenge and i == 1 then
			f.yes[player] = true -- they asked
			Net.Arena:FireClient(player, { kind = "asked", id = f.id, name = other.DisplayName, untilTime = shared(f.untilTime), seconds = A.answerSeconds })
		else
			local fighter = core.Fighters()[other]
			local pet = fighter and fighter.pet and C.pets[fighter.pet]
			Net.Arena:FireClient(player, {
				kind = "found",
				id = f.id,
				name = other.DisplayName,
				level = levelOf(other),
				pet = pet and pet.name or nil,
				class = fighter and fighter.class or "Balanced",
				challenge = challenge,
				untilTime = shared(f.untilTime),
				seconds = A.answerSeconds,
			})
		end
	end
end

-- `blame`: who said no, did not answer or could not come. They leave the line; the other one stays.
local function callOff(f: Found, blame: { [Player]: string })
	local a, b = f.players[1], f.players[2]
	apart[pairKey(a, b)] = os.clock() + A.declineSeconds
	for i, player in ipairs(f.players) do
		if found[player] == f then
			found[player] = nil
		end
		local why = blame[player]
		if why then
			leaveQueue(player)
		end
		if player.Parent then
			Net.Arena:FireClient(player, { kind = "foundGone" })
			local other = f.players[3 - i]
			if why and why ~= "" then
				Net.Tell(player, why)
			elseif not why then
				Net.Tell(player, other.DisplayName .. " can't fight now." .. (if table.find(queue, player) then " You are still in line." else ""))
			end
		end
	end
end

------------------------------------------------------------------------------------------
-- The match
------------------------------------------------------------------------------------------
local function tell(match: Match, make: (me: Side, foe: Side) -> { [string]: any })
	for i, me in ipairs(match.sides) do
		if not me.gone and me.player.Parent then
			Net.Duel:FireClient(me.player, make(me, match.sides[3 - i]))
		end
	end
end

local function anchor(side: Side, on: boolean)
	local root = rootOf(side.player)
	if root and side.player.Character == side.character then
		root.Anchored = on
	end
end

local function buildCourt(court: number, players: { Player }): DuelGrounds.Ground
	local s = A.court
	return DuelGrounds.Build(0, 0, players, {
		name = "ArenaCourt_" .. court,
		centre = courts[court].centre,
		size = s.size,
		thick = s.thick,
		wallHeight = s.wallHeight,
		startStuds = s.startStuds,
	})
end

local function inCourt(court: number, p: Vector3): boolean
	local c = courts[court].centre
	local half = A.court.size / 2 + A.court.thick
	return math.abs(p.X - c.X) < half and math.abs(p.Z - c.Z) < half and p.Y > c.Y - 10 and p.Y < c.Y + D.guardHeight
end

local function card(core: any, player: Player): { [string]: any }
	local f = core.Fighters()[player]
	local pet = f and f.pet and C.pets[f.pet]
	return { userId = player.UserId, name = player.DisplayName, class = f and f.class or "Balanced", pet = pet and pet.name or nil, rarity = pet and pet.rarity or nil }
end

-- The next round: dark for a moment, both on their marks, three seconds, go.
local function startRound(core: any, match: Match)
	local now = os.clock()
	match.round += 1
	match.phase = "intro"
	match.live = false
	match.moveAt = now + D.fadeSeconds
	match.liveAt = match.moveAt + D.settleSeconds + D.countdownSeconds
	match.overtimeAt = match.liveAt + D.fightSeconds
	match.closedAt = match.overtimeAt + D.closeSeconds
	for _, side in ipairs(match.sides) do
		if match.round > 1 then
			core.DuelRound(side.player)
		end
		anchor(side, true)
	end
	tell(match, function(me, foe)
		return {
			kind = "start",
			arena = true,
			round = match.round,
			mine = me.wins,
			theirs = foe.wins,
			me = card(core, me.player),
			foe = card(core, foe.player),
			at = DuelGrounds.Start(match.ground, me.side),
			ground = match.ground.name,
			moveAt = shared(match.moveAt),
			liveAt = shared(match.liveAt),
			overtimeAt = shared(match.overtimeAt),
			closedAt = shared(match.closedAt),
		}
	end)
end

local function start(core: any, a: Player, b: Player)
	local court: number? = nil
	for i = 1, #courts do
		if not matches[i] then
			court = i
			break
		end
	end
	if not court then
		return
	end
	leaveQueue(a)
	leaveQueue(b)
	local match: Match = {
		court = court, sides = {}, ground = buildCourt(court, { a, b }), phase = "intro", live = false,
		round = 0, ties = 0, rebuild = false, moveAt = 0, liveAt = 0, overtimeAt = 0, closedAt = 0, nextAt = math.huge, standAt = math.huge, winner = nil,
	}
	for i, player in ipairs({ a, b }) do
		local root = rootOf(player)
		local from = root and root.CFrame or nil
		if from then
			for c = 1, #courts do
				if inCourt(c, from.Position) then
					from = lobby
					break
				end
			end
		end
		local side: Side = {
			player = player, side = if i == 1 then 1 else -1, character = player.Character, before = 0, after = C.maxHealth,
			wins = 0, fought = false, petId = nil, from = from, again = false, gone = false,
		}
		match.sides[i] = side
		inMatch[player] = match
		player:SetAttribute("InDuel", true)
		player:SetAttribute("DuelFoe", (if i == 1 then b else a).UserId)
		Steal.BreakHold(player)
		side.before = core.EnterDuel(player, match)
		side.petId = core.PetOf(player)
		local at = DuelGrounds.Start(match.ground, side.side).Position
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(at, 2)
			end)
		end)
	end
	matches[court] = match
	startRound(core, match)
	Log.Info("Arena", "%d against %d on court %d", a.UserId, b.UserId, court)
	Analytics.Event(a, "ArenaStarted", 1)
end

-- Small prizes, for a real match only: never for the same two players again and again, never for
-- somebody who did not fight, and a limited number a day.
local function prizes(match: Match): { [Side]: { coins: number, xp: number } }
	local out = {}
	local now = os.clock()
	local a, b = match.sides[1], match.sides[2]
	local key = pairKey(a.player, b.player)
	local counts = (paidPair[key] or 0) <= now and (a.fought or b.fought)
	local xp: { [Player]: number } = {}
	if counts then
		paidPair[key] = now + A.prizes.pairSeconds
		if match.winner and a.fought and b.fought then -- D-123
			local other = if match.winner == a then b else a
			xp = FightLuck.Result(match.winner.player, other.player, other.gone, match.winner.wins, other.wins)
		end
	end
	for _, side in ipairs(match.sides) do
		out[side] = { coins = 0, xp = xp[side.player] or 0 }
		local profile = if side.gone then nil else Bridge.GetWritable(side.player)
		if counts and side.fought and profile then
			local mine = profile.social.arena
			local today = Social.Today()
			if mine.day ~= today then
				mine.day, mine.paid = today, 0
			end
			if match.winner == side then
				mine.wins += 1
			end
			if mine.paid < A.prizes.perDay then
				mine.paid += 1
				local prize = if match.winner == side then A.prizes.win else A.prizes.lose
				local before = profile.economy.coins
				profile.economy.coins = math.min(before + prize.coins, Config.MaxCoins)
				out[side].coins = profile.economy.coins - before
			end
			Bridge.MarkDirty(side.player)
			Net.MarkStateDirty(side.player)
		end
	end
	return out
end

-- Out of the fight for good: gone, or in another body (reset). That ends the match.
local function absent(side: Side): boolean
	return side.gone or side.player.Character ~= side.character or not alive(side.player)
end

-- Can these two go again at once? Not while others wait for a court.
local function rematchOpen(match: Match): boolean
	return not absent(match.sides[1]) and not absent(match.sides[2]) and (#queue < 2 or freeCourts() > 0)
end

-- The match is decided (nil: a draw). No yields.
local function finish(core: any, match: Match, winner: Side?, why: string)
	local now = os.clock()
	match.phase = "over"
	match.live = false
	match.winner = winner
	match.nextAt = now + A.againSeconds
	match.standAt = now + 2.5
	local fighters = core.Fighters()
	for _, side in ipairs(match.sides) do
		anchor(side, false) -- (it can end during the countdown)
		side.again = false
		local f = fighters[side.player]
		side.after = if f and f.lostUntil <= 0 then f.health else 0
		if winner and side ~= winner and side.petId then
			rests[side.player.UserId .. ":" .. side.petId] = now + A.recoverySeconds
		end
	end
	local got = prizes(match)
	local again = rematchOpen(match)
	tell(match, function(me, foe)
		local profile = Bridge.Get(me.player)
		return {
			kind = "result",
			arena = true,
			won = if winner then winner == me else nil,
			why = why, -- "rounds" | "left" | "draw"
			mine = me.wins,
			theirs = foe.wins,
			foe = foe.player.DisplayName,
			coins = got[me].coins,
			xp = got[me].xp,
			wins = profile and profile.social.arena.wins or 0,
			rematch = again,
			backAt = shared(match.nextAt),
		}
	end)
	local a, b = match.sides[1], match.sides[2]
	Log.Info("Arena", "%d against %d: %d to %d (%s)", a.player.UserId, b.player.UserId, a.wins, b.wins, why)
	local who = winner or a
	if who.player.Parent and not who.gone then
		Analytics.Event(who.player, "ArenaEnded", 1, "Why - " .. why, "Rounds - " .. match.round)
	end
end

local function endRound(core: any, match: Match, winner: Side?)
	if winner then
		winner.wins += 1
	else
		match.ties += 1
	end
	if winner and winner.wins >= A.roundsToWin then
		finish(core, match, winner, "rounds")
		return
	elseif match.ties >= A.maxTies then
		local a, b = match.sides[1], match.sides[2]
		local ahead = if a.wins > b.wins then a elseif b.wins > a.wins then b else nil
		finish(core, match, ahead, if ahead then "rounds" else "draw")
		return
	end
	match.phase = "between"
	match.live = false
	match.rebuild = match.rebuild or match.ground.half < match.ground.size / 2
	match.nextAt = os.clock() + A.betweenSeconds
	tell(match, function(me, foe)
		return { kind = "round", won = if winner then winner == me else nil, mine = me.wins, theirs = foe.wins, foe = foe.player.DisplayName }
	end)
end

local function goHome(core: any, match: Match)
	match.phase = "home"
	match.nextAt = os.clock() + D.homeSeconds
	for _, side in ipairs(match.sides) do
		local player = side.player
		if not side.gone and player.Parent then
			side.character = player.Character -- (a reset gave them a new body)
			anchor(side, true)
			player:SetAttribute("InDuel", nil)
			player:SetAttribute("DuelFoe", nil)
			core.LeaveDuel(player, math.min(side.before, math.max(side.after, C.loseHealth)), true, side.from or lobby)
			Net.Duel:FireClient(player, { kind = "end" })
			local root = rootOf(player)
			side.from = root and root.CFrame or nil
		end
	end
end

local function close(match: Match)
	matches[match.court] = nil
	for _, side in ipairs(match.sides) do
		if not side.gone then
			inMatch[side.player] = nil
			anchor(side, false)
		end
	end
	match.ground.model:Destroy()
end

-- A moment of darkness on the screens, then home.
local function leaving(match: Match)
	match.phase = "leaving"
	match.nextAt = os.clock() + D.fadeSeconds
	tell(match, function()
		return { kind = "back", backAt = shared(match.nextAt) }
	end)
end

-- Both said Rematch: the same court, a new match.
local function rematch(core: any, match: Match)
	match.round, match.ties, match.winner = 0, 0, nil
	match.rebuild = match.rebuild or match.ground.half < match.ground.size / 2
	for _, side in ipairs(match.sides) do
		side.before = math.min(side.before, math.max(side.after, C.loseHealth)) -- never a free heal
		side.wins, side.fought, side.again = 0, false, false
		core.DuelRound(side.player)
	end
	startRound(core, match)
end

-- Nobody else stands on a court while two fight there.
local function clearCourt(match: Match)
	for _, player in ipairs(Players:GetPlayers()) do
		if inMatch[player] ~= match then
			local root, character = rootOf(player), player.Character
			if root and character and inCourt(match.court, root.Position) then
				local c = courts[match.court].centre
				character:PivotTo(CFrame.new(c.X - A.court.size / 2 - A.court.thick - 4, math.max(root.Position.Y, c.Y + 3), root.Position.Z) * root.CFrame.Rotation)
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end
	end
end

local function stepMatch(core: any, match: Match, now: number, dt: number)
	clearCourt(match)
	if match.phase == "home" then
		for _, side in ipairs(match.sides) do
			local root = rootOf(side.player)
			if not side.gone and side.from and root and side.player.Character == side.character and (root.Position - side.from.Position).Magnitude > 3 then
				(root.Parent :: Model):PivotTo(side.from)
			end
		end
		if now >= match.nextAt then
			close(match)
		end
		return
	elseif match.phase == "leaving" then
		if now >= match.nextAt then
			goHome(core, match)
		end
		return
	elseif match.phase == "over" then
		if now >= match.standAt then
			match.standAt = math.huge
			for _, side in ipairs(match.sides) do
				if not absent(side) then
					core.DuelRound(side.player) -- on your feet while you choose; match.live is off
				end
			end
		end
		local a, b = match.sides[1], match.sides[2]
		local alone = absent(a) or absent(b)
		if alone then
			match.nextAt = math.min(match.nextAt, now + D.resultSeconds) -- time to read the result, no rematch
		end
		if now >= match.nextAt or (a.gone and b.gone) then
			leaving(match)
		elseif a.again and b.again and not alone then
			rematch(core, match)
		end
		return
	end
	local a, b = match.sides[1], match.sides[2]
	local aOut, bOut = absent(a), absent(b)
	if aOut or bOut then
		finish(core, match, if aOut and bOut then nil elseif aOut then b else a, "left")
		return
	end
	if match.phase == "between" then
		if now >= match.nextAt then
			startRound(core, match)
		end
	elseif match.phase == "intro" then
		if now >= match.moveAt then
			if match.rebuild then
				-- (both are held still, so nobody falls)
				match.rebuild = false
				match.ground.model:Destroy()
				match.ground = buildCourt(match.court, { a.player, b.player })
			end
			for _, side in ipairs(match.sides) do
				local root = rootOf(side.player)
				local place = DuelGrounds.Start(match.ground, side.side)
				if root and side.character and (root.Position - place.Position).Magnitude > 3 then
					side.character:PivotTo(place)
				end
			end
		end
		if now >= match.liveAt then
			match.phase = "fight"
			match.live = true
			for _, side in ipairs(match.sides) do
				anchor(side, false)
				core.Refresh(side.player)
			end
		end
	else
		local fighters = core.Fighters()
		local fa, fb = fighters[a.player], fighters[b.player]
		if now < match.closedAt then
			a.fought = a.fought or (fb ~= nil and fb.health < fb.maxHealth)
			b.fought = b.fought or (fa ~= nil and fa.health < fa.maxHealth)
		end
		if now >= match.overtimeAt then
			if match.ground.half > D.smallSize / 2 then
				DuelGrounds.Close(match.ground, (now - match.overtimeAt) / D.closeSeconds)
			end
			if now >= match.closedAt then
				core.Drain(a.player, D.drainPerSecond * dt)
				core.Drain(b.player, D.drainPerSecond * dt)
			end
		end
		local aDown, bDown = not fa or fa.lostUntil > 0, not fb or fb.lostUntil > 0
		if aDown or bDown then
			endRound(core, match, if aDown and bDown then nil elseif aDown then b else a)
			return
		end
		for _, side in ipairs(match.sides) do
			local root = rootOf(side.player)
			local back = root and DuelGrounds.Outside(match.ground, root.Position)
			if root and back and side.character then
				side.character:PivotTo(CFrame.new(back) * root.CFrame.Rotation)
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end
	end
end

------------------------------------------------------------------------------------------
-- The buttons
------------------------------------------------------------------------------------------
local function join(core: any, player: Player): Result
	if #courts == 0 then
		return result(false, "closed", "The Arena is closed right now.")
	end
	if inMatch[player] or found[player] or table.find(queue, player) then
		return result(false, "in_line", "")
	end
	if not atArena(player) then
		return result(false, "far", "Go to the Arena board first.")
	end
	local why = notAllowed(core, player)
	if why then
		return result(false, "not_allowed", why)
	end
	table.insert(queue, player)
	return result(true, "queued", if #queue == 1 then "You are in line! Go on farming, we call you." else "You are in line!")
end

local function challenge(core: any, player: Player, id: any): Result
	if not Net.IsInt(id, -2 ^ 40, 2 ^ 53) then
		return result(false, "bad_request", "")
	end
	local other = Players:GetPlayerByUserId(id)
	if not other or other == player then
		return result(false, "gone", "That player is not here any more.")
	end
	if not atArena(player) then
		return result(false, "far", "Go to the Arena board first.")
	elseif not atArena(other) then
		return result(false, "gone", other.DisplayName .. " left the Arena.")
	elseif found[player] or inMatch[player] then
		return result(false, "busy", "Answer the other fight first.")
	end
	local why = notAllowed(core, player) or notReady(core, player, other)
	if why then
		return result(false, "not_allowed", why)
	end
	local theirs = Bridge.GetWritable(other)
	if not theirs or theirs.settings.duelOffers == false or found[other] or notAllowed(core, other) or notReady(core, other, player) then
		return result(false, "busy", other.DisplayName .. " can't fight right now.")
	end
	local now = os.clock()
	local key = player.UserId .. ">" .. other.UserId
	if (challenged[key] or 0) > now then
		return result(false, "cooldown", string.format("Ask %s again in %d s.", other.DisplayName, math.ceil(challenged[key] - now)))
	end
	if freeCourts() <= 0 then
		return result(false, "full", "Both courts are busy. Watch a fight, or try again soon!")
	end
	challenged[key] = now + A.challengeSeconds
	ask(core, player, other, true)
	return result(true, "asked", "")
end

local ACTIONS = { bot = true, upgrade = true, open = true, close = true, join = true, leave = true, accept = true, decline = true, challenge = true, rematch = true, exit = true }
-- Only a button name and one number (the question's id, or a player's id) come from the client.
function Arena.Act(core: any, player: Player, what: string, id: any): Result
	if not ACTIONS[what] then
		return result(false, "bad_request", "")
	end
	if what == "close" then
		watching[player] = nil
		return DONE
	end
	if not Net.Allow(player, "arena") then
		return result(false, "rate_limited", "")
	end
	if what == "open" then
		watching[player], lastStatus[player] = true, nil
		Bots.Tell(player) -- (a new day: the eggs can be won again)
		return DONE
	elseif what == "upgrade" then -- D-128
		if #courts > 0 and not atArena(player) then
			return result(false, "far", "Go to the Arena first.")
		end
		return Bots.Upgrade(player, id)
	elseif what == "bot" then -- D-127: at any Level, also while waiting in line
		if #courts > 0 and not atArena(player) then
			return result(false, "far", "Go to the Arena board first.")
		elseif found[player] then
			return result(false, "busy", "Answer the other fight first.")
		end
		if Bots.Has(player) then
			return result(false, "busy", "")
		end
		return Bots.Fight(core, player, id, notReady(core, player, nil :: any))
	elseif what == "join" then
		return join(core, player)
	elseif what == "leave" then
		return if leaveQueue(player) then result(true, "left", "You left the line.") else result(false, "not_in_line", "")
	elseif what == "challenge" then
		return challenge(core, player, id)
	elseif what == "accept" or what == "decline" then
		local f = found[player]
		if not f or not Net.IsInt(id, 1, 2 ^ 31) or f.id ~= id then
			return result(false, "gone", "")
		end
		if what == "decline" then
			callOff(f, { [player] = "" })
			return result(true, "declined", "")
		end
		local other = if f.players[1] == player then f.players[2] else f.players[1]
		local why = notAllowed(core, player) or notReady(core, player, other)
		if why then
			return result(false, "busy", why) -- they can press again
		end
		f.yes[player] = true
		Net.Arena:FireClient(player, { kind = "accepted" })
		return result(true, "accepted", "")
	end
	-- rematch, exit: on the result screen
	if Bots.Has(player) then
		return Bots.Act(core, player, what)
	end
	local match = inMatch[player]
	if not match or match.phase ~= "over" then
		return result(false, "gone", "")
	end
	local me = if match.sides[1].player == player then match.sides[1] else match.sides[2]
	local foe = if me == match.sides[1] then match.sides[2] else match.sides[1]
	if what == "exit" then
		leaving(match)
		return result(true, "exit", "")
	end
	if absent(foe) then
		return result(false, "alone", "The other player is gone.")
	elseif not rematchOpen(match) then
		return result(false, "others_wait", "Others are waiting for this court. Get in line again!")
	end
	if not me.again then
		me.again = true
		if not foe.again then
			Net.Duel:FireClient(foe.player, { kind = "rematch", name = player.DisplayName })
		end
	end
	return result(true, "rematch", "")
end

------------------------------------------------------------------------------------------
-- The loop
------------------------------------------------------------------------------------------
local function stepFound(core: any, now: number)
	local seen: { [Found]: boolean } = {}
	for _, f in pairs(found) do
		seen[f] = true
	end
	for f in pairs(seen) do
		local a, b = f.players[1], f.players[2]
		if f.yes[a] and f.yes[b] then
			local blame: { [Player]: string } = {}
			for i, player in ipairs(f.players) do
				local why = notAllowed(core, player) or notReady(core, player, f.players[3 - i])
				if why then
					blame[player] = why
				end
			end
			if next(blame) then
				callOff(f, blame)
			else
				found[a], found[b] = nil, nil
				start(core, a, b)
			end
		elseif now > f.untilTime then
			local blame: { [Player]: string } = {}
			for _, player in ipairs(f.players) do
				if not f.yes[player] then
					blame[player] = if f.challenge then "" else "You did not answer, so you left the line."
				end
			end
			callOff(f, blame)
		end
	end
end

-- The two who wait longest and can fight now.
local function stepQueue(core: any, now: number)
	if #queue < 2 or freeCourts() <= 0 then
		return
	end
	for i = 1, #queue - 1 do
		local a = queue[i]
		if not found[a] and not notAllowed(core, a) then
			for j = i + 1, #queue do
				local b = queue[j]
				if not found[b] and (apart[pairKey(a, b)] or 0) <= now and not notAllowed(core, b) and not notReady(core, a, b) and not notReady(core, b, a) then
					ask(core, a, b, false)
					return
				end
			end
		end
	end
end

local function statusOf(core: any, player: Player): { [string]: any }
	local people = {}
	local profile = Bridge.Get(player)
	if watching[player] then
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and #people < A.peopleShown and atArena(other) and not inMatch[other] and levelOf(other) >= A.minLevel then
				local theirs = Bridge.Get(other)
				if theirs and theirs.settings.duelOffers ~= false then
					table.insert(people, { id = other.UserId, name = other.DisplayName, level = levelOf(other) })
				end
			end
		end
	end
	local rest = restLeft(player, core.PetOf(player))
	return {
		kind = "status",
		queued = table.find(queue, player) ~= nil,
		place = table.find(queue, player) or 0,
		waiting = #queue,
		courts = #courts,
		free = math.max(0, freeCourts()),
		wins = profile and profile.social.arena.wins or 0,
		level = levelOf(player),
		restUntil = if rest > 0 then math.floor(shared(os.clock() + rest)) else 0,
		people = people,
	}
end

-- A short text of everything that matters, so that only changes are sent.
local function stamp(s: { [string]: any }): string
	local t = { tostring(s.queued), s.place, s.waiting, s.free, s.wins, s.level, s.restUntil }
	for _, p in ipairs(s.people) do
		table.insert(t, p.id .. "/" .. p.level)
	end
	return table.concat(t, "|")
end

local function mmss(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

-- What the board and the sign above a court say. Text is set only when it changes.
local function put(label: TextLabel, text: string)
	if label.Text ~= text then
		label.Text = text
	end
end
local function updateSigns(now: number)
	local lines = {}
	for i = 1, #courts do
		local match = matches[i]
		if match then
			local a, b = match.sides[1], match.sides[2]
			local score = string.format("%s  %d : %d  %s", a.player.DisplayName, a.wins, b.wins, b.player.DisplayName)
			table.insert(lines, score)
			-- for the strip of everybody who watches (client WatchStrip)
			local model = match.ground.model
			model:SetAttribute("NameA", a.player.DisplayName)
			model:SetAttribute("NameB", b.player.DisplayName)
			model:SetAttribute("WinsA", a.wins)
			model:SetAttribute("WinsB", b.wins)
			model:SetAttribute("Clock", if match.phase == "fight" then (if now < match.overtimeAt then mmss(match.overtimeAt - now) else "OVERTIME!") elseif match.phase == "over" then "The fight is over" else "Round " .. match.round)
			if not model:HasTag("ArenaFight") then
				model:AddTag("ArenaFight")
			end
			local holder = match.ground.model:FindFirstChild("Score")
			if not holder then
				local part = Instance.new("Part")
				part.Name = "Score"
				part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
				part.Transparency, part.Size = 1, Vector3.one
				part.Position = match.ground.centre + Vector3.new(0, 24, 0)
				local gui = Instance.new("BillboardGui")
				gui.Size = UDim2.fromScale(44, 9)
				gui.MaxDistance = 300
				gui.LightInfluence = 0
				gui.Parent = part
				for n, spec in ipairs({ { "Title", 0.6, Color3.new(1, 1, 1) }, { "Info", 0.4, Color3.fromRGB(255, 215, 110) } }) do
					local l = Instance.new("TextLabel")
					l.Name = spec[1] :: string
					l.BackgroundTransparency = 1
					l.Size = UDim2.fromScale(1, spec[2] :: number)
					l.Position = UDim2.fromScale(0, if n == 1 then 0 else 0.6)
					SignLook.Dress(l, spec[3] :: Color3, 3)
					l.TextScaled = true
					l.Text = ""
					l.Parent = gui
				end
				part.Parent = match.ground.model
				holder = part
			end
			local gui = (holder :: Instance):FindFirstChildOfClass("BillboardGui") :: BillboardGui
			put(gui:FindFirstChild("Title") :: TextLabel, score)
			put(gui:FindFirstChild("Info") :: TextLabel, if match.phase == "fight" then (if now < match.overtimeAt then mmss(match.overtimeAt - now) else "OVERTIME!") elseif match.phase == "over" and match.winner then match.winner.player.DisplayName .. " wins!" elseif match.phase == "over" then "Draw!" else "Round " .. match.round)
		end
	end
	local info = if #lines > 0 then table.concat(lines, "\n") elseif #queue > 0 then string.format("%d waiting for a fight!", #queue) else "Both courts are free"
	for _, sign in ipairs(signs) do
		put(sign.info, info)
	end
end

local lastSecond, lastSweep = 0, 0
-- Ten times a second, from Combat's loop.
function Arena.Step(core: any, now: number, dt: number)
	if #courts == 0 then
		return
	end
	for _, match in pairs(matches) do
		stepMatch(core, match, now, dt)
	end
	stepFound(core, now)
	if now - lastSecond >= A.statusSeconds then
		lastSecond = now
		stepQueue(core, now)
		updateSigns(now)
		local to: { [Player]: boolean } = table.clone(watching)
		for _, player in ipairs(queue) do
			to[player] = true
		end
		for player in pairs(lastStatus) do
			to[player] = true -- (one last time after leaving the line)
		end
		for player in pairs(to) do
			local s = statusOf(core, player)
			local text = stamp(s)
			if lastStatus[player] ~= text then
				lastStatus[player] = text
				Net.Arena:FireClient(player, s)
			end
			if not watching[player] and not s.queued then
				lastStatus[player] = nil
			end
		end
	end
	if now - lastSweep >= 120 then
		lastSweep = now
		for _, list in ipairs({ apart, challenged, paidPair, rests }) do
			for key, untilTime in pairs(list) do
				if untilTime <= now then
					list[key] = nil
				end
			end
		end
	end
end

-- A player leaves the game: the other one wins. Call it while the data of both is still open.
function Arena.Forget(core: any, player: Player)
	Bots.Forget(core, player)
	leaveQueue(player)
	watching[player] = nil
	lastStatus[player] = nil
	local f = found[player]
	if f then
		callOff(f, { [player] = "" })
	end
	local match = inMatch[player]
	if not match then
		return
	end
	local side = if match.sides[1].player == player then match.sides[1] else match.sides[2]
	local foe = if side == match.sides[1] then match.sides[2] else match.sides[1]
	side.gone = true
	inMatch[player] = nil
	if match.phase == "intro" or match.phase == "fight" or match.phase == "between" then
		finish(core, match, if foe.gone then nil else foe, "left")
	end
	anchor(side, false)
	player:SetAttribute("InDuel", nil)
	player:SetAttribute("DuelFoe", nil)
	core.LeaveDuel(player, math.min(side.before, math.max(side.after, C.loseHealth)), false)
end

------------------------------------------------------------------------------------------
-- Building (once, when the server starts)
------------------------------------------------------------------------------------------
local function buildSign(district: Instance, pad: BasePart)
	local s = A.sign
	local at = CFrame.new(pad.Position + s.offset + Vector3.new(0, s.size.Y / 2, 0))
	local board = Instance.new("Part")
	board.Name = "ArenaBoard"
	board.Size = s.size
	board.CFrame = at
	board.Anchored = true
	SignLook.Frame(board, "X")
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Left -- toward the plaza
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = board
	local function line(text: string, y: number, height: number, color: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromScale(0.04, y)
		l.Size = UDim2.fromScale(0.92, height)
		l.TextScaled = true
		l.Text = text
		SignLook.Dress(l, color, 4)
		l.Parent = gui
		return l
	end
	local title = line("ARENA 1v1", 0.05, 0.3, SignLook.GOLD)
	line("Win: Coins and lots of XP!", 0.37, 0.18, Color3.new(1, 1, 1))
	local info = line("Both courts are free", 0.6, 0.32, SignLook.GREEN)
	table.insert(signs, { title = title, info = info })
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ArenaPrompt"
	prompt.ActionText = "Fight 1v1"
	prompt.ObjectText = "Arena"
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("GameplayService", "OpenArena")
	-- the prompt hangs low in front of the board, so it is near the player
	local pole = Instance.new("Part")
	pole.Name = "ArenaPromptSpot"
	pole.Size = Vector3.one
	pole.Transparency = 1
	pole.Anchored, pole.CanCollide, pole.CanQuery, pole.CanTouch = true, false, false, false
	pole.Position = pad.Position + s.offset + Vector3.new(-2, 3, 0)
	prompt.Parent = pole
	board.Parent = district
	pole.Parent = district
end

function Arena.Init(map: Instance?)
	local district = map and map:FindFirstChild("ArenaDistrict")
	local floor = district and district:FindFirstChild("MatchFloor")
	local pad = district and district:FindFirstChild("Queue_Casual")
	local ground = district and district:FindFirstChild("DistrictGround")
	if not district or not floor or not floor:IsA("BasePart") or not pad or not pad:IsA("BasePart") then
		Log.Warn("Arena", "the Arena's floor was not found on the map: no Arena matches")
		return
	end
	floorRect = Zones.RectOf(if ground and ground:IsA("BasePart") then ground else floor)
	for _, offset in ipairs(A.court.offsets) do
		table.insert(courts, { centre = Vector3.new(floor.Position.X, floor.Position.Y + A.court.height, floor.Position.Z + offset) })
	end
	lobby = CFrame.lookAt(pad.Position + Vector3.new(-4, 4, 0), pad.Position + Vector3.new(6, 4, 0))
	buildSign(district, pad)
end

Arena.TellBots = Bots.Tell

-- Studio tests only.
function Arena.Debug(player: Player): { [string]: any }
	local match, f = inMatch[player], found[player]
	local me = if match then (if match.sides[1].player == player then match.sides[1] else match.sides[2]) else nil
	local foe = if match and me then (if me == match.sides[1] then match.sides[2] else match.sides[1]) else nil
	return {
		courts = #courts,
		free = freeCourts(),
		queued = table.find(queue, player) ~= nil,
		waiting = #queue,
		found = f and f.id or nil,
		phase = match and match.phase or nil,
		live = match and match.live or false,
		round = match and match.round or nil,
		mine = me and me.wins or nil,
		theirs = foe and foe.wins or nil,
		half = match and match.ground.half or nil,
		centre = match and match.ground.centre or nil,
		rest = math.max(0, (function()
			local most = 0
			for key, untilTime in pairs(rests) do
				if string.find(key, player.UserId .. ":", 1, true) == 1 then
					most = math.max(most, untilTime - os.clock())
				end
			end
			return most
		end)()),
	}
end
function Arena.SkipForTests(player: Player, seconds: number)
	local match = inMatch[player]
	if match then
		match.overtimeAt -= seconds
		match.closedAt -= seconds
	end
end
function Arena.ResetForTests()
	for _, list in ipairs({ apart, challenged, paidPair, rests }) do
		table.clear(list)
	end
end

return Arena
