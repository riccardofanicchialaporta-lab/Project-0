--!strict
-- Stage 9B client: the Seed Shop panel (four crops, stock that changes every 5 minutes), the
-- seed bar (which seed the plant prompt uses), and day / night / weather on screen (a
-- countdown pill, a banner when it changes, lighting, simple rain or snow).
-- Display only: buying and planting are decided by the server (Economy.BuySeeds,
-- Economy.SeedToPlant). Placeholder UI (no ForgeGUI). Buttons are 44 px for touch.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local UiKit = require(script.Parent:WaitForChild("UiKit")) :: any
local Remotes = Shared:WaitForChild("Remotes")
local BuyRemote = Remotes:WaitForChild("BuySeeds") :: RemoteEvent
local SettingRemote = Remotes:WaitForChild("SetSetting") :: RemoteEvent

local M = {}
local ctx: any = nil
local state: any = {}

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	return ctx.make(className, props, parent)
end

local function mmss(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

-- Why each crop is worth choosing (B1: every crop has a situation where it is best).
local BEST_FOR = {
	Emberroot = "Quick! Most XP while you play",
	Duskgrain = "Good for a short break",
	Thornberry = "More Coins each minute",
	Stormgourd = "Best while you're away",
}

local function lovedBy(cropId: string): string?
	for _, pet in ipairs(state.pets or {}) do
		if pet.equipped and pet.role == "Worker" and pet.crop == cropId then
			return pet.name
		end
	end
	return nil
end

------------------------------------------------------------------------------------------
-- Seed Shop panel
------------------------------------------------------------------------------------------
local panel: Frame
local restockLabel: TextLabel
local rows: { [string]: { frame: Frame, info: TextLabel, stock: TextLabel, buy1: TextButton, buy5: TextButton } } = {}

local function buildShop()
	panel = make("Frame", {
		Name = "SeedShop",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.new(0, 460, 0, 400),
		BackgroundColor3 = Color3.fromRGB(30, 34, 46),
		BackgroundTransparency = 0.05,
		Visible = false,
		Active = true, -- a click on the shop is not a punch
		ZIndex = 10,
	}, ctx.gui)
	UiKit.Window(panel, Color3.fromRGB(64, 176, 84))
	make("TextLabel", {
		Text = "Seed Shop",
		Font = Enum.Font.GothamBold,
		TextSize = 24,
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 16, 0, 10),
		Size = UDim2.new(1, -80, 0, 30),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 11,
	}, panel)
	restockLabel = make("TextLabel", {
		Text = "",
		Font = Enum.Font.Gotham,
		TextSize = 15,
		TextColor3 = Color3.fromRGB(200, 210, 230),
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 16, 0, 40),
		Size = UDim2.new(1, -80, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 11,
	}, panel)
	local close = make("TextButton", {
		Text = "X",
		Font = Enum.Font.GothamBold,
		TextSize = 20,
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = Color3.fromRGB(170, 60, 60),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.new(0, 44, 0, 44),
		ZIndex = 11,
	}, panel)
	ctx.corner(close, 8)
	close.MouseButton1Click:Connect(function()
		panel.Visible = false
		GuiService.SelectedObject = nil
	end)
	local list = make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 68), Size = UDim2.new(1, -20, 1, -78), ZIndex = 11 }, panel)
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	for i, cropId in ipairs(Config.CropOrder) do
		local crop = Config.Crops[cropId]
		local frame = make("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 74), BackgroundColor3 = Color3.fromRGB(45, 50, 66), ZIndex = 11 }, list)
		ctx.corner(frame, 10)
		local swatch = make("Frame", { Position = UDim2.new(0, 8, 0.5, -22), Size = UDim2.new(0, 44, 0, 44), BackgroundColor3 = crop.matureColor, ZIndex = 12 }, frame)
		ctx.corner(swatch, 22)
		local info = make("TextLabel", {
			RichText = true,
			Text = "",
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 60, 0, 4),
			Size = UDim2.new(1, -170, 0, 48),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
			ZIndex = 12,
		}, frame)
		local stock = make("TextLabel", {
			Text = "",
			Font = Enum.Font.GothamMedium,
			TextSize = 13,
			TextColor3 = Color3.fromRGB(180, 230, 180),
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 60, 1, -22),
			Size = UDim2.new(1, -170, 0, 18),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 12,
		}, frame)
		local function button(text: string, x: number): TextButton
			local b = make("TextButton", {
				Text = text,
				Font = Enum.Font.GothamBold,
				TextSize = 15,
				TextColor3 = Color3.new(1, 1, 1),
				BackgroundColor3 = Color3.fromRGB(60, 150, 80),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, x, 0.5, 0),
				Size = UDim2.new(0, 50, 0, 44),
				ZIndex = 12,
			}, frame)
			ctx.corner(b, 8)
			return b
		end
		local buy1, buy5 = button("1", -60), button("5", -6)
		buy1.MouseButton1Click:Connect(function()
			BuyRemote:FireServer(cropId, 1)
		end)
		buy5.MouseButton1Click:Connect(function()
			BuyRemote:FireServer(cropId, buy5:GetAttribute("Amount") or 5)
		end)
		rows[cropId] = { frame = frame, info = info, stock = stock, buy1 = buy1, buy5 = buy5 }
	end
