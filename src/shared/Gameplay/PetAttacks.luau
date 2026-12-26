--!strict
-- Fix plan section 2 (user, 2026-12-24): every Guardian and Raider has three attacks of its own, plus its
-- ultimate (Config.Combat.ultimates). Key 1 is quick and light, 2 is the pet's trick, 3 is strong.
-- Only data: the server runs a `kind` in Combat/PetStrikes, the screens draw it in
-- Combat/PetMoveLooks. A new attack of a kind that exists needs no new code.
--
-- Fair: all pets have the same budget per slot (BUDGET). What an attack does besides damage (hold, slow,
-- push, ...) costs a part of it (cost below); the rest becomes damage, a little more if it is slower or
-- harder to land. So nobody writes a damage number by hand, and rarity never makes an attack stronger here.
-- PROVISIONAL numbers.
local M = {}

export type Attack = {
	id: string, -- species .. slot, the `move` of its messages
	pet: string,
	slot: number,
	name: string,
	kind: string,
	says: string, -- at most 8 words
	prop: string, -- what is thrown, grows or flies (client FxProps), also its picture
	cooldown: number,
	windup: number, -- the enemy sees it coming this long
	busy: number, -- the pet can do nothing else this long
	reach: number, -- how far it gets, for a pet that fights by itself
	damage: number, -- all of its hits together, before the rarity bonus
	beats: number, -- hits, `gap` seconds apart
	budget: number, -- damage and effects in one number, for the test
	[string]: any,
}

M.COOLDOWN = { 4, 7.5, 11.5 } -- (D-150: a little more often and a little stronger than at first)
M.BUDGET = { 5.5, 7.5, 14 }
local WINDUP = { 0.35, 0.45, 0.7 }

-- What each kind is, before a pet changes it. ease: its damage counts this much (hard to land: more).
local KINDS: { [string]: { [string]: any } } = {
	-- close by
	bite = { ease = 1, range = 10, cone = 60 }, -- the pet jumps at the nearest enemy in front
	claw = { ease = 0.95, range = 10, cone = 55 }, -- everybody in a cone
	peck = { ease = 1, range = 11, cone = 40, beats = 2, gap = 0.2 }, -- fast hits; if the first is stopped it is over
	spin = { ease = 0.95, radius = 9 }, -- a circle around you
	roar = { ease = 0.9, range = 14, cone = 45, push = 8 }, -- a cone that throws back
	ambush = { ease = 0.95, windup = 0.45, range = 18, cone = 80, distance = 5, near = 9 }, -- you are behind them, then the pet strikes
	-- to a place
	pounce = { ease = 1.1, range = 22, radius = 5.5 }, -- where the enemy stood when it began
	charge = { ease = 1, distance = 26, speed = 60, half = 3 }, -- straight through, it cannot turn
	line = { ease = 1.05, distance = 30, speed = 70, half = 2.2, lanes = { 0 } }, -- things burst up along a line
	burrow = { ease = 1, windup = 1, range = 28, radius = 5.5, lock = 0.35 }, -- follows them, stops, bursts up
	dive = { ease = 1.05, windup = 1, range = 30, radius = 5.5, lock = 0.4 }, -- the same from above
	rain = { ease = 1.15, windup = 0.5, range = 34, radius = 4.5, beats = 3, gap = 0.45 }, -- one spot after the other
	-- from afar
	spit = { ease = 1, range = 32, speed = 60, radius = 1.6, shots = 1, spread = 10 }, -- flies; step aside
	ring = { ease = 1.05, distance = 18, speed = 26, jump = true }, -- grows along the ground
	orbit = { ease = 1.2, windup = 0.45, radius = 8, seconds = 3, beats = 3 }, -- circles you, hits who comes near
	cloud = { ease = 1.2, windup = 0.45, distance = 8, radius = 8, seconds = 4, beats = 3, slow = { 0.7, 0.6 } }, -- stays; slows and stings inside
	-- tricks
	hold = { ease = 1, windup = 0.35, range = 12, cone = 65, hold = 1, through = true },
	pull = { ease = 1, windup = 0.35, range = 20, cone = 35, to = 5 },
	ram = { ease = 1, range = 13, cone = 55, push = 24, through = true },
	shockwave = { ease = 1, radius = 13, slow = { 2, 0.5 }, jump = true },
	upheaval = { ease = 1, windup = 0.2, range = 18, cone = 60, seconds = 0.6, radius = 4.5, down = true },
	trap = { ease = 1, windup = 0.2, distance = 6, radius = 4, seconds = 6, hold = 1, through = true },
	interrupt = { ease = 1, windup = 0, radius = 16, seconds = 0.7 },
	guard = { ease = 1, windup = 0, seconds = 3, hits = 2 },
	barrier = { ease = 1, windup = 0.15, distance = 5, seconds = 3 },
	retreat = { ease = 1, windup = 0, distance = 16, cloudSeconds = 2.5, cloudRadius = 7 },
	slip = { ease = 1, windup = 0, range = 18, cone = 80, distance = 5 },
	leap = { ease = 1, windup = 0, seconds = 2, speedRatio = 1.3 },
	buff = { ease = 1, windup = 0, seconds = 4 },
	fade = { ease = 1, windup = 0, seconds = 1.5 },
	mark = { ease = 1, windup = 0, seconds = 6 },
}
-- These do no damage of their own.
local TRICKS: { [string]: number } = { interrupt = 6.5, guard = 0, barrier = 0, retreat = 6, slip = 6, leap = 3, buff = 6.5, fade = 0, mark = 6.5 }

