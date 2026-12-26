# Draws the effect sheets (white, tinted in the game). python3 fx.py [names]
import numpy as np,sys,os
from PIL import Image,ImageDraw,ImageFilter
from multiprocessing import Pool
os.makedirs('up',exist_ok=True)
S=384 # one cell while drawing
def grid(n=S):
    y,x=np.mgrid[0:n,0:n].astype(np.float32);return (x+.5)/n*2-1,-((y+.5)/n*2-1)
def sm(a,b,x):
    t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def vnoise(x,y,seed):
    r=np.random.RandomState(seed);T=r.rand(64,64).astype(np.float32)
    xi=np.floor(x).astype(int);yi=np.floor(y).astype(int);fx=x-xi;fy=y-yi;fx=fx*fx*(3-2*fx);fy=fy*fy*(3-2*fy)
    g=lambda a,b:T[b%64,a%64]
    return (g(xi,yi)*(1-fx)+g(xi+1,yi)*fx)*(1-fy)+(g(xi,yi+1)*(1-fx)+g(xi+1,yi+1)*fx)*fy
def fbm(x,y,seed,o=4):
    s=0;a=.5;t=0
    for i in range(o):
        s=s+a*vnoise(x*2**i,y*2**i,seed+i);t+=a;a*=.5
    return s/t
def cell(l,a): # brightness and alpha to RGBA
    c=np.clip(l,0,1)*255;return np.dstack([c,c,c,np.clip(a,0,1)*255]).astype(np.uint8)
