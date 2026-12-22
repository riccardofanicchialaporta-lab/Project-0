--!strict
-- D-131: quiet music. On the farm a calm track, then a pause with only the world; in a 1v1, the Arena or a
-- bot fight a driving one. The music volume of the settings counts. APM Music, licensed by Roblox for every game.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local M = {}
local TRACKS: { [string]: { { id: number, volume: number } } } = {
	calm = { { id = 1839661586, volume = 0.34 }, { id = 1839719443, volume = 0.26 }, { id = 9047876673, volume = 0.2 } },
	fight = { { id = 1837301451, volume = 0.24 }, { id = 1842907602, volume = 0.3 } },
}
local PAUSE = { calm = { 25, 60 }, fight = { 0, 1 } }
local turn = { calm = math.random(1, 3), fight = math.random(1, 2) }

local mood = "calm"
local playing: Sound? = nil
local waitUntil = os.clock() + 8 -- the first seconds belong to the game

local function fadeOut(s: Sound, seconds: number)
	TweenService:Create(s, TweenInfo.new(seconds), { Volume = 0 }):Play()
	task.delay(seconds + 0.1, function()
		s:Destroy()
	end)
end

local function start()
	local list = TRACKS[mood]
	turn[mood] = turn[mood] % #list + 1
	local track = list[turn[mood]]
	local s = Instance.new("Sound")
	s.Name = "NG_Music_" .. mood
	s.SoundId = "rbxassetid://" .. track.id
	s.Volume = 0
	s.SoundGroup = SoundService:FindFirstChild("NG_Music") :: SoundGroup?
	s.Parent = SoundService
	s:Play()
	TweenService:Create(s, TweenInfo.new(if mood == "calm" then 3 else 0.6), { Volume = track.volume }):Play()
	playing = s
	s.Ended:Once(function()
		s:Destroy()
		if playing == s then
			playing = nil
			waitUntil = os.clock() + math.random(PAUSE[mood][1], PAUSE[mood][2])
		end
	end)
end

function M.Start()
	local player = Players.LocalPlayer
	local function look()
		local now = if player:GetAttribute("InDuel") then "fight" else "calm"
		if now ~= mood then
			mood = now
			local s = playing
			playing = nil
			if s then
				fadeOut(s, if now == "fight" then 0.6 else 2)
			end
			waitUntil = os.clock() + (if now == "fight" then 0 else 6)
		end
	end
	player:GetAttributeChangedSignal("InDuel"):Connect(look)
	look()
	task.spawn(function()
		while true do
			if not playing and os.clock() >= waitUntil then
				start()
			end
			task.wait(0.5)
		end
	end)
end

return M
