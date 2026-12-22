-- datamodel: Client (before ult_looks_server.luau). Notes per ultimate: how many "look" messages came, the most
-- blocks in use, and how far the first hit was from the time the drawing said (seconds). Read _G.UltReport().
local remote = game:GetService("ReplicatedStorage").Shared.Gameplay.Remotes.CombatFx
local log, order, worst = {}, {}, 0
local run = game:GetService("RunService").RenderStepped:Connect(function(dt) worst = math.max(worst, dt) end)
remote.OnClientEvent:Connect(function(fx)
	local id = workspace:GetAttribute("UltTest") or "?"
	local e = log[id]
	if not e then e = { looks = 0, hits = 0, at = {}, worst = 0 } log[id] = e table.insert(order, id) end
	if fx.kind == "look" then
		e.looks += 1
		table.insert(e.at, os.clock() + (fx.duration or 0))
	elseif fx.kind == "hit" or fx.kind == "miss" then
		e.hits += 1
		if not e.first and #e.at > 0 then
			for _, a in e.at do local d = os.clock() - a if not e.first or math.abs(d) < math.abs(e.first) then e.first = d end end
		end
	elseif fx.kind == "surprise" then e.surprise = true end
	if fx.kind ~= "hit" then e.worst = math.max(e.worst, worst) worst = 0 end
end)
_G.UltReport = function()
	local out = {}
	for _, id in order do local e = log[id] table.insert(out, string.format("%s looks=%d hits=%d first=%s frame=%.0fms%s", id, e.looks, e.hits, e.first and string.format("%.2f", e.first) or "-", e.worst * 1000, e.surprise and " surprise" or "")) end
	local f = workspace:FindFirstChild("CombatFxLocal")
	local shown = 0
	if f then for _, d in f:GetChildren() do if d:IsA("BasePart") and string.sub(d.Name, 1, 5) == "Stage" and d.Transparency < 1 then shown += 1 end end end
	return table.concat(out, "\n") .. "\nblocks still visible: " .. shown
end
return "listening"
