--!strict
-- The Arena (COMBAT_DESIGN 6, D-103; joining by circles and the 2v2: user, 2026-12-24). Three courts lie open
-- on the Arena's floor: two for 1 against 1, one for 2 against 2. Best of three, everybody can watch.
--
--   in    every court has a circle for each player. Stand in a free one: it turns green and shows your
--         name. Step out (or die, leave, carry a crop, get into another fight): it is free again. When all
--         circles of a court are taken, a short countdown starts the match, right there.
--   out   beside your circle again, with the lower of your health before and after. Again? Step in again.
--
-- The fight itself is the raid duel's: Combat treats a Match like a Duel (fields `live` and `phase`; `teams`
-- says who fights beside whom). While a match runs, a smaller DuelGround stands on the court.
-- Nothing is at stake and no rating exists. Your own farm is safe while you fight ("InDuel", Steal.Blocker).
-- The server alone looks who stands where, ten times a second; players send nothing to join.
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
local SignLook = require(game:GetService("ReplicatedStorage").Shared.Gameplay.SignLook)

local Arena = {}

local C = Config.Combat
local D = Config.Duel
local A = Config.Arena

export type Result = { ok: boolean, code: string, message: string }
local function result(ok: boolean, code: string, message: string): Result
	return { ok = ok, code = code, message = message }
end
local DONE = result(true, "ok", "")

-- Somebody in a circle. `player` is nil only for a stand-in of a Studio test.
type Guest = { player: Player?, name: string, model: Model? }
type Circle = {
	at: Vector3, -- on the ground
	team: number, -- 1: the blue side (+z), 2: the red side
	radius: number,
	ring: BasePart,
	inner: BasePart?,
	calm: Color3, -- of the inner disc while it is free
	label: TextLabel,
	who: Guest?,
}
type Court = {
	id: number,
	mode: number, -- players on a side
	label: string,
	part: BasePart,
	centre: Vector3, -- where the fight's floor lies
	shape: any, -- Config.Arena.court or bigCourt
	circles: { Circle },
	startAt: number?, -- all circles are taken: the match starts then
	info: TextLabel,
	board: BillboardGui,
}
type Side = {
	inst: any, -- the Player, or a stand-in's Model
	player: Player?,
	name: string,
	team: number,
	circle: Circle,
	character: Model?,
	before: number, -- health when they came in
	after: number, -- health at the end of the match
	fought: boolean, -- hit somebody of the other side at least once in this match
	from: CFrame, -- where they go back to
	gone: boolean, -- left the game, or let go in the middle of a 2v2
}
export type Match = {
	court: Court,
	sides: { Side },
	teams: { [any]: number }, -- by Player (or stand-in): Combat asks it who fights beside whom
	wins: { number }, -- rounds won by team 1 and team 2
	ground: DuelGrounds.Ground,
	phase: string, -- "intro" | "fight" | "between" | "over" | "leaving" | "home"
	live: boolean, -- hits count (Combat.canHit)
	round: number,
	ties: number,
	rebuild: boolean, -- the walls came in: a fresh ground for the next round
	moveAt: number,
	liveAt: number,
	overtimeAt: number,
	closedAt: number,
	nextAt: number, -- the end of "between", "over", "leaving" and "home"
	standAt: number, -- after the match the beaten ones get up
	winner: number?, -- the team
}

local courts: { Court } = {}
local floorRect: { x1: number, x2: number, z1: number, z2: number }? = nil -- the whole Arena district
local boardInfo: TextLabel? = nil
local lobby = Vector3.new(228, 4, -228) -- inside the gate; courts push people toward it (set in Init)

local matches: { [Court]: Match } = {}
local inMatch: { [Player]: Match } = {}
local inCircle: { [Player]: Circle } = {}
local toldAt: { [Player]: number } = {}
local paidPair: { [string]: number } = {}

local FREE, TAKEN, TAKEN_IN = Color3.fromRGB(255, 255, 255), Color3.fromRGB(64, 222, 92), Color3.fromRGB(150, 244, 150)

local function shared(t: number): number
	return workspace:GetServerTimeNow() + (t - os.clock())
end
local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
local function pairKey(a: any, b: any): string
	return math.min(a.UserId, b.UserId) .. ":" .. math.max(a.UserId, b.UserId)
end
local function rootOf(who: any): BasePart?
	local body: any = if typeof(who) == "Instance" and who:IsA("Player") then who.Character else who
	local root = body and body:FindFirstChild("HumanoidRootPart")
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
local function put(label: TextLabel, text: string) -- set only when it changes
	if label.Text ~= text then
		label.Text = text
	end
end

------------------------------------------------------------------------------------------
-- Who may fight. nil: yes.
------------------------------------------------------------------------------------------
local function notAllowed(player: Player): string?
	if not Bridge.GetWritable(player) then
		return "Your data isn't loaded, so you can't fight right now. Try rejoining."
	elseif levelOf(player) < A.minLevel then
		return string.format("Fights against players open at Level %d. The bots at the gate fight you now!", A.minLevel)
	end
	return nil
