return function()
_G.NG=function(ops)
	local roots={shared=game:GetService("ReplicatedStorage").Shared.Gameplay,server=game:GetService("ServerScriptService").Gameplay,client=game:GetService("StarterPlayer").StarterPlayerScripts.Gameplay}
	local pending={}
	for i,o in ops do
		local parts=string.split(o[2],"/") local p:any=roots[o[1]]
		for k=1,#parts-1 do local f=p:FindFirstChild(parts[k]) if not f then f=Instance.new("Folder") f.Name=parts[k] f.Parent=p end p=f end
		local s=p:FindFirstChild(parts[#parts])
		if o[3]=="new" then if not s then s=Instance.new("ModuleScript") s.Name=parts[#parts] s.Parent=p end pending[s]=o[4]
		else
			if not s then return "NG FAIL no script "..o[2] end
			local src=pending[s] or s.Source local a,b=string.find(src,o[4],1,true)
			if not a then return "NG FAIL not found in "..o[2].." op "..i..": "..string.sub(o[4],1,80) end
			if string.find(src,o[4],a+1,true) then return "NG FAIL twice in "..o[2].." op "..i end
			if o[3]=="cut" then local c=string.find(src,o[5],b+1,true) if not c then return "NG FAIL no end in "..o[2].." op "..i end pending[s]=string.sub(src,1,a-1)..o[6]..string.sub(src,c)
			else pending[s]=string.sub(src,1,a-1)..o[5]..string.sub(src,b+1) end
		end
	end
	local bad={}
	for s,src in pending do local ok,e=loadstring(src) if not ok then table.insert(bad,s.Name..": "..tostring(e)) end end
	if #bad>0 then return "NG FAIL SYNTAX "..table.concat(bad," | ") end
	for s,src in pending do s.Source=src end
	return "NG ok "..#ops
end
_G.DIG=function() local function h(src) local x = 0 for i = 1, #src do x = (x * 31 + string.byte(src, i)) % 2147483647 end return x end local out = {}
for _, r in ipairs({ { "shared", game:GetService("ReplicatedStorage").Shared.Gameplay }, { "server", game:GetService("ServerScriptService").Gameplay }, { "client", game:GetService("StarterPlayer").StarterPlayerScripts.Gameplay } }) do for _, d in ipairs(r[2]:GetDescendants()) do if d:IsA("LuaSourceContainer") then local path, p = {}, d.Parent while p ~= r[2] do table.insert(path, 1, p.Name) p = p.Parent end table.insert(path, d.Name) table.insert(out, r[1] .. "/" .. table.concat(path, "/") .. " " .. #d.Source .. " " .. h(d.Source)) end end end table.sort(out) return #out .. " " .. h(table.concat(out, "\n")) end
return _G.DIG()
end
