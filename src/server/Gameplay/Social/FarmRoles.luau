--!strict
-- Stage 11 + Stage 23 (SUCCESS_PLAN B7, A7, D-112): friends on your farm.
-- The owner invites a player in the server as Visitor, Helper or Manager; the invited player
-- accepts, says no, or blocks invites from that farm. Every action reads the role live from the
-- owner's data, so a change takes effect at once.
--   Visitor  may stay on the farm while the Ward is up. Cannot act.
--   Helper   + plant (with the owner's seeds) and pull crops (they go to the owner's bag).
--   Manager  + raise the Ward, invite and remove Helpers and Visitors, send players away.
-- Nobody but the owner can spend the owner's Coins, sell, buy, expand, hatch, merge, change pets
-- or choose Managers. Owner plus at most 4 Helpers and Managers (Config.FarmRoles).
-- Roles are saved in the owner's data (farming.roles, by user id). A farm only exists while
-- its owner is in the server: when the owner leaves, every helper loses access at once.
-- No separate shared farm and no outside raid defenders (D-084).
local Players = game:GetService("Players")

local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Net = require(Gameplay.Net)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local Log = require(Gameplay.Log)

local FarmRoles = {}

export type Result = { ok: boolean, code: string, message: string }
local function fail(code: string, message: string): Result
	return { ok = false, code = code, message = message }
end

local R = Config.FarmRoles
local ROLES = { Visitor = 1, Helper = 2, Manager = 3 }
local NEEDS = { enter = 1, plant = 2, harvest = 2, ward = 3 }
local HELPER: { [string]: boolean } = { Helper = true, Manager = true }
local ROLE_TEXT = {
	Visitor = "You may stay there when its Ward is up.",
	Helper = "Plant and pull crops for them. The crops go to their bag.",
	Manager = "Plant, pull crops, raise the Ward and invite Helpers for them.",
}

-- Set by Steal (it requires this module, so this one cannot require it): is `p` carrying a
-- crop stolen from `owner` right now?
FarmRoles.CarryingFrom = nil :: ((Player, Player) -> boolean)?

local function validId(v: any): boolean
	-- a whole number in range; NaN (v ~= v) and infinity fail
	return type(v) == "number" and v == v and math.abs(v) <= 2 ^ 53 and v == math.floor(v)
end

function FarmRoles.RoleOf(owner: Player, actor: Player): string?
	if owner == actor then
		return "Owner"
	end
	local profile = Bridge.Get(owner)
	return profile and profile.farming.roles[tostring(actor.UserId)] or nil
end

-- Can `actor` do `action` ("enter" | "plant" | "harvest" | "ward") on `owner`'s farm?
function FarmRoles.Can(owner: Player?, actor: Player, action: string): boolean
	if not owner then
		return false
	end
	if owner == actor then
		return true
	end
	local role = FarmRoles.RoleOf(owner, actor)
	local need = NEEDS[action]
	return role ~= nil and need ~= nil and (ROLES[role] or 0) >= need
end

-- Tells each player's client which farms they may help on: "3:Helper,5:Visitor".
function FarmRoles.RefreshAttributes()
	local players = Players:GetPlayers()
	for _, p in ipairs(players) do
		local parts = {}
		for _, owner in ipairs(players) do
			if owner ~= p then
				local role = FarmRoles.RoleOf(owner, p)
				local plot = FarmPlots.PlotOf(owner)
				if role and plot then
					table.insert(parts, plot .. ":" .. role)
				end
			end
		end
		local text = table.concat(parts, ",")
		if p:GetAttribute("FarmRoles") ~= text then
			p:SetAttribute("FarmRoles", text)
		end
	end
end

------------------------------------------------------------------------------------------
-- The owner's "What happened" list (short, newest first). Names only, never private data.
------------------------------------------------------------------------------------------
type Line = { at: number, text: string }
local logs: { [Player]: { Line } } = {}

function FarmRoles.Activity(owner: Player, text: string)
	local list = logs[owner]
	if not list then
		list = {}
		logs[owner] = list
	end
	table.insert(list, 1, { at = os.time(), text = text })
	while #list > R.logSize do
		table.remove(list)
	end
	Net.MarkStateDirty(owner)
end

