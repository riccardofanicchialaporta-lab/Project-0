-- datamodel: Client, during a playtest. Look sample only (D-117): gone when the playtest stops. Run in number order.
-- NG_PLAZA_SAMPLE v1 (client only)
local rgb,V,CF,A=Color3.fromRGB,Vector3.new,CFrame.new,CFrame.Angles
local M,N=Enum.Material,Enum.Material.Neon local rnd=Random.new(3)
local old=workspace:FindFirstChild("PlazaSample") if old then old:Destroy() end
local F=Instance.new("Folder") F.Name="PlazaSample" local cur:any=F
local function P(size,cf,col,mat,opt) local p=Instance.new("Part") p.Anchored=true p.Size=size p.CFrame=cf p.Color=col p.Material=mat or M.SmoothPlastic if opt then for k,v in opt do (p::any)[k]=v end end p.Parent=cur return p end
local function grp(n) local m=Instance.new("Model") m.Name=n m.Parent=F cur=m return m end
for _,d in workspace.NightgardenMap:GetDescendants() do if d:IsA("BasePart") then local q=d.Position if math.abs(q.X)<235 and math.abs(q.Z)<235 then d.LocalTransparencyModifier=1 d.Transparency=1 end elseif d:IsA("BillboardGui") or d:IsA("SurfaceGui") then d.Enabled=false end end
local WOOD,DARK,STONE,GR=rgb(122,84,54),rgb(78,52,34),rgb(134,130,122),rgb(74,122,48)
local function text(part,face,s,col,font) local g=Instance.new("SurfaceGui") g.Face=face g.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud g.PixelsPerStud=40 g.Parent=part local l=Instance.new("TextLabel") l.Size=UDim2.fromScale(.92,.78) l.AnchorPoint=Vector2.new(.5,.5) l.Position=UDim2.fromScale(.5,.5) l.BackgroundTransparency=1 l.Text=s l.TextScaled=true l.TextColor3=col l.FontFace=Font.new("rbxasset://fonts/families/GothamSSm.json",Enum.FontWeight.Heavy,Enum.FontStyle.Italic) l.Parent=g local st=Instance.new("UIStroke") st.Thickness=6 st.Color=rgb(20,18,20) st.Parent=l return l end
grp("Ground")
P(V(460,.6,460),CF(0,.3,0),GR,M.Grass)
P(V(.7,124,124),CF(0,.42,0)*A(0,0,math.pi/2),rgb(96,92,86),M.Cobblestone,{Shape=Enum.PartType.Cylinder})
for r=15,57,6 do local n=math.floor(r*2*math.pi/6.4) for i=1,n do local a=i/n*math.pi*2+r P(V(5.6,.4,5.3),CF(0,.85,0)*A(0,a,0)*CF(0,rnd:NextNumber(-.05,.06),r),rgb(150,144,132):Lerp(rgb(112,108,102),rnd:NextNumber()),M.Slate,{CastShadow=false}) end end
for k=0,3 do for z=62,150,6 do for _,x in {-5.8,0,5.8} do P(V(5.4,.35,5.4),CF(0,.72,0)*A(0,k*math.pi/2,0)*CF(x+rnd:NextNumber(-.2,.2),0,z)*A(0,rnd:NextNumber(-.06,.06),0),rgb(140,134,124):Lerp(rgb(110,106,100),rnd:NextNumber()),M.Slate,{CastShadow=false}) end end end
-- centrepiece: the record crop on a stone stand
local cm=grp("Centre")
for i,l in {{24,1.3},{19,1.3},{14,4.2},{16,1.1}} do local y=({1.4,2.6,5.3,7.9})[i] P(V(l[2],l[1],l[1]),CF(0,y,0)*A(0,0,math.pi/2),i==4 and rgb(176,136,66) or STONE,i==4 and M.Metal or M.Slate,{Shape=Enum.PartType.Cylinder}) end
for k=0,3 do local s=P(V(9,2.4,.5),CF(0,5.3,0)*A(0,k*math.pi/2,0)*CF(0,0,7.1),rgb(40,38,42),M.Metal) text(s,Enum.NormalId.Back,"RECORD CROP",rgb(255,196,70)) end
local g=workspace.FarmLookSample:FindFirstChild("Stormgourd"):Clone() g.Parent=F g:ScaleTo(g:GetScale()*1.9) g:PivotTo(CF(0,8.4,0))
for k=0,7 do local q=CF(0,.8,0)*A(0,k*math.pi/4+.39,0)*CF(0,0,31) P(V(1,17,1),q*CF(0,8.5,0),DARK,M.Wood) P(V(1.6,.6,1.6),q*CF(0,17.2,0),rgb(176,136,66),M.Metal) local c=({rgb(196,62,40),rgb(224,150,40),rgb(70,140,60),rgb(44,104,176)})[k%4+1] P(V(.3,8.5,4.2),q*CF(0,11.6,2.6),c,M.Fabric) P(V(.34,1,4.2),q*CF(0,7.6,2.6),c:Lerp(rgb(20,20,20),.35),M.Fabric) end
-- stores
local function store(ang,name,acc,kind)
	local m=grp("Store_"..kind) local b=CF(0,.8,0)*A(0,ang,0)*CF(0,0,-72)
	P(V(32,1.4,22),b*CF(0,.5,0),STONE,M.Slate) P(V(20,.8,4),b*CF(0,.3,12.6),STONE,M.Slate)
	P(V(28,11,1),b*CF(0,6.6,-8.5),WOOD,M.WoodPlanks) for _,s in {-1,1} do P(V(1,11,16),b*CF(s*13.6,6.6,-.6),WOOD:Lerp(DARK,.25),M.WoodPlanks) for _,z in {-8.6,7.6} do P(V(1.9,12.6,1.9),b*CF(s*14,7,z),DARK,M.Wood) end end
	P(V(30,1.7,1.7),b*CF(0,12.4,7.6),DARK,M.Wood) P(V(24,3.6,2.4),b*CF(0,3,6.4),WOOD:Lerp(rgb(160,120,80),.3),M.WoodPlanks) P(V(25.4,.7,3.8),b*CF(0,5.1,6.6),DARK,M.Wood)
	for _,s in {-1,1} do for i=0,3 do P(V(34,.8,4.4),b*CF(0,20.4-i*2.35,s*(1.7+i*3.05))*A(s*.65,0,0),(i%2==0 and acc or acc:Lerp(rgb(16,14,18),.22)),M.WoodPlanks) end end
	P(V(35,1.2,1.4),b*CF(0,21.4,0),DARK,M.Wood) for _,s in {-1,1} do for i=0,3 do P(V(.9,2.5,14-i*3.6),b*CF(s*14.4,13.8+i*1.9,0),WOOD,M.WoodPlanks) end end
	-- sign
	P(V(21,5.8,.9),b*CF(0,15.2,10.4),rgb(34,33,38),M.Metal) P(V(22,.7,1.3),b*CF(0,18.2,10.4),acc,M.Metal) P(V(22,.7,1.3),b*CF(0,12.2,10.4),acc,M.Metal) local s=P(V(20,5,.3),b*CF(0,15.2,10.95),rgb(44,43,50),M.Metal) text(s,Enum.NormalId.Back,name,rgb(255,250,240))
	-- shelves and goods
	for y=0,1 do P(V(25,.5,2.6),b*CF(0,6.4+y*3,-6.9),DARK,M.Wood) for i=-5,5 do local h=rnd:NextNumber(1.1,2) P(V(1.5,h,1.5),b*CF(i*2.2,6.65+y*3+h/2,-6.9)*A(0,rnd:NextNumber(0,2),0),acc:Lerp(({rgb(240,200,90),rgb(220,230,230),rgb(200,70,60),rgb(80,150,90)})[(i+y)%4+1],.7)) end end
	for _,s in {-1,1} do for i=0,2 do P(V(3.6,3.2,3.6),b*CF(s*(18+i%2*3.8),2+(i==2 and 3.2 or 0),6-i*2.2)*A(0,s*.2+i*.3,0),WOOD:Lerp(DARK,i*.2),M.WoodPlanks) end end
	for _,x in {-9.5,9.5} do local l=P(V(1.1,1.4,1.1),b*CF(x,10.6,7.6),rgb(255,214,140),N) local pt=Instance.new("PointLight") pt.Color=rgb(255,206,130) pt.Range=18 pt.Brightness=1.1 pt.Parent=l P(V(.2,1.2,.2),b*CF(x,11.6,7.6),rgb(40,40,44),M.Metal) end
	-- roof landmark
	local t=b*CF(0,22,0)
	if kind=="Seeds" then for i,l in {{7,1.6},{8.4,2.6},{7.6,2.4},{5.2,1.6}} do P(V(l[1],l[2],l[1]*.8),t*CF(0,({.8,2.8,5.2,7})[i],0),rgb(188,154,104),M.Fabric) end P(V(1.2,6,1.2),t*CF(0,10,0),rgb(70,120,50)) for _,s in {-1,1} do P(V(6.6,.9,3.6),t*CF(s*3.3,13.4,0)*A(0,0,s*.45),rgb(84,158,62)) P(V(3,.8,2.4),t*CF(s*6.8,15.2,0)*A(0,0,s*.75),rgb(110,184,76)) end
	elseif kind=="Eggs" then for i=1,22 do P(V(10,1,1),t*CF(0,.8+i%4*.7,0)*A(0,i*.9,0)*CF(0,0,5.4)*A(0,0,rnd:NextNumber(-.15,.15)),rgb(150,112,64):Lerp(DARK,rnd:NextNumber()*.6),M.Wood) end for i,l in {5.8,8.2,9.2,9,7.8,6,3.6} do P(V(l,1.9,l),t*CF(0,.6+i*1.8,0),(i%2==0) and rgb(236,222,196) or rgb(206,84,44)) end
	elseif kind=="Sell" then local c=t*CF(0,8,0)*A(0,math.pi/2,0) P(V(2.2,15,15),c,rgb(214,154,40),M.Metal,{Shape=Enum.PartType.Cylinder}) P(V(2.6,11.6,11.6),c,rgb(250,196,74),M.Metal,{Shape=Enum.PartType.Cylinder}) for _,s in {-1,1} do P(V(1.4,6.4,.7),t*CF(s*1.3,8,1.4)*A(0,0,s*-.42),rgb(150,96,20),M.Metal) P(V(1.4,6.4,.7),t*CF(s*1.3,8,-1.4)*A(0,0,s*-.42),rgb(150,96,20),M.Metal) end
	else local c=t*CF(0,8,0) P(V(2.4,11,11),c*A(0,math.pi/2,0),rgb(136,146,160),M.Metal,{Shape=Enum.PartType.Cylinder}) for i=0,9 do P(V(3,3.4,2.4),c*A(0,0,i*math.pi/5)*CF(0,6.4,0),rgb(116,126,140),M.Metal) end P(V(2.8,4.6,4.6),c*A(0,math.pi/2,0),rgb(48,52,60),M.Metal,{Shape=Enum.PartType.Cylinder}) end
	return m
