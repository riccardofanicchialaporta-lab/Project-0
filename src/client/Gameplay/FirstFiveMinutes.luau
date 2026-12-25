--!strict
-- Stage 9A client: the Perfect Pull ring, the first-five-minutes guide (Glim the firefly,
-- an arrow, a path of light, at most 7 words at a time), the egg reveal, the mutation burst,
-- server messages. It reads the Easy pull, Low effects and Fewer flashes settings.
-- Display only: the server times every pull and decides every step and gift.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local SoundService = game:GetService("SoundService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local FarmLand = require(Shared:WaitForChild("FarmLand")) :: any
local Remotes = Shared:WaitForChild("Remotes")
local PullStart = Remotes:WaitForChild("PullStart") :: RemoteEvent
local PullRelease = Remotes:WaitForChild("PullRelease") :: RemoteEvent
local PullResult = Remotes:WaitForChild("PullResult") :: RemoteEvent
local TutorialRemote = Remotes:WaitForChild("Tutorial") :: RemoteEvent
local TutorialAction = Remotes:WaitForChild("TutorialAction") :: RemoteEvent
local RevealRemote = Remotes:WaitForChild("Reveal") :: RemoteEvent
local SetSetting = Remotes:WaitForChild("SetSetting") :: RemoteEvent
local PetHatched = Remotes:WaitForChild("PetHatched") :: RemoteEvent
local FightScreen = require(script.Parent:WaitForChild("Combat"):WaitForChild("FightScreen"))
local ClientSettings = require(script.Parent:WaitForChild("ClientSettings"))
local HatchScene = require(script.Parent:WaitForChild("HatchScene"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local UiKit = require(script.Parent:WaitForChild("UiKit")) :: any
local Icons = require(script.Parent:WaitForChild("Icons")) :: any
local HowTo = require(script.Parent:WaitForChild("HowTo")) :: any
local SeedShop = require(script.Parent:WaitForChild("SeedShop")) :: any
local PetAction = Remotes:WaitForChild("PetAction") :: RemoteEvent

local M = {}

local ctx: any = nil
local settings = { easyPull = false, lowEffects = false, seenReveal = false, duelOffers = true }
local tutorial: any = { done = true }
local tutorialChangedAt = 0 -- later lessons wait a little after the first session ends
local startedAt = os.clock()
local revealing = false -- a hatch has the screen

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	return ctx.make(className, props, parent)
end

local function circle(parent: Instance)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, parent)
end

local function rarityColor(r: string): Color3
	return ctx.rarityColor(r)
end

------------------------------------------------------------------------------------------
-- Perfect Pull ring (SUCCESS_PLAN A2)
------------------------------------------------------------------------------------------
local P = Config.Pull
local pullFrom, pullTo = P.perfectFrom, P.perfectTo -- Stage 22: the server widens it (Steady Pull)
local pullsSeen = 0
local holding: { prompt: ProximityPrompt, tile: BasePart, t0: number, gui: BillboardGui }? = nil

local function tileOfPrompt(prompt: ProximityPrompt): BasePart?
	local tile = prompt.Parent
	if prompt.Name == "HarvestPrompt" and tile and tile:IsA("BasePart") and tile:GetAttribute("TileIndex") then
		return tile
	end
	return nil
end

local function ringGui(tile: BasePart): BillboardGui
	local bb = make("BillboardGui", {
		Name = "PullRing",
		Adornee = tile,
		Size = UDim2.fromScale(7, 7),
		StudsOffset = Vector3.new(0, 3, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
	}, ctx.gui.Parent)
	local glow = make("Frame", { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 }, bb)
	circle(glow)
	make("UIStroke", { Name = "S", Thickness = 7, Color = Color3.fromRGB(255, 220, 90), Transparency = 0.55 }, glow)
	local ring = make("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, bb)
	circle(ring)
	make("UIStroke", { Name = "S", Thickness = 4, Color = Color3.new(1, 1, 1), Transparency = 0.1 }, ring)
	if pullsSeen < 10 and not settings.easyPull then
		make("TextLabel", {
			Name = "Tip",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.new(2, 0, 0.22, 0),
			BackgroundTransparency = 1,
			TextColor3 = Color3.new(1, 1, 1),
			TextStrokeTransparency = 0.2,
			TextScaled = true,
			Font = Enum.Font.GothamBold,
			Text = "Let go in the glow!",
		}, bb)
	end
	return bb
end

local function stopHolding(send: boolean)
	local h = holding
	if not h then
		return
	end
	holding = nil
	h.gui:Destroy()
	if send then
		PullRelease:FireServer(h.tile:GetAttribute("PlotId"), h.tile:GetAttribute("TileIndex"))
	end
end

ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	local tile = tileOfPrompt(prompt)
	if not tile then
		return
	end
	stopHolding(false)
	pullsSeen += 1
	PullStart:FireServer(tile:GetAttribute("PlotId"), tile:GetAttribute("TileIndex"))
	holding = { prompt = prompt, tile = tile, t0 = os.clock(), gui = ringGui(tile) }
end)

ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
	if holding and holding.prompt == prompt then
		stopHolding(true)
	end
end)

RunService.RenderStepped:Connect(function()
	local h = holding
	if not h then
		return
	end
	local t = os.clock() - h.t0
	local ring = h.gui:FindFirstChild("Ring") :: Frame?
	local glow = h.gui:FindFirstChild("Glow") :: Frame?
	if ring and glow then
		local scale = math.max(0.2, 1 - 0.5 * t / P.ringSeconds)
		ring.Size = UDim2.fromScale(scale, scale)
		local inside = t >= pullFrom and t <= pullTo
		local stroke = glow:FindFirstChild("S") :: UIStroke
		stroke.Transparency = inside and 0 or 0.55
		stroke.Thickness = inside and 12 or 7
		ring.Visible = not settings.easyPull
	end
end)

PullResult.OnClientEvent:Connect(function(r)
	if type(r) ~= "table" then
		return
	end
	if r.tug then
		ctx.floatText(string.format("Pull %d of %d!", r.tug, r.tugPulls or P.tugPulls), Color3.fromRGB(255, 230, 150))
		Sounds.Play("pull", 0.9 + 0.15 * r.tug)
		return
	end
	if r.perfect then
		local streak = tonumber(r.streak) or 1
		ctx.floatText(streak > 1 and string.format("PERFECT! x%d", streak) or "PERFECT!", Color3.fromRGB(255, 220, 60))
		Sounds.Play("perfect", 0.94 + 0.08 * math.min(streak, 7))
	end
end)

------------------------------------------------------------------------------------------
-- Guide (TUTORIAL.md section 4): one thin line at the top with a moving picture of the key, a few words and
-- dots; Glim, an arrow and a path of light in the world; Skip beside it, always.
------------------------------------------------------------------------------------------
local T = Config.Tutorial
local NEAR = { ripe = 11, market = 11, shop = 11, eggs = 11, empty = 15, rival = 11 } -- studs: here the next key can be pressed
local guide: Frame
local guideText: TextLabel
local guidePop: UIScale
local guideIcon: any
local howTo: any
local howBox: Frame
local hintText: TextLabel
local skipButton: TextButton
local helpButton: TextButton
local goButton: TextButton
local goText = ""
local stepDots: { Frame } = {}
local barArrow: any
local glim: Model? = nil
local glimAt = CFrame.identity
local arrow: BillboardGui? = nil
local arrowAnchor: Part? = nil
local pathBeam: Beam? = nil
local stuckSince = 0
local bestDistance = math.huge
local shownWords = ""
local fightSince = 0
local lessonTarget: { kind: string, untilAt: number }? = nil -- a later lesson shows its place for a while

local face: (string?) -> ()
local distance: (Vector3?) -> number
local placeOf: (string?) -> Vector3?

local function buildGuide()
	guide = make("Frame", { Name = "Guide", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(0, 150), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Visible = false, ZIndex = 14 }, ctx.gui)
	guide:SetAttribute("Skip", true)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, guide)
	local main = make("Frame", { Name = "Main", Size = UDim2.new(0, 200, 1, 0), BackgroundTransparency = 1, LayoutOrder = 1 }, guide)
	local card = make("Frame", { Name = "Card", Size = UDim2.fromOffset(0, 50), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = UiKit.INK, BackgroundTransparency = 0.12, Active = true, ZIndex = 14 }, main) -- Active: a click on it is not a punch
	UiKit.Round(card, 12)
	make("UIStroke", { Color = UiKit.LINE, Thickness = 1 }, card)
	guidePop = make("UIScale", {}, card)
	local row = make("Frame", { Name = "Row", Size = UDim2.fromOffset(0, 44), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, ZIndex = 14 }, card)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 16) }, row)
	howBox = make("Frame", { Name = "How", Size = UDim2.fromOffset(72, 40), BackgroundTransparency = 1, LayoutOrder = 1, Visible = false, ZIndex = 14 }, row)
	howTo = HowTo.Make(howBox, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 14 })
	make("UIScale", { Scale = 0.58 }, howTo.frame)
	guideIcon = Icons.Make(row, "sprout", { Size = UDim2.fromOffset(38, 38), LayoutOrder = 2, ZIndex = 15 })
	guideText = UiKit.Text(row, "", 24, { Name = "Words", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 3, ZIndex = 15 }, true)
	local dots = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(120, 4), BackgroundTransparency = 1, ZIndex = 14 }, card)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 4) }, dots)
	for i = 1, math.max(table.unpack(T.parts)) do
		local d = make("Frame", { Name = "Dot" .. i, Size = UDim2.fromOffset(14, 4), BackgroundColor3 = UiKit.LINE, ZIndex = 15 }, dots)
		UiKit.Round(d, 2)
		stepDots[i] = d
	end
	hintText = UiKit.Text(main, "", 17, { Name = "Hint", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 54), Size = UDim2.fromOffset(340, 22), TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 14 })
	-- long ways are a button, never a walk; the same place offers help to somebody who is stuck
	goButton = UiKit.Button(main, " ", UiKit.GREEN, { Name = "Go", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.fromOffset(250, 48), Visible = false }, function()
		TutorialAction:FireServer("go")
	end)
	helpButton = UiKit.Button(main, "Help me!", UiKit.GREEN, { Name = "Help", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 80), Size = UDim2.fromOffset(150, 44), Visible = false }, function()
		helpButton.Visible = false
		stuckSince = os.clock()
		TutorialAction:FireServer("help")
	end)
	skipButton = make("TextButton", { Name = "Skip", LayoutOrder = 2, Size = UDim2.fromOffset(62, 50), BackgroundColor3 = UiKit.INK, BackgroundTransparency = 0.35, TextColor3 = UiKit.SOFT, FontFace = UiKit.BODY, TextSize = 18, Text = "Skip", AutoButtonColor = true, ZIndex = 14 }, guide)
	UiKit.Round(skipButton, 12)
	local askedAt = -math.huge
	skipButton.Activated:Connect(function()
		if os.clock() - askedAt < 3 then
			askedAt = -math.huge
			skipButton.Text, skipButton.TextColor3 = "Skip", UiKit.SOFT
			TutorialAction:FireServer("skip")
			return
		end
		local now = os.clock()
		askedAt = now
		skipButton.Text, skipButton.TextColor3 = "Sure?", UiKit.WHITE
		task.delay(3, function()
			if askedAt == now then
				skipButton.Text, skipButton.TextColor3 = "Skip", UiKit.SOFT
			end
		end)
	end)
	barArrow = Icons.Make(ctx.gui, "down", { Name = "BarArrow", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(46, 46), Visible = false, ZIndex = 16 })
	local function fit()
		guide:FindFirstChildOfClass("UIScale").Scale = math.clamp((ctx.gui.AbsoluteSize.X - 150) / 420, 0.7, 1)
	end
	local whole = make("UIScale", {}, guide)
	fit()
	-- Skip stands beside the card, whatever is shown under it
	local function wide()
		main.Size = UDim2.new(0, card.AbsoluteSize.X * 50 / math.max(1, card.AbsoluteSize.Y), 1, 0) -- (the card is 50 high: every UIScale is in it)
	end
	card:GetPropertyChangedSignal("AbsoluteSize"):Connect(wide)
	wide()
	ctx.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
