--!strict
-- Stage 24B (D-114): the codes players can type (More, then Codes). SERVER ONLY: this file is
-- not sent to players, so codes stay secret until we share them.
-- A code is typed in any case and with spaces around it; the key here is upper case, letters
-- and numbers only, at most Config.Codes.maxLength. Rewards: Coins or seeds only.
-- expires: Unix time (UTC) after which the code stops working.
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)

local list: { [string]: Config.CodeDef } = {
	-- 2027-07-01 00:00 UTC = 1814400000
	MOONRISE = { coins = 500, expires = 1814400000 },
	FIRSTSEEDS = { seeds = { Duskgrain = 5, Thornberry = 3 }, expires = 1814400000 },
}

return list
