--!nonstrict
-- The PvP symbol and the border of a fight (user, 2026-12-24; D-140). Display and smooth walls only: the server
-- says where players can fight (attribute CombatZone), who is held (CombatUntil, CombatHold) and which zones
-- there are (attribute Zones of the Gameplay folder, written by server Combat/Zones).
--   symbol   a red round sign at the right end of Roblox's own top row, only inside a fighting area. While the
--            combat timer runs it also counts the seconds.
--   border   while the timer runs an invisible wall without friction or bounce stands at the border, only on this
--            screen and only for this body: you slide along it. Close to it a red shimmer shows where it is.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local UiKit = require(script.Parent.Parent:WaitForChild("UiKit")) :: any
local Icons = require(script.Parent.Parent:WaitForChild("Icons")) :: any

local M = {}
local player = Players.LocalPlayer
local T = Config.Combat.timer
local new, Text = UiKit.New, UiKit.Text
local SEE = 24 -- studs from the border where the shimmer begins
local THICK, TALL = 4, 170

------------------------------------------------------------------------------------------
-- The symbol
------------------------------------------------------------------------------------------
local gui: ScreenGui, holder: Frame, sign: Frame, count: Frame, number: TextLabel, bar: Frame, pop: UIScale
local shown, counting = false, false

local function place()
	local free = GuiService.TopbarInset
	local high = if free.Height > 0 then free.Height else 58
	local right = if free.Width > 0 then free.Max.X - gui.AbsolutePosition.X else gui.AbsoluteSize.X
	holder.Position = UDim2.fromOffset(math.min(right, gui.AbsoluteSize.X) - 10, -high / 2)
end

local function build()
	gui = new("ScreenGui", { Name = "NG_PvpSign", ResetOnSpawn = false, DisplayOrder = 3, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	holder = new("Frame", { Name = "Holder", AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Visible = false }, gui)
	pop = new("UIScale", { Scale = 0 }, holder)
	count = new("Frame", { Name = "Count", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0.5, 0), Size = UDim2.fromOffset(24, 34), BackgroundColor3 = UiKit.INK, BackgroundTransparency = 0.15, Visible = false }, holder)
	UiKit.Round(count, 17)
	number = Text(count, "15", 22, { Name = "Seconds", Position = UDim2.fromOffset(10, 1), Size = UDim2.new(1, -36, 1, -8), TextXAlignment = Enum.TextXAlignment.Center }, true)
	local well = new("Frame", { Position = UDim2.new(0, 14, 1, -8), Size = UDim2.new(1, -44, 0, 4), BackgroundColor3 = UiKit.LINE }, count)
	UiKit.Round(well, 2)
	bar = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = UiKit.RED }, well)
	UiKit.Round(bar, 2)
	sign = new("Frame", { Name = "Sign", Size = UDim2.fromScale(1, 1), BackgroundColor3 = UiKit.RED, ZIndex = 3 }, holder)
	UiKit.Round(sign, 22)
	new("UIStroke", { Thickness = 2.5, Color = UiKit.INK }, sign)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(196, 176, 184)) }, sign)
	Icons.Make(sign, "arena", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(28, 28), ZIndex = 4 })
	Text(sign, "PvP", 14, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5 }, true)
	place()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
end

local function secondsLeft(): number
	local untilTime = player:GetAttribute("CombatUntil")
	return if type(untilTime) == "number" then math.max(0, untilTime - workspace:GetServerTimeNow()) else 0
end

