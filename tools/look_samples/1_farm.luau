-- datamodel: Client, during a playtest. Look sample only (D-117): gone when the playtest stops. Run in number order.
-- NG_FARM_SAMPLE v1 (client only, gone when the playtest stops)
local rgb,V,CF,A=Color3.fromRGB,Vector3.new,CFrame.new,CFrame.Angles
local pl=game.Players.LocalPlayer
local plot=workspace.NightgardenMap.CropFarmDistrict.CropPlot_01
local old=workspace:FindFirstChild("FarmLookSample") if old then old:Destroy() end
local F=Instance.new("Folder") F.Name="FarmLookSample"
local rnd=Random.new(7)
local cur:any=F
local function P(size,cf,col,mat,opt)
	local p=Instance.new("Part") p.Anchored=true p.Size=size p.CFrame=cf p.Color=col p.Material=mat or Enum.Material.SmoothPlastic
	p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth
	if opt then for k,v in opt do (p::any)[k]=v end end
	p.Parent=cur return p
end
local NEON,GLASS,WOOD=Enum.Material.Neon,Enum.Material.Glass,Enum.Material.Wood
local function tint(c,f) local h,s,v=c:ToHSV() return Color3.fromHSV(h,math.clamp(s*(f<1 and 1.06 or .92),0,1),math.clamp(v*f,0,1)) end
local function group(name) local m=Instance.new("Model") m.Name=name m.Parent=F cur=m return m end
-- diamond bumps on a flat top
local function bumps(cx,y,cz,sx,sz,col,step,s)
	local nx,nz=math.floor(sx/step),math.floor(sz/step)
	for i=1,nx do for j=1,nz do
		local x=cx-sx/2+(i-.5)*sx/nx local z=cz-sz/2+(j-.5)*sz/nz
		P(V(s,.1,s),CF(x,y,z)*A(0,math.pi/4,0),col,nil,{CanCollide=false,CastShadow=false,CanQuery=false})
	end end
end
-- hide the grey test plot
for _,d in plot:GetDescendants() do
	if d:IsA("BasePart") then d.LocalTransparencyModifier=1 d.Transparency=1 elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then d.Enabled=false elseif d:IsA("PointLight") then d.Enabled=false end
end
for _,n in {"Glim","GuideArrowAnchor"} do local o=workspace:FindFirstChild(n) if o then o:Destroy() end end
for _,g in pl.PlayerGui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled=false end end
local O=V(-270,0,-464)
local GRASS,SOIL,EDGE,POST=rgb(92,176,74),rgb(140,92,56),rgb(82,50,30),rgb(122,98,76)
group("Ground")
P(V(420,.6,420),CF(O.X,.28,O.Z-10),GRASS)
bumps(O.X,.6,O.Z-16,116,124,tint(GRASS,1.13),4,1)
-- beds: 6 in the middle, 3 on each side (real tile positions)
local tiles={}
for _,x in {18,0,-18} do for _,z in {9,-9} do table.insert(tiles,V(x,0,z)) end end
for _,x in {40,-40} do for _,z in {20,0,-20} do table.insert(tiles,V(x,0,z)) end end
group("Beds")
for _,t in tiles do
	local c=O+t
	P(V(13,.9,13),CF(c.X,.65,c.Z),SOIL)
	bumps(c.X,1.1,c.Z,12.4,12.4,tint(SOIL,1.14),2.5,.8)
	for _,s in {-1,1} do
		P(V(15,1.7,1.3),CF(c.X,.85,c.Z+s*7),EDGE) P(V(1.3,1.7,13),CF(c.X+s*7,.85,c.Z),EDGE)
		for k=-3,3 do P(V(.7,.1,.7),CF(c.X+k*2,1.72,c.Z+s*7)*A(0,math.pi/4,0),tint(EDGE,1.3),nil,{CanCollide=false,CastShadow=false}) P(V(.7,.1,.7),CF(c.X+s*7,1.72,c.Z+k*2)*A(0,math.pi/4,0),tint(EDGE,1.3),nil,{CanCollide=false,CastShadow=false}) end
	end
