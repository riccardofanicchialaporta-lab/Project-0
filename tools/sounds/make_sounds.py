"""Nightgarden's own sound effects, made with code (D-131). One file holds them all; Sounds.luau plays pieces of it.
Usage: synth.py OUTDIR  -> wav per sound, sheet.ogg, map.json"""
import json, os, sys
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve, resample_poly
from scipy.io import wavfile
SR=44100; rng=np.random.default_rng(7); OUT=sys.argv[1]; EXT=sys.argv[2] if len(sys.argv)>2 else None
def T(d): return np.arange(int(SR*d))/SR
def env(d,a=.002,k=5.,hold=0.):
    t=T(d); e=np.exp(-np.maximum(t-a-hold,0)*k); return e*np.clip(t/max(a,1e-4),0,1)
def fade(x,f=.008):
    n=min(len(x),int(SR*f)); x=x.copy(); x[-n:]*=np.linspace(1,0,n); return x
def bp(x,lo,hi,o=2): return sosfilt(butter(o,[lo,min(hi,SR*.45)],'band',fs=SR,output='sos'),x)
def lp(x,f,o=2): return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
def hp(x,f,o=2): return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
def noise(d): return rng.standard_normal(int(SR*d))
def sweep(d,f0,f1,curve=1.): # sine gliding from f0 to f1
    t=np.linspace(0,1,int(SR*d)); f=f0*(f1/f0)**(t**curve); return np.sin(2*np.pi*np.cumsum(f)/SR)
def add(*parts): # (start seconds, signal, gain)
    n=max(int(s*SR)+len(x) for s,x,_ in parts); y=np.zeros(n)
    for s,x,g in parts: i=int(s*SR); y[i:i+len(x)]+=x*g
    return y
def sat(x,d=1.5): return np.tanh(x*d)/np.tanh(d)
def norm(x,p=.9): return x/ (np.max(np.abs(x))+1e-9)*p
_ir={}
def verb(x,d=.6,mix=.2,bright=5000):
    key=(d,bright)
    if key not in _ir:
        t=T(d); ir=noise(d)*np.exp(-t*6.5/d); ir=lp(hp(ir,250),bright); ir[:int(.006*SR)]=0; _ir[key]=ir/np.sqrt(np.sum(ir**2))
    w=fftconvolve(x,_ir[key]); y=np.zeros(len(w)); y[:len(x)]=x; return y+w*mix
def glide_noise(d,fs,q=1.2,shape=None): # noise through a moving band: air and whooshes
    x=noise(d); n=len(x); y=np.zeros(n); hop=256; w=np.hanning(1024); c=np.interp(np.arange(0,n,hop)/n,np.linspace(0,1,len(fs)),fs)
    pad=np.concatenate([np.zeros(512),x,np.zeros(1536)]); out=np.zeros(len(pad)); fr=np.fft.rfftfreq(1024,1/SR)
    for i,fc in enumerate(c):
        a=i*hop; s=np.fft.rfft(pad[a:a+1024]*w); g=np.exp(-.5*(np.log2(np.maximum(fr,20)/fc)*2/q)**2); out[a:a+1024]+=np.fft.irfft(s*g)*w
    y=out[512:512+n]; return norm(y,1)*(shape if shape is not None else np.sin(np.pi*np.linspace(0,1,n))**1.3)
def note(f,d=.5,kind="bell",k=6.): # one struck note
    t=T(d)
    P={"bell":[(1,1,1),(2.0,.45,1.5),(3.01,.25,2.2),(4.2,.18,3.2),(5.43,.1,4.5)],
       "marimba":[(1,1,1),(3.93,.28,3.5),(9.2,.08,8)],
       "pluck":[(1,1,1),(2,.5,1.4),(3,.3,1.9),(4,.18,2.6),(5,.1,3.4),(6,.06,4)],
       "glass":[(1,1,1),(2.32,.5,1.3),(4.25,.3,1.9),(6.63,.18,2.8)]}[kind]
    y=sum(a*np.sin(2*np.pi*f*r*t*(1+.0004*j))*np.exp(-t*k*m) for j,(r,a,m) in enumerate(P))
    y+=.12*hp(noise(d),3000)*np.exp(-t*220); return fade(y*np.clip(t/.0015,0,1))
