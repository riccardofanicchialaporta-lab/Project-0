--!strict
-- Stage 2 logging and diagnostics. Server-side only. Keeps the last entries in memory so
-- tests and Studio diagnostics can read them back. Never log private data: user ids and
-- action names only.
local Log = {}

local MAX_ENTRIES = 300
local entries: { string } = {}

local function push(level: string, tag: string, message: string)
	local line = string.format("[%s][%s] %s", level, tag, message)
	table.insert(entries, line)
	if #entries > MAX_ENTRIES then
		table.remove(entries, 1)
	end
	return line
end

function Log.Info(tag: string, fmt: string, ...: any)
	push("info", tag, string.format(fmt, ...))
end

function Log.Warn(tag: string, fmt: string, ...: any)
	warn(push("warn", tag, string.format(fmt, ...)))
end

-- Something went wrong that loses player progress: shown as a warning, tagged ERROR in the log.
function Log.Error(tag: string, fmt: string, ...: any)
	warn(push("ERROR", tag, string.format(fmt, ...)))
end

-- The most recent `n` entries (all if n is nil), oldest first.
function Log.Recent(n: number?): { string }
	local count = math.min(n or #entries, #entries)
	local out = {}
	for i = #entries - count + 1, #entries do
		table.insert(out, entries[i])
	end
	return out
end

return Log
