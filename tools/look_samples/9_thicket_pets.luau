-- datamodel: Client, during a playtest. Look sample only (D-119): gone when the playtest stops. Stands alone.
-- NG_THICKET_PETS: the nine pets of the Thicket Egg, each in its own small forest scene (5 columns, 2 rows)
local rgb,V,CF,A=Color3.fromRGB,Vector3.new,CFrame.new,CFrame.Angles local M=Enum.Material local N=M.Neon local rnd=Random.new(4)
local old=workspace:FindFirstChild("PetStage") if old then old:Destroy() end
local S=Instance.new("Folder") S.Name="PetStage" local base=CF() local cur:any=S
local function Q(size,cf,col,mat) local p=Instance.new("Part") p.Anchored=true p.CanCollide=false p.CanQuery=false p.Size=size p.CFrame=cf p.Color=col p.Material=mat or M.SmoothPlastic p.Parent=cur return p end
-- size, place (feet stand at y=0, the pet looks to +z), colour, material, turn
local function P(s,x,y,z,col,mat,rx,ry,rz) return Q(s,base*CF(x,y,z)*A(rx or 0,ry or 0,rz or 0),col,mat) end
local function B(s,x,y,z,col,mat,rx,ry,rz) P(s,x,y,z,col,mat,rx,ry,rz) P(s,-x,y,z,col,mat,rx,-(ry or 0),-(rz or 0)) end
local W,G,BK,WH=M.Wood,M.Grass,rgb(24,16,14),rgb(250,246,232)
local function eyes(x,y,z,c,s) s=s or 1 B(V(1.5*s,1.1*s,.4),x,y,z,BK) B(V(1.05*s,.75*s,.3),x,y-.02,z+.15,c,N) end
local pets={}
function pets.TwigSquirrel() local F,L,D=rgb(150,92,52),rgb(226,192,146),rgb(86,54,34)
	P(V(4.6,5.6,4.4),0,4.2,0,F) P(V(3.2,4.4,.8),0,4,2.1,L) B(V(2.2,3,3.6),2.2,1.9,.3,F) B(V(1.8,.9,3.2),2.1,.45,1.6,D) B(V(1.2,3,1.2),2.1,5,2.2,F,nil,-.9,.4,0) P(V(2,1.7,2),0,4.5,3.6,rgb(176,122,60)) P(V(2.5,.9,2.5),0,5.6,3.6,D,W) P(V(.4,.7,.4),0,6.3,3.6,D,W)
	P(V(5,4.2,4.2),0,8.9,.8,F) P(V(2.6,1.6,1.4),0,8,3,L) P(V(.9,.6,.5),0,8.5,3.8,BK) P(V(.9,.9,.3),0,7.1,3.4,WH) B(V(1.4,1.4,.5),1.9,7.8,2.8,L) eyes(1.45,9.5,2.95,rgb(255,190,80)) B(V(1.3,2.4,1),1.8,11.8,.4,F,nil,0,0,-.2) B(V(.4,1.8,.4),2.3,13.4,.4,D,W,0,0,-.35) B(V(1,.7,1),2.7,14.3,.4,rgb(110,170,66),G,.3,.4,0)
	for i=0,7 do local t=i/7 local y,z=2+t*9.6,-3-math.sin(t*2.6)*3.4 P(V(3.6+math.sin(t*3)*1.8,2.1,3),0,y,z,i%2==0 and D or F,i%2==0 and W or nil,t*-1.1,i%2*.2,0) B(V(.5,3,.5),2.6+math.sin(t*3)*.6,y+.6,z,D,W,-.4,0,-.7) if i%2==1 then B(V(1.2,.8,1.2),3.7+math.sin(t*3)*.6,y+1.7,z,rgb(110,170,66),G,.4,.5,0) end end P(V(3,2,2.6),0,12.4,-2.2,F,nil,-.6) end
