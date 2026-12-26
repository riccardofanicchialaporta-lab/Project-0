-- datamodel: Server (during a playtest, one player, test store). The six special Worker powers (Config.WorkerSpecials) and the badges. About 60 s.
if game.ServerStorage.GameplayTestHook:Invoke("Persistent") then return "STOPPED: real save" end
local K = require(game.ServerStorage.NG_Tests.kit)()
local p, h, Config = K.p, K.hook, K.Config
local Land = require(game.ReplicatedStorage.Shared.Gameplay.FarmLand)
local check, report = K.new()
K.fresh()
h:Invoke("World", p, false, nil, 300) -- Glow Time off
h:Invoke("SetLevel", p, 40, false) h:Invoke("SetCoins", p, 5000000)
local plot = p:GetAttribute("CropPlotId")
local lot = workspace.NightgardenMap.CropFarmDistrict[string.format("CropPlot_%02d", plot)]
p.Character:PivotTo(Land.World(lot, -43, -5, 4)) task.wait(0.4)
local function only(species) -- this pet alone is out
	for _, id in ipairs(table.clone(K.data().pets.equipped)) do h:Invoke("Unequip", p, id) task.wait(0.3) end
	return h:Invoke("GivePet", p, species)
end
local spots, at = { { -62, -9 }, { -52, -9 }, { -42, -9 }, { -62, 0 }, { -52, 0 }, { -42, 0 }, { -33, 0 }, { -33, -9 } }, 0
local function plant(crop) -- the key of the new plant
	at = at % #spots + 1
	local before = K.data().farming.tiles
	h:Invoke("GiveSeeds", p, crop, 1) task.wait(0.3)
	local r = h:Invoke("PlantAt", p, plot, spots[at][1], spots[at][2], crop)
	-- D-152: these checks are about whole crops, so a plant that stays keeps only one fruit here (its fruits: fruit_plants_server)
	for k in K.data().farming.tiles do if not before[k] then if Config.Crops[crop].fruits then h:Invoke("Tile", p, k, { more = {}, left = 1 }) end return k end end
	error("not planted: " .. tostring(r.message))
end
local function tile(k, change) return h:Invoke("Tile", p, k, change) end
local function pull(k) -- stand at the plant: pulling reaches 14 studs, planting reaches further
	local t = tile(k)
	local x, z = t.x, t.z if not x then x, z = Land.Spot(tonumber(k)) end
	p.Character:PivotTo(Land.World(lot, x, z, 4)) task.wait(0.35)
	local r = h:Invoke("TryHarvest", p, plot, tonumber(k))
	p.Character:PivotTo(Land.World(lot, -43, -5, 4)) task.wait(0.1)
	return r
end
local function clear() for k in K.data().farming.tiles do h:Invoke("SetTileReadyNow", p, k) pull(k) end end
local function ripe(k) local t = tile(k) return t ~= nil and t.readyAt <= os.time() + 1 end
local function ripener(species, crop, night)
	clear()
	local a, b = plant(crop), plant(crop)
	tile(a, { readyAt = os.time() + 900 }) tile(b, { readyAt = os.time() + 1200 })
	only(species)
	if night then
		task.wait(2.2)
		check(species .. ": nothing outside Glow Time", not ripe(a) and not ripe(b))
		h:Invoke("World", p, true, nil, 300)
	end
	K.waitFor(4, function() return ripe(a) or ripe(b) end)
	check(species .. ": one " .. crop .. " is ripe at once, the one that needed longest", ripe(b) and not ripe(a))
	task.wait(2.2)
	check(species .. ": then it rests", not ripe(a))
	local used = K.data().farming.specials[species]
	check(species .. ": the rest is saved", type(used) == "number" and math.abs(os.time() - used) < 15, used)
	h:Invoke("SpecialUsed", p, species, os.time() - Config.WorkerSpecials[species].seconds - 1)
	K.waitFor(4, function() return ripe(a) end)
	check(species .. ": and works again after it", ripe(a))
	h:Invoke("World", p, false, nil, 300)