end

local function servicePad(name: string): BasePart?
	local map = workspace:FindFirstChild("NightgardenMap")
	if not map then
		return nil
	end
	for _, group in ipairs({ map:FindFirstChild("ServiceRow"), map:FindFirstChild("MarketSquare") }) do
		local stall = group and group:FindFirstChild(name)
		local pad = stall and stall:FindFirstChild("ServicePoint_Reserved")
		if pad and pad:IsA("BasePart") then
			return pad
		end
	end
	return nil
end
-- the one Sell stall, whatever it is called
local function sellPad(): BasePart?
	local map = workspace:FindFirstChild("NightgardenMap")
	local square = map and map:FindFirstChild("MarketSquare")
	for _, stall in ipairs(if square then square:GetChildren() else {}) do
		local pad = stall:FindFirstChild("ServicePoint_Reserved")
		if pad and pad:IsA("BasePart") then
			return pad
		end
	end
	return nil
end

-- What the current lesson points at ("ripe", "empty", "market", ...), or nil after the tutorial.
function M.Target(): string?
	return if tutorial.done then nil else tutorial.target
end

local CollectionService = game:GetService("CollectionService")
-- Something of the rival's lesson that belongs to me ("RivalFarm" or the rival himself).
local function lessonModel(name: string): Model?
	for _, m in ipairs(CollectionService:GetTagged("LessonOnly")) do
		if m.Name == name and m:GetAttribute("LessonFor") == player.UserId and m:IsDescendantOf(workspace) then
			return m :: Model
		end
	end
	return nil
