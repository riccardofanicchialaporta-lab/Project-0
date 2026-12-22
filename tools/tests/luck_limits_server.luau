-- datamodel: Server (one player, test store on). D-123: what fills the Egg Luck bar and its limits
-- (hits, the same opponent, a day, saved). RESETS the test player.
local H, hook, p = game:GetService("HttpService"), game:GetService("ServerStorage").GameplayTestHook, game:GetService("Players"):GetPlayers()[1]
if hook:Invoke("Persistent") then return "STOPPED: real save" end
local F = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config).FightLuck
local out, pass, fail = {}, 0, 0
local function check(name, ok, info) if ok then pass += 1 else fail += 1 end table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or "")) end
local function data() for _ = 1, 60 do local ok, d = pcall(function() return H:JSONDecode(hook:Invoke("Data", p)) end) if ok and type(d) == "table" and d.pets then return d end task.wait(0.1) end error("no data") end
local function bar(what, n) return hook:Invoke("FightLuck", p, what, n) end
hook:Invoke("ResetProfile", p) data() hook:Invoke("TutorialSkip", p)
local id = -math.random(1000, 900000) -- pretend opponents, new ones on every run
local function foe() id -= 1 return id end
bar("set", 0)
check("a hit adds 15, the last hit 60", bar("hit", false) == F.hit and bar("hit", true) == F.hit + F.dummyWin)
for _ = 1, 60 do bar("hit", true) end
check("hits stop at 300 of 1000", bar("hit", true) == F.hitLimit and F.hitLimit == 300)
local a = foe()
check("a won 1v1 adds 500", bar("win", a) == F.hitLimit + F.win)
bar("set", 0)
check("the same opponent again counts nothing", bar("win", a) == 0 and bar("lose", a) == 0)
check("a lost 1v1 against another adds 200", bar("lose", foe()) == F.lose)
for _ = 1, F.perDay - 2 do bar("set", 0) bar("win", foe()) end
bar("set", 0)
check("after 20 paid 1v1s today a win adds nothing", bar("win", foe()) == 0, data().social.arena.lucky)
hook:Invoke("Rejoin", p, 0) data()
check("the daily count is saved (changing server does not help)", data().social.arena.lucky == F.perDay and bar("win", foe()) == 0)
check("hits still count", bar("hit", false) == F.hit)
hook:Invoke("Save", p)
local rec = H:JSONDecode(hook:Invoke("Record", p)) rec.lock = nil
rec.data.social.arena.luckDay -= 1
hook:Invoke("ResetProfile", p, H:JSONEncode(rec)) data() bar("set", 0)
check("the next day it works again", bar("win", foe()) == F.win)
rec.data.social.arena.luckDay, rec.data.social.arena.lucky = "x", -5
hook:Invoke("ResetProfile", p, H:JSONEncode(rec))
local d = data()
check("nonsense in the save is cleaned", d.social.arena.luckDay == 0 and d.social.arena.lucky == 0)
rec.data.social.arena = nil
hook:Invoke("ResetProfile", p, H:JSONEncode(rec))
check("a save without these numbers loads", data().social.arena.lucky == 0)
hook:Invoke("ResetProfile", p)
return string.format("luck_limits: %d passed, %d failed\n", pass, fail) .. table.concat(out, "\n")
