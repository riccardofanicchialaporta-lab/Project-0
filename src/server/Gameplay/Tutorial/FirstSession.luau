--!strict
-- Stage 9A: the first five minutes (SUCCESS_PLAN A1, TUTORIAL.md section 4).
-- A brand-new player starts on their own farm facing a ripe crop, plants seeds that grow in
-- 15 s, sells to a one-time trader at the farm gate, gets a fixed Dusk Rabbit, buys seeds in
-- the hub and plants them at home. The server decides every step and every gift; each gift
-- is a saved flag set in the same step as the gift, so rejoining can never repeat one.
-- The client only shows the words, Glim the firefly and the arrow.
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local SignLook = require(game:GetService("ReplicatedStorage").Shared.Gameplay.SignLook)
local FarmLand = require(game:GetService("ReplicatedStorage").Shared.Gameplay.FarmLand)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Clock = require(Gameplay.Data.Clock)
local Net = require(Gameplay.Net)
local Economy = require(Gameplay.Economy.Economy)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local Crops = require(Gameplay.Farming.Crops)
local Pets = require(Gameplay.Pets.Pets)
local Analytics = require(Gameplay.Analytics)
local Log = require(Gameplay.Log)

local Tutorial = {}

local STEP: { [string]: number } = {}
for i, s in ipairs(Config.TutorialSteps) do
	STEP[s.id] = i
end
local GIFT_SECONDS = 7 -- time to enjoy the egg reveal before the next step
local LOOP_SECONDS = 8 -- time the "whole game in one picture" stays up
local TRADER_RANGE = 14
local stepAt: { [Player]: number } = {} -- when the step began, or the last help (only for the Help button)

export type Result = { ok: boolean, code: string, message: string }

-- Stage 9E tracking: the onboarding funnel has one step per tutorial step, with the same
-- number as in Config.TutorialSteps (1 = pull ... 8 = loop). A step is logged when the player
-- REACHES it, so its name says what they just did. One more number at the end means the
-- whole first session was finished. Never renumber: add new steps at the end.
local FUNNEL_NAMES: { [string]: string } = {
	pull = "Started on the farm (first ripe crop)",
	plant = "Pulled the first crop",
	grow = "Planted the first seeds",
	sell = "Pulled the home-grown crops",
	gift = "Sold to the trader and got the egg",
	shop = "Met the pet and was sent to the Seed Shop",
	home = "Bought seeds at the Seed Shop",
	loop = "Planted the bought seeds at home",
}
local FUNNEL_FINISHED = #Config.TutorialSteps + 1

local function track(player: Player, step: number)
	local s = Config.TutorialSteps[step]
	if s then
		Analytics.Onboarding(player, step, FUNNEL_NAMES[s.id] or s.id)
	end
end

local function writable(player: Player): (Bridge.Profile?, Bridge.TutorialData?)
	local profile = Bridge.GetWritable(player)
	if not profile or profile.tutorial.done then
		return nil, nil
	end
	return profile, profile.tutorial
end

function Tutorial.IsActive(player: Player): boolean
	local _, t = writable(player)
	return t ~= nil and t.step > 0
end

------------------------------------------------------------------------------------------
-- The trader at the farm gate (one per player, only while it is still owed)
------------------------------------------------------------------------------------------
local function traderOf(plotId: number): Model?
	local lot = FarmPlots.GetLot(plotId)
	return lot and lot:FindFirstChild("TutorialTrader") :: Model?
end

local function removeTrader(player: Player)
	local plotId = FarmPlots.PlotOf(player)
	local trader = plotId and traderOf(plotId)
	if trader then
		trader:Destroy()
	end
end

