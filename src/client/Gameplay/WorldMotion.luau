--!strict
-- D-129: the moving things of the map (roof signs, the record crop, banners, shopkeepers, windmill).
-- The map marks them with the tag NG_Motion and attributes; here every device moves the near ones:
--   Turn   radians a second around the upright axis     Roll  the same around the front axis
--   Bob    studs up and down                             Wobble  seconds between two shakes (the egg)
--   Wave   a banner: its parts Cloth0 to Cloth4 swing    Sway  a tree or a sign in the wind
-- Looks only. Nothing here can be stood on.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ClientSettings = require(script.Parent:WaitForChild("ClientSettings"))

local M = {}
local NEAR = 230

type Item = { model: Model, home: CFrame, cloth: { { part: BasePart, home: CFrame } }, seed: number }
local items: { [Model]: Item } = {}

local function add(inst: Instance)
	if not inst:IsA("Model") or not inst:IsDescendantOf(Workspace) then
		return
	end
	local item: Item = { model = inst, home = inst:GetPivot(), cloth = {}, seed = (inst:GetPivot().Position.X * 0.13 + inst:GetPivot().Position.Z * 0.07) % 6 }
	items[inst] = item
	if inst:GetAttribute("Wave") then
		task.defer(function()
			for k = 0, 6 do
				local p = inst:FindFirstChild("Cloth" .. k)
				if p and p:IsA("BasePart") then
					table.insert(item.cloth, { part = p, home = p.CFrame })
				end
			end
		end)
	end
end

local function n(m: Model, name: string): number
	local v = m:GetAttribute(name)
	return if type(v) == "number" then v else 0
end

local frame = 0
local function step()
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	frame += 1
	local low = ClientSettings.Get("lowEffects") == true
	if low and frame % 3 ~= 0 then
		return
	end
	local t, at = os.clock(), cam.CFrame.Position
	for m, item in pairs(items) do
		local far = (item.home.Position - at).Magnitude
		if far > NEAR or (far > 120 and frame % 2 == 0) then
			continue
		end
		local wave = m:GetAttribute("Wave")
		if wave then
			for k, c in ipairs(item.cloth) do
				local w = t * 2.6 - k * 0.75 + (wave :: number)
				c.part.CFrame = c.home * CFrame.new(0, 0, math.sin(w) * (0.02 + k * 0.17)) * CFrame.Angles(math.sin(w + 0.8) * 0.11, 0, 0)
			end
			continue
		end
		local turn, roll, bob, wobble, sway = n(m, "Turn"), n(m, "Roll"), n(m, "Bob"), n(m, "Wobble"), n(m, "Sway")
		local cf = item.home
		if bob ~= 0 then
			cf *= CFrame.new(0, math.sin(t * 2 + item.seed) * bob, 0)
		end
		if turn ~= 0 or roll ~= 0 then
			cf *= CFrame.Angles(0, t * turn, t * roll)
		end
		if wobble > 0 then
			local k = (t + item.seed) % wobble
			if k < 0.9 then
				cf *= CFrame.Angles(0, 0, math.sin(k * 26) * (1 - k / 0.9) * 0.15)
			end
		end
		if sway ~= 0 then
			cf *= CFrame.Angles(math.sin(t * 1.1 + item.seed) * sway, 0, math.cos(t * 0.9 + item.seed) * sway)
		end
		m:PivotTo(cf)
	end
end

function M.Start()
	CollectionService:GetInstanceAddedSignal("NG_Motion"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("NG_Motion"):Connect(function(inst)
		items[inst :: any] = nil
	end)
	for _, inst in ipairs(CollectionService:GetTagged("NG_Motion")) do
		add(inst)
	end
	RunService.RenderStepped:Connect(step)
end

return M
