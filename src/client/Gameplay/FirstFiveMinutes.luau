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
-- Guide: a moving picture of the keys, a few words, Glim, an arrow and a path of light
-- (TUTORIAL.md sections 2-4)
------------------------------------------------------------------------------------------
local T = Config.Tutorial
local NEAR = { ripe = 11, trader = 9, shop = 11, empty = 15 } -- studs: here the next key can be pressed
local guide: Frame
local guideText: TextLabel
local guidePop: UIScale
local guideIcon: any
local howTo: any
local hintText: TextLabel
local skipButton: TextButton
local helpButton: TextButton
local stepDots: { Frame } = {}
local loopPicture: Frame
local glim: Model? = nil
local glimAt = CFrame.identity
local arrow: BillboardGui? = nil
local arrowAnchor: Part? = nil
local pathBeam: Beam? = nil
local stuckSince = 0
local bestDistance = math.huge
local shownWords = ""
local lessonTarget: { kind: string, untilAt: number }? = nil -- a later lesson shows its place for a while

local function buildGuide()
	guide = make("Frame", { Name = "Guide", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.new(0, 460, 0, 150), BackgroundTransparency = 1, Visible = false }, ctx.gui)
	guide:SetAttribute("Skip", true)
	local inner = make("Frame", { Name = "Inner", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, guide) -- moves aside for the menu row
	local card = make("Frame", { Name = "Card", Size = UDim2.new(1, 0, 0, 84), Active = true }, inner) -- Active: a click on the lesson is not a punch
	UiKit.Window(card, Color3.fromRGB(60, 124, 246))
	guidePop = make("UIScale", {}, card)
	howTo = HowTo.Make(card, { Position = UDim2.fromOffset(14, 8) })
	guideIcon = Icons.Make(card, "sprout", { Position = UDim2.fromOffset(46, 6), Size = UDim2.fromOffset(66, 66), Visible = false })
	guideText = UiKit.Text(card, "", 32, { Name = "Words", Position = UDim2.fromOffset(150, 6), Size = UDim2.new(1, -166, 0, 54), TextScaled = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center }, true)
	make("UITextSizeConstraint", { MaxTextSize = 32 }, guideText)
	local row = make("Frame", { Position = UDim2.new(0, 150, 0, 61), Size = UDim2.new(1, -166, 0, 8), BackgroundTransparency = 1 }, card)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6) }, row)
	for i = 1, #Config.TutorialSteps do
		local d = make("Frame", { Name = "Dot" .. i, Size = UDim2.fromOffset(16, 8), BackgroundColor3 = UiKit.INK }, row)
		UiKit.Round(d, 4)
		stepDots[i] = d
	end
	hintText = UiKit.Text(inner, "", 19, { Name = "Hint", Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true, Visible = false })
	helpButton = UiKit.Button(inner, "Help me!", UiKit.GREEN, { Name = "Help", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 114), Size = UDim2.fromOffset(190, 52), Visible = false }, function()
		helpButton.Visible = false
		stuckSince = os.clock() - T.stuckHintSeconds
		TutorialAction:FireServer("help")
	end)
	-- small and far from everything else; one press asks, the second one skips
	skipButton = make("TextButton", { Name = "Skip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Size = UDim2.fromOffset(150, 44), BackgroundColor3 = UiKit.INK, BackgroundTransparency = 0.45, TextColor3 = Color3.new(1, 1, 1), FontFace = UiKit.BODY, TextSize = 16, Text = "I know how to play", Visible = false }, ctx.gui)
	skipButton:SetAttribute("Skinned", true)
	UiKit.Round(skipButton, 12)
	local asked = 0
	skipButton.Activated:Connect(function()
		if os.clock() - asked < 4 then
			TutorialAction:FireServer("skip")
			return
		end
		asked = os.clock()
		skipButton.Text = "Skip? Press again"
		skipButton.BackgroundColor3 = UiKit.RED
		task.delay(4, function()
			skipButton.Text = "I know how to play"
			skipButton.BackgroundColor3 = UiKit.INK
		end)
	end)
	-- the whole game in one picture: plant → pull → sell → upgrade (shown at the end)
	loopPicture = make("Frame", { Name = "Loop", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.new(0, 330, 0, 330), BackgroundTransparency = 1, Visible = false }, ctx.gui)
	loopPicture:SetAttribute("Skip", true)
	local items = { { "sprout", "Plant", UiKit.GREEN }, { "hand", "Pull", Color3.fromRGB(255, 140, 50) }, { "market", "Sell", UiKit.GOLD }, { "level", "Upgrade", Color3.fromRGB(164, 92, 250) } }
	for i, it in ipairs(items) do
		local a = math.rad(-90 + (i - 1) * 90)
		local f = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + 0.34 * math.cos(a), 0.5 + 0.34 * math.sin(a)), Size = UDim2.new(0, 112, 0, 112), Active = true }, loopPicture)
		UiKit.Window(f, it[3])
		Icons.Make(f, it[1], { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(66, 66) })
		UiKit.Text(f, it[2], 20, { Position = UDim2.new(0, 0, 1, -40), Size = UDim2.new(1, 0, 0, 26), TextXAlignment = Enum.TextXAlignment.Center })
		local b = math.rad(-45 + (i - 1) * 90)
		Icons.Make(loopPicture, "down", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + 0.36 * math.cos(b), 0.5 + 0.36 * math.sin(b)), Size = UDim2.fromOffset(44, 44), Rotation = -45 + (i - 1) * 90 })
	end
	local function placeGuide()
		local s = math.max(0.01, guide.AbsoluteSize.X / math.max(1, guide.Size.X.Offset))
		local free = ctx.gui.AbsoluteSize.X / s
		local wide = math.clamp(free - 2 * 210, 340, 480)
		guide.Size = UDim2.new(0, wide, 0, 150)
		-- never over the three buttons (200 wide) that a new player can have at the top left
		inner.Position = UDim2.fromOffset(math.max(0, 204 - (free - wide) / 2), 0)
	end
	placeGuide()
	ctx.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeGuide)
	FightScreen.Slide(guide, UDim2.new(0.5, 0, 0, -360))
	FightScreen.Slide(loopPicture, UDim2.fromScale(0.5, -1.2))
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