local function buildTrader(plotId: number)
	local lot = FarmPlots.GetLot(plotId)
	local starter = lot and lot:FindFirstChild("Starter_60x60") :: BasePart?
	if not lot or not starter or traderOf(plotId) then
		return
	end
	local model = Instance.new("Model")
	model.Name = "TutorialTrader"
	local base = starter.CFrame * CFrame.new(11, starter.Size.Y / 2 + 0.1, -31) * CFrame.Angles(0, math.rad(-20), 0)
	local function part(name: string, size: Vector3, offset: Vector3, color: Color3, shape: Enum.PartType?): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = name == "Cart"
		p.Size = size
		p.Color = color
		if shape then
			p.Shape = shape
		end
		p.CFrame = base * CFrame.new(offset)
		p.Parent = model
		return p
	end
	-- a blocky trader in the look of the shopkeepers, with a wooden cart full of crops
	local WOOD, SKIN, COAT = Color3.fromRGB(150, 98, 62), Color3.fromRGB(240, 206, 170), Color3.fromRGB(228, 78, 66)
	local body = part("Body", Vector3.new(2.6, 2.6, 1.5), Vector3.new(0, 3, 0), COAT)
	part("Apron", Vector3.new(1.9, 2, 0.2), Vector3.new(0, 2.8, 0.8), Color3.fromRGB(250, 240, 220))
	for _, x in ipairs({ -0.65, 0.65 }) do
		part("Leg", Vector3.new(1.1, 1.8, 1.2), Vector3.new(x, 0.9, 0), Color3.fromRGB(84, 62, 120))
		part("Arm", Vector3.new(0.8, 2.4, 1), Vector3.new(x * 2.7, 3.1, 0.2), COAT)
		part("Hand", Vector3.new(0.82, 0.7, 1.02), Vector3.new(x * 2.7, 1.7, 0.2), SKIN)
		part("Eye", Vector3.new(0.36, 0.6, 0.1), Vector3.new(x * 0.75, 5.4, 1.13), Color3.fromRGB(34, 24, 30))
	end
	part("Head", Vector3.new(2.2, 2.2, 2.2), Vector3.new(0, 5.4, 0), SKIN)
	part("Smile", Vector3.new(0.9, 0.24, 0.1), Vector3.new(0, 4.7, 1.13), Color3.fromRGB(150, 60, 60))
	part("Brim", Vector3.new(3.8, 0.4, 3.8), Vector3.new(0, 6.6, 0), Color3.fromRGB(240, 200, 96))
	part("Hat", Vector3.new(2.3, 1.2, 2.3), Vector3.new(0, 7.3, 0), Color3.fromRGB(240, 200, 96))
	part("Band", Vector3.new(2.4, 0.4, 2.4), Vector3.new(0, 6.95, 0), COAT)
	part("Cart", Vector3.new(5.4, 1.8, 3.6), Vector3.new(5, 2.1, 0), WOOD)
	for _, z in ipairs({ -1.9, 1.9 }) do
		part("Rail", Vector3.new(5.8, 0.5, 0.4), Vector3.new(5, 3.2, z), Color3.fromRGB(104, 66, 42))
		for _, x in ipairs({ 3.4, 6.6 }) do
			local wheel = part("Wheel", Vector3.new(0.5, 2, 2), Vector3.new(x, 1, z * 1.1), Color3.fromRGB(104, 66, 42), Enum.PartType.Cylinder)
			wheel.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
		end
	end
	for i, c in ipairs({ Color3.fromRGB(232, 104, 34), Color3.fromRGB(60, 120, 220), Color3.fromRGB(226, 44, 84), Color3.fromRGB(172, 118, 208), Color3.fromRGB(232, 104, 34), Color3.fromRGB(96, 200, 90) }) do
		part("Crop", Vector3.new(1.4, 1.4, 1.4), Vector3.new(3.4 + (i - 1) % 3 * 1.6, 3.4 + (i % 2) * 0.3, if i > 3 then 0.8 else -0.8), c)
	end
	model.PrimaryPart = body
	local gui = Instance.new("BillboardGui")
	gui.Name = "Name"
	gui.Size = UDim2.fromScale(8, 1.4)
	gui.StudsOffset = Vector3.new(0, 6, 0)
	gui.MaxDistance = 120
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.TextScaled = true
	SignLook.Dress(label, SignLook.GOLD, 2.5)
	label.Text = "Trader"
	label.Parent = gui
	gui.Parent = body
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SellToTrader"
	prompt.ActionText = "Sell crops"
	prompt.ObjectText = "Trader"
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false -- the owner's client turns it on
	prompt:SetAttribute("GameplayService", "Trader")
	prompt.Parent = body
	model:SetAttribute("PlotId", plotId)
	model.Parent = lot
