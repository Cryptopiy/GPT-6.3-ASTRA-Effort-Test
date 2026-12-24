"""Bake static contact occlusion in six local ortho tiles plus a coarse island layer."""
import numpy as np, cv2 as cv, json
from pathlib import Path
from math import *
cv.setNumThreads(3)
data=Path("Source/data")
root=Path("Source/assets/coast")
roads=json.loads((data/'routes.json').read_text('utf8'))
props=json.loads((data/'props.json').read_text('utf8'))
towns=[(0,108,187),(0,650,707),(0,3096,3161),(0,3216,3259),(0,4081,4198),(2,211,255)]
N=1280
tiles=[]
shader="""uniform sampler2D cavities : filter_linear_mipmap,repeat_disable;
float city_shade(vec2 p) {
 vec2 uv;
"""
for r,a,b in towns:
    x,y,z=roads[r]['nodes'][(a+b)//2][:3]
    tile=len(tiles)
    tiles.append((x,z,np.zeros((N,N),'uint8')))
    shader+=f""" uv=(p-vec2({x:.3f},{z:.3f}))/512.+vec2(.5);
 if(all(lessThan(abs(uv-.5),vec2(.497))))return texture(cavities,(uv+vec2({tile%3}.,{tile//3}.))/vec2(3.,2.)).r;
"""
Path('Source/code/ambient.gdshaderinc').write_text(shader+" return 1.;\n}\n")
ground=np.zeros((4096,4096),'uint8')
for layer in props.values():
    for tag,flat in layer.items():
        for x,y,z,yaw,k in zip(*[iter(flat)]*5):
            if tag in ['Tuft','Grass','Dry','Post','Rail','Pier','Meadow','Wheat']:continue
            if tag in ['Palm','Fir','Ash','Blossom','Poplar','Pine','Brush','Gorse','Scrub','Rock','Crag','Crag2','Barn','Villa','Mesa']:
                radius=2 if tag in ['Ash','Poplar','Pine'] else (7 if tag in ['Barn','Villa','Mesa'] else 1.2)
                cv.circle(ground,(round(x+2048),round(z+2048)),max(1,int(k*radius)),155,-1)
            for cx,cz,t in tiles:
                if max(abs(x-cx),abs(z-cz))>253:continue
                q=N/512
                center=((x-cx)*q+N*.5,(z-cz)*q+N*.5)
                if tag.startswith('Block'):
                    w,h,o=16,11,205
                elif tag.startswith('Park'):
                    w,h,o=2.06,4.52,237
                elif tag.startswith('Local'):
                    w,h,o=.8,.8,149
                elif tag in ['Ash','Palm','Pine','Scrub','Bin','Lamp','Gorse','Seat','Pole']:
                    w,h,o=1.48,1.37,153
                else:continue
                quad=np.int32(np.rint(cv.boxPoints((center,(q*w*k,q*h*k),-yaw*180/pi))))
                cv.fillConvexPoly(t,quad,o)
shades=[]
for cx,cz,t in tiles:
    f=t.astype('f')
    shade=255-np.maximum(cv.GaussianBlur(f,(9,9),.91)*1.12,cv.GaussianBlur(f,(37,37),6.)*.92)
    shades.append(np.uint8(np.clip(shade,13,255)))
cv.imwrite(str(root/'cavities.png'),np.vstack((np.hstack(shades[:3]),np.hstack(shades[3:]))))
cv.imwrite(str(root/'floor.png'),255-cv.GaussianBlur(ground,(7,7),.93))
print('Local ambient occlusion baked')
