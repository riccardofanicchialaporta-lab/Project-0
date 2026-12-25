import re,json,glob,os,colorsys,sys
D=sys.argv[1];parts={}
for f in sorted(glob.glob(D+'/tool-results/*.txt'),key=os.path.getmtime)[-20:]:
    t=open(f).read();m=re.match(r'#(\d+)#',t)
    if m and t.rstrip().endswith('#E#'):parts[int(m[1])]=t.rstrip()[m.end():-3]
def find(o,h='#12#'):
    if isinstance(o,str):return o if o.lstrip().startswith(h) and '#E#' in o else None
    if isinstance(o,dict):o=list(o.values())
    if isinstance(o,list):
        for x in o:
            r=find(x,h)
            if r:return r
crop=None
for l in open(D+'.jsonl'):
    if '#12#' in l and 'C:Emberroot|' in l:
        crop=crop or find(json.loads(l))
    if '#11#' in l and '#E#' in l and 11 not in parts:
        r=find(json.loads(l),'#11#')
        if r:parts[11]=r.split('#E#')[0].lstrip()[4:]
crop=crop.split('#E#')[0].lstrip()[4:]
assert sorted(parts)==list(range(1,12)),sorted(parts)
txt=''.join(parts[i] for i in range(1,12))+'\n'+crop.strip()
hx=lambda h:[int(h[i:i+2],16)/255 for i in(0,2,4)]
th=lambda c:''.join('%02x'%round(max(0,min(1,x))*255) for x in c)
lerp=lambda a,b,t:[x+(y-x)*t for x,y in zip(a,b)]
BK=None
O={'P':{},'E':{},'C':{}}
for l in txt.split('\n'):
    if not l:continue
    i,R,K,L=l.split('|');k,i=i.split(':');R=[[float(x) for x in r.split(',')] for r in R.split(';')];K=[x.split(',') for x in K.split(';')];P=[]
    for q in L.split(';'):
        q=q.rstrip('scw').split(',');v=[float(x) for x in q];P.append(v[:6]+R[int(v[6])]+K[int(v[7])][:2]+[float(K[int(v[7])][2])]+[v[8],v[9]])
    if i in('Voidbloom','Moonpepper'):
        r=P[0][6:15];mul=lambda v:[sum(r[3*n+m]*v[n] for n in range(3)) for m in range(3)]
        for a in P:
            a[3:6]=mul(a[3:6]);c=[mul([a[6+3*n+m] for n in range(3)]) for m in range(3)];a[6:15]=[c[m][n] for n in range(3) for m in range(3)]
    O[k][i]=P
print({k:len(v) for k,v in O.items()})
V={'Silver':(222,232,250,'chrome',.84),'Gold':(255,190,20,'goldm',.84),'Diamond':(96,220,255,'gem',.8),'Ruby':(240,20,70,'gem',.78)}
import math
def eye(c):return abs(c[0]-26/255)+abs(c[1]-18/255)+abs(c[2]-16/255)<=.02 # 1a1210
def dress(P,v):
    out=[]
    for a in P:
        a=list(a);c=hx(a[15])
        if a[16]!='Neon' and not eye(c):
            h,s,b=colorsys.rgb_to_hsv(*c)
            if v in V:
                w=V[v];t=[x/255 for x in w[:3]];t=lerp(lerp(t,[26/255,18/255,16/255],(1-b)*.45),[1,1,1],max(0,b-.8)*1.2*(1-s));c=lerp(c,t,w[4]);a[16]=w[3]
            elif v=='Shiny':c=colorsys.hsv_to_rgb(h,min(1,s*1.25),min(1,b*1.12+.05));a[16]='gloss'
            elif v=='Disco':c=colorsys.hsv_to_rgb([.88,.55,.14,.75,.4][(round(a[18]*.9)+round(a[19]*.9)+round(a[3]*.9))%5],.74,.6+b*.4)
            else:c=colorsys.hsv_to_rgb((a[18]*.07+a[19]*.03)%1,.72,.55+b*.45)
            a[15]=th(c)
        out.append(a)
    return out
LK={'Golden':[(150,82,8),(255,190,30),(255,238,130),(255,250,190)],'Electric':[(16,22,74),(30,90,214),(120,226,255),(190,246,255)],'Frozen':[(54,128,196),(140,210,246),(244,252,255),(210,250,255)],'Moonlit':[(40,34,96),(116,112,214),(226,226,255),(236,230,255)],'Rainbow':[None,None,None,(255,255,255)]}
def look(P,L,name):
    lum=lambda c:c[0]*.35+c[1]*.5+c[2]*.15
    ls=[lum(hx(a[15])) for a in P if a[16]!='Neon'];lo,hi=min(ls),max(ls);ys=[a[18] for a in P];y0,y1=min(ys),max(ys);out=[]
    L=[x and [y/255 for y in x] for x in L]
    for a in P:
        a=list(a);c=hx(a[15])
        if a[16]=='Neon':c=L[3]
        else:
            t=max(0,min(1,(lum(c)-lo)/max(.01,hi-lo)))
            if name=='Rainbow':c=colorsys.hsv_to_rgb(((a[18]-y0)/max(.1,y1-y0)*.85+math.atan2(a[19],a[3])*.06)%1,.72,.8+t*.2)
            else:c=lerp(L[0],L[1],t*2) if t<.5 else lerp(L[1],L[2],t*2-1)
            a[16]={'Golden':'goldm','Frozen':'gem'}.get(name,a[16] if a[16]=='Glass' else 'gloss')
        a[15]=th(c);out.append(a)
    return out
pets={}
for i,P in O['P'].items():
    for v in ['Normal','Shiny','Silver','Gold','Diamond','Ruby','Disco','Rainbow']:
        pets[i+'.'+v]=dict(p=P if v=='Normal' else dress(P,v))
json.dump(pets,open('pets.json','w'))
def lift(P):
    out=[]
    for a in P:
        a=list(a);h,s,v=colorsys.rgb_to_hsv(*hx(a[15]))
        if a[16]!='Neon':a[15]=th(colorsys.hsv_to_rgb(h,min(1,s*1.08),v**.62))
        out.append(a)
    return out
crops={}
for i,P in O['C'].items():
    crops[i+'.Normal']=dict(p=lift(P))
    for n,L in LK.items():crops[i+'.'+n]=dict(p=look(P,L,n))
json.dump(crops,open('crops.json','w'));json.dump({i:dict(p=lift(P)) for i,P in O['E'].items()},open('eggs.json','w'))
