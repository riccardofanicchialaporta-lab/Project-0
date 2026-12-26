--!nonstrict
-- The little theatre behind every ultimate and pet move: blocks and pet models from one pool.
-- An act is a function of its own time: step(t) puts every thing where it belongs at t, so what is seen
-- never drifts from the server's times, and a test can hold any moment still (Stage.Hold).
--   local a = Stage.Act(seconds)
--   local box = a:Box(size, color, material?, alpha?, shape?)     box:Set(cf, scale?)  box:Show(0..1)
--   local prop = a:Prop({ { size, offset, color, material?, alpha?, shape? }, ... })    the same calls
--   local pet = a:Pet(species, tall, finish?)                     pet:Set(cf, clock?, mood?)
--   a:At(time, fn)   once, for sparks and sounds                   a.step = function(t) ... end
-- Everything goes back to the pool when the act ends. Nothing runs while no act is on.
local World = require(script.Parent:WaitForChild("FxWorld"))
local ClientSettings = require(script.Parent.Parent:WaitForChild("ClientSettings"))
local Looks = script.Parent.Parent:WaitForChild("Looks")
local PetKit = require(Looks:WaitForChild("PetKit"))
local PetLooks = require(Looks:WaitForChild("PetLooks"))
local UserInputService = game:GetService("UserInputService")

local Stage = {}
local FAR = CFrame.new(0, 5000, 0)
local MOST = 420 -- parts; an act that wants more gets things that are not drawn
local KEEP_PETS = 8 -- spare pet models that wait for the next act
local TURN = CFrame.Angles(0, math.pi, 0) -- pet models look along +Z, everything here along -Z

local free: { Part } = {}
local made = 0
local generation = 0
local spare: { any } = {} -- { key, model }
local acts: { any } = {}
local moved: { BasePart } = {}
local frames: { CFrame } = {}

-- "Low effects" and phones: fewer extras. Warnings, and the thing that hits, are never less.
function Stage.Few(n: number): number
	local low = ClientSettings.Get("lowEffects") == true
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	return math.max(1, math.floor(n * (if low then 0.4 elseif touch then 0.65 else 1) + 0.5))
end

local function take(): Part?
	local folder, _, now = World.Get()
	if now ~= generation then
		generation, made = now, 0
		table.clear(free)
	end
	local p = table.remove(free)
	if p then
		return p
	end
	if made >= MOST then
		return nil
	end
	made += 1
	p = World.Part("Stage" .. made, folder)
	p.CFrame = FAR
	return p
end

local Thing = {}
Thing.__index = Thing
-- scale: 1 = as made. The parts move together at the end of the frame.
function Thing:Set(cf: CFrame, scale: number?)
	local k = scale or 1
	if k <= 0.01 then
		self:Hide()
		return
	end
	self.hidden = false
	local grow = self.scale ~= k
	self.scale = k
	for i, p in self.parts do
		if grow then
			p.Size = self.sizes[i] * k
		end
		local o = self.offsets[i]
		table.insert(moved, p)
		table.insert(frames, cf * (if k == 1 then o else CFrame.new(o.Position * k) * o.Rotation))
	end
end
-- one block only: another size
function Thing:Size(size: Vector3)
	self.sizes[1] = size
	self.scale = -1
end
function Thing:Hide()
	if not self.hidden then
		self.hidden = true
		for _, p in self.parts do
			table.insert(moved, p)
			table.insert(frames, FAR)
		end
	end
end
function Thing:Show(k: number)
	k = math.clamp(k, 0, 1)
	if k ~= self.shown then
		self.shown = k
		for i, p in self.parts do
			p.Transparency = 1 - self.alphas[i] * k
		end
	end
end
function Thing:Color(c: Color3)
	for _, p in self.parts do
		p.Color = c
	end
end

local Pet = {}
Pet.__index = Pet
function Pet:Set(cf: CFrame, clock: number?, mood: number?)
	if not self.model.Parent then
		self.model.Parent = World.Get()
	end
	PetKit.Pose(self.model, cf * TURN, clock or 0, mood or 0)
