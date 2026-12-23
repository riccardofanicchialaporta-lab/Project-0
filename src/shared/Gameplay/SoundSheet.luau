--!strict
-- D-131: our own sounds, all in ONE audio file: sounds/nightgarden_sounds.flac, made by
-- tools/sounds/make_sounds.py (code, layered with ElevenLabs). Upload the file, put its number in `id`, done.
-- While id is 0 the game plays the licensed library sounds of Sounds and CombatAssets instead.
-- Regions: from and to, in seconds.
return {
	id = 0,
	regions = {
		eggLand = { 0.1, 0.417 }, wobble = { 0.52, 0.712 }, crackA = { 0.82, 0.963 }, crackB = { 1.08, 1.284 }, crackC = { 1.4, 1.661 }, punchAir = { 1.78, 2.035 },
		punchHit = { 2.14, 2.419 }, punchMega = { 2.52, 3.104 }, lucky = { 3.22, 4.065 }, tension = { 4.18, 6.2 }, burst = { 6.3, 7.149 }, flyUp = { 7.26, 7.779 },
		reveal1 = { 7.88, 8.48 }, reveal2 = { 8.6, 9.414 }, reveal3 = { 9.52, 10.717 }, reveal4 = { 10.82, 12.291 }, reveal5 = { 12.4, 14.712 }, reveal6 = { 14.82, 17.903 },
		star = { 18.02, 18.454 }, tick = { 18.56, 18.667 }, keep = { 18.78, 19.448 }, plant = { 19.56, 19.734 }, tug = { 19.84, 20.119 }, pop = { 20.22, 20.571 },
		perfect = { 20.68, 21.424 }, coin = { 21.54, 21.97 }, coins = { 22.08, 23.023 }, levelUp = { 23.14, 24.851 }, field = { 24.96, 26.405 }, ward = { 26.52, 28.002 },
		steal = { 28.12, 28.399 }, alarm = { 28.5, 29.178 }, click = { 29.28, 29.328 }, open = { 29.44, 29.696 }, close = { 29.8, 29.996 }, lesson = { 30.1, 30.669 },
		deny = { 30.78, 31.086 }, buy = { 31.2, 31.731 }, swingA = { 31.84, 32.027 }, swingB = { 32.14, 32.346 }, swingBig = { 32.46, 32.813 }, hitA = { 32.92, 33.156 },
		hitB = { 33.26, 33.497 }, hitC = { 33.6, 33.898 }, finisher = { 34, 34.539 }, block = { 34.64, 34.816 }, parry = { 34.92, 35.54 }, guardBreak = { 35.64, 36.247 },
		wall = { 36.36, 36.932 }, land = { 37.04, 37.219 }, dash = { 37.32, 37.619 }, skid = { 37.72, 38.038 }, ko = { 38.14, 39.291 }, getUp = { 39.4, 39.675 },
		petMove = { 39.78, 40.205 }, charge = { 40.32, 41.24 }, ultimate = { 41.34, 42.713 }, warn = { 42.82, 43.067 }, ready = { 43.18, 43.787 }, count = { 43.9, 44.137 },
		fight = { 44.24, 45.491 }, roundWon = { 45.6, 46.431 }, win = { 46.54, 48.589 }, lose = { 48.7, 49.831 },
		-- the element of an ultimate, under its impact
		elStone = { 49.94, 50.655 }, elWater = { 50.76, 51.789 }, elIce = { 51.9, 52.969 }, elFire = { 53.08, 54.046 }, elThunder = { 54.16, 55.75 },
		elWind = { 55.86, 56.721 }, elMoon = { 56.84, 58.205 }, elDark = { 58.32, 59.671 },
	} :: { [string]: { number } },
}
