-- datamodel: Server (during a playtest, one player, ServerStorage.UseTestStore = true).
-- Stage 24A settings (D-113): the server accepts only known settings with the right type and
-- range, saves them, and cleans them on load (old saves without them get the defaults; wrong
-- values are fixed). Uses the Studio-only hook and the in-memory store. Never real data.
-- Section B (farm invites off) needs three players: it is at the end of this file, commented out.
local H = game:GetService("HttpService")
local hook = game:GetService("ServerStorage").GameplayTestHook
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
if game:GetService("ServerStorage"):GetAttribute("UseTestStore") ~= true then
	return "STOPPED: this playtest uses the real save. Set ServerStorage.UseTestStore = true first."
end
local p = game:GetService("Players"):GetPlayers()[1]
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
end
local function data()
	for _ = 1, 40 do
		local raw = hook:Invoke("Data", p)
		local d = raw and H:JSONDecode(raw)
		if type(d) == "table" and d.settings then return d end
		task.wait(0.25)
	end
end
local function set(name, value) return hook:Invoke("Setting", p, name, value) end

-- A. what the server accepts
check("a known switch is saved", set("largeText", true) == true and data().settings.largeText == true)
check("a volume 0-10 is saved", set("soundVolume", 4) == 4)
check("volume 11 is refused", set("soundVolume", 11) == 4)
check("volume -1 is refused", set("soundVolume", -1) == 4)
check("volume 2.5 is refused", set("soundVolume", 2.5) == 4)
check("volume NaN is refused", set("soundVolume", 0 / 0) == 4)
check("a volume as text is refused", set("musicVolume", "5") == Config.SettingsDefaultVolume.music)
check("a switch as text is refused", set("keyGuide", "no") == true)
check("an unknown setting is refused", set("hacker", true) == nil and data().settings.hacker == nil)

-- saved and loaded again
set("keyGuide", false)
set("farmInvites", false)
hook:Invoke("Save", p)
local rec = H:JSONDecode(hook:Invoke("Record", p))
local s = rec.data.settings
check("saved: the new settings are in the record", s.largeText == true and s.keyGuide == false and s.farmInvites == false and s.soundVolume == 4, H:JSONEncode({ s.largeText, s.keyGuide, s.farmInvites, s.soundVolume }))
check("saved with a known schema (cleaning fills the defaults; v11 since Stage 24B)", rec.schemaVersion >= 10, rec.schemaVersion)

-- an old save (before Stage 24A): none of the new settings
rec.lock = nil
for _, name in ipairs({ "farmInvites", "keyGuide", "cameraShake", "reduceFlashing", "largeText", "soundVolume", "musicVolume" }) do
	rec.data.settings[name] = nil
end
hook:Invoke("ResetProfile", p, H:JSONEncode(rec))
local d = data()
s = d.settings
check("old save: gets the defaults", s.farmInvites == true and s.keyGuide == true and s.cameraShake == true and s.reduceFlashing == false and s.largeText == false and s.soundVolume == Config.SettingsDefaultVolume.sound and s.musicVolume == Config.SettingsDefaultVolume.music, H:JSONEncode(s))
check("old save: lessons and duel offers kept", type(s.lessons) == "table" and s.duelOffers ~= nil)

-- a broken save: wrong types and out of range
hook:Invoke("Save", p)
rec = H:JSONDecode(hook:Invoke("Record", p))
rec.lock = nil
rec.data.settings.soundVolume = 99
rec.data.settings.musicVolume = -3
rec.data.settings.largeText = "yes"
rec.data.settings.cameraShake = false
rec.data.settings.bogus = 1
hook:Invoke("ResetProfile", p, H:JSONEncode(rec))
s = data().settings
check("broken save: volume 99 becomes 10, -3 becomes 0", s.soundVolume == Config.SettingsVolumeMax and s.musicVolume == 0, tostring(s.soundVolume) .. "/" .. tostring(s.musicVolume))
check("broken save: 'yes' is not ON; a real OFF is kept", s.largeText == false and s.cameraShake == false)
check("broken save: unknown keys are dropped", s.bogus == nil)

-- leave a fresh player
hook:Invoke("ResetProfile", p)
return string.format("%d passed, %d failed\n%s", pass, fail, table.concat(out, "\n"))

--[[ B. Farm invites off (needs THREE players; run on the Server of a 3-player test, see
     stage23_friends_server.luau for how to start one). Run it BEFORE stage23_friends_server
     (that file ends with a player leaving). Result 2026-12-21: 5 passed, 0 failed.
local Players = game:GetService("Players")
local hook = game:GetService("ServerStorage").GameplayTestHook
if game:GetService("ServerStorage"):GetAttribute("UseTestStore") ~= true then return "STOPPED: real save" end
local list = Players:GetPlayers()
table.sort(list, function(x, y) return x.Name < y.Name end)
local a, c = list[1], list[3]
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
end
for _, p in ipairs(list) do hook:Invoke("ResetProfile", p) end
local t0 = os.clock()
while os.clock() - t0 < 10 and not (hook:Invoke("Data", a) and hook:Invoke("Data", c) and a:GetAttribute("CropPlotId")) do task.wait(0.1) end
for _, p in ipairs(list) do hook:Invoke("TutorialSkip", p) hook:Invoke("SetLevel", p, 10) end
hook:Invoke("RolePassTime", a, 3600)
check("c turns farm invites off", hook:Invoke("Setting", c, "farmInvites", false) == false)
task.wait(0.6)
local r = hook:Invoke("RoleDo", a, "invite", c, "Helper")
check("an invite to c is refused with a plain reason", type(r) == "table" and not r.ok and r.code == "blocked" and tostring(r.message):find("isn't taking farm invites", 1, true) ~= nil, type(r) == "table" and (tostring(r.code) .. " / " .. tostring(r.message)) or tostring(r))
check("c has no open invite", hook:Invoke("RoleOpenInvite", c) == nil)
task.wait(0.4)
check("c turns farm invites on again", hook:Invoke("Setting", c, "farmInvites", true) == true)
task.wait(0.6)
r = hook:Invoke("RoleDo", a, "invite", c, "Helper")
check("now the invite reaches c", type(r) == "table" and r.ok and hook:Invoke("RoleOpenInvite", c) ~= nil, type(r) == "table" and tostring(r.code) or tostring(r))
return string.format("%d passed, %d failed\n%s", pass, fail, table.concat(out, "\n"))
]]
