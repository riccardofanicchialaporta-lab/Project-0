--!nonstrict
-- Finish plan part 7: the short moments of the shop and the season: something you bought or earned, the
-- rewards you just took, a new season level. Pictures are the real 3D looks. Display only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Here = script.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Config = require(Shared:WaitForChild("Config")) :: any
local Facts = require(Shared:WaitForChild("Cosmetics")) :: any
local StoreRemote = Shared:WaitForChild("Remotes"):WaitForChild("Store") :: RemoteEvent
local UiKit = require(Here:WaitForChild("UiKit"))
local Sounds = require(Here:WaitForChild("Sounds"))
local ClientSettings = require(Here:WaitForChild("ClientSettings"))
local FightScreen = require(Here:WaitForChild("Combat"):WaitForChild("FightScreen")) :: any
local CosmeticsWorld = require(Here:WaitForChild("CosmeticsWorld"))
local Build = require(Here:WaitForChild("Looks"):WaitForChild("Cosmetics"))

local me = Players.LocalPlayer
local Icons = require(script.Parent:WaitForChild("Icons")) :: any
local M = {}
local new, Text = UiKit.New, UiKit.Text
local rgb, WHITE = Color3.fromRGB, UiKit.WHITE

local function commas(n: number): string
	local s = tostring(math.floor(n))
	repeat
		local k
		s, k = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end
local function time(seconds: number): string
	return if seconds >= 3600 then string.format("%.3g hour%s", seconds / 3600, if seconds == 3600 then "" else "s") else string.format("%d min", seconds // 60)
end
M.Time = time

-- one reward -> what to draw: { kind, id, words }
function M.Entries(r: any): { any }
	local list = {}
	if r.look then
		table.insert(list, { kind = "look", id = r.look, words = Facts.Items[r.look].name })
	end
	if r.coins then
		table.insert(list, { kind = "coins", words = commas(r.coins) })
	end
	for crop, n in pairs(r.seeds or {}) do
		table.insert(list, { kind = "seeds", id = crop, words = n .. " " .. Config.Crops[crop].displayName })
	end
	if r.boost then
		table.insert(list, { kind = "boost", words = time(r.boost) .. " faster crops" })
	end
	return list
end

-- The picture of an entry. Returns Step(t) for moving ones (or nil), and the frame.
function M.Draw(parent: Instance, e: any, props: any): (((number) -> ())?, Instance)
	if e.kind == "seeds" then
		local pic = UiKit.CropPicture(parent, props)
		pic.Show(e.id, nil)
		return nil, pic.frame
	end
	if e.kind ~= "look" then -- Coins, faster crops
		local f = new("Frame", { BackgroundTransparency = 1 }, nil)
		for k, x in pairs(props) do
			f[k] = x
		end
		local function icon(name: string, at: number, y: number, size: number)
			local i = Icons.Make(f, name, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(at, y), Size = UDim2.fromScale(size, size), ZIndex = f.ZIndex })
			new("UIAspectRatioConstraint", {}, i)
		end
		if e.kind == "coins" then
			icon("coin", 0.5, 0.5, 0.84)
		else
			icon("sprout", 0.46, 0.5, 0.84)
			icon("bolt", 0.76, 0.3, 0.46)
		end
		f.Parent = parent
		return nil, f
	end
	local v = new("ViewportFrame", { BackgroundTransparency = 1, Ambient = rgb(196, 196, 206), LightColor = rgb(255, 250, 238), LightDirection = Vector3.new(-0.5, -0.9, 0.6) }, nil)
	for k, x in pairs(props) do
		v[k] = x
	end
	v.CurrentCamera = new("Camera", {}, v)
	v.Parent = parent
	local item = Facts.Items[e.id]
	if item.slot == "pet" then
		v.LightDirection = Vector3.new(-0.5, -0.9, -0.8)
	end
	local step = Build.Stage(v, item)
	if item.slot == "title" then
		local l = Text(v, item.name, 30, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.12), Size = UDim2.fromScale(0.94, 0.17), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = v.ZIndex + 1 }, true)
		new("UIGradient", { Rotation = 90, Color = CosmeticsWorld.TitleColors(item.id) }, l)
	end
	step(0)
	return step, v