end
-- Other players' lessons are not on this screen.
local function hideOthers(m: Instance)
	task.defer(function()
		local id = m:GetAttribute("LessonFor")
		if id and id ~= player.UserId then
			m:Destroy()
		end
	end)
end
CollectionService:GetInstanceAddedSignal("LessonOnly"):Connect(hideOthers)
for _, m in ipairs(CollectionService:GetTagged("LessonOnly")) do
	hideOthers(m)
end

local known: { [string]: Vector3 } = {} -- far parts may not be on this device yet: the last known place stays
-- Where the current step wants the player to go (a world position), or nil.
function placeOf(kind: string?): Vector3?
	if kind == "eggs" or kind == "shop" or kind == "market" then
		local pad = if kind == "market" then sellPad() else servicePad(if kind == "eggs" then "EggPetShop" else "SeedShop")
		known[kind] = if pad then pad.Position else known[kind]
		return known[kind] or Vector3.new(0, 4, 0) -- the plaza is in the middle of the map
	elseif kind == "rival" then
		local farm = lessonModel("RivalFarm")
		local star = farm and farm:FindFirstChild("Star")
		if star and star:IsA("BasePart") then
			known.rival = star.Position
		elseif not known.rival then -- too far to be on this device: his place across the road
			local lot = ctx.myLot()
			local at = lot and FarmLand.World(lot, 0, Config.Rival.z)
			return at and at.Position
		end
		return known.rival
	elseif kind == "rusty" then
		local him = lessonModel(Config.Rival.name)
		return him and him.PrimaryPart and him.PrimaryPart.Position
	elseif kind == "bar" or kind == "none" then
		return nil
	end
	local lot = ctx.myLot()
	if not lot then
		return nil
	end
	if kind == "home" then
		local at = FarmLand.World(lot, 0, -28)
		return at and at.Position
	elseif kind == "sign" then
		local bed = FarmLand.startBeds + 1
		local open = lot:GetAttribute("Beds")
		local x, z = FarmLand.BedCentre(math.min(FarmLand.beds, (open or bed - 1) + 1))
		local at = FarmLand.World(lot, (if x < 0 then -1 else 1) * 12.6, z - 9)
		return at and at.Position
	end
	local tiles = lot:FindFirstChild("PlantingTiles")
	if not tiles then
		return nil
	end
	local taken, best, bestFar = {}, nil, math.huge
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	for _, t in ipairs(tiles:GetChildren()) do
		local x, z = t:GetAttribute("X"), t:GetAttribute("Z")
		if x and z then
			table.insert(taken, { x = x, z = z })
			local far = if root then (root.Position - t.Position).Magnitude else 0
			local ready = t:GetAttribute("Ready") == true
			local size = t:GetAttribute("SizeId")
			if (kind == "growing" or (kind == "ripe" and ready) or (kind == "giant" and ready and (size == "Giant" or size == "Colossal")) or (kind == "pillar" and t:FindFirstChild("Lightpillar"))) and far < bestFar then
				best, bestFar = t.Position, far
			end
		end
	end
	if kind == "empty" then -- free soil nearest to the player, else the usual first place (D-130)
		local sx, sz = FarmLand.Spot(3)
		if root and FarmLand.Outside(lot, root.Position) <= 0 then
			sx, sz = FarmLand.Local(lot, root.Position)
		end
		local x, z = FarmLand.Nearest(sx, sz, lot:GetAttribute("Beds") or FarmLand.startBeds, taken, 70)
		local at = x and FarmLand.World(lot, x, z)
		return at and at.Position
	end
	return best
end

-- Glim: a small square firefly with two wings
local function ensureGlim(): Model
	if glim and glim.Parent then
		return glim
	end
	local g = Instance.new("Model")
	g.Name = "Glim"
	local function part(name: string, size: Vector3, color: Color3, material: Enum.Material, t: number?): Part
		return make("Part", { Name = name, Size = size, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = material, Color = color, Transparency = t or 0 }, g)
	end
	local body = part("Body", Vector3.new(0.75, 0.75, 0.75), Color3.fromRGB(255, 226, 84), Enum.Material.Neon)
	part("EyeL", Vector3.new(0.14, 0.26, 0.06), UiKit.INK, Enum.Material.SmoothPlastic)
	part("EyeR", Vector3.new(0.14, 0.26, 0.06), UiKit.INK, Enum.Material.SmoothPlastic)
	part("WingL", Vector3.new(0.7, 0.07, 0.48), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 0.25)
	part("WingR", Vector3.new(0.7, 0.07, 0.48), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 0.25)
	make("PointLight", { Brightness = 1.6, Range = 9, Color = Color3.fromRGB(255, 232, 140) }, body)
	g.Parent = workspace
	glim = g
	return g
end

local function poseGlim(at: CFrame, t: number)
	local g = ensureGlim() :: any
	g.Body.CFrame = at
	g.EyeL.CFrame = at * CFrame.new(-0.18, 0.05, -0.39)
	g.EyeR.CFrame = at * CFrame.new(0.18, 0.05, -0.39)
	local flap = math.sin(t * 26) * 0.6
	g.WingL.CFrame = at * CFrame.new(-0.36, 0.32, 0.12) * CFrame.Angles(0, 0, -0.35 - flap) * CFrame.new(-0.31, 0, 0)
	g.WingR.CFrame = at * CFrame.new(0.36, 0.32, 0.12) * CFrame.Angles(0, 0, 0.35 + flap) * CFrame.new(0.31, 0, 0)
end

local function clearMarkers()
	if glim then
		glim:Destroy()
		glim = nil
	end
	if arrow then
		arrow:Destroy()
		arrow = nil
	end
	if arrowAnchor then
		arrowAnchor:Destroy()
		arrowAnchor = nil
	end
	if pathBeam then
		local a1 = pathBeam.Attachment1
		pathBeam:Destroy()
		pathBeam = nil
		if a1 then
			a1:Destroy()
		end
	end
end

function distance(target: Vector3?): number
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not target or not root then
		return 0
	end
	return ((target - root.Position) * Vector3.new(1, 0, 1)).Magnitude
end

-- What to press in the 1v1, one after the other.
local FIGHT_TIPS = {
	{ how = "strike", text = "Punch him!", seconds = 7 },
	{ how = "pet", text = "Use your pet!", seconds = 9 },
	{ how = "block", text = "Hold to block!", seconds = 7 },
}
-- The picture for this very moment: what to press when it is in reach, else what it is about.
local function moment(far: number, open: boolean): string
	local kind = tutorial.target
	if kind == "bar" then
		return "take"
	elseif kind == "ripe" then
		return if far <= NEAR.ripe and placeOf("ripe") then "hold" else "none"
	elseif kind == "home" then
		return "strike"
	elseif kind == "none" or far > (NEAR[kind] or 11) or not placeOf(kind) then
		return "none"
	end
	return if kind == "rival" then "hold" elseif open then "tap" else "press"
end

