--!nonstrict
-- D-137: the seeds you can take in your hand: at most 5 small places at the bottom of the screen while
-- you are on your own farm. Keys 5 to 9, a tap, or D-pad left and right. The lit one is in your hand;
-- pressing it again puts it away. The server decides what you hold (Economy.Hold).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Here = script.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local FarmLand = require(Shared:WaitForChild("FarmLand")) :: any
local SettingRemote = Shared:WaitForChild("Remotes"):WaitForChild("SetSetting") :: RemoteEvent
local UiKit = require(Here:WaitForChild("UiKit")) :: any
local Sounds = require(Here:WaitForChild("Sounds")) :: any
local FightScreen = require(Here:WaitForChild("Combat"):WaitForChild("FightScreen")) :: any

local M = {}
local player = Players.LocalPlayer
local new, Text = UiKit.New, UiKit.Text
local PLACES, SLOT, KEYS = 5, 54, { Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine }
local ctx: any = nil
local bar: Frame
local hint: TextLabel
local slots: { any } = {}
local state: any = {}
local held: string? = nil
local digging = false -- the shovel is in the hand (D-152)
local shovel: any = nil
local pressedAt = -99 -- a state sent before the last press must not undo it
local atFarm = false
local listeners: { () -> () } = {}

-- each crop's own colour, strong enough for a card
function M.Color(cropId: string): Color3
	if cropId == "Moonpepper" then
		return Color3.fromRGB(132, 150, 236)
	end
	return UiKit.Vivid(Config.Crops[cropId].matureColor)
end

function M.Count(cropId: string?): number
	return cropId and (state.seeds or {})[cropId] or 0
end

-- The seed in your hand and how many of it you have.
function M.Held(): (string?, number)
	return held, M.Count(held)
end

function M.Shovel(): boolean
	return digging and bar ~= nil and bar.Visible
end

function M.Seeds(): { [string]: number }
	return state.seeds or {}
end

-- Runs `f` when the seeds or the hand change.
function M.OnChange(f: () -> ())
	table.insert(listeners, f)
end

local function usable(): boolean
	return bar ~= nil and bar.Visible and not FightScreen.Fighting() and player:GetAttribute("HatchScene") == nil
end

local function draw()
	if not bar then
		return
	end
	local list = state.seedBar or {}
	local keys = ctx.preferredInput() == "KeyboardAndMouse"
	for i, s in ipairs(slots) do
		local id = list[i]
		local n = M.Count(id)
		s.button.Visible = id ~= nil and n > 0
		if s.button.Visible then
			local on = held == id
			s.pic.Show(id, nil, { zoom = 1.4 })
			s.count.Text = if n > 999 then "999+" else tostring(n)
			s.face.BackgroundColor3 = if on then M.Color(id) else UiKit.CARD
			UiKit.Choose(s.b, on)
			s.key.Visible = keys
			UiKit.Tween(s.lift, 0.12, { PaddingBottom = UDim.new(0, if on then 6 else 0) })
		end
	end
	hint.Visible = held == nil and not digging and #list > 0
	-- the shovel comes a little later, so a new player sees only seeds
	shovel.button.Visible = (state.level or 1) >= 3
	shovel.face.BackgroundColor3 = if digging then UiKit.RED else UiKit.CARD
	UiKit.Choose(shovel.b, digging)
	shovel.key.Visible = keys
	UiKit.Tween(shovel.lift, 0.12, { PaddingBottom = UDim.new(0, if digging then 6 else 0) })
	bar.Visible = (#list > 0 or shovel.button.Visible) and atFarm and player:GetAttribute("PanelOpen") ~= true and player:GetAttribute("CarryingFrom") == nil and player:GetAttribute("AttackBar") ~= true -- (the pet's attacks have this place in a fight)
end

-- Takes this seed in the hand; nil or the one you hold: puts it away.
function M.Take(cropId: string?)
	if cropId == held then
		cropId = nil
	end
	if cropId and M.Count(cropId) < 1 then
		return
	end
	held, pressedAt = cropId, os.clock()
	if cropId then
		digging = false
		player:SetAttribute("Shovel", nil)
	end
	Sounds.Play("pop", if cropId then 1.2 else 0.9, 0.3)
	SettingRemote:FireServer("plantSeed", cropId or "")
	draw()
	for _, f in ipairs(listeners) do
		f()
	end
end

-- Takes the shovel, or puts it away.
function M.TakeShovel()
	if not digging and held then
		M.Take(nil) -- one thing in the hand at a time
	end
	digging = not digging
	player:SetAttribute("Shovel", if digging then true else nil) -- only this screen: the other prompts wait
	Sounds.Play("pop", if digging then 0.8 else 0.7, 0.3)
	draw()
end

local function step(by: number)
	local list = state.seedBar or {}
	if #list > 0 then
		local at = held and table.find(list, held)
		local id = list[if at then (at - 1 + by) % #list + 1 else (if by > 0 then 1 else #list)]
		if id ~= held then
			M.Take(id)
		end
	end
end

local function place(i: number): any
	local holder = new("Frame", { Name = "Place" .. i, LayoutOrder = i, Size = UDim2.fromOffset(SLOT, SLOT + 6), BackgroundTransparency = 1 }, bar)
	local lift = new("UIPadding", {}, holder)
	local b = new("TextButton", { Name = "Seed", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(SLOT, SLOT), BackgroundColor3 = UiKit.INK }, holder)
	UiKit.Round(b, 15)
	local face = new("Frame", { Name = "Face", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -9) }, b)
	UiKit.Plate(face, UiKit.CARD, 12)
	local pic = UiKit.CropPicture(face, { Position = UDim2.fromOffset(1, -3), Size = UDim2.new(1, -2, 1, 0) })
	local count = Text(b, "", 20, { Name = "Count", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -5, 1, -2), Size = UDim2.fromOffset(46, 20), TextXAlignment = Enum.TextXAlignment.Right }, true)
	local key = Text(b, tostring(i + 4), 15, { Name = "Key", Position = UDim2.fromOffset(6, 3), Size = UDim2.fromOffset(16, 15), TextColor3 = UiKit.SOFT })
	UiKit.Lively(b, 1.06)
	b.Activated:Connect(function()
		local id = (state.seedBar or {})[i]
		if id then
			M.Take(id)
		end
	end)
	-- `button`: what is shown and hidden
	return { button = holder, b = b, lift = lift, face = face, pic = pic, count = count, key = key }