end
-- stone path
group("Path")
for z=34,24,-5 do for _,x in {-2.6,2.6} do P(V(4.6,.35,4.4),CF(O.X+x+rnd:NextNumber(-.3,.3),.72,O.Z+z)*A(0,rnd:NextNumber(-.12,.12),0),rgb(176,170,156):Lerp(rgb(150,146,138),rnd:NextNumber())) end end
for x=-46,46,5.4 do P(V(4.7,.35,4.4),CF(O.X+x,.7,O.Z+22+rnd:NextNumber(-.2,.2)-(math.abs(x)>30 and 0 or 0))*A(0,rnd:NextNumber(-.12,.12),0),rgb(176,170,156):Lerp(rgb(150,146,138),rnd:NextNumber())) end
-- fence with round rails
group("Fence")
local function post(x,z) P(V(1.7,4.4,1.7),CF(x,2.4,z),POST) P(V(2.1,.5,2.1),CF(x,4.7,z),tint(POST,.82)) end
local function rail(a,b,y) local m=(a+b)/2 P(V((a-b).Magnitude,.85,.85),CFrame.lookAt(V(m.X,y,m.Z),V(b.X,y,b.Z))*A(0,math.pi/2,0),tint(POST,1.08),nil,{Shape=Enum.PartType.Cylinder}) end
local function run(a,b) local n=math.max(1,math.round((a-b).Magnitude/10)) for i=0,n do local q=a:Lerp(b,i/n) post(q.X,q.Z) if i<n then local r=a:Lerp(b,(i+1)/n) rail(q,r,1.9) rail(q,r,3.4) end end end
local x0,x1,z0,z1=O.X-52,O.X+52,O.Z-34,O.Z+32
run(V(x0,0,z1),V(O.X-9,0,z1)) run(V(O.X+9,0,z1),V(x1,0,z1)) run(V(x0,0,z0),V(x1,0,z0)) run(V(x0,0,z0),V(x0,0,z1)) run(V(x1,0,z0),V(x1,0,z1))
-- gate with sign
group("Gate")
for _,s in {-1,1} do P(V(2.6,12,2.6),CF(O.X+s*9,6.3,z1),EDGE) P(V(3.4,1,3.4),CF(O.X+s*9,.9,z1),rgb(120,116,110)) P(V(3.3,.8,3.3),CF(O.X+s*9,12.6,z1),tint(EDGE,1.3)) end
P(V(24,1.5,1.6),CF(O.X,11.2,z1),tint(EDGE,1.15))
local sign=P(V(14,3.6,.8),CF(O.X,8.4,z1),rgb(150,98,56))
for _,s in {-1,1} do P(V(.35,1.6,.35),CF(O.X+s*5.5,10.4,z1),rgb(60,60,66)) P(V(.8,4,1.1),CF(O.X+s*7,8.4,z1),EDGE) end
for _,f in {Enum.NormalId.Front,Enum.NormalId.Back} do local g=Instance.new("SurfaceGui") g.Face=f g.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud g.PixelsPerStud=50 g.Parent=sign
	local l=Instance.new("TextLabel") l.Size=UDim2.fromScale(1,1) l.BackgroundTransparency=1 l.Text=string.upper(pl.Name) l.FontFace=Font.fromEnum(Enum.Font.GothamBlack) l.TextScaled=true l.TextColor3=rgb(255,240,214) l.Parent=g local st=Instance.new("UIStroke") st.Thickness=5 st.Color=rgb(46,26,14) st.Parent=l Instance.new("UIPadding",l).PaddingLeft=UDim.new(.08,0) l.UIPadding.PaddingRight=UDim.new(.08,0) end
-- crops --------------------------------------------------------------
local function blade(cf,len,w,col) return P(V(w,len,.4),cf*CF(0,len/2,0),col,nil,{CanCollide=false}) end
local function light(p,c,r) local l=Instance.new("PointLight") l.Color=c l.Range=r l.Brightness=1.4 l.Parent=p end
local crop={}
function crop.Emberroot(b,s)
	local c1,c2=rgb(196,62,24),rgb(244,140,44)
	for i,l in {{0,3.4},{1.2,4.6},{2.4,5.2},{3.6,4.8},{4.8,3.4}} do P(V(l[2],1.3,l[2])*s,b*CF(0,(l[1]+.4)*s,0)*A(0,i*.39,0),c1:Lerp(c2,i/5)) end
	for i=1,7 do local a=i/7*math.pi*2 P(V(.35,2.2+i%3*.6,.35)*s,b*A(0,a,0)*CF(2.55*s,(1.6+i%3*.6)*s,0)*A(0,0,i%2==0 and .3 or -.35),rgb(255,214,84),NEON,{CanCollide=false}) end
	for i=1,9 do blade(b*CF(0,5.2*s,0)*A(0,i/9*math.pi*2,0)*A(.32+i%3*.2,0,0),(4+i%3*1.4)*s,1.1*s,i%2==0 and rgb(52,138,60) or rgb(88,176,66)) end
