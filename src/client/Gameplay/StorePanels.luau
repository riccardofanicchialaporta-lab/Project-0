--!strict
-- Stage 24B (D-114): two panels opened from the More list of the top-left menu.
--   Shop   the Robux shop (SUCCESS_PLAN B9): the fifth pet slot, "choose your fighter" and
--          Harvester pets. Guaranteed items only, the price shown on every row, and what can
--          also be earned by playing. Looks-only items say "coming soon". An item whose product
--          id is not created yet says "Not available yet" and never opens a purchase.
--   Codes  type a code; the server checks it and gives a small gift.
-- Display only: the server checks every purchase and code (Economy/Shop, Social/Codes).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local StoreRemote = Shared:WaitForChild("Remotes"):WaitForChild("Store") :: RemoteEvent

local M = {}

local SOFT = Color3.fromRGB(205, 212, 230)
local GOLD = Color3.fromRGB(255, 220, 140)
local GREEN = Color3.fromRGB(50, 120, 70)
local GREY = Color3.fromRGB(70, 74, 88)
local RARITIES = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }

local ctx: any = nil
local shopPanel: Frame
local shopList: ScrollingFrame
local codesPanel: Frame
local state: any = nil
local fighterRarity = "Common"
local lastSignature = ""

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	return ctx.make(className, props, parent)
end

-- The egg a pet hatches from (the first in shop order), or nil.
local eggOf: { [string]: string } = {}
for _, eggId in ipairs(Config.EggOrder) do
	local egg = Config.Eggs[eggId]
	for _, o in ipairs(egg.odds) do
		eggOf[o.pet] = eggOf[o.pet] or egg.name
	end
end

local function button(parent: Instance, text: string, color: Color3, onClick: (() -> ())?): TextButton
	local b = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0, 96, 0, 44),
		BackgroundColor3 = color,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextWrapped = true,
		Text = text,
	}, parent)
	ctx.corner(b, 8)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end

local function row(order: number, text: string, bg: Color3?): Frame
	local r = make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = bg or Color3.fromRGB(40, 44, 62),
		BackgroundTransparency = 0.2,
	}, shopList)
	ctx.corner(r, 8)
	make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, r)
	make("TextLabel", {
		Size = UDim2.new(1, -102, 0, 44),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		TextColor3 = Color3.fromRGB(235, 235, 245),
		Font = Enum.Font.Gotham,
		TextSize = 13,
		RichText = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
	}, r)
	return r
end

local function heading(order: number, text: string)
	ctx.note(shopList, order, text, GOLD, true)
end

local function available(key: string): boolean
	local store = state and state.store
	return type(store) == "table" and type(store.available) == "table" and store.available[key] == true
end

-- the button of a pet row: what the player can do now
local function petButton(r: Frame, key: string, species: string, owned: boolean, need: number, robux: number)
	local level = tonumber(state.level) or 0
	local store = state.store or {}
	local credit = (store.credits and tonumber(store.credits[key])) or 0
	if owned then
		button(r, "Owned", GREY)
	elseif level < need then
		button(r, "Level " .. need, GREY)
	elseif credit > 0 then
		button(r, "Pick (paid)", GREEN, function()
			StoreRemote:FireServer("buy", key, species)
		end)
	elseif not available(key) then
		button(r, "Not available yet", GREY)
	else
		button(r, "R$ " .. robux, GREEN, function()
			StoreRemote:FireServer("buy", key, species)
		end)
	end
end

