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
	{ id = "Packs", color = rgb(255, 150, 40) },
	{ id = "Looks", color = rgb(236, 82, 150) },
	{ id = "Pets", color = rgb(58, 138, 244) },
	{ id = "Mine", color = rgb(52, 176, 92) },
}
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
	local frame: Instance? = nil
	local over = false
	local key = {}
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
	local list = E.scroller(E.page, { Name = "ShopList", Position = UDim2.fromOffset(-14, -12), Size = UDim2.new(1, 32, 1, 14), AutomaticCanvasSize = Enum.AutomaticSize.Y })
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 26), PaddingBottom = UDim.new(0, 20) }, list)
	new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, list)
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
-- three pictures in a row with their names
local function trio(cell: GuiObject, list: ScrollingFrame, inside: Instance, ids: { string }, w: number, y: number, h: number): { (boolean) -> () }
	local out = {}
	for i, id in ipairs(ids) do
		local each = w / #ids
		local box = new("Frame", { Position = UDim2.fromOffset((i - 1) * each, y), Size = UDim2.fromOffset(each, h), BackgroundTransparency = 1, ZIndex = 2 }, inside)
		table.insert(out, picture(cell, list, box, { kind = "look", id = id }, { Size = UDim2.new(1, 0, 1, -24), ZIndex = 2 }))
		Text(box, (if owns(id) then "✓ " else "") .. Facts.Items[id].name, if E.small then 16 else 19, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, TextColor3 = if owns(id) then rgb(170, 255, 150) else WHITE })
	end
	return out
end

local function packCard(list: ScrollingFrame, parent: Instance, order: number, w: number, h: number, spec: any)
	local b, inside = Card(parent, spec.color, { Name = spec.name, LayoutOrder = order, Size = UDim2.fromOffset(w, h), Selectable = spec.tap ~= nil })
	local rays = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, w), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageTransparency = 0.78 }, inside)
	local small = E.small
	Text(inside, spec.title, if small then 27 else 34, { Position = UDim2.fromOffset(14, if small then 4 else 8), Size = UDim2.new(1, -28, 0, 38), ZIndex = 4 }, true)
	Text(inside, spec.says, if small then 16 else 19, { Position = UDim2.fromOffset(15, if small then 38 else 48), Size = UDim2.new(1, -30, 0, 22), ZIndex = 4 })
	local top = if small then 60 else 74
	local bottom = if small then 64 else 72
	local wake = trio(b, list, inside, spec.looks, w - 24, top, h - 38 - top - bottom)
	Text(inside, spec.note or "", if small then 15 else 18, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 15, 1, -6), Size = UDim2.new(1, if small then -215 else -250, 0, bottom - 8), TextWrapped = true, TextColor3 = rgb(255, 236, 150), ZIndex = 4 })
	local act = spec.action
	Button(inside, act.text, act.color, { Name = "Buy", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -4), Size = UDim2.fromOffset(if small then 180 else 220, if small then 60 else 64), ZIndex = 5 }, act.fn, act.icon)
	UiKit.Lively(b, 1.02, function(on)
		b.ZIndex = if on then 3 else 1
		rays.ImageTransparency = if on then 0.5 else 0.78
		for _, f in ipairs(wake) do
			f(on)
		end
	end)
	if spec.tap then
		b.Activated:Connect(function()
			Sounds.Play("click")
			spec.tap()
		end)
	end
end

