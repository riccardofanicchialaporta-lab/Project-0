--!strict
-- Glow Time and weather on screen (a small clock, a banner when it changes, light, simple rain or
-- snow), and the door to the Seed Shop window and the seed bar (SeedShop).
-- Display only: buying and planting are decided by the server (Economy.BuySeeds, Economy.HeldSeed).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local UiKit = require(script.Parent:WaitForChild("UiKit")) :: any
local Icons = require(script.Parent:WaitForChild("Icons")) :: any
local SeedShop = require(script.Parent:WaitForChild("SeedShop")) :: any
local SeedBar = require(script.Parent:WaitForChild("SeedBar")) :: any
local ClientSettings = require(script.Parent:WaitForChild("ClientSettings")) :: any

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

M.CloseShop = SeedShop.Close :: () -> ()
M.ShopOpen = SeedShop.IsOpen :: () -> boolean
M.OpenShop = SeedShop.Open :: () -> ()

local function seedShopPad(): BasePart?
	local map = workspace:FindFirstChild("NightgardenMap")
	local row = map and map:FindFirstChild("ServiceRow")
	local stall = row and row:FindFirstChild("SeedShop")
	local pad = stall and stall:FindFirstChild("ServicePoint_Reserved")
	return if pad and pad:IsA("BasePart") then pad else nil
end
M.ShopPad = seedShopPad

-- The seed in your hand (nil = none), and how many of it you have (D-137).
M.Seed = SeedBar.Held :: () -> (string?, number)

function M.PlantText(): string
	local id = SeedBar.Held()
	return if id then "Plant " .. Config.Crops[id].displayName else "Pick a seed"
end

------------------------------------------------------------------------------------------
-- Day, night and weather
------------------------------------------------------------------------------------------
local pill: TextLabel
local pillIcon: any
local pillPlate: any, pillWords: any = nil, nil
local pillColor: Color3? = nil
local pillLow: boolean? = nil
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

local WEATHER_ICON = { Storm = "storm", Frost = "glow", GoldHaze = "glow", SoftRain = "sprout" }
local function describeWeather(w: any): string
	if w.mutation then
		return string.format("%s! %s crops!", string.upper(w.name), w.mutation)
	end
	return string.upper(w.name) .. "! Crops grow faster!"
end

local function showBanner(text: string)
	if game:GetService("Players").LocalPlayer:GetAttribute("PanelOpen") == true then
		return -- not over an open panel; the pill at the top says it too
	end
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
		motes.Rate = if ClientSettings.Get("lowEffects") then 8 elseif ClientSettings.Phone() then 18 else 32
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
	local low = ClientSettings.Get("lowEffects") == true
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
			e.Rate = if ClientSettings.Phone() then 60 else 120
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
		Size = UDim2.new(0, 0, 0, 52),
		Text = "",
		TextTransparency = 1, -- the plate in it shows the words
		BackgroundTransparency = 1,
	}, ctx.gui)
	pill:SetAttribute("Skip", true)
	pillPlate = make("Frame", { Name = "Plate", Size = UDim2.fromScale(1, 1) }, pill)
	UiKit.Plate(pillPlate, UiKit.BLUE, 17, 4)
	pillWords = UiKit.Text(pillPlate, "", 22, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X }, true)
	pillWords:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() -- as wide as its words
		local s = math.max(0.01, pillWords.AbsoluteSize.Y / math.max(1, pill.Size.Y.Offset))
		pill.Size = UDim2.fromOffset(math.floor(pillWords.AbsoluteSize.X / s + (if pillLow then 56 else 86) + 0.5), pill.Size.Y.Offset)
	end)
	pillIcon = Icons.Make(pillPlate, "glow", { AnchorPoint = Vector2.new(0.5, 0.5), Rotation = -8 })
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
				showBanner(night and "GLOW TIME! Lucky crops!" or "Glow Time is over.")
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
				showBanner(if moon then "HARVEST FESTIVAL! Crops go wild!" else "The Harvest Festival is over.")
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
				showBanner(describeWeather(w))
			end
			applyLook()
		end
	end)
	applyLook()
end

-- One thing at a time: the festival, else the weather that is on, else Glow Time.
local function refreshPill()
	local now = serverNow()
	local text, icon
	local w = weatherDef(workspace:GetAttribute("NG_Weather"))
	local moonAt = workspace:GetAttribute("NG_NextMoonAt")
	local night = workspace:GetAttribute("NG_Night") == true
	local phaseLeft = mmss((workspace:GetAttribute("NG_PhaseEnds") or now) - now)
	if workspace:GetAttribute("NG_Moon") == true then
		text, icon = "Harvest Festival  " .. mmss((workspace:GetAttribute("NG_MoonEnds") or now) - now), "party"
	elseif w then
		text, icon = w.name .. "  " .. mmss((workspace:GetAttribute("NG_WeatherEnds") or now) - now), WEATHER_ICON[w.id] or "storm"
	elseif night then
		text, icon = "Glow Time!  " .. phaseLeft, "glow"
	elseif type(moonAt) == "number" and moonAt - now > 0 and moonAt - now <= Config.HarvestMoon.soonSeconds and math.floor(now / 8) % 2 == 0 then
		local left = math.floor(moonAt - now)
		text, icon = string.format("Festival in %d:%02d:%02d", left // 3600, (left % 3600) // 60, left % 60), "party"
	else
		text, icon = "Glow Time in " .. phaseLeft, "clock"
	end
	pill.Text, pillWords.Text = text, text
	Icons.Set(pillIcon, icon)
	local color = if icon == "party" then UiKit.GOLD elseif icon == "clock" then UiKit.BLUE elseif icon == "glow" then UiKit.PURPLE else Color3.fromRGB(255, 140, 30)
	if color ~= pillColor then
		pillColor = color
		pillPlate.BackgroundColor3 = color
	end
	local low = ctx.gui.AbsoluteSize.Y < 480
	if low ~= pillLow then -- small on a phone
		pillLow = low
		local side = if low then 46 else 70
		pill.Size, pillWords.TextSize = UDim2.fromOffset(pill.Size.X.Offset, if low then 34 else 52), if low then 15 else 22
		pillWords.Position = UDim2.fromOffset(if low then 42 else 64, 0)
		pillIcon.Position, pillIcon.Size = UDim2.new(0, if low then 20 else 28, 0.5, -1), UDim2.fromOffset(side, side)
	end
	pill.Visible = not ctx.tutorialActive()
end

function M.Init(c: any)
	ctx = c
	SeedShop.Init({ gui = c.gui, commas = c.commas, tutorialActive = c.tutorialActive, preferredInput = c.preferredInput, myLot = c.myLot, shopPad = seedShopPad })
	buildWorldHud()
	task.spawn(function()
		while true do
			refreshPill()
			-- the hatch scene has its own light and gives back what it found: a change of light in between is redone
			if os.clock() > lookUntil and math.abs(Lighting.ClockTime - lookNow.ClockTime) > 0.2 and not workspace:FindFirstChild("NG_HatchScene") then
				applyLook()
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
	state = s
	SeedShop.OnState(s)
end
ClientSettings.Changed:Connect(function(name)
	if name == "lowEffects" and colorFx then
		applyLook()
	end
end)

return M
