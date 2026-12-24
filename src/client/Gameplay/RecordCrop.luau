--!nonstrict
-- D-129: the best crop pulled on this server, big on its stand at the edge of the plaza, with the name
-- of its farmer. The server sets the facts on the stand (Crops.Record). Before the first one, the map's own
-- crop stands there.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local FarmView = require(script.Parent:WaitForChild("FarmView")) :: any
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config")) :: any

local M = {}

function M.Start()
	local map = Workspace:WaitForChild("NightgardenMap", 60)
	local art = map and map:WaitForChild("Art", 60)
	local stand = art and art:WaitForChild("Centre", 60)
	if not stand then
		return
	end
	local top = stand:GetAttribute("Place") -- the map's: the middle of the stand's top
	if typeof(top) ~= "Vector3" then
		return
	end
	local model: Model? = nil
	local popAt = 0
	local scale = 1
	local function refresh(first: boolean?)
		local crop = stand:GetAttribute("Crop")
		if type(crop) ~= "string" or not Config.Crops[crop] then
			return
		end
		local mutation, size = stand:GetAttribute("Mutation"), stand:GetAttribute("Size")
		local fresh = FarmView.Make(crop, mutation)
		if not fresh then
			return
		end
		if model then
			model:Destroy()
		end
		local old = stand:FindFirstChild("Spin_Crop")
		for _, p in ipairs(old and old:GetChildren() or {}) do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = 1
			end
		end
		local def = Config.GetSize(size)
		scale = (fresh:GetAttribute("Base") or 1) * 1.75 * math.clamp(def and def.scale or 1, 0.9, 1.5)
		fresh:ScaleTo(scale)
		fresh.Parent = Workspace.CurrentCamera
		model = fresh
		local name = (if size and size ~= "Normal" then size .. " " else "") .. (if mutation then mutation .. " " else "") .. Config.Crops[crop].displayName
		for _, d in ipairs(stand:GetDescendants()) do
			if d:IsA("TextLabel") then
				d.TextScaled = true
				d.TextWrapped = true
				d.Text = string.format("%s\nby %s", name, tostring(stand:GetAttribute("Who") or "?"))
			end
		end
		if not first then
			popAt = os.clock()
			FarmView.Burst(top + Vector3.new(0, 8, 0), Color3.fromRGB(255, 226, 110), "light", 60)
		end
	end
	stand:GetAttributeChangedSignal("Record"):Connect(function()
		refresh(false)
	end)
	stand.DescendantAdded:Connect(function(d) -- the stand streams in again: same words, same crop
		if d:IsA("TextLabel") or (d:IsA("BasePart") and d.Parent and d.Parent.Name == "Spin_Crop") then
			task.delay(0.5, function()
				if model then
					refresh(true)
				end
			end)
		end
	end)
	refresh(true)
	RunService.Heartbeat:Connect(function()
		local cam = Workspace.CurrentCamera
		if model and cam and (cam.CFrame.Position - top).Magnitude < 260 then
			local t = math.clamp((os.clock() - popAt) / 0.6, 0, 1)
			if t < 1 then
				model:ScaleTo(scale * math.max(0.05, 1 + 2.7 * (t - 1) ^ 3 + 1.7 * (t - 1) ^ 2))
			end
			model:PivotTo(CFrame.new(top) * CFrame.Angles(0, os.clock() * 0.5, 0))
		end
	end)
end

return M
