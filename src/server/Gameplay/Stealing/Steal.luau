--!strict
-- Stage 9D (SUCCESS_PLAN A6, A7): simple stealing, the Ward and protection.
-- A thief holds Steal on another online player's ripe crop (both Level 5+), carries it home
-- slowly, and keeps it on reaching their own farm. One hit (the first Strike of the combat
-- system, COMBAT_DESIGN) makes them drop it, and it goes straight back to the owner's farm.
-- The crop moves in single server steps with no yields: it is always in exactly one place
-- (the owner's tile, a carrier, or a bag), so leaving, lag or spam cannot copy or lose it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Clock = require(Gameplay.Data.Clock)
local Net = require(Gameplay.Net)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local Crops = require(Gameplay.Farming.Crops)
local Economy = require(Gameplay.Economy.Economy)
local Social = require(Gameplay.Social.Social)
local FarmRoles = require(Gameplay.Social.FarmRoles)
local WorkerEffects = require(Gameplay.Pets.WorkerEffects)
local Log = require(Gameplay.Log)

local Steal = {}
local S = Config.Steal

export type Result = { ok: boolean, code: string, message: string }
local function fail(code: string, message: string): Result
	return { ok = false, code = code, message = message }
end

type Carry = {
	owner: Player,
	plotId: number,
	tileIndex: number,
	crop: string,
	size: string,
	mutation: string,
	quantity: number,
	plantedAt: number,
	readyAt: number,
	part: BasePart?,
	speed: number,
}
local carrying: { [Player]: Carry } = {}
local holdStart: { [Player]: { plotId: number, tile: number, t: number } } = {}
local plots: { [number]: { wardUntil: number, wardReadyAt: number, protectedUntil: number, steals: number } } = {}
local pairCooldown: { [string]: number } = {} -- "thief:owner" -> time the thief may steal there again
local knockdowns: { [string]: number } = {} -- "attacker:target" -> time credit is given again
local lastAlert: { [Player]: number } = {}

local function plotState(plotId: number)
	local p = plots[plotId]
	if not p then
		p = { wardUntil = 0, wardReadyAt = 0, protectedUntil = 0, steals = 0 }
		plots[plotId] = p
	end
	return p
end

local function levelOf(player: Player): number
	local profile = Bridge.Get(player)
	return profile and profile.progression.level or 0
end

local function root(player: Player): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function farmCenter(plotId: number): Vector3?
	local lot = FarmPlots.GetLot(plotId)
	local starter = lot and lot:FindFirstChild("Starter_60x60", true) :: BasePart?
	return starter and starter.Position or nil
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function Steal.IsCarrying(player: Player): boolean
	return carrying[player] ~= nil
end

function Steal.IsWarded(plotId: number): boolean
	return plotState(plotId).wardUntil > os.clock()
end

function Steal.IsProtected(plotId: number): boolean
	return plotState(plotId).protectedUntil > os.clock()
end

-- Seconds of hold the steal needs (Level 15 size power: Giant crops +1 s).
function Steal.HoldSeconds(owner: Player, size: string): number
	local hold = S.holdSeconds
	if (size == "Giant" or size == "Colossal") and WorkerEffects.Perks(owner).size2 then
		hold += 1
	end
	return hold
end

-- Why `thief` can't steal from `owner` right now, or nil if they can. No changes.
function Steal.Blocker(thief: Player, owner: Player?, plotId: number): string?
	if not owner or owner == thief then
		return "You can't steal from your own farm."
	end
	if levelOf(thief) < S.minLevel then
		return string.format("Stealing starts at Level %d.", S.minLevel)
	end
	if levelOf(owner) < S.minLevel then
		return string.format("%s is new here (below Level %d) and can't be stolen from yet.", owner.DisplayName, S.minLevel)
	end
	if FarmRoles.RoleOf(owner, thief) then
		return "You help on this farm, so you can't steal from it."
	end
	if not FarmPlots.PlotOf(thief) then
		return "You need your own farm to bring a crop home."
	end
	if carrying[thief] then
		return "You're already carrying a crop. Take it home first."
	end
	if Steal.IsWarded(plotId) then
		return "This farm's Ward is up."
	end
	if Steal.IsProtected(plotId) then
		return "This farm is protected for a few minutes."
	end
	local key = thief.UserId .. ":" .. owner.UserId
	local wait = (pairCooldown[key] or 0) - os.clock()
	if wait > 0 then
		return string.format("You stole from this farm recently. Try again in %d:%02d.", wait // 60, math.ceil(wait) % 60)
	end
	return nil
end

------------------------------------------------------------------------------------------
-- Carry visuals and speed
------------------------------------------------------------------------------------------
local function setCarryLook(thief: Player, c: Carry?)
	local char = thief.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local head = char and char:FindFirstChild("Head") :: BasePart?
	if c then
		thief:SetAttribute("CarryingFrom", c.owner.UserId)
		if hum then
			c.speed = hum.WalkSpeed
			hum.WalkSpeed = c.speed * S.carrySpeedRatio
		end
		if head then
			local crop = Config.Crops[c.crop]
			local size = Config.GetSize(c.size)
			local p = Instance.new("Part")
			p.Name = "StolenCrop"
			p.Shape = Enum.PartType.Ball
			p.Size = Vector3.one * 2 * (size and size.scale or 1)
			p.Color = crop and crop.matureColor or Color3.new(1, 1, 1)
			p.Material = Enum.Material.Neon
			p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
			p.CFrame = head.CFrame * CFrame.new(0, 2.2, 0)
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = head, p
			weld.Parent = p
			p.Parent = char
			c.part = p
		end
	else
		thief:SetAttribute("CarryingFrom", nil)
	end
end

local function clearCarry(thief: Player, c: Carry)
	carrying[thief] = nil
	if c.part then
		c.part:Destroy()
	end
	local char = thief.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and c.speed > 0 then
		hum.WalkSpeed = c.speed
	end
	setCarryLook(thief, nil)
end

-- Puts a carried crop back with its owner: on its tile as a ripe crop if the tile is free,
-- otherwise in the owner's bag. One step, no yields.
local function returnCrop(c: Carry): boolean
	local profile = Bridge.GetWritable(c.owner)
	if not profile then
		return false
	end
	local key = tostring(c.tileIndex)
	if not profile.farming.tiles[key] then
		local now = Clock.Now()
		profile.farming.tiles[key] = {
			crop = c.crop,
			plantedAt = math.min(c.plantedAt, now - 1),
			readyAt = math.min(c.readyAt, now),
			size = c.size,
			mutation = c.mutation,
		}
		Bridge.MarkDirty(c.owner)
		Crops.RenderFarm(c.owner)
	else
		local crop = Config.Crops[c.crop]
		Economy.AddCrop(c.owner, c.crop, c.size, c.mutation, crop and crop.harvestQuantity or 1)
	end
	Net.MarkStateDirty(c.owner)
	return true
end

------------------------------------------------------------------------------------------
-- Stealing
------------------------------------------------------------------------------------------
-- The thief started holding Steal: remember when, and warn the owner (rate-limited).
function Steal.HoldBegan(thief: Player, plotId: any, tileIndex: any)
	if type(plotId) ~= "number" or type(tileIndex) ~= "number" then
		return
	end
	local owner = FarmPlots.OwnerOf(plotId)
	if Steal.Blocker(thief, owner, plotId) then
		return
	end
	holdStart[thief] = { plotId = plotId, tile = tileIndex, t = os.clock() }
	local o = owner :: Player
	if (lastAlert[o] or 0) + 8 < os.clock() then
		lastAlert[o] = os.clock()
		Net.Tell(o, string.format("⚠ %s is stealing from your farm! Hit them or raise your Ward.", thief.DisplayName))
	end
end

function Steal.Try(thief: Player, plotId: any, tileIndex: any): Result
	if type(plotId) ~= "number" or type(tileIndex) ~= "number" then
		return fail("bad_request", "That can't be stolen.")
	end
	if not Net.Allow(thief, "steal") then
		return fail("rate_limited", "Slow down a little.")
	end
	local owner = FarmPlots.OwnerOf(plotId)
	local blocked = Steal.Blocker(thief, owner, plotId)
	if blocked then
		return fail("blocked", blocked)
	end
	local o = owner :: Player
	local profile = Bridge.GetWritable(o)
	local part = FarmPlots.GetTile(plotId, tileIndex)
	if not profile or not part then
		return fail("no_tile", "That crop isn't there.")
	end
	if not Net.IsNear(thief, part.Position, 14) then
		return fail("too_far", "Move closer to the crop.")
	end
	local key = tostring(tileIndex)
	local tile = profile.farming.tiles[key]
	if not tile or Clock.Now() < tile.readyAt then
		return fail("not_ripe", "Only ripe crops can be stolen.")
	end
	-- the hold must really have lasted (the server times it, not the client)
	local h = holdStart[thief]
	holdStart[thief] = nil
	if not h or h.plotId ~= plotId or h.tile ~= tileIndex or os.clock() - h.t < Steal.HoldSeconds(o, tile.size) - S.holdTolerance then
		return fail("too_fast", "Hold Steal a little longer.")
	end

	-- apply: tile -> carrier, seed back to the owner (one step, no yields)
	local crop = Config.Crops[tile.crop]
	local quantity = crop and crop.harvestQuantity or 1
	if levelOf(o) * 2 < levelOf(thief) then
		quantity = math.max(1, quantity // 2) -- stealing from someone under half your level: half
	end
	profile.farming.tiles[key] = nil
	profile.farming.seeds[tile.crop] = math.min((profile.farming.seeds[tile.crop] or 0) + 1, Config.MaxSeeds)
	Bridge.MarkDirty(o)
	Net.MarkStateDirty(o)
	Crops.RenderFarm(o)
	local c: Carry = {
		owner = o,
		plotId = plotId,
		tileIndex = tileIndex,
		crop = tile.crop,
		size = tile.size,
		mutation = tile.mutation,
		quantity = quantity,
		plantedAt = tile.plantedAt,
		readyAt = tile.readyAt,
		part = nil,
		speed = 0,
	}
	carrying[thief] = c
	setCarryLook(thief, c)
	pairCooldown[thief.UserId .. ":" .. o.UserId] = os.clock() + S.sameFarmCooldown
	local st = plotState(plotId)
	st.steals += 1
	if st.steals >= S.stealsBeforeProtection then
		st.steals = 0
		st.protectedUntil = os.clock() + S.protectionSeconds
	end
	Log.Info("steal", "%d took %s from %d", thief.UserId, tile.crop, o.UserId)
	Net.Tell(o, string.format("%s stole your %s! Chase them: one hit sends it home. You got the seed back.", thief.DisplayName, tile.crop))
	return { ok = true, code = "stolen", message = "Got it! Run to your own farm. Anyone who hits you makes you drop it." }
end

-- One hit on a carrier makes them drop the crop; it returns to its owner at once.
function Steal.Strike(attacker: Player): Result?
	if not Net.Allow(attacker, "strike") then
		return nil
	end
	local a = root(attacker)
	if not a then
		return nil
	end
	local best, bestDist = nil, S.strikeRange
	for thief in pairs(carrying) do
		local t = root(thief)
		if thief ~= attacker and t then
			local d = (t.Position - a.Position).Magnitude
			if d <= bestDist then
				best, bestDist = thief, d
			end
		end
	end
	if not best then
		return nil
	end
	local thief = best :: Player
	local c = carrying[thief] :: Carry
	clearCarry(thief, c)
	returnCrop(c)
	-- a small, readable knockback (about 10 studs). The thief's device runs their physics:
	-- setting the velocity here does nothing with the Character Controller Library.
	local t = root(thief)
	if t then
		local dir = (t.Position - a.Position) * Vector3.new(1, 0, 1)
		if dir.Magnitude > 0.1 then
			Net.Knockback:FireClient(thief, dir.Unit * 40 + Vector3.new(0, 25, 0))
		end
	end
	-- A7: the same attacker gets credit only once in 10 minutes for the same target
	local key = attacker.UserId .. ":" .. thief.UserId
	if (knockdowns[key] or 0) <= os.clock() then
		knockdowns[key] = os.clock() + S.repeatKnockdownSeconds
		if game.PrivateServerId == "" then
			Social.AddStat(attacker, "recovered", 1)
		end
	end
	Net.Tell(thief, attacker.DisplayName .. " hit you! The crop went back to its farm.")
	if attacker ~= c.owner then
		Net.Tell(c.owner, attacker.DisplayName .. " stopped the thief. Your crop is back!", "success")
	end
	return { ok = true, code = "hit", message = "Hit! The crop went back to " .. c.owner.DisplayName .. "'s farm." }
end

function Steal.RaiseWard(actor: Player): Result
	if not Net.Allow(actor, "ward") then
		return fail("rate_limited", "Slow down a little.")
	end
	-- the actor's own farm, or the farm they manage
	local plotId = FarmPlots.PlotOf(actor)
	local owner: Player? = plotId and actor or nil
	if not plotId then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= actor and FarmRoles.Can(p, actor, "ward") then
				owner, plotId = p, FarmPlots.PlotOf(p)
				break
			end
		end
	end
	if not plotId or not owner then
		return fail("no_farm", "You don't have a farm to protect.")
	end
	local st = plotState(plotId)
	local now = os.clock()
	if st.wardUntil > now then
		return fail("up", "Your Ward is already up.")
	end
	if st.wardReadyAt > now then
		local w = math.ceil(st.wardReadyAt - now)
		return fail("charging", string.format("The Ward is recharging: %d:%02d.", w // 60, w % 60))
	end
	st.wardUntil = now + S.wardSeconds
	st.wardReadyAt = st.wardUntil + S.wardRechargeSeconds
	local lot = FarmPlots.GetLot(plotId)
	if lot then
		lot:SetAttribute("WardUntil", workspace:GetServerTimeNow() + S.wardSeconds)
	end
	Net.MarkStateDirty(owner)
	if owner ~= actor then
		Net.Tell(owner, actor.DisplayName .. " raised your Ward.", "success")
	end
	return { ok = true, code = "ward", message = string.format("Ward up for %d seconds. Nobody can enter your crops.", S.wardSeconds) }
end

-- Every tick: deliveries, Ward pushback, and the Ward dome.
function Steal.Tick()
	local now = os.clock()
	for thief, c in pairs(carrying) do
		local home = FarmPlots.PlotOf(thief)
		local centre = home and farmCenter(home)
		local r = root(thief)
		local hum = thief.Character and thief.Character:FindFirstChildOfClass("Humanoid")
		if not r or not hum or hum.Health <= 0 then
			clearCarry(thief, c) -- died or lost the character: the crop goes home
			returnCrop(c)
		elseif centre and flatDistance(r.Position, centre) <= S.homeRadius then
			clearCarry(thief, c)
			Economy.AddCrop(thief, c.crop, c.size, c.mutation, c.quantity)
			Social.AddStat(thief, "stolen", 1)
			Net.Tell(thief, string.format("You got away with %d %s!", c.quantity, c.crop), "success")
			Net.Tell(c.owner, string.format("%s got away with your %s. Their farm is marked for 5 minutes: steal it back!", thief.DisplayName, c.crop))
			c.owner:SetAttribute("RevengePlot", home)
			c.owner:SetAttribute("RevengeUntil", workspace:GetServerTimeNow() + S.revengeSeconds)
			Log.Info("steal", "%d delivered %s", thief.UserId, c.crop)
		end
	end
	for plotId, st in pairs(plots) do
		local lot = FarmPlots.GetLot(plotId)
		local up = st.wardUntil > now
		if lot then
			local dome = lot:FindFirstChild("WardDome") :: BasePart?
			if up and not dome then
				local centre = farmCenter(plotId)
				if centre then
					local d = Instance.new("Part")
					d.Name = "WardDome"
					d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
					d.Shape = Enum.PartType.Ball
					d.Size = Vector3.one * S.homeRadius * 2.4
					d.Position = centre
					d.Material = Enum.Material.ForceField
					d.Color = Color3.fromRGB(120, 200, 255)
					d.Transparency = 0.3
					d.Parent = lot
				end
			elseif not up and dome then
				dome:Destroy()
				lot:SetAttribute("WardUntil", nil)
			end
		end
		if up then
			local owner = FarmPlots.OwnerOf(plotId)
			local centre = farmCenter(plotId)
			if owner and centre then
				for _, p in ipairs(Players:GetPlayers()) do
					local r = root(p)
					if r and not FarmRoles.Can(owner, p, "enter") and flatDistance(r.Position, centre) < S.homeRadius then
						local away = (r.Position - centre) * Vector3.new(1, 0, 1)
						away = away.Magnitude > 0.1 and away.Unit or Vector3.new(0, 0, 1)
						r.CFrame = CFrame.new(centre + away * (S.homeRadius + 8) + Vector3.new(0, 4, 0))
						Net.Tell(p, "This farm's Ward is up. You can't enter for now.")
					end
				end
			end
		end
	end
end

-- For the owner's HUD and the sign.
function Steal.PlotInfo(plotId: number?): { [string]: any }
	if not plotId then
		return {}
	end
	local st = plotState(plotId)
	local now = os.clock()
	return {
		wardLeft = math.max(0, st.wardUntil - now),
		wardReadyIn = math.max(0, st.wardReadyAt - now),
		protectedLeft = math.max(0, st.protectedUntil - now),
	}
end

-- A player leaves: anything they carry goes home; anything carried from their farm goes
-- back into their data BEFORE it is saved and released (call before Bridge.Release).
function Steal.Forget(player: Player)
	local c = carrying[player]
	if c then
		clearCarry(player, c)
		returnCrop(c)
	end
	for thief, carried in pairs(carrying) do
		if carried.owner == player then
			clearCarry(thief, carried)
			returnCrop(carried)
			Net.Tell(thief, player.DisplayName .. " left, so the crop went back.")
		end
	end
	holdStart[player] = nil
	lastAlert[player] = nil
	local plotId = FarmPlots.PlotOf(player)
	if plotId then
		plots[plotId] = nil
		local lot = FarmPlots.GetLot(plotId)
		local dome = lot and lot:FindFirstChild("WardDome")
		if dome then
			dome:Destroy()
		end
	end
end

-- Studio tests only.
function Steal.ResetForTests()
	if RunService:IsStudio() then
		plots, pairCooldown, knockdowns = {}, {}, {}
	end
end

return Steal
