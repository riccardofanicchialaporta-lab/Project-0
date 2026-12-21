--!strict
-- Character animations (D-098). All 22 were made with Roblox Studio's AI animation tool from
-- our own descriptions (COMBAT_DESIGN 5.5: our own, never copied). The clips themselves are
-- saved in the place: ServerStorage.NightgardenAnimations (KeyframeSequences, one per name).
--
-- An animation id plays only in a game whose OWNER also owns the animation. The first uploads
-- went to Flo's own account, so Roblox refused them ("Requester does not have permission").
-- 2026-12-21: the 16 clips below were republished from the game owner's (Riccardo's) account
-- as "Nightgarden <name>". If the game later moves to a group, republish them to the GROUP.
--
-- While an id is "": in Studio the server plays the saved clip directly (a Studio-only
-- preview); in a live server that animation keeps Roblox's default.
local Ids: { [string]: string } = {
	-- walking about (they replace the default Animate set)
	Idle = "rbxassetid://86592009947554",
	Walk = "rbxassetid://100771218230905",
	Run = "rbxassetid://76627654369102",
	Jump = "rbxassetid://72693464055104",
	Fall = "rbxassetid://507767968", -- Roblox's own: our clip fell over backwards after every jump (D-101)
	Climb = "rbxassetid://129632959998783",
	Swim = "rbxassetid://117564504278873",
	SwimIdle = "rbxassetid://135320345308267",
	-- fighting and moves (played by CharacterAnims on the player's own device)
	Punch1 = "",
	Punch2 = "",
	Punch3 = "",
	Finisher = "",
	Slam = "rbxassetid://74791291234611",
	DashStrike = "rbxassetid://137165105342940",
	Block = "rbxassetid://115363397323349",
	PerfectGuard = "rbxassetid://132220698789023",
	GetHit = "rbxassetid://92670771770977",
	KnockedDown = "rbxassetid://130203178618765",
	GetUp = "rbxassetid://127897547618391",
	Dodge = "rbxassetid://93088369789153",
	Ultimate = "rbxassetid://82325986045286",
	-- fight feel (D-100): made 2026-12-19 and published to the game owner's account, so they play
	-- in live servers too
	Uppercut = "rbxassetid://129251520016214",
	Downslam = "rbxassetid://84089532975245",
	HitLeft = "rbxassetid://85723960056688",
	HitBody = "rbxassetid://101084259358330",
	StandIdle = "rbxassetid://507766666", -- Roblox's own standing clip, for the straw dummies (D-106)
}

return Ids