-- What the current lesson points at ("ripe", "empty", "trader", ...), or nil after the first session.
function M.Target(): string?
	return if tutorial.done then nil else tutorial.target
end

local shopAt: Vector3? = nil -- far parts may not be on this device yet: the last known place stays
-- Where the current step wants the player to go (a world position), or nil.
local function placeOf(kind: string?): Vector3?
	if kind == "shop" then
		local pad = servicePad("SeedShop")
		shopAt = if pad then pad.Position else shopAt
		return shopAt or Vector3.new(0, 4, 0) -- the plaza is in the middle of the map
	end
	local lot = ctx.myLot()
	if not lot then
		return nil
	end
	if kind == "trader" then
		local trader = lot:FindFirstChild("TutorialTrader") :: Model?
		return trader and trader.PrimaryPart and trader.PrimaryPart.Position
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

-- How far, and is the place on the screen?
local function look(target: Vector3?): (number, boolean)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	if not target or not root or not cam then
		return 0, true
	end
	local _, on = cam:WorldToViewportPoint(target + Vector3.new(0, 3, 0))
	return ((target - root.Position) * Vector3.new(1, 0, 1)).Magnitude, on
end

local offScreenSince: number? = nil
-- The words and the picture for this very moment: first walk there, then the key to press.
local function moment(): (string, string, string?, string?)
	local id, kind, words = tutorial.id, tutorial.target, tutorial.text
	if id == "gift" then
		return words, "none", "egg", tutorial.hint
	elseif id == "loop" then
		return words, "none", "level", nil
	elseif kind == "growing" then
		return words, "none", "sprout", tutorial.hint
	end
	local far, on = look(placeOf(kind))
	if on then
		offScreenSince = nil
	else
		offScreenSince = offScreenSince or os.clock()
	end
	if offScreenSince and os.clock() - offScreenSince > 2.5 and far > 8 then
		return "Look around!", "look", nil, "Follow the light."
	end
	if far > (NEAR[kind] or 11) then
		if id == "pull" then
			return "Walk to the big crop!", "move", nil, "Follow the light."
		elseif id == "sell" then
			return "Bring them to the trader!", "move", nil, "He waits at your gate."
		elseif far > 60 and math.floor((os.clock() - stuckSince) / 5) % 2 == 1 then
			return "Run! It is faster.", "run", nil, nil
		end
		return words, "move", nil, if far > 20 then "Follow the light." else "Go closer!"
	end
	if id == "pull" or kind == "ripe" then
		return words, "hold", nil, tutorial.hint
	elseif kind == "shop" then
		return words, if SeedShop.IsOpen() then "tap" else "press", nil, tutorial.hint
	end
	return words, "press", nil, tutorial.hint
