--!strict
-- D-123: the game's sound effects in one list (part 9 of the finish plan builds on it).
-- Only sounds that Roblox licenses for every game: Pro Sound Effects, APM Music and Roblox itself.
--   Sounds.Play("bell", 1.2, 0.5) -- name, speed (pitch), volume
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")

local M = {}

M.List = {
	bell = { "rbxassetid://9126073001", 0.5 },
	sparkle = { "rbxassetid://9119447936", 0.6 },
	chime = { "rbxassetid://9116395085", 0.8 },
	swing = { "rbxassetid://9120728815", 0.6 },
	hit = { "rbxassetid://9113502506", 0.9 },
	crack1 = { "rbxassetid://9113959343", 0.8 },
	crack2 = { "rbxassetid://9113958797", 0.8 },
	crack3 = { "rbxassetid://9113959071", 0.8 },
	rock = { "rbxassetid://9119050283", 0.8 },
	boom = { "rbxassetid://9125404320", 0.9 },
	rise = { "rbxassetid://9125805579", 0.7 },
	fall = { "rbxassetid://9125647212", 0.6 },
	rumble = { "rbxassetid://9118748998", 0.7 },
	firework = { "rbxassetid://9114447104", 0.5 },
	happy = { "rbxassetid://1841172671", 0.6 },
	cash = { "rbxassetid://9113728049", 0.4 },
	click = { "rbxassetid://15675059323", 0.4 },
	pop = { "rbxassetid://15675055424", 0.4 },
	hover = { "rbxasset://sounds/volume_slider.ogg", 0.25 },
} :: { [string]: { any } }

function M.Play(name: string, speed: number?, volume: number?): Sound?
	local def = M.List[name]
	if not def then
		return nil
	end
	local s = Instance.new("Sound")
	s.Name = "NG_" .. name
	s.SoundId = def[1]
	s.PlaybackSpeed = speed or 1
	s.Volume = volume or def[2]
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
			local s = Instance.new("Sound")
			s.SoundId = def[1]
			table.insert(all, s)
		end
		pcall(function()
			ContentProvider:PreloadAsync(all)
		end)
	end)
end

return M
