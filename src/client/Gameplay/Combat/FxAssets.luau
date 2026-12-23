--!strict
-- Textures and sounds of the fight (D-100). Looks and sounds only.
-- The list is shared/Gameplay/CombatAssets. A name that is missing or "" there falls back to a
-- file that ships with Roblox, so nothing errors and no hit is silent. (The real sounds come
-- later: until then every name below plays a built-in sound.)
-- Every sound name has its own small fixed pool: variants are picked at random, never the same
-- one twice in a row, with a slightly different pitch each time.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local FxAssets = {}

export type SoundDef = { ids: { string }, volume: number, speed: number, pitchJump: number? }
type SoundSlot = { att: Attachment, sound: Sound }
type SoundPool = { slots: { SoundSlot }, last: number, def: SoundDef }

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
-- Soft dots only. Sharp shapes (star, ring, crack, petal, moon, slash) are not here: FxShapes
-- draws those itself from parts, beams and UI, unless CombatAssets has a picture for them.
local TEXTURES: { [string]: string } = {
	glow = SPARKLE,
	streak = SPARKLE,
	shard = SPARKLE,
	smoke = SMOKE,
}

local JUMP = "rbxasset://sounds/action_jump.mp3"
local LAND = "rbxasset://sounds/action_jump_land.mp3"
local BOOM = "rbxasset://sounds/impact_explosion_03.mp3"
local TICK = "rbxasset://sounds/volume_slider.ogg"
local SPLASH = "rbxasset://sounds/impact_water.mp3"
local SOUNDS: { [string]: SoundDef } = {
	swing = { ids = { JUMP }, speed = 1.7, volume = 0.35 },
	swingHeavy = { ids = { JUMP }, speed = 0.8, volume = 0.5 },
	hit1 = { ids = { LAND }, speed = 1.35, volume = 0.7 },
	hit2 = { ids = { LAND }, speed = 1.35, volume = 0.7 },
	hit3 = { ids = { LAND }, speed = 1.35, volume = 0.8 },
	finisher = { ids = { BOOM }, speed = 1.5, volume = 0.55 },
	uppercut = { ids = { BOOM }, speed = 1.8, volume = 0.5 },
	downslam = { ids = { BOOM }, speed = 1.1, volume = 0.6 },
	bloom = { ids = { BOOM }, speed = 0.9, volume = 0.7 },
	bloomReady = { ids = { TICK }, speed = 2.2, volume = 0.7 },
	block = { ids = { TICK }, speed = 0.7, volume = 0.9 },
	perfect = { ids = { TICK }, speed = 1.8, volume = 1 },
	guardBreak = { ids = { BOOM }, speed = 2.2, volume = 0.5 },
	wall = { ids = { BOOM }, speed = 1.7, volume = 0.6 },
	land = { ids = { LAND }, speed = 0.7, volume = 0.8 },
	skid = { ids = { LAND }, speed = 0.5, volume = 0.35 },
	ko = { ids = { BOOM }, speed = 0.6, volume = 0.8 },
	getup = { ids = { "rbxasset://sounds/action_get_up.mp3" }, speed = 1, volume = 0.5 },
	petMove = { ids = { SPLASH }, speed = 1.6, volume = 0.5 },
	moonbond = { ids = { SPLASH }, speed = 0.6, volume = 0.7 },
	ultCharge = { ids = { JUMP }, speed = 0.55, volume = 0.6 },
	ultimate = { ids = { BOOM }, speed = 0.7, volume = 0.8 },
	warn = { ids = { TICK }, speed = 1.2, volume = 0.7 },
}
local MIN_SLOTS = 3 -- so fighters can make the same sound at the same time
local PITCH_STEP = 0.07 -- each hit of a combo sounds this much higher, unless pitchJump says otherwise

local given: any = nil -- the CombatAssets module, or false when it is not there
local pools: { [string]: SoundPool } = {}
local holder: BasePart? = nil

local function assets(): any
	if given == nil then
		local shared = ReplicatedStorage:FindFirstChild("Shared")
		local gameplay = shared and shared:FindFirstChild("Gameplay")
		local module = gameplay and gameplay:FindFirstChild("CombatAssets")
		local ok, loaded = pcall(function()
			return if module then (require :: any)(module) else nil
		end)
		given = if ok and type(loaded) == "table" then loaded else false
	end
	return given
end

-- Our own picture from CombatAssets, or nil ("" counts as missing).
function FxAssets.Own(name: string): string?
	local a = assets()
	local list = a and a.Textures
	local id = if type(list) == "table" then list[name] else nil
	return if type(id) == "string" and id ~= "" then id else nil
end

-- A picture for particles: our own, or the built-in soft dot or smoke.
function FxAssets.Texture(name: string): string
	return FxAssets.Own(name) or TEXTURES[name] or SPARKLE
end

