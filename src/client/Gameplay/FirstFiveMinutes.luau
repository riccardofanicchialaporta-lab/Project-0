--!strict
-- Stage 9A client: the Perfect Pull ring, the first-five-minutes guide (Glim the firefly,
-- an arrow, a path of light, at most 7 words at a time), the egg reveal, the mutation burst,
-- server messages, and two settings (Easy pull, Low effects).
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

local function sound(id: string, speed: number?, volume: number?)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.PlaybackSpeed = speed or 1
	s.Volume = volume or 0.5
	s.Parent = SoundService
	SoundService:PlayLocalSound(s)
	task.delay(3, function()
		s:Destroy()
	end)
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
		sound("rbxasset://sounds/action_jump.mp3", 1 + 0.1 * r.tug)
		return
	end
	if r.perfect then
		local streak = tonumber(r.streak) or 1
		ctx.floatText(streak > 1 and string.format("PERFECT! x%d", streak) or "PERFECT!", Color3.fromRGB(255, 220, 60))
		sound("rbxasset://sounds/volume_slider.ogg", 1.2 + 0.08 * math.min(streak, 6), 0.7)
	end
end)

------------------------------------------------------------------------------------------
-- Guide: words, Glim, arrow and a path of light (TUTORIAL.md sections 2-4)
------------------------------------------------------------------------------------------
local guide: Frame
local guideText: TextLabel
local hintText: TextLabel
local skipButton: TextButton
local loopPicture: Frame
local glim: Part? = nil
local arrow: BillboardGui? = nil
local arrowAnchor: Part? = nil
local pathBeam: Beam? = nil
local stepShownAt = 0

local function buildGuide()
	guide = make("Frame", { Name = "Guide", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.new(0, 520, 0, 120), BackgroundTransparency = 1, Visible = false }, ctx.gui)
	guideText = make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 52),
		BackgroundColor3 = Color3.fromRGB(20, 26, 34),
		BackgroundTransparency = 0.25,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.4,
		Font = Enum.Font.GothamBlack,
		TextSize = 34,
		Text = "",
		Active = true, -- a click on the lesson text is not a punch
	}, guide)
	ctx.corner(guideText, 12)
	hintText = make("TextLabel", {
		Position = UDim2.new(0, 0, 0, 58),
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundTransparency = 1,
		TextColor3 = Color3.fromRGB(200, 230, 255),
		TextStrokeTransparency = 0.3,
		Font = Enum.Font.GothamMedium,
		TextSize = 19,
		TextWrapped = true,
		Visible = false,
		Text = "",
		Active = true, -- a click on the hint is not a punch
	}, guide)
	skipButton = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 90),
		Size = UDim2.new(0, 170, 0, 30),
		BackgroundColor3 = Color3.fromRGB(50, 56, 70),
		BackgroundTransparency = 0.2,
		TextColor3 = Color3.fromRGB(220, 220, 230),
		Font = Enum.Font.Gotham,
		TextSize = 14,
		Text = "I know how to play",
	}, guide)
	ctx.corner(skipButton, 8)
	skipButton.MouseButton1Click:Connect(function()
		TutorialAction:FireServer("skip")
	end)
	-- the whole game in one picture: plant → pull → sell → upgrade (shown at the end)
	loopPicture = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 360, 0, 360), BackgroundTransparency = 1, Visible = false }, ctx.gui)
	local items = { { "🌱", "Plant" }, { "✋", "Pull" }, { "🪙", "Sell" }, { "⬆️", "Upgrade" } }
	for i, it in ipairs(items) do
		local a = math.rad(-90 + (i - 1) * 90)
		local f = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + 0.36 * math.cos(a), 0.5 + 0.36 * math.sin(a)),
			Size = UDim2.new(0, 110, 0, 110),
			BackgroundColor3 = Color3.fromRGB(30, 40, 30),
			BackgroundTransparency = 0.1,
			Active = true,
		}, loopPicture)
		circle(f)
		make("UIStroke", { Thickness = 3, Color = Color3.fromRGB(140, 230, 140) }, f)
		make("TextLabel", { Size = UDim2.fromScale(1, 0.62), BackgroundTransparency = 1, TextScaled = true, Text = it[1] }, f)
		make("TextLabel", { Position = UDim2.fromScale(0, 0.6), Size = UDim2.fromScale(1, 0.3), BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextScaled = true, Text = it[2] }, f)
	end
	make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 120, 0, 60), BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(140, 230, 140), Font = Enum.Font.GothamBlack, TextScaled = true, Text = "↻" }, loopPicture)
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

