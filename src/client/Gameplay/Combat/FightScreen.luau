--!strict
-- A clean screen while you fight (D-100, docs/FIGHT_FEEL_PLAN.md part C).
-- CombatClient sets the player attribute "InFight" on this device. While it is true:
--   * the farm HUD slides off the screen (FightScreen.Slide tells which parts and where to)
--   * an open side panel closes and comes back afterwards, unless the player opened another one
--   * cards, gifts, lessons and other popups wait in line (After, WhenCalm, Feedback)
-- It also hides Roblox's own key bar (Space Jump, E Grab, LMB Trigger ...) at all times: this
-- game has its own keys, and that bar lies over the fight bar.
-- Looks only: nothing here talks to the server.
--
-- Two kinds of quiet:
--   Fighting()  the fight screen is on                        -> After(key, run) waits for its end
--   Calm()      no fight for 10 s and not in the test yard    -> WhenCalm(key, run) waits for that
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config")) :: any

local FightScreen = {}

local SLIDE_SECONDS = 0.2
local BACK_DELAY = 0.8 -- the farm HUD waits this long, so a step over the yard's edge does not flicker
local CALM_SECONDS = 10
local POPUP_GAP = 1 -- seconds between two popups that had to wait

type Part = { object: GuiObject, home: UDim2, out: UDim2, hide: boolean, tween: Tween? }
type Waiting = { key: string, calm: boolean, run: () -> ...any }
type Options = { gui: ScreenGui, sidePanels: { Frame } }

local fighting = false
local lastFightAt = -math.huge
local parts: { Part } = {}
local listeners: { (fighting: boolean) -> () } = {}
local waiting: { Waiting } = {}
local pumping = false
local nextPopupAt = 0
local sidePanels: { Frame } = {}
local closedPanel: Frame? = nil
local started = false

----------------------------------------------------------------------------------------------
-- Where am I, and is it quiet?
----------------------------------------------------------------------------------------------
local yardModel: Model? = nil
local yardCFrame = CFrame.identity
local yardSize = Vector3.zero
local yardReadAt = -math.huge

function FightScreen.InYard(): boolean
	local now = os.clock()
	if now - yardReadAt > 10 then
		yardReadAt = now
		local yard = Config.Combat and Config.Combat.yard
		local found = workspace:FindFirstChild(if yard then yard.modelName else "CombatTestYard")
		yardModel = nil
		if found and found:IsA("Model") then
			yardModel = found
			yardCFrame, yardSize = found:GetBoundingBox()
		end
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not yardModel or not root or not root:IsA("BasePart") then
		return false
	end
	local at = yardCFrame:PointToObjectSpace(root.Position)
	return math.abs(at.X) <= yardSize.X / 2 and math.abs(at.Z) <= yardSize.Z / 2 and math.abs(at.Y) <= yardSize.Y / 2 + 60
end

function FightScreen.Fighting(): boolean
	return fighting
end

function FightScreen.Calm(): boolean
	return not fighting
		and player:GetAttribute("InCombat") ~= true
		and os.clock() - lastFightAt > CALM_SECONDS
		and not FightScreen.InYard()
end

----------------------------------------------------------------------------------------------
-- Popups that wait
----------------------------------------------------------------------------------------------
local function allowed(item: Waiting): boolean
	if item.calm then
		return FightScreen.Calm()
	end
	return not fighting
end

local function pump()
	if pumping then
		return
	end
	pumping = true
	task.spawn(function()
		while #waiting > 0 do
			if os.clock() >= nextPopupAt then
				for i, item in ipairs(waiting) do
					if allowed(item) then
						table.remove(waiting, i)
						local ok, result = pcall(item.run)
						if not ok then
							warn("[FightScreen] popup '" .. item.key .. "' failed: " .. tostring(result))
						end
						-- a popup may return how many seconds it needs the screen for itself
						nextPopupAt = os.clock() + (if ok and type(result) == "number" then result else POPUP_GAP)
						break
					end
				end
			end
			task.wait(0.4)
		end
		pumping = false
	end)
end

