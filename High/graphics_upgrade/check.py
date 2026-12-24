from PIL import Image,ImageDraw
from pathlib import Path
import sys
p=Path('graphics_upgrade')
t=sys.argv[1]
a=[Path('../Референсы')/(str(i)+'.jpg') for i in [1,2]]
if t!='refs':a+=[p/t/(i+'.png') for i in 'start coast reverse garage palms main village rain night'.split()]
w=640
img=Image.new('RGB',(w*2,360*((len(a)+1)//2)))
for j,f in enumerate(a):
 if f.exists():
  i=Image.open(f)
  print(f,i.size)
  i.thumbnail((w,360))
  img.paste(i,(w*(j%2),360*(j//2)))
img.save(p/(t+'.jpg'),quality=92)