-- Everyone who sees this farm's helper list gets a fresh screen: the owner, every role holder.
local function changed(owner: Player)
	Net.MarkStateDirty(owner)
	local profile = Bridge.Get(owner)
	if profile then
		for uid in pairs(profile.farming.roles) do
			local id = tonumber(uid)
			local p = id and Players:GetPlayerByUserId(id)
			if p then
				Net.MarkStateDirty(p)
			end
		end
	end
	FarmRoles.RefreshAttributes()
end

local function nameOf(userId: number): string
	local p = Players:GetPlayerByUserId(userId)
	return p and p.DisplayName or "A player"
end

local function counts(roles: { [string]: string }): (number, number)
	local helpers, visitors = 0, 0
	for _, role in pairs(roles) do
		if HELPER[role] then
			helpers += 1
		else
			visitors += 1
		end
	end
	return helpers, visitors
end

-- Is there room for this player as `role`? Moving inside the same group needs no room.
local function roomFor(roles: { [string]: string }, key: string, role: string): boolean
	local current = roles[key]
	local helpers, visitors = counts(roles)
	if HELPER[role] then
		return (current ~= nil and HELPER[current] == true) or helpers < R.maxHelpers
	end
	return (current ~= nil and not HELPER[current]) or visitors < R.maxVisitors
end

local function fullMessage(role: string): string
	if HELPER[role] then
		return string.format("This farm has %d helpers already. Remove one first.", R.maxHelpers)
	end
	return string.format("This farm has %d Visitors already. Remove one first.", R.maxVisitors)
end

-- Whose farm does `actor` act on: their own (no owner id, or their own id), or a farm they
-- manage. Returns the owner and "Owner" or "Manager", or a refusal.
local function farmFor(actor: Player, ownerUserId: any, needPlot: boolean): (Player?, string, Result?)
	if ownerUserId == nil or ownerUserId == actor.UserId then
		if needPlot and not FarmPlots.PlotOf(actor) then
			return nil, "", fail("no_farm", "You don't have a farm on this server.")
		end
		return actor, "Owner", nil
	end
	if not validId(ownerUserId) then
		return nil, "", fail("bad_request", "That isn't valid.")
	end
	local owner = Players:GetPlayerByUserId(ownerUserId)
	if not owner or not FarmPlots.PlotOf(owner) then
		return nil, "", fail("no_farm", "That farm is closed. Its owner isn't here.")
	end
	if FarmRoles.RoleOf(owner, actor) ~= "Manager" then
		return nil, "", fail("not_manager", "Only the owner or a Manager can do that.")
	end
	return owner, "Manager", nil
end

------------------------------------------------------------------------------------------
-- Invite / answer / remove / leave / send away
------------------------------------------------------------------------------------------
type Invite = { owner: Player, by: Player, target: Player, role: string, expires: number }
local invites: { [string]: Invite } = {}
local nextInvite = 0
local lastInviteAt: { [Player]: { [Player]: number } } = {} -- owner -> invited player -> os.clock()
local declinedAt: { [Player]: { [number]: number } } = {} -- invited player -> owner user id -> os.clock()
local blocked: { [Player]: { [number]: boolean } } = {} -- invited player -> blocked user ids (this visit)
local kicked: { [Player]: { [number]: number } } = {} -- owner -> user id -> sent away until (os.clock())
local present: { [Player]: { [Player]: boolean } } = {} -- owner -> role holders on the farm now

local function dropInvite(id: string, inv: Invite, tellTarget: boolean)
	invites[id] = nil
	if tellTarget and inv.target.Parent then
		Net.RoleInvite:FireClient(inv.target, { id = id, gone = true }) -- the card closes
	end
end

