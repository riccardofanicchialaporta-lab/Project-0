--!nonstrict
-- The inside of the Season tab (PetMenu is the window around it), made new on 2026-12-26 (user: "redo the whole season pass").
-- Left: the pass and what is in it. Right: your level on top, under it the road of 30 levels with a free row and a pass row.
-- What is ready hops and says TAKE.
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
local KIND = { coins = rgb(255, 176, 40), seeds = rgb(96, 214, 70), boost = rgb(60, 176, 255), look = rgb(255, 92, 176) }
local keep: number? = nil -- where the row was scrolled to
local shownLook = 1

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
	local small = E.small
	local b, inside = Card(parent, KIND[e.kind] or FREE, { Name = track .. level, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h) })
	new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(w * 1.5, w * 1.5), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageTransparency = 0.66 }, inside)
	new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(w * 1.1, w * 1.1), BackgroundTransparency = 1, Image = UiKit.GLOW, ImageTransparency = 0.35 }, inside)
	local line = if small then 22 else 44
	local wake = ShopPage.Picture(E, b, list, inside, e, { Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 1, -line + 2), ZIndex = 2 })
	if ready then
		local go = new("Frame", { Name = "Go", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if small then -3 else -6), Size = UDim2.new(1, if small then -10 else -20, 0, line), ZIndex = 6 }, inside)
		UiKit.Plate(go, UiKit.GREEN, if small then 8 else 14, if small then 2 else 4)
		Text(go, "TAKE!", if small then 16 else 28, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 7 }, true)
		UiKit.Choose(b, true)
	else
		Text(inside, if e.kind == "boost" then Moments.Time(r.boost) else e.words, if small then 14 else 23, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, if small then -1 else -5), Size = UDim2.new(1, -8, 0, if small then 20 else 34), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 }, true)
	end
	if taken then
		local veil = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.42, ZIndex = 5 }, inside)
		UiKit.Art.Make(veil, UiKit.Art.Icon("tick"), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(0.62, 0.62), ZIndex = 6 })
	elseif not mine then -- only a small lock: the gift stays bright, so you see what you would get
		UiKit.Art.Make(inside, UiKit.Art.Icon("lock"), { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 3), Size = UDim2.fromOffset(if small then 28 else 52, if small then 28 else 52), ZIndex = 6 })
	elseif not reached then
		new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.72, ZIndex = 3 }, inside)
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
	local n = M.Ready(s)

	-- left: the pass, with everything special in it, one after the other
	local pw = if small then 200 else 330
	local PASSCOLOR = if s.pass then UiKit.GOLD else rgb(150, 84, 246)
	local pass, pin = Card(page, PASSCOLOR, { Name = "Pass", Position = UDim2.fromOffset(0, if small then -14 else -8), Size = UDim2.fromOffset(pw, H + (if small then 14 else 8)), Selectable = false, Active = false })
	local ph = H + (if small then 14 else 8)
	local rays = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(ph * 1.3, ph * 1.3), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageTransparency = 0.55 }, pin)
	new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(pw * 1.3, pw * 1.3), BackgroundTransparency = 1, Image = UiKit.GLOW, ImageTransparency = 0.2 }, pin)
	UiKit.Sparkles(pin, { { 0.14, 0.2, if small then 26 else 40 }, { 0.86, 0.24, if small then 24 else 44 }, { 0.84, 0.6, if small then 22 else 36 } })
	Text(pin, "SEASON", if small then 25 else 46, { Position = UDim2.fromOffset(0, if small then 4 else 12), Size = UDim2.new(1, 0, 0, if small then 28 else 50), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 }, true)
	Text(pin, "PASS", if small then 36 else 74, { Position = UDim2.fromOffset(0, if small then 27 else 56), Size = UDim2.new(1, 0, 0, if small then 38 else 76), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = rgb(255, 232, 92), ZIndex = 4 }, true)
	local special, gifts = {}, 0
	for level = R.levels, 1, -1 do
		local r = Facts.RewardOf(s.id, "pass", level)
		if r then
			gifts += 1
			if r.look then
				table.insert(special, r.look)
			end
		end
	end
	local top0, low0 = if small then 66 else 140, if small then 120 else 210
	local name = Text(pin, "", if small then 18 else 30, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -low0 + (if small then 22 else 38)), Size = UDim2.new(1, -12, 0, if small then 22 else 38), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5 }, true)
	Text(pin, string.format("and %d more gifts", gifts - 1), if small then 15 else 23, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -low0 + (if small then 40 else 70)), Size = UDim2.new(1, -12, 0, if small then 18 else 30), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = rgb(255, 244, 170), ZIndex = 5 })
	local box: Frame? = nil
	local function look()
		if box then
			box:Destroy()
		end
		local id = special[(shownLook - 1) % math.max(1, #special) + 1]
		if not id then
			return
		end
		box = new("Frame", { Position = UDim2.fromOffset(0, top0), Size = UDim2.new(1, 0, 1, -top0 - low0 + (if small then 4 else 8)), BackgroundTransparency = 1, ZIndex = 3 }, pin)
		ShopPage.Picture(E, box, nil, box, { kind = "look", id = id }, { Size = UDim2.fromScale(1, 1), ZIndex = 3 })(true)
		local s2 = new("UIScale", { Scale = 0.6 }, box)
		UiKit.Tween(s2, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		name.Text = Facts.Items[id].name
	end
	look()
	local turn = os.clock() + 3
	E.live.pass = function(_, t)
		rays.Rotation = t * 12 % 360
		if os.clock() > turn then
			turn = os.clock() + 3
			shownLook += 1
			look()
		end
	end
	local props = { Name = "BuyPass", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if small then -8 else -22), Size = UDim2.fromOffset(pw - (if small then 26 else 50), if small then 60 else 90), ZIndex = 6 }
	if s.pass then
		Button(pin, "Yours", UiKit.GREEN, props, nil, "tick")
	elseif s.selling then
		UiKit.Price(pin, Config.Shop.products.SeasonPass.robux, props, not E.available("SeasonPass"), function()
			StoreRemote:FireServer("buy", "SeasonPass")
		end)
	else
		Text(pin, "Back with the next season", if small then 15 else 24, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -20), Size = UDim2.new(1, -16, 0, 60), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5 }, true)
	end
	pass:SetAttribute("Owned", s.pass == true)

	-- right, on top: your season level, the way to the next one, the time left
	local rx = pw + (if small then 10 else 18)
	local rw = room - rx
	local th = if small then 64 else 124
	local ty = if small then -14 else -8
	local strip = new("Frame", { Name = "Level", Position = UDim2.fromOffset(rx, ty), Size = UDim2.fromOffset(rw, th) }, page)
	UiKit.Plate(strip, rgb(255, 92, 176), if small then 16 else 26, if small then 3 else 5)
	local takeW = if n > 0 then (if small then 150 else 236) else 0
	local star = UiKit.Art.Make(strip, UiKit.Art.Icon("star"), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(th * 0.56, th * 0.48), Size = UDim2.fromOffset(th * 1.16, th * 1.16), ZIndex = 3 })
	local number = Text(star, "", if small then 24 else 50, { Position = UDim2.fromScale(0, 0.04), Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 }, true)
	local sx = th * 1.16 + (if small then 4 else 10)
	Text(strip, s.name, if small then 22 else 42, { Position = UDim2.fromOffset(sx, if small then 2 else 8), Size = UDim2.new(1, -sx - takeW - (if small then 110 else 200), 0, if small then 25 else 48), ZIndex = 3 }, true)
	local days = math.max(1, math.ceil((s.ends - workspace:GetServerTimeNow()) / 86400))
	local clock = UiKit.Sticker(strip, string.format("%d day%s left", days, if days == 1 then "" else "s"), UiKit.GREY, { Name = "Days", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -takeW - (if small then 8 else 18), 0, if small then 4 else 14), Size = UDim2.fromOffset(0, if small then 22 else 38), ZIndex = 3 })
	local dl = clock:FindFirstChildOfClass("TextLabel") :: TextLabel
	dl.TextSize = if small then 14 else 22
	local fill = UiKit.Bar(strip, UiKit.GOLD, { Position = UDim2.fromOffset(sx, if small then 29 else 64), Size = UDim2.new(1, -sx - takeW - (if small then 8 else 18), 0, if small then 24 else 46), ZIndex = 3 })
	local bar = (fill.Parent :: any).Parent
	local words = Text(bar, "", if small then 14 else 24, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 }, true)
	local function show()
		local now = E.state().season
		if type(now) ~= "table" or not now.points then
			return
		end
		number.Text = tostring(now.level)
		local into = if now.level >= R.levels then R.perLevel else now.points % R.perLevel
		UiKit.Tween(fill, 0.4, { Size = UDim2.fromScale(math.max(0.05, into / R.perLevel), 1) })
		local l = E.state().looks
		local boost = type(l) == "table" and tonumber(l.boost) or 0
		words.Text = if boost > 0
			then string.format(if small then "Crops +%d%%: %d min" else "Crops you plant grow %d%% faster: %d min left", R.growBoost * 100, math.ceil(boost / 60))
			elseif now.level >= R.levels then "Every level reached!"
			else string.format(if small then "%d / %d" else "%d / %d   Pull, sell, hatch and fight!", into, R.perLevel)
	end
	show()
	E.refresh.season = show
	if n > 0 then
		Button(strip, if n == 1 then "Take it" else string.format("Take all %d", n), UiKit.GREEN, { Name = "TakeAll", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, if small then -6 else -14, 0.5, 0), Size = UDim2.fromOffset(takeW - (if small then 6 else 14), if small then 60 else 92), ZIndex = 5 }, function()
			StoreRemote:FireServer("claimAll")
		end)
	end

	-- the road: numbers, the free row, the pass row
	local y0 = ty + th + (if small then 10 else 18)
	local HT = H - y0
	local road = new("Frame", { Name = "Road", Position = UDim2.fromOffset(rx, y0), Size = UDim2.fromOffset(rw, HT), BackgroundColor3 = rgb(38, 12, 84), BackgroundTransparency = 0.25 }, page)
	UiKit.Round(road, if small then 16 else 26)
	new("UIStroke", { Color = INK, Thickness = if small then 3 else 5 }, road)
	local label, node, gap = if small then 34 else 62, if small then 22 else 42, if small then 5 else 10
	local air = if small then 5 else 12
	local rh = math.floor((HT - air - node - gap * 2 - (if small then 14 else 24)) / 2)
	local cw = math.min(rh + (if small then 6 else 0), if small then 112 else 204)
	local y1 = air + node + gap
	local y2 = y1 + rh + gap
	for i, l in ipairs({ { "FREE", FREE, y1 }, { "PASS", PASSCOLOR, y2 } }) do -- the names of the rows stand upright at the left
		local f = new("Frame", { Name = l[1], Position = UDim2.fromOffset(if small then 5 else 10, l[3]), Size = UDim2.fromOffset(label, rh - (if small then 4 else 8)), ZIndex = 4 }, road)
		UiKit.Plate(f, l[2] :: Color3, if small then 9 else 16, if small then 2 else 4)
		Text(f, l[1] :: string, if small then 19 else 36, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(rh, label), Rotation = -90, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5 }, true)
		f.LayoutOrder = i
	end
	local lx = label + (if small then 12 else 22)
	local step = cw + gap
	local list = E.scroller(road, { Name = "Row", Position = UDim2.fromOffset(lx, 0), Size = UDim2.new(1, -lx - 6, 1, -3), ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.fromOffset(R.levels * step + gap * 2, 0), ScrollBarThickness = if small then 6 else 10 })
	local line = new("Frame", { Position = UDim2.fromOffset(gap + cw / 2, air + node / 2 - 5), Size = UDim2.fromOffset((R.levels - 1) * step, 10), BackgroundColor3 = INK, BorderSizePixel = 0 }, list)
	new("Frame", { Size = UDim2.new(0, math.max(0, s.level - 1) * step, 1, 0), BackgroundColor3 = UiKit.GOLD, BorderSizePixel = 0 }, line)
	for level = 1, R.levels do
		local x = gap + (level - 1) * step
		gift(E, list, list, s, "free", level, x, y1, cw, rh)
		gift(E, list, list, s, "pass", level, x, y2, cw, rh)
		local dot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(x + cw / 2, air), Size = UDim2.fromOffset(node * 1.7, node), ZIndex = 2 }, list)
		UiKit.Plate(dot, if level <= s.level then READY else UiKit.GREY, node // 2, if small then 2 else 4)
		Text(dot, tostring(level), if small then 16 else 28, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 }, true)
	end
	list.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			list.CanvasPosition += Vector2.new(-input.Position.Z * 130 * E.scale(), 0)
		end
	end)
	local at = keep or math.max(0, (s.level - 2) * step * E.scale())
	task.defer(function()
		if list.Parent then
			list.CanvasPosition = Vector2.new(at, 0)
			list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
				keep = list.CanvasPosition.X
			end)
		end
	end)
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
