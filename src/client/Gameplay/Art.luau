--!strict
-- D-146: the drawn pictures of the game: every pet in every look, the eggs, the crops and the icons, rendered from
-- our own models (tools/art) and uploaded as sheets. Only names and places in the sheets, nothing else.
--   Art.Put(imageLabel, Art.Pet("LanternFox", "Gold"))   Art.Make(parent, Art.Icon("paw"), { Size = ... })
local M = {}
export type Sprite = { image: string, at: Vector2, size: Vector2 }

local PETS = "DuskRabbit GravelHound AshCrow CloverHen StoneshellTurtle RootMole BrambleMouse EmberBee MoonwoolSheep LanternFox TwilightToad BurrHedgehog SootWeasel CandleCat ShadeFerret CopperGoat ThornbackBoar NightHeron EmbercrestRooster TwigSquirrel BarkBadger FernFawn BriarViper MushroomHog RootbackTortoise HollowWoodpecker NightwatchOwl WildcrownLynx DewFrog BrookOtter PearlSwan ShellguardCrab MistNewt RiptideEel HarborSeal StormtideGull LagoonKoi StaticLamb HailHound ThunderDonkey SquallJackal CloudYak RainCrane VoltclawBear StormhornRam PhantomFox SnowdriftHare FrostjawWolf RimeGoose GlacierWalrus SleetMarten HoarfrostOx SnowveilLeopard AuroraReindeer PermafrostMammoth CoalPiglet FlameStoat SunflareQuail SlagbackArmadillo BrandBull KilnBeetle SmokePanther FurnaceLion AshbornPhoenix EchoBat GloomSalamander BonehornElk TombScarab GraveRaven StalagmiteLizard SilkwingMantis GlowcapOpossum NightmareStallion OpalChameleon GeodePangolin SapphirePeacock ShardhornRhino GlimmerFirefly MirrorwingFalcon DiamondbackCobra PrismUnicorn RelicIbis DuneFennec IdolBaboon RuneBuffalo ObeliskCrocodile OracleCat DuneScorpion SphinxLioness UmbraGoose SunspotCheetah CoronaHawk PenumbraDeer DarksideGorilla StarfallDove DawnshieldElephant EclipseWolf MoonwatchMastiff CometJackrabbit CrescentStork MoonbeamCow NebulaAlpaca MoonshadeTiger StarhideBear MoonmotherMoth CometmaneHorse GildedIbex GoldenfieldRetriever HarvestMoose HoarderHamster LanternRaccoon MidasOx OrbitBeaver ScythewingEagle SickleCrane SilverStag SunsackPelican ThousandhandOctopus TwilightLemur WorldrootElk"
local PET_SHEETS = {
	Normal = "126784482945046 107965509126052 115176745301872 132279107084658 93460789244894 98423944461030 105336870522399 118254859268284 76563792170967 83228339958637 97556338333712 123879223539038 106377511873302 93618544217433",
	Shiny = "83973048788398 97353289887636 104494099660182 87577323259792 98710030357642 70630318648819 116600850670422 140181588672971 111787696418111 90293824392654 75465278955040 133052005201233 95323829139846 81283407532601",
	Silver = "107796260977478 77553816177138 126469058867069 92144596545711 96462728000532 108173306490085 108032036776817 89149608163768 73336419652178 122198828215860 72912484097161 88238447636453 86387638008949 125085937188365",
	Gold = "96201235308441 122825251181552 73036328973030 105980182934382 100759623030604 100336142146950 137754836190227 86353593265661 117802862448250 109878743344990 88412101434827 86740363365261 71251366461047 115811705353467",
	Diamond = "133632571736826 82173892737583 111030460907098 77835435987300 98685174671531 131001170384027 110708083207956 93523453700510 138642135938207 104231726547937 83135502453252 121325948981443 118924339236349 125770364114134",
	Ruby = "80555794123613 119933285263256 83652619330035 71551444431390 100277972568372 123500008795678 122598279308156 79107117670561 105729568836825 114954896291467 109045786613661 126659595479256 99895344932118 89688146039774",
	Disco = "70866948987339 125843968705458 106550024258740 128179421096090 83447028658815 119857167309712 133301495251722 98481480831905 129835006953100 79326214027188 140100166920951 82033678451358 100560269203019 105304365647201",
	Rainbow = "127155552222192 88370557234910 123327783336970 108964301583744 92844909307686 88373247071014 80618584523688 95958272169521 119414930632615 119065957240751 90044525394912 115076863602017 126494160181100 111473790494139",
}
local EGGS, EGG_SHEETS = "MeadowEgg DuskEgg ThicketEgg TideEgg StormEgg FrostEgg CinderEgg HollowEgg CrystalEgg RuinEgg EclipseEgg MoonfallEgg", "135210186628398 136699822621425 139159952412207"
local CROPS, LOOKS, CROP_SHEETS = "Emberroot Duskgrain Thornberry Stormgourd Moonpepper Glassmelon Wyrmvine Voidbloom", "Normal Golden Rainbow Electric Frozen Moonlit", "87897547103269 107146476979192"
local ICONS = "paw heart shield sword leaf basket coin star crown bolt lock x plus egg up swap bag shop robux plaza arena farm down back jump daily guide farmcrew top codes settings help fist luck clock field storm glow hand run alarm card merge seeds sprout bot pillar big sound music shake eye text keys stop party flag tick info gem trash sparkle"
local ICON_SHEETS = "130466688179258 75211439834083 129456538890151"
-- the three attacks of every fighting pet, one after the other, 36 on a sheet
local FIGHTERS, ATTACK_SHEETS = "AshCrow BarkBadger BonehornElk BrandBull BriarViper BrookOtter BurrHedgehog CloudYak CometJackrabbit CopperGoat CoronaHawk CrescentStork DarksideGorilla DawnshieldElephant DiamondbackCobra DuneFennec DuneScorpion EchoBat EclipseWolf FlameStoat FrostjawWolf FurnaceLion GeodePangolin GlacierWalrus GraveRaven GravelHound HailHound HarborSeal IdolBaboon MirrorwingFalcon MoonshadeTiger MoonwatchMastiff NightHeron NightmareStallion NightwatchOwl ObeliskCrocodile OpalChameleon PermafrostMammoth PhantomFox RiptideEel RootbackTortoise ShadeFerret ShardhornRhino ShellguardCrab SilkwingMantis SlagbackArmadillo SleetMarten SmokePanther SnowveilLeopard SootWeasel SphinxLioness SquallJackal StalagmiteLizard StarhideBear StormhornRam StormtideGull SunspotCheetah ThornbackBoar VoltclawBear WildcrownLynx", "82091437444578 89549788415983 86141540360225 122097001483571 99500948272194"
local SAME = { home = "farm", pets = "paw", level = "star", market = "shop", timer = "clock" }
M.LEAF = "rbxassetid://117142436382430" -- the soft leaf pattern on every plate, a tile

