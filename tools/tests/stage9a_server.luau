-- datamodel: Server (during a playtest, one player). Stage 9A checks: Perfect Pull judging,
-- rejoin safety, foreign/bad pull requests, skip once, Lightpillar.
-- Uses the Studio-only test hook and the in-memory store (ResetProfile). Never real data.
local Land = require(game:GetService("ReplicatedStorage").Shared.Gameplay.FarmLand) local function soil(l, i) local cf = Land.World(l, Land.Spot(i)) return { CFrame = cf, Position = cf.Position } end -- D-130: the usual place of plant i
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local H = game:GetService("HttpService")
local hook = game:GetService("ServerStorage").GameplayTestHook
local p = game:GetService("Players"):GetPlayers()[1]
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info and (" — " .. tostring(info)) or ""))
end
local function data()
	for _ = 1, 40 do
		local raw = hook:Invoke("Data", p)
		local d = raw and H:JSONDecode(raw)
		if type(d) == "table" and d.tutorial then return d end
		task.wait(0.25)
	end
end
local function petCount() local n = 0 for _ in pairs((data() or { pets = { owned = {} } }).pets.owned) do n += 1 end return n end
-- SAFETY: ResetProfile only works with the in-memory test store. If it refuses, Studio is using
-- REAL saves (API access on), so stop before changing anything.
if hook:Invoke("ResetProfile", p) ~= true then
	return "STOPPED: real saving is on. Turn off Studio access to API services to run this test."
end
local lot = workspace.NightgardenMap.CropFarmDistrict:FindFirstChild(string.format("CropPlot_%02d", p:GetAttribute("CropPlotId")))
local plot = p:GetAttribute("CropPlotId")
local function J(h, e, s) return table.unpack(hook:Invoke("Judge", p, h, e, s) or {}) end
local a, b, c = J(0.3, false, 2) check("too early: miss, streak reset", a == false and b == 0 and c == 0)
a, b, c = J(0.62, false, 0) check("0.62 s: Perfect +20%", a and math.abs(b - 0.2) < 1e-6 and c == 1)
a = J(0.90, false, 0) check("0.90 s: Perfect (lag allowance)", a == true)
a, b = J(0.95, false, 0) check("0.95 s: miss", a == false and b == 0)
a, b, c = J(0.7, false, 9) check("streak capped at +40%", b and math.abs(b - 0.4) < 1e-6 and c == 10)
a, b, c = J(0.6, true, 3) check("Easy pull: +10%, streak kept", b and math.abs(b - 0.1) < 1e-6 and c == 3)
check("release without start ignored", hook:Invoke("PullRelease", p, plot, 1) == nil)
hook:Invoke("PullStart", p, plot % 16 + 1, 1)
check("pull on another farm ignored", hook:Invoke("PullRelease", p, plot % 16 + 1, 1) == nil)
hook:Invoke("ResetProfile", p)
local d = data()
check("new player starts the tutorial", d and not d.tutorial.done and Config.TutorialSteps[math.max(1, d.tutorial.step)].id == "pick", d and d.tutorial.step)
task.wait(3) -- the reset puts the player back on their farm; wait before moving them
check("no trader at the farm gate (D-137)", lot:FindFirstChild("TutorialTrader") == nil)
hook:Invoke("TutorialSkip", p)
check("skip gives no pet: the first one is hatched", petCount() == 0)
hook:Invoke("Rejoin", p, 5)
d = data()
check("rejoin: still done, still no pet", d and d.tutorial.done and petCount() == 0)
hook:Invoke("ResetProfile", p)
data()
task.wait(3)
hook:Invoke("TutorialSkip", p)
hook:Invoke("GiveSeeds", p, "Emberroot", 2)
if not lot.PlantingTiles:FindFirstChild("Tile_1") then -- D-137: a new farm is empty
	p.Character:PivotTo(soil(lot, 1).CFrame * CFrame.new(0, 4, 0))
	task.wait(0.5)
	hook:Invoke("TryPlant", p, plot, 1, "Emberroot")
	task.wait(0.3)
end

hook:Invoke("SetTileMutation", p, 1, "Rainbow", "Colossal")
hook:Invoke("SetTileReadyNow", p, 1)
task.wait(1.5)
local tile = lot.PlantingTiles.Tile_1
check("Colossal Rainbow raises a Lightpillar", tile:FindFirstChild("Lightpillar") ~= nil)
check("mutation public once ripe", tile:GetAttribute("Mutation") == "Rainbow")
return pass .. " passed, " .. fail .. " failed\n" .. table.concat(out, "\n")
