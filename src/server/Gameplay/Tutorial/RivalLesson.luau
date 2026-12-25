--!strict
-- Part 2 of the tutorial (docs/TUTORIAL.md section 3): the rival. One private scene per player, in the world:
--   farm   his small farm stands across the road from the player's gate, with a golden crop and two Guardians
--   run    the player has the crop: Guardians and rival chase, home is safe
--   wait, come, grab, ask   he comes to the player's farm, takes the crop, and "Fight 1v1!" is offered
--   fight  the 1v1 on a court (Combat/Bots with `lesson`), as often as the player wants
-- The scene itself is the "duel" of everybody in it (Combat: only those hit each other), so other players
-- can not hit or be hit; their screens take the scene away (tag LessonOnly, client FirstFiveMinutes).
-- Nothing here gives anything: FirstSession hears what happened (On) and decides. All numbers: Config.Rival.
local CollectionService = game:GetService("CollectionService")
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Shared = game:GetService("ReplicatedStorage").Shared.Gameplay
local Config = require(Shared.Config)
local FarmLand = require(Shared.FarmLand)
local SignLook = require(Shared.SignLook)
local Net = require(Gameplay.Net)
local FarmPlots = require(Gameplay.Farming.FarmPlots)
local Pets = require(Gameplay.Pets.Pets)
local Combat = require(Gameplay.Combat.Combat) :: any
local Bots = require(Gameplay.Combat.Bots) :: any
local Guardians = require(Gameplay.Combat.Guardians) :: any
local Log = require(Gameplay.Log)

local M = {}
local R = Config.Rival
local HOLD = Config.Steal.holdSeconds
local NEAR = 36 -- studs from his farm where the lesson's fight begins
local FAR = 110
local OFFER_SECONDS = 20

-- (player, what): "taken" | "back" | "home" | "asked" | "fight" | "over"
M.On = nil :: ((Player, string) -> ())?

local scenes: { [Player]: any } = {}
local running = false
local offerId = 0

local function label(): string
	local c = R.crop
	return (if c.mutation ~= "None" then c.mutation .. " " else "") .. Config.Crops[c.crop].displayName
end
M.CropLabel = label

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end
local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
local function tell(s: any, what: string)
	local on = M.On
	if on then
		task.spawn(on, s.player, what)
	end
end
-- a farm place of the player's own lot
local function at(s: any, x: number, y: number, z: number): CFrame
	return s.frame * CFrame.new(x, y, z)
end

------------------------------------------------------------------------------------------
-- His farm
------------------------------------------------------------------------------------------
local WOOD, DARK, SOIL = Color3.fromRGB(150, 98, 62), Color3.fromRGB(96, 62, 42), Color3.fromRGB(118, 74, 46)
local RED, STRAW = Color3.fromRGB(196, 62, 48), Color3.fromRGB(244, 206, 110)

-- The plant over a head or on the soil: every screen draws the real crop there (client FarmView).
local function plant(parent: Instance, cf: CFrame, crop: string, mutation: string, scale: number, name: string): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.one * 2
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CFrame = cf
	p:SetAttribute("Crop", crop)
	p:SetAttribute("Scale", scale)
	p:SetAttribute("Mutation", if mutation ~= "None" then mutation else nil)
	p.Parent = parent
	CollectionService:AddTag(p, "NG_CarriedCrop")
	return p
end
local function glow(p: BasePart)
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = Color3.fromRGB(255, 206, 70), 1, 10 -- (more turned him white)
	light.Parent = p
	local spark = Instance.new("ParticleEmitter")
	spark.Color = ColorSequence.new(Color3.fromRGB(255, 226, 120))
	spark.LightEmission, spark.Rate = 1, 9
	spark.Size = NumberSequence.new(0.45, 0)
	spark.Speed, spark.SpreadAngle, spark.Lifetime = NumberRange.new(1, 3), Vector2.new(180, 180), NumberRange.new(0.7, 1.3)
	spark.Parent = p
end
local function carried(holder: Model?): Part?
	local head = holder and holder:FindFirstChild("Head")
	if not holder or not head or not head:IsA("BasePart") then
		return nil
	end
	local p = plant(holder, head.CFrame * CFrame.new(0, 2.4, 0), R.crop.crop, R.crop.mutation, 1.3, "RivalCrop")
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = head, p
	weld.Parent = p
	p.Anchored, p.Massless = false, true
	glow(p)
	return p
end

