--!nonstrict
-- Finish plan part 7: the inside of the Shop tab (PetMenu is the window around it).
--   Packs     the Sell Anywhere pass, the season pass and the four bundles, always with everything that is inside
--   Looks     every look; a card shows the real thing moving
--   Pets      the fighters and Harvesters of PetMenu, and the fifth pet slot
--   My looks  what you own: put it on or take it off
-- Display only. Prices are shown before anything is asked; the server checks every press.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Here = script.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local Facts = require(Shared:WaitForChild("Cosmetics")) :: any
local StoreRemote = Shared:WaitForChild("Remotes"):WaitForChild("Store") :: RemoteEvent
local UiKit = require(Here:WaitForChild("UiKit"))
local Sounds = require(Here:WaitForChild("Sounds"))
local Icons = require(Here:WaitForChild("Icons"))
local Moments = require(Here:WaitForChild("ShopMoments"))
local CosmeticsWorld = require(Here:WaitForChild("CosmeticsWorld"))

local M = {}
local new, Text, Button, Card = UiKit.New, UiKit.Text, UiKit.Button, UiKit.Card
local rgb, WHITE, INK = Color3.fromRGB, UiKit.WHITE, UiKit.INK

local E: any = nil -- what PetMenu lends: see M.Render
local section = "Packs"
local open: string? = nil -- the look shown big
local scrolls: { [string]: number } = {}
local SECTIONS = {
	{ id = "Packs", color = rgb(255, 140, 30) },
	{ id = "Looks", color = rgb(240, 70, 160) },
	{ id = "Pets", color = rgb(150, 84, 246) },
	{ id = "Mine", color = rgb(84, 214, 70) },
}
-- the section buttons stand at the top of the page (user, 2026-12-26); everything else starts under them
local function top(): number
	return if E.small then 64 else 86
end
local function view(): number
	return E.page.Size.Y.Offset - top()
end
local keepPack = {}
local SLOT_COLOR = {
	trail = rgb(255, 146, 60), aura = rgb(150, 110, 255), title = rgb(255, 190, 50), hatch = rgb(255, 96, 140), pet = rgb(70, 170, 255),
	fence = rgb(84, 190, 96), gate = rgb(84, 190, 96), yard = rgb(84, 190, 96), guard = rgb(84, 190, 96),
}
local QUIET = UiKit.GREY
local SECTION_ICON = { Packs = "bag", Pets = "paw", Looks = "crown", Mine = "star" }

local function looks(): any
	local s = E.state().looks
	return if type(s) == "table" then s else { owned = {}, worn = {} }
end
local function owns(id: string): boolean
	return looks().owned[id] == true
end
local function worn(id: string): boolean
	return looks().worn[Facts.Items[id].slot] == id
end
-- the cheapest paid pick that fits this look
local function pickFor(item: any): (string?, number)
	local best, price = nil, math.huge
	for key, n in pairs(E.store().credits or {}) do
		local p = Config.Shop.products[key]
		if p and p.kind == "look" and n > 0 and item.price and p.robux >= item.price and p.robux < price then
			best, price = key, p.robux
		end
	end
	return best, price
end
local function progress(item: any): (number, number)
	local s = E.state()
	local have, e = 0, item.earn
	if e.stat == "level" then
		have = E.level()
	elseif e.stat == "crops" or e.stat == "pets" then
		local guide = type(s.social) == "table" and s.social.guide or {}
		for _ in pairs(guide[e.stat] or {}) do
			have += 1
		end
	elseif e.stat == "arena" then
		have = tonumber(looks().arena) or 0
	end
	return math.min(have, e.at), e.at
end

