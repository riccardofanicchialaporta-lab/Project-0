--!strict
-- Stage 9A: the first five minutes (SUCCESS_PLAN A1, TUTORIAL.md section 4).
-- A brand-new player starts on their own farm facing a ripe crop, plants seeds that grow in
-- 15 s, sells to a one-time trader at the farm gate, gets a fixed Dusk Rabbit, buys seeds in
-- the hub and plants them at home. The server decides every step and every gift; each gift
-- is a saved flag set in the same step as the gift, so rejoining can never repeat one.
-- The client only shows the words, Glim the firefly and the arrow.
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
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
	shop = "Met the pet, sent to the Seed Shop",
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
	local base = starter.CFrame * CFrame.new(10, starter.Size.Y / 2, -34)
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
	local body = part("Body", Vector3.new(2, 3, 1.2), Vector3.new(0, 1.5, 0), Color3.fromRGB(120, 70, 140))
	part("Head", Vector3.new(1.6, 1.6, 1.6), Vector3.new(0, 3.8, 0), Color3.fromRGB(235, 200, 160), Enum.PartType.Ball)
	part("Hat", Vector3.new(2.4, 0.4, 2.4), Vector3.new(0, 4.7, 0), Color3.fromRGB(60, 40, 80))
	part("Cart", Vector3.new(4, 2, 2.6), Vector3.new(4, 1, 0), Color3.fromRGB(150, 105, 60))
	model.PrimaryPart = body
	local gui = Instance.new("BillboardGui")
	gui.Name = "Name"
	gui.Size = UDim2.fromScale(8, 1.4)
	gui.StudsOffset = Vector3.new(0, 4.5, 0)
	gui.MaxDistance = 120
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(255, 230, 150)
	label.TextStrokeTransparency = 0.3
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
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
	if t.done or t.step == 0 or Bridge.IsReadOnly(player) then
		return { done = true }
	end
	local s = Config.TutorialSteps[t.step]
	local text, hint, target = s.text, s.hint, s.target
	if s.id == "grow" and Crops.FarmSummary(player).ready > 0 then
		text, hint, target = "Pull them all!", "Hold on a ripe crop. Let go in the glow.", "ripe"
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

local function setStep(player: Player, t: Bridge.TutorialData, n: number)
	if t.step == n then
		return
	end
	t.step = n
	Bridge.MarkDirty(player)
	Log.Info("Tutorial", "u%d reached step %d (%s)", player.UserId, n, Config.TutorialSteps[n].id)
	track(player, n)
	Tutorial.Push(player)
	if n == STEP.gift then
		task.delay(GIFT_SECONDS, function()
			local _, now = writable(player)
			if now and now.step == STEP.gift then
				setStep(player, now, STEP.shop)
			end
		end)
	elseif n == STEP.loop then
		task.delay(LOOP_SECONDS, function()
			local _, now = writable(player)
			if now and now.step == STEP.loop then
				finish(player, now, "completed")
			end
		end)
	end
end

-- Moves the player on when their farm shows the current step is done.
function Tutorial.Evaluate(player: Player)
	local profile, t = writable(player)
	if not profile or not t then
		return
	end
	local farm = Crops.FarmSummary(player)
	local seeds = 0
	for _, n in pairs(profile.farming.seeds) do
		seeds += n
	end
	if t.step == STEP.pull and farm.ready == 0 and t.harvests >= 1 then
		setStep(player, t, STEP.plant)
	elseif t.step == STEP.plant and (farm.planted + farm.ready >= Config.Tutorial.firstPlantCount or farm.free == 0 or (seeds == 0 and farm.planted > 0)) then
		setStep(player, t, STEP.grow)
	elseif t.step == STEP.grow then
		if farm.planted == 0 and farm.ready == 0 then
			setStep(player, t, t.traderPaid and STEP.shop or STEP.sell)
		else
			Tutorial.Push(player) -- "Watch it grow!" becomes "Pull them all!" when ripe
		end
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
			local now = Clock.Now()
			profile.farming.tiles[key] = { crop = crop.id, plantedAt = now - crop.growSeconds, readyAt = now, size = "Normal", mutation = "None" }
		end
		Bridge.MarkDirty(player)
		task.spawn(Bridge.Save, player)
		Crops.RenderFarm(player)
	end
	if not t.traderPaid then
		buildTrader(plotId)
	end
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

-- First-time players start on their own farm, facing the ripe crop.
function Tutorial.PlaceOnFarm(player: Player, character: Model)
	local _, t = writable(player)
	local plotId = FarmPlots.PlotOf(player)
	local lot = plotId and FarmPlots.GetLot(plotId)
	local starter = lot and lot:FindFirstChild("Starter_60x60") :: BasePart?
	if not t or not starter then
		return
	end
	local spot = Config.TileLayout[Config.Tutorial.ripeTile].offset
	local from = (starter.CFrame * CFrame.new(spot.X, 4, -24)).Position
	local look = (starter.CFrame * CFrame.new(spot.X, 4, spot.Z)).Position
	character:PivotTo(CFrame.lookAt(from, look))
end

function Tutorial.Forget(player: Player)
	removeTrader(player)
end

return Tutorial