def sheet(name,frames,n=4,size=1024):
    w=size//n;im=Image.new('RGBA',(size,size),(255,255,255,0))
    for i,f in enumerate(frames):
        p=Image.fromarray(f) if isinstance(f,np.ndarray) else f
        a=np.asarray(p).astype(np.float32)/255;pm=np.dstack([a[...,:3]*a[...,3:],a[...,3:]])
        pm=Image.merge('RGBA',[Image.fromarray((pm[...,k]*255).astype(np.uint8)) for k in range(4)]).resize((w,w),Image.LANCZOS)
        q=np.asarray(pm).astype(np.float32);al=q[...,3:];rgb=np.where(al>0,np.clip(q[...,:3]/np.maximum(al,1)*255,0,255),255)
        im.paste(Image.fromarray(np.dstack([rgb,al]).astype(np.uint8)),(i%n*w,i//n*w))
    im.save(f'up/{name}.png')
def tone(v,cuts,levels,e=.02): # hard cartoon steps
    out=np.zeros_like(v)+levels[0]
    for c,l,p in zip(cuts,levels[1:],levels[:-1]): out+= (l-p)*sm(c-e,c+e,v)
    return out
def fire(i):
    t=i/15;x,y=grid();up=sm(0,.25,t);die=sm(.40,1,t);v=np.zeros_like(x)-1
    n1=fbm(x*2.0+5,y*1.7-t*4.2,3)-.5;n2=fbm(x*4.5+15,y*3.5-t*8,13)-.5
    X=x+(n1*.75+n2*.22)*sm(-.8,.5,y)
    for cx,h,wd in((0,1.75,.40),(-.34,1.18,.27),(.33,1.32,.28),(-.62,.72,.17),(.62,.80,.18),(.12,1.5,.25)):
        h=h*(.35+.65*up)*(1+.10*np.sin(t*11+cx*9));b=-.86+die*.55;yy=(y-b)/h;c2=cx*(1-.55*np.clip(yy,0,1))
        w=wd*np.sqrt(np.clip(yy*3.2+.35,0,1))*np.clip(1-yy,0,1)**.85*1.25
        q=np.where((yy>-.11)&(yy<1),(w-np.abs(X-c2))/wd,-1.);v=np.maximum(v,q)
    v=v-die*(1.5*(n1+.5)+.25);v-=sm(.92,1,np.maximum(abs(x),abs(y)))*3
    return cell(tone(v,[.34,.66],[.55,.82,1],.03),sm(.02,.08,v))
def smoke(i):
    t=i/15;x,y=grid();R=np.random.RandomState(5);a=np.zeros_like(x)-9;l=np.zeros_like(x)
    grow=.45+.5*(1-(1-t)**2)
    for k in range(13):
        w=R.rand()*6.28;d=R.rand()**.6*.62*grow;cx,cy=np.cos(w)*d,np.sin(w)*d+.06*t;rr=(.2+.2*R.rand())*(.6+.55*grow)
        q=1-np.hypot(x-cx,y-cy)/rr
        sh=.5+.5*((y-cy)*.75-(x-cx)*.45)/rr
        up=q>a;l=np.where(up&(q>0),sh,l);a=np.maximum(a,q)
    n=fbm(x*3.4+3,y*3.4+t,21);v=np.minimum(a*2.2,1)-sm(.3,1,t)*1.6*(1.15-n)*1.0
    v-=sm(.88,1,np.hypot(x,y))*3
    return cell(tone(l+(n-.5)*.35,[.42,.68],[.62,.84,1],.03),sm(.0,.08,v))
def burst(i):
    t=i/15;x,y=grid();r=np.hypot(x,y);w=np.arctan2(y,x);R=np.random.RandomState(11);e=1-(1-min(1,t*1.6+.18))**3;a=np.zeros_like(x);hot=np.zeros_like(x)
    N=16
    for k in range(N):
        a0=(k+R.normal()*.16)/N*6.283;big=k%2==0;L=((.97 if big else .66)+R.normal()*.05)*e;d=(w-a0+3.1416)%6.2832-3.1416;u=r*np.cos(d);s=np.abs(r*np.sin(d));wd=(.135 if big else .10)*(1-t)**.7
        inn=L*sm(.12,.95,t)*1.02;mid=inn+(L-inn)*.28 # a lance: thin at both ends
        pr=np.where(u<mid,(u-inn*.96)/np.maximum(mid-inn*.96,.02),(L-u)/np.maximum(L-mid,.02));pr=np.where((t<.12)&(u<mid),1,pr)
        q=wd*np.clip(pr,0,1)-s;a=np.maximum(a,sm(0,.012,q)*(u>0));hot=np.maximum(hot,sm(.02,.05,q)*(u>0))
    core=sm(0,.03,.46*(1-t*3.2)-r*(1+.10*np.cos(w*8)));a=np.maximum(a,core);return cell(.72+.28*np.maximum(hot,core),a)
def bolts(i):
    R=np.random.RandomState(100+i);im=Image.new('L',(S*2,S*2),0);d=ImageDraw.Draw(im);W=S*2
    def path(p,q,j):
        pts=[p,q]
        for _ in range(5):
            o=[pts[0]]
            for a,b in zip(pts,pts[1:]):
                m=((a[0]+b[0])/2+R.normal()*j*W,(a[1]+b[1])/2+R.normal()*j*W*.35);o+=[m,b]
            pts=o;j*=.52
        return pts
    def draw(pts,w0,w1):
        n=len(pts)
        for k,(a,b) in enumerate(zip(pts,pts[1:])):
            w=w0+(w1-w0)*k/n;d.line([a,b],fill=255,width=max(1,int(w)));r=w/2;d.ellipse([b[0]-r,b[1]-r,b[0]+r,b[1]+r],fill=255)
    m=path((W*(.5+R.normal()*.06),W*.02),(W*(.5+R.normal()*.06),W*.98),.13);draw(m,20,13)
    for _ in range(R.randint(2,5)):
        s=m[R.randint(4,24)];sg=1 if R.rand()<.5 else -1;draw(path(s,(s[0]+sg*W*(.16+.2*R.rand()),min(W*.97,s[1]+W*(.12+.22*R.rand()))),.05),10,2)
    h=np.asarray(im.resize((S,S),Image.LANCZOS)).astype(np.float32)/255
    g=np.asarray(im.filter(ImageFilter.GaussianBlur(20)).resize((S,S))).astype(np.float32)/255;x,y=grid();edge=1-sm(.86,1,abs(x))
    return cell(.6+.4*h,np.maximum(h,np.minimum(g*1.5,.6))*edge)
def slash(i):
    t=i/15;x,y=grid();r=np.hypot(x,y+.05);w=np.degrees(np.arctan2(y+.05,x))
    w=(w+360+45)%360-45 # -45..315
    a0,a1=-22,202;p=(a1-w)/(a1-a0) # 0 at the left end, 1 at the right end (the head goes right)
    head=min(1,t/.34);tail=max(0,(t-.12)/.88)**1.15
    q=(p-tail)/max(head-tail,.02);inside=(q>0)&(q<1)&(p>-.02)&(p<1.02)
    th=.30*np.sin(np.clip(q,0,1)**.8*3.1416)**.75*(1-.45*t)
    n=fbm(p*9,r*9,31);v=(th-np.abs(r-.80+th*.42)*1.0)+(n-.5)*.16*t*1.8
    a=sm(0,.02,v)*inside;l=tone(np.clip((r-.80+th)/(np.maximum(th,.01)),0,1.3),[.42,.78],[.55,.8,1],.05);return cell(l,a)
def ring(i):
    t=i/15;x,y=grid();r=np.hypot(x,y);w=np.arctan2(y,x);e=1-(1-t)**2.2;R0=.16+.78*e
    n=fbm(w*3.5+9,r*2.5+3,41)-.5;n2=fbm(np.cos(w)*6+9,np.sin(w)*6+9,45)-.5
    th=.20*(1-t)**.9+.012;v=th-np.where(r>R0,(r-R0)*2.6,(R0-r)*.72)+n2*.22*t
    st=(fbm(np.cos(w)*14+30,np.sin(w)*14+30,47,2)>.56-0.1*t)&(r<R0)&(r>R0-.34*(1-t))
    a=np.maximum(sm(0,.02,v),st*.55*(1-t));a*=1-sm(.97,1,r)
    return cell(tone(v/th,[.35,.7],[.6,.85,1],.05),a)
def splash(i):
    t=i/15;x,y=grid();f=np.zeros_like(x);R=np.random.RandomState(61);n=15
    for k in range(n): # a crown of jets, each with a drop that comes loose
        u=(k+.5)/n*2-1;vx=u*.95+R.normal()*.05;vy=(2.25-1.0*u*u)*(1 if k%2 else .74);g=3.3;s0=.115+.03*R.rand()
        for j in range(9):
            q=t*(1-j*.105);cx,cy=vx*q+u*.18,-.86+vy*q-g*q*q/2
            loose=sm(.35,.8,t);s=s0*(1 if j==0 else (.88-.055*j)*(1-loose))*(1-.55*t)
            if cy<-.92 or s<.012:continue
            f+=np.exp(-((x-cx)**2+(y-cy)**2)/s**2*1.3)
    f+=np.exp(-((x/(.30+.62*t))**2+((y+.88)/.11)**2)*1.3)*1.7*max(0,1-t*1.15);v=f-.5;hi=np.roll(np.roll(f,6,0),6,1)
    return cell(tone(hi,[.75,1.3],[.62,.86,1],.08),sm(0,.10,v)*(1-sm(.93,1,np.maximum(abs(x),abs(y)))))
def one(name,arr,size=512):
    Image.fromarray(arr).resize((size,size),Image.LANCZOS).save(f'up/{name}.png')
def swirl():
    x,y=grid(1024);r=np.hypot(x,y)+1e-4;w=np.arctan2(y,x)
    v=np.zeros_like(x)
    for k,(arms,s,wd) in enumerate([(3,3.1,.55),(5,3.6,.32)]):
        ph=np.cos(arms*(w+s*np.log(r+.06)));n=fbm(np.cos(w)*4*r+20,np.sin(w)*4*r+20,71+k)-.5
        v=np.maximum(v,(ph-(1-wd)+n*.8)/wd)
    fall=sm(.02,.2,r)*(1-sm(.62,.98,r));v=v*fall
    one('swirl',cell(tone(v,[.35,.65],[.6,.85,1],.06),sm(.05,.16,v)))
def crack():
    R=np.random.RandomState(7);W=2048;im=Image.new('L',(W,W),0);d=ImageDraw.Draw(im)
    def go(p,w0,L,wd,dep):
        w=w0;n=int(L*15)
        for s in range(n):
            w=w0+R.normal()*.42;q=(p[0]+np.cos(w)*W*.033,p[1]+np.sin(w)*W*.033);k=wd*(1-s/n)**.8+3;d.line([p,q],fill=255,width=int(k));d.ellipse([q[0]-k/2,q[1]-k/2,q[0]+k/2,q[1]+k/2],fill=255);p=q
            if dep<2 and s>1 and R.rand()<.20:go(p,w0+(1 if R.rand()<.5 else -1)*(.55+.4*R.rand()),L*(1-s/n)*.6+.1,k*.7,dep+1)
    for k in range(11):go((W/2,W/2),(k+R.normal()*.12)/11*6.283,.72+.24*(k%2),50,0)
    P=[(W/2+np.cos(a)*W*(.055+.03*R.rand()),W/2+np.sin(a)*W*(.055+.03*R.rand())) for a in np.arange(9)/9*6.283];d.polygon(P,fill=255)
    h=np.asarray(im.resize((1024,1024),Image.LANCZOS)).astype(np.float32)/255;g=np.asarray(im.resize((1024,1024)).filter(ImageFilter.GaussianBlur(17))).astype(np.float32)/255
    x,y=grid(1024);f=1-sm(.84,.99,np.hypot(x,y));one('crack',cell(.62+.38*h,np.maximum(h,np.minimum(g*1.6,.62))*f),1024)
def circles():
    out=[]
    for k in range(4):
        W=1024;im=Image.new('L',(W,W),0);d=ImageDraw.Draw(im);c=W/2
        def circ(r,w,fill=None):d.ellipse([c-r*c,c-r*c,c+r*c,c+r*c],outline=255,width=w,fill=fill)
        def pt(r,a):return (c+np.cos(a)*r*c,c+np.sin(a)*r*c)
        circ(.95,14);circ(.89,6);circ(.68,9)
        n=[12,16,10,14][k]
        for i in range(n):
            a=i/n*6.283;b=(i+.5)/n*6.283
            if k==0: # paw prints
                p=pt(.785,a);s=26;d.ellipse([p[0]-s,p[1]-s*.8,p[0]+s,p[1]+s*.8],fill=255)
                for q in(-.09,-.03,.03,.09):
                    u=pt(.855,a+q);d.ellipse([u[0]-9,u[1]-9,u[0]+9,u[1]+9],fill=255)
            elif k==1: # moons and stars
                p=pt(.785,a)
                if i%2:d.ellipse([p[0]-32,p[1]-32,p[0]+32,p[1]+32],fill=255);u=pt(.82,a+.03);d.ellipse([u[0]-28,u[1]-28,u[0]+28,u[1]+28],fill=0)
                else:d.polygon([pt(.785+.085*np.cos(z*.7854)*(1 if z%2==0 else .3),a+.09*np.sin(z*.7854)*(1 if z%2==0 else .3)) for z in range(8)],fill=255)
            elif k==2: # thorns
                d.polygon([pt(.70,a-.13),pt(.87,a+.05),pt(.70,a+.13)],fill=255);p=pt(.80,b);d.ellipse([p[0]-15,p[1]-15,p[0]+15,p[1]+15],fill=255)
            else: # bolts
                d.polygon([pt(.87,a-.04),pt(.77,a-.09),pt(.78,a),pt(.70,a+.03),pt(.80,a+.09),pt(.79,a+.01)],fill=255)
        m=[3,8,6,4][k];st=[1,3,1,1][k]
        if k==0: # one big paw
            d.ellipse([c-.27*c,c-.10*c,c+.27*c,c+.40*c],fill=255)
            for q,yy,s1 in((-.40,-.10,.13),(-.15,-.36,.145),(.15,-.36,.145),(.40,-.10,.13)):d.ellipse([c+(q-s1*.8)*c,c+(yy-s1*1.15)*c,c+(q+s1*.8)*c,c+(yy+s1*1.15)*c],fill=255)
        elif k==1: # a crescent among stars
            d.ellipse([c-.50*c,c-.50*c,c+.50*c,c+.50*c],fill=255);d.ellipse([c-.22*c,c-.56*c,c+.70*c,c+.36*c],fill=0)
            for q in range(3):
                o=pt(.36,-.9+q*.62) if q!=1 else pt(.30,-.55);d.polygon([(o[0]+np.cos(z*.7854)*(46 if z%2==0 else 15),o[1]+np.sin(z*.7854)*(46 if z%2==0 else 15)) for z in range(8)],fill=255)
        elif k==2: # a flower of seven leaves
            for i in range(7):
                a=i/7*6.283-1.57;d.polygon([pt(.14,a),pt(.40,a-.30),pt(.64,a),pt(.40,a+.30)],fill=255);d.line([pt(.18,a),pt(.58,a)],fill=0,width=9)
        else: # a bolt
            d.polygon([(c+a*c,c-b*c) for a,b in((.16,.60),(-.34,-.08),(-.05,-.08),(-.18,-.60),(.34,.12),(.04,.12))],fill=255)
        im=im.resize((512,512),Image.LANCZOS);h=np.asarray(im).astype(np.float32)/255;g=np.asarray(im.filter(ImageFilter.GaussianBlur(9))).astype(np.float32)/255
        out.append(cell(.7+.3*h,np.maximum(h,np.minimum(g*1.5,.5))))
    sheet('circles',out,2)
def small():
    x,y=grid(512);r=np.hypot(x,y)
    st=np.maximum(np.maximum(0,1-(abs(x)**.5+abs(y)**.5)*1.02),0);u=(x+y)*.7071*1.9;v=(x-y)*.7071*1.9;st2=np.maximum(0,1-(abs(u)**.5+abs(v)**.5)*1.02)
    a=np.maximum(sm(0,.05,st),sm(0,.05,st2)*.85);g=np.exp(-r*r*14)*.7;one('glint',cell(np.ones_like(x),np.maximum(a,g)),256)
    wd=.16*np.clip(1-((y+.0)/.98)**2,0,1)**1.2*(.35+.65*sm(-1,1,y));one('streak',cell(.7+.3*sm(0,.5,1-abs(x)/np.maximum(wd,.001)),sm(0,.35,1-abs(x)/np.maximum(wd,.001))),256)
def lines():
    out=[]
    for k in range(4):
        x,y=grid(512);r=np.hypot(x,y);w=np.arctan2(y,x);R=np.random.RandomState(200+k);a=np.zeros_like(x)
        for _ in range(64):
            a0=R.rand()*6.283;wd=.008+.030*R.rand()**2;s=.48+.36*R.rand();d=np.abs((w-a0+3.1416)%6.2832-3.1416);a=np.maximum(a,sm(0,.004,wd*np.clip((r-s)/.6,0,1.4)-d))
        out.append(cell(np.ones_like(x),a))
    sheet('lines',out,2)
def beam():
    n=512;y,x=np.mgrid[0:n,0:n].astype(np.float32);u=x/n;v=abs(y/n*2-1)
    def loop(s,f):
        a=fbm(u*f,y/n*7,s);b=fbm((u-1)*f,y/n*7,s);return a*(1-u)+b*u
    m=loop(300,8);e=1-v-(.42*(m)*(.35+v));one('beam',cell(tone(e,[.32,.6],[.55,.82,1],.05),sm(.02,.12,e)))
def bits(kind):
    out=[]
    for k in range(4):
        W=512;im=Image.new('RGBA',(W,W),(255,255,255,0));d=ImageDraw.Draw(im);R=np.random.RandomState(400+k);c=W/2
        P=lambda pts:[(c+a*c,c-b*c) for a,b in pts]
        if kind=='rock':
            n=7;A=np.sort(R.rand(n)*.6+np.arange(n))/n*6.283;pts=[(np.cos(a)*(.62+.24*R.rand()),np.sin(a)*(.55+.25*R.rand())) for a in A];top=(-.1+.2*R.rand(),.16)
            for a,b in zip(pts,pts[1:]+pts[:1]):
                l=int(np.clip(178+75*((a[1]+b[1])/2*.9-(a[0]+b[0])/2*.4),105,255));d.polygon(P([a,b,top]),fill=(l,l,l,255))
        elif kind=='ice':
            q=.2+.14*R.rand();h=.9;d.polygon(P([(0,h),(-q,.25),(-q*.8,-.45),(0,-h)]),fill=(255,255,255,255));d.polygon(P([(0,h),(q,.32),(q*.9,-.3),(0,-h)]),fill=(165,165,165,255));d.polygon(P([(0,h),(q*.35,.2),(0,-h*.9),(-q*.3,.1)]),fill=(222,222,222,255))
        elif kind=='leaf':
            t=np.linspace(0,1,24);wd=[.34,.24,.30,.20][k]*np.sin(t**.8*3.1416);bend=.18*np.sin(t*3.1416)*(1 if k%2 else -1);L=[(b-w,-.9+1.8*z) for z,w,b in zip(t,wd,bend)];Rr=[(b+w,-.9+1.8*z) for z,w,b in zip(t,wd,bend)];M=[(b,-.9+1.8*z) for z,b in zip(t,bend)]
            d.polygon(P(L+M[::-1]),fill=(255,255,255,255));d.polygon(P(Rr+M[::-1]),fill=(188,188,188,255))
            if k>1:
                for z in range(4,20,4):d.line(P([M[z],(Rr[z][0]+.02,Rr[z][1]+.16)]),fill=(120,120,120,255),width=10)
        else: # ember: a small lit diamond
            s=.35+.12*k;d.polygon(P([(0,.9),(s,0),(0,-.9),(-s,0)]),fill=(215,215,215,255));d.polygon(P([(0,.6),(s*.55,0),(0,-.6),(-s*.55,0)]),fill=(255,255,255,255))
        out.append(np.asarray(im))
    sheet('bit_'+kind,out,2,512)
SHEETS=dict(fire=fire,smoke=smoke,burst=burst,bolt=bolts,slash=slash,ring=ring,splash=splash)
ONE=dict(swirl=swirl,crack=crack,circles=circles,small=small,lines=lines,beam=beam)
def job(n):
    if n in SHEETS:sheet(n,[SHEETS[n](i) for i in range(16)])
    elif n in ONE:ONE[n]()
    else:bits(n)
if __name__=='__main__':
    L=sys.argv[1:] or list(SHEETS)+list(ONE)+['rock','ice','leaf','ember']
    with Pool(3) as p:p.map(job,L,1)
    fs=[f for f in sorted(os.listdir('up')) if f.endswith('.png') and not f.startswith('att')];W=430;im=Image.new('RGB',(W*5,W*((len(fs)+4)//5)),(48,40,84))
    for i,f in enumerate(fs):
        q=Image.open('up/'+f).convert('RGBA').resize((W-10,W-10));im.paste(Image.new('RGB',q.size,(110,190,255)) if 0 else q.convert('RGB'),(i%5*W,i//5*W),q)
    im.save('sheet.jpg',quality=85)
