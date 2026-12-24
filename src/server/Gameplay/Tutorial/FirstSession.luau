--!strict
-- The tutorial (docs/TUTORIAL.md). Part 1, farming: take a seed, plant 3, pull them, sell, buy a seed, open the
-- first egg. Part 2, straight after: the rival (Tutorial/RivalLesson): steal his golden crop, run, fight him.
-- The server decides every step from what the player's farm shows, and every gift is a saved flag set in the
-- same step as the gift, so leaving and coming back can never repeat one. The client only shows it.
-- After the end part 2 can be played again from Help: that runs beside the save (`replays`) and pays nothing.
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local FarmLand = require(game:GetService("ReplicatedStorage").Shared.Gameplay.FarmLand)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Clock = require(Gameplay.Data.Clock)
local Net = require(Gameplay.Net)
local Economy = require(Gameplay.Economy.Economy)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local Crops = require(Gameplay.Farming.Crops)
local Pets = require(Gameplay.Pets.Pets)
local Combat = require(Gameplay.Combat.Combat) :: any
local Rival = require(script.Parent.RivalLesson)
local Analytics = require(Gameplay.Analytics)
local Log = require(Gameplay.Log)

local Tutorial = {}
local T = Config.Tutorial

local STEP: { [string]: number } = {}
for i, s in ipairs(Config.TutorialSteps) do
	STEP[s.id] = i
end
local stepAt: { [Player]: number } = {} -- when the step began, or the last help (only for the Help button)
local replays: { [Player]: Bridge.TutorialData } = {}

-- The onboarding funnel: a step is logged when the player REACHES it, so its name says what they just did.
-- (1 to 6 had other meanings until 2026-12-24, so the new ones start at 11.)
local FUNNEL: { [string]: { any } } = {
	pick = { 11, "Started on the farm" },
	plant = { 12, "Took a seed in the hand" },
	pull = { 13, "Planted the first seeds" },
	sell = { 14, "Pulled the first crops" },
	shop = { 15, "Sold them" },
	egg = { 16, "Bought a seed" },
	steal = { 17, "Hatched the first egg" },
	run = { 18, "Took the rival's crop" },
	defend = { 19, "Carried it home" },
	fight = { 20, "Accepted the 1v1" },
}
local FUNNEL_FINISHED = 21

local function track(player: Player, step: number)
	local s = Config.TutorialSteps[step]
	local f = s and FUNNEL[s.id]
	if f and not replays[player] then
		Analytics.Onboarding(player, f[1], f[2])
	end
end

local function writable(player: Player): (Bridge.Profile?, Bridge.TutorialData?)
	local profile = Bridge.GetWritable(player)
	if not profile then
		return nil, nil
	end
	if profile.tutorial.done then
		return if replays[player] then profile else nil, replays[player]
	end
	return profile, profile.tutorial
end

function Tutorial.IsActive(player: Player): boolean
	local _, t = writable(player)
	return t ~= nil and t.step > 0
end

local function part(t: Bridge.TutorialData): number
	local s = Config.TutorialSteps[t.step]
	return if s then s.part else 1
end

------------------------------------------------------------------------------------------
-- State shown to the player
------------------------------------------------------------------------------------------
function Tutorial.State(player: Player): { [string]: any }
	local profile = Bridge.Get(player)
	local t = profile and (if profile.tutorial.done then replays[player] else profile.tutorial)
	if not profile or not t or t.step == 0 or Bridge.IsReadOnly(player) or not FarmPlots.PlotOf(player) then
		return { done = true } -- without a farm (a full server) there is nothing to teach: next visit
	end
	local s = Config.TutorialSteps[t.step]
	local text = s.text
	if s.id == "plant" then
		text = string.format("%s %d/%d", s.text, math.min(t.fastPlants, T.firstPlantCount), T.firstPlantCount)
	elseif s.id == "pull" then
		text = string.format("%s %d/%d", s.text, math.min(t.harvests, T.firstPlantCount), T.firstPlantCount)
	end
	return {
		done = false,
		part = s.part,
		step = s.order,
		total = T.parts[s.part],
		id = s.id,
		text = text,
		hint = s.hint,
		target = s.target,
		icon = s.icon,
		go = s.go,
		plotId = FarmPlots.PlotOf(player),
	}