-- Where the current step wants the player to go (a world position), or nil.
local function targetPosition(): Vector3?
	local kind = tutorial.target
	if kind == "shop" then
		local pad = servicePad("SeedShop")
		return pad and pad.Position
	end
	local lot = ctx.myLot()
	if not lot then
		return nil
	end
	if kind == "trader" then
		local trader = lot:FindFirstChild("TutorialTrader") :: Model?
		return trader and trader.PrimaryPart and trader.PrimaryPart.Position
	end
	local tiles = lot:FindFirstChild("PlantingTiles")
	if not tiles then
		return nil
	end
	for i = 1, #Config.TileLayout do
		local t = tiles:FindFirstChild("Tile_" .. i) :: BasePart?
		if t and t:GetAttribute("Unlocked") then
			local occupied, ready = t:GetAttribute("Occupied") == true, t:GetAttribute("Ready") == true
			if (kind == "ripe" and ready) or (kind == "empty" and not occupied) or (kind == "growing" and occupied) then
				return t.Position
			end
		end
	end
	return nil
end

local function ensureGlim(): Part
	if glim and glim.Parent then
		return glim
	end
	local g = make("Part", {
		Name = "Glim",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.9, 0.9, 0.9),
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(220, 255, 120),
	}, workspace)
	make("PointLight", { Brightness = 2, Range = 10, Color = Color3.fromRGB(220, 255, 140) }, g)
	glim = g
	return g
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

local function showTutorial(state: any)
	tutorial = state
	tutorialChangedAt = os.clock()
	if not guideText then
		buildGuide()
	end
	if state.done then
		guide.Visible = false
		loopPicture.Visible = false
		clearMarkers()
		return
	end
	guide.Visible = true
	if guideText.Text ~= state.text then
		guideText.Text = state.text
		stepShownAt = os.clock()
		hintText.Visible = false
		hintText.Text = state.hint or ""
		guideText.TextSize = 40
		TweenService:Create(guideText, TweenInfo.new(0.3, Enum.EasingStyle.Back), { TextSize = 34 }):Play()
		sound("rbxasset://sounds/volume_slider.ogg", 1.6, 0.25)
	end
	loopPicture.Visible = state.id == "loop"
end

TutorialRemote.OnClientEvent:Connect(function(state)
	if type(state) == "table" and ctx then
		showTutorial(state)
	end
end)