-- The place across the road with the fewest things in the way.
local function choose(frame: CFrame): CFrame
	local best, least = CFrame.new(0, 0, R.z), math.huge
	for _, x in ipairs({ 0, 12, -12, 24, -24 }) do
		local n = math.abs(x) / 100
		for _, p in ipairs(workspace:GetPartBoundsInBox(frame * CFrame.new(x, 8, R.z), Vector3.new(R.half.X * 2, 12, R.half.Y * 2))) do
			if p.CanCollide and p.Transparency < 1 then
				n += 1
			end
		end
		if n < least then
			best, least = CFrame.new(x, 0, R.z), n
		end
	end
	return best
end

local function buildFarm(s: any)
	local hx, hz = R.half.X, R.half.Y
	local o = s.frame * s.spot -- +z looks at the player's gate
	local ground = 0.17
	local model = Instance.new("Model")
	model.Name = "RivalFarm"
	model:SetAttribute("LessonFor", s.player.UserId)
	CollectionService:AddTag(model, "LessonOnly")
	local function part(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, solid: boolean?): Part
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, solid == true, false, solid == true
		p.Size, p.CFrame, p.Color, p.Material = size, o * CFrame.new(0, ground, 0) * cf, color, material or Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CastShadow = size.Y > 1
		p.Parent = model
		return p
	end
	part(Vector3.new(hx * 2, 0.16, hz * 2), CFrame.new(0, 0.02, 0), Color3.fromRGB(150, 176, 78), Enum.Material.Grass)
	part(Vector3.new(9, 0.2, hz + 6), CFrame.new(0, 0.05, hz / 2 - 3), Color3.fromRGB(206, 170, 118), Enum.Material.Ground)
	-- a crooked fence with an open gate
	local function rail(x0: number, z0: number, x1: number, z1: number)
		local a, b = Vector3.new(x0, 0, z0), Vector3.new(x1, 0, z1)
		local n = math.max(1, math.round((a - b).Magnitude / 11))
		for i = 0, n do
			local q = a:Lerp(b, i / n)
			part(Vector3.new(1.2, 4 + i % 2 * 0.7, 1.2), CFrame.new(q.X, 2, q.Z) * CFrame.Angles(0, i, math.rad(i % 3 * 3 - 3)), DARK, Enum.Material.Wood)
		end
		local mid, long = (a + b) / 2, (a - b).Magnitude
		for _, y in ipairs({ 1.5, 3 }) do
			part(if x0 == x1 then Vector3.new(0.5, 0.7, long) else Vector3.new(long, 0.7, 0.5), CFrame.new(mid.X, y, mid.Z), WOOD, Enum.Material.Wood, true)
		end
	end
	rail(-hx, -hz, hx, -hz)
	rail(-hx, -hz, -hx, hz)
	rail(hx, -hz, hx, hz)
	rail(-hx, hz, -9, hz)
	rail(9, hz, hx, hz)
	-- two beds and the golden one in the middle at the back
	for i, x in ipairs({ -15, 15 }) do
		part(Vector3.new(13, 0.9, 20), CFrame.new(x, 0.4, 3), SOIL, Enum.Material.Ground)
		for k = 0, 1 do
			plant(model, o * CFrame.new(x, 2.1, -2 + k * 10), R.others[(i - 1) * 2 + k + 1], "None", 1.2, "Crop")
		end
	end
	part(Vector3.new(11, 0.9, 9), CFrame.new(0, 0.4, -9), SOIL, Enum.Material.Ground)
	part(Vector3.new(12.4, 0.5, 10.4), CFrame.new(0, 0.2, -9), STRAW)
	-- his shed
	local shed = CFrame.new(17, 0, -15)
	part(Vector3.new(11, 8, 9), shed * CFrame.new(0, 4, 0), RED, Enum.Material.WoodPlanks, true)
	part(Vector3.new(4, 6, 0.4), shed * CFrame.new(-1, 3, 4.6), DARK, Enum.Material.WoodPlanks)
	for _, k in ipairs({ -1, 1 }) do
		part(Vector3.new(12.6, 0.8, 6.6), shed * CFrame.new(0, 9.3, k * 2.5) * CFrame.Angles(k * 0.55, 0, 0), STRAW, Enum.Material.WoodPlanks)
	end
	local board = part(Vector3.new(14, 3, 0.6), CFrame.new(0, 9, hz), WOOD, Enum.Material.WoodPlanks)
	for _, k in ipairs({ -1, 1 }) do
		part(Vector3.new(1.4, 10.5, 1.4), CFrame.new(k * 8, 5.2, hz), DARK, Enum.Material.Wood)
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.TextScaled = true
	SignLook.Dress(text, SignLook.GOLD, 2.5)
	text.Text = string.upper(R.name) .. "'S FARM"
	text.Parent = gui
	gui.Parent = board
	model.Parent = workspace
	s.farm = model
	s.origin = o
