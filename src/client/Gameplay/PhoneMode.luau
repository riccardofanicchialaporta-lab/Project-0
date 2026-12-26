--!nonstrict
-- D-155: most players are on a phone. This keeps the game smooth there: two costly screen effects are off on
-- phones from the start, and when the pictures come too slowly for some seconds the game turns to "low
-- effects" by itself (ClientSettings.Auto); if that is not enough, plants far away are left out too
-- (player attribute "VeryLow", read by FarmView). Good devices never notice any of it.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ClientSettings = require(script.Parent:WaitForChild("ClientSettings")) :: any

local M = {}
local player = Players.LocalPlayer
local WAIT, SECONDS, SLOW, VERY_SLOW = 15, 8, 38, 26 -- seconds after joining, seconds looked at, frames a second

-- Pure: is this device too slow? `counts`: frames in each of the last seconds. The middle one decides, so a
-- short hitch (a menu opens, a fight begins) never counts.
function M.TooSlow(counts: { number }, least: number): boolean
	if #counts < SECONDS then
		return false
	end
	local sorted = table.clone(counts)
	table.sort(sorted)
	return sorted[math.ceil(#sorted / 2)] < least
end

local function effects()
	local phone, low = ClientSettings.Phone(), ClientSettings.Get("lowEffects") == true
	for _, e in ipairs(Lighting:GetChildren()) do
		if e:IsA("DepthOfFieldEffect") or e:IsA("SunRaysEffect") then
			e.Enabled = not phone and not low
		end
	end
end

function M.Start()
	effects()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(effects)
	ClientSettings.Changed:Connect(function(name)
		if name == "lowEffects" then
			effects()
		end
	end)
	local frames, active = 0, true
	RunService.RenderStepped:Connect(function()
		frames += 1
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		active = false
	end)
	UserInputService.WindowFocused:Connect(function()
		active = true
	end)
	task.wait(WAIT)
	local counts = {}
	while true do
		frames = 0
		local t0 = os.clock()
		local fine = active
		task.wait(1)
		-- not while the game is in the background, the Roblox menu is open or a cutscene holds the picture
		if fine and active and not GuiService.MenuIsOpen and player:GetAttribute("HatchScene") == nil then
			table.insert(counts, frames / (os.clock() - t0))
			if #counts > SECONDS then
				table.remove(counts, 1)
			end
		end
		if ClientSettings.Get("lowEffects") ~= true then
			if M.TooSlow(counts, SLOW) then
				ClientSettings.Auto()
				table.clear(counts)
			end
		elseif M.TooSlow(counts, VERY_SLOW) and player:GetAttribute("VeryLow") ~= true then
			player:SetAttribute("VeryLow", true)
			table.clear(counts)
		end
	end
end

return M
