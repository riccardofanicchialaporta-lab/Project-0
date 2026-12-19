--!strict
-- Stage 9E: tracking. A thin, safe wrapper around Roblox's AnalyticsService (server only).
-- Rules: tracking can never break or delay gameplay. Every call runs in its own thread
-- inside pcall, so an error, a missing player or a yield inside the engine call never
-- reaches the caller. Callers track AFTER their own change is complete, never between a
-- check and the change it guards. No private data is sent: step names, crop and pet kinds.
-- Studio playtests are not recorded by Roblox; check the Creator Dashboard after publishing.
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")

local Log = require(script.Parent.Log)

local Analytics = {}

-- Only these three keys are read by the dashboards. Looked up safely so an engine change
-- can never stop this module (and everything that requires it) from loading.
local function fieldKey(n: number): string
	local name = string.format("CustomField%02d", n)
	local ok, key = pcall(function(): string
		return ((Enum.AnalyticsCustomFieldKeys :: any)[name] :: EnumItem).Name
	end)
	return (ok and type(key) == "string") and key or name
end
local FIELD_KEYS = { fieldKey(1), fieldKey(2), fieldKey(3) }

-- Roblox drops events above 120 + 20 x players per minute. Stay well below that.
local windowStart, windowCount = os.clock(), 0
local function withinBudget(): boolean
	local now = os.clock()
	if now - windowStart >= 60 then
		windowStart, windowCount = now, 0
	end
	if windowCount >= 100 + 15 * #Players:GetPlayers() then
		return false
	end
	windowCount += 1
	return true
end

local warned = false
local function send(what: string, fn: () -> ())
	if not withinBudget() then
		return
	end
	task.spawn(function()
		local ok, err = pcall(fn)
		if not ok and not warned then
			warned = true -- say it once; a broken tracker must not flood the log
			Log.Warn("Analytics", "%s failed (further failures are not logged): %s", what, tostring(err))
		end
	end)
end

-- One step of the first-session (onboarding) funnel. Step numbers start at 1, stay in order
-- and must never be reused for a different meaning: add new steps at the end.
-- Sent once per player per server visit; Roblox itself counts only a player's first time.
local sentSteps: { [Player]: { [number]: boolean } } = {}
function Analytics.Onboarding(player: Player, step: number, stepName: string)
	if step < 1 or step > 100 or step ~= math.floor(step) or player.Parent == nil then
		return -- not a valid step, or the player has already left
	end
	local mine = sentSteps[player]
	if not mine then
		mine = {}
		sentSteps[player] = mine
	end
	if mine[step] then
		return
	end
	mine[step] = true
	send("onboarding step " .. step, function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, stepName)
	end)
end

-- A custom event. `value` is what the dashboard adds up (default 1 = a simple count).
-- Up to three short breakdown texts, for example "Crop - Emberroot". Keep the number of
-- different texts small (Roblox allows 8,000 combinations for the whole game).
function Analytics.Event(player: Player, eventName: string, value: number?, field1: string?, field2: string?, field3: string?)
	local fields: { [string]: string } = {}
	if field1 then
		fields[FIELD_KEYS[1]] = field1
	end
	if field2 then
		fields[FIELD_KEYS[2]] = field2
	end
	if field3 then
		fields[FIELD_KEYS[3]] = field3
	end
	local amount = (value and value == value and math.abs(value) ~= math.huge) and value or 1
	send(eventName, function()
		AnalyticsService:LogCustomEvent(player, eventName, amount, next(fields) ~= nil and fields or nil)
	end)
end

function Analytics.Forget(player: Player)
	sentSteps[player] = nil
end

return Analytics
