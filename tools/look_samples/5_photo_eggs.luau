-- datamodel: Client, during a playtest. Look sample only (D-117): gone when the playtest stops. Run in number order.
-- NG_PHOTO_STUDIO v2
local rgb,V,CF,A=Color3.fromRGB,Vector3.new,CFrame.new,CFrame.Angles local M=Enum.Material
local S=workspace.PhotoStage for _,c in S:GetChildren() do if c:IsA("BasePart") then c:Destroy() end end
local cur:any=S
local function P(size,cf,col,mat,opt) local p=Instance.new("Part") p.Anchored=true p.Size=size p.CFrame=cf p.Color=col p.Material=mat or M.SmoothPlastic if opt then for k,v in opt do (p::any)[k]=v end end p.Parent=cur return p end
for _,y in {900,1500} do local w=P(V(500,300,1),CF(0,y,-60),rgb(0,0,0),M.Neon,{CastShadow=false}) w.Name="Wall" end
local prof={} for i=1,16 do local t=(i-.5)/16 prof[i]=math.sin(math.pi*t^.82)^.62 end
local Y=1500
local function egg(x,y,s,fn) local b=CF(x,y,0)*A(-.1,.62,0)*A(.06,0,0) for i=1,16 do local w=9*s*prof[i] local c,mat,tr=fn(i) local o={Transparency=tr or 0} local cf=b*CF(0,(i-8.5)*.71*s,0) P(V(w,.72*s,w*.56),cf,c,mat,o) P(V(w*.56,.72*s,w),cf,c,mat,o) P(V(w*.84,.72*s,w*.84),cf,c,mat,o) end return b end
-- f: 0 front face, 1 left face, 2 the corner between
local function spot(b,s,f,x,i,w,h,col,mat,out) local R=9*s*prof[i]/2 local q=b*A(0,f==1 and -math.pi/2 or 0,0) local z,xx=R,x*R*.5 if f==2 then xx=-.71*R+x*.1*R z=R*.84 end P(V(w*s,h*s,.4*s),q*CF(xx,(i-8.5)*.71*s,z+(out or 0)*s),col,mat) end
local function flowers(b,s) for _,q in {{0,-.2,5},{0,.5,11},{1,.1,8},{1,.5,4},{1,-.3,12}} do local w=rgb(252,248,230) spot(b,s,q[1],q[2],q[3],2.1,.8,w) spot(b,s,q[1],q[2],q[3],.8,2.1,w) spot(b,s,q[1],q[2],q[3],.8,.8,rgb(240,176,40),nil,.12) end end
local meadow=function(i) return rgb(84,146,58):Lerp(rgb(184,210,112),i/16) end
flowers(egg(-22,Y+7.4,1,meadow),1)
local b=egg(-7.4,Y+7.4,1,function(i) return i<6 and rgb(66,38,100):Lerp(rgb(92,50,120),i/6) or (i<8 and rgb(160,58,88) or rgb(214,104,52):Lerp(rgb(250,190,104),(i-8)/8)) end)
spot(b,1,0,.1,11,2.8,2.8,rgb(255,232,164)) for _,q in {{0,-.4,3},{0,.5,5},{1,.2,3},{1,-.4,5},{0,.1,2}} do spot(b,1,q[1],q[2],q[3],.6,.6,rgb(255,214,140)) end
b=egg(7.4,Y+7.4,1,function(i) return rgb(44,88,46):Lerp(rgb(112,152,70),i/16) end) for i=3,14 do spot(b,1,0,math.sin(i*.9)*1.1,i,1.5,.85,rgb(120,80,44),M.Wood) spot(b,1,1,math.cos(i*.9)*1.1,i,1.5,.85,rgb(120,80,44),M.Wood) if i%3==0 then spot(b,1,0,math.sin(i*.9)*1.1+.7,i,1.2,.9,rgb(170,206,84),nil,.1) spot(b,1,1,math.cos(i*.9)*1.1+.7,i,1.2,.9,rgb(170,206,84),nil,.1) end end
b=egg(22,Y+7.4,1,function(i) return (i%5<2) and rgb(30,96,164) or rgb(60,164,202):Lerp(rgb(176,232,240),i/18) end) for _,q in {{0,.4,12},{0,-.4,8},{1,.3,10},{1,-.3,5}} do spot(b,1,q[1],q[2],q[3],1,1,rgb(240,252,254)) end
local vs={{"Shiny",function(i) return rgb(238,196,120):Lerp(rgb(255,240,196),i/16) end},{"Silver",function(i) return i%5==0 and rgb(250,252,255) or rgb(132,142,158):Lerp(rgb(206,214,226),i/16) end},{"Gold",function(i) return i%5==0 and rgb(255,240,160) or rgb(196,120,14):Lerp(rgb(255,206,70),i/16) end},{"Diamond",function(i) return rgb(60,170,226):Lerp(rgb(196,244,255),i/16) end},{"Ruby",function(i) return rgb(120,4,32):Lerp(rgb(236,40,82),i/16) end},{"Disco",function(i) return rgb(60,40,92) end},{"Rainbow",function(i) return Color3.fromHSV((i/16)*.84,.78,.98) end},{"Huge",meadow}}
for i,v in vs do local n=v[1] local s=n=="Huge" and .84 or .62 b=egg((i-4.5)*7.4+(i==8 and .6 or 0),Y-7.2,s,v[2])
	if n=="Shiny" then for _,q in {{0,0,11,3},{1,.1,6,3.6},{0,.3,4,2}} do spot(b,s,q[1],q[2],q[3],q[4],.5,rgb(255,255,255),M.Neon) spot(b,s,q[1],q[2],q[3],.5,q[4],rgb(255,255,255),M.Neon) end
	elseif n=="Diamond" or n=="Ruby" then local hi=n=="Ruby" and rgb(255,130,156) or rgb(240,254,255) for f=0,1 do for _,q in {{-.45,6,2,4.2},{.55,9,1.4,3.4},{0,12,1.8,2}} do spot(b,s,f,q[1],q[2],q[3],q[4],hi:Lerp(v[2](q[2]),f*.35+.15)) end end
	elseif n=="Disco" then for f=0,1 do for r=2,14,2 do for c=-1,1 do local h=(r*.13+c*.29+f*.4)%1 spot(b,s,f,c*.92,r,1.6,1.15,(r+c)%5==0 and rgb(255,255,255) or Color3.fromHSV(h,.6,1),(r+c)%5==0 and M.Neon or nil) end end end
	elseif n=="Huge" then flowers(b,s) end end
for _,m in S:GetChildren() do if m:IsA("Model") then local cf=m:GetBoundingBox() m:PivotTo(m:GetPivot()+Vector3.new(cf.Position.X*-.1,0,0)) end end
local L=game.Lighting for _,e in L:GetChildren() do if e:IsA("PostEffect") or e:IsA("Atmosphere") then e:Destroy() end end
L.Brightness=2.4 L.Ambient=rgb(120,120,126) L.OutdoorAmbient=rgb(150,150,156) L.ClockTime=14
local cam=workspace.CurrentCamera cam.FieldOfView=30 cam.CFrame=CF(0,900,74) task.wait(1.5) return "ok"