-- what the button of a look says and does
local sure: { [string]: number } = {}
local function action(id: string): any
	local item = Facts.Items[id]
	if owns(id) then
		local on = worn(id)
		return { text = if on then "Take off" else "Put on", color = if on then QUIET else UiKit.GREEN, fn = function()
			Sounds.Play("pop", 1.1)
			StoreRemote:FireServer("wear", item.slot, if on then "" else id)
		end }
	elseif item.price then
		local pick, worth = pickFor(item)
		if pick then
			return { text = if (sure[id] or 0) > os.clock() then "Sure?" else "Use pick", color = UiKit.GOLD, fn = function()
				if worth > item.price and (sure[id] or 0) < os.clock() then -- a dearer pick: ask once more
					sure[id] = os.clock() + 5
					E.render(true)
					return
				end
				StoreRemote:FireServer("usePick", pick, id)
			end }
		end
		local key = Facts.ProductOf(item)
		return { text = tostring(item.price), icon = "robux", color = if E.available(key) then UiKit.GREEN else UiKit.GREY, soon = not E.available(key), fn = function()
			StoreRemote:FireServer("buy", key, id)
		end }
	elseif item.earn then
		local have, need = progress(item)
		return { text = string.format("%d / %d", have, need), color = QUIET, fn = function()
			open = id
			E.render(true)
		end }
	elseif item.from == "season" or item.from == "pass" then
		return { text = "Season", color = rgb(255, 150, 40), fn = function()
			E.go("Season")
		end }
	end
	return { text = "In a pack", color = rgb(255, 150, 40), fn = function()
		section, open = "Packs", nil
		E.render(true)
	end }
end

-- a moving picture that only exists while it can be seen; calm ones move 20 times a second
local function picture(cell: GuiObject, list: ScrollingFrame?, parent: Instance, entry: any, props: any): (boolean) -> ()
	local step: ((number) -> ())? = nil
	local key = {}
	local frame: Instance? = nil
	cell.Destroying:Connect(function() -- a card that slides away stops moving
		E.live[key] = nil
	end)
	local over = false
	local waited = math.random() * 0.05
	local function show()
		if frame then
			return
		end
		step, frame = Moments.Draw(parent, entry, props)
		if step then
			E.live[key] = function(dt, t)
				waited += dt
				if over or waited > (if E.low() then 0.12 else 0.045) then
					waited = 0;
					(step :: any)(t)
				end
			end
		end
	end
	local function hide()
		E.live[key] = nil
		if frame then
			frame:Destroy()
			frame, step = nil, nil
		end
	end
	if list then
		local wanted = false
		E.whenSeen(cell, list, function()
			wanted = true
			E.later(function()
				if wanted and cell.Parent then
					show()
				end
			end)
		end, function()
			wanted = false
			hide()
		end)
	else
		show()
	end
	return function(on: boolean)
		over = on
	end
end
function M.Picture(env: any, ...: any): (boolean) -> ()
	E = env
	return picture(...)
end

local function scroller(name: string): (ScrollingFrame, number)
	local room = E.page.Size.X.Offset
	local list = E.scroller(E.page, { Name = "ShopList", Position = UDim2.fromOffset(-14, top() - 8), Size = UDim2.new(1, 32, 1, 16 - top()), AutomaticCanvasSize = Enum.AutomaticSize.Y })
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 26), PaddingBottom = UDim.new(0, 12) }, list)
	new("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local at = scrolls[name] or 0
	task.defer(function()
		if list.Parent then
			list.CanvasPosition = Vector2.new(0, at)
			list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
				scrolls[name] = list.CanvasPosition.Y
			end)
		end
	end)
	return list, room - 14
end

