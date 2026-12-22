-- datamodel: Client, during a playtest. Look sample only (D-117): gone when the playtest stops. Run in number order.
-- NG_FARM_SAMPLE v2 patch
local rgb,V,CF,A=Color3.fromRGB,Vector3.new,CFrame.new,CFrame.Angles
local F=workspace.FarmLookSample local pl=game.Players.LocalPlayer
local M=Enum.Material local rnd=Random.new(11)
for _,g in pl.PlayerGui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled=false end end
local cur:any=F
local function P(size,cf,col,mat,opt) local p=Instance.new("Part") p.Anchored=true p.Size=size p.CFrame=cf p.Color=col p.Material=mat or M.SmoothPlastic if opt then for k,v in opt do (p::any)[k]=v end end p.Parent=cur return p end
local function grp(n) local o=F:FindFirstChild(n) if o then o:Destroy() end local m=Instance.new("Model") m.Name=n m.Parent=F cur=m return m end
local G1,G2=rgb(74,122,48),rgb(92,142,56)
for _,p in F.Ground:GetChildren() do if p.Size.X>50 then p.Color=G1 p.Material=M.Grass else p.Color=G2 p.Material=M.Grass end end
for _,p in F.Beds:GetChildren() do local s=p.Size if s.X==13 and s.Z==13 then p.Color=rgb(104,70,46) p.Material=M.Ground elseif s.Y>1.5 then p.Color=rgb(98,64,40) p.Material=M.Wood elseif p.Position.Y>1.5 then p.Color=rgb(62,58,54) p.Material=M.Metal p.Size=V(.45,.14,.45) else p.Color=rgb(122,84,56) p.Material=M.Ground end end
for _,p in F.Path:GetChildren() do p.Material=M.Slate p.Color=rgb(128,124,116):Lerp(rgb(104,102,98),rnd:NextNumber()) end
for _,p in F.Fence:GetChildren() do p.Material=M.Wood p.Color=if p.Shape==Enum.PartType.Cylinder then rgb(128,98,70) else rgb(104,78,56) end
for _,p in F.Gate:GetChildren() do if p.Size.X==14 then p.Color=rgb(122,78,46) p.Material=M.WoodPlanks elseif p.Position.Y<1.5 then p.Material=M.Slate else p.Material=M.Wood p.Color=rgb(86,56,36) end end
for _,p in F.Trees:GetChildren() do if p.Size.Y>p.Size.X then p.Material=M.Wood p.Color=rgb(88,64,46) else p.Material=M.Grass p.Color=p.Color:Lerp(rgb(60,96,40),.55) end end
-- rebuild three crops
local function where(n) local t={} for _,m in F:GetChildren() do if m.Name==n then local cf,sz=m:GetBoundingBox() t[#t+1]=CF(cf.X,1.1,cf.Z) m:Destroy() end end return t end
local function blade(cf,len,w,col) P(V(w,len*.6,.45),cf*CF(0,len*.3,0),col) P(V(w*.62,len*.45,.4),cf*CF(0,len*.58,0)*A(.32,0,0)*CF(0,len*.2,0),col:Lerp(rgb(150,190,80),.3)) end
local N=M.Neon
for _,b in where("Emberroot") do local m=Instance.new("Model") m.Name="Emberroot" m.Parent=F cur=m
	b=b*A(.12,rnd:NextNumber(0,3),.1)
	for i,l in {{-.4,2.2},{.9,3.2},{2.2,4.3},{3.5,5.3},{4.8,5.9},{6,5.1}} do local c=rgb(122,34,18):Lerp(rgb(214,96,30),i/6) P(V(l[2],1.5,l[2]),b*CF(0,l[1]+.4,0)*A(0,i*.3,0),c,M.Slate) if i>1 and i<6 then for k=0,3 do P(V(l[2]*.5,.28,.2),b*CF(0,l[1]+1.12,0)*A(0,i*.3+k*math.pi/2,0)*CF(0,0,l[2]*.5+.02),rgb(255,120,30),N,{CastShadow=false}) end end end
	for i=1,4 do P(V(.5,.5,3),b*A(0,i*1.6,0)*CF(0,1.2+i*.9,2.6+i*.2)*A(.5,0,0),rgb(110,40,22),M.Slate) end
	for i=1,11 do blade(b*CF(0,7,0)*A(0,i/11*math.pi*2,0)*A(.28+i%3*.28,0,0),4.4+i%3*1.5,1.15,i%2==0 and rgb(40,96,46) or rgb(70,132,50)) end
	local l=Instance.new("PointLight",m:FindFirstChildWhichIsA("Part")) l.Color=rgb(255,120,40) l.Range=13 l.Brightness=1.2 end
for _,b in where("Stormgourd") do local m=Instance.new("Model") m.Name="Stormgourd" m.Parent=F cur=m
	for k=0,7 do local q=b*A(0,k*math.pi/4,0) local c=k%2==0 and rgb(24,52,104) or rgb(34,72,138)
		P(V(3.2,3,2.9),q*CF(2.6,2.4,0),c,M.Slate) P(V(2.6,2,2.5),q*CF(2.1,4.5,0),c:Lerp(rgb(80,120,190),.2),M.Slate) P(V(2.4,1.2,2.1),q*CF(1.7,.5,0),c,M.Slate)
		local y=.6 for j=1,5 do local z=(j%2==0 and .55 or -.55) P(V(.25,1.35,.25),q*CF(j<4 and 4.24 or 3.44,y+j*.92,0)*A(z,0,0),rgb(80,220,255),N,{CastShadow=false}) end end
	P(V(1.3,2.6,1.3),b*CF(.3,6.6,0)*A(.2,0,.3),rgb(92,72,44),M.Wood) for i=1,5 do blade(b*CF(0,5.6,0)*A(0,i*1.25,0)*A(1.2,0,0),4.4,2.2,rgb(44,104,62)) end
	local l=Instance.new("PointLight",m:FindFirstChildWhichIsA("Part")) l.Color=rgb(90,210,255) l.Range=15 l.Brightness=1.5 end
for _,b in where("Thornberry") do local m=Instance.new("Model") m.Name="Thornberry" m.Parent=F cur=m
	for i=1,13 do local a=i*2.4 local r=i<4 and .8 or 2.4 P(V(3.1,2.8,3.1),b*A(0,a,0)*CF(r,1.6+(i%4)*1.35,0)*A(0,i,0),rgb(28,72,40):Lerp(rgb(58,112,48),rnd:NextNumber()),M.Grass) end
	for i=1,16 do local q=b*A(0,i*2.4,0)*CF(3.7-math.max(0,i%5-2)*.4,1+i%5*1.3,0) P(V(1.8,.6,.6),q*CF(.2,0,0)*A(0,0,.45),rgb(214,196,160)) P(V(1.3,.32,.32),q*CF(1.4,.66,0)*A(0,0,.7),rgb(240,228,200)) end
	for i=1,12 do local q=b*A(0,i*2.4+1.1,0)*CF(3.9-math.max(0,i%4-2)*.5,1.5+i%4*1.5,0)*A(.3,.4,0) P(V(1.8,1.6,1.8),q,rgb(164,18,54)) P(V(1.2,2.1,1.2),q*A(0,.7,0),rgb(200,34,72)) P(V(.9,.35,.9),q*CF(0,1.15,0),rgb(80,140,56)) end end
for _,m in F:GetChildren() do if ({Emberroot=1,Stormgourd=1,Thornberry=1,Duskgrain=1,Moonpepper=1,Glassmelon=1,Wyrmvine=1,Voidbloom=1})[m.Name] then
	local cf,sz=m:GetBoundingBox() m.WorldPivot=CF(cf.X,1.1,cf.Z) m:ScaleTo(({Moonpepper=1.35,Glassmelon=1.25,Voidbloom=1.35,Wyrmvine=1.2,Duskgrain=1.2,Emberroot=1.02,Stormgourd=1.05,Thornberry=1.12})[m.Name])
	for _,p in m:GetDescendants() do if p:IsA("BasePart") then p.CanCollide=false if p.Material==N and m.Name=="Duskgrain" then p.Material=M.SmoothPlastic p.Color=rgb(236,190,96) end if m.Name=="Wyrmvine" and p.Material==M.SmoothPlastic and p.Color.G>p.Color.R and p.Color.G>p.Color.B then p.Color=p.Color:Lerp(rgb(24,64,40),.4) p.Material=M.Slate end end end end end
-- tufts, stones, hills
grp("Dressing") local O=V(-270,0,-464)
for i=1,170 do local x,z=O.X+rnd:NextNumber(-80,80),O.Z+rnd:NextNumber(-60,70) local dx,dz=math.abs(x-O.X),z-O.Z if not (dx<50 and dz>-30 and dz<30) then for k=1,3 do P(V(.28,rnd:NextNumber(.9,1.9),.28),CF(x+k*.4-.8,1.1,z+rnd:NextNumber(-.4,.4))*A(rnd:NextNumber(-.35,.35),0,rnd:NextNumber(-.35,.35)),G2:Lerp(rgb(140,176,74),rnd:NextNumber()),nil,{CanCollide=false,CastShadow=false}) end end end
for i=1,46 do local a=i/46*math.pi*2 local r=rnd:NextNumber(168,190) local h=rnd:NextNumber(26,58) P(V(rnd:NextNumber(34,58),h,rnd:NextNumber(34,58)),CF(O.X+math.cos(a)*r*1.1,h*.3,O.Z-14+math.sin(a)*r)*A(0,rnd:NextNumber(0,3),0),rgb(70,106,56):Lerp(rgb(96,124,82),rnd:NextNumber()),M.Grass) end
for _,d in workspace.NightgardenMap:GetDescendants() do if d:IsA("BasePart") and not d:IsDescendantOf(F) and (d.Position.Y>1.2) then local x=d.Position-O if x.Magnitude<260 then d.LocalTransparencyModifier=1 d.Transparency=1 end elseif d:IsA("BillboardGui") then d.Enabled=false end end
local L=game.Lighting L.ClockTime=15.2 L.Brightness=2.1 L.Ambient=rgb(92,92,100) L.OutdoorAmbient=rgb(112,114,124) L.ExposureCompensation=0
for _,e in L:GetChildren() do if e:IsA("BloomEffect") then e.Intensity=.35 e.Size=18 e.Threshold=1.6 elseif e:IsA("SunRaysEffect") then e.Intensity=.06 elseif e:IsA("Atmosphere") then e.Density=.28 e.Haze=1.1 e.Color=rgb(206,220,236) end end
L.SampleCC.Saturation=.08 L.SampleCC.Contrast=.12 L.SampleCC.TintColor=rgb(255,250,240)
local cl=workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds") cl.Cover=.52 cl.Density=.55 cl.Parent=workspace.Terrain
return "parts "..#F:GetDescendants()