function pets.BarkBadger() local F,D,L=rgb(78,72,68),rgb(40,36,36),rgb(232,226,212)
	P(V(8.4,5,9),0,4.4,-1.5,F) P(V(6,1.2,8),0,1.9,-1.4,D) for i=0,4 do for k=-1,1 do P(V(3,1.1,2.6),k*2.7,7.2-math.abs(k)*.9,2-i*2,rgb(104,74,48):Lerp(rgb(70,48,32),rnd:NextNumber()),W,-.22,0,-k*.35) end end B(V(1.1,.8,1.1),1.6,8.1,-1,rgb(100,156,62),G,.2,.5,0) P(V(1.4,.8,1.4),.4,8.2,-4.4,rgb(100,156,62),G,0,.4,0)
	B(V(2.4,3.2,2.6),3.2,1.6,1.8,D) B(V(2.4,3.2,2.6),3.2,1.6,-4.6,D) for k=-1,1 do B(V(.5,.5,1.4),3.2+k*.75,.35,3.7,L) end
	P(V(6.2,4.8,4.4),0,5.6,4.6,L) P(V(1.7,4.9,4.5),0,5.65,4.65,D) B(V(1.5,3.4,4.3),2.6,5.6,4.7,D) P(V(3,2.2,2.2),0,4.6,7.4,L) P(V(1.5,1,.7),0,5.4,8.5,BK) eyes(1.75,6.4,6.95,rgb(255,176,60),.95) B(V(1.7,1.5,1),2.6,8.4,4,D) B(V(.9,.8,.4),2.6,8.4,4.55,L) B(V(.5,1.1,.5),1,3.3,7.9,WH) end
function pets.FernFawn() local F,L,D=rgb(190,130,78),rgb(240,218,178),rgb(92,58,36) local g=rgb(86,158,62)
	P(V(4.8,4.2,8),0,7,-1.6,F) P(V(3.4,.9,7),0,4.8,-1.4,L) for _,z in {1.2,-4.4} do B(V(1.2,5.6,1.3),1.6,2.9,z,F) B(V(1.4,1.1,1.6),1.6,.55,z+.1,D) end for i=0,5 do B(V(.3,.8,.8),2.42,7.6+i%2*.9,.6-i*1.1,L) end
	P(V(2.6,4.8,2.6),0,10,2.4,F,nil,.35) P(V(1.9,3,.5),0,9.4,4,L,nil,.35) P(V(4.2,3.8,3.9),0,13,3.8,F) P(V(2.4,1.9,2),0,12.1,6.2,L) P(V(1.2,.8,.5),0,12.7,7.3,BK) eyes(1.35,13.5,5.75,rgb(150,240,120),1.05) B(V(3.2,1.7,.7),3.3,14,2.8,F,nil,0,.3,.42) B(V(2.2,1,.3),3.4,14.02,3.2,L,nil,0,.3,.42) B(V(.5,1.8,.5),1,15.6,3.2,D,W,0,0,-.2) B(V(1,.8,1),1.25,16.6,3.2,g,G,.3,.4,0)
	for i=0,4 do for _,s in {-1,1} do for j=0,3 do P(V(1.9-j*.36,.35,1.2),s*(1+j*1.1),9.5+j*.75-j*j*.2,.8-i*1.7,j%2==0 and g or rgb(116,190,78),nil,-.15,s*.25,s*(.55-j*.3)) end end end P(V(1.8,2.2,1.4),0,8.6,-6,L,nil,-.5) end
function pets.BriarViper() local F,L,D=rgb(70,132,58),rgb(176,206,110),rgb(40,76,40) local th=rgb(214,196,160)
	for r=0,2 do local n,rad=12,5.4-r*1.35 for k=0,n-1 do local a=k/n*6.283+r*.2 P(V(rad*.62,2.3,2.7),math.cos(a)*rad*1.05,1.2+r*1.9,math.sin(a)*rad*.86-.6,k%3==0 and D or F,nil,0,-a+1.571,0) if k%2==0 then P(V(.45,1.5,.45),math.cos(a)*(rad*1.05+1),1.8+r*1.9,math.sin(a)*(rad*.86+1)-.6,th,nil,0,-a+1.571,-.0) end end end
	for i=0,4 do P(V(2.7,2.2,2.5),0,6.4+i*1.5,-.8+math.sin(i*.8)*1.5,i%2==0 and F or D,nil,-.12*i) P(V(1.9,1.4,.4),0,6.4+i*1.5,.55+math.sin(i*.8)*1.5,L,nil,-.12*i) end
	B(V(2.4,4.4,.9),2.2,12,-.3,F,nil,0,.25,-.3) B(V(1.4,3.2,.4),2.1,12,.25,rgb(206,70,64),nil,0,.25,-.3) P(V(4.2,2.8,4.6),0,14.2,1.4,F) P(V(3.6,.9,4.2),0,12.7,1.7,L) P(V(3,.4,3.2),0,15.7,.9,D) eyes(1.3,14.6,3.75,rgb(255,214,60)) B(V(.4,1.4,.4),1,12.1,3.6,WH) P(V(.4,.2,2.2),0,12.7,4.7,rgb(220,60,70)) B(V(.3,.2,1),.3,12.7,6,rgb(220,60,70),nil,0,.5,0) for i=0,2 do B(V(.5,1.7,.5),1.2,16.2-i*.35,.9-i*1.3,th,nil,-.5,0,-.35) end P(V(1.8,1.8,1.2),1.9,8.8,1.2,rgb(222,60,90),nil,.3,.5,.4) P(V(.8,.8,1.4),1.95,8.8,1.3,rgb(255,150,150),nil,.3,.5,.4) end
