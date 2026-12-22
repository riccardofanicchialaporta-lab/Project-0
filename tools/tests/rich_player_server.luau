-- datamodel: Server (during a playtest, one player, test store on). Not a test: gives the player a
-- mixed pet collection, Coins, Level 26 and a part-full Fight Luck bar, to look at the menus.
local H, hook, p = game:GetService("HttpService"), game:GetService("ServerStorage").GameplayTestHook, game:GetService("Players"):GetPlayers()[1]
if hook:Invoke("Persistent") then return "STOPPED: real store" end
hook:Invoke("TutorialSkip", p) hook:Invoke("SetCoins", p, 128450) hook:Invoke("SetLevel", p, 26, false) hook:Invoke("Save", p)
local C = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local r = H:JSONDecode(hook:Invoke("Record", p)) r.lock = nil
local V, n = { "Normal", "Shiny", "Gold", "Normal", "Diamond", "Normal", "Ruby", "Rainbow", "Normal", "Silver", "Disco" }, 0
local d = r.data d.pets.owned = {} d.social.guide.pets = {}
for i, id in { "MeadowEgg", "DuskEgg", "ThicketEgg", "TideEgg" } do for j, o in C.Eggs[id].odds do if i < 3 or j % 2 == 1 then
	n += 1 d.pets.owned[tostring(n)] = { species = o.pet, level = n * 3 % 14 + 1, locked = n % 7 == 0, obtainedAt = 1, choice = 0, variant = V[n % #V + 1], huge = n % 9 == 0 } d.social.guide.pets[o.pet] = true
end end end
d.pets.owned["90"] = { species = "DuskRabbit", level = 1, locked = false, obtainedAt = 1, choice = 0, variant = "Normal", huge = false }
d.pets.nextId = 100 d.pets.equipped = { "1", "9", "18" } d.pets.luck = 640
hook:Invoke("ResetProfile", p, H:JSONEncode(r)) task.wait(1.5)
return n .. " pets, luck " .. tostring(p:GetAttribute("FightLuck"))
