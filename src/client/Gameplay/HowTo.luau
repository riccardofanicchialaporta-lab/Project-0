--!nonstrict
-- Shows a movement with a small moving picture of what the player is holding right now: the keys or
-- the mouse, the controller, or a thumb on the screen (TUTORIAL.md section 3, rule 3).
--   local h = HowTo.Make(parent, { Position = ... })   a box of 130 by 64
--   h.Show("move")  "look" | "press" | "hold" | "tap" | "run" | "jump" | "side" | "punch" | "none"
-- Changes by itself when the player takes another device.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit")) :: any
local Icons = require(script.Parent:WaitForChild("Icons")) :: any

local M = {}
local new, rgb, INK, WHITE = UiKit.New, Color3.fromRGB, UiKit.INK, UiKit.WHITE
local LIT = rgb(255, 214, 64)

local function device(): string
	local p = UserInputService.PreferredInput
	return if p == Enum.PreferredInput.Touch then "touch" elseif p == Enum.PreferredInput.Gamepad then "pad" else "keys"
end

-- a key cap; press(true) pushes it down and lights it
local function key(box: Instance, text: string, x: number, y: number, w: number, h: number, round: boolean?): any
	local z = box.ZIndex + 1
	local base = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = INK, ZIndex = z }, box)
	UiKit.Round(base, if round then h // 2 else 7)
	local top = new("TextLabel", { Position = UDim2.fromOffset(2, 1), Size = UDim2.new(1, -4, 1, -7), BackgroundColor3 = WHITE, TextColor3 = INK, FontFace = UiKit.HEAVY, TextScaled = true, Text = text, ZIndex = z + 1 }, base)
	UiKit.Round(top, if round then h // 2 else 6)
	new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2) }, top)
	return {
		press = function(on: boolean)
			top.Position = UDim2.fromOffset(2, if on then 5 else 1)
			top.BackgroundColor3 = if on then LIT else WHITE
		end,
		base = base,
	}
end

local function dot(box: Instance, size: number, color: Color3, t: number): Frame
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundColor3 = color, BackgroundTransparency = t, ZIndex = box.ZIndex + 1 }, box)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
	new("UIStroke", { Color = INK, Thickness = 3 }, f)
	return f
end

local function stick(box: Instance): Frame
	dot(box, 56, rgb(96, 100, 132), 0.2).Position = UDim2.fromOffset(65, 32)
	local knob = dot(box, 28, WHITE, 0)
	knob.ZIndex += 1
	return knob
end

local function thumb(box: Instance, size: number?): any
	return Icons.Make(box, "hand", { AnchorPoint = Vector2.new(0.4, 0.1), Size = UDim2.fromOffset(size or 46, size or 46), ZIndex = box.ZIndex + 4 })
end

-- a bar that fills while the key is down
local function bar(box: Instance): Frame
	local back = new("Frame", { Position = UDim2.fromOffset(66, 26), Size = UDim2.fromOffset(60, 14), BackgroundColor3 = INK, ZIndex = box.ZIndex + 1 }, box)
	UiKit.Round(back, 7)
	local fill = new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.new(0, 0, 1, -6), BackgroundColor3 = rgb(110, 230, 90), ZIndex = box.ZIndex + 2 }, back)
	UiKit.Round(fill, 4)
	return fill
end

local function mouse(box: Instance, right: boolean): (Frame, Frame)
	local z = box.ZIndex + 1
	local body = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(65, 32), Size = UDim2.fromOffset(40, 56), BackgroundColor3 = WHITE, ZIndex = z }, box)
	UiKit.Round(body, 18)
	new("UIStroke", { Color = INK, Thickness = 3 }, body)
	local part = new("Frame", { Position = UDim2.new(if right then 0.5 else 0, if right then 1 else 3, 0, 4), Size = UDim2.new(0.5, -4, 0, 20), BackgroundColor3 = LIT, ZIndex = z + 1 }, body)
	UiKit.Round(part, 9)
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(2, 24), BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = z + 2 }, body)
	return body, part
end

local HOLD, REST = 0.75, 0.55 -- seconds down, seconds up

