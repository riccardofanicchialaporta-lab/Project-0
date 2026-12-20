--!strict
-- Shared ground for the fight effects (D-100): the one local folder they live in, the one
-- per-frame step they share, and small helpers to find bodies, limbs and the ground.
-- The step is connected only while some effect is moving; between fights nothing runs.
local RunService = game:GetService("RunService")

local FxWorld = {}

export type Ground = { position: Vector3, normal: Vector3, color: Color3, material: Enum.Material, found: boolean }
type Entry = { fn: (dt: number, now: number) -> boolean, on: boolean }

local LIMBS: { [string]: { string } } = {
	rightHand = { "RightHand", "Right Arm" },
	leftHand = { "LeftHand", "Left Arm" },
	rightFoot = { "RightFoot", "Right Leg" },
	leftFoot = { "LeftFoot", "Left Leg" },
}

local folder: Folder? = nil
local anchor: Part? = nil
local generation = 0
local entries: { Entry } = {}
local connection: RBXScriptConnection? = nil

-- A local part that nothing can touch, hit or see a shadow of.
function FxWorld.Part(name: string, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = Vector3.one
	part.Parent = parent
	return part
end

-- The folder, a part at the origin for attachments, and a number that changes when both had to
-- be made again (then every pool must be made again too).
function FxWorld.Get(): (Folder, Part, number)
	local f, a = folder, anchor
	if f and a and f.Parent and a.Parent then
		return f, a, generation
	end
	local newFolder = Instance.new("Folder")
	newFolder.Name = "CombatFxLocal"
	local newAnchor = FxWorld.Part("Anchor", newFolder)
	newAnchor.CFrame = CFrame.identity
	newFolder.Parent = workspace
	folder, anchor = newFolder, newAnchor
	generation += 1
	return newFolder, newAnchor, generation
end

local function step(dt: number)
	local now = os.clock()
	local busy = false
	for _, entry in ipairs(entries) do
		if entry.on then
			entry.on = entry.fn(dt, now)
			busy = busy or entry.on
		end
	end
	if not busy then
		-- an effect may have woken an earlier entry while this ran: look once more
		for _, entry in ipairs(entries) do
			busy = busy or entry.on
		end
	end
	local c = connection
	if not busy and c then
		c:Disconnect()
		connection = nil
	end
end

-- Registers a per-frame function once, when a module loads. It returns true while it has work.
-- Call the returned function to wake it up.
function FxWorld.Register(fn: (dt: number, now: number) -> boolean): () -> ()
	local entry: Entry = { fn = fn, on = false }
	table.insert(entries, entry)
	return function()
		entry.on = true
		if not connection then
			connection = RunService.RenderStepped:Connect(step)
		end
	end
end

----------------------------------------------------------------------------------------------
-- Bodies
----------------------------------------------------------------------------------------------
function FxWorld.ModelOf(who: any): Model?
	if typeof(who) ~= "Instance" then
		return nil
	end
	if who:IsA("Player") then
		return who.Character
	elseif who:IsA("Model") then
		return who
	end
	return nil
end

function FxWorld.RootOf(model: Model?): BasePart?
	if not model then
		return nil
	end
	local found: any = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if found and found:IsA("BasePart") then
		return found
	end
	return nil
end

function FxWorld.LimbOf(model: Model, key: string): BasePart?
	local names = LIMBS[key]
	if names then
		for _, name in ipairs(names) do
			local part = model:FindFirstChild(name)
			if part and part:IsA("BasePart") then
				return part
			end
		end
	end
	return nil
end

-- An attribute of a fighter: on the Player for players, on the Model for dummies and Guardians.
function FxWorld.Attribute(who: any, name: string): any
	if typeof(who) ~= "Instance" then
		return nil
	end
	return who:GetAttribute(name)
end

function FxWorld.Flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- An upright frame whose UP points along `up` (emitters shoot along it, flat effects lie on it).
function FxWorld.Along(position: Vector3, up: Vector3): CFrame
	local y = if up.Magnitude > 0.01 then up.Unit else Vector3.yAxis
	local side = if math.abs(y.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	local x = side:Cross(y).Unit
	return CFrame.fromMatrix(position, x, y)
end

----------------------------------------------------------------------------------------------
-- The ground under a spot, with its colour, so the rocks look like the ground they come from
----------------------------------------------------------------------------------------------
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

function FxWorld.Surface(hit: RaycastResult): Ground
	local color = Color3.fromRGB(120, 105, 85)
	local part = hit.Instance
	if part:IsA("Terrain") then
		pcall(function()
			color = part:GetMaterialColor(hit.Material)
		end)
	elseif part:IsA("BasePart") then
		color = part.Color
	end
	return { position = hit.Position, normal = hit.Normal, color = color, material = hit.Material, found = true }
end

function FxWorld.Ray(from: Vector3, direction: Vector3, ignore: Model?): RaycastResult?
	local f = FxWorld.Get()
	local list: { Instance } = { f }
	if ignore then
		table.insert(list, ignore)
	end
	rayParams.FilterDescendantsInstances = list
	return workspace:Raycast(from, direction, rayParams)
end

function FxWorld.GroundUnder(model: Model?, position: Vector3): Ground
	local hit = FxWorld.Ray(position + Vector3.new(0, 1, 0), Vector3.new(0, -40, 0), model)
	if hit then
		return FxWorld.Surface(hit)
	end
	return { position = position - Vector3.new(0, 3, 0), normal = Vector3.yAxis, color = Color3.fromRGB(120, 105, 85), material = Enum.Material.Ground, found = false }
end

return FxWorld