end

------------------------------------------------------------------------------------------
-- State shown to the player
------------------------------------------------------------------------------------------
-- What the player's screen should show now (also sent inside every state push).
function Tutorial.State(player: Player): { [string]: any }
	local profile = Bridge.Get(player)
	if not profile then
		return { done = true }
	end
	local t = profile.tutorial
	if t.done or t.step == 0 or Bridge.IsReadOnly(player) or not FarmPlots.PlotOf(player) then
		return { done = true } -- without a farm (a full server) there is nothing to teach: next visit
	end
	local s = Config.TutorialSteps[t.step]
	local text, hint, target = s.text, s.hint, s.target
	if s.id == "grow" and Crops.FarmSummary(player).ready > 0 then
		text, hint, target = "Pull them all!", "Keep it pressed. Let go in the glow!", "ripe"
	end
	return {
		done = false,
		step = t.step,
		total = #Config.TutorialSteps,
		id = s.id,
		text = text,
		hint = hint,
		target = target,
		plotId = FarmPlots.PlotOf(player),
	}
end

function Tutorial.Push(player: Player)
	Net.Tutorial:FireClient(player, Tutorial.State(player))
	Net.MarkStateDirty(player)
end

local function finish(player: Player, t: Bridge.TutorialData, why: string)
	t.done = true
	Bridge.MarkDirty(player)
	removeTrader(player)
	task.spawn(Bridge.Save, player)
	Log.Info("Tutorial", "u%d finished the first session (%s)", player.UserId, why)
	if why == "completed" then
		Analytics.Onboarding(player, FUNNEL_FINISHED, "Finished the first session")
	else
		-- a skip is not a funnel step (it would mark every earlier step as done): count it
		-- on its own, with the step the player was on
		local s = Config.TutorialSteps[t.step]
		Analytics.Event(player, "TutorialSkipped", 1, "Step - " .. (s and s.id or "none"))
	end
	Tutorial.Push(player)
	Net.MarkStateDirty(player)
end

-- The two steps that only show something end by themselves (also after a rejoin).
local function waitOut(player: Player, step: number, seconds: number, after: (Bridge.TutorialData) -> ())
	task.delay(seconds, function()
		local _, now = writable(player)
		if now and now.step == step then
			after(now)
		end
	end)
end

local setStep
local function runStep(player: Player, n: number)
	if n == STEP.gift then
		waitOut(player, n, GIFT_SECONDS, function(now)
			setStep(player, now, STEP.shop)
			Tutorial.Evaluate(player)
		end)
	elseif n == STEP.loop then
		waitOut(player, n, LOOP_SECONDS, function(now)
			finish(player, now, "completed")
		end)
	end
end

function setStep(player: Player, t: Bridge.TutorialData, n: number)
	if t.step == n then
		return
	end
	local further = n > t.step
	t.step = n
	stepAt[player] = os.clock()
	Bridge.MarkDirty(player)
	Log.Info("Tutorial", "u%d reached step %d (%s)", player.UserId, n, Config.TutorialSteps[n].id)
	if further then
		track(player, n)
	end
	Tutorial.Push(player)
	runStep(player, n)
end

