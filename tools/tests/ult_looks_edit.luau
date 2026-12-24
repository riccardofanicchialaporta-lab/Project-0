-- datamodel: Edit, or Server during a playtest (Edit keeps an old Config after it changed). Finish plan part 6: runs the drawing of all 60 ultimates and the 180 attacks
-- of the pets through its whole length, with full and with low effects, on copies far above the map.
-- Reports errors, blocks that are not given back, and how many blocks each needs at once. Cleans up after itself.
local src=game:GetService("StarterPlayer").StarterPlayerScripts.Gameplay
local code=Instance.new("Folder") code.Name="FXP_Code" code.Archivable=false
for _,n in {"Looks","Combat"} do src[n]:Clone().Parent=code end
local function mod(n,s) local m=Instance.new("ModuleScript") m.Name=n m.Source=s m.Parent=code end
mod("ClientSettings","local v={} return {Get=function(k) return v[k] or false end,v=v}")
mod("PetBodies","local M={errs={},n=0} function M.Act(o,s,fn) M.n+=1 for i=0,20 do local ok,r=pcall(fn,s*i/20,CFrame.new(3,1500,2)) if not ok then table.insert(M.errs,tostring(r)) elseif r and (r.X~=r.X) then table.insert(M.errs,'NaN') end end return true end function M.Hide() end function M.Where() return 'GravelHound',CFrame.new(3,1500,2) end return M")
code.Parent=game.ServerStorage
local out={}
local ok,err=pcall(function()
local U,S,W=require(code.Combat.UltLooks),require(code.Combat.FxStage),require(code.Combat.FxWorld)
local P,B,CS=require(code.Combat.PetMoveLooks),require(code.PetBodies),require(code.ClientSettings)
local C=require(game.ReplicatedStorage.Shared.Gameplay.Config).Combat
W.Get().Archivable=false
local WHAT={Crash="fall",Dive="hunt",Rain="drop",Swarm="drop",Ring="ring",Quake="quake",Pull="whirl",Flurry="slash",Cage="cage",Howl="howl",Eclipse="dark"}
local real=S.Act local mine={} S.Act=function(s) local a=real(s) table.insert(mine,a) return a end
local errs={}
local function run(tag) for _,a in mine do for i=0,24 do local ok,e=pcall(S.Hold,a,a.life*i/24*0.999) if not ok then table.insert(errs,tag..": "..tostring(e)) break end end end
	local _,used=S.Parts() for _,a in mine do a:Stop() end table.clear(mine) local _,left=S.Parts() if left~=0 then table.insert(errs,tag.." left "..left) end return used end
S.Still(true)
for _,low in {false,true} do CS.v.lowEffects=low
	local most,who,count,sum,hist=0,"",0,0,{}
	for id,u in C.ultimates do for _,w in (u.kind=="Dive" and {"hunt","lock"} or {WHAT[u.kind] or "run"}) do for _,fake in (u.kind=="Copies" and {true,false} or {false}) do
		local x=U.Context(id,nil,Vector3.new(0,1500,0),Vector3.new(.6,0,-.8),w=="lock" and .45 or (u.kind=="Rain" or u.kind=="Swarm") and (u.lead or .5) or u.windup)
		if not x then table.insert(errs,"no look "..id) continue end
		x.fake=fake x.beat=2 x.safe=Vector3.new(12,1500,0)
		local ok2,e=pcall(function() U.Kinds[w](x) U.Caster(x) end) if not ok2 then table.insert(errs,id..": "..tostring(e)) end
		local n=run(id) if w=="drop" then n*=3 elseif u.kind=="Copies" then n*=4 end -- that many run at the same time
		sum+=n count+=1 if n>most then most,who=n,id end if n>250 then table.insert(hist,id.."="..n) end
	end end task.wait() end
	table.insert(out,(low and "low" or "full").." acts "..count.." average blocks "..math.floor(sum/count).." most "..most.." "..who.." | over 250: "..table.concat(hist,", "))
end
CS.v.lowEffects=false
local man=Instance.new("Model") man.Name="FXP_Man" for n,o in {HumanoidRootPart=Vector3.zero,RightHand=Vector3.new(1,0,-1)} do local p=Instance.new("Part") p.Name=n p.Anchored=true p.Position=Vector3.new(0,1503,0)+o p.Parent=man end man.Parent=workspace
local foe=man:Clone() foe:PivotTo(CFrame.new(0,1503,-9)) foe.Parent=workspace
local moves,big=0,{0,""}
local BASE={position=Vector3.new(0,1503,0),direction=Vector3.new(0,0,-1)}
for id,pet in C.pets do man:SetAttribute("BattlePet",id) for slot,moveId in pet.attacks do local m=C.petMoves[moveId] moves+=1
	local function fx(o) local t={attacker=man,move=moveId} for k,v in BASE do t[k]=v end for k,v in o or {} do t[k]=v end return t end
	local stay=m.hold or m.seconds or m.cloudSeconds or 1
	local n=0 local function go(tag) n=math.max(n,run(moveId.." "..tag)) end
	local ok3,e=pcall(function()
		if m.windup>0 then P.Windup(fx(),m.windup) go("windup") end
		if not P.Move(fx({duration=stay})) then error("not drawn") end go("move")
		if m.kind~="trap" then P.Move(fx({duration=stay,target=foe})) else P.Move(fx({duration=stay})) P.Move(fx({duration=m.hold,target=foe})) end go("target")
		local W={pounce={"spot"},rain={"spot"},upheaval={"spot"},burrow={"hunt","lock"},dive={"hunt","lock"},charge={"run"},line={"run"},spit={"shot","burst"},ring={"ring"},orbit={"orbit"},cloud={"cloud"},ambush={"ready","strike"}}
		for beat=1,2 do for _,w in W[m.kind] or {} do P.On(fx({what=w,beat=beat,target=foe,far={20,20,20,20,20},duration=w=="lock" and .4 or m.seconds or m.windup})) end go("look "..beat) end
		P.Move(fx({duration=stay})) P.On(fx({what="stop"})) go("stop") P.Move(fx({duration=stay})) P.On(fx({what="end"})) go("end")
		if slot==1 then P.Hit(man,foe,foe.HumanoidRootPart.Position) run("hit") end end)
	if n>big[1] then big={n,moveId} end
	if not ok3 then table.insert(errs,moveId..": "..tostring(e)) end end task.wait() end
table.insert(out,"most blocks for one attack: "..big[1].." "..big[2])
S.Still(false)
table.insert(out,"attacks "..moves..", body acts "..B.n..", body errors "..#B.errs.." "..tostring(B.errs[1]))
table.insert(out,"errors "..#errs) for i=1,math.min(12,#errs) do table.insert(out,errs[i]) end
end)
if not ok then table.insert(out,"CRASH "..tostring(err)) end
code:Destroy() for _,n in {"CombatFxLocal","FXP_Man"} do local f=workspace:FindFirstChild(n) while f do f:Destroy() f=workspace:FindFirstChild(n) end end
return table.concat(out,"\n")