local function show(on: boolean)
	if shown == on then
		return
	end
	shown = on
	if on then
		holder.Visible = true
		UiKit.Tween(pop, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
	else
		UiKit.Tween(pop, 0.16, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.18, function()
			if not shown then
				holder.Visible = false
			end
		end)
	end
end

local lastUntil: any = nil
local function refresh(left: number)
	show(player:GetAttribute("InDuel") ~= true and (left > 0 or player:GetAttribute("CombatZone") ~= nil))
	local on = left > 0
	if on ~= counting then
		counting = on
		count.Visible = true
		UiKit.Tween(count, 0.2, { Size = UDim2.fromOffset(if on then 84 else 24, 34) }, Enum.EasingStyle.Quad)
		if not on then
			task.delay(0.2, function()
				if not counting then
					count.Visible = false
				end
			end)
		end
	end
	if on then
		local words = tostring(math.ceil(left))
		if number.Text ~= words then
			number.Text = words
		end
		bar.Size = UDim2.fromScale(math.clamp(left / T.seconds, 0, 1), 1)
		local untilTime = player:GetAttribute("CombatUntil")
		if untilTime ~= lastUntil then -- a new hit: 15 again
			lastUntil = untilTime
			local s = UiKit.ScaleOf(sign)
			s.Scale = 1.22
			UiKit.Tween(s, 0.25, { Scale = 1 })
		end
	else
		lastUntil = nil
	end
end

------------------------------------------------------------------------------------------
-- The border
------------------------------------------------------------------------------------------
type Wall = { part: Part, face: CFrame, half: number } -- face: its middle on the border, looking to the allowed side
local walls: { Wall } = {}
local folder: Folder? = nil
local pane: Part? = nil
local paneWords: TextLabel? = nil
local glow: Frame? = nil
local line: Part? = nil
local built = ""

local function clear()
	for _, w in ipairs(walls) do
		w.part:Destroy()
	end
	walls = {}
	built = ""
end

-- One wall: `face` looks to the allowed side; the wall stands behind it.
local function wall(face: CFrame, long: number)
	local p = Instance.new("Part")
	p.Name = "Edge"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 100) -- no friction and no bounce
	p.Size = Vector3.new(long, TALL, THICK)
	p.CFrame = face * CFrame.new(0, TALL / 2 - 20, THICK / 2)
	p.Parent = folder
	table.insert(walls, { part = p, face = face, half = long / 2 })
end

-- Four walls just inside a rectangle nobody may enter.
local function around(x1: number, x2: number, z1: number, z2: number)
	local x, z, w, d = (x1 + x2) / 2, (z1 + z2) / 2, x2 - x1, z2 - z1
	wall(CFrame.lookAt(Vector3.new(x, 0, z1), Vector3.new(x, 0, z1 - 1)), w)
	wall(CFrame.lookAt(Vector3.new(x, 0, z2), Vector3.new(x, 0, z2 + 1)), w)
	wall(CFrame.lookAt(Vector3.new(x1, 0, z), Vector3.new(x1 - 1, 0, z)), d)
	wall(CFrame.lookAt(Vector3.new(x2, 0, z), Vector3.new(x2 + 1, 0, z)), d)
end

local function buildWalls(hold: string)
	clear()
	local ok, zones = pcall(function()
		return HttpService:JSONDecode(Shared:GetAttribute("Zones"))
	end)
	if not ok or type(zones) ~= "table" then
		return
	end
	if not folder then
		folder = new("Folder", { Name = "NG_PvpEdge" }, workspace)
	end
	built = hold
	if hold == "open" then
		for _, r in ipairs(zones.safe or {}) do
			around(r[1], r[2], r[3], r[4])
		end
	elseif hold == "wilds" then
		-- the belt lies around a square: nobody may go in there
		local x1, x2, z1, z2 = -math.huge, math.huge, -math.huge, math.huge
		for _, r in ipairs(zones.wilds or {}) do
			if r[2] < 0 then x1 = math.max(x1, r[2]) end
			if r[1] > 0 then x2 = math.min(x2, r[1]) end
			if r[4] < 0 then z1 = math.max(z1, r[4]) end
			if r[3] > 0 then z2 = math.min(z2, r[3]) end
		end
		if x1 > -math.huge and x2 < math.huge and z1 > -math.huge and z2 < math.huge then
			around(x1, x2, z1, z2)
		end
	elseif hold == "yard" and zones.yard then
		local cf, hx, hz = CFrame.new(table.unpack(zones.yard.cf)), zones.yard.x, zones.yard.z
		for _, k in ipairs({ -1, 1 }) do
			wall(cf * CFrame.new(0, 0, k * hz) * CFrame.Angles(0, if k == 1 then 0 else math.pi, 0), hx * 2)
			wall(cf * CFrame.new(k * hx, 0, 0) * CFrame.Angles(0, k * math.pi / 2, 0), hz * 2)
		end
	end