end

local function refreshShop()
	if not panel or not panel.Visible then
		return
	end
	local shop = state.shop or { items = {}, restockAt = 0 }
	restockLabel.Text = "New stock in " .. mmss((shop.restockAt or 0) - serverNow()) .. "  ·  Coins: " .. ctx.commas(state.coins or 0)
	local byCrop = {}
	for _, it in ipairs(shop.items or {}) do
		byCrop[it.crop] = it
	end
	local tutorial = ctx.tutorialActive()
	for cropId, row in pairs(rows) do
		local crop = Config.Crops[cropId]
		local it = byCrop[cropId]
		local locked = (state.level or 1) < crop.level
		local love = lovedBy(cropId)
		row.info.Text = string.format(
			"<b>%s</b>  %d Coins%s\n%s · sells %d each%s",
			crop.displayName,
			crop.seedPrice,
			locked and string.format("  <font color='#ffb060'>Level %d</font>", crop.level) or "",
			mmss(crop.growSeconds),
			crop.sellPrice,
			love and ("  <font color='#ff90b0'>♥ " .. love .. "</font>") or ""
		)
		local canBuy = false
		if locked then
			row.stock.Text = "Unlocks at Level " .. crop.level
			row.stock.TextColor3 = Color3.fromRGB(255, 180, 100)
		elseif not it or not it.inStock then
			row.stock.Text = "Sold out. Come back soon!"
			row.stock.TextColor3 = Color3.fromRGB(230, 140, 140)
		else
			canBuy = true
			row.stock.Text = (it.left and (it.left .. " in stock · ") or "Always in stock · ") .. BEST_FOR[cropId]
			row.stock.TextColor3 = Color3.fromRGB(180, 230, 180)
		end
		local five = it and it.left and math.min(5, it.left) or 5
		row.buy5.Text = tostring(five)
		row.buy5:SetAttribute("Amount", five)
		local coins = state.coins or 0
		for _, b in ipairs({ row.buy1, row.buy5 }) do
			local n = b == row.buy1 and 1 or five
			local ok = canBuy and coins >= crop.seedPrice * n and not (tutorial and cropId ~= Config.FirstCrop)
			b.Active = ok
			b.AutoButtonColor = ok
			b.BackgroundColor3 = ok and Color3.fromRGB(60, 150, 80) or Color3.fromRGB(90, 90, 100)
		end
		row.buy5.Visible = five > 1
		-- during the tutorial only the first crop is lit up
		row.frame.BackgroundColor3 = (tutorial and cropId == Config.FirstCrop) and Color3.fromRGB(70, 90, 60) or Color3.fromRGB(45, 50, 66)
	end
end

-- Stage 24A: one panel at a time. Opening a menu panel closes the Seed Shop.
function M.CloseShop()
	if panel and panel.Visible then
		panel.Visible = false
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
	end
end

function M.ShopOpen(): boolean
	return panel ~= nil and panel.Visible
end

function M.OpenShop()
	if not panel then
		return
	end
	panel.Visible = true
	refreshShop()
	if UserInputService.GamepadEnabled then
		GuiService.SelectedObject = rows[Config.FirstCrop].buy1
	end
end

