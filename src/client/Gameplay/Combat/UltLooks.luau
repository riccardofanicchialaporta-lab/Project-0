--!nonstrict
-- How each of the 60 ultimates looks. Three parts:
--   LOOKS   per ultimate: four colours (main, light, dark, glow) and the style of its kind
--   KINDS   one animator per message of the server (PetMoves.look): "run" (Pack, Wave, Charge, Line,
--           Passes, Rebound, Copies, Beam, Eruption), "fall" (Crash), "hunt" and "lock" (Dive), "drop"
--           (Rain, Swarm), "ring", "quake", "whirl" (Pull), "slash" (Flurry), "cage", "howl", "dark"
--   Caster  the pet itself, big beside its owner, doing its part of the move
-- The server says where and when. The floor marks are exactly as big as what the server hits, and they
-- are full at the moment it hits. Red edge: somebody else's. Mint: safe.
-- Rarity = shape and finish: Common one clean idea, Epic a second layer, Legendary and Mythic one short
-- moment in the sky or a giant shape. Never more flashing.
-- The 12 Legendary and Mythic ones are drawn by FxSurprises while Config says `surprise`; the looks here
-- are then only used when a surprise is switched off.
-- For other modules: M.Context(id, attacker, at, dir, wait) then M.Kinds[what](context) plays one.
local Players = game:GetService("Players")
local Combat = script.Parent
local Stage = require(Combat:WaitForChild("FxStage"))
local Props = require(Combat:WaitForChild("FxProps"))
local Shapes = require(Combat:WaitForChild("FxShapes"))
local Debris = require(Combat:WaitForChild("FxDebris"))
local World = require(Combat:WaitForChild("FxWorld"))
local Vfx = require(Combat:WaitForChild("Vfx"))
local Signs = require(Combat:WaitForChild("Signs"))
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config"))

local M = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local N, S, ICE, ROCK, MT = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Glass, Enum.Material.Slate, Enum.Material.Metal
local BALL, ROUND = Enum.PartType.Ball, Enum.PartType.Cylinder
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local DANGER = Color3.fromRGB(255, 78, 66)
local SAFE = Color3.fromRGB(120, 255, 170)
local UP = Vector3.yAxis
local pi, sin, cos, abs = math.pi, math.sin, math.cos, math.abs
local K, Out, In, Back, Pop = Stage.K, Stage.Out, Stage.In, Stage.Back, Stage.Pop

----------------------------------------------------------------------------------------------
-- The 60 looks: { main, light, dark, glow, style }
----------------------------------------------------------------------------------------------
local LOOKS = {
	-- Pack
	PackOfStone = { "9A9488", "CFC8B8", "5C574E", "FFB43C", "stone" },
	HailstonePack = { "A8DCF4", "EAFBFF", "5A8FB8", "7CD8FF", "ice" },
	MoonlitPack = { "8FA8F0", "F2F5FF", "3A4684", "FFE68C", "moon" },
	-- Wave
	MurderOfCrows = { "34343F", "FF9A4C", "1C1C26", "7A7A8C", "crows" },
	RapidsRush = { "2F9BD8", "E8FBFF", "1C6CA8", "6CD6F4", "water" },
	RideOfShadows = { "2C1E4E", "B88CFF", "140C28", "8A4CFF", "shadow" },
	-- Charge
	CopperAvalanche = { "D0793C", "FFC08A", "7E4420", "FF9A4C", "copper" },
	BriarCharge = { "5E8A3C", "D4EC9C", "3C4A24", "FF5C8A", "briar" },
	ThunderCharge = { "5C6CB4", "FFFFFF", "2C3468", "FFE14A", "thunder" },
	-- Line
	Moonspear = { "7C8CD0", "F4F6FF", "3A4270", "BFD4FF", "spear" },
	SpiresBelow = { "8C8078", "C8BCB0", "544A46", "7CF0B4", "spires" },
	AgeOfIce = { "8CD0F0", "F4FDFF", "3E7CB0", "B4F4FF", "glacier" },
	-- Passes
	CinderDash = { "FF7A3C", "FFD27C", "4A3830", "FF5A28", "cinder" },
	SpiritHunt = { "6CE0A8", "E8FFF4", "2C6C58", "A8FFD4", "spirit" },
	LunarPasses = { "7C90E0", "FFFFFF", "2A2E5C", "FFE68C", "lunar" },
	-- Rebound
	BreakerRoll = { "3CA8E0", "F0FCFF", "1E6CA4", "8CE4FF", "breaker" },
	Cloudstampede = { "D4DEF0", "FFFFFF", "8C9CBC", "FFE14A", "cloud" },
	MoltenRoll = { "4C3A38", "FFD24A", "2C2020", "FF6A28", "molten" },
	-- Flurry
	ThicketFlurry = { "5EB04C", "F4FFC8", "2E5C2C", "FFD24A", "thicket" },
	ChainLightningClaws = { "4C6CE0", "FFFFFF", "28367C", "FFE14A", "lightning" },
	SolarFlurry = { "FF9A2C", "FFF6C8", "A84C14", "FFD23C", "solar" },
	-- Copies
	NineShadows = { "3A3450", "B4A0E8", "1A1628", "9C7CF0", "shadows" },
	BlizzardCopies = { "DCEEFA", "FFFFFF", "7CA4C4", "7CD8FF", "snow" },
	HallOfMirrors = { "B4C8E8", "F4FAFF", "7C6CB4", "FF9CE4", "mirrors" },
	-- Crash
	Timberfall = { "8A5E3C", "E0B888", "4E3422", "6CB84C", "log" },
	JawsOfTheDeep = { "B49A64", "FFF2CC", "7C6438", "3CE0C8", "jaws" },
	MoonfallKick = { "B8C4F0", "FFFFFF", "5C6CB0", "8CF0FF", "comet" },
	-- Dive
	SilentDive = { "7A62B8", "E8DCFF", "3A2E68", "FFC95C", "owl" },
	SkybreakerDive = { "4CA0D8", "FFFFFF", "2C5C90", "FFE14A", "gull" },
	WhiteSilence = { "E4F0FA", "FFFFFF", "9CB8D0", "8CDCFF", "leopard" },
	-- Rain
	ThousandQuills = { "9A6234", "FFD694", "5A3818", "FFA83C", "quills" },
	AntlerFall = { "F0D8A0", "FFF0C8", "A88450", "4CF0B0", "antlers" },
	BlackFeatherRain = { "2E2A3C", "B49CE8", "181420", "8A5CE0", "feathers" },
	-- Swarm
	WildfireChase = { "FF6A28", "FFF0A0", "A83014", "FFB43C", "fire" },
	SmokeAndClaw = { "5C5868", "FFD8C8", "34303C", "FF6A3C", "smoke" },
	Sandstorm = { "E0B870", "FFF0CC", "A87C44", "FFD27C", "sand" },
	-- Ring
	TidalPincers = { "E8643C", "FFE0C8", "2F8CC8", "6CD6F4", "tide" },
	GeodeBurst = { "9C6CE0", "F4DCFF", "5C4C74", "FF8CF0", "geode" },
	RingOfFire = { "FF6A28", "FFF6B0", "B4401C", "FFC23C", "fire" },
	-- Quake
	Rootquake = { "8A6440", "9CD45C", "5A3E28", "7EC850", "roots" },
	IceshelfBreak = { "9CD8F0", "F4FDFF", "4C88B4", "C4F4FF", "ice" },
	TempleDrums = { "B4783C", "F8E4B8", "7C4C28", "FFC83C", "drums" },
	-- Pull
	VinewhipCoil = { "5CA044", "C8F08C", "2E5C28", "FF7CA8", "vines" },
	Undertow = { "2C88C4", "E4FAFF", "184C80", "6CE4F4", "water" },
	WhirlwindPull = { "B4C4D0", "FFFFFF", "7488A0", "FFE9A0", "wind" },
	-- Cage
	MidnightWeb = { "4C3C78", "F0E8FF", "241C40", "C49CFF", "web" },
	DiamondCoil = { "9CE8FF", "FFFFFF", "4C8CC4", "E4FFFF", "diamond" },
	ConstellationCage = { "3C4694", "FFFFFF", "1A1E48", "FFE68C", "stars" },
	-- Beam
	PrismBeam = { "FF7CB4", "FFFFFF", "6C5CE0", "7CF0E4", "prism" },
	RiddleOfLight = { "E8C878", "FFFBE0", "A8843C", "FFE27A", "riddle" },
	CrescentSweep = { "5C74E8", "D8E0FF", "3A4270", "FFC23C", "crescent" },
	-- Howl
	WinterHowl = { "9CDCF8", "FFFFFF", "4C88B4", "C8F4FF", "winter" },
	KingsBlaze = { "FF6A1E", "FFF2A0", "B43410", "FFB42C", "blaze" },
	EchoStorm = { "9C6CE8", "F4E4FF", "4C2C80", "D49CFF", "echo" },
	-- Eruption
	RedStampede = { "E83C1E", "FFE07C", "7C1C10", "FF8A28", "fire" },
	ShardStorm = { "A878F0", "FFFFFF", "5C44A0", "FF9CF4", "shards" },
	DesertSting = { "E0A850", "FFF0C8", "9C6C2C", "4CF0C0", "sting" },
	-- Eclipse
	Blackout = { "2A2436", "E8C8FF", "0E0A16", "FF9C4C", "blackout" },
	FirstLight = { "6C5470", "FFF8D8", "2C2038", "FFD86C", "dawn" },
	TotalEclipse = { "3A2C68", "FFFFFF", "120C24", "FFB45C", "total" },
}
M.Looks = LOOKS
-- what it sounds like (CombatAssets "elStone" ...)
local ELEMENT: { [string]: string } = {}
for element, styles in pairs({
	Stone = "stone copper spires log antlers roots geode drums sting quills", Water = "water breaker jaws tide", Ice = "ice glacier snow leopard winter shards diamond",
	Fire = "cinder molten solar fire smoke blaze", Thunder = "thunder lightning echo cloud", Wind = "crows briar thicket owl gull feathers sand vines wind crescent",
	Moon = "moon spear spirit lunar mirrors comet stars prism riddle dawn", Dark = "shadow shadows web blackout total",
}) do
	for style in string.gmatch(styles, "%a+") do
		ELEMENT[style] = "el" .. element
	end
end
function M.Element(id: string): string?
	local look = LOOKS[id]
	return look and ELEMENT[look[5]]
end
-- the same for the drawn effects (Vfx): plants have their own
local PLANTS = { briar = true, thicket = true, vines = true, roots = true, log = true }
function M.Vfx(id: string): any
	local look, pet = LOOKS[id], M.PetOf(id)
	if not look or not pet then
		return nil
	end
	local c = { m = Color3.fromHex(look[1]), l = Color3.fromHex(look[2]), d = Color3.fromHex(look[3]), g = Color3.fromHex(look[4]) }
	local hue = c.g:ToHSV()
	local cool = string.find("elWater elIce elWind", ELEMENT[look[5]] or "-", 1, true) ~= nil
	if cool and hue > 0.06 and hue < 0.2 then
		c.g, c.l = c.m, c.l -- water, ice and wind are never yellow, even with a yellow light on the pet
	end
	return Signs.Dress(Vfx.Look(if PLANTS[look[5]] then "Leaf" else string.sub(ELEMENT[look[5]] or "elStone", 3), c, M.Tier(pet.rarity)), pet.id, 4)
end
local TIER = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6 }
local petOf = {}
for _, pet in Config.Combat.pets do
	petOf[pet.ultimate] = pet
	local row, look = Signs.Rows[pet.id], LOOKS[pet.ultimate]
	if row and look then -- every pet has colours of its own (SignRows); the ones above are the older ones
		look[1], look[2], look[3], look[4] = row[1], row[2], row[3], row[4]
	end
end
function M.PetOf(id: string): any
	return petOf[id]
end
function M.Tier(rarity: string): number
	return TIER[rarity] or 1
end

-- Everything an animator needs to know about one ultimate.
function M.Context(id: string, who: any, at: Vector3, dir: Vector3?, wait: number)
	local L, ult, pet = LOOKS[id], Config.Combat.ultimates[id], petOf[id]
	if not L or not ult or not pet then
		return nil
	end
	local c = { m = Color3.fromHex(L[1]), l = Color3.fromHex(L[2]), d = Color3.fromHex(L[3]), g = Color3.fromHex(L[4]) }
	local mine = who == Players.LocalPlayer
	return {
		id = id, ult = ult, c = c, style = L[5], tier = TIER[pet.rarity] or 1, species = pet.id,
		who = who or "nobody", root = World.RootOf(World.ModelOf(who)), mine = mine, edge = if mine then c.g else DANGER,
		at = at, dir = if dir and dir.Magnitude > 0.1 then dir.Unit else -Vector3.zAxis, wait = math.max(wait, 0.02),
	}
end

----------------------------------------------------------------------------------------------
-- Pieces that several animators share
----------------------------------------------------------------------------------------------
local function rnd(seed: number)
	return Random.new(seed)