function pets.MushroomHog() local F,L,D=rgb(206,138,124),rgb(238,184,164),rgb(120,72,64)
	P(V(8,6.4,9),0,5,-1.6,F) P(V(6.2,1.4,8),0,1.9,-1.6,L) for _,z in {1.4,-4.6} do B(V(2.4,3,2.4),2.5,1.5,z,F) B(V(2.5,.9,2.5),2.5,.45,z+.05,D) end P(V(6.4,5.6,4),0,6,4.2,F) P(V(3.4,2.6,1.8),0,5,6.7,L) B(V(.7,1,.3),.75,5.1,7.7,D) eyes(1.85,7.2,6.3,rgb(255,232,150),.95) B(V(.6,2,.6),2.2,4.2,7,WH,nil,-.3,0,.2) B(V(2,2.2,.8),2.5,9,4,F,nil,.35,0,-.45) B(V(1.1,1.2,.3),2.5,8.9,4.45,L,nil,.35,0,-.45) P(V(1,1,1.6),0,7,-6.6,F)
	local function cap(x,y,z,k,c) P(V(1.5*k,2.6*k,1.5*k),x,y+1.2*k,z,rgb(236,222,196)) P(V(5*k,1.1*k,5*k),x,y+2.8*k,z,c) P(V(4*k,1.1*k,4*k),x,y+3.7*k,z,c) P(V(2.3*k,.8*k,2.3*k),x,y+4.5*k,z,c) for i=0,3 do local a=i*1.571+.5 P(V(.9*k,.7*k,.9*k),x+math.cos(a)*1.7*k,y+4.0*k,z+math.sin(a)*1.7*k,WH,nil,0,a,0) end P(V(3.6*k,.3*k,3.6*k),x,y+2.2*k,z,rgb(255,206,130),N) end
	cap(.3,8,-1.6,1.25,rgb(204,48,44)) cap(-3,7.6,-3.6,.72,rgb(224,120,48)) cap(3.2,7.6,.3,.62,rgb(224,120,48)) for i=0,5 do P(V(1.6,.5,1.6),-3+i*1.2,8.3,1.2-(i*37%5)*1.4,rgb(96,150,60),G,0,i,0) end end
function pets.RootbackTortoise() local K,D,F=rgb(98,70,46),rgb(62,44,32),rgb(136,150,92)
	P(V(10.6,1.6,11),0,3.2,-1.6,D,W) P(V(10,2.4,10.4),0,5,-1.6,K,W) P(V(8,2,8.4),0,7,-1.6,rgb(88,140,58),G) P(V(5.4,1.4,5.8),0,8.5,-1.6,rgb(104,160,66),G) for k=-1,1 do for _,z in {2.9,3.7} do P(V(2.6,1.7,.7),k*3,4.9,z,k==0 and rgb(130,96,62) or K,W) end end
	P(V(3,3.4,3),-.6,10.4,-2,K,W) P(V(2.5,.3,2.5),-.6,12.2,-2,rgb(214,176,120),W) P(V(1.2,.32,1.2),-.6,12.24,-2,rgb(160,116,72),W) P(V(.9,3.6,.9),1.7,11.2,-1.2,K,W,0,0,-.6) P(V(2.6,1.7,2.6),3,13,-1.2,rgb(112,178,70),G,.2,.4,0) P(V(1.7,1.2,1.7),3.6,14,-1.6,rgb(134,200,84),G,.1,.7,0)
	for _,q in {{4,3.2},{4,-6}} do B(V(2.9,3.6,3),q[1],1.8,q[2],F) for k=-1,1 do B(V(.7,.6,.6),q[1]+k*.9,.4,q[2]+1.6,WH) end end for i=0,3 do B(V(.8,3.4,.8),5.4,3.2,2-i*2.4,D,W,.2,0,.35) end
	P(V(3.6,3.4,4),0,4.6,5.6,F) P(V(4.2,3.4,3.4),0,5.8,7.6,F) P(V(3.2,1,.6),0,4.7,9.3,rgb(180,186,120)) eyes(1.35,6.6,9.3,rgb(120,235,130),.95) B(V(1.7,.5,.6),1.4,7.4,9.1,D,W,0,0,-.2) P(V(1.8,.6,1.8),0,7.7,7.6,rgb(104,160,66),G) end
