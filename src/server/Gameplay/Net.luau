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
-- Reveal also: { kind = "mythic", userId, name, pet, species, variant } a Mythic hatch, shown in the sky
Net.WorkerPower = remote("WorkerPower") -- (pet species, place: Vector3) a special Worker power happened there
Net.Knockback = remote("Knockback") -- (velocity: Vector3) pushes the receiving player's own character
Net.RoleInvite = remote("RoleInvite") -- ({ id: string, from: string, by: string?, role: string, seconds: number } or { id, gone = true }) to the invited player (Stages 11, 23)
Net.Comeback = remote("Comeback") -- (card) the "while you were away" card, once on join (Social.ReturnCard)
Net.Leaders = remote("Leaders") -- (Social.Tops()) on join and after every leaderboard refresh
-- Stage 13 combat (server/Gameplay/Combat). Times are workspace:GetServerTimeNow() seconds.
-- CombatFx (fx) to players within Config.Combat.fxRange: { kind = "windup" | "hit" | "block" | "perfect" |
--   "guardBreak" | "knockdown" | "getup" | "petMove" | "moonbond" | "ultimate" | "miss", attacker: Instance?
--   (a Player or a dummy Model), target: Instance?, damage: number?, position: Vector3?, finisher: boolean?,
--   move: string?, direction: Vector3?, duration: number? }
-- D-100: "windup" and "hit" also carry bloom: boolean? (Full Bloom). "hit": combo (hits in this chain),
--   total (damage in this chain), health and maxHealth of the target after the hit, launch: { dir: Vector3,
--   studs (along the ground; a wall shortens it), up (upward speed; below 0: driven down), kind = "back" | "up" |
--   "down", rise (studs, "up" only), seconds (in the air), wallAt: number? (seconds until the wall) }?
--   "wall": target, attacker, position, normal: Vector3, damage (0 when already knocked out), and
--   combo, total, health, maxHealth. Moves of the endings: "finisher" | "uppercut" | "downslam" | "meteor".
Net.CombatFx = remote("CombatFx")
-- CombatState (s) to the player only, on change, at most 10 a second: { health, maxHealth, inCombat,
--   blocking, downUntil, immuneUntil, petMoveReadyAt, breakoutReadyAt, bond (0 to 1), moonbondUntil,
--   ultimateReady, class, pet, comboStep, stunUntil, lost }
Net.CombatState = remote("CombatState")
-- Stage 14, both ways. Server -> owner of a raided farm: { on, thieves (names), carrying, guardian (name),
--   status = "fighting" | "resting" | "none", health, maxHealth, restUntil, roarReadyAt, hasteReadyAt, defended }.
-- Client -> server: ("defend" | "roar" | "haste"), only a button name (Guardians.Act checks everything).
Net.Raid = remote("Raid")
-- Stage 15, both ways (Combat/Duels). Server -> client (msg), times are workspace:GetServerTimeNow() seconds:
--   { kind = "rules" }: first steal ever, show the card; it is confirmed with SetSetting("lesson", "duelRules")
--   { kind = "offer", id, thief (name), crop, untilTime, seconds, first } to the owner; { kind = "offerGone" }
--   { kind = "start", owner (bool), me, foe = { userId, name, class, pet, rarity }, crop, at (CFrame: your mark), ground, moveAt, liveAt, overtimeAt, closedAt }
--   { kind = "result", won, owner, why, crop, coins, xp, pet (a Raider that rests now), backAt }; { kind = "end" }
-- Client -> server: ("accept" | "decline", offerId). Duels.Act checks everything.
Net.Duel = remote("Duel")
-- Stage 17, both ways (Combat/Arena). The match itself is shown by Net.Duel, with arena = true:
--   "start" also has round, mine, theirs (rounds won); { kind = "round", won (nil: nobody), mine, theirs };
--   "result": won (nil: a draw), mine, theirs, coins, xp, wins, rematch (bool), backAt; { kind = "rematch", name }; { kind = "back", backAt }
-- Server -> client here: { kind = "status", queued, place, waiting, courts, free, wins, restUntil, people = { { id, name, level } } }
--   { kind = "found", id, name, pet, class, level, challenge (bool), untilTime, seconds }; { kind = "asked", id, name, untilTime, seconds } (you challenged); { kind = "foundGone" }; { kind = "accepted" }
-- Client -> server: ("open" | "close" | "join" | "leave" | "accept" | "decline" | "challenge" | "rematch" | "exit", number?).
Net.Arena = remote("Arena")
-- client -> server
Net.ToggleFavorite = remote("ToggleFavorite")
Net.ExpansionAnswer = remote("ExpansionAnswer")
-- (action: "equip" | "unequip" | "lock" | "merge", petId: string) or ("choose", petId, choice: 1-3)
-- or ("buyHarvester", species: string), only at the Pet Shop (Stage 16)
-- or, Stage 14: ("hatch", eggId: string) only at the Pet Shop, ("battle", petId: string) and
-- ("freeFighter", species: string)
Net.PetAction = remote("PetAction")
Net.PullStart = remote("PullStart") -- (plotId, tileIndex)
Net.PullRelease = remote("PullRelease") -- (plotId, tileIndex)
Net.Plant = remote("Plant") -- (plotId, x, z) D-130: a seed at this farm place (Crops.PlantAt checks everything)
Net.Land = remote("Land") -- (step) D-130: the sign at the next field (Expansion.BuyNext)
Net.TutorialAction = remote("TutorialAction") -- ("skip" | "help")
Net.SellAll = remote("SellAll") -- () the Sell button of the bag, only at a Market counter
Net.SetSetting = remote("SetSetting") -- (name: "easyPull" | "lowEffects" | "seenReveal", value: boolean), ("plantSeed", cropId) or ("lesson", lessonId)
Net.BuySeeds = remote("BuySeeds") -- (cropId: string, amount: number), only near the Seed Shop
Net.Claim = remote("Claim") -- (kind: "daily" | "task" | "guide", id: string?)
Net.RoleAction = remote("RoleAction") -- (action: "invite" | "revoke" | "kick" | "letback" | "quit", targetUserId: number, role: string?, ownerUserId: number?) Stage 23: ownerUserId = a farm the sender manages
Net.RoleAnswer = remote("RoleAnswer") -- (id: string, accept: boolean | "block")
Net.Ward = remote("Ward") -- () raise the Ward of my farm (or the farm I manage)
Net.Travel = remote("Travel") -- (where: "farm" | "spawn" | "market") the teleport buttons
Net.Strike = remote("Strike") -- () the same as Combat("strike"): kept from Stage 9D
-- (action: "strike" | "strikeUp" (Strike with Jump held) | "blockStart" | "blockEnd" | "petMove" | "moonbond" | "breakout", aim: Vector3?)
-- Only a button press and the direction the player faces. The server decides everything else.
Net.Combat = remote("Combat")
-- Stage 22: ("pick", index 1-3) a trait card from the offer the server saved, or ("reset")
Net.Trait = remote("Trait")
-- Stage 24B: ("open") the Shop panel was opened, ("buy", productKey, species?) a Robux item,
-- ("code", text) a code. The server checks everything (Economy/Shop, Social/Codes).
-- Finish plan part 7: ("usePick", productKey, id) spend a paid pick on a pet or look; ("wear", slot, lookId or "");
-- ("claim", "free" | "pass", level) and ("claimAll") the season. Server -> the player: { kind = "bought", key, looks,
-- picks, boost, season } | { kind = "earned", looks } | { kind = "season", rewards, over } | { kind = "seasonLevel", level }
Net.Store = remote("Store")

-- Argument checks for remote handlers: a client can send anything at all.
-- A whole number between lo and hi (rejects NaN, infinity, fractions and other types).
function Net.IsInt(v: any, lo: number, hi: number): boolean
	return type(v) == "number" and v == v and v >= lo and v <= hi and v == math.floor(v)
end
-- A string of at most maxLength bytes.
function Net.IsText(v: any, maxLength: number): boolean
	return type(v) == "string" and #v <= maxLength
end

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

-- A special Worker power, for every player who stands near enough to see it.
function Net.ShowPower(species: string, at: Vector3)
	for _, p in ipairs(game:GetService("Players"):GetPlayers()) do
		if Net.IsNear(p, at, 200) then
			Net.WorkerPower:FireClient(p, species, at)
		end
	end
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
