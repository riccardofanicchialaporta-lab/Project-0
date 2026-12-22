--!strict
-- The one look of every word in the world (D-124, D-129): round bold letters with a dark edge, wooden
-- boards. Used by the server's signs and name labels, so nothing in the world looks like another game.
local SignLook = {}

SignLook.WOOD = Color3.fromRGB(150, 98, 62)
SignLook.DARK = Color3.fromRGB(104, 66, 42)
SignLook.PLATE = Color3.fromRGB(84, 50, 34)
SignLook.CREAM = Color3.fromRGB(246, 238, 222)
SignLook.EDGE = Color3.fromRGB(44, 26, 24)
SignLook.GOLD = Color3.fromRGB(255, 214, 84)
SignLook.GREEN = Color3.fromRGB(150, 255, 120)
local BIG = Font.new("rbxasset://fonts/families/BuilderExtended.json", Enum.FontWeight.ExtraBold)

-- Gives a TextLabel the look (its size and place stay). `edge`: pixels of the dark edge.
function SignLook.Dress(label: TextLabel, color: Color3?, edge: number?): TextLabel
	label.BackgroundTransparency = 1
	label.FontFace = BIG
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 1
	local stroke = label:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	stroke.Thickness = edge or 2
	stroke.Color = SignLook.EDGE
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = label
	return label
end

-- A wooden plate with a darker frame around `board` (a Part whose thin side is `thin`: "X" or "Z").
function SignLook.Frame(board: BasePart, thin: string)
	board.Color, board.Material = SignLook.PLATE, Enum.Material.SmoothPlastic
	local s = board.Size
	local wide = if thin == "X" then s.Z else s.X
	local deep = if thin == "X" then s.X else s.Z
	local function bar(w: number, h: number, x: number, y: number)
		local p = Instance.new("Part")
		p.Name = "SignFrame"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size = if thin == "X" then Vector3.new(deep + 0.5, h, w) else Vector3.new(w, h, deep + 0.5)
		p.CFrame = board.CFrame * (if thin == "X" then CFrame.new(0, y, x) else CFrame.new(x, y, 0))
		p.Color, p.Material = SignLook.WOOD, Enum.Material.WoodPlanks
		p.Parent = board
	end
	bar(wide + 1.2, 0.8, 0, s.Y / 2)
	bar(wide + 1.2, 0.8, 0, -s.Y / 2)
	bar(0.8, s.Y, wide / 2, 0)
	bar(0.8, s.Y, -wide / 2, 0)
end

return SignLook
