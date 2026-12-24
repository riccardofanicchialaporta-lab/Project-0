--!nonstrict
-- Finish plan part 7: the inside of the Season tab (PetMenu is the window around it). A row of 30 levels:
-- the free gifts above, the gifts of the pass below. What is ready shines and hops a little.
-- Display only: the server checks and gives every reward (Economy/Season).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Here = script.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local Facts = require(Shared:WaitForChild("Cosmetics")) :: any
local StoreRemote = Shared:WaitForChild("Remotes"):WaitForChild("Store") :: RemoteEvent
local UiKit = require(Here:WaitForChild("UiKit"))
local Sounds = require(Here:WaitForChild("Sounds"))
local Moments = require(Here:WaitForChild("ShopMoments"))
local ShopPage = require(Here:WaitForChild("ShopPage"))

local M = {}
local new, Text, Button, Card = UiKit.New, UiKit.Text, UiKit.Button, UiKit.Card
local rgb, WHITE, INK = Color3.fromRGB, UiKit.WHITE, UiKit.INK
local R = Config.SeasonRules
local FREE, PASS, READY = rgb(58, 150, 240), rgb(150, 92, 250), rgb(255, 206, 60)
local keep: number? = nil -- where the row was scrolled to

local function claimed(s: any, track: string, level: number): boolean
	return (if track == "free" then s.free else s.paid)[tostring(level)] == true
end
-- how many gifts are ready to take
function M.Ready(s: any): number
	local n = 0
	if type(s) == "table" and (s.id or 0) ~= 0 then
		for level = 1, s.level do
			for _, track in ipairs({ "free", "pass" }) do
				if Facts.RewardOf(s.id, track, level) and not claimed(s, track, level) and (track == "free" or s.pass) then
					n += 1
				end
			end
		end
	end
	return n
end

local function gift(E: any, list: ScrollingFrame, parent: Instance, s: any, track: string, level: number, x: number, y: number, w: number, h: number)
	local r = Facts.RewardOf(s.id, track, level)
	if not r then
		return
	end
	local e = Moments.Entries(r)[1]
	local mine = track == "free" or s.pass
	local taken = claimed(s, track, level)
	local reached = level <= s.level
	local ready = reached and mine and not taken
	local color = if ready then READY elseif track == "free" then FREE else PASS
	local b, inside = Card(parent, color, { Name = track .. level, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h) })
	inside.BackgroundColor3 = color:Lerp(INK, if ready then 0.35 else 0.6)
	local wake = ShopPage.Picture(E, b, list, inside, e, { Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 1, if E.small then -20 else -32), ZIndex = 2 })
	Text(inside, if e.kind == "boost" then Moments.Time(r.boost) else e.words, if E.small then 13 else 19, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -2), Size = UDim2.new(1, -6, 0, if E.small then 18 else 28), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 }, true)
	if taken then
		local veil = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.45, ZIndex = 5 }, inside)
		Text(veil, "✓", if E.small then 40 else 70, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = rgb(140, 255, 120), ZIndex = 6 }, true)
	elseif not reached or not mine then
		new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.68, ZIndex = 3 }, inside)
	end
	UiKit.Lively(b, 1.06, function(on)
		b.ZIndex = if on then 4 else 1
		wake(on)
	end)
	if ready then
		local body = b:FindFirstChild("Body") :: GuiObject
		E.live[b] = function(_, t)
			if not b.Parent then
				E.live[b] = nil
				return
			end
			body.Position = UDim2.new(0.5, 0, 0.5, -math.abs(math.sin(t * 2.4 + level * 0.5)) * 5)
		end
	end
	b.Activated:Connect(function()
		if ready then
			Sounds.Play("pop", 1.1)
			StoreRemote:FireServer("claim", track, level)
		elseif e.kind == "look" then
			Sounds.Play("click")
			ShopPage.Open(nil, e.id)
			E.go("Shop", true)
		elseif not mine and reached then
			Moments.Toast("This gift is part of the Season Pass.", PASS)
		elseif not reached then
			Moments.Toast(string.format("Reach season level %d first.", level), FREE)
		end
	end)
end

