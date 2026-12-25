--!strict
-- Stage 24B (D-114): the Codes panel, opened from the More list of the top-left menu.
-- Type a code; the server checks it and gives a small gift (Social/Codes).
-- The Robux shop moved to PetMenu, tab Shop (D-122, D-123).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local StoreRemote = Shared:WaitForChild("Remotes"):WaitForChild("Store") :: RemoteEvent

local M = {}
local ctx: any = nil
local codesPanel: Frame

function M.Init(c: any)
	ctx = c
	local list
	codesPanel, list = ctx.sidePanel("Codes", "Codes", Color3.fromRGB(26, 30, 44), 190)
	ctx.note(list, 1, "Got a code? Type it here.", Color3.fromRGB(255, 220, 140), true)
	local holder = ctx.make("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1 }, list)
	local box = ctx.make("TextBox", {
		Name = "CodeBox",
		Size = UDim2.new(1, -104, 1, 0),
		BackgroundColor3 = Color3.fromRGB(22, 18, 52),
		TextColor3 = Color3.new(1, 1, 1),
		PlaceholderText = "CODE",
		PlaceholderColor3 = Color3.fromRGB(140, 150, 205),
		Font = Enum.Font.GothamBold,
		TextSize = 20,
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
	local b = ctx.make("TextButton", {
		Name = "Redeem",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0, 96, 0, 44),
		BackgroundColor3 = Color3.fromRGB(50, 120, 70),
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		Text = "Use code",
	}, holder)
	ctx.corner(b, 8)
	b.Activated:Connect(send)
	box.FocusLost:Connect(function(enter: boolean)
		if enter then
			send()
		end
	end)
	ctx.note(list, 3, "Codes give a few Coins or seeds. Each one works once.", Color3.fromRGB(205, 212, 230))
end

function M.Toggle(which: string)
	if which == "Codes" then
		ctx.togglePanel(codesPanel)
	end
end

return M
