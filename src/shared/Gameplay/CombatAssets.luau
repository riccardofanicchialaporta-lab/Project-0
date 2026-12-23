--!strict
-- Pictures and sounds of the fight (D-100), in one place so they can be swapped without touching
-- code. "" or a missing entry = CombatFx uses a Roblox built-in. Sounds (D-131): one of `ids` is picked at
-- random; `from` skips silence at the start. All are Pro Sound Effects or Roblox: licensed for every game.
export type Sound = { ids: { string }, volume: number, speed: number, pitchJump: number?, from: number?, own: { string }?, ownVolume: number? }

local function S(volume: number, speed: number, from: number?, ...: number): Sound
	local ids = {}
	for _, id in ipairs({ ... }) do
		table.insert(ids, "rbxassetid://" .. id)
	end
	return { ids = ids, volume = volume, speed = speed, from = from }
end

local Textures: { [string]: string } = {
	glow = "",
	star = "",
	streak = "",
	ring = "",
	crack = "",
	petal = "",
	smoke = "",
	slash = "",
	speedline = "",
	moon = "",
	shard = "",
}

local Sounds: { [string]: Sound } = {
	swing = S(0.32, 1.15, nil, 15675028888, 15675012262),
	swingHeavy = S(0.4, 0.95, nil, 9120729007, 9120728815),
	hit1 = S(0.6, 1.15, nil, 9113484620, 9113502506),
	hit2 = S(0.65, 1.05, nil, 9113502506, 9113484620),
	hit3 = S(0.4, 1.1, nil, 9117969687),
	finisher = S(0.45, 1, nil, 9117969717),
	uppercut = S(0.42, 1.2, nil, 9117969717),
	downslam = S(0.8, 0.95, nil, 9113535217, 9113535048),
	bloom = S(0.5, 1.25, nil, 9125484367),
	bloomReady = S(0.5, 1.2, nil, 9126163252),
	block = S(0.9, 0.9, nil, 9120917813, 9120917438),
	perfect = S(0.3, 1.25, nil, 9119072660, 9119072674),
	guardBreak = S(0.7, 1.05, 0.08, 9114855870),
	wall = S(0.65, 0.9, nil, 9113535048),
	land = S(0.4, 1.05, nil, 9113480915),
	skid = S(0.3, 1.35, 0.2, 9114658416),
	ko = S(0.6, 0.85, nil, 9125484367),
	getup = S(0.22, 0.85, nil, 15674975792),
	petMove = S(0.8, 1.15, nil, 9114446852),
	moonbond = S(0.55, 1, nil, 9119447936),
	ultCharge = S(0.5, 0.9, nil, 9125805579),
	ultimate = S(0.6, 1, nil, 9125484367),
	warn = S(0.5, 1.5, nil, 9126073001),
}

-- Our own pieces (shared SoundSheet): played instead as soon as that file is uploaded.
for name, own in pairs({
	swing = { 0.4, "swingA", "swingB" }, swingHeavy = { 0.5, "swingBig" }, hit1 = { 0.7, "hitA", "hitB" }, hit2 = { 0.75, "hitB", "hitA" },
	hit3 = { 0.85, "hitC" }, finisher = { 1, "finisher" }, uppercut = { 0.95, "finisher" }, downslam = { 1, "wall" }, bloom = { 1, "punchMega" },
	bloomReady = { 0.4, "ready" }, block = { 0.7, "block" }, perfect = { 0.65, "parry" }, guardBreak = { 0.85, "guardBreak" }, wall = { 0.8, "wall" },
	land = { 0.45, "land" }, skid = { 0.3, "skid" }, ko = { 1, "ko" }, getup = { 0.25, "getUp" }, petMove = { 0.55, "petMove" }, moonbond = { 0.55, "ward" },
	ultCharge = { 0.6, "charge" }, ultimate = { 1, "ultimate" }, warn = { 0.5, "warn" },
}) do
	local s = Sounds[name]
	s.ownVolume = own[1] :: any
	local list: { string } = {}
	for i = 2, #own do
		table.insert(list, own[i] :: any)
	end
	s.own = list
end

-- The element of an ultimate (client UltLooks.Element). Only in our own file: silent until it is uploaded.
for _, name in ipairs({ "elStone", "elWater", "elIce", "elFire", "elThunder", "elWind", "elMoon", "elDark" }) do
	Sounds[name] = { ids = {}, volume = 0.6, speed = 1, own = { name }, ownVolume = 0.75 }
end

return { Textures = Textures, Sounds = Sounds }
