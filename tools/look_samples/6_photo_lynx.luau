-- datamodel: Client, during a playtest. Look sample only (D-117): gone when the playtest stops. Run in number order.
-- NG_PHOTO_LYNX
local rgb,V,CF,A=Color3.fromRGB,Vector3.new,CFrame.new,CFrame.Angles local M=Enum.Material
local S=workspace.PhotoStage local cur:any=S
local function P(size,cf,col,mat) local p=Instance.new("Part") p.Anchored=true p.Size=size p.CFrame=cf p.Color=col p.Material=mat or M.SmoothPlastic p.Parent=cur return p end
local w=P(V(500,300,1),CF(0,2100,-60),rgb(0,0,0),M.Neon) w.Name="Wall" w.CastShadow=false
local function lynx(x,gold)
	local b=CF(x,2100,0)*A(0,-.62,0)
	local F1,F2,F3=rgb(176,112,58),rgb(222,190,146),rgb(74,44,30) local AN,EYE=rgb(96,66,42),rgb(120,255,120)
	if gold then F1,F2,F3=rgb(232,162,30),rgb(255,232,140),rgb(150,86,10) AN,EYE=rgb(255,214,92),rgb(255,255,255) end
	local fx=function(s,c,col,m,r) return P(s,b*c*(r or CF()),col,m) end
	-- body along -z = forward (facing camera is +z)
	fx(V(5.4,5,8.6),CF(0,0,-1),F1) fx(V(5.8,4.4,4.2),CF(0,.5,1.7),F1) fx(V(4.4,1.2,7.6),CF(0,-2.5,-1),F2) fx(V(3.6,4.4,1),CF(0,-.3,4),F2) fx(V(2.4,2.6,.8),CF(0,-1.2,4.5),F2)
	for i=0,3 do fx(V(1,.8,2.6),CF((i%2==0 and -2.6 or 2.6),1.6-i*.5,-.6-i*1.1),F3) end for i=0,2 do fx(V(5.6,.35,1),CF(0,2.45,-3.8+i*2),F3) end
	for _,s in {-1,1} do for _,q in {{2.6,1.9},{-4,2.3}} do fx(V(1.9,4.4,2),CF(s*1.8,-3.7,q[1]),F1) fx(V(2.2,1.3,2.8),CF(s*1.8,-5.6,q[1]+.4),F2) for k=-1,1 do fx(V(.4,.6,.5),CF(s*1.8+k*.65,-5.9,q[1]+1.9),F3) end end fx(V(2.1,3,3),CF(s*2,-1.4,-3.8),F1) end
	fx(V(1.8,1.8,2),CF(0,1.8,-6),F1,nil,A(.5,0,0)) fx(V(1.6,1.6,1.4),CF(0,2.8,-7.1),F3,nil,A(.5,0,0))
	-- head
	local h=b*CF(0,4.2,4.9)*A(.06,0,0) local function H(s,c,col,m,r) return P(s,h*c*(r or CF()),col,m) end
	H(V(5.8,5,4.6),CF(),F1) H(V(3.2,2.3,1.8),CF(0,-1.1,2.8),F2) H(V(1.3,.8,.6),CF(0,-.3,3.8),F3) H(V(2.2,.25,.3),CF(0,-1.4,3.75),F3)
	for _,s in {-1,1} do H(V(1.5,1,.4),CF(s*1.65,.55,2.3),rgb(24,16,14)) H(V(1.1,.7,.3),CF(s*1.6,.5,2.5),EYE,M.Neon) H(V(1.8,.5,.5),CF(s*1.65,1.3,2.4),F3,nil,A(0,0,s*.28))
		H(V(1.6,3.2,2.6),CF(s*3.1,-1.3,.6),F2,nil,A(0,0,s*-.2)) H(V(1.2,1.6,2),CF(s*3.5,-2.9,.6),F3,nil,A(0,0,s*-.2)) H(V(1.7,2.6,1.1),CF(s*2.1,3.4,0),F1,nil,A(0,0,s*-.22)) H(V(1,1.6,.5),CF(s*2.05,3.2,.55),F2,nil,A(0,0,s*-.22)) H(V(.6,2,.6),CF(s*2.6,5.3,0),F3,nil,A(0,0,s*-.3)) H(V(.4,1,.4),CF(s*.55,-2.35,3.2),rgb(255,255,250))
		-- antler crown
		H(V(.7,4.2,.7),CF(s*1.2,4.2,-.9),AN,gold and M.Metal or M.Wood,A(-.2,0,s*-.3)) H(V(.6,2.6,.6),CF(s*2.4,6.4,-1.2),AN,gold and M.Metal or M.Wood,A(-.2,0,s*-.95)) H(V(.6,2.8,.6),CF(s*1.7,7.2,-1.4),AN,gold and M.Metal or M.Wood,A(-.1,0,s*.12)) H(V(.55,1.8,.55),CF(s*3.7,7.6,-1.4),AN,gold and M.Metal or M.Wood,A(0,0,s*.1)) for _,q in {{1.7,8.9},{3.8,8.7},{.9,5.6}} do H(V(1.3,1,1.3),CF(s*q[1],q[2],-1.4),gold and rgb(255,250,200) or rgb(104,170,66),gold and M.Neon or nil,A(.4,.5,0)) end end
	H(V(1.4,1.1,1.4),CF(0,3,.4),gold and rgb(255,255,255) or rgb(230,90,60),M.Neon,A(.6,.7,0))
end
lynx(-10,false) lynx(10,true)
local cam=workspace.CurrentCamera cam.FieldOfView=30 cam.CFrame=CFrame.lookAt(V(0,2104,48),V(0,2101,0)) task.wait(1.2) return "ok"