-- paid picks that wait
local function picksLine(list: Instance)
	local words = {}
	for key, n in pairs(E.store().credits or {}) do
		local def = Config.Shop.products[key]
		if def and n > 0 and def.kind ~= "season" then
			table.insert(words, string.format("%d x %s", n, if def.kind == "look" then "any look up to " .. def.robux else def.name))
		end
	end
	if #words > 0 then
		Text(list, "You can still pick: " .. table.concat(words, ", "), 23, { LayoutOrder = 0, TextColor3 = rgb(255, 232, 110), Name = "Picks", TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, true)
	end
end

------------------------------------------------------------------------------------------
-- Packs
------------------------------------------------------------------------------------------
-- One pack fills the whole view: three moving pictures, what it is, the price. room at both sides for the arrows
local function packCard(f: Frame, w: number, h: number, spec: any)
	local small = E.small
	local b, inside = Card(f, spec.color, { Name = spec.name, Size = UDim2.fromOffset(w, h), Selectable = spec.tap ~= nil })
	local side = if small then 74 else 104
	local rays = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(w * 1.2, w * 1.2), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageTransparency = 0.66 }, inside)
	UiKit.Sparkles(inside, { { 0.07, 0.12, 44 }, { 0.93, 0.16, 48 }, { 0.5, 0.1, 34 } })
	local wide = math.floor((w - side * 2) * 0.33) -- (on a phone: the words stand left, the pictures beside them)
	local title = Text(inside, spec.title, if small then 28 else 66, { Position = UDim2.fromOffset(side, if small then 10 else 14), Size = if small then UDim2.fromOffset(wide, 36) else UDim2.new(1, -side * 2, 0, 76), TextXAlignment = if small then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center, TextScaled = small, ZIndex = 4 }, true)
	if small then
		new("UITextSizeConstraint", { MaxTextSize = 30 }, title)
	end
	Text(inside, spec.says, if small then 16 else 27, { Position = UDim2.fromOffset(side, if small then 46 else 90), Size = if small then UDim2.fromOffset(wide, 40) else UDim2.new(1, -side * 2, 0, 34), TextWrapped = small, TextYAlignment = if small then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center, TextXAlignment = if small then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center, ZIndex = 4 })
	local y, foot = if small then 12 else 134, if small then 32 else 146
	local x0 = if small then side + wide + 14 else side
	local room, gap = w - x0 - side - 8, if small then 8 else 18
	local each = math.floor((room - gap * 2) / 3)
	local tall = h - 14 - y - foot
	for i, id in ipairs(spec.looks) do
		local box = new("Frame", { Position = UDim2.fromOffset(x0 + (i - 1) * (each + gap), y), Size = UDim2.fromOffset(each, tall), BackgroundColor3 = WHITE, BackgroundTransparency = 0.72, ZIndex = 2 }, inside)
		UiKit.Round(box, if small then 14 else 24)
		new("UIStroke", { Color = WHITE, Thickness = if small then 2 else 4, Transparency = 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, box)
		picture(b, nil, box, { kind = "look", id = id }, { Size = UDim2.new(1, 0, 1, if small then -20 else -36), ZIndex = 3 })(true)
		Text(box, (if owns(id) then "✓ " else "") .. Facts.Items[id].name, if small then 16 else 26, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, if small then -1 else -5), Size = UDim2.new(1, 0, 0, if small then 22 else 34), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4, TextColor3 = if owns(id) then rgb(190, 255, 160) else WHITE }, true)
	end
	local bw, bh = if small then wide else 340, if small then 60 else 86
	Text(inside, spec.note or "", if small then 14 else 23, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, side, 1, if small then -92 else -46), Size = if small then UDim2.fromOffset(wide, 48) else UDim2.new(1, -side * 2 - bw - 20, 0, bh - 8), TextWrapped = true, TextColor3 = rgb(255, 244, 170), ZIndex = 4 })
	local props = { Name = "Buy", AnchorPoint = Vector2.new(if small then 0 else 1, 1), Position = UDim2.new(if small then 0 else 1, if small then side else -side, 1, if small then -28 else -44), Size = UDim2.fromOffset(bw, bh), ZIndex = 5 }
	local act = spec.action
	if act.robux then
		UiKit.Price(inside, act.robux, props, act.soon, act.fn)
	else
		Button(inside, act.text, act.color, props, act.fn, act.icon)
	end
	local key = {}
	E.live[key] = function(_, t)
		rays.Rotation = t * 9 % 360
	end
	b.Destroying:Connect(function()
		E.live[key] = nil
	end)
	if spec.tap then
		b.Activated:Connect(function()
			if UiKit.Swiped(b) then
				return
			end
			Sounds.Play("click")
			spec.tap()
		end)
	end
end

-- the button of something you can buy once or again
local function buyButton(inside: Instance, key: string, robux: number, mine: boolean, props: any)
	props.Name, props.ZIndex = "Buy", 6
	if mine then
		Button(inside, "Yours", UiKit.GREY, props, nil, "tick")
	else
		UiKit.Price(inside, robux, props, not E.available(key), function()
			StoreRemote:FireServer("buy", key)
		end)
	end
end