-- Markers follow the target every frame (a few parts, only while the tutorial runs).
RunService.Heartbeat:Connect(function()
	if tutorial.done or not ctx then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local target = targetPosition()
	local g = ensureGlim()
	local t = os.clock()
	local stuck = t - stepShownAt
	if hintText then
		hintText.Visible = stuck > Config.Tutorial.stuckHintSeconds
	end
	local goal: Vector3
	if target then
		local toTarget = target - root.Position
		local flat = Vector3.new(toTarget.X, 0, toTarget.Z)
		if flat.Magnitude > 14 and stuck < Config.Tutorial.stuckHelpSeconds then
			goal = root.Position + flat.Unit * 6 + Vector3.new(0, 3, 0) -- leads the way
		else
			goal = target + Vector3.new(0, 4.5, 0) -- waits over the target
		end
	else
		goal = root.Position + Vector3.new(2.5, 3, 0)
	end
	goal += Vector3.new(0, math.sin(t * 3) * 0.4, 0)
	g.Position = g.Position:Lerp(goal, 0.12)
	if target then
		if not arrow then
			arrowAnchor = make("Part", { Name = "GuideArrowAnchor", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2) }, workspace)
			arrow = make("BillboardGui", { Name = "GuideArrow", Size = UDim2.fromScale(3, 3), AlwaysOnTop = true, LightInfluence = 0, Adornee = arrowAnchor }, ctx.gui.Parent)
			make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(255, 230, 80), TextStrokeTransparency = 0, TextScaled = true, Font = Enum.Font.GothamBlack, Text = "▼" }, arrow)
		end
		local a = arrow :: BillboardGui
		if arrowAnchor then
			arrowAnchor.Position = target + Vector3.new(0, 6 + math.abs(math.sin(t * 4)) * 1.5, 0)
		end
		a.Enabled = true
		-- path of light while the target is far away
		if (target - root.Position).Magnitude > 30 then
			if not pathBeam then
				local a0 = root:FindFirstChild("GuideFrom") or make("Attachment", { Name = "GuideFrom" }, root)
				local a1 = make("Attachment", { Name = "GuideTo", WorldPosition = target }, workspace.Terrain)
				pathBeam = make("Beam", {
					Attachment0 = a0,
					Attachment1 = a1,
					Color = ColorSequence.new(Color3.fromRGB(255, 220, 90)),
					Transparency = NumberSequence.new(0.3, 0.7),
					Width0 = 1.4,
					Width1 = 1.4,
					FaceCamera = true,
					LightEmission = 1,
				}, workspace.Terrain)
			end
			local b = pathBeam :: Beam
			if not b.Attachment0 or not (b.Attachment0 :: Attachment):IsDescendantOf(root) then
				b.Attachment0 = root:FindFirstChild("GuideFrom") or make("Attachment", { Name = "GuideFrom" }, root)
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
-- Egg reveal (SUCCESS_PLAN A3): shake, crack, coloured light by rarity, then the pet.
------------------------------------------------------------------------------------------
local revealing = false
local closeReveal: (() -> ())? = nil
local revealInfo: any = nil
local lastRevealEnd = -math.huge
local pendingReveals: { any } = {} -- hatches that came in while one was showing (D-111)
local queueReveal: (info: any) -> ()
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

-- D-111: how big a find is. 0 = plain, 1 = nice (Rare, Shiny, Silver), 2 = great (Epic, Gold,
-- Diamond), 3 = huge (Legendary, Mythic, Ruby, Disco, Rainbow or any Huge).
local VARIANT_TIER = { Normal = 0, Shiny = 1, Silver = 1, Gold = 2, Diamond = 2, Ruby = 3, Disco = 3, Rainbow = 3 }
local RARITY_TIER = { Common = 0, Uncommon = 0, Rare = 1, Epic = 2, Legendary = 3, Mythic = 3 }
local function findTier(info: any): number
	local t = math.max(RARITY_TIER[tostring(info.rarity)] or 0, VARIANT_TIER[tostring(info.variant)] or 0)
	if info.huge == true then
		t = 3
	end
	return t
end

local function variantColor(info: any): Color3?
	local v = Config.GetVariant and Config.GetVariant(info.variant)
	if v and v.id ~= "Normal" then
		return v.color
	end
	return nil
end

-- A rainbow sweep on a frame (Disco steps, Rainbow flows). Stops when the frame goes.
local function cycleColors(frame: GuiObject, disco: boolean)
	local g = make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
			ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 60)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 140)),
			ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 160, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(230, 90, 255)),
		}),
	}, frame)
	task.spawn(function()
		local a = 0
		while g.Parent and frame.Parent do
			a = (a + (if disco then 45 else 6)) % 360
			g.Rotation = a
			task.wait(if disco then 0.18 else 0.03)
		end
	end)
end

-- One die on the screen: a rounded square with its number.
local function dieFrame(parent: Instance, x: number, y: number): (Frame, TextLabel)
	local d = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, x, 0.5, y),
		Size = UDim2.new(0, 58, 0, 58),
		BackgroundColor3 = Color3.fromRGB(245, 240, 255),
		ZIndex = 22,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, d)
	make("UIStroke", { Thickness = 3, Color = Color3.fromRGB(120, 110, 200) }, d)
	local n = make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 32, TextColor3 = Color3.fromRGB(60, 40, 110), Text = "?", ZIndex = 23 }, d)
	return d, n
end