------------------------------------------------------------------------------------------
-- Seed bar: shown when the player owns two or more kinds of seed
------------------------------------------------------------------------------------------
local seedBar: Frame
local function buildSeedBar()
	seedBar = make("Frame", {
		Name = "SeedBar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(0, 0, 0, 52),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Visible = false,
	}, ctx.gui)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, seedBar)
end

local function refreshSeedBar()
	if not seedBar then
		return
	end
	for _, c in ipairs(seedBar:GetChildren()) do
		if c:IsA("TextButton") then
			c:Destroy()
		end
	end
	local kinds = 0
	for i, cropId in ipairs(Config.CropOrder) do
		local n = (state.seeds or {})[cropId] or 0
		if n > 0 then
			kinds += 1
			local selected = state.seedToPlant == cropId
			local b = make("TextButton", {
				LayoutOrder = i,
				Text = string.format("%s ×%d", Config.Crops[cropId].displayName, n),
				Font = Enum.Font.GothamBold,
				TextSize = 14,
				TextColor3 = Color3.new(1, 1, 1),
				BackgroundColor3 = selected and Config.Crops[cropId].matureColor or Color3.fromRGB(40, 44, 58),
				Size = UDim2.new(0, 124, 0, 48),
			}, seedBar)
			ctx.corner(b, 10)
			if selected then
				make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }, b)
			end
			b.MouseButton1Click:Connect(function()
				SettingRemote:FireServer("plantSeed", cropId)
			end)
		end
	end
	seedBar.Visible = kinds >= 2 and not ctx.tutorialActive()
end

-- The seed that goes in next, and how many of it you have.
function M.Seed(): (string?, number)
	local id = state.seedToPlant
	return id, id and (state.seeds or {})[id] or 0
end

function M.PlantText(): string
	local id = state.seedToPlant
	return id and ("Plant " .. Config.Crops[id].displayName) or "Plant (no seeds)"
end

------------------------------------------------------------------------------------------
-- Day, night and weather
------------------------------------------------------------------------------------------
local pill: TextLabel
local banner: TextLabel
local rainPart: Part? = nil
local emitter: ParticleEmitter? = nil

local function weatherDef(id: string?): any
	for _, w in ipairs(Config.World.weathers) do
		if w.id == id then
			return w
		end
	end
	return nil
end

local function describeWeather(w: any): string
	if w.mutation then
		return string.format("%s %s: %s ×%d", w.icon, w.name, w.mutation, w.mult)
	end
	return string.format("%s %s: crops grow ×%.1f", w.icon, w.name, w.growthSpeed)
end

local function showBanner(text: string)
	banner.Text = text
	banner.Visible = true
	banner.TextTransparency = 0
	task.delay(4, function()
		if banner.Text == text then
			TweenService:Create(banner, TweenInfo.new(0.8), { TextTransparency = 1 }):Play()
		end
	end)
end

-- D-125: no night. DAY is the normal light; GLOW is the golden light of Glow Time (the server
-- still calls it "night": the same clock and the same mutation rolls) and of the Harvest Festival.
local DAY = { ClockTime = 14.2, Brightness = 2.3, Ambient = Color3.fromRGB(112, 116, 134), OutdoorAmbient = Color3.fromRGB(142, 148, 170), ExposureCompensation = 0.12 }
local GLOW = { ClockTime = 16.9, Brightness = 2.7, Ambient = Color3.fromRGB(142, 116, 128), OutdoorAmbient = Color3.fromRGB(176, 146, 140), ExposureCompensation = 0.16 }
local lookNow: any = DAY
local lookUntil = 0
do -- clear air, a soft blue distance, a little more colour
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if air then
		air.Density, air.Offset, air.Haze, air.Glare = 0.27, 0.1, 0.9, 0.15
		air.Color, air.Decay = Color3.fromRGB(206, 232, 255), Color3.fromRGB(150, 190, 236)
	end
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if sky then
		sky.StarCount = 0
	end
	for k, v in pairs(DAY) do
		(Lighting :: any)[k] = v
	end
end
local colorFx = Instance.new("ColorCorrectionEffect")
colorFx.Name = "NightgardenWeather"
colorFx.Parent = Lighting

