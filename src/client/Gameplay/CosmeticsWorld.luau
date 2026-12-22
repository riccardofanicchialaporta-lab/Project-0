--!nonstrict
-- Finish plan part 7: draws what players wear, on this screen only. The server writes "Look_<slot>" on each
-- player (Economy/Cosmetics); this module builds it with Looks/Cosmetics: trails, steps and titles around the
-- body, fence, gate, yard and scarecrow on the farm, and a small show over somebody who hatches an egg.
-- Far away nothing is built; pet wear is put on by PetBodies.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Here = script.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay")
local Facts = require(Shared:WaitForChild("Cosmetics")) :: any
local FarmLand = require(Shared:WaitForChild("FarmLand")) :: any
local ClientSettings = require(Here:WaitForChild("ClientSettings"))
local Build = require(Here:WaitForChild("Looks"):WaitForChild("Cosmetics"))
local UiKit = require(Here:WaitForChild("UiKit"))

local me = Players.LocalPlayer
local M = {}
local SEE, FORGET = 110, 130 -- studs, around a player
local FARM_SEE, FARM_FORGET = 420, 460
local GRASS = 0.17 -- the grass of a farm above its frame

local folder = Instance.new("Folder")
folder.Name = "NG_Looks"
folder.Parent = workspace

local TITLE_COLORS = {
	GreenThumb = { Color3.fromRGB(214, 255, 150), Color3.fromRGB(96, 206, 84) }, PetFriend = { Color3.fromRGB(255, 226, 170), Color3.fromRGB(255, 150, 90) },
	ArenaStar = { Color3.fromRGB(255, 196, 190), Color3.fromRGB(255, 70, 92) }, Supporter = { Color3.fromRGB(255, 244, 170), Color3.fromRGB(255, 180, 40) },
	FirstHarvest = { Color3.fromRGB(190, 240, 255), Color3.fromRGB(96, 156, 255) },
}
function M.TitleColors(id: string): ColorSequence
	local c = TITLE_COLORS[id] or { Color3.new(1, 1, 1), Color3.new(1, 1, 1) }
	return ColorSequence.new(c[1], c[2])
end

-- "Try it on": only this screen shows it, for a few seconds
local trying: { [string]: string } = {}
function M.Worn(who: Player, slot: string): string?
	local id = if who == me and trying[slot] then trying[slot] else who:GetAttribute("Look_" .. slot)
	local item = Facts.Get(id)
	return if item and item.slot == slot then item.id else nil
end

-- which player a pet body belongs to
function M.OwnerOf(body: Instance): Player?
	local value = body:FindFirstChild("Owner")
	if value and value:IsA("ObjectValue") and value.Value and value.Value:IsA("Player") then
		return value.Value
	end
	local holder = body:FindFirstAncestor("NightgardenPets")
	return if holder and holder.Parent then Players:GetPlayerFromCharacter(holder.Parent) else nil
end

local shows: { any } = {}
local function burst(id: string, at: CFrame, few: boolean)
	if #shows >= 4 or not Build.HasShow(id) then
		return
	end
	local holder = Instance.new("Folder")
	holder.Parent = folder
	table.insert(shows, { holder = holder, step = Build.Show(id, holder, few), born = os.clock(), at = at })
end

------------------------------------------------------------------------------------------
-- Around a player
------------------------------------------------------------------------------------------
type Body = { trail: any, trailId: string?, aura: any, auraId: string?, title: BillboardGui?, titleId: string?, folders: { [string]: Folder }, last: Vector3?, speed: number }
local bodies: { [Player]: Body } = {}

local function clear(b: Body, what: string)
	if b.folders[what] then
		b.folders[what]:Destroy()
		b.folders[what] = nil
	end
end
local function forget(who: Player)
	local b = bodies[who]
	if b then
		clear(b, "trail")
		clear(b, "aura")
		if b.title then
			b.title:Destroy()
		end
		bodies[who] = nil
	end
end

