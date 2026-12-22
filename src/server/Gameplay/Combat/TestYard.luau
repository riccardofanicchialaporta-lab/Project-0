--!strict
-- Stage 13: the test yard. One walled duel ground beside the Arena (COMBAT_DESIGN 6 and 10),
-- built by the server when the game starts: 2 low walls, 1 ramp, 1 platform, 3 trees, three
-- training dummies and a fighter stand. Grey placeholder parts only.
--
-- Where it goes: the server looks at the real map. It lays a 1-stud grid over the ground around
-- the Arena, marks every cell that is open field with nothing on it, and takes the clear spot
-- nearest to the Arena for the largest size in Config.Combat.yard.sizes that fits. The door is
-- put on the side facing the Arena, with a clear patch in front of it. Nothing on the map is
-- moved, hidden or deleted. Config.Combat.yard.fixed skips the search.
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Log = require(Gameplay.Log)
local Zones = require(script.Parent.Zones)

local TestYard = {}

local C = Config.Combat
local Y = C.yard
local PORCH_DEPTH = 10

export type Pedestal = { part: BasePart, prompt: ProximityPrompt, pick: string }
export type Info = {
	model: Model,
	cf: CFrame, -- middle of the yard on the ground; -Z looks out of the door
	sizeX: number, -- inside size across (along the door wall)
	sizeZ: number, -- inside size from the door wall to the far wall
	floorY: number,
	door: CFrame, -- a spot just inside the door, facing in
	dummySpots: { CFrame },
	pedestals: { Pedestal },
	note: string, -- how the place was chosen, for the log and the test hook
}
type Rect = { x1: number, x2: number, z1: number, z2: number }
type Spot = { cf: CFrame, sizeX: number, sizeZ: number, doorOffset: number, note: string }

local OUT: { [string]: Vector3 } = {
	W = Vector3.new(-1, 0, 0),
	E = Vector3.new(1, 0, 0),
	N = Vector3.new(0, 0, -1),
	S = Vector3.new(0, 0, 1),
}