-- Confetti-like bits that fly out from the centre and fall. Screen-space only.
local function confetti(parent: Instance, count: number, colors: { Color3 })
	for i = 1, count do
		local c = colors[(i % #colors) + 1]
		local bit = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.new(0, math.random(6, 12), 0, math.random(10, 18)),
			BackgroundColor3 = c,
			Rotation = math.random(0, 360),
			ZIndex = 25,
		}, parent)
		local angle = math.random() * math.pi * 2
		local dist = 0.2 + math.random() * 0.35
		local goal = UDim2.fromScale(0.5 + math.cos(angle) * dist, 0.42 + math.sin(angle) * dist * 0.8 + 0.25)
		TweenService:Create(bit, TweenInfo.new(1.4 + math.random() * 0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = goal,
			Rotation = bit.Rotation + math.random(-540, 540),
			BackgroundTransparency = 1,
		}):Play()
	end
end

-- Rings of light that grow from the pet.
local function rings(parent: Instance, count: number, color: Color3)
	for i = 1, count do
		task.delay((i - 1) * 0.18, function()
			if not parent.Parent then
				return
			end
			local r = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.new(0, 60, 0, 60), BackgroundTransparency = 1, ZIndex = 22 }, parent)
			circle(r)
			local st = make("UIStroke", { Thickness = 8, Color = color, Transparency = 0.1 }, r)
			TweenService:Create(r, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(0, 620, 0, 620) }):Play()
			TweenService:Create(st, TweenInfo.new(0.9), { Transparency = 1, Thickness = 1 }):Play()
		end)
	end
end