local function titleOver(b: Body, id: string?, head: BasePart?)
	if b.title and (b.titleId ~= id or b.title.Adornee ~= head or not b.title.Parent) then
		b.title:Destroy()
		b.title, b.titleId = nil, nil
	end
	if id and head and not b.title then
		local gui = UiKit.New("BillboardGui", { Name = "NG_Title", Adornee = head, Size = UDim2.fromScale(7, 1.1), StudsOffsetWorldSpace = Vector3.new(0, 3.15, 0), MaxDistance = 70, LightInfluence = 0 }, folder)
		local l = UiKit.Text(gui, Facts.Items[id].name, 20, { Size = UDim2.fromScale(1, 1), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center }, true)
		UiKit.New("UIGradient", { Rotation = 90, Color = M.TitleColors(id) }, l)
		b.title, b.titleId = gui, id
	end
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye, t = camera.CFrame.Position, os.clock()
	local low = ClientSettings.Get("lowEffects") == true
	for _, who in ipairs(Players:GetPlayers()) do
		local character = who.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local human = character and character:FindFirstChildOfClass("Humanoid")
		local far = if root then (root.Position - eye).Magnitude else math.huge
		local b = bodies[who]
		if not root or not human or far > FORGET or human.Health <= 0 then
			if b then
				forget(who)
			end
			continue
		elseif not b then
			if far > SEE then
				continue
			end
			b = { folders = {}, speed = 0 } :: any
			bodies[who] = b
		end
		-- low effects: only your own, with fewer pieces
		local mine = who == me
		local trail = if low and not mine then nil else M.Worn(who, "trail")
		local aura = if low and not mine then nil else M.Worn(who, "aura")
		if b.trailId ~= trail or b.low ~= low then
			clear(b, "trail")
			b.trailId, b.trail = trail, nil
			if trail then
				local f = Instance.new("Folder")
				f.Parent = folder
				b.folders.trail, b.trail = f, Build.Trail(trail, f, low)
			end
		end
		if b.auraId ~= aura or b.low ~= low then
			clear(b, "aura")
			b.auraId, b.aura = aura, nil
			if aura then
				local f = Instance.new("Folder")
				f.Parent = folder
				b.folders.aura, b.aura = f, Build.Aura(aura, f, low)
			end
		end
		b.low = low
		titleOver(b, M.Worn(who, "title"), character:FindFirstChild("Head") :: BasePart?)
		if b.trail or b.aura then
			local at = root.Position
			local before = b.last or at
			b.last = at
			local moved = Vector3.new(at.X - before.X, 0, at.Z - before.Z).Magnitude / math.max(dt, 0.001)
			b.speed += (moved - b.speed) * math.min(1, dt * 12)
			local _, turn = root.CFrame:ToOrientation()
			local feet = CFrame.new(at - Vector3.new(0, human.HipHeight + root.Size.Y / 2, 0)) * CFrame.Angles(0, turn, 0)
			local ground = human.FloorMaterial ~= Enum.Material.Air
			if b.trail then
				b.trail.Step(t, feet, b.speed)
			end
			if b.aura then
				b.aura.Step(t, feet, if ground then b.speed else 0) -- no flowers in the air
			end
		end
	end
	for who in pairs(bodies) do
		if not who.Parent then
			forget(who)
		end
	end
	for i = #shows, 1, -1 do
		local s = shows[i]
		local k = t - s.born
		if k > Build.ShowSeconds then
			s.holder:Destroy()
			table.remove(shows, i)
		else
			s.step(k, s.at)
		end
	end
	for _, f in pairs(M.moving) do
		f(t)
	end
end

------------------------------------------------------------------------------------------
-- The farms
------------------------------------------------------------------------------------------
M.moving = {} :: { [Instance]: (number) -> () } -- running water
type Farm = { key: string, folder: Folder?, fence: string?, hid: { BasePart } }
local farms: { [Instance]: Farm } = {}
local original: { [BasePart]: { any } } = setmetatable({}, { __mode = "k" }) :: any

-- post, rail or cap of the fence, by its shape
local function kindOf(p: BasePart): string?
	local s = p.Size
	if math.abs(s.Y - 5) < 0.4 and s.X < 2.2 and s.Z < 2.2 then
		return "post"
	elseif s.Y < 1 and math.abs(s.X - s.Z) < 0.2 and s.X > 2 and s.X < 2.7 then
		return "cap"
	elseif s.Y < 1.3 and math.max(s.X, s.Z) > 40 then
		return "rail"
	end
	return nil
end
local function paint(lot: Instance, id: string?)
	local art = lot:FindFirstChild("Art")
	local look = id and Build.Fences[id]
	for _, p in ipairs(art and art:GetChildren() or {}) do
		if p:IsA("BasePart") then
			local kind = kindOf(p)
			if kind then
				local was = original[p]
				if look then
					if not was then
						original[p] = { p.Color, p.Material }
					end
					if p.Color ~= look[kind][1] or p.Material ~= look[kind][2] then
						p.Color, p.Material = look[kind][1], look[kind][2]
					end
				elseif was then
					p.Color, p.Material = was[1], was[2]
					original[p] = nil
				end
			end
		end
	end
end
local GUARD, YARD = { x = 62, z = -28.4 }, { x = 32, z = -29 }

local function undress(lot: Instance)
	local f = farms[lot]
	if f then
		if f.folder then
			M.moving[f.folder] = nil
			f.folder:Destroy()
		end
		if f.fence then
			paint(lot, nil)
		end
		for _, p in ipairs(f.hid) do
			p.LocalTransparencyModifier = 0
		end
		farms[lot] = nil
	end
