--!strict
-- Stage 11: friends on your farm. The owner invites a player in the server as Visitor,
-- Helper or Manager; the invited player accepts or declines; the owner can revoke at any
-- time (takes effect at once: every action reads the role live from the owner's data).
--   Visitor  may stay on the farm while the Ward is up. Cannot act.
--   Helper   + plant (with the owner's seeds) and pull crops (they go to the owner's bag).
--   Manager  + raise the Ward.
-- Nobody but the owner can spend the owner's Coins, sell, buy, expand, hatch, change pets
-- or change roles. Roles are saved in the owner's data (farming.roles, by user id).
local Players = game:GetService("Players")

local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Net = require(Gameplay.Net)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local Log = require(Gameplay.Log)

local FarmRoles = {}

export type Result = { ok: boolean, code: string, message: string }
local function fail(code: string, message: string): Result
	return { ok = false, code = code, message = message }
end

local ROLES = { Visitor = 1, Helper = 2, Manager = 3 }
local NEEDS = { enter = 1, plant = 2, harvest = 2, ward = 3 }
local INVITE_SECONDS = 60
local INVITE_GAP_SECONDS = 15 -- same owner, same player: one invite this often (no pop-up spam)
local MAX_ROLES = 50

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
-- Invite / answer / revoke
------------------------------------------------------------------------------------------
type Invite = { owner: Player, target: Player, role: string, expires: number }
local invites: { [string]: Invite } = {}
local nextInvite = 0
local lastInviteAt: { [Player]: { [Player]: number } } = {} -- owner -> invited player -> os.clock()

local function roleCount(roles: { [string]: string }): number
	local n = 0
	for _ in pairs(roles) do
		n += 1
	end
	return n
end

function FarmRoles.Invite(owner: Player, targetUserId: any, role: any): Result
	if not Net.Allow(owner, "roles") then
		return fail("rate_limited", "Slow down a little.")
	end
	if type(targetUserId) ~= "number" or targetUserId ~= math.floor(targetUserId) or math.abs(targetUserId) > 2 ^ 53 then
		return fail("bad_request", "That invite isn't valid.") -- also rejects NaN and infinity
	end
	if type(role) ~= "string" or not ROLES[role] then
		return fail("bad_request", "That invite isn't valid.")
	end
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target or target == owner then
		return fail("no_player", "That player isn't in this server.")
	end
	local profile = Bridge.GetWritable(owner)
	if not profile then
		return fail("not_ready", "Your data isn't loaded.")
	end
	if not FarmPlots.PlotOf(owner) then
		return fail("no_farm", "You don't have a farm on this server.")
	end
	local current = profile.farming.roles[tostring(target.UserId)]
	if current == role then
		return fail("already", string.format("%s is already a %s on your farm.", target.DisplayName, role))
	end
	if not current and roleCount(profile.farming.roles) >= MAX_ROLES then
		return fail("full", "Your farm already has the most helpers it can have.")
	end
	local now = os.clock()
	local mine = lastInviteAt[owner]
	if not mine then
		mine = {}
		lastInviteAt[owner] = mine
	end
	if mine[target] and now - mine[target] < INVITE_GAP_SECONDS then
		return fail("wait", string.format("You just invited %s. Give them a moment to answer.", target.DisplayName))
	end
	mine[target] = now
	-- forget invites that ran out, and this owner's older invite to the same player
	for oldId, old in pairs(invites) do
		if now > old.expires or (old.owner == owner and old.target == target) then
			invites[oldId] = nil
		end
	end
	nextInvite += 1
	local id = tostring(nextInvite)
	invites[id] = { owner = owner, target = target, role = role, expires = now + INVITE_SECONDS }
	Net.RoleInvite:FireClient(target, { id = id, from = owner.DisplayName, role = role })
	return { ok = true, code = "invited", message = string.format("Invited %s as %s. Waiting for them to accept.", target.DisplayName, role) }
end

function FarmRoles.Answer(target: Player, id: any, accept: any): Result
	if type(id) ~= "string" or #id > 12 then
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
	if os.clock() > inv.expires or not inv.owner.Parent then
		return fail("expired", "That invite has ended.")
	end
	if accept ~= true then
		Net.Tell(inv.owner, target.DisplayName .. " said no thanks.")
		return { ok = true, code = "declined", message = "" }
	end
	local profile = Bridge.GetWritable(inv.owner)
	if not profile then
		return fail("not_ready", "That farm isn't ready. Try again.")
	end
	-- checked again here: several invites can be open at once
	if not profile.farming.roles[tostring(target.UserId)] and roleCount(profile.farming.roles) >= MAX_ROLES then
		return fail("full", "That farm already has the most helpers it can have.")
	end
	profile.farming.roles[tostring(target.UserId)] = inv.role
	Bridge.MarkDirty(inv.owner)
	Net.MarkStateDirty(inv.owner)
	Net.MarkStateDirty(target)
	FarmRoles.RefreshAttributes()
	Log.Info("roles", "%d made %d %s", inv.owner.UserId, target.UserId, inv.role)
	Net.Tell(inv.owner, string.format("%s is now a %s on your farm.", target.DisplayName, inv.role), "success")
	return { ok = true, code = "accepted", message = string.format("You are now a %s on %s's farm.", inv.role, inv.owner.DisplayName) }
end

function FarmRoles.Revoke(owner: Player, targetUserId: any): Result
	if not Net.Allow(owner, "roles") then
		return fail("rate_limited", "Slow down a little.")
	end
	local profile = Bridge.GetWritable(owner)
	if not profile or type(targetUserId) ~= "number" or targetUserId ~= math.floor(targetUserId) or math.abs(targetUserId) > 2 ^ 53 then
		return fail("bad_request", "That player has no role on your farm.") -- also rejects NaN and infinity
	end
	local key = tostring(math.floor(targetUserId))
	if not profile.farming.roles[key] then
		return fail("no_role", "That player has no role on your farm.")
	end
	profile.farming.roles[key] = nil
	Bridge.MarkDirty(owner)
	Net.MarkStateDirty(owner)
	FarmRoles.RefreshAttributes()
	local target = Players:GetPlayerByUserId(targetUserId)
	if target then
		Net.Tell(target, owner.DisplayName .. " removed your role on their farm.")
		Net.MarkStateDirty(target)
	end
	return { ok = true, code = "revoked", message = "Role removed." }
end

------------------------------------------------------------------------------------------
-- Audit: the owner sees what helpers did, grouped so it never floods the screen.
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
				Net.Tell(owner, string.format("%s on your farm: %s.", name, table.concat(parts, ", ")))
			end
		end
	end
	notes = {}
end

------------------------------------------------------------------------------------------

function FarmRoles.Snapshot(owner: Player): { [string]: any }
	local profile = Bridge.Get(owner)
	local list = {}
	if profile then
		for uid, role in pairs(profile.farming.roles) do
			local p = Players:GetPlayerByUserId(tonumber(uid) :: number)
			table.insert(list, { userId = tonumber(uid), name = p and p.DisplayName or ("Player " .. uid), role = role, online = p ~= nil })
		end
	end
	local others = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= owner then
			table.insert(others, { userId = p.UserId, name = p.DisplayName })
		end
	end
	return { roles = list, others = others }
end

function FarmRoles.Forget(player: Player)
	notes[player] = nil
	lastInviteAt[player] = nil
	for _, byTarget in pairs(lastInviteAt) do
		byTarget[player] = nil
	end
	for id, inv in pairs(invites) do
		if inv.owner == player or inv.target == player then
			invites[id] = nil
		end
	end
end

return FarmRoles