def pad(fs,d,a=.08,r=.5,bright=3500,vib=.003): # warm chord of soft saws
    t=T(d); y=np.zeros(len(t))
    for f in fs:
        for det in (-.004,0,.0045):
            ph=2*np.pi*np.cumsum(f*(1+det)*(1+vib*np.sin(2*np.pi*5.2*t+f)))/SR
            y+=sum(np.sin(ph*h)/h**1.25 for h in range(1,9))
    e=np.clip(t/a,0,1)*np.clip((d-t)/r,0,1)**1.4; return lp(y,bright)*e/len(fs)/3
def shimmer(d,n=16,lo=2200,hi=7000,k=14,up=True): # small lights
    sc=[523.25*2**(s/12) for o in range(2,5) for s in (np.array([0,2,4,7,9])+12*o)]; sc=[f for f in sc if lo<f<hi]; ps=[]
    for i in range(n):
        x=i/n; f=sc[int(np.clip((x if up else 1-x)*len(sc)+rng.integers(-3,4),0,len(sc)-1))]; ps.append((x*d*.75+rng.random()*.03,note(f,.28,"glass",k),.35+.4*rng.random()))
    return add(*ps)
def crackle(d,n,lo=1800,hi=7500,k=170): # shell and splinters
    ps=[]
    for i in range(n):
        q=.05; f=lo*(hi/lo)**rng.random(); c=noise(q)*np.exp(-T(q)*k*(.6+rng.random())); ps.append((rng.random()**1.6*d,bp(c,f*.6,min(f*1.7,17000)),(.5+rng.random())*(1-.5*i/n)))
    return add(*ps)