function FarmRoles.Invite(actor: Player, targetUserId: any, role: any, ownerUserId: any): Result
	if not Net.Allow(actor, "roles") then
		return fail("rate_limited", "Slow down a little.")
	end
	if not validId(targetUserId) or type(role) ~= "string" or not ROLES[role] then
		return fail("bad_request", "That invite isn't valid.")
	end
	local owner, as, refusal = farmFor(actor, ownerUserId, true)
	if not owner then
		return refusal :: Result
	end
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target or target == owner or target == actor then
		return fail("no_player", "That player isn't in this server.")
	end
	local profile = Bridge.GetWritable(owner)
	if not profile then
		return fail("not_ready", "That farm's data isn't loaded.")
	end
	local key = tostring(target.UserId)
	local current = profile.farming.roles[key]
	if as == "Manager" and (role == "Manager" or current == "Manager") then
		return fail("owner_only", "Only the farm's owner can choose Managers.")
	end
	if current == role then
		return fail("already", string.format("%s is already a %s on this farm.", target.DisplayName, role))
	end
	if not roomFor(profile.farming.roles, key, role) then
		return fail("full", fullMessage(role))
	end
	local theirs = Bridge.Get(target)
	if theirs and theirs.settings.farmInvites == false then -- Stage 24A: "Farm invites" is off in Settings
		return fail("blocked", target.DisplayName .. " isn't taking farm invites right now.")
	end
	local theirBlocks = blocked[target]
	if theirBlocks and (theirBlocks[owner.UserId] or theirBlocks[actor.UserId]) then
		return fail("blocked", target.DisplayName .. " isn't taking invites from this farm.")
	end
	local now = os.clock()
	local saidNo = declinedAt[target] and declinedAt[target][owner.UserId]
	if saidNo and now - saidNo < R.declineWaitSeconds then
		return fail("wait", string.format("%s said no thanks. You can ask again in %d s.", target.DisplayName, math.ceil(R.declineWaitSeconds - (now - saidNo))))
	end
	local mine = lastInviteAt[owner]
	if not mine then
		mine = {}
		lastInviteAt[owner] = mine
	end
	if mine[target] and now - mine[target] < R.inviteGapSeconds then
		return fail("wait", string.format("You just invited %s. Give them a moment to answer.", target.DisplayName))
	end
	local open = 0
	for _, inv in pairs(invites) do
		if inv.owner == owner and inv.target ~= target and now <= inv.expires then
			open += 1
		end
	end
	if open >= R.maxOpenInvites then
		return fail("busy", "Wait for an answer to your other invites first.")
	end
	mine[target] = now
	-- this farm's older invite to the same player is replaced by the new one
	for oldId, old in pairs(invites) do
		if old.owner == owner and old.target == target then
			dropInvite(oldId, old, true)
		end
	end
	nextInvite += 1
	local id = tostring(nextInvite)
	invites[id] = { owner = owner, by = actor, target = target, role = role, expires = now + R.inviteSeconds }
	Net.RoleInvite:FireClient(target, {
		id = id,
		from = owner.DisplayName,
		by = as == "Manager" and actor.DisplayName or nil,
		role = role,
		seconds = R.inviteSeconds,
	})
	Log.Info("roles", "invite %s: farm %d asks %d to be %s (by %d)", id, owner.UserId, target.UserId, role, actor.UserId)
	if as == "Manager" then
		FarmRoles.Activity(owner, string.format("%s invited %s as %s.", actor.DisplayName, target.DisplayName, role))
	end
	return { ok = true, code = "invited", message = string.format("Invited %s as %s. Waiting for them to say yes.", target.DisplayName, role) }
end