-- What an attack does besides damage, in the same points as damage.
local function cost(a: any): number
	local c = TRICKS[a.kind] or 0
	if a.kind == "guard" then
		c += a.hits * 2.1 + a.seconds * 0.6 + (if a.throwBack then 3.2 else 0)
	elseif a.kind == "barrier" then
		c += a.seconds * 2
	elseif a.kind == "fade" then
		c += a.seconds * 3.4
	elseif a.kind == "leap" then
		c += a.seconds * (a.speedRatio - 1) * 5.5
	elseif a.kind == "pull" then
		c += 2.5
	end
	if a.hold then
		c += a.hold * 5.5
	end
	if a.stun then
		c += (a.stun - 0.2) * 5
	end
	if a.slow then
		c += a.slow[1] * (1 - a.slow[2]) * 3
	end
	if a.push then
		c += a.push * 0.1
	end
	if a.down then
		c += 3
	end
	if a.through and not a.hold then
		c += 1.5
	end
	if a.haste then
		c += a.haste[1] * (a.haste[2] - 1) * 5
	end
	return c
end

-- { name, kind, says, prop, what is different from its kind }
type Row = { any }
local ROWS: { [string]: { Row } } = {
	-- Meadow
	GravelHound = {
		{ "Pebble Snap", "bite", "Quick bite with stone teeth", "rock" },
		{ "Stone Jaw", "hold", "Bites and holds for 1 second", "rock" },
		{ "Rubble Rush", "charge", "Runs over everybody in its way", "rock", { down = true, half = 3.5 } },
	},
	AshCrow = {
		{ "Cinder Peck", "peck", "Two fast pecks", "flame", { range = 12 } },
		{ "Ash Veil", "retreat", "You jump back behind an ash cloud", "puff" },
		{ "Soot Feathers", "spit", "Throws three feathers in a fan", "feather", { shots = 3, spread = 13 } },
	},
	-- Dusk
	BurrHedgehog = {
		{ "Burr Flick", "spit", "Flicks one sharp burr", "quill", { speed = 75, radius = 1.4 } },
		{ "Curl Up", "guard", "The next hit bounces back", "quill", { seconds = 1.5, hits = 1, throwBack = 0.5, bounce = 12 } },
		{ "Needle Spin", "spin", "Rolls around you, needles out", "quill", { radius = 10 } },
	},
	SootWeasel = {
		{ "Smut Nip", "bite", "A nip, and it is gone", "flame", { windup = 0.25 } },
		{ "Chimney Skip", "leap", "New dodge, and you run faster", "flame" },
		{ "Flue Burst", "burrow", "Digs under them and bursts out", "puff" },
	},
	ShadeFerret = {
		{ "Dusk Scratch", "claw", "Two scratches from the shade", "claw", { beats = 2, gap = 0.22, cone = 45 } },
		{ "Behind You", "slip", "You stand behind the enemy", "claw" },
		{ "Shadow Bundle", "pounce", "Leaps on a spot. It slows", "puff", { slow = { 1.5, 0.5 } } },
	},
	CopperGoat = {
		{ "Penny Kick", "spit", "Kicks a big copper coin", "ore", { speed = 48, radius = 2.2 } },
		{ "Copper Butt", "ram", "A far push, through any block", "ore" },
		{ "Goat Bell", "ring", "A ringing wave. Jump over it!", "ore", { distance = 20, speed = 28 } },
	},
	ThornbackBoar = {
		{ "Tusk Hook", "claw", "Hooks them away with both tusks", "thorn", { cone = 45, push = 7, range = 9 } },
		{ "Bristle Back", "guard", "Two hits bounce off its back", "thorn", { seconds = 2.2, hits = 2, bounce = 8 } },
		{ "Bramble Trail", "line", "Thorns burst up in a line", "thorn", { distance = 32, speed = 60 } },
	},
	NightHeron = {
		{ "Reed Jab", "peck", "One long jab with the beak", "spear", { beats = 1, range = 14, cone = 25 } },
		{ "Fishing Line", "pull", "Pulls the enemy to you", "feather", { range = 22, cone = 30 } },
		{ "Stilt Dive", "dive", "Strikes from above, after its shadow", "spear", { radius = 5, down = true } },
	},
	-- Thicket
	BarkBadger = {
		{ "Bark Swipe", "claw", "One broad, heavy swipe", "claw", { cone = 70, windup = 0.42 } },
		{ "Root Grip", "hold", "Roots hold the enemy", "root", { range = 15, cone = 45, hold = 0.9 } },
		{ "Stump Drop", "pounce", "Drops on a spot like a tree", "slab", { radius = 6.5, down = true, windup = 0.8 } },
	},
	BriarViper = {
		{ "Thorn Spit", "spit", "Spits one fast thorn", "thorn", { speed = 85, radius = 1.3, range = 36 } },
		{ "Vine Tug", "pull", "A vine pulls them right here", "root", { range = 18, cone = 45, to = 4 } },
		{ "Coil Squeeze", "hold", "Coils around them and squeezes", "thorn", { windup = 0.6, hold = 1.1, range = 13 } },
	},
	RootbackTortoise = {
		{ "Shell Nudge", "ram", "A push with its shell", "slab", { range = 9, push = 10, windup = 0.4, through = false } },
		{ "Mossy Shelter", "guard", "Blocks the next two hits", "slab" },
		{ "Rolling Roots", "ring", "Roots grow outward. Jump!", "root", { distance = 16, speed = 20, slow = { 1.2, 0.5 } } },
	},
	NightwatchOwl = {
		{ "Silent Talon", "dive", "Lands on them without a sound", "claw", { windup = 0.6, radius = 3.5, lock = 0.3, range = 20 } },
		{ "Watch Call", "interrupt", "Stops an attack that is starting", "note" },
		{ "Feather Storm", "rain", "Feathers fall, spot after spot", "feather", { beats = 4, gap = 0.4, radius = 4 } },
	},
	WildcrownLynx = {
		{ "Crown Cut", "claw", "Three small cuts in a row", "claw", { beats = 3, gap = 0.16, cone = 40, windup = 0.3 } },
		{ "Wild Flare", "buff", "Your next hit breaks any block", "flame" },
		{ "Thicket Pounce", "pounce", "Pounces twice, on two spots", "rose", { beats = 2, gap = 0.6, radius = 5 } },
	},
	-- Tide
	BrookOtter = {
		{ "Shell Toss", "spit", "Throws its favourite shell", "pebble", { speed = 55, radius = 1.8, range = 28 } },
		{ "Stream Slide", "leap", "New dodge, and a longer run", "wave", { seconds = 2.6, speedRatio = 1.25 } },
		{ "River Roll", "charge", "Rolls out and comes back", "wave", { beats = 2, turn = "back", distance = 24, half = 2.6 } },
	},
	ShellguardCrab = {
		{ "Quick Pinch", "bite", "A quick, hard pinch", "pincer", { range = 9, stun = 0.4 } },
		{ "Shell Wall", "barrier", "A shell wall for 3 seconds", "slab" },
		{ "Claw Carousel", "spin", "Both claws sweep around you", "pincer", { radius = 11, windup = 0.8, push = 8 } },
	},
	RiptideEel = {
		{ "Static Nibble", "bite", "A bite with a small shock", "bolt", { stun = 0.45, windup = 0.4 } },
		{ "Tide Rope", "pull", "Water pulls them far to you", "wave", { range = 25, cone = 25, windup = 0.42 } },
		{ "Live Current", "line", "A current races along the ground", "bolt", { speed = 110, distance = 36, windup = 0.8, half = 1.8 } },
	},
	HarborSeal = {
		{ "Nose Ball", "spit", "Bounces a water ball at them", "drop", { speed = 38, radius = 2.6, push = 6 } },
		{ "Belly Flop", "shockwave", "A slowing splash. Jump over it!", "wave" },
		{ "Harbor Horn", "roar", "One loud honk throws them back", "note", { push = 16, range = 16 } },
	},
	StormtideGull = {
		{ "Snack Snatch", "peck", "Three greedy pecks", "feather", { beats = 3, gap = 0.16, range = 10 } },
		{ "Salt Wind", "buff", "Your next hit breaks any block", "twist", { seconds = 5 } },
		{ "Squall Drop", "dive", "Falls together with a wave", "wave", { radius = 7.5, windup = 1.1, lock = 0.5 } },
	},
	-- Storm
	HailHound = {
		{ "Hail Bite", "bite", "A cold bite that slows", "ice", { slow = { 1, 0.6 } } },
		{ "Frozen Bone", "trap", "A trap that holds for 1 second", "ice" },
		{ "Hailstones", "rain", "Hail falls, spot after spot", "ice", { beats = 5, gap = 0.3, radius = 3.8 } },
	},
	SquallJackal = {
		{ "Gust Fang", "bite", "Bites and blows them away", "twist", { push = 9 } },
		{ "Tailwind Turn", "slip", "Behind them, from farther away", "twist", { range = 21, cone = 60 } },
		{ "Howling Gale", "roar", "The wind throws everybody back", "twist", { push = 20, range = 18, cone = 35 } },
	},
	CloudYak = {
		{ "Cloud Bump", "ram", "A soft, wide bump", "puff", { range = 9, cone = 75, push = 9, through = false } },
		{ "Thunder Hoof", "shockwave", "A wide, slowing stamp. Jump!", "bolt", { radius = 15, windup = 0.55, slow = { 1.6, 0.5 } } },
		{ "Fog Bank", "cloud", "Slow, stinging fog in front", "puff", { radius = 9 } },
	},
	VoltclawBear = {
		{ "Spark Claws", "claw", "Two claws full of sparks", "bolt", { beats = 2, gap = 0.26, range = 11 } },
		{ "Ground Fault", "upheaval", "The ground jolts and trips them", "bolt" },
		{ "Thunder Paw", "pounce", "One heavy paw on a spot", "bolt", { radius = 7, down = true, windup = 0.9, range = 18 } },
	},
	StormhornRam = {
		{ "Static Horn", "charge", "A short, sparking dash", "bolt", { distance = 15, speed = 75, half = 2.4 } },
		{ "Storm Butt", "ram", "The farthest push of all", "bolt", { push = 30, windup = 0.55 } },
		{ "Lightning Rod", "rain", "Lightning strikes three times", "bolt", { beats = 3, gap = 0.55, radius = 5.5, windup = 0.6 } },
	},
	PhantomFox = {
		{ "Ghost Nip", "bite", "A ghost bites from far away", "puff", { range = 16, cone = 35 } },
		{ "Half Gone", "fade", "Hard to see for 2 seconds", "puff", { seconds = 1.9 } },
		{ "Fox Fires", "orbit", "Ghost fires circle around you", "flame", { radius = 7.5 } },
	},
	-- Frost
	FrostjawWolf = {
		{ "Ice Fang", "bite", "A long leap and a bite", "ice", { range = 13, cone = 45, windup = 0.42 } },
		{ "Frostlock", "hold", "Freezes them where they stand", "crystal", { range = 11, cone = 75, hold = 1, windup = 0.3 } },
		{ "Snow Plough", "charge", "A wide charge through the snow", "ice", { half = 5, distance = 24, speed = 50, windup = 0.8 } },
	},
	GlacierWalrus = {
		{ "Tusk Drop", "claw", "Both tusks come down", "ice", { cone = 32, range = 11, windup = 0.45 } },
		{ "Glacier Gate", "barrier", "An ice wall, a bit longer", "ice", { seconds = 3.3 } },
		{ "Blubber Slam", "shockwave", "A huge slam. Jump over it!", "ice", { radius = 16, down = true, slow = false, windup = 0.85 } },
	},
	SleetMarten = {
		{ "Sleet Spit", "spit", "Two small shards of ice", "ice", { shots = 2, spread = 7, speed = 70, radius = 1.3 } },
		{ "Whiteout", "fade", "Hard to see, and faster", "twist", { seconds = 1.3, haste = { 1.3, 1.3 } } },
		{ "Snow Tunnel", "burrow", "Tunnels and bursts up twice", "ice", { beats = 2, gap = 0.9, radius = 4.5, windup = 0.9 } },
	},
	SnowveilLeopard = {
		{ "Soft Paw", "claw", "A paw nobody hears coming", "claw", { windup = 0.25, cone = 48, range = 11 } },
		{ "Snow Step", "slip", "Behind them in one step", "ice", { distance = 4.5, range = 16, cone = 95 } },
		{ "Cliff Leap", "pounce", "A leap from very far away", "ice", { range = 36, radius = 5, windup = 0.95 } },
	},
	PermafrostMammoth = {
		{ "Trunk Slap", "claw", "A trunk sweeps from side to side", "ice", { cone = 85, range = 11, push = 6, windup = 0.45 } },
		{ "Ancient Tusks", "ram", "Wide tusks push them far away", "ice", { cone = 75, push = 25, range = 14 } },
		{ "Tundra Tremble", "ring", "Ice spreads outward. Jump!", "crystal", { distance = 24, speed = 24, slow = { 1, 0.5 }, windup = 0.8 } },
	},
	-- Cinder
	FlameStoat = {
		{ "Spark Tag", "spit", "The fastest spark there is", "flame", { speed = 100, radius = 1.2, range = 30, windup = 0.3 } },
		{ "Hot Feet", "leap", "New dodge, and a fast sprint", "flame", { seconds = 1.4, speedRatio = 1.45 } },
		{ "Fire Ribbon", "charge", "Fast and thin, there and back", "flame", { beats = 2, turn = "back", speed = 90, half = 2, distance = 30 } },
	},
	SlagbackArmadillo = {
		{ "Slag Bowl", "charge", "Rolls a short way, very hot", "ore", { distance = 18, speed = 50, half = 2.6, windup = 0.4 } },
		{ "Cooled Crust", "guard", "Blocks two hits, a bit longer", "ore", { seconds = 3.6 } },
		{ "Melt Pool", "cloud", "A hot pool that slows", "geyser", { radius = 7, seconds = 4.5, distance = 10 } },
	},
	BrandBull = {
		{ "Hot Horn", "claw", "Tosses them back with a horn", "flame", { cone = 38, push = 9, range = 10 } },
		{ "Stamped Earth", "upheaval", "A big crack that trips them", "slab", { radius = 5.5, seconds = 0.75 } },
		{ "Red Rush", "charge", "The longest charge. Step aside!", "flame", { distance = 42, half = 4, down = true, windup = 0.85, speed = 65 } },
	},
	SmokePanther = {
		{ "Ember Claw", "claw", "One deep, glowing cut", "flame", { cone = 40, range = 12, windup = 0.38 } },
		{ "Smoke Coat", "fade", "Smoke hides you for a while", "puff", { seconds = 1.8 } },
		{ "Ash Ambush", "ambush", "You both strike from behind", "claw" },
	},
	FurnaceLion = {
		{ "Furnace Breath", "roar", "A short breath of fire", "flame", { range = 12, cone = 32, push = false } },
		{ "King's Word", "interrupt", "Stops every attack around you", "flame", { radius = 19, seconds = 0.6 } },
		{ "Burning Mane", "orbit", "A ring of fire around you", "geyser", { radius = 9, seconds = 2.4, beats = 2 } },
	},
	-- Hollow
	EchoBat = {
		{ "Echo Ping", "spit", "A round of sound flies fast", "note", { speed = 80, radius = 2.2, range = 26 } },
		{ "Night Frequency", "buff", "Your next hit breaks any block", "note" },
		{ "Echo Chamber", "ring", "Two rings of sound. Jump twice!", "note", { beats = 2, gap = 0.65, distance = 17, speed = 26 } },
	},
	BonehornElk = {
		{ "Antler Rake", "claw", "Wide antlers rake the front", "antler", { cone = 78, range = 10, windup = 0.4 } },
		{ "Hollow Charge", "ram", "Pushes them from farther away", "antler", { range = 17, cone = 40, push = 22 } },
		{ "Bone Garden", "line", "Bones grow in three rows", "spire", { lanes = { -7, 0, 7 }, distance = 26, speed = 55 } },
	},
	GraveRaven = {
		{ "Grave Peck", "peck", "Two pecks that slow", "feather", { slow = { 0.8, 0.6 }, gap = 0.26 } },
		{ "Crypt Dust", "retreat", "Back, and a bigger dark cloud", "puff", { distance = 13, cloudRadius = 9, cloudSeconds = 3 } },
		{ "Black Boomerang", "spit", "One feather flies out and back", "feather", { back = true, speed = 52, radius = 2.2, range = 28 } },
	},
	StalagmiteLizard = {
		{ "Rock Tongue", "bite", "A very long, hard tongue", "spire", { range = 18, cone = 24, windup = 0.42 } },
		{ "Stone Fence", "barrier", "Stone teeth stand up in front", "spire", { distance = 7 } },
		{ "Drip Stones", "rain", "Three big stones drop", "spire", { radius = 6, gap = 0.6, windup = 0.65 } },
	},
	SilkwingMantis = {
		{ "Scythe Cut", "claw", "One clean, long cut", "moon", { range = 13, cone = 36 } },
		{ "Silk Snare", "trap", "A wide web, thrown farther", "web", { distance = 10, radius = 5, hold = 0.9 } },
		{ "Hundred Cuts", "peck", "Six fast cuts. Block the first!", "claw", { beats = 6, gap = 0.14, windup = 0.6, range = 12 } },
	},
	NightmareStallion = {
		{ "Cold Hoof", "bite", "A kick that throws them back", "print", { push = 12, windup = 0.4, cone = 50 } },
		{ "Bad Omen", "mark", "Your next last hit does more", "moon" },
		{ "Midnight Gallop", "charge", "Gallops at them two times", "flame", { beats = 2, turn = "aim", distance = 32, speed = 85, half = 3, gap = 0.4 } },
	},
	-- Crystal
	OpalChameleon = {
		{ "Sticky Lick", "pull", "The tongue pulls them a little", "drop", { range = 13, cone = 30, to = 7, windup = 0.3 } },
		{ "Blend In", "fade", "Your colours melt away", "crystal", { seconds = 1.7 } },
		{ "Rainbow Spit", "spit", "Five colours in a wide fan", "crystal", { shots = 5, spread = 13, range = 26, speed = 50 } },
	},
	GeodePangolin = {
		{ "Crystal Flip", "spit", "Flips a big, slow crystal", "crystal", { speed = 42, radius = 2.4, range = 26, windup = 0.38 } },
		{ "Geode Shell", "guard", "Three hits, but only a moment", "crystal", { hits = 3, seconds = 1.2 } },
		{ "Rolling Geode", "charge", "Rolls through and slows", "crystal", { slow = { 1.5, 0.5 }, half = 3.4, distance = 28, speed = 55 } },
	},
	ShardhornRhino = {
		{ "Horn Poke", "bite", "A short poke that pushes", "crystal", { push = 6, range = 9, windup = 0.3 } },
		{ "Shard Ram", "ram", "A heavy push with crystals", "crystal", { push = 27, range = 12, windup = 0.5, cone = 45 } },
		{ "Crystal Rows", "line", "Two rows of crystals burst up", "crystal", { lanes = { -3.2, 3.2 }, half = 2.6, distance = 34 } },
	},
	MirrorwingFalcon = {
		{ "Glint Dive", "dive", "A flash, and it is there", "diamond", { windup = 0.7, radius = 4.2, lock = 0.3, range = 26 } },
		{ "Glass Cry", "interrupt", "Stops an attack close to you", "diamond", { radius = 13, seconds = 0.9 } },
		{ "Mirror Wings", "spit", "Two glass wings, out and back", "mirror", { back = true, shots = 2, spread = 26, speed = 56, range = 24, radius = 2 } },
	},
	DiamondbackCobra = {
		{ "Diamond Fang", "bite", "Goes right through a block", "diamond", { through = true, windup = 0.42 } },
		{ "Hypno Sway", "pull", "They come closer, and slowly", "diamond", { range = 17, cone = 50, slow = { 1, 0.6 } } },
		{ "Venom Fan", "spit", "Three slowing drops", "drop", { shots = 3, spread = 17, slow = { 1.5, 0.55 }, speed = 46, range = 27 } },
	},
	-- Ruin
	DuneFennec = {
		{ "Sand Kick", "roar", "Sand in their eyes slows them", "twist", { range = 11, cone = 45, push = false, slow = { 0.8, 0.6 } } },
		{ "Mirage Dash", "leap", "New dodge, and a long sprint", "twist", { seconds = 2.2, speedRatio = 1.27 } },
		{ "Sand Swim", "burrow", "Swims far through the sand", "twist", { range = 36, radius = 5, windup = 1.15, push = 8 } },
	},
	IdolBaboon = {
		{ "Fruit Throw", "spit", "Throws one very ripe fruit", "rose", { speed = 50, radius = 2, range = 34, stun = 0.35 } },
		{ "Golden Mark", "mark", "Your next last hit does more", "glyph", { seconds = 7 } },
		{ "Drum Stomp", "shockwave", "Two drum beats. Jump twice!", "drum", { beats = 2, gap = 0.75, radius = 12, slow = { 1, 0.6 } } },
	},
	ObeliskCrocodile = {
		{ "River Snap", "bite", "Slow, but a very big bite", "jaw", { windup = 0.5, range = 11, cone = 70 } },
		{ "Obelisk Row", "barrier", "Old stones stand in front", "glyph", { seconds = 2.8, distance = 4 } },
		{ "Barrel Roll", "hold", "Grabs, rolls and throws them", "jaw", { windup = 0.7, hold = 0.8, range = 11, push = 14 } },
	},
	DuneScorpion = {
		{ "Tail Tap", "peck", "The tail reaches over and stings", "sting", { beats = 1, range = 16, cone = 28, slow = { 0.8, 0.6 }, windup = 0.42 } },
		{ "Pincer Pull", "pull", "Two pincers drag them closer", "pincer", { range = 15, cone = 60, stun = 0.4 } },
		{ "Buried Stings", "rain", "Stings shoot up under them", "sting", { beats = 6, gap = 0.26, radius = 3.4 } },
	},
	SphinxLioness = {
		{ "Riddle Paw", "claw", "A calm paw with a sign", "glyph", { cone = 60, range = 12, windup = 0.4 } },
		{ "Stone Stare", "hold", "One look turns them to stone", "glyph", { range = 20, cone = 26, hold = 0.85, windup = 0.5 } },
		{ "Rune Circle", "spin", "Signs light up, then burst", "glyph", { radius = 13, windup = 0.95, down = true } },
	},
	-- Eclipse
	SunspotCheetah = {
		{ "Sprint Nip", "charge", "Too fast to see", "flame", { distance = 20, speed = 115, half = 2, windup = 0.3 } },
		{ "Heat Haze", "slip", "Behind them in hot air", "flame", { range = 19, cone = 70, distance = 5.5 } },
		{ "Triple Dash", "charge", "Three dashes, each at them", "print", { beats = 3, turn = "aim", distance = 22, speed = 95, half = 2.4, gap = 0.32 } },
	},
	CoronaHawk = {
		{ "Sun Talon", "claw", "A burning talon, far in front", "flame", { range = 14, cone = 30, windup = 0.33 } },
		{ "Corona Cry", "interrupt", "Stops attacks far around you", "star", { radius = 22, seconds = 0.5 } },
		{ "Solar Drop", "dive", "The biggest dive. Get out!", "geyser", { radius = 9, windup = 1.3, lock = 0.55, down = true } },
	},
	DarksideGorilla = {
		{ "Moon Knuckle", "bite", "One heavy, slow punch", "rock", { windup = 0.5, push = 9, range = 9 } },
		{ "Crater Fist", "upheaval", "The ground jumps at them fast", "rock", { seconds = 0.45, radius = 3.8, range = 15 } },
		{ "Rock Hurl", "spit", "A rock as big as itself", "rock", { speed = 42, radius = 3.4, down = true, windup = 0.85, range = 34 } },
	},
	DawnshieldElephant = {
		{ "Dawn Splash", "roar", "Sprays them back with water", "drop", { range = 13, cone = 28, push = 10 } },
		{ "Morning Shield", "guard", "One hit bounces, very far", "star", { hits = 1, seconds = 1.3, throwBack = 0.5, bounce = 20 } },
		{ "Sunrise Stomp", "shockwave", "Light throws everybody down. Jump!", "star", { radius = 17, down = true, slow = false, windup = 0.95 } },
	},
	EclipseWolf = {
		{ "Umbra Bite", "bite", "The fastest bite of all", "moon", { windup = 0.22, range = 11 } },
		{ "Black Sun", "mark", "Your next last hit does more", "star" },
		{ "Shadow Hunt", "ambush", "From behind, and they fall", "moon", { down = true, windup = 0.55, range = 22, cone = 60 } },
	},
	-- Moonfall
	MoonwatchMastiff = {
		{ "Watchdog Bark", "roar", "One bark stops them short", "note", { range = 11, cone = 60, push = false, stun = 0.45 } },
		{ "Moon Leash", "trap", "A long trap that waits longer", "moon", { distance = 8, radius = 3.6, seconds = 8 } },
		{ "Night Patrol", "orbit", "Runs around you and bites", "print", { radius = 9.5, seconds = 4, beats = 4 } },
	},
	CometJackrabbit = {
		{ "Star Kick", "bite", "Kicks them a long way", "star", { push = 14, windup = 0.38, range = 11 } },
		{ "Comet Hop", "leap", "New dodge, and a jump start", "star", { seconds = 1.1, speedRatio = 1.55 } },
		{ "Meteor Hops", "pounce", "Three hops, three small craters", "star", { beats = 3, gap = 0.5, radius = 4.4, range = 26 } },
	},
	CrescentStork = {
		{ "Crescent Throw", "spit", "A small moon, out and back", "moon", { back = true, speed = 60, radius = 1.8, range = 22 } },
		{ "Stilt Stamp", "shockwave", "A quick, small stamp. Jump!", "moon", { radius = 11, windup = 0.35, slow = { 1.8, 0.45 } } },
		{ "Long Moon", "claw", "One huge, wide sweep", "moon", { range = 17, cone = 75, windup = 0.9 } },
	},
	MoonshadeTiger = {
		{ "Tide Claw", "claw", "Two slow, wide claws", "moon", { beats = 2, gap = 0.34, cone = 65, range = 11 } },
		{ "Tiger's Eye", "mark", "A mark that stays longer", "claw", { seconds = 8 } },
		{ "Moonlit Pounce", "pounce", "Lands far away and pushes", "moon", { range = 30, radius = 6.5, push = 12, windup = 0.85 } },
	},
	StarhideBear = {
		{ "Star Swat", "claw", "A swat full of stars", "star", { push = 10, cone = 58, range = 11, windup = 0.42 } },
		{ "Sky Stamp", "shockwave", "Pulls them in and slows", "star", { radius = 16, inward = 8, slow = { 1.4, 0.5 }, windup = 0.5 } },
		{ "Falling Stars", "rain", "Stars fall, faster and faster", "star", { beats = 5, gap = 0.36, radius = 5, windup = 0.7 } },
	},
}

