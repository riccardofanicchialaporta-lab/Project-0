-- User, 2026-12-24 (FIX_PLAN 11): walking over the paving must be smooth. Two parts, one player, tutorial skipped:
--   1. SERVER, once: the block between the marks SERVER and /SERVER (a test-only door: it puts the player at the start of a leg).
--   2. CLIENT: the rest. Starts in the background; read _G.smooth after about 230 seconds ("running" until then).
-- It walks (14) and runs (the usual speed) over every area with stones and measures, for each frame, how far the body
-- is from its own smoothed path (0.3 s): "bump". A slope moves the smooth path too, so only jolts count.
-- LIMIT 0.06 studs: the old stones gave 0.06 to 0.46, a flat road 0.00. Running (32) down a perfect wedge of 0.04 already
-- measures 0.05, because the smoothed path cuts the corner; less than that is not a jolt. "stop" = frames slower than half of the wanted speed: something blocks.
--[[SERVER
local f = Instance.new("RemoteFunction") f.Name = "SmoothFloorGo" f.Parent = game.ReplicatedStorage
f.OnServerInvoke = function(p, cf) p.Character:PivotTo(cf) return true end
/SERVER]]
local LIMIT, WALK = 0.06, 14
local RS = game:GetService("RunService")
local player = game.Players.LocalPlayer
local V = Vector3.new
local r = math.sqrt(0.5)
local function AF(d, u) return V((d + u) * r, 0, (u - d) * r) end -- the way to the Arena: d studs from the middle, u to the right
local lot = workspace.NightgardenMap.CropFarmDistrict
local function farm(id, x, z) return (lot[string.format("CropPlot_%02d", id)].WorldPivot * CFrame.new(x, 0, z)).Position end
local LEGS = {
	{ "plaza rings, across", V(-70, 0, 45), V(70, 0, 45) },
	{ "plaza rings, slanted", V(40, 0, -72), V(52, 0, 62) },
	{ "plaza edge to grass", V(-60, 0, 17), V(-135, 0, 17) },
	{ "way south", V(0, 0, 70), V(0, 0, 236) },
	{ "way south, back", V(6, 0, 236), V(6, 0, 70) },
	{ "way south, across", V(-30, 0, 160), V(30, 0, 160) },
	{ "way south, slanted", V(-24, 0, 148), V(24, 0, 202) },
	{ "way west", V(-70, 0, 4), V(-236, 0, 4) },
	{ "way north", V(-4, 0, -70), V(-4, 0, -236) },
	{ "way east", V(70, 0, 0), V(236, 0, 0) },
	{ "way to the Arena", AF(70, 4), AF(206, 4) },
	{ "Arena front, in", AF(200, 12), AF(290, 12) },
	{ "Arena front, along", AF(222, -92), AF(222, 92) },
	{ "Arena court 1, long", V(190, 0, -240), V(190, 0, -334) },
	{ "Arena court 1, across", V(156, 0, -290), V(228, 0, -290) },
	{ "Arena court 3, slanted", V(236, 0, -244), V(330, 0, -326) },
	{ "farm path 1", farm(1, 0, -52), farm(1, 0, 120) },
	{ "farm path 7, back", farm(7, 3, 120), farm(7, 3, -52) },
	{ "farm path 10, across", farm(10, -30, -31), farm(10, 30, -31) },
	{ "road edge, slanted", V(-8, 0, 226), V(16, 0, 262) },
	{ "between farms", V(180, 0, 350), V(180, 0, 425) },
	{ "roads, crossing", V(0, 0, 205), V(0, 0, 372) },
	{ "roads, ring", V(-150, 0, 232), V(150, 0, 232) },
}
_G.smooth = "running"
task.spawn(function()
	local go = game.ReplicatedStorage:WaitForChild("SmoothFloorGo", 10)
	local want, slowly = nil, false
	RS:BindToRenderStep("SmoothFloor", Enum.RenderPriority.Character.Value + 5, function()
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if want and h then
			if slowly then h.WalkSpeed = WALK end
			h:MoveTo(h.RootPart.Position + want * 20)
		end
	end)
	local out, bad = {}, 0
	local ok, err = pcall(function()
		for _, leg in _G.smoothLegs or LEGS do
			local a, b = leg[2], leg[3]
			local way = ((b - a) * V(1, 0, 1)).Unit
			for pace = 1, 2 do -- walk, run
				local char = player.Character
				local root, hum = char.HumanoidRootPart, char.Humanoid
				want, slowly = nil, pace == 1
				local usual = hum.WalkSpeed
				go:InvokeServer(CFrame.lookAt(V(a.X, 4.4, a.Z), V(a.X, 4.4, a.Z) + way))
				task.wait(0.9)
				local long = ((b - a) * V(1, 0, 1)).Magnitude
				if slowly then long = math.min(long, 45) end -- (walking: a piece is enough, the stones repeat)
				want = way
				local ys, ts, slow, t0 = {}, {}, 0, os.clock()
				while true do
					RS.PostSimulation:Wait()
					local now = os.clock() - t0
					local done = ((root.Position - a) * V(1, 0, 1)):Dot(way)
					if done >= long or now > long / hum.WalkSpeed + 2 then break end
					if now > 0.35 then
						table.insert(ys, root.Position.Y) table.insert(ts, now)
						if (root.AssemblyLinearVelocity * V(1, 0, 1)).Magnitude < hum.WalkSpeed * 0.5 then slow += 1 end
					end
				end
				want = nil
				if slowly then hum.WalkSpeed = usual end
				hum:MoveTo(root.Position)
				local bump, step, low, high = 0, 0, math.huge, -math.huge
				local first, last = 1, 1
				for i = 1, #ys do
					low, high = math.min(low, ys[i]), math.max(high, ys[i])
					if i > 1 then step = math.max(step, math.abs(ys[i] - ys[i - 1]) / math.max(1, (ts[i] - ts[i - 1]) * 60)) end
					while ts[i] - ts[first] > 0.15 do first += 1 end
					while last < #ys and ts[last + 1] - ts[i] <= 0.15 do last += 1 end
					if ts[i] - ts[1] > 0.15 and ts[#ts] - ts[i] > 0.15 then
						local sum = 0
						for k = first, last do sum += ys[k] end
						bump = math.max(bump, math.abs(ys[i] - sum / (last - first + 1)))
					end
				end
				local reached = ((root.Position - a) * V(1, 0, 1)):Dot(way) >= long - 1
				local good = bump <= LIMIT and slow <= 2 and reached
				if not good then bad += 1 end
				table.insert(out, string.format("%s %s, %s: bump %.3f, step %.3f, height %.2f to %.2f, stop %d%s", if good then "PASS" else "FAIL", leg[1], if pace == 2 then "run" else "walk", bump, step, low, high, slow, if reached then "" else ", NOT REACHED"))
			end
		end
	end)
	RS:UnbindFromRenderStep("SmoothFloor")
	if not ok then bad += 1 table.insert(out, "ERROR " .. tostring(err)) end
	_G.smooth = string.format("%d legs, %d failed\n%s", #out, bad, table.concat(out, "\n"))
end)
return "started"