-- `accept`: true, false ("No thanks") or "block" (no thanks, and no more invites from that farm
-- during this visit).
function FarmRoles.Answer(target: Player, id: any, accept: any): Result
	if type(id) ~= "string" or #id > 12 or (accept ~= true and accept ~= false and accept ~= "block") then
		return fail("bad_request", "That invite isn't valid.")
	end
	if not Net.Allow(target, "roleAnswer") then
		return fail("rate_limited", "Slow down a little.")
	end
	local inv = invites[id]
	if not inv or inv.target ~= target then
		-- not this player's invite: leave it alone, so nobody can cancel invites by guessing ids
		return fail("expired", "That invite has ended.")
	end
	invites[id] = nil
	local owner = inv.owner
	if os.clock() > inv.expires or not owner.Parent or not FarmPlots.PlotOf(owner) then
		return fail("expired", "That invite has ended.")
	end
	local function tellAsker(text: string, kind: string?)
		Net.Tell(owner, text, kind)
		if inv.by ~= owner and inv.by.Parent then
			Net.Tell(inv.by, text, kind)
		end
	end
	if accept ~= true then
		local mine = declinedAt[target] or {}
		declinedAt[target] = mine
		mine[owner.UserId] = os.clock()
		-- the asker hears the same words either way: a block is never shown to them
		tellAsker(target.DisplayName .. " said no thanks.")
		if accept == "block" then
			local list = blocked[target] or {}
			blocked[target] = list
			list[owner.UserId] = true
			list[inv.by.UserId] = true
			-- and every other open invite from that farm goes away
			for otherId, other in pairs(invites) do
				if other.target == target and other.owner == owner then
					invites[otherId] = nil
				end
			end
			Log.Info("roles", "%d blocked invites from farm %d", target.UserId, owner.UserId)
			return { ok = true, code = "blocked", message = string.format("No more invites from %s's farm this visit.", owner.DisplayName) }
		end
		Log.Info("roles", "%d said no to farm %d", target.UserId, owner.UserId)
		return { ok = true, code = "declined", message = "" }
	end
	-- a Manager's invite ends when that Manager loses the role
	if inv.by ~= owner and FarmRoles.RoleOf(owner, inv.by) ~= "Manager" then
		return fail("expired", "That invite has ended.")
	end
	local carrying = FarmRoles.CarryingFrom
	if carrying and carrying(target, owner) then
		return fail("carrying", "You are carrying a crop from this farm. You can't join it now.")
	end
	local profile = Bridge.GetWritable(owner)
	if not profile then
		return fail("not_ready", "That farm isn't ready. Try again.")
	end
	local key = tostring(target.UserId)
	if inv.by ~= owner and profile.farming.roles[key] == "Manager" then
		return fail("expired", "That invite has ended.") -- a Manager's invite never changes a Manager
	end
	-- checked again here: several invites can be open at once
	if not roomFor(profile.farming.roles, key, inv.role) then
		return fail("full", fullMessage(inv.role))
	end
	profile.farming.roles[key] = inv.role
	if kicked[owner] then
		kicked[owner][target.UserId] = nil -- invited back: no longer sent away
	end
	Bridge.MarkDirty(owner)
	Net.MarkStateDirty(target)
	changed(owner)
	Log.Info("roles", "%d is now %s on farm %d", target.UserId, inv.role, owner.UserId)
	FarmRoles.Activity(owner, string.format("%s joined as %s.", target.DisplayName, inv.role))
	tellAsker(string.format("%s is now a %s on your farm.", target.DisplayName, inv.role), "success")
	return {
		ok = true,
		code = "accepted",
		message = string.format("You are now a %s on %s's farm. %s", inv.role, owner.DisplayName, ROLE_TEXT[inv.role] or ""),
	}
end

-- The owner, or a Manager (Helpers and Visitors only), removes a role.
function FarmRoles.Revoke(actor: Player, targetUserId: any, ownerUserId: any): Result
	if not Net.Allow(actor, "roles") then
		return fail("rate_limited", "Slow down a little.")
	end
	if not validId(targetUserId) then
		return fail("bad_request", "That player has no role on this farm.")
	end
	local owner, as, refusal = farmFor(actor, ownerUserId, false)
	if not owner then
		return refusal :: Result
	end
	local profile = Bridge.GetWritable(owner)
	if not profile then
		return fail("not_ready", "That farm's data isn't loaded.")
	end
	local key = tostring(targetUserId)
	local current = profile.farming.roles[key]
	if not current then
		return fail("no_role", "That player has no role on this farm.")
	end
	if as == "Manager" and current == "Manager" then
		return fail("owner_only", "Only the farm's owner can remove a Manager.")
	end
	profile.farming.roles[key] = nil
	Bridge.MarkDirty(owner)
	local target = Players:GetPlayerByUserId(targetUserId)
	if target then
		if present[owner] then
			present[owner][target] = nil
		end
		Net.Tell(target, string.format("You no longer help on %s's farm.", owner.DisplayName))
		Net.MarkStateDirty(target)
	end
	changed(owner)
	Log.Info("roles", "%d removed %d (%s) from farm %d", actor.UserId, targetUserId, current, owner.UserId)
	FarmRoles.Activity(owner, string.format("%s removed %s.", as == "Owner" and "You" or actor.DisplayName, nameOf(targetUserId)))
	return { ok = true, code = "revoked", message = "Role removed." }
end

