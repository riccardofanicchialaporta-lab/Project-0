--!strict
-- Instant hits (D-100): what your own punch will most likely do, worked out on this device with
-- the same reach and cone as the server, so the impact shows on the frame the fist lands.
-- It only decides which LOOK to show early. The server alone decides the hit, the damage, the
-- launch and the K.O.; when its answer comes, FxPredict.Claim tells whether that look was
-- already shown. A wrong guess simply gets no number and fades.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = require(script.Parent:WaitForChild("FxWorld")) :: any
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gameplay"):WaitForChild("Config")) :: any

local FxPredict = {}

export type Target = { who: Instance, model: Model, root: BasePart } -- who: the Player, or the model
export type Guess = { target: Target, look: string } -- look: "hit" | "block"
type Shown = { model: Model, move: string, look: string, at: number }

local KEEP_SECONDS = 0.5 -- the server's answer must come within this time after the impact
local FALLBACK_HIT = { coneDegrees = 60, closeRange = 3.5, lagSeconds = 0.2, lagStudsMax = 4, verticalReach = 7, slamVerticalReach = 16 }

local player = Players.LocalPlayer
local C: any = Config.Combat or {}
local shown: { Shown } = {} -- at most a handful: old ones are dropped on every use

local function number(v: any, fallback: number): number
	return if type(v) == "number" and v == v then v else fallback
end

local function rule(name: string): number
	local hit: any = C.hit or {}
	return number(hit[name], (FALLBACK_HIT :: any)[name])
end

local function reachOf(class: string): number
	local def = C.classes and C.classes[class]
	return number(def and def.reach, 8)
end

-- The same test as the server's findTarget: nearest body in reach and in the cone.
-- targets: who could be hit at all right now (CombatClient knows the zones).
function FxPredict.Find(targets: { Target }, aim: Vector3, class: string, move: string): Guess?
	local character = player.Character
	local root = World.RootOf(character)
	if not root or player:GetAttribute("Downed") == true or player:GetAttribute("Stunned") == true then
		return nil -- the server has cancelled this punch
	end
	local reach = reachOf(class)
	local cone = math.cos(math.rad(rule("coneDegrees")))
	local airborne = move == "slam" or move == "downslam" or move == "meteor"
	local vertical = rule(if airborne then "slamVerticalReach" else "verticalReach")
	local mySpeed = World.Flat(root.AssemblyLinearVelocity).Magnitude
	local best: Target? = nil
	local bestDistance = math.huge
	for _, target in ipairs(targets) do
		local who, tRoot = target.who, target.root
		local pose = target.model:GetAttribute("Pose")
		local lying = who:GetAttribute("Downed") == true or pose == "down"
		-- somebody who is down can be hit by one move only: the Meteor, while they are in the air
		local open = if move == "meteor" then lying and tRoot.Position.Y - root.Position.Y > -6 else not lying
		if open and tRoot.Parent then
			local delta = tRoot.Position - root.Position
			local across = World.Flat(delta)
			local distance = across.Magnitude
			local speed = math.max(mySpeed, World.Flat(tRoot.AssemblyLinearVelocity).Magnitude)
			local stretch = math.min(rule("lagStudsMax"), speed * rule("lagSeconds"))
			if distance <= reach + stretch and distance < bestDistance and math.abs(delta.Y) <= vertical then
				if distance <= rule("closeRange") or across.Unit:Dot(aim) >= cone then
					best, bestDistance = target, distance
				end
			end
		end
	end
	if not best then
		return nil
	end
	local who = best.who
	local safeUntil = who:GetAttribute("InvulnerableUntil")
	if type(safeUntil) == "number" and safeUntil > workspace:GetServerTimeNow() then
		return nil -- in the middle of a dodge
	end
	-- A Slam, a spike and a Meteor go through a block; everything else meets it from the front.
	if who:GetAttribute("Blocking") == true and not airborne then
		local toMe = World.Flat(root.Position - best.root.Position)
		local look = World.Flat(best.root.CFrame.LookVector)
		local front = math.cos(math.rad(number(C.block and C.block.frontDegrees, 75)))
		if toMe.Magnitude < 0.5 or look.Magnitude < 0.05 or look.Unit:Dot(toMe.Unit) >= front then
			return { target = best, look = "block" }
		end
	end
	return { target = best, look = "hit" }
end

local function dropOld(now: number)
	for i = #shown, 1, -1 do
		if now - shown[i].at > KEEP_SECONDS then
			table.remove(shown, i)
		end
	end
end

-- An impact was just shown before the server answered.
function FxPredict.Shown(model: Model, move: string, look: string)
	local now = os.clock()
	dropOld(now)
	table.insert(shown, { model = model, move = move, look = look, at = now })
end

-- The server answered about `model`: which look was already shown for it, if any. Each early look
-- answers once. Answers come in order, so an older look that got none is dropped too.
function FxPredict.Claim(model: Model?, move: string): string?
	dropOld(os.clock())
	if not model then
		return nil
	end
	for i, s in ipairs(shown) do
		if s.model == model and s.move == move then
			local look = s.look
			for _ = 1, i do
				table.remove(shown, 1)
			end
			return look
		end
	end
	return nil
end

-- The server said that punch hit nothing, or we were hit ourselves.
function FxPredict.Clear()
	table.clear(shown)
end

return FxPredict