end

local function buildPane()
	pane = new("Part", { Name = "Shimmer", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Size = Vector3.new(34, 15, 0.2), Transparency = 1 }, folder)
	line = new("Part", { Name = "Line", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 72, 82), Size = Vector3.new(34, 0.12, 0.35), Transparency = 1 }, folder)
	local s = new("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 30, LightInfluence = 0 }, pane)
	glow = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 58, 70), BackgroundTransparency = 1, BorderSizePixel = 0 }, s)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.88), NumberSequenceKeypoint.new(1, 0.35) }) }, glow)
	paneWords = Text(s, "", 80, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(500, 110), TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1 }, true)
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local groundY, groundAt = 0, 0

local function drawPane(root: BasePart?, left: number)
	local best: Wall?, bestAt, away = nil, nil :: any, SEE
	if root and left > 0 then
		for _, w in ipairs(walls) do
			local l = w.face:PointToObjectSpace(root.Position)
			if l.Z < 2 then
				local along = math.clamp(l.X, -w.half, w.half)
				local d = Vector2.new(l.X - along, l.Z).Magnitude
				if d < away then
					best, away, bestAt = w, d, along
				end
			end
		end
	end
	if not best or not root then
		if glow and glow.BackgroundTransparency < 1 then
			glow.BackgroundTransparency = 1;
			(line :: Part).Transparency = 1;
			(paneWords :: TextLabel).TextTransparency = 1
			local stroke = (paneWords :: TextLabel):FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = 1
			end
		end
		return
	end
	if not pane then
		buildPane()
	end
	if os.clock() - groundAt > 0.15 then
		groundAt = os.clock()
		rayParams.FilterDescendantsInstances = { player.Character :: Instance }
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -40, 0), rayParams)
		groundY = if hit then hit.Position.Y else root.Position.Y - 3
	end
	local middle = math.clamp(bestAt, 17 - best.half, best.half - 17)
	local at = best.face * CFrame.new(middle, 0, 0)
	local near = 1 - math.clamp((away - 2) / (SEE - 2), 0, 1)
	local pulse = 0.06 * math.sin(os.clock() * 5);
	(pane :: Part).CFrame = CFrame.new(at.X, groundY + 7.5, at.Z) * at.Rotation;
	(glow :: Frame).BackgroundTransparency = 1 - near * (0.72 + pulse);
	(line :: Part).CFrame = CFrame.new(at.X, groundY + 0.1, at.Z) * at.Rotation;
	(line :: Part).Transparency = 1 - near * 0.8
	local t = paneWords :: TextLabel
	t.Text = "Wait " .. math.ceil(left)
	t.TextTransparency = 1 - near
	local stroke = t:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Transparency = 1 - near
	end
end

-- A wall is only solid while the body is not inside it, so it can never throw anybody.
local function firmUp(root: BasePart?)
	for _, w in ipairs(walls) do
		if not w.part.CanCollide then
			local l = root and w.part.CFrame:PointToObjectSpace(root.Position)
			w.part.CanCollide = l ~= nil and (math.abs(l.X) > w.part.Size.X / 2 + 1.2 or math.abs(l.Z) > THICK / 2 + 1.1)
		end
	end
end

function M.Start()
	build()
	local acc = 0
	RunService.PreSimulation:Connect(function(dt: number)
		local left = secondsLeft()
		local hold = if left > 0 then player:GetAttribute("CombatHold") else nil
		if type(hold) == "string" then
			if built ~= hold then
				buildWalls(hold)
			end
		elseif built ~= "" then
			clear()
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if #walls > 0 then
			firmUp(root)
		end
		if #walls > 0 or pane then
			drawPane(root, left)
		end
		acc += dt
		if acc >= 0.1 then
			acc = 0
			refresh(left)
		end
	end)
end

-- For tests.
function M.Debug(): { [string]: any }
	local solid = 0
	for _, w in ipairs(walls) do
		solid += if w.part.CanCollide then 1 else 0
	end
	return { shown = shown, counting = counting, seconds = number.Text, hold = built, walls = #walls, solid = solid, sign = sign }
end

return M