local function places(names: string): { [string]: number }
	local list = {}
	for i, name in string.split(names, " ") do
		list[name] = i - 1
	end
	return list
end
local petAt, eggAt, cropAt, lookAt, iconAt = places(PETS), places(EGGS), places(CROPS), places(LOOKS), places(ICONS)
local fighterAt, attackSheets = places(FIGHTERS), string.split(ATTACK_SHEETS, " ")
local petSheets: { [string]: { string } } = {}
for look, ids in PET_SHEETS :: { [string]: string } do
	petSheets[look] = string.split(ids, " ")
end
local eggSheets, cropSheets, iconSheets = string.split(EGG_SHEETS, " "), string.split(CROP_SHEETS, " "), string.split(ICON_SHEETS, " ")

-- a sheet is 1024 wide with side x side pictures
local function cut(sheets: { string }, index: number, side: number): Sprite
	local px, k = math.floor(1024 / side), index % (side * side)
	return { image = "rbxassetid://" .. sheets[index // (side * side) + 1], at = Vector2.new(k % side * px, k // side * px), size = Vector2.new(px, px) }
end
function M.Pet(species: string, look: string?): Sprite
	return cut(petSheets[look or "Normal"] or petSheets.Normal, petAt[species] or 0, 3)
end
function M.Egg(id: string): Sprite
	return cut(eggSheets, eggAt[id] or 0, 2)
end
function M.Crop(id: string, look: string?): Sprite?
	return if cropAt[id] then cut(cropSheets, cropAt[id] * 6 + (lookAt[look or "Normal"] or 0), 5) else nil
end
-- the glossy icons of 2026-12-26 (tools/art/icons2) go before the older ones; "" = not uploaded yet
local ICONS2, ICON_SHEETS2 = "egg bag shop paw farm plaza coin star luck shield arena daily crown lock guide top settings seeds sprout bolt basket clock field tick heart", "107355466515304"
local icon2At = places(ICONS2)
function M.Icon(name: string): Sprite?
	local two = icon2At[(SAME :: any)[name] or name]
	if two and ICON_SHEETS2 ~= "" then
		return cut({ ICON_SHEETS2 }, two, 5)
	end
	local i = iconAt[(SAME :: any)[name] or name]
	return if i then cut(iconSheets, i, 5) else nil
end
function M.Attack(species: string, slot: number): Sprite?
	local i = fighterAt[species]
	return if i then cut(attackSheets, i * 3 + slot - 1, 6) else nil
end
function M.Put(o: any, s: Sprite?)
	if s then
		o.Image, o.ImageRectOffset, o.ImageRectSize = s.image, s.at, s.size
	else
		o.Image = ""
	end
end
function M.Make(parent: Instance?, s: Sprite?, props: { [string]: any }?): ImageLabel
	local o = Instance.new("ImageLabel")
	o.BackgroundTransparency, o.ScaleType = 1, Enum.ScaleType.Fit
	for k, v in props or {} do
		(o :: any)[k] = v
	end
	M.Put(o, s)
	o.Parent = parent
	return o
end
return M
