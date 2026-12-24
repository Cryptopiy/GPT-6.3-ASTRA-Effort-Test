import numpy as np,cv2,glob
from pathlib import Path
from PIL import Image,ImageDraw
d=Path(__file__).parent
canvas=Image.new("RGB",(1024,1024))
draw=ImageDraw.Draw(canvas)
for i,p in enumerate(list((d/'cc0').glob('*diff*.jpg'))+list((d/'cc0').glob('*.hdr'))):
 a=cv2.imdecode(np.fromfile(p,'u1'),-1)
 x=(i%4)*256;y=(i//4)*256
 if p.suffix=='.hdr':
  a=a[:len(a)//2]
  print(p.name,np.round(np.percentile(a,[10,50,80,99,100]),3),np.unravel_index(a.argmax(),a.shape));a=255*(a/(np.median(a)*.55+a))**.5
 canvas.paste(Image.fromarray(cv2.resize(a,(256,223))[:,:,::-1].astype('u1')),(x,y))
 draw.text((x+4,y+223),p.name,fill='white')
canvas.save(d/'survey.jpg',quality=90)
a=np.fromfile('Source/data/road.bin','f').reshape(-1,11)
print([(i,a[i,8],a[i,1]) for i in range(500,740,10)])
