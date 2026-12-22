--!nonstrict
-- D-128: the five Arena bots, standing in a row before the Arena, each in the rank YOU gave it, with a
-- wooden sign: what a win pays, and the next rank for Coins. Two ways to use each: the sign's button
-- (mouse, finger) and the prompts (E / X: fight, U / Y: upgrade). Built on this device, near the Arena only.
-- Display only: the server (Combat/Bots) checks the place, the Coins and the fight.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Here = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local BotLooks = require(Shared:WaitForChild("BotLooks")) :: any
local UiKit = require(Here:WaitForChild("UiKit")) :: any
local Sounds = require(Here:WaitForChild("Sounds")) :: any

local M = {}
local player = Players.LocalPlayer
local rgb, new, Text = Color3.fromRGB, UiKit.New, UiKit.Text
local B, RANKS = Config.ArenaBots, Config.BotRanks
local NEAR = 260 -- studs: built when you come this near the first time
local WOOD, DARK = rgb(176, 116, 66), rgb(112, 70, 42)
local IDLE = "rbxassetid://507766388" -- Roblox's own standing clip

local remote: RemoteEvent
local coins, level = 0, 1
local stands: { any } = {}
local folder: Folder? = nil

local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, props: any?): Part
	local p = new("Part", { Size = size, CFrame = cf, Color = color, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Material = Enum.Material.SmoothPlastic, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, nil)
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	p.Parent = parent
	return p
end
local CYL = { Shape = Enum.PartType.Cylinder }
local UP = CFrame.Angles(0, 0, math.pi / 2)

local function rankOf(id: number): number
	return Config.BotRankOf(player:GetAttribute("BotRanks"), id)
end
local function eggDone(id: number): boolean
	local eggs = player:GetAttribute("BotEggs")
	return type(eggs) == "string" and string.sub(eggs, id, id) == "1"
end

local function burst(at: Vector3, color: Color3, light: Color3)
	local p = part(Workspace.CurrentCamera, Vector3.one, CFrame.new(at), color, { Transparency = 1 })
	for i, spec in ipairs({ { 46, 18, 0.9, color }, { 26, 10, 1.4, light } }) do
		local e = new("ParticleEmitter", {
			Texture = if i == 1 then UiKit.GLOW else "rbxasset://textures/particles/sparkles_main.dds",
			Color = ColorSequence.new(spec[4]), LightEmission = 0.7, Enabled = false, Speed = NumberRange.new(spec[2] * 0.5, spec[2]), Lifetime = NumberRange.new(spec[3] * 0.6, spec[3]),
			SpreadAngle = Vector2.new(180, 180), Drag = 2.5, Acceleration = Vector3.new(0, -6, 0),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.3), NumberSequenceKeypoint.new(1, 0) }),
		}, p)
		e:Emit(spec[1])
	end
	local ring = part(Workspace.CurrentCamera, Vector3.new(0.3, 4, 4), CFrame.new(at.X, at.Y - 3.4, at.Z) * UP, light, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.25, CastShadow = false })
	TweenService:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = Vector3.new(0.1, 21, 21), Transparency = 1 }):Play()
	task.delay(2, function()
		p:Destroy()
		ring:Destroy()
	end)
end

local function statue(stand: any, rank: number)
	if stand.model then
		stand.model:Destroy()
		stand.model = nil
	end
	local models = ReplicatedStorage:FindFirstChild("BotModels")
	local source = models and models:FindFirstChild(tostring(stand.id))
	if not source then
		return -- (tried again by M.Refresh)
	end
	local model = source:Clone()
	BotLooks.Rank(model, rank)
	model.Name = "Bot"
	model:ScaleTo(model:GetScale() * 1.3)
	for _, x in ipairs(model:GetDescendants()) do
		if x:IsA("BasePart") then
			x.CanCollide, x.CanQuery, x.CanTouch = false, false, false
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local root = model.PrimaryPart
	root.Anchored = true
	local feet = root.Size.Y / 2 + hum.HipHeight
	stand.home = stand.at * CFrame.new(0, 2.3 + feet, 0)
	model:PivotTo(stand.home)
	model.Parent = stand.folder
	stand.model = model
	local animator = hum:FindFirstChildOfClass("Animator") or new("Animator", {}, hum)
	pcall(function()
		local track = animator:LoadAnimation(new("Animation", { AnimationId = IDLE }, nil))
		track.Looped = true
		track:Play(0)
		track.TimePosition = stand.id * 0.7
	end)
	local look = RANKS[rank]
	for i, p in ipairs(stand.trims) do
		p.Color = if i == 1 then look.color else look.light
		p.Material = if rank == 5 then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
end

