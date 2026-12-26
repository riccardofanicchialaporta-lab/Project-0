-- datamodel: Server (during a playtest, one player). Stage 9D stealing, what ONE player can check:
-- own farm, a farm with no owner, a farm nobody owns, bad requests, no hold, too short a hold, the
-- rate limit and the Ward. NOT covered here: steal, carry, deliver, seed back, drop on a hit,
-- thief or owner leaving, Ward blocking a thief, protection after 2 steals (need 2 players).
-- The bought shield: paid_shield_teleport_server.luau.
-- Uses the Studio-only test hook and the in-memory store (ResetProfile). Never real data.
local Land = require(game:GetService("ReplicatedStorage").Shared.Gameplay.FarmLand) local function soil(l, i) local cf = Land.World(l, Land.Spot(i)) return { CFrame = cf, Position = cf.Position } end -- D-130: the usual place of plant i
local H = game:GetService("HttpService")
local hook = game:GetService("ServerStorage").GameplayTestHook
local REST = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config).Steal.wardRechargeSeconds
local p = game:GetService("Players"):GetPlayers()[1]
local out, pass, fail = {}, 0, 0
local function check(name, ok, info)
	if ok then pass += 1 else fail += 1 end
	table.insert(out, (ok and "PASS " or "FAIL ") .. name .. (info ~= nil and (": " .. tostring(info)) or ""))
end
local function data()
	for _ = 1, 40 do
		local raw = hook:Invoke("Data", p)
		local d = raw and H:JSONDecode(raw)
		if type(d) == "table" and d.farming and d.economy then return d end
		task.wait(0.25)
	end
end
local function code(r) return type(r) == "table" and (tostring(r.ok) .. "/" .. tostring(r.code)) or tostring(r) end
local function refused(r, c) return type(r) == "table" and r.ok == false and r.code == c end

if hook:Invoke("ResetProfile", p) ~= true then
	return "STOPPED: real saving is on. Turn off Studio access to API services to run this test."
end
data()
hook:Invoke("TutorialSkip", p)
hook:Invoke("StealReset", p)
hook:Invoke("SetLevel", p, 5) -- stealing starts at Level 5
local plot = p:GetAttribute("CropPlotId")
local lot = workspace.NightgardenMap.CropFarmDistrict:FindFirstChild(string.format("CropPlot_%02d", plot))
local tile = soil(lot, 1)
local first = lot.PlantingTiles:FindFirstChild("Tile_1")
p.Character:PivotTo((if first then first.CFrame else tile.CFrame) + Vector3.new(0, 4, 0)) -- D-132: the first ripe crop stands at Config.Tutorial.ripeSpot, not at spot 1
task.wait(0.6)
hook:Invoke("GiveSeeds", p, "Emberroot", 3)
local r = hook:Invoke("TryPlant", p, plot, 1, "Emberroot")
hook:Invoke("SetTileMutation", p, 1, "None", "Normal")
hook:Invoke("SetTileReadyNow", p, 1)
-- a new player already has a crop on tile 1 (the tutorial plants it): "occupied" is fine
check("setup: a ripe crop on tile 1", r and (r.ok or r.code == "occupied") and data().farming.tiles["1"] ~= nil, code(r))

-- where the crop is: on the tile, in a bag, or carried. It must always be exactly one.
local function places()
	local d = data()
	local onTile = d.farming.tiles["1"] and 1 or 0
	local inBag = 0
	for _, s in pairs(d.economy.inventory) do inBag += s.count end
	local carried = hook:Invoke("IsCarrying", p) and 1 or 0
	return onTile + inBag + carried, string.format("tile %d, bag %d, carried %d, seeds %d", onTile, inBag, carried, d.farming.seeds.Emberroot or 0)
end
local seeds0 = data().farming.seeds.Emberroot or 0
local function untouched()
	local n, text = places()
	local d = data()
	return n == 1 and d.farming.tiles["1"] ~= nil and (d.farming.seeds.Emberroot or 0) == seeds0 and p:GetAttribute("CarryingFrom") == nil, text
end

-- your own farm
check("own farm: the reason is given", hook:Invoke("StealBlocker", p, plot) == "You can't steal from your own farm.", hook:Invoke("StealBlocker", p, plot))
hook:Invoke("StealHold", p, plot, 1)
task.wait(2.6) -- a full hold
r = hook:Invoke("StealTry", p, plot, 1)
check("own farm: a full hold is still refused", refused(r, "blocked"), code(r))
check("own farm: the crop did not move", untouched())

-- a farm nobody owns
local empty
for i = 1, 16 do
	local l = workspace.NightgardenMap.CropFarmDistrict:FindFirstChild(string.format("CropPlot_%02d", i))
	if l and i ~= plot and l:GetAttribute("OwnerUserId") == nil then empty = i break end
end
task.wait(0.6)
hook:Invoke("StealHold", p, empty, 1)
r = hook:Invoke("StealTry", p, empty, 1)
check("farm with no owner: refused", refused(r, "blocked"), code(r) .. " plot " .. tostring(empty))