local function soundDef(name: string): SoundDef?
	local fallback = SOUNDS[name]
	local a = assets()
	local list = a and a.Sounds
	local def = if type(list) == "table" then list[name] else nil
	if type(def) ~= "table" or type(def.ids) ~= "table" then
		return fallback
	end
	local ids: { string } = {}
	for _, id in ipairs(def.ids) do
		if type(id) == "string" and id ~= "" then
			table.insert(ids, id)
		end
	end
	if #ids == 0 then
		return fallback -- speed and volume belong to the file, so they fall back with it
	end
	return {
		ids = ids,
		volume = if type(def.volume) == "number" then def.volume else 0.6,
		speed = if type(def.speed) == "number" then def.speed else 1,
		pitchJump = if type(def.pitchJump) == "number" then def.pitchJump else nil,
		from = if type(def.from) == "number" then def.from else nil,
	} :: any
end

local function poolFor(name: string, parent: BasePart): SoundPool?
	local pool = pools[name]
	if pool then
		return pool
	end
	local def: any = soundDef(name) or {}
	-- our own file, when it is uploaded: each slot plays a piece of it
	local sheet = (require :: any)(ReplicatedStorage.Shared.Gameplay.SoundSheet)
	local list = assets() and assets().Sounds and assets().Sounds[name]
	local own = sheet.id > 0 and list and list.own
	if own then
		def = { ids = table.create(#own, "rbxassetid://" .. sheet.id), volume = list.ownVolume or 0.6, speed = 1, pitchJump = def.pitchJump }
	elseif not def.ids then
		return nil
	end
	local slots: { SoundSlot } = {}
	for i = 1, math.max(MIN_SLOTS, #def.ids) do
		local att = Instance.new("Attachment")
		att.Name = "Sound_" .. name .. i
		att.Parent = parent
		local s = Instance.new("Sound")
		s.Name = name
		s.SoundId = def.ids[(i - 1) % #def.ids + 1]
		s.Volume = def.volume
		if own then
			local piece = sheet.regions[own[(i - 1) % #own + 1]]
			s.PlaybackRegionsEnabled = true
			s.PlaybackRegion = NumberRange.new(piece[1], piece[2])
		end
		s.TimePosition = (def :: any).from or 0 -- every Play starts here: silence at the start is skipped
		s.SoundGroup = game:GetService("SoundService"):FindFirstChild("NG_Effects") :: SoundGroup? -- Settings volume (Stage 24A)
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 12
		s.RollOffMaxDistance = 110
		s.Parent = att
		table.insert(slots, { att = att, sound = s })
	end
	local made: SoundPool = { slots = slots, last = 0, def = def }
	pools[name] = made
	return made
end

-- The part that carries the sounds. Called again when that part had to be made again.
function FxAssets.SetHolder(part: BasePart)
	if holder ~= part then
		holder = part
		table.clear(pools)
	end
end

-- position = nil: heard at the camera. `pitch` multiplies the speed; `step` (0, 1, 2 ...) raises
-- it along a combo; `volume` multiplies the loudness.
function FxAssets.Sound(name: string, position: Vector3?, pitch: number?, step: number?, volume: number?)
	local parent = holder
	local pool = parent and poolFor(name, parent)
	if not pool then
		return
	end
	local count = #pool.slots
	local index = math.random(1, count)
	for _ = 1, count do
		if index ~= pool.last and not pool.slots[index].sound.IsPlaying then
			break
		end
		index = index % count + 1
	end
	pool.last = index
	local slot = pool.slots[index]
	local camera = workspace.CurrentCamera
	local at = position or (camera and camera.CFrame.Position)
	if at then
		slot.att.WorldPosition = at
	end
	local rise = 1 + (pool.def.pitchJump or PITCH_STEP) * (step or 0)
	slot.sound.PlaybackSpeed = pool.def.speed * (pitch or 1) * rise * (0.96 + math.random() * 0.08)
	slot.sound.Volume = pool.def.volume * (volume or 1)
	slot.sound:Play()
end

-- Phones get half the particles.
function FxAssets.Count(n: number): number
	local touch = (UserInputService :: any).PreferredInput == (Enum :: any).PreferredInput.Touch
	return math.max(1, math.floor(if touch then n / 2 else n))
end

-- Loads everything early, so the very first punch already has its sound and its picture.
function FxAssets.Preload()
	local parent = holder
	if not parent then
		return
	end
	for name in pairs(SOUNDS) do
		poolFor(name, parent)
	end
	task.spawn(function()
		local list: { any } = { parent }
		local a = assets()
		local textures = a and a.Textures
		if type(textures) == "table" then
			for _, id in pairs(textures) do
				if type(id) == "string" and id ~= "" then
					local picture = Instance.new("Decal") -- only carries the id to the loader
					picture.Texture = id
					table.insert(list, picture)
				end
			end
		end
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
	end)
end

return FxAssets
