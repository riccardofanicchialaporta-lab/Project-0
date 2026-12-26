import json,post,sys;from PIL import Image
o=json.load(open('atk_order.json'));k=int(sys.argv[1]);b=Image.new('RGBA',(1024,1024))
for i,x in enumerate(o[k*36:k*36+36]):b.paste(post.do(x,164,.022,(26,14,40)),(i%6*170+3,i//6*170+3))
b.save(f'../vfx/up/atk{k+1}.png')
