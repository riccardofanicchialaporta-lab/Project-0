--!strict
-- The combat timer (user, 2026-12-24; D-140). A hit between two players puts both in combat for 15 seconds, and
-- every new hit starts the 15 seconds again. A miss does nothing. Until it is over nobody of the two may
-- teleport or leave the place they fight in:
--   "wilds" | "yard"   they stay inside it
--   ""                 anywhere else (a chase for a crop): the hub and the Arena stay closed for them
-- A thief with a crop, and the owner who runs after it, may leave the Wilds for home; the hub stays closed.
-- It ends early when the player is knocked out, gets a new body, or a 1v1 or match begins (Combat calls Clear).
--
-- The player attributes CombatUntil (server time) and CombatHold tell the player's own screen. That screen puts
-- smooth walls at the border (client Combat/PvpZone), so nobody notices this check: it only puts back who got past them.
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Zones = require(script.Parent.Zones)

local M = {}
local T = Config.Combat.timer

type State = { untilTime: number, hold: string, lastFine: Vector3? }
local states: { [Player]: State } = {}

local function set(player: Player, name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

local function start(player: Player, root: BasePart?, now: number)
	local s = states[player]
	if not s then
		local zone = if root then Zones.Of(root.Position) else ""
		s = { untilTime = 0, hold = if zone == "safe" then "" else zone, lastFine = nil }
		states[player] = s
	end
	s.untilTime = now + T.seconds
	set(player, "CombatUntil", workspace:GetServerTimeNow() + T.seconds)
	set(player, "CombatHold", if s.hold == "" then "open" else s.hold)
end

-- An attack of one player reached another one (Combat.engage).
function M.Hit(a: Player, aRoot: BasePart?, b: Player, bRoot: BasePart?, now: number)
	start(a, aRoot, now)
	start(b, bRoot, now)
end

function M.Clear(player: Player)
	if states[player] then
		states[player] = nil
		set(player, "CombatUntil", nil)
		set(player, "CombatHold", nil)
	end
end

-- Seconds left, 0 when free.
function M.Left(player: Player, now: number): number
	local s = states[player]
	return if s then math.max(0, s.untilTime - now) else 0
end

function M.Hold(player: Player): string?
	local s = states[player]
	return s and s.hold
end

-- Ten times a second for everybody with a body. running: a thief with a crop, or the owner behind him.
function M.Step(player: Player, root: BasePart?, now: number, running: boolean)
	local s = states[player]
	if not s then
		return
	elseif now >= s.untilTime then
		M.Clear(player)
		return
	elseif not root then
		return
	end
	local p = root.Position
	local zone = Zones.Of(p)
	if zone ~= s.hold and zone ~= "safe" and (running or s.hold == "") then
		s.hold = zone -- home with the crop, or from the fields into the Wilds
		set(player, "CombatHold", if zone == "" then "open" else zone)
	end
	if Zones.Holds(s.hold, p, T.marginStuds) then
		if Zones.Holds(s.hold, p, 0) then
			s.lastFine = p
		end
		return
	end
	local back = Zones.Nearest(s.hold, p, 1.6)
	local fine = s.lastFine
	if fine and (back - p).Magnitude > 14 then
		back = Vector3.new(fine.X, math.max(fine.Y, p.Y), fine.Z) -- never across the hub to its other side
	end
	local body = root.Parent
	if body and body:IsA("Model") then
		body:PivotTo(CFrame.new(back) * root.CFrame.Rotation)
		root.AssemblyLinearVelocity = Vector3.new(0, math.min(0, root.AssemblyLinearVelocity.Y), 0)
	end
end

return M
