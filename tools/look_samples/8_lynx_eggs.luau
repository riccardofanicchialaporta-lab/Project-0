-- NG_FARM_BIG v2: calmer hills and glow, the Lynx as a follower, new plated eggs (photo stage at y=900)
local rgb,V,CF,A=Color3.fromRGB,Vector3.new,CFrame.new,CFrame.Angles local M=Enum.Material local N=M.Neon local rnd=Random.new(8)
local F=workspace.FarmBig local O=V(3000,0,0)
for _,p in F.Hills:GetChildren() do local s=p.Size p.Size=V(s.X*1.25,s.Y*.5,s.Z*1.25) p.CFrame=p.CFrame-V(0,p.Position.Y*.5,0) end
for _,d in F.Crops:GetDescendants() do if d:IsA("PointLight") then d.Brightness=.45 d.Range=9 end end
local cur:any=F
local function P(size,cf,col,mat,opt) local p=Instance.new("Part") p.Anchored=true p.CanCollide=false p.CanQuery=false p.Size=size p.CFrame=cf p.Color=col p.Material=mat or M.SmoothPlastic if opt then for k,v in opt do (p::any)[k]=v end end p.Parent=cur return p end
local function lynx(b,k,gold,parent)
	local m=Instance.new("Model") m.Name="Lynx" m.Parent=parent cur=m
	local F1,F2,F3=rgb(176,112,58),rgb(222,190,146),rgb(74,44,30) local AN,EYE=rgb(96,66,42),rgb(120,255,120) if gold then F1,F2,F3=rgb(232,162,30),rgb(255,232,140),rgb(150,86,10) AN,EYE=rgb(255,214,92),rgb(255,255,255) end
	local fx=function(s,c,col,mt,r) return P(s,b*c*(r or CF()),col,mt) end
	fx(V(5.4,5,8.6),CF(0,0,-1),F1) fx(V(5.8,4.4,4.2),CF(0,.5,1.7),F1) fx(V(4.4,1.2,7.6),CF(0,-2.5,-1),F2) fx(V(3.6,4.4,1),CF(0,-.3,4),F2) fx(V(2.4,2.6,.8),CF(0,-1.2,4.5),F2)
	for i=0,3 do fx(V(1,.8,2.6),CF((i%2==0 and -2.6 or 2.6),1.6-i*.5,-.6-i*1.1),F3) end for i=0,2 do fx(V(5.6,.35,1),CF(0,2.45,-3.8+i*2),F3) end
	for _,s in {-1,1} do for _,q in {{2.6,1.9},{-4,2.3}} do fx(V(1.9,4.4,2),CF(s*1.8,-3.7,q[1]),F1) fx(V(2.2,1.3,2.8),CF(s*1.8,-5.6,q[1]+.4),F2) for j=-1,1 do fx(V(.4,.6,.5),CF(s*1.8+j*.65,-5.9,q[1]+1.9),F3) end end fx(V(2.1,3,3),CF(s*2,-1.4,-3.8),F1) end
	fx(V(1.8,1.8,2),CF(0,1.8,-6),F1,nil,A(.5,0,0)) fx(V(1.6,1.6,1.4),CF(0,2.8,-7.1),F3,nil,A(.5,0,0))
	local h=b*CF(0,4.2,4.9)*A(.06,0,0) local function H(s,c,col,mt,r) return P(s,h*c*(r or CF()),col,mt) end
	H(V(5.8,5,4.6),CF(),F1) H(V(3.2,2.3,1.8),CF(0,-1.1,2.8),F2) H(V(1.3,.8,.6),CF(0,-.3,3.8),F3) H(V(2.2,.25,.3),CF(0,-1.4,3.75),F3)
	for _,s in {-1,1} do H(V(1.5,1,.4),CF(s*1.65,.55,2.3),rgb(24,16,14)) H(V(1.1,.7,.3),CF(s*1.6,.5,2.5),EYE,N) H(V(1.8,.5,.5),CF(s*1.65,1.3,2.4),F3,nil,A(0,0,s*.28)) H(V(1.6,3.2,2.6),CF(s*3.1,-1.3,.6),F2,nil,A(0,0,s*-.2)) H(V(1.2,1.6,2),CF(s*3.5,-2.9,.6),F3,nil,A(0,0,s*-.2)) H(V(1.7,2.6,1.1),CF(s*2.1,3.4,0),F1,nil,A(0,0,s*-.22)) H(V(1,1.6,.5),CF(s*2.05,3.2,.55),F2,nil,A(0,0,s*-.22)) H(V(.6,2,.6),CF(s*2.6,5.3,0),F3,nil,A(0,0,s*-.3)) H(V(.4,1,.4),CF(s*.55,-2.35,3.2),rgb(255,255,250))
		local am=gold and M.Metal or M.Wood H(V(.7,4.2,.7),CF(s*1.2,4.2,-.9),AN,am,A(-.2,0,s*-.3)) H(V(.6,2.6,.6),CF(s*2.4,6.4,-1.2),AN,am,A(-.2,0,s*-.95)) H(V(.6,2.8,.6),CF(s*1.7,7.2,-1.4),AN,am,A(-.1,0,s*.12)) H(V(.55,1.8,.55),CF(s*3.7,7.6,-1.4),AN,am,A(0,0,s*.1)) for _,q in {{1.7,8.9},{3.8,8.7},{.9,5.6}} do H(V(1.3,1,1.3),CF(s*q[1],q[2],-1.4),gold and rgb(255,250,200) or rgb(104,170,66),gold and N or nil,A(.4,.5,0)) end end
	H(V(1.4,1.1,1.4),CF(0,3,.4),gold and rgb(255,255,255) or rgb(230,90,60),N,A(.6,.7,0)) m.WorldPivot=b m:ScaleTo(k) return m end
