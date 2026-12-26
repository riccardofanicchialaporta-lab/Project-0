--!strict
-- Teleport buttons (user, 2026-12-19, D-097): your own farm, the spawn plaza, the market.
-- The client sends only the place name. The server checks the rest:
--   (i) a living character, (ii) the wait between teleports, (iii) not carrying a stolen crop,
--   (0) your own farm is free, everywhere else needs the Teleport Pass (D-148),
--   (iv) not knocked down, stunned or in a fight (Combat.TravelBlock).
-- Movement sees the server move the character and starts measuring again from there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gameplay = script.Parent
local Config = require(ReplicatedStorage.Shared.Gameplay.Config)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local Combat = require(Gameplay.Combat.Combat)
local Shop = require(Gameplay.Economy.Shop)
local Log = require(Gameplay.Log)

local Travel = {}

export type Result = { ok: boolean, code: string, message: string }
local function fail(code: string, message: string): Result
	return { ok = false, code = code, message = message }
end

local lastAt: { [Player]: number } = {}

local function map(): Instance?
	return workspace:FindFirstChild("NightgardenMap")
end

-- In front of your starter field, looking at it.
local function farmSpot(player: Player): CFrame?
	local plotId = FarmPlots.PlotOf(player)
	local lot = plotId and FarmPlots.GetLot(plotId)
	local starter = lot and lot:FindFirstChild("Starter_60x60")
	if not starter or not starter:IsA("BasePart") then
		return nil
	end
	local from = (starter.CFrame * CFrame.new(0, 4, -24)).Position
	local look = (starter.CFrame * CFrame.new(0, 4, 0)).Position
	return CFrame.lookAt(from, look)
end

-- One of the plaza spawn points, at random.
local function spawnSpot(): CFrame?
	local m = map()
	local plaza = m and m:FindFirstChild("CentralPlaza")
	local holder = plaza and plaza:FindFirstChild("Spawns")
	local points = {}
	for _, child in ipairs(if holder then holder:GetChildren() else {}) do
		if child:IsA("SpawnLocation") then
			table.insert(points, child)
		end
	end
	if #points == 0 then
		return nil
	end
	local pick = points[math.random(1, #points)]
	return CFrame.new(pick.Position + Vector3.new(0, 4, 0))
end

-- In front of the Sell store nearest to the player, facing it (its pad looks away from the store).
local function marketSpot(from: Vector3): CFrame?
	local m = map()
	local square = m and m:FindFirstChild("MarketSquare")
	local best: BasePart? = nil
	for _, name in ipairs({ "SellingMarket_West", "SellingMarket_East" }) do
		local stall = square and square:FindFirstChild(name)
		local pad = stall and stall:FindFirstChild("ServicePoint_Reserved")
		if pad and pad:IsA("BasePart") and (not best or (pad.Position - from).Magnitude < (best.Position - from).Magnitude) then
			best = pad
		end
	end
	if not best then
		return nil
	end
	local stand = (best.CFrame * CFrame.new(0, 3, 4)).Position
	return CFrame.lookAt(stand, Vector3.new(best.Position.X, stand.Y, best.Position.Z))
end

-- On the way to the Arena's gate: the bots left and right, the gate ahead (the map's ArrivalSpot).
local function arenaSpot(): CFrame?
	local m = map()
	local district = m and m:FindFirstChild("ArenaDistrict")
	local spot = district and district:FindFirstChild("ArrivalSpot")
	if not spot or not spot:IsA("BasePart") then
		return nil
	end
	return spot.CFrame + Vector3.new(0, 3.5, 0)
end

function Travel.Go(player: Player, where: string): Result
	if where ~= "farm" and where ~= "spawn" and where ~= "market" and where ~= "arena" then
		return fail("bad_place", "")
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not root:IsA("BasePart") or not hum or hum.Health <= 0 then
		return fail("no_character", "")
	end
	if where ~= "farm" and not Shop.CanTeleport(player) then
		return fail("pass", "Walk there, or get the Teleport Pass in the Shop.")
	end
	local now = os.clock()
	local wait = Config.Travel.cooldownSeconds - (now - (lastAt[player] or -math.huge))
	if wait > 0 then
		return fail("cooldown", string.format("Teleport ready in %d s.", math.ceil(wait)))
	end
	if player:GetAttribute("CarryingFrom") ~= nil then
		return fail("carrying", "You can't teleport with a stolen crop. Carry it home!")
	end
	local blocked = Combat.TravelBlock(player)
	if blocked then
		return fail("busy", blocked)
	end
	local spot: CFrame?
	if where == "farm" then
		spot = farmSpot(player)
		if not spot then
			return fail("no_farm", "You don't have a farm yet.")
		end
	elseif where == "spawn" then
		spot = spawnSpot()
	elseif where == "arena" then
		spot = arenaSpot()
	else
		spot = marketSpot(root.Position)
	end
	if not spot then
		Log.Warn("Travel", "no spot found for %s", where)
		return fail("no_spot", "That place can't be reached right now.")
	end
	lastAt[player] = now
	character:PivotTo(spot)
	return { ok = true, code = "ok", message = "" }
end

function Travel.Forget(player: Player)
	lastAt[player] = nil
end

return Travel
