--!strict
-- The player's own body when it is knocked limp (D-100). The server switches the joints off and
-- sets the attribute "Ragdoll"; this device runs the character's physics, so it lets go of the
-- movement controller, makes the limbs solid and takes the push. Looks and physics only.
local Players = game:GetService("Players")

local RagdollClient = {}

local player = Players.LocalPlayer
local PUSH_WAIT = 0.35 -- the push and the attribute arrive in any order: remember the push this long
local TUMBLE = 7 -- turning speed of a launched body

local limp = false
local lastPush: Vector3? = nil
local lastPushAt = 0
local started = false
local solid: { [BasePart]: boolean } = {}
local connections: { RBXScriptConnection } = {}

local function bodyParts(character: Model): { BasePart }
	local parts = {}
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("BasePart") then
			table.insert(parts, child)
		end
	end
	return parts
end

local function setJoints(character: Model, on: boolean)
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("AnimationConstraint") and d.Name ~= "Root" then
			d.Enabled = on
		end
	end
end

-- Every part gets the push: limp limbs are separate bodies and would drag the rest back.
local function throw(character: Model, velocity: Vector3)
	for _, part in ipairs(bodyParts(character)) do
		part.AssemblyLinearVelocity = velocity
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local flat = Vector3.new(velocity.X, 0, velocity.Z)
	if root and root:IsA("BasePart") and flat.Magnitude > 4 then
		root.AssemblyAngularVelocity = Vector3.yAxis:Cross(flat.Unit) * TUMBLE
	end
end

local function controller(character: Model): (ControllerManager?, ControllerBase?)
	local manager = character:FindFirstChildOfClass("ControllerManager")
	return manager, if manager then manager:FindFirstChildOfClass("GroundController") else nil
end

local function goLimp(character: Model)
	if limp then
		return
	end
	limp = true
	setJoints(character, false) -- the server's switch can arrive a moment after the attribute
	for _, part in ipairs(bodyParts(character)) do
		if part.Name ~= "HumanoidRootPart" then
			-- (a flip may have switched the torso off for a moment: it always comes back solid)
			solid[part] = part.CanCollide or part.Name == "UpperTorso" or part.Name == "LowerTorso"
			part.CanCollide = true
		end
	end
	local manager = controller(character)
	if manager then
		manager.ActiveController = nil
	end
	local push = lastPush
	if push and os.clock() - lastPushAt < PUSH_WAIT then
		throw(character, push)
	end
end

local function standUp(character: Model)
	if not limp then
		return
	end
	limp = false
	for part, was in pairs(solid) do
		part.CanCollide = was
	end
	table.clear(solid)
	setJoints(character, true)
	for _, part in ipairs(bodyParts(character)) do
		part.AssemblyLinearVelocity = Vector3.zero
		part.AssemblyAngularVelocity = Vector3.zero
	end
	local manager, ground = controller(character)
	if manager and ground then
		manager.ActiveController = ground
	end
end

local function watch(character: Model)
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(solid)
	limp = false
	table.insert(connections, character:GetAttributeChangedSignal("Ragdoll"):Connect(function()
		if character:GetAttribute("Ragdoll") == true then
			goLimp(character)
		else
			standUp(character)
		end
	end))
	if character:GetAttribute("Ragdoll") == true then
		goLimp(character)
	end
end

-- A push from the server (Net.Knockback).
function RagdollClient.Push(velocity: Vector3)
	local character = player.Character
	if not character then
		return
	end
	lastPush, lastPushAt = velocity, os.clock()
	if limp then
		throw(character, velocity)
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.AssemblyLinearVelocity = velocity
	end
end

function RagdollClient.Init()
	if started then
		return
	end
	started = true
	player.CharacterAdded:Connect(watch)
	if player.Character then
		watch(player.Character)
	end
end

return RagdollClient