if F:FindFirstChild("Lynx") then F.Lynx:Destroy() end
local lx=lynx(CF(O.X,60,O.Z),.62,false,F) local _,sz=lx:GetBoundingBox() lx:PivotTo(CF(O.X-7.5,4.35,O.Z+45)*A(0,math.pi+.35,0))
-- plated eggs: eight-sided shells of thick plates, light in the seams, a crown that fits the egg
local S=workspace:FindFirstChild("EggStage") if S then S:Destroy() end S=Instance.new("Folder") S.Name="EggStage" S.Parent=workspace
cur=S P(V(400,300,1),CF(0,900,-70),rgb(0,0,0),M.SmoothPlastic,{CastShadow=false})
local function R(t) return math.sin(math.pi*math.clamp(t,.03,.985)^.8)^.66 end
local function shell(b,seam,col,mat,o) o=o or {} local H0,W0=15,5.5 local ts={0.02,.14,.31,.5,.68,.84,.965}
	for r=1,6 do local t0,t1=ts[r],ts[r+1] local r0,r1,y0,y1=R(t0)*W0,R(t1)*W0,t0*H0,t1*H0 local dy,dr=y1-y0,r0-r1 local len=math.sqrt(dy*dy+dr*dr) for k=0,7 do local q=b*A(0,(k+(r%2)*.5)*math.pi/4,0)*CF(0,(y0+y1)/2-H0/2,-(r0+r1)/2)*A(math.atan2(dr,dy),0,0) local c,mt=col(r,k),mat P(V(2*math.max(r0,r1)*.414*.93,len*.93,1.5),q*CF(0,0,.5+rnd:NextNumber(-.12,.12)),c,type(mt)=="function" and mt(r,k) or mt) end end
	for r=1,7 do local t=(r-.5)/7*.94+.03 local w=R(t)*W0*1.72 for j=0,1 do P(V(w*.92,H0/7*1.02,w*.92),b*CF(0,t*H0-H0/2,0)*A(0,j*math.pi/4,0),seam,N,{CastShadow=false}) end end
	P(V(2.6,.8,2.6),b*CF(0,H0/2-.2,0),col(6,0),type(mat)=="function" and mat(6,0) or mat) end
