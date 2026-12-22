-- datamodel: Client, during a playtest. Look sample only (D-117): gone when the playtest stops. Run in number order.
-- NG_PLAZA_SAMPLE v2b patch
local rgb,V,CF,A=Color3.fromRGB,Vector3.new,CFrame.new,CFrame.Angles
local M,N=Enum.Material,Enum.Material.Neon local rnd=Random.new(5)
local F=workspace.PlazaSample local cur:any
local function eq(a,b) return math.abs(a-b)<.02 end
local function P(size,cf,col,mat,opt) local p=Instance.new("Part") p.Anchored=true p.Size=size p.CFrame=cf p.Color=col p.Material=mat or M.SmoothPlastic if opt then for k,v in opt do (p::any)[k]=v end end p.Parent=cur return p end
local todo={} for _,g in F:GetDescendants() do if g:IsA("SurfaceGui") then todo[#todo+1]=g end end
for _,g in todo do local part,s,c=g.Parent,g:FindFirstChildOfClass("TextLabel").Text,g:FindFirstChildOfClass("TextLabel").TextColor3 g:Destroy() local big=part.Size.X>15
	local n=Instance.new("SurfaceGui") n.Face=Enum.NormalId.Back n.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize n.CanvasSize=big and Vector2.new(400,100) or Vector2.new(300,80) n.LightInfluence=0 n.Parent=part
	local l=Instance.new("TextLabel") l.Size=UDim2.fromScale(1,1) l.BackgroundTransparency=1 l.Text=s l.TextSize=big and (#s>7 and 54 or 84) or 36 l.TextColor3=c l.FontFace=Font.new("rbxasset://fonts/families/GothamSSm.json",Enum.FontWeight.Heavy,Enum.FontStyle.Italic) l.Parent=n local st=Instance.new("UIStroke") st.Thickness=3 st.Color=rgb(16,14,18) st.Parent=l end
local C=F.Centre for _,p in C:GetChildren() do if not (p:IsA("Part") and (p.Shape==Enum.PartType.Cylinder or p:FindFirstChildOfClass("SurfaceGui"))) then p:Destroy() end end
cur=C local cloth={}
for i,a in {math.rad(86),math.rad(42),0,math.rad(-42),math.rad(-86)} do local q=CF(0,.8,0)*A(0,a,0)*CF(0,0,-60) P(V(1.1,21,1.1),q*CF(0,10.5,0),rgb(78,52,34),M.Wood) P(V(1.8,.8,1.8),q*CF(0,21.2,0),rgb(196,150,70),M.Metal) P(V(6.4,.6,.6),q*CF(0,19.6,.3),rgb(78,52,34),M.Wood) local c=({rgb(76,138,58),rgb(196,62,40),rgb(214,154,44),rgb(44,104,176),rgb(196,62,40)})[i] for k=0,4 do local cf=q*CF(0,18.3-k*1.85,.8) cloth[#cloth+1]={P(V(5.2,1.9,.25),cf,k==4 and c:Lerp(rgb(20,20,20),.3) or c,M.Fabric),cf,k,i} end end
local ecf for _,p in F.Store_Eggs:GetChildren() do if p.Position.Y>23 and eq(p.Size.Y,1.9) and eq(p.Size.X,p.Size.Z) then ecf=p.CFrame p:Destroy() end end
local roofE=CF(ecf.X,22.8,ecf.Z)*ecf.Rotation cur=Instance.new("Model") cur.Name="EggSpin" cur.Parent=F
local LV={5.4,7.6,9,9.6,9.6,9,8,6.8,5.2,3.2}
for i,l in LV do local q=roofE*CF(0,.6+i*1.18,0) P(V(l,1.2,l*.62),q,rgb(238,224,198)) P(V(l*.62,1.2,l),q,rgb(238,224,198)) P(V(l*.84,1.2,l*.84),q,rgb(230,212,182)) end
for i=1,14 do local lv=2+i*3%8 P(V(1.7,1.3,.7),roofE*A(0,i*math.pi/2,0)*CF((i%3-1)*.9,.6+lv*1.18,LV[lv]*.5),rgb(190,74,38)) end
cur.WorldPivot=roofE local egg,eggP=cur,roofE
for _,h in F.Trees:GetChildren() do if eq(h.Size.X,50) then h:Destroy() end end
cur=F.Trees for i=1,36 do local a=i/36*math.pi*2 local r=250 local h=rnd:NextNumber(14,30) local w=rnd:NextNumber(50,76) local c=rgb(66,104,52):Lerp(rgb(98,122,82),rnd:NextNumber()) for k=0,3 do P(V(w*(1-k*.22),h*.5,w*(1-k*.22)),CF(math.cos(a)*(r+k*7),h*(.2+k*.42),math.sin(a)*(r+k*7))*A(0,a+k*.35,0),c:Lerp(rgb(150,164,130),k*.1),M.Grass) end end
local function pick(st) local m=Instance.new("Model") for _,p in F[st]:GetChildren() do if p.Position.Y>24.5 and p.Material==M.Metal then p.Parent=m end end m.Name="Spin_"..st m.Parent=F local cf=m:GetBoundingBox() local ref=F[st]:GetChildren()[1].CFrame.Rotation m.WorldPivot=CF(cf.Position)*ref return m,m.WorldPivot end
local coin,coinP=pick("Store_Sell") for _,p in coin:GetChildren() do if p.Shape~=Enum.PartType.Cylinder then p:Destroy() end end
cur=coin for _,s in {-1,1} do P(V(1.5,7,.6),coinP*CF(-2,0,s*1.35),rgb(150,96,20),M.Metal) P(V(5,1.5,.6),coinP*CF(.4,2.8,s*1.35),rgb(150,96,20),M.Metal) P(V(5,1.5,.6),coinP*CF(.4,-2.8,s*1.35),rgb(150,96,20),M.Metal) end
local gear,gearP=pick("Store_Tools")
local centre=F:FindFirstChild("Stormgourd") local cp=centre:GetPivot()
local at=Instance.new("Attachment") at.Name="Spark" at.Parent=centre:FindFirstChildWhichIsA("BasePart") local pe=Instance.new("ParticleEmitter") pe.Texture="rbxasset://textures/particles/sparkles_main.dds" pe.Color=ColorSequence.new(rgb(120,230,255)) pe.LightEmission=.9 pe.Rate=26 pe.Lifetime=NumberRange.new(1.2,2.2) pe.Speed=NumberRange.new(5,11) pe.SpreadAngle=Vector2.new(180,180) pe.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.2),NumberSequenceKeypoint.new(.3,1.1),NumberSequenceKeypoint.new(1,0)}) pe.Parent=at
local crops={} for _,m in workspace.FarmLookSample:GetChildren() do if ({Emberroot=1,Stormgourd=1,Thornberry=1,Duskgrain=1,Moonpepper=1,Glassmelon=1,Wyrmvine=1,Voidbloom=1})[m.Name] then crops[#crops+1]={m,m:GetPivot(),rnd:NextNumber(0,6)} end end
local RS=game:GetService("RunService") pcall(function() RS:UnbindFromRenderStep("NGSample") end)
workspace:SetAttribute("NGFocus","plaza")
RS:BindToRenderStep("NGSample",300,function() local t=os.clock() local cam=workspace.CurrentCamera
	if workspace:GetAttribute("NGFocus")=="farm" then for _,c in crops do local k=(t+c[3])%4 local hop=k<.5 and math.sin(k/.5*math.pi)*.9 or 0 c[1]:PivotTo(c[2]*CF(0,hop,0)*A(math.sin(t*1.7+c[3])*.05,0,math.cos(t*1.3+c[3])*.05)) end
		if workspace:GetAttribute("NGTour") then cam.CameraType=Enum.CameraType.Scriptable local a=t*.16 cam.CFrame=CFrame.lookAt(V(-270+math.sin(a)*54,17,-464+math.cos(a)*54),V(-270,6,-464)) end return end
	coin:PivotTo(coinP*CF(0,math.sin(t*2)*.5,0)*A(0,t*1.6,0)) gear:PivotTo(gearP*A(0,0,t*.7))
	local k=t%2.6 local w=k<.9 and math.sin(k*26)*(1-k/.9)*.15 or 0 egg:PivotTo(eggP*A(0,0,w))
	for _,c in cloth do c[1].CFrame=c[2]*CF(0,0,math.sin(t*2.6-c[3]*.75+c[4])*(.06+c[3]*.2))*A(math.sin(t*2.6-c[3]*.75+c[4]+.8)*.11,0,0) end
	centre:PivotTo(cp*A(0,t*.25,0))
	if workspace:GetAttribute("NGTour") then cam.CameraType=Enum.CameraType.Scriptable local a=math.sin(t*.35)*.7 cam.CFrame=CFrame.lookAt(V(math.sin(a)*58,20,math.cos(a)*58),V(0,14,-30)) end end)
return "ok "..#crops
