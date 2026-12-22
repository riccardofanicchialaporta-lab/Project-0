--!nonstrict
-- D-123: how each pet looks. { plan, main, light, dark, accent, options } for PetKit.Build.
-- Pets of one egg share a sign: Meadow = plants, Dusk = candles and embers, Thicket = wood, Tide = water,
-- Storm = bolts and clouds, Frost = ice, Cinder = fire, Hollow = bones and glow, Crystal = crystals,
-- Ruin = gold and runes, Eclipse = dark with a ring of light, Moonfall = moon and stars.
local PetKit = require(script.Parent.PetKit)
local Q, B, L = "quad", "bird", "lizard"
local M = {}
M.Looks = {
	-- Meadow
	DuskRabbit = { Q, "9C90B8", "F1ECFA", "5E5480", "FFC95C", { ears = "long", tail = "stub", h = 5, l = 6.6, leg = 2.2, cute = true, blush = true, whiskers = true, sock = "F1ECFA" } },
	GravelHound = { Q, "A39C90", "DDD6C8", "4E4944", "FFB43C", { ears = "flop", tail = "thin", back = "rocks", rock = "8A857C", snout = "long", fangs = true } },
	AshCrow = { B, "3E3E50", "8A8AA2", "20202C", "FF7A3C", { beakc = "5A5A66", beak = "hook", crest = "spike", leg = 2.6 } },
	CloverHen = { B, "F3E9D0", "FFFFFF", "C9A878", "4FBF4A", { w = 6.2, beak = "short", crest = "comb", back = "leaves", cute = true, eye = "FFC23C", leg = 2, head = 1.05 } },
	StoneshellTurtle = { Q, "8DBB6A", "E6EFC4", "4C6B40", "FFC94A", { ears = "none", tail = "stub", back = "shell", rock = "A9A498", legs = "stub", leg = 1.8, h = 4.2, bare = true, cheeks = false, hw = 5.6, cute = true, blush = true } },
	RootMole = { Q, "7D5A44", "D8B898", "4A3228", "7ED957", { ears = "none", tail = "thin", leg = 1.4, h = 5, l = 7, snout = "pig", back = "leaves", pink = "FF9E9E", sock = "FFB4A8", cute = true } },
	BrambleMouse = { Q, "A8825F", "F0DCC0", "5F4632", "E8405C", { ears = "round", tail = "thin", h = 4.6, l = 6.4, leg = 1.8, back = "quills", cute = true, whiskers = true, blush = true, pink = "FFB0A8" } },
	EmberBee = { "bug", "FFB52E", "FFF0B8", "3A2820", "FF7A2C", { up = 3, wings = "clear", fur = true, headc = "3A2820", cute = true, eye = "FFE27A", glow = true } },
	MoonwoolSheep = { Q, "C9C6E8", "FFFFFF", "5A5680", "BFD0FF", { ears = "side", back = "wool", horns = "ram", legs = "hoof", tail = "stub", face = true, cute = true, blush = true, bare = true, sign = "moon" } },
	LanternFox = {}, EmbercrestRooster = {}, WildcrownLynx = {}, LagoonKoi = {},
	-- Dusk
	TwilightToad = { "frog", "7B6CB4", "E4D8F6", "47396E", "FFB84A", { neon = true, sock = "9A8CD0" } },
	BurrHedgehog = { Q, "B98E68", "F3DEC0", "5B3F2C", "FF9A3C", { ears = "round", tail = "stub", back = "quills", leg = 1.6, h = 4.8, l = 7, neon = true, cute = true, blush = true } },
	SootWeasel = { Q, "4B4146", "E9D5C0", "2A2328", "FF6A2C", { ears = "round", tail = "fluff", w = 4.4, h = 3.6, l = 9.4, leg = 2, pattern = "cracks", hw = 5.6 } },
	CandleCat = { Q, "FFE3AE", "FFFAEA", "C98B4A", "FFB02E", { ears = "cat", tail = "flame", sign = "candle", fire = "FF7A2C", cute = true, whiskers = true, blush = true } },
	ShadeFerret = { Q, "5C4E88", "CFC2EC", "33284F", "B46CFF", { ears = "round", tail = "fluff", w = 4.4, h = 3.6, l = 9.4, leg = 2, mask = true, hw = 5.6 } },
	CopperGoat = { Q, "D58A54", "F6DDC0", "7A452A", "4FD6B4", { ears = "side", horns = "goat", horn = "E0955A", legs = "hoof", tail = "stub", saddle = true, snout = "long" } },
	ThornbackBoar = { Q, "6E5F44", "CDB892", "3E3426", "E2483C", { ears = "pointy", back = "spikes", snout = "pig", horns = "tusk", legs = "hoof", h = 5.6, w = 6, leg = 2.4, pink = "D99A88" } },
	NightHeron = { B, "4A5E9E", "DCE4FA", "27325E", "8FB4FF", { leg = 5.4, neck = 4, beak = "long", crest = "plume", w = 4.6, eye = "FF6A4A" } },
	-- Thicket
	TwigSquirrel = { Q, "B9774A", "F7DCB4", "6B4128", "6CC04A", { ears = "tuft", tail = "fluff", l = 6, h = 5, leg = 1.8, cute = true, blush = true, back = "leaves" } },
	BarkBadger = { Q, "5E4A3C", "F2EADC", "33271F", "7CCB4E", { ears = "round", tail = "stub", back = "plates", rock = "7A5638", face = true, pattern = "stripes", w = 6, leg = 2, fangs = true } },
	FernFawn = { Q, "D09A5E", "FFF0D2", "7E5432", "6FCB52", { ears = "side", legs = "hoof", tail = "stub", back = "leaves", leg = 4.4, h = 4, w = 4.6, l = 7, neck = 1.4, pattern = "spots", cute = true, blush = true, head = 0.92 } },
	BriarViper = { "snake", "5FAE46", "DDF0B0", "2F6B32", "F0486A", { back = "spikes" } },
	MushroomHog = { Q, "E9A394", "FBDCCC", "9A5A52", "E8404A", { ears = "pointy", snout = "pig", back = "mushrooms", legs = "hoof", tail = "thin", h = 5.4, w = 6, leg = 2, cute = true, blush = true, pink = "F2887E" } },
	RootbackTortoise = { Q, "9DAE62", "E9EDBE", "5A6238", "7CFF6A", { ears = "none", tail = "stub", back = "shell", rock = "7E5836", legs = "stub", leg = 2, w = 6, bare = true, cheeks = false, hw = 5.6, horns = "antler", horn = "7A5636", hornWood = true } },
	HollowWoodpecker = { B, "3A3440", "F6EEDC", "1F1A24", "F0403C", { crest = "spike", beak = "long", beakc = "FFD27A", headc = "E23A38", leg = 2.4, eye = "FFE04A" } },
	NightwatchOwl = { B, "7E6A9C", "EADFF6", "4A3B66", "FFD24A", { crest = "ears", beak = "hook", es = 1.45, w = 6, head = 1.2, leg = 1.8 } },
	-- Tide
	DewFrog = { "frog", "58C9A0", "E2FAE0", "2B8A78", "8CF0FF", { cute = true, neon = true, sock = "9AE6C4", eye = "FFD84A" } },
	BrookOtter = { Q, "8E6448", "F3DDC0", "56392A", "4CC8F0", { ears = "round", tail = "fin", w = 4.8, h = 4, l = 8.8, leg = 2, collar = true, cute = true, whiskers = true, blush = true } },
	PearlSwan = { B, "FFFFFF", "F3F6FF", "C4CCE6", "FFC6E0", { neck = 5, beak = "duck", beakc = "FF9A3C", web = true, leg = 1.6, wing = 5.2, crest = "none", sign = "crown", cute = true, eye = "4AA6FF" } },
	ShellguardCrab = { "bug", "F0684E", "FFE0C4", "A83A30", "F0563E", { shell = true, accent2 = "FFD24A", claws = "crab", eye = "4AE0FF", feelers = false } },
	MistNewt = { L, "9CCFE2", "F0FBFF", "5C96B4", "FF8AC0", { ears = "fin", pattern = "spots", neon = true, cute = true, eye = "FF8AC0" } },
	RiptideEel = { "snake", "2A78B8", "BDF0F4", "163E70", "3CF0E0", { back = "sail", ears = "fin" } },
	HarborSeal = { Q, "8FA4BE", "F2F7FC", "5A6C88", "4CC8F0", { legs = "flipper", ears = "none", tail = "fin", w = 6.4, h = 5, l = 9, leg = 1, pattern = "spots", collar = true, cute = true, whiskers = true, blush = true, cheeks = false, sign = "crown" } },
	StormtideGull = { B, "EEF4FC", "FFFFFF", "7C92B4", "3CC4F4", { beak = "hook", beakc = "FFB02E", web = true, wing = 6, spread = 0.75, sign = "gem", crest = "plume" } },
	-- Storm
	StaticLamb = { Q, "F2F2FA", "FFFFFF", "4C5878", "FFE14A", { ears = "side", back = "wool", legs = "hoof", tail = "stub", face = true, cute = true, blush = true, bare = true, leg = 2.6, pattern = "cracks" } },
	HailHound = { Q, "9CB4D4", "F4FAFF", "4A5C80", "8FE4FF", { ears = "flop", tail = "thin", snout = "long", back = "crystals", fangs = true } },
	ThunderDonkey = { Q, "8E94AE", "ECECF4", "3E4258", "FFE14A", { ears = "long", tail = "horse", legs = "hoof", snout = "cow", hair = "FFD83A", crest = true, back = "bolts", leg = 3.8 } },
	SquallJackal = { Q, "5B7FA8", "E0EEF6", "2C4264", "6CF0D8", { ears = "big", tail = "fluff", snout = "long", pattern = "stripes", w = 4.8 } },
	CloudYak = { Q, "D4DDF0", "FFFFFF", "6A7694", "7CC8FF", { ears = "side", horns = "bull", back = "clouds", legs = "hoof", snout = "cow", w = 6.4, h = 5.8, leg = 2.6, tail = "horse", hair = "FFFFFF" } },
	RainCrane = { B, "DCEBFA", "FFFFFF", "3E5C94", "4AA8FF", { leg = 5.4, neck = 4.4, beak = "long", w = 4.8, crest = "plume", wing = 5.4, sign = "gem" } },
	VoltclawBear = { Q, "3C4A78", "C8D4F2", "1E2748", "FFE14A", { ears = "round", tail = "stub", back = "bolts", w = 7, h = 6, leg = 2.8, legW = 2.8, pattern = "cracks", fangs = true, sign = "gem", sock = "FFD83A" } },
	StormhornRam = { Q, "5A6EA6", "F0F6FF", "28345E", "FFE650", { ears = "side", horns = "ram", horn = "FFD23C", back = "bolts", legs = "hoof", tail = "stub", mane = true, hair = "EAF2FF", saddle = true, w = 6, sign = "crown", snout = "cow" } },
	PhantomFox = { Q, "8C7CF0", "F4F0FF", "3C2E94", "7CFFE8", { ears = "pointy", tail = "fluff", pattern = "cracks", sign = "ring", collar = true, leg = 3.6, fringe = true } },
	-- Frost
	SnowdriftHare = { Q, "EAF4FC", "FFFFFF", "8CB4D8", "7CDCFF", { ears = "long", tail = "stub", h = 5, l = 6.8, leg = 2.4, cute = true, blush = true, whiskers = true } },
	FrostjawWolf = { Q, "A9C2DC", "FFFFFF", "4C6890", "6CE6FF", { ears = "pointy", tail = "fluff", snout = "long", fangs = true, back = "crystals" } },
	RimeGoose = { B, "F4FAFF", "FFFFFF", "7AA4CC", "6CDCFF", { neck = 3.4, beak = "duck", beakc = "FF9A3C", web = true, w = 6, back = "crystals", cute = true } },
	GlacierWalrus = { Q, "8CA6BE", "E8F4FC", "50687E", "7CE4FF", { legs = "flipper", ears = "none", horns = "tusk", tail = "fin", w = 7.4, h = 6, l = 9, leg = 1, back = "crystals", whiskers = true, cheeks = false } },
	SleetMarten = { Q, "7C6A8C", "FBF4FF", "443454", "9CE8FF", { ears = "round", tail = "fluff", w = 4.4, h = 3.6, l = 9.4, leg = 2, face = true, hw = 5.6, pattern = "cracks" } },
	HoarfrostOx = { Q, "7E98BC", "F6FBFF", "3C5478", "8CF0FF", { ears = "side", horns = "bull", horn = "DDF6FF", neon = true, back = "crystals", legs = "hoof", snout = "cow", w = 6.8, h = 5.8, leg = 2.8, tail = "thin", sign = "gem" } },
	SnowveilLeopard = { Q, "E6ECF6", "FFFFFF", "5E6E8E", "5CD8FF", { ears = "cat", tail = "fluff", pattern = "spots", whiskers = true, sign = "gem", collar = true } },
	AuroraReindeer = { Q, "A88468", "FFF8EE", "5C4030", "6CFFC4", { ears = "side", horns = "antler", horn = "F6EAD2", legs = "hoof", tail = "stub", leg = 4.6, neck = 1.6, saddle = true, accent2 = "C88CFF", sign = "none", mane = false, collar = true, nose = "FF4A5C" } },
	PermafrostMammoth = { Q, "6E88B4", "DDEBFA", "324A72", "6CF4FF", { ears = "fan", snout = "trunk", horns = "tusk", horn = "E8FAFF", back = "crystals", legs = "stub", w = 7.6, h = 7, l = 10, leg = 3.4, legW = 2.9, tail = "thin", sign = "ring", cheeks = false } },
	-- Cinder
	CoalPiglet = { Q, "4A4048", "C89A92", "2A2228", "FF8A2C", { ears = "pointy", snout = "pig", tail = "thin", legs = "hoof", leg = 1.8, l = 7, pattern = "cracks", cute = true, pink = "FF9E7C" } },
	FlameStoat = { Q, "F07A34", "FFF0D0", "8A3418", "FFD23C", { ears = "round", tail = "flame", w = 4.4, h = 3.6, l = 9.4, leg = 2, face = true, hw = 5.6, fire = "FF5A24" } },
	SunflareQuail = { B, "E89A44", "FFF2C8", "8C4A20", "FFE14A", { w = 6, crest = "plume", leg = 1.8, cute = true, neck = 0.6, tail = "none" } },
	SlagbackArmadillo = { Q, "B06C50", "F0C8A0", "4A3030", "FF7A24", { ears = "long", back = "plates", rock = "4E4046", snout = "long", tail = "club", leg = 1.8, bare = true, cheeks = false } },
	BrandBull = { Q, "9C3A2C", "F0B890", "4A1C1C", "FFB42C", { ears = "side", horns = "bull", horn = "3A2A2A", neon = true, snout = "cow", legs = "hoof", w = 6.6, h = 5.8, tail = "lion", pattern = "cracks", hair = "FF6A24", hairNeon = false } },
	KilnBeetle = { "bug", "5A3428", "F0C090", "2C1A18", "D8502C", { shell = true, horn = "beetle", accent2 = "FFC23C", eye = "FFD84A", sign = "none" } },
	SmokePanther = { Q, "3A3640", "9A94A8", "1C1A22", "FF6A2C", { ears = "cat", tail = "flame", pattern = "cracks", fangs = true, whiskers = true, sign = "gem", fire = "5A5466" } },
	FurnaceLion = { Q, "E8953C", "FFE8B8", "6A3018", "FFD23C", { ears = "round", mane = true, hair = "F04A1E", tail = "lion", back = "flames", sign = "crown", w = 6.2, h = 5.4, cheeks = false } },
	AshbornPhoenix = { B, "F0461E", "FFE27A", "7A1622", "FFC42C", { crest = "flame", tail = "flame", back = "flames", wing = 6.4, spread = 0.95, beak = "hook", sign = "ring", neck = 2.4, leg = 3 } },
	-- Hollow
	EchoBat = { B, "5E4A78", "D8C4EC", "2E2240", "C06CFF", { bat = true, crest = "ears", beak = "none", spread = 1, w = 4.8, leg = 1.4, tail = "none", es = 1.2, cute = true } },
	GloomSalamander = { L, "3E3A5C", "A89CD8", "201C38", "6CFFB0", { pattern = "spots", neon = true, cute = true, eye = "6CFFB0" } },
	BonehornElk = { Q, "7A6C64", "F6EEDC", "3A302C", "9CFF7C", { ears = "side", horns = "antler", horn = "F6EEDC", back = "bones", legs = "hoof", leg = 4.4, neck = 1.4, tail = "stub", snout = "long" } },
	TombScarab = { "bug", "3C4A5A", "D8C48C", "1E2630", "2FA89A", { shell = true, accent2 = "FFD24A", horn = "beetle", eye = "7CFFE0" } },
	GraveRaven = { B, "2C2838", "7C7494", "16131E", "8CFF6C", { beak = "hook", beakc = "4A4456", crest = "spike", back = "bones", wing = 5.2 } },
	StalagmiteLizard = { L, "7A7E9C", "D8DCEE", "3E4260", "B08CFF", { back = "crystals", neon = true, snout = "short", sign = "gem", w = 6 } },
	SilkwingMantis = { "bug", "5CAF7C", "E8F8DC", "2A6448", "C8F07C", { wings = "clear", claws = "scythe", up = 1.6, headUp = 2, accent2 = "F0FFB0", eye = "FF6CB4", wingc = "E8D8FF", sign = "gem" } },
	GlowcapOpossum = { Q, "B8B4C8", "FFFFFF", "5A5670", "7CFFD0", { ears = "round", tail = "thin", back = "mushrooms", face = true, snout = "long", nose = "FF9AB0", sign = "crown", whiskers = true, pink = "FFB0C0" } },
	NightmareStallion = { Q, "2C2440", "8C7CB8", "15101F", "FF3C7C", { ears = "pointy", tail = "horse", hair = "9C2CFF", hairNeon = true, crest = true, legs = "hoof", leg = 4.8, neck = 1.8, snout = "long", back = "flames", fire = "7A1CFF", sign = "ring", pattern = "cracks" } },
	-- Crystal
	OpalChameleon = { L, "7CD8C0", "FFE8F4", "4A7CC0", "FF9CE0", { tail = "curl", back = "sail", pattern = "stripes", cute = true, horns = "none" } },
	GeodePangolin = { Q, "9A88B0", "F0E4FA", "5C4A78", "C07CFF", { back = "plates", rock = "7C6C94", snout = "long", ears = "none", tail = "club", leg = 1.8, bare = true, cheeks = false } },
	SapphirePeacock = { B, "2C5CD8", "BFE4FF", "1A2F80", "3CE0D0", { tail = "fan", crest = "plume", accent2 = "FFE14A", neck = 2.6, leg = 3, eye = "FFE14A" } },
	ShardhornRhino = { Q, "8C94B4", "E4E8F8", "4C5476", "7CC4FF", { ears = "round", horns = "rhino", back = "crystals", legs = "stub", w = 7, h = 6, l = 9.4, leg = 2.4, legW = 2.7, bare = true, snout = "cow", tail = "thin", cheeks = false } },
	GlimmerFirefly = { "bug", "6A4CA8", "FFF0C0", "33205C", "FFF07C", { up = 3, wings = "clear", glow = true, cute = true, headc = "FF7CB0", wingc = "FFE0FA", sign = "gem", eye = "FFF07C" } },
	MirrorwingFalcon = { B, "C4D4EC", "FFFFFF", "5C7098", "7CE8FF", { beak = "hook", wing = 6, spread = 0.8, back = "crystals", sign = "gem" } },
	DiamondbackCobra = { "snake", "3CA8C8", "F0FCFF", "1C5474", "B8F4FF", { hood = true, back = "crystals", sign = "crown", eye = "FF5CA0" } },
	PrismUnicorn = { Q, "FFF6FF", "FFFFFF", "C8A8F0", "FF7CD0", { ears = "pointy", horns = "unicorn", tail = "horse", hair = "7CC8FF", crest = true, legs = "hoof", leg = 4.6, neck = 1.6, snout = "long", back = "crystals", accent2 = "7CFFD8", sign = "ring", eye = "7C6CFF", blush = true } },
	-- Ruin
	RelicIbis = { B, "F0E8D4", "FFFFFF", "2C2A38", "2FC4B4", { leg = 5, neck = 3.8, beak = "curve", beakc = "2C2A38", w = 4.6, headc = "2C2A38", back = "runes", eye = "FFD24A" } },
	DuneFennec = { Q, "EFC47E", "FFF6DE", "9A6A3A", "FFB02E", { ears = "big", tail = "fluff", l = 6.6, leg = 2.6, w = 4.6, cute = true, blush = true, collar = true, accent2 = "2FE0C8" } },
	IdolBaboon = { "ape", "8A7254", "F0D8A8", "4A3826", "FF6A3C", { mane = true, hair = "D8B070", bands = true, accent2 = "FFC83C", tail = "thin", eye = "FFD24A" } },
	RuneBuffalo = { Q, "6E5038", "E8CFA0", "3A281C", "4CF0D0", { ears = "side", horns = "bull", horn = "E8D8B0", neon = true, back = "runes", legs = "hoof", snout = "cow", w = 7, h = 6.2, leg = 2.6, tail = "lion", hair = "3A281C", sign = "gem" } },
	ObeliskCrocodile = { L, "7E9450", "EFE6B0", "44542E", "FFD24A", { snout = "croc", back = "runes", w = 6.2, l = 10, sign = "gem", eye = "FFD24A" } },
	OracleCat = { Q, "4A3C78", "F2E2C0", "2A2048", "FFD24A", { ears = "big", tail = "thin", w = 4.4, leg = 4, h = 4, bare = true, collar = true, accent2 = "4CF0E0", sign = "moon", whiskers = true, hw = 5.6, cheeks = false } },
	DuneScorpion = { "bug", "C8843C", "FFE8B0", "6A3E1C", "E8B03C", { sting = true, claws = "crab", accent2 = "4CF0D0", eye = "4CF0D0", sign = "crown", feelers = false } },
	SphinxLioness = { Q, "E6B866", "FFF4D4", "7A5428", "4CE8E0", { ears = "round", back = "runes", tail = "lion", hair = "3454B8", mane = true, w = 5.8, sign = "crown", collar = true, accent2 = "FFD24A", cheeks = false } },
	-- Eclipse
	UmbraGoose = { B, "3C3854", "B8B0DC", "1E1B30", "FFA83C", { neck = 3.4, beak = "duck", beakc = "FFA83C", web = true, w = 6, sign = "none", crest = "spike" } },
	SunspotCheetah = { Q, "FFB83C", "FFF2CC", "33241C", "FF6A2C", { ears = "round", tail = "thin", pattern = "spots", w = 4.6, h = 4.2, leg = 4.2, whiskers = true, collar = true, accent2 = "FFE14A" } },
	CoronaHawk = { B, "5A2C38", "FFD8A0", "2C1420", "FF9A2C", { beak = "hook", wing = 5.8, spread = 0.75, sign = "halo", accent2 = "FFE14A" } },
	PenumbraDeer = { Q, "4C4470", "E8DCFA", "28223E", "FFB03C", { ears = "side", horns = "antler", horn = "2E2848", legs = "hoof", leg = 4.4, neck = 1.4, tail = "stub", pattern = "spots", back = "stars", sign = "none", collar = true } },
	DarksideGorilla = { "ape", "33304A", "8C86B4", "17152A", "FF8A2C", { back = "crystals", accent2 = "FFD84A", bands = true, sign = "halo", eye = "FF8A2C" } },
	StarfallDove = { B, "F6F0FF", "FFFFFF", "9C8CD0", "FFD24A", { cute = true, back = "stars", wing = 5.6, spread = 0.7, leg = 1.8, sign = "ring", neck = 0.8, tail = "fan", accent2 = "FF9CE0", eye = "FF8AD0" } },
	DawnshieldElephant = { Q, "E0C8B8", "FFF8EC", "8C6C60", "FFA83C", { ears = "fan", snout = "trunk", horns = "tusk", horn = "FFF6E0", legs = "stub", w = 7.4, h = 6.8, l = 9.6, leg = 3.2, legW = 2.8, back = "runes", tail = "thin", sign = "crown", bare = true, cheeks = false, accent2 = "FFE14A" } },
	EclipseWolf = { Q, "2A2640", "B4A8E0", "121020", "FF7A1C", { ears = "pointy", tail = "fluff", snout = "long", fangs = true, pattern = "cracks", sign = "halo", accent2 = "FFE14A", collar = true, w = 5.8, h = 5 } },
	-- Moonfall
	MoonwatchMastiff = { Q, "6C7CA8", "E8EEFC", "37425F", "FFE9A0", { ears = "flop", tail = "thin", snout = "cow", w = 6.4, h = 5.4, fangs = true, collar = true, accent2 = "9CC8FF" } },
	CometJackrabbit = { Q, "7C9CE0", "FFFFFF", "3C4C90", "8CF0FF", { ears = "long", tail = "flame", fire = "4C7CFF", leg = 3.4, l = 7, pattern = "cracks" } },
	CrescentStork = { B, "F4F6FF", "FFFFFF", "3A4270", "FFE08C", { leg = 5.6, neck = 3.6, beak = "long", beakc = "FFC23C", w = 4.8, wing = 5.2, sign = "moon" } },
	MoonbeamCow = { Q, "F2F0FF", "FFFFFF", "4A4678", "FFE08C", { ears = "side", horns = "bull", horn = "FFE9B8", snout = "cow", legs = "hoof", pattern = "patches", tail = "lion", w = 6.2, h = 5.4, cute = true, blush = true, sign = "moon", pink = "FFC0CC" } },
	NebulaAlpaca = { Q, "B48CF0", "FFE4FA", "5C3C9C", "7CE8FF", { ears = "pointy", back = "wool", legs = "hoof", neck = 3.4, leg = 3.6, l = 6.8, tail = "stub", cute = true, blush = true, sign = "gem", bare = true } },
	MoonshadeTiger = { Q, "8CA0E0", "FFFFFF", "2A2E5C", "FFE68C", { ears = "round", pattern = "stripes", tail = "thin", fangs = true, whiskers = true, sign = "moon", collar = true, w = 6, h = 5.2, accent2 = "8CF0FF" } },
	StarhideBear = { Q, "2E3470", "9CB0F0", "161A40", "FFE68C", { ears = "round", tail = "stub", back = "stars", w = 7.4, h = 6.6, leg = 2.8, legW = 2.9, sign = "ring", collar = true, accent2 = "8CF0FF", fangs = true } },
	MoonmotherMoth = { "bug", "C8B8F4", "FFFFFF", "6C58A8", "FFD88C", { wings = "moth", fur = true, up = 3, cute = true, accent2 = "8CF0FF", sign = "moon", eye = "8CF0FF", headc = "F0E8FF" } },
	-- Harvesters
	SilverStag = { Q, "C8D0DE", "FFFFFF", "7A849C", "7CE0FF", { ears = "side", horns = "antler", horn = "E4EAF4", legs = "hoof", leg = 4.4, neck = 1.4, tail = "stub", collar = true } },
	OrbitBeaver = { Q, "A06C44", "F4DAB4", "5A3A26", "FFC23C", { ears = "round", tail = "fin", leg = 1.8, h = 5, l = 7, face = true, cute = true, blush = true, sign = "ring", fangs = true } },
	GildedIbex = { Q, "E8D2A0", "FFFBEA", "8C6A34", "FFC83C", { ears = "side", horns = "goat", horn = "FFC83C", legs = "hoof", tail = "stub", saddle = true, snout = "long", leg = 3.8 } },
	HarvestMoose = { Q, "7E5638", "E8CCA0", "44301F", "F0943C", { ears = "side", horns = "moose", horn = "D8B27C", legs = "hoof", snout = "cow", w = 6.2, h = 5.6, leg = 4.2, neck = 0.8, tail = "stub", saddle = true } },
	LanternRaccoon = { Q, "7C7C94", "ECECF6", "3A3A4C", "FFC23C", { ears = "round", tail = "fluff", mask = true, collar = true, sign = "candle", cute = true, whiskers = true } },
	SickleCrane = { B, "F4F6FF", "FFFFFF", "C83C44", "E8404A", { leg = 5.4, neck = 4.2, beak = "curve", beakc = "C8D0DE", w = 4.8, wing = 5.8, crest = "plume", sign = "gem" } },
	HoarderHamster = { Q, "F0B670", "FFF8E4", "B47A3C", "7CCB4E", { ears = "round", tail = "stub", leg = 1.4, h = 5.6, w = 6.2, l = 6.6, face = true, cute = true, blush = true, saddle = true, sign = "flower", head = 1.1 } },
	TwilightLemur = { Q, "8A74B8", "F2EAFF", "3E3060", "FFB84A", { ears = "tuft", tail = "fluff", mask = true, leg = 3.6, w = 4.4, sign = "gem", es = 1.3 } },
	GoldenfieldRetriever = { Q, "F2C45C", "FFF6DC", "A8742C", "FF7A3C", { ears = "flop", tail = "fluff", snout = "long", collar = true, sign = "crown", blush = true, back = "leaves" } },
	SunsackPelican = { B, "FFF4DC", "FFFFFF", "E0A858", "FFB43C", { beak = "pouch", beakc = "FF9A3C", web = true, w = 6, wing = 5.4, sign = "crown", neck = 2.2, cute = true, eye = "4AA6FF" } },
	ScythewingEagle = { B, "7E5A3A", "FFF6E8", "432E1E", "D8E4F4", { beak = "hook", headc = "FFF6E8", wing = 6.8, spread = 0.95, sign = "crown", eye = "FFC23C", back = "spikes" } },
	ThousandhandOctopus = { "octo", "E078B8", "FFE4F4", "8C3C74", "FFD24A", { accent2 = "D8E4F4", eye = "FFE14A" } },
	MidasOx = { Q, "FFC93C", "FFF6C8", "B07A14", "FF5C7C", { ears = "side", horns = "bull", horn = "FFF2B0", neon = true, legs = "hoof", snout = "cow", w = 7.2, h = 6.2, leg = 2.8, tail = "lion", hair = "FFE98C", back = "runes", sign = "ring" } },
	WorldrootElk = { Q, "6E9A5A", "EAF6CC", "3A5434", "B4FF7C", { ears = "side", horns = "antler", horn = "7E5A38", hornWood = true, legs = "hoof", leg = 4.8, neck = 1.8, tail = "horse", hair = "8CD858", back = "leaves", sign = "ring", collar = true } },
	CometmaneHorse = { Q, "5C7CE0", "F0F6FF", "28367C", "8CF0FF", { ears = "pointy", tail = "horse", hair = "BFF4FF", hairNeon = true, crest = true, legs = "hoof", leg = 4.8, neck = 1.8, snout = "long", back = "stars", sign = "ring" } },
}
-- a new pet model, about 10 studs tall, feet on the ground, looking to +Z
function M.Build(species, level, variant)
	local look = M.Looks[species] or M.Looks.DuskRabbit
	local m = PetKit.Build(species, look, level)
	if variant and variant ~= "Normal" then PetKit.Dress(m, variant) end
	return m
end
return M
