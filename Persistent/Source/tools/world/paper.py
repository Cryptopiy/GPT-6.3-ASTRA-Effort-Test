"""Topographic basemap derived from the same relief as Jolt. No road or event baked in."""
from pathlib import Path
import numpy as np
from scipy.ndimage import zoom
from palette_map import regions,smooth
from PIL import Image
root=Path(__file__).resolve().parents[2]
h=np.fromfile(root/'data/world/relief.lfb','<f4').reshape(1601,1601)
h=zoom(h,1000/1601,order=1)
a=np.linspace(-2000,2000,1000)
ice,dry,coast=regions(a[None,:],a[:,None])
data=np.empty((1000,1000,3),dtype=np.float32)
data[:]=[32,72,70]
for w,c in [(dry,[86,65,65]),(ice,[43,63,85]),(coast,[52,82,79]),(smooth((h-110)/133),[82,104,122])]:
 data=data*(1-w[:,:,None])+np.array(c)*w[:,:,None]
gz,gx=np.gradient(h)
data+=np.clip(-gx-gz,-4.2,4.2)[:,:,None]*5
dist=np.abs(np.remainder(h+9,18)-9)
data+=np.clip(1.-dist/np.maximum(.48,np.hypot(gx,gz)),0,1)[:,:,None]*11
data[(h>0.)&(h<3.1)]=[76,107,109]
data[h<=0]=[17,41,63]
Image.fromarray(np.uint8(np.clip(data,0,255))).save(root/'art/map.png')
import json
sites=root/'data/world/sites.json'
if sites.exists():
    from PIL import ImageDraw
    import math
    img=Image.open(root/'art/map.png').convert('RGB')
    draw=ImageDraw.Draw(img,'RGBA')
    for key,x,y,z,t,sc in json.loads(sites.read_text(encoding='utf8'))['objects']:
        if key not in ['LinenHouse','Seahouse','CoralHouse','Campana','Cottage','Bakery','Chalet','SnowBarn','Diner','PitStop','Fort','Granary','Jetty','Sole','Amp']:continue
        w,d={'Jetty':(3.,10.),'Fort':(18.,15.),'Diner':(8.3,4.9),'PitStop':(11.,10.),'Amp':(16.,5.6)}.get(key,(5.,4.6))
        verts=[(499.5+(x+a*math.cos(t)+b*math.sin(t))*.24975,499.5+(z-a*math.sin(t)+b*math.cos(t))*.24975) for a,b in [(-w,-d),(-w,d),(w,d),(w,-d)]]
        draw.polygon(verts,(175,199,191,103))
    img.save(root/'art/map.png')
