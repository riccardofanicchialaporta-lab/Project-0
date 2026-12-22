-- datamodel: Server (playtest, one player, test store). Not a test: a Level 40 farm with 5 fields and 40 plants, to look at.
local HS=game:GetService("HttpService") local p repeat task.wait(0.3) p=game.Players:GetPlayers()[1] until p local h=game.ServerStorage:WaitForChild("GameplayTestHook",30) task.wait(5)
local Land=require(game.ReplicatedStorage.Shared.Gameplay.FarmLand)
h:Invoke("ResetProfile",p) task.wait(2) h:Invoke("TutorialSkip",p) task.wait(1) h:Invoke("SetLevel",p,40) h:Invoke("SetCoins",p,900000) h:Invoke("Save", p)
local rec = HS:JSONDecode(h:Invoke("Record", p)) rec.lock=nil
local f=rec.data.farming f.tiles={} f.expansionTier=3
local crops={"Emberroot","Stormgourd","Duskgrain","Thornberry","Moonpepper","Glassmelon","Wyrmvine","Voidbloom"}
local now=os.time() local rnd=Random.new(5) local sizes={"Normal","Normal","Large","Small","Giant"} local muts={"None","None","None","Golden","Rainbow","Electric","Frozen","Moonlit"}
for i=1,40 do local x,z=Land.Spot(i) f.tiles[tostring(i)]={crop=crops[(i-1)%8+1],plantedAt=now-300,readyAt=(i%5==0) and now+600 or now-1,size=sizes[rnd:NextInteger(1,5)],mutation=muts[rnd:NextInteger(1,8)],x=x+rnd:NextNumber(-2,2),z=z+rnd:NextNumber(-1.5,1.5)} end
h:Invoke("ResetProfile", p, HS:JSONEncode(rec)) task.wait(3)
local lot=workspace.NightgardenMap.CropFarmDistrict[string.format("CropPlot_%02d",p:GetAttribute("CropPlotId"))]
p.Character:PivotTo(Land.World(lot,0,-30,4)*CFrame.Angles(0,math.pi,0))
return "ok"