end

local function clearStar(s: any)
	if s.star then
		s.star:Destroy()
		s.star = nil
	end
end

local take: (s: any, now: number) -> ()
-- The golden crop with the same hold as a real steal. The server times it.
local function setStar(s: any)
	clearStar(s)
	local star = plant(s.farm, s.origin * CFrame.new(0, 2.4, -9), R.crop.crop, R.crop.mutation, 1.7, "Star")
	glow(star)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "RivalSteal"
	prompt.ActionText = "Steal"
	prompt.ObjectText = label()
	prompt.HoldDuration = HOLD
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	local began = 0
	prompt.PromptButtonHoldBegan:Connect(function(who: Player)
		if who == s.player and s.phase == "farm" and Net.IsNear(who, star.Position, 15) then
			began = os.clock()
			for _, g in ipairs(s.guards) do
				Guardians.StageWake(Combat, g, true)
			end
		end
	end)
	prompt.Triggered:Connect(function(who: Player)
		if who == s.player and s.phase == "farm" and began > 0 and os.clock() - began >= HOLD - Config.Steal.holdTolerance and Net.IsNear(who, star.Position, 15) then
			take(s, os.clock())
		end
	end)
	prompt.Parent = star
	s.star = star
end

local function clearGuards(s: any)
	for _, g in ipairs(s.guards) do
		Guardians.StageEnd(Combat, g)
	end
	s.guards = {}
end
local function setGuards(s: any)
	clearGuards(s)
	local y = s.origin.Position.Y + 0.25
	for i, species in ipairs(R.guards) do
		local spot = (s.origin * CFrame.new(if i % 2 == 1 then -7 else 7, 0, 4)).Position
		local post = Vector3.new(spot.X, y + 0.9 * Config.Steal.guardian.sizeScale, spot.Z)
		table.insert(s.guards, Guardians.Stage(Combat, {
			player = s.player, species = species, floorY = y, health = R.guard.health, damage = R.guard.damage * s.ease, duel = s,
			post = CFrame.lookAt(post, post + s.origin.LookVector * -10),
			inside = function(p: Vector3): boolean
				local l = s.origin:PointToObjectSpace(p)
				return math.abs(l.X) <= R.half.X + 12 and math.abs(l.Z) <= R.half.Y + 18
			end,
		}))
	end
end

local function dropRusty(s: any)
	if s.bot then
		Bots.Drop(Combat, s)
	end
end
-- Yields the first time his body is made.
local function putRusty(s: any, place: CFrame): boolean
	if s.making then
		return false
	end
	s.making = true
	local model = Bots.Body(0)
	s.making = false
	if not model then
		return false
	elseif scenes[s.player] ~= s or s.bot then
		model:Destroy()
		return s.bot ~= nil
	end
	model:SetAttribute("LessonFor", s.player.UserId)
	CollectionService:AddTag(model, "LessonOnly")
	s.place = place
	Bots.Loose(Combat, s, model)
	return true
end

------------------------------------------------------------------------------------------
-- The player in it
------------------------------------------------------------------------------------------
local function enter(s: any)
	if not s.entered then
		s.entered = true
		s.character = s.player.Character
		s.before = Combat.EnterDuel(s.player, s)
	end
end
local function leave(s: any)
	if s.entered then
		s.entered = false
		if s.player.Parent then
			Combat.LeaveDuel(s.player, s.before, false)
		end
	end
end
-- On the road in front of his farm.
local function toGate(s: any)
	local character = s.player.Character
	if character and rootOf(s.player) then
		character:PivotTo(CFrame.lookAt((s.origin * CFrame.new(0, 4, 44)).Position, (s.origin * CFrame.new(0, 4, 0)).Position))
	end
end
local function clearCarried(s: any)
	if s.onHead then
		s.onHead:Destroy()
		s.onHead = nil
	end
end

-- Everything as at the start: he took it back, or the player got a new body.
local function restart(s: any)
	s.phase = "farm"
	s.ease *= R.easier
	clearCarried(s)
	dropRusty(s)
	setStar(s)
	setGuards(s)
	if s.entered then
		Combat.DuelRound(s.player)
	end
	toGate(s)
	tell(s, "back")
end

