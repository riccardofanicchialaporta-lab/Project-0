-- datamodel: Client (during a playtest, one player). The hatching scene (HatchScene) without the server:
-- _G.Go(rarity, options, maxSeconds, holdSeconds) plays one and says when the card with "Keep" came.
--   options: variant, huge, charge (0..1000), luck, lucky = { punch numbers }, tier (1..6), low, calm (Fewer flashes), quick
-- Example: return _G.Go("Mythic", { charge = 1000, luck = 3.4 }, 30, 2) .. _G.HatchLeft()
-- _G.HatchLeft(): what a closed scene must not leave behind.
local player = game.Players.LocalPlayer
local module = player.PlayerScripts:FindFirstChild("HatchScene", true)
local C = require(game.ReplicatedStorage.Shared.Gameplay.Config)
local HS = require(module)
_G.Go = function(rarity, o, max, hold)
	o = o or {}
	local pet, egg
	for id, e in C.Eggs do
		for _, x in e.odds do
			local d = C.GetPet(x.pet)
			if d and d.rarity == rarity and not pet and (not o.egg or o.egg == id) then pet, egg = d, id end
		end
	end
	local closed, t, shown = 0, os.clock(), nil
	local s = HS.Play({
		egg = egg, species = pet.id, name = pet.name, title = (o.huge and "Huge " or "") .. (o.variant and o.variant .. " " or "") .. pet.name, rarity = rarity,
		variant = o.variant or "Normal", huge = o.huge, charge = o.charge or 0, luck = o.luck or 1, baseLuck = (o.luck or 1) - 0.5 * #(o.lucky or {}), lucky = o.lucky or {}, tier = o.tier or 1, isNew = true,
	}, {
		low = o.low, reduceFlashing = o.calm, shake = true, skip = true, quick = o.quick,
		rarityColor = function(r) for _, x in C.PetRarities do if x.id == r then return x.color end end end,
		coins = function() return 1e9 end, again = function() end, closed = function() closed += 1 end,
	})
	repeat
		task.wait(0.05)
		local g = player.PlayerGui:FindFirstChild("HatchGui")
		if g and not shown then
			for _, b in g:GetDescendants() do if b:IsA("TextLabel") and string.upper(b.Text) == "KEEP" then shown = os.clock() - t end end
		end
	until (shown and os.clock() - t > shown + (hold or 1.5)) or os.clock() - t > (max or 30) or closed > 0
	s.Close() s.Close()
	task.wait(0.2)
	return string.format("%s %s: card after %.1f s (planned %.1f), closed %d time(s)\n", rarity, pet.id, shown or -1, s.Seconds, closed)
end
_G.HatchLeft = function()
	local L = game.Lighting
	return string.format("left: world %s, gui %s, colour %s, attribute %s, camera %s, fov %d", tostring(workspace:FindFirstChild("NG_HatchScene")), tostring(player.PlayerGui:FindFirstChild("HatchGui")), tostring(L:FindFirstChild("NG_HatchColor")), tostring(player:GetAttribute("HatchScene")), workspace.CurrentCamera.CameraType.Name, workspace.CurrentCamera.FieldOfView)
end
return "ready"