end
-- a pet model as the thing that hits; finish by the idea of the ultimate
local function body(a, x, tall: number, finish: any?)
	return a:Pet(x.species, tall, finish)
end
-- running on four legs: bounds, and leans into them
local function gait(cf: CFrame, z: number, height: number?): CFrame
	local s = z * 0.32
	return cf * CF(0, abs(sin(s)) * (height or 1.1), 0) * A(cos(s * 2) * 0.16, 0, 0)
end
-- Things along the way of a sweep. Each pops up when the front is there, and sinks again.
local function trail(a, x, spots, make, hold: number, fall: number)
	local list = {}
	for i, s in spots do
		list[i] = { th = a:Prop(make(i)), cf = s.cf, at = x.wait + s.z / x.ult.speed, k = s.k or 1 }
	end
	return function(t: number)
		for _, e in list do
			local k = Pop(t, e.at, 0.12, hold, fall) * e.k
			if k > 0.02 then
				e.th:Set(e.cf, k)
			else
				e.th:Hide()
			end
		end
	end
end
-- blocks between two points: a thread, a rope, a line of light
local function between(from: Vector3, to: Vector3): (CFrame, number)
	local way = to - from
	if way.Magnitude < 0.05 then
		return CF(from), 0.05
	end
	return CFrame.lookAlong((from + to) / 2, way, if abs(way.Unit.Y) > 0.98 then Vector3.xAxis else UP), way.Magnitude
end
M.Between = between
-- The one short moment of a Legendary or Mythic: a giant pale shape behind its owner.
function M.Giant(a, x, tall: number, alpha: number?)
	return a:Pet(x.species, tall, { x.c.g:Lerp(x.c.m, 0.35), 0.8, N, alpha or 0.28 })
end
local function groundFx(at: Vector3, x, size: number)
	local g = World.GroundUnder(nil, at + V(0, 2, 0))
	Shapes.Dust(at, UP, g.color, 8, 22, size * 0.45, 82)
	return g
end
local function landed(at: Vector3, x, radius: number)
	Shapes.Ring(at, UP, x.c.g, radius * 0.5, radius * 2, 0.32, 22)
end

----------------------------------------------------------------------------------------------
-- "run": things that go forward from a line
----------------------------------------------------------------------------------------------
local RUN = {}
local function sweep(x, tail: number)
	local u = x.ult
	local run = u.distance / u.speed
	local a = Stage.Act(x.wait + run + tail)
	return a, CFrame.lookAlong(x.at, x.dir), run
end
-- the marks on the floor of every lane
local function lanes(a, x, cf, run)
	local list = {}
	for i, lane in x.ult.lanes do
		list[i] = { mark = a:Lane(x.ult.laneHalfWidth, x.ult.distance, x.edge, x.c.m), cf = cf * CF(lane, 0, 0) }
	end
	return function(t)
		local show = K(t, 0, 0.12) * (1 - K(t, x.wait + run * 0.5, run * 0.5 + 0.1))
		for _, e in list do
			e.mark:Set(e.cf, Out(K(t, 0, x.wait)), show)
		end
	end
end

local STONEY = { stone = { "9A9488", 0.74, ROCK }, ice = { "A8DCF4", 0.72, ICE, 0.9 }, moon = { "A8BCFF", 0.55, S, 0.72 } }
function RUN.Pack(x)
	local a, cf, run = sweep(x, 0.55)
	local f = STONEY[x.style]
	local mark = lanes(a, x, cf, run)
	local pets, spots = {}, {}
	for i, lane in x.ult.lanes do
		pets[i] = body(a, x, 4.8, { Color3.fromHex(f[1]), f[2], f[3], f[4] })
		for s = 1, Stage.Few(7) do
			table.insert(spots, { cf = cf * CF(lane + (s % 2 * 2 - 1) * 0.9, 0.1, -s * 5) * A(0, s * 1.3, 0), z = s * 5, k = 0.55 })
		end
	end
	local make = if x.style == "stone" then Props.rock elseif x.style == "ice" then Props.ice else Props.print
	local steps = trail(a, x, spots, function()
		return make(x.c)
	end, 0.25, 0.3)
	for _, s in spots do
		s.k = 0.8
	end
	local moon = x.style == "moon" and a:Prop(Props.moon(x.c))
	for i, lane in x.ult.lanes do
		a:At(x.wait * 0.15, function()
			groundFx((cf * CF(lane, 0, 0)).Position, x, 7)
		end)
		a:At(x.wait + run, function()
			local at = (cf * CF(lane, 1.5, -x.ult.distance)).Position
			if x.style == "moon" then
				Debris.Petals(at, UP, x.c.l, 8, 20, 80)
			else
				Debris.Rocks(at, x.dir + UP, x.c.m, f[3], 8, 26, 50, x.at.Y)
			end
		end)
	end
	a.step = function(t)
		mark(t)
		steps(t)
		local go = K(t, x.wait, run)
		local z = go * x.ult.distance
		local after = K(t, x.wait + run, 0.3)
		for i, lane in x.ult.lanes do
			local wake = K(t, 0.05 + i * 0.06, x.wait * 0.55) -- they come out of the ground
			local crouch = K(t, x.wait * 0.7, x.wait * 0.3) * (1 - K(t, x.wait, 0.06))
			local base = cf * CF(lane, -5 * (1 - Back(wake)) - crouch * 0.35, -z + crouch * 1.2) * A(crouch * -0.12, 0, 0)
			if go > 0 then
				base = gait(base, z + i * 2)
			end
			pets[i]:Set(base * CF(0, after * (if x.style == "moon" then 3 else -1.5), 0), t + i, 0)
			pets[i]:Show(1 - after)
		end
		if moon then
			moon:Set(cf * CF(0, 11 + sin(t * 2) * 0.3, 3), 1.7 * Back(K(t, 0, 0.35)))
			moon:Show(1 - K(t, x.wait + run * 0.6, 0.35))
		end
	end
	return a
end

function RUN.Wave(x)
	local a, cf, run = sweep(x, 0.6)
	local mark = lanes(a, x, cf, run)
	local half = x.ult.laneHalfWidth
	local dist = x.ult.distance
	if x.style == "crows" then
		local flock, r = {}, rnd(7)
		for i = 1, 18 do
			flock[i] = { body = a:Prop(Props.crow(x.c)), l = a:Prop(Props.wing(x.c)), r = a:Prop(Props.wing(x.c)), x = ((i - 0.5) / 18 * 2 - 1) * (half - 1), y = 1.6 + (i * 5 % 4) * 1.9, z = r:NextNumber(-1.2, 1.2), s = r:NextNumber(0, 6) }
		end
		a:At(x.wait + run, function()
			Debris.Petals((cf * CF(0, 5, -dist)).Position, UP, x.c.m, 14, 24, 80)
		end)
		a.step = function(t)
			mark(t)
			local z = K(t, x.wait, run) * dist
			local after = K(t, x.wait + run, 0.55)
			for i, b in flock do
				local up = K(t, (i % 5) * 0.05, x.wait * 0.7)
				-- from the ground behind its owner into one black wall, and at the end up and away
				local place = cf * CF(b.x * (0.4 + 0.6 * Out(up)), b.y * Out(up) + sin(t * 7 + b.s) * 0.25 + after * after * 16, b.z + 5 * (1 - Out(up)) - z - after * 6) * A(after * 0.7, 0, sin(t * 5 + b.s) * 0.12)
				local k = 1.45 * math.min(1, up * 3)
				local flap = sin(t * 19 + b.s) * 0.75
				b.body:Set(place, k)
				b.r:Set(place * CF(0.4 * k, 0.2, 0) * A(0, 0, flap), k)
				b.l:Set(place * CF(-0.4 * k, 0.2, 0) * A(0, pi, 0) * A(0, 0, flap), k)
				b.body:Show(1 - after)
				b.r:Show(1 - after)
				b.l:Show(1 - after)
			end
		end
	elseif x.style == "water" then
		local columns = {}
		for i = 1, 10 do
			columns[i] = a:Prop(Props.wave(x.c))
		end
		local otter = body(a, x, 4.6)
		local drops = trail(a, x, { { cf = cf * CF(-9, 0.1, -12), z = 14 }, { cf = cf * CF(8, 0.1, -20), z = 22 }, { cf = cf * CF(-3, 0.1, -28), z = 30 } }, function()
			return { { V(5, 0.12, 2.6), CF(), x.c.g, S, 0.6 }, { V(3, 0.14, 4), CF(1, 0, 0), x.c.l, S, 0.6 } }
		end, 0.4, 0.4)
		a:At(x.wait + run, function()
			for i = -1, 1 do
				Debris.Petals((cf * CF(i * 9, 3, -dist)).Position, x.dir + UP, x.c.l, 9, 30, 55)
			end
		end)
		a.step = function(t)
			mark(t)
			drops(t)
			local z = K(t, x.wait, run) * dist
			local after = K(t, x.wait + run, 0.45)
			for i, th in columns do
				local rise = Out(K(t, 0.1 + abs(i - 5.5) * 0.04, x.wait * 0.7))
				local wobble = sin(t * 8 + i * 0.9)
				th:Set(cf * CF((i - 5.5) * 3, -9 * (1 - rise) + wobble * 0.45 - after * 7.5, -z + sin(t * 5 + i * 1.7) * 0.35 - after * 5) * A(-after * 0.7, 0, 0))
				th:Show(1 - In(after))
			end
			local rise = Out(K(t, 0.15, x.wait * 0.75))
			-- the otter rides the crest
			otter:Set(cf * CF(sin(t * 3) * 1.6, 7.6 * rise + sin(t * 8) * 0.4 - after * 6, -z - 0.4) * A(-0.12, 0, cos(t * 3) * 0.12), t, 1)
			otter:Show(math.min(1, rise * 3) * (1 - after))
		end
	else
		-- shadow horses that run in one dark wall
		local wall, horses = {}, {}
		for i = 1, 10 do
			wall[i] = a:Prop({
				{ V(3.05, 5, 1.6), CF(0, 2.4, 0.8), x.c.d, S, 0.82 },
				{ V(3.05, 2.2, 1.3), CF(0, 5.8, 1), x.c.m, S, 0.72 },
				{ V(2, 1.2, 1.1), CF((i % 2 - 0.5) * 0.8, 7.4, 1.2) * A(0, 0, 0.4), x.c.g, N, 0.55 },
				{ V(3.05, 0.5, 2.6), CF(0, 0.2, -0.8), x.c.g, N, 0.5 },
			})
		end
		for i = 1, 3 do
			horses[i] = body(a, x, 8.4, { x.c.d, 0.75, S })
		end
		local hoofs = {}
		for s = 1, Stage.Few(9) do
			hoofs[s] = { cf = cf * CF((s * 7 % 5 - 2) * 5, 0.15, -s * 3.8), z = s * 3.8, k = 1.4 }
		end
		local steps = trail(a, x, hoofs, function()
			return { { V(1.6, 0.1, 0.4), CF(0, 0, -0.6), x.c.g, N }, { V(0.4, 0.1, 1.3), CF(-0.6, 0, 0), x.c.g, N }, { V(0.4, 0.1, 1.3), CF(0.6, 0, 0), x.c.g, N } }
		end, 0.35, 0.4)
		a.step = function(t)
			mark(t)
			steps(t)
			local z = K(t, x.wait, run) * dist
			local after = K(t, x.wait + run, 0.5)
			for i, th in wall do
				local rise = Out(K(t, 0.05 + abs(i - 5.5) * 0.05, x.wait * 0.6))
				th:Set(cf * CF((i - 5.5) * 3, -8.6 * (1 - rise) + sin(t * 6 + i) * 0.4, -z) * A(-after * 0.5, 0, 0), 1)
				th:Show(1 - after)
			end
			for i, h in horses do
				local rise = Out(K(t, 0.12 * i, x.wait * 0.6))
				local rear = sin(K(t, x.wait * 0.45, x.wait * 0.55) * pi) * 0.4 -- they rear up once, then go
				h:Set(gait(cf * CF((i - 2) * 9.5, -7 * (1 - rise), -z - 1.6), z + i * 3, 1.3) * A(rear, 0, 0), t + i, 0)
				h:Show(rise * (1 - after))
			end
		end
	end
	return a
end