end
local function dress(lot: Instance, eye: Vector3)
	local owner = lot:GetAttribute("OwnerUserId")
	local who = if type(owner) == "number" then Players:GetPlayerByUserId(owner) else nil
	local base = FarmLand.Frame(lot)
	local f = farms[lot]
	if not who or not base or (base.Position - eye).Magnitude > (if f then FARM_FORGET else FARM_SEE) then
		if f then
			undress(lot)
		end
		return
	end
	local fence, gate, yard, guard = M.Worn(who, "fence"), M.Worn(who, "gate"), M.Worn(who, "yard"), M.Worn(who, "guard")
	local key = table.concat({ tostring(fence), tostring(gate), tostring(yard), tostring(guard) }, "/")
	if not f or f.key ~= key then
		undress(lot)
		if key == "nil/nil/nil/nil" then
			return
		end
		f = { key = key, folder = nil, fence = fence, hid = {} }
		farms[lot] = f
		if gate or yard or guard then
			local holder = Instance.new("Folder")
			holder.Name = "Farm_" .. tostring(lot:GetAttribute("PlotId"))
			if gate then
				Build.Gate(gate, holder, base * CFrame.new(0, GRASS, FarmLand.lot.z0 + 1))
			end
			if yard then
				local run = Build.Yard(yard, holder, base * CFrame.new(YARD.x, GRASS, YARD.z))
				if run then
					M.moving[holder] = run
				end
			end
			if guard then
				Build.Guard(guard, holder, base * CFrame.new(GUARD.x, GRASS, GUARD.z))
			end
			holder.Parent = folder
			f.folder = holder
		end
	end
	-- parts of the map can stream in later: look again every time
	if fence then
		paint(lot, fence)
	end
	if guard then
		table.clear(f.hid)
		local art = lot:FindFirstChild("Art")
		for _, p in ipairs(art and art:GetChildren() or {}) do
			if p:IsA("BasePart") then
				local at = base:PointToObjectSpace(p.Position)
				if math.abs(at.X - GUARD.x) < 5 and math.abs(at.Z - GUARD.z) < 3.5 and at.Y > 1 then
					p.LocalTransparencyModifier = 1
					table.insert(f.hid, p)
				end
			end
		end
	end
end

------------------------------------------------------------------------------------------

-- Shows a look on yourself for some seconds without having it. Returns what to tell the player.
function M.Try(id: string, seconds: number): string
	local item = Facts.Get(id)
	local slot = Facts.SlotOf[item.slot]
	if item.slot == "hatch" then
		local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			burst(id, CFrame.new(root.Position - Vector3.new(0, 3, 0)) * root.CFrame.Rotation, false)
		end
		return item.name
	end
	trying[item.slot] = id
	M.Refresh()
	local mine = {}
	trying[item.slot .. "At"] = tostring(mine)
	task.delay(seconds, function()
		if trying[item.slot .. "At"] == tostring(mine) then
			trying[item.slot], trying[item.slot .. "At"] = nil, nil
			M.Refresh()
		end
	end)
	return if slot.place == "farm" then item.name .. ": look at your farm!" elseif item.slot == "pet" then item.name .. ": look at your pets!" else item.name .. ": run around!"
end

local lots: { Instance } = {}
function M.Refresh()
	local camera = workspace.CurrentCamera
	if camera then
		for _, lot in ipairs(lots) do
			dress(lot, camera.CFrame.Position)
		end
	end
end

function M.Start()
	RunService:BindToRenderStep("NG_Looks", Enum.RenderPriority.Character.Value + 6, function(dt)
		local ok, err = pcall(step, dt)
		if not ok then
			warn("[CosmeticsWorld] " .. tostring(err))
			RunService:UnbindFromRenderStep("NG_Looks")
			folder:ClearAllChildren()
		end
	end)
	-- a small show over other players who hatch an egg (their own screen shows it in the hatch scene)
	local function watch(who: Player)
		if who == me then
			return
		end
		who:GetAttributeChangedSignal("HatchedAt"):Connect(function()
			task.wait(5) -- about when their egg opens
			local id = M.Worn(who, "hatch")
			local root = who.Character and who.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local camera = workspace.CurrentCamera
			if id and root and camera and (root.Position - camera.CFrame.Position).Magnitude < SEE and ClientSettings.Get("lowEffects") ~= true then
				burst(id, CFrame.new(root.Position - Vector3.new(0, 3, 0)), true)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, who in ipairs(Players:GetPlayers()) do
		watch(who)
	end
	local district = workspace:WaitForChild("NightgardenMap"):WaitForChild("CropFarmDistrict")
	while true do
		lots = {}
		for _, lot in ipairs(district:GetChildren()) do
			if lot:GetAttribute("PlotType") == "Crop" then
				table.insert(lots, lot)
			end
		end
		local ok, err = pcall(M.Refresh)
		if not ok then
			warn("[CosmeticsWorld] farms: " .. tostring(err))
		end
		task.wait(1.5)
	end
end

return M