-- Runs at once when the screen is free, else later. The same key waits only once (the
-- newest one wins), so a long fight never ends in a pile of cards.
local function hold(key: string, calm: boolean, run: () -> ...any)
	local item: Waiting = { key = key, calm = calm, run = run }
	for i, other in ipairs(waiting) do
		if other.key == key then
			waiting[i] = item
			return
		end
	end
	if allowed(item) then
		run()
		return
	end
	table.insert(waiting, item)
	pump()
end

-- For news and answers: waits for the end of the fight.
function FightScreen.After(key: string, run: () -> ...any)
	hold(key, false, run)
end

-- For offers and gifts: also never within 10 s of a fight, and never in the test yard.
function FightScreen.WhenCalm(key: string, run: () -> ...any)
	hold(key, true, run)
end

-- "+50 Coins", "+20 XP", "LEVEL 6!": during a fight the changes add up and show once after it.
local heldFrom: any = nil
local heldTo: any = nil
function FightScreen.Feedback(before: any, now: any, show: (before: any, now: any) -> ())
	if heldFrom ~= nil then
		heldTo = now
	elseif not fighting then
		show(before, now)
	else
		heldFrom, heldTo = before, now
		FightScreen.After("feedback", function()
			local from, to = heldFrom, heldTo
			heldFrom, heldTo = nil, nil
			show(from, to)
		end)
	end
end

----------------------------------------------------------------------------------------------
-- Sliding the farm HUD away
----------------------------------------------------------------------------------------------
local function move(part: Part, out: boolean)
	local object = part.object
	local running = part.tween
	if running then
		running:Cancel()
	end
	if not out and part.hide then
		object.Visible = true
	end
	local direction = if out then Enum.EasingDirection.In else Enum.EasingDirection.Out
	local tween = TweenService:Create(object, TweenInfo.new(SLIDE_SECONDS, Enum.EasingStyle.Quad, direction), { Position = if out then part.out else part.home })
	part.tween = tween
	if out and part.hide then
		tween.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and fighting then
				object.Visible = false -- off the screen: a controller must not find its buttons
			end
		end)
	end
	tween:Play()
end

-- `out`: where the object goes during a fight. `hide`: also switch Visible off there; only for
-- objects whose Visible nobody else changes.
function FightScreen.Slide(object: GuiObject, out: UDim2, hide: boolean?)
	local part: Part = { object = object, home = object.Position, out = out, hide = hide == true, tween = nil }
	table.insert(parts, part)
	if fighting then
		object.Position = out
		if part.hide then
			object.Visible = false
		end
	end
end

-- Called with true when the fight screen comes on and false when it is over.
function FightScreen.OnChange(listener: (fighting: boolean) -> ())
	table.insert(listeners, listener)
end

-- A controller selection left on something hidden would block every punch.
local function dropSelection(panel: Frame?)
	local selected = GuiService.SelectedObject
	if not selected then
		return
	end
	local hidden = panel ~= nil and selected:IsDescendantOf(panel)
	for _, part in ipairs(parts) do
		hidden = hidden or selected:IsDescendantOf(part.object)
	end
	if hidden then
		GuiService.SelectedObject = nil
	end
end

local function setFighting(on: boolean)
	if on == fighting then
		return
	end
	lastFightAt = os.clock()
	fighting = on
	if on then
		closedPanel = nil
		for _, panel in ipairs(sidePanels) do
			if panel.Visible then
				closedPanel = panel
				panel.Visible = false
			end
		end
		dropSelection(closedPanel)
	else
		local panel = closedPanel
		closedPanel = nil
		local otherOpen = false
		for _, p in ipairs(sidePanels) do
			otherOpen = otherOpen or p.Visible
		end
		if panel and not otherOpen then
			panel.Visible = true
		end
		nextPopupAt = math.max(nextPopupAt, os.clock() + 0.5) -- first the farm HUD, then the news
	end
	for _, part in ipairs(parts) do
		move(part, on)
	end
	for _, listener in ipairs(listeners) do
		local ok, err = pcall(listener, on)
		if not ok then
			warn("[FightScreen] listener failed: " .. tostring(err))
		end
	end