function RUN.Charge(x)
	local a, cf, run = sweep(x, 0.7)
	local mark = lanes(a, x, cf, run)
	local dist = x.ult.distance
	local finish = if x.style == "copper" then { x.c.m, 0.62, MT } else nil
	local big = body(a, x, if x.tier >= 5 then 9 else 7.6, finish)
	local extra
	if x.style == "copper" then
		local lumps = {}
		for i = 1, 9 do
			lumps[i] = { th = a:Prop(Props.ore(x.c)), x = ((i * 7 % 5) - 2) * 1.35, z = 3 + i * 0.85, y = 1 + (i % 3) * 0.7, k = 0.8 + (i % 3) * 0.3 }
		end
		extra = function(t, z, after)
			for i, o in lumps do
				local up = Out(K(t, i * 0.04, x.wait * 0.6))
				local hop = abs(sin(z * 0.25 + i)) * 1.6
				o.th:Set(cf * CF(o.x * (1 + after * 0.6), o.y * up + hop - 2 * (1 - up), -z + o.z * (1 - after * 0.7)) * A(-z * 0.5 + i, i, 0), o.k * up * (1 - In(after)))
			end
		end
	elseif x.style == "briar" then
		local spots = {}
		for s = 1, 14 do
			local side = s % 2 * 2 - 1
			spots[s] = { cf = cf * CF(side * (2.2 + s % 3 * 0.5), 0, -s * 3.3) * A(0, side * -1.2 + s, 0), z = s * 3.3 + 2, k = 1 + s % 3 * 0.2 }
		end
		local thorns = trail(a, x, spots, function(i)
			local list = Props.thorn(x.c)
			if i % 3 == 0 then
				for _, p in Props.rose(x.c) do
					table.insert(list, { p[1], CF(0, 3.2, 1.6) * p[2], p[3], p[4] })
				end
			end
			return list
		end, 0.45, 0.35)
		extra = function(t)
			thorns(t)
		end
	else
		local spots = {}
		for s = 1, 11 do
			spots[s] = { cf = cf * CF((s % 2 * 2 - 1) * 1.7, 0.2, -s * 4.2) * A(-pi / 2, 0, 0) * A(0, 0, (s % 2 * 2 - 1) * 0.7), z = s * 4.2, k = 0.55 }
		end
		local sparks = trail(a, x, spots, function()
			return Props.bolt(x.c)
		end, 0.22, 0.3)
		-- its moment: the sky answers, one bolt from a storm cloud into the horns
		local storm = { m = x.c.d, l = x.c.m, g = x.c.g }
		local cloud = { a:Prop(Props.puff(storm)), a:Prop(Props.puff(storm)), a:Prop(Props.puff(storm)) }
		local bolts = { a:Prop(Props.bolt(x.c)), a:Prop(Props.bolt(x.c)) }
		local arc = a:Prop({ { V(2.6, 0.3, 0.3), CF(0, 0.2, 0) * A(0, 0, 0.4), x.c.g, N }, { V(2.6, 0.3, 0.3), CF(1.2, -0.2, 0) * A(0, 0, -0.5), x.c.l, N } })
		a:At(x.wait - 0.12, function()
			Shapes.Star((cf * CF(0, 8, 0)).Position, x.c.g, 9, 0.2)
		end)
		extra = function(t, z, after)
			sparks(t)
			for i, p in cloud do
				p:Set(cf * CF((i - 2) * 6, 26 + i % 2 * 1.5, 2) * A(0, i, 0), 2.6 * Out(K(t, 0, 0.4)))
				p:Show(1 - K(t, x.wait + 0.25, 0.4))
			end
			local hit = K(t, x.wait - 0.12, 0.05)
			for i, b in bolts do
				if hit > 0 and t < x.wait + 0.16 then
					b:Set(cf * CF(0, 8 + (i - 1) * 9, 0) * A(0, i * 1.2, 0), 0.95)
					b:Show(1 - K(t, x.wait, 0.16))
				else
					b:Hide()
				end
			end
			if after <= 0 then
				arc:Set(cf * CF(sin(t * 40) * 0.4 - 0.6, 8.6, -z - 1.5) * A(0, 0, sin(t * 33) * 0.3))
			else
				arc:Hide()
			end
		end
	end
	a:At(x.wait + run, function()
		local at = (cf * CF(0, 0, -dist)).Position
		groundFx(at, x, 10)
		landed(at, x, 6)
		Debris.Rocks(at + UP, x.dir + UP, x.c.m, if x.style == "copper" then MT else ROCK, 9, 32, 50, x.at.Y)
	end)
	a.step = function(t)
		mark(t)
		local z = K(t, x.wait, run) * dist
		local after = K(t, x.wait + run, 0.5)
		local up = Out(K(t, 0, x.wait * 0.4))
		local crouch = K(t, x.wait * 0.4, x.wait * 0.5) * (1 - K(t, x.wait, 0.08))
		-- paws the ground, leans back, goes
		local scrape = sin(t * 16) * 0.25 * crouch
		local base = cf * CF(0, -8 * (1 - up), -z + crouch * 1.6 + scrape) * A(-crouch * 0.14, 0, 0)
		if z > 0 then
			base = gait(base, z * 0.8, 0.9) * A(-0.14 * (1 - after), 0, 0)
		end
		big:Set(base, t, 0)
		big:Show(up * (1 - after))
		extra(t, z, after)
	end
	return a
end

function RUN.Line(x)
	local a, cf, run = sweep(x, 0.95)
	local mark = lanes(a, x, cf, run)
	local dist = x.ult.distance
	local spots, make, hold = {}, nil, 0.3
	local spear
	if x.style == "spear" then
		spear = a:Prop(Props.spear(x.c))
		for s = 1, 13 do
			spots[s] = { cf = cf * CF((s % 2 * 2 - 1) * 1.1, 0, -s * 4) * A(0, 0, (s % 2 * 2 - 1) * -0.35), z = s * 4 + 1, k = 0.8 + s % 3 * 0.15 }
		end
		make = function(i)
			return { { V(0.7, 3.4, 0.7), CF(0, 1.4, 0) * A(0, 0.78, 0), if i % 2 == 0 then x.c.m else x.c.l, if i % 2 == 0 then S else N, 0.9 }, { V(0.4, 1.2, 0.4), CF(0, 3.5, 0) * A(0, 0.78, 0), x.c.g, N } }
		end
	elseif x.style == "spires" then
		for s = 1, 13 do
			spots[s] = { cf = cf * CF((s % 3 - 1) * 0.9, -0.2, -s * 4) * A(sin(s * 3) * 0.16, s, cos(s * 5) * 0.16), z = s * 4, k = 0.72 + s / 13 * 0.55 }
		end
		make = function()
			return Props.spire(x.c)
		end
		hold = 0.45
	else
		for s = 1, 13 do
			spots[s] = { cf = cf * CF((s % 3 - 1) * 0.7, -0.3, -s * 4) * A(0, s * 0.7, 0), z = s * 4, k = 1.35 + abs(sin(s * 2.1)) * 0.6 }
		end
		make = function()
			return { { V(3, 4.6, 2.8), CF(0, 2, 0) * A(0.05, 0, 0.08), x.c.m, ICE, 0.88 }, { V(2, 2.2, 1.9), CF(0.3, 5, 0) * A(0, 0.5, -0.1), x.c.l, ICE, 0.92 }, { V(3.3, 0.8, 3), CF(0, 0.3, 0), x.c.l }, { V(0.4, 3.6, 0.35), CF(-0.9, 2.6, -1.35) * A(0, 0, 0.3), WHITE, N, 0.75 } }
		end
		hold = 0.6
	end
	local steps = trail(a, x, spots, make, hold, 0.3)
	local sky
	if x.tier >= 6 then
		-- Mythic: a green and blue light hangs in the sky for a moment
		local ribbons = {}
		for i = 1, 9 do
			ribbons[i] = a:Box(V(6.4, 13, 0.4), x.c.g:Lerp(Color3.fromRGB(120, 255, 190), (i % 3) / 2.5), N, 0.3)
		end
		sky = function(t)
			local k = Out(K(t, 0.1, x.wait * 0.7)) * (1 - K(t, x.wait + run + 0.35, 0.5))
			for i, r in ribbons do
				r:Set(cf * CF((i - 5) * 6, 26 + sin(i * 0.9 + t * 1.5) * 2.4, -26 + sin(i * 0.8 + t) * 5) * A(0, sin(i * 0.8 + t) * 0.6, 0))
				r:Show(k * (0.6 + 0.4 * sin(i * 1.7 + t * 2)))
			end
		end
	end
	a:At(x.wait, function()
		groundFx(cf.Position, x, 8)
	end)
	a.step = function(t)
		mark(t)
		steps(t)
		if spear then
			local z = K(t, x.wait, run) * dist
			local up = Back(K(t, 0.1, 0.35))
			local aim = K(t, x.wait * 0.55, x.wait * 0.35)
			local after = K(t, x.wait + run, 0.2)
			-- hangs in the air with its point up, then turns to the enemy and flies
			spear:Set(cf * CF(0, 2.4 + 4.6 * (1 - aim), -z + aim * (1 - K(t, x.wait, 0.03)) * 2.5) * A((1 - aim) * 1.3, 0, t * 5), 1.15 * up)
			spear:Show(1 - after)
		end
		if sky then
			sky(t)
		end
	end
	return a
end

function RUN.Passes(x)
	local a, cf, run = sweep(x, 0.4)
	local mark = lanes(a, x, cf, run)
	local dist = x.ult.distance
	local finish = if x.style == "spirit" then { x.c.m, 0.7, S, 0.8 } else nil
	local runner = body(a, x, if x.tier >= 5 then 7.4 else 5.6, finish)
	local ghosts = {}
	for i = 1, if x.tier >= 5 then 2 elseif x.tier >= 3 then 1 else 0 do
		ghosts[i] = a:Pet(x.species, 7.4, { x.c.g, 0.85, N, 0.34 - i * 0.1 })
	end
	local spots = {}
	local n = Stage.Few(if x.style == "lunar" then 5 else 8)
	for s = 1, n do
		local side = s % 2 * 2 - 1
		spots[s] = { z = s / n * dist, k = if x.style == "lunar" then 0.9 else 0.7, cf = cf * (if x.style == "lunar" then CF(side * 1.6, 3, -s / n * dist) * A(0, side * 0.9, side * 0.5) else CF(side * (1.4 + s % 3 * 0.7), if x.style == "spirit" then 1.5 + s % 3 else 0, -s / n * dist) * A(0, s, 0)) }
	end
	local steps = trail(a, x, spots, function()
		if x.style == "lunar" then
			return Props.claw(x.c)
		elseif x.style == "cinder" then
			return Props.flame({ m = x.c.g, g = x.c.m, l = x.c.l })
		end
		return { { V(0.9, 0.9, 0.9), CF() * A(0.6, 0.6, 0), x.c.l, N, 0.9 }, { V(1.5, 1.5, 1.5), CF() * A(0.6, 0.6, 0), x.c.g, N, 0.35 }, { V(0.5, 1, 0.5), CF(0, 1.1, 0), x.c.g, N, 0.6 } }
	end, 0.12, 0.28)
	local moon = x.tier >= 5 and not x.later and a:Prop(Props.moon(x.c))
	a.step = function(t)
		mark(t)
		steps(t)
		local z = K(t, x.wait, run) * dist
		local after = K(t, x.wait + run, 0.12)
		local start = if x.later then 1 else Out(K(t, 0, x.wait * 0.4))
		local crouch = K(t, x.wait * 0.45, x.wait * 0.4) * (1 - K(t, x.wait, 0.05))
		local base = cf * CF(0, -crouch * 0.4, -z + crouch * 1.4) * A(-crouch * 0.15, 0, 0)
		runner:Set(if z > 0 then gait(base, z * 1.3, 1.4) * A(-0.08, 0, 0) else base, t, 0)
		runner:Show(start * (1 - after))
		for i, g in ghosts do
			local back = math.max(0, z - i * 4.5)
			if z > 1 and back < dist then
				g:Set(gait(cf * CF(0, 0, -back), back * 1.3, 1.4), t, 0)
				g:Show(1 - K(t, x.wait + run, 0.25))
			else
				g:Hide()
			end
		end
		if moon then
			moon:Set(cf * CF(0, 15, 5), 2.6 * Back(K(t, 0, 0.4)))
			moon:Show(1 - K(t, x.wait + run, 0.35))
		end
	end
	return a
end

local function onBall(i: number, n: number): CFrame -- places spread evenly over a ball
	local y = 1 - (i - 0.5) / n * 2
	local r = math.sqrt(1 - y * y)
	local a = i * 2.39996
	return CFrame.lookAlong(Vector3.zero, V(cos(a) * r, y, sin(a) * r), if abs(y) > 0.95 then Vector3.xAxis else UP)
