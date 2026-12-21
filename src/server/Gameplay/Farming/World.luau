--!strict
-- Stage 9B (SUCCESS_PLAN A5.2-4): day, night and weather. All of it follows the real clock
-- (Clock.Now, Unix seconds), so every server shows the same night and the same weather at
-- the same moment without talking to each other. Clients read workspace attributes:
--   NG_Night (bool), NG_PhaseEnds (Unix time the current day/night ends),
--   NG_Weather (weather id or nil), NG_WeatherEnds, NG_NextWeatherAt.
--   Stage 24B: NG_Moon (bool, the Harvest Moon is on), NG_MoonEnds, NG_NextMoonAt.
-- The effects on crops are applied in Crops.ApplyWorld, only for online owners.
local RunService = game:GetService("RunService")

local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Clock = require(Gameplay.Data.Clock)

local World = {}

export type WeatherDef = { id: string, name: string, icon: string, mutation: string?, mult: number?, growthSpeed: number? }
export type State = {
	night: boolean,
	nightIndex: number, -- which night this is (used so each crop gets one roll per night)
	phaseEnds: number,
	weather: WeatherDef?,
	weatherIndex: number, -- which weather window this is
	weatherEnds: number,
	nextWeatherAt: number,
	-- Stage 24B (D-114): the weekly Harvest Moon. moonIndex: its start time (one roll per crop).
	moon: boolean,
	moonIndex: number,
	moonEnds: number,
	nextMoonAt: number,
}

-- Studio tests only: force night or a weather for a while.
local forced: { night: boolean?, weather: string?, moon: boolean?, untilAt: number } = { untilAt = 0 }

-- Pure: the Harvest Moon at Unix time `now` (UTC). Returns whether it is on, the start of the
-- current (or else the next) moon, and when the current one ends (0 when none is on).
-- 1970-01-01 was a Thursday, so the week (Sunday 00:00 UTC) starts 4 days before day 0.
function World.MoonAt(now: number): (boolean, number, number, number)
	local H = Config.HarvestMoon
	local day = now // 86400
	local weekStart = (day - (day + 4) % 7) * 86400
	local nextStart = math.huge
	for _, slot in ipairs(H.slots) do
		for _, week in ipairs({ -1, 0, 1 }) do
			local start = weekStart + week * 7 * 86400 + slot.day * 86400 + slot.hour * 3600
			if now >= start and now < start + H.seconds then
				local after = math.huge
				for _, s2 in ipairs(H.slots) do
					for _, w2 in ipairs({ 0, 1, 2 }) do
						local t = weekStart + w2 * 7 * 86400 + s2.day * 86400 + s2.hour * 3600
						if t > start and t < after then
							after = t
						end
					end
				end
				return true, start, start + H.seconds, after
			end
			if start > now and start < nextStart then
				nextStart = start
			end
		end
	end
	return false, nextStart, 0, nextStart
end

function World.WeatherById(id: string?): WeatherDef?
	for _, w in ipairs(Config.World.weathers) do
		if w.id == id then
			return w :: any
		end
	end
	return nil
end

-- The weather a window gets: the same on every server (Random with a fixed seed).
function World.WeatherOfWindow(index: number): WeatherDef
	local list = Config.World.weathers
	local pick = Random.new(index * 104729 + 17):NextInteger(1, #list)
	return list[pick] :: any
end

-- Pure: the world state at Unix time `now`.
function World.At(now: number): State
	local W = Config.World
	local cycle = W.daySeconds + W.nightSeconds
	local nightIndex = now // cycle
	local t = now % cycle
	local night = t >= W.daySeconds
	local phaseEnds = nightIndex * cycle + (night and cycle or W.daySeconds)

	-- weather runs in the last weatherSeconds of every weatherEverySeconds window
	local weatherIndex = now // W.weatherEverySeconds
	local windowStart = weatherIndex * W.weatherEverySeconds
	local weatherStart = windowStart + W.weatherEverySeconds - W.weatherSeconds
	local active = now >= weatherStart
	local s: State = {
		night = night,
		nightIndex = nightIndex,
		phaseEnds = phaseEnds,
		weather = active and World.WeatherOfWindow(weatherIndex) or nil,
		weatherIndex = weatherIndex,
		weatherEnds = active and windowStart + W.weatherEverySeconds or weatherStart,
		nextWeatherAt = active and weatherStart + W.weatherEverySeconds or weatherStart,
		moon = false,
		moonIndex = 0,
		moonEnds = 0,
		nextMoonAt = 0,
	}
	local moonOn, moonStart, moonEnds, nextMoon = World.MoonAt(now)
	if now < forced.untilAt and forced.moon ~= nil then
		moonOn, moonStart, moonEnds = forced.moon, if forced.moon then forced.untilAt - 1800 else 0, if forced.moon then forced.untilAt else 0
	end
	s.moon, s.moonIndex, s.moonEnds, s.nextMoonAt = moonOn, if moonOn then moonStart else 0, moonEnds, nextMoon
	if now < forced.untilAt then
		if forced.night ~= nil then
			s.night = forced.night
			s.phaseEnds = forced.untilAt
		end
		if forced.weather then
			s.weather = World.WeatherById(forced.weather)
			s.weatherEnds = forced.untilAt
		end
	end
	if s.moon then
		-- a longer night: the whole Harvest Moon is night, whatever the day clock says
		s.night = true
		s.phaseEnds = math.max(s.phaseEnds, s.moonEnds)
	end
	return s
end

function World.Now(): State
	return World.At(Clock.Now())
end

function World.ForceForTests(night: boolean?, weather: string?, seconds: number, moon: boolean?)
	if RunService:IsStudio() and type(seconds) == "number" and seconds >= 0 and seconds <= 3600 then
		forced = { night = night, weather = weather, moon = moon, untilAt = Clock.Now() + math.floor(seconds) }
	end
end

-- Copies the state onto workspace attributes for clients (only changed values replicate).
function World.Publish(s: State)
	local function set(name: string, value: any)
		if workspace:GetAttribute(name) ~= value then
			workspace:SetAttribute(name, value)
		end
	end
	set("NG_Night", s.night)
	set("NG_PhaseEnds", s.phaseEnds)
	set("NG_Weather", s.weather and s.weather.id or nil)
	set("NG_WeatherEnds", s.weatherEnds)
	set("NG_NextWeatherAt", s.nextWeatherAt)
	set("NG_Moon", s.moon)
	set("NG_MoonEnds", if s.moon then s.moonEnds else nil)
	set("NG_NextMoonAt", if s.nextMoonAt < math.huge then s.nextMoonAt else nil)
end

return World