local PACK_COLOR = { BundleStarter = rgb(84, 196, 92), BundleFarmer = rgb(56, 156, 240), BundleFighter = rgb(236, 70, 84), BundleSupporter = rgb(255, 184, 46) }
local FLYING = { "Emberroot", "Stormgourd", "Thornberry", "Moonpepper", "Duskgrain", "Glassmelon", "Wyrmvine", "Voidbloom" }
-- Sell Anywhere: the first thing you see, over the whole view. Crops fly round a great Coin and turn into Coins.
local function sellCard(list: ScrollingFrame, w: number, h: number)
	local small = E.small
	local pass, mine = Config.Shop.passes.SellAnywhere, E.store().sellAnywhere == true
	local _, inside = Card(list, rgb(255, 150, 30), { Name = "SellAnywhere", LayoutOrder = 1, Size = UDim2.fromOffset(w, h), Selectable = false, Active = false })
	local cx, cy = w * 0.73, h * 0.47
	local rays = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(w * 1.3, w * 1.3), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageTransparency = 0.5 }, inside)
	new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(h * 1.5, h * 1.5), BackgroundTransparency = 1, Image = UiKit.GLOW, ImageTransparency = 0.1 }, inside)
	UiKit.Sparkles(inside, { { 0.56, 0.16, 46 }, { 0.92, 0.2, 54 }, { 0.6, 0.82, 40 }, { 0.9, 0.8, 46 }, { 0.44, 0.1, 34 } })
	local coin = UiKit.Coin(inside, h * 0.52)
	coin.AnchorPoint, coin.Position, coin.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromOffset(cx, cy), 5
	local beat = new("UIScale", {}, coin)
	local fly = {}
	for i, id in ipairs(FLYING) do
		local size = h * 0.25
		fly[i] = UiKit.Art.Make(inside, UiKit.Art.Crop(id), { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), ZIndex = 4 })
	end
	local x, tw = if small then 22 else 50, w * 0.5
	local words = string.split(string.upper(pass.name), " ")
	Text(inside, words[1], if small then 54 else 128, { Position = UDim2.fromOffset(x, h * (if small then 0.03 else 0.05)), Size = UDim2.fromOffset(tw, if small then 56 else 128), ZIndex = 7 }, true)
	Text(inside, words[2] or "", if small then 44 else 96, { Position = UDim2.fromOffset(x, h * 0.05 + (if small then 50 else 112)), Size = UDim2.fromOffset(tw, if small then 46 else 100), TextColor3 = rgb(255, 240, 110), ZIndex = 7 }, true)
	Text(inside, if small then "Sell your bag wherever you stand. Forever." else "Your bag turns into Coins wherever you stand. No more walking back. Forever.", if small then 17 else 30, { Position = UDim2.fromOffset(x + 2, h * (if small then 0.49 else 0.49)), Size = UDim2.fromOffset(tw * 0.86, h * 0.22), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 7 })
	buyButton(inside, "SellAnywhere", pass.robux, mine, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, x, 1, if small then -10 else -34), Size = UDim2.fromOffset(if small then 210 else 380, if small then 60 else 100) })
	E.live.sell = function(_, t)
		rays.Rotation = t * 10 % 360
		beat.Scale = 1 + math.sin(t * 3) * 0.04
		coin.Rotation = math.sin(t * 1.4) * 8
		for i, c in ipairs(fly) do
			local a = t * 0.9 + i / #fly * math.pi * 2
			local deep = math.sin(a)
			c.Position = UDim2.fromOffset(cx + math.cos(a) * w * 0.215, cy + deep * h * 0.24 + math.sin(t * 2 + i) * 6)
			c.ZIndex = if deep > 0 then 6 else 4
			c.Rotation = math.sin(t * 2 + i) * 14
			local s = h * (0.2 + deep * 0.055)
			c.Size = UDim2.fromOffset(s, s)
		end
	end
end