def thump(d=.25,f0=170,f1=48,k=16): return sweep(d,f0,f1,.45)*env(d,.0015,k)
S={}
N={n:261.63*2**(i/12) for i,n in enumerate("C Cs D Ds E F Fs G Gs A As B".split())}
def n(name,o=0): return N[name]*2**o
# --- hatching
S["eggLand"]=add((0,thump(.3,190,70,15),1),(0,bp(noise(.05),500,2600)*env(.05,.001,70),.7),(.09,crackle(.12,5,1200,4000),.18))
S["wobble"]=add(*[(t,add((0,np.sin(2*np.pi*f*T(.09))*env(.09,.001,45),1),(0,np.sin(2*np.pi*f*2.71*T(.09))*env(.09,.001,75),.45),(0,bp(noise(.03),1500,5000)*env(.03,.001,130),.35)),g) for t,f,g in ((0,520,1),(.085,470,.55))])
S["crackA"]=add((0,crackle(.1,16),1),(0,thump(.09,320,140,40),.5)); S["crackB"]=add((0,crackle(.15,20,1500,6500),1),(.05,thump(.09,280,120,40),.5)); S["crackC"]=add((0,crackle(.2,28,1300,8000),1),(0,thump(.12,260,90,30),.7))
S["punchAir"]=glide_noise(.24,[350,900,2600,1200,500],1.3)
S["punchHit"]=sat(add((0,thump(.26,230,52,15),1.1),(0,bp(noise(.07),900,5200)*env(.07,.0008,55),.9),(0,np.sin(2*np.pi*1150*T(.03))*env(.03,.0005,130),.35)),2.2)
S["punchMega"]=verb(sat(add((0,thump(.55,210,36,7),1.2),(0,bp(noise(.14),500,5500)*env(.14,.0008,28),.9),(.012,crackle(.16,14,900,4500),.5)),2.4),.5,.16,2600)
S["lucky"]=verb(add((0,note(n("G",2),.4,"glass",9),.8),(.07,note(n("C",3),.45,"glass",8),.9),(.14,note(n("E",3),.6,"glass",6),1),(.1,shimmer(.4,9),.35)),.7,.22,8000)
tt=T(2.0); trem=.55+.45*np.sin(2*np.pi*np.cumsum(5+17*(tt/2)**2)/SR)
S["tension"]=add((0,glide_noise(2.0,[250,500,1200,3600],1.5,np.linspace(.08,1,len(tt))**1.6)*trem,.7),(0,lp(sum(sweep(2.0,f,f*2,1.4) for f in (n("C",-1),n("G",-1)*1.003,n("C",0)*.997)),1800)*np.linspace(.05,1,len(tt))**1.4*trem,.35))
S["burst"]=verb(sat(add((0,thump(.6,240,38,7),1),(0,crackle(.3,44,1400,9000),.9),(0,glide_noise(.5,[5200,2200,700],1.6,np.exp(-T(.5)*9)),.8),(.05,shimmer(.5,12),.3)),1.6),.7,.2,6000)
S["flyUp"]=glide_noise(.5,[400,900,2200,4200],1.2,np.linspace(0,1,int(SR*.5))**1.5*np.clip((.5-T(.5))/.06,0,1))
def arp(names,step,kind,d,k): return add(*[(i*step,note(n(*x),d,kind,k),.8+.05*i) for i,x in enumerate(names)])
S["reveal1"]=verb(arp([("C",1),("G",1)],.085,"marimba",.4,9),.5,.16)
S["reveal2"]=verb(arp([("C",1),("E",1),("A",1)],.08,"pluck",.5,8),.6,.18)
S["reveal3"]=verb(add((0,arp([("C",1),("E",1),("G",1),("C",2)],.075,"bell",.8,5),1),(0,thump(.2,150,60,18),.5)),.8,.2)
S["reveal4"]=verb(add((0,thump(.4,160,45,9),.8),(0,pad([n("C"),n("E"),n("G"),n("D",1)],1.2,.03,.8),1.1),(.04,arp([("G",1),("C",2),("D",2),("G",2)],.075,"bell",.9,4.5),.7),(.25,shimmer(.7,14),.25)),.9,.22)
def brass(fs,d,b=2600): return pad(fs,d,.025,.18,b,.004)
S["reveal5"]=verb(add((0,thump(.7,170,36,5.5),1),(0,brass([n("C"),n("G"),n("C",1)],.17),.9),(.17,brass([n("D"),n("A"),n("D",1)],.17),.95),(.34,brass([n("E"),n("G"),n("C",1),n("E",1)],1.3,3600),1.2),(.34,arp([("G",1),("C",2),("E",2),("G",2),("C",3)],.07,"bell",1,4),.6),(.5,shimmer(1.1,24),.3)),1.2,.25,7000)
S["reveal6"]=verb(add((0,sat(thump(1.3,150,28,3),1.6),1.1),(0,glide_noise(.45,[6000,1500,400],1.8,np.exp(-T(.45)*8)),.5),(.06,pad([n("C",-1),n("G",-1),n("C"),n("E"),n("Fs"),n("B")],2.3,.3,1.3,3000),1.5),(.55,brass([n("E"),n("G"),n("C",1),n("E",1),n("G",1)],1.7,4200),1.2),(.55,arp([("C",2),("E",2),("Fs",2),("G",2),("B",2),("C",3),("E",3)],.075,"glass",1.2,3.2),.55),(.7,shimmer(1.6,36),.32)),1.6,.3,8000)
S["star"]=verb(note(n("C",3),.35,"glass",10),.4,.18,9000)
S["tick"]=note(n("C",2),.09,"marimba",38)
S["keep"]=verb(add((0,glide_noise(.2,[900,2600],1.2,np.linspace(0,1,int(SR*.2))**1.4),.5),(.19,note(n("E",2),.3,"marimba",11),.9),(.25,note(n("A",2),.4,"marimba",10),1)),.4,.15)
# --- farm
S["plant"]=add((0,lp(noise(.13),900)*env(.13,.004,28),1.3),(.03,bp(noise(.1),1200,3800)*env(.1,.01,38),.35),(.075,thump(.08,260,150,40),.5))
S["tug"]=add((0,glide_noise(.26,[300,520,760],.5,np.linspace(.2,1,int(SR*.26))*(.55+.45*np.sign(np.sin(2*np.pi*np.cumsum(np.linspace(26,58,int(SR*.26)))/SR)))),.9),(0,sweep(.26,95,150)*np.sin(np.pi*np.linspace(0,1,int(SR*.26))),.5))
S["pop"]=add((0,sweep(.075,340,980,.8)*env(.075,.002,22),1),(0,lp(noise(.05),1500)*env(.05,.001,60),.5),(.02,thump(.07,220,130,40),.4))
S["perfect"]=verb(add((0,note(n("E",2),.4,"pluck",9),.9),(.055,note(n("B",2),.55,"pluck",7),1),(.06,shimmer(.35,8),.35)),.6,.2,8000)
def coin(f,d=.32): t=T(d); return sum(a*np.sin(2*np.pi*f*r*t)*np.exp(-t*k) for r,a,k in ((1,1,16),(1.51,.6,20),(2.76,.45,28),(4.07,.25,40)))*np.clip(t/.0007,0,1)
S["coin"]=verb(add((0,coin(1980),.7),(.06,coin(2640,.4),1)),.35,.12,9000)
S["coins"]=verb(add(*[(x**1.15*.5+rng.random()*.02,coin(rng.choice([1870,2090,2350,2640,2960]),.25),.35+.4*rng.random()) for x in np.linspace(0,1,13)]+[(.56,coin(3140,.4),.9)]),.4,.14,9000)
S["levelUp"]=verb(add((0,thump(.35,170,55,10),.6),(0,arp([("C",1),("E",1),("G",1),("C",2),("E",2)],.085,"bell",.9,4.5),.75),(.34,brass([n("C"),n("E"),n("G"),n("C",1)],.9,3200),1),(.4,shimmer(.8,16),.25)),1,.22)
S["field"]=verb(add((0,thump(.4,120,50,9),.9),(0,lp(noise(.5),700)*env(.5,.02,8),.7),(.12,crackle(.2,10,900,3000),.3),(.18,arp([("G",0),("C",1),("E",1),("G",1),("C",2)],.09,"marimba",.6,7),.9),(.55,shimmer(.6,14),.3)),.8,.2)
S["ward"]=verb(add((0,pad([n("C"),n("G"),n("D",1)],1.1,.15,.7,2600),1.2),(0,glide_noise(.9,[300,900,1800],1.4),.35),(.3,note(n("G",2),.7,"glass",5),.4)),1,.25)
S["steal"]=add((0,glide_noise(.22,[700,1900,900],1,None),.7),(.12,sweep(.14,420,250)*env(.14,.004,18),.6)); 
S["alarm"]=verb(add(*[(i*.16,note(n(x,1),.22,"bell",14),1) for i,x in enumerate(("A","Ds","A"))]),.4,.15)
# --- menus
S["click"]=add((0,np.sin(2*np.pi*1250*T(.03))*env(.03,.0008,140),.8),(0,bp(noise(.018),2000,6500)*env(.018,.0005,230),.45))
S["open"]=add((0,glide_noise(.14,[500,1500],1.1),.5),(.06,note(n("G",1),.18,"marimba",20),.7))
S["close"]=add((0,glide_noise(.12,[1400,500],1.1),.45),(.03,note(n("D",1),.15,"marimba",24),.5))
S["lesson"]=verb(add((0,note(n("G",1),.3,"marimba",11),.8),(.09,note(n("D",2),.4,"marimba",9),.9)),.4,.14)
S["deny"]=add((0,note(n("Ds",0),.14,"marimba",20),.9),(.09,note(n("C",0),.2,"marimba",16),.9))
S["buy"]=verb(add((0,add((0,bp(noise(.03),900,4200)*env(.03,.0006,110),.8),(.045,bp(noise(.04),700,3000)*env(.04,.0006,90),.6)),.8),(.1,coin(2350,.4),.8),(.16,coin(3140,.5),.9)),.4,.14,9000)
# --- fights
S["swingA"]=glide_noise(.17,[500,1700,3000,1500],1.1); S["swingB"]=glide_noise(.19,[420,1300,2400,1100],1.1)
S["swingBig"]=add((0,glide_noise(.34,[220,600,1700,700,300],1.4),1),(0,sweep(.3,70,120)*np.sin(np.pi*np.linspace(0,1,int(SR*.3))),.35))
def hit(f0,f1,k,crack,d=.22): return sat(add((0,thump(d,f0,f1,k),1.1),(0,bp(noise(.05),700,crack)*env(.05,.0006,75),1),(.004,lp(noise(.09),650)*env(.09,.001,36),.8)),2)
S["hitA"]=hit(240,80,24,4200); S["hitB"]=hit(215,72,22,4600); S["hitC"]=hit(200,58,17,5200,.28)
S["finisher"]=verb(sat(add((0,thump(.5,220,38,8),1.2),(0,bp(noise(.1),700,6500)*env(.1,.0006,38),1),(.01,crackle(.12,9,800,3200),.45),(0,glide_noise(.3,[3500,900],1.4,np.exp(-T(.3)*14)),.5)),2.3),.45,.14,2600)
S["block"]=add((0,sum(a*np.sin(2*np.pi*f*T(.16))*np.exp(-T(.16)*k) for f,a,k in ((310,1,28),(742,.6,40),(1290,.35,60))),.8),(0,lp(noise(.05),1800)*env(.05,.0008,70),.8))
S["parry"]=verb(add((0,sum(a*np.sin(2*np.pi*f*T(.6))*np.exp(-T(.6)*k) for f,a,k in ((1480,1,8),(2217,.7,9),(3730,.5,13),(5280,.3,18))),.7),(0,bp(noise(.03),2500,9000)*env(.03,.0005,120),.8),(0,thump(.12,260,90,26),.6)),.6,.2,9000)
S["guardBreak"]=verb(sat(add((0,thump(.4,200,45,10),1),(0,crackle(.35,40,1600,9000,110),1),(.03,shimmer(.35,8,2500,7000,18,False),.4)),1.6),.4,.14)
S["wall"]=verb(sat(add((0,thump(.45,130,34,9),1.2),(0,lp(noise(.2),1100)*env(.2,.001,17),1),(.05,crackle(.3,16,500,2600,90),.5)),2),.4,.12,1800)
S["land"]=add((0,thump(.16,130,58,24),1),(0,lp(noise(.09),900)*env(.09,.002,36),.7))
S["dash"]=add((0,glide_noise(.28,[600,2600,1400,500],1.3,np.exp(-T(.28)*9)*np.clip(T(.28)/.012,0,1)),1),(0,thump(.12,150,70,28),.35))
S["skid"]=bp(noise(.3),700,3200)*np.sin(np.pi*np.linspace(0,1,int(SR*.3))**.6)*(.7+.3*np.sin(2*np.pi*38*T(.3)))*.8
S["ko"]=verb(sat(add((0,thump(1.1,190,27,3.6),1.3),(0,bp(noise(.16),500,5000)*env(.16,.0006,24),1),(.09,glide_noise(.8,[1800,500,180],1.6,np.exp(-T(.8)*4.5)),.45)),2),1,.22,2200)
S["getUp"]=glide_noise(.26,[300,900,600],1)
S["petMove"]=add((0,glide_noise(.3,[500,1600,2700],1.2),.8),(.05,sweep(.2,300,620)*np.sin(np.pi*np.linspace(0,1,int(SR*.2))),.35),(.16,note(n("G",2),.25,"glass",14),.25))
S["charge"]=add((0,glide_noise(.9,[200,500,1500,3400],1.4,np.linspace(.05,1,int(SR*.9))**1.5),.8),(0,lp(sweep(.9,n("C",-1),n("C",1),1.3)+.6*sweep(.9,n("G",-1),n("G",1),1.3),2400)*np.linspace(.05,1,int(SR*.9))**1.4,.4))
S["ultimate"]=verb(sat(add((0,thump(1.3,170,25,3.1),1.3),(0,bp(noise(.22),400,6000)*env(.22,.0006,17),1),(.02,glide_noise(1.0,[4200,1100,260],1.8,np.exp(-T(1.0)*4)),.7),(.03,brass([n("C",-1),n("G",-1),n("C")],.7,1800),.6)),1.9),1.1,.24,3200)
S["warn"]=add(*[(i*.11,note(n("E",1),.12,"marimba",26),1) for i in range(2)])
S["ready"]=verb(add((0,note(n("D",2),.3,"glass",11),.7),(.06,note(n("A",2),.45,"glass",8),1)),.5,.18,8000)
S["count"]=add((0,note(n("C",1),.22,"marimba",15),1),(0,bp(noise(.02),1200,4000)*env(.02,.0006,160),.4))
S["fight"]=verb(sat(add((0,thump(.7,150,40,6),1),(0,sum(a*np.sin(2*np.pi*f*T(1.1))*np.exp(-T(1.1)*k) for f,a,k in ((233,1,3.2),(349,.7,3.6),(587,.55,4.6),(831,.4,6),(1244,.25,9))),.55),(0,bp(noise(.06),600,3500)*env(.06,.0008,55),.8)),1.4),.8,.18,4000)
S["roundWon"]=verb(arp([("G",1),("C",2)],.09,"bell",.6,6),.6,.18)
S["win"]=verb(add((0,brass([n("G",0),n("C",1)],.13),.9),(.14,brass([n("G",0),n("C",1)],.13),.9),(.28,brass([n("C"),n("E",0),n("G"),n("C",1),n("E",1)],1.2,3800),1.25),(.28,thump(.5,160,45,7),.8),(.32,arp([("C",2),("E",2),("G",2),("C",3)],.08,"bell",.9,4.5),.5),(.5,shimmer(.9,18),.25)),1.1,.24)
S["lose"]=verb(arp([("E",0),("Ds",0),("C",0)],.17,"marimba",.6,6),.7,.2,2600)
# --- the element of an ultimate: heard under its impact, once
S["elStone"]=sat(add((0,thump(.7,120,32,6),1.2),(.02,crackle(.55,34,260,1500,60),1.1),(.12,thump(.3,95,40,12),.6),(.27,thump(.3,85,36,12),.45),(0,lp(noise(.6),500)*env(.6,.004,7),.7)),1.7)
S["elWater"]=verb(add((0,lp(noise(.9),2600)*np.clip(T(.9)/.03,0,1)*np.exp(-T(.9)*4.5),1.2),(0,thump(.35,160,50,10),.7),*[(.12+i*.055+.02*rng.random(),sweep(.07,q,q*1.9)*env(.07,.004,34),.3) for i,q in enumerate((520,760,610,930,700,1080))]),.6,.18,5000)
S["elIce"]=verb(add((0,crackle(.4,40,2400,11000,140),1),(0,thump(.25,240,70,16),.6),(.03,shimmer(.7,20,2600,8500,12,False),.55),(.02,note(n("B",2),.7,"glass",6),.35)),.8,.22,9500)
S["elFire"]=add((0,glide_noise(.95,[300,1200,2100,700,300],1.5,np.clip(T(.95)/.05,0,1)*np.exp(-T(.95)*3.2)*(.75+.25*np.sin(2*np.pi*np.cumsum(17+9*rng.random(len(T(.95))))/SR))),1.2),(0,thump(.4,130,42,9),.8),(.08,crackle(.7,46,900,5200,200),.45))
S["elThunder"]=verb(sat(add((0,bp(noise(.09),900,9000)*env(.09,.0005,34),1.2),(.05,bp(noise(.07),700,6000)*env(.07,.0005,42),.8),(.03,lp(noise(1.4),260)*np.exp(-T(1.4)*2.4)*(.7+.3*np.sin(2*np.pi*7.3*T(1.4))),1.8),(0,thump(.6,140,30,6),.8)),2),1,.2,3000)
S["elWind"]=add((0,glide_noise(.85,[400,1500,3000,1300,450],1.6,np.sin(np.pi*np.linspace(0,1,int(SR*.85))**.55)*(.8+.2*np.sin(2*np.pi*23*T(.85)))),1),(.1,crackle(.5,14,2200,7000,220),.16))
S["elMoon"]=verb(add((0,pad([n("C",1),n("G",1),n("D",2)],1,.05,.8,4200),.9),(0,arp([("G",2),("D",3),("C",3),("G",3)],.07,"glass",.9,5),.55),(0,thump(.3,150,55,12),.5),(.1,shimmer(.7,18),.3)),1,.28,8500)
S["elDark"]=verb(add((0,sat(sweep(1.0,190,48,.7)*np.clip(T(1.0)/.02,0,1)*np.exp(-T(1.0)*2.6),2),1),(0,pad([n("C",-1),n("Cs",0),n("Fs",-1)],1,.06,.7,900),1),(0,glide_noise(.7,[2600,700,180],1.6,np.exp(-T(.7)*4)),.6)),1.1,.25,2000)
# --- made with ElevenLabs: EXT/<name>.mp3 replaces the sound of the same name
MIX=dict(coins=.35,plant=.9,hitA=.8,pop=.7,crackB=.8,burst=.6,win=.7,levelUp=.6,reveal6=.55,punchMega=.7)
if EXT:
    import glob,subprocess
    for f in glob.glob(EXT+"/*.mp3"):
        raw=subprocess.run(["ffmpeg","-loglevel","error","-i",f,"-ac","1","-ar",str(SR),"-f","f32le","-"],capture_output=True).stdout
        x=np.frombuffer(raw,dtype=np.float32).astype(float); loud=np.where(np.abs(x)>.03*np.max(np.abs(x)))[0]
        x=fade(x[max(loud[0]-60,0):loud[-1]+900],.03); k=os.path.splitext(os.path.basename(f))[0]
        S[k]=add((0,norm(S[k]),.8),(0,norm(x),MIX.get(k,.6))) # layered: ours has the body, theirs the detail
