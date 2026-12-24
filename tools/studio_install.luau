-- Edit datamodel, after tools/ng_code.rbxmx was inserted (folder NG_Code). See tools/studio_load.py.
local roots = { shared = game:GetService("ReplicatedStorage").Shared.Gameplay, server = game:GetService("ServerScriptService").Gameplay, client = game:GetService("StarterPlayer").StarterPlayerScripts.Gameplay }
local box = nil
for _, place in ipairs({ game:GetService("ServerStorage"), workspace, game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("StarterPlayer"), game:GetService("StarterGui"), game:GetService("Lighting") }) do box = box or place:FindFirstChild("NG_Code", true) end
if not box then return "NO NG_Code FOLDER" end
local bad, list = {}, box:GetChildren()
for _, m in ipairs(list) do local ok, e = loadstring(m.Source) if not ok then table.insert(bad, m.Name .. ": " .. tostring(e)) end end
if #bad > 0 then box:Destroy() return "SYNTAX, nothing installed: " .. table.concat(bad, " | ") end
local n, tests = 0, nil
for _, m in ipairs(list) do
	local path, kind = string.match(m.Name, "^(.-)|(.*)$")
	if kind == "test" then
		if not tests then local o = game.ServerStorage:FindFirstChild("NG_Tests") if o then o:Destroy() end tests = Instance.new("Folder") tests.Name = "NG_Tests" tests.Parent = game.ServerStorage end
		m.Name = path m.Parent = tests
	else
		local parts = string.split(path, "/") local p = roots[parts[1]]
		for k = 2, #parts - 1 do local f = p:FindFirstChild(parts[k]) if not f then f = Instance.new("Folder") f.Name = parts[k] f.Parent = p end p = f end
		local s = p:FindFirstChild(parts[#parts])
		if kind == "gone" then if s then s:Destroy() end
		else if s and s.ClassName ~= kind then s:Destroy() s = nil end if not s then s = Instance.new(kind) s.Name = parts[#parts] s.Parent = p end s.Source = m.Source end
		n += 1
	end
end
box:Destroy()
local function h(src) local x = 0 for i = 1, #src do x = (x * 31 + string.byte(src, i)) % 2147483647 end return x end local out = {}
for side, r in pairs(roots) do for _, d in ipairs(r:GetDescendants()) do if d:IsA("LuaSourceContainer") then local path, p = {}, d.Parent while p ~= r do table.insert(path, 1, p.Name) p = p.Parent end table.insert(path, d.Name) table.insert(out, side .. "/" .. table.concat(path, "/") .. " " .. #d.Source .. " " .. h(d.Source)) end end end table.sort(out)
return n .. " installed, tests " .. (tests and #tests:GetChildren() or 0) .. "\n" .. #out .. " " .. h(table.concat(out, "\n"))