function pets.HollowWoodpecker() local R,D,L=rgb(204,48,40),rgb(46,38,42),rgb(236,226,204)
	P(V(3,15,3),4.6,7.5,-2.6,rgb(104,74,48),W) P(V(3.4,1,3.4),4.6,15.2,-2.6,rgb(214,176,120),W) P(V(1.6,2.2,.4),4.6,9.6,-1.05,BK) P(V(.9,1.3,.3),4.6,9.5,-.9,rgb(255,180,70),N) P(V(1,3,1),6.3,12.6,-2.6,rgb(104,74,48),W,0,0,-.9) P(V(1.8,1.2,1.8),7.2,13.8,-2.6,rgb(110,170,66),G,0,.4,0)
	P(V(4.6,6.8,4.4),-.6,6.4,0,D) P(V(3.4,5.6,.8),-.6,6,2.2,L) for i=0,3 do P(V(3.5,.35,.3),-.6,4.2+i*1.3,2.55,rgb(150,60,50)) end P(V(1.6,5.4,3.6),-3.3,6.2,-.3,D,nil,.15,0,-.18) P(V(1.6,5.4,3.6),2.1,6.2,-.3,D,nil,.15,0,.18) for i=0,2 do P(V(1.7,.5,3),-3.45+i*.14,7.9-i*1.5,-.2,L,nil,.15,0,-.18) end P(V(2.8,4.4,.9),-.6,2.2,-2.6,D,nil,-.45) for _,x in {-1.8,.6} do P(V(.9,2.4,.9),x,1.9,.6,rgb(212,150,60)) for k=-1,1 do P(V(.4,.4,1.8),x+k*.55,.3,1.4,rgb(212,150,60),nil,0,k*.3,0) end end
	base=base*CF(-.6,0,0) P(V(4.4,4,4.2),0,11.4,.5,R) P(V(3.6,1.6,.6),0,10.4,2.5,L) P(V(1.2,1.1,3.2),0,11.3,4.2,rgb(224,190,110)) P(V(.8,.7,1.6),0,11.2,6.3,rgb(190,150,80)) eyes(1.35,12.1,2.6,rgb(255,214,70),.95) for i=0,3 do P(V(1,3-i*.35,1.5),0,14.4-i*.5,.9-i*1.1,i%2==0 and R or rgb(240,96,52),nil,-.35-i*.32) end base=base*CF(.6,0,0) end
function pets.NightwatchOwl() local F,D,L=rgb(112,92,76),rgb(66,52,48),rgb(214,190,154)
	P(V(7.4,8.6,5.8),0,6.2,0,F) P(V(5.4,6.6,.8),0,5.6,2.9,L) for r=0,3 do for k=-1,1 do P(V(1.4,1,.4),k*1.7+(r%2)*.8-.4,3.6+r*1.5,3.4,rgb(150,118,88)) end end B(V(1.8,7.4,5),4.4,6,-.3,D,W,.1,0,.14) for i=0,2 do B(V(1,2.6,1.5),4.9,2.4,-1.6+i*1.4,F,nil,.1,0,.2) end P(V(4,3.4,1),0,2,-3.2,D,nil,-.5) B(V(2,1,2.4),1.8,.5,1.4,rgb(222,164,70)) for k=-1,1 do B(V(.5,.6,1),1.8+k*.7,.35,2.9,BK) end
	P(V(8,6,5.8),0,12.4,.3,F) B(V(3.5,3.7,.6),1.85,12.5,3.3,L) B(V(2.7,2.8,.4),1.85,12.5,3.6,BK) B(V(2.1,2.2,.3),1.85,12.5,3.8,rgb(255,196,60),N) B(V(.95,1.1,.3),1.75,12.45,3.98,BK) P(V(1.1,1.7,1.1),0,11.2,4,rgb(230,170,70),nil,.25) B(V(3.6,.9,1),2,14.8,3.4,D,W,0,0,.28) B(V(1.7,3.2,1.4),3.1,16.2,.4,D,W,-.1,0,-.35) B(V(1.1,.9,1.1),3.8,17.7,.4,rgb(110,170,66),G,.3,.4,0) end
