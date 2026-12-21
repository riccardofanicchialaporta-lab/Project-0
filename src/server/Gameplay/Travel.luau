--!strict
-- Teleport buttons (user, 2026-12-19, D-097): your own farm, the spawn plaza, the market.
-- The client sends only the place name. The server checks the rest:
--   (i) a living character, (ii) the wait between teleports, (iii) not carrying a stolen crop,
--   (iv) not knocked down, stunned or in a fight (Combat.TravelBlock).
-- Movement sees the server move the character and starts measuring again from there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gameplay = script.Parent
local Config = require(ReplicatedStorage.Shared.Gameplay.Config)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local Combat = require(Gameplay.Combat.Combat)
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

-- In front of the market counter nearest to the player, on the plaza side, facing it.
local function marketSpot(from: Vector3): CFrame?
	local m = map()
	local square = m and m:FindFirstChild("MarketSquare")
	local best: BasePart? = nil
	for _, name in ipairs({ "SellingMarket_West", "SellingMarket_East" }) do
		local stall = square and square:FindFirstChild(name)
		local counter = stall and stall:FindFirstChild("Counter_Placeholder")
		if counter and counter:IsA("BasePart") then
			if not best or (counter.Position - from).Magnitude < (best.Position - from).Magnitude then
				best = counter
			end
		end
	end
	if not best then
		return nil
	end
	local c = best.Position
	local side = if c.Z < 0 then 1 else -1 -- the plaza (the map's middle) is this way
	local stand = Vector3.new(c.X, c.Y + 3, c.Z + side * 7)
	return CFrame.lookAt(stand, Vector3.new(c.X, stand.Y, c.Z))
end

-- Stage 24A: in front of the Arena board, facing it. The prompt spot (made by Arena.luau) hangs
-- 2 studs on the board's front side (-X), so the player stands a few studs further that way.
local function arenaSpot(): CFrame?
	local m = map()
	local district = m and m:FindFirstChild("ArenaDistrict")
	local spot = district and district:FindFirstChild("ArenaPromptSpot")
	if not spot or not spot:IsA("BasePart") then
		return nil
	end
	local p = spot.Position
	local stand = p + Vector3.new(-6, 0, 0)
	return CFrame.lookAt(stand, Vector3.new(p.X, stand.Y, p.Z))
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