end

local function look()
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local lot = ctx.myLot()
	local at = root ~= nil and lot ~= nil and FarmLand.Outside(lot, root.Position) < 6
	if at ~= atFarm then
		atFarm = at
		draw()
	end
end

-- c = { gui, preferredInput, myLot }
function M.Init(c: any)
	ctx = c
	bar = new("Frame", { Name = "SeedBar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(0, 0, 0, SLOT + 6), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Visible = false }, ctx.gui)
	bar:SetAttribute("Skip", true)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, bar)
	for i = 1, PLACES do
		slots[i] = place(i)
	end
	shovel = place(PLACES + 1)
	shovel.button.Name = "ShovelPlace"
	shovel.key.Text, shovel.count.Text = "0", ""
	local turned = new("Frame", { Name = "Drawing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 44), Rotation = 38, BackgroundTransparency = 1 }, shovel.face)
	for _, d in ipairs({ -- { colour, x, y, width, height, corner }: grip, stick, blade
		{ Color3.fromRGB(255, 92, 84), 4, 0, 12, 6, 3 },
		{ Color3.fromRGB(196, 128, 72), 7.5, 5, 5, 20, 2 },
		{ Color3.fromRGB(214, 224, 240), 2, 23, 16, 18, 6 },
	}) do
		local f = new("Frame", { Position = UDim2.fromOffset(d[2], d[3]), Size = UDim2.fromOffset(d[4], d[5]), BackgroundColor3 = d[1], BorderSizePixel = 0 }, turned)
		UiKit.Round(f, d[6])
		new("UIStroke", { Thickness = 2, Color = UiKit.INK }, f)
	end
	shovel.b.Activated:Connect(M.TakeShovel)
	-- over the first place, so the places do not move when it goes
	hint = Text(slots[1].button, "Pick a seed", 17, { Name = "Hint", Position = UDim2.fromOffset(2, -20), Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = UiKit.SOFT, Visible = false }, true)
	player:GetAttributeChangedSignal("PanelOpen"):Connect(draw)
	player:GetAttributeChangedSignal("CarryingFrom"):Connect(draw)
	player:GetAttributeChangedSignal("AttackBar"):Connect(draw)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(draw)
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed or not usable() or UserInputService:GetFocusedTextBox() then
			return
		end
		local i = table.find(KEYS, input.KeyCode)
		if input.KeyCode == Enum.KeyCode.Zero and shovel.button.Visible then
			M.TakeShovel()
		elseif i then
			local id = (state.seedBar or {})[i]
			if id then
				M.Take(id)
			end
		elseif input.KeyCode == Enum.KeyCode.DPadLeft or input.KeyCode == Enum.KeyCode.DPadRight then
			-- the raid card, the 1v1 card and the menus use the D-pad too: they come first
			if GuiService.SelectedObject == nil and player:GetAttribute("FarmRaided") ~= true and player:GetAttribute("DuelOffer") ~= true then
				step(if input.KeyCode == Enum.KeyCode.DPadRight then 1 else -1)
			end
		end
	end)
	task.spawn(function()
		while bar.Parent do
			look()
			task.wait(0.5)
		end
	end)
end

function M.OnState(s: any)
	state = s
	if os.clock() - pressedAt > 0.8 or s.heldSeed == held then
		held = s.heldSeed
	end
	if M.Count(held) < 1 then
		held = nil
	end
	draw()
	for _, f in ipairs(listeners) do
		f()
	end
end

return M