end
ripener("AshbornPhoenix", "Wyrmvine", false)
ripener("AuroraReindeer", "Glassmelon", true)
-- Moth
clear()
do
	local a, b = plant("Voidbloom"), plant("Voidbloom")
	local night = h:Invoke("World", p, false, nil, 300).nightIndex
	for i, k in { a, b } do tile(k, { readyAt = os.time() + 600 + i * 100, mutation = "None", nightRoll = night }) end
	only("MoonmotherMoth")
	h:Invoke("World", p, true, nil, 300)
	K.waitFor(4, function() return tile(b).mutation ~= "None" end)
	check("Moth: one Voidbloom is sure to mutate", tile(b).mutation ~= "None" and tile(a).mutation == "None", tile(b).mutation)
	tile(b, { mutation = "None" }) task.wait(2.2)
	check("Moth: once each Glow Time", tile(a).mutation == "None" and tile(b).mutation == "None")
	h:Invoke("World", p, false, nil, 300)
	-- Opossum
	only("GlowcapOpossum")
	tile(a, { readyAt = os.time() - 1, mutation = "None" })
	K.waitFor(4, function() return tile(a).retried end)
	check("Opossum: a ripe plain Voidbloom gets a second try", tile(a).retried == true and not tile(b).retried)
	tile(a, { mutation = "None" }) task.wait(2.2)
	check("Opossum: only one", tile(a).mutation == "None")
	-- how often it works: like a planting with its bonus
	local wins, tries = 0, 0
	local want = 0 for _, m in Config.Mutations do want += m.chance end want = math.min(1, want * (1 + 0.70 * Config.WorkerFavoriteMult))
	for _ = 1, 8 do tile(a, { retried = "nil", mutation = "None" }) K.waitFor(2, function() return tile(a).retried end) tries += 1 if tile(a).mutation ~= "None" then wins += 1 end end
	check("Opossum: not always", wins < tries, wins .. " of " .. tries .. ", chance " .. string.format("%.0f%%", want * 100))
	-- Unicorn
	only("PrismUnicorn")
	tile(a, { mutation = "Golden", readyAt = os.time() - 1 }) task.wait(2.2)
	local soil for _, s in lot.PlantingTiles:GetChildren() do if s:GetAttribute("TileIndex") == tonumber(a) then soil = s end end
	check("Unicorn: a mutated Voidbloom shines", soil and soil:GetAttribute("Prism") == true)
	local plain, gold = h:Invoke("SellPrice", p, "Voidbloom", "Normal", "None"), h:Invoke("SellPrice", p, "Voidbloom", "Normal", "Golden")
	local bonus = 0.15 * Config.WorkerFavoriteMult
	check("Unicorn: the sale bonus counts twice for it", math.abs(plain / Config.UnitValue("Voidbloom", "Normal", "None") - 1 - bonus) < 0.001 and math.abs(gold / Config.UnitValue("Voidbloom", "Normal", "Golden") - 1 - 2 * bonus) < 0.001, string.format("%.3f and %.3f", plain / Config.UnitValue("Voidbloom", "Normal", "None"), gold / Config.UnitValue("Voidbloom", "Normal", "Golden")))
	h:Invoke("Rejoin", p, 5) task.wait(3)
	local d = K.data().farming
	check("the saved rest and the used try survive a rejoin", d.specials.AshbornPhoenix ~= nil and d.specials.AuroraReindeer ~= nil and d.specials.MoonmotherMoth ~= nil and d.tiles[a] and d.tiles[a].retried == true)
end
-- Koi
p.Character:PivotTo(Land.World(lot, -43, -5, 4)) task.wait(0.4)
clear() only("LagoonKoi")
local large = false
for _ = 1, 14 do
	local k = plant("Moonpepper")
	tile(k, { size = "Normal", readyAt = os.time() - 1 })
	local r = pull(k)
	if string.find(r.message, "and 1 Large", 1, true) then large = true break end
end
check("Koi: its extra crop is Large", large)
-- badges
h:Invoke("SetCoins", p, 5000000)
h:Invoke("Hatch", p, "MoonfallEgg", { pet = 0.99999, variant = "Normal", huge = false }) task.wait(0.5)
local earned = {} for _, b in h:Invoke("Badges", p) do earned[b] = (earned[b] or 0) + 1 end
check("badges: harvest, hatch and Mythic noted once each", earned.FirstHarvest == 1 and earned.FirstHatch == 1 and earned.MythicHatch == 1, table.concat(h:Invoke("Badges", p), ","))
local n, zero = 0, 0 for _, b in Config.Badges do n += 1 if b.id == 0 then zero += 1 end end
check("12 badges in the list", n == 12, zero .. " without an id")
return report(true)