-- The step this player should be on now. Written so that no order of doing things leaves anybody
-- without a next step: too few seeds, no Coins, everything planted, things sold elsewhere.
local function nextStep(player: Player, profile: Bridge.Profile, t: Bridge.TutorialData): number
	local farm = Crops.FarmSummary(player)
	local seeds = 0
	for _, n in pairs(profile.farming.seeds) do
		seeds += n
	end
	local empty = farm.planted == 0 and farm.ready == 0
	local step = t.step
	if step == STEP.pull and farm.ready == 0 and (t.harvests >= 1 or farm.planted == 0) then
		return STEP.plant
	elseif step == STEP.plant and (farm.planted + farm.ready >= Config.Tutorial.firstPlantCount or farm.free == 0 or seeds == 0) then
		return STEP.grow
	elseif step == STEP.grow and (empty or (farm.ready == 0 and t.harvests >= 2 and (farm.nextReadyIn or 0) > Config.Tutorial.firstPlantSeconds + 3)) then
		-- the fast ones are pulled; seeds planted after them may go on growing
		return if t.traderPaid then STEP.shop else STEP.sell
	elseif step == STEP.sell and t.traderPaid then
		return STEP.shop
	elseif step == STEP.shop and profile.economy.coins < Config.Crops[Config.FirstCrop].seedPrice then
		return if seeds > 0 or farm.free == 0 then STEP.home else step -- (no seeds and no Coins: the rescue seeds come)
	elseif step == STEP.home and farm.free == 0 then
		return STEP.loop -- no room left: planting is something this player knows
	elseif step == STEP.home and seeds == 0 and profile.economy.coins >= Config.Crops[Config.FirstCrop].seedPrice then
		return STEP.shop
	end
	return step
end

-- Moves the player on when their farm shows the current step is done.
function Tutorial.Evaluate(player: Player)
	for _ = 1, #Config.TutorialSteps do
		local profile, t = writable(player)
		if not profile or not t or t.step == 0 then
			return
		end
		local n = nextStep(player, profile, t)
		if n == t.step then
			if n == STEP.grow then
				Tutorial.Push(player) -- "Watch it grow!" becomes "Pull them all!" when ripe
			end
			return
		end
		setStep(player, t, n)
	end
end

------------------------------------------------------------------------------------------
-- Hooks called by the gameplay service
------------------------------------------------------------------------------------------
function Tutorial.OnJoin(player: Player)
	local profile, t = writable(player)
	local plotId = FarmPlots.PlotOf(player)
	if not profile or not t or not plotId then
		Tutorial.Push(player)
		return
	end
	if t.step == 0 then
		t.step = STEP.pull
		Bridge.MarkDirty(player)
		track(player, STEP.pull)
	end
	if not t.ripeGiven then
		t.ripeGiven = true -- set with the gift, so it can never be given twice
		local key = tostring(Config.Tutorial.ripeTile)
		if not profile.farming.tiles[key] then
			local crop = Config.Crops[Config.FirstCrop]
			local x, z = FarmLand.Spot(Config.Tutorial.ripeSpot)
			local now = Clock.Now()
			profile.farming.tiles[key] = { crop = crop.id, plantedAt = now - crop.growSeconds, readyAt = now, size = "Normal", mutation = "None", x = x, z = z }
		end
		Bridge.MarkDirty(player)
		task.spawn(Bridge.Save, player)
		Crops.RenderFarm(player)
	end
	if not t.traderPaid then
		buildTrader(plotId)
	end
	stepAt[player] = os.clock()
	runStep(player, t.step) -- "A present!" and "You did it!" go on after a rejoin
	Tutorial.Evaluate(player)
	Tutorial.Push(player)
end

-- First plantings ever grow fast. Called by Crops.TryPlant after every check has passed.
Crops.PlantSecondsOverride = function(player: Player): number?
	local _, t = writable(player)
	if t and t.step <= STEP.grow and t.fastPlants < Config.Tutorial.firstPlantCount then
		t.fastPlants += 1
		return Config.Tutorial.firstPlantSeconds
	end
	return nil