-- golden motes that float up around the camera in Glow Time (fewer with Low effects)
local motes: ParticleEmitter? = nil
local motePart: Part? = nil
local function glow(on: boolean)
	if on and not motePart then
		local p = Instance.new("Part")
		p.Name = "NightgardenGlow"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Transparency = 1
		p.Size = Vector3.new(90, 24, 90)
		motes = UiKit.New("ParticleEmitter", {
			Texture = UiKit.GLOW,
			Lifetime = NumberRange.new(4, 7),
			Speed = NumberRange.new(0.6, 2),
			SpreadAngle = Vector2.new(50, 50),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.7), NumberSequenceKeypoint.new(1, 0) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.1), NumberSequenceKeypoint.new(1, 1) }),
			Color = ColorSequence.new(Color3.fromRGB(255, 226, 120), Color3.fromRGB(255, 150, 200)),
			LightEmission = 1,
			LightInfluence = 0,
		}, p)
		p.Parent = workspace.CurrentCamera
		motePart = p
	end
	if motes then
		motes.Rate = if state.settings and state.settings.lowEffects then 8 else 32
		motes.Enabled = on
	end
end

local function applyLook()
	local night = workspace:GetAttribute("NG_Night") == true
	local w = weatherDef(workspace:GetAttribute("NG_Weather"))
	local info = TweenInfo.new(3)
	lookNow = if night then GLOW else DAY
	lookUntil = os.clock() + 3.5
	TweenService:Create(Lighting, info, lookNow):Play()
	local tint = if night then Color3.fromRGB(255, 240, 222) else Color3.new(1, 1, 1)
	glow(night)
	if w and w.id == "Storm" then
		tint = Color3.fromRGB(214, 222, 240)
	elseif w and w.id == "Frost" then
		tint = Color3.fromRGB(228, 240, 255)
	elseif w and w.id == "GoldHaze" then
		tint = Color3.fromRGB(255, 230, 170)
	elseif w and w.id == "SoftRain" then
		tint = Color3.fromRGB(230, 236, 244)
	end
	TweenService:Create(colorFx, info, { TintColor = tint, Saturation = if night then 0.2 else 0.14, Contrast = 0.05 }):Play()
	-- rain or snow that follows the camera (none with Low effects)
	local low = state.settings and state.settings.lowEffects
	local wantRain = w and (w.id == "Storm" or w.id == "SoftRain" or w.id == "Frost") and not low
	if wantRain then
		if not rainPart then
			local p = Instance.new("Part")
			p.Name = "NightgardenWeatherEmitter"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Transparency = 1
			p.Size = Vector3.new(80, 1, 80)
			local e = Instance.new("ParticleEmitter")
			e.EmissionDirection = Enum.NormalId.Bottom
			e.Rate = 120
			e.Lifetime = NumberRange.new(1.5, 2)
			e.LightInfluence = 0
			e.Parent = p
			p.Parent = workspace.CurrentCamera
			rainPart, emitter = p, e
		end
		local e = emitter :: ParticleEmitter
		local snow = w.id == "Frost"
		e.Speed = snow and NumberRange.new(6, 10) or NumberRange.new(60, 80)
		e.Size = NumberSequence.new(snow and 0.35 or 0.12)
		e.Color = ColorSequence.new(snow and Color3.new(1, 1, 1) or Color3.fromRGB(170, 200, 255))
		e.Transparency = NumberSequence.new(0.3)
		e.Enabled = true
	elseif emitter then
		emitter.Enabled = false
	end
end