-- Returns the seconds it needs the screen.
-- Egg reveal (A3, D-111): (i) the dice tumble and land one by one, the total becomes "Luck x…";
-- (ii) the egg wobbles harder and harder, cracks, and waits a moment; (iii) a burst of light in
-- the rarity and variant colour, the pet and its name banner, and more for rarer finds.
-- Everything here is only a show: the server rolled the dice, the pet and the variant already.
local function reveal(info: any): number
	local rarity = tostring(info.rarity)
	local color = rarityColor(rarity)
	local vColor = variantColor(info)
	local tier = findTier(info)
	local low = settings.lowEffects
	local dice = if type(info.dice) == "table" then info.dice else {}
	-- quick: one hatch right after another, by someone who has seen a reveal before
	local quick = settings.seenReveal and os.clock() - lastRevealEnd < 4
	local speed = if quick then 0.5 else 1
	local diceTime = if #dice > 0 then (0.5 + 0.32 * #dice + 0.9) * speed else 0
	local eggTime = (Config.Reveal.eggSeconds[rarity] or 3) * (if low then 0.6 else 1) * speed
	local hold = (if tier >= 3 then 3.2 elseif tier >= 2 then 2.4 else 1.6) * (if quick then 0.7 else 1)
	local duration = diceTime + eggTime + hold
	local overlay = make("TextButton", { Name = "EggReveal", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 6, 22), BackgroundTransparency = 0.35, ZIndex = 20, Active = true, AutoButtonColor = false, Text = "" }, ctx.gui)
	local egg = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.new(0, 150, 0, 190), BackgroundColor3 = Color3.fromRGB(240, 230, 200), ZIndex = 21 }, overlay)
	circle(egg)
	local eggStroke = make("UIStroke", { Thickness = 4, Color = Color3.fromRGB(200, 190, 255) }, egg)
	local done = false
	local function close()
		if done then
			return
		end
		done = true
		revealing = false
		closeReveal = nil
		lastRevealEnd = os.clock()
		overlay:Destroy()
		if GuiService.SelectedObject and not GuiService.SelectedObject:IsDescendantOf(game) then
			GuiService.SelectedObject = nil
		end
		local nextInfo = table.remove(pendingReveals, 1)
		if nextInfo then
			task.defer(queueReveal, nextInfo)
		end
		if not settings.seenReveal then
			settings.seenReveal = true
			SetSetting:FireServer("seenReveal", true)
		end
	end
	if settings.seenReveal then
		-- after the first reveal: a tap anywhere, the Skip button or a controller button skips
		local skip = make("TextButton", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Size = UDim2.new(0, 160, 0, 48), BackgroundColor3 = Color3.fromRGB(60, 60, 75), TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 16, Text = "Skip", ZIndex = 26 }, overlay)
		ctx.corner(skip, 8)
		skip.Activated:Connect(close)
		overlay.Activated:Connect(close)
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = skip
		end
	end
	revealing = true
	closeReveal = close
	revealInfo = info
	-- a pet that was bought (a Harvester) never came from an egg: it appears at once
	local bought = info.bought == true
	egg.Visible = not bought and #dice == 0
	task.spawn(function()
		------------------------------------------------------------------ (i) the dice
		if #dice > 0 and not bought then
			local n = #dice
			local gap = 70
			local frames = {}
			for i = 1, n do
				local x = (i - (n + 1) / 2) * gap
				local d, label = dieFrame(overlay, x, -60)
				d.Position = UDim2.new(0.5, x + math.random(-160, 160), 0, -80)
				frames[i] = { frame = d, label = label, x = x }
				TweenService:Create(d, TweenInfo.new(0.45 * speed, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, x, 0.5, -60) }):Play()
			end
			local caption = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 20), Size = UDim2.new(0, 520, 0, 40), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 26, TextColor3 = Color3.fromRGB(230, 225, 255), TextStrokeTransparency = 0.3, Text = if n == 1 then "🎲 Rolling for luck..." else string.format("🎲 Rolling %d dice for luck...", n), ZIndex = 23 }, overlay)
			-- they tumble: numbers flicker and the dice spin
			local landed = 0
			local spinning = true
			task.spawn(function()
				while spinning and not done do
					for i = landed + 1, n do
						local fr = frames[i]
						fr.label.Text = tostring(math.random(1, 6))
						fr.frame.Rotation = math.random(-25, 25)
					end
					task.wait(0.06)
				end
			end)
			task.wait(0.5 * speed)
			local total = 0
			for i = 1, n do
				if done then
					return
				end
				landed = i
				local fr = frames[i]
				local face = tonumber(dice[i]) or 1
				total += face
				fr.label.Text = tostring(face)
				fr.frame.Rotation = 0
				fr.frame.Size = UDim2.new(0, 72, 0, 72)
				TweenService:Create(fr.frame, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = UDim2.new(0, 58, 0, 58) }):Play()
				if face == 6 then
					fr.frame.BackgroundColor3 = Color3.fromRGB(255, 225, 110) -- a six shines
				end
				sound("rbxasset://sounds/action_footsteps_plastic.mp3", 1.2 + face * 0.08, 0.5)
				caption.Text = string.format("Total %d", total)
				task.wait(0.32 * speed)
			end
			spinning = false
			local luck = tonumber(info.luck) or 1
			caption.Text = string.format("Luck x%.1f!", luck)
			caption.TextColor3 = if luck >= 3 then Color3.fromRGB(255, 215, 80) else Color3.fromRGB(170, 255, 190)
			caption.TextSize = 40
			TweenService:Create(caption, TweenInfo.new(0.25, Enum.EasingStyle.Back), { TextSize = 32 }):Play()
			sound("rbxasset://sounds/electronicpingshort.wav", 1 + math.min(luck, 4.6) * 0.1, 0.5)
			task.wait(0.9 * speed)
			if done then
				return
			end
			for _, fr in ipairs(frames) do
				TweenService:Create(fr.frame, TweenInfo.new(0.25), { Position = fr.frame.Position + UDim2.new(0, 0, 0, -220), BackgroundTransparency = 1 }):Play()
				local stroke = fr.frame:FindFirstChildOfClass("UIStroke")
				if stroke then
					TweenService:Create(stroke, TweenInfo.new(0.25), { Transparency = 1 }):Play()
				end
				fr.label.Visible = false
				local f = fr.frame
				task.delay(0.3, function() f:Destroy() end)
			end
			-- the luck stays small at the top while the egg opens
			caption.Position = UDim2.new(0.5, 0, 0, 70)
			caption.TextSize = 24
			egg.Visible = true
		end
		------------------------------------------------------------------ (ii) the egg
		local shakeTime = math.max(0.8, eggTime - 0.4)
		local shakes = if bought then 0 else math.max(3, math.floor(shakeTime / 0.28))
		for i = 1, shakes do
			if done then
				return
			end
			local angle = (i % 2 == 0 and 1 or -1) * (4 + 16 * (i / shakes) ^ 1.5)
			TweenService:Create(egg, TweenInfo.new(shakeTime / shakes / 2), { Rotation = angle }):Play()
			sound("rbxasset://sounds/action_footsteps_plastic.mp3", 0.7 + 0.5 * i / shakes, 0.25 + 0.2 * i / shakes)
			if i == shakes - 2 or i == shakes then
				-- a crack in the shell
				make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.35 + math.random() * 0.3, 0.3 + math.random() * 0.3), Size = UDim2.new(0, 60, 0, 4), Rotation = math.random(-60, 60), BackgroundColor3 = Color3.fromRGB(70, 55, 40), BorderSizePixel = 0, ZIndex = 22 }, egg)
			end
			-- near the end the egg glows in a colour that hints at what is inside
			if i > shakes * 0.6 then
				eggStroke.Color = (vColor or color)
				eggStroke.Thickness = 4 + 6 * (i / shakes)
			end
			task.wait(shakeTime / shakes)
		end
		if done then
			return
		end
		if not bought then
			egg.Rotation = 0
			task.wait(0.4 * speed) -- the pause before it opens
		end
		if done then
			return
		end
		------------------------------------------------------------------ (iii) the burst
		local burstColor = vColor or color
		local flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = if tier >= 3 then Color3.new(1, 1, 1) else burstColor, BackgroundTransparency = if low then 0.6 else 0.05, ZIndex = 23 }, overlay)
		TweenService:Create(flash, TweenInfo.new(if tier >= 3 then 1.1 else 0.6), { BackgroundTransparency = 1 }):Play()
		egg.Visible = false
		sound("rbxasset://sounds/action_get_up.mp3", 1.35, 0.6)
		if tier >= 2 then
			sound("rbxasset://sounds/electronicpingshort.wav", 0.8, 0.7)
		end
		if not low then
			rings(overlay, 1 + tier, burstColor)
			if tier >= 1 then
				confetti(overlay, tier * 14, { burstColor, color, Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 230, 120) })
			end
		end
		local size = if info.huge == true then 240 else 170
		local pet = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.new(0, 10, 0, 10), BackgroundColor3 = if vColor then vColor:Lerp(typeof(info.color) == "Color3" and info.color or color, 0.3) else (typeof(info.color) == "Color3" and info.color or color), ZIndex = 24 }, overlay)
		circle(pet)
		make("UIStroke", { Thickness = 6, Color = burstColor }, pet)
		if info.variant == "Rainbow" or info.variant == "Disco" then
			pet.BackgroundColor3 = Color3.new(1, 1, 1)
			cycleColors(pet, info.variant == "Disco")
		end
		TweenService:Create(pet, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Size = UDim2.new(0, size, 0, size) }):Play()
		local v = Config.GetVariant and Config.GetVariant(info.variant)
		local top = {}
		if info.huge == true then
			table.insert(top, "HUGE")
		end
		if v and v.name ~= "" then
			table.insert(top, string.upper(v.name))
		end
		local boostLine = ""
		local farm, fight = tonumber(info.farmBoost) or 0, tonumber(info.fightBoost) or 0
		if farm > 0 then
			boostLine = string.format('<br/><font size="18" color="#DDEEFF">+%d%% farm · +%d%% fight</font>', math.floor(farm * 100 + 0.5), math.floor(fight * 100 + 0.5))
		end
		local banner = make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.6),
			Size = UDim2.new(0, 560, 0, 130),
			BackgroundTransparency = 1,
			TextColor3 = Color3.new(1, 1, 1),
			TextStrokeTransparency = 0.2,
			Font = Enum.Font.GothamBlack,
			TextSize = 34,
			TextWrapped = true,
			RichText = true,
			Text = string.format(
				'%s%s<br/><font color="#%s" size="24">%s</font>%s',
				if #top > 0 then string.format('<font color="#%s">%s</font> ', burstColor:ToHex(), table.concat(top, " ")) else "",
				tostring(info.name),
				color:ToHex(),
				rarity,
				boostLine
			),
			ZIndex = 24,
		}, overlay)
		banner.TextTransparency = 1
		TweenService:Create(banner, TweenInfo.new(0.3), { TextTransparency = 0 }):Play()
		if tier >= 3 and not low then
			-- a big find: a second wave a moment later
			task.delay(0.6, function()
				if not done then
					rings(overlay, 3, Color3.new(1, 1, 1))
					confetti(overlay, 30, { burstColor, Color3.fromRGB(255, 255, 255) })
				end
			end)
		end
		task.wait(hold)
		close()
	end)
	return duration + 0.5
