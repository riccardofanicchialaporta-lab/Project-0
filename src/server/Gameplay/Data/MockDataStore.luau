--!strict
-- In-memory stand-in for a DataStore, used ONLY in Studio when API access is switched off.
-- It behaves like the real thing where our code depends on it (UpdateAsync transforms that
-- can cancel by returning nil, copies in and out, a yield per call), so the profile store
-- runs the same code path in tests as on a live server. Data lives for this server only.
local Mock = {}

local data: { [string]: any } = {}
local failNext = 0
local slowNext = 0

local function deepCopy(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local c = {}
	for k, v in pairs(t) do
		c[k] = deepCopy(v)
	end
	return c
end

local function maybeFail()
	task.wait() -- real DataStore calls always yield
	if failNext > 0 then
		failNext -= 1
		error("MockDataStore: simulated request failure")
	end
end

function Mock:GetAsync(key: string): any
	maybeFail()
	return deepCopy(data[key])
end

function Mock:UpdateAsync(key: string, transform: (any) -> any): any
	maybeFail()
	if slowNext > 0 then -- a slow request: the transform runs late (tests of saves that overlap)
		local wait = slowNext
		slowNext = 0
		task.wait(wait)
	end
	local new = transform(deepCopy(data[key]))
	if new ~= nil then
		data[key] = deepCopy(new)
	end
	return deepCopy(new)
end

-- Test helpers (Studio only, used by the test suite).
function Mock.Peek(key: string): any
	return deepCopy(data[key])
end
function Mock.Poke(key: string, value: any)
	data[key] = deepCopy(value)
end
function Mock.FailNext(n: number)
	failNext = n
end
function Mock.SlowNext(seconds: number)
	slowNext = seconds
end

return Mock