-- The Teleport Pass and the Farm Shield: two big cards side by side. scene(stage, size) -> step(t)
local function bigCard(parent: Instance, order: number, w: number, h: number, c: any)
	local small = E.small
	local _, inside = Card(parent, c.color, { Name = c.key, LayoutOrder = order, Size = UDim2.fromOffset(w, h), Selectable = false, Active = false })
	local art = if small then math.floor(w * 0.44) else w - 8
	local ah = if small then h - 14 else math.floor(h * 0.54)
	local at = UDim2.fromOffset(art / 2, ah / 2 + (if small then 0 else 6))
	local rays = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Size = UDim2.fromOffset(h * 1.9, h * 1.9), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageTransparency = 0.62 }, inside)
	local stage = new("Frame", { Name = "Scene", AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Size = UDim2.fromOffset(math.min(art, ah), math.min(art, ah)), BackgroundTransparency = 1, ZIndex = 2 }, inside)
	local step = c.scene(stage, math.min(art, ah))
	local x, tw = if small then art + 4 else 20, if small then w - art - 18 else w - 48
	local align = if small then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	local y = if small then 8 else ah + 4
	local head = Text(inside, c.name, if small then 26 else 52, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(tw, if small then 32 else 60), TextScaled = true, TextXAlignment = align, ZIndex = 4 }, true)
	new("UITextSizeConstraint", { MaxTextSize = if small then 28 else 54 }, head)
	Text(inside, c.says, if small then 17 else 25, { Position = UDim2.fromOffset(x, y + (if small then 34 else 62)), Size = UDim2.fromOffset(tw, if small then 84 else 66), TextWrapped = true, TextXAlignment = align, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 4 })
	buyButton(inside, c.key, Config.Shop[c.where][c.key].robux, c.mine, { AnchorPoint = Vector2.new(if small then 0 else 0.5, 1), Position = UDim2.new(if small then 0 else 0.5, if small then x else 0, 1, if small then -10 else -18), Size = UDim2.fromOffset(if small then math.min(tw, 190) else 320, if small then 60 else 84) })
	E.live[c.key] = function(_, t)
		rays.Rotation = t * 10 % 360
		step(t)
	end
end
local function ring(parent: Instance, size: number, a: Color3, b: Color3, z: number): Frame
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundColor3 = WHITE, ZIndex = z }, parent)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
	new("UIGradient", { Name = "Turn", Color = ColorSequence.new(a, b) }, f)
	return f
end
-- a glowing portal that turns; a fox hops out of it
local function portal(stage: Frame, size: number): (number) -> ()
	local rim = ring(stage, size * 0.98, INK, INK, 2)
	local rings = {}
	for i, c in ipairs({ { rgb(255, 214, 80), rgb(255, 130, 30) }, { rgb(120, 250, 255), rgb(40, 100, 255) }, { rgb(70, 60, 220), rgb(180, 90, 255) }, { rgb(150, 240, 255), rgb(120, 60, 240) }, { rgb(255, 255, 255), rgb(120, 220, 255) } }) do
		rings[i] = ring(stage, size * ({ 0.94, 0.8, 0.64, 0.44, 0.22 })[i], c[1], c[2], 2)
	end
	local pet = UiKit.Picture(stage, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.8, 0.8), ZIndex = 4 })
	pet.Show("pet", "LanternFox")
	return function(t: number)
		rim.Rotation = 0
		for i, r in ipairs(rings) do
			(r:FindFirstChild("Turn") :: any).Rotation = t * (if i % 2 == 0 then -110 else 90) * (0.6 + i * 0.12) % 360
		end
		local k = t % 2.6 / 2.6
		local out = math.min(1, k * 3)
		pet.Aim(nil, 0.35 + 0.65 * (1 - (1 - out) ^ 3))
		pet.Pose(t, 1)
	end
end
-- a farm full of crops under a bubble that pulses
local function dome(stage: Frame, size: number): (number) -> ()
	local bubble = ring(stage, size * 0.96, rgb(190, 250, 255), rgb(50, 160, 255), 2)
	bubble.BackgroundTransparency = 0.45
	new("UIStroke", { Color = WHITE, Thickness = size * 0.02, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, bubble)
	for i, id in ipairs({ "Moonpepper", "Thornberry", "Stormgourd", "Emberroot" }) do
		UiKit.Art.Make(stage, UiKit.Art.Crop(id), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(({ 0.26, 0.74, 0.36, 0.66 })[i], ({ 0.62, 0.62, 0.74, 0.74 })[i]), Size = UDim2.fromScale(0.34, 0.34), ZIndex = 3 + i // 3 })
	end
	local shield = Icons.Make(stage, "shield", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.62, 0.62), ZIndex = 6 })
	local shine = ring(stage, size * 0.16, WHITE, rgb(200, 245, 255), 7)
	shine.Position, shine.BackgroundTransparency = UDim2.fromScale(0.25, 0.22), 0.3
	return function(t: number)
		local s = size * (0.96 + math.sin(t * 2.6) * 0.025)
		bubble.Size = UDim2.fromOffset(s, s)
		shield.Rotation = math.sin(t * 1.7) * 6
	end
