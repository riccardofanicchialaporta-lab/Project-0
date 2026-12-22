--!strict
-- Stages 9C, 9D, 10 and 11 client: the Daily panel (gift + three tasks), the Field Guide,
-- the leaderboards, the Farm panel (helpers: invite, remove, accept or decline), the
-- "while you were away" card, the Ward button, the Strike button, the Level 15 pet choice,
-- the red beam to a thief who carries your crop, and the revenge marker. Stage 22: the Level
-- panel (what the next Level opens, the trait-card choice, owned traits and the reset).
-- Display only: every claim, invite, Ward, hit, merge and choice is decided by the server,
-- and every refusal text comes from the server (Notice remote). Placeholder UI (no ForgeGUI).
-- Layout follows UserInputService.PreferredInput (keyboard + mouse, gamepad or touch).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local Remotes = Shared:WaitForChild("Remotes")
local FightScreen = require(script.Parent:WaitForChild("Combat"):WaitForChild("FightScreen"))
local UiKit = require(script.Parent:WaitForChild("UiKit")) :: any

local M = {}
local ctx: any = nil
local state: any = {}
local stateAt = os.clock() -- when `state` arrived: its countdowns are counted on from here

local WHITE = Color3.new(1, 1, 1)
local SOFT = Color3.fromRGB(200, 210, 225)
local GOLD = Color3.fromRGB(255, 215, 90)
local GREEN = Color3.fromRGB(50, 130, 70)
local GREY = Color3.fromRGB(80, 84, 96)
local RED = Color3.fromRGB(140, 60, 60)
local BLUE = Color3.fromRGB(50, 110, 170)
local AMBER = Color3.fromRGB(170, 125, 30)
local ROW = Color3.fromRGB(40, 46, 60)
local BUTTON_H = 44 -- minimum touch target
local INVITE_SECONDS = 60 -- same as the server (FarmRoles.luau); the invite itself carries no time
local TICK = 0.2 -- the thief / Strike / marker check runs 5 times a second

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	return ctx.make(className, props, parent)
end

local function mmss(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function hms(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d:%02d", seconds // 3600, seconds % 3600 // 60, seconds % 60)
end

local function countKeys(t: any): number
	local n = 0
	if type(t) == "table" then
		for _ in pairs(t) do
			n += 1
		end
	end
	return n
end

local function input(): string
	return ctx.preferredInput()
end

------------------------------------------------------------------------------------------
-- Remotes. Looked up without blocking, so a server that does not have them yet (an older
-- version) only switches these features off and never stops the rest of the HUD.
------------------------------------------------------------------------------------------
local remotes: { [string]: RemoteEvent } = {}

local function fire(name: string, ...: any)
	local r = remotes[name]
	if not r then
		local found = Remotes:FindFirstChild(name)
		if found and found:IsA("RemoteEvent") then
			remotes[name] = found
			r = found
		end
	end
	if r then
		r:FireServer(...)
	else
		warn("[Panels] remote missing: " .. name)
		ctx.floatText("Not ready yet. Try again in a moment.", SOFT)
	end
end

local function listen(name: string, handler: (...any) -> ())
	task.spawn(function()
		local r = Remotes:WaitForChild(name, 30)
		if r and r:IsA("RemoteEvent") then
			r.OnClientEvent:Connect(handler)
		end
	end)
end

------------------------------------------------------------------------------------------
-- Small UI pieces
------------------------------------------------------------------------------------------
-- A row with text on the left and, if `buttonText` is given, one 44 px button on the right.
local function actionRow(list: Instance, order: number, text: string, buttonText: string?, color: Color3?, onClick: (() -> ())?): Frame
	local row = make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, BUTTON_H + 8),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = ROW,
		BackgroundTransparency = 0.3,
	}, list)
	ctx.corner(row, 8)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, row)
	make("TextLabel", {
		Name = "Text",
		Size = UDim2.new(1, buttonText and -104 or -4, 0, BUTTON_H),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		TextColor3 = WHITE,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
	}, row)
	if buttonText then
		local b = make("TextButton", {
			Name = "Action",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.new(0, 96, 0, BUTTON_H),
			BackgroundColor3 = color or GREEN,
			TextColor3 = WHITE,
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextWrapped = true,
			Text = buttonText,
		}, row)
		ctx.corner(b, 8)
		if onClick then
			local click = onClick
			b.Activated:Connect(function()
				click()
			end)
		end
	end
	return row
end

local function progressBar(list: Instance, order: number, fraction: number, color: Color3)
	local back = make("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = Color3.fromRGB(60, 66, 80), BorderSizePixel = 0 }, list)
	make("Frame", { Size = UDim2.new(math.clamp(fraction, 0, 1), 0, 1, 0), BackgroundColor3 = color, BorderSizePixel = 0 }, back)
end

-- Same words as the server uses (Social.Describe), built here only for display.
local function describeReward(r: any): string
	local parts = {}
	if type(r) ~= "table" then
		return ""
	end
	if type(r.coins) == "number" then
		table.insert(parts, ctx.commas(r.coins) .. " Coins")
	end
	if type(r.seeds) == "table" then
		for _, cropId in ipairs(Config.CropOrder) do
			local n = r.seeds[cropId]
			if n then
				local crop = Config.Crops[cropId]
				table.insert(parts, string.format("%d %s seed%s", n, crop and crop.displayName or cropId, n == 1 and "" or "s"))
			end
		end
	end
	if r.pet then
		local def = Config.GetPet(r.pet)
		table.insert(parts, def and (def.rarity .. " pet: " .. def.name) or tostring(r.pet))
	end
	return table.concat(parts, ", ")
end

-- A centred dialog with a text and two buttons. The ScreenGui uses global ZIndex, so every
-- part of a dialog gets its own ZIndex to stay above the side panels.
local function modal(name: string, height: number, z: number): (Frame, TextLabel, TextButton, TextButton)
	local frame = make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 380, 0, height),
		BackgroundColor3 = Color3.fromRGB(24, 30, 40),
		Visible = false,
		Active = true, -- a click on the card is not a punch
		ZIndex = z,
	}, ctx.gui)
	UiKit.Window(frame, Color3.fromRGB(64, 140, 246))
	local text = make("TextLabel", {
		Position = UDim2.new(0, 14, 0, 12),
		Size = UDim2.new(1, -28, 1, -(BUTTON_H + 36)),
		BackgroundTransparency = 1,
		TextColor3 = WHITE,
		Font = Enum.Font.GothamMedium,
		TextSize = 16,
		TextWrapped = true,
		Text = "",
		ZIndex = z + 1,
	}, frame)
	local function button(label: string, left: boolean, color: Color3): TextButton
		local b = make("TextButton", {
			AnchorPoint = Vector2.new(left and 0 or 1, 0),
			Position = UDim2.new(left and 0 or 1, left and 14 or -14, 1, -(BUTTON_H + 12)),
			Size = UDim2.new(0.5, -21, 0, BUTTON_H),
			BackgroundColor3 = color,
			TextColor3 = WHITE,
			Font = Enum.Font.GothamBold,
			TextSize = 16,
			TextWrapped = true,
			Text = label,
			ZIndex = z + 1,
		}, frame)
		ctx.corner(b, 8)
		return b
	end
	return frame, text, button("Yes", true, GREEN), button("No", false, RED)
end

local function openModal(frame: Frame, focus: GuiObject)
	frame.Visible = true
	if input() == "Gamepad" then
		GuiService.SelectedObject = focus
	end
end

local function closeModal(frame: Frame)
	frame.Visible = false
	local selected = GuiService.SelectedObject
	if selected and selected:IsDescendantOf(frame) then
		GuiService.SelectedObject = nil
	end
end

------------------------------------------------------------------------------------------
-- Daily panel: the gift and the three tasks (SUCCESS_PLAN A5)
------------------------------------------------------------------------------------------
local dailyPanel: Frame
local dailyList: ScrollingFrame
local dailyButton: TextButton
local dailySignature = ""
local giftTimer: TextLabel? = nil
local taskTimer: TextLabel? = nil

local function secondsToTomorrow(): number
	local social = state.social
	if type(social) ~= "table" then
		return 0
	end
	return math.max(0, (tonumber(social.secondsToTomorrow) or 0) - (os.clock() - stateAt))
end

local function refreshDailyTimers()
	local social = state.social
	if type(social) ~= "table" then
		return
	end
	local left = secondsToTomorrow()
	local g = giftTimer
	if g and g.Parent then
		g.Text = string.format("Today's gift is taken ✔\nNext: Day %d (%s) in %s", tonumber(social.dailyDay) or 1, tostring(social.dailyNext or ""), hms(left))
	end
	local t = taskTimer
	if t and t.Parent then
		t.Text = "New jobs in " .. hms(left)
	end
end

local function renderDaily()
	local social = state.social
	local parts = { "none" }
	if type(social) == "table" then
		parts = { tostring(social.dailyReady), tostring(social.dailyDay), tostring(social.dailyNext), tostring(social.friendBoost) }
		for _, t in ipairs(social.tasks or {}) do
			table.insert(parts, string.format("%s:%s:%s", tostring(t.id), tostring(t.progress), tostring(t.claimed)))
		end
	end
	local signature = table.concat(parts, "|")
	if signature == dailySignature then
		return
	end
	dailySignature = signature
	ctx.clearList(dailyList)
	giftTimer, taskTimer = nil, nil
	if type(social) ~= "table" then
		ctx.note(dailyList, 0, "Daily gifts are not ready yet. Try again in a moment.", SOFT)
		return
	end
	ctx.note(dailyList, 1, "A gift every day!", GOLD, true)
	if social.dailyReady then
		actionRow(dailyList, 2, string.format("Day %d gift: %s", tonumber(social.dailyDay) or 1, tostring(social.dailyNext or "")), "Claim gift", GREEN, function()
			fire("Claim", "daily")
		end)
	else
		giftTimer = actionRow(dailyList, 2, "", nil, nil, nil):FindFirstChild("Text") :: TextLabel?
	end
	ctx.note(dailyList, 3, "Three small jobs. Nice prizes!", GOLD, true)
	for i, t in ipairs(social.tasks or {}) do
		local goal = math.max(1, tonumber(t.goal) or 1)
		local progress = math.clamp(tonumber(t.progress) or 0, 0, goal)
		local text = string.format("%s\n%s / %s · Prize: %s", tostring(t.text), ctx.commas(progress), ctx.commas(goal), tostring(t.reward or ""))
		local id = t.id
		if t.claimed then
			actionRow(dailyList, 10 + i * 2, "✔ " .. text, nil, nil, nil)
		elseif progress >= goal then
			actionRow(dailyList, 10 + i * 2, text, "Claim prize", GREEN, function()
				fire("Claim", "task", id)
			end)
		else
			actionRow(dailyList, 10 + i * 2, text, nil, nil, nil)
		end
		progressBar(dailyList, 11 + i * 2, progress / goal, t.claimed and GREY or Color3.fromRGB(120, 200, 255))
	end
	taskTimer = make("TextLabel", {
		LayoutOrder = 40,
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		TextColor3 = SOFT,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
	}, dailyList)
	local boost = tonumber(social.friendBoost) or 0
	local per = Config.FriendBoost and Config.FriendBoost.perFriend or 0.1
	local max = Config.FriendBoost and Config.FriendBoost.max or 0.3
	if boost > 0 then
		ctx.note(dailyList, 41, string.format("Friends here: +%d%% Coins when you sell. Together you earn more!", math.floor(boost * 100 + 0.5)), Color3.fromRGB(140, 255, 160))
	else
		ctx.note(dailyList, 41, string.format("Play with a friend: +%d%% Coins when you sell, for each friend here (up to +%d%%).", math.floor(per * 100 + 0.5), math.floor(max * 100 + 0.5)), SOFT)
	end
	refreshDailyTimers()