function pets.WildcrownLynx() local F1,F2,F3=rgb(176,112,58),rgb(222,190,146),rgb(74,44,30) local AN=rgb(96,66,42) local o=base base=base*CF(0,6.6,0)
	P(V(5.4,5,8.6),0,0,-1,F1) P(V(5.8,4.4,4.2),0,.5,1.7,F1) P(V(4.4,1.2,7.6),0,-2.5,-1,F2) P(V(3.6,4.4,1),0,-.3,4,F2) for i=0,2 do B(V(1,.8,2.6),2.6,1.6-i*.5,-.6-i*1.4,F3) P(V(5.6,.35,1),0,2.45,-3.8+i*2,F3) end for _,q in {{2.6,1.9},{-4,2.3}} do B(V(1.9,4.4,2),1.8,-3.7,q[1],F1) B(V(2.2,1.3,2.8),1.8,-5.6,q[1]+.4,F2) end B(V(2.1,3,3),2,-1.4,-3.8,F1) P(V(1.8,1.8,2),0,1.8,-6,F1,nil,.5) P(V(1.6,1.6,1.4),0,2.8,-7.1,F3,nil,.5)
	base=base*CF(0,4.2,4.9)*A(.06,0,0) P(V(5.8,5,4.6),0,0,0,F1) P(V(3.2,2.3,1.8),0,-1.1,2.8,F2) P(V(1.3,.8,.6),0,-.3,3.8,F3) P(V(2.2,.25,.3),0,-1.4,3.75,F3) eyes(1.62,.55,2.4,rgb(120,255,120)) B(V(1.8,.5,.5),1.65,1.3,2.4,F3,nil,0,0,.28) B(V(1.6,3.2,2.6),3.1,-1.3,.6,F2,nil,0,0,-.2) B(V(1.2,1.6,2),3.5,-2.9,.6,F3,nil,0,0,-.2) B(V(1.7,2.6,1.1),2.1,3.4,0,F1,nil,0,0,-.22) B(V(1,1.6,.5),2.05,3.2,.55,F2,nil,0,0,-.22) B(V(.6,2,.6),2.6,5.3,0,F3,nil,0,0,-.3)
	B(V(.7,4.2,.7),1.2,4.2,-.9,AN,W,-.2,0,-.3) B(V(.6,2.6,.6),2.4,6.4,-1.2,AN,W,-.2,0,-.95) B(V(.6,2.8,.6),1.7,7.2,-1.4,AN,W,-.1,0,.12) B(V(.55,1.8,.55),3.7,7.6,-1.4,AN,W,0,0,.1) for _,q in {{1.7,8.9},{3.8,8.7},{.9,5.6}} do B(V(1.3,1,1.3),q[1],q[2],-1.4,rgb(104,170,66),nil,.4,.5,0) end P(V(1.4,1.1,1.4),0,3,.4,rgb(230,90,60),N,.6,.7,0) base=o end
