return function()
local K={} local H=game:GetService("HttpService") K.hook=game.ServerStorage.GameplayTestHook K.p=game.Players:GetPlayers()[1] K.Config=require(game.ReplicatedStorage.Shared.Gameplay.Config)
function K.new() local out,fails={},0 return function(n,ok,d) if not ok then fails+=1 end table.insert(out,(if ok then "PASS " else "FAIL ")..n..(if d~=nil then ": "..tostring(d) else "")) end,function(all) local bad={} for _,l in out do if all or l:sub(1,4)=="FAIL" then table.insert(bad,l) end end return string.format("%d checks, %d failed\n",#out,fails)..table.concat(bad,"\n") end end
function K.data() for _=1,60 do local ok,d=pcall(function() return H:JSONDecode(K.hook:Invoke("Data",K.p)) end) if ok and type(d)=="table" and d.economy then return d end task.wait(.1) end error("no data") end
function K.total(d) d=(d or K.data()).progression local s=d.xp for l=1,d.level-1 do s+=K.Config.XpToNext(l) end return s end
function K.waitFor(s,t) local c=os.clock() while os.clock()-c<s do local g=t() if g then return g end task.wait(.05) end return nil end
function K.phase(n,s) return K.waitFor(s,function() local b=K.hook:Invoke("Bot",K.p) return b and b.phase==n and b end) end
function K.fresh() K.hook:Invoke("ResetProfile",K.p) task.wait(.5) K.hook:Invoke("TutorialSkip",K.p) task.wait(.5) end
return K
end
