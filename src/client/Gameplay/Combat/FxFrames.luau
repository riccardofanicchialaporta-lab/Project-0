--!strict
-- Impact frames (D-100): for a Full Bloom the whole picture turns stark for two blinks, first
-- bright with dark fighters, then dark with bright fighters.
-- Safety: switched off together with the camera shake and when the device asks for reduced
-- motion or "Fewer flashes" is on (Stage 24A), and never again within MIN_GAP, so there are never more than 3 flashes in a second.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local World = require(script.Parent:WaitForChild("FxWorld")) :: any
local ClientSettings = require(script.Parent.Parent:WaitForChild("ClientSettings"))

local FxFrames = {}

local MIN_GAP = 0.8 -- seconds between two pairs of flashes
local HOLD = 0.03 -- each half: two frames at 60 a second

local enabled = true
local lastAt = -math.huge
local effect: ColorCorrectionEffect? = nil
local lit: { Highlight } = {}
local stamp = 0

local function ensure(): ColorCorrectionEffect
	local folder = World.Get()
	local e = effect
	if not e or not e.Parent then
		local made = Instance.new("ColorCorrectionEffect")
		made.Name = "CombatImpactFrame"
		made.Enabled = false
		made.Parent = Lighting
		effect = made
		e = made
	end
	if #lit == 0 or not lit[1].Parent then
		lit = {}
		for i = 1, 2 do
			local h = Instance.new("Highlight")
			h.Name = "ImpactFrame" .. i
			h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			h.FillTransparency = 0
			h.OutlineTransparency = 1
			h.Enabled = false
			h.Parent = folder
			table.insert(lit, h)
		end
	end
	return e :: ColorCorrectionEffect
end

local function off()
	local e = effect
	if e then
		e.Enabled = false
	end
	for _, h in ipairs(lit) do
		h.Enabled = false
		h.Adornee = nil
	end
end

local function hold(seconds: number)
	local from = os.clock()
	while os.clock() - from < seconds do
		RunService.PreRender:Wait()
	end
end

function FxFrames.Play(a: Model?, b: Model?, color: Color3)
	local now = os.clock()
	if not enabled or GuiService.ReducedMotionEnabled or ClientSettings.Get("reduceFlashing") or now - lastAt < MIN_GAP then
		return
	end
	lastAt = now
	stamp += 1
	local mine = stamp
	local e = ensure()
	local function paint(fill: Color3, brightness: number)
		e.Saturation = -1
		e.Contrast = 1.6
		e.Brightness = brightness
		e.TintColor = color:Lerp(Color3.new(1, 1, 1), 0.7)
		e.Enabled = true
		for i, model in pairs({ a, b } :: { [number]: Model? }) do
			local h = lit[i]
			h.Adornee = model
			h.FillColor = fill
			h.Enabled = model ~= nil
		end
	end
	paint(Color3.new(0, 0, 0), 0.35)
	task.spawn(function()
		hold(HOLD)
		if stamp == mine then
			paint(Color3.new(1, 1, 1), -0.35)
			hold(HOLD)
		end
		if stamp == mine then
			off()
		end
	end)
end

function FxFrames.Reset()
	stamp += 1
	off()
end

function FxFrames.SetEnabled(on: boolean)
	enabled = on
	if not on then
		FxFrames.Reset()
	end
end

return FxFrames
