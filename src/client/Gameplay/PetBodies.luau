--!nonstrict
-- D-123: the real look of every pet in the world, on this screen only. The server keeps its simple
-- bodies (a ball beside the player, a few blocks for a fighting pet or a Guardian) and tags them
-- "PetBody" with Species, Variant and Size. This module hides them, puts the block model of PetLooks
-- in their place and moves it: farm pets walk behind their player, fighting pets go where the
-- server says. Pets far away are not built at all.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Here = script.Parent
local ClientSettings = require(Here:WaitForChild("ClientSettings"))
local Looks = Here:WaitForChild("Looks")
local PetKit = require(Looks:WaitForChild("PetKit"))
local PetLooks = require(Looks:WaitForChild("PetLooks"))
local Cosmetics = require(Looks:WaitForChild("Cosmetics"))
local CosmeticsWorld = require(Here:WaitForChild("CosmeticsWorld"))

local player = Players.LocalPlayer
local M = {}
local TAG = "PetBody"
local SEE, FORGET = 130, 160 -- studs
local TALL = 3.5 -- studs, for a pet of size 1 (the models are 10 studs tall)
local CORE = { Body = true, Head = true, Wings = true, Tail = true }

type Entry = { body: BasePart, model: Model?, at: Vector3, turn: number, speed: number, seed: number, clock: number, size: number, stride: number }
local entries: { [BasePart]: Entry } = {}
local folder = Instance.new("Folder")
folder.Name = "NG_PetLooks"
folder.Parent = workspace

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Exclude

local function plain(body: BasePart, hide: boolean)
	local holder = body.Parent
	local parts = if holder and holder:IsA("Model") then holder:GetChildren() else { body }
	for _, p in ipairs(parts) do
		if p:IsA("BasePart") and (p == body or CORE[p.Name]) then
			p.LocalTransparencyModifier = if hide then 1 else 0
		end
	end
end

-- the hat, bow or crown this pet's player chose (finish plan part 7), or nil
local function wear(e: any): string?
	local owner = e.owner
	if not owner or not owner.Parent then
		owner = CosmeticsWorld.OwnerOf(e.body)
		e.owner = owner
	end
	return if owner then CosmeticsWorld.Worn(owner, "pet") else nil
end

local function drop(e: Entry)
	if e.model then
		e.model:Destroy()
		e.model = nil
	end
end

local function add(body: Instance)
	if not body:IsA("BasePart") or entries[body] or not body:IsDescendantOf(workspace) then
		return
	end
	entries[body] = { body = body, model = nil, at = body.Position, turn = 0, speed = 0, seed = math.random() * 9, clock = 0, size = 1, stride = 0 }
end
local function remove(body: Instance)
	local e = entries[body :: any]
	if e then
		entries[body :: any] = nil
		drop(e)
	end
end

local function floorUnder(at: Vector3, up: number, down: number): number?
	local hit = workspace:Raycast(at + Vector3.new(0, up, 0), Vector3.new(0, -(up + down), 0), ground)
	return hit and hit.Position.Y
end

-- A fighting pet does something of its own for a moment (a pounce, a jump, a roar): fn(t, cf) gets the
-- seconds since it began and where the pet stands (on the ground, looking along -Z), and returns where it
-- is instead, or nil to hide it. The server's body does not move: looks only.
local BACK = CFrame.Angles(0, math.pi, 0)
local function entryOf(owner: Instance): any
	for body, e in pairs(entries) do
		local value = body:FindFirstChild("Owner")
		if value and value:IsA("ObjectValue") and value.Value == owner then
			return e
		end
	end
	return nil
end
function M.Act(owner: Instance, seconds: number, fn: (t: number, cf: CFrame) -> CFrame?): boolean
	local e = entryOf(owner)
	if not e or not e.model then
		return false
	end
	e.act = { from = os.clock(), seconds = seconds, fn = fn }
	return true
end
function M.Hide(owner: Instance, seconds: number)
	M.Act(owner, seconds, function()
		return nil
	end)
end
-- species and where it stands (looking along -Z), or nil
function M.Where(owner: Instance): (string?, CFrame?)
	local e = entryOf(owner)
	if not e or not e.model then
		return nil, nil
	end
	return e.body:GetAttribute("Species"), CFrame.new(e.at) * CFrame.Angles(0, e.turn, 0) * BACK
