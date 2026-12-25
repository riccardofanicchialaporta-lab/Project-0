import json,numpy as np;from PIL import Image,ImageFilter;import post
for x in json.load(open('icons.json')):
    im=post.do(x,320,.024);A=np.asarray(im,float)/255;h=A.shape[0]
    # glossy light from the top, only inside the coloured part
    core=np.asarray(Image.open(f'raw/{x}.png').convert('RGBA').split()[3].resize((h,h),Image.LANCZOS),float)/255
    y=np.linspace(0,1,h)[:,None];k=(core*np.clip(.55-y,0,1)*.42)[...,None];A[...,:3]=A[...,:3]*(1-k)+k
    Image.fromarray((A*255).astype('uint8')).save(f'art/{x}.png')
n=list(json.load(open('icons.json')));c=11;s=170;b=Image.new('RGB',(c*s,-(-len(n)//c)*s),(45,60,120))
for i,x in enumerate(n):
    a=Image.open(f'art/{x}.png').resize((s-10,s-10));b.paste(a,(i%c*s+5,i//c*s+5),a)
b.save('sheet_icons.jpg')
