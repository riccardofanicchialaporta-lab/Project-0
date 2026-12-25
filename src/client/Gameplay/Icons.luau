--!nonstrict
-- The game's own icons, drawn in one style (Art, D-146). They take the place of emoji on buttons and lists.
--   Icons.Make(parent, "farm", { Size = ... })   an unknown name shows its text instead
--   Icons.Set(icon, "egg")                        another picture in the same place
local Art = require(script.Parent:WaitForChild("Art")) :: any
local M = {}

function M.Has(id: string?): boolean
	return id ~= nil and Art.Icon(id) ~= nil
end

function M.Set(o: any, id: string)
	if o:GetAttribute("Icon") == id then
		return
	end
	o:SetAttribute("Icon", id)
	if o:IsA("ImageLabel") and Art.Icon(id) then
		Art.Put(o, Art.Icon(id))
	end
end

function M.Make(parent: Instance?, id: string, props: { [string]: any }?): any
	local o
	if Art.Icon(id) then
		o = Instance.new("ImageLabel")
		o.ScaleType = Enum.ScaleType.Fit
	else
		o = Instance.new("TextLabel")
		o.TextScaled, o.Text, o.TextColor3 = true, id, Color3.new(1, 1, 1)
		o.Font = Enum.Font.FredokaOne
	end
	o.BackgroundTransparency = 1
	o.Size = UDim2.fromOffset(36, 36)
	o:SetAttribute("Plain", true)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	M.Set(o, id)
	o.Parent = parent
	return o
end

return M