function M.Render(E: any)
	local s = E.state().season
	local page, foot = E.page, E.foot
	local H, room = page.Size.Y.Offset, page.Size.X.Offset
	if type(s) ~= "table" or (s.id or 0) == 0 then
		Text(page, "The next season starts soon!", 40, { Position = UDim2.fromScale(0, 0.35), TextXAlignment = Enum.TextXAlignment.Center }, true)
		return
	end
	local small = E.small
	-- the level and the way to the next one
	local head = if small then 54 else 96
	local badge = new("Frame", { Size = UDim2.fromOffset(head - 6, head - 6), BackgroundColor3 = READY }, page)
	UiKit.Round(badge, 14)
	new("UIStroke", { Color = INK, Thickness = 5 }, badge)
	local number = Text(badge, "", if small then 28 else 50, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center }, true)
	Text(page, s.name, if small then 24 else 38, { Position = UDim2.fromOffset(head + 12, -4), Size = UDim2.new(0.5, 0, 0, if small then 28 else 46) }, true)
	local days = math.max(1, math.ceil((s.ends - workspace:GetServerTimeNow()) / 86400))
	Text(page, string.format("%d day%s left", days, if days == 1 then "" else "s"), if small then 17 else 23, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.new(0.4, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Right })
	local bar = new("Frame", { Position = UDim2.fromOffset(head + 10, if small then 27 else 48), Size = UDim2.new(1, -head - 14, 0, if small then 22 else 36), BackgroundColor3 = INK }, page)
	UiKit.Round(bar, 11)
	local hold = new("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1 }, bar)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = READY }, hold)
	UiKit.Round(fill, 8)
	local words = Text(bar, "", if small then 14 else 20, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
	local function show()
		local now = E.state().season
		if type(now) ~= "table" or not now.points then
			return
		end
		number.Text = tostring(now.level)
		local into = if now.level >= R.levels then R.perLevel else now.points % R.perLevel
		UiKit.Tween(fill, 0.4, { Size = UDim2.fromScale(math.max(0.02, into / R.perLevel), 1) })
		words.Text = if now.level >= R.levels then "Every level reached!" else string.format("%d / %d   Pull, sell, hatch, fight and do your daily tasks", into, R.perLevel)
	end
	show()
	E.refresh.season = show

	-- the row
	local node, bottom = if small then 26 else 40, 16
	local gap = if small then 4 else 8
	local top = head + (if small then 2 else 6)
	local air = if small then 2 else 7 -- room for a gift that hops
	local rh = math.min(if small then 104 else 250, math.floor((H - top - air - node - bottom - gap * 2) / 2))
	local cw = if small then 112 else 194
	local list = E.scroller(page, { Name = "Row", Position = UDim2.fromOffset(-12, top), Size = UDim2.new(1, 28, 0, air + rh * 2 + node + gap * 2 + bottom), ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.fromOffset(R.levels * (cw + gap) + 24, 0), ScrollBarThickness = 10 })
	local step = cw + gap
	local mid = air + rh + gap
	local line = new("Frame", { Position = UDim2.fromOffset(12, mid + node / 2 - 5), Size = UDim2.fromOffset(R.levels * step - gap, 10), BackgroundColor3 = INK, BorderSizePixel = 0 }, list)
	new("Frame", { Size = UDim2.new(0, (s.level - 0.5) * step, 1, 0), BackgroundColor3 = READY, BorderSizePixel = 0 }, line)
	for level = 1, R.levels do
		local x = 12 + (level - 1) * step
		gift(E, list, list, s, "free", level, x, air, cw, rh)
		gift(E, list, list, s, "pass", level, x, mid + node + gap, cw, rh)
		local dot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(x + cw / 2, mid), Size = UDim2.fromOffset(node + 8, node), BackgroundColor3 = if level <= s.level then READY else rgb(92, 88, 120), ZIndex = 2 }, list)
		UiKit.Round(dot, 9)
		new("UIStroke", { Color = INK, Thickness = 4 }, dot)
		Text(dot, tostring(level), if small then 16 else 24, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 }, true)
	end
	list.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			list.CanvasPosition += Vector2.new(-input.Position.Z * 130 * E.scale(), 0)
		end
	end)
	local at = keep or math.max(0, (s.level - 3) * step * E.scale())
	task.defer(function()
		if list.Parent then
			list.CanvasPosition = Vector2.new(at, 0)
			list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
				keep = list.CanvasPosition.X
			end)
		end
	end)

	-- the bottom line: what the pass is, take all, the pass
	local n = M.Ready(s)
	local bh = 64
	if n > 0 then
		Button(foot, if n == 1 then "Take it" else string.format("Take all %d", n), UiKit.GREEN, { Name = "TakeAll", Position = UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(250, bh) }, function()
			StoreRemote:FireServer("claimAll")
		end)
	end
	local boost = Text(foot, "", 21, { Position = UDim2.fromOffset(if n > 0 then 270 else 6, 6), Size = UDim2.new(0.4, 0, 0, 56), TextWrapped = true })
	E.refresh.boost = function()
		local l = E.state().looks
		local left = type(l) == "table" and tonumber(l.boost) or 0
		boost.Text = if left > 0 then string.format("Crops you plant now grow %d%% faster: %d min left", R.growBoost * 100, math.ceil(left / 60)) else "Top row: free. Bottom row: the pass."
	end
	E.refresh.boost()
	if s.pass then
		Text(foot, "Season Pass: open", 28, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 14), Size = UDim2.fromOffset(360, 36), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = READY }, true)
	elseif s.selling then
		local sells = E.available("SeasonPass")
		Text(foot, if sells then "Season Pass" else "Season Pass\nnot on sale yet", if sells then 28 else 21, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -240, 0, 2), Size = UDim2.fromOffset(260, 60), TextXAlignment = Enum.TextXAlignment.Right }, true)
		Button(foot, tostring(Config.Shop.products.SeasonPass.robux), if sells then UiKit.GREEN else UiKit.GREY, { Name = "BuyPass", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 2), Size = UDim2.fromOffset(220, bh) }, function()
			StoreRemote:FireServer("buy", "SeasonPass")
		end, "robux")
	end
end

function M.Signature(state: any): string
	local s = if type(state.season) == "table" then state.season else {}
	local parts = {}
	for k in pairs(s.free or {}) do
		table.insert(parts, "f" .. k)
	end
	for k in pairs(s.paid or {}) do
		table.insert(parts, "p" .. k)
	end
	table.sort(parts)
	return table.concat({ tostring(s.id), tostring(s.level), tostring(s.pass), tostring(s.selling), table.concat(parts) }, "|")
end

function M.Reset()
	keep = nil
end

return M