local function startsWithAny(name: string, list: { string }): boolean
	for _, prefix in ipairs(list) do
		if string.sub(name, 1, #prefix) == prefix then
			return true
		end
	end
	return false
end

local function arenaRect(map: Instance): Rect?
	local arena = map:FindFirstChild(Y.arenaName)
	if not arena then
		for _, child in ipairs(map:GetChildren()) do
			if string.find(child.Name, "Arena", 1, true) then
				arena = child
				break
			end
		end
	end
	if not arena then
		return nil
	end
	local rect: Rect? = nil
	for _, d in ipairs(arena:GetDescendants()) do
		if d:IsA("BasePart") then
			local r = Zones.RectOf(d)
			if rect then
				rect.x1, rect.x2 = math.min(rect.x1, r.x1), math.max(rect.x2, r.x2)
				rect.z1, rect.z2 = math.min(rect.z1, r.z1), math.max(rect.z2, r.z2)
			else
				rect = r
			end
		end
	end
	return rect
end

-- Door positions along the door wall that keep clear of the fighter stand (left) and the ramp (right).
local function doorOffsets(halfX: number): { number }
	local half = Y.entranceWidth / 2
	local lo = -halfX + 10 + half
	local hi = math.min(0.8 * halfX, halfX - 6) - 6.5 - half
	local out = {}
	for _, f in ipairs({ 0, 0.2, 0.4, -0.2 }) do
		local e = f * halfX
		if e >= lo and e <= hi then
			table.insert(out, e)
		end
	end
	if #out == 0 then
		table.insert(out, math.clamp(0, lo, math.max(lo, hi)))
	end
	return out
end

-- Looks for a clear place. Yields now and then, so a slow search never freezes the server.
local function search(map: Instance, arena: Rect): Spot?
	local R = Y.searchRadius
	local x0, z0 = math.floor(arena.x1 - R), math.floor(arena.z1 - R)
	local W, H = math.ceil(arena.x2 + R) - x0, math.ceil(arena.z2 + R) - z0
	local blocked: { number } = table.create(W * H, 1)
	local function fill(ix1: number, iz1: number, ix2: number, iz2: number, value: number)
		ix1, iz1 = math.max(ix1, 0), math.max(iz1, 0)
		ix2, iz2 = math.min(ix2, W - 1), math.min(iz2, H - 1)
		for iz = iz1, iz2 do
			local base = iz * W + 1
			for ix = ix1, ix2 do
				blocked[base + ix] = value
			end
		end
	end
	local grounds: { Rect }, obstacles: { Rect } = {}, {}
	for _, d in ipairs(map:GetDescendants()) do
		if d:IsA("BasePart") then
			local r = Zones.RectOf(d)
			if r.x2 > x0 and r.x1 < x0 + W and r.z2 > z0 and r.z1 < z0 + H then
				if startsWithAny(d.Name, Y.groundNames) then
					table.insert(grounds, r)
				elseif not startsWithAny(d.Name, Y.ignoreNames) then
					table.insert(obstacles, r)
				end
			end
		end
	end
	-- open ground: only cells that lie fully on the slab
	for _, r in ipairs(grounds) do
		fill(math.ceil(r.x1 - x0), math.ceil(r.z1 - z0), math.floor(r.x2 - x0) - 1, math.floor(r.z2 - z0) - 1, 0)
	end
	task.wait()
	-- anything else on the map: every cell it touches
	for _, r in ipairs(obstacles) do
		fill(math.floor(r.x1 - x0), math.floor(r.z1 - z0), math.ceil(r.x2 - x0) - 1, math.ceil(r.z2 - z0) - 1, 1)
	end
	task.wait()
	-- running totals, so "is this rectangle clear?" is four lookups
	local SW = W + 1
	local sat: { number } = table.create(SW * (H + 1), 0)
	for iz = 1, H do
		local rowSum = 0
		local base, prev, cells = iz * SW, (iz - 1) * SW, (iz - 1) * W
		for ix = 1, W do
			rowSum += blocked[cells + ix]
			sat[base + ix + 1] = sat[prev + ix + 1] + rowSum
		end
	end
	task.wait()
	local function taken(ix1: number, iz1: number, ix2: number, iz2: number): number
		if ix1 < 0 or iz1 < 0 or ix2 > W or iz2 > H then
			return 1
		end
		return sat[iz2 * SW + ix2 + 1] - sat[iz2 * SW + ix1 + 1] - sat[iz1 * SW + ix2 + 1] + sat[iz1 * SW + ix1 + 1]
	end
	local function worldFree(x1: number, z1: number, x2: number, z2: number): boolean
		return taken(math.floor(x1 - x0), math.floor(z1 - z0), math.ceil(x2 - x0), math.ceil(z2 - z0)) == 0
	end

	local pad = Y.wallThickness + Y.margin
	for _, size in ipairs(Y.sizes) do
		local sx, sz = size[1], size[2]
		local ox, oz = sx + 2 * pad, sz + 2 * pad
		local best: Spot? = nil
		local bestScore = math.huge
		for iz = 0, H - oz do
			if iz % 128 == 127 then
				task.wait()
			end
			for ix = 0, W - ox do
				if taken(ix, iz, ix + ox, iz + oz) == 0 then
					local X1, Z1 = x0 + ix, z0 + iz
					local X2, Z2 = X1 + ox, Z1 + oz
					local gapX = math.max(arena.x1 - X2, X1 - arena.x2, 0)
					local gapZ = math.max(arena.z1 - Z2, Z1 - arena.z2, 0)
					local gap = math.sqrt(gapX * gapX + gapZ * gapZ)
					if gap < bestScore then
						local primary: string
						if gapX >= gapZ then
							primary = if X1 >= arena.x2 then "W" else "E"
						else
							primary = if Z1 >= arena.z2 then "N" else "S"
						end
						local sides = { primary }
						for _, s in ipairs({ "W", "E", "N", "S" }) do
							if s ~= primary then
								table.insert(sides, s)
							end
						end
						local centre = Vector3.new((X1 + X2) / 2, 0, (Z1 + Z2) / 2)
						for k, side in ipairs(sides) do
							local alongZ = side == "W" or side == "E" -- the door wall runs north-south
							local halfX = (if alongZ then sz else sx) / 2
							local halfZ = (if alongZ then sx else sz) / 2
							local cf = CFrame.lookAt(centre, centre + OUT[side])
							for _, e in ipairs(doorOffsets(halfX)) do
								local score = gap + (k - 1) * 6 + math.abs(e) * 0.05
								if score < bestScore then
									local p = cf * Vector3.new(e, 0, -(halfZ + pad + PORCH_DEPTH / 2))
									local alongWall = Y.entranceWidth / 2 + 1
									local hx = if alongZ then PORCH_DEPTH / 2 else alongWall
									local hz = if alongZ then alongWall else PORCH_DEPTH / 2
									if worldFree(p.X - hx, p.Z - hz, p.X + hx, p.Z + hz) then
										bestScore = score
										best = {
											cf = cf,
											sizeX = halfX * 2,
											sizeZ = halfZ * 2,
											doorOffset = e,
											note = string.format("found clear ground for %dx%d, %d studs from the Arena, door %s", sx, sz, math.floor(gap + 0.5), side),
										}
									end
								end
							end
						end
					end
				end
			end
		end
		if best then
			return best
		end
	end
	return nil
end

local function choose(map: Instance?): Spot
	local fixed = Y.fixed
	if fixed then
		local side = if OUT[fixed.entrance] then fixed.entrance else "W"
		local alongZ = side == "W" or side == "E"
		local centre = Vector3.new(fixed.x, 0, fixed.z)
		local sizeX = if alongZ then fixed.sizeZ else fixed.sizeX
		return {
			cf = CFrame.lookAt(centre, centre + OUT[side]),
			sizeX = sizeX,
			sizeZ = if alongZ then fixed.sizeX else fixed.sizeZ,
			doorOffset = doorOffsets(sizeX / 2)[1],
			note = "fixed place from Config.Combat.yard.fixed",
		}
	end
	local arena = map and arenaRect(map)
	if map and arena then
		local ok, found = pcall(search, map, arena)
		if ok and found then
			return found
		end
		if not ok then
			Log.Warn("Combat", "yard search failed: %s", tostring(found))
		end
		-- nothing clear: still build one, east of the Arena, and say so loudly
		local centre = Vector3.new(arena.x2 + 90, 0, (arena.z1 + arena.z2) / 2)
		Log.Warn("Combat", "no clear ground for the test yard near the Arena; built at (%.0f, %.0f) and it may overlap map props. Set Config.Combat.yard.fixed.", centre.X, centre.Z)
		return { cf = CFrame.lookAt(centre, centre + OUT.W), sizeX = 50, sizeZ = 50, doorOffset = 0, note = "NO CLEAR GROUND: fallback place, may overlap props" }
	end
	Log.Warn("Combat", "the Arena was not found on the map; the test yard is built at a fallback place")
	local centre = Vector3.new(325, 0, 75)
	return { cf = CFrame.lookAt(centre, centre + OUT.W), sizeX = 90, sizeZ = 50, doorOffset = 0, note = "ARENA NOT FOUND: fallback place" }
end

------------------------------------------------------------------------------------------
-- Building
------------------------------------------------------------------------------------------
local SignLook = require(game:GetService("ReplicatedStorage").Shared.Gameplay.SignLook)
local GREY = Color3.fromRGB(240, 230, 210)
local DARK = Color3.fromRGB(168, 112, 70)
local FLOOR = Color3.fromRGB(224, 200, 156)

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, class: string?): BasePart
	local p = Instance.new(class or "Part") :: BasePart
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function billboard(parent: BasePart, text: string, width: number, height: number, offsetY: number, maxDistance: number): TextLabel
	local bb = Instance.new("BillboardGui")
	bb.Name = "Label"
	bb.Size = UDim2.fromScale(width, height)
	bb.StudsOffset = Vector3.new(0, offsetY, 0)
	bb.MaxDistance = maxDistance
	bb.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.TextScaled = true
	t.Text = text
	SignLook.Dress(t, nil, 2.5)
	t.Parent = bb
	bb.Parent = parent
	return t
