--!nonstrict
-- D-152: the look of plants that stay: the plant itself without fruit, one fruit, and the places where the
-- fruits hang. Made of the crop's own model and a few blocks. Looks only (FarmView draws them).
local M = {}
local rgb = Color3.fromRGB
local GREEN, DARK, LIGHT = rgb(58, 128, 54), rgb(34, 92, 46), rgb(104, 176, 74)

local function block(m: Model, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, at, color, material or Enum.Material.SmoothPlastic
	p.Parent = m
	return p
end
local function model(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.WorldPivot = CFrame.new()
	return m
end
local function turn(y: number, x: number?, z: number?): CFrame
	return CFrame.Angles(0, math.rad(y), 0) * CFrame.Angles(math.rad(x or 0), 0, math.rad(z or 0))
end

-- the crop's own model without the parts `drop` picks
local function without(source: Model, drop: (BasePart) -> boolean): Model
	local m = source:Clone()
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") and drop(p) then
			p:Destroy()
		end
	end
	return m
end

-- Where the fruits hang (studs from the foot of the full-grown plant).
local PLACES = {
	Thornberry = { CFrame.new(3.5, 5, 2.2), CFrame.new(-3.4, 4.4, 1.6), CFrame.new(0.4, 6.4, -2.8) },
	Moonpepper = { turn(0) * CFrame.new(0, 7, -3.1), turn(120) * CFrame.new(0, 7.5, -3.1), turn(240) * CFrame.new(0, 6.6, -3.1) },
	Glassmelon = { turn(20) * CFrame.new(0, 0.1, -3.7), turn(140) * CFrame.new(0, 0.1, -3.9), turn(260) * CFrame.new(0, 0.1, -3.6) },
	Wyrmvine = { turn(30) * CFrame.new(0, 5, -3.4), turn(160) * CFrame.new(0, 8, -3.3), turn(280) * CFrame.new(0, 10.8, -3.2) },
}

function M.Places(crop: string): { CFrame }
	return PLACES[crop] or PLACES.Thornberry
end

-- The plant without its fruits.
function M.Body(crop: string, art: Instance): Model?
	local source = art:FindFirstChild(crop)
	if crop == "Thornberry" and source then
		return without(source :: Model, function(p)
			return p.Color.R > 0.6 -- the berries and thorns
		end)
	elseif crop == "Wyrmvine" and source then
		return without(source :: Model, function(p)
			return p.Color.R > 0.6 and p.Color.G < 0.78 -- the red lanterns (the eyes stay)
		end)
	elseif crop == "Moonpepper" then
		local m = model("Moonpepper")
		block(m, Vector3.new(1.3, 7.4, 1.3), CFrame.new(0, 3.7, 0), GREEN)
		block(m, Vector3.new(2, 0.9, 2), CFrame.new(0, 0.45, 0), DARK)
		block(m, Vector3.new(2.2, 0.9, 2.2), CFrame.new(0, 7.7, 0) * turn(45), DARK)
		for i, y in ipairs({ 7.4, 7.9, 7 }) do
			local a = turn((i - 1) * 120)
			block(m, Vector3.new(0.7, 0.7, 3.4), a * CFrame.new(0, y, -1.9), GREEN)
			block(m, Vector3.new(2, 0.4, 2.6), a * CFrame.new(0, y + 0.5, -2.7) * turn(0, -14), LIGHT)
			block(m, Vector3.new(1.7, 0.4, 2.6), a * turn(60) * CFrame.new(0, y + 0.7, -1.8) * turn(0, 16), DARK)
		end
		return m
	elseif crop == "Glassmelon" then
		local m = model("Glassmelon")
		block(m, Vector3.new(1.8, 1.3, 1.8), CFrame.new(0, 0.65, 0), GREEN)
		for i = 0, 5 do
			local a = turn(i * 60 + 12)
			block(m, Vector3.new(1.5, 0.35, 3), a * CFrame.new(0, 1.7, -1.6) * turn(0, 24), if i % 2 == 0 then LIGHT else GREEN)
		end
		for _, y in ipairs({ 20, 140, 260 }) do -- a runner to every melon
			block(m, Vector3.new(0.45, 0.45, 3.4), turn(y) * CFrame.new(0, 0.3, -2), DARK)
			block(m, Vector3.new(1.3, 0.3, 1.3), turn(y + 24) * CFrame.new(0, 0.6, -3.2) * turn(30, 10), LIGHT)
		end
		return m
	end
	return nil
end

-- One fruit, its pivot where it hangs (a melon: where it lies). `raw`: 0 ripe to 1 very green.
function M.Fruit(crop: string, look: string?, tint: Color3?, raw: number, art: Instance): Model?
	local function c(color: Color3): Color3
		local out = if tint then color:Lerp(tint, 0.8) else color
		return out:Lerp(rgb(120, 170, 80), raw * 0.75)
	end
	local shine = if tint then Enum.Material.Neon else Enum.Material.SmoothPlastic
	if crop == "Glassmelon" then
		local source = (look and art:FindFirstChild(crop .. "_" .. look)) or art:FindFirstChild(crop)
		local m = source and (source :: Model):Clone()
		if m then
			m:ScaleTo((m:GetAttribute("Base") or 1) * 0.5)
			m:SetAttribute("Base", m:GetScale())
		end
		return m
	end
	local m = model(crop .. "Fruit")
	if crop == "Moonpepper" then
		block(m, Vector3.new(1.1, 0.5, 1.1), CFrame.new(0, -0.25, 0), GREEN)
		block(m, Vector3.new(1.4, 1.5, 1.4), CFrame.new(0, -1.2, 0), c(rgb(238, 240, 255)))
		block(m, Vector3.new(1.05, 1.1, 1.05), CFrame.new(0.12, -2.4, 0), c(rgb(214, 220, 255)))
		block(m, Vector3.new(0.6, 0.9, 0.6), CFrame.new(0.32, -3.2, 0), c(rgb(186, 198, 255)), shine)
	elseif crop == "Wyrmvine" then
		block(m, Vector3.new(0.5, 0.5, 2.6), CFrame.new(0, 0.15, 1), DARK) -- its stem, to the vine
		block(m, Vector3.new(1.3, 0.45, 1.3), CFrame.new(0, -0.22, 0), c(rgb(255, 206, 70)))
		block(m, Vector3.new(1.9, 2.1, 1.9), CFrame.new(0, -1.45, 0), c(rgb(226, 44, 44)))
		block(m, Vector3.new(2.05, 0.4, 2.05), CFrame.new(0, -1.45, 0), c(rgb(255, 120, 60)), shine)
		block(m, Vector3.new(1.2, 0.5, 1.2), CFrame.new(0, -2.7, 0), c(rgb(255, 206, 70)))
	else
		block(m, Vector3.new(1.5, 0.45, 1.5), CFrame.new(0, 0, 0) * turn(45), LIGHT)
		block(m, Vector3.new(2, 1.7, 2), CFrame.new(0, -1, 0), c(rgb(226, 40, 92)))
		block(m, Vector3.new(1.3, 0.7, 1.3), CFrame.new(0, -2.1, 0), c(rgb(178, 24, 76)))
		for i = 0, 7 do -- little seeds
			block(m, Vector3.new(0.24, 0.34, 0.12), turn(i * 45 // 90 * 90) * CFrame.new(if i % 2 == 0 then -0.45 else 0.45, if i % 2 == 0 then -0.7 else -1.35, -1.02), c(rgb(255, 214, 120)), shine)
		end
	end
	return m
end

return M