local function sign(stand: any)
	local id, def, rank = stand.id, B.list[stand.id], rankOf(stand.id)
	local after, cost = RANKS[rank + 1], Config.BotRankCost(id, rank)
	stand.pay.Text = string.format("+%d XP", Config.BotXp(id, level, rank))
	stand.rankText.Text = string.upper(RANKS[rank].name) .. " " .. string.upper(def.name)
	stand.rankText.TextColor3 = RANKS[rank].light
	stand.title.Text = if after then "UPGRADE TO " .. string.upper(after.name) else "TOP RANK!"
	stand.title.TextColor3 = if after then after.light else RANKS[rank].light
	stand.gain.Text = if after then string.format("+%d XP  >  +%d XP", Config.BotXp(id, level, rank), Config.BotXp(id, level, rank + 1))
		elseif eggDone(id) then "Egg won today. Back tomorrow!"
		else "Beat it: win a " .. Config.Eggs[def.prize].name .. "!"
	local can = cost ~= nil and coins >= cost
	stand.price.Text = if cost then Config.Commas(cost) else "MAX"
	stand.coin.Visible = cost ~= nil
	stand.face.BackgroundColor3 = if not cost then rgb(255, 184, 36) elseif can then rgb(58, 200, 84) else rgb(214, 70, 72)
	stand.up.ActionText = if after then "Upgrade to " .. after.name else "Top rank"
	stand.up.ObjectText = if cost then Config.Commas(cost) .. " Coins" else ""
	stand.up.Enabled = cost ~= nil
	stand.fight.ObjectText = RANKS[rank].name .. " " .. def.name .. " · " .. def.level
end

local function build(id: number, ground: BasePart)
	local def, row = B.list[id], Config.BotRow
	local top = ground.Position.Y + ground.Size.Y / 2
	local spot = Vector3.new(ground.Position.X + row.x, top, ground.Position.Z + row.first + (id - 1) * row.step)
	local at = CFrame.lookAt(spot, spot - Vector3.xAxis) -- they look at the plaza
	local f = new("Folder", { Name = "Bot" .. id }, folder)
	local stand: any = { id = id, at = at, folder = f, trims = {}, rank = 0 }
	-- the stone stand with two bands in the rank's colour
	part(f, Vector3.new(1, 11, 11), at * CFrame.new(0, 0.5, 0) * UP, rgb(214, 206, 196), { Shape = Enum.PartType.Cylinder, CanCollide = true })
	stand.trims[1] = part(f, Vector3.new(0.7, 9.6, 9.6), at * CFrame.new(0, 1.35, 0) * UP, def.color, CYL)
	part(f, Vector3.new(0.6, 8.6, 8.6), at * CFrame.new(0, 2, 0) * UP, rgb(246, 240, 230), { Shape = Enum.PartType.Cylinder, CanCollide = true })
	-- the place to stand: a ring of light on the ground
	for i = 0, 15 do
		local a = i / 16 * 2 * math.pi
		local dash = part(f, Vector3.new(1.3, 0.12, 0.3), at * CFrame.new(0, 0.12, -10) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 4.4), rgb(255, 255, 255), { Material = Enum.Material.Neon, Transparency = 0.25, CastShadow = false })
		if i % 4 == 0 then
			table.insert(stand.trims, dash)
		end
	end
	-- the sign, a little turned to you
	local s = at * CFrame.new(-9.4, 0, -4.5) * CFrame.Angles(0, math.rad(-16), 0)
	for _, x in ipairs({ -4.4, 4.4 }) do
		part(f, Vector3.new(0.8, 8.4, 0.8), s * CFrame.new(x, 4.2, 0.1), DARK, { CanCollide = true })
		part(f, Vector3.new(1.1, 0.5, 1.1), s * CFrame.new(x, 8.5, 0.1), def.color)
	end
	part(f, Vector3.new(9.6, 5.8, 0.5), s * CFrame.new(0, 4.9, 0), WOOD)
	for _, y in ipairs({ 2.1, 7.7 }) do
		part(f, Vector3.new(9.8, 0.4, 0.75), s * CFrame.new(0, y, 0), DARK)
	end
	local face = part(f, Vector3.new(8.6, 5, 0.1), s * CFrame.new(0, 4.9, -0.28), rgb(96, 58, 36), { CanQuery = true })
	local gui = new("SurfaceGui", { Name = "BotSign" .. id, Adornee = face, Face = Enum.NormalId.Front, LightInfluence = 0.15, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(516, 300), MaxDistance = 130, ResetOnSpawn = false, Active = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	stand.title = Text(gui, "", 40, { Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 56), TextXAlignment = Enum.TextXAlignment.Center }, true)
	stand.title.TextScaled = true
	new("UITextSizeConstraint", { MaxTextSize = 50 }, stand.title)
	stand.gain = Text(gui, "", 34, { Position = UDim2.fromOffset(0, 74), Size = UDim2.new(1, 0, 0, 46), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true })
	new("UITextSizeConstraint", { MaxTextSize = 42 }, stand.gain)
	local b = new("TextButton", { Name = "Buy", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.fromOffset(380, 130), BackgroundColor3 = UiKit.INK }, gui)
	UiKit.Round(b, 30)
	stand.face = new("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -24), BackgroundColor3 = rgb(58, 200, 84) }, b)
	UiKit.Round(stand.face, 22)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(196, 196, 208)) }, stand.face)
	local line = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, stand.face)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 16), SortOrder = Enum.SortOrder.LayoutOrder }, line)
	stand.coin = UiKit.Coin(line, 58)
	stand.price = Text(line, "", 58, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2 }, true)
	UiKit.Lively(b, 1.05)
	b.Activated:Connect(function()
		remote:FireServer("upgrade", id)
	end)
	-- over its head: its name, its stars and what a win pays
	local head = part(f, Vector3.one, at * CFrame.new(0, 12.6 + id * 0.5, 0), rgb(255, 255, 255), { Transparency = 1 })
	local bb = new("BillboardGui", { Size = UDim2.fromScale(13, 5.4), MaxDistance = 150, LightInfluence = 0 }, head)
	stand.rankText = Text(bb, "", 20, { Size = UDim2.fromScale(1, 0.34), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center }, true)
	Text(bb, string.rep("★", id) .. string.rep("☆", 5 - id), 20, { Position = UDim2.fromScale(0, 0.33), Size = UDim2.fromScale(1, 0.25), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = rgb(255, 214, 80) })
	stand.pay = Text(bb, "", 20, { Position = UDim2.fromScale(0, 0.58), Size = UDim2.fromScale(1, 0.4), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = rgb(140, 255, 120) }, true)
	-- the prompts
	local spot2 = part(f, Vector3.one, at * CFrame.new(0, 3.5, -7), rgb(255, 255, 255), { Transparency = 1 })
	stand.fight = new("ProximityPrompt", { Name = "FightBot", ActionText = "Fight", KeyboardKeyCode = Enum.KeyCode.E, GamepadKeyCode = Enum.KeyCode.ButtonX, HoldDuration = 0, MaxActivationDistance = 11, RequiresLineOfSight = false }, spot2)
	stand.up = new("ProximityPrompt", { Name = "UpgradeBot", ActionText = "Upgrade", KeyboardKeyCode = Enum.KeyCode.U, GamepadKeyCode = Enum.KeyCode.ButtonY, HoldDuration = 0.35, MaxActivationDistance = 11, RequiresLineOfSight = false, UIOffset = Vector2.new(0, 78) }, spot2)
	stand.fight.Triggered:Connect(function()
		remote:FireServer("bot", id)
	end)
	stand.up.Triggered:Connect(function()
		remote:FireServer("upgrade", id)
	end)
	stand.head = head
	return stand