end
function crop.Duskgrain(b,s)
	for x=-1,1 do for z=-1,1 do local h=(6.2+rnd:NextNumber(-.7,1.2))*s local q=b*CF((x*3+rnd:NextNumber(-.4,.4))*s,0,(z*3+rnd:NextNumber(-.4,.4))*s)*A(rnd:NextNumber(-.1,.1),rnd:NextNumber(0,3),rnd:NextNumber(-.1,.1))
		P(V(.45*s,h,.45*s),q*CF(0,h/2,0),rgb(176,142,66)) blade(q*CF(0,h*.3,0)*A(.6,0,0),2.6*s,.7*s,rgb(150,150,70))
		for k=0,4 do P(V(1.35-k*.16,.75,1.35-k*.16)*s,q*CF(0,h+k*.72*s,0)*A(0,k*.78,0),rgb(116,66,168):Lerp(rgb(184,126,222),k/4)) end
		P(V(.35,1.1,.35)*s,q*CF(0,h+3.9*s,0),rgb(255,214,110),NEON) end end
end
function crop.Thornberry(b,s)
	for i,o in {{0,2.2,0,5.6,4.2},{1.7,3.6,.9,3.8,3.4},{-1.8,3.4,-.7,3.8,3.6},{.2,5.2,-.6,3.6,2.8},{-.5,1.9,2.1,3.4,3}} do P(V(o[4],o[5],o[4])*s,b*CF(o[1]*s,o[2]*s,o[3]*s)*A(0,i*.6,0),rgb(36,98,54):Lerp(rgb(66,142,66),i/5)) end
	for i=1,15 do local a,y=i*2.4,1.4+i%5*1.15 local r=3.1-math.max(0,y-3.4)*.45 local q=b*A(0,a,0)*CF(r*s,y*s,0)
		if i%2==0 then P(V(1.9,.42,.42)*s,q*CF(.5*s,.2*s,0)*A(0,0,.5),rgb(232,214,178),nil,{CanCollide=false}) else P(V(1.5,1.5,1.5)*s,q*A(.4,.4,0),rgb(204,28,74)) P(V(.5,.3,.5)*s,q*CF(0,.85*s,0),rgb(110,190,70)) end end
end
function crop.Stormgourd(b,s)
	for k=0,7 do local q=b*A(0,k*math.pi/4,0) P(V(3,4.6,2.7)*s,q*CF(2*s,2.7*s,0),k%2==0 and rgb(30,84,168) or rgb(44,112,204)) P(V(2.6,1.3,2)*s,q*CF(1.3*s,5.2*s,0),rgb(26,72,146))
		P(V(.3,4,.4)*s,q*A(0,math.pi/8,0)*CF(3.25*s,2.8*s,0)*A(0,0,.12),rgb(92,232,255),NEON,{CanCollide=false}) end
	P(V(1.1,2.4,1.1)*s,b*CF(0,6.6*s,0)*A(.2,0,.25),rgb(108,82,46)) for i=1,4 do blade(b*CF(0,6*s,0)*A(0,i*1.57,0)*A(1.25,0,0),3.4*s,2*s,rgb(60,150,80)) end
end
function crop.Moonpepper(b,s)
	P(V(1.3,7.4,1.3)*s,b*CF(0,3.7*s,0),rgb(92,112,60))
	for i=1,6 do local q=b*CF(0,(3.4+i*.75)*s,0)*A(0,i*1.1,0) P(V(3.4,.5,.5)*s,q*CF(1.6*s,.3*s,0)*A(0,0,.25),rgb(92,112,60)) blade(q*CF(1.6*s,.7*s,0)*A(1.2,.3,0),3*s,1.9*s,i%2==0 and rgb(70,158,92) or rgb(46,122,76))
		for k=0,3 do P(V(1.35-k*.27,.95,1.35-k*.27)*s,q*CF(3.1*s,(-.1-k*.85)*s,0)*A(0,k*.5,0),rgb(244,240,226):Lerp(rgb(176,206,238),k/3)) end P(V(.8,.5,.8)*s,q*CF(3.1*s,.65*s,0),rgb(74,150,70)) end
end
function crop.Glassmelon(b,s)
	local core=P(V(2.8,2.8,2.8)*s,b*CF(0,3.2*s,0)*A(.6,.6,0),rgb(255,96,120),NEON) light(core,rgb(255,140,150),12)
	for i=0,1 do P(V(6,5.4,6)*s,b*CF(0,3.2*s,0)*A(0,i*math.pi/4,0),rgb(96,224,196),GLASS,{Transparency=.55}) end
	for k=0,7 do P(V(.5,5.5,1)*s,b*A(0,k*math.pi/4,0)*CF(3.15*s,3.2*s,0),rgb(20,120,98)) end
	P(V(2.6,.5,2.6)*s,b*CF(0,6.1*s,0),rgb(20,120,98)) P(V(.9,1.8,.9)*s,b*CF(0,7*s,0)*A(0,0,.4),rgb(96,140,62)) for i=1,3 do blade(b*CF(0,6.3*s,0)*A(0,i*2.1,0)*A(1.3,0,0),4*s,2.4*s,rgb(74,170,86)) end
