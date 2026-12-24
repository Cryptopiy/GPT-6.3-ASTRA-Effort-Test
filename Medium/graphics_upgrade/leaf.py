from PIL import Image,ImageDraw
from math import cos,sin,pi
import random as R
R.seed(747)
a=Image.new("RGBA",(768,768))
d=ImageDraw.Draw(a)
def shoot(x,y,t,length,level):
 q=x+length*cos(t);r=y+length*sin(t)
 d.line((x,y,q,r),fill=(83,65,41,255),width=1+level*2)
 if level:
  for i in range(5):
   u=.26+.17*i
   shoot(x+(q-x)*u,y+(r-y)*u,t+R.uniform(.22,.91)*(-1 if i%2 else 1),length*R.uniform(.42,.63),level-1)
 else:
  for j in range(8):
   u=R.random();cx=x+u*(q-x);cy=y+u*(r-y);angle=t+R.uniform(-1.43,1.43)
   l=R.uniform(8,24);w=R.uniform(3,8)
   points=[(cx+cos(angle)*s+sin(angle)*h,cy+sin(angle)*s-cos(angle)*h) for s,h in [(0,0),(l*.42,w),(l,0),(l*.5,-w)]]
   v=R.uniform(.37,1.1)*(1.14-cy/1200)
   d.polygon(points,fill=(int(100*v),int(124*v),int(61*v),255))
   d.line((cx,cy,points[2][0],points[2][1]),fill=(int(141*v),int(158*v),int(83*v),255),width=1)
for i in range(16):
 shoot(385+R.uniform(-63,63),762,-pi*.5+R.uniform(-.75,.75),R.uniform(192,308),3)
a.save('Source/art/sprig.png')
