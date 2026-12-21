--!strict
-- Stage 24B (SUCCESS_PLAN A5.9, D-114): codes. A player types a code; the server decides.
-- Small Coin or seed gifts only (Social/CodeList.luau, server only). Each code works once per player, until its
-- expiry date. The check, the gift and the "used" mark happen in one step with no yields, so
-- spamming or two requests at once can never give a code twice. Used codes are saved
-- (profile.store.codes), so rejoining or another server cannot repeat one either.
local RunService = game:GetService("RunService")

local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local CodeList = require(script.Parent.CodeList) -- server only (D-114 review)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Clock = require(Gameplay.Data.Clock)
local Net = require(Gameplay.Net)
local Analytics = require(Gameplay.Analytics)
local Log = require(Gameplay.Log)

local Codes = {}

export type Result = { ok: boolean, code: string, message: string }
local function fail(code: string, message: string): Result
	return { ok = false, code = code, message = message }
end

-- Studio tests only: extra codes (for example one that has already run out).
local testCodes: { [string]: Config.CodeDef } = {}
function Codes.AddForTests(name: string, def: Config.CodeDef)
	if RunService:IsStudio() then
		testCodes[name] = def
	end
end

-- Pure: the code a player typed, cleaned: spaces around it removed, upper case. nil when it
-- cannot be a code at all (empty, too long, or a character a code never has).
function Codes.Clean(text: any): string?
	if type(text) ~= "string" or #text > 100 then
		return nil
	end
	local t = string.upper((string.gsub(text, "^%s+", ""):gsub("%s+$", "")))
	if #t == 0 or #t > Config.Codes.maxLength or string.find(t, "[^%w]") then
		return nil
	end
	return t
end

function Codes.Redeem(player: Player, text: any): Result
	if not Net.Allow(player, "code") then
		return fail("rate_limited", "Wait a moment, then try again.")
	end
	local name = Codes.Clean(text)
	if not name then
		return fail("bad_code", "That code doesn't work. Check the spelling.")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return fail("not_ready", "Your data isn't loaded, so codes are paused. Try rejoining.")
	end
	local def = CodeList[name] or testCodes[name]
	if not def then
		return fail("bad_code", "That code doesn't work. Check the spelling.")
	end
	if Clock.Now() >= def.expires then
		return fail("expired", "That code has run out. Look for a new one!")
	end
	local store = profile.store
	if store.codes[name] then
		return fail("used", "You already used this code.")
	end
	local used = 0
	for _ in pairs(store.codes) do
		used += 1
	end
	if used >= Config.Codes.maxSaved then
		return fail("full", "You can't use more codes right now.")
	end

	-- apply: the gift and the mark together (no yields)
	store.codes[name] = true
	if def.coins and def.coins > 0 then
		profile.economy.coins = math.min(profile.economy.coins + def.coins, Config.MaxCoins)
	end
	if def.seeds then
		for cropId, n in pairs(def.seeds) do
			if Config.GetCrop(cropId) then
				profile.farming.seeds[cropId] = math.min((profile.farming.seeds[cropId] or 0) + n, Config.MaxSeeds)
			end
		end
	end
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Log.Info("Codes", "u%d used code %s", player.UserId, name)
	Analytics.Event(player, "CodeRedeemed", 1, "Code - " .. name)
	if def.coins and def.coins > 0 then
		Analytics.Coins(player, "Source", def.coins, profile.economy.coins, "TimedReward", "Code-" .. name)
	end
	return { ok = true, code = "redeemed", message = "Code worked! You got " .. Config.DescribeReward({ coins = def.coins, seeds = def.seeds }) .. "." }
end

return Codes