end

function Tutorial.Push(player: Player)
	Net.Tutorial:FireClient(player, Tutorial.State(player))
	Net.MarkStateDirty(player)
end

------------------------------------------------------------------------------------------
-- Gifts: each once per player, ever
------------------------------------------------------------------------------------------
-- The Coins that are missing for the first egg.
local function eggCoins(player: Player, profile: Bridge.Profile, t: Bridge.TutorialData)
	if t.eggGift then
		return
	end
	t.eggGift = true
	local missing = Config.Eggs[Config.FirstEgg].price - profile.economy.coins
	if Pets.Count(profile) == 0 and missing > 0 then
		profile.economy.coins += missing
		Analytics.Coins(player, "Source", missing, profile.economy.coins, "Onboarding", "FirstEgg")
	end
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
end

local function seedCount(profile: Bridge.Profile): number
	local n = 0
	for _, k in pairs(profile.farming.seeds) do
		n += k
	end
	return n
end
local function rescueSeeds(player: Player, profile: Bridge.Profile)
	for cropId, n in pairs(Config.RescueSeeds) do
		profile.farming.seeds[cropId] = (profile.farming.seeds[cropId] or 0) + n
	end
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
end

-- The rival's crop goes into the bag.
local function payRival(player: Player, profile: Bridge.Profile)
	local t = profile.tutorial
	local c = Config.Rival.crop
	if t.rivalCrop and not t.rivalPaid then
		t.rivalPaid = Economy.AddCrop(player, c.crop, c.size, c.mutation, c.count)
		Bridge.MarkDirty(player)
	end
end

------------------------------------------------------------------------------------------
-- Steps
------------------------------------------------------------------------------------------
local function finish(player: Player, t: Bridge.TutorialData, why: string)
	local profile = Bridge.GetWritable(player)
	if not profile then
		return
	end
	local replay = replays[player] ~= nil
	local at = Config.TutorialSteps[t.step]
	Rival.Stop(player)
	payRival(player, profile)
	replays[player] = nil
	t.done = true
	profile.tutorial.done, profile.tutorial.farmDone = true, true
	Bridge.MarkDirty(player)
	task.spawn(Bridge.Save, player)
	Log.Info("Tutorial", "u%d finished the tutorial (%s)", player.UserId, why)
	if replay then
		Analytics.Event(player, "RivalReplay", 1, "End - " .. why)
	elseif why == "completed" then
		Analytics.Onboarding(player, FUNNEL_FINISHED, "Finished the tutorial")
	else
		-- a skip is not a funnel step (it would mark every earlier step as done): count it on its own
		Analytics.Event(player, "TutorialSkipped", 1, "Step - " .. (at and at.id or "none"))
	end
	local state = Tutorial.State(player)
	state.card = why == "completed" and not replay -- "what now?"
	Net.Tutorial:FireClient(player, state)
	Net.MarkStateDirty(player)
end

local function setStep(player: Player, profile: Bridge.Profile, t: Bridge.TutorialData, n: number)
	if t.step == n then
		return
	end
	local before = Config.TutorialSteps[t.step]
	t.step = n
	stepAt[player] = os.clock()
	Bridge.MarkDirty(player)
	Log.Info("Tutorial", "u%d reached step %d (%s)", player.UserId, n, Config.TutorialSteps[n].id)
	if not before or before.part < Config.TutorialSteps[n].part or Config.TutorialSteps[n].order > before.order then
		track(player, n)
	end
	if n == STEP.egg then
		eggCoins(player, profile, t)
	end
	Tutorial.Push(player)
end

-- Part 2 begins (or goes on after a rejoin).
local function startRival(player: Player, profile: Bridge.Profile, t: Bridge.TutorialData)
	setStep(player, profile, t, if t.rivalCrop then STEP.defend else STEP.steal)
	Rival.Begin(player, t.rivalCrop)
	Tutorial.Push(player)
end

