# outline + glow around a render
import os,sys,numpy as np
from PIL import Image,ImageFilter,ImageChops
D=os.path.join(os.environ.get('ART',os.getcwd()),'')
def do(n,out=512,ow=.013,line=(24,14,34)):
    im=Image.open(D+f'raw/{n}.png').convert('RGBA');W=im.width;a=im.split()[3]
    r=max(1,round(W*ow))
    m=a.filter(ImageFilter.GaussianBlur(r*.55)).point(lambda v:0)
    # round dilation through a distance-like blur chain
    from math import hypot
    A=np.asarray(a,float)/255;H=np.zeros_like(A)
    for dy in range(-r,r+1):
        for dx in range(-r,r+1):
            d=hypot(dx,dy)
            if d>r+.5:continue
            w=min(1,r+.5-d);H=np.maximum(H,np.roll(np.roll(A,dy,0),dx,1)*w)
    base=np.zeros((W,W,4));base[...,:3]=np.array(line)/255;base[...,3]=H
    I=np.asarray(im,float)/255
    al=I[...,3:]+base[...,3:]*(1-I[...,3:]);rgb=(I[...,:3]*I[...,3:]+base[...,:3]*base[...,3:]*(1-I[...,3:]))/np.maximum(al,1e-4)
    try:
        N=np.asarray(Image.open(D+f'raw/{n}_n.png').convert('RGBA').convert('RGB') if 0 else Image.open(D+f'raw/{n}_n.png').convert('RGBA'),float)/255
        N=N[...,:3]*N[...,3:]
        g=np.zeros_like(N)
        for s,k in((.008,.55),(.022,.6),(.05,.5)):
            g+=k*np.stack([np.asarray(Image.fromarray((N[...,i]*255).astype('uint8')).filter(ImageFilter.GaussianBlur(W*s)),float)/255 for i in range(3)],-1)
        ga=np.clip(g.max(-1,keepdims=True),0,1);gc=g/np.maximum(ga,1e-4)
        inside=1-(1-rgb)*(1-np.clip(g,0,1)*.6)
        al2=al+ga*.75*(1-al);rgb=(inside*al+np.clip(gc,0,1)*ga*.75*(1-al))/np.maximum(al2,1e-4);al=al2
    except FileNotFoundError:pass
    o=Image.fromarray((np.clip(np.concatenate([rgb,al],-1),0,1)*255).astype('uint8')).resize((out,out),Image.LANCZOS);o.save(D+f'art/{n}.png');return o
if __name__=='__main__':
    for n in sys.argv[1:]:do(n)