def level(x): # how loud it feels: the loudest 50 ms, weighted for the ear
    y=hp(lp(x,9000),150); w=int(.05*SR); e=np.convolve(y**2,np.ones(w)/w,"same"); return np.sqrt(np.max(e))
gap=.12; at=.1; M={}; sheet=[np.zeros(int(SR*at))]
for name,x in S.items():
    x=hp(x,28); x=fade(x,.012); x=x-np.mean(x)
    x=x*(.20/level(x)); pk=np.max(np.abs(x))
    if pk>.95: x=np.tanh(x/pk*1.3)/np.tanh(1.3)*.95 if pk>1.6 else x/pk*.95
    end=np.where(np.abs(x)>.0015)[0][-1]+1; x=fade(x[:end],.01)
    wavfile.write(f"{OUT}/{name}.wav",SR,(np.clip(x,-1,1)*32767).astype(np.int16))
    d=len(x)/SR; M[name]=[round(at,3),round(at+d+.02,3)]
    pad_=int(SR*(np.ceil((d+gap)*50)/50))-len(x); sheet+= [x,np.zeros(pad_)]; at+=(len(x)+pad_)/SR
y=np.concatenate(sheet); wavfile.write(f"{OUT}/_sheet.wav",SR,(np.clip(y,-1,1)*32767).astype(np.int16)); json.dump(M,open(f"{OUT}/_map.json","w"),indent=0)
print(len(S),"sounds",round(len(y)/SR,1),"s")