-- The egg shop is open: an arrow over the button of the first egg.
local eggArrow: any = nil
local function pointAtHatch(show: boolean)
	local menu = show and player.PlayerGui:FindFirstChild("PetMenuGui")
	local egg = menu and menu:FindFirstChild(Config.FirstEgg, true)
	local button = egg and egg:FindFirstChild("Hatch", true)
	if not button then
		if eggArrow then
			eggArrow:Destroy()
			eggArrow = nil
		end
		return
	end
	if not eggArrow or eggArrow.Parent ~= button.Parent then
		if eggArrow then
			eggArrow:Destroy()
		end
		eggArrow = Icons.Make(button.Parent, "down", { Name = "FirstEggArrow", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(64, 64), ZIndex = 40 })
	end
	local x = button.Position.X.Scale + (0.5 - button.AnchorPoint.X) * button.Size.X.Scale
	local xo = button.Position.X.Offset + (0.5 - button.AnchorPoint.X) * button.Size.X.Offset
	local y = button.Position.Y.Scale - button.AnchorPoint.Y * button.Size.Y.Scale
	local yo = button.Position.Y.Offset - button.AnchorPoint.Y * button.Size.Y.Offset
	eggArrow.Position = UDim2.new(x, xo, y, yo - 2 - math.abs(math.sin(os.clock() * 4)) * 10)
end

local function drawGuide()
	local far = distance(placeOf(tutorial.target))
	local shop = SeedShop.IsOpen()
	local open = shop or player:GetAttribute("PanelOpen") == true
	local how, words = moment(far, open), tutorial.text
	if tutorial.id == "pull" and not placeOf("ripe") then
		words = "They grow fast. Wait!"
	elseif tutorial.id == "fight" then
		words = "Beat Rusty!"
		if FightScreen.Fighting() or player:GetAttribute("InDuel") then
			local t = os.clock() - fightSince
			for _, tip in ipairs(FIGHT_TIPS) do
				if t < tip.seconds then
					how, words = tip.how, tip.text
					break
				end
				t -= tip.seconds
			end
		end
	end
	if words ~= shownWords then
		shownWords = words
		guideText.Text = words
		guidePop.Scale = 1.08
		UiKit.Tween(guidePop, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	howTo.Show(how)
	howBox.Visible = how ~= "none"
	howBox.Size = UDim2.fromOffset(if how == "hold" then 76 else 40, 40)
	guideIcon.Visible = how == "none"
	Icons.Set(guideIcon, tutorial.icon or "sprout")
	local stuck = os.clock() - stuckSince
	local duel = player:GetAttribute("InDuel") == true
	local go = tutorial.go ~= nil and far > T.goStuds and not open and not duel
	if go and goText ~= tutorial.go then
		goText = tutorial.go
		local label = goButton:FindFirstChild("Label", true)
		if label and label:IsA("TextLabel") then
			label.Text, label.TextSize = goText, 19
		end
	end
	if go and not goButton.Visible and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = goButton
	end
	goButton.Visible = go
	helpButton.Visible = stuck > T.helpButtonSeconds and not go and not duel and tutorial.id ~= "fight" and not (tutorial.id == "pull" and not placeOf("ripe"))
	hintText.Text = tutorial.hint or ""
	hintText.Visible = hintText.Text ~= "" and stuck > T.stuckHintSeconds and not go and not duel
	-- a hatch has the whole screen; the shops have their own light
	local eggs = tutorial.id == "egg" and open
	guide.Visible = not revealing and player:GetAttribute("HatchScene") == nil and player:GetAttribute("PopupOpen") ~= true and not shop and not eggs
	pointAtHatch(eggs and player:GetAttribute("HatchScene") == nil)
	-- in a fight his health bar (and the time of a 1v1) are at the top: just below them
	local y = if duel then 98 elseif tutorial.id == "run" and FightScreen.Fighting() then 52 else 8
	-- phone: the Bag and Pets tiles stand beside the Coins at the top left, so the line moves over
	local push = 0
	local side = ctx.gui.AbsoluteSize.Y < 500 and ctx.gui:FindFirstChild("SideRow")
	if side and guide.Visible then
		local left = ctx.gui.AbsolutePosition.X + (ctx.gui.AbsoluteSize.X - guide.AbsoluteSize.X) / 2
		for _, tile in ipairs(side:GetDescendants()) do
			if tile:IsA("GuiButton") and tile.Visible then
				push = math.max(push, tile.AbsolutePosition.X + tile.AbsoluteSize.X + 8 - left)
			end
		end
		local whole = ctx.gui:FindFirstChildOfClass("UIScale")
		push /= if whole then math.max(0.1, whole.Scale) else 1
	end
	guide.Position = UDim2.new(0.5, push, 0, y)
	-- the first seed on the bar
	local bar = ctx.gui:FindFirstChild("SeedBar")
	local first = bar and bar:FindFirstChild("Place1")
	local show = tutorial.target == "bar" and guide.Visible and first ~= nil and bar.Visible and first.Visible
	barArrow.Visible = show
	if show then
		local s = math.max(0.01, bar.AbsoluteSize.Y / math.max(1, bar.Size.Y.Offset))
		local origin = ctx.gui.AbsolutePosition
		barArrow.Position = UDim2.fromOffset((first.AbsolutePosition.X + first.AbsoluteSize.X / 2 - origin.X) / s, (first.AbsolutePosition.Y - origin.Y) / s - 2 - math.abs(math.sin(os.clock() * 4)) * 8)
	end
end

-- The card at the very end: what to do now.
local function endCard()
	local pop = UiKit.Popup("TutorialDone", 520, 400, UiKit.GREEN, 1)
	UiKit.Text(pop.window, "You are ready!", 34, { Position = UDim2.fromOffset(24, 14), Size = UDim2.new(1, -48, 0, 46), TextXAlignment = Enum.TextXAlignment.Center }, true)
	for i, w in ipairs({ { "sprout", "Grow and sell crops" }, { "field", "Open more land" }, { "egg", "Hatch better pets" }, { "arena", "Fight in the Arena" } }) do
		local row = make("Frame", { Position = UDim2.fromOffset(28, 88 + (i - 1) * 54), Size = UDim2.new(1, -56, 0, 48), BackgroundColor3 = UiKit.CARD }, pop.window)
		UiKit.Round(row, 10)
		Icons.Make(row, w[1], { Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(40, 40) })
		UiKit.Text(row, w[2], 21, { Position = UDim2.fromOffset(66, 0), Size = UDim2.new(1, -76, 1, 0) })
	end
	local close = UiKit.Button(pop.window, "Let's go!", UiKit.GREEN, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(240, 58) }, function()
		GuiService.SelectedObject = nil
		pop.root.Visible = false
		task.delay(0.5, function()
			pop.root:Destroy()
		end)
	end)
	pop.root.Visible = true
	Sounds.Play("win", nil, 0.5)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = close
	end
end

