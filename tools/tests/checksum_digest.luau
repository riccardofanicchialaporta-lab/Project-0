-- datamodel: Edit. One line for every Gameplay script together: "<file count> <hash>".
-- It must equal `python3 tools/sync_gameplay_to_studio.py --digest`. If it differs, run
-- tools/tests/checksums.luau and `--checksums` to see which file.
local function h(src) local x = 0 for i = 1, #src do x = (x * 31 + string.byte(src, i)) % 2147483647 end return x end
local out = {}
for _, r in ipairs({ { "shared", game:GetService("ReplicatedStorage").Shared.Gameplay }, { "server", game:GetService("ServerScriptService").Gameplay }, { "client", game:GetService("StarterPlayer").StarterPlayerScripts.Gameplay } }) do
	for _, d in ipairs(r[2]:GetDescendants()) do
		if d:IsA("LuaSourceContainer") then
			local path, p = {}, d.Parent
			while p ~= r[2] do table.insert(path, 1, p.Name) p = p.Parent end
			table.insert(path, d.Name)
			table.insert(out, r[1] .. "/" .. table.concat(path, "/") .. " " .. #d.Source .. " " .. h(d.Source))
		end
	end
end
table.sort(out)
return #out .. " " .. h(table.concat(out, "\n"))
