--!strict
-- D-127: the Arena's bots. Anybody, at any Level and with nobody else on the server, may fight one of
-- five; the harder it is, the more XP and Egg Luck. One round, on a court of its own far from the map,
-- so the three courts for players stay free.
--
-- A bot is a fighter like a player (Combat holds its health, hits and stuns) with a body the server
-- moves by physics: it walks, jumps, strikes, blocks and dashes with the players' own moves and rules.
-- Here are its body, its thinking (Config.ArenaBots) and the rules around the fight. The client only
-- names a button and a bot's number. Nothing is at stake; the health from before comes back (never more).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Gameplay = script:FindFirstAncestor("Gameplay") :: Instance
local Config = require(game:GetService("ReplicatedStorage").Shared.Gameplay.Config)
local Net = require(Gameplay.Net)
local Bridge = require(Gameplay.Data.PlayerDataBridge)
local Steal = require(Gameplay.Stealing.Steal)
local Analytics = require(Gameplay.Analytics)
local Log = require(Gameplay.Log)
local Badges = require(Gameplay.Social.Badges)
local FightLuck = require(Gameplay.Pets.FightLuck)
local Pets = require(Gameplay.Pets.Pets)
local Clock = require(Gameplay.Data.Clock)
local BotLooks = require(game:GetService("ReplicatedStorage").Shared.Gameplay.BotLooks)
local DuelGrounds = require(script.Parent.DuelGrounds)

local Bots = {}

local C = Config.Combat
local D = Config.Duel
local A = Config.Arena
local B = Config.ArenaBots
local RIG_WAIT = 10
local RUN = "rbxassetid://913376220" -- Roblox's own R15 run
local CHASE = 18 -- farther away than this it just runs

export type Result = { ok: boolean, code: string, message: string }
local function result(ok: boolean, code: string, message: string): Result
	return { ok = ok, code = code, message = message }
end

type Fly = { t0: number, dir: Vector3, air: number, airStuds: number, skid: number, skidStuds: number, to: BasePart? }
export type Bot = {
	model: Model,
	root: BasePart,
	hum: Humanoid,
	turn: AlignOrientation,
	run: AnimationTrack?,
	fly: Fly?,
	comboLeft: number,
	nextAttackAt: number,
	blockFrom: number,
	blockUntil: number,
	dodgeAt: number,
	dashAt: number,
	petAt: number, -- when its pet attacks next
	slamAt: number,
	seen: any?, -- the attack it has already thought about
	side: number, -- circling: 1 or -1
	sideUntil: number,
	stuckAt: number,
	stuckFrom: Vector3,
}
type Match = {
	player: Player,
	id: number,
	rank: number, -- D-128
	def: any, -- the bot's numbers at this rank
	slot: number,
	ground: DuelGrounds.Ground,
	character: Model?,
	before: number,
	from: CFrame?,
	bot: Bot,
	fighter: any,
	phase: string, -- "intro" | "fight" | "over" | "leaving" | "home"
	live: boolean,
	moveAt: number,
	liveAt: number,
	endAt: number,
	nextAt: number,
	standAt: number,
	won: boolean?,
	changing: boolean, -- the next bot is being made
	lesson: any?, -- the rival of the tutorial: { ease, crop, done(won) }; no prizes (Tutorial/RivalLesson)
	place: CFrame?, -- he stands here, not on a court
}
local matches: { [Player]: Match } = {}
local loose: { [Player]: any } = {} -- the rival out in the world: only his body and his thinking are ours
local making: { [Player]: boolean } = {}
local slots: { [number]: boolean } = {}

local function shared(t: number): number
	return workspace:GetServerTimeNow() + (t - os.clock())
end
local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
local function between(range: { number }): number
	return range[1] + math.random() * (range[2] - range[1])
end
local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

------------------------------------------------------------------------------------------
-- The body: a plain R15 figure in the bot's colours, dressed with our own simple parts
------------------------------------------------------------------------------------------
local bare: { [number]: Model } = {}

-- Yields the first time; nil if Roblox cannot make it now.
local function figure(id: number): Model?
	if bare[id] then
		return bare[id]
	end
	local def = B.list[id]
	local made: any, done = nil, false
	task.spawn(function()
		local ok, got = pcall(function()
			local look = Instance.new("HumanoidDescription")
			look.HeadColor = def.skin
			look.TorsoColor, look.LeftArmColor, look.RightArmColor = def.cloth, def.skin, def.skin
			look.LeftLegColor, look.RightLegColor = def.dark, def.dark
			return (Players :: any):CreateHumanoidModelFromDescriptionAsync(look, Enum.HumanoidRigType.R15)
		end)
		if ok and typeof(got) == "Instance" and got:IsA("Model") then
			made = got
		else
			Log.Warn("Bots", "no body for a bot: %s", tostring(got))
		end
		done = true
	end)
	local t = os.clock()
	while not done and os.clock() - t < RIG_WAIT do
		task.wait(0.05)
	end
	bare[id] = made
	return made
end