local function render()
	if not state then
		return
	end
	local store = type(state.store) == "table" and state.store or {}
	local owned: { [string]: boolean } = {}
	for _, pet in ipairs(state.pets or {}) do
		if type(pet.species) == "string" then
			owned[pet.species] = true
		end
	end
	local parts = { fighterRarity, tostring(state.level), tostring(store.slot) }
	for k, v in pairs(store.available or {}) do
		table.insert(parts, k .. tostring(v))
	end
	for k, v in pairs(store.credits or {}) do
		table.insert(parts, k .. "=" .. tostring(v))
	end
	for k in pairs(store.fighters or {}) do
		table.insert(parts, k)
	end
	for k in pairs(owned) do
		table.insert(parts, k)
	end
	table.sort(parts)
	local signature = table.concat(parts, "|")
	if signature == lastSignature then
		return
	end
	lastSignature = signature
	ctx.clearList(shopList)
	local o = 0
	local function nextOrder(): number
		o += 1
		return o
	end
	ctx.note(shopList, nextOrder(), "You always get exactly what you pick. Nothing here is random. Bought pets are the normal kind.", SOFT)

	-- picks already paid for
	for key, n in pairs(store.credits or {}) do
		local def = Config.Shop.products[key]
		if def and (tonumber(n) or 0) > 0 then
			ctx.note(shopList, nextOrder(), string.format("You have %d paid %s pick%s. Choose a %s pet below (Pick).", n, def.rarity, n == 1 and "" or "s", def.rarity), GOLD, true)
		end
	end

	-- the fifth pet slot
	heading(nextOrder(), "🐾 Fifth pet slot")
	local slot = Config.Shop.passes.FifthPetSlot
	local r = row(nextOrder(), string.format("<b>One more pet out at once (5 instead of 4).</b>\n%d Robux · once, kept forever.", slot.robux))
	if store.slot then
		button(r, "Owned", GREY)
	elseif not available("FifthPetSlot") then
		button(r, "Not available yet", GREY)
	else
		button(r, "R$ " .. slot.robux, GREEN, function()
			StoreRemote:FireServer("buy", "FifthPetSlot")
		end)
	end

	-- choose your fighter
	heading(nextOrder(), "⚔️ Choose your fighter")
	ctx.note(shopList, nextOrder(), "Any Guardian or Raider. One of each. Every one can also be hatched with Coins.", SOFT)
	local tabs = make("Frame", { LayoutOrder = nextOrder(), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, shopList)
	make("UIGridLayout", { CellSize = UDim2.new(1 / 3, -4, 0, 40), CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder }, tabs)
	for i, rarity in ipairs(RARITIES) do
		local product = Config.Shop.products["Fighter" .. rarity]
		local t = make("TextButton", {
			LayoutOrder = i,
			BackgroundColor3 = if rarity == fighterRarity then ctx.rarityColor(rarity) else GREY,
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextWrapped = true,
			Text = string.format("%s\nR$ %d", rarity, product and product.robux or 0),
		}, tabs)
		ctx.corner(t, 6)
		t.Activated:Connect(function()
			fighterRarity = rarity
			render()
		end)
	end
	local key = "Fighter" .. fighterRarity
	local product = Config.Shop.products[key]
	local fighters = {}
	for id, def in pairs(Config.Pets) do
		if (def.role == "Guardian" or def.role == "Raider") and def.rarity == fighterRarity then
			table.insert(fighters, def)
		end
	end
	table.sort(fighters, function(a, b)
		return a.name < b.name
	end)
	for _, def in ipairs(fighters) do
		local need = Config.FighterBuyLevel(def.id)
		local egg = eggOf[def.id]
		local fr = row(
			nextOrder(),
			string.format(
				'<b><font color="#%s">%s</font></b> · %s · %s\nLevel %d · %d Robux%s',
				ctx.rarityColor(def.rarity):ToHex(),
				def.name,
				def.role,
				def.class or "",
				need,
				product.robux,
				if egg then "\nAlso hatches from the " .. egg .. "." else ""
			)
		)
		petButton(fr, key, def.id, store.fighters and store.fighters[def.id] == true, need, product.robux)
	end

	-- Harvesters
	heading(nextOrder(), "🧺 Harvester pets")
	ctx.note(shopList, nextOrder(), "It pulls ripe crops for you. Also sold for Coins at the Pet Shop. One of each.", SOFT)
	for _, id in ipairs(Config.HarvesterOrder) do
		local def = Config.Pets[id]
		local price = def and Config.HarvesterPrices[def.rarity]
		local hkey = def and ("Harvester" .. def.rarity)
		local hp = hkey and Config.Shop.products[hkey]
		if def and price and hp then
			local hr = row(
				nextOrder(),
				string.format(
					'<b><font color="#%s">%s</font></b> · %s\nPulls %s. Level %d · %d Robux\nor %s Coins',
					ctx.rarityColor(def.rarity):ToHex(),
					def.name,
					def.rarity,
					def.harvest and def.harvest.pace or "",
					price.level,
					hp.robux,
					ctx.commas(price.coins)
				)
			)
			petButton(hr, hkey, id, owned[id] == true, price.level, hp.robux)
		end
	end

	-- looks only, coming soon
	heading(nextOrder(), "✨ Coming soon (looks only)")
	for _, item in ipairs(Config.Shop.comingSoon) do
		local cr = row(nextOrder(), string.format("%s <b>%s</b>\n%s · %s", item.picture, item.name, item.price, item.note), Color3.fromRGB(34, 36, 48))
		button(cr, "Soon", GREY)
	end
	ctx.note(shopList, nextOrder(), Config.Shop.privateServerNote, SOFT)
	ctx.note(shopList, nextOrder(), "We never sell Coins, luck, random eggs or wins.", SOFT)
end

local function buildCodes()
	local list
	codesPanel, list = ctx.sidePanel("Codes", "Codes", Color3.fromRGB(26, 30, 44), 260)
	ctx.note(list, 1, "🎟️ Got a code? Type it here.", GOLD, true)
	local holder = make("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1 }, list)
	local box = make("TextBox", {
		Name = "CodeBox",
		Size = UDim2.new(1, -104, 1, 0),
		BackgroundColor3 = Color3.fromRGB(240, 240, 248),
		TextColor3 = Color3.fromRGB(20, 20, 30),
		PlaceholderText = "CODE",
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		ClearTextOnFocus = false,
		Text = "",
	}, holder)
	ctx.corner(box, 8)
	local function send()
		if #box.Text > 0 then
			StoreRemote:FireServer("code", string.sub(box.Text, 1, 40))
			box.Text = ""
		end
	end
	local b = button(holder, "Use code", GREEN, send)
	b.Name = "Redeem"
	box.FocusLost:Connect(function(enter: boolean)
		if enter then
			send()
		end
	end)
	ctx.note(list, 3, "Codes give a few Coins or seeds. Each one works once.", SOFT)
end

function M.Init(c: any)
	ctx = c
	shopPanel, shopList = ctx.sidePanel("RobuxShop", "Shop", Color3.fromRGB(30, 24, 44), 560)
	buildCodes()
end

function M.OnState(s: any)
	state = s
	if shopPanel and shopPanel.Visible then
		render()
	end
end

function M.Toggle(which: string)
	if which == "Shop" then
		ctx.togglePanel(shopPanel)
		if shopPanel.Visible then
			lastSignature = ""
			render()
			StoreRemote:FireServer("open")
			ctx.lesson("shop") -- the first time: "You can earn it all by playing!"
		end
	elseif which == "Codes" then
		ctx.togglePanel(codesPanel)
	end
end

return M