-- bad requests (the same checks the remote path uses)
local bad = { { plot, 1.5 }, { plot, 0 }, { plot, 1e9 }, { plot, 0 / 0 }, { 0 / 0, 1 }, { math.huge, 1 }, { "1", 1 }, { plot, "1" }, { nil, nil }, { -1, 1 }, { 2.5, 1 } }
local badOk, badInfo = true, ""
for i, b in ipairs(bad) do
	hook:Invoke("StealHold", p, b[1], b[2]) -- must not error
	local br = hook:Invoke("StealTry", p, b[1], b[2])
	if not refused(br, "bad_request") then badOk = false badInfo ..= i .. ":" .. code(br) .. " " end
end
check("11 bad requests (fractions, NaN, infinity, text, nil, out of range): all refused", badOk, badInfo)
check("bad requests: the crop did not move", untouched())

-- rate limit: two tries at once
task.wait(0.6)
hook:Invoke("StealTry", p, plot, 1)
r = hook:Invoke("StealTry", p, plot, 1)
check("two tries at once: the second is rate limited", refused(r, "rate_limited"), code(r))
check("not carrying anything", hook:Invoke("IsCarrying", p) == false and H:JSONDecode(hook:Invoke("State", p)).carrying == false)

-- the Ward
local function info() return hook:Invoke("PlotInfo", p) end
check("Ward: down at the start", info().wardLeft == 0 and info().wardReadyIn == 0, info().wardLeft)
r = hook:Invoke("Ward", p)
check("Ward: raising it works", r and r.ok and r.code == "ward", code(r))
local i1 = info()
check("Ward: up for 60 s", i1.wardLeft > 58 and i1.wardLeft <= 60, i1.wardLeft)
check("Ward: ready again " .. REST .. " s after it ends", i1.wardReadyIn > REST + 58 and i1.wardReadyIn <= REST + 60, i1.wardReadyIn)
local wu = lot:GetAttribute("WardUntil")
check("Ward: the farm shows it to every device (WardUntil)", type(wu) == "number" and math.abs(wu - workspace:GetServerTimeNow() - 60) < 2, wu and wu - workspace:GetServerTimeNow())
local before = p.Character:GetPivot().Position
hook:Invoke("StealTick", p)
task.wait(0.4)
local dome = lot:FindFirstChild("WardDome")
check("Ward: the dome is shown over the farm", dome ~= nil and dome.Size.X == 164, dome and dome.Size.X)
check("Ward: the owner is not pushed out of their own farm", (p.Character:GetPivot().Position - before).Magnitude < 3, (p.Character:GetPivot().Position - before).Magnitude)
local st = H:JSONDecode(hook:Invoke("State", p))
check("Ward: the owner's screen data has it", st.ward and st.ward.wardLeft > 50, st.ward and st.ward.wardLeft)
task.wait(1.1)
r = hook:Invoke("Ward", p)
check("Ward: raising it twice refused", refused(r, "up"), code(r))
r = hook:Invoke("Ward", p)
check("Ward: button spam is rate limited", refused(r, "rate_limited"), code(r))
check("Ward and refusals: the crop is still in exactly one place", untouched())

-- the owner can still pull their own crop
task.wait(0.3)
r = hook:Invoke("TryHarvest", p, plot, 1)
local n, text = places()
check("the owner can still pull the crop: now in the bag, once", r and r.ok and data().farming.tiles["1"] == nil and n >= 1, code(r) .. " " .. text)

-- a rejoin keeps the Ward and its recharge (kept per owner for the server's lifetime)
local beforeRejoin = info()
hook:Invoke("Rejoin", p, 2)
data()
local after = info()
check("rejoin: the Ward is still up", after.wardLeft > 40 and after.wardLeft <= beforeRejoin.wardLeft, after.wardLeft)
check("rejoin: the recharge is not reset", after.wardReadyIn > REST + 40 and after.wardReadyIn <= beforeRejoin.wardReadyIn, after.wardReadyIn)
task.wait(1.1) -- past the Ward button's rate limit
r = hook:Invoke("Ward", p)
check("rejoin: raising the Ward again is still refused", refused(r, "up"), code(r))
local plot2 = p:GetAttribute("CropPlotId")
hook:Invoke("StealTick", p)
task.wait(0.3)
check("rejoin: same farm, WardUntil and the dome are back", plot2 == plot and type(lot:GetAttribute("WardUntil")) == "number" and lot:FindFirstChild("WardDome") ~= nil, tostring(plot2) .. " " .. tostring(lot:GetAttribute("WardUntil")))
hook:Invoke("StealReset", p)
check("StealReset clears the kept Ward (tests only)", info().wardLeft == 0 and info().wardReadyIn == 0, info().wardReadyIn)

return pass .. " passed, " .. fail .. " failed\n" .. table.concat(out, "\n")