-- The camera stands behind the player and looks at the place: the very first picture, and after a trip.
function face(kind: string?)
	for _ = 1, 40 do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local at = if kind then placeOf(kind) else root and root.Position + root.CFrame.LookVector * 10
		local cam = workspace.CurrentCamera
		if root and at and cam then
			task.wait(if kind then 0.4 else 0) -- the spawn has put its own camera first
			local way = (at - root.Position) * Vector3.new(1, 0, 1)
			if way.Magnitude > 1 then
				cam.CFrame = CFrame.lookAt(root.Position - way.Unit * 12 + Vector3.new(0, 6.5, 0), root.Position + way.Unit * 6)
			end
			return
		end
		task.wait(0.15)
	end
end

local function showTutorial(state: any)
	local before = tutorial
	if not state.done and (state.id == "pick" and before.id ~= "pick") then
		task.spawn(face, "empty")
	elseif not state.done and state.id == "defend" and before.id == "run" then
		Sounds.Play("harvest")
	end
	tutorial = state
	tutorialChangedAt = os.clock()
	if not guideText then
		buildGuide()
	end
	if before.id == "shop" and state.id == "egg" then
		task.delay(0.6, SeedShop.Close) -- bought: the window has done its job
	end
	player:SetAttribute("InTutorial", if state.done then nil else true)
	pointAtHatch(false)
	if before.id == "egg" and state.id == "steal" and ctx.closePanels then
		task.spawn(function() -- hatched: the egg shop has done its job too, once the hatch is over
			local quiet = 0
			for _ = 1, 400 do
				quiet = if player:GetAttribute("HatchScene") == nil and not revealing then quiet + 1 else 0
				if quiet >= 5 then
					break
				end
				task.wait(0.15)
			end
			if tutorial.id == "steal" then
				ctx.closePanels()
			end
		end)
	end
	if state.done then
		guide.Visible, barArrow.Visible = false, false
		clearMarkers()
		if state.card then
			task.delay(1, function()
				FightScreen.After("tutorialDone", endCard)
			end)
		end
		return
	end
	if before.id ~= state.id or before.target ~= state.target then
		stuckSince, bestDistance = os.clock(), math.huge
		if state.id == "fight" then
			fightSince = os.clock() + 4 -- (after the countdown)
		end
		Sounds.Play("lesson")
	elseif before.text ~= state.text then
		stuckSince = os.clock() -- one more planted or pulled
	end
	for i, d in ipairs(stepDots) do
		d.Visible = i <= (state.total or 6)
		d.BackgroundColor3 = if i < state.step then UiKit.GREEN elseif i == state.step then UiKit.GOLD else UiKit.LINE
	end
	drawGuide()
end

TutorialRemote.OnClientEvent:Connect(function(state)
	if type(state) == "table" and ctx then
		showTutorial(state)
	end
end)

task.spawn(function()
	while true do
		task.wait(0.15)
		if ctx and tutorial.done == false then
			local far = distance(placeOf(tutorial.target))
			if far < bestDistance - 8 then -- still walking the right way: not stuck
				bestDistance, stuckSince = far, os.clock()
			end
			local ok, err = pcall(drawGuide)
			if not ok then
				warn("[Guide] " .. tostring(err))
				task.wait(2)
			end
		end
	end
end)

-- Markers follow the target every frame (a few parts, only while there is something to show).
RunService.Heartbeat:Connect(function(dt)
	if not ctx then
		return
	end
	local kind = nil
	if tutorial.done == false then
		kind = tutorial.target
	elseif lessonTarget then
		if os.clock() > lessonTarget.untilAt or FightScreen.Fighting() then
			lessonTarget = nil
		else
			kind = lessonTarget.kind
		end
	end
	if not kind then
		if glim or arrow then
			clearMarkers()
		end
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local target = placeOf(kind)
	local t = os.clock()
	if lessonTarget and target and (target - root.Position).Magnitude < 14 then
		lessonTarget.untilAt = math.min(lessonTarget.untilAt, t + 2) -- arrived
	end
	local stuck = t - stuckSince
	local goal: Vector3
	if target then
		local toTarget = target - root.Position
		local flat = Vector3.new(toTarget.X, 0, toTarget.Z)
		if flat.Magnitude > 14 and (stuck < T.stuckHelpSeconds or stuck % 6 < 3) then
			goal = root.Position + flat.Unit * 7 + Vector3.new(0, 3, 0) -- leads the way
		else
			goal = target + Vector3.new(0, 4.5, 0) -- waits over the target
		end
	else
		goal = root.Position + root.CFrame.RightVector * 3 + Vector3.new(0, 3, 0)
	end
	goal += Vector3.new(0, math.sin(t * 3) * 0.4, 0)
	if not glim then
		glimAt = CFrame.new(root.Position + Vector3.new(0, 8, 0))
	end
	local at = glimAt.Position:Lerp(goal, 1 - math.exp(-7 * dt))
	local face = Vector3.new(root.Position.X, at.Y, root.Position.Z)
	glimAt = if (face - at).Magnitude > 0.5 then CFrame.lookAt(at, face) else CFrame.new(at)
	poseGlim(glimAt, t)
	if target then
		if not arrow then
			arrowAnchor = make("Part", { Name = "GuideArrowAnchor", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2) }, workspace)
			arrow = make("BillboardGui", { Name = "GuideArrow", Size = UDim2.new(2, 34, 2, 34), AlwaysOnTop = true, LightInfluence = 0, Adornee = arrowAnchor }, ctx.gui.Parent)
			Icons.Make(arrow, "down", { Size = UDim2.fromScale(1, 1) })
		end
		local a = arrow :: BillboardGui
		if arrowAnchor then
			arrowAnchor.Position = target + Vector3.new(0, (if kind == "ripe" or kind == "giant" then 11 elseif kind == "rival" or kind == "rusty" then 8 else 6) + math.abs(math.sin(t * 4)) * 1.5, 0)
		end
		a.Enabled = true
		-- path of light while the target is far away
		if (target - root.Position).Magnitude > 22 then
			if not pathBeam then
				local a0 = root:FindFirstChild("GuideFrom") or make("Attachment", { Name = "GuideFrom", Position = Vector3.new(0, -2.4, 0) }, root)
				local a1 = make("Attachment", { Name = "GuideTo", WorldPosition = target }, workspace.Terrain)
				pathBeam = make("Beam", {
					Attachment0 = a0,
					Attachment1 = a1,
					Color = ColorSequence.new(Color3.fromRGB(255, 214, 64)),
					Transparency = NumberSequence.new(0.2, 0.6),
					Width0 = 1.6,
					Width1 = 1.6,
					FaceCamera = true,
					LightEmission = 0.7,
				}, workspace.Terrain)
			end
			local b = pathBeam :: Beam
			if not b.Attachment0 or not (b.Attachment0 :: Attachment):IsDescendantOf(root) then
				b.Attachment0 = root:FindFirstChild("GuideFrom") or make("Attachment", { Name = "GuideFrom", Position = Vector3.new(0, -2.4, 0) }, root)
			end
			if b.Attachment1 then
				(b.Attachment1 :: Attachment).WorldPosition = target
			end
			b.Enabled = true
		elseif pathBeam then
			pathBeam.Enabled = false
		end
	else
		if arrow then
			arrow.Enabled = false
		end
		if pathBeam then
			pathBeam.Enabled = false
		end
	end