take = function(s: any, now: number)
	enter(s)
	s.phase, s.since = "run", now
	clearStar(s)
	s.onHead = carried(s.player.Character)
	for _, g in ipairs(s.guards) do
		Guardians.StageWake(Combat, g, true)
	end
	tell(s, "taken")
	task.spawn(function()
		if putRusty(s, s.origin * CFrame.new(12, 3.4, -4)) and s.phase == "run" and s.bot then
			s.bot.nextAttackAt = os.clock() + 1
			local name = s.bot.root:FindFirstChild("Label")
			local text = name and name:FindFirstChildOfClass("TextLabel")
			if text then
				text.Text = "HEY! MY CROP!"
				task.delay(2.5, function()
					text.Text = R.name
				end)
			end
		end
	end)
end

local function arrived(s: any, now: number)
	clearCarried(s)
	leave(s)
	clearGuards(s)
	dropRusty(s)
	s.phase, s.since = "wait", now
	s.home = plant(s.farm, at(s, 0, 2.2, -20), R.crop.crop, R.crop.mutation, 1.4, "HomeCrop")
	glow(s.home)
	tell(s, "home")
end

local function clearOffer(s: any)
	if s.offer then
		s.offer = nil
		if s.player.Parent then
			Net.Duel:FireClient(s.player, { kind = "offerGone" })
		end
	end
end
local function sendOffer(s: any, now: number)
	offerId += 1
	s.offer = offerId
	s.askAgainAt = now + OFFER_SECONDS + 1.5
	Net.Duel:FireClient(s.player, {
		kind = "offer", id = offerId, thief = R.name, crop = label(), lesson = true, first = true,
		untilTime = workspace:GetServerTimeNow() + OFFER_SECONDS, seconds = OFFER_SECONDS,
	})
end

local function fight(s: any, now: number)
	if s.phase ~= "ask" or s.starting then
		return
	end
	s.starting = true
	clearOffer(s)
	task.spawn(function()
		local ok, started = pcall(Bots.Lesson, Combat, s.player, {
			ease = s.fightEase, crop = label(),
			done = function(won: boolean)
				if scenes[s.player] == s then
					s.phase = "over"
					tell(s, "over")
				end
			end,
		})
		s.starting = false
		if scenes[s.player] ~= s then
			if ok and started then
				Bots.QuitLesson(s.player)
			end
			return
		elseif not ok or not started then
			if not ok then
				Log.Warn("Rival", "no fight: %s", tostring(started))
			end
			s.askAgainAt = os.clock() + 2 -- knocked down, or his body is not ready: ask again
			return
		end
		s.phase = "fight"
		clearCarried(s)
		dropRusty(s)
		tell(s, "fight")
	end)
end

------------------------------------------------------------------------------------------
-- Ten times a second
------------------------------------------------------------------------------------------
local function step(s: any, now: number)
	local player = s.player
	local root = rootOf(player)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local alive = root ~= nil and hum ~= nil and hum.Health > 0
	if s.phase == "farm" or s.phase == "run" then
		if player.Character ~= s.character then -- a new body
			if alive then
				s.character = player.Character
				s.bodyAt = now + 0.6
			end
			return
		elseif s.bodyAt then
			if now >= s.bodyAt then
				s.bodyAt = nil
				restart(s)
			end
			return
		elseif not alive or not root then
			return
		end
		local near = (s.origin:PointToObjectSpace(root.Position) * Vector3.new(1, 0, 1)).Magnitude
		if s.phase == "farm" then
			if not s.entered and near < NEAR and not Combat.DuelBlock(player, nil) and player:GetAttribute("InDuel") ~= true then
				enter(s)
			elseif s.entered and near > FAR then
				leave(s)
			end
		end
		if s.entered then
			local f = Combat.Fighters()[player]
			if f and f.lostUntil > 0 then
				s.downAt = s.downAt or now
				if now - s.downAt > 2 then
					s.downAt = nil
					restart(s)
				end
				return
			end
			s.downAt = nil
			if s.phase == "run" then
				if f then
					Combat.Slow(f, 0.5, R.carryPace)
				end
				if FarmLand.Outside(s.lot, root.Position) <= 0 then
					arrived(s, now)
					return
				end
				if s.bot then
					Bots.Think(Combat, s, now)
				end
			end
			for _, g in ipairs(s.guards) do
				Guardians.StageStep(Combat, g, now)
			end
		end
		return
	end
	if s.phase == "wait" then
		if now - s.since > 2.5 and alive and not s.making then
			task.spawn(function()
				if putRusty(s, at(s, 0, 3.6, -64)) and s.phase == "wait" then
					s.phase, s.since = "come", os.clock()
				end
			end)
		end
	elseif s.phase == "come" and s.bot then
		if Bots.WalkTo(s, at(s, 0, 0, -20).Position, now) < 4 or now - s.since > 7 then
			s.phase, s.since = "grab", now
		end
	elseif s.phase == "grab" and s.bot then
		s.bot.hum:Move(Vector3.zero)
		if now - s.since > 1.4 then
			s.phase, s.since = "ask", now
			if s.home then
				s.home:Destroy()
				s.home = nil
			end
			s.onHead = carried(s.bot.model)
			sendOffer(s, now)
			tell(s, "asked")
		end
	elseif s.phase == "ask" and s.bot then
		-- he waits outside the gate with it: there is no hurry
		local outside = at(s, 0, 0, -56).Position
		if now - s.since > 1 then
			Bots.WalkTo(s, outside, now)
		end
		if now >= s.askAgainAt and not s.starting then
			sendOffer(s, now)
		end
	end
