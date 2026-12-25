import json,os,sys;from multiprocessing import Pool;from PIL import Image;import numpy as np,post
os.makedirs('up',exist_ok=True)
PETS="DuskRabbit GravelHound AshCrow CloverHen StoneshellTurtle RootMole BrambleMouse EmberBee MoonwoolSheep LanternFox TwilightToad BurrHedgehog SootWeasel CandleCat ShadeFerret CopperGoat ThornbackBoar NightHeron EmbercrestRooster TwigSquirrel BarkBadger FernFawn BriarViper MushroomHog RootbackTortoise HollowWoodpecker NightwatchOwl WildcrownLynx DewFrog BrookOtter PearlSwan ShellguardCrab MistNewt RiptideEel HarborSeal StormtideGull LagoonKoi StaticLamb HailHound ThunderDonkey SquallJackal CloudYak RainCrane VoltclawBear StormhornRam PhantomFox SnowdriftHare FrostjawWolf RimeGoose GlacierWalrus SleetMarten HoarfrostOx SnowveilLeopard AuroraReindeer PermafrostMammoth CoalPiglet FlameStoat SunflareQuail SlagbackArmadillo BrandBull KilnBeetle SmokePanther FurnaceLion AshbornPhoenix EchoBat GloomSalamander BonehornElk TombScarab GraveRaven StalagmiteLizard SilkwingMantis GlowcapOpossum NightmareStallion OpalChameleon GeodePangolin SapphirePeacock ShardhornRhino GlimmerFirefly MirrorwingFalcon DiamondbackCobra PrismUnicorn RelicIbis DuneFennec IdolBaboon RuneBuffalo ObeliskCrocodile OracleCat DuneScorpion SphinxLioness UmbraGoose SunspotCheetah CoronaHawk PenumbraDeer DarksideGorilla StarfallDove DawnshieldElephant EclipseWolf MoonwatchMastiff CometJackrabbit CrescentStork MoonbeamCow NebulaAlpaca MoonshadeTiger StarhideBear MoonmotherMoth CometmaneHorse GildedIbex GoldenfieldRetriever HarvestMoose HoarderHamster LanternRaccoon MidasOx OrbitBeaver ScythewingEagle SickleCrane SilverStag SunsackPelican ThousandhandOctopus TwilightLemur WorldrootElk".split()
VAR="Normal Shiny Silver Gold Diamond Ruby Disco Rainbow".split()
EGGS="MeadowEgg DuskEgg ThicketEgg TideEgg StormEgg FrostEgg CinderEgg HollowEgg CrystalEgg RuinEgg EclipseEgg MoonfallEgg".split()
CROPS="Emberroot Duskgrain Thornberry Stormgourd Moonpepper Glassmelon Wyrmvine Voidbloom".split();LOOK="Normal Golden Rainbow Electric Frozen Moonlit".split()
SKIP={'level','pets','home','timer','market','pawpad','leaf_'}
ICONS=[i for i in json.load(open('icons.json')) if i not in SKIP]
def bleed(im): # transparent pixels keep a dark colour, so edges never turn white
    a=np.asarray(im).copy();a[a[...,3]==0]=(21,12,34,0);return Image.fromarray(a)
def sheet(job):
    name,cells,n,ow,pre=job;s=1024//n;b=Image.new('RGBA',(1024,1024),(0,0,0,0))
    for i,c in enumerate(cells):
        im=Image.open(f'art/{c}.png').convert('RGBA').resize((s-2,s-2),Image.LANCZOS) if pre else post.do(c,s-2,ow)
        b.paste(im,(i%n*s+1,i//n*s+1))
    bleed(b).save(f'up/{name}.png',optimize=False,compress_level=6);return name
J=[]
ch=lambda L,n:[L[i:i+n] for i in range(0,len(L),n)]
for v in VAR:
    for k,g in enumerate(ch([f'{p}.{v}' for p in PETS],9)):J.append((f'pet_{v}_{k+1}',g,3,.013,False))
for k,g in enumerate(ch(EGGS,4)):J.append((f'egg_{k+1}',g,2,.011,False))
for k,g in enumerate(ch([f'{c}.{l}' for c in CROPS for l in LOOK],25)):J.append((f'crop_{k+1}',g,5,.02,False))
for k,g in enumerate(ch(ICONS,25)):J.append((f'icon_{k+1}',g,5,0,True))
json.dump(dict(icons=ICONS),open('order.json','w'))
if __name__=='__main__':
    want=sys.argv[1:];J=[j for j in J if not want or any(j[0].startswith(w) for w in want)]
    with Pool(4) as p:
        for x in p.imap_unordered(sheet,J):pass
    print(len(J),'sheets',len(ICONS),'icons')
