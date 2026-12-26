--!nonstrict
-- D-130, free planting: on your own soil a green ring and the crop you hold show where the next seed goes.
-- Without a seed in the hand there is nothing to plant (D-137).
-- With a mouse it follows the pointer, else it is just before your feet; it always finds the nearest free
-- soil, so pressing (or holding) the button fills a field in a few steps. On a phone a tap on the soil
-- plants right there. The server checks every seed (Crops.PlantAt).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local FarmLand = require(Shared:WaitForChild("FarmLand")) :: any
local FarmView = require(script.Parent:WaitForChild("FarmView")) :: any
local FarmWorld = require(script.Parent:WaitForChild("FarmWorld")) :: any
local FirstFiveMinutes = require(script.Parent:WaitForChild("FirstFiveMinutes")) :: any
local FightScreen = require(script.Parent:WaitForChild("Combat"):WaitForChild("FightScreen")) :: any
local Sounds = require(script.Parent:WaitForChild("Sounds")) :: any

local M = {}
local player = Players.LocalPlayer
local AHEAD, FIND, AGAIN = 6, 9, 0.27 -- studs before you, studs it looks around, seconds between seeds while held
local remote: RemoteEvent
local mayPlant: (Instance) -> boolean

local ghost: Model? = nil
local ghostKind = ""
local ring: Part? = nil
local spot: Part? = nil
local prompt: ProximityPrompt? = nil
local place: { lot: Instance, x: number, z: number, click: boolean? }? = nil -- click: under the mouse pointer
local clicking = false -- the mouse button is down since a click on the soil
local shownAt: CFrame? = nil
local sent: { { x: number, z: number, t: number, lot: Instance } } = {} -- seeds on their way to the server
local lastSeed = 0