end
function RUN.Rebound(x)
	local a, cf, run = sweep(x, 0.45)
	local mark = lanes(a, x, cf, run)
	local dist = x.ult.distance
	local R = 3.5
	local skin, core = {}, nil
	if x.style == "molten" then
		core = a:Box(V(1, 1, 1) * R * 1.86, x.c.g, N, 1, BALL)
		for i = 1, 18 do
			table.insert(skin, { V(2.5, 2.3, 1.1), onBall(i, 18) * CF(0, 0, -R + 0.45) * A(0, 0, i), if i % 3 == 0 then x.c.m else x.c.d, ROCK })
		end
	elseif x.style == "breaker" then
		core = a:Box(V(1, 1, 1) * R * 1.9, x.c.m, S, 0.75, BALL)
		for i = 1, 16 do
			table.insert(skin, { V(2.4, 1.3, 0.8), onBall(i, 16) * CF(0, 0, -R + 0.25) * A(0, 0, i * 0.4), if i % 2 == 0 then x.c.l else x.c.g, S, 0.9 })
		end
	else
		for i = 1, 16 do
			table.insert(skin, { V(2.7, 2.4, 2), onBall(i, 16) * CF(0, 0, -R + 1) * A(0, 0, i), if i % 3 == 0 then x.c.m else x.c.l })
		end
		table.insert(skin, { V(0.4, 2.6, 0.4), CF(0, 0, -R) * A(0, 0, 0.6), x.c.g, N })
		table.insert(skin, { V(0.4, 2.6, 0.4), CF(0, 0, R) * A(0, 0, -0.6), x.c.g, N })
	end
	local ball = a:Prop(skin)
	local rider = body(a, x, if x.style == "molten" then 5 else 4.4)
	local spots = {}
	for s = 1, Stage.Few(7) do
		spots[s] = { cf = cf * CF((s % 2 * 2 - 1) * 1.2, 0.1, -s * 4.8) * A(0, s, 0), z = s * 4.8, k = if x.style == "molten" then 0.6 else 0.7 }
	end
	local steps = trail(a, x, spots, function()
		if x.style == "molten" then
			return { { V(3, 0.14, 2.2), CF(), x.c.g, N }, { V(1.6, 0.16, 3), CF(0.5, 0, 0) * A(0, 0.5, 0), x.c.l, N, 0.8 } }
		elseif x.style == "breaker" then
			return { { V(3.4, 0.14, 2.4), CF(), x.c.g, S, 0.7 }, { V(2, 0.16, 3), CF(0.5, 0, 0) * A(0, 0.5, 0), x.c.l, S, 0.7 } }
		end
		return Props.puff({ m = x.c.m, l = x.c.l, g = x.c.g })
	end, 0.25, 0.35)
	a:At(x.wait + run, function()
		local at = (cf * CF(0, 1, -dist)).Position
		landed(at - UP, x, 5)
		if x.style == "molten" then
			Debris.Rocks(at, UP, x.c.d, ROCK, 5, 26, 60, x.at.Y)
		else
			Debris.Petals(at, UP, x.c.l, 7, 24, 70)
		end
	end)
	a.step = function(t)
		mark(t)
		steps(t)
		local z = K(t, x.wait, run) * dist
		local after = K(t, x.wait + run, 0.14)
		local grow = if x.later then 1 else Back(K(t, x.wait * 0.25, x.wait * 0.45))
		local spin = if z > 0 then -z / R else -math.max(0, t - x.wait * 0.5) * 9 -- spins on the spot before it goes
		local hop = abs(sin(z / dist * pi)) * 1.2
		local middle = cf * CF(0, R + hop, -z)
		if grow > 0.02 then
			ball:Set(middle * A(spin, 0, 0), grow)
			ball:Show(1 - after)
			if core then
				core:Set(middle, grow)
				core:Show(1 - after)
			end
		end
		if x.style == "molten" then
			-- the armadillo curls up, and is gone inside its own rolling shell
			rider:Set(cf * CF(0, 0, 0) * A(-K(t, x.wait * 0.2, x.wait * 0.3) * 0.7, 0, 0), t, 0)
			rider:Show(if x.later then 0 else 1 - K(t, x.wait * 0.4, x.wait * 0.2))
		else
			-- the seal balances on its breaker; the yak looks out of its cloud
			local y = if x.style == "breaker" then R * 2 - 0.3 else R * 0.9
			rider:Set(cf * CF(0, y * math.max(grow, 0) + hop, -z - (if x.style == "breaker" then 0 else 1.4)) * A(sin(t * 9) * 0.07, 0, sin(t * 6) * 0.09), t, 1)
			rider:Show(1 - after)
		end
	end
	return a
end

function RUN.Copies(x)
	local a, cf, run = sweep(x, 0.35)
	local dist = x.ult.distance
	local half = x.ult.laneHalfWidth
	local finish = if x.style == "shadows" then { x.c.d, 0.72, S, 0.92 } elseif x.style == "snow" then { x.c.l, 0.35, S } else { x.c.l, 0.25, ICE, 0.95 }
	local flies = x.style == "mirrors"
	local one = body(a, x, 5, finish)
	-- all of them stand on the same small mark; only the real one leaves prints
	local pool = a:Box(V(0.06, half * 2.4, half * 2.4), if x.style == "snow" then x.c.g else x.c.d, S, 0.55, ROUND)
	local mirror = flies and a:Prop(Props.mirror(x.c))
	local prints = {}
	if not x.fake then
		for s = 1, 7 do
			prints[s] = a:Prop({ { V(1.5, 0.08, 1.6), CF(0, -0.02, 0), BLACK, S, 0.65 }, table.unpack(Props.print({ g = x.c.g })) })
		end
	end
	a:At(x.wait + run * 0.62, function()
		local at = (cf * CF(0, 2.5, -dist * 0.6)).Position
		if x.fake then
			Debris.Petals(at, UP, x.c.m, 4, 16, 80)
		else
			Shapes.Star(at, x.c.g, 8, 0.2)
			landed(at - V(0, 2.4, 0), x, 5)
		end
	end)
	a.step = function(t)
		local go = K(t, x.wait, run)
		local z = go * dist
		local up = K(t, 0, x.wait * 0.4)
		local crouch = K(t, x.wait * 0.6, x.wait * 0.3) * (1 - K(t, x.wait, 0.05))
		-- a copy falls apart where they all meet
		local gone = if x.fake then K(t, x.wait + run * 0.62, 0.12) else K(t, x.wait + run, 0.2)
		local base = cf * CF(0, (if flies then 1.6 else 0) - 5 * (1 - Out(up)) * (if flies then 0 else 1), -z + crouch * 1.2)
		one:Set(if flies then base * A(-0.2 * go, 0, sin(t * 8) * 0.12) elseif z > 0 then gait(base, z) else base * A(-crouch * 0.12, 0, 0), t, if flies then 1 else 0)
		one:Show(up * (1 - gone))
		pool:Set(CF(x.at + V(0, 0.09, 0)) * A(0, 0, pi / 2), Out(up))
		pool:Show(1 - go)
		if mirror then
			mirror:Set(cf * CF(0, 0, 1.6), Back(K(t, 0, x.wait * 0.45)))
			mirror:Show(1 - K(t, x.wait + 0.12, 0.3))
		end
		for s, p in prints do
			local side = s % 2 * 2 - 1
			p:Set(cf * CF(side * 0.75, 0.2, -s * 2.4), 1.1 * Pop(t, x.wait * (0.1 + s * 0.1), 0.1, 9, 1))
			p:Show(1 - K(t, x.wait + run * 0.7, 0.25))
		end
	end
	return a
end

function RUN.Beam(x)
	local a, cf, run = sweep(x, 0.45)
	local mark = lanes(a, x, cf, run)
	local half, dist = x.ult.laneHalfWidth, x.ult.distance
	local strips = {}
	if x.style == "prism" then
		for i, c in { "FF2C64", "FF8A1E", "FFCC1E", "1EC86C", "2C6CFF" } do
			strips[i] = { th = a:Box(V(0.95, 1, 1), Color3.fromHex(c), S), x = (i - 3) * 0.98, y = 1.6 + abs(i - 3) * -0.2, w = 0.96, h = 1.3 }
		end
	else
		strips[1] = { th = a:Box(V(1, 1, 1), x.c.l, N), x = 0, y = 1.8, w = 1.5, h = 1.5 }
		strips[2] = { th = a:Box(V(1, 1, 1), x.c.g, N, 0.5), x = 0, y = 1.8, w = 3, h = 2.6 }
		strips[3] = { th = a:Box(V(1, 1, 1), x.c.g, N, 0.45), x = 0, y = 0.2, w = half * 2, h = 0.12 }
	end
	local head = a:Prop(if x.style == "crescent" then Props.moon(x.c) elseif x.style == "prism" then Props.diamond({ m = x.c.g, g = x.c.l, d = x.c.d }) else Props.star(x.c))
	local spots = {}
	for s = 1, 8 do
		spots[s] = { cf = cf * CF((s % 2 * 2 - 1) * 1.9, 0.2, -s * 5) * (if x.style == "riddle" then CF() else A(0, s, 0)), z = s * 5, k = if x.style == "riddle" then 0.62 else 0.5 }
	end
	local steps = trail(a, x, spots, function(i)
		if x.style == "riddle" then
			return Props.glyph(x.c, i)
		elseif x.style == "prism" then
			return Props.crystal(x.c)
		end
		return Props.moon(x.c)
	end, 0.4, 0.3)
	local eyes
	if x.tier >= 6 then
		eyes = M.Giant(a, x, 24, 0.24) -- the great sphinx looks up behind its owner
	end
	a.step = function(t)
		mark(t)
		steps(t)
		local z = math.max(0.1, K(t, x.wait, run) * dist)
		local after = K(t, x.wait + run + 0.05, 0.3)
		local charge = Back(K(t, x.wait * 0.2, x.wait * 0.5))
		for i, s in strips do
			if t >= x.wait then
				local thin = 1 - after
				s.th:Size(V(math.max(0.05, s.w * thin), math.max(0.05, s.h * thin * (1 + sin(t * 24 + i) * 0.08)), z))
				s.th:Set(cf * CF(s.x * thin, s.y, -z / 2))
			end
		end
		if x.style == "crescent" then
			head:Set(cf * CF(0, 2.6, -z) * A(pi / 2, 0, pi / 2) * A(0, 0, sin(t * 5) * 0.4), charge * 1.05)
		else
			head:Set(cf * CF(0, 1.8 - (if x.style == "prism" then 1.6 else 0), -z) * A(0, if x.style == "prism" then t * 4 else 0, t * 3), charge * 1.1)
		end
		head:Show(1 - after)
		if eyes then
			eyes:Set(cf * CF(0, -8 + 8 * Out(K(t, 0.1, x.wait * 0.7)), 12), t * 0.4, 0)
			eyes:Show(K(t, 0.1, 0.4) * (1 - K(t, x.wait + run, 0.35)))
		end
	end
	return a
end

function RUN.Eruption(x)
	local a, cf, run = sweep(x, 0.95)
	local mark = lanes(a, x, cf, run)
	local dist = x.ult.distance
	local cracks, spots = {}, {}
	for l, lane in x.ult.lanes do
		for s = 1, 8 do
			local side = s % 2 * 2 - 1
			table.insert(cracks, { th = a:Prop({ { V(1.5, 0.1, 5.3), CF(), x.c.d }, { V(0.65, 0.13, 5.1), CF(), x.c.g, N } }), cf = cf * CF(lane + side * 0.35, 0.17, -(s - 0.5) * 5) * A(0, side * 0.24, 0), at = s / 8 * x.wait * 0.7 })
		end
		for s = 1, 6 do
			table.insert(spots, { cf = cf * CF(lane + (s % 2 * 2 - 1) * 0.3, 0, -(s - 0.4) * dist / 6) * A(0, s * 0.8 + l, 0), z = (s - 0.4) * dist / 6, k = if x.style == "shards" then 1.3 + s % 2 * 0.35 elseif x.style == "sting" then 1.05 else 0.95 + s % 2 * 0.25 })
		end
	end
	local steps = trail(a, x, spots, function()
		if x.style == "shards" then
			return Props.crystal(x.c)
		elseif x.style == "sting" then
			return Props.sting(x.c)
		end
		return Props.geyser(x.c)
	end, 0.3, 0.35)
	a:At(x.wait, function()
		groundFx(cf.Position, x, 9)
	end)
	a.step = function(t)
		mark(t)
		steps(t)
		local after = K(t, x.wait + run + 0.4, 0.5)
		for _, e in cracks do
			e.th:Set(e.cf, math.max(0.02, Out(K(t, e.at, 0.12))))
			e.th:Show(1 - after)
		end
	end
	return a
end

----------------------------------------------------------------------------------------------
-- The other messages
----------------------------------------------------------------------------------------------
local KINDS = {}
M.Kinds = KINDS
M.Run = RUN
KINDS.run = function(x)
	local kind = RUN[x.ult.kind]
	return kind and kind(x)
end