end

local function pagePacks()
	local list, w = scroller("Packs")
	picksLine(list)
	local small = E.small
	local h = view() - (if small then 20 else 44) -- (the top of the next one shows: there is more)
	sellCard(list, w, h)
	local pair = new("Frame", { Name = "Extras", LayoutOrder = 2, BackgroundTransparency = 1, Size = UDim2.fromOffset(w, h) }, list)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }, pair)
	local each = math.floor((w - 14) / 2)
	bigCard(pair, 1, each, h, { key = "TeleportPass", where = "passes", color = rgb(150, 84, 246), name = "Teleport Pass", says = "Jump to the Plaza and the Arena in one tap. Forever.", mine = E.store().teleport == true, scene = portal })
	bigCard(pair, 2, each, h, { key = "FarmShield", where = "products", color = rgb(50, 160, 246), name = "Farm Shield", says = "Nobody gets into your farm for 30 minutes. It only runs while you play.", mine = false, scene = dome })
	-- the packs, one at a time
	local specs = {}
	local s = E.state().season
	if type(s) == "table" and (s.id or 0) ~= 0 then
		local function go()
			E.go("Season")
		end
		table.insert(specs, {
			name = "SeasonCard", title = "Season Pass", says = "17 more gifts in this season's row.", looks = { "CometTrail", "CrystalFence", "FoxStatue" }, color = rgb(166, 74, 246),
			note = "Late is fine: it also opens the levels you already reached.",
			action = { text = if s.pass then "Open" else "See it", color = UiKit.GOLD, fn = go },
			tap = go,
		})
	end
	for _, bundle in ipairs(Facts.Bundles) do
		local product = Config.Shop.products[bundle.key]
		local offer = (E.store().bundles or {})[bundle.key]
		local mine = {}
		for _, id in ipairs(bundle.looks) do
			if owns(id) and Facts.Items[id].price then
				table.insert(mine, Facts.Items[id].name)
			end
		end
		local note = string.format("One by one: %d Robux", Facts.AloneTotal(bundle))
		if bundle.boost then
			note = string.format("+ %s of faster crops\n", Moments.Time(bundle.boost)) .. note
		end
		if offer == "yes" and #mine > 0 then
			note = string.format("You own %s: pick another look for it.", table.concat(mine, " and "))
		elseif offer == "blocked" then
			note = "You already own too much of it."
		end
		table.insert(specs, {
			name = bundle.key, title = product.name, says = bundle.says, looks = bundle.looks, color = PACK_COLOR[bundle.key], note = note,
			action = if offer == "owned"
				then { text = "Yours", color = UiKit.GREY, icon = "tick" }
				elseif offer == "blocked" then { text = "Not for you", color = UiKit.GREY }
				else { robux = product.robux, soon = not E.available(bundle.key), fn = function()
					StoreRemote:FireServer("buy", bundle.key)
				end },
		})
	end
	UiKit.Carousel(list, { Name = "Packs", LayoutOrder = 3, Size = UDim2.fromOffset(w, h) }, #specs, keepPack, function(f, i)
		packCard(f, w, h, specs[i])
	end, 6)
	Text(list, "We never sell Coins, luck, random eggs or fighting power. " .. Config.Shop.privateServerNote, 18, { LayoutOrder = 9, TextWrapped = true, Size = UDim2.fromOffset(w, 26) })
end