end

-- a line at the top that goes by itself; a new one pushes the others down
local toastGui: ScreenGui? = nil
local toasts: { Frame } = {}
function M.Toast(text: string, color: Color3?)
	toastGui = toastGui or new("ScreenGui", { Name = "NG_Toasts", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 12, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, me:WaitForChild("PlayerGui"))
	local gui = toastGui :: ScreenGui
	-- a phone: small words under the big tiles, two at most, and never over an open window
	local camera = workspace.CurrentCamera -- (a new ScreenGui has no size yet)
	local low = camera ~= nil and camera.ViewportSize.Y < 480
	if low then
		local from = os.clock()
		while me:GetAttribute("PopupOpen") == true and os.clock() - from < 12 do
			task.wait(0.25)
		end
	end
	local f = new("Frame", { Name = "Toast", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -90), Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY }, gui)
	UiKit.Plate(f, color or UiKit.PURPLE, if low then 13 else 18, 4)
	local l = Text(f, text, if low then 16 else 23, { Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true }, true)
	new("UISizeConstraint", { MaxSize = Vector2.new(if low then 330 else math.min(640, gui.AbsoluteSize.X - 60), 200) }, l)
	local side, over = UDim.new(0, if low then 14 else 24), UDim.new(0, if low then 6 else 12)
	new("UIPadding", { PaddingLeft = side, PaddingRight = side, PaddingTop = over, PaddingBottom = over }, l)
	table.insert(toasts, 1, f)
	if #toasts > (if low then 2 else 3) then
		(table.remove(toasts) :: Frame):Destroy()
	end
	local function place()
		local y = if low then 126 else 74
		for _, t in ipairs(toasts) do
			UiKit.Tween(t, 0.3, { Position = UDim2.new(0.5, 0, 0, y) }, Enum.EasingStyle.Back)
			y += t.AbsoluteSize.Y + (if low then 6 else 12)
		end
	end
	place()
	task.delay(2.6 + #text * 0.03, function()
		local at = table.find(toasts, f)
		if at then
			table.remove(toasts, at)
			UiKit.Tween(f, 0.3, { Position = UDim2.new(0.5, 0, 0, -90) })
			place()
			task.wait(0.35)
			f:Destroy()
		end
	end)
end