-- Crash: something big lands in a marked circle
KINDS.fall = function(x)
	local a = Stage.Act(x.wait + 0.95)
	local R = x.ult.radius
	local mark = a:Circle(R, x.edge, x.c.m)
	local cf = CFrame.lookAlong(x.at, x.dir)
	local pet = body(a, x, if x.style == "jaws" then 8.5 else 6)
	local extra
	if x.style == "log" then
		local log = a:Prop(Props.log(x.c))
		extra = function(t, h, after)
			local tilt = K(t, x.wait, 0.12)
			log:Set(cf * CF(0, 1.6 + h, 0) * A(0, 0.35, 0) * A(0, 0, (1 - tilt) * 0.35), 1.5 * Back(K(t, 0, 0.3)) * (1 - In(after)))
			pet:Set(cf * CF(0, 3.9 + h, 0) * A(0, 0, sin(t * 9) * 0.08), t, 1)
			pet:Show(K(t, 0, 0.2) * (1 - after))
		end
	elseif x.style == "jaws" then
		local jaws = { a:Prop(Props.jaw(x.c)), a:Prop(Props.jaw(x.c)) }
		local sand = {}
		for i = 1, 10 do
			sand[i] = a:Prop(Props.slab({ m = x.c.m, l = x.c.l }))
		end
		extra = function(t, _, after)
			-- the teeth come up at the edge and lie open; then they shut
			local up = Back(K(t, x.wait * 0.35, x.wait * 0.4))
			local shut = K(t, x.wait - 0.07, 0.09)
			for i, j in jaws do
				j:Set(cf * A(0, (i - 1) * pi, 0) * CF(0, -3.6 * (1 - up) - after * 6, -3 * (1 - shut)) * A(0.05 + 0.95 * shut, 0, 0), 1)
				j:Show(1 - after)
			end
			for i, s in sand do
				local w = i / 10 * 2 * pi
				s:Set(cf * CF(cos(w) * 5, 0.1 + sin(t * 30 + i * 2) * 0.16 * K(t, x.wait * 0.2, x.wait * 0.5), sin(w) * 5) * A(sin(i) * 0.2, w, 0), 0.8 * K(t, 0, 0.3) * (1 - after))
			end
			pet:Set(cf * CF(0, -8 + 8 * Out(K(t, x.wait - 0.06, 0.16)) - after * 6, 0) * A(0.5 - after * 0.6, 0, 0), t, 0)
			pet:Show(1 - after)
		end
	else
		local rock = a:Prop({ { V(1, 1, 1) * 5, CF(), x.c.m, ROCK, 1, BALL }, { V(4.4, 1.2, 1.2), CF(0.6, 1.4, -1.2) * A(0.3, 0.4, 0.2), x.c.d, ROCK }, { V(1.6, 1.6, 0.8), CF(-0.8, 0.4, -2.2), x.c.d, ROCK } })
		local tail = {}
		for i = 1, 7 do
			tail[i] = a:Box(V(1, 1, 1) * (3.6 - i * 0.4), if i % 2 == 0 then x.c.g else x.c.l, N, 0.75 - i * 0.07)
		end
		local slant = cf * A(0.5, 0, 0)
		extra = function(t, h, after)
			local at = slant * CF(0, 2.2 + h * 1.1, 0)
			rock:Set(at * A(t * 3, t, 0), 1 - In(after))
			for i, b in tail do
				b:Set(at * CF(sin(i * 2 + t * 20) * 0.5, i * 2.3, 0) * A(i, i, t * 6))
				b:Show((1 - K(t, x.wait, 0.18)) * K(t, 0.05, 0.2))
			end
			-- the rabbit kicks the moon stone down with both feet
			pet:Set(at * CF(0, 2.6 + after * 5, 0) * A(-0.35, 0, 0), t, 1)
			pet:Show(1 - after)
		end
	end
	a:At(x.wait, function()
		local g = groundFx(x.at, x, 13)
		landed(x.at, x, R)
		Shapes.Crack(x.at, UP, R * 1.7, 0.9, if x.style == "comet" then x.c.g else nil)
		Debris.Crater(x.at, 4, g.color, g.material, 9, 0.9)
		Debris.Rocks(x.at + UP, UP, if x.style == "log" then x.c.l else x.c.m, if x.style == "log" then Enum.Material.Wood else ROCK, 9, 36, 60, x.at.Y)
	end)
	a.step = function(t)
		mark:Set(x.at, K(t, 0, x.wait), K(t, 0, 0.12) * (1 - K(t, x.wait, 0.15)))
		local fall = K(t, 0, x.wait)
		extra(t, 34 * (1 - In(fall)), K(t, x.wait + 0.4, 0.5))
	end
	return a
end

-- Dive: first a shadow that follows, then the strike where it stopped
local hunts = {}
local function shape(x)
	local c = x.c.d:Lerp(BLACK, 0.5)
	if x.style == "leopard" then
		return { { V(2.6, 0.06, 6), CF(), c, S, 0.6 }, { V(2.2, 0.07, 2), CF(0, 0, -3.8), c, S, 0.6 }, { V(5.4, 0.05, 1.2), CF(0, 0, -2), c, S, 0.55 }, { V(5.2, 0.05, 1.2), CF(0, 0, 2.2), c, S, 0.55 }, { V(0.7, 0.05, 4), CF(0.6, 0, 4.6) * A(0, 0.3, 0), c, S, 0.55 } }
	end
	return { { V(2.4, 0.06, 6), CF(), c, S, 0.6 }, { V(6, 0.05, 2.6), CF(-3.6, 0, -0.4) * A(0, 0.35, 0), c, S, 0.55 }, { V(6, 0.05, 2.6), CF(3.6, 0, -0.4) * A(0, -0.35, 0), c, S, 0.55 }, { V(3.4, 0.07, 1.6), CF(0, 0, 3.4), c, S, 0.55 } }
end
KINDS.hunt = function(x)
	local old = hunts[x.who]
	if old then
		old:Stop()
	end
	local gap = x.ult.gap or 0.45
	local a = Stage.Act(x.wait - gap + 0.25)
	hunts[x.who] = a
	a.onEnd = function()
		if hunts[x.who] == a then
			hunts[x.who] = nil
		end
	end
	local shadow = a:Prop(shape(x))
	local leaving = body(a, x, 6)
	local ring = a:Circle(x.ult.radius, x.edge, x.c.d)
	local from = if x.root then x.root.Position - V(0, 2.8, 0) else x.at
	local target = World.RootOf(World.ModelOf(x.target))
	local spot = x.at
	a.step = function(t)
		if target and target.Parent then
			spot = V(target.Position.X, target.Position.Y - 2.8, target.Position.Z)
		end
		local near = K(t, 0.2, x.wait - gap)
		-- the pet leaps out of the picture, then only its shadow is there
		leaving:Set(CFrame.lookAlong(from, x.dir) * CF(0, 50 * In(K(t, 0.05, 0.4)), -3) * A(0.9 * K(t, 0, 0.2), 0, 0), t, 1)
		leaving:Show(1 - K(t, 0.3, 0.15))
		shadow:Set(CF(spot + V(0, 0.2, 0)) * A(0, t * 1.6, 0), 0.6 + 0.45 * near)
		shadow:Show(K(t, 0.2, 0.2))
		ring:Set(spot, 0.02, 0.75 * K(t, 0.2, 0.2))
	end
	return a
end
KINDS.lock = function(x)
	local old = hunts[x.who]
	if old then
		old:Stop()
	end
	local a = Stage.Act(x.wait + 0.95)
	local R = x.ult.radius
	local mark = a:Circle(R, x.edge, x.c.m)
	local shadow = a:Prop(shape(x))
	local pet = body(a, x, 7.5)
	local cf = CFrame.lookAlong(x.at, x.dir)
	local bits = {}
	for i = 1, 10 do
		if x.style == "owl" then
			bits[i] = a:Prop(Props.feather(x.c))
		elseif x.style == "gull" then
			bits[i] = a:Prop({ { V(1.6, 4.4, 1.2), CF(0, 2, 0), x.c.m, S, 0.9 }, { V(1.7, 1.1, 1.3), CF(0, 4.6, -0.2) * A(-0.3, 0, 0), x.c.l }, { V(0.35, 3, 0.35), CF(0, 2.4, -0.8) * A(0, 0, 0.35), x.c.g, N, if i % 3 == 0 then 1 else 0 } })
		else
			bits[i] = a:Prop({ { V(2.4, 1.6, 1.8), CF(0, 0.6, 0) * A(0.2, 0, 0.1), x.c.l }, { V(1.5, 1.3, 1.4), CF(0.3, 1.8, 0) * A(0, 0.6, 0.2), x.c.m }, { V(0.5, 1.6, 0.5), CF(-0.6, 2, 0) * A(0, 0, 0.3), x.c.g, N, 0.8 } })
		end
	end
	a:At(x.wait, function()
		groundFx(x.at, x, 11)
		landed(x.at, x, R)
		Shapes.Star(x.at + V(0, 2, 0), x.c.g, 9, 0.2)
		Shapes.Crack(x.at, UP, R * 1.6, 0.8)
	end)
	a.step = function(t)
		mark:Set(x.at, K(t, 0, x.wait), 1 - K(t, x.wait, 0.15))
		shadow:Set(CF(x.at + V(0, 0.22, 0)) * cf.Rotation, 1.05)
		shadow:Show(1 - K(t, x.wait, 0.1))
		local fall = K(t, x.wait - 0.24, 0.24)
		local after = K(t, x.wait + 0.3, 0.5)
		pet:Set(cf * CF(0, 46 * (1 - fall) + after * (if x.style == "leopard" then 0 else 12), 0) * A(-1.15 * (1 - K(t, x.wait, 0.1)) + after * 0.6, 0, 0), t, 1)
		pet:Show(1 - after)
		for i, b in bits do
			local w = i / 10 * 2 * pi
			if t < x.wait then
				b:Hide()
			elseif x.style == "owl" then
				-- without a sound: the feathers sail out, and down
				local k = t - x.wait
				b:Set(CF(x.at) * A(0, w, 0) * CF(0, 1 + 5 * Out(K(t, x.wait, 0.4)) - k * 3, -2 - 6 * Out(K(t, x.wait, 0.5))) * A(0.6 + sin(k * 7 + i) * 0.5, k * 3, 0.5), 0.62)
				b:Show(1 - K(t, x.wait + 0.45, 0.45))
			else
				b:Set(CF(x.at) * A(0, w, 0) * CF(0, 0, -R * (0.45 + 0.5 * Out(K(t, x.wait, 0.25)))) * A(-0.35, 0, 0), Pop(t, x.wait, 0.13, 0.25, 0.4) * (1 + i % 3 * 0.15))
			end
		end
	end
	return a
end

-- Rain and Swarm: one spot; the server sends one message for each
local MAKE = {
	quills = Props.quill, antlers = Props.antler, feathers = Props.feather,
	fire = Props.flame, smoke = Props.puff, sand = Props.twist,
}
KINDS.drop = function(x)
	local a = Stage.Act(x.wait + 0.75)
	local R = x.ult.radius
	local mark = a:Circle(R, x.edge, x.c.m, 16)
	local swarm = x.ult.kind == "Swarm"
	local things, r = {}, rnd((x.beat or 1) * 13)
	local n = if x.style == "antlers" then 1 elseif swarm then 3 else Stage.Few(6)
	for i = 1, n do
		local w = (i + r:NextNumber(0, 0.5)) / n * 2 * pi
		local away = if n == 1 then 0 elseif i == 1 then 0.6 else R * r:NextNumber(0.4, 0.8)
		things[i] = { th = a:Prop(MAKE[x.style](x.c)), at = x.at + V(cos(w) * away, 0, sin(w) * away), turn = r:NextNumber(0, 6), lean = r:NextNumber(-0.2, 0.2), late = (i - 1) / n * 0.1 }
	end
	local claw = x.style == "smoke" and a:Prop(Props.claw(x.c))
	local from = if x.root then x.root.Position + V(0, 1, 0) else x.at + V(0, 8, 0)
	a:At(x.wait, function()
		landed(x.at, x, R)
		if x.style == "antlers" then
			groundFx(x.at, x, 8)
		elseif not swarm then
			Shapes.Dust(x.at, UP, x.c.l, 4, 16, 2.4, 80)
		end
	end)
	a.step = function(t)
		mark:Set(x.at, K(t, 0, x.wait), 1 - K(t, x.wait, 0.12))
		local after = K(t, x.wait + 0.35, 0.35)
		for i, e in things do
			if swarm then
				-- they hop over the ground from their owner to the spot
				local go = K(t, e.late * 0.5, x.wait - e.late * 0.5)
				local p = from:Lerp(e.at, go)
				local y = e.at.Y + (from.Y - e.at.Y) * (1 - go) + sin(go * pi) * (3 + i)
				local spin = if x.style == "sand" then t * 13 + e.turn else e.turn
				local k = (if x.style == "sand" then 1.15 elseif x.style == "smoke" then 1.1 else 1) * (0.55 + 0.45 * go)
				if go >= 1 and x.style ~= "sand" then
					k *= 1 + 0.35 * Out(K(t, x.wait, 0.12))
				end
				e.th:Set(CF(p.X, y, p.Z) * A(0, spin, 0) * A(0, 0, sin(t * 14 + i) * 0.12), k * (1 - In(after)))
				if x.style == "smoke" then
					e.th:Show(1 - after * 0.8)
				end
			else
				local fall = K(t, e.late, x.wait - e.late)
				local h = 30 * (1 - In(fall) * 0.4 - fall * 0.6)
				local shake = if fall >= 1 then sin((t - x.wait) * 45) * 0.12 * (1 - K(t, x.wait, 0.2)) else 0
				local spin = if x.style == "feathers" then (1 - fall) * 9 else 0
				e.th:Set(CF(e.at + V(0, h - 0.4 - after * 2.5, 0)) * A(0, e.turn + spin, 0) * A(e.lean + shake, 0, e.lean), if x.style == "antlers" then 1.35 else 1.05)
				e.th:Show(K(t, e.late, 0.08) * (1 - after))
			end
		end
		if claw then
			local k = K(t, x.wait - 0.03, 0.1)
			if k > 0 then
				claw:Set(CFrame.lookAlong(x.at + V(0, 3, 0), x.dir) * A(0, 0, if (x.beat or 1) % 2 == 0 then 0.8 else -0.8) * CF(0, (1 - k) * 3, 0), 1.25)
				claw:Show(1 - K(t, x.wait + 0.1, 0.22))
			else
				claw:Hide()
			end
		end
	end
	return a
