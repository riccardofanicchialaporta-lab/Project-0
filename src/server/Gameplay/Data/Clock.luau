--!strict
-- Server time for all gameplay timers (growth, offline time). Clients never supply time.
-- In Studio only, tests can move the clock forward to check growth without waiting.
local RunService = game:GetService("RunService")

local Clock = {}
local testOffset = 0

function Clock.Now(): number
	return os.time() + testOffset
end

function Clock.AdvanceForTests(seconds: number)
	if RunService:IsStudio() and type(seconds) == "number" and seconds > 0 and seconds < 10 * 86400 then
		testOffset += math.floor(seconds)
		workspace:SetAttribute("ClockShift", testOffset) -- so screens show the same growth
	end
end

return Clock
