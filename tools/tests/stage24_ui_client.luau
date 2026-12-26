-- datamodel: Client (during a playtest, one player, ServerStorage.UseTestStore = true). Stage 24A
-- UI test (D-113, D-136): the top icons and side tiles, one panel at a time, every way to close, keys, the
-- teleport tiles, settings sent to the server and shown again, the fight hiding the menu, and
-- no overlapping frames at the current screen size. Takes about 1 minute (the four teleports
-- wait out the 10 s cooldown).
-- Scripts cannot click or press keys, so it uses the Studio-only BindableFunction
-- GameplayHUD.NG_UITest, which calls the same functions as a real tap or key.
-- Set LAYOUT_ONLY = true to run only section 9 (for other screen sizes: switch the device in
-- the Device Simulator first, from the Client datamodel).
-- After it, run tools/tests/stage24_settings_server.luau (Server) for the saved values.
local LAYOUT_ONLY = false
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Remotes = game:GetService("ReplicatedStorage").Shared.Gameplay.Remotes
local p = Players.LocalPlayer
local hud = p.PlayerGui:WaitForChild("GameplayHUD")
local hook = hud:WaitForChild("NG_UITest", 10)
local row = hud:WaitForChild("TopRow"):WaitForChild("TopMenu") -- round icons in Roblox's top row
local side = hud:WaitForChild("SideRow"):WaitForChild("SideMenu") -- Shop, Bag, Pets (D-136)
local more = hud:WaitForChild("MoreList")
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
end
local function press(id) local r = hook:Invoke("press", id) task.wait(0.15) return r end
local function key(k) hook:Invoke("key", k) task.wait(0.15) end
local function waitFor(f, seconds)
	local t = os.clock()
	while os.clock() - t < (seconds or 5) do
		if f() then return true end
		task.wait(0.1)
	end
	return f()
end
-- the side panels are the frames with a Close button
local function panels()
	local list = {}
	for _, c in ipairs(hud:GetChildren()) do
		if c:IsA("Frame") and c:FindFirstChild("Close") then list[c.Name] = c end
	end
	list.PetMenu = p.PlayerGui.PetMenuGui.PetMenu -- the big Eggs / Pets / Shop window (D-123)
	return list
end
local function openNames()
	local names = {}
	for name, f in pairs(panels()) do if f.Visible then table.insert(names, name) end end
	table.sort(names)
	return table.concat(names, ",")
end
local function rect(o) return o.AbsolutePosition, o.AbsolutePosition + o.AbsoluteSize end
local function overlap(a, b)
	local a0, a1 = rect(a)
	local b0, b1 = rect(b)
	return a0.X < b1.X - 1 and b0.X < a1.X - 1 and a0.Y < b1.Y - 1 and b0.Y < a1.Y - 1
end
local function visibleTiles(from)
	local ids = {}
	local tiles = {}
	for _, b in ipairs((from or row):GetChildren()) do
		if b:IsA("GuiButton") and b.Visible then table.insert(tiles, b) end
	end
	table.sort(tiles, function(x, y) return x.LayoutOrder < y.LayoutOrder end)
	for _, b in ipairs(tiles) do table.insert(ids, (b.Name:gsub("^Btn_", ""))) end
	return ids
end
local PANELS = {
	bag = "Inventory", pets = "PetMenu", level = "LevelPanel",
	daily = "Daily", guide = "FieldGuide", farmcrew = "FarmHelpers", top = "Leaderboards",
	settings = "Settings", help = "HelpBook",
	shop = "PetMenu", codes = "Codes", -- Stage 24B
}
local IN_MORE = { daily = true, guide = true, farmcrew = true, top = true, settings = true, help = true, codes = true, level = true }