end)

------------------------------------------------------------------------------------------
-- Egg reveal (SUCCESS_PLAN A3): the 3D scene of HatchScene, one at a time.
------------------------------------------------------------------------------------------
local closeReveal: (() -> ())? = nil
local revealInfo: any = nil
local lastRevealEnd = -math.huge
local pendingReveals: { any } = {} -- hatches that came in while one was showing (D-111)
local queueReveal: (info: any) -> ()
local coinsNow: number? = nil -- from the last state, for the Again button

-- D-123: the 3D hatching scene (HatchScene). Returns the seconds it needs the screen.
local function reveal(info: any): number
	revealing = true
	revealInfo = info
	local scene = HatchScene.Play(info, {
		low = settings.lowEffects,
		reduceFlashing = ClientSettings.Get("reduceFlashing") == true,
		shake = ClientSettings.Get("cameraShake") ~= false,
		skip = settings.seenReveal, -- the first one ever plays to the end
		quick = settings.seenReveal and os.clock() - lastRevealEnd < 4,
		rarityColor = rarityColor,
		coins = function(): number?
			return coinsNow
		end,
		again = function(eggId: string)
			PetAction:FireServer("hatch", eggId)
		end,
		closed = function()
			revealing = false
			closeReveal = nil
			lastRevealEnd = os.clock()
			local nextInfo = table.remove(pendingReveals, 1)
			if nextInfo then
				task.defer(queueReveal, nextInfo)
			end
		end,
	})
	closeReveal = function()
		scene.Close()
	end
	if not settings.seenReveal then
		settings.seenReveal = true
		SetSetting:FireServer("seenReveal", true)
	end
	return scene.Seconds + 0.5
end

function queueReveal(info: any)
	if workspace:GetAttribute("NGNoHatch") == true and game:GetService("RunService"):IsStudio() then
		return -- (Studio tests that give many pets at once)
	end
	if HatchScene.Waiting() then
		lastRevealEnd = os.clock() -- "Again": the next egg falls into the same scene
		reveal(info)
		return
	end
	FightScreen.After("reveal:" .. tostring(info.name), function(): number
		if revealing then
			if #pendingReveals < 10 then
				table.insert(pendingReveals, info) -- shown right after the one on screen
			end
			return 0
		end
		return reveal(info)
	end)
end

PetHatched.OnClientEvent:Connect(function(info)
	if type(info) == "table" and ctx then
		queueReveal(info)
	end
end)

-- The egg covers the whole screen: a fight that starts takes it away, and it plays again later.
FightScreen.OnChange(function(fighting)
	local close = closeReveal
	if fighting and close then
		local info = revealInfo
		close()
		queueReveal(info)
	end
end)

-- D-111: Disco and Rainbow pets change colour on this screen only. One shared loop, ten times a
-- second, and only for pets near the camera (the server sets the look once and never loops).
do
	local CollectionService = game:GetService("CollectionService")
	local DISCO = { Color3.fromRGB(255, 70, 120), Color3.fromRGB(255, 220, 60), Color3.fromRGB(70, 230, 255), Color3.fromRGB(150, 90, 255), Color3.fromRGB(90, 255, 120) }
	task.spawn(function()
		while true do
			task.wait(0.1)
			local cam = workspace.CurrentCamera
			local tagged = CollectionService:GetTagged("PetVariantCycle")
			if cam and #tagged > 0 then
				local t = os.clock()
				local at = cam.CFrame.Position
				for i, p in ipairs(tagged) do
					if p:IsA("BasePart") and (p.Position - at).Magnitude < 150 then
						if p:GetAttribute("PetCycle") == "disco" then
							p.Color = DISCO[(math.floor(t * 3) + i) % #DISCO + 1]
						else
							p.Color = Color3.fromHSV((t * 0.25 + i * 0.07) % 1, 0.65, 1)
						end
					end
				end
			end
		end
	end)
end

------------------------------------------------------------------------------------------
-- Mutation burst (crops), server messages, Lightpillars in low-effects mode
------------------------------------------------------------------------------------------
local function burst(tile: BasePart, mutationId: string)
	if os.clock() - startedAt < 4 then
		return -- crops that were already ripe when we joined don't all burst at once
	end
	local m: any = nil
	for _, def in ipairs(Config.Mutations) do
		if def.id == mutationId then
			m = def
		end
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not m or not root or (root.Position - tile.Position).Magnitude > 150 then
		return
	end
	local a = make("Attachment", { Position = Vector3.new(0, 2, 0) }, tile)
	local e = make("ParticleEmitter", {
		Color = ColorSequence.new(m.tint),
		LightEmission = 1,
		Size = NumberSequence.new(0.6, 0),
		Speed = NumberRange.new(10, 18),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.5, 0.9),
		Rate = 0,
	}, a)
	e:Emit(settings.lowEffects and 8 or 40)
	task.delay(2, function()
		a:Destroy()
	end)
end

local function watchTiles()
	local map = workspace:WaitForChild("NightgardenMap")
	local district = map:WaitForChild("CropFarmDistrict")
	local function watch(tile: Instance)
		if tile:IsA("BasePart") and tile:GetAttribute("TileIndex") then
			tile:GetAttributeChangedSignal("Mutation"):Connect(function()
				local m = tile:GetAttribute("Mutation")
				if type(m) == "string" then
					burst(tile, m)
				end
			end)
		end
	end
	for _, d in ipairs(district:GetDescendants()) do
		watch(d)
	end
	district.DescendantAdded:Connect(function(d)
		watch(d)
		if d.Name == "Lightpillar" and d:IsA("BasePart") then
			d.LocalTransparencyModifier = settings.lowEffects and 0.7 or 0
		end
	end)
end

local banner: TextLabel? = nil
RevealRemote.OnClientEvent:Connect(function(msg)
	if type(msg) ~= "table" or msg.kind ~= "message" or type(msg.text) ~= "string" or not ctx then
		return
	end
	if not banner then
		banner = make("TextLabel", {
			Name = "ServerMessage",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 190),
			Size = UDim2.new(0, 560, 0, 40),
			BackgroundColor3 = Color3.fromRGB(60, 40, 90),
			BackgroundTransparency = 0.15,
			TextColor3 = Color3.fromRGB(255, 240, 200),
			Font = Enum.Font.GothamBold,
			TextSize = 18,
			TextWrapped = true,
			Visible = false,
		}, ctx.gui)
		ctx.corner(banner, 10)
		FightScreen.Slide(banner :: TextLabel, UDim2.new(0.5, 0, 0, -260))
	end
	local b = banner :: TextLabel
	local text = msg.text
	FightScreen.After("serverMessage", function()
		b.Text = text
		b.Visible = true
		task.delay(5, function()
			if b.Text == text then
				b.Visible = false
			end
		end)
	end)
