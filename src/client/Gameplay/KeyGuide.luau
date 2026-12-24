--!strict
-- The movement keys, always on screen outside a fight (user, 2026-12-19, D-101: "the binds aren't
-- very clear"). Lower right corner; it shows the keys of the device in use and is hidden on a
-- phone, where the buttons name themselves. In a fight the fight bar shows the keys instead.
-- Stage 24A: smaller, and it can be switched off in Settings ("Key guide on screen").
-- Start it once from GameplayClient:  require(script.Parent:WaitForChild("KeyGuide")).Start()
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local FightScreen = require(script.Parent:WaitForChild("Combat"):WaitForChild("FightScreen"))
local ClientSettings = require(script.Parent:WaitForChild("ClientSettings"))

local UiKit = require(script.Parent:WaitForChild("UiKit")) :: any

local KeyGuide = {}

local ROWS = {
	{ what = "Run", keyboard = "W  W", gamepad = "L3" },
	{ what = "Dash + punch", keyboard = "Q", gamepad = "B" },
	{ what = "Double jump", keyboard = "Space ×2", gamepad = "A ×2" },
	{ what = "Side dash", keyboard = "A A / D D", gamepad = "◀ ▶ + B" },
	{ what = "Lock camera", keyboard = "Shift", gamepad = "LT" },
	{ what = "Menus", keyboard = "", gamepad = "D-pad ▲" },
}
local ROW_HEIGHT = 20
local WIDTH = 170

function KeyGuide.Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "KeyGuide"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1
	local list = Instance.new("Frame")
	list.Name = "Keys"
	list.AnchorPoint = Vector2.new(1, 1)
	list.Position = UDim2.new(1, -12, 1, -12)
	list.BackgroundTransparency = 1
	list.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.Padding = UDim.new(0, 4)
	layout.Parent = list

	local rows: { { frame: Frame, key: TextLabel, def: any } } = {}
	for i, def in ipairs(ROWS) do
		local row = Instance.new("Frame")
		row.Name = def.what
		row.LayoutOrder = i
		row.Size = UDim2.fromOffset(WIDTH, ROW_HEIGHT)
		row.BackgroundTransparency = 1
		row.Parent = list
		local key = Instance.new("TextLabel")
		key.Name = "Key"
		key.AnchorPoint = Vector2.new(1, 0)
		key.Position = UDim2.fromScale(1, 0)
		key.Size = UDim2.fromOffset(64, ROW_HEIGHT)
		key.BackgroundColor3 = Color3.fromRGB(240, 242, 255)
		key.BackgroundTransparency = 0.1
		key.TextColor3 = Color3.fromRGB(24, 26, 46)
		key.Font = Enum.Font.GothamBold
		key.TextSize = 12
		key.Parent = row
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = key
		local what = Instance.new("TextLabel")
		what.Name = "What"
		what.Size = UDim2.new(1, -70, 1, 0)
		what.BackgroundTransparency = 1
		what.TextColor3 = Color3.new(1, 1, 1)
		what.TextStrokeTransparency = 0.5
		what.Font = Enum.Font.GothamMedium
		what.TextSize = 12
		what.TextXAlignment = Enum.TextXAlignment.Right
		what.Text = def.what
		what.Parent = row
		table.insert(rows, { frame = row, key = key, def = def })
	end

	local function refresh()
		local input = UserInputService.PreferredInput
		local shown = 0
		for _, row in ipairs(rows) do
			local text = if input == Enum.PreferredInput.Gamepad then row.def.gamepad else row.def.keyboard
			row.key.Text = text
			row.frame.Visible = text ~= ""
			shown += if text ~= "" then 1 else 0
		end
		list.Size = UDim2.fromOffset(WIDTH, shown * (ROW_HEIGHT + 4))
		-- not in the first lessons (they show one key at a time) and not beside an open panel
		local busy = Players.LocalPlayer:GetAttribute("InTutorial") == true or Players.LocalPlayer:GetAttribute("PanelOpen") == true or Players.LocalPlayer:GetAttribute("HatchScene") == true
		gui.Enabled = input ~= Enum.PreferredInput.Touch and ClientSettings.Get("keyGuide") ~= false and not busy
			and (tonumber(Players.LocalPlayer:GetAttribute("Level")) or 1) < 4 -- by then the hands know them
	end
	Players.LocalPlayer:GetAttributeChangedSignal("Level"):Connect(refresh)
	Players.LocalPlayer:GetAttributeChangedSignal("InTutorial"):Connect(refresh)
	Players.LocalPlayer:GetAttributeChangedSignal("PanelOpen"):Connect(refresh)
	Players.LocalPlayer:GetAttributeChangedSignal("HatchScene"):Connect(refresh)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
	ClientSettings.Changed:Connect(function(name)
		if name == "keyGuide" then
			refresh()
		end
	end)
	refresh()
	UiKit.Skin(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	FightScreen.Slide(list, UDim2.new(1, WIDTH + 40, 1, -12))
end

return KeyGuide