end

local function signFace(board: BasePart, face: Enum.NormalId, text: string)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "SignText"
	sg.Face = face
	sg.LightInfluence = 0
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.TextScaled = true
	t.Text = text
	SignLook.Dress(t, nil, 3)
	t.Parent = sg
	sg.Parent = board
end

local function describeClass(id: string): string
	local c = C.classes[id]
	return string.format("%s\n%s + %d", id, table.concat(c.hits, " · "), C.fourthDamage)
end

local function build(spot: Spot, groundY: number): Info
	local old = workspace:FindFirstChild(Y.modelName)
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = Y.modelName
	local base = spot.cf + Vector3.new(0, groundY, 0)
	local hx, hz = spot.sizeX / 2, spot.sizeZ / 2
	local w, wallH, top = Y.wallThickness, Y.wallHeight, Y.floorThickness
	local e, door = spot.doorOffset, Y.entranceWidth
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end

	part(model, "Floor", Vector3.new(spot.sizeX + 2 * w, top, spot.sizeZ + 2 * w), at(0, top / 2, 0), FLOOR).Material = Enum.Material.Sand
	-- a red band and wooden caps on the walls, like the Arena's
	for _, side in ipairs({ { spot.sizeX + 2 * w, hz + w / 2, 0 }, { spot.sizeX + 2 * w, -(hz + w / 2), 0 }, { spot.sizeZ + 2 * w, hx + w / 2, 1 }, { spot.sizeZ + 2 * w, -(hx + w / 2), 1 } }) do
		local turn = CFrame.Angles(0, side[3] * math.pi / 2, 0)
		local place = if side[3] == 0 then at(0, wallH + 0.3, side[2]) else at(side[2], wallH + 0.3, 0)
		local cap = part(model, "WallCap", Vector3.new(side[1], 0.7, w + 0.8), place * turn, Color3.fromRGB(236, 78, 74))
		cap.CanCollide, cap.CanQuery = false, false
	end
	part(model, "Wall_Far", Vector3.new(spot.sizeX + 2 * w, wallH, w), at(0, wallH / 2, hz + w / 2), GREY)
	part(model, "Wall_Left", Vector3.new(w, wallH, spot.sizeZ), at(-(hx + w / 2), wallH / 2, 0), GREY)
	part(model, "Wall_Right", Vector3.new(w, wallH, spot.sizeZ), at(hx + w / 2, wallH / 2, 0), GREY)
	-- the door wall: two pieces with the door between them, and a beam over the door
	local leftEnd, rightStart = e - door / 2, e + door / 2
	local leftLength, rightLength = leftEnd + hx + w, hx + w - rightStart
	if leftLength > 0.1 then
		part(model, "Wall_Door_Left", Vector3.new(leftLength, wallH, w), at((leftEnd - hx - w) / 2, wallH / 2, -(hz + w / 2)), GREY)
	end
	if rightLength > 0.1 then
		part(model, "Wall_Door_Right", Vector3.new(rightLength, wallH, w), at((rightStart + hx + w) / 2, wallH / 2, -(hz + w / 2)), GREY)
	end
	part(model, "Door_Beam", Vector3.new(door, 2, w), at(e, wallH - 1, -(hz + w / 2)), DARK)
	local board = part(model, "Sign", Vector3.new(door + 12, 6, 0.6), at(e, wallH + 3.2, -(hz + w / 2)), DARK)
	local signText = "TRAINING YARD\nTry any fighting pet here. Hits only count inside."
	SignLook.Frame(board, "Z")
	signFace(board, Enum.NormalId.Front, signText)
	signFace(board, Enum.NormalId.Back, signText)
	local beacon = part(model, "Sign_Far", Vector3.new(1, 1, 1), at(0, wallH + 16, 0), DARK)
	beacon.Transparency = 1
	beacon.CanCollide, beacon.CanQuery, beacon.CanTouch = false, false, false
	billboard(beacon, "TRAINING YARD", 26, 4.6, 0, 260)

	-- props (COMBAT_DESIGN 6): 2 low walls, 1 ramp, 1 platform, 3 trees. Placed as shares of
	-- the yard's size, so a smaller yard keeps the same layout.
	part(model, "LowWall", Vector3.new(12, 4, 2), at(-0.25 * hx, top + 2, -0.24 * hz), DARK)
	part(model, "LowWall", Vector3.new(12, 4, 2), at(0.25 * hx, top + 2, 0.16 * hz), DARK)
	local rampX = math.min(0.8 * hx, hx - 6)
	part(model, "Ramp", Vector3.new(10, 5, 14), at(rampX, top + 2.5, -0.52 * hz), DARK, "WedgePart")
	local platform = at(math.min(0.8 * hx, hx - 7), top, 0.32 * hz) * CFrame.Angles(0, -math.pi / 2, 0)
	part(model, "LowPlatform", Vector3.new(12, 4, 12), platform * CFrame.new(0, 2, 0), DARK)
	part(model, "PlatformRamp", Vector3.new(12, 4, 10), platform * CFrame.new(0, 2, 11) * CFrame.Angles(0, math.pi, 0), DARK, "WedgePart")
	for _, t in ipairs({ { -0.82, 0.68 }, { 0.91, 0.84 }, { -0.62, -0.8 } }) do
		local x, z = t[1] * hx, t[2] * hz
		local trunk = part(model, "TreeTrunk", Vector3.new(10, 2, 2), at(x, top + 5, z) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(95, 75, 60)) :: Part
		trunk.Shape = Enum.PartType.Cylinder
		local canopy = part(model, "TreeCanopy", Vector3.new(10, 8, 10), at(x, top + 14, z), Color3.fromRGB(96, 172, 66)) :: Part
		canopy.Material = Enum.Material.Grass
		canopy.CanCollide = false
		local top2 = part(model, "TreeCanopy", Vector3.new(6.5, 5, 6.5), at(x, top + 20, z) * CFrame.Angles(0, 0.5, 0), Color3.fromRGB(128, 190, 72)) :: Part
		top2.Material = Enum.Material.Grass
		top2.CanCollide = false
	end

	-- the fighter stand: a row of pedestals along the left wall, one prompt each
	local stand = Instance.new("Model")
	stand.Name = "FighterStand"
	local picks: { { pick: string, label: string, color: Color3, action: string } } = {}
	for _, id in ipairs(C.classOrder) do
		table.insert(picks, { pick = "class:" .. id, label = describeClass(id), color = Color3.fromRGB(90, 110, 170), action = "Fight as " .. id })
	end
	for _, id in ipairs(C.petOrder) do
		local pet = C.pets[id]
		local move = C.petMoves[pet.move]
		table.insert(picks, { pick = "pet:" .. id, label = string.format("%s\n%s · %s", pet.name, pet.role, move.name), color = pet.color, action = "Take " .. pet.name })
	end
	table.insert(picks, { pick = "pet:next", label = string.format("Try another pet\n(all %d fighters)", #C.allPets), color = Color3.fromRGB(190, 120, 220), action = "Next pet" })
	table.insert(picks, { pick = "pet:", label = "No pet", color = Color3.fromRGB(110, 110, 110), action = "Fight without a pet" })
	table.insert(picks, { pick = "rest", label = "Rest\n(full health)", color = Color3.fromRGB(90, 160, 110), action = "Rest" })
	local pedestals: { Pedestal } = {}
	local spacing = math.min(4, (spot.sizeZ - 10) / #picks)
	for i, def in ipairs(picks) do
		local p = part(stand, "Pedestal_" .. def.pick, Vector3.new(2.4, 3, 2.4), at(-hx + 3, top + 1.5, -hz + 6 + spacing * (i - 1)), def.color)
		p:SetAttribute("CombatPick", def.pick)
		billboard(p, def.label, 5.5, 2.2, 3.4, 45)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "PickPrompt"
		prompt.ActionText = def.action
		prompt.ObjectText = "Fighter stand"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = Y.standRange
		prompt.RequiresLineOfSight = false
		prompt.Parent = p
		table.insert(pedestals, { part = p, prompt = prompt, pick = def.pick })
	end
	local header = part(stand, "StandSign", Vector3.new(1, 1, 1), at(-hx + 3, top + 9, -hz + 6 + spacing * (#picks - 1) / 2), DARK)
	header.Transparency = 1
	header.CanCollide, header.CanQuery, header.CanTouch = false, false, false
	billboard(header, "PICK A FIGHTER", 22, 2.4, 0, 90)
	stand.Parent = model

	local dummySpots: { CFrame } = {}
	for _, f in ipairs({ -0.49, -0.09, 0.31 }) do
		-- facing the door
		table.insert(dummySpots, at(f * hx, top, hz - 7))
	end

	model:SetAttribute("Generated", true)
	model:SetAttribute("Center", base.Position)
	model:SetAttribute("SizeX", spot.sizeX)
	model:SetAttribute("SizeZ", spot.sizeZ)
	model:SetAttribute("Note", spot.note)
	model.Parent = workspace
	return {
		model = model,
		cf = base,
		sizeX = spot.sizeX,
		sizeZ = spot.sizeZ,
		floorY = groundY + top,
		door = at(e, top + 3.5, -hz + 6) * CFrame.Angles(0, math.pi, 0),
		dummySpots = dummySpots,
		pedestals = pedestals,
		note = spot.note,
	}
end

-- Finds the place and builds the yard. Yields (call it in its own thread).
function TestYard.Build(map: Instance?): Info
	local spot = choose(map)
	local groundY = 0.3
	if map then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { map }
		local p = spot.cf.Position
		local hit = workspace:Raycast(Vector3.new(p.X, 200, p.Z), Vector3.new(0, -400, 0), params)
		if hit then
			groundY = hit.Position.Y
		end
	end
	local info = build(spot, groundY)
	Zones.SetYard(info.cf, info.sizeX, info.sizeZ)
	Log.Info("Combat", "test yard at (%.0f, %.0f), inside %.0fx%.0f: %s", info.cf.X, info.cf.Z, info.sizeX, info.sizeZ, info.note)
	return info
end

return TestYard
