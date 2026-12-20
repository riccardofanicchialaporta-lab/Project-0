--!strict
-- Character animations (D-098). All 22 were made with Roblox Studio's AI animation tool from
-- our own descriptions (COMBAT_DESIGN 5.5: our own, never copied). The clips themselves are
-- saved in the place: ServerStorage.NightgardenAnimations (KeyframeSequences, one per name).
--
-- An animation id plays only in a game whose OWNER also owns the animation. The first uploads
-- went to Flo's own account while the game belongs to Riccardo, so Roblox refuses them
-- ("Requester does not have permission"). Once the game is in the group, publish each clip to
-- the GROUP (Animation Editor > Publish to Roblox > creator: the group) and paste the ids here.
--
-- While an id is "": in Studio the server plays the saved clip directly (a Studio-only
-- preview); in a live server that animation keeps Roblox's default.
local Ids: { [string]: string } = {
	-- walking about (they replace the default Animate set)
	Idle = "",
	Walk = "",
	Run = "",
	Jump = "",
	Fall = "rbxassetid://507767968", -- Roblox's own: our clip fell over backwards after every jump (D-101)
	Climb = "",
	Swim = "",
	SwimIdle = "",
	-- fighting and moves (played by CharacterAnims on the player's own device)
	Punch1 = "",
	Punch2 = "",
	Punch3 = "",
	Finisher = "",
	Slam = "",
	DashStrike = "",
	Block = "",
	PerfectGuard = "",
	GetHit = "",
	KnockedDown = "",
	GetUp = "",
	Dodge = "",
	Ultimate = "",
	-- fight feel (D-100): made 2026-12-19 and published to the game owner's account, so they play
	-- in live servers too
	Uppercut = "rbxassetid://129251520016214",
	Downslam = "rbxassetid://84089532975245",
	HitLeft = "rbxassetid://85723960056688",
	HitBody = "rbxassetid://101084259358330",
	StandIdle = "rbxassetid://507766666", -- Roblox's own standing clip, for the straw dummies (D-106)
}

return Ids