end

function Tutorial.OnPlanted(player: Player)
	local _, t = writable(player)
	if t and t.step == STEP.home then
		setStep(player, t, STEP.loop)
	else
		Tutorial.Evaluate(player)
	end
end

function Tutorial.OnHarvested(player: Player)
	local _, t = writable(player)
	if t then
		t.harvests += 1
		Bridge.MarkDirty(player)
		Tutorial.Evaluate(player)
	end
end

function Tutorial.OnBought(player: Player)
	local _, t = writable(player)
	if t and t.step == STEP.shop then
		setStep(player, t, STEP.home)
	end
end

-- The trader buys everything once, then gives the fixed gift pet.
function Tutorial.SellToTrader(player: Player, model: Instance?): Result
	if not Net.Allow(player, "tutorial") then
		return { ok = false, code = "rate_limited", message = "" }
	end
	local profile, t = writable(player)
	local plotId = FarmPlots.PlotOf(player)
	if not profile or not t or not plotId or t.traderPaid then
		return { ok = false, code = "gone", message = "The trader has moved on." }
	end
	local trader = traderOf(plotId)
	if not trader or trader ~= model then
		return { ok = false, code = "not_yours", message = "This trader is waiting for someone else." }
	end
	local body = trader.PrimaryPart
	if not body or not Net.IsNear(player, body.Position, TRADER_RANGE) then
		return { ok = false, code = "too_far", message = "Move closer." }
	end
	local sale = Economy.SellAll(player)
	if not sale.ok and sale.code ~= "nothing" then
		return { ok = false, code = sale.code, message = sale.message }
	end
	-- with nothing to sell (crops already sold at the market), the gift still comes
	-- apply the once-only flags together with the gift (no yields in between)
	t.traderPaid = true
	if not t.giftGiven then
		t.giftGiven = true
		Pets.GrantGift(player, Config.Tutorial.giftPet)
	end
	Bridge.MarkDirty(player)
	task.spawn(Bridge.Save, player)
	removeTrader(player)
	setStep(player, t, STEP.gift)
	return { ok = true, code = "sold", message = (sale.ok and (sale.message .. " ") or "") .. "The trader gives you an egg!" }
end

-- "I know how to play": skip the rest. Gifts not yet given are still given.
function Tutorial.Skip(player: Player)
	if not Net.Allow(player, "tutorial") then
		return
	end
	local _, t = writable(player)
	if not t then
		return
	end
	if not t.giftGiven then
		t.giftGiven = true
		Pets.GrantGift(player, Config.Tutorial.giftPet)
	end
	finish(player, t, "skipped")
end

local function put(character: Model, at: Vector3, look: Vector3)
	character:PivotTo(CFrame.lookAt(at, Vector3.new(look.X, at.Y, look.Z)))
end