end

-- What has to end first.
local function notReady(core: any, player: Player): string?
	if inMatch[player] or player:GetAttribute("InDuel") or Bots.Has(player) then -- (a bot's court closes a second after InDuel ends)
		return "You are in a fight already."
	elseif not alive(player) then
		return "Wait until you are back on your feet."
	elseif Steal.IsCarrying(player) then
		return "Take the stolen crop home first."
	elseif Steal.IsRobbed(player) or Duels.HasOffer(player) then
		return "A thief is at your farm! Go and stop them first."
	end
	return core.DuelBlock(player, nil)
end

------------------------------------------------------------------------------------------
-- The circles
------------------------------------------------------------------------------------------
local function paint(circle: Circle)
	local who = circle.who
	circle.ring.Color = if who then TAKEN else FREE
	if circle.inner then
		circle.inner.Color = if who then TAKEN_IN else circle.calm
	end
	put(circle.label, if who then who.name else "")
	local gui = circle.label.Parent :: BillboardGui
	gui.PlayerToHideFrom = if who then who.player else nil -- (yours would hang in front of your camera)
end

local function leaveCircle(circle: Circle)
	local who = circle.who
	circle.who = nil
	if who and who.player then
		inCircle[who.player] = nil
		who.player:SetAttribute("ArenaCircle", nil)
	end
	paint(circle)
end

local function enterCircle(court: Court, k: number, who: Guest)
	local circle = court.circles[k]
	circle.who = who
	if who.player then
		inCircle[who.player] = circle
		who.player:SetAttribute("ArenaCircle", court.id .. ":" .. k)
	end
	paint(circle)
end

local function missing(court: Court): number
	local n = 0
	for _, circle in ipairs(court.circles) do
		if not circle.who then
			n += 1
		end
	end
	return n
end

local function inside(circle: Circle, p: Vector3, more: number): boolean
	return math.abs(p.Y - circle.at.Y) < 9 and flat(p - circle.at).Magnitude <= circle.radius + more
end

local start: (core: any, court: Court) -> ()

local function stepCourt(core: any, court: Court, now: number)
	for _, circle in ipairs(court.circles) do
		local who = circle.who
		local player = who and who.player
		if player then
			local root = rootOf(player)
			if not root or not inside(circle, root.Position, A.circleStay) or notAllowed(player) or notReady(core, player) then
				leaveCircle(circle)
			end
		end
	end
	for k, circle in ipairs(court.circles) do
		if not circle.who then
			local best: Player?, bestAway = nil, math.huge
			for _, player in ipairs(Players:GetPlayers()) do
				local root = rootOf(player)
				if root and not inCircle[player] and inside(circle, root.Position, 0) then
					local away = flat(root.Position - circle.at).Magnitude
					if away < bestAway then
						best, bestAway = player, away
					end
				end
			end
			if best then
				local why = notAllowed(best) or notReady(core, best)
				if not why then
					enterCircle(court, k, { player = best, name = best.DisplayName })
				elseif (toldAt[best] or 0) <= now then
					toldAt[best] = now + 6
					Net.Tell(best, why)
				end
			end
		end
	end
	local need = missing(court)
	if need > 0 then
		court.startAt = nil
	elseif not court.startAt then
		court.startAt = now + A.circleSeconds
	end
	local at = court.startAt
	court.part:SetAttribute("Missing", need)
	court.part:SetAttribute("StartsAt", if at then math.floor(shared(at) * 10 + 0.5) / 10 else nil)
	if at and now >= at then
		court.startAt = nil
		court.part:SetAttribute("StartsAt", nil)
		start(core, court)
	end
end

------------------------------------------------------------------------------------------
-- The match
------------------------------------------------------------------------------------------
local function players(match: Match): { Side } -- everybody who is still in it
	local out = {}
	for _, side in ipairs(match.sides) do
		if side.player and not side.gone and side.player.Parent then
			table.insert(out, side)
		end
	end
	return out
end

local function namesOf(match: Match, team: number): string
	local list = {}
	for _, side in ipairs(match.sides) do
		if side.team == team then
			table.insert(list, side.name)
		end
	end
	return table.concat(list, " & ")
end

local function tell(match: Match, make: (me: Side) -> { [string]: any })
	for _, side in ipairs(players(match)) do
		Net.Duel:FireClient(side.player :: Player, make(side))
	end
end

local function anchor(side: Side, on: boolean)
	local player = side.player
	local root = if player then rootOf(player) else nil
	if player and root and player.Character == side.character then
		root.Anchored = on
	end
end

local function groundFor(match: Match): DuelGrounds.Ground
	local court, list = match.court, {}
	for _, side in ipairs(players(match)) do
		table.insert(list, side.player :: Player)
	end
	local s = court.shape
	return DuelGrounds.Build(0, 0, list, {
		name = "ArenaCourt_" .. court.id,
		centre = court.centre,
		size = s.size,
		thick = s.thick,
		wallHeight = s.wallHeight,
		startStuds = s.startStuds,
		floor = court.part.Color,
		big = court.mode > 1,
	})
end

local function placeOf(match: Match, side: Side): CFrame
	return DuelGrounds.Start(match.ground, if side.team == 1 then 1 else -1, side.circle.at.X - match.court.centre.X)
end

local function inCourt(court: Court, p: Vector3): boolean
	local c = court.centre
	local half = court.shape.size / 2 + court.shape.thick
	return math.abs(p.X - c.X) < half and math.abs(p.Z - c.Z) < half and p.Y > c.Y - 10 and p.Y < c.Y + D.guardHeight
end

-- Beside a court, on the side of the gate.
local function besideCourt(court: Court): Vector3
	local c = court.centre
	local to = flat(lobby - c)
	local far = court.shape.size / 2 + court.shape.thick + 4.5
	return c + to * (far / math.max(1, math.abs(to.X), math.abs(to.Z))) + Vector3.new(0, 3, 0)
end

local function besideCircle(court: Court, circle: Circle): CFrame
	local out = if circle.team == 1 then 1 else -1
	local at = circle.at + Vector3.new(0, 3.2, out * (circle.radius + 4))
	return CFrame.lookAt(at, Vector3.new(at.X, at.Y, court.centre.Z))
end

-- One side of the "versus" card: the player with class and pet, or in a 2v2 both with their pets.
local function teamCard(core: any, match: Match, team: number): { [string]: any }
	local lines, first = {}, nil :: any
	for _, side in ipairs(match.sides) do
		if side.team == team then
			local f = core.Fighters()[side.inst]
			local pet = f and f.pet and C.pets[f.pet]
			first = first or { userId = if side.player then side.player.UserId else 0, name = side.name, class = f and f.class or "Balanced", pet = pet and pet.name or nil, rarity = pet and pet.rarity or nil }
			table.insert(lines, if pet then side.name .. " · " .. pet.name else side.name)
		end
	end
	if match.court.mode > 1 then
		return { name = namesOf(match, team), lines = table.concat(lines, "\n") }
	end
	return first
end

-- The next round: dark for a moment, everybody on their marks, 3, 2, 1, go.
local function startRound(core: any, match: Match)
	local now = os.clock()
	match.round += 1
	match.phase = "intro"
	match.live = false
	match.moveAt = now + D.fadeSeconds
	match.liveAt = match.moveAt + D.settleSeconds + (if match.round == 1 then A.firstCountdown else D.countdownSeconds)
	match.overtimeAt = match.liveAt + D.fightSeconds
	match.closedAt = match.overtimeAt + D.closeSeconds
	for _, side in ipairs(match.sides) do
		if match.round > 1 and not side.gone then
			core.DuelRound(side.inst)
		end
		anchor(side, true)
	end
	local cards = { teamCard(core, match, 1), teamCard(core, match, 2) }
	tell(match, function(me)
		return {
			kind = "start",
			arena = true,
			team = match.court.mode > 1,
			round = match.round,
			mine = match.wins[me.team],
			theirs = match.wins[3 - me.team],
			me = cards[me.team],
			foe = cards[3 - me.team],
			at = placeOf(match, me),
			ground = match.ground.name,
			moveAt = shared(match.moveAt),
			liveAt = shared(match.liveAt),
			overtimeAt = shared(match.overtimeAt),
			closedAt = shared(match.closedAt),
		}
	end)
end

function start(core: any, court: Court)
	local match: Match = {
		court = court, sides = {}, teams = {}, wins = { 0, 0 }, ground = nil :: any, phase = "intro", live = false,
		round = 0, ties = 0, rebuild = false, moveAt = 0, liveAt = 0, overtimeAt = 0, closedAt = 0, nextAt = math.huge, standAt = math.huge, winner = nil,
	}
	for _, circle in ipairs(court.circles) do
		local who = circle.who :: Guest
		leaveCircle(circle)
		local side: Side = {
			inst = who.player or who.model, player = who.player, name = who.name, team = circle.team, circle = circle,
			character = if who.player then who.player.Character else who.model, before = C.maxHealth, after = C.maxHealth,
			fought = false, from = besideCircle(court, circle), gone = false,
		}
		table.insert(match.sides, side)
		if side.inst then
			match.teams[side.inst] = side.team
		else
			side.gone = true -- a name only (tests of the circles)
		end
	end
	match.ground = groundFor(match)
	matches[court] = match
	court.board.Enabled = false
	for i, side in ipairs(match.sides) do
		local player = side.player
		if player then
			inMatch[player] = match
			player:SetAttribute("InDuel", true)
			if court.mode > 1 then
				player:SetAttribute("DuelTeam", court.id * 10 + side.team) -- the team bars, and no aiming at your partner
			else
				local foe = match.sides[3 - i].player
				player:SetAttribute("DuelFoe", if foe then foe.UserId else nil)
			end
			Steal.BreakHold(player)
			side.before = core.EnterDuel(player, match)
			local at = placeOf(match, side).Position
			task.spawn(function()
				pcall(function()
					player:RequestStreamAroundAsync(at, 2)
				end)
			end)
		elseif side.inst then
			Bots.StandIn(core, match, side.inst, placeOf(match, side));
			(side.inst :: Instance):SetAttribute("DuelTeam", court.id * 10 + side.team)
		end
	end
	startRound(core, match)
	Log.Info("Arena", "%s against %s on court %d", namesOf(match, 1), namesOf(match, 2), court.id)
	local first = players(match)[1]
	if first then
		Analytics.Event(first.player :: Player, "ArenaStarted", 1, "Mode - " .. court.mode .. "v" .. court.mode)
	end
end

-- Small prizes, for a real match only: never for the same people against each other again and again,
-- never for somebody who did not fight, and a limited number a day.
local function prizes(match: Match): { [Side]: { coins: number, xp: number } }
	local out: { [Side]: { coins: number, xp: number } } = {}
	local now = os.clock()
	local teams: { { Side } } = { {}, {} }
	local anyFought = { false, false }
	for _, side in ipairs(match.sides) do
		out[side] = { coins = 0, xp = 0 }
		table.insert(teams[side.team], side)
		anyFought[side.team] = anyFought[side.team] or side.fought
	end
	-- pay = false: this one gets nothing (left, did not fight, a stand-in), but still counts as the opponent
	local function id(side: Side, pay: boolean): any
		return if side.player and pay then side.player else { UserId = if side.player then side.player.UserId else -side.team * 10 }
	end
	local counts = anyFought[1] or anyFought[2]
	for _, a in ipairs(teams[1]) do
		for _, b in ipairs(teams[2]) do
			if (paidPair[pairKey(id(a, true), id(b, true))] or 0) > now then
				counts = false
			end
		end
	end
	if not counts then
		return out
	end
	for _, a in ipairs(teams[1]) do
		for _, b in ipairs(teams[2]) do
			paidPair[pairKey(id(a, true), id(b, true))] = now + A.prizes.pairSeconds
		end
	end
	local winner = match.winner
	if winner and anyFought[1] and anyFought[2] then -- D-123: Egg Luck and XP, one of each side at a time
		for i, w in ipairs(teams[winner]) do
			local l = teams[3 - winner][i]
			local got = FightLuck.Result(id(w, w.fought and not w.gone), id(l, l.fought and not l.gone), l.gone, match.wins[winner], match.wins[3 - winner])
			for _, side in ipairs({ w, l }) do
				out[side].xp = if side.player then got[side.player] or 0 else 0
			end
		end
	end
	for _, side in ipairs(match.sides) do
		local player = side.player
		local profile = if side.gone or not player then nil else Bridge.GetWritable(player)
		if player and side.fought and profile then
			local mine = profile.social.arena
			local today = Social.Today()
			if mine.day ~= today then
				mine.day, mine.paid = today, 0
			end
			if winner == side.team then
				mine.wins += 1
			end
			if mine.paid < A.prizes.perDay then
				mine.paid += 1
				local prize = if winner == side.team then A.prizes.win else A.prizes.lose
				local before = profile.economy.coins
				profile.economy.coins = math.min(before + prize.coins, Config.MaxCoins)
				out[side].coins = profile.economy.coins - before
			end
			Bridge.MarkDirty(player)
			Net.MarkStateDirty(player)
		end
	end
	return out
end

-- Out of the fight for good: gone, or in another body (reset).
local function absent(side: Side): boolean
	local player = side.player
	if side.gone then
		return true
	end
	return player ~= nil and (player.Character ~= side.character or not alive(player))
end
local function allAbsent(match: Match, team: number): boolean
	for _, side in ipairs(match.sides) do
		if side.team == team and not absent(side) then
			return false
		end
	end
	return true
end

-- The match is decided (nil: a draw). No yields.
local function finish(core: any, match: Match, winner: number?, why: string)
	local now = os.clock()
	match.phase = "over"
	match.live = false
	match.winner = winner
	match.nextAt = now + A.resultSeconds
	match.standAt = now + 2.5
	local fighters = core.Fighters()
	for _, side in ipairs(match.sides) do
		anchor(side, false) -- (it can end during the countdown)
		if not side.gone then
			local f = fighters[side.inst]
			side.after = if f and f.lostUntil <= 0 then f.health else 0
		end
	end
	local got = prizes(match)
	tell(match, function(me)
		local profile = Bridge.Get(me.player :: Player)
		return {
			kind = "result",
			arena = true,
			team = match.court.mode > 1,
			won = if winner then winner == me.team else nil,
			why = why, -- "rounds" | "left" | "draw"
			mine = match.wins[me.team],
			theirs = match.wins[3 - me.team],
			foe = namesOf(match, 3 - me.team),
			coins = got[me].coins,
			xp = got[me].xp,
			wins = profile and profile.social.arena.wins or 0,
			rematch = false, -- (the circles are the rematch)
			backAt = shared(match.nextAt),
		}
	end)
	Log.Info("Arena", "%s against %s: %d to %d (%s)", namesOf(match, 1), namesOf(match, 2), match.wins[1], match.wins[2], why)
	local who = players(match)[1]
	if who then
		Analytics.Event(who.player :: Player, "ArenaEnded", 1, "Why - " .. why, "Rounds - " .. match.round)
	end
end

local function endRound(core: any, match: Match, winner: number?)
	if winner then
		match.wins[winner] += 1
	else
		match.ties += 1
	end
	if winner and match.wins[winner] >= A.roundsToWin then
		finish(core, match, winner, "rounds")
		return
	elseif match.ties >= A.maxTies then
		local ahead = if match.wins[1] > match.wins[2] then 1 elseif match.wins[2] > match.wins[1] then 2 else nil
		finish(core, match, ahead, if ahead then "rounds" else "draw")
		return
	end
	match.phase = "between"
	match.live = false
	match.rebuild = match.rebuild or match.ground.half < match.ground.size / 2
	match.nextAt = os.clock() + A.betweenSeconds
	tell(match, function(me)
		return { kind = "round", team = match.court.mode > 1, won = if winner then winner == me.team else nil, mine = match.wins[me.team], theirs = match.wins[3 - me.team], foe = namesOf(match, 3 - me.team) }
	end)
end

local function clearMarks(player: Player)
	player:SetAttribute("InDuel", nil)
	player:SetAttribute("DuelFoe", nil)
	player:SetAttribute("DuelTeam", nil)
end

-- Somebody of a 2v2 is out for good (a new body): the partner goes on alone.
local function letGo(core: any, match: Match, side: Side)
	local player = side.player :: Player
	side.gone = true
	match.teams[player] = nil
	inMatch[player] = nil
	clearMarks(player)
	core.LeaveDuel(player, math.min(side.before, C.loseHealth), false)
	Net.Duel:FireClient(player, { kind = "end" })
end

local function goHome(core: any, match: Match)
	match.phase = "home"
	match.nextAt = os.clock() + D.homeSeconds
	for _, side in ipairs(players(match)) do
		local player = side.player :: Player
		side.character = player.Character -- (a reset gave them a new body)
		anchor(side, true)
		clearMarks(player)
		core.LeaveDuel(player, math.min(side.before, math.max(side.after, C.loseHealth)), true, side.from)
		Net.Duel:FireClient(player, { kind = "end" })
		local root = rootOf(player)
		side.from = if root then root.CFrame else side.from
	end
end

local function close(core: any, match: Match)
	matches[match.court] = nil
	match.court.board.Enabled = true
	for _, side in ipairs(match.sides) do
		local player = side.player
		if player and not side.gone then
			inMatch[player] = nil
			anchor(side, false)
		elseif not player and side.inst then
			local f = core.Fighters()[side.inst]
			if f then
				core.Remove(f)
			end
			side.inst:Destroy()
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

-- Nobody else stands on a court while others fight there.
local function clearCourt(match: Match)
	for _, player in ipairs(Players:GetPlayers()) do
		if inMatch[player] ~= match then
			local root, character = rootOf(player), player.Character
			if root and character and inCourt(match.court, root.Position) then
				character:PivotTo(CFrame.new(besideCourt(match.court) + Vector3.new(math.random(-3, 3), 0, math.random(-3, 3))) * root.CFrame.Rotation)
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end
	end
end

local function stepMatch(core: any, match: Match, now: number, dt: number)
	clearCourt(match)
	if match.phase == "home" then
		for _, side in ipairs(players(match)) do
			local player = side.player :: Player
			local root = rootOf(player)
			if root and player.Character == side.character and (root.Position - side.from.Position).Magnitude > 3 then
				(root.Parent :: Model):PivotTo(side.from)
			end
		end
		if now >= match.nextAt then
			close(core, match)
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
					core.DuelRound(side.inst) -- on your feet while you read; match.live is off
				end
			end
		end
		if now >= match.nextAt or #players(match) == 0 then
			leaving(match)
		end
		return
	end
	local out1, out2 = allAbsent(match, 1), allAbsent(match, 2)
	if out1 or out2 then
		finish(core, match, if out1 and out2 then nil elseif out1 then 2 else 1, "left")
		return
	end
	for _, side in ipairs(players(match)) do
		if absent(side) then
			letGo(core, match, side)
		end
	end
	if match.phase == "between" then
		if now >= match.nextAt then
			startRound(core, match)
		end
		return
	elseif match.phase == "intro" then
		if now >= match.moveAt then
			if match.rebuild then
				-- (everybody is held still, so nobody falls)
				match.rebuild = false
				match.ground.model:Destroy()
				match.ground = groundFor(match)
			end
			for _, side in ipairs(match.sides) do
				local root = if side.gone then nil else rootOf(side.inst)
				local place = placeOf(match, side)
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
				if side.player and not side.gone then
					core.Refresh(side.player)
				end
			end
		end
		return
	end
	if now >= match.overtimeAt and match.ground.half > D.smallSize / 2 then
		DuelGrounds.Close(match.ground, (now - match.overtimeAt) / D.closeSeconds)
	end
	local fighters = core.Fighters()
	local standing = { false, false }
	for _, side in ipairs(match.sides) do
		if side.gone then
			continue
		end
		local f = fighters[side.inst]
		for _, other in ipairs(match.sides) do
			local foe = if other.team ~= side.team and not other.gone then fighters[other.inst] else nil
			if f and foe and f.struck[foe] then
				side.fought = true
			end
		end
		if now >= match.closedAt then
			core.Drain(side.inst, D.drainPerSecond * dt)
		end
		if f and f.lostUntil <= 0 then
			standing[side.team] = true
		end
		local root = rootOf(side.inst)
		local back = root and DuelGrounds.Outside(match.ground, root.Position)
		if root and back and side.character then
			side.character:PivotTo(CFrame.new(back) * root.CFrame.Rotation)
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end
	if not standing[1] or not standing[2] then
		endRound(core, match, if standing[1] then 1 elseif standing[2] then 2 else nil)
	end
end

------------------------------------------------------------------------------------------
-- The buttons (bots, their ranks, the card of the Arena)
------------------------------------------------------------------------------------------
-- "Take me there": beside a free circle of this court, or beside the court while others fight on it.
local function bring(core: any, player: Player, id: any): Result
	local court = if Net.IsInt(id, 1, #courts) then courts[id] else nil
	if not court then
		return result(false, "bad_request", "")
	elseif not atArena(player) then
		return result(false, "far", "Go to the Arena first.")
	end
	local why = notReady(core, player) or core.TravelBlock(player)
	local character = player.Character
	if why or not character then
		return result(false, "busy", why or "")
	end
	if matches[court] then -- another court of the same kind may be free
		for _, other in ipairs(courts) do
			if other.mode == court.mode and not matches[other] then
				court = other
				break
			end
		end
	end
	local to = CFrame.new(besideCourt(court))
	if not matches[court] then
		for _, circle in ipairs(court.circles) do
			if not circle.who then
				to = besideCircle(court, circle)
				break
			end
		end
	end
	character:PivotTo(to)
	return DONE
end

local ACTIONS = { bot = true, upgrade = true, open = true, go = true, rematch = true, exit = true }
-- Only a button name and one number (a bot or a court) come from the client.
function Arena.Act(core: any, player: Player, what: string, id: any): Result
	if not ACTIONS[what] then
		return result(false, "bad_request", "")
	end
	if not Net.Allow(player, "arena") then
		return result(false, "rate_limited", "")
	end
	if what == "open" then
		Bots.Tell(player) -- (a new day: the eggs can be won again)
		return DONE
	elseif what == "upgrade" then -- D-128
		if #courts > 0 and not atArena(player) then
			return result(false, "far", "Go to the Arena first.")
		end
		return Bots.Upgrade(player, id)
	elseif what == "bot" then -- D-127: at any Level
		if #courts > 0 and not atArena(player) then
			return result(false, "far", "Go to the Arena first.")
		elseif Bots.Has(player) then
			return result(false, "busy", "")
		end
		return Bots.Fight(core, player, id, notReady(core, player))
	elseif what == "go" then
		return bring(core, player, id)
	end
	return Bots.Act(core, player, what) -- rematch, exit: the result card of a bot
end

------------------------------------------------------------------------------------------
-- The words over the courts, for everybody there
------------------------------------------------------------------------------------------
local function mmss(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

local function words(size: UDim2, at: Vector3, parent: Instance, name: string, share: number, second: Color3): (BillboardGui, TextLabel, TextLabel)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency, part.Size, part.Position = 1, Vector3.one, at
	local gui = Instance.new("BillboardGui")
	gui.Size, gui.MaxDistance, gui.LightInfluence = size, 150, 0 -- (from the bots' row they would hang behind the bots' names)
	gui.Parent = part
	local made = {}
	for n, spec in ipairs({ { "Title", share, Color3.new(1, 1, 1) }, { "Info", 1 - share, second } }) do
		local l = Instance.new("TextLabel")
		l.Name = spec[1] :: string
		l.Size = UDim2.fromScale(1, spec[2] :: number)
		l.Position = UDim2.fromScale(0, if n == 1 then 0 else share)
		SignLook.Dress(l, spec[3] :: Color3, 3)
		l.TextScaled = true
		l.Text = ""
		l.Parent = gui
		table.insert(made, l)
	end
	part.Parent = parent
	return gui, made[1], made[2]
end

local function updateSigns(now: number)
	local lines = {}
	for _, court in ipairs(courts) do
		local match = matches[court]
		if match then
			local a, b = namesOf(match, 1), namesOf(match, 2)
			local score = string.format("%s  %d : %d  %s", a, match.wins[1], match.wins[2], b)
			local ended = match.phase == "over" or match.phase == "leaving" or match.phase == "home"
			local clock = if match.phase == "fight" then (if now < match.overtimeAt then mmss(match.overtimeAt - now) else "OVERTIME!") else "Round " .. match.round
			-- for the strip of everybody who watches (client WatchStrip)
			local model = match.ground.model
			model:SetAttribute("NameA", a)
			model:SetAttribute("NameB", b)
			model:SetAttribute("WinsA", match.wins[1])
			model:SetAttribute("WinsB", match.wins[2])
			model:SetAttribute("Clock", if ended then "The fight is over" else clock)
			if not model:HasTag("ArenaFight") then
				model:AddTag("ArenaFight")
			end
			if not model:FindFirstChild("Score") then
				words(UDim2.fromScale(44, 9), match.ground.centre + Vector3.new(0, 24, 0), model, "Score", 0.6, SignLook.GOLD)
			end
			local gui = (model:FindFirstChild("Score") :: Instance):FindFirstChildOfClass("BillboardGui") :: BillboardGui
			put(gui:FindFirstChild("Title") :: TextLabel, score)
			put(gui:FindFirstChild("Info") :: TextLabel, if not ended then clock elseif match.winner then namesOf(match, match.winner) .. (if court.mode > 1 then " win!" else " wins!") else "Draw!")
			table.insert(lines, court.label .. ":  fight!")
		else
			local need, at = missing(court), court.startAt
			put(court.info, if at then "Starts in " .. math.max(1, math.ceil(at - now)) elseif need == #court.circles then "Step into a circle!" elseif need == 1 then "1 more player" else need .. " more players")
			court.info.TextColor3 = if need < #court.circles then SignLook.GREEN else SignLook.GOLD
			table.insert(lines, court.label .. (if need < #court.circles then ":  " .. need .. " more" else ":  free"))
		end
	end
	if boardInfo then
		put(boardInfo, table.concat(lines, "\n"))
	end
end

local lastWords, lastSweep = 0, 0
-- Ten times a second, from Combat's loop.
function Arena.Step(core: any, now: number, dt: number)
	if #courts == 0 then
		return
	end
	for _, match in pairs(matches) do
		stepMatch(core, match, now, dt)
	end
	for _, court in ipairs(courts) do
		if not matches[court] then
			stepCourt(core, court, now)
		end
	end
	if now - lastWords >= A.statusSeconds then
		lastWords = now
		updateSigns(now)
	end
	if now - lastSweep >= 120 then
		lastSweep = now
		for key, untilTime in pairs(paidPair) do
			if untilTime <= now then
				paidPair[key] = nil
			end
		end
	end
end

-- A player leaves the game. Call it while the data of everybody is still open.
function Arena.Forget(core: any, player: Player)
	Bots.Forget(core, player)
	toldAt[player] = nil
	local circle = inCircle[player]
	if circle then
		leaveCircle(circle)
	end
	local match = inMatch[player]
	if not match then
		return
	end
	for _, side in ipairs(match.sides) do
		if side.player == player then
			anchor(side, false)
			side.gone = true
			match.teams[player] = nil
			inMatch[player] = nil
			if match.phase == "intro" or match.phase == "fight" or match.phase == "between" then
				local out1, out2 = allAbsent(match, 1), allAbsent(match, 2)
				if out1 or out2 then
					finish(core, match, if out1 and out2 then nil elseif out1 then 2 else 1, "left")
				end
			end
			clearMarks(player)
			core.LeaveDuel(player, math.min(side.before, math.max(side.after, C.loseHealth)), false)
			return
		end
	end
end

------------------------------------------------------------------------------------------
-- Building (once, when the server starts)
------------------------------------------------------------------------------------------
local function buildSign(district: Instance, pad: BasePart)
	local board = Instance.new("Part")
	board.Name = "ArenaBoard"
	board.Size = Vector3.new(14, 9, 1)
	board.CFrame = pad.CFrame * CFrame.new(0, 5.6, 0)
	board.Anchored = true
	SignLook.Frame(board, "Z")
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front -- toward the plaza
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = board
	local function line(text: string, y: number, height: number, color: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.Position = UDim2.fromScale(0.04, y)
		l.Size = UDim2.fromScale(0.92, height)
		l.TextScaled = true
		l.Text = text
		SignLook.Dress(l, color, 4)
		l.Parent = gui
		return l
	end
	line("FIGHT PLAYERS", 0.05, 0.22, SignLook.GOLD)
	line("Go in and stand in a circle", 0.29, 0.15, Color3.new(1, 1, 1))
	boardInfo = line("", 0.48, 0.47, SignLook.GREEN)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ArenaPrompt"
	prompt.ActionText = "How it works"
	prompt.ObjectText = "Arena"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("GameplayService", "OpenArena")
	-- the prompt hangs low in front of the board, so it is near the player
	local spot = Instance.new("Part")
	spot.Name = "ArenaPromptSpot"
	spot.Size = Vector3.one
	spot.Transparency = 1
	spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch = true, false, false, false
	spot.CFrame = pad.CFrame * CFrame.new(0, 3, -4)
	prompt.Parent = spot
	board.Parent = district
	spot.Parent = district
end

local function readCourt(part: BasePart, id: number): Court
	local two = part:GetAttribute("Mode") == 2
	local shape = if two then A.bigCourt else A.court
	local top = part.Position.Y + part.Size.Y / 2
	local label = tostring(part:GetAttribute("Label") or ("COURT " .. id))
	local board, title, info = words(UDim2.fromScale(22, 6), Vector3.new(part.Position.X, top + 17, part.Position.Z), part, "Words", 0.5, SignLook.GOLD)
	put(title, label)
	local court: Court = {
		id = id, mode = if two then 2 else 1, label = label, part = part,
		centre = Vector3.new(part.Position.X, top + shape.height, part.Position.Z), shape = shape, circles = {}, startAt = nil, info = info, board = board,
	}
	for k = 1, court.mode * 2 do
		local ring = part:FindFirstChild("Circle_" .. k) :: BasePart
		local inner = ring:FindFirstChild("Inner") :: BasePart?
		local at = Vector3.new(ring.Position.X, top, ring.Position.Z)
		local _, name = words(UDim2.fromScale(9, 1.7), at + Vector3.new(0, 8.4, 0), ring, "Name", 1, SignLook.GREEN)
		name.TextColor3 = SignLook.GREEN
		table.insert(court.circles, {
			at = at, team = if ring:GetAttribute("Team") == 2 then 2 else 1, radius = ring.Size.Y / 2, ring = ring,
			inner = inner, calm = if inner then inner.Color else FREE, label = name, who = nil,
		})
	end
	return court
end

function Arena.Init(map: Instance?)
	local district = map and map:FindFirstChild("ArenaDistrict")
	local pad = district and district:FindFirstChild("Queue_Casual")
	local ground = district and district:FindFirstChild("DistrictGround")
	if not district or not pad or not pad:IsA("BasePart") or not ground or not ground:IsA("BasePart") then
		Log.Warn("Arena", "the Arena was not found on the map: no Arena matches")
		return
	end
	floorRect = Zones.RectOf(ground)
	lobby = Vector3.new(ground.Position.X, 4, ground.Position.Z)
	for id = 1, 8 do
		local part = district:FindFirstChild("Court_" .. id)
		if part and part:IsA("BasePart") then
			table.insert(courts, readCourt(part, #courts + 1))
		end
	end
	buildSign(district, pad)
	updateSigns(os.clock())
end

Arena.TellBots = Bots.Tell

------------------------------------------------------------------------------------------
-- Studio tests only
------------------------------------------------------------------------------------------
function Arena.Debug(player: Player): { [string]: any }
	local match = inMatch[player]
	local me: Side? = nil
	for _, side in ipairs(if match then match.sides else {}) do
		if side.player == player then
			me = side
		end
	end
	local list, free = {}, 0
	for i, court in ipairs(courts) do
		local names, spots = {}, {}
		for k, c in ipairs(court.circles) do
			names[k] = if c.who then c.who.name else ""
			spots[k] = c.at
		end
		free += if matches[court] then 0 else 1
		list[i] = { centre = court.centre, mode = court.mode, names = names, circles = spots, starts = court.startAt ~= nil, busy = matches[court] ~= nil, info = court.info.Text, half = court.shape.size / 2 }
	end
	return {
		courts = list,
		free = free,
		circle = player:GetAttribute("ArenaCircle"),
		phase = match and match.phase or nil,
		live = match and match.live or false,
		round = match and match.round or nil,
		court = match and match.court.id or nil,
		team = me and me.team or nil,
		mine = match and me and match.wins[me.team] or nil,
		theirs = match and me and match.wins[3 - me.team] or nil,
		half = match and match.ground.half or nil,
		centre = match and match.ground.centre or nil,
	}
end
function Arena.SkipForTests(player: Player, seconds: number)
	local match = inMatch[player]
	if match then
		match.overtimeAt -= seconds
		match.closedAt -= seconds
	end
end
-- A pretend player in a circle. body: with a real body that can be hit. name nil: out again.
function Arena.StandInForTests(courtId: number, k: number, name: string?, body: boolean?): boolean
	local court = courts[courtId]
	local circle = court and court.circles[k]
	if not circle or matches[court] then
		return false
	end
	if not name then
		local who = circle.who
		if who and who.model then
			who.model:Destroy()
		end
		leaveCircle(circle)
		return true
	elseif circle.who then
		return false
	end
	enterCircle(court, k, { player = nil, name = name, model = if body then Bots.BodyForTests() else nil })
	return true
end
function Arena.ResetForTests()
	table.clear(paidPair)
	table.clear(toldAt)
end

return Arena
