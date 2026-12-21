--!strict
-- Stage 9E: tracking. A thin, safe wrapper around Roblox's AnalyticsService (server only).
-- Rules: tracking can never break or delay gameplay. Every call runs in its own thread
-- inside pcall, so an error, a missing player or a yield inside the engine call never
-- reaches the caller. Callers track AFTER their own change is complete, never between a
-- check and the change it guards. No private data is sent: step names, crop and pet kinds.
-- Studio playtests are not recorded by Roblox; check the Creator Dashboard after publishing.
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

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

-- Studio tests only: when set, every call is also written here (kind, player, name, fields).
local spy: { { any } }? = nil
function Analytics.SpyForTests(on: boolean): { { any } }?
	if not RunService:IsStudio() then
		return nil
	end
	spy = if on then {} else nil
	return spy
end
function Analytics.SpyRead(): { { any } }?
	return spy
end
local function record(kind: string, player: Player, name: string, a: any?, b: any?, c: any?)
	if spy and #spy < 5000 then
		table.insert(spy, { kind, player.UserId, name, a, b, c })
	end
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
	record("onboarding", player, stepName, step)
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
	record("event", player, eventName, field1, field2, field3)
	send(eventName, function()
		AnalyticsService:LogCustomEvent(player, eventName, amount, next(fields) ~= nil and fields or nil)
	end)
end

-- Stage 24B: a Coins gain ("Source") or spend ("Sink") for the Economy dashboard. `ending` is
-- the balance AFTER the change. transactionType: "Shop", "Gameplay", "TimedReward", ...
function Analytics.Coins(player: Player, flow: string, amount: number, ending: number, transactionType: string, sku: string?)
	if amount ~= amount or amount <= 0 or math.abs(amount) == math.huge then
		return
	end
	record("economy", player, flow, amount, transactionType, sku)
	send("economy " .. transactionType, function()
		local flowType = if flow == "Sink" then Enum.AnalyticsEconomyFlowType.Sink else Enum.AnalyticsEconomyFlowType.Source
		AnalyticsService:LogEconomyEvent(player, flowType, "Coins", amount, ending, transactionType, sku)
	end)
end

-- Stage 24B: recurring funnels (at most 10 names for the game; we use "Shop" only). A new
-- traversal starts with step 1; later steps go to the same traversal.
local funnelSessions: { [Player]: { [string]: string } } = {}
function Analytics.Funnel(player: Player, funnelName: string, step: number, stepName: string)
	if player.Parent == nil or step < 1 or step > 100 then
		return
	end
	local mine = funnelSessions[player]
	if not mine then
		mine = {}
		funnelSessions[player] = mine
	end
	if step == 1 or not mine[funnelName] then
		mine[funnelName] = HttpService:GenerateGUID(false)
	end
	local sessionId = mine[funnelName]
	record("funnel", player, funnelName, step, stepName)
	send("funnel " .. funnelName, function()
		AnalyticsService:LogFunnelStepEvent(player, funnelName, sessionId, step, stepName)
	end)
end

-- Stage 24B: frequent actions (planting, harvesting) are added up and sent as one event per
-- player and kind every few minutes, so they never use up Roblox's event budget.
local counts: { [Player]: { [string]: { n: number, field: string? } } } = {}
function Analytics.Count(player: Player, eventName: string, field: string?, n: number?)
	local mine = counts[player]
	if not mine then
		mine = {}
		counts[player] = mine
	end
	local key = eventName .. "\0" .. (field or "")
	local c = mine[key]
	if not c then
		c = { n = 0, field = field }
		mine[key] = c
	end
	c.n += n or 1
end
local function flush(player: Player)
	local mine = counts[player]
	counts[player] = nil
	if mine then
		for key, c in pairs(mine) do
			local name = string.split(key, "\0")[1]
			Analytics.Event(player, name, c.n, c.field)
		end
	end
end
function Analytics.FlushCounts()
	for player in pairs(counts) do
		flush(player)
	end
end

function Analytics.Forget(player: Player)
	flush(player) -- the last counts of a player who is leaving
	sentSteps[player] = nil
	funnelSessions[player] = nil
end

return Analytics