local function reachOf(a: any): number
	if a.kind == "spin" or a.kind == "shockwave" or a.kind == "orbit" or a.kind == "interrupt" then
		return a.radius
	elseif a.kind == "ring" or a.kind == "charge" or a.kind == "line" then
		return a.distance
	elseif a.kind == "cloud" or a.kind == "trap" then
		return a.distance + a.radius
	end
	return a.range or 12
end
local function busyOf(a: any): number
	local active = (a.beats - 1) * (a.gap or 0)
	if a.kind == "charge" then
		active = a.beats * a.distance / a.speed + (a.beats - 1) * (a.gap or 0.2)
	elseif a.kind == "orbit" then
		active = 0.3
	end
	return a.windup + active + 0.3
end

M.list = {} :: { [string]: Attack }
M.of = {} :: { [string]: { string } } -- species -> its three ids, in the order of the keys
M.names = {} :: { string } -- the species that have attacks
for species, rows in pairs(ROWS) do
	M.of[species] = {}
	table.insert(M.names, species)
	for slot, row in ipairs(rows) do
		local base = KINDS[row[2]]
		local a: { [string]: any } = { id = species .. slot, pet = species, slot = slot, name = row[1], kind = row[2], says = row[3], prop = row[4], cooldown = M.COOLDOWN[slot], beats = 1 }
		for k, v in pairs(base) do
			a[k] = v
		end
		local usual: number = base.windup or WINDUP[slot]
		a.windup = usual
		for k, v in pairs(row[5] or {}) do
			a[k] = if v == false then nil else v
		end
		if (a.back or a.beats > 1) and not a.gap then
			a.gap = 0.2
		end
		local ease = base.ease * (1 + (a.windup - usual) * 0.5)
		if (a.shots or 1) > 1 and not a.back then
			ease *= 0.85 -- a fan is easy to land, and one of them is enough
		end
		local c = cost(a)
		a.damage = 0
		if not TRICKS[a.kind] then
			a.damage = math.max(0, math.floor((M.BUDGET[slot] - c) * ease * 2 + 0.5) / 2)
			if a.damage < 1.5 then
				a.damage = 0
			end
		end
		a.budget = c + a.damage / ease
		a.busy = busyOf(a)
		a.reach = reachOf(a)
		M.list[a.id] = a :: any
		M.of[species][slot] = a.id
	end
end
table.sort(M.names)

return M