local CYL, BALL, BLOCK = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Block
local NEON = Enum.Material.Neon
local UP = CFrame.Angles(0, 0, math.pi / 2)
local function piece(model: Model, to: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3, shape: Enum.PartType?, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or BLOCK
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CFrame = to.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0 = to, p, offset
	weld.Parent = p
	p.Parent = model
end

local function dress(model: Model, id: number)
	local def = B.list[id]
	local function part(name: string): BasePart
		return model:FindFirstChild(name) :: BasePart
	end
	local head, chest, waist = part("Head"), part("UpperTorso"), part("LowerTorso")
	local h, c = head.Size, chest.Size
	local top = h.Y / 2
	for _, s in ipairs({ -1, 1 }) do
		-- everybody has eyes and big gloves; the brows get angrier the harder the bot is
		piece(model, head, "Eye", Vector3.new(0.2, 0.26, 0.06), CFrame.new(s * h.X * 0.22, 0.08, -h.Z / 2 - 0.02), if id >= 4 then def.glow else Color3.fromRGB(35, 32, 45), nil, if id >= 4 then NEON else nil)
		if id >= 2 then
			piece(model, head, "Brow", Vector3.new(0.36, 0.09, 0.08), CFrame.new(s * h.X * 0.23, 0.3, -h.Z / 2 - 0.03) * CFrame.Angles(0, 0, s * math.rad(6 + id * 5)), def.dark)
		end
		piece(model, part(if s < 0 then "LeftHand" else "RightHand"), "Glove", Vector3.new(1, 1, 1) * (0.82 + id * 0.06), CFrame.new(0, -0.05, 0), def.color, BALL)
	end
	piece(model, waist, "Belt", Vector3.new(waist.Size.X + 0.14, 0.3, waist.Size.Z + 0.14), CFrame.new(0, waist.Size.Y / 2, 0), def.color)
	if id == 1 then -- Sprout: two leaves on a stalk
		piece(model, head, "Stalk", Vector3.new(0.5, 0.14, 0.14), CFrame.new(0, top + 0.2, 0) * UP, Color3.fromRGB(80, 150, 60), CYL)
		for _, s in ipairs({ -1, 1 }) do
			piece(model, head, "Leaf", Vector3.new(0.9, 0.14, 0.5), CFrame.new(s * 0.42, top + 0.55, 0) * CFrame.Angles(0, 0, s * math.rad(24)), def.color)
		end
	elseif id == 2 then -- Thistle: a round, spiky bloom
		piece(model, head, "Bloom", Vector3.new(1.25, 1.25, 1.25), CFrame.new(0, top + 0.2, 0), def.color, BALL)
		for i = 1, 8 do
			piece(model, head, "Spike", Vector3.new(0.16, 0.8, 0.16), CFrame.new(0, top + 0.3, 0) * CFrame.Angles(0, i * math.pi / 4, 0) * CFrame.Angles(0.75, 0, 0) * CFrame.new(0, 0.75, 0), def.glow)
		end
	elseif id == 3 then -- Bramble: horns and shoulder guards
		piece(model, head, "Band", Vector3.new(h.X + 0.12, 0.28, h.Z + 0.12), CFrame.new(0, top - 0.28, 0), def.color)
		for _, s in ipairs({ -1, 1 }) do
			piece(model, head, "Horn", Vector3.new(0.3, 0.75, 0.3), CFrame.new(s * h.X * 0.46, top + 0.12, 0) * CFrame.Angles(0, 0, -s * 0.6), def.dark)
			piece(model, head, "Tip", Vector3.new(0.2, 0.55, 0.2), CFrame.new(s * h.X * 0.62, top + 0.62, 0) * CFrame.Angles(0, 0, s * 0.15), def.glow)
			piece(model, chest, "Shoulder", Vector3.new(0.95, 0.6, 1.2), CFrame.new(s * (c.X / 2 + 0.52), c.Y / 2 - 0.12, 0) * CFrame.Angles(0, 0, -s * 0.2), def.color)
		end
	elseif id == 4 then -- Ironbark: bark plates, a helmet and a glowing crack
		piece(model, head, "Helmet", Vector3.new(h.X + 0.22, h.Y * 0.5, h.Z + 0.22), CFrame.new(0, top - h.Y * 0.14, 0), def.dark)
		piece(model, head, "Crest", Vector3.new(0.24, 0.55, h.Z + 0.35), CFrame.new(0, top + 0.32, 0), def.color)
		piece(model, chest, "Plate", Vector3.new(c.X + 0.2, c.Y * 0.8, c.Z + 0.3), CFrame.new(0, 0.05, 0), def.dark)
		piece(model, chest, "Crack", Vector3.new(0.16, c.Y * 0.6, 0.06), CFrame.new(0.2, 0.05, -c.Z / 2 - 0.17) * CFrame.Angles(0, 0, 0.5), def.glow, nil, NEON)
		for _, s in ipairs({ -1, 1 }) do
			piece(model, chest, "Shoulder", Vector3.new(1.05, 0.7, 1.35), CFrame.new(s * (c.X / 2 + 0.56), c.Y / 2 - 0.12, 0) * CFrame.Angles(0, 0, -s * 0.18), def.color)
			piece(model, chest, "Splinter", Vector3.new(0.26, 0.9, 0.26), CFrame.new(s * (c.X / 2 + 0.75), c.Y / 2 + 0.5, 0) * CFrame.Angles(0, 0, -s * 0.4), def.dark)
		end
	elseif id == 0 then -- the rival: a straw hat, blue overalls and a big moustache
		piece(model, head, "Brim", Vector3.new(h.X * 1.9, 0.18, h.Z * 1.9), CFrame.new(0, top - 0.06, 0) * CFrame.Angles(0.06, 0, 0.05), def.glow)
		piece(model, head, "Hat", Vector3.new(h.X * 1.08, 0.62, h.Z * 1.08), CFrame.new(0, top + 0.3, 0), def.glow)
		piece(model, head, "HatBand", Vector3.new(h.X * 1.12, 0.2, h.Z * 1.12), CFrame.new(0, top + 0.1, 0), def.color)
		piece(model, head, "Moustache", Vector3.new(h.X * 0.7, 0.2, 0.14), CFrame.new(0, -h.Y * 0.16, -h.Z / 2 - 0.05), Color3.fromRGB(150, 76, 40))
		for _, s in ipairs({ -1, 1 }) do
			piece(model, head, "Curl", Vector3.new(0.18, 0.3, 0.14), CFrame.new(s * h.X * 0.36, -h.Y * 0.1, -h.Z / 2 - 0.05), Color3.fromRGB(150, 76, 40))
			piece(model, chest, "Strap", Vector3.new(0.3, c.Y * 0.62, c.Z + 0.12), CFrame.new(s * c.X * 0.3, c.Y * 0.2, 0), def.dark)
			piece(model, chest, "Button", Vector3.new(0.2, 0.2, 0.08), CFrame.new(s * c.X * 0.3, c.Y * 0.02, -c.Z / 2 - 0.1), def.glow)
		end
		piece(model, chest, "Bib", Vector3.new(c.X * 0.8, c.Y * 0.5, c.Z + 0.16), CFrame.new(0, -c.Y * 0.24, 0), def.dark)
	else -- the Harvest King: a crown, a cape and gold
		piece(model, head, "CrownBand", Vector3.new(h.X + 0.16, 0.34, h.Z + 0.16), CFrame.new(0, top - 0.02, 0), def.glow)
		for i = 0, 5 do
			local a = i * math.pi / 3
			local x, z = math.sin(a) * h.X * 0.5, math.cos(a) * h.Z * 0.5
			piece(model, head, "CrownPoint", Vector3.new(0.24, 0.55, 0.24), CFrame.new(x, top + 0.36, z) * CFrame.Angles(0, a, 0), def.glow)
			piece(model, head, "Gem", Vector3.new(0.2, 0.2, 0.2), CFrame.new(x, top + 0.68, z), def.color, BALL, NEON)
		end
		piece(model, chest, "Plate", Vector3.new(c.X + 0.18, c.Y * 0.85, c.Z + 0.26), CFrame.new(0, 0.02, 0), def.dark)
		piece(model, chest, "Emblem", Vector3.new(0.12, 0.7, 0.7), CFrame.new(0, 0.1, -c.Z / 2 - 0.16) * CFrame.Angles(0, math.pi / 2, 0), def.glow, CYL, NEON)
		piece(model, chest, "Cape", Vector3.new(c.X + 0.7, 3.4, 0.14), CFrame.new(0, -0.95, c.Z / 2 + 0.36) * CFrame.Angles(-0.16, 0, 0), def.color)
		for _, s in ipairs({ -1, 1 }) do
			piece(model, chest, "Shoulder", Vector3.new(1.1, 0.72, 1.4), CFrame.new(s * (c.X / 2 + 0.58), c.Y / 2 - 0.12, 0) * CFrame.Angles(0, 0, -s * 0.18), def.color)
			piece(model, chest, "Stud", Vector3.new(0.5, 0.5, 0.5), CFrame.new(s * (c.X / 2 + 0.7), c.Y / 2 + 0.32, 0), def.glow, BALL)
		end
	end
end

-- The bot at a rank (D-128): the same thinking, more health and power, faster eyes.
local function strong(id: number, rank: number): any
	local def, r = table.clone(B.list[id]) :: any, Config.BotRanks[rank]
	def.health = math.floor(def.health * r.health + 0.5)
	def.power *= r.power
	def.react *= r.quick
	return def
end
local function rankOf(player: Player, id: number): number
	local profile = Bridge.Get(player)
	return if profile then profile.social.arena.botRanks[id] or 1 else 1 -- (the rival has no rank)
end

-- For the client: the rank of each bot, and which eggs are already won today.
function Bots.Tell(player: Player)
	local profile = Bridge.Get(player)
	if profile then
		local mine, today = profile.social.arena, Clock.Now() // 86400
		local eggs = {}
		for id = 1, #B.list do
			eggs[id] = if mine.botEggs[id] == today then "1" else "0"
		end
		player:SetAttribute("BotRanks", table.concat(mine.botRanks))
		player:SetAttribute("BotEggs", table.concat(eggs))
	end
end

-- Coins for the next rank of one bot. Checked and paid in one step.
function Bots.Upgrade(player: Player, id: any): Result
	if not Net.IsInt(id, 1, #B.list) then
		return result(false, "bad_request", "")
	elseif matches[player] or making[player] then
		return result(false, "busy", "")
	end
	local profile = Bridge.GetWritable(player)
	if not profile then
		return result(false, "not_ready", "Your data isn't loaded, so you can't upgrade right now. Try rejoining.")
	end
	local ranks = profile.social.arena.botRanks
	local cost = Config.BotRankCost(id, ranks[id])
	if not cost then
		return result(false, "max", B.list[id].name .. " is at the highest rank already. Beat it for an egg!")
	elseif profile.economy.coins < cost then
		return result(false, "coins", string.format("You need %s more Coins.", Config.Commas(cost - profile.economy.coins)))
	end
	profile.economy.coins -= cost
	ranks[id] += 1
	Bridge.MarkDirty(player)
	Net.MarkStateDirty(player)
	Bots.Tell(player)
	Analytics.Coins(player, "Sink", cost, profile.economy.coins, "Shop", "Bot-" .. id .. "-" .. ranks[id])
	Log.Info("Bots", "u%d raised %s to %s for %d", player.UserId, B.list[id].name, Config.BotRanks[ranks[id]].name, cost)
	return result(true, "upgraded", "")
end

-- Yields the first time. nil: no body now.
local function build(id: number, rank: number): Model?
	local template = figure(id)
	if not template then
		return nil
	end
	local def = B.list[id]
	local model = template:Clone()
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not hum or not root or not root:IsA("BasePart") or not model:FindFirstChild("Head") or not model:FindFirstChild("UpperTorso") or not model:FindFirstChild("LowerTorso") then
		model:Destroy()
		return nil
	end
	for _, x in ipairs(model:GetDescendants()) do
		if x:IsA("BaseScript") or x:IsA("Accessory") or x:IsA("Clothing") or x:IsA("ShirtGraphic") or x:IsA("Decal") then
			x:Destroy()
		end
	end
	model.Name = def.name
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath, hum.RequiresNeck, hum.AutoRotate = false, false, false
	for _, state in ipairs({ Enum.HumanoidStateType.Dead, Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.Climbing }) do
		hum:SetStateEnabled(state, false)
	end
	if not hum:FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = hum
	end
	local ok, err = pcall(function()
		dress(model, id)
		BotLooks.Rank(model, rank)
	end)
	if not ok then
		Log.Warn("Bots", "%s has no costume: %s", def.name, tostring(err))
	end
	model:ScaleTo(def.scale)
	model.PrimaryPart = root
	local at = Instance.new("Attachment")
	at.Name = "BotTurn"
	at.Parent = root
	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = at
	turn.MaxTorque = 1e6
	turn.Responsiveness = 28
	turn.Parent = root
	-- the name over its head
	local bb = Instance.new("BillboardGui")
	bb.Name = "Label"
	bb.Size = UDim2.fromScale(6, 1.3)
	bb.StudsOffset = Vector3.new(0, 4 * def.scale, 0)
	bb.MaxDistance = 90
	bb.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.TextScaled = true
	require(game:GetService("ReplicatedStorage").Shared.Gameplay.SignLook).Dress(label, def.color:Lerp(Color3.new(1, 1, 1), 0.35), 2.5)
	label.Text = def.name
	label.Parent = bb
	bb.Parent = root
	return model
end

------------------------------------------------------------------------------------------
-- Moving: thrown by a hit, dashing, or on its own feet
------------------------------------------------------------------------------------------
local function fly(bot: Bot, dir: Vector3, air: number, airStuds: number, skid: number, skidStuds: number, up: number?, to: BasePart?)
	air = math.max(0.05, air)
	bot.fly = { t0 = os.clock(), dir = dir, air = air, airStuds = airStuds, skid = skid, skidStuds = skidStuds, to = to }
	bot.hum:Move(Vector3.zero)
	if up then
		bot.hum:ChangeState(Enum.HumanoidStateType.Freefall)
		bot.root.AssemblyLinearVelocity = dir * (airStuds / air) + Vector3.new(0, up, 0)
	end
end

-- Combat: a combo's ending throws the body. `plan` is Combat's Flight.
function Bots.Launch(bot: Bot, plan: any)
	fly(bot, plan.dir, plan.air, plan.airStuds, C.knockback.skidSeconds, plan.fullStuds - plan.airStuds, plan.up)
end
-- ... a push without a launch (Ram, Lash).
function Bots.Push(bot: Bot, dir: Vector3, studs: number)
	fly(bot, dir, 0.22, studs * 0.8, 0.12, studs * 0.2)
end
-- ... the small push of a normal hit.
function Bots.Nudge(bot: Bot, velocity: Vector3)
	local v = flat(velocity)
	if not bot.fly and v.Magnitude > 0.1 then
		fly(bot, v.Unit, 0.12, v.Magnitude * 0.12, 0, 0)
	end
end

function Bots.Show(f: any)
	local pose = if f.down or f.lostUntil > 0 then "down" else "stand"
	if f.inst:GetAttribute("Pose") ~= pose then
		f.inst:SetAttribute("Pose", pose)
	end
end

-- Every frame, for the few bodies there are.
local function moveBodies()
	local now = os.clock()
	for _, list in ipairs({ matches, loose }) do
	for _, match in pairs(list) do
		local bot = match.bot
		local root = bot.root
		if not root.Parent or root.Anchored then
			continue
		end
		local f = bot.fly
		if f then
			local t = now - f.t0
			local speed = if t < f.air then f.airStuds / f.air elseif t < f.air + f.skid then 2 * f.skidStuds / f.skid * (1 - (t - f.air) / f.skid) else -1
			local to = f.to
			if to and to.Parent and flat(to.Position - root.Position).Magnitude <= 4.2 then
				speed = -1 -- there
			end
			if speed < 0 then
				bot.fly = nil
				speed = 0
			end
			root.AssemblyLinearVelocity = Vector3.new(f.dir.X * speed, root.AssemblyLinearVelocity.Y, f.dir.Z * speed)
		end
		-- its own feet: the running clip follows the speed (server animations reach every screen)
		local along = flat(root.AssemblyLinearVelocity).Magnitude
		local walking = along > 2 and not bot.fly and match.fighter.lostUntil <= 0 and not match.fighter.down
		local run = bot.run
		if run then
			if walking and not run.IsPlaying then
				run:Play(0.12)
			elseif not walking and run.IsPlaying then
				run:Stop(0.18)
			end
			if walking and math.abs(run.Speed - along / 16) > 0.12 then
				run:AdjustSpeed(along / 16)
			end
		end
	end
	end
end

------------------------------------------------------------------------------------------
-- Thinking, ten times a second
------------------------------------------------------------------------------------------
local seeParams = RaycastParams.new()
seeParams.FilterType = Enum.RaycastFilterType.Exclude
seeParams.RespectCanCollide = true

-- Walks `way`, over low walls and along high ones.
local function walk(match: Match, way: Vector3, now: number)
	local bot = match.bot
	local root = bot.root
	if way.Magnitude < 0.05 then
		bot.hum:Move(Vector3.zero)
		bot.stuckAt, bot.stuckFrom = now, root.Position
		return
	end
	way = way.Unit
	seeParams.FilterDescendantsInstances = { bot.model, match.character :: Instance }
	local low = workspace:Raycast(root.Position - Vector3.new(0, 1.4, 0), way * 4.5, seeParams)
	if low and math.abs(low.Normal.Y) < 0.5 then
		if workspace:Raycast(root.Position + Vector3.new(0, 1.8, 0), way * 4.5, seeParams) then
			local along = way - low.Normal * way:Dot(low.Normal)
			way = if along.Magnitude > 0.2 then along.Unit else low.Normal:Cross(Vector3.yAxis) * bot.side
		else
			bot.hum.Jump = true
		end
	end
	if now - bot.stuckAt > 0.7 then
		if flat(root.Position - bot.stuckFrom).Magnitude < 1 then
			bot.side = -bot.side
			bot.hum.Jump = true
		end
		bot.stuckAt, bot.stuckFrom = now, root.Position
	end
	bot.hum:Move(way)
end

local function think(core: any, match: Match, now: number)
	local bot, f, def = match.bot, match.fighter, match.def
	local foe = core.Fighters()[match.player]
	local foeRoot = rootOf(match.player)
	if not match.live or not foe or not foeRoot or foe.lostUntil > 0 or f.lostUntil > 0 or f.down or now < f.stunUntil or bot.fly then
		bot.hum:Move(Vector3.zero)
		bot.stuckAt, bot.stuckFrom = now, bot.root.Position
		if f.down or now < f.stunUntil then
			bot.comboLeft = 0
			bot.nextAttackAt = math.max(bot.nextAttackAt, now + def.react)
		end
		return
	end
	local to = flat(foeRoot.Position - bot.root.Position)
	local dist = to.Magnitude
	local dir = if dist > 0.1 then to.Unit else flat(bot.root.CFrame.LookVector).Unit
	local across = dir:Cross(Vector3.yAxis) * bot.side
	bot.turn.CFrame = CFrame.lookAt(Vector3.zero, dir)
	local reach = C.classes[f.class].reach
	local free = not f.pending and now >= math.max(f.busyUntil, f.strikeAt)

	-- its pet, by the same rules as a player's
	local mine = f.pet and Config.BotPets[match.id]
	if mine and bot.petAt == 0 then
		bot.petAt = now + between(mine.every)
	elseif mine and now >= bot.petAt then
		local attack = core.PetChoice(f, dist)
		if attack and core.PetAttack(f, attack.slot, dir) then
			bot.petAt = now + between(mine.every)
		end
	end

	-- somebody swings at it: block, or step aside, after its reaction time
	local swing = foe.pending
	if swing and swing ~= bot.seen and dist <= reach + 6 then
		bot.seen = swing
		local roll = math.random()
		if roll < def.block then
			if now >= bot.blockUntil then
				bot.blockFrom = now + def.react
				bot.blockUntil = bot.blockFrom + 0.5 + math.random() * 0.5
			end
		elseif roll < def.block + def.dodge and now >= bot.dodgeAt and free then
			bot.dodgeAt = now + 2.5
			bot.comboLeft = 0
			f.immuneUntil = math.max(f.immuneUntil, now + Config.Movement.dodge.invulnerableSeconds)
			fly(bot, across, 0.2, 12, 0, 0)
			return
		end
	end
	if now >= bot.blockFrom and now < bot.blockUntil then
		if not f.wantBlock then
			core.DummyBlock(f, true)
		end
		walk(match, if dist < 5 then -dir else Vector3.zero, now)
		return
	elseif f.wantBlock then
		core.DummyBlock(f, false)
	end

	-- a guard that stays up is jumped on
	if foe.blocking and free and dist < 9 and now >= bot.slamAt then
		bot.slamAt = now + 1.2
		if math.random() < def.slam and core.DummyAttack(f, "slam", dir, 0.55, C.slam.damage, 7) then
			bot.hum.Jump = true
			bot.nextAttackAt = now + 0.55 + between(def.rest)
			return
		end
	end
	-- a dash that ends in a punch, like the players'
	if free and dist > 10 and dist < 21 and now >= bot.dashAt and now >= bot.nextAttackAt then
		bot.dashAt = now + 1.5
		if math.random() < def.dash then
			bot.dashAt = now + 3.5
			fly(bot, dir, 0.2, 16, 0, 0, nil, foeRoot)
			core.BotDash(f)
			bot.nextAttackAt = now + 0.2 + C.dashStrike.recovery
			return
		end
	end

	if dist > reach - 0.5 then
		if dist > reach + 3 then
			bot.comboLeft = 0
		end
		walk(match, if now < bot.nextAttackAt and dist < CHASE * 0.6 and not def.calm then across else dir, now)
		return
	end
	if bot.comboLeft <= 0 and now >= bot.nextAttackAt then
		bot.comboLeft = math.random(def.combo[1], def.combo[2])
	end
	if bot.comboLeft > 0 then
		if free and core.BotStrike(f, dir) then
			bot.comboLeft -= 1
			if bot.comboLeft <= 0 then
				bot.nextAttackAt = now + between(def.rest)
			end
		end
		walk(match, if dist > 4 then dir else Vector3.zero, now)
	else
		-- resting: circles at the edge of its reach
		if now >= bot.sideUntil then
			bot.sideUntil = now + 0.8 + math.random() * 1.4
			bot.side = if math.random() < 0.5 then 1 else -1
		end
		-- (calm: Rusty in the tutorial stands before a beginner, so that every punch can land)
		walk(match, if def.calm then (if dist > 5.5 then dir else Vector3.zero) else across - dir * (if dist < 6.5 then 0.8 else 0), now)
	end
end

------------------------------------------------------------------------------------------
-- The fight
------------------------------------------------------------------------------------------
local function anchor(match: Match, on: boolean)
	local root = rootOf(match.player)
	if root and match.player.Character == match.character then
		root.Anchored = on
	end
end
local function absent(match: Match): boolean
	local player = match.player
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	return player.Parent == nil or character ~= match.character or rootOf(player) == nil or not hum or hum.Health <= 0
end

local function putBot(core: any, match: Match, model: Model)
	match.rank = model:GetAttribute("Rank") :: number or 1
	match.def = strong(match.id, match.rank)
	local def = match.def
	if match.lesson then
		def.power *= match.lesson.ease
	end
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true -- until the fight starts
	model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	model:PivotTo(match.place or DuelGrounds.Start(match.ground, -1))
	local bot: Bot = {
		model = model, root = root, hum = hum, turn = root:FindFirstChildOfClass("AlignOrientation") :: AlignOrientation, run = nil, fly = nil,
		comboLeft = 0, nextAttackAt = 0, blockFrom = 0, blockUntil = 0, dodgeAt = 0, dashAt = 0, petAt = 0, slamAt = 0, seen = nil,
		side = if math.random() < 0.5 then 1 else -1, sideUntil = 0, stuckAt = 0, stuckFrom = root.Position,
	}
	bot.turn.CFrame = root.CFrame.Rotation
	model:SetAttribute("Pose", "stand")
	model:SetAttribute("Bot", match.id)
	model:SetAttribute("BotFor", match.player.UserId)
	CollectionService:AddTag(model, "CombatDummy") -- devices animate it like the straw dummies
	model.Parent = workspace
	model:AddPersistentPlayer(match.player)
	local animator = hum:FindFirstChildOfClass("Animator")
	if animator then
		pcall(function()
			local clip = Instance.new("Animation")
			clip.AnimationId = RUN
			local track = animator:LoadAnimation(clip)
			track.Priority = Enum.AnimationPriority.Movement
			track.Looped = true
			bot.run = track
		end)
	end
	match.bot = bot
	match.fighter = core.AddBot(model, bot, match, def, if match.lesson then nil else Config.BotPets[match.id])
end

local function takeBot(core: any, match: Match)
	core.Remove(match.fighter)
	match.bot.model:Destroy()
end

-- Dark for a moment, both on their marks, three seconds, go.
local function intro(core: any, match: Match)
	local now = os.clock()
	local def = B.list[match.id]
	match.phase, match.live, match.won = "intro", false, nil
	match.moveAt = now + D.fadeSeconds
	match.liveAt = match.moveAt + D.settleSeconds + D.countdownSeconds
	match.endAt = match.liveAt + B.fightSeconds
	match.nextAt, match.standAt = math.huge, math.huge
	anchor(match, true)
	local mine = core.Fighters()[match.player]
	local pet = mine and mine.pet and C.pets[mine.pet]
	Net.Duel:FireClient(match.player, {
		kind = "start",
		arena = true,
		bot = match.id,
		lesson = match.lesson ~= nil or nil, crop = match.lesson and match.lesson.crop,
		round = 1, mine = 0, theirs = 0,
		me = { userId = match.player.UserId, name = match.player.DisplayName, class = mine and mine.class or "Balanced", pet = pet and pet.name or nil, rarity = pet and pet.rarity or nil },
		foe = { name = def.name, class = def.level, rank = match.rank },
		at = DuelGrounds.Start(match.ground, 1),
		ground = match.ground.name,
		moveAt = shared(match.moveAt), liveAt = shared(match.liveAt), overtimeAt = shared(match.endAt), closedAt = shared(match.endAt + 60),
	})
end

local function start(core: any, player: Player, id: number, model: Model, lesson: any?)
	local slot = 1
	while slots[slot] do
		slot += 1
	end
	slots[slot] = true
	local s = A.court
	local ground = DuelGrounds.Build(0, 0, { player }, {
		name = "BotCourt_" .. slot, centre = D.origin + Vector3.new(D.spacing * (slot - 1), 0, B.away),
		size = s.size, thick = s.thick, wallHeight = B.wallHeight, startStuds = B.startStuds, stands = true,
	})
	local root = rootOf(player)
	local match: Match = {
		player = player, id = id, rank = 1, def = B.list[id], slot = slot, ground = ground, character = player.Character, before = 0, from = root and root.CFrame or nil,
		bot = nil :: any, fighter = nil, phase = "intro", live = false, moveAt = 0, liveAt = 0, endAt = 0, nextAt = math.huge, standAt = math.huge, won = nil, changing = false, lesson = lesson, place = nil,
	}
	putBot(core, match, model)
	matches[player] = match
	player:SetAttribute("InDuel", true)
	player:SetAttribute("BotFight", id)
	Steal.BreakHold(player)
	match.before = core.EnterDuel(player, match)
	local at = DuelGrounds.Start(ground, 1).Position
	task.spawn(function()
		pcall(function()
			player:RequestStreamAroundAsync(at, 2)
		end)
	end)
	intro(core, match)
	Log.Info("Bots", "u%d fights %s", player.UserId, B.list[id].name)
	Analytics.Event(player, "BotFight", 1, "Bot - " .. B.list[id].name)
end

-- The fight is decided (nil: the time is up and nobody is ahead).
local function finish(match: Match, won: boolean?, why: string)
	if match.phase ~= "intro" and match.phase ~= "fight" then
		return
	end
	local now = os.clock()
	local player = match.player
	local fought = match.fighter.health <= match.fighter.maxHealth * (1 - B.foughtShare)
	match.phase, match.live, match.won = "over", false, won
	match.nextAt = now + A.againSeconds
	match.standAt = now + 2.5
	anchor(match, false)
	match.bot.hum:Move(Vector3.zero)
	local xp, luck = 0, 0
	if player.Parent and why ~= "left" and (won == true or fought) and not match.lesson then
		xp, luck = FightLuck.Bot(player, match.id, won == true)
	end
	-- D-128: the last rank gives an egg, once a day. The day is written first, then the egg is given.
	local prize: string? = nil
	local profile = Bridge.GetWritable(player)
	if won == true and match.rank >= #Config.BotRanks and player.Parent and profile and not match.lesson then
		Badges.Give(player, "Bot" .. match.id)
		local mine, today = profile.social.arena, Clock.Now() // 86400
		if mine.botEggs[match.id] ~= today then
			mine.botEggs[match.id] = today
			local given, card = Pets.Prize(player, B.list[match.id].prize)
			if given then
				prize = Config.Eggs[B.list[match.id].prize].name
			else
				mine.botEggs[match.id] = 0
			end
			if card then
				Pets.Reveal(player, card) -- their screen keeps it until the fight is over
			end
			Bots.Tell(player)
		end
	end
	local after = if won and match.id < #B.list and not match.lesson then match.id + 1 else match.id
	Net.Duel:FireClient(player, {
		kind = "result",
		arena = true,
		bot = match.id,
		won = won,
		why = why, -- "ko" | "time" | "left"
		mine = if won then 1 else 0,
		theirs = if won == false then 1 else 0,
		foe = B.list[match.id].name,
		coins = 0,
		xp = xp,
		luck = luck / Config.FightLuck.full,
		again = B.list[after].name,
		rank = match.rank,
		prize = prize,
		rematch = why ~= "left" and not (match.lesson and won == true),
		lesson = match.lesson ~= nil or nil, crop = match.lesson and match.lesson.crop,
		backAt = shared(match.nextAt),
	})
	Log.Info("Bots", "u%d against %s: %s (%s), %d XP", player.UserId, B.list[match.id].name, if won then "won" elseif won == false then "lost" else "even", why, xp)
	Analytics.Event(player, "BotFightEnded", 1, "Bot - " .. B.list[match.id].name, "Won - " .. tostring(won == true))
end

local function leaving(match: Match)
	match.phase = "leaving"
	match.nextAt = os.clock() + D.fadeSeconds
	Net.Duel:FireClient(match.player, { kind = "back", backAt = shared(match.nextAt) })
end

local function goHome(core: any, match: Match)
	local player = match.player
	match.phase = "home"
	match.nextAt = os.clock() + D.homeSeconds
	match.character = player.Character -- (a reset gave them a new body)
	anchor(match, true)
	player:SetAttribute("InDuel", nil)
	player:SetAttribute("BotFight", nil)
	core.LeaveDuel(player, match.before, true, match.from)
	player:SetAttribute("BotCourt", true) -- until the court is gone (Duels waits for it)
	Net.Duel:FireClient(player, { kind = "end" })
	local root = rootOf(player)
	match.from = root and root.CFrame or nil
end

local function close(core: any, match: Match)
	matches[match.player] = nil
	match.player:SetAttribute("BotCourt", nil)
	slots[match.slot] = nil
	anchor(match, false)
	takeBot(core, match)
	match.ground.model:Destroy()
	local lesson = match.lesson
	if lesson and lesson.done and match.phase == "home" and match.player.Parent then
		task.spawn(lesson.done, match.won == true)
	end
end

-- The next one: the same bot after a loss, a harder one after a win.
local function again(core: any, match: Match)
	if match.changing then
		return
	end
	match.changing = true
	local id = if match.won and match.id < #B.list and not match.lesson then match.id + 1 else match.id
	if match.lesson then
		match.lesson.ease *= Config.Rival.easier -- easier each time
	end
	task.spawn(function()
		local ok, model = pcall(build, id, rankOf(match.player, id))
		match.changing = false
		if matches[match.player] ~= match or match.phase ~= "over" or absent(match) then
			if ok and model then
				(model :: Model):Destroy()
			end
			return
		elseif not ok or not model then
			leaving(match)
			return
		end
		local f = core.Fighters()[match.player]
		match.before = math.min(match.before, math.max(if f and f.lostUntil <= 0 then f.health else 0, C.loseHealth)) -- never a free heal
		takeBot(core, match)
		match.id = id
		match.player:SetAttribute("BotFight", id)
		putBot(core, match, model :: Model)
		core.DuelRound(match.player)
		intro(core, match)
	end)
end

local function step(core: any, match: Match, now: number)
	local player = match.player
	if match.phase == "home" then
		local root = rootOf(player)
		if match.from and root and player.Character == match.character and (root.Position - match.from.Position).Magnitude > 3 then
			(root.Parent :: Model):PivotTo(match.from)
		end
		if now >= match.nextAt then
			close(core, match)
		end
		return
	elseif match.phase == "leaving" then
		if now >= match.nextAt then
			goHome(core, match)
		end
		return
	elseif match.phase == "over" then
		if now >= match.standAt and not absent(match) then
			match.standAt = math.huge
			core.DuelRound(player) -- on your feet while you choose
		end
		if not match.changing and (now >= match.nextAt or absent(match)) then
			leaving(match)
		end
		return
	end
	if absent(match) then
		finish(match, false, "left")
		return
	end
	if match.phase == "intro" then
		if now >= match.moveAt then
			local root, place = rootOf(player), DuelGrounds.Start(match.ground, 1)
			if root and match.character and (root.Position - place.Position).Magnitude > 3 then
				match.character:PivotTo(place)
			end
		end
		if now >= match.liveAt then
			match.phase, match.live = "fight", true
			anchor(match, false)
			match.bot.root.Anchored = false
			pcall(function()
				match.bot.root:SetNetworkOwner(nil)
			end)
			match.bot.nextAttackAt = now + B.list[match.id].react + 0.4
			core.Refresh(player)
			core.RefreshFighter(match.fighter)
		end
		return
	end
	local f, b = core.Fighters()[player], match.fighter
	local meOut, botOut = not f or f.lostUntil > 0, b.lostUntil > 0
	if meOut or botOut then
		finish(match, botOut, "ko")
		return
	elseif now >= match.endAt then
		local mine, its = f.health / f.maxHealth, b.health / b.maxHealth
		finish(match, if math.abs(mine - its) < 0.02 then nil else mine > its, "time")
		return
	end
	for _, body in ipairs({ rootOf(player), match.bot.root } :: { BasePart }) do
		local back = DuelGrounds.Outside(match.ground, body.Position)
		if back then
			(body.Parent :: Model):PivotTo(CFrame.new(back) * body.CFrame.Rotation)
			body.AssemblyLinearVelocity = Vector3.zero
		end
	end
	think(core, match, now)
end

------------------------------------------------------------------------------------------
-- From the Arena (Combat/Arena passes the buttons on)
------------------------------------------------------------------------------------------
function Bots.Has(player: Player): boolean
	return matches[player] ~= nil
end

-- why: what the Arena says about this player right now (nil: ready).
function Bots.Fight(core: any, player: Player, id: any, why: string?): Result
	if not Net.IsInt(id, 1, #B.list) then
		return result(false, "bad_request", "")
	elseif matches[player] or making[player] then
		return result(false, "busy", "")
	elseif not Bridge.GetWritable(player) then
		return result(false, "not_ready", "Your data isn't loaded, so you can't fight right now. Try rejoining.")
	elseif why then
		return result(false, "not_allowed", why)
	end
	making[player] = true
	task.spawn(function()
		local ok, model = pcall(build, id, rankOf(player, id))
		making[player] = nil
		if not ok or not model then
			if player.Parent then
				Net.Tell(player, "The bot is not ready yet. Try again in a moment.")
			end
			return
		end
		if player.Parent == nil or matches[player] or player:GetAttribute("InDuel") or core.DuelBlock(player, nil) or not rootOf(player) or Steal.IsCarrying(player) then
			(model :: Model):Destroy()
			return
		end
		start(core, player, id, model :: Model)
	end)
	return result(true, "bot", "")
end

-- The rival of the tutorial (Tutorial/RivalLesson). Body: yields the first time; nil if it cannot be made now.
function Bots.Body(id: number): Model?
	local ok, model = pcall(build, id, 1)
	return if ok then model else nil
end
-- Out in the world: `scene` has what a Match has (player, id, character, phase, live, place, lesson).
function Bots.Loose(core: any, scene: any, model: Model)
	putBot(core, scene, model)
	loose[scene.player] = scene
	scene.bot.root.Anchored = false
	pcall(function()
		scene.bot.root:SetNetworkOwner(nil)
	end)
end
function Bots.Think(core: any, scene: any, now: number)
	think(core, scene, now)
end
function Bots.WalkTo(scene: any, goal: Vector3, now: number): number
	local way = flat(goal - scene.bot.root.Position)
	if way.Magnitude > 0.5 then
		scene.bot.turn.CFrame = CFrame.lookAt(Vector3.zero, way.Unit)
	end
	walk(scene, if way.Magnitude > 1.5 then way else Vector3.zero, now)
	return way.Magnitude
end
function Bots.Drop(core: any, scene: any)
	if loose[scene.player] == scene then
		loose[scene.player] = nil
	end
	if scene.bot then
		takeBot(core, scene)
		scene.bot, scene.fighter = nil, nil
	end
end
-- The 1v1 against him, on a court. False: not now.
function Bots.Lesson(core: any, player: Player, lesson: any): boolean
	local model = Bots.Body(0)
	if not model then
		return false
	elseif player.Parent == nil or matches[player] or making[player] or player:GetAttribute("InDuel") or core.DuelBlock(player, nil) or not rootOf(player) or Steal.IsCarrying(player) then
		model:Destroy()
		return false
	end
	start(core, player, 0, model, lesson)
	return true
end
function Bots.QuitLesson(player: Player)
	local match = matches[player]
	if match and match.lesson then
		match.lesson.done = nil
		if match.phase ~= "home" and match.phase ~= "leaving" then
			leaving(match)
		end
	end
end

-- The two buttons on the result card.
function Bots.Act(core: any, player: Player, what: string): Result
	local match = matches[player]
	if not match or match.phase ~= "over" then
		return result(false, "gone", "")
	elseif what == "exit" then
		if not match.changing then
			leaving(match)
		end
	elseif not absent(match) then
		again(core, match)
	end
	return result(true, what, "")
end

function Bots.Step(core: any, now: number)
	for _, match in pairs(matches) do
		step(core, match, now)
	end
end

function Bots.Forget(core: any, player: Player)
	local match = matches[player]
	if match then
		player:SetAttribute("InDuel", nil)
		player:SetAttribute("BotFight", nil)
		core.LeaveDuel(player, match.before, false)
		close(core, match)
	end
end

function Bots.Init()
	RunService.Heartbeat:Connect(moveBodies)
	-- one dressed body of each for the devices, which show them at the Arena in each player's ranks
	task.spawn(function()
		local folder = Instance.new("Folder")
		folder.Name = "BotModels"
		for id = 1, #B.list do
			local ok, model = pcall(build, id, 1)
			if ok and model then
				for _, x in ipairs((model :: Model):GetDescendants()) do
					if x:IsA("AlignOrientation") or x:IsA("BillboardGui") or x.Name == "BotTurn" then
						x:Destroy()
					end
				end
				(model :: any).PrimaryPart.Anchored = true;
				(model :: Model).Name = tostring(id);
				(model :: Model).Parent = folder
			end
		end
		folder.Parent = game:GetService("ReplicatedStorage")
	end)
end

-- Studio tests only: a still body that takes hits, for the Arena's teams with one real player.
function Bots.BodyForTests(): Model?
	return build(1, 1)
end
function Bots.StandIn(core: any, duel: any, model: Model, place: CFrame)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	model:PivotTo(place)
	local bot: Bot = {
		model = model, root = root, hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid, turn = root:FindFirstChildOfClass("AlignOrientation") :: AlignOrientation, run = nil, fly = nil,
		comboLeft = 0, nextAttackAt = 0, blockFrom = 0, blockUntil = 0, dodgeAt = 0, dashAt = 0, slamAt = 0, seen = nil,
		side = 1, sideUntil = 0, stuckAt = 0, stuckFrom = root.Position,
	}
	CollectionService:AddTag(model, "CombatDummy")
	model.Parent = workspace
	core.AddBot(model, bot, duel, B.list[1])
end

-- Studio tests only.
function Bots.Debug(player: Player): { [string]: any }?
	local match = matches[player]
	if not match then
		return nil
	end
	return {
		id = match.id, phase = match.phase, live = match.live, won = match.won, health = match.fighter.health, maxHealth = match.fighter.maxHealth,
		at = match.bot.root.Position, centre = match.ground.centre, combo = match.fighter.comboStep, blocking = match.fighter.blocking,
	}
end
function Bots.SetForTests(player: Player, key: string, value: any)
	local match = matches[player]
	if match and key == "health" then
		match.fighter.health = value
	elseif match and key == "time" then
		match.endAt = os.clock() + value
	end
end

return Bots