end)

local lastSeenState: any = nil
-- Settings moved to the Settings panel (MenuPanels, Stage 24A). This module still reads
-- easyPull, lowEffects and reduceFlashing from each state.
local refreshers: { () -> () } = {}

------------------------------------------------------------------------------------------
-- API used by the main client script
------------------------------------------------------------------------------------------
function M.Init(context: any)
	ctx = context
	buildGuide()
	Sounds.Preload()
	task.spawn(watchTiles)
end

------------------------------------------------------------------------------------------
-- Later hints (TUTORIAL.md section 5): one small line with a picture, once, the first time it
-- matters, never in the way. Which ones were seen is saved by the server (settings.lessons). A
-- Level up shows the same small line with what it opened.
------------------------------------------------------------------------------------------
local LESSON_SECONDS = 5 -- how long a hint stays
local LESSON_GAP = 75 -- quiet time between two hints; urgent ones (rank 90 and up) do not wait
local lessonsSeen: { [string]: boolean } = {}
local lessonsKnown = false -- true once the server has said which lessons were seen
local toSave: { [string]: boolean } = {} -- seen, but the server has not confirmed it yet
type Waiting = { id: string?, rank: number, level: number? }
local lessonQueue: { Waiting } = {}
local lessonBusy = false
local lastCardAt = -math.huge
local lessonQuietUntil = 0

local function saw(id: string)
	toSave[id] = true
end
task.spawn(function()
	while true do
		task.wait(0.5)
		local id = next(toSave)
		if id then
			SetSetting:FireServer("lesson", id) -- again until the state shows it: a busy moment loses none
			task.wait(1)
		end
	end
end)

-- What a Level opens, in short: a crop first.
local function opens(level: number): any
	for _, id in ipairs(Config.CropOrder) do
		if Config.Crops[id].level == level then
			return { crop = id, text = Config.Crops[id].displayName .. " seeds" }
		end
	end
	local ICON = { ["🥚"] = "egg", ["🧺"] = "basket", ["🃏"] = "card", ["🧱"] = "field", ["👊"] = "luck", ["🏃"] = "run", ["🐕"] = "shield" }
	for _, u in ipairs(Config.LevelUnlocks) do
		if u.level == level and not u.soon then
			local short = string.match(u.text, "^[^:(]+") or u.text
			return { icon = ICON[u.picture] or "level", text = (string.gsub(short, "%s+$", "")) }
		end
	end
	return nil
end

-- Returns false when a fight cut it off before it could be read: then it counts as not seen.
local function showHint(w: Waiting): boolean
	local def = w.id and Config.Lessons[w.id]
	if w.id and ctx.onLesson then
		ctx.onLesson(w.id) -- the menu tile for this hint glows
	end
	local new = if w.level then opens(w.level) else nil
	local words = if def then def.words elseif new then "Level " .. w.level .. "! New: " .. new.text else "Level " .. tostring(w.level) .. "!"
	-- not a button and not Active: a click goes through it
	local card = make("Frame", { Name = "Lesson", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if ctx.gui.AbsoluteSize.Y < 500 then 144 else 78), Size = UDim2.fromOffset(0, 58), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = UiKit.INK, BackgroundTransparency = 0.12, ZIndex = 15 }, ctx.gui)
	card:SetAttribute("Skip", true)
	UiKit.Round(card, 18)
	make("UIStroke", { Color = if w.level then UiKit.GOLD else Color3.new(1, 1, 1), Thickness = 3 }, card)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 18) }, card)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, card)
	local scale = make("UIScale", { Scale = 0.6 }, card)
	if new and new.crop then
		UiKit.CropPicture(card, { Size = UDim2.fromOffset(54, 54), ZIndex = 17 }).Show(new.crop)
	else
		Icons.Make(card, if def then def.icon elseif new then new.icon else "level", { Size = UDim2.fromOffset(50, 50), ZIndex = 17 })
	end
	UiKit.Text(card, words, 23, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, ZIndex = 17 })
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	if not w.level then
		Sounds.Play("lesson")
	end
	if def and def.target then
		lessonTarget = { kind = def.target, untilAt = os.clock() + 25 }
	end
	local began = os.clock()
	while os.clock() - began < (if w.level then 3.5 else LESSON_SECONDS) and not FightScreen.Fighting() do
		task.wait(0.1)
	end
	local read = os.clock() - began > 2
	if read and w.id then
		saw(w.id) -- seen: the server remembers it
	end
	TweenService:Create(scale, TweenInfo.new(0.2), { Scale = 0 }):Play()
	task.wait(0.25)
	card:Destroy()
	return read
end

-- "Press Defend!" must come while the raid runs, so it only waits for the fight screen. All
-- others keep away from fights and from the test yard.
local function quietFor(w: Waiting): boolean
	if tutorial.done ~= true or revealing or os.clock() < tutorialChangedAt + 3 then
		return false
	end
	if w.id == "defend" then
		return not FightScreen.Fighting()
	end
	if (ctx.menuOpen and ctx.menuOpen()) or SeedShop.IsOpen() then
		return false -- Stage 24A: never on top of an open menu panel
	end
	if not FightScreen.Calm() or (player:GetAttribute("CombatUntil") or 0) > workspace:GetServerTimeNow() then
		return false -- (nor while the 15 seconds of the combat timer run)
	end
	if w.level then
		return true
	end
	return os.clock() >= lessonQuietUntil and os.clock() - lastCardAt >= (if w.rank >= 90 then 3 else LESSON_GAP)
end

local function pumpLessons()
	if lessonBusy then
		return
	end
	lessonBusy = true
	task.spawn(function()
		while #lessonQueue > 0 do
			table.sort(lessonQueue, function(a, b)
				return a.rank > b.rank
			end)
			local w = lessonQueue[1]
			if not quietFor(w) then
				task.wait(0.5) -- wait for a quiet moment: no first-session guide, no egg on screen, no fight
				continue
			end
			table.remove(lessonQueue, 1)
			if w.id == "defend" and player:GetAttribute("FarmRaided") ~= true then
				lessonsSeen.defend = nil -- the raid is over: teach it at the next one
				continue
			end
			local ok, result = pcall(showHint, w)
			if not ok then
				warn("[Lessons] " .. tostring(result))
			elseif not result then
				table.insert(lessonQueue, w) -- cut off by a fight: again later
			end
			if not w.level then
				lastCardAt = os.clock()
			end
		end
		lessonBusy = false
	end)
end

local function enqueue(w: Waiting)
	table.insert(lessonQueue, w)
	pumpLessons()
end

-- Shows a lesson if this player has never seen it. Safe to call again and again.
function M.Lesson(id: string)
	if not ctx or not lessonsKnown or not Config.Lessons or not Config.Lessons[id] or lessonsSeen[id] then
		return
	end
	lessonsSeen[id] = true
	enqueue({ id = id, rank = Config.Lessons[id].rank or 10 })
