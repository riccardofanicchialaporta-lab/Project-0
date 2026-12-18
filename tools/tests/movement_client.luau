-- datamodel: Client (during a playtest). Records real movement while keys are pressed.
-- 1. Run this file: it samples the character every frame until the attribute NG_MoveStop is set.
-- 2. Send real keys (W, Space) with user_keyboard_input.
-- 3. Set workspace attribute NG_MoveStop = true, then read NG_MoveResult on the Client.
-- Expected (2026-12-18): 50 -> 50, 30 -> 30, Shift and Ctrl change nothing, jump about 7.
-- Same script before and after a movement change, so the numbers can be compared.
local Run = game:GetService("RunService")
local c = game:GetService("Players").LocalPlayer.Character
local root = c and c:FindFirstChild("HumanoidRootPart")
local hum = c and c:FindFirstChildOfClass("Humanoid")
if not root or not hum then
	return "no character"
end
workspace:SetAttribute("NG_MoveStop", nil)
workspace:SetAttribute("NG_MoveResult", nil)
local y0, start = root.Position.Y, root.Position
local UIS = game:GetService("UserInputService")
local top, frames, t0 = 0, 0, os.clock()
local states, peaks = {}, {} -- peak speed for each WalkSpeed, with and without Shift / Ctrl
task.spawn(function()
	while not workspace:GetAttribute("NG_MoveStop") and os.clock() - t0 < 30 do
		Run.PostSimulation:Wait()
		frames += 1
		local v = root.AssemblyLinearVelocity
		local k = math.round(hum.WalkSpeed) .. (UIS:IsKeyDown(Enum.KeyCode.LeftShift) and "+Shift" or "") .. (UIS:IsKeyDown(Enum.KeyCode.LeftControl) and "+Ctrl" or "")
		peaks[k] = math.max(peaks[k] or 0, Vector3.new(v.X, 0, v.Z).Magnitude)
		top = math.max(top, root.Position.Y - y0)
		states[hum:GetState().Name] = true
	end
	local list = {}
	for s in pairs(states) do
		table.insert(list, s)
	end
	table.sort(list)
	local speeds = {}
	for k, v in pairs(peaks) do
		table.insert(speeds, string.format("%s: %.1f", k, v))
	end
	table.sort(speeds)
	local cm = c:FindFirstChildWhichIsA("ControllerManager", true)
	workspace:SetAttribute("NG_MoveResult", string.format(
		"peak speed by WalkSpeed {%s} | jump height %.1f | moved %.0f | frames %d | WalkSpeed %.0f | ControllerManager %s | EvaluateStateMachine %s | states %s",
		table.concat(speeds, ", "), top, (root.Position - start).Magnitude, frames, hum.WalkSpeed, tostring(cm ~= nil), tostring(hum.EvaluateStateMachine), table.concat(list, ",")))
end)
return "recording"