end
store(math.rad(63),"SEEDS",rgb(76,138,58),"Seeds") store(math.rad(21),"EGGS",rgb(190,70,40),"Eggs") store(math.rad(-21),"SELL",rgb(206,148,38),"Sell") store(math.rad(-63),"HARVESTERS",rgb(52,104,160),"Tools")
grp("Trees") local function tree(x,z,s) local b=CF(x,.5,z)*A(0,rnd:NextNumber(0,3),0) P(V(2.6,10,2.6)*s,b*CF(0,5*s,0),rgb(88,64,46),M.Wood) local c=rgb(56,102,44):Lerp(rgb(84,124,48),rnd:NextNumber()) for i,l in {{8.5,11,3.6},{11.6,9.4,3.4},{14.4,6.6,3.2},{16.9,3.6,2.4}} do P(V(l[2],l[3],l[2])*s,b*CF(0,l[1]*s,0)*A(0,i*.5,0),c:Lerp(rgb(150,190,80),i*.06),M.Grass) end end
for i=1,60 do local a=rnd:NextNumber(0,math.pi*2) local r=rnd:NextNumber(104,200) local x,z=math.sin(a)*r,math.cos(a)*r if math.abs(x)>14 and math.abs(z)>14 then tree(x,z,rnd:NextNumber(1,1.9)) end end
for i=1,44 do local a=i/44*math.pi*2 local r=rnd:NextNumber(228,250) local h=rnd:NextNumber(40,90) P(V(50,h,50),CF(math.cos(a)*r,h*.3,math.sin(a)*r)*A(0,rnd:NextNumber(0,3),0),rgb(70,106,56):Lerp(rgb(110,126,96),rnd:NextNumber()),M.Grass) end
for i=1,160 do local a,r=rnd:NextNumber(0,6.28),rnd:NextNumber(66,110) for k=1,3 do P(V(.28,rnd:NextNumber(.9,1.9),.28),CF(math.sin(a)*r+k*.4,1.1,math.cos(a)*r+rnd:NextNumber(-.4,.4))*A(rnd:NextNumber(-.35,.35),0,rnd:NextNumber(-.35,.35)),rgb(110,156,64),nil,{CanCollide=false,CastShadow=false}) end end
F.Parent=workspace
local ch=game.Players.LocalPlayer.Character ch:PivotTo(CF(3,6,46))
local L=game.Lighting L.Brightness=2.5 L.OutdoorAmbient=rgb(128,130,138) L.ClockTime=13.2 L.GeographicLatitude=-20
return "parts "..#F:GetDescendants()