end

local function loop()
	if running then
		return
	end
	running = true
	task.spawn(function()
		while next(scenes) do
			local now = os.clock()
			for player, s in pairs(scenes) do
				local ok, err = pcall(step, s, now)
				if not ok then
					Log.Warn("Rival", "step %s failed: %s", tostring(s.phase), tostring(err))
				end
			end
			task.wait(0.1)
		end
		running = false
	end)
end

------------------------------------------------------------------------------------------
-- From FirstSession
------------------------------------------------------------------------------------------
-- home: the crop is home already (a rejoin in the second half). False: no farm, so no lesson.
function M.Begin(player: Player, home: boolean): boolean
	M.Stop(player)
	local plotId = FarmPlots.PlotOf(player)
	local lot = plotId and FarmPlots.GetLot(plotId)
	local frame = FarmLand.Frame(lot)
	if not lot or not frame then
		return false
	end
	local s: any = {
		player = player, id = 0, rank = 1, lesson = nil, live = true, phase = "farm", character = player.Character, lot = lot, frame = frame,
		spot = R.places[plotId] or choose(frame), guards = {}, ease = 1, fightEase = 1, entered = false, before = 0, since = os.clock(), askAgainAt = 0,
	}
	s.lesson = s -- (Combat and Bots ask for it; `ease` is his strength)
	scenes[player] = s
	buildFarm(s)
	Pets.Lend(player, R.lend.species, R.lend.level)
	if home then
		arrived(s, os.clock())
	else
		setStar(s)
		setGuards(s)
	end
	loop()
	return true
end

function M.Has(player: Player): boolean
	return scenes[player] ~= nil
end

function M.Stop(player: Player)
	local s = scenes[player]
	if not s then
		return
	end
	scenes[player] = nil
	clearOffer(s)
	leave(s)
	clearCarried(s)
	clearGuards(s)
	dropRusty(s)
	Bots.QuitLesson(player)
	if s.farm then
		s.farm:Destroy()
	end
	Pets.EndLend(player)
end

-- The buttons of the offer. True: it was about this lesson.
function M.Answer(player: Player, what: any, id: any): boolean
	local s = scenes[player]
	if not s or not s.offer or id ~= s.offer or not Net.Allow(player, "duel") then
		return false
	end
	if what == "accept" then
		fight(s, os.clock())
	else
		s.offer = nil
		s.askAgainAt = os.clock() + 4 -- he does not go away
	end
	return true
end

-- "Help me!": the current part done together.
function M.Help(player: Player, go: boolean?)
	local s = scenes[player]
	local character = player.Character
	if not s or not character or not rootOf(player) then
		return
	end
	if s.phase == "farm" then
		if go then
			toGate(s)
		elseif Combat.DuelBlock(player, nil) == nil or s.entered then
			character:PivotTo(CFrame.lookAt((s.origin * CFrame.new(0, 3.4, -2)).Position, (s.origin * CFrame.new(0, 3.4, -9)).Position))
			take(s, os.clock())
		end
	elseif s.phase == "run" and not go then
		character:PivotTo(CFrame.lookAt(at(s, 0, 4, -30).Position, at(s, 0, 4, 0).Position))
	elseif s.phase == "ask" then
		fight(s, os.clock())
	end
end

-- Studio tests only.
function M.Debug(player: Player): any
	local s = scenes[player]
	if not s then
		return nil
	end
	local f = Combat.Fighters()[player]
	return {
		phase = s.phase, entered = s.entered, guards = #s.guards, awake = s.guards[1] and s.guards[1].thieves[player] ~= nil, rusty = s.bot and s.bot.root.Position, star = s.star and s.star.Position,
		home = at(s, 0, 4, -30).Position, offer = s.offer, ease = s.ease, health = f and f.health, crowded = s.crowded, origin = s.origin.Position,
	}
end

return M