end
function crop.Wyrmvine(b,s)
	P(V(1.5,11,1.5)*s,b*CF(0,5.5*s,0),rgb(112,76,46)) P(V(2.1,.6,2.1)*s,b*CF(0,11.2*s,0),rgb(84,54,32))
	for i=0,38 do local q=b*A(0,i*.42,0)*CF(1.75*s,(.6+i*.25)*s,0) P(V(1.5,1.25,1.5)*s,q,i%2==0 and rgb(34,118,74) or rgb(62,158,84)) if i%3==0 then P(V(1.3,.35,.4)*s,q*CF(.9*s,.4*s,0)*A(0,0,.6),rgb(240,180,58),nil,{CanCollide=false}) end if i%8==4 then P(V(1.5,2,1.5)*s,q*CF(1.4*s,-1.2*s,0)*A(0,.5,0),rgb(214,52,40)) P(V(.9,.7,.9)*s,q*CF(1.4*s,-2.4*s,0),rgb(255,170,60)) end end
	local h=b*A(0,16.4,0)*CF(1.7*s,10.8*s,0) P(V(2.6,1.9,3.2)*s,h,rgb(48,140,80)) P(V(1.8,1.1,1.8)*s,h*CF(0,-.3*s,-2.2*s),rgb(74,170,90)) for _,x in {-.9,.9} do P(V(.6,.6,.6)*s,h*CF(x*s,.6*s,-1.5*s),rgb(255,216,70),NEON) P(V(.4,1.9,.4)*s,h*CF(x*s,1.5*s,.9*s)*A(.6,0,0),rgb(240,180,58)) end
end
function crop.Voidbloom(b,s)
	P(V(1.2,7,1.2)*s,b*CF(0,3.5*s,0),rgb(52,92,62)) for i=1,3 do blade(b*CF(0,(1+i*.9)*s,0)*A(0,i*2.2,0)*A(1,0,0),4*s,1.7*s,rgb(48,116,76)) end
	for r=0,1 do for i=1,8 do local q=b*CF(0,7.2*s,0)*A(0,i*math.pi/4+r*.39,0)*A(1.15-r*.55,0,0) blade(q,(5.4-r*1.4)*s,1.9*s,r==0 and rgb(44,26,66) or rgb(78,40,116)) P(V(.28,4.4-r*1.4,.1)*s,q*CF(0,(2.6-r*.6)*s,.26*s),rgb(206,96,255),NEON,{CanCollide=false}) end end
	local c=P(V(2,2,2)*s,b*CF(0,8.2*s,0)*A(.7,.7,0),rgb(255,150,255),NEON) light(c,rgb(214,110,255),12)
end
local order={"Emberroot","Thornberry","Stormgourd","Duskgrain","Glassmelon","Moonpepper","Wyrmvine","Duskgrain","Voidbloom","Voidbloom","Emberroot","Wyrmvine"}
local at={}
for i,t in tiles do group(order[i]) crop[order[i]](CF(O.X+t.X,1.1,O.Z+t.Z)*A(0,rnd:NextNumber(-.4,.4),0),1) end
-- trees around
group("Trees")
local function tree(x,z,s,c) local b=CF(x,.5,z)*A(0,rnd:NextNumber(0,3),0) P(V(2.6,10,2.6)*s,b*CF(0,5*s,0),rgb(98,68,46)) for i,l in {{8.5,11,3.6},{11.6,9.4,3.4},{14.4,6.6,3.2},{16.9,3.6,2.4}} do P(V(l[2],l[3],l[2])*s,b*CF(0,l[1]*s,0)*A(0,i*.5,0),c:Lerp(rgb(150,210,80),i*.07)) end end
for i=1,40 do local a=i/40*math.pi*2 local r=rnd:NextNumber(88,150) tree(O.X+math.cos(a)*r*1.1,O.Z-14+math.sin(a)*r,rnd:NextNumber(.95,1.7),({rgb(44,128,66),rgb(62,146,60),rgb(34,112,82)})[i%3+1]) end
F.Parent=workspace
local L=game.Lighting L.ClockTime=14 L.Brightness=2.6 L.Ambient=rgb(112,116,128) L.OutdoorAmbient=rgb(138,144,158)
for _,e in L:GetChildren() do if e:IsA("DepthOfFieldEffect") then e.Enabled=false elseif e:IsA("Atmosphere") then e.Density=.22 e.Haze=.6 end end
local cc=L:FindFirstChild("SampleCC") or Instance.new("ColorCorrectionEffect") cc.Name="SampleCC" cc.Saturation=.12 cc.Contrast=.1 cc.Parent=L
pcall(function() local s=game:GetService("StudioDeviceSimulatorService") for _,id in s:GetDeviceListAsync() do local i=s:GetDeviceInfoAsync(id) if i.Width==1920 and i.Height==1080 then s:SetDeviceAsync(id) break end end end)
return "parts "..#F:GetDescendants()