end

KINDS.ring = function(x)
	local u = x.ult
	local run = u.distance / u.speed
	local a = Stage.Act(x.wait + run + 0.55)
	local R = u.distance
	local mark = a:Circle(4, x.edge, x.c.m, 12)
	local limit = a:Circle(R, x.edge, x.c.m, 32) -- how far it will go
	local n = 26
	local front = {}
	for i = 1, n do
		if x.style == "fire" then
			front[i] = a:Prop(Props.flame(x.c))
		else
			front[i] = a:Prop(if x.style == "tide" then { { V(1, 1.7, 1.5), CF(0, 0.7, 0.2), x.c.d, S, 0.92 }, { V(1, 0.7, 1.4), CF(0, 1.7, -0.3) * A(-0.35, 0, 0), x.c.l }, { V(1, 0.4, 0.9), CF(0, 0.25, -1), x.c.g } } else { { V(1, 0.35, 0.8), CF(0, 0.2, 0), x.c.g, N } })
		end
	end
	local pops = {}
	if x.style == "geode" then
		local r = rnd(5)
		for k, count in { 5, 7, 9, 11, 13 } do
			local far = k * R / 5.3
			for i = 1, count do
				local w = (i + r:NextNumber(-0.25, 0.25)) / count * 2 * pi + k
				table.insert(pops, { th = a:Prop({ { V(1.2, 2.6, 1.2), CF(0, 1, 0) * A(0, 0.78, 0.12), if i % 2 == 0 then x.c.m else x.c.d, ICE, 0.92 }, { V(0.65, 1, 0.65), CF(-0.15, 2.5, 0) * A(0, 0.78, 0.12), x.c.g, N } }), cf = CF(x.at) * A(0, w, 0) * CF(0, 0, -far) * A(-0.3, 0, 0), at = x.wait + far / u.speed, k = 0.7 + r:NextNumber(0, 0.4) })
			end
		end
	end
	local claws = {}
	if x.style == "tide" then
		for i = 1, 4 do
			claws[i] = a:Prop(Props.pincer(x.c))
		end
	end
	a:At(x.wait, function()
		groundFx(x.at, x, 10)
		Shapes.Star(x.at + UP, x.c.g, 7, 0.18)
	end)
	a.step = function(t)
		local show = K(t, 0, 0.15)
		mark:Set(x.at, K(t, 0, x.wait), show * (1 - K(t, x.wait, 0.15)))
		limit:Set(x.at, 0.01, show * 0.55 * (1 - K(t, x.wait + run * 0.8, 0.2)))
		local far = K(t, x.wait, run) * R
		local after = K(t, x.wait + run, 0.35)
		if far > 0.5 then
			local wide = 2 * pi * far / n * 1.04
			for i, s in front do
				local base = CF(x.at) * A(0, i / n * 2 * pi, 0) * CF(0, sin(t * 14 + i * 1.9) * 0.14 - after * 1.6, -far)
				if x.style == "fire" then
					s:Set(base * A(0, i, 0), (0.6 + 0.65 * far / R) * (1 + sin(t * 22 + i * 2) * 0.12) * (1 - after * 0.7))
				else
					for q, o in s.sizes do
						s.sizes[q] = V(wide, o.Y, o.Z)
					end
					s.scale = -1
					s:Set(base)
				end
				s:Show(1 - after)
			end
		end
		for _, e in pops do
			local k = Pop(t, e.at, 0.1, 0.3, 0.3) * e.k
			if k > 0.02 then
				e.th:Set(e.cf, k)
			else
				e.th:Hide()
			end
		end
		for i, c in claws do
			-- two great claws rise from the water and snap shut as the ring leaves
			local side = if i <= 2 then 1 else -1
			local half = i % 2 * 2 - 1
			local up = Back(K(t, x.wait * 0.2, x.wait * 0.4)) * (1 - K(t, x.wait + 0.45, 0.3))
			local open = 0.65 - 0.6 * K(t, x.wait - 0.08, 0.1)
			c:Set(CFrame.lookAlong(x.at, x.dir) * CF(side * 5, 1.4 * up, 0.5) * A(0.95, 0, 0) * A(0, 0, if half > 0 then 0 else pi) * A(0, -open, 0), math.max(0, up) * 1.15)
		end
	end
	return a
end

KINDS.quake = function(x)
	local u = x.ult
	local beats, gap = u.beats or 3, u.gap or 0.7
	local a = Stage.Act(x.wait + (beats - 1) * gap + 0.6)
	local R = u.radius
	local mark = a:Circle(R, x.edge, x.c.m, 32)
	local r = rnd(11)
	local slabs, pops, drums = {}, {}, {}
	for i = 1, Stage.Few(20) do
		local w, far = i * 2.39996, R * math.sqrt((i + 1) / 22) * 0.93
		slabs[i] = { th = a:Prop(Props.slab(if x.style == "ice" then { m = x.c.m, l = x.c.l } elseif x.style == "roots" then { m = x.c.d, l = x.c.g } else { m = x.c.m, l = x.c.l })), cf = CF(x.at) * A(0, w, 0) * CF(0, 0, -far) * A(0, i, 0), far = far, tx = r:NextNumber(-0.25, 0.25), tz = r:NextNumber(-0.25, 0.25) }
	end
	if x.style == "drums" then
		for i = 1, 3 do
			drums[i] = a:Prop(Props.drum(x.c))
		end
	else
		for b = 1, beats do
			for i = 1, Stage.Few(7) do
				local w, far = r:NextNumber(0, 2 * pi), R * math.sqrt(r:NextNumber(0.06, 0.9))
				table.insert(pops, { th = a:Prop(if x.style == "roots" then Props.root(x.c) else Props.ice(x.c)), cf = CF(x.at) * A(0, w, 0) * CF(0, 0, -far) * A(0, i * 2, 0), at = x.wait + (b - 1) * gap, k = r:NextNumber(0.85, 1.3) })
			end
		end
	end
	for b = 1, beats do
		a:At(x.wait + (b - 1) * gap, function()
			Shapes.Ring(x.at, UP, x.c.g, 4, R * 2, 0.35, 14)
			groundFx(x.at, x, 9)
		end)
	end
	a.step = function(t)
		-- the floor fills up before each beat: jump when it is full
		local k, last = 0, -1
		for b = 0, beats - 1 do
			local at = x.wait + b * gap
			if t >= at - 0.4 and t < at then
				k = K(t, at - 0.4, 0.4)
			end
			if t >= at then
				last = at
			end
		end
		mark:Set(x.at, k, K(t, 0, 0.2) * (1 - K(t, x.wait + (beats - 1) * gap, 0.25)))
		for _, s in slabs do
			local since = if last < 0 then 9 else t - last - s.far * 0.004
			local up = if since > 0 and since < 0.36 then sin(since / 0.36 * pi) else 0
			s.th:Set(s.cf * CF(0, -0.75 + up * 2.1, 0) * A(s.tx * up, 0, s.tz * up), K(t, 0.05, 0.3) * (1 - K(t, x.wait + (beats - 1) * gap + 0.3, 0.3)))
		end
		for _, e in pops do
			local s = Pop(t, e.at, 0.1, 0.2, 0.28) * e.k
			if s > 0.02 then
				e.th:Set(e.cf, s)
			else
				e.th:Hide()
			end
		end
		for i, d in drums do
			local since = if last < 0 then 9 else t - last
			local squash = if since < 0.2 then 1 + sin(since / 0.2 * pi) * 0.16 else 1
			d:Set(CFrame.lookAlong(x.at, x.dir) * CF((i - 2) * 4.2, 0, 3.6 - abs(i - 2) * 1.4), 1.05 * squash * Back(K(t, i * 0.06, 0.3)) * (1 - K(t, x.wait + (beats - 1) * gap + 0.3, 0.3)))
		end
	end
	return a
end

KINDS.whirl = function(x)
	local a = Stage.Act(x.wait + 0.8)
	local R = x.ult.radius
	local mark = a:Circle(R, x.edge, x.c.m)
	local reach = R * 2 -- the pull is felt this far out
	local arms = {}
	for j = 1, 3 do
		for i = 1, Stage.Few(8) do
			local list
			if x.style == "vines" then
				list = { { V(2.7, 0.7, 0.8), CF(), if i % 2 == 0 then x.c.m else x.c.d }, { V(0.3, 0.9, 0.3), CF(0.5, 0.6, 0) * A(0, 0, -0.3), x.c.l }, { V(0.8, 0.2, 1), CF(-0.7, 0.3, 0.5) * A(0.3, 0.4, 0), if i % 3 == 0 then x.c.g else x.c.l } }
			elseif x.style == "water" then
				list = { { V(3, 0.7, 1.5), CF(), if i % 2 == 0 then x.c.m else x.c.g, S, 0.9 }, { V(2.4, 0.4, 0.6), CF(0, 0.45, 0.5), x.c.l } }
			else
				list = { { V(3, 0.3, 0.5), CF(), x.c.l, N, 0.75 }, { V(0.9, 0.5, 0.7), CF(0.6, 0.5, 0) * A(0.4, 0.5, 0), x.c.m } }
			end
			table.insert(arms, { th = a:Prop(list), j = j, i = i / 8 })
		end
	end
	local circling = body(a, x, 5)
	local ups = {}
	for i = 1, 9 do
		ups[i] = a:Prop(if x.style == "vines" then Props.thorn(x.c) elseif x.style == "water" then { { V(2.4, 5, 1.6), CF(0, 2.4, 0), x.c.m, S, 0.9 }, { V(2.5, 1.2, 1.8), CF(0, 5.2, -0.3) * A(-0.4, 0, 0), x.c.l } } else Props.twist({ m = x.c.m, l = x.c.l }))
	end
	a:At(x.wait, function()
		landed(x.at, x, R)
		groundFx(x.at, x, 10)
		Shapes.Star(x.at + V(0, 2, 0), x.c.g, 9, 0.2)
	end)
	a.step = function(t)
		local k = K(t, 0, x.wait)
		mark:Set(x.at, k, K(t, 0, 0.15) * (1 - K(t, x.wait, 0.15)))
		local after = K(t, x.wait, 0.2)
		for _, e in arms do
			local far = (e.i - t * 0.75) % 1
			local r = 1 + far * (reach - 1)
			local w = e.j / 3 * 2 * pi + far * 2.6 + t * 4.4
			e.th:Set(CF(x.at) * A(0, w, 0) * CF(0, 0.35 + (1 - far) * 1.6, -r) * A(0, 0.35, 0), (0.6 + 0.8 * far) * math.min(1, (1 - far) * 6))
			e.th:Show(K(t, 0, 0.25) * (1 - after))
		end
		local w = t * 4.8
		circling:Set(CF(x.at) * A(0, w, 0) * CF(0, 0.2, -(R + 3) * (1 - 0.35 * k)) * A(0, pi / 2, 0) * A(0, 0, 0.2), t, 1)
		circling:Show(K(t, 0, 0.2) * (1 - K(t, x.wait + 0.1, 0.3)))
		for i, u in ups do
			local s = Pop(t, x.wait - 0.02, 0.12, 0.25, 0.35)
			if s > 0.02 then
				local a2 = i / 9 * 2 * pi
				u:Set(CF(x.at) * A(0, a2 + (if x.style == "wind" then t * 5 else 0), 0) * CF(0, 0, -(if x.style == "vines" then 5 else 4.4)) * A(0, if x.style == "vines" then pi else t * (if x.style == "wind" then 9 else 0), 0), s * 1.25)
			else
				u:Hide()
			end
		end
	end
	return a
end

