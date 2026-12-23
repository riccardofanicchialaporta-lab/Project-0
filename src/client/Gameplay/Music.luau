--!strict
-- D-131: music, chosen by the user (2026-12-23): no track is in yet, so the game has no music. To add one,
-- put { id = the number on Roblox, volume = 0.3 } in a list below. calm: farm and town, then a pause with only
-- the world. fight: 1v1, Arena, bot fight. The music volume of the settings counts.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local M = {}
local TRACKS: { [string]: { { id: number, volume: number } } } = {
	calm = {},
	fight = {},
}
local PAUSE = { calm = { 25, 60 }, fight = { 0, 1 } }
local turn = { calm = 0, fight = 0 }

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
			if not playing and #TRACKS[mood] > 0 and os.clock() >= waitUntil then
				start()
			end
			task.wait(0.5)
		end
	end)
end

return M