-- A helper gives up their own role on a farm.
function FarmRoles.Quit(actor: Player, ownerUserId: any): Result
	if not Net.Allow(actor, "roles") then
		return fail("rate_limited", "Slow down a little.")
	end
	if not validId(ownerUserId) then
		return fail("bad_request", "That isn't valid.")
	end
	local owner = Players:GetPlayerByUserId(ownerUserId)
	local profile = owner and owner ~= actor and Bridge.GetWritable(owner) or nil
	local key = tostring(actor.UserId)
	if not owner or not profile or not profile.farming.roles[key] then
		return fail("no_role", "You have no role on that farm.")
	end
	local role = profile.farming.roles[key]
	profile.farming.roles[key] = nil
	Bridge.MarkDirty(owner)
	if present[owner] then
		present[owner][actor] = nil
	end
	Net.MarkStateDirty(actor)
	changed(owner)
	Log.Info("roles", "%d left their %s role on farm %d", actor.UserId, role, owner.UserId)
	FarmRoles.Activity(owner, actor.DisplayName .. " stopped helping.")
	Net.Tell(owner, actor.DisplayName .. " stopped helping on your farm.")
	return { ok = true, code = "quit", message = string.format("You left %s's farm crew.", owner.DisplayName) }
end

-- The owner, or a Manager, sends a player away: their role (if any) ends and they cannot
-- visit the farm for a while. Only visits (A7): fair stealing when the Ward is down still works.
function FarmRoles.Kick(actor: Player, targetUserId: any, ownerUserId: any): Result
	if not Net.Allow(actor, "roles") then
		return fail("rate_limited", "Slow down a little.")
	end
	if not validId(targetUserId) then
		return fail("bad_request", "That isn't valid.")
	end
	local owner, as, refusal = farmFor(actor, ownerUserId, true)
	if not owner then
		return refusal :: Result
	end
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target or target == owner or target == actor then
		return fail("no_player", "That player isn't in this server.")
	end
	local profile = Bridge.GetWritable(owner)
	if not profile then
		return fail("not_ready", "That farm's data isn't loaded.")
	end
	local key = tostring(target.UserId)
	local current = profile.farming.roles[key]
	if as == "Manager" and current == "Manager" then
		return fail("owner_only", "Only the farm's owner can send a Manager away.")
	end
	if current then
		profile.farming.roles[key] = nil
		Bridge.MarkDirty(owner)
	end
	local list = kicked[owner] or {}
	kicked[owner] = list
	list[target.UserId] = os.clock() + R.kickSeconds
	for id, inv in pairs(invites) do
		if inv.owner == owner and inv.target == target then
			dropInvite(id, inv, true)
		end
	end
	if present[owner] then
		present[owner][target] = nil
	end
	Net.Tell(target, string.format("%s's farm sent you away. You can visit again in %d minutes.", owner.DisplayName, math.ceil(R.kickSeconds / 60)))
	Net.MarkStateDirty(target)
	changed(owner)
	Log.Info("roles", "%d sent %d away from farm %d", actor.UserId, target.UserId, owner.UserId)
	FarmRoles.Activity(owner, string.format("%s sent %s away.", as == "Owner" and "You" or actor.DisplayName, target.DisplayName))
	return {
		ok = true,
		code = "kicked",
		message = string.format("%s was sent away for %d minutes. Stealing stays fair: raise your Ward to keep everyone out.", target.DisplayName, math.ceil(R.kickSeconds / 60)),
	}
end

-- Lets a player who was sent away visit again.
function FarmRoles.LetBack(actor: Player, targetUserId: any, ownerUserId: any): Result
	if not Net.Allow(actor, "roles") then
		return fail("rate_limited", "Slow down a little.")
	end
	if not validId(targetUserId) then
		return fail("bad_request", "That isn't valid.")
	end
	local owner, _, refusal = farmFor(actor, ownerUserId, false)
	if not owner then
		return refusal :: Result
	end
	local list = kicked[owner]
	if not list or not list[targetUserId] then
		return fail("not_kicked", "That player wasn't sent away.")
	end
	list[targetUserId] = nil
	changed(owner)
	Log.Info("roles", "%d let %d back on farm %d", actor.UserId, targetUserId, owner.UserId)
	return { ok = true, code = "let_back", message = nameOf(targetUserId) .. " may visit again." }
end

