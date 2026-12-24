import json,sys,hashlib,os
from pathlib import Path
from PIL import Image,ImageStat,ImageChops
from collections import defaultdict
b=Path(__file__).parent
files=defaultdict(list)
for item in sorted((b/'cc0').glob('*.json')):
 meta=json.loads(item.read_text())
 f=item.with_suffix('')
 assert f.stat().st_size==meta['size'] and hashlib.md5(f.read_bytes()).hexdigest()==meta['md5']
 files[meta['asset']].append(meta)
(b/'licenses.json').write_text(json.dumps(files,ensure_ascii=False,indent=2),encoding='utf8')
print('verified',len(files),'assets',sum(map(len,files.values())),'files')
for a in files:print(a,len(files[a]))
for folder in ['before','after']:
 shots=sorted((b/folder).glob('*.png'))
 for p in shots:
  pic=Image.open(p)
  assert pic.size==(2560,1440)
  assert ImageStat.Stat(pic.convert('L')).stddev[0]>7
 print(folder,len(shots))
if 'final' in sys.argv:
 pairs=sorted(p.name for p in (b/'before').glob('*.png'))
 for name in pairs:
  a,c=[Image.open(b/d/name).convert('RGB') for d in ['before','after']]
  print(name,round(sum(ImageStat.Stat(ImageChops.difference(a,c)).mean)/3,2))
 for n in ('qa','reload','lap','stream','passing','export','after/render','build_qa','build_reload','smoke','gl_smoke','release/coast','release/headland','release/rain','match/city_build','match/cliff_build','match/wet_build','match/gl'):
  f=b/(n+'.log')
  if not f.exists():
   print('Missing',n);continue
  s=f.read_text('utf-8-sig',errors='ignore').splitlines()
  errors=[a for a in s if 'ERROR' in a or a.startswith(('FAIL','WARNING:'))]
  print(n,'messages',len(errors),errors[:2],[a for a in s if a.startswith('RESULT')])
