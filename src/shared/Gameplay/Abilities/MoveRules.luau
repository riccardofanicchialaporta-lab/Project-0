--!strict
-- Stage 12 movement rules: double jump, dodge (ground burst or air dash), slide and dash-jump.
-- The player's device and the server both run THESE rules. The device starts a move at once
-- (so it feels instant); the server runs the same check to decide if the move counted.
-- A fair device is never refused; a changed one is refused and put back (server Movement.luau).
-- Numbers: Config.Movement. Design: COMBAT_DESIGN.md sections 4 and 7.
local Config = require(script.Parent.Parent.Config)

local Rules = {}

export type State = {
	last: { [string]: number }, -- when each move was last used
	airJumps: number, -- double jumps since the last landing
	airDodges: number, -- air dashes since the last landing
	chainUntil: number, -- a dash-jump may start until this time (after a ground dodge or a slide)
}

export type Context = {
	grounded: boolean,
	carrying: boolean, -- carrying a stolen crop: no dodge, slide or dash-jump (D-034, Stage 9D)
	downed: boolean?, -- knocked down (Stage 13): no dodge, slide or dash-jump; Q / B is Breakout
	speed: number, -- flat speed right now
	walkSpeed: number,
	slack: number?, -- server only: seconds forgiven for network delay
	lenient: boolean?, -- server only: it sees positions late, so "in the air" is not insisted on
}

Rules.Kinds = { "DoubleJump", "Dodge", "Slide", "DashJump" }

function Rules.New(): State
	return { last = {}, airJumps = 0, airDodges = 0, chainUntil = -math.huge }
end

-- Seconds until `kind` may be used again (0 or less: ready).
function Rules.Wait(s: State, kind: string, now: number): number
	local M = Config.Movement
	local seconds = if kind == "Dodge"
		then M.dodge.cooldown
		elseif kind == "Slide" then M.slide.cooldown
		elseif kind == "DoubleJump" then M.doubleJump.minGap
		else 0
	return (s.last[kind] or -math.huge) + seconds - now
end

-- May `kind` start now? Returns ok, or false with a reason
-- ("cooldown" | "used" | "ground" | "air" | "slow" | "window" | "carrying" | "downed") and
-- seconds to wait.
function Rules.Check(s: State, kind: string, now: number, ctx: Context): (boolean, string?, number?)
	local M = Config.Movement
	local slack = ctx.slack or 0
	if kind == "DoubleJump" then
		if ctx.grounded and not ctx.lenient then
			return false, "ground"
		end
		if s.airJumps >= M.doubleJump.perAir then
			return false, "used"
		end
	elseif ctx.downed then
		return false, "downed"
	elseif ctx.carrying then
		return false, "carrying"
	elseif kind == "Dodge" then
		if not ctx.grounded and s.airDodges >= M.dodge.perAir then
			return false, "used"
		end
	elseif kind == "Slide" then
		if not ctx.grounded then
			return false, "air"
		end
		local need = ctx.walkSpeed * M.slide.minSpeedRatio * (if ctx.lenient then 0.5 else 1)
		if ctx.speed < need then
			return false, "slow"
		end
	elseif kind == "DashJump" then
		if not ctx.grounded then
			return false, "air"
		end
		if now > s.chainUntil + slack then
			return false, "window"
		end
	else
		return false, "unknown"
	end
	local wait = Rules.Wait(s, kind, now) - slack
	if wait > 0 then
		return false, "cooldown", wait
	end
	return true
end

-- Record that `kind` started. Call only after Check passed.
function Rules.Commit(s: State, kind: string, now: number, ctx: Context)
	local M = Config.Movement
	s.last[kind] = now
	if kind == "DoubleJump" then
		s.airJumps += 1
	elseif kind == "Dodge" then
		if ctx.grounded then
			s.chainUntil = now + M.dodge.seconds + M.dashJump.chainGrace
		else
			s.airDodges += 1
		end
	elseif kind == "Slide" then
		s.chainUntil = now + M.slide.seconds + M.dashJump.chainGrace
	elseif kind == "DashJump" then
		s.chainUntil = -math.huge -- one dash-jump per dodge or slide
	end
end

-- Touching the ground gives the air moves back.
function Rules.Landed(s: State)
	s.airJumps = 0
	s.airDodges = 0
end

-- How far a move carries the player (studs) and for how long (seconds).
function Rules.Reach(kind: string): (number, number)
	local M = Config.Movement
	if kind == "Dodge" then
		return M.dodge.speed * M.dodge.seconds, M.dodge.seconds
	elseif kind == "Slide" then
		return (M.slide.startSpeed + M.slide.endSpeed) / 2 * M.slide.seconds, M.slide.seconds
	elseif kind == "DashJump" then
		return M.dashJump.speed * M.dashJump.seconds, M.dashJump.seconds
	end
	return 0, 0
end

return Rules
