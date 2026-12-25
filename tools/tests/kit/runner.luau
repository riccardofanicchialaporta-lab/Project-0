return function(fresh) -- runs tests one after another: RUN{"name", "name:1"} (":1" sets ULT_PART and SURPRISE_PART), SHOW() gives the failures
local p repeat task.wait(.3) p=game.Players:GetPlayers()[1] until p and p.Character and p:GetAttribute("CropPlotId")
task.wait(4) local T=game.ServerStorage.NG_Tests _G.R={} _G.NOW="" local h=game.ServerStorage.GameplayTestHook
if h:Invoke("Persistent") then error("REAL STORE") end
if fresh then h:Invoke("ResetProfile",p) task.wait(1) h:Invoke("TutorialSkip",p) task.wait(1) end
_G.RUN=function(list) task.spawn(function() for _,n in list do _G.NOW=n local c=os.clock() local name,part=table.unpack(n:split(":")) part=tonumber(part) _G.ULT_PART,_G.SURPRISE_PART=part,part local ok,r=pcall(function() local a = require(T[name])(part) local W = { arena_circles = function() return _G.arenaCircles ~= "running" and _G.arenaCircles end, tutorial = function() local x = _G.TUT(1) return x:sub(1, 5) == "done:" and x end } if W[name] then local t = os.clock() repeat task.wait(1) a = W[name]() until a or os.clock() - t > 300 end return a end) _G.R[n]=string.format("[%s %.0fs %s]\n%s",n,os.clock()-c,ok and "" or "ERROR",tostring(r)) task.wait(1) end _G.NOW="done" end) end
_G.SHOW=function(s) local c=os.clock() repeat task.wait(1) until _G.NOW=="done" or os.clock()-c>(s or 0) local o={"now: ".._G.NOW} for n,r in _G.R do local keep={} for l in r:gmatch("[^\n]+") do if l:sub(1,4)~="PASS" then table.insert(keep,l) end end table.insert(o,table.concat(keep,"\n")) end return table.concat(o,"\n") end
end