if not LAYOUT_ONLY then
	-- 0. a new player sees only the tiles for things already met (TUTORIAL.md 3, rule 4)
	if not row.Btn_farm.Visible then
		local ids = table.concat(visibleTiles(), ",")
		-- Part 8: the Bag comes after the first crop (step 2), Pets after the first pet (step 6)
		check("tutorial: no places in the top row yet", ids == "more", ids)
		local moreIds = {}
		for _, b in ipairs(more:GetChildren()) do if b:IsA("GuiButton") and b.Visible then table.insert(moreIds, b.Name) end end
		check("tutorial: More holds only Settings", table.concat(moreIds, ",") == "Btn_settings", table.concat(moreIds, ","))
		Remotes.TutorialAction:FireServer("skip")
	else
		table.insert(out, "SKIP tutorial view: this profile has finished the tutorial")
	end
	check("after the tutorial the full row shows", waitFor(function() return row.Btn_farm.Visible and side.Btn_shop.Visible end, 10))
	task.wait(1.5) waitFor(function() return not p:GetAttribute("HatchScene") end, 60) -- D-126: skipping gives the first pet with its hatch show; menu keys wait for it

	-- 1. four round icons and three tiles, touch-sized
	local ids = table.concat(visibleTiles(), ",")
	check("top row: 4 icons in order", ids == "farm,spawn,arena,more", ids)
	ids = table.concat(visibleTiles(side), ",")
	check("side: 3 tiles in order", ids == "shop,bag,pets", ids)
	local small = {}
	for _, from in ipairs({ row, side }) do
		for _, b in ipairs(from:GetChildren()) do
			if b:IsA("GuiButton") and (b.Size.X.Offset < 44 or b.Size.Y.Offset < 44) then table.insert(small, b.Name) end
		end
	end
	check("row: every tile is at least 44 x 44 (before screen scaling)", #small == 0, table.concat(small, ","))
	check("row: no Ranked tile (D-079)", hud:FindFirstChild("Btn_ranked", true) == nil)
	local free = game:GetService("GuiService").TopbarInset
	check("row: stands in the free part of Roblox's top row", hud.IgnoreGuiInset == false and row.AbsolutePosition.Y + row.AbsoluteSize.Y <= 1 and row.AbsolutePosition.X >= free.Min.X - 1, tostring(row.AbsolutePosition) .. " free from " .. free.Min.X)

	-- 2. every tile opens its panel, alone
	for id, name in pairs(PANELS) do
		hook:Invoke("key", "Escape") -- start with nothing open
		task.wait(0.1)
		if IN_MORE[id] then
			press("more")
			check(id .. ": More opens", more.Visible)
		end
		press(id)
		check(id .. ": opens " .. name .. " and nothing else", openNames() == name, openNames())
		check(id .. ": the More list closed", not more.Visible)
	end
	press("help")
	local lessonRows = 0
	for _, c in ipairs(hud.HelpBook.List:GetChildren()) do if c.Name:match("^Lesson_") then lessonRows += 1 end end
	local lessonCount = 0
	for _ in pairs(Config.Lessons) do lessonCount += 1 end
	check("help: one row per lesson", lessonRows == lessonCount and lessonCount > 0, lessonRows .. "/" .. lessonCount)

	-- 3. one panel at a time
	key("Escape")
	press("bag")
	press("pets")
	check("one at a time: Pets replaces Bag", openNames() == "PetMenu", openNames())
	press("more")
	check("one at a time: opening More closes the panel", more.Visible and openNames() == "", openNames())
	press("bag")
	check("one at a time: a panel closes More", not more.Visible and openNames() == "Inventory", openNames())
	press("bag")
	check("the same tile again closes its panel", openNames() == "", openNames())

	-- 4. every way to close
	press("pets")
	key("Escape")
	check("close: Esc", openNames() == "", openNames())
	press("more")
	key("Escape")
	check("close: Esc closes More", not more.Visible)
	press("level")
	hook:Invoke("click")
	task.wait(0.15)
	check("close: a click on the world", openNames() == "", openNames())
	press("bag")
	hook:Invoke("select", "bag")
	hook:Invoke("pad", "ButtonB")
	task.wait(0.15)
	check("close: B on a controller (selection in the menu)", openNames() == "", openNames())
	hook:Invoke("pad", "DPadUp")
	task.wait(0.1)
	check("controller: D-pad up selects the first tile", hook:Invoke("selected") == "Btn_farm", hook:Invoke("selected"))
	game:GetService("GuiService").SelectedObject = nil
	press("pets")
	local close = hud.Inventory.Close
	check("close: each panel has an X of at least 40 px", close.Size.X.Offset >= 40 and close.Size.Y.Offset >= 40)
	key("Escape")

	-- 5. keys
	for k, name in pairs({ I = "Inventory", P = "PetMenu", K = "LevelPanel", T = "Daily", B = "FieldGuide", H = "FarmHelpers", L = "Leaderboards" }) do
		key(k)
		check("key " .. k .. " opens " .. name, openNames() == name, openNames())
		key("Escape")
	end

	-- 6. a dot marks something to claim; More shows the dot of what it hides
	local dailyHot = more.Btn_daily.Dot.Visible
	local hiddenHot = false
	for _, b in ipairs(more:GetChildren()) do
		if b:IsA("GuiButton") and b.Visible and b.Dot.Visible then hiddenHot = true end
	end
	check("dots: More has a dot when a tile inside has one", row.Btn_more.Dot.Visible == hiddenHot, "daily " .. tostring(dailyHot))

	-- 7. teleport tiles (the server moves the player; 10 s apart). D-148: Plaza and Arena need the Teleport Pass.
	-- With it (first, on the Server: hook:Invoke("Shop", player, "Teleport", true)) all three are tried, without it the locks.
	local function pos() return p.Character and p.Character:GetPivot().Position end
	local spots = {}
	local lock = row.Btn_spawn:FindFirstChild("Lock", true)
	local pass_ = not (lock and lock.Visible)
	table.insert(out, "NOTE teleport tried " .. (if pass_ then "with" else "without") .. " the Teleport Pass")
	if not pass_ then
		for _, id in ipairs({ "spawn", "arena" }) do
			local before = pos()
			press(id)
			task.wait(1.2)
			check("teleport: " .. id .. " is locked without the pass", (pos() - before).Magnitude < 3 and row["Btn_" .. id]:FindFirstChild("Lock", true).Visible)
		end
		check("teleport: your own farm has no lock", row.Btn_farm:FindFirstChild("Lock", true) == nil)
	end
	for i, id in ipairs(if pass_ then { "spawn", "arena", "farm" } else {}) do
		if i > 1 then task.wait(Config.Travel.cooldownSeconds + 0.5) end
		local before = pos()
		press(id)
		local moved = waitFor(function() return (pos() - before).Magnitude > 15 end, 3)
		spots[id] = pos()
		check("teleport: " .. id .. " moves the player", moved, math.floor((pos() - before).Magnitude))
		if id == "spawn" then
			task.wait(0.3)
			local here = pos()
			press("arena")
			task.wait(0.6)
			check("teleport: a second trip inside 10 s is refused", (pos() - here).Magnitude < 3)
			check("teleport: tiles fade while waiting", row.Btn_arena.Icon.ImageTransparency > 0.3)
		end
	end
	local spot = workspace.NightgardenMap.ArenaDistrict:FindFirstChild("ArrivalSpot")
	check("teleport: Arena lands on the way to the gate (within 10 studs)", not pass_ or spot and (spots.arena - spot.Position).Magnitude < 10, pass_ and spot and math.floor((spots.arena - spot.Position).Magnitude))

	-- 8. settings: sent to the server, saved, and shown again from the state
	local S = Remotes.SetSetting
	local wanted = { keyGuide = false, largeText = true, reduceFlashing = true, cameraShake = false, farmInvites = false, duelOffers = false, soundVolume = 3, musicVolume = 0 }
	for name, value in pairs(wanted) do
		S:FireServer(name, value)
		task.wait(0.6) -- the server allows one setting every 0.3 s
	end
	-- bad values the server must ignore
	for _, bad in ipairs({ { "soundVolume", 11 }, { "soundVolume", 0 / 0 }, { "soundVolume", 3.5 }, { "musicVolume", "5" }, { "largeText", "yes" }, { "hacker", true }, { "soundVolume", -1 } }) do
		S:FireServer(bad[1], bad[2])
		task.wait(0.4)
	end
	task.wait(1)
	press("more")
	press("settings")
	local list = hud.Settings.List
	check("settings: sound shows 3 (bad values ignored)", list.Set_soundVolume:FindFirstChildOfClass("TextLabel").Text:match(": 3$") ~= nil, list.Set_soundVolume:FindFirstChildOfClass("TextLabel").Text)
	check("settings: music shows 0", list.Set_musicVolume:FindFirstChildOfClass("TextLabel").Text:match(": 0$") ~= nil)
	check("settings: sound volume reaches the sounds (effects group 0.3)", math.abs(SoundService.NG_Effects.Volume - (if workspace:GetAttribute("NGQuiet") then 0 else 0.3)) < 0.001, SoundService.NG_Effects.Volume)
	check("settings: Key guide OFF hides the key guide", list.Set_keyGuide.Text:match("OFF$") ~= nil and p.PlayerGui.KeyGuide.Enabled == false)
	local sc = hud.UIScale.Scale
	check("settings: Bigger text ON scales the HUD by 1.15", list.Set_largeText.Text:match("ON$") ~= nil and (math.abs(sc - 1.15) < 0.01 or math.abs(sc - 0.82 * 1.15) < 0.01 or math.abs(sc - 1.2 * 1.15) < 0.01), sc)
	check("settings: Fewer flashes, Camera shake, 1v1 offers, Farm invites shown", list.Set_reduceFlashing.Text:match("ON$") and list.Set_cameraShake.Text:match("OFF$") and list.Set_duelOffers.Text:match("OFF$") and list.Set_farmInvites.Text:match("OFF$"))
	check("settings: 10 rows with pictures", #list:GetChildren() >= 10 and list.Set_easyPull.Text:sub(1, 1) ~= " ")
	key("Escape")
	-- back to the defaults (the server test checks saving with its own hook)
	for name in pairs(wanted) do
		S:FireServer(name, ({ keyGuide = true, largeText = false, reduceFlashing = false, cameraShake = true, farmInvites = true, duelOffers = true, soundVolume = 8, musicVolume = 5 })[name])
		task.wait(0.4)
	end
	task.wait(1)
	check("settings: back to defaults (key guide again, below Level 4)", p.PlayerGui.KeyGuide.Enabled == (game:GetService("UserInputService").PreferredInput ~= Enum.PreferredInput.Touch and (p:GetAttribute("Level") or 1) < 4))

	-- 9a. a fight hides the menu (D-100) and brings it back
	press("more")
	p:SetAttribute("InFight", true)
	task.wait(0.8)
	check("fight: the menu and the More list are hidden", row.Visible == false and side.Visible == false and not more.Visible)
	p:SetAttribute("InFight", nil)
	-- the farm HUD comes back after a short calm moment and a slide (about 1 s)
	check("fight over: the menu is back", waitFor(function() return row.Visible == true and row.Position.Y.Offset == 0 and side.Position.X.Offset == 0 end, 4))
end

-- 9. nothing overlaps at this screen size
local vp = workspace.CurrentCamera.ViewportSize
local column = hud.PurseCorner.Column
local pill = hud:FindFirstChild("WorldPill", true)
local keys = p.PlayerGui:FindFirstChild("KeyGuide")
local keyList = keys and keys:FindFirstChild("Keys")
local H = hud.AbsoluteSize -- the HUD area (the screen under the Roblox top bar)
local function inside(o) local a, b = rect(o) return a.X >= -1 and a.Y >= -60 and b.X <= H.X + 1 and b.Y <= H.Y + 1 end
check(("layout %dx%d: the menu row is on screen"):format(vp.X, vp.Y), inside(row), tostring(row.AbsoluteSize))
check("layout: the top icons, the side tiles and the purse corner do not overlap", not overlap(row, column) and not overlap(side, column) and not overlap(row, side))
if pill and pill.Visible and pill.Text ~= "" then
	check("layout: menu row and the night/weather pill do not overlap", not overlap(row, pill))
	local hit = p.PlayerGui:FindFirstChild("CombatHUD") and p.PlayerGui.CombatHUD:FindFirstChild("Strike")
	if hit and hit.Visible then
		check("layout: the night/weather pill is clear of the phone HIT button", not overlap(pill, hit))
	end
end
local smallest = math.huge
for _, from in ipairs({ row, side }) do
	for _, b in ipairs(from:GetChildren()) do
		if b:IsA("GuiButton") and b.Visible then smallest = math.min(smallest, b.AbsoluteSize.X, b.AbsoluteSize.Y) end
	end
end
check("layout: every menu tile is at least 44 px on this screen", smallest >= 44, math.floor(smallest))
hook:Invoke("key", "Escape")
for id, name in pairs(PANELS) do
	if IN_MORE[id] then press("more") end
	press(id)
	local f = panels()[name]
	if name == "PetMenu" then -- the big window lies over the farm screen on purpose
		task.wait(0.5)
		local a, b = rect(f.Holder.Window)
		check("layout: " .. id .. " window is on screen", a.X >= -1 and b.X <= vp.X + 1 and b.Y <= vp.Y + 1, tostring(f.Holder.Window.AbsoluteSize))
		local tiny = {}
		for _, x in ipairs(f:GetDescendants()) do
			if x:IsA("TextButton") and x.Selectable and x.Visible and x.AbsoluteSize.Y > 0 and x.AbsoluteSize.Y < (if game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Touch then 40 else 28) then table.insert(tiny, x.Name) end
		end
		check("layout: " .. id .. " buttons are big enough", #tiny == 0, #tiny > 0 and table.concat(tiny, ",") or nil)
		hook:Invoke("key", "Escape")
		continue
	end
	-- Part 8: panels open in the middle, over the farm screen, and stay clear of the menu row
	check("layout: " .. name .. " is on screen and clear of the menu", f and inside(f) and not overlap(f, row), f and tostring(f.AbsoluteSize))
	check("layout: " .. name .. " hides the key guide, the tiles and the purse", (not keys or not keys.Enabled) and not hud.SideRow.Visible and not hud.PurseCorner.Visible)
	hook:Invoke("key", "Escape")
end
press("more")
check("layout: the More list is on screen", inside(more), tostring(more.AbsoluteSize))
hook:Invoke("key", "Escape")

return string.format("%d passed, %d failed (viewport %dx%d, scale %.2f)\n%s", pass, fail, vp.X, vp.Y, hud.UIScale.Scale, table.concat(out, "\n"))