local function endFarming(player: Player, profile: Bridge.Profile, t: Bridge.TutorialData)
	t.farmDone = true
	-- the first pet goes to work at once
	if #profile.pets.equipped == 0 and profile.pets.battle == "" then
		local id = next(profile.pets.owned)
		if id then
			Pets.Equip(player, id)
		end
	end
	startRival(player, profile, t)
	task.spawn(Bridge.Save, player)
end

-- The step a player in part 1 should be on now. Written so that no order of doing things leaves anybody
-- without a next step, and so that it never runs in a circle.
local function nextStep(player: Player, profile: Bridge.Profile, t: Bridge.TutorialData): number
	local farm = Crops.FarmSummary(player)
	local onFarm = farm.planted + farm.ready
	local seeds = seedCount(profile)
	local step = t.step
	if step == STEP.pick or step == STEP.plant then
		if t.fastPlants >= T.firstPlantCount or farm.free == 0 or (seeds == 0 and onFarm > 0) then
			return STEP.pull
		end
		return if Economy.HeldSeed(player) then STEP.plant else STEP.pick
	elseif step == STEP.pull or step == STEP.grow then
		return if t.harvests >= T.firstPlantCount or onFarm == 0 then STEP.sell else STEP.pull
	elseif step == STEP.sell then
		return if next(profile.economy.inventory) == nil then STEP.shop else step
	elseif step == STEP.shop then
		return if profile.economy.coins < Config.Crops[Config.FirstCrop].seedPrice then STEP.egg else step
	elseif step == STEP.home or step == STEP.loop or step == STEP.gift then -- saves of older versions
		return STEP.egg
	end
	return step
end

-- Moves the player on when their farm shows the current step is done.
function Tutorial.Evaluate(player: Player)
	for _ = 1, #Config.TutorialSteps do
		local profile, t = writable(player)
		if not profile or not t or t.step == 0 or part(t) ~= 1 then
			return
		end
		if t.step == STEP.egg and Pets.Count(profile) > 0 then
			endFarming(player, profile, t)
			return
		end
		local n = nextStep(player, profile, t)
		if n == t.step then
			return
		end
		setStep(player, profile, t, n)
	end
end

-- What happened in the rival's scene.
Rival.On = function(player: Player, what: string)
	local profile, t = writable(player)
	if not profile or not t or part(t) ~= 2 then
		return
	end
	if what == "taken" then
		setStep(player, profile, t, STEP.run)
	elseif what == "back" then
		setStep(player, profile, t, STEP.steal)
	elseif what == "home" then
		t.rivalCrop = true
		profile.tutorial.rivalCrop = true -- (paid at the end, or when they skip the rest)
		setStep(player, profile, t, STEP.defend)
		task.spawn(Bridge.Save, player)
	elseif what == "asked" then
		stepAt[player] = os.clock()
	elseif what == "fight" then
		setStep(player, profile, t, STEP.fight)
	elseif what == "over" then
		finish(player, t, "completed")
	end
end

------------------------------------------------------------------------------------------
-- Hooks called by the gameplay service
------------------------------------------------------------------------------------------
function Tutorial.OnJoin(player: Player)
	stepAt[player] = os.clock()
	local profile, t = writable(player)
	if not profile or not t or not FarmPlots.PlotOf(player) then
		Tutorial.Push(player)
		return
	end
	if t.step == 0 then
		t.step = STEP.pick
		Bridge.MarkDirty(player)
		track(player, STEP.pick)
	elseif t.step <= STEP.loop and t.giftGiven then
		finish(player, t, "older version") -- the older version was at its last step
		return
	end
	if part(t) == 2 then
		startRival(player, profile, t)
		return
	end
	if t.step == STEP.egg then
		eggCoins(player, profile, t)
	end
	Tutorial.Evaluate(player)
	Tutorial.Push(player)
end

-- First plantings ever grow fast. Called by Crops.TryPlant after every check has passed.
Crops.PlantSecondsOverride = function(player: Player): number?
	local profile = Bridge.GetWritable(player)
	local t = profile and profile.tutorial
	if t and not t.done and t.fastPlants < T.firstPlantCount then
		t.fastPlants += 1
		return T.firstPlantSeconds
	end
	return nil
end

