from PIL import Image,ImageOps
from pathlib import Path
import sys
folder=Path('graphics_upgrade')
(folder/'tmp').mkdir(exist_ok=True)
for file in [Path('../Референсы/1.jpg'),Path('../Референсы/2.jpg')]:
 im=Image.open(file)
 im.thumbnail((680,392))
 im.save(folder/'tmp'/file.name,quality=91)
d=folder/sys.argv[1]
for file in d.glob('*.png'):
 im=Image.open(file)
 im.thumbnail((int(sys.argv[2]),1200))
 im.convert('RGB').save(d/(file.stem+'.jpg'),quality=92)
