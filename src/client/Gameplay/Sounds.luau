--!strict
-- D-131: the game's sound effects in one list. Few, and only where they make a moment better: planting,
-- pulling, Coins, a Level, hatching, a round, a win. Fighting sounds are in shared CombatAssets.
-- Our own sounds are pieces of one file (shared SoundSheet). Until that file is uploaded (id = 0) the
-- licensed library sounds in `ids` play. Every sound of the library may be used in every game.
--   Sounds.Play("bell", 1.2, 0.5) -- name, speed (pitch), how loud (1 = as usual, for `own`; or the volume of ids)
-- own: pieces of our file, one is picked each time. ids: library sounds. also: library sounds played with it.
-- from: seconds of silence to skip. gap: at most once in so many seconds. spread: a little other pitch each time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local Sheet = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("SoundSheet")) :: any

type Def = { own: { string }?, ownVolume: number?, ids: { number }?, volume: number, from: number?, gap: number?, spread: number?, also: { { any } }? }
local M = {}

M.List = {
	-- farm
	plant = { own = { "plant" }, ownVolume = 0.55, ids = { 9118598279, 9118598469, 9118598470 }, volume = 0.5, spread = 0.12 },
	pull = { own = { "tug" }, ownVolume = 0.5, ids = { 9114658416 }, volume = 0.35, from = 0.2, spread = 0.08 },
	harvest = { own = { "pop" }, ownVolume = 0.5, ids = { 9117848644 }, volume = 0.35, from = 0.08, spread = 0.12, gap = 0.1 },
	perfect = { own = { "perfect" }, ownVolume = 0.55, ids = { 9126163252 }, volume = 0.9 },
	coins = { own = { "coin" }, ownVolume = 0.35, ids = { 9113849651 }, volume = 0.32, spread = 0.06, gap = 0.6 },
	sale = { own = { "coins" }, ownVolume = 0.5, ids = { 9113849651 }, volume = 0.4, gap = 0.6 },
	cash = { own = { "buy" }, ownVolume = 0.45, ids = { 9113728625 }, volume = 0.4, gap = 0.2 },
	levelUp = { own = { "levelUp" }, ownVolume = 0.65, ids = { 9116395085 }, volume = 0.7, gap = 3 },
	field = { own = { "field" }, ownVolume = 0.7, volume = 0.5, gap = 1, also = { { "firework", 1, 0.4 }, { "sparkle" } } },
	alarm = { own = { "alarm" }, ownVolume = 0.6, volume = 0.5, gap = 3, also = { { "bell", 0.8, 0.6 } } },
	ward = { own = { "ward" }, ownVolume = 0.5, volume = 0.5, gap = 1, also = { { "chime", 0.8, 0.6 } } },
	steal = { own = { "steal" }, ownVolume = 0.5, volume = 0.5, gap = 0.5, also = { { "swing", 1.2, 0.4 } } },
	-- fights: the frame around them
	count = { own = { "count" }, ownVolume = 0.6, ids = { 9120917438 }, volume = 0.8 },
	round = { own = { "fight" }, ownVolume = 0.65, ids = { 9114630843 }, volume = 0.55, from = 0.18, gap = 1 },
	roundWon = { own = { "roundWon" }, ownVolume = 0.6, volume = 0.5, gap = 1, also = { { "chime" } } },
	win = { own = { "win" }, ownVolume = 0.7, ids = { 9116395085 }, volume = 0.8, gap = 2 },
	lose = { own = { "lose" }, ownVolume = 0.5, ids = { 9125647212 }, volume = 0.45, gap = 2 },
	cheer = { ids = { 9120974378 }, volume = 0.5, from = 0.7, gap = 3 },
	-- hatching, moment by moment
	eggFall = { own = { "flyUp" }, ownVolume = 0.35, volume = 0.6, also = { { "fall", 0.8 } } },
	eggLand = { own = { "eggLand" }, ownVolume = 0.9, volume = 0.6, also = { { "boom", 1.1 }, { "rock", 0.8 } } },
	punchAir = { own = { "punchAir" }, ownVolume = 0.45, volume = 0.6, also = { { "swing" } } },
	punchHit = { own = { "punchHit" }, ownVolume = 0.75, volume = 0.6, also = { { "hit" } } },
	punchMega = { own = { "punchMega" }, ownVolume = 0.9, volume = 0.6, also = { { "hit", 0.8 }, { "boom", 1.3, 0.4 } } },
	crack = { own = { "crackA", "crackB", "crackC" }, ownVolume = 0.6, ids = { 9113959343, 9113958797, 9113959071 }, volume = 0.45, spread = 0.05, gap = 0.13 },
	note = { own = { "star" }, ownVolume = 0.35, ids = { 9126073001 }, volume = 0.5 },
	lucky = { own = { "lucky" }, ownVolume = 0.7, volume = 0.6, also = { { "chime", 1.25 }, { "boom", 1.4, 0.4 } } },
	tension = { own = { "tension" }, ownVolume = 0.6, volume = 0.6, also = { { "rumble", 1.2 } } },
	burst = { own = { "burst" }, ownVolume = 0.95, volume = 0.6, also = { { "boom" }, { "crack", 0.7 } } },
	tick = { own = { "tick" }, ownVolume = 0.35, ids = { 9126073001 }, volume = 0.16, gap = 0.1 },
	step = { own = { "reveal3" }, ownVolume = 0.45, volume = 0.6, also = { { "chime", 1 }, { "boom", 1.4, 0.3 } } },
	breath = { own = { "charge" }, ownVolume = 0.45, volume = 0.6, also = { { "rise", 1.1 } } },
	reveal1 = { own = { "reveal1" }, ownVolume = 0.6, volume = 0.6, also = { { "chime" }, { "boom", 1.3, 0.4 }, { "sparkle" } } },
	reveal2 = { own = { "reveal2" }, ownVolume = 0.65, volume = 0.6, also = { { "chime" }, { "boom", 1.3, 0.4 }, { "sparkle" } } },
	reveal3 = { own = { "reveal3" }, ownVolume = 0.7, volume = 0.6, also = { { "chime" }, { "boom", 1.2, 0.5 }, { "sparkle" } } },
	reveal4 = { own = { "reveal4" }, ownVolume = 0.8, volume = 0.6, also = { { "chime" }, { "boom", 0.9, 0.9 } } },
	reveal5 = { own = { "reveal5" }, ownVolume = 0.9, volume = 0.6, also = { { "chime" }, { "boom", 0.9, 0.9 } } },
	reveal6 = { own = { "reveal6" }, ownVolume = 1, volume = 0.6, also = { { "chime" }, { "boom", 0.8, 0.9 } } },
	keep = { own = { "keep" }, ownVolume = 0.5, volume = 0.6, also = { { "sparkle", 1.2, 0.3 } } },
	-- general
	bell = { own = { "star" }, ownVolume = 0.4, ids = { 9126073001 }, volume = 0.5 },
	sparkle = { own = { "ready" }, ownVolume = 0.45, ids = { 9119447936 }, volume = 0.6 },
	chime = { own = { "roundWon" }, ownVolume = 0.5, ids = { 9116395085 }, volume = 0.8 },
	happy = { own = { "levelUp" }, ownVolume = 0.6, ids = { 9119447936 }, volume = 0.6, gap = 1 }, -- (never a music piece: user, 2026-12-23)
	swing = { ids = { 9120728815 }, volume = 0.6 },
	hit = { ids = { 9113502506 }, volume = 0.9 },
	crack1 = { own = { "crackA" }, ownVolume = 0.6, ids = { 9113959343 }, volume = 0.8 },
	crack2 = { own = { "crackB" }, ownVolume = 0.6, ids = { 9113958797 }, volume = 0.8 },
	rock = { ids = { 9119050283 }, volume = 0.8 },
	boom = { ids = { 9125404320 }, volume = 0.9 },
	rise = { ids = { 9125805579 }, volume = 0.7 },
	fall = { ids = { 9125647212 }, volume = 0.6 },
	rumble = { ids = { 9118748998 }, volume = 0.7 },
	firework = { ids = { 9114447104 }, volume = 0.5 },
	-- menus: only real presses, very soft
	click = { own = { "click" }, ownVolume = 0.25, ids = { 15675059323 }, volume = 0.22, gap = 0.05 },
	pop = { own = { "open" }, ownVolume = 0.35, ids = { 15675055424 }, volume = 0.35, gap = 0.03 },
	lesson = { own = { "lesson" }, ownVolume = 0.5, ids = { 9126161628 }, volume = 0.55, gap = 1 },
	deny = { own = { "deny" }, ownVolume = 0.4, volume = 0.3, gap = 0.3, also = { { "click", 0.7 } } },
} :: { [string]: Def }

