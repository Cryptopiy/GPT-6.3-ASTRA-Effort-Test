from PIL import Image,ImageChops,ImageStat
from pathlib import Path
import json
p=Path('graphics_upgrade')
stats={}
for f in sorted((p/'before').glob('*.png')):
 with Image.open(f) as a, Image.open(p/'editor'/f.name) as b, Image.open(p/'after'/f.name) as c:
  assert a.size==b.size==c.size==(2560,1440)
  diff=ImageChops.difference(b.convert('RGB'),c.convert('RGB'))
  mean=ImageStat.Stat(diff).mean
  stats[f.stem]=round(sum(mean)/3,4)
  print(f.name,stats[f.stem],diff.getbbox())
assert len(stats)==9
(p/'compare.json').write_text(json.dumps(stats,indent=2))