end

local function dailyClaimable(): boolean
	local social = state.social
	if type(social) ~= "table" then
		return false
	end
	if social.dailyReady then
		return true
	end
	for _, t in ipairs(social.tasks or {}) do
		if not t.claimed and (tonumber(t.progress) or 0) >= (tonumber(t.goal) or math.huge) then
			return true
		end
	end
	return false
end

------------------------------------------------------------------------------------------
-- Field Guide: what was found, and the rewards that can be claimed (SUCCESS_PLAN A4)
------------------------------------------------------------------------------------------
local guidePanel: Frame
local guideList: ScrollingFrame
local guideButton: TextButton
local guideSignature = ""

local function eggIds(): { string }
	local ids = {}
	for _, id in ipairs(Config.EggOrder) do
		table.insert(ids, id)
	end
	return ids
end

local function eggFound(egg: any, pets: any): number
	local n = 0
	for _, o in ipairs(egg.odds) do
		if pets[o.pet] then
			n += 1
		end
	end
	return n
end

local function guideClaimable(): boolean
	local guide = type(state.social) == "table" and state.social.guide
	if type(guide) ~= "table" or not Config.FieldGuide then
		return false
	end
	local claimed, pets = guide.claimed or {}, guide.pets or {}
	local crops, petCount = countKeys(guide.crops), countKeys(pets)
	for _, m in ipairs(Config.FieldGuide.cropRewards or {}) do
		if crops >= m.at and not claimed["crop:" .. tostring(m.at)] then
			return true
		end
	end
	for _, m in ipairs(Config.FieldGuide.petRewards or {}) do
		if petCount >= m.at and not claimed["pet:" .. tostring(m.at)] then
			return true
		end
	end
	for _, id in ipairs(eggIds()) do
		local egg = Config.Eggs[id]
		if not claimed["egg:" .. id] and eggFound(egg, pets) >= #egg.odds then
			return true
		end
	end
	return false
end

-- Reward rows for one kind ("crop" or "pet"): every reward that can be claimed now, plus the
-- next two that are still locked. Claimed rewards are not listed again. Returns the last order.
local function rewardRows(order: number, kind: string, word: string, rewards: any, have: number, claimed: any): number
	local locked = 0
	for _, m in ipairs(rewards or {}) do
		local key = kind .. ":" .. tostring(m.at)
		local text = string.format("Find %d %s: %s", m.at, word, describeReward(m.reward))
		if claimed[key] then
			continue
		elseif have >= m.at then
			order += 1
			actionRow(guideList, order, text, "Claim", GREEN, function()
				fire("Claim", "guide", key)
			end)
		elseif locked < 2 then
			locked += 1
			order += 1
			actionRow(guideList, order, string.format("%s\n%d / %d found", text, have, m.at), nil, nil, nil)
		end
	end
	return order
end