local last: { [string]: number } = {}

local function finish(s: Sound)
	s.Parent = SoundService -- ClientSettings puts it in the effects group (the player's volume)
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
	task.delay(9, function()
		s:Destroy()
	end)
end

function M.Play(name: string, speed: number?, volume: number?): Sound?
	local def = M.List[name]
	local now = os.clock()
	if not def or now - (last[name] or -99) < (def.gap or 0) then
		return nil
	end
	last[name] = now
	local pitch = (speed or 1) * (1 + (math.random() * 2 - 1) * (def.spread or 0))
	local s = Instance.new("Sound")
	s.Name = "NG_" .. name
	s.PlaybackSpeed = pitch
	local region = def.own and Sheet.id > 0 and Sheet.regions[def.own[math.random(1, #def.own)]]
	if region then
		s.SoundId = "rbxassetid://" .. Sheet.id
		s.PlaybackRegionsEnabled = true
		s.PlaybackRegion = NumberRange.new(region[1], region[2])
		-- `volume` was written for the library sound: keep the same share of the usual loudness
		s.Volume = (def.ownVolume or 0.5) * (if volume and def.ids then math.clamp(volume / def.volume, 0, 1.5) else (volume or 1))
		finish(s)
		return s
	end
	-- (a pitch made for the length of our own piece would make a library sound squeak)
	local calm = math.clamp(speed or 1, 0.75, 1.3)
	for _, extra in ipairs(def.also or {}) do
		M.Play(extra[1], (extra[2] or 1) * calm, extra[3])
	end
	if not def.ids then
		s:Destroy()
		return nil
	end
	s.SoundId = "rbxassetid://" .. def.ids[math.random(1, #def.ids)]
	s.Volume = volume or def.volume
	s.TimePosition = def.from or 0
	finish(s)
	return s
end

-- loads them once, so the first big moment is not silent
function M.Preload()
	task.spawn(function()
		local all = {}
		if Sheet.id > 0 then
			local s = Instance.new("Sound")
			s.SoundId = "rbxassetid://" .. Sheet.id
			table.insert(all, s)
		end
		for _, def in pairs(M.List) do
			for _, id in ipairs(def.ids or {}) do
				local s = Instance.new("Sound")
				s.SoundId = "rbxassetid://" .. id
				table.insert(all, s)
			end
		end
		pcall(function()
			ContentProvider:PreloadAsync(all)
		end)
	end)
end

return M