end
function Pet:Hide()
	self.model.Parent = nil
end
function Pet:Show(k: number)
	k = math.clamp(k, 0, 1)
	if k ~= self.shown then
		self.shown = k
		for p, alpha in self.alphas do
			p.Transparency = 1 - alpha * k
		end
	end
end

local Act = {}
Act.__index = Act
function Act:Prop(list: { any })
	local th = setmetatable({ parts = {}, offsets = {}, sizes = {}, alphas = {}, scale = 1, shown = 1, hidden = true }, Thing)
	local calm = ClientSettings.Get("reduceFlashing") == true -- "Fewer flashes": the same blocks, without the glow
	for _, d in list do
		local p = take()
		if p then
			local alpha = d[5] or 1
			p.Shape = d[6] or Enum.PartType.Block
			local color = d[3]
			if d[4] == Enum.Material.Neon then -- full bright neon burns out to white on our pale grounds: a little deeper keeps its colour
				local h, s, v = color:ToHSV()
				color = Color3.fromHSV(h, if s < 0.06 then s else math.clamp(s * 1.15, 0.48, 1), math.min(v, if s < 0.06 then 0.9 else 0.84))
			end
			p.Size, p.Color, p.Material, p.Transparency = d[1], color, d[4] or Enum.Material.SmoothPlastic, 1 - alpha
			if calm and p.Material == Enum.Material.Neon then
				p.Material = Enum.Material.SmoothPlastic
			end
			table.insert(th.parts, p)
			table.insert(th.sizes, d[1])
			table.insert(th.offsets, d[2])
			table.insert(th.alphas, alpha)
		end
	end
	table.insert(self.things, th)
	return th
end
local ONE = CFrame.identity
function Act:Box(size: Vector3, color: Color3, material: Enum.Material?, alpha: number?, shape: Enum.PartType?)
	return self:Prop({ { size, ONE, color, material, alpha, shape } })
end

-- finish: { color, how much of it (0 to 1), material?, alpha? }: a stone hound, a shadow, a spirit
function Act:Pet(species: string, tall: number, finish: any?)
	local key = species .. (if finish then finish[1]:ToHex() .. tostring(finish[2]) .. tostring(finish[3]) .. tostring(finish[4]) else "")
	local model
	for i, s in spare do
		if s.key == key then
			model = table.remove(spare, i).model
			break
		end
	end
	if not model then
		model = PetLooks.Build(species, 1)
		model.Name = "Stage_" .. species
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.CastShadow = false
				if finish then
					local glows = p.Material == Enum.Material.Neon
					if not glows then
						p.Color = p.Color:Lerp(finish[1], finish[2])
						p.Material = finish[3] or p.Material
					end
					p.Transparency = 1 - (1 - p.Transparency) * (if glows then 1 else finish[4] or 1)
				end
				p:SetAttribute("Alpha", 1 - p.Transparency)
			end
		end
	end
	local built = model:GetAttribute("Built") or model:GetScale()
	model:ScaleTo(built * tall / 10)
	local pet = setmetatable({ model = model, key = key, alphas = {}, shown = 1 }, Pet)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local alpha = p:GetAttribute("Alpha") or 1
			pet.alphas[p] = alpha
			p.Transparency = 1 - alpha
		end
	end
	table.insert(self.pets, pet)
	return pet
end
function Act:At(time: number, fn: () -> ())
	table.insert(self.cues, { time = time, fn = fn })
end

local function finish(a: any)
	if a.done then
		return
	end
	a.done = true
	for _, th in a.things do
		for _, p in th.parts do
			p.Transparency = 1
			p.CFrame = FAR
			if p.Parent then
				table.insert(free, p)
			end
		end
	end
	for _, pet in a.pets do
		pet.model.Parent = nil
		if #spare < KEEP_PETS then
			table.insert(spare, { key = pet.key, model = pet.model })
		else
			table.remove(spare, 1).model:Destroy()
			table.insert(spare, { key = pet.key, model = pet.model })
		end
	end
	table.clear(a.things)
	table.clear(a.pets)
	if a.onEnd then
		a.onEnd()
	end
