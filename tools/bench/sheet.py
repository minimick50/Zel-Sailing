import sys
from PIL import Image
# sheet.py out cols w h files...
o,c,w,h=sys.argv[1],*map(int,sys.argv[2:5]); f=sys.argv[5:]
im=Image.new('RGB',(c*w,-(-len(f)//c)*h))
for i,k in enumerate(f): im.paste((Image.open(k) if __import__('os').path.exists(k) else Image.new('RGB',(9,9))).convert('RGB').resize((w,h)),((i%c)*w,(i//c)*h))
im.save(o)