-- Flurry: cuts in front of the attacker, wherever they go
KINDS.slash = function(x)
	local u = x.ult
	local n, gap = #(u.beatDamage or { 1 }), u.gap or 0.2
	local a = Stage.Act(x.wait + (n - 1) * gap + 0.65)
	hunts[x.who] = a -- "stop" ends it
	a.onEnd = function()
		if hunts[x.who] == a then
			hunts[x.who] = nil
		end
	end
	local pet = body(a, x, 5.6)
	local lane = a:Lane(3.4, u.range or 12, x.edge, x.c.m)
	local cuts = {}
	for i = 1, n do
		local last = i == n
		local pieces = {}
		for p = 1, 9 do
			local w = (p - 5) * 0.27
			local thick = (1 - abs(p - 5) / 5.5) * (if last then 1.7 else 1)
			pieces[p] = a:Prop({ { V(0.35, thick, 1.75), CF(), if p % 2 == 0 then x.c.g else x.c.l, N }, { V(0.3, thick * 0.6, 1.75), CF(-0.35, 0, 0.1), x.c.m, N, 0.6 } })
			pieces[p].angle = w
		end
		cuts[i] = pieces
	end
	local ends = {}
	for i = 1, if x.style == "solar" then 8 else 6 do
		ends[i] = a:Prop(if x.style == "thicket" then Props.thorn({ m = x.c.m, l = x.c.g, d = x.c.d }) elseif x.style == "lightning" then Props.bolt(x.c) else { { V(0.8, 3.4, 0.5), CF(0, 2.6, 0), x.c.g, N }, { V(0.45, 1.6, 0.4), CF(0, 5, 0), x.c.l, N } })
	end
	local sun = x.style == "solar" and a:Box(V(0.4, 3.6, 3.6), x.c.l, N, 0.95, ROUND)
	local base = CFrame.lookAlong(x.at, x.dir)
	for i = 1, n do
		a:At(x.wait + (i - 1) * gap, function()
			local at = (base * CF(0, 0.6, -6)).Position
			if i == n then
				Shapes.Star(at, x.c.g, 8, 0.18)
				Shapes.Burst(at, x.c.g, 2, 12, 0.32, 34)
			elseif x.style == "thicket" then
				Debris.Petals(at, UP, x.c.m, 3, 16, 80)
			end
		end)
	end
	a.step = function(t)
		local root = x.root
		if root and root.Parent then
			base = CFrame.lookAlong(root.Position, x.dir)
		end
		lane:Set(base * CF(0, -2.8, -1), Out(K(t, 0, x.wait)), K(t, 0, 0.12) * (1 - K(t, x.wait + 0.05, 0.2)))
		local beat = math.clamp(math.floor((t - x.wait) / gap) + 2, 1, n)
		local into = K(t, x.wait + (beat - 2) * gap, gap * 0.6)
		local side = beat % 2 * 2 - 1
		if t < x.wait then
			into, side = 1, -1
		end
		local after = K(t, x.wait + (n - 1) * gap + 0.2, 0.3)
		-- it jumps from one side to the other, once for each cut
		pet:Set(base * CF(side * 3.6 * (Out(into) * 2 - 1), -2.8 + sin(into * pi) * 2.2, -4.5) * A(0, side * 0.7, 0) * A(-0.15, 0, 0), t, 0)
		pet:Show(K(t, 0, 0.2) * (1 - after))
		for i, pieces in cuts do
			local at = x.wait + (i - 1) * gap
			local last = i == n
			local far = if last then 8 else 6.2
			local tilt = if last then 1.25 else (i % 2 * 2 - 1) * (0.5 + i * 0.06)
			for p, th in pieces do
				local along = if i % 2 == 0 then p else 10 - p
				local born = at - 0.03 + along * 0.008
				local k = K(t, born, 0.03) * (1 - K(t, born + 0.07, if last then 0.3 else 0.14))
				if k > 0 then
					th:Set(base * CF(0, 0.5, 0) * A(0, 0, tilt) * A(0, th.angle * 1.05, 0) * CF(0, 0, -far) * A(0, pi / 2, 0), if last then 1.3 else 1)
					th:Show(k)
				else
					th:Hide()
				end
			end
		end
		local fin = x.wait + (n - 1) * gap
		for i, e in ends do
			local s = Pop(t, fin, 0.1, 0.18, 0.25)
			if s > 0.02 then
				local w = i / #ends * 2 * pi
				if x.style == "solar" then
					e:Set(base * CF(0, 1, -7) * A(0, 0, w + t * 2), s)
				else
					e:Set(base * CF(0, -2.8, -7) * A(0, w, 0) * CF(0, 0, -2.6), s * (if x.style == "lightning" then 0.8 else 1.1))
				end
			else
				e:Hide()
			end
		end
		if sun then
			sun:Set(base * CF(0, 1, -7) * A(0, pi / 2, 0), Pop(t, fin, 0.1, 0.18, 0.25))
		end
	end
	return a
end

