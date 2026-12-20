--!strict
-- Limp bodies (D-100). Avatars have AnimationConstraint joints with ball sockets already under
-- them, so a body goes limp when the AnimationConstraints are switched off. "Root" stays on:
-- it ties the body to the HumanoidRootPart, which the rules measure.
-- The server only switches joints and sets the attribute "Ragdoll"; a player's own device does
-- the physics (client/Gameplay/RagdollClient). Looks only: how long someone is helpless is
-- decided by Combat.
local Players = game:GetService("Players")

local Ragdoll = {}

local ATTRIBUTE = "Ragdoll"

local function setJoints(model: Model, on: boolean)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("AnimationConstraint") and d.Name ~= "Root" then
			d.Enabled = on
		end
	end
end

-- velocity is only for bodies the server moves itself; a player's push goes through Net.Knockback.
function Ragdoll.Start(model: Model, velocity: Vector3?)
	if not model.Parent or model:GetAttribute(ATTRIBUTE) == true then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	setJoints(model, false)
	local player = Players:GetPlayerFromCharacter(model)
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") then
			if player then
				-- loose limbs are their own bodies: keep all of them on the same device
				if part:CanSetNetworkOwnership() then
					part:SetNetworkOwner(player)
				end
			elseif velocity then
				part.AssemblyLinearVelocity = velocity
			end
		end
	end
	model:SetAttribute(ATTRIBUTE, true)
end

function Ragdoll.Stop(model: Model)
	if model:GetAttribute(ATTRIBUTE) ~= true then
		return
	end
	setJoints(model, true)
	model:SetAttribute(ATTRIBUTE, nil)
end

return Ragdoll