-- Seconds `p` is still sent away from `owner`'s farm (0 when not).
function FarmRoles.KickedFor(owner: Player, p: Player): number
	local list = kicked[owner]
	local untilTime = list and list[p.UserId]
	return untilTime and math.max(0, untilTime - os.clock()) or 0
end

function FarmRoles.HasKicks(owner: Player): boolean
	local list = kicked[owner]
	return list ~= nil and next(list) ~= nil
end

------------------------------------------------------------------------------------------
-- Planted / pulled notes: grouped so they never flood the screen.
------------------------------------------------------------------------------------------
local notes: { [Player]: { [string]: { [string]: number } } } = {}

function FarmRoles.Note(owner: Player, actor: Player, what: string)
	if owner == actor then
		return
	end
	local byActor = notes[owner] or {}
	notes[owner] = byActor
	local counts = byActor[actor.DisplayName] or {}
	byActor[actor.DisplayName] = counts
	counts[what] = (counts[what] or 0) + 1
end

function FarmRoles.FlushNotes()
	for owner, byActor in pairs(notes) do
		if owner.Parent then
			for name, counts in pairs(byActor) do
				local parts = {}
				for what, n in pairs(counts) do
					table.insert(parts, string.format("%s %d", what, n))
				end
				table.sort(parts)
				local text = table.concat(parts, ", ")
				Net.Tell(owner, string.format("%s on your farm: %s.", name, text))
				FarmRoles.Activity(owner, string.format("%s %s.", name, text))
			end
		end
	end
	notes = {}
end

------------------------------------------------------------------------------------------
-- Once a second: invites that ran out, sent-away times that ended, and who with a role came
-- to or left the farm (with a small margin, so standing on the edge does not flood the list).
------------------------------------------------------------------------------------------
local function farmCentre(plotId: number): Vector3?
	local lot = FarmPlots.GetLot(plotId)
	local starter = lot and lot:FindFirstChild("Starter_60x60", true) :: BasePart?
	return starter and starter.Position or nil
end

function FarmRoles.Tick()
	local now = os.clock()
	for id, inv in pairs(invites) do
		if now > inv.expires then
			dropInvite(id, inv, true)
			if inv.owner.Parent then
				Net.Tell(inv.owner, inv.target.DisplayName .. " didn't answer your invite.")
			end
			if inv.by ~= inv.owner and inv.by.Parent then
				Net.Tell(inv.by, inv.target.DisplayName .. " didn't answer the invite.")
			end
			Log.Info("roles", "invite %s ran out", id)
		end
	end
	for owner, list in pairs(kicked) do
		for uid, untilTime in pairs(list) do
			if untilTime <= now then
				list[uid] = nil
				Net.MarkStateDirty(owner)
			end
		end
		if next(list) == nil then
			kicked[owner] = nil
		end
	end
	for target, list in pairs(declinedAt) do
		for uid, t in pairs(list) do
			if now - t >= R.declineWaitSeconds then
				list[uid] = nil
			end
		end
		if next(list) == nil then
			declinedAt[target] = nil
		end
	end
	local radius = Config.Steal.homeRadius
	for _, owner in ipairs(Players:GetPlayers()) do
		local profile = Bridge.Get(owner)
		local plotId = FarmPlots.PlotOf(owner)
		local centre = plotId and farmCentre(plotId)
		if profile and centre and next(profile.farming.roles) ~= nil then
			local seen = present[owner] or {}
			present[owner] = seen
			for uid in pairs(profile.farming.roles) do
				local id = tonumber(uid)
				local p = id and Players:GetPlayerByUserId(id)
				local character = p and p.Character
				local r = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if p and r then
					local d = ((r.Position - centre) * Vector3.new(1, 0, 1)).Magnitude
					if d < radius and not seen[p] then
						seen[p] = true
						FarmRoles.Activity(owner, p.DisplayName .. " came to your farm.")
					elseif d > radius + 10 and seen[p] then
						seen[p] = nil
						FarmRoles.Activity(owner, p.DisplayName .. " left your farm.")
					end
				end
			end
		end
	end
end

------------------------------------------------------------------------------------------

