--!nonstrict
-- The four fighters of the Arena's 2v2: your team on the left (blue), the others on the right (red), each with
-- a name and health. The server marks them with the attribute DuelTeam (court * 10 + team) and their Health.
-- When you are beaten and your partner fights on, the camera watches your partner. Display only.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local UiKit = require(script.Parent.Parent:WaitForChild("UiKit")) :: any

local M = {}
local player = Players.LocalPlayer
local new, Text = UiKit.New, UiKit.Text
local gui: ScreenGui? = nil
local rows: { [number]: { any } } = {}
local watching = false

local function build()
	gui = new("ScreenGui", { Name = "NG_TeamBar", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 7, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	for side = 1, 2 do
		rows[side] = {}
		for i = 1, 2 do
			local f = new("Frame", { AnchorPoint = Vector2.new(if side == 1 then 0 else 1, 0), Position = UDim2.new(if side == 1 then 0 else 1, if side == 1 then 14 else -14, 0.24, (i - 1) * 40), Size = UDim2.fromOffset(168, 35), BackgroundColor3 = UiKit.DARK, BackgroundTransparency = 0.2 }, gui)
			UiKit.Round(f, 9)
			local name = Text(f, "", 14, { Position = UDim2.fromOffset(10, 2), Size = UDim2.new(1, -20, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd })
			local well = new("Frame", { Position = UDim2.new(0, 9, 1, -13), Size = UDim2.new(1, -18, 0, 8), BackgroundColor3 = UiKit.INK }, f)
			UiKit.Round(well, 4)
			local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = if side == 1 then UiKit.BLUE else UiKit.RED }, well)
			UiKit.Round(fill, 4)
			rows[side][i] = { frame = f, name = name, fill = fill }
		end
	end
end

local function watch(partner: Model?)
	local camera = workspace.CurrentCamera
	local hum = partner and partner:FindFirstChildOfClass("Humanoid")
	if hum and camera then
		camera.CameraSubject = hum
		watching = true
	elseif watching and camera then
		watching = false
		local mine = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if mine then
			camera.CameraSubject = mine
		end
	end
end

local function health(who: Instance): (number, number)
	local h, most = who:GetAttribute("Health"), who:GetAttribute("MaxHealth")
	return if type(h) == "number" then h else 0, if type(most) == "number" and most > 0 then most else 1
end

local function refresh()
	local mine = player:GetAttribute("DuelTeam")
	if type(mine) ~= "number" then
		if gui then
			gui.Enabled = false
		end
		watch(nil)
		return
	end
	if not gui then
		build()
	end
	local list: { { any } } = { { player }, {} }
	local function add(who: Instance)
		local team = who:GetAttribute("DuelTeam")
		if who ~= player and type(team) == "number" and team // 10 == mine // 10 then
			table.insert(list[if team == mine then 1 else 2], who)
		end
	end
	for _, other in ipairs(Players:GetPlayers()) do
		add(other)
	end
	for _, body in ipairs(CollectionService:GetTagged("CombatDummy")) do -- (stand-ins of a test)
		add(body)
	end
	for side = 1, 2 do
		for i = 1, 2 do
			local row, who = rows[side][i], list[side][i]
			row.frame.Visible = who ~= nil
			if who then
				local h, most = health(who)
				row.name.Text = if who == player then "You" elseif who:IsA("Player") then who.DisplayName else who.Name
				row.name.TextColor3 = if h > 0 then UiKit.WHITE else UiKit.SOFT
				row.fill.Size = UDim2.fromScale(math.clamp(h / most, 0, 1), 1)
				row.frame.BackgroundTransparency = if h > 0 then 0.2 else 0.55
			end
		end
	end
	(gui :: ScreenGui).Enabled = true
	local partner = list[1][2]
	local up = partner ~= nil and (health(partner)) > 0
	watch(if up and (health(player)) <= 0 then (if partner:IsA("Player") then partner.Character else partner) else nil)
end

function M.Start()
	while true do
		local ok, err = pcall(refresh)
		if not ok then
			warn("[TeamBar] " .. tostring(err))
			task.wait(5)
		end
		task.wait(if player:GetAttribute("DuelTeam") then 0.1 else 0.4)
	end
end

return M