end

-- Moonbond: the pet grows into its spirit form, with a line of light around it, and shrinks back.
local SPIRIT = 1.75
local function spirit(e: any, model: Model, passed: number)
	local ball = e.body.Parent and e.body.Parent:FindFirstChild("Spirit")
	if ball and ball:IsA("BasePart") then
		ball.LocalTransparencyModifier = 1
	end
	local want = if ball then SPIRIT else 1
	local grow = e.grow or 1
	if ball and not e.halo then
		local halo = Instance.new("Highlight")
		halo.DepthMode = Enum.HighlightDepthMode.Occluded
		local look = PetLooks.Looks[e.body:GetAttribute("Species")]
		halo.FillColor = Color3.fromHex(look and look[5] or "9CF07C") -- (the few hand-made pets have no colour list)
		halo.OutlineColor = halo.FillColor:Lerp(Color3.new(1, 1, 1), 0.45)
		halo.FillTransparency = 0.82
		halo.OutlineTransparency = 0.1
		halo.Adornee = model
		halo.Parent = model
		e.halo = halo
	elseif not ball and e.halo and grow < 1.1 then
		e.halo:Destroy()
		e.halo = nil
	end
	if math.abs(want - grow) > 0.01 then
		grow += (want - grow) * (1 - math.exp(-7 * passed))
		if math.abs(want - grow) < 0.03 then
			grow = want
		end
		e.grow = grow
		model:ScaleTo((model:GetAttribute("Built") or 1) * TALL / 10 * e.size * grow)
	end
end

local building = 0
local function build(e: Entry)
	local species = e.body:GetAttribute("Species")
	if type(species) ~= "string" or not PetLooks.Looks[species] then
		return -- no look for it: the server's simple body stays
	end
	building = 1
	local m = PetLooks.Build(species, 1, e.body:GetAttribute("Variant"));
	(e :: any).wears = wear(e)
	Cosmetics.Dress(m, (e :: any).wears)
	e.size = tonumber(e.body:GetAttribute("Size")) or 1
	m:ScaleTo(m:GetScale() * TALL / 10 * e.size)
	m.Name = "Look_" .. species
	m.Parent = folder
	e.model = m
	e.at = e.body.Position;
	(e :: any).grow, (e :: any).halo = 1, nil
end