------------------------------------------------------------------------------------------
-- Looks and My looks
------------------------------------------------------------------------------------------
local function lookCard(list: ScrollingFrame, parent: Instance, order: number, w: number, h: number, item: any)
	local color = SLOT_COLOR[item.slot]
	local on = worn(item.id)
	local b, inside = Card(parent, if on then rgb(255, 224, 90) else color, { Name = item.id, LayoutOrder = order, Size = UDim2.fromOffset(w, h) })
	local bh = if E.small then 60 else 78
	new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(h * 1.5, h * 1.5), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageTransparency = 0.68 }, inside)
	new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(w * 1.1, w * 1.1), BackgroundTransparency = 1, Image = UiKit.GLOW, ImageTransparency = 0.35 }, inside)
	local name = Text(inside, item.name, if E.small then 21 else 34, { Position = UDim2.fromOffset(10, if E.small then 4 else 12), Size = UDim2.new(1, -20, 0, if E.small then 24 else 42), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 }, true)
	new("UITextSizeConstraint", { MaxTextSize = if E.small then 22 else 36 }, name)
	local head = if E.small then 26 else 54
	local wake = picture(b, list, inside, { kind = "look", id = item.id }, { Position = UDim2.fromOffset(0, head), Size = UDim2.new(1, 0, 1, -head - 6 - bh), ZIndex = 2 })
	local act = action(item.id)
	local props = { Name = "Act", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if E.small then -5 else -12), Size = UDim2.fromOffset(w - 38, bh), ZIndex = 5 }
	if act.icon == "robux" then
		UiKit.Price(inside, tonumber(act.text) or 0, props, act.soon, act.fn)
	else
		Button(inside, act.text, act.color, props, act.fn, act.icon)
	end
	UiKit.Lively(b, 1.05, function(over)
		b.ZIndex = if over then 3 else 1
		wake(over)
	end)
	b.Activated:Connect(function()
		Sounds.Play("click")
		open = item.id
		E.render(true)
	end)
end

local function pageLooks(mineOnly: boolean)
	local list, w = scroller(section)
	picksLine(list)
	local columns = 4 -- four big ones in view, then the next four (user, 2026-12-26)
	local cw = math.floor((w - (columns - 1) * 14) / columns)
	local ch = view() - (if E.small then 44 else 84)
	local any = false
	for p, place in ipairs(Facts.Places) do
		local items = {}
		for i, item in ipairs(Facts.List) do
			if Facts.SlotOf[item.slot].place == place.id and (not mineOnly or owns(item.id)) then
				table.insert(items, { item = item, order = i })
			end
		end
		if #items > 0 then
			any = true
			Text(list, place.name, if E.small then 24 else 32, { LayoutOrder = p * 10 }, true)
			local grid = new("Frame", { LayoutOrder = p * 10 + 1, BackgroundTransparency = 1, Size = UDim2.fromOffset(w, 0), AutomaticSize = Enum.AutomaticSize.Y }, list)
			new("UIGridLayout", { CellSize = UDim2.fromOffset(cw, ch), CellPadding = UDim2.fromOffset(14, 14), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
			for _, x in ipairs(items) do
				lookCard(list, grid, x.order, cw, ch, x.item)
			end
		end
	end
	if not any then
		Text(list, "Nothing here yet.\nReach Level 5 for your first look!", 28, { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 90) }, true)
	end
end

-- one look, big
local function pageOne(id: string)
	local item = Facts.Items[id]
	local slot = Facts.SlotOf[item.slot]
	local h, room = E.page.Size.Y.Offset, E.page.Size.X.Offset
	local color = SLOT_COLOR[item.slot]
	local b, inside = Card(E.page, color, { Name = "Big", Size = UDim2.fromOffset(room, h), Active = false, Selectable = false })
	local pw = math.floor(room * 0.52)
	local rays = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(pw / 2, h / 2), Size = UDim2.fromOffset(pw * 1.3, pw * 1.3), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageTransparency = 0.78 }, inside)
	E.live.rays = function(_, t)
		rays.Rotation = t * 8 % 360
	end
	picture(b, nil, inside, { kind = "look", id = id }, { Size = UDim2.new(0, pw, 1, 0), ZIndex = 2 })(true)
	local x = pw + 10
	local tw = room - pw - 50
	Text(inside, slot.name, if E.small then 18 else 24, { Position = UDim2.fromOffset(x, if E.small then 8 else 40), Size = UDim2.fromOffset(tw, 28), TextColor3 = color:Lerp(WHITE, 0.45), ZIndex = 4 }, true)
	Text(inside, item.name, if E.small then 34 else 50, { Position = UDim2.fromOffset(x, if E.small then 30 else 72), Size = UDim2.fromOffset(tw, if E.small then 42 else 58), TextScaled = true, ZIndex = 4 }, true)
	local says = item.says
	if not owns(id) then
		if item.earn then
			says ..= string.format("\n%s to get it (%d of %d).", item.earn.text, progress(item))
		elseif item.from == "season" then
			says ..= "\nA free gift of this season."
		elseif item.from == "pass" then
			says ..= "\nPart of this season's pass."
		end
	end
	Text(inside, says .. "\nEverybody sees it. It never makes you stronger.", if E.small then 18 else 24, { Position = UDim2.fromOffset(x, if E.small then 76 else 142), Size = UDim2.fromOffset(tw, if E.small then 80 else 130), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 4 })
	local act = action(id)
	local bh = if E.small then 60 else 74
	if act.soon then
		Text(inside, "Not on sale yet", 19, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, x, 1, -bh * 2 - 22), Size = UDim2.fromOffset(tw, 24), ZIndex = 4, TextColor3 = rgb(255, 236, 150) })
	end
	local hasAct = not (item.earn and not owns(id))
	if not owns(id) then
		Button(inside, "Try it on", UiKit.BLUE, { Name = "Try", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, x, 1, if hasAct then -bh - 14 else -8), Size = UDim2.fromOffset(tw, bh), ZIndex = 5 }, function()
			E.close()
			Moments.Toast(CosmeticsWorld.Try(id, 20), color)
		end)
	end
	if hasAct then
		Button(inside, act.text, act.color, { Name = "Act", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, x, 1, -8), Size = UDim2.fromOffset(tw, bh), ZIndex = 5 }, act.fn, act.icon)
	end
	Button(E.foot, "Back", UiKit.BLUE, { Name = "Back", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(190, 62) }, function()
		open = nil
		E.render(true)
	end)