end

function queueReveal(info: any)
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
	sound("rbxasset://sounds/volume_slider.ogg", 0.8, 0.6)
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

------------------------------------------------------------------------------------------
-- Settings: Easy pull (no timing, flat +10%) and Low effects (for weak phones)
------------------------------------------------------------------------------------------
local refreshers: { () -> () } = {}
local function toggleRow(parent: Instance, order: number, name: string, label: string): () -> ()
	local b = make("TextButton", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = Color3.fromRGB(50, 60, 75),
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		Text = "",
	}, parent)
	ctx.corner(b, 8)
	local function refresh()
		local on = (settings :: any)[name] == true
		b.Text = string.format("%s: %s", label, on and "ON" or "OFF")
		b.BackgroundColor3 = on and Color3.fromRGB(50, 120, 70) or Color3.fromRGB(50, 60, 75)
	end
	refresh()
	b.MouseButton1Click:Connect(function()
		(settings :: any)[name] = not (settings :: any)[name]
		refresh()
		SetSetting:FireServer(name, (settings :: any)[name])
	end)
	return refresh
end

local function buildSettings()
	local button = make("TextButton", {
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundColor3 = Color3.fromRGB(45, 50, 62),
		TextColor3 = Color3.fromRGB(220, 225, 235),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		Text = "⚙ Settings",
	}, ctx.column)
	ctx.corner(button, 8)
	local panel = make("Frame", { Name = "Settings", LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false }, ctx.column)
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, panel)
	table.insert(refreshers, toggleRow(panel, 1, "easyPull", "Easy pull (no timing, +10%)"))
	table.insert(refreshers, toggleRow(panel, 2, "lowEffects", "Low effects"))
	table.insert(refreshers, toggleRow(panel, 3, "duelOffers", "Ask me to fight 1v1"))
	button.MouseButton1Click:Connect(function()
		panel.Visible = not panel.Visible
	end)