end
-- ends it now, or after a short fade
function Act:Stop(fade: number?)
	if fade and not self.done then
		local t = os.clock() - self.from
		self.life = math.min(self.life, t + fade)
		self.fadeFrom, self.fade = t, fade
	else
		finish(self)
	end
end

local function play(a: any, t: number, still: boolean?)
	for i = #a.cues, 1, -1 do
		local cue = a.cues[i]
		if t >= cue.time then
			table.remove(a.cues, i)
			if not still then
				cue.fn()
			end
		end
	end
	a.step(t)
	if a.fadeFrom then
		local k = 1 - (t - a.fadeFrom) / a.fade
		for _, th in a.things do
			th:Show(math.min(th.shown, k))
		end
		for _, pet in a.pets do
			pet:Show(math.min(pet.shown, k))
		end
	end
end
local function flush()
	if #moved > 0 then
		workspace:BulkMoveTo(moved, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moved)
		table.clear(frames)
	end
end

local STUDIO = game:GetService("RunService"):IsStudio()
local wake = World.Register(function(dt: number, now: number): boolean
	local rate = STUDIO and workspace:GetAttribute("FxRate") -- tests: 0.1 = ten times slower, to look at it
	for i = #acts, 1, -1 do
		local a = acts[i]
		if rate then
			a.from += dt * (1 - rate)
		end
		local t = now - a.from
		local ok, err = true, nil
		if not a.done and t < a.life then
			ok, err = pcall(play, a, t)
		end
		if not ok then
			warn("[FxStage] " .. tostring(err))
		end
		if a.done or not ok or t >= a.life then
			table.remove(acts, i)
			finish(a)
		end
	end
	flush()
	return #acts > 0
end)

-- An act that lives `seconds`. Set a.step before the next frame.
function Stage.Act(seconds: number)
	local a = setmetatable({ life = seconds, from = os.clock(), things = {}, pets = {}, cues = {}, step = function() end }, Act)
	if not Stage.still then
		table.insert(acts, a)
		wake()
	end
	return a
end
-- For tests: acts made between Still(true) and Still(false) do not run; Hold shows one at time t.
function Stage.Still(on: boolean)
	Stage.still = on or nil
end
function Stage.Hold(a: any, t: number)
	play(a, t, true)
	flush()
end
function Stage.Parts(): (number, number)
	return made, made - #free
end

----------------------------------------------------------------------------------------------
-- Curves and warnings that every act uses
----------------------------------------------------------------------------------------------
local clamp = math.clamp
function Stage.K(t: number, from: number, seconds: number): number
	return clamp((t - from) / math.max(seconds, 1e-3), 0, 1)
end
function Stage.Out(k: number): number
	return 1 - (1 - k) ^ 3
end
function Stage.In(k: number): number
	return k * k * k
end
function Stage.Back(k: number): number -- a little too far, then back: a block that pops up
	local c = k - 1
	return 1 + 2.7 * c * c * c + 1.7 * c * c
end
-- up in `rise`, stays, gone at `gone` after `fall` seconds
function Stage.Pop(t: number, at: number, rise: number, hold: number, fall: number): number
	if t < at then
		return 0
	elseif t < at + rise then
		return Stage.Back((t - at) / rise)
	end
	return 1 - Stage.In(clamp((t - at - rise - hold) / fall, 0, 1))
end

local layer = 0
local function lift(): number -- flat things never lie in the same plane
	layer = (layer + 1) % 6
	return 0.08 + layer * 0.02
end
local N, S = Enum.Material.Neon, Enum.Material.SmoothPlastic
local function flat(at: Vector3, y: number, angle: number): CFrame
	return CFrame.new(at.X, at.Y + y, at.Z) * CFrame.Angles(0, angle, 0)