local function renderGuide()
	local guide = type(state.social) == "table" and state.social.guide
	local signature = "none"
	if type(guide) == "table" then
		local claimedKeys = {}
		for key in pairs(guide.claimed or {}) do
			table.insert(claimedKeys, tostring(key))
		end
		table.sort(claimedKeys)
		signature = string.format("%d|%d|%s|%s", countKeys(guide.crops), countKeys(guide.pets), tostring(guide.cropTotal), table.concat(claimedKeys, ","))
	end
	if signature == guideSignature then
		return
	end
	guideSignature = signature
	ctx.clearList(guideList)
	if type(guide) ~= "table" or not Config.FieldGuide then
		ctx.note(guideList, 0, "The Field Guide is not ready yet. Try again in a moment.", SOFT)
		return
	end
	local crops, pets, claimed = guide.crops or {}, guide.pets or {}, guide.claimed or {}
	local cropCount, petCount = countKeys(crops), countKeys(pets)
	local perCropTotal = #Config.Sizes * (#Config.Mutations + 1)
	local cropTotal = tonumber(guide.cropTotal) or (#Config.CropOrder * perCropTotal)
	ctx.note(guideList, 1, "Collect them all!", GOLD, true)
	ctx.note(guideList, 2, "Every new kind of crop (size and mutation count) and every new pet is one find.", SOFT)

	-- crops
	ctx.note(guideList, 10, string.format("Crops found: %d / %d", cropCount, cropTotal), WHITE, true)
	progressBar(guideList, 11, cropCount / math.max(1, cropTotal), Color3.fromRGB(120, 220, 140))
	local perCrop: { [string]: number } = {}
	for key in pairs(crops) do
		local cropId = string.match(tostring(key), "^([^|]+)")
		if cropId then
			perCrop[cropId] = (perCrop[cropId] or 0) + 1
		end
	end
	local lines = {}
	for _, cropId in ipairs(Config.CropOrder) do
		local crop = Config.Crops[cropId]
		table.insert(lines, string.format("%s %d / %d", crop and crop.displayName or cropId, perCrop[cropId] or 0, perCropTotal))
	end
	ctx.note(guideList, 12, table.concat(lines, "  ·  "), SOFT)
	local order = rewardRows(20, "crop", "different crops", Config.FieldGuide.cropRewards, cropCount, claimed)

	-- pets
	order += 10
	ctx.note(guideList, order, string.format("Pets found: %d / %d", petCount, countKeys(Config.Pets)), WHITE, true)
	progressBar(guideList, order + 1, petCount / math.max(1, countKeys(Config.Pets)), Color3.fromRGB(200, 150, 255))
	order += 1
	for _, id in ipairs(eggIds()) do
		local egg = Config.Eggs[id]
		local names = {}
		for _, o in ipairs(egg.odds) do
			local def = Config.GetPet(o.pet)
			table.insert(names, pets[o.pet] and (def and def.name or o.pet) or "???")
		end
		local found = eggFound(egg, pets)
		local key = "egg:" .. id
		local text = string.format("%s: %d / %d\n%s", egg.name, found, #egg.odds, table.concat(names, ", "))
		order += 1
		if claimed[key] then
			actionRow(guideList, order, "✔ " .. text, nil, nil, nil)
		elseif found >= #egg.odds then
			actionRow(guideList, order, text .. "\nAll found: " .. describeReward(Config.FieldGuide.eggSetReward), "Claim", GREEN, function()
				fire("Claim", "guide", key)
			end)
		else
			actionRow(guideList, order, text .. "\nFind them all: " .. describeReward(Config.FieldGuide.eggSetReward), nil, nil, nil)
		end
	end
	order = rewardRows(order, "pet", "different pets", Config.FieldGuide.petRewards, petCount, claimed)
	local claimedCount = countKeys(claimed)
	if claimedCount > 0 then
		ctx.note(guideList, order + 1, string.format("Rewards already claimed: %d", claimedCount), SOFT)
	end
end

------------------------------------------------------------------------------------------
-- Leaderboards (sent by the server in the Leaders remote)
------------------------------------------------------------------------------------------
local topsPanel: Frame
local topsList: ScrollingFrame
local topsButton: TextButton
local tops: any = nil
local topsVersion = 0
local topsWeek = true
local topsSignature = ""

local function escape(text: string): string
	return (string.gsub(string.gsub(string.gsub(text, "&", "&amp;"), "<", "&lt;"), ">", "&gt;"))
end

local function renderTops()
	local stats = type(state.social) == "table" and state.social.stats or nil
	local parts = { tostring(topsVersion), tostring(topsWeek) }
	local boards = Config.Leaderboards and Config.Leaderboards.boards or {}
	for _, b in ipairs(boards) do
		table.insert(parts, tostring(type(stats) == "table" and stats[b.id] or 0))
	end
	local signature = table.concat(parts, "|")
	if signature == topsSignature then
		return
	end
	topsSignature = signature
	ctx.clearList(topsList)
	ctx.note(topsList, 1, "See the best farmers!", GOLD, true)
	local pick = make("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, BUTTON_H), BackgroundTransparency = 1 }, topsList)
	local function tab(text: string, left: boolean, week: boolean)
		local b = make("TextButton", {
			AnchorPoint = Vector2.new(left and 0 or 1, 0),
			Position = UDim2.new(left and 0 or 1, 0, 0, 0),
			Size = UDim2.new(0.5, -3, 1, 0),
			BackgroundColor3 = topsWeek == week and BLUE or GREY,
			TextColor3 = WHITE,
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			Text = (topsWeek == week and "✔ " or "Show ") .. text,
		}, pick)
		ctx.corner(b, 8)
		b.Activated:Connect(function()
			if topsWeek ~= week then
				topsWeek = week
				renderTops()
			end
		end)
	end
	tab("this week", true, true)
	tab("all time", false, false)
	local available = type(tops) == "table" and tops.available ~= false
	local lists = type(tops) == "table" and type(tops.lists) == "table" and tops.lists or {}
	if not available then
		ctx.note(topsList, 3, "The leaderboards are not available right now. Your own scores are still counted.", SOFT)
	end
	for i, b in ipairs(boards) do
		local order = 10 + i * 3
		ctx.note(topsList, order, tostring(b.name), WHITE, true)
		local list = lists[b.id .. (topsWeek and "_week" or "_all")]
		local lines = {}
		if type(list) == "table" then
			for rank, entry in ipairs(list) do
				local name = tostring(entry.name)
				local line = string.format("%d. %s  %s", rank, escape(name), ctx.commas(tonumber(entry.value) or 0))
				if name == player.Name then
					line = "<b><font color='#ffd75a'>► " .. line .. " (you)</font></b>"
				end
				table.insert(lines, line)
			end
		end
		if #lines == 0 then
			table.insert(lines, available and "Nobody yet. Be the first!" or "No list right now.")
		end
		make("TextLabel", {
			LayoutOrder = order + 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			TextColor3 = SOFT,
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextWrapped = true,
			RichText = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = table.concat(lines, "\n"),
		}, topsList)
		if type(stats) == "table" and stats[b.id] ~= nil then
			ctx.note(topsList, order + 2, "Your score (all time): " .. ctx.commas(tonumber(stats[b.id]) or 0), Color3.fromRGB(140, 255, 160))
		end
	end
end

------------------------------------------------------------------------------------------
-- Farm panel: helpers on my farm (SUCCESS_PLAN A8, Stage 11)
------------------------------------------------------------------------------------------
local farmPanel: Frame
local farmList: ScrollingFrame
local farmButton: TextButton
local farmSignature = ""

local ROLE_ORDER = { "Visitor", "Helper", "Manager" }
local ROLE_ICON = { Visitor = "👀", Helper = "🌱", Manager = "🛡️" }
local ROLE_CAN = {
	Visitor = "may stay on the farm while its Ward is up",
	Helper = "may plant and pull crops there. The crops go to the owner",
	Manager = "may plant, pull crops, raise the Ward and invite Helpers there",
}

-- Farms where the server gave this player a role: "3:Helper,5:Visitor" -> { [3] = "Helper" }.
function M.RolesByPlot(): { [number]: string }
	local out: { [number]: string } = {}
	local text = player:GetAttribute("FarmRoles")
	if type(text) == "string" then
		for plot, role in string.gmatch(text, "(%d+):(%a+)") do
			local id = tonumber(plot)
			if id then
				out[id] = role
			end
		end
	end
	return out
end

local function lotById(plotId: number): Instance?
	local map = workspace:FindFirstChild("NightgardenMap")
	local district = map and map:FindFirstChild("CropFarmDistrict")
	if district then
		for _, lot in ipairs(district:GetChildren()) do
			if lot:GetAttribute("PlotId") == plotId then
				return lot
			end
		end
	end
	return nil
end

local function lotOwnerName(plotId: number): string
	local lot = lotById(plotId)
	local ownerId = lot and lot:GetAttribute("OwnerUserId")
	local owner = type(ownerId) == "number" and Players:GetPlayerByUserId(ownerId) or nil
	return owner and owner.DisplayName or ("Farm " .. plotId)
end

-- One player row: the role buttons (pictures first) and "Send away". `ownerUserId` is nil for
-- my own farm, or the farm I manage (a Manager may only pick Visitor or Helper there).
local function inviteRow(order: number, other: Player, currentRole: string?, ownerUserId: number?)
	local row = make("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, BUTTON_H + 34), BackgroundColor3 = ROW, BackgroundTransparency = 0.3 }, farmList)
	ctx.corner(row, 8)
	make("TextLabel", {
		Position = UDim2.new(0, 8, 0, 2),
		Size = UDim2.new(1, -16, 0, 24),
		BackgroundTransparency = 1,
		TextColor3 = WHITE,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = currentRole and string.format("%s is a %s. Change to:", other.DisplayName, currentRole) or string.format("Invite %s as:", other.DisplayName),
	}, row)
	local userId = other.UserId
	local choices = ownerUserId and { "Visitor", "Helper" } or ROLE_ORDER
	if ownerUserId and currentRole == "Manager" then
		choices = {} -- only the owner changes a Manager
	end
	local columns = #choices + 1
	for i, role in ipairs(choices) do
		local b = make("TextButton", {
			Position = UDim2.new((i - 1) / columns, 3, 0, 28),
			Size = UDim2.new(1 / columns, -6, 0, BUTTON_H),
			BackgroundColor3 = currentRole == role and AMBER or BLUE,
			TextColor3 = WHITE,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextWrapped = true,
			Text = (currentRole == role and "✔ " or ROLE_ICON[role] .. " ") .. role,
		}, row)
		ctx.corner(b, 8)
		b.Activated:Connect(function()
			fire("RoleAction", "invite", userId, role, ownerUserId)
			if ctx.lesson then
				ctx.lesson("helper") -- Glim, the first time: "They can help on your farm!"
			end
		end)
	end
	if ownerUserId == nil or currentRole ~= "Manager" then
		local away = make("TextButton", {
			Position = UDim2.new((columns - 1) / columns, 3, 0, 28),
			Size = UDim2.new(1 / columns, -6, 0, BUTTON_H),
			BackgroundColor3 = RED,
			TextColor3 = WHITE,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextWrapped = true,
			Text = "🚪 Send away",
		}, row)
		ctx.corner(away, 8)
		away.Activated:Connect(function()
			fire("RoleAction", "kick", userId, nil, ownerUserId)
		end)
	end
end

local function agoText(at: any): string
	local seconds = math.max(0, os.time() - (tonumber(at) or os.time()))
	if seconds < 60 then
		return "now"
	elseif seconds < 3600 then
		return string.format("%d min ago", seconds // 60)
	end
	return string.format("%d h ago", seconds // 3600)
end

local function validRoles(list: any): { any }
	local out: { any } = {}
	for _, r in ipairs(type(list) == "table" and list or {}) do
		if type(r) == "table" and type(r.userId) == "number" then
			table.insert(out, r)
		end
	end
	table.sort(out, function(a, b)
		return a.userId < b.userId
	end)
	return out
end

local function renderFarm()
	local snapshot = type(state.roles) == "table" and state.roles or {}
	local roles = validRoles(snapshot.roles)
	local others: { Player } = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then
			table.insert(others, p)
		end
	end
	table.sort(others, function(a, b)
		return a.UserId < b.UserId
	end)
	local away = type(snapshot.away) == "table" and snapshot.away or {}
	local log = type(snapshot.log) == "table" and snapshot.log or {}
	local helping = type(snapshot.helping) == "table" and snapshot.helping or {}
	local parts = { tostring(state.plotId), tostring(player:GetAttribute("FarmRoles")), tostring(snapshot.helpers) }
	local roleOf: { [number]: string } = {}
	for _, r in ipairs(roles) do
		roleOf[r.userId] = tostring(r.role)
		table.insert(parts, string.format("%d:%s:%s", r.userId, tostring(r.role), tostring(r.online)))
	end
	for _, p in ipairs(others) do
		table.insert(parts, tostring(p.UserId))
	end
	for _, a in ipairs(away) do
		table.insert(parts, string.format("away%s:%d", tostring(a.userId), math.ceil((tonumber(a.seconds) or 0) / 60)))
	end
	for _, line in ipairs(log) do
		table.insert(parts, tostring(line.text) .. agoText(line.at))
	end
	for _, h in ipairs(helping) do
		table.insert(parts, string.format("h%s:%s:%s", tostring(h.ownerId), tostring(h.role), tostring(h.helpers)))
		for _, r in ipairs(validRoles(h.roles)) do
			table.insert(parts, string.format("%d:%s:%s", r.userId, tostring(r.role), tostring(r.online)))
		end
	end
	local signature = table.concat(parts, "|")
	if signature == farmSignature then
		return
	end
	farmSignature = signature
	ctx.clearList(farmList)
	ctx.note(farmList, 1, "🤝 They can help on your farm!", GOLD, true)
	ctx.note(farmList, 2, "👀 Visitor: may stay when your Ward is up.\n🌱 Helper: also plants with your seeds and pulls crops into your bag.\n🛡️ Manager: also raises your Ward and invites Helpers.\nOnly you can spend your Coins, sell, buy, hatch or change pets.", SOFT)
	if state.plotId == nil then
		ctx.note(farmList, 3, "You need a farm on this server to invite helpers.", WHITE)
	else
		local maxHelpers = tonumber(snapshot.maxHelpers) or 4
		ctx.note(farmList, 10, string.format("Your crew: %d / %d helpers", tonumber(snapshot.helpers) or 0, maxHelpers), WHITE, true)
		if #roles == 0 then
			ctx.note(farmList, 11, "Nobody yet. Invite a player below. They must say yes.", SOFT)
		end
		for i, r in ipairs(roles) do
			local userId = r.userId
			actionRow(farmList, 11 + i, string.format("%s %s · %s%s", ROLE_ICON[tostring(r.role)] or "", tostring(r.name), tostring(r.role), r.online and "" or " (not here now)"), "Remove", RED, function()
				fire("RoleAction", "revoke", userId)
			end)
		end
		if #away > 0 then
			ctx.note(farmList, 60, "🚪 Sent away", WHITE, true)
			for i, a in ipairs(away) do
				local userId = tonumber(a.userId)
				actionRow(farmList, 60 + i, string.format("%s · %d min left", tostring(a.name), math.ceil((tonumber(a.seconds) or 0) / 60)), "Let back", BLUE, function()
					fire("RoleAction", "letback", userId)
				end)
			end
		end
		if #log > 0 then
			ctx.note(farmList, 80, "📜 What happened", WHITE, true)
			local lines = {}
			for _, line in ipairs(log) do
				table.insert(lines, string.format("%s (%s)", tostring(line.text), agoText(line.at)))
			end
			ctx.note(farmList, 81, table.concat(lines, "\n"), SOFT)
		end
		ctx.note(farmList, 100, "Players here", WHITE, true)
		if #others == 0 then
			ctx.note(farmList, 101, "Nobody else is here right now.", SOFT)
		end
		for i, p in ipairs(others) do
			inviteRow(101 + i, p, roleOf[p.UserId], nil)
		end
	end
	-- farms I help on: what I may do there, and a button to leave the crew
	if #helping > 0 then
		ctx.note(farmList, 300, "Farms you help on", WHITE, true)
		local order = 300
		for _, h in ipairs(helping) do
			local ownerId = tonumber(h.ownerId)
			local role = tostring(h.role)
			order += 1
			actionRow(farmList, order, string.format("%s %s's farm: you are a %s. You %s.", ROLE_ICON[role] or "", tostring(h.name), role, ROLE_CAN[role] or "have a role there"), "Leave", RED, function()
				fire("RoleAction", "quit", ownerId)
			end)
			if role == "Manager" and ownerId then
				-- a Manager looks after that farm's Helpers and Visitors
				order += 1
				ctx.note(farmList, order, string.format("%s's crew: %d / %d helpers", tostring(h.name), tonumber(h.helpers) or 0, tonumber(snapshot.maxHelpers) or 4), GOLD, true)
				local theirRole: { [number]: string } = {}
				for _, r in ipairs(validRoles(h.roles)) do
					theirRole[r.userId] = tostring(r.role)
					if r.userId ~= player.UserId then
						order += 1
						local userId = r.userId
						if r.role == "Manager" then
							ctx.note(farmList, order, string.format("%s %s · Manager", ROLE_ICON.Manager, tostring(r.name)), SOFT)
						else
							actionRow(farmList, order, string.format("%s %s · %s", ROLE_ICON[tostring(r.role)] or "", tostring(r.name), tostring(r.role)), "Remove", RED, function()
								fire("RoleAction", "revoke", userId, nil, ownerId)
							end)
						end
					end
				end
				for _, p in ipairs(others) do
					if p.UserId ~= ownerId then
						order += 1
						inviteRow(order, p, theirRole[p.UserId], ownerId)
					end
				end
			end
		end
	end
end

------------------------------------------------------------------------------------------
-- Stage 22: the Level panel. Shows the Level, what the next Level opens, the three trait cards
-- the server dealt (if any), the traits owned and the reset. Display only: the server keeps the
-- offer, checks the pick and takes the Coins.
------------------------------------------------------------------------------------------
local levelPanel: Frame
local levelList: ScrollingFrame
local levelButton: TextButton
local levelSignature = ""
local resetFrame: Frame
local resetText: TextLabel
local resetYes: TextButton
local resetNo: TextButton

local function traitValue(def: any, rank: number): string
	local v = def.ranks[math.clamp(rank, 1, #def.ranks)]
	if def.unit == "%" then
		return string.format("+%d%%", math.floor(v * 100 + 0.5))
	elseif def.unit == "-s" then
		return string.format("-%s s", tostring(v))
	end
	return string.format("+%s s", tostring(v))
end

local function rankOf(id: string): number
	local t = state.traits
	if type(t) == "table" and type(t.owned) == "table" then
		for _, o in ipairs(t.owned) do
			if o.id == id then
				return tonumber(o.rank) or 0
			end
		end
	end
	return 0
end

local function renderLevel()
	local t = state.traits
	local nu = state.nextUnlock
	local parts = { tostring(state.level), tostring(state.xp) }
	if type(t) == "table" then
		table.insert(parts, tostring(t.resetPrice))
		table.insert(parts, tostring(t.nextMilestone))
		if type(t.offer) == "table" then
			table.insert(parts, tostring(t.offer.level) .. ":" .. table.concat(t.offer.choices or {}, ","))
		end
		for _, o in ipairs(t.owned or {}) do
			table.insert(parts, tostring(o.id) .. tostring(o.rank))
		end
	end
	local signature = table.concat(parts, "|")
	if signature == levelSignature then
		return
	end
	levelSignature = signature
	ctx.clearList(levelList)
	local level = tonumber(state.level) or 1
	ctx.note(levelList, 1, string.format("Level %d", level), GOLD, true)
	if state.maxLevel then
		ctx.note(levelList, 2, "Top Level reached!", GOLD)
	else
		local need = math.max(1, tonumber(state.xpToNext) or 1)
		ctx.note(levelList, 2, string.format("XP: %s / %s", ctx.commas(tonumber(state.xp) or 0), ctx.commas(need)), SOFT)
		progressBar(levelList, 3, (tonumber(state.xp) or 0) / need, GOLD)
	end
	-- the trait cards first: they are the one thing to do here
	local order = 10
	if type(t) == "table" and type(t.offer) == "table" then
		ctx.note(levelList, order, string.format("🃏 Pick a power! (Level %d card)", tonumber(t.offer.level) or 0), GOLD, true)
		for i, id in ipairs(t.offer.choices or {}) do
			local def = Config.TraitCards.traits[id]
			if def then
				local rank = rankOf(id)
				local label = string.format("%s %s%s\n%s: %s", def.picture, def.name, rank > 0 and string.format(" (rank %d to %d)", rank, rank + 1) or " (new)", def.says, traitValue(def, rank + 1))
				actionRow(levelList, order + i, label, "Pick", GREEN, function()
					fire("Trait", "pick", i)
				end)
			end
		end
		order += 5
	end
	-- what the next Level opens
	if type(nu) == "table" and type(nu.items) == "table" then
		ctx.note(levelList, order, string.format("Next: Level %d opens", tonumber(nu.level) or 0), GOLD, true)
		for i, u in ipairs(nu.items) do
			ctx.note(levelList, order + i, string.format("%s %s%s", tostring(u.picture), tostring(u.text), u.soon and " (later)" or ""), u.soon and SOFT or WHITE)
		end
		order += 10
	end
	-- traits owned
	ctx.note(levelList, order, "Your traits", GOLD, true)
	local owned = type(t) == "table" and t.owned or {}
	if #owned == 0 then
		local first = Config.TraitCards.milestones[1]
		ctx.note(levelList, order + 1, if type(t) == "table" and type(t.offer) == "table" then "None yet. Pick your first card above." else string.format("None yet. Your first card comes at Level %d.", first), SOFT)
	end
	for i, o in ipairs(owned) do
		local def = Config.TraitCards.traits[o.id]
		if def then
			ctx.note(levelList, order + i, string.format("%s %s, rank %d of %d: %s", def.picture, def.name, o.rank, Config.TraitCards.maxRank, traitValue(def, o.rank)), WHITE)
		end
	end
	order += 20
	if type(t) == "table" and t.nextMilestone then
		ctx.note(levelList, order, string.format("Next trait card: Level %d.", t.nextMilestone), SOFT)
	end
	if #owned > 0 and type(t) == "table" then
		local price = tonumber(t.resetPrice) or 0
		actionRow(levelList, order + 1, price > 0 and string.format("Reset all traits: %s Coins", ctx.commas(price)) or "Reset all traits: free once", "Reset", RED, function()
			resetText.Text = price > 0 and string.format("Take back all your traits and pick again? It costs %s Coins.", ctx.commas(price))
				or "Take back all your traits and pick again? Your first reset is free."
			openModal(resetFrame, resetNo)
		end)
	end
	ctx.note(levelList, order + 2, "Traits never count in a 1v1 duel or the Arena.", SOFT)
end

local function levelHot(): boolean
	local t = state.traits
	return type(t) == "table" and type(t.offer) == "table"
end

local function buildReset()
	resetFrame, resetText, resetYes, resetNo = modal("TraitReset", 170, 40)
	resetYes.Text = "Reset"
	resetNo.Text = "Keep"
	resetYes.Activated:Connect(function()
		closeModal(resetFrame)
		fire("Trait", "reset")
	end)
	resetNo.Activated:Connect(function()
		closeModal(resetFrame)
	end)
end

------------------------------------------------------------------------------------------
-- Opening the four side panels by name
------------------------------------------------------------------------------------------
local function panelByName(name: string): (Frame?, (() -> ())?)
	if name == "Daily" then
		return dailyPanel, renderDaily
	elseif name == "Guide" then
		return guidePanel, renderGuide
	elseif name == "Farm" then
		return farmPanel, renderFarm
	elseif name == "Top" then
		return topsPanel, renderTops
	elseif name == "Level" then
		return levelPanel, renderLevel
	end
	return nil, nil
end

-- Opens or closes one of "Daily", "Guide", "Farm", "Top" (closing the other side panels).
function M.Toggle(name: string, open: boolean?)
	local frame, render = panelByName(name)
	if not frame or not render then
		return
	end
	if ctx.tutorialActive() and not frame.Visible then
		return -- one thing at a time: these open after the first-five-minutes guide
	end
	ctx.togglePanel(frame, open)
	if frame.Visible then
		render()
	end
end

------------------------------------------------------------------------------------------
-- Invite dialog: accept or decline a role on another player's farm. One at a time; it
-- closes by itself when the invite runs out.
------------------------------------------------------------------------------------------
local inviteFrame: Frame
local inviteText: TextLabel
local inviteYes: TextButton
local inviteNo: TextButton
local invites: { any } = {}
local currentInvite: any = nil

local function showNextInvite()
	currentInvite = nil
	if FightScreen.Fighting() then
		closeModal(inviteFrame)
		FightScreen.After("invite", function()
			if not currentInvite then
				showNextInvite()
			end
		end)
		return
	end
	while #invites > 0 do
		local nextOne = table.remove(invites, 1)
		if nextOne and nextOne.expires > os.clock() then
			currentInvite = nextOne
			break
		end
	end
	local inv = currentInvite
	if not inv then
		closeModal(inviteFrame)
		return
	end
	local asker = inv.by and string.format("%s (for %s's farm)", inv.by, inv.from) or inv.from
	inviteText.Text = string.format("%s %s invites you to be a %s on %s farm.\n\nAs a %s you %s.", ROLE_ICON[inv.role] or "🤝", asker, inv.role, inv.by and "that" or "their", inv.role, ROLE_CAN[inv.role] or "can help there")
	inviteNo.Text = "No thanks"
	openModal(inviteFrame, inviteYes)
	if ctx.lesson then
		ctx.lesson("blockInvites") -- Stage 23, the first time: "Don't want invites? Tap Block."
	end
end

-- true: accept; false: no thanks; "block": no thanks and no more invites from that farm
local function answerInvite(accept: boolean | string)
	local inv = currentInvite
	if inv then
		fire("RoleAnswer", inv.id, accept)
	end
	showNextInvite()
end

local function refreshInvite()
	local inv = currentInvite
	if not inv then
		return
	end
	local left = inv.expires - os.clock()
	if left <= 0 then
		showNextInvite() -- ran out: the server has dropped it too
	else
		inviteNo.Text = "No thanks (" .. mmss(left) .. ")"
	end
end

local function buildInvite()
	inviteFrame, inviteText, inviteYes, inviteNo = modal("RoleInvite", 280, 30)
	inviteYes.Text = "Accept"
	inviteNo.Text = "No thanks"
	-- Stage 23: a third, smaller button under the text: no more invites from that farm
	inviteText.Size = UDim2.new(1, -28, 1, -(BUTTON_H * 2 + 40))
	local block = make("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, -(BUTTON_H * 2 + 22)),
		Size = UDim2.new(1, -28, 0, BUTTON_H),
		BackgroundColor3 = GREY,
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		Text = "🚫 Block invites from this farm",
		ZIndex = 31,
	}, inviteFrame)
	ctx.corner(block, 8)
	inviteYes.Activated:Connect(function()
		answerInvite(true)
	end)
	inviteNo.Activated:Connect(function()
		answerInvite(false)
	end)
	block.Activated:Connect(function()
		answerInvite("block")
	end)
	listen("RoleInvite", function(inv: any)
		if type(inv) ~= "table" or type(inv.id) ~= "string" then
			return
		end
		if inv.gone == true then
			-- the server ended it (ran out, replaced, or the farm closed)
			for i = #invites, 1, -1 do
				if invites[i].id == inv.id then
					table.remove(invites, i)
				end
			end
			if currentInvite and currentInvite.id == inv.id then
				showNextInvite()
			end
			return
		end
		table.insert(invites, {
			id = inv.id,
			from = tostring(inv.from or "A player"),
			by = type(inv.by) == "string" and inv.by or nil,
			role = tostring(inv.role or "Helper"),
			expires = os.clock() + (tonumber(inv.seconds) or INVITE_SECONDS),
		})
		if FightScreen.Fighting() then
			ctx.floatText(tostring(inv.from or "A player") .. " invites you. Answer after the fight.", SOFT)
		end
		if not currentInvite then
			showNextInvite()
		end
	end)
	FightScreen.OnChange(function(fighting)
		if fighting and currentInvite then
			table.insert(invites, 1, currentInvite) -- back in line: the card must not cover the fight
			showNextInvite()
		end
	end)
end

------------------------------------------------------------------------------------------
-- "While you were away" card (Comeback remote), shown once after joining
------------------------------------------------------------------------------------------
local comebackShown = false

local function buildComeback()
	local frame, text, giftButton, closeButton = modal("Comeback", 260, 26)
	frame.Position = UDim2.fromScale(0.5, 0.42)
	giftButton.Text = "Open my gift"
	closeButton.Text = "Go farm!"
	closeButton.BackgroundColor3 = BLUE
	closeButton.Activated:Connect(function()
		closeModal(frame)
	end)
	giftButton.Activated:Connect(function()
		closeModal(frame)
		M.Toggle("Daily", true)
	end)
	local function show()
		openModal(frame, if giftButton.Visible then giftButton else closeButton)
	end
	FightScreen.OnChange(function(fighting)
		if fighting and frame.Visible then
			closeModal(frame)
			FightScreen.WhenCalm("comeback", show)
		end
	end)
	listen("Comeback", function(card: any)
		if comebackShown or type(card) ~= "table" then
			return
		end
		comebackShown = true
		local lines = { "Welcome back!" }
		local minutes = math.max(0, math.floor(tonumber(card.awayMinutes) or 0))
		if minutes >= 60 then
			table.insert(lines, string.format("You were away for %d h %d min.", minutes // 60, minutes % 60))
		elseif minutes > 0 then
			table.insert(lines, string.format("You were away for %d min.", minutes))
		end
		local ready = tonumber(card.ready) or 0
		if ready > 0 then
			table.insert(lines, string.format("%d crop%s ripe on your farm. Go pull %s!", ready, ready == 1 and " is" or "s are", ready == 1 and "it" or "them"))
		else
			table.insert(lines, "No crops are ripe yet. Plant some seeds!")
		end
		if type(card.best) == "string" and ready > 0 then
			table.insert(lines, string.format("Best one: %s (%s Coins each).", card.best, ctx.commas(tonumber(card.bestValue) or 0)))
		end
		if card.capped then
			table.insert(lines, string.format("Crops grow for up to %d hours while you are away.", (tonumber(Config.OfflineGrowthCapSeconds) or 28800) // 3600))
		end
		if card.dailyReady then
			table.insert(lines, "Your daily gift is waiting!")
		end
		text.Text = table.concat(lines, "\n")
		giftButton.Visible = card.dailyReady == true
		closeButton.Size = card.dailyReady and UDim2.new(0.5, -21, 0, BUTTON_H) or UDim2.new(1, -28, 0, BUTTON_H)
		FightScreen.WhenCalm("comeback", show)
	end)
end

------------------------------------------------------------------------------------------
-- Level 15 pet choice: pick one of three, then confirm. It is permanent (SUCCESS_PLAN B2).
------------------------------------------------------------------------------------------
local choiceFrame: Frame
local choiceTitle: TextLabel
local choiceOptions: { TextButton } = {}
local choiceBack: TextButton
local choiceConfirm: TextButton
local choicePet: any = nil
local choiceIndex = 0

-- What the server gets as the choice: the option number (1-3), which is what Pets.Choose
-- checks. (The PetAction handler also accepts the same number as text.)
local function choicePayload(index: number): any
	return index
end

local function showChoiceStep()
	local pet = choicePet
	if not pet then
		closeModal(choiceFrame)
		return
	end
	local options = type(pet.choices) == "table" and pet.choices or {}
	local confirming = choiceIndex >= 1 and options[choiceIndex] ~= nil
	for i, b in ipairs(choiceOptions) do
		b.Visible = not confirming and options[i] ~= nil
		b.Text = tostring(options[i] or "")
	end
	choiceConfirm.Visible = confirming
	if confirming then
		choiceTitle.Text = string.format("%s will get:\n“%s”\n\nThis is permanent. You can never change it.", tostring(pet.name), tostring(options[choiceIndex]))
		choiceTitle.Size = UDim2.new(1, -28, 1, -(BUTTON_H + 36))
		choiceBack.Text = "Go back"
	else
		choiceTitle.Text = string.format("%s is Level 15!\nPick one. It stays forever!", tostring(pet.name))
		choiceTitle.Size = UDim2.new(1, -28, 0, 56)
		choiceBack.Text = "Not now"
	end
end

-- Opens the choice for one pet from the pet list ({ id, name, choices }).
function M.OpenChoice(pet: any)
	if not choiceFrame or type(pet) ~= "table" or type(pet.choices) ~= "table" then
		return
	end
	choicePet = pet
	choiceIndex = 0
	showChoiceStep()
	openModal(choiceFrame, choiceOptions[1])
end

local function buildChoice()
	local z = 40
	choiceFrame = make("Frame", {
		Name = "PetChoice",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 420, 0, 340),
		BackgroundColor3 = Color3.fromRGB(30, 22, 40),
		Visible = false,
		Active = true, -- a click on the card is not a punch
		ZIndex = z,
	}, ctx.gui)
	UiKit.Window(choiceFrame, Color3.fromRGB(148, 88, 244))
	choiceTitle = make("TextLabel", {
		Position = UDim2.new(0, 14, 0, 10),
		Size = UDim2.new(1, -28, 0, 56),
		BackgroundTransparency = 1,
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBold,
		TextSize = 17,
		TextWrapped = true,
		Text = "",
		ZIndex = z + 1,
	}, choiceFrame)
	for i = 1, 3 do
		local b = make("TextButton", {
			Position = UDim2.new(0, 14, 0, 72 + (i - 1) * 66),
			Size = UDim2.new(1, -28, 0, 60),
			BackgroundColor3 = Color3.fromRGB(90, 60, 130),
			TextColor3 = WHITE,
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			TextWrapped = true,
			Text = "",
			ZIndex = z + 1,
		}, choiceFrame)
		ctx.corner(b, 8)
		b.Activated:Connect(function()
			choiceIndex = i
			showChoiceStep()
			if input() == "Gamepad" then
				GuiService.SelectedObject = choiceBack -- never land on "forever" by accident
			end
		end)
		choiceOptions[i] = b
	end
	local function bottom(label: string, left: boolean, color: Color3): TextButton
		local b = make("TextButton", {
			AnchorPoint = Vector2.new(left and 0 or 1, 0),
			Position = UDim2.new(left and 0 or 1, left and 14 or -14, 1, -(BUTTON_H + 12)),
			Size = UDim2.new(0.5, -21, 0, BUTTON_H),
			BackgroundColor3 = color,
			TextColor3 = WHITE,
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			TextWrapped = true,
			Text = label,
			ZIndex = z + 1,
		}, choiceFrame)
		ctx.corner(b, 8)
		return b
	end
	choiceConfirm = bottom("Yes, keep it forever", true, GREEN)
	choiceBack = bottom("Not now", false, RED)
	choiceConfirm.Visible = false
	choiceConfirm.Activated:Connect(function()
		local pet = choicePet
		local index = choiceIndex
		choicePet = nil
		choiceIndex = 0
		closeModal(choiceFrame)
		if pet and index >= 1 then
			fire("PetAction", "choose", pet.id, choicePayload(index))
		end
	end)
	choiceBack.Activated:Connect(function()
		if choiceIndex >= 1 then
			choiceIndex = 0
			showChoiceStep()
			if input() == "Gamepad" then
				GuiService.SelectedObject = choiceOptions[1]
			end
		else
			choicePet = nil
			closeModal(choiceFrame)
		end
	end)
end

------------------------------------------------------------------------------------------
-- Stage 14: the free fighter at Level 5. Two pictures, one tap. "Not now" asks again at the
-- next join (and the pet list keeps a button). The server gives the pet, once.
------------------------------------------------------------------------------------------
local fighterFrame: Frame
local fighterFirst: TextButton
local fighterAsked = false
local fighterRetry = false -- a check is already waiting for the hatch reveal to end

function M.OpenFighterChoice()
	if fighterFrame and state.fighterOffer == true then
		openModal(fighterFrame, fighterFirst)
	end
end

local function buildFighterChoice()
	local pop = UiKit.Popup("FighterChoice", 800, 540, Color3.fromRGB(74, 96, 240)) -- D-124: real pets that move
	fighterFrame = pop.root
	local window = pop.window
	UiKit.Text(window, "Pick your fighter!", 46, { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 56), TextXAlignment = Enum.TextXAlignment.Center }, true)
	UiKit.Sticker(window, "FREE", Color3.fromRGB(255, 200, 40), { Position = UDim2.new(1, -120, 0, -16), Rotation = 10 })
	local pictures = {}
	for i, species in ipairs(Config.FreeFighter.choices) do
		local def = Config.GetPet(species)
		local move = def and Config.Combat.petMoves[def.move]
		if def and move then
			local guard = def.role == "Guardian"
			local b, inside = UiKit.Card(window, if guard then Color3.fromRGB(72, 196, 84) else Color3.fromRGB(176, 96, 250), {
				Name = "Pick_" .. species,
				Position = UDim2.fromOffset(if i == 1 then 34 else 411, 84),
				Size = UDim2.fromOffset(355, 356),
			})
			local floor = UiKit.New("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 104), Size = UDim2.fromOffset(330, 330), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageColor3 = if guard then Color3.fromRGB(150, 255, 150) else Color3.fromRGB(220, 170, 255), ImageTransparency = 0.45 }, inside)
			local pic = UiKit.Picture(inside, { Size = UDim2.new(1, 0, 0, 206), ZIndex = 2 })
			UiKit.Text(inside, def.name, 27, { Position = UDim2.fromOffset(0, 204), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 }, true)
			UiKit.Text(inside, move.says, 20, { Position = UDim2.fromOffset(10, 242), Size = UDim2.new(1, -20, 0, 44), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
			UiKit.Text(inside, if guard then "Also guards your farm" else "Good for stealing", 18, { Position = UDim2.fromOffset(0, 288), TextColor3 = Color3.fromRGB(255, 226, 96), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
			local over, mood, turn = false, 0, 0
			UiKit.Lively(b, 1.05, function(on: boolean)
				over = on
			end)
			table.insert(pop.live, function(dt: number, t: number)
				mood += ((if over then 1 else 0) - mood) * math.min(1, dt * 8)
				turn += dt * (0.4 + mood * 2.4)
				floor.Rotation = t * 14
				pic.Pose(t + i, mood, CFrame.Angles(0, if over then math.sin(turn) * 0.8 else math.sin(turn) * 0.45, 0))
			end)
			table.insert(pictures, function()
				pic.Show("pet", species, { level = 2, angle = 0.4 })
			end)
			b.Activated:Connect(function()
				closeModal(fighterFrame)
				fire("PetAction", "freeFighter", species)
			end)
			fighterFirst = fighterFirst or b
		end
	end
	pop.opened = function()
		for _, show in ipairs(pictures) do
			show()
		end
	end
	UiKit.Button(window, "Not now", UiKit.GREY, { Name = "NotNow", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.fromOffset(220, 58) }, function()
		closeModal(fighterFrame)
	end)
	FightScreen.OnChange(function(fighting)
		if fighting and fighterFrame.Visible then
			closeModal(fighterFrame)
			FightScreen.WhenCalm("fighter", M.OpenFighterChoice)
		end
	end)
end

-- Offered once by itself per visit, when nothing else is going on (never near a fight or in
-- the test yard).
local function offerFighter()
	if state.fighterOffer ~= true then
		if fighterFrame.Visible then
			closeModal(fighterFrame)
		end
		return
	end
	if fighterAsked or ctx.tutorialActive() or player:GetAttribute("FarmRaided") == true then
		return
	end
	if not FightScreen.Calm() then
		FightScreen.WhenCalm("fighter", offerFighter)
		return
	end
	if type(ctx.revealing) == "function" and ctx.revealing() then
		-- a hatch reveal is showing: ask again once it has ended, never on top of it (D-111)
		if not fighterRetry then
			fighterRetry = true
			task.delay(1, function()
				fighterRetry = false
				offerFighter()
			end)
		end
		return
	end
	fighterAsked = true
	M.OpenFighterChoice()
end

------------------------------------------------------------------------------------------
-- Stage 14: "You are being raided!" The card shows what the Guardian does and three big
-- buttons: Defend (go home and fight), Roar (slow the thief), Haste (faster Guardian).
-- Everything on it comes from the server (Raid remote); a button only sends its name.
------------------------------------------------------------------------------------------
local raidCard: Frame
local raidText: TextLabel
local raidBar: Frame
local raidScale: UIScale
local raidSlim = false
local raidButtons: { [string]: TextButton } = {}
local raid: any = { on = false }
local RAID_KEYS = {
	defend = { key = Enum.KeyCode.N, pad = Enum.KeyCode.DPadLeft, name = "DEFEND", hint = "go home and fight", color = Color3.fromRGB(200, 55, 45) },
	roar = { key = Enum.KeyCode.Z, pad = Enum.KeyCode.DPadRight, name = "Roar", hint = "slows the thief", color = Color3.fromRGB(150, 95, 35) },
	haste = { key = Enum.KeyCode.X, pad = Enum.KeyCode.DPadDown, name = "Haste", hint = "faster Guardian", color = Color3.fromRGB(45, 110, 150) },
}
local PAD_NAMES = { defend = "D-pad left", roar = "D-pad right", haste = "D-pad down" }

local function secondsLeft(t: any): number
	return type(t) == "number" and t > 0 and math.max(0, t - workspace:GetServerTimeNow()) or 0
end

-- During a fight the card is one slim line under the enemy's bar: text left, buttons right.
local SLIM_TEXT = 190 -- width of the words (and of the Guardian's bar)
local RAID_PLACES = { defend = { 0, 10, 0.4 }, roar = { 0.4, 12, 0.3 }, haste = { 0.7, 8, 0.3 } }
local RAID_ORDER = { "defend", "roar", "haste" }
local function layoutRaid(slim: boolean)
	raidSlim = slim
	raidCard.Size = if slim then UDim2.fromOffset(536, 50) else UDim2.fromOffset(400, 126)
	raidCard.BackgroundTransparency = if slim then 0.3 else 0.1
	raidScale.Scale = if slim then math.clamp(ctx.gui.AbsoluteSize.X / 560, 0.5, 1) else 1
	raidText.Position = if slim then UDim2.fromOffset(10, 2) else UDim2.fromOffset(10, 6)
	raidText.Size = if slim then UDim2.fromOffset(SLIM_TEXT, 36) else UDim2.new(1, -20, 0, 42)
	raidText.TextSize = if slim then 14 else 16
	raidText.TextXAlignment = if slim then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	raidBar.Position = if slim then UDim2.fromOffset(10, 41) else UDim2.fromOffset(14, 50)
	for i, id in ipairs(RAID_ORDER) do
		local b, at = raidButtons[id], RAID_PLACES[id]
		if slim then
			b.Position = UDim2.fromOffset(SLIM_TEXT + 16 + (i - 1) * 110, 3)
			b.Size = UDim2.fromOffset(104, BUTTON_H)
			b.TextSize = 14
		else
			b.Position = UDim2.new(at[1], at[2], 0, 62)
			b.Size = UDim2.new(at[3], id == "defend" and -6 or -14, 0, 56)
			b.TextSize = id == "defend" and 16 or 13
		end
	end
end

local function refreshRaid()
	local on = raid.on == true
	-- the Fight 1v1 card, and then the duel itself, have the screen (DuelScreen)
	local choosing = player:GetAttribute("DuelOffer") == true or player:GetAttribute("InDuel") == true
	raidCard.Visible = on and not choosing
	if player:GetAttribute("FarmRaided") ~= on then
		player:SetAttribute("FarmRaided", on) -- on this device only: switches the fight controls on
	end
	if not on then
		return
	end
	local slim = FightScreen.Fighting()
	if slim ~= raidSlim then
		layoutRaid(slim)
	end
	local names = type(raid.thieves) == "table" and table.concat(raid.thieves, ", ") or ""
	local first = if names == "" then "The thief ran away!" elseif raid.carrying then names .. " has your crop!" else names .. " is raiding your farm!"
	local second: string
	local fighting = raid.status == "fighting"
	if fighting then
		second = string.format("%s is fighting: %d / %d health", tostring(raid.guardian), tonumber(raid.health) or 0, tonumber(raid.maxHealth) or 0)
	elseif raid.status == "resting" then
		local left = math.ceil(secondsLeft(raid.restUntil))
		second = left > 0 and string.format("Your Guardian rests for %d s", left) or "Your Guardian is coming!"
	else
		second = "No Guardian at home"
	end
	if slim then
		first = if names == "" then "The thief ran away!" elseif raid.carrying then names .. " has your crop!" else names .. " is raiding!"
		if fighting then
			second = string.format("%s %d / %d", tostring(raid.guardian), tonumber(raid.health) or 0, tonumber(raid.maxHealth) or 0)
		end
	end
	raidText.Text = first .. "\n" .. second
	raidBar.Visible = fighting
	local share = math.clamp((tonumber(raid.health) or 0) / math.max(1, tonumber(raid.maxHealth) or 1), 0, 1)
	raidBar.Size = if slim then UDim2.fromOffset(share * SLIM_TEXT, 5) else UDim2.new(share, -28, 0, 6)
	local kind = input()
	for id, b in pairs(raidButtons) do
		local def = RAID_KEYS[id]
		local wait = if id == "roar" then secondsLeft(raid.roarReadyAt) elseif id == "haste" then secondsLeft(raid.hasteReadyAt) else 0
		local usable = names ~= "" and wait <= 0 and (id == "defend" or fighting)
		local hint = def.hint
		if wait > 0 then
			hint = string.format("ready in %d s", math.ceil(wait))
		elseif id ~= "defend" and raid.status == "none" then
			hint = "needs a Guardian"
		elseif id == "defend" and raid.defended == true then
			hint = "you are home: hit!"
		end
		local key = if kind == "KeyboardAndMouse" then " [" .. def.key.Name .. "]" elseif kind == "Gamepad" then "\n" .. PAD_NAMES[id] else ""
		if slim then
			b.Text = if wait > 0 then string.format("%s\n%d s", def.name, math.ceil(wait)) else def.name .. key
		else
			b.Text = def.name .. key .. "\n" .. hint
		end
		b.BackgroundColor3 = usable and def.color or GREY
	end
end

local function buildRaid()
	raidCard = make("Frame", {
		Name = "RaidCard",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 104),
		Size = UDim2.new(0, 400, 0, 126),
		BackgroundColor3 = Color3.fromRGB(60, 20, 20),
		BackgroundTransparency = 0.1,
		Visible = false,
		Active = true, -- a click on the card is not a punch
		ZIndex = 6,
	}, ctx.gui)
	ctx.corner(raidCard, 10)
	make("UIStroke", { Color = Color3.fromRGB(255, 90, 80), Thickness = 2 }, raidCard)
	raidScale = make("UIScale", { Scale = 1 }, raidCard)
	raidText = make("TextLabel", {
		Position = UDim2.new(0, 10, 0, 6),
		Size = UDim2.new(1, -20, 0, 42),
		BackgroundTransparency = 1,
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextWrapped = true,
		Text = "",
		ZIndex = 7,
	}, raidCard)
	raidBar = make("Frame", { Position = UDim2.new(0, 14, 0, 50), Size = UDim2.new(1, -28, 0, 6), BackgroundColor3 = Color3.fromRGB(110, 220, 120), BorderSizePixel = 0, ZIndex = 7 }, raidCard)
	for _, id in ipairs(RAID_ORDER) do
		local b = make("TextButton", {
			Name = id,
			BackgroundColor3 = RAID_KEYS[id].color,
			TextColor3 = WHITE,
			Font = Enum.Font.GothamBold,
			TextWrapped = true,
			Text = "",
			ZIndex = 7,
		}, raidCard)
		ctx.corner(b, 8)
		b.Activated:Connect(function()
			fire("Raid", id)
		end)
		raidButtons[id] = b
	end
	layoutRaid(false)
	player:GetAttributeChangedSignal("DuelOffer"):Connect(refreshRaid)
	player:GetAttributeChangedSignal("InDuel"):Connect(refreshRaid)
	UserInputService.InputBegan:Connect(function(inputObject: InputObject, processed: boolean)
		if processed or raid.on ~= true or not raidCard.Visible then
			return
		end
		for id, def in pairs(RAID_KEYS) do
			if inputObject.KeyCode == def.key or inputObject.KeyCode == def.pad then
				fire("Raid", id)
			end
		end
	end)
	listen("Raid", function(r: any)
		if type(r) ~= "table" then
			return
		end
		local began = r.on == true and raid.on ~= true
		raid = r
		if began and fighterFrame.Visible then
			closeModal(fighterFrame) -- the raid comes first; the choice is offered again afterwards
			fighterAsked = false
		end
		refreshRaid()
		if began and type(ctx.lesson) == "function" then
			ctx.lesson("defend")
		end
	end)
end

------------------------------------------------------------------------------------------
-- Ward button (SUCCESS_PLAN A6): the owner's shield. Times come from the snapshot `ward`.
------------------------------------------------------------------------------------------
local wardButton: TextButton

-- Same rule as the server (Steal.RaiseWard): a managed farm I stand on comes first; with no
-- farm of my own, any managed farm.
local function managedPlot(own: boolean): number?
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local fallback: number? = nil
	for plotId, role in pairs(M.RolesByPlot()) do
		if role == "Manager" then
			local lot = lotById(plotId)
			local soil = lot and lot:FindFirstChild("Starter_60x60", true)
			if hrp and soil and soil:IsA("BasePart") then
				local d = (hrp.Position - soil.Position) * Vector3.new(1, 0, 1)
				if d.Magnitude <= (Config.Steal and Config.Steal.homeRadius or 40) + 15 then
					return plotId
				end
			end
			fallback = fallback or plotId
		end
	end
	return (not own) and fallback or nil
end

local function refreshWard()
	if not wardButton then
		return
	end
	local S = Config.Steal
	local level = tonumber(state.level) or 0
	local own = state.plotId ~= nil
	local managed = managedPlot(own)
	-- nothing can be stolen before Config.Steal.minLevel, so the Ward appears from then on
	local show = S ~= nil and not ctx.tutorialActive() and ((own and level >= S.minLevel) or managed ~= nil)
	wardButton.Visible = show
	if not show then
		return
	end
	local gone = os.clock() - stateAt
	local w = type(state.ward) == "table" and state.ward or {}
	local up = math.max(0, (tonumber(w.wardLeft) or 0) - gone)
	local readyIn = math.max(0, (tonumber(w.wardReadyIn) or 0) - gone)
	local protected = math.max(0, (tonumber(w.protectedLeft) or 0) - gone)
	if managed then
		-- a Manager without a farm of their own: only the "up" time is known (lot attribute)
		local lot = lotById(managed)
		local untilTime = lot and lot:GetAttribute("WardUntil")
		up = type(untilTime) == "number" and math.max(0, untilTime - workspace:GetServerTimeNow()) or 0
		readyIn, protected = 0, 0
	end
	local key = input() == "KeyboardAndMouse" and " [V]" or ""
	local text: string
	if up > 0 then
		text = "Ward is UP: nobody gets in · " .. mmss(up)
		wardButton.BackgroundColor3 = Color3.fromRGB(40, 150, 200)
	elseif readyIn > 0 then
		text = "Ward is recharging · " .. mmss(readyIn)
		wardButton.BackgroundColor3 = GREY
	else
		text = string.format("Raise Ward: shield %s for %d s%s", managed and (lotOwnerName(managed) .. "'s farm") or "your farm", S.wardSeconds, key)
		wardButton.BackgroundColor3 = BLUE
	end
	if protected > 0 then
		text ..= "\nFarm protected from thieves · " .. mmss(protected)
	end
	wardButton.Text = text
end

function M.Ward()
	if wardButton and wardButton.Visible then
		fire("Ward")
	end
end

local function buildWard()
	wardButton = make("TextButton", {
		Name = "Ward",
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, BUTTON_H + 4),
		BackgroundColor3 = BLUE,
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextWrapped = true,
		Text = "Raise Ward",
		Visible = false,
	}, ctx.menu)
	ctx.corner(wardButton, 8)
	wardButton.Activated:Connect(function()
		M.Ward()
	end)
end

------------------------------------------------------------------------------------------
-- Strike (SUCCESS_PLAN A6): one hit makes a carrier drop the stolen crop. Shown and active
-- only while a player who carries a stolen crop is within Config.Steal.strikeRange.
------------------------------------------------------------------------------------------
local strikeButton: TextButton
local strikeCorner: UICorner
local strikeNear = false
local lastStrike = 0
local strikeHandedOff = false -- Stage 13: the combat module (Combat/CombatInput) owns the strike input

-- On a phone the combat HUD shows its own big HIT button, so this one stays hidden there
-- once the strike input is handed off. On keyboard and controller it stays as the hint line,
-- except during a fight: the fight HUD has its own Hit slot in that place.
local function showStrike()
	if strikeButton then
		strikeButton.Visible = strikeNear and not (strikeHandedOff and (input() == "Touch" or FightScreen.Fighting()))
	end
end

local function layoutStrike()
	if not strikeButton then
		return
	end
	showStrike()
	local kind = input()
	if kind == "Touch" then
		strikeButton.AnchorPoint = Vector2.new(1, 1)
		strikeButton.Position = UDim2.new(1, -24, 1, -240) -- above the jump button
		strikeButton.Size = UDim2.new(0, 112, 0, 112)
		strikeButton.TextSize = 20
		strikeButton.Text = "HIT\nthe thief!"
		strikeCorner.CornerRadius = UDim.new(0.5, 0)
	else
		strikeButton.AnchorPoint = Vector2.new(0.5, 1)
		strikeButton.Position = UDim2.new(0.5, 0, 1, -84) -- above the seed bar
		strikeButton.Size = UDim2.new(0, 280, 0, 48)
		strikeButton.TextSize = 18
		strikeButton.Text = kind == "Gamepad" and "RT: hit the thief!" or "Click: hit the thief!"
		strikeCorner.CornerRadius = UDim.new(0, 10)
	end
end

-- STRIKE INPUT. Since Stage 13 the combat module owns it (Combat/CombatInput: click, RT,
-- the phone HIT button, hold to keep hitting). It calls M.HandOffStrike() when it starts,
-- and from then on the listeners below do nothing: there is ONE strike input, not two.
-- They only remain as the fallback for a server without the Combat remote, where the old
-- Strike remote is used. The server decides whether the hit lands; nothing is sent with it.
local function bindStrikeInput()
	local function strike()
		if strikeHandedOff then
			return
		end
		local limit = Config.RateLimits and Config.RateLimits.strike or 0.35
		if not strikeNear or os.clock() - lastStrike < limit then
			return
		end
		lastStrike = os.clock()
		fire("Strike")
	end
	strikeButton.Activated:Connect(function()
		strike()
	end)
	UserInputService.InputBegan:Connect(function(inputObject: InputObject, processed: boolean)
		if processed then
			return
		end
		if inputObject.UserInputType == Enum.UserInputType.MouseButton1 or inputObject.KeyCode == Enum.KeyCode.ButtonR2 then
			strike()
		end
	end)
end

-- Called once by the combat module. It gets this button (to bind it to its own Strike
-- action) and the "is a thief close?" check, and this file stops sending strikes itself.
function M.HandOffStrike(): { button: TextButton?, isNear: () -> boolean }
	strikeHandedOff = true
	showStrike()
	return {
		button = strikeButton,
		isNear = function(): boolean
			return strikeNear
		end,
	}
end

local function buildStrike()
	strikeButton = make("TextButton", {
		Name = "Strike",
		BackgroundColor3 = Color3.fromRGB(210, 60, 60),
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		TextWrapped = true,
		Text = "",
		Visible = false,
		ZIndex = 5,
	}, ctx.gui)
	strikeCorner = make("UICorner", { CornerRadius = UDim.new(0, 10) }, strikeButton)
	make("UIStroke", { Color = WHITE, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, strikeButton)
	layoutStrike()
	bindStrikeInput()
end

------------------------------------------------------------------------------------------
-- Thief beam, revenge marker and the alert line. Checked 5 times a second (no per-frame work).
------------------------------------------------------------------------------------------
local alertLabel: TextLabel
local lastAlert = ""

-- Top of the screen. In a fight the enemy's bar is there, so these two lines go under it.
local function placeTop()
	local fighting = FightScreen.Fighting()
	alertLabel.Position = UDim2.new(0.5, 0, 0, fighting and 66 or 48)
	alertLabel.Size = UDim2.fromOffset(0, fighting and 28 or 44)
	alertLabel.TextSize = fighting and 14 or 16
	raidCard.Position = UDim2.new(0.5, 0, 0, if not fighting then 104 elseif alertLabel.Visible then 100 else 66)
end

type Chase = { beam: Beam, from: Attachment, to: Attachment }
local chases: { [Player]: Chase } = {}

local function rootOf(p: Player): BasePart?
	local character = p.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function dropChase(thief: Player)
	local c = chases[thief]
	if c then
		c.beam:Destroy()
		c.from:Destroy()
		c.to:Destroy()
		chases[thief] = nil
	end
end

-- A red beam from me to the player who carries a crop from my farm. Rebuilt if either of us
-- respawned (the old attachments went with the old character).
local function updateChase(thief: Player, myRoot: BasePart, thiefRoot: BasePart)
	local c = chases[thief]
	if c and (c.from.Parent ~= myRoot or c.to.Parent ~= thiefRoot or c.beam.Parent ~= myRoot) then
		dropChase(thief)
		c = nil
	end
	if not c then
		local from = make("Attachment", { Name = "ThiefBeamFrom" }, myRoot)
		local to = make("Attachment", { Name = "ThiefBeamTo" }, thiefRoot)
		local beam = make("Beam", {
			Name = "ThiefBeam",
			Color = ColorSequence.new(Color3.fromRGB(255, 70, 70)),
			Transparency = NumberSequence.new(0.15, 0.4),
			Width0 = 1.4,
			Width1 = 1.4,
			FaceCamera = true,
			LightEmission = 1,
			Segments = 1,
			Attachment0 = from,
			Attachment1 = to,
		}, myRoot)
		chases[thief] = { beam = beam, from = from, to = to }
	end
end

local revengeGui: BillboardGui? = nil
local revengeLabel: TextLabel? = nil

-- The thief's farm is marked for me while RevengeUntil runs. Returns the alert text, if any.
local function updateRevenge(): string?
	local plot = player:GetAttribute("RevengePlot")
	local untilTime = player:GetAttribute("RevengeUntil")
	local left = type(untilTime) == "number" and untilTime - workspace:GetServerTimeNow() or 0
	local soil: BasePart? = nil
	local ownerName = "The thief"
	if left > 0 and type(plot) == "number" then
		local lot = lotById(plot)
		local ownerId = lot and lot:GetAttribute("OwnerUserId")
		local found = lot and lot:FindFirstChild("Starter_60x60", true)
		if type(ownerId) == "number" and ownerId ~= player.UserId and found and found:IsA("BasePart") then
			soil = found
			local owner = Players:GetPlayerByUserId(ownerId)
			if owner then
				ownerName = owner.DisplayName
			end
		end
	end
	if not soil then
		if revengeGui then
			revengeGui.Enabled = false
		end
		return nil
	end
	local gui = revengeGui
	if not gui or gui.Parent == nil then
		local made = make("BillboardGui", {
			Name = "RevengeMarker",
			Size = UDim2.fromOffset(220, 60),
			StudsOffset = Vector3.new(0, 18, 0),
			AlwaysOnTop = true,
			LightInfluence = 0,
			ResetOnSpawn = false,
		}, ctx.gui.Parent)
		local label = make("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(150, 40, 40),
			BackgroundTransparency = 0.2,
			TextColor3 = WHITE,
			Font = Enum.Font.GothamBold,
			TextSize = 18,
			TextWrapped = true,
			Text = "",
		}, made)
		ctx.corner(label, 10)
		revengeGui, revengeLabel = made, label
		gui = made
	end
	local shown = gui :: BillboardGui
	shown.Adornee = soil
	shown.Enabled = true
	local label = revengeLabel
	if label then
		label.Text = "Steal it back!\n" .. mmss(left)
	end
	return string.format("Steal it back! %s's farm is marked · %s", ownerName, mmss(left))
end

local function watchWorld()
	local myRoot = rootOf(player)
	local range = Config.Steal and Config.Steal.strikeRange or 9
	local near = false
	local thiefName: string? = nil
	local seen: { [Player]: boolean } = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then
			local from = p:GetAttribute("CarryingFrom")
			if from ~= nil then
				local r = rootOf(p)
				if r and myRoot then
					if (r.Position - myRoot.Position).Magnitude <= range then
						near = true
					end
					if from == player.UserId then
						updateChase(p, myRoot, r)
						seen[p] = true
					end
				end
				if from == player.UserId then
					thiefName = if p:GetAttribute("UnknownRaider") then "An unknown raider" else p.DisplayName
				end
			end
		end
	end
	for thief in pairs(chases) do
		if not seen[thief] then
			dropChase(thief)
		end
	end
	if near ~= strikeNear then
		strikeNear = near
		showStrike()
	end
	local revenge = updateRevenge()
	local alert = ""
	if player:GetAttribute("CarryingFrom") ~= nil then
		alert = "You carry a stolen crop! Run to your own farm.\nIf you get knocked down, you drop it."
	elseif thiefName then
		alert = string.format("Thief! %s has your crop!\nFollow the red light and knock them down.", thiefName)
	elseif revenge then
		alert = revenge
	end
	if FightScreen.Fighting() then
		-- one short line; the slim raid card already names the thief, and revenge can wait
		if player:GetAttribute("CarryingFrom") ~= nil then
			alert = "You carry a stolen crop! Run home!"
		elseif thiefName and raid.on ~= true then
			alert = string.format("Thief! %s has your crop!", thiefName)
		else
			alert = ""
		end
	end
	if alert ~= lastAlert then
		lastAlert = alert
		alertLabel.Text = alert
		alertLabel.Visible = alert ~= ""
	end
	placeTop()
end

local function buildAlert()
	alertLabel = make("TextLabel", {
		Name = "StealAlert",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 48),
		Size = UDim2.new(0, 0, 0, 44),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Color3.fromRGB(150, 40, 40),
		BackgroundTransparency = 0.15,
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		Text = "",
		Visible = false,
		ZIndex = 5,
	}, ctx.gui)
	ctx.corner(alertLabel, 10)
	make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, alertLabel)
end

------------------------------------------------------------------------------------------
-- Menu buttons and the API used by the main client script
------------------------------------------------------------------------------------------
local function refreshMenu()
	if not dailyButton then
		return
	end
	local menu = ctx.topMenu
	-- one thing at a time: these wait until the first-five-minutes guide is over
	local show = not ctx.tutorialActive()
	for _, id in ipairs({ "daily", "guide", "farmcrew", "top", "level" }) do
		menu.SetShown(id, show)
	end
	local levelOn = levelHot()
	menu.SetCaption("level", string.format("Lv %d", tonumber(state.level) or 1))
	menu.SetHot("level", levelOn, if levelOn then "Pick a power card!" else nil)
	local dailyHot, guideHot = dailyClaimable(), guideClaimable()
	menu.SetHot("daily", dailyHot, if dailyHot then "Claim your gift!" else nil)
	menu.SetHot("guide", guideHot, if guideHot then "Claim a reward!" else nil)
end

local function renderVisible()
	for _, name in ipairs({ "Daily", "Guide", "Farm", "Top", "Level" }) do
		local frame, render = panelByName(name)
		if frame and render and frame.Visible then
			render()
		end
	end
end

-- The device changed (for example a controller was picked up): new labels and layout.
function M.OnInput()
	if not ctx then
		return
	end
	refreshMenu()
	refreshWard()
	layoutStrike()
	refreshRaid()
end

function M.OnState(s: any)
	state = s
	stateAt = os.clock()
	if not ctx then
		return
	end
	refreshMenu()
	refreshWard()
	renderVisible()
	offerFighter()
end

function M.Init(c: any)
	ctx = c
	-- Stage 23: the first time this player joins a farm crew as Helper or Manager
	player:GetAttributeChangedSignal("FarmRoles"):Connect(function()
		for _, role in pairs(M.RolesByPlot()) do
			if (role == "Helper" or role == "Manager") and ctx.lesson then
				ctx.lesson("crew") -- "Plant and pull for your friend!"
				break
			end
		end
	end)
	dailyPanel, dailyList = ctx.sidePanel("Daily", "Daily gift and jobs", Color3.fromRGB(34, 30, 20), 360)
	guidePanel, guideList = ctx.sidePanel("FieldGuide", "Field Guide", Color3.fromRGB(20, 34, 28), 360)
	farmPanel, farmList = ctx.sidePanel("FarmHelpers", "Friends on your farm", Color3.fromRGB(20, 28, 38), 360)
	topsPanel, topsList = ctx.sidePanel("Leaderboards", "Leaderboards", Color3.fromRGB(30, 24, 38), 360)
	levelPanel, levelList = ctx.sidePanel("LevelPanel", "Level and traits", Color3.fromRGB(38, 32, 18), 400)
	-- Stage 24A (D-113): tiles of the top-left menu. Level is in the row; the rest in "More".
	levelButton = ctx.topButton({ id = "level", icon = "⭐", label = "Level", tip = "Level and powers", key = Enum.KeyCode.K, order = 7, onClick = function()
		M.Toggle("Level")
	end })
	dailyButton = ctx.topButton({ id = "daily", icon = "🎁", label = "Daily gift", tip = "Daily gift and jobs", key = Enum.KeyCode.T, more = true, order = 10, onClick = function()
		M.Toggle("Daily")
	end })
	guideButton = ctx.topButton({ id = "guide", icon = "📖", label = "Field Guide", tip = "Field Guide", key = Enum.KeyCode.B, more = true, order = 20, onClick = function()
		M.Toggle("Guide")
	end })
	farmButton = ctx.topButton({ id = "farmcrew", icon = "🤝", label = "Friends", tip = "Friends on my farm", key = Enum.KeyCode.H, more = true, order = 30, onClick = function()
		M.Toggle("Farm")
	end })
	topsButton = ctx.topButton({ id = "top", icon = "🏆", label = "Top players", tip = "Best farmers", key = Enum.KeyCode.L, more = true, order = 40, onClick = function()
		M.Toggle("Top")
	end })
	buildWard()
	buildStrike()
	buildAlert()
	buildInvite()
	buildComeback()
	buildChoice()
	buildFighterChoice()
	buildRaid()
	buildReset()
	FightScreen.OnChange(function()
		showStrike()
		refreshRaid()
		watchWorld()
	end)
	listen("Leaders", function(payload: any)
		if type(payload) == "table" then
			tops = payload
			topsVersion += 1
			if topsPanel.Visible then
				renderTops()
			end
		end
	end)
	refreshMenu()
	-- One light loop: the world check 5 times a second, the countdown texts once a second.
	task.spawn(function()
		local n = 0
		local warned = false -- report a fault once, not five times a second
		while true do
			local ok, err = pcall(watchWorld)
			if not ok and not warned then
				warned = true
				warn("[Panels] world check failed: " .. tostring(err))
			end
			n += 1
			if n % 5 == 0 then
				local okSlow, errSlow = pcall(function()
					refreshWard()
					refreshInvite()
					if raid.on == true then
						refreshRaid() -- the waiting times count down
					end
					if dailyPanel.Visible then
						refreshDailyTimers()
					end
					if farmPanel.Visible then
						renderFarm() -- players join and leave between state updates
					end
				end)
				if not okSlow and not warned then
					warned = true
					warn("[Panels] refresh failed: " .. tostring(errSlow))
				end
			end
			task.wait(TICK)
		end
	end)
end

return M