local function root(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function district(): Instance?
	local map = Workspace:FindFirstChild("NightgardenMap")
	return map and map:FindFirstChild("CropFarmDistrict")
end

-- The farm you stand on where you may plant.
local function farmHere(at: Vector3): Instance?
	local d = district()
	for _, lot in ipairs(d and d:GetChildren() or {}) do
		if FarmLand.Outside(lot, at) <= 0 and mayPlant(lot) then
			return lot
		end
	end
	return nil
end

-- The places that are taken, and whether a ripe crop is close to you (then pulling comes first).
local function plants(lot: Instance, me: Vector3): ({ any }, number, boolean)
	local taken, count, ripeNear = {}, 0, false
	local folder = lot:FindFirstChild("PlantingTiles")
	for _, tile in ipairs(folder and folder:GetChildren() or {}) do
		local x, z = tile:GetAttribute("X"), tile:GetAttribute("Z")
		if x and z then
			count += 1
			table.insert(taken, { x = x, z = z })
			if tile:GetAttribute("Ready") and (tile.Position - me).Magnitude < 9.5 then
				ripeNear = true
			end
		end
	end
	local now = os.clock()
	for i = #sent, 1, -1 do
		if now - sent[i].t > 0.7 then
			table.remove(sent, i)
		elseif sent[i].lot == lot then
			table.insert(taken, sent[i])
		end
	end
	return taken, count, ripeNear
end

-- Where the pointer (or a finger at `screen`) touches the soil of this farm.
local function pointed(lot: Instance, screen: Vector2): (number?, number?)
	local cam, base = Workspace.CurrentCamera, FarmLand.Frame(lot)
	if not cam or not base then
		return nil, nil
	end
	local ray = cam:ViewportPointToRay(screen.X, screen.Y)
	local top = base.Position.Y + FarmLand.top
	if ray.Direction.Y >= -0.02 then
		return nil, nil
	end
	local at = ray.Origin + ray.Direction * ((top - ray.Origin.Y) / ray.Direction.Y)
	return FarmLand.Local(lot, at)
end

-- The see-through plant: the crop in your hand, a young plant when you help on a friend's farm.
local function dressGhost(kind: string)
	if ghostKind == kind then
		return
	end
	local model = FarmView.Make(kind)
	if not model then
		return
	end
	if kind ~= "Sprout" then
		model:ScaleTo((model:GetAttribute("Base") or 1) * 0.42)
	end
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Transparency, p.CastShadow = 0.4, false
		end
	end
	model:PivotTo(CFrame.new(0, -500, 0))
	model.Parent = Workspace.CurrentCamera
	if ghost then
		ghost:Destroy()
	end
	ghost, ghostKind = model, kind
end

local function build()
	if ring or not ReplicatedStorage:FindFirstChild("FarmArt") then
		return
	end
	dressGhost("Sprout")
	if not ghost then
		return
	end
	local function disc(size: number, color: Color3, t: number): Part
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(0.12, size, size)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Transparency = Enum.Material.Neon, color, t
		p.Parent = Workspace.CurrentCamera
		return p
	end
	ring = disc(5.4, Color3.fromRGB(130, 255, 96), 0.55)
	local s = Instance.new("Part")
	s.Name = "PlantHere"
	s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch, s.Transparency = true, false, false, false, 1
	s.Size = Vector3.one
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "PlantHere"
	pr.HoldDuration = 0
	pr.MaxActivationDistance = FarmLand.reach + 6
	pr.RequiresLineOfSight = false
	pr.Enabled = false
	pr.Parent = s
	s.Parent = Workspace
	pr.Triggered:Connect(function()
		M.PlantHere()
	end)
	spot, prompt = s, pr
end

local function hide()
	place, shownAt = nil, nil
	if ghost and ring and prompt then
		prompt.Enabled = false
		ring.Transparency = 1
		ghost:PivotTo(CFrame.new(0, -500, 0))
	end
end

local function find(): { lot: Instance, x: number, z: number }?
	local r = root()
	if not r or FightScreen.Fighting() or player:GetAttribute("CarryingFrom") ~= nil or player:GetAttribute("Downed") == true then
		return nil
	end
	local lot = farmHere(r.Position)
	if not lot then
		return nil
	end
	local _, count = FarmWorld.Seed()
	local beds = lot:GetAttribute("Beds") or FarmLand.startBeds
	local taken, planted, ripeNear = plants(lot, r.Position)
	if count <= 0 and lot:GetAttribute("OwnerUserId") == player.UserId or planted >= beds * FarmLand.perBed then
		return nil
	end
	local lesson = FirstFiveMinutes.Target()
	if lesson and lesson ~= "empty" and lesson ~= "bar" then
		return nil -- the first lessons: one thing at a time
	end
	local mx, mz = FarmLand.Local(lot, r.Position)
	local x, z = nil, nil
	local click = false
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and UserInputService.MouseBehavior == Enum.MouseBehavior.Default then
		local m = UserInputService:GetMouseLocation()
		local px, pz = pointed(lot, m)
		if px and FarmLand.BedAt(px, pz, beds, 0) and (px - mx) ^ 2 + (pz - mz) ^ 2 <= (FarmLand.reach - 2) ^ 2 then
			x, z = px, pz
			click = true
		end
	end
	if not x then
		if ripeNear then
			return nil
		end
		local look = FarmLand.Frame(lot):VectorToObjectSpace(r.CFrame.LookVector)
		x, z = mx + look.X * AHEAD, mz + look.Z * AHEAD
	end
	local fx, fz = FarmLand.Nearest(x, z, beds, taken, FIND)
	if not fx or (fx - mx) ^ 2 + (fz - mz) ^ 2 > FarmLand.reach ^ 2 then
		return nil
	end
	return { lot = lot, x = fx, z = fz, click = click }
end

local function send(p: { lot: Instance, x: number, z: number })
	local _, count = FarmWorld.Seed()
	if p.lot:GetAttribute("OwnerUserId") == player.UserId and count <= 0 then
		return
	end
	lastSeed = os.clock()
	table.insert(sent, { x = p.x, z = p.z, t = os.clock(), lot = p.lot })
	remote:FireServer(p.lot:GetAttribute("PlotId"), p.x, p.z)
	Sounds.Play("plant")
end

function M.PlantHere()
	if place and os.clock() - lastSeed >= AGAIN then
		send(place)
		place = find()
	end
end

function M.Start(may: (Instance) -> boolean)
	mayPlant = may
	remote = Shared:WaitForChild("Remotes"):WaitForChild("Plant") :: RemoteEvent
	ReplicatedStorage:WaitForChild("FarmArt", 60)
	build()
	hide()
	local wait = 0
	RunService.Heartbeat:Connect(function(dt)
		wait += dt
		if wait >= 0.08 then
			wait = 0
			build()
			place = find()
			if not place then
				hide()
			end
			-- a click on your soil with a seed in the hand plants (D-152); Combat/CombatInput asks this, so it is no punch
			local click = if place and place.click then true else nil
			if player:GetAttribute("PlantClick") ~= click then
				player:SetAttribute("PlantClick", click)
			end
		end
		if clicking and place and place.click and os.clock() - lastSeed >= AGAIN then
			M.PlantHere() -- keep the button down and sweep over the soil
		end
		if not place or not ghost or not ring or not spot or not prompt then
			return
		end
		local at = FarmLand.World(place.lot, place.x, place.z)
		if not at then
			return
		end
		local now = os.clock()
		local own = place.lot:GetAttribute("OwnerUserId") == player.UserId
		dressGhost(if own then (FarmWorld.Seed()) or "Sprout" else "Sprout")
		shownAt = if shownAt and (shownAt.Position - at.Position).Magnitude < 30 then shownAt:Lerp(at, 1 - math.exp(-22 * dt)) else at
		local beat = math.sin(now * 5)
		ghost:PivotTo(shownAt * CFrame.new(0, 0.35 + beat * 0.18, 0) * CFrame.Angles(0, now * 1.5, 0))
		ring.CFrame = shownAt * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.pi / 2)
		ring.Size = Vector3.new(0.12, 5.2 + beat * 0.3, 5.2 + beat * 0.3)
		ring.Transparency = 0.5
		spot.CFrame = shownAt * CFrame.new(0, 2.4, 0)
		local seedText, count = FarmWorld.PlantText(), select(2, FarmWorld.Seed())
		prompt.ActionText = if own then seedText else "Plant (helping)"
		prompt.ObjectText = if own then string.format("%d left", count) else ""
		prompt.Enabled = true
		-- keep the button down to plant one after the other
		if now - lastSeed >= AGAIN and now - lastSeed < 0.6 and (UserInputService:IsKeyDown(prompt.KeyboardKeyCode) or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, prompt.GamepadKeyCode)) and not UserInputService:GetFocusedTextBox() then
			M.PlantHere()
		end
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if input.UserInputType == Enum.UserInputType.MouseButton1 and not processed and place and place.click then
			clicking = true
			M.PlantHere()
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			clicking = false
		end
	end)
	-- a finger on free soil plants right there: a short touch that does not move (a drag turns the camera)
	local fingers: { [InputObject]: { at: Vector3, from: number } } = {}
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if input.UserInputType == Enum.UserInputType.Touch and not processed and place then
			fingers[input] = { at = input.Position, from = os.clock() }
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		local f = fingers[input]
		fingers[input] = nil
		if not f or os.clock() - f.from > 0.5 or (input.Position - f.at).Magnitude > 14 then
			return
		end
		local at = Vector2.new(f.at.X, f.at.Y) + (game:GetService("GuiService"):GetGuiInset())
		local r = root()
		if not r or not place or os.clock() - lastSeed < AGAIN then
			return
		end
		local lot = place.lot
		local x, z = pointed(lot, at)
		local mx, mz = FarmLand.Local(lot, r.Position)
		local beds = lot:GetAttribute("Beds") or FarmLand.startBeds
		if not x or not FarmLand.BedAt(x, z, beds, 0) or (x - mx) ^ 2 + (z - mz) ^ 2 > (FarmLand.reach + 6) ^ 2 then
			return
		end
		local fx, fz = FarmLand.Nearest(x, z, beds, (plants(lot, r.Position)), 5)
		if fx and (fx - mx) ^ 2 + (fz - mz) ^ 2 <= (FarmLand.reach + 2) ^ 2 then
			send({ lot = lot, x = fx, z = fz })
		end
	end)
end

return M