local pop: any = nil
local shown = 0
local again: (() -> ())? = nil -- shows the open one once more
-- entries: up to six pictures. big: a purchase or a look (fanfare); else it closes by itself.
local celebrate: (title: string, under: string?, entries: { any }, big: boolean) -> ()
function celebrate(title: string, under: string?, entries: { any }, big: boolean)
	if not pop then
		pop = UiKit.Popup("ShopMoment", 760, 470, rgb(128, 74, 236))
		pop.content = new("Frame", { Size = UDim2.new(1, 0, 1, -9), BackgroundTransparency = 1, ZIndex = 3 }, pop.window)
	end
	shown += 1
	local mine = shown
	again = function()
		celebrate(title, under, entries, big)
	end
	pop.root.Visible = false
	table.clear(pop.live)
	pop.content:ClearAllChildren()
	local c = pop.content
	local clip = new("Frame", { Position = UDim2.fromOffset(8, 88), Size = UDim2.new(1, -16, 1, -92), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 3 }, c)
	local rays = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(700, 700), BackgroundTransparency = 1, Image = UiKit.RAYS, ImageColor3 = rgb(128, 150, 255), ImageTransparency = 0.45, ZIndex = 3 }, clip)
	new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(460, 460), BackgroundTransparency = 1, Image = UiKit.GLOW, ImageColor3 = rgb(255, 224, 120), ImageTransparency = 0.25, ZIndex = 3 }, clip)
	UiKit.Sparkles(clip, { { 0.2, 0.3, 40 }, { 0.8, 0.22, 46 }, { 0.74, 0.62, 34 }, { 0.27, 0.66, 30 } })
	Text(c, title, 48, { Position = UDim2.fromOffset(0, 15), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = rgb(255, 232, 110), ZIndex = 5 }, true)
	if under then
		Text(c, under, 22, { Position = UDim2.fromOffset(20, 94), Size = UDim2.new(1, -40, 0, 30), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5 })
	end
	local n = math.min(#entries, 6)
	local w = math.min(if n == 1 then 330 else 230, 700 / math.max(n, 1))
	local steps = {}
	for i = 1, n do
		local e = entries[i]
		local cell = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, (i - (n + 1) / 2) * w, 0, 118), Size = UDim2.fromOffset(w, 236), BackgroundTransparency = 1, ZIndex = 4 }, c)
		local s = new("UIScale", { Scale = 0 }, cell)
		task.delay(0.12 + i * 0.12, function()
			if shown == mine and cell.Parent then
				Sounds.Play("pop", 0.9 + i * 0.12)
				UiKit.Tween(s, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		end)
		local step = M.Draw(cell, e, { Size = UDim2.new(1, 0, 1, -34), ZIndex = 4 })
		if step then
			table.insert(steps, step)
		end
		Text(cell, e.words, 22, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, 0), Size = UDim2.new(1, -4, 0, 30), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5 }, true)
	end
	if #entries > n then
		Text(c, string.format("and %d more", #entries - n), 20, { Position = UDim2.fromOffset(0, 344), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5 })
	end
	pop.live.all = function(_, t)
		rays.Rotation = t * 14 % 360
		for _, f in ipairs(steps) do
			f(t)
		end
	end
	-- "Put it on" when a new look is not worn yet (a free place is filled by the server at once)
	local wear = false
	for _, e in ipairs(entries) do
		if e.kind == "look" and me:GetAttribute("Look_" .. Facts.Items[e.id].slot) ~= e.id and title ~= "Season Pass!" then
			wear = true
		end
	end
	local function close()
		pop.root.Visible = false
	end
	if wear then
		UiKit.Button(c, "Put it on", UiKit.GREEN, { Name = "Wear", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 130, 1, -14), Size = UDim2.fromOffset(240, 66), ZIndex = 6 }, function()
			close()
			for _, e in ipairs(entries) do
				local item = e.kind == "look" and Facts.Items[e.id]
				if item then
					StoreRemote:FireServer("wear", item.slot, item.id)
					task.wait(0.2) -- the server takes a few of these a second
				end
			end
		end)
	end
	UiKit.Button(c, if wear then "Later" else "Great!", if wear then UiKit.BLUE else UiKit.GREEN, { Name = "Close", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, if wear then -130 else 0, 1, -14), Size = UDim2.fromOffset(240, 66), ZIndex = 6 }, close)
	pop.root.Visible = true
	if big then
		Sounds.Play("win")
		if ClientSettings.Get("lowEffects") ~= true then -- a handful of paper falls once
			local colors = { rgb(255, 214, 80), rgb(255, 110, 150), rgb(110, 220, 255), rgb(150, 240, 120), WHITE }
			for i = 1, 22 do
				local bit = new("Frame", { Position = UDim2.new(math.random(), 0, 0, -30), Size = UDim2.fromOffset(12, 18), BackgroundColor3 = colors[i % #colors + 1], BorderSizePixel = 0, Rotation = math.random(0, 180), ZIndex = 4 }, clip)
				UiKit.Tween(bit, 1.3 + math.random() * 1.1, { Position = UDim2.new(bit.Position.X.Scale + math.random() * 0.2 - 0.1, 0, 1, 30), Rotation = bit.Rotation + 400 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
		end
	else
		Sounds.Play("sparkle", 1.1, 0.4)
		if not wear then
			task.delay(3.4, function()
				if shown == mine then
					close()
				end
			end)
		end
	end
end

local function looks(list: { string }): { any }
	local out = {}
	for _, id in ipairs(list) do
		if Facts.Get(id) then
			table.insert(out, { kind = "look", id = id, words = Facts.Items[id].name })
		end
	end
	return out
end

-- a moment that comes by itself: after the fight, never on top of another big window, a hatch or a Mythic in the sky
local function alone(key: string, run: () -> number)
	FightScreen.After(key, function(): number
		if UiKit.PopupUp() then
			task.delay(1, alone, key, run)
			return 0
		end
		return run()
	end)
end

local function onMessage(msg: any)
	if type(msg) ~= "table" then
		return
	elseif msg.kind == "bought" then
		if msg.season then
			celebrate("Season Pass!", if msg.saved then "It is saved. It opens with the next season." else "The pass row is open. Take what you have reached!", looks({ "CometTrail", "CrystalFence", "FoxStatue" }), true)
			return
		end
		if msg.shield then
			celebrate("Farm Shield!", string.format("Nobody gets in for %d more minutes.", msg.shield // 60), {}, true)
			return
		end
		local entries = looks(msg.looks or {})
		if msg.boost then
			table.insert(entries, { kind = "boost", words = time(msg.boost) .. " faster crops" })
		end
		local under = if #entries == 1 and entries[1].id then Facts.Items[entries[1].id].says else nil
		if (msg.picks or 0) > 0 then
			under = string.format("You owned %d already: pick another look for it in the Shop.", msg.picks)
		end
		celebrate("It's yours!", under, entries, true)
	elseif msg.kind == "earned" then
		alone("earned:" .. tostring(msg.looks[1]), function(): number
			local item = Facts.Items[msg.looks[1]]
			celebrate("You earned it!", if item.earn then item.earn.text .. ": done!" else nil, looks(msg.looks), true)
			return 2
		end)
	elseif msg.kind == "season" then
		-- all Coins together, each kind of seed together; looks first
		local entries, big = {}, false
		local sum = { coins = 0, seeds = {}, boost = 0 }
		for _, r in ipairs(msg.rewards) do
			if r.look then
				big = true
				table.insert(entries, M.Entries({ look = r.look })[1])
			end
			sum.coins += r.coins or 0
			sum.boost += r.boost or 0
			for crop, n in pairs(r.seeds or {}) do
				sum.seeds[crop] = (sum.seeds[crop] or 0) + n
			end
		end
		for _, e in ipairs(M.Entries({ coins = if sum.coins > 0 then sum.coins else nil, seeds = sum.seeds, boost = if sum.boost > 0 then sum.boost else nil })) do
			table.insert(entries, e)
		end
		if msg.over then
			alone("seasonOver", function(): number
				celebrate("Season over!", "Here is everything you had not taken yet.", entries, true)
				return 2
			end)
		elseif #entries == 1 and not big then
			M.Toast("+ " .. entries[1].words .. (if entries[1].kind == "coins" then " Coins" elseif entries[1].kind == "seeds" then " seeds" else ""), UiKit.GREEN)
			if entries[1].kind ~= "coins" then -- Coins have their own sound already
				Sounds.Play("sparkle", 1.1, 0.4)
			end
		else
			celebrate("Season gifts!", nil, entries, big)
		end
	elseif msg.kind == "seasonLevel" then
		FightScreen.After("seasonLevel", function(): number
			M.Toast("Season level " .. tostring(msg.level) .. "! A new gift waits.", rgb(255, 150, 40))
			Sounds.Play("chime", 1.15, 0.5)
			return 1
		end)
	end
end

function M.Init()
	StoreRemote.OnClientEvent:Connect(onMessage)
	-- a fight starts while a gift is on the screen: it goes away and comes back after the fight
	FightScreen.OnChange(function(fighting: boolean)
		local show = again
		if fighting and show and pop and pop.root.Visible then
			pop.root.Visible = false
			alone("momentAgain", function(): number
				show()
				return 2
			end)
		end
	end)
end

return M