local function blade(cf,len,w,c) P(V(w,len*.6,.45),cf*CF(0,len*.3,0),c) P(V(w*.62,len*.45,.4),cf*CF(0,len*.58,0)*A(.32,0,0)*CF(0,len*.2,0),c:Lerp(rgb(150,190,80),.3)) end
local function at(x) return CF(x,900,0)*A(-.06,.3,0)*A(.1,0,0) end
local function mdl(n) local m=Instance.new("Model") m.Name=n m.Parent=S cur=m end
-- Meadow: mossy field stone, a young plant on top
mdl("Meadow") local b=at(-27) shell(b,rgb(255,214,110),function(r,k) return ((r+k)%3==0 or r==6) and rgb(84,128,58):Lerp(rgb(104,150,66),rnd:NextNumber()) or rgb(128,126,112):Lerp(rgb(150,146,130),rnd:NextNumber()) end,function(r,k) return ((r+k)%3==0 or r==6) and M.Grass or M.Slate end) for i=1,7 do blade(b*CF(0,7.2,0)*A(0,i*.9,0)*A(.35+i%2*.45,0,0),4+i%3,1.1,rgb(62,128,52)) end for i=1,6 do blade(b*CF(0,-7.4,0)*A(0,i*1.05,0)*CF(0,0,-3)*A(-.55,0,0),2.6,.6,rgb(74,132,52)) end
-- Dusk: burnt basalt with ember cracks and horns
mdl("Dusk") b=at(-9) shell(b,rgb(255,112,40),function(r) return rgb(52,34,58):Lerp(rgb(112,58,48),(r-1)/5):Lerp(rgb(30,24,34),rnd:NextNumber()*.4) end,M.Slate) for i=0,4 do local q=b*A(0,i*1.257,0)*CF(0,6.2,-1.9)*A(-.45,0,0) P(V(1.5,2.6,1.5),q*CF(0,1,0),rgb(40,28,44),M.Slate) P(V(1,2.4,1),q*CF(0,2.9,.25)*A(.25,0,0),rgb(86,46,48),M.Slate) P(V(.6,1.5,.6),q*CF(0,4.4,.7)*A(.4,0,0),rgb(255,150,60),N) end
-- Thicket: bark and moss, green light, antlers like the Lynx inside
mdl("Thicket") b=at(9) shell(b,rgb(120,255,120),function(r,k) return (r*3+k)%4==0 and rgb(66,112,48) or rgb(96,66,42):Lerp(rgb(66,46,32),rnd:NextNumber()) end,function(r,k) return (r*3+k)%4==0 and M.Grass or M.Wood end) for _,s in {-1,1} do local h=b*CF(0,6.6,0) P(V(1,4.6,1),h*CF(s*1.7,1.9,0)*A(0,0,s*-.42),rgb(112,80,52),M.Wood) P(V(.8,3,.8),h*CF(s*3.7,4,0)*A(0,0,s*-1),rgb(112,80,52),M.Wood) P(V(.8,3.2,.8),h*CF(s*2.7,5.1,0)*A(0,0,s*.12),rgb(112,80,52),M.Wood) P(V(.7,2.2,.7),h*CF(s*5,5.4,0)*A(0,0,s*.1),rgb(112,80,52),M.Wood) for _,q in {{2.6,6.9},{5.1,6.7}} do P(V(1.6,1.1,1.6),h*CF(s*q[1],q[2],0)*A(.4,.5,0),rgb(98,156,62),M.Grass) end end for i=1,9 do P(V(.5,.5,2.2),b*A(0,i*.7,0)*CF(0,-5+i*1.1,-R(.17+i*.073)*5.6-.6)*A(.35,0,0),rgb(214,196,160)) end
-- Tide: overlapping deep-sea plates, blue light, coral fins
mdl("Tide") b=at(27) shell(b,rgb(80,220,255),function(r,k) return rgb(18,48,84):Lerp(rgb(52,128,150),(r-1)/5):Lerp(rgb(14,34,60),rnd:NextNumber()*.25) end,M.Slate) for i=0,3 do local q=b*A(0,i*math.pi/2+.4,0) for j=0,2 do P(V(.7,3.6-j*.8,2.2-j*.4),q*CF(0,2.4-j*3.1,-R(.66-j*.2)*5.6-.5)*A(-.5,0,0),rgb(206,92,84):Lerp(rgb(236,150,120),j/3),M.Slate) end end for i=0,4 do P(V(.9,3+i%2*1.2,.9),b*A(0,i*1.257,0)*CF(0,7.6,-1.1)*A(-.4,0,0),rgb(214,104,92),M.Slate) end
return "lynx "..tostring(sz)

-- Tweaks made after looking at the first pictures (run as separate calls)
do
local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles local N=Enum.Material.Neon local F=workspace.FarmBig local O=V(3000,0,0)
F.Standin:PivotTo(CF(O.X+1.5,3.75,O.Z+34)*A(0,.12,0)) F.Lynx:PivotTo(CF(O.X-7,4.35,O.Z+29)*A(0,math.pi-1.0,0))
for _,m in workspace.EggStage:GetChildren() do if m:IsA("Model") then local c=m:GetPivot() for _,p in m:GetChildren() do if p.Material==N and p.Size.X>1.5 then local k=p.Position.Y>905.6 and .62 or .855 p.Size=V(p.Size.X*k,p.Size.Y,p.Size.Z*k) if m.Name=="Meadow" then p.Color=Color3.fromRGB(255,190,60) elseif m.Name=="Thicket" then p.Color=Color3.fromRGB(80,235,80) end elseif p.Material~=N and p.Size.Z==1.5 then p.Size=p.Size*V(1.035,1.02,1) end end end end
game.Lighting.Bloom.Intensity=.2 workspace.CurrentCamera.FieldOfView=70
return "ok"
end
do
local V=Vector3.new local N=Enum.Material.Neon
for _,m in workspace.EggStage:GetChildren() do if m:IsA("Model") then for _,p in m:GetChildren() do if p.Material==N and p.Size.X>2.2 then local y=p.Position.Y-900 local k=(y>-5 and y<4.8) and 1.085 or (y<=-5 and .9 or 1.04) p.Size=V(p.Size.X*k,p.Size.Y,p.Size.Z*k) end end end end
return "ok"
end