end

-- A circle of dashes that is exactly where it hits; the inside fills up until it does.
function Act:Circle(radius: number, edge: Color3, inside: Color3, n: number?)
	local count = n or clamp(math.floor(radius * 1.8), 12, 32)
	local y = lift()
	local dash = Vector3.new(2 * math.pi * radius / count * 0.62, 0.1, math.clamp(radius * 0.06, 0.32, 0.7))
	local dashes = {}
	for i = 1, count do
		dashes[i] = self:Box(dash, edge, N)
	end
	local fill = self:Box(Vector3.new(0.05, 1, 1), inside, S, 0.45, Enum.PartType.Cylinder)
	local floor = self:Box(Vector3.new(0.05, radius * 2, radius * 2), inside, S, 0.16, Enum.PartType.Cylinder)
	local mark = {}
	-- k: 0 to 1, how close the hit is. show: 0 to 1
	function mark:Set(at: Vector3, k: number, show: number?)
		local s = show or 1
		local r = radius - dash.Z / 2
		for i, d in dashes do
			local a = i / count * 2 * math.pi + k * 0.5
			d:Set(flat(at, y + 0.02, a) * CFrame.new(0, 0, -r))
			d:Show(s)
		end
		local lie = CFrame.new(at.X, at.Y + y, at.Z) * CFrame.Angles(0, 0, math.pi / 2)
		local w = math.max(0.1, radius * 2 * k)
		fill:Size(Vector3.new(0.05, w, w))
		fill:Set(lie)
		fill:Show(s)
		floor:Set(lie - Vector3.new(0, 0.03, 0))
		floor:Show(s)
	end
	function mark:Hide()
		for _, d in dashes do
			d:Hide()
		end
		fill:Hide()
		floor:Hide()
	end
	return mark
end

-- A lane: two edges, a filling floor and arrows that show the way.
function Act:Lane(half: number, length: number, edge: Color3, inside: Color3)
	local y = lift()
	local sides = { self:Box(Vector3.new(0.3, 0.1, length), edge, N), self:Box(Vector3.new(0.3, 0.1, length), edge, N) }
	local fill = self:Box(Vector3.new(half * 2, 0.05, 1), inside, S, 0.42)
	local floor = self:Box(Vector3.new(half * 2, 0.05, length), inside, S, 0.16)
	local arrows = {}
	local wing = Vector3.new(math.min(half, 3) * 0.95, 0.08, 0.45)
	for i = 1, 3 do
		arrows[i] = self:Prop({
			{ wing, CFrame.new(-wing.X * 0.36, 0, 0) * CFrame.Angles(0, 0.7, 0), edge, N, 0.8 },
			{ wing, CFrame.new(wing.X * 0.36, 0, 0) * CFrame.Angles(0, -0.7, 0), edge, N, 0.8 },
		})
	end
	local mark = {}
	function mark:Set(base: CFrame, k: number, show: number?)
		local s = show or 1
		local cf = base + Vector3.new(0, y, 0)
		for i, side in sides do
			side:Set(cf * CFrame.new((i * 2 - 3) * (half - 0.15), 0.02, -length / 2))
			side:Show(s)
		end
		local z = math.max(0.1, length * k)
		fill:Size(Vector3.new(half * 2, 0.05, z))
		fill:Set(cf * CFrame.new(0, 0, -z / 2))
		fill:Show(s)
		floor:Set(cf * CFrame.new(0, -0.03, -length / 2))
		floor:Show(s)
		for i, arrow in arrows do
			local along = ((i - 1) / 3 + k * 0.66) % 1
			arrow:Set(cf * CFrame.new(0, 0.05, -length * along))
			arrow:Show(s * math.sin(along * math.pi))
		end
	end
	function mark:Hide()
		for _, side in sides do
			side:Hide()
		end
		fill:Hide()
		floor:Hide()
		for _, arrow in arrows do
			arrow:Hide()
		end
	end
	return mark
end

return Stage