end

------------------------------------------------------------------------------------------
-- API used by the main client script
------------------------------------------------------------------------------------------
function M.Init(context: any)
	ctx = context
	buildGuide()
	buildSettings()
	task.spawn(watchTiles)
end

------------------------------------------------------------------------------------------
-- Glim's later lessons (TUTORIAL.md sections 3 and 5, D-088): one picture and at most 7
-- words, shown once, the first time it matters. Which ones were seen is saved by the server
-- (settings.lessons), so a lesson never comes back after a rejoin.
------------------------------------------------------------------------------------------
local LESSON_SECONDS = 6 -- how long a card stays
local LESSON_GAP = 10 -- quiet time between two cards, and after the tutorial ends
local lessonsSeen: { [string]: boolean } = {}
local lessonsKnown = false -- true once the server has said which lessons were seen
local lessonQueue: { string } = {}
local lessonBusy = false
local lessonQuietUntil = 0

-- Returns false when a fight cut it off before it could be read: then it counts as not seen.
local function showLesson(id: string): boolean
	local def = Config.Lessons[id]
	local card = make("Frame", {
		Name = "Lesson",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 56),
		Size = UDim2.new(0, 430, 0, 96),
		BackgroundColor3 = Color3.fromRGB(20, 26, 34),
		BackgroundTransparency = 0.12,
		Active = true, -- a click on the card is not a punch
		ZIndex = 15,
	}, ctx.gui)
	ctx.corner(card, 14)
	make("UIStroke", { Thickness = 3, Color = Color3.fromRGB(220, 255, 120) }, card)
	local scale = make("UIScale", { Scale = 0.6 }, card)
	-- the picture comes first and is the biggest thing on the card
	make("TextLabel", { Name = "Picture", Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(0, 80, 0, 80), BackgroundTransparency = 1, TextScaled = true, Text = def.picture, ZIndex = 16 }, card)
	make("TextLabel", {
		Name = "Words",
		Position = UDim2.new(0, 100, 0, 8),
		Size = UDim2.new(1, -112, 0, 80),
		BackgroundTransparency = 1,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.4,
		Font = Enum.Font.GothamBlack,
		TextSize = 26,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = def.words,
		ZIndex = 16,
	}, card)
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	sound("rbxasset://sounds/volume_slider.ogg", 1.7, 0.6)
	local began = os.clock()
	while os.clock() - began < LESSON_SECONDS and not FightScreen.Fighting() do
		task.wait(0.1)
	end
	local read = os.clock() - began > 2
	if read then
		SetSetting:FireServer("lesson", id) -- seen: the server remembers it
	end
	TweenService:Create(scale, TweenInfo.new(0.2), { Scale = 0 }):Play()
	task.wait(0.25)
	card:Destroy()
	return read