-- Cage: lights stand round the enemy with one gap, then they close
KINDS.cage = function(x)
	local u = x.ult
	local a = Stage.Act(x.wait + 0.75)
	local R = u.radius
	local gapHalf = math.rad((u.gapDegrees or 50) / 2)
	local mark = a:Circle(R, x.edge, x.c.m)
	local posts, threads = {}, {}
	for i = 0, 11 do
		local w = i / 12 * 2 * pi
		local way = V(cos(w), 0, sin(w))
		if math.acos(math.clamp(way:Dot(x.dir), -1, 1)) > gapHalf then
			table.insert(posts, {
				way = way, i = i,
				th = a:Prop(if x.style == "diamond" then Props.diamond(x.c) elseif x.style == "stars" then Props.star(x.c) else { { V(0.8, 5.4, 0.8), CF(0, 2.6, 0) * A(0, 0.6, 0.06), x.c.d }, { V(1.1, 1.1, 1.1), CF(0, 5.6, 0) * A(0.6, 0.6, 0), x.c.g, N } }),
			})
		end
	end
	for i, p in posts do
		p.at = x.wait * 0.6 * i / #posts
		local q = posts[i % #posts + 1]
		-- no thread across the gap: that is the way out
		if (p.i + 1) % 12 == q.i then
			for h = 1, if x.style == "web" then 3 else 1 do
				table.insert(threads, { from = p, to = q, h = if x.style == "web" then h * 1.7 else 3.4, th = a:Box(V(0.16, 0.16, 1), x.c.l, N, if x.style == "web" then 0.7 else 0.85) })
			end
		end
		if x.style == "web" and i % 2 == 0 then
			table.insert(threads, { from = p, h = 0.4, th = a:Box(V(0.16, 0.16, 1), x.c.l, N, 0.5) })
		end
	end
	local out = {}
	for i = 1, 2 do
		out[i] = a:Prop({ { V(2, 0.12, 0.55), CF(-0.7, 0, 0) * A(0, 0.7, 0), SAFE, N }, { V(2, 0.12, 0.55), CF(0.7, 0, 0) * A(0, -0.7, 0), SAFE, N } })
	end
	local giant = x.tier >= 5 and x.style == "diamond" and M.Giant(a, x, 20, 0.3)
	local bursts = {}
	for i = 1, 8 do
		bursts[i] = a:Prop(if x.style == "web" then { { V(0.3, 5, 0.3), CF(0, 2.4, 0) * A(0.4, 0, 0), x.c.l, N, 0.9 } } elseif x.style == "stars" then Props.star(x.c) else Props.crystal(x.c))
	end
	a:At(x.wait, function()
		landed(x.at, x, R)
		Shapes.Star(x.at + V(0, 2.5, 0), x.c.g, 10, 0.2)
	end)
	a.step = function(t)
		mark:Set(x.at, K(t, 0, x.wait), K(t, 0, 0.15) * (1 - K(t, x.wait, 0.15)))
		local shut = In(K(t, x.wait - 0.05, 0.17))
		local after = K(t, x.wait + 0.1, 0.35)
		local function place(p, h)
			return x.at + p.way * R * (1 - 0.85 * shut) + V(0, h, 0)
		end
		for _, p in posts do
			local s = Back(K(t, p.at, 0.16)) * (1 - K(t, x.wait + 0.08, 0.15))
			local y = if x.style == "stars" then 3.4 + sin(t * 3 + p.i) * 0.2 else 0
			p.th:Set(CFrame.lookAlong(place(p, y), -p.way) * A(0, if x.style == "diamond" then t * 2 else 0, 0), math.max(0, s) * (if x.style == "diamond" then 1.25 else 1))
		end
		for _, l in threads do
			local on = K(t, (if l.to then math.max(l.from.at, l.to.at) else l.from.at) + 0.1, 0.12)
			if on > 0 and after < 1 then
				local p1 = place(l.from, l.h)
				local p2 = if l.to then place(l.to, l.h) else x.at + V(0, 0.4, 0)
				local cf, long = between(p1, p1:Lerp(p2, on))
				l.th:Size(V(0.16, 0.16, long))
				l.th:Set(cf)
				l.th:Show(1 - after)
			else
				l.th:Hide()
			end
		end
		for i, o in out do
			local k = (t * 1.6 + i / 2) % 1
			o:Set(CFrame.lookAlong(x.at + x.dir * (R - 2.5 + k * 4.5) + V(0, 0.3, 0), x.dir), 1.15)
			o:Show(sin(k * pi) * (1 - K(t, x.wait - 0.05, 0.1)))
		end
		if giant then
			local up = Out(K(t, 0.1, x.wait * 0.8))
			giant:Set(CFrame.lookAlong(x.at - x.dir * (R + 5), x.dir) * CF(0, -16 * (1 - up), 0) * A(-0.35 * shut * (1 - after), 0, 0), t * 0.6, 0)
			giant:Show(up * (1 - after))
		end
		for i, b in bursts do
			local s = Pop(t, x.wait + 0.08, 0.1, 0.12, 0.3)
			if s > 0.02 then
				local w = i / 8 * 2 * pi
				if x.style == "stars" then
					b:Set(CFrame.lookAlong(x.at + V(cos(w) * 5, 2 + 5 * K(t, x.wait + 0.08, 0.4), sin(w) * 5), V(cos(w), 0, sin(w))), s * 0.8)
				else
					b:Set(CF(x.at) * A(0, w, 0) * CF(0, 0, -(if i % 2 == 0 then 2.4 else 5)) * A(-0.45, 0, 0), s * 1.2)
				end
			else
				b:Hide()
			end
		end
	end
	return a
end

-- Howl: a cone of sound
KINDS.howl = function(x)
	local u = x.ult
	local a = Stage.Act(x.wait + 0.8)
	local R, half = u.radius, math.rad(u.coneDegrees or 45)
	local cf = CFrame.lookAlong(x.at, x.dir)
	local edges = { a:Box(V(0.3, 0.1, R), x.edge, N), a:Box(V(0.3, 0.1, R), x.edge, N) }
	local rim, rows = {}, {}
	for i = 1, 11 do
		rim[i] = a:Box(V(2 * half * R / 11 * 0.68, 0.1, 0.55), x.edge, N)
	end
	for q = 1, 6 do
		rows[q] = {}
		local far = q / 6 * R - 2
		local n = 3 + q
		for i = 1, n do
			rows[q][i] = { th = a:Box(V(2 * half * far / n * 1.02, 0.06, R / 6 * 0.92), x.c.m, S, 0.4), w = ((i - 0.5) / n * 2 - 1) * half, far = far }
		end
	end
	local waves = {}
	for q = 1, if x.style == "echo" then 5 else 4 do
		waves[q] = {}
		for i = 1, 9 do
			local w = ((i - 0.5) / 9 * 2 - 1) * half * 0.96
			local list
			if x.style == "blaze" then
				list = Props.flame({ m = x.c.m, g = x.c.g, l = x.c.l })
			elseif x.style == "echo" then
				list = { { V(3.6, 0.5, 0.45), CF(0, 2.6, 0), if q % 2 == 0 then x.c.m else x.c.g, N, 0.85 }, { V(3.6, 0.3, 0.3), CF(0, 1.1, 0.5), x.c.l, N, 0.5 } }
			else
				list = { { V(3.4, 1.3, 0.6), CF(0, 1.9, 0) * A(-0.2, 0, 0), if q % 2 == 0 then x.c.m else x.c.l, ICE, 0.8 }, { V(1, 2, 0.8), CF(0, 0.9, 0.2) * A(-0.3, 0, 0.2), x.c.g, N, 0.55 } }
			end
			waves[q][i] = { th = a:Prop(list), w = w }
		end
	end
	local king = x.tier >= 5 and M.Giant(a, x, 22, 0.34)
	a:At(x.wait, function()
		Shapes.Ring((cf * CF(0, 4, -3)).Position, x.dir, x.c.g, 2, 13, 0.32, 26)
		groundFx(x.at, x, 8)
	end)
	a.step = function(t)
		local k = K(t, 0, x.wait)
		local show = K(t, 0, 0.12) * (1 - K(t, x.wait + 0.05, 0.25))
		for i, e in edges do
			e:Set(cf * A(0, (i * 2 - 3) * half, 0) * CF(0, 0.14, -R / 2))
			e:Show(show)
		end
		for i, r in rim do
			r:Set(cf * A(0, ((i - 0.5) / 11 * 2 - 1) * half, 0) * CF(0, 0.14, -R + 0.28))
			r:Show(show)
		end
		for q, row in rows do
			for _, r in row do
				r.th:Set(cf * A(0, r.w, 0) * CF(0, 0.1, -r.far))
				r.th:Show(show * (0.35 + 0.65 * K(k, (q - 1) / 6, 1 / 6)))
			end
		end
		for q, wave in waves do
			local at = x.wait + (q - 1) * 0.055
			local go = Out(K(t, at, 0.3))
			for i, e in wave do
				if t < at or go * R < 1.5 then
					e.th:Hide()
				else
					local far = go * R * (1 - (q - 1) * 0.16)
					local s = 0.3 + 0.75 * far / R
					e.th:Set(cf * A(0, -e.w, 0) * CF(0, 0.1 + sin(t * 20 + i * 2) * 0.15, -far), s * (if x.style == "blaze" then 1.25 else 1.3))
					e.th:Show(1 - K(t, at + 0.24, 0.3))
				end
			end
		end
		if king then
			local up = Out(K(t, 0.05, x.wait * 0.7))
			local roar = K(t, x.wait - 0.1, 0.14) * (1 - K(t, x.wait + 0.3, 0.3))
			king:Set(cf * CF(0, -14 * (1 - up), 13 - roar * 3) * A(0.22 * up - 0.4 * roar, 0, 0), t, 0)
			king:Show(up * (1 - K(t, x.wait + 0.3, 0.4)))
		end
	end
	return a
end

-- Eclipse: all dark except one light
KINDS.dark = function(x)
	local u = x.ult
	local a = Stage.Act(x.wait + 0.85)
	local R, r = u.radius, u.safeRadius
	local safe = x.safe or x.at
	local mark = a:Circle(R, x.edge, x.c.d, 32)
	local night = a:Box(V(0.05, R * 2, R * 2), x.c.d, S, 0.62, ROUND)
	local glow = x.c.g
	local lamp = a:Circle(r, SAFE, glow, 14)
	local column = a:Box(V(26, r * 1.85, r * 1.85), glow, N, 0.2, ROUND)
	local inner = a:Box(V(26, r * 1.1, r * 1.1), x.c.l, N, 0.16, ROUND)
	-- the clock of this move: a sun that is covered bit by bit, high above its owner
	local sun = a:Box(V(1, 1, 1) * 7, glow, N, 1, BALL)
	local cover = a:Box(V(1, 1, 1) * 7.5, x.c.d, S, 1, BALL)
	local rays = {}
	for i = 1, if x.tier >= 5 then 16 else 10 do
		rays[i] = a:Box(V(0.9, if i % 2 == 0 then 3.4 else 2.1, 0.5), if i % 2 == 0 then glow else x.c.l, N)
	end
	local ends = {}
	for i = 1, Stage.Few(26) do
		local w, far = i * 2.39996, R * math.sqrt(i / 27) * 0.95
		local at = x.at + V(cos(w) * far, 0, sin(w) * far)
		if ((at - safe) * V(1, 0, 1)).Magnitude > r + 1.6 then -- never into the light
			table.insert(ends, { at = at, i = i, th = a:Prop({ { V(1.9, 4, 1.9), CF(0, 1.8, 0) * A(0, i, 0.08), x.c.d }, { V(1.2, 2.2, 1.2), CF(0.1, 4.6, 0) * A(0, i + 0.6, -0.1), x.c.m }, { V(0.5, 1.2, 0.5), CF(0.1, 6.1, 0) * A(0, i, 0), glow, N } }) })
		end
	end
	local cf = CFrame.lookAlong(x.at, x.dir)
	a:At(x.wait, function()
		Shapes.Ring(x.at, UP, glow, 6, R * 2, 0.4, 16)
		groundFx(x.at, x, 12)
	end)
	a.step = function(t)
		local k = K(t, 0, x.wait)
		local come = Out(K(t, 0, 0.35))
		local after = K(t, x.wait + 0.15, 0.5)
		mark:Set(x.at, k, come * (1 - K(t, x.wait, 0.2)))
		night:Set(CF(x.at + V(0, 0.05, 0)) * A(0, 0, pi / 2))
		night:Show(come * (1 - after))
		lamp:Set(safe + V(0, 0.14, 0), 1, come * (1 - after))
		local beam = CF(safe + V(0, 13, 0)) * A(0, 0, pi / 2)
		column:Set(beam)
		column:Show(come * (0.85 + sin(t * 5) * 0.15) * (1 - after))
		inner:Set(beam)
		inner:Show(come * (1 - after))
		local camera = workspace.CurrentCamera
		local high = (cf * CF(0, 21 + 3 * come, -10)).Position
		local face = CFrame.lookAt(high, if camera then camera.CFrame.Position else high + x.dir)
		sun:Set(face, come)
		sun:Show(1 - after)
		cover:Set(face * CF(7.2 * (1 - k), 1.6 * (1 - k), -2.2), come * (0.35 + 0.65 * k))
		cover:Show(1 - after)
		for i, ray in rays do
			local w = i / #rays * 2 * pi + t * 0.25
			ray:Set(face * CF(cos(w) * 5.6, sin(w) * 5.6, 0.6) * A(0, 0, w - pi / 2), come * (0.75 + 0.45 * k + sin(t * 6 + i) * 0.06))
			ray:Show(1 - after)
		end
		for _, e in ends do
			local s = Pop(t, x.wait - 0.02, 0.12, 0.22, 0.35)
			if s > 0.02 then
				e.th:Set(CF(e.at), s * (0.75 + e.i % 3 * 0.2))
			else
				e.th:Hide()
			end
		end
	end
	return a
end

----------------------------------------------------------------------------------------------
-- The pet beside its owner while its move charges (the moves in which it does not run itself)
----------------------------------------------------------------------------------------------
local CASTS = { Line = true, Rain = true, Swarm = true, Ring = true, Quake = true, Cage = true, Beam = true, Howl = true, Eruption = true, Eclipse = true }
function M.Caster(x)
	local u = x.ult
	if not CASTS[u.kind] then
		return nil
	end
	local run = if u.speed > 0 then u.distance / u.speed else 0
	local beats = if u.kind == "Quake" then u.beats or 3 else 1
	local a = Stage.Act(u.windup + math.max(run, u.show) + 0.45)
	local pet = body(a, x, 4.4 + x.tier * 0.25)
	local cf = CFrame.lookAlong(x.at, x.dir) * CF(5, -2.9, -1.5) -- beside and a little in front: it never hides its owner from the camera behind
	a.step = function(t)
		local w = u.windup
		local come = Back(K(t, 0, 0.25))
		local move = CF()
		if u.kind == "Quake" then
			for b = 0, beats - 1 do
				local at = w + b * (u.gap or 0.7)
				local k = K(t, at - 0.42, 0.42)
				if t < at and k > 0 then
					move = CF(0, sin(k ^ 1.4 * pi) * 5, 0) * A(sin(k * pi) * 0.3, 0, 0)
				end
			end
		elseif u.kind == "Rain" or u.kind == "Swarm" then
			-- shakes itself, once for each volley
			local since = t - (w - (u.lead or 0.5))
			move = CF(0, abs(sin(t * 5)) * 0.4, 0) * A(0.18 * K(t, 0.1, 0.3), 0, if since > 0 then sin(t * 34) * 0.09 else 0)
		else
			local back = K(t, w * 0.25, w * 0.55) * (1 - K(t, w - 0.06, 0.08))
			local hit = K(t, w - 0.06, 0.08) * (1 - K(t, w + 0.15, 0.3))
			move = CF(0, back * 0.8, back * 0.8 - hit * 1.4) * A(back * 0.42 - hit * 0.2, 0, 0)
		end
		pet:Set(cf * move * CF(0, -4 * (1 - come), 0), t, 0)
		pet:Show(math.min(1, come * 2) * (1 - K(t, a.life - 0.35, 0.3)))
	end
	return a
end

----------------------------------------------------------------------------------------------
-- Messages
----------------------------------------------------------------------------------------------
-- The drawn effects that go with each part (Vfx): the blocks show where, these show how hard.
local DRESS = {}
function DRESS.run(L, x)
	local u = x.ult
	local cf = CFrame.lookAlong(x.at, x.dir)
	for _, lane in u.lanes do
		Vfx.Travel(L, cf * CF(lane, 0, 0), u.distance, u.speed, x.wait, u.laneHalfWidth, { quiet = x.fake, side = lane ~= 0 or (x.beat ~= nil and x.beat < (u.beats or 1)) })
	end
	if not x.later then
		Vfx.After(x.wait, function()
			Vfx.Impact(L, x.at + x.dir * 2, 6, { small = true })
		end)
	end
end
function DRESS.lands(L, x)
	Vfx.After(x.wait, function()
		Vfx.Impact(L, x.at, x.ult.radius)
	end)
end
DRESS.fall, DRESS.lock, DRESS.cage = DRESS.lands, DRESS.lands, DRESS.lands
function DRESS.drop(L, x)
	Vfx.After(x.wait, function()
		Vfx.Impact(L, x.at, x.ult.radius, { small = L.tier < 5 })
	end)
end
function DRESS.ring(L, x)
	local R, need = x.ult.distance, x.ult.distance / x.ult.speed
	Vfx.After(x.wait, function()
		Vfx.Impact(L, x.at, 8)
		for q = 1, 3 do -- and out along the ring, as far as it runs
			Vfx.After(need * q / 3, function()
				local n = Stage.Few(5 + q * 2)
				for i = 1, n do
					local w = i / n * 2 * pi + q
					Vfx.Rise(L, x.at + V(cos(w), 0, sin(w)) * R * q / 3, 3.4 + q * 0.8, 2, 1)
				end
			end)
		end
	end)
end
function DRESS.quake(L, x)
	for b = 0, (x.ult.beats or 3) - 1 do
		Vfx.After(x.wait + b * (x.ult.gap or 0.7), function()
			Vfx.Impact(L, x.at, x.ult.radius * (0.7 + b * 0.15))
		end)
	end
end
function DRESS.whirl(L, x)
	local R, long = x.ult.radius, x.wait + x.ult.show
	if L.sig then
		Signs.G.inward(L.C, function()
			return x.at
		end, long, R * 0.75, { item = L.sig.item, n = 22 })
	end
	DRESS.lands(L, x)
end
function DRESS.slash(L, x)
	local root = x.root
	local n = 5 + L.tier
	for i = 0, n - 1 do
		Vfx.After(x.wait + i * x.ult.show / n, function()
			if root and root.Parent then
				local cf = CFrame.lookAlong(root.Position, x.dir)
				Vfx.Slash(L, cf * CF(sin(i * 2.4) * 1.5, 0.4, -4.5), 9 + L.tier, i * 2.1)
				if i % 2 == 0 then
					Vfx.Hit(L, (cf * CF(sin(i * 3) * 2, 0.5, -6)).Position, 4 + L.tier * 0.4)
				end
			end
		end)
	end
	Vfx.After(x.wait + x.ult.show, function()
		if root and root.Parent then
			Vfx.Impact(L, root.Position - V(0, 2.8, 0) + x.dir * 6, 6)
		end
	end)
end
function DRESS.howl(L, x)
	Vfx.After(x.wait, function()
		Vfx.Cone(L, CFrame.lookAlong(x.at + V(0, 3, 0), x.dir), x.ult.radius, math.rad(x.ult.coneDegrees or 45))
		Vfx.Impact(L, x.at + x.dir * 3, 7)
	end)
end
function DRESS.dark(L, x)
	local R, safe = x.ult.radius, x.safe or x.at
	Vfx.After(x.wait, function()
		Vfx.Impact(L, x.at, math.min(R * 0.6, 20))
		for i = 1, Stage.Few(9) do
			local w, far = i * 2.4, R * math.sqrt(i / 10)
			local spot = x.at + V(cos(w) * far, 0, sin(w) * far)
			if (spot - safe).Magnitude > x.ult.safeRadius + 5 then
				Vfx.After(i * 0.025, function()
					Vfx.Rise(L, spot, 5, 4, 1.2)
				end)
			end
		end
	end)
end

-- The server's "look" message for an ultimate. true: drawn here.
function M.On(fx: any): boolean
	local id = if type(fx.move) == "string" then string.match(fx.move, "^ult:(.+)$") else nil
	if not id or not LOOKS[id] or typeof(fx.position) ~= "Vector3" then
		return false
	end
	if fx.what == "stop" then
		local a = hunts[fx.attacker]
		if a then
			a:Stop(0.18)
		end
		return true
	end
	local kind = KINDS[fx.what]
	local x = kind and M.Context(id, fx.attacker, fx.position, fx.direction, tonumber(fx.duration) or 0.5)
	if not x then
		return false
	end
	x.later, x.fake, x.beat, x.safe, x.target = fx.later == true, fx.fake == true, tonumber(fx.beat), fx.safe, fx.target
	kind(x)
	local dress, L = DRESS[fx.what], M.Vfx(id)
	if dress and L then
		dress(L, x)
	end
	return true
end
-- When an ultimate begins to charge.
function M.Windup(id: string, who: any, position: Vector3, dir: Vector3?)
	local x = M.Context(id, who, position, dir, 0.5)
	local L = M.Vfx(id)
	if x and L then
		Vfx.Charge(L, x.root, position, x.ult.windup)
	end
	if x and not x.ult.surprise then
		return M.Caster(x)
	end
	return nil
end

return M