local function buildWorldHud()
	pill = make("TextLabel", {
		Name = "WorldPill",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 8), -- top right: the top left is the menu (Stage 24A)
		Size = UDim2.new(0, 0, 0, 34),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "",
		Font = Enum.Font.GothamMedium,
		TextSize = 15,
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = Color3.fromRGB(20, 24, 36),
		BackgroundTransparency = 0.25,
	}, ctx.gui)
	ctx.corner(pill, 17)
	make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, pill)
	banner = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.22, 0),
		Size = UDim2.new(0, 600, 0, 40),
		Text = "",
		Font = Enum.Font.GothamBold,
		TextSize = 28,
		TextColor3 = Color3.fromRGB(255, 240, 200),
		TextStrokeTransparency = 0.4,
		BackgroundTransparency = 1,
		Visible = false,
	}, ctx.gui)
	local lastNight, lastWeather = workspace:GetAttribute("NG_Night"), workspace:GetAttribute("NG_Weather")
	workspace:GetAttributeChangedSignal("NG_Night"):Connect(function()
		local night = workspace:GetAttribute("NG_Night") == true
		if night ~= lastNight then
			lastNight = night
			if not ctx.tutorialActive() then
				showBanner(night and "✨ GLOW TIME! Crops may mutate!" or "Glow Time is over.")
			end
			applyLook()
		end
	end)
	-- Stage 24B (D-114): the weekly Harvest Moon
	local lastMoon = workspace:GetAttribute("NG_Moon") == true
	workspace:GetAttributeChangedSignal("NG_Moon"):Connect(function()
		local moon = workspace:GetAttribute("NG_Moon") == true
		if moon ~= lastMoon then
			lastMoon = moon
			if not ctx.tutorialActive() then
				showBanner(if moon then "🎉 HARVEST FESTIVAL! More mutations for 30 minutes!" else "🎉 The Harvest Festival is over.")
			end
			applyLook()
		end
	end)
	workspace:GetAttributeChangedSignal("NG_Weather"):Connect(function()
		local id = workspace:GetAttribute("NG_Weather")
		if id ~= lastWeather then
			lastWeather = id
			local w = weatherDef(id)
			if w and not ctx.tutorialActive() then
				showBanner(describeWeather(w) .. "!")
			end
			applyLook()
		end
	end)
	applyLook()
end

local function refreshPill()
	local now = serverNow()
	local night = workspace:GetAttribute("NG_Night") == true
	local phaseEnds = workspace:GetAttribute("NG_PhaseEnds") or now
	local text = night and ("✨ Glow Time! " .. mmss(phaseEnds - now)) or ("✨ Glow Time in " .. mmss(phaseEnds - now))
	-- Stage 24B: the Harvest Moon, and a countdown in the hours before it
	if workspace:GetAttribute("NG_Moon") == true then
		text = "🎉 Harvest Festival · more mutations · " .. mmss((workspace:GetAttribute("NG_MoonEnds") or now) - now)
	else
		local moonAt = workspace:GetAttribute("NG_NextMoonAt")
		if type(moonAt) == "number" and moonAt - now > 0 and moonAt - now <= Config.HarvestMoon.soonSeconds then
			local left = math.floor(moonAt - now)
			text ..= string.format("   🎉 Festival in %d:%02d:%02d", left // 3600, (left % 3600) // 60, left % 60)
		end
	end
	local w = weatherDef(workspace:GetAttribute("NG_Weather"))
	if w then
		text ..= "   " .. describeWeather(w) .. " · " .. mmss((workspace:GetAttribute("NG_WeatherEnds") or now) - now)
	else
		local nextAt = workspace:GetAttribute("NG_NextWeatherAt")
		if nextAt then
			text ..= "   Weather in " .. mmss(nextAt - now)
		end
	end
	pill.Text = text
	pill.Visible = not ctx.tutorialActive()
end

------------------------------------------------------------------------------------------

function M.Init(c: any)
	ctx = c
	buildShop()
	buildSeedBar()
	buildWorldHud()
	task.spawn(function()
		while true do
			refreshPill()
			refreshShop()
			-- the hatch scene has its own light and gives back what it found: a change of light in between is redone
			if os.clock() > lookUntil and math.abs(Lighting.ClockTime - lookNow.ClockTime) > 0.2 and not workspace:FindFirstChild("NG_HatchScene") then
				applyLook()
			end
			-- close the shop when the player walks away from it
			if panel.Visible then
				local map = workspace:FindFirstChild("NightgardenMap")
				local row = map and map:FindFirstChild("ServiceRow")
				local stall = row and row:FindFirstChild("SeedShop")
				local pad = stall and stall:FindFirstChild("ServicePoint_Reserved")
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if pad and pad:IsA("BasePart") and root and (root.Position - pad.Position).Magnitude > 40 then
					panel.Visible = false
				end
			end
			task.wait(1)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if motePart and motes and motes.Enabled and cam then
			motePart.CFrame = CFrame.new(cam.CFrame.Position + cam.CFrame.LookVector * 30)
		end
		if rainPart and emitter and emitter.Enabled and cam then
			rainPart.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 30, 0))
		end
	end)
end

function M.OnState(s: any)
	local lowBefore = state.settings and state.settings.lowEffects
	state = s
	refreshShop()
	refreshSeedBar()
	if (s.settings and s.settings.lowEffects) ~= lowBefore then
		applyLook()
	end
end

return M