end

function M.Refresh()
	for _, stand in ipairs(stands) do
		local rank = rankOf(stand.id)
		if rank ~= stand.rank or not stand.model then
			local better = stand.rank > 0 and rank > stand.rank
			stand.rank = rank
			local ok, err = pcall(statue, stand, rank)
			if not ok then
				warn("[BotRow] " .. tostring(err))
			end
			if better then
				-- the new armour pops in: a flash, a turn and a jump
				local look = RANKS[rank]
				burst((stand.at * CFrame.new(0, 7, 0)).Position, look.color, look.light)
				Sounds.Play("firework", 1.1, 0.5)
				Sounds.Play("happy", 1.05, 0.5)
				stand.spinUntil = os.clock() + 1.1
			end
		end
		sign(stand)
	end
end

local function step()
	local now = os.clock()
	for _, stand in ipairs(stands) do
		if stand.spinUntil and stand.model then
			local left = stand.spinUntil - now
			if left <= 0 then
				stand.spinUntil = nil
				stand.model:PivotTo(stand.home)
			else
				local t = 1 - left / 1.1
				local ease = 1 - (1 - t) ^ 3
				stand.model:PivotTo(stand.home * CFrame.new(0, math.sin(t * math.pi) * 2.4, 0) * CFrame.Angles(0, ease * math.pi * 4, 0))
			end
		end
	end
end

function M.Start()
	local remotes = Shared:WaitForChild("Remotes")
	local r, state = remotes:WaitForChild("Arena", 20), remotes:WaitForChild("State", 20)
	if not r or not state then
		return
	end
	remote = r
	state.OnClientEvent:Connect(function(s)
		if type(s) == "table" and (s.coins ~= coins or s.level ~= level) then
			coins, level = s.coins or 0, s.level or 1
			M.Refresh()
		end
	end)
	player:GetAttributeChangedSignal("BotRanks"):Connect(M.Refresh)
	player:GetAttributeChangedSignal("BotEggs"):Connect(M.Refresh)
	RunService.Heartbeat:Connect(step)
	task.spawn(function()
		local map = Workspace:WaitForChild("NightgardenMap", 30)
		local district = map and map:WaitForChild("ArenaDistrict", 30)
		local ground = district and district:WaitForChild("DistrictGround", 600)
		if not ground then
			return
		end
		while true do
			local cam = Workspace.CurrentCamera
			if cam and (cam.CFrame.Position - ground.Position).Magnitude < NEAR then
				break
			end
			task.wait(1)
		end
		folder = new("Folder", { Name = "BotRow" }, Workspace)
		ReplicatedStorage:WaitForChild("BotModels", 60)
		for id = 1, #B.list do
			table.insert(stands, build(id, ground))
			task.wait()
		end
		M.Refresh()
	end)
end

return M
