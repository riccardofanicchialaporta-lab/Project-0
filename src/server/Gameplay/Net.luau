--!strict
-- Remotes, player notices, state pushes and per-player rate limits.
-- Client -> server remotes are few and every handler validates its own arguments.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Gameplay.Config)

local Net = {}

local remotesFolder = ReplicatedStorage.Shared.Gameplay:FindFirstChild("Remotes")
if not remotesFolder then
	local f = Instance.new("Folder")
	f.Name = "Remotes"
	f.Parent = ReplicatedStorage.Shared.Gameplay
	remotesFolder = f
end

local function remote(name: string): RemoteEvent
	local r = (remotesFolder :: Folder):FindFirstChild(name) :: RemoteEvent?
	if not r then
		local made = Instance.new("RemoteEvent")
		made.Name = name
		made.Parent = remotesFolder
		r = made
	end
	return r :: RemoteEvent
end

-- server -> client
Net.Notice = remote("Notice")
Net.State = remote("State")
Net.ExpansionOffer = remote("ExpansionOffer")
Net.PetHatched = remote("PetHatched")
Net.OpenPanel = remote("OpenPanel")
Net.Tutorial = remote("Tutorial") -- (state: {step, id, text, hint, target, done})
Net.PullResult = remote("PullResult") -- ({perfect, streak, bonusCoins, tug, tugPulls})
Net.Reveal = remote("Reveal") -- ({kind = "message", text}) to everyone
Net.Knockback = remote("Knockback") -- (velocity: Vector3) pushes the receiving player's own character
-- client -> server
Net.ToggleFavorite = remote("ToggleFavorite")
Net.ExpansionAnswer = remote("ExpansionAnswer")
Net.PetAction = remote("PetAction") -- (action: "equip" | "unequip" | "lock", petId: string)
Net.PullStart = remote("PullStart") -- (plotId, tileIndex)
Net.PullRelease = remote("PullRelease") -- (plotId, tileIndex)
Net.TutorialAction = remote("TutorialAction") -- ("skip")
Net.SetSetting = remote("SetSetting") -- (name: "easyPull" | "lowEffects" | "seenReveal", value: boolean) or ("plantSeed", cropId)
Net.BuySeeds = remote("BuySeeds") -- (cropId: string, amount: number), only near the Seed Shop

-- kind "info" (default) shows a notification; "success" shows a short floating line, so
-- routine results (planted, harvested, sold) don't stack up as notifications.
function Net.Tell(player: Player, text: string, kind: string?)
	Net.Notice:FireClient(player, text, kind or "info")
end

-- Server-wide message (Lightpillars, Epic+ hatches): at most one every few seconds, so the
-- chat-like banner never floods. Returns whether it was sent.
local lastAnnounce = -math.huge
function Net.Announce(text: string): boolean
	local now = os.clock()
	if now - lastAnnounce < Config.Reveal.messageGapSeconds then
		return false
	end
	lastAnnounce = now
	Net.Reveal:FireAllClients({ kind = "message", text = text })
	return true
end

-- Rate limiting: returns false if this player asked for this kind of action too soon.
local last: { [Player]: { [string]: number } } = {}
function Net.Allow(player: Player, kind: string): boolean
	local interval = (Config.RateLimits :: any)[kind] or 0.25
	local now = os.clock()
	local t = last[player]
	if not t then
		t = {}
		last[player] = t
	end
	if t[kind] and now - t[kind] < interval then
		return false
	end
	t[kind] = now
	return true
end

-- State pushes are batched: modules mark a player dirty and the service sends one snapshot.
local dirty: { [Player]: boolean } = {}
function Net.MarkStateDirty(player: Player)
	dirty[player] = true
end
function Net.TakeDirty(): { Player }
	local list = {}
	for p in pairs(dirty) do
		table.insert(list, p)
	end
	table.clear(dirty)
	return list
end

-- Is the player's character close enough to a world position? (server-side check for
-- every prompt; the engine also limits prompt range on the client)
function Net.IsNear(player: Player, position: Vector3, maxDistance: number): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root ~= nil and (root.Position - position).Magnitude <= maxDistance
end

function Net.Forget(player: Player)
	last[player] = nil
	dirty[player] = nil
end

return Net