end

local function drawGuide()
	local words, how, icon, hint = moment()
	if words ~= shownWords then
		shownWords = words
		guideText.Text = words
		guidePop.Scale = 1.1
		UiKit.Tween(guidePop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	howTo.Show(how)
	guideIcon.Visible = icon ~= nil
	if icon then
		Icons.Set(guideIcon, icon)
	end
	local stuck = os.clock() - stuckSince
	hintText.Text = hint or ""
	hintText.Visible = hint ~= nil and stuck > T.stuckHintSeconds and not SeedShop.IsOpen()
	local waits = tutorial.id == "gift" or tutorial.id == "loop" or tutorial.target == "growing"
	helpButton.Visible = stuck > T.helpButtonSeconds and not waits and not SeedShop.IsOpen()
	guide.Visible = not SeedShop.IsOpen() -- the shop has its own pointing hand
	loopPicture.Visible = tutorial.id == "loop"
end

-- The very first picture: the camera stands behind the player and looks at the big ripe crop.
local function faceFirstCrop()
	for _ = 1, 40 do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local at = placeOf("ripe")
		local cam = workspace.CurrentCamera
		if root and at and cam then
			task.wait(0.4) -- the spawn has put its own camera first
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
	if not state.done and state.id == "pull" and before.id ~= "pull" then
		task.spawn(faceFirstCrop)
	end
	tutorial = state
	tutorialChangedAt = os.clock()
	if not guideText then
		buildGuide()
	end
	player:SetAttribute("InTutorial", if state.done then nil else true)
	if state.done then
		guide.Visible, skipButton.Visible, loopPicture.Visible = false, false, false
		clearMarkers()
		return
	end
	skipButton.Visible = true
	if before.id ~= state.id or before.target ~= state.target then
		stuckSince, bestDistance = os.clock(), math.huge
		Sounds.Play("lesson")
		for i, d in ipairs(stepDots) do
			d.BackgroundColor3 = if i < state.step then Color3.fromRGB(120, 240, 96) elseif i == state.step then Color3.fromRGB(255, 220, 70) else UiKit.INK
		end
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
			local far = look(placeOf(tutorial.target))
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
			arrowAnchor.Position = target + Vector3.new(0, (if kind == "ripe" or kind == "giant" then 11 elseif kind == "trader" then 11 else 6) + math.abs(math.sin(t * 4)) * 1.5, 0)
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
local revealing = false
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
	local text = "✨ " .. msg.text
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
-- Glim's later lessons (TUTORIAL.md sections 3 and 5, D-088): one picture and at most 7
-- words, shown once, the first time it matters. Which ones were seen is saved by the server
-- (settings.lessons), so a lesson never comes back after a rejoin. A Level up shows a card
-- too, with what it opened.
------------------------------------------------------------------------------------------
local LESSON_SECONDS = 6 -- how long a card stays (a tap closes it sooner)
local LESSON_GAP = 40 -- quiet time between two lessons; urgent ones (rank 70 and up) wait less
local lessonsSeen: { [string]: boolean } = {}
local lessonsKnown = false -- true once the server has said which lessons were seen
local toSave: { [string]: boolean } = {} -- seen, but the server has not confirmed it yet
type Waiting = { id: string?, rank: number, level: number?, crop: string? }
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

-- What a Level opens, in short: the crops first.
local function opens(level: number): { any }
	local out = {}
	for _, id in ipairs(Config.CropOrder) do
		if Config.Crops[id].level == level then
			table.insert(out, { crop = id, text = Config.Crops[id].displayName })
		end
	end
	local ICON = { ["🥚"] = "egg", ["🧺"] = "basket", ["🃏"] = "card", ["🧱"] = "field", ["👊"] = "luck", ["🏃"] = "run", ["🐕"] = "shield" }
	for _, u in ipairs(Config.LevelUnlocks) do
		if u.level == level and not u.soon and u.picture ~= "🌱" and #out < 3 then
			local short = string.match(u.text, "^[^:(]+") or u.text
			table.insert(out, { icon = ICON[u.picture] or "level", text = (string.gsub(short, "%s+$", "")) })
		end
	end
	return out
end

-- Returns false when a fight cut it off before it could be read: then it counts as not seen.
local function showCard(w: Waiting): boolean
	local def = w.id and Config.Lessons[w.id]
	if w.id and ctx.onLesson then
		ctx.onLesson(w.id) -- Stage 24A: the menu tile for this lesson glows
	end
	local list = if w.level then opens(w.level) else {}
	local s = math.max(0.01, ctx.gui:FindFirstChildOfClass("UIScale").Scale)
	local wide = math.clamp(ctx.gui.AbsoluteSize.X / s - 2 * 236, 330, 470)
	local high = if w.level then (if #list > 0 then 172 else 92) else 100
	local card = make("TextButton", {
		Name = "Lesson",
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 78), -- under the top-left menu row
		Size = UDim2.new(0, wide, 0, high),
		ZIndex = 15,
	}, ctx.gui)
	card:SetAttribute("Skip", true)
	UiKit.Window(card, if w.level then Color3.fromRGB(240, 164, 36) else Color3.fromRGB(148, 88, 244))
	local scale = make("UIScale", { Scale = 0.6 }, card)
	local closed = false
	card.Activated:Connect(function()
		closed = true
	end)
	local function text(t: string, size: number, x: number, y: number, h: number, big: boolean?): TextLabel
		local l = UiKit.Text(card, t, size, { Position = UDim2.fromOffset(x, y), Size = UDim2.new(1, -x - 16, 0, h), TextScaled = true, TextWrapped = true, ZIndex = 17 }, big)
		make("UITextSizeConstraint", { MaxTextSize = size }, l)
		return l
	end
	if w.level then
		Icons.Make(card, "level", { Position = UDim2.fromOffset(12, 4), Size = UDim2.fromOffset(74, 74), ZIndex = 17 })
		text("LEVEL " .. w.level .. "!", 40, 98, 12, 56, true)
		local n = #list
		for i, it in ipairs(list) do
			local cell = make("Frame", { Position = UDim2.new((i - 1) / n, 14, 0, 78), Size = UDim2.new(1 / n, -20, 0, 74), BackgroundColor3 = UiKit.INK, BackgroundTransparency = 0.35, ZIndex = 16 }, card)
			UiKit.Round(cell, 12)
			if it.crop then
				UiKit.CropPicture(cell, { Position = UDim2.new(0.5, -32, 0, 0), Size = UDim2.fromOffset(64, 52), ZIndex = 17 }).Show(it.crop)
			else
				Icons.Make(cell, it.icon, { Position = UDim2.new(0.5, -24, 0, 2), Size = UDim2.fromOffset(48, 48), ZIndex = 17 })
			end
			local l = UiKit.Text(cell, it.text, 16, { Position = UDim2.new(0, 4, 1, -24), Size = UDim2.new(1, -8, 0, 22), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 17 })
			make("UITextSizeConstraint", { MaxTextSize = 16 }, l)
		end
	elseif def then
		local x = 100
		if w.crop and w.id == "newSeed" then -- the crop itself, with its time, price and sale as pictures
			UiKit.CropPicture(card, { Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(86, 82), ZIndex = 17 }).Show(w.crop)
			local crop = Config.Crops[w.crop]
			text(def.words, 28, x, 8, 40, true)
			local facts = make("Frame", { Position = UDim2.fromOffset(x, 50), Size = UDim2.new(1, -x - 12, 0, 32), BackgroundTransparency = 1, ZIndex = 16 }, card)
			for i, f in ipairs({ { "clock", SeedShop.GrowText(crop.growSeconds) }, { "seeds", ctx.commas(crop.seedPrice) }, { "market", ctx.commas(crop.sellPrice * crop.harvestQuantity) } }) do
				Icons.Make(facts, f[1], { Position = UDim2.new((i - 1) / 3, 0, 0, 0), Size = UDim2.fromOffset(32, 32), ZIndex = 17 })
				UiKit.Text(facts, f[2], 18, { Position = UDim2.new((i - 1) / 3, 34, 0, 0), Size = UDim2.new(1 / 3, -34, 1, 0), ZIndex = 17, TextColor3 = if i == 3 then Color3.fromRGB(255, 226, 96) else Color3.new(1, 1, 1) })
			end
		else
			if def.how then
				x = 154
				HowTo.Make(card, { Position = UDim2.fromOffset(16, 14), ZIndex = 17 }).Show(def.how)
			else
				Icons.Make(card, def.icon, { Position = UDim2.fromOffset(12, 7), Size = UDim2.fromOffset(78, 78), ZIndex = 17 })
			end
			text(def.words, 28, x, 10, 70, true)
		end
	end
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	if not w.level then
		Sounds.Play("lesson")
	end
	if def and def.target then
		lessonTarget = { kind = def.target, untilAt = os.clock() + 45 }
	end
	local began = os.clock()
	local stay = if w.level then 4 else LESSON_SECONDS
	while os.clock() - began < stay and not closed and not FightScreen.Fighting() do
		task.wait(0.1)
	end
	local read = closed or os.clock() - began > 2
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
	if not FightScreen.Calm() then
		return false
	end
	if w.level then
		return true
	end
	return os.clock() >= lessonQuietUntil and os.clock() - lastCardAt >= (if w.rank >= 70 then 6 else LESSON_GAP)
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
			local ok, result = pcall(showCard, w)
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
function M.Lesson(id: string, crop: string?)
	if not ctx or not lessonsKnown or not Config.Lessons or not Config.Lessons[id] or lessonsSeen[id] then
		return
	end
	lessonsSeen[id] = true
	enqueue({ id = id, rank = Config.Lessons[id].rank or 10, crop = crop })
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
	enqueue({ id = id, rank = 1000, crop = if id == "newSeed" then Config.CropOrder[2] else nil })
end

-- A new Level: one card with what it opened (several Levels at once: only the last one), and the
-- first time a new crop opens, the "New seed!" lesson.
function M.LevelUp(from: number, to: number)
	if not ctx or tutorial.done == false then
		return
	end
	for i = #lessonQueue, 1, -1 do
		if lessonQueue[i].level then
			table.remove(lessonQueue, i)
		end
	end
	enqueue({ level = to, rank = 200 })
	for _, id in ipairs(Config.CropOrder) do
		local at = Config.Crops[id].level
		if at > from and at <= to then
			M.Lesson("newSeed", id)
		end
	end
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
	local social = s.social
	if type(social) == "table" then
		if social.dailyReady == true and level >= 2 then
			M.Lesson("daily")
		end
		for _, t in ipairs(social.tasks or {}) do
			if not t.claimed and (tonumber(t.progress) or 0) >= (tonumber(t.goal) or math.huge) then
				M.Lesson("tasks")
			end
		end
		local g = social.guide
		local finds = 0
		for _ in pairs(type(g) == "table" and type(g.crops) == "table" and g.crops or {}) do
			finds += 1
		end
		if finds >= 5 then
			M.Lesson("guide")
		end
		if (tonumber(social.friendBoost) or 0) > 0 then
			M.Lesson("friends")
		end
	end
	-- the farm
	for _, item in ipairs(s.inventory or {}) do
		if item.mutation ~= "None" then
			M.Lesson("mutation")
		elseif item.size ~= "Normal" and item.size ~= "Small" then
			M.Lesson("big")
		end
	end
	local e = s.nextExpansion
	if e and level >= e.level and coins >= e.coins then
		M.Lesson("field")
	end
	if workspace:GetAttribute("NG_Moon") == true then
		M.Lesson("harvestMoon")
	elseif workspace:GetAttribute("NG_Night") == true and level >= 2 then
		M.Lesson("glow")
	end
	if workspace:GetAttribute("NG_Weather") ~= nil and workspace:GetAttribute("NG_Weather") ~= "" and level >= 2 then
		M.Lesson("weather")
	end
	-- moving and fighting
	if level >= 2 and (farm.planted or 0) > 0 and (farm.ready or 0) == 0 then
		M.Lesson("fightBots") -- the first fights fill the time while the crops grow
	end
	if level >= 3 then
		M.Lesson("doubleJump")
	end
	if level >= 4 then
		M.Lesson("sideDash")
		if type(s.nextUnlock) == "table" then
			M.Lesson("locked")
		end
	end
	if level >= Config.Steal.minLevel then
		M.Lesson("ward")
	end
	if level >= 7 then
		M.Lesson("codes")
	end
	if (tonumber(player:GetAttribute("FightLuck")) or 0) > 0 then
		M.Lesson("luck")
	end
	if type(s.traits) == "table" and type(s.traits.offer) == "table" then
		M.Lesson("traits")
	end
	-- pets
	local pets = type(s.pets) == "table" and s.pets or {}
	if #pets <= 1 and coins >= Config.Eggs[Config.FirstEgg].price then
		M.Lesson("egg")
	elseif #pets >= 2 then
		M.Lesson("twoPets")
	end
	for _, pet in ipairs(pets) do
		local m = pet.merge
		if type(m) == "table" and m.maxed ~= true and (tonumber(m.need) or 0) > 0 and (tonumber(m.have) or 0) >= (tonumber(m.need) or 0) then
			M.Lesson("merge")
		end
		if pet.role == "Harvester" then
			M.Lesson("harvester")
		elseif pet.role == "Guardian" and pet.equipped then
			M.Lesson("guardian")
		end
		if (tonumber(pet.rank) or 0) >= 3 and not pet.locked then
			M.Lesson("lock")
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
			if t:FindFirstChild("Lightpillar") then
				M.Lesson("pillar")
			end
			local crop = t:GetAttribute("Crop")
			if crop and not lessonsSeen.loves and (t.Position - root.Position).Magnitude < 40 then
				for _, pet in ipairs(s.pets or {}) do
					if pet.equipped and pet.role == "Worker" and pet.crop == crop then
						M.Lesson("loves", crop)
						break
					end
				end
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
player:GetAttributeChangedSignal("Downed"):Connect(function()
	if player:GetAttribute("Downed") == true then
		M.Lesson("lostFight")
	end
end)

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