local lastFilter = 0
local function step(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local now = os.clock()
	building = 0
	if now - lastFilter > 1 then -- the ground is everything except people and pets
		lastFilter = now
		local skip: { Instance } = { folder, camera }
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Character then
				table.insert(skip, p.Character)
			end
		end
		local combat = workspace:FindFirstChild("CombatPets")
		if combat then
			table.insert(skip, combat)
		end
		ground.FilterDescendantsInstances = skip
	end
	local low = ClientSettings.Get("lowEffects") == true
	for body, e in pairs(entries) do
		if not body.Parent then
			remove(body)
			continue
		end
		local far = (body.Position - eye).Magnitude
		local mine = player.Character ~= nil and body:IsDescendantOf(player.Character)
		local gone = mine and player:GetAttribute("InFight") == true -- farm pets stay out of fights (D-085)
		if PetLooks.Looks[body:GetAttribute("Species") or ""] then
			plain(body, true) -- every frame: Roblox's camera shows the ball beside its player again whenever it moves in or out
		end
		if not e.model then
			if far < SEE and building == 0 and not gone then
				build(e) -- at most one a frame
			end
			if not e.model then
				continue
			end
		elseif far > FORGET or gone or (e :: any).wears ~= wear(e) then
			drop(e)
			continue
		end
		e.clock += dt
		-- near pets move every frame, far ones a few times a second
		if (far > 45 or low) and not (e :: any).act then
			if e.clock < (if far > 80 then 0.15 else 0.05) then
				continue
			end
		end
		local passed = math.min(e.clock, 0.25)
		e.clock = 0
		local model = e.model :: Model
		local scale = e.size
		if body:GetAttribute("Follow") then
			-- walks to its place behind the player
			local goal = body.Position
			local gap = goal - e.at
			if gap.Magnitude > 45 then
				e.at = goal
				gap = Vector3.zero
			end
			local flat = Vector3.new(gap.X, 0, gap.Z)
			local pull = 1 - math.exp(-5.5 * passed)
			local before = e.at
			local to = e.at + flat * (if flat.Magnitude > 0.7 then pull else 0)
			local y = floorUnder(Vector3.new(to.X, goal.Y, to.Z), 3, 14) or goal.Y - 3
			local ny = e.at.Y + (y - e.at.Y) * (1 - math.exp(-14 * passed))
			e.at = Vector3.new(to.X, ny, to.Z)
			local moved = Vector3.new(e.at.X - before.X, 0, e.at.Z - before.Z)
			e.speed = e.speed + (moved.Magnitude / math.max(passed, 0.001) - e.speed) * math.min(1, passed * 10)
			local want = e.turn
			if e.speed > 1.5 and moved.Magnitude > 0.001 then
				want = math.atan2(moved.X, moved.Z)
			else
				local _, turn = body.CFrame:ToOrientation()
				want = turn + math.pi -- still: looks where its player looks
			end
			local diff = (want - e.turn + math.pi) % (2 * math.pi) - math.pi
			e.turn += diff * (1 - math.exp(-9 * passed))
		else
			-- a fighting pet or a Guardian: exactly where the server's body is
			local cf = body.CFrame
			local low_ = cf.Position.Y - 0.95 * scale
			local y = floorUnder(cf.Position, 0.5, 2.6 * scale)
			local before = e.at
			local ny = if y and math.abs(y - low_) < 1.3 * scale then y else low_
			e.at = Vector3.new(cf.X, before.Y + (ny - before.Y) * (1 - math.exp(-25 * passed)), cf.Z)
			local moved = Vector3.new(e.at.X - before.X, 0, e.at.Z - before.Z)
			e.speed = e.speed + (moved.Magnitude / math.max(passed, 0.001) - e.speed) * math.min(1, passed * 12)
			local _, turn = cf:ToOrientation()
			e.turn = turn + math.pi
		end
		-- steps: a hop and a lean that go with the speed
		e.stride += passed * math.clamp(e.speed, 0, 26) * 0.55 / math.max(0.6, scale)
		local run = math.clamp(e.speed / 14, 0, 1)
		local hop = math.abs(math.sin(e.stride)) * 0.75 * run * scale
		local cf = CFrame.new(e.at + Vector3.new(0, hop, 0)) * CFrame.Angles(0, e.turn, 0) * CFrame.Angles(0.16 * run + math.sin(e.stride * 2) * 0.07 * run, 0, math.sin(e.stride) * 0.06 * run)
		if not body:GetAttribute("Follow") then
			pcall(spirit, e, model, passed) -- a look may fail; the pets must not
			local act = (e :: any).act
			if act then
				local rate = RunService:IsStudio() and workspace:GetAttribute("FxRate") -- tests: slow motion, like FxStage
				if rate then
					act.from += dt * (1 - rate)
				end
				local t = now - act.from
				if t >= act.seconds then
					(e :: any).act = nil
				else
					local ok, where = pcall(act.fn, t, CFrame.new(e.at) * CFrame.Angles(0, e.turn, 0) * BACK)
					if not ok then
						(e :: any).act = nil
						warn("[PetBodies] act: " .. tostring(where))
					end
					cf = if ok and where then where * BACK else CFrame.new(0, 5000, 0)
				end
			end
		end
		PetKit.Pose(model, cf, now + e.seed, if run > 0.3 then 0 else 0.02)
	end
end

function M.Init()
	for _, b in ipairs(CollectionService:GetTagged(TAG)) do
		add(b)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	RunService:BindToRenderStep("NG_PetBodies", Enum.RenderPriority.Character.Value + 5, function(dt)
		local ok, err = pcall(step, dt)
		if not ok then
			warn("[PetBodies] " .. tostring(err))
			RunService:UnbindFromRenderStep("NG_PetBodies") -- the server's simple bodies stay
			for body, e in pairs(entries) do
				drop(e)
				plain(body, false)
			end
		end
	end)
end

return M