end

-- "Press Defend!" must come while the raid runs, so it only waits for the fight screen. All
-- others keep away from fights and from the test yard.
local function quietFor(id: string): boolean
	if tutorial.done ~= true or revealing or os.clock() < math.max(lessonQuietUntil, tutorialChangedAt + LESSON_GAP) then
		return false
	end
	if id == "defend" then
		return not FightScreen.Fighting()
	end
	return FightScreen.Calm()
end

local function pumpLessons()
	if lessonBusy then
		return
	end
	lessonBusy = true
	task.spawn(function()
		while #lessonQueue > 0 do
			-- wait for a quiet moment: no first-session guide, no egg on screen, no fight
			while not quietFor(lessonQueue[1]) do
				task.wait(0.5)
			end
			local id = table.remove(lessonQueue, 1) :: string
			if id == "defend" and player:GetAttribute("FarmRaided") ~= true then
				lessonsSeen[id] = nil -- the raid is over: teach it at the next one
				continue
			end
			local ok, result = pcall(showLesson, id)
			if not ok then
				warn("[Lessons] " .. tostring(result))
			elseif not result then
				table.insert(lessonQueue, id) -- cut off by a fight: again later
			end
			lessonQuietUntil = os.clock() + LESSON_GAP
		end
		lessonBusy = false
	end)
end

-- Shows a lesson if this player has never seen it. Safe to call again and again.
function M.Lesson(id: string)
	if not ctx or not lessonsKnown or not Config.Lessons or not Config.Lessons[id] or lessonsSeen[id] then
		return
	end
	lessonsSeen[id] = true
	table.insert(lessonQueue, id)
	pumpLessons()
end

-- The moments that can be read from the state the server sends.
local function checkLessons(s: any)
	if tutorial.done ~= true then
		return
	end
	local social = s.social
	if type(social) == "table" then
		if social.dailyReady == true then
			M.Lesson("daily")
		end
		local g = social.guide
		if type(g) == "table" and ((type(g.crops) == "table" and next(g.crops) ~= nil) or (type(g.pets) == "table" and next(g.pets) ~= nil)) then
			M.Lesson("guide")
		end
	end
	if (tonumber(s.level) or 0) >= Config.Steal.minLevel then
		M.Lesson("ward")
	end
	-- Stage 22 (TUTORIAL.md section 5): the first level up, the first locked thing to aim for,
	-- and the first trait card.
	local level = tonumber(s.level) or 0
	if level >= 2 then
		M.Lesson("levels")
	end
	if level >= 3 and type(s.nextUnlock) == "table" then
		M.Lesson("locked")
	end
	if type(s.traits) == "table" and type(s.traits.offer) == "table" then
		M.Lesson("traits")
	end
	if type(s.pets) == "table" then
		for _, pet in ipairs(s.pets) do
			local m = pet.merge
			if type(m) == "table" and m.maxed ~= true and (tonumber(m.need) or 0) > 0 and (tonumber(m.have) or 0) >= (tonumber(m.need) or 0) then
				M.Lesson("merge")
			end
			if pet.role == "Harvester" then
				M.Lesson("harvester")
			end
			if pet.role == "Guardian" and pet.equipped then
				M.Lesson("guardian")
			end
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