local PACK_COLOR = { BundleStarter = rgb(84, 196, 92), BundleFarmer = rgb(56, 156, 240), BundleFighter = rgb(236, 70, 84), BundleSupporter = rgb(255, 184, 46) }
-- Sell Anywhere: a wide card on top. The picture: the bag, and Coins that jump out of it.
local function sellCard(list: ScrollingFrame, w: number)
	local small = E.small
	local pass, mine, sells = Config.Shop.passes.SellAnywhere, E.store().sellAnywhere == true, E.available("SellAnywhere")
	local h = if small then 108 else 138
	local color = rgb(84, 190, 96)
	local _, inside = Card(list, color, { Name = "SellAnywhere", LayoutOrder = 1, Size = UDim2.fromOffset(w, h), Selectable = false, Active = false })
	local art = h - 8
	new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(art * 0.7, h / 2), Size = UDim2.fromOffset(h * 2, h * 2), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageTransparency = 0.78 }, inside)
	local size = h * 0.2
	for i, at in ipairs({ { 0.24, 0.28 }, { 1.16, 0.26 }, { 1.24, 0.62 }, { 0.14, 0.64 } }) do
		local coin = UiKit.Coin(inside, size * (if i % 2 == 0 then 1.15 else 0.95))
		coin.AnchorPoint, coin.Position, coin.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromOffset(art * at[1], art * at[2]), 2
	end
	Icons.Make(inside, "bag", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(art * 0.7, h / 2), Size = UDim2.fromOffset(art * 0.9, art * 0.9), ZIndex = 3 })
	local x, bw = math.floor(art * 1.42), if small then 180 else 220
	Text(inside, pass.name, if small then 27 else 34, { Position = UDim2.fromOffset(x, if small then 14 else 20), Size = UDim2.new(1, -x - bw - 20, 0, 38), ZIndex = 4 }, true)
	Text(inside, "Sell your crops from anywhere. Forever.", if small then 17 else 21, { Position = UDim2.fromOffset(x, if small then 50 else 62), Size = UDim2.new(1, -x - bw - 20, 0, 48), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 4 })
	Button(inside, if mine then "Yours" else tostring(pass.robux), if sells and not mine then UiKit.GREEN else UiKit.GREY, { Name = "Buy", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, if mine or sells then 0 else -10), Size = UDim2.fromOffset(bw, if small then 60 else 64), ZIndex = 5 }, function()
		if not mine then
			StoreRemote:FireServer("buy", "SellAnywhere")
		end
	end, if mine then nil else "robux")
	if not mine and not sells then
		Text(inside, "Not available yet", 16, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -3), Size = UDim2.fromOffset(bw, 20), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = rgb(255, 236, 150), ZIndex = 5 })
	end
end

-- The Teleport Pass and the Farm Shield: two cards side by side under the packs.
local function smallCard(parent: Instance, w: number, h: number, c: any)
	local small = E.small
	local mine, sells = c.mine, E.available(c.key)
	local _, inside = Card(parent, c.color, { Name = c.key, LayoutOrder = c.order, Size = UDim2.fromOffset(w, h), Selectable = false, Active = false })
	new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(h * 0.36, h * 0.42), Size = UDim2.fromOffset(h * 1.5, h * 1.5), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageTransparency = 0.78 }, inside)
	Icons.Make(inside, c.icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(h * 0.36, h * 0.42), Size = UDim2.fromOffset(h * 0.62, h * 0.62), ZIndex = 3 })
	local x = math.floor(h * 0.72)
	Text(inside, c.name, if small then 22 else 28, { Position = UDim2.fromOffset(x, if small then 8 else 12), Size = UDim2.new(1, -x - 8, 0, 32), TextScaled = true, ZIndex = 4 }, true)
	Text(inside, c.says, if small then 15 else 18, { Position = UDim2.fromOffset(x, if small then 38 else 48), Size = UDim2.new(1, -x - 10, 0, if small then 40 else 46), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 4 })
	Button(inside, if mine then "Yours" else tostring(Config.Shop[c.where][c.key].robux), if sells and not mine then UiKit.GREEN else UiKit.GREY, { Name = "Buy", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, if mine or sells then -6 else -24), Size = UDim2.fromOffset(if small then 140 else 170, if small then 56 else 54), ZIndex = 5 }, function()
		if not mine then
			StoreRemote:FireServer("buy", c.key)
		end
	end, if mine then nil else "robux")
	if not mine and not sells then
		Text(inside, "Not available yet", 15, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -4), Size = UDim2.fromOffset(if small then 140 else 170, 18), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = rgb(255, 236, 150), ZIndex = 5 })
	end
end