local function touched(player: Player)
	Tutorial.Evaluate(player)
	if Tutorial.IsActive(player) then
		Tutorial.Push(player) -- the counter in the words
	end
end
function Tutorial.OnPlanted(player: Player)
	touched(player)
end
function Tutorial.OnHarvested(player: Player)
	local _, t = writable(player)
	if t and part(t) == 1 then
		t.harvests += 1
		Bridge.MarkDirty(player)
		touched(player)
	end
end

function Tutorial.OnBought(player: Player)
	local profile, t = writable(player)
	if profile and t and t.step == STEP.shop then
		setStep(player, profile, t, STEP.egg)
	end
end

-- Why seeds cannot be bought now (the Coins of the first egg are for the egg), or nil.
function Tutorial.BuyBlock(player: Player): string?
	local profile, t = writable(player)
	if profile and t and t.step == STEP.egg and Pets.Count(profile) == 0 and profile.economy.coins <= Config.Eggs[Config.FirstEgg].price then
		return "Keep your Coins for the egg!"
	end
	return nil
end

-- Skips the part the player is in. What they need to go on is given.  all: both parts, without gifts (tests).
function Tutorial.Skip(player: Player, all: boolean?)
	if not all and not Net.Allow(player, "tutorial") then
		return
	end
	local profile, t = writable(player)
	if not profile or not t then
		return
	end
	if all or part(t) == 2 then
		finish(player, t, "skipped")
		return
	end
	Analytics.Event(player, "TutorialSkipped", 1, "Step - " .. Config.TutorialSteps[t.step].id)
	eggCoins(player, profile, t)
	if seedCount(profile) == 0 then
		rescueSeeds(player, profile)
	end
	endFarming(player, profile, t)
end

-- "Play the rival lesson" in the Help book.
function Tutorial.Replay(player: Player)
	local profile = Bridge.GetWritable(player)
	if not Net.Allow(player, "tutorial") or not profile or not profile.tutorial.done or replays[player] or not FarmPlots.PlotOf(player) then
		return
	end
	if player:GetAttribute("CarryingFrom") ~= nil or player:GetAttribute("InDuel") or Combat.TravelBlock(player) then
		Net.Tell(player, "Finish what you are doing first.")
		return
	end
	local t = table.clone(profile.tutorial)
	t.done, t.step, t.rivalCrop = false, STEP.steal, false
	replays[player] = t
	stepAt[player] = os.clock()
	startRival(player, profile, t)
end

function Tutorial.OnDuelAnswer(player: Player, what: any, id: any): boolean
	return Rival.Answer(player, what, id)
end

------------------------------------------------------------------------------------------
-- Trips and "Help me!"
------------------------------------------------------------------------------------------
local pads: { [string]: BasePart } = {}
-- The place with this service's prompt ("SellAll", "OpenShop", "OpenEggs").
local function padOf(kind: string): BasePart?
	local known = pads[kind]
	if known and known:IsDescendantOf(workspace) then
		return known
	end
	local map = workspace:FindFirstChild("NightgardenMap")
	for _, d in ipairs(if map then map:GetDescendants() else {}) do
		if d:IsA("ProximityPrompt") and d:GetAttribute("GameplayService") == kind and d.Parent and d.Parent:IsA("BasePart") then
			pads[kind] = d.Parent :: BasePart
			return pads[kind]
		end
	end
	return nil
end

local function put(character: Model, at: Vector3, look: Vector3)
	character:PivotTo(CFrame.lookAt(at, Vector3.new(look.X, at.Y, look.Z)))
end
local function toPad(character: Model, kind: string)
	local pad = padOf(kind)
	if pad then
		put(character, (pad.CFrame * CFrame.new(0, 3, 4)).Position, pad.Position)
	end
end