local function rolesList(owner: Player): ({ any }, number, number)
	local profile = Bridge.Get(owner)
	local list = {}
	local helpers, visitors = 0, 0
	if profile then
		helpers, visitors = counts(profile.farming.roles)
		for uid, role in pairs(profile.farming.roles) do
			local id = tonumber(uid) :: number
			local p = Players:GetPlayerByUserId(id)
			table.insert(list, { userId = id, name = p and p.DisplayName or ("Player " .. uid), role = role, online = p ~= nil })
		end
	end
	return list, helpers, visitors
end

function FarmRoles.Snapshot(owner: Player): { [string]: any }
	local list, helpers, visitors = rolesList(owner)
	local others = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= owner then
			table.insert(others, { userId = p.UserId, name = p.DisplayName })
		end
	end
	local away = {}
	for uid, untilTime in pairs(kicked[owner] or {}) do
		table.insert(away, { userId = uid, name = nameOf(uid), seconds = math.max(0, math.ceil(untilTime - os.clock())) })
	end
	local lines = {}
	for _, line in ipairs(logs[owner] or {}) do
		table.insert(lines, { at = line.at, text = line.text })
	end
	-- farms this player has a role on (with the helper list where they are a Manager)
	local helping = {}
	for _, o in ipairs(Players:GetPlayers()) do
		if o ~= owner and FarmPlots.PlotOf(o) then
			local role = FarmRoles.RoleOf(o, owner)
			if role then
				local entry: { [string]: any } = { ownerId = o.UserId, name = o.DisplayName, role = role }
				if role == "Manager" then
					local theirs, h = rolesList(o)
					entry.roles = theirs
					entry.helpers = h
				end
				table.insert(helping, entry)
			end
		end
	end
	return {
		roles = list,
		others = others,
		away = away,
		log = lines,
		helpers = helpers,
		visitors = visitors,
		maxHelpers = R.maxHelpers,
		maxVisitors = R.maxVisitors,
		helping = helping,
	}
end

function FarmRoles.Forget(player: Player)
	-- as an owner: every helper is told the farm closed (they lost access at the release)
	local profile = Bridge.Get(player)
	if profile then
		for uid in pairs(profile.farming.roles) do
			local id = tonumber(uid)
			local p = id and Players:GetPlayerByUserId(id)
			if p and p ~= player then
				Net.Tell(p, player.DisplayName .. " left the game. Their farm is closed until they come back.")
				Net.MarkStateDirty(p)
			end
		end
		Log.Info("roles", "farm %d closed: owner left", player.UserId)
	end
	-- as a helper: owners see it in their list
	for _, owner in ipairs(Players:GetPlayers()) do
		if owner ~= player and FarmPlots.PlotOf(owner) and FarmRoles.RoleOf(owner, player) then
			FarmRoles.Activity(owner, player.DisplayName .. " left the game.")
		end
	end
	for _, seen in pairs(present) do
		seen[player] = nil
	end
	notes[player] = nil
	logs[player] = nil
	present[player] = nil
	kicked[player] = nil
	blocked[player] = nil
	declinedAt[player] = nil
	lastInviteAt[player] = nil
	for _, byTarget in pairs(lastInviteAt) do
		byTarget[player] = nil
	end
	for id, inv in pairs(invites) do
		if inv.owner == player or inv.by == player or inv.target == player then
			dropInvite(id, inv, inv.target ~= player)
		end
	end
end

------------------------------------------------------------------------------------------
-- Studio tests only (called through the test hook)
------------------------------------------------------------------------------------------
function FarmRoles.TestOpenInvite(target: Player): string?
	local best: string? = nil
	for id, inv in pairs(invites) do
		if inv.target == target and (not best or tonumber(id) :: number > tonumber(best) :: number) then
			best = id
		end
	end
	return best
end

-- Moves every waiting time forward by `seconds` (invites, gaps, "no thanks", sent away).
function FarmRoles.TestPassTime(seconds: number)
	for _, inv in pairs(invites) do
		inv.expires -= seconds
	end
	for _, byTarget in pairs(lastInviteAt) do
		for p, t in pairs(byTarget) do
			byTarget[p] = t - seconds
		end
	end
	for _, list in pairs(declinedAt) do
		for uid, t in pairs(list) do
			list[uid] = t - seconds
		end
	end
	for _, list in pairs(kicked) do
		for uid, t in pairs(list) do
			list[uid] = t - seconds
		end
	end
end

return FarmRoles