local function pagePacks()
	local list, w = scroller("Packs")
	picksLine(list)
	sellCard(list, w)
	local pair = new("Frame", { Name = "Extras", LayoutOrder = 2, BackgroundTransparency = 1, Size = UDim2.fromOffset(w, if E.small then 160 else 172) }, list)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, pair)
	local each, tall = math.floor((w - 12) / 2), if E.small then 160 else 172
	smallCard(pair, each, tall, { key = "TeleportPass", where = "passes", order = 1, icon = "plaza", color = rgb(86, 132, 246), name = "Teleport Pass", says = "Jump to the Plaza and the Arena. Forever.", mine = E.store().teleport == true })
	smallCard(pair, each, tall, { key = "FarmShield", where = "products", order = 2, icon = "shield", color = rgb(240, 158, 40), name = "Farm Shield", says = "30 minutes. Nobody gets in. Runs only while you play.", mine = false })
	local grid = new("Frame", { LayoutOrder = 3, BackgroundTransparency = 1, Size = UDim2.fromOffset(w, 0), AutomaticSize = Enum.AutomaticSize.Y }, list)
	local cw, ch = math.floor((w - 12) / 2), if E.small then 256 else 344
	new("UIGridLayout", { CellSize = UDim2.fromOffset(cw, ch), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, bundle in ipairs(Facts.Bundles) do
		local product = Config.Shop.products[bundle.key]
		local offer = (E.store().bundles or {})[bundle.key]
		local sells = E.available(bundle.key)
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
		packCard(list, grid, i + 1, cw, ch, {
			name = bundle.key, title = product.name, says = bundle.says, looks = bundle.looks, color = PACK_COLOR[bundle.key], note = note,
			action = if offer == "owned"
				then { text = "Owned", color = UiKit.GREY }
				elseif offer == "blocked" then { text = "Not for you", color = UiKit.GREY }
				else { text = tostring(product.robux), icon = "robux", color = if sells then UiKit.GREEN else UiKit.GREY, fn = function()
					StoreRemote:FireServer("buy", bundle.key)
				end },
		})
	end
	local s = E.state().season
	if type(s) == "table" and (s.id or 0) ~= 0 then
		local function go()
			E.go("Season")
		end
		packCard(list, grid, if s.pass then 9 else 1, cw, ch, {
			name = "SeasonCard", title = "Season Pass", says = "17 more gifts in this season's row.", looks = { "CometTrail", "CrystalFence", "FoxStatue" }, color = rgb(124, 84, 240),
			note = "Late is fine: it also opens the levels you already reached.",
			action = { text = if s.pass then "Open" else "See it", color = rgb(255, 150, 40), fn = go },
			tap = go,
		})
	end
	if not E.available("BundleStarter") then
		Text(list, "Grey prices: not on sale yet.", 19, { LayoutOrder = 8 })
	end
	Text(list, "We never sell Coins, luck, random eggs or fighting power. " .. Config.Shop.privateServerNote, 18, { LayoutOrder = 9, TextWrapped = true, Size = UDim2.fromOffset(w, 26) })
end

------------------------------------------------------------------------------------------
-- Looks and My looks
------------------------------------------------------------------------------------------
local function lookCard(list: ScrollingFrame, parent: Instance, order: number, w: number, h: number, item: any)
	local color = SLOT_COLOR[item.slot]
	local on = worn(item.id)
	local b, inside = Card(parent, if on then rgb(255, 224, 90) else color, { Name = item.id, LayoutOrder = order, Size = UDim2.fromOffset(w, h) })
	local bh = 60
	Text(inside, item.name, if E.small then 18 else 23, { Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -18, 0, if E.small then 22 else 28), TextScaled = true, ZIndex = 4 }, true)
	local wake = picture(b, list, inside, { kind = "look", id = item.id }, { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 1, -30 - bh), ZIndex = 2 })
	local act = action(item.id)
	Button(inside, act.text, act.color, { Name = "Act", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.fromOffset(w - 38, bh), ZIndex = 5 }, act.fn, act.icon)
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
	local columns = math.max(3, math.floor(w / (if E.small then 200 else 270)))
	local cw = math.floor((w - (columns - 1) * 12) / columns)
	local ch = if E.small then 218 else 296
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
			new("UIGridLayout", { CellSize = UDim2.fromOffset(cw, ch), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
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
	local each = (E.foot.Size.X.Offset - 36) / 4
	for i, s in ipairs(SECTIONS) do
		Button(E.foot, if s.id == "Mine" then "My looks" else s.id, if s.id == section then UiKit.BLUE else UiKit.GREY, { Name = "Section_" .. s.id, Position = UDim2.fromOffset((i - 1) * (each + 12), 2), Size = UDim2.fromOffset(each, 66) }, function()
			section = s.id
			E.render(true)
		end, SECTION_ICON[s.id])
	end
	if section == "Packs" then
		pagePacks()
	elseif section == "Pets" then
		local list, w = scroller("Pets")
		picksLine(list)
		E.pets(list, w)
	else
		pageLooks(section == "Mine")
	end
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