end

-- nil while the server has not said which lessons were seen; then true if `id` is still new.
function M.LessonPending(id: string): boolean?
	if not lessonsKnown then
		return nil
	end
	return lessonsSeen[id] ~= true
end

-- The Help book (Stage 24A): shows a lesson again, even one already seen, as soon as it is quiet.
function M.Replay(id: string)
	if not ctx or not Config.Lessons or not Config.Lessons[id] then
		return
	end
	lessonsSeen[id] = true
	lastCardAt = -math.huge
	enqueue({ id = id, rank = 1000 })
end

-- A new Level: one small line with what it opened (several Levels at once: only the last one).
function M.LevelUp(_: number, to: number)
	if not ctx or tutorial.done == false then
		return
	end
	for i = #lessonQueue, 1, -1 do
		if lessonQueue[i].level then
			table.remove(lessonQueue, i)
		end
	end
	enqueue({ level = to, rank = 200 })
end

-- The lessons of the fight screen (CombatHud) are remembered too: it sets LessonSeen_<id>.
player.AttributeChanged:Connect(function(name)
	local id = string.match(name, "^LessonSeen_(%w+)$")
	if id and Config.Lessons[id] and not lessonsSeen[id] and player:GetAttribute(name) == true then
		lessonsSeen[id] = true
		saw(id)
	end
end)

-- The moments that can be read from the state the server sends.
local function checkLessons(s: any)
	if tutorial.done ~= true then
		return
	end
	local level = tonumber(s.level) or 0
	local coins = tonumber(s.coins) or 0
	local farm = type(s.farm) == "table" and s.farm or {}
	for _, item in ipairs(s.inventory or {}) do
		if item.mutation ~= "None" then
			M.Lesson("mutation")
		end
	end
	local e = s.nextExpansion
	if e and level >= e.level and coins >= e.coins then
		M.Lesson("field")
	end
	if level >= 2 and (farm.planted or 0) > 0 and (farm.ready or 0) == 0 then
		M.Lesson("fightBots") -- the first fights fill the time while the crops grow
	end
	if level >= Config.Steal.minLevel then
		M.Lesson("ward")
	end
	if (tonumber(player:GetAttribute("FightLuck")) or 0) > 0 then
		M.Lesson("luck")
	end
	if type(s.traits) == "table" and type(s.traits.offer) == "table" then
		M.Lesson("traits")
	end
	local pets = type(s.pets) == "table" and s.pets or {}
	if #pets <= 1 and coins >= Config.Eggs[Config.FirstEgg].price then
		M.Lesson("egg")
	end
	for _, pet in ipairs(pets) do
		local m = pet.merge
		if type(m) == "table" and m.maxed ~= true and (tonumber(m.need) or 0) > 0 and (tonumber(m.have) or 0) >= (tonumber(m.need) or 0) then
			M.Lesson("merge")
		end
	end
end

-- The moments that can be seen in the world, every two seconds.
local function watchMoments()
	while true do
		task.wait(2)
		local s = lastSeenState
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not s or not root or tutorial.done ~= true or not lessonsKnown then
			continue
		end
		local level = tonumber(s.level) or 0
		local lot = ctx.myLot()
		local tiles = lot and lot:FindFirstChild("PlantingTiles")
		for _, t in ipairs(tiles and tiles:GetChildren() or {}) do
			local size = t:GetAttribute("SizeId")
			if t:GetAttribute("Ready") == true and (size == "Giant" or size == "Colossal") then
				M.Lesson("giant")
			end
		end
		if level >= Config.Steal.minLevel and not lessonsSeen.steal then
			local map = workspace:FindFirstChild("NightgardenMap")
			local district = map and map:FindFirstChild("CropFarmDistrict")
			for _, other in ipairs(district and district:GetChildren() or {}) do
				if other ~= lot and other:GetAttribute("OwnerUserId") and other:GetAttribute("OwnerUserId") ~= player.UserId and other:GetAttribute("Shield") ~= true and FarmLand.Outside(other, root.Position) <= 0 then
					M.Lesson("steal")
				end
			end
		end
		local z = Config.Combat.zones.wildsInner
		if math.abs(root.Position.X) > z - 20 or math.abs(root.Position.Z) > z - 20 then
			M.Lesson("wilds")
		end
	end
end
-- "You were robbed": the moment someone picks up a crop of mine (their CarryingFrom is me).
local function watchThief(p: Player)
	if p == player then
		return
	end
	p:GetAttributeChangedSignal("CarryingFrom"):Connect(function()
		if p:GetAttribute("CarryingFrom") == player.UserId then
			Sounds.Play("alarm")
			M.Lesson("robbed")
		end
	end)
end
Players.PlayerAdded:Connect(watchThief)
for _, p in ipairs(Players:GetPlayers()) do
	watchThief(p)
end

-- Called with every state push from the server.
function M.OnState(s: any)
	coinsNow = tonumber(s.coins)
	if not lastSeenState then
		task.spawn(watchMoments)
	end
	lastSeenState = s
	local w = s.pullWindow
	if type(w) == "table" and type(w[1]) == "number" and type(w[2]) == "number" and w[1] < w[2] then
		pullFrom, pullTo = w[1], w[2]
	end
	if type(s.tutorial) == "table" and (s.tutorial.done ~= tutorial.done or s.tutorial.text ~= tutorial.text or s.tutorial.target ~= tutorial.target) then
		showTutorial(s.tutorial)
	end
	if type(s.settings) ~= "table" then
		return
	end
	local changed = (s.settings.lowEffects == true) ~= settings.lowEffects
	settings.easyPull = s.settings.easyPull == true
	settings.lowEffects = s.settings.lowEffects == true
	settings.duelOffers = s.settings.duelOffers ~= false
	settings.seenReveal = settings.seenReveal or s.settings.seenReveal == true
	if type(s.settings.lessons) == "table" then
		for id, seen in pairs(s.settings.lessons) do
			if seen == true then
				lessonsSeen[id] = true
				toSave[id] = nil
				player:SetAttribute("LessonSeen_" .. id, true)
			end
		end
		if not lessonsKnown then
			lessonsKnown = true
			lessonQuietUntil = math.max(lessonQuietUntil, os.clock() + 4) -- let the HUD settle first
		end
	end
	checkLessons(s)
	for _, f in ipairs(refreshers) do
		f()
	end
	if changed then
		for _, d in ipairs(workspace:GetDescendants()) do
			if d.Name == "Lightpillar" and d:IsA("BasePart") then
				d.LocalTransparencyModifier = settings.lowEffects and 0.7 or 0
			end
		end
	end
end

-- A hatch reveal is on screen or waiting in line: other pop-ups wait until it ends (D-111).
function M.Revealing(): boolean
	return revealing or #pendingReveals > 0
end

-- While the tutorial runs, the guide speaks and the normal next-step line stays quiet.
function M.TutorialActive(): boolean
	return tutorial.done == false
end

return M