end

------------------------------------------------------------------------------------------
-- env = { page, foot, small, live, state(), store(), level(), low(), available(key), scroller, whenSeen, later,
--         render(force), go(tab), close(), pets(list, w) }
function M.Render(env: any)
	E = env
	if open then
		pageOne(open)
		return
	end
	local each = math.floor((E.page.Size.X.Offset - 36) / 4)
	for i, s in ipairs(SECTIONS) do
		local on = s.id == section
		local b = Button(E.page, if s.id == "Mine" then "My looks" else s.id, s.color, { Name = "Section_" .. s.id, Position = UDim2.fromOffset((i - 1) * (each + 12), if E.small then -14 else -10), Size = UDim2.fromOffset(each, if E.small then 60 else 76), ZIndex = 3 }, function()
			section = s.id
			E.render(true)
		end, SECTION_ICON[s.id])
		local face = b:FindFirstChild("Face") :: any
		if on then
			new("UIStroke", { Name = "Chosen", Color = WHITE, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		else -- the others are quieter
			local veil = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.62, ZIndex = 3 }, face)
			UiKit.Round(veil, 20)
			veil:SetAttribute("Plain", true)
		end
	end
	if section == "Packs" then
		pagePacks()
	elseif section == "Pets" then
		local list, w = scroller("Pets")
		picksLine(list)
		E.pets(list, w, view() - (if E.small then 20 else 44))
	else
		pageLooks(section == "Mine")
	end
end

-- a look is shown big: "Back" stands at the bottom
function M.One(): boolean
	return open ~= nil
end

-- what must change for the page to be drawn again
function M.Signature(state: any): string
	local parts = {}
	local l = if type(state.looks) == "table" then state.looks else { owned = {}, worn = {} }
	for id in pairs(l.owned) do
		table.insert(parts, id)
	end
	for slot, id in pairs(l.worn) do
		table.insert(parts, slot .. id)
	end
	local s = if type(state.store) == "table" then state.store else {}
	for key, v in pairs(s.bundles or {}) do
		table.insert(parts, key .. tostring(v))
	end
	table.insert(parts, "sell" .. tostring(s.sellAnywhere))
	table.sort(parts)
	local season = if type(state.season) == "table" then state.season else {}
	return section .. tostring(open) .. table.concat(parts, "|") .. tostring(season.id) .. tostring(season.pass)
end

function M.Open(where: string?, id: string?)
	section, open = where or section, id
	if where then
		scrolls[where] = 0
	end
end

return M