-- "Help me!" (shown after half a minute without progress): Glim takes the player to the right place
-- and does the step with them. Only inside the first session, and not again and again.
function Tutorial.Help(player: Player, test: boolean?)
	if not test and not Net.Allow(player, "tutorial") then
		return
	end
	local profile, t = writable(player)
	local plotId = FarmPlots.PlotOf(player)
	local lot = plotId and FarmPlots.GetLot(plotId)
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not profile or not t or not plotId or not lot or not character or not character.PrimaryPart or not hum or hum.Health <= 0 then
		return
	end
	if player:GetAttribute("Downed") == true or player:GetAttribute("CarryingFrom") ~= nil then
		return
	end
	if not test and os.clock() - (stepAt[player] or 0) < Config.Tutorial.helpWaitSeconds then
		return
	end
	stepAt[player] = os.clock()
	local id = Config.TutorialSteps[t.step].id
	if id == "pull" or id == "grow" then
		local now = Clock.Now()
		for key, tile in pairs(profile.farming.tiles) do
			if now >= tile.readyAt then
				local x, z = Crops.PlaceOf(tonumber(key) :: number, tile)
				local at = FarmLand.World(lot, x, z)
				if at then
					put(character, (at * CFrame.new(0, 3, -7)).Position, at.Position)
					local r = Crops.TryHarvest(player, plotId, tonumber(key))
					if r.ok then
						Tutorial.OnHarvested(player)
					end
				end
				return
			end
		end
	elseif id == "plant" or id == "home" then
		local seed = Economy.SeedToPlant(player)
		local index = Crops.FreeIndex(player)
		if seed and index then
			local x, z = FarmLand.Spot(index)
			local at = FarmLand.World(lot, x, z)
			if at then
				put(character, (at * CFrame.new(0, 3, -7)).Position, at.Position)
				local r = Crops.TryPlant(player, plotId, index, seed)
				if r.ok then
					Tutorial.OnPlanted(player)
				end
			end
		end
	elseif id == "sell" then
		local trader = traderOf(plotId)
		if not trader then
			buildTrader(plotId)
			trader = traderOf(plotId)
		end
		if trader and trader.PrimaryPart then
			put(character, (trader.PrimaryPart.CFrame * CFrame.new(0, 0.5, 7)).Position, trader.PrimaryPart.Position)
		end
	elseif id == "shop" then
		local map = workspace:FindFirstChild("NightgardenMap")
		local row = map and map:FindFirstChild("ServiceRow")
		local stall = row and row:FindFirstChild("SeedShop")
		local pad = stall and stall:FindFirstChild("ServicePoint_Reserved")
		if pad and pad:IsA("BasePart") then
			put(character, (pad.CFrame * CFrame.new(0, 3, 4)).Position, pad.Position)
			Net.OpenPanel:FireClient(player, "Shop")
		end
	end
	Tutorial.Evaluate(player)
end

-- First-time players start on their own farm, facing the ripe crop.
function Tutorial.PlaceOnFarm(player: Player, character: Model)
	local _, t = writable(player)
	local plotId = FarmPlots.PlotOf(player)
	local lot = plotId and FarmPlots.GetLot(plotId)
	local starter = lot and lot:FindFirstChild("Starter_60x60") :: BasePart?
	if not t or not starter then
		return
	end
	local spot = Config.TileLayout[Config.Tutorial.ripeSpot].offset
	-- a few steps away the first time, so walking is learned first; later in reach of the crops
	local back = if t.step <= STEP.pull then 23 else 13
	local from = (starter.CFrame * CFrame.new(spot.X, 4, spot.Z - back)).Position
	local look = (starter.CFrame * CFrame.new(spot.X, 4, spot.Z)).Position
	character:PivotTo(CFrame.lookAt(from, look))
end

-- Every few seconds: what changed without planting, pulling or buying (Coins spent on an egg, a full
-- farm, crops that ripened) must not leave a new player behind.
task.spawn(function()
	while true do
		task.wait(3)
		for player in pairs(stepAt) do
			local profile, t = writable(player)
			if profile and t and t.step > 0 then
				local ok, err = pcall(function()
					if t.step == STEP.shop and profile.economy.coins < Config.Crops[Config.FirstCrop].seedPrice and not Economy.SeedToPlant(player) then
						for cropId, n in pairs(Config.RescueSeeds) do -- no seeds and no Coins: a few free ones
							profile.farming.seeds[cropId] = (profile.farming.seeds[cropId] or 0) + n
						end
						Bridge.MarkDirty(player)
						Net.MarkStateDirty(player)
					end
					Tutorial.Evaluate(player)
				end)
				if not ok then
					Log.Warn("Tutorial", "check failed: %s", tostring(err))
				end
			end
		end
	end
end)

function Tutorial.Forget(player: Player)
	stepAt[player] = nil
	removeTrader(player)
end

return Tutorial
