--!strict
-- Pictures and sounds of the fight (D-100), in one place so they can be swapped without touching
-- code. "" or a missing entry = CombatFx uses a Roblox built-in. Sounds come later (user,
-- 2026-12-19): put the asset ids in `ids`; one is picked at random each time.
export type Sound = { ids: { string }, volume: number, speed: number, pitchJump: number? }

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

local Sounds: { [string]: Sound } = {}

return { Textures = Textures, Sounds = Sounds }