local order={"TwigSquirrel","BarkBadger","FernFawn","BriarViper","MushroomHog","RootbackTortoise","HollowWoodpecker","NightwatchOwl","WildcrownLynx"}
local look={TwigSquirrel={.78,-.5},BarkBadger={.95,-.6},FernFawn={.78,-.7},BriarViper={.78,-.45},MushroomHog={.86,-.6},RootbackTortoise={.84,-.55},HollowWoodpecker={.84,.4},NightwatchOwl={.76,-.35},WildcrownLynx={.78,-.6}}
for i,id in order do local x,y=((i-1)%5-2)*20,1500-math.floor((i-1)/5)*24 local c=CF(x,y,0)
	local cell=Instance.new("Model") cell.Name=id.."_Cell" cur=cell
	Q(V(19.6,1,26),c*CF(0,-.5,-4),rgb(66,98,48),G) Q(V(19.6,23,1),c*CF(0,11,-17),rgb(40,66,50)) for k=0,4 do local h=rnd:NextNumber(18,22) Q(V(1.4+k%2*.9,h,1.6),c*CF(-8+k*4+rnd:NextNumber(-1,1),h/2,-13+k%2*2.4),rgb(64,46,36):Lerp(rgb(44,40,36),k%2*.6),W) end for k=0,5 do Q(V(rnd:NextNumber(4,7),rnd:NextNumber(3,5),3),c*CF(-9+k*3.6,20.5+rnd:NextNumber(-1.5,1),-12+k%3),rgb(52,96,50):Lerp(rgb(84,136,60),rnd:NextNumber()),G) end for k=0,8 do Q(V(.35,rnd:NextNumber(1,2.4),.35),c*CF(rnd:NextNumber(-9,9),.8,rnd:NextNumber(-9,7))*A(rnd:NextNumber(-.4,.4),0,rnd:NextNumber(-.4,.4)),rgb(104,164,66)) end
	local m=Instance.new("Model") m.Name=id m.Parent=cell cur=m base=CF() pets[id]() m.WorldPivot=CF() m:ScaleTo(look[id][1]) m:PivotTo(c*CF(0,0,-1)*A(0,look[id][2],0)) cell.Parent=S task.wait() end
S.Parent=workspace
local L=game.Lighting for _,e in L:GetChildren() do if e:IsA("PostEffect") or e:IsA("Atmosphere") then e:Destroy() end end local cc=Instance.new("ColorCorrectionEffect") cc.Saturation=.08 cc.Contrast=.12 cc.TintColor=rgb(255,250,240) cc.Parent=L local bl=Instance.new("BloomEffect") bl.Intensity=.25 bl.Size=14 bl.Threshold=1.6 bl.Parent=L
local RS=game:GetService("RunService") pcall(function() RS:UnbindFromRenderStep("NGL") end) RS:BindToRenderStep("NGL",2000,function() L.ClockTime=10.2 L.GeographicLatitude=-42 L.Brightness=2.6 L.Ambient=rgb(104,106,112) L.OutdoorAmbient=rgb(126,130,134) L.ExposureCompensation=.05 L.EnvironmentDiffuseScale=.5 L.EnvironmentSpecularScale=.4 end)
for _,g in game.Players.LocalPlayer.PlayerGui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled=false end end game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All,false)
workspace.CurrentCamera.CameraType=Enum.CameraType.Scriptable
-- Light and walls after the first picture. Pictures: camera (-21 or 21,1504,200), looking at (same x,1495,0)
do
local L=game.Lighting local rgb=Color3.fromRGB local V=Vector3.new
local RS=game:GetService("RunService") pcall(function() RS:UnbindFromRenderStep("NGL") end)
-- find a sun that shines from the camera's upper left
local best,bd=nil,-9 local want=V(-.45,.6,.66).Unit
for lat=-90,90,10 do for c=6,18,.5 do L.GeographicLatitude=lat L.ClockTime=c local d=L:GetSunDirection():Dot(want) if d>bd then bd=d best={lat,c} end end end
RS:BindToRenderStep("NGL",2000,function() L.ClockTime=best[2] L.GeographicLatitude=best[1] L.Brightness=2.5 L.Ambient=rgb(112,114,118) L.OutdoorAmbient=rgb(136,140,142) L.ExposureCompensation=.1 L.EnvironmentDiffuseScale=.5 L.EnvironmentSpecularScale=.4 end)
for _,c in workspace.PetStage:GetChildren() do for _,p in c:GetChildren() do if p:IsA("BasePart") then
	if p.Size.X==.35 or p.Size.X<.4 then local rel=p.Position.Z if rel>-3 then p:Destroy() end
	elseif p.Size.Y==23 then p.Color=rgb(62,92,66) p.Size=V(20,30,1) elseif p.Material==Enum.Material.Wood then p.Color=p.Color:Lerp(rgb(92,72,54),.5) elseif p.Size.X==19.6 then p.Size=V(20,1,30) p.Color=rgb(82,120,56) elseif p.Material==Enum.Material.Grass then p.CastShadow=false end end end end
workspace.CurrentCamera.FieldOfView=13.5
return {best=best,d=bd}
end
