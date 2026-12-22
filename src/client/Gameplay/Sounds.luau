--!strict
-- D-131: the game's sound effects in one list. Few, and only where they make a moment better: planting,
-- pulling, Coins, a Level, hatching, a round, a win. Fighting sounds are in shared CombatAssets, music in Music.
-- Only professional sounds that Roblox licenses for every game: Pro Sound Effects, APM Music, Roblox itself.
--   Sounds.Play("bell", 1.2, 0.5) -- name, speed (pitch), volume. An unknown name is silent.
-- ids: one is picked each time. from: seconds of silence to skip. gap: at most once in so many seconds.
-- spread: a little different pitch each time, so a repeated sound does not tire.
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")

type Def = { ids: { number }, volume: number, from: number?, gap: number?, spread: number? }
local M = {}

M.List = {
	-- farm
	plant = { ids = { 9118598279, 9118598469, 9118598470 }, volume = 0.5, spread = 0.12 },
	pull = { ids = { 9114658416 }, volume = 0.35, from = 0.2, spread = 0.08 },
	harvest = { ids = { 9117848644 }, volume = 0.35, from = 0.08, spread = 0.12, gap = 0.1 },
	perfect = { ids = { 9126163252 }, volume = 0.9 },
	coins = { ids = { 9113849651 }, volume = 0.32, spread = 0.06, gap = 0.6 },
	cash = { ids = { 9113728625 }, volume = 0.4, gap = 0.2 },
	levelUp = { ids = { 1841172671 }, volume = 0.5, gap = 3 },
	-- fights: the frame around them
	count = { ids = { 9120917438 }, volume = 0.8 },
	round = { ids = { 9114630843 }, volume = 0.55, from = 0.18, gap = 1 },
	win = { ids = { 1841172671 }, volume = 0.6, gap = 2 },
	lose = { ids = { 9125647212 }, volume = 0.45, gap = 2 },
	cheer = { ids = { 9120974378 }, volume = 0.5, from = 0.7, gap = 3 },
	-- hatching and big moments
	bell = { ids = { 9126073001 }, volume = 0.5 },
	sparkle = { ids = { 9119447936 }, volume = 0.6 },
	chime = { ids = { 9116395085 }, volume = 0.8 },
	swing = { ids = { 9120728815 }, volume = 0.6 },
	hit = { ids = { 9113502506 }, volume = 0.9 },
	crack1 = { ids = { 9113959343 }, volume = 0.8 },
	crack2 = { ids = { 9113958797 }, volume = 0.8 },
	crack3 = { ids = { 9113959071 }, volume = 0.8 },
	rock = { ids = { 9119050283 }, volume = 0.8 },
	boom = { ids = { 9125404320 }, volume = 0.9 },
	rise = { ids = { 9125805579 }, volume = 0.7 },
	fall = { ids = { 9125647212 }, volume = 0.6 },
	rumble = { ids = { 9118748998 }, volume = 0.7 },
	firework = { ids = { 9114447104 }, volume = 0.5 },
	happy = { ids = { 1841172671 }, volume = 0.6 },
	-- menus: only real presses, very soft
	click = { ids = { 15675059323 }, volume = 0.22, gap = 0.05 },
	pop = { ids = { 15675055424 }, volume = 0.35, gap = 0.03 },
	lesson = { ids = { 9126161628 }, volume = 0.55, gap = 1 },
} :: { [string]: Def }

local last: { [string]: number } = {}

function M.Play(name: string, speed: number?, volume: number?): Sound?
	local def = M.List[name]
	local now = os.clock()
	if not def or now - (last[name] or -99) < (def.gap or 0) then
		return nil
	end
	last[name] = now
	local s = Instance.new("Sound")
	s.Name = "NG_" .. name
	s.SoundId = "rbxassetid://" .. def.ids[math.random(1, #def.ids)]
	s.PlaybackSpeed = (speed or 1) * (1 + (math.random() * 2 - 1) * (def.spread or 0))
	s.Volume = volume or def.volume
	s.TimePosition = def.from or 0
	s.Parent = SoundService -- ClientSettings puts it in the effects group (the player's volume)
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
	task.delay(9, function()
		s:Destroy()
	end)
	return s
end

-- loads them once, so the first big moment is not silent
function M.Preload()
	task.spawn(function()
		local all = {}
		for _, def in pairs(M.List) do
			for _, id in ipairs(def.ids) do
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