end

local changeStamp = 0
local function onAttribute()
	changeStamp += 1
	local stamp = changeStamp
	if player:GetAttribute("InFight") == true then
		setFighting(true)
		return
	end
	task.delay(BACK_DELAY, function()
		if stamp == changeStamp then
			setFighting(false)
		end
	end)
end

----------------------------------------------------------------------------------------------
-- Roblox's key bar: PlayerGui.AbilitiesGui.AbilityKeybindBar, from the Character Controller
-- Library (seen live 2026-12-19). Only that frame is hidden; the rest of AbilitiesGui stays.
-- Roblox may build it late, show it again or build a new one after a respawn.
----------------------------------------------------------------------------------------------
local BAR_GUI = "AbilitiesGui"
local BAR_NAME = "AbilityKeybindBar"
local barFound = false
-- Its phone buttons for holding things: this game has none, and "Dash" would lie on one of them.
local UNUSED = { GrabButton = true, TriggerButton = true, DropButton = true, OrientButton = true, PositionButton = true }

local function hideBar(bar: Instance)
	if (bar.Name ~= BAR_NAME and not UNUSED[bar.Name]) or not bar:IsA("GuiObject") then
		return
	end
	barFound = barFound or bar.Name == BAR_NAME
	bar.Visible = false
	bar:GetPropertyChangedSignal("Visible"):Connect(function()
		if bar.Visible then
			bar.Visible = false
		end
	end)
end

local function watchAbilitiesGui(gui: Instance)
	if gui.Name ~= BAR_GUI and gui.Name ~= "TouchGui" then
		return
	end
	gui.DescendantAdded:Connect(hideBar)
	for _, d in ipairs(gui:GetDescendants()) do
		hideBar(d)
	end
end

local function hideRobloxBar()
	local playerGui = player:WaitForChild("PlayerGui")
	playerGui.ChildAdded:Connect(watchAbilitiesGui)
	for _, child in ipairs(playerGui:GetChildren()) do
		watchAbilitiesGui(child)
	end
	task.delay(30, function()
		local touch = false
		pcall(function()
			touch = (UserInputService :: any).PreferredInput == (Enum :: any).PreferredInput.Touch
		end)
		if not barFound and not touch then
			warn("[FightScreen] Roblox's key bar (" .. BAR_GUI .. "." .. BAR_NAME .. ") was not found. If it is on the screen, Roblox renamed it.")
		end
	end)
end

----------------------------------------------------------------------------------------------
-- Start (GameplayClient, after the other HUD modules). Slide, After and the others also work
-- before this.
----------------------------------------------------------------------------------------------
function FightScreen.Init(o: Options)
	if started then
		return
	end
	started = true
	sidePanels = o.sidePanels
	for _, panel in ipairs(sidePanels) do
		panel:GetPropertyChangedSignal("Visible"):Connect(function()
			if fighting and panel.Visible then
				closedPanel = nil -- opened on purpose during the fight: that choice counts now
			end
		end)
	end
	-- FarmWorld's parts: it switches their Visible itself, so they only move.
	for _, child in ipairs(o.gui:GetChildren()) do
		if child:IsA("GuiObject") then
			if child.Name == "WorldPill" then
				FightScreen.Slide(child, UDim2.new(0.5, 0, 0, -180))
			elseif child.Name == "SeedBar" then
				FightScreen.Slide(child, UDim2.new(0.5, 0, 1, 140))
			elseif child:IsA("TextLabel") and math.abs(child.Position.Y.Scale - 0.22) < 0.001 then
				-- the "GLOW TIME!" line has no name of its own; it is the only text at this height
				FightScreen.Slide(child, UDim2.fromScale(0.5, -0.6))
			end
		end
	end
	player:GetAttributeChangedSignal("InFight"):Connect(onAttribute)
	player:GetAttributeChangedSignal("InCombat"):Connect(function()
		lastFightAt = os.clock()
	end)
	if player:GetAttribute("InFight") == true then
		setFighting(true)
	end
	task.spawn(hideRobloxBar)
end

return FightScreen