-- go = the green button for a long way: only the trip. Otherwise Glim does the step with the player
-- (shown after a while without progress; not again and again).
function Tutorial.Help(player: Player, test: boolean?, go: boolean?)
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
	if player:GetAttribute("Downed") == true or player:GetAttribute("CarryingFrom") ~= nil or player:GetAttribute("InDuel") then
		return
	end
	local id = Config.TutorialSteps[t.step].id
	if go then
		if not Config.TutorialSteps[t.step].go then
			return
		end
	else
		if not test and os.clock() - (stepAt[player] or 0) < T.helpWaitSeconds then
			return
		end
		stepAt[player] = os.clock()
	end
	if id == "pick" then
		if seedCount(profile) == 0 then
			rescueSeeds(player, profile)
		end
		Economy.Hold(player, Economy.SeedToPlant(player))
	elseif id == "plant" then
		local seed, index = Economy.HeldSeed(player), Crops.FreeIndex(player)
		if seed and index then
			local x, z = FarmLand.Spot(index)
			local at = FarmLand.World(lot, x, z)
			if at then
				put(character, (at * CFrame.new(0, 3, 6)).Position, at.Position)
				if Crops.TryPlant(player, plotId, index, seed).ok then
					Tutorial.OnPlanted(player)
				end
			end
		end
	elseif id == "pull" then
		local now = Clock.Now()
		for key, tile in pairs(profile.farming.tiles) do
			if now >= tile.readyAt then
				local x, z = Crops.PlaceOf(tonumber(key) :: number, tile)
				local at = FarmLand.World(lot, x, z)
				if at then
					put(character, (at * CFrame.new(0, 3, -7)).Position, at.Position)
					if Crops.TryHarvest(player, plotId, tonumber(key)).ok then
						Tutorial.OnHarvested(player)
					end
				end
				return
			end
		end
	elseif id == "sell" then
		toPad(character, "SellAll")
		if not go then
			local sale = Economy.SellAll(player)
			if not sale.ok and sale.code == "nothing" then
				setStep(player, profile, t, STEP.shop) -- (only favourites left)
			end
		end
	elseif id == "shop" then
		toPad(character, "OpenShop")
		if go then
			Net.OpenPanel:FireClient(player, "Shop")
		elseif Economy.BuySeeds(player, Config.FirstCrop, 1).ok then
			Tutorial.OnBought(player)
		end
	elseif id == "egg" then
		toPad(character, "OpenEggs")
		if go then
			Net.OpenPanel:FireClient(player, "Eggs")
		else
			-- the first egg cannot fail: what is missing is paid in the same step as the hatch
			local price = Config.Eggs[Config.FirstEgg].price
			local had = profile.economy.coins
			if Pets.Count(profile) == 0 and had < price then
				profile.economy.coins = price
				if not Pets.Hatch(player, Config.FirstEgg).ok then
					profile.economy.coins = had
				end
			else
				Pets.Hatch(player, Config.FirstEgg)
			end
		end
	else
		Rival.Help(player, go)
	end
	Tutorial.Evaluate(player)
end

-- New players start on their own farm: on the path, looking at their first soil. In part 2 at the gate.
function Tutorial.PlaceOnFarm(player: Player, character: Model)
	local _, t = writable(player)
	local plotId = FarmPlots.PlotOf(player)
	local base = FarmLand.Base(if plotId then FarmPlots.GetLot(plotId) else nil)
	if not t or not base then
		return
	end
	local from, look = CFrame.new(-7, 4, -9), CFrame.new(-30, 4, -5)
	if part(t) == 2 then
		from, look = CFrame.new(0, 4, -34), CFrame.new(0, 4, -60)
	end
	character:PivotTo(CFrame.lookAt((base.CFrame * from).Position, (base.CFrame * look).Position))
end

-- What changes without planting, pulling or buying (a seed in the hand, a sale, a hatch, Coins spent
-- elsewhere) moves the player on too.
task.spawn(function()
	while true do
		task.wait(0.4)
		for player in pairs(stepAt) do
			local profile, t = writable(player)
			if profile and t and t.step > 0 and part(t) == 1 then
				local ok, err = pcall(function()
					if (t.step == STEP.pick or t.step == STEP.plant) and seedCount(profile) == 0 then
						local farm = Crops.FarmSummary(player)
						if farm.planted + farm.ready == 0 then
							rescueSeeds(player, profile)
						end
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
	Rival.Stop(player)
	stepAt[player] = nil
	replays[player] = nil
end

Tutorial.RivalDebug = Rival.Debug -- Studio tests only
return Tutorial