-- each returns what happens at time t
local BUILD: { [string]: (Frame, string) -> (number) -> () } = {
	move = function(box, kind)
		if kind == "keys" then
			local w = key(box, "W", 50, 0, 30, 31)
			key(box, "A", 18, 32, 30, 31)
			key(box, "S", 50, 32, 30, 31)
			key(box, "D", 82, 32, 30, 31)
			return function(t)
				w.press(t % 1.4 < 0.9)
			end
		end
		local knob = stick(box)
		local hand = if kind == "touch" then thumb(box) else nil
		return function(t)
			local up = math.clamp(math.sin(t * 3) * 1.4, 0, 1) * 15
			knob.Position = UDim2.fromOffset(65, 32 - up)
			if hand then
				hand.Position = knob.Position
			end
		end
	end,
	look = function(box, kind)
		if kind == "keys" then
			local body = mouse(box, true)
			return function(t)
				body.Position = UDim2.fromOffset(65 + math.sin(t * 2.6) * 32, 32)
			end
		elseif kind == "pad" then
			local knob = stick(box)
			return function(t)
				knob.Position = UDim2.fromOffset(65 + math.sin(t * 2.6) * 15, 32)
			end
		end
		local hand = thumb(box, 54)
		return function(t)
			hand.Position = UDim2.fromOffset(65 + math.sin(t * 2.6) * 38, 8)
		end
	end,
	press = function(box, kind)
		local cap = if kind == "touch" then dot(box, 46, LIT, 0) else key(box, if kind == "pad" then "X" else "E", 42, 10, 46, 46, kind == "pad")
		local hand = if kind == "touch" then thumb(box) else nil
		if kind == "touch" then
			cap.Position = UDim2.fromOffset(56, 32)
		end
		return function(t)
			local down = t % 1 < 0.35
			if hand then
				cap.Size = UDim2.fromOffset(if down then 40 else 46, if down then 40 else 46)
				hand.Position = UDim2.fromOffset(60, if down then 26 else 36)
			else
				cap.press(down)
			end
		end
	end,
	hold = function(box, kind)
		local cap = if kind == "touch" then dot(box, 46, LIT, 0) else key(box, if kind == "pad" then "X" else "E", 10, 10, 46, 46, kind == "pad")
		local fill = bar(box)
		local hand = if kind == "touch" then thumb(box) else nil
		if kind == "touch" then
			cap.Position = UDim2.fromOffset(30, 30)
		end
		return function(t)
			local at = t % (HOLD + REST)
			local down = at < HOLD
			fill.Size = UDim2.new(if down then at / HOLD else 0, if down then -6 * at / HOLD else 0, 1, -6)
			if hand then
				hand.Position = UDim2.fromOffset(33, if down then 25 else 36)
			else
				cap.press(down)
			end
		end
	end,
	tap = function(box, kind)
		if kind == "keys" then
			local _, part = mouse(box, false)
			return function(t)
				part.BackgroundColor3 = if t % 1 < 0.4 then LIT else rgb(226, 228, 240)
			end
		elseif kind == "pad" then
			local cap = key(box, "A", 42, 10, 46, 46, true)
			return function(t)
				cap.press(t % 1 < 0.35)
			end
		end
		local hand = thumb(box, 56)
		return function(t)
			hand.Position = UDim2.fromOffset(60, if t % 1 < 0.35 then 4 else 14)
		end
	end,
	run = function(box, kind)
		local a = key(box, if kind == "keys" then "W" else "L3", 18, 12, 42, 42, kind ~= "keys")
		local b = if kind == "keys" then key(box, "W", 70, 12, 42, 42) else a
		return function(t)
			local at = t % 1.3
			a.press(at < 0.16)
			b.press(at > 0.3 and at < 1)
		end
	end,
	jump = function(box, kind)
		local text = if kind == "keys" then "Space" elseif kind == "pad" then "A" else "Jump"
		local cap = key(box, text, 24, 14, 82, 40, kind ~= "keys")
		return function(t)
			local at = t % 1.4
			cap.press(at < 0.14 or (at > 0.34 and at < 0.5))
		end
	end,
	side = function(box, kind)
		if kind ~= "keys" then
			local cap = key(box, "Dash", 24, 12, 82, 42, true)
			return function(t)
				cap.press(t % 1.2 < 0.3)
			end
		end
		local a, b = key(box, "D", 18, 12, 42, 42), key(box, "D", 70, 12, 42, 42)
		return function(t)
			local at = t % 1.3
			a.press(at < 0.16)
			b.press(at > 0.3 and at < 0.46)
		end
	end,
	punch = function(box, kind)
		if kind == "keys" then
			local _, part = mouse(box, false)
			return function(t)
				part.BackgroundColor3 = if t % 0.4 < 0.2 then LIT else rgb(226, 228, 240)
			end
		end
		local cap = key(box, if kind == "pad" then "RT" else "HIT", 38, 6, 54, 54, true)
		return function(t)
			cap.press(t % 0.4 < 0.2)
		end
	end,
}
M.Kinds = BUILD

function M.Make(parent: Instance, props: { [string]: any }?): any
	local box = new("Frame", { Name = "HowTo", Size = UDim2.fromOffset(130, 64), BackgroundTransparency = 1 }, nil)
	for k, v in pairs(props or {}) do
		box[k] = v
	end
	box:SetAttribute("Skip", true)
	box.Parent = parent
	local h: any = { frame = box, kind = "none" }
	local step: ((number) -> ())? = nil
	local from = 0
	local function build()
		for _, c in ipairs(box:GetChildren()) do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local make = BUILD[h.kind]
		step = if make then make(box, device()) else nil
		from = os.clock()
	end
	function h.Show(kind: string)
		if h.kind ~= kind then
			h.kind = kind
			box.Visible = BUILD[kind] ~= nil
			build()
		end
	end
	local a = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(build)
	local b = RunService.Heartbeat:Connect(function()
		if step and box.Visible then
			step(os.clock() - from)
		end
	end)
	box.Destroying:Connect(function()
		a:Disconnect()
		b:Disconnect()
	end)
	return h
end

return M
