from pathlib import Path
import json,struct
base=Path('Source/assets/imported')
for n in ['Astra','Comet','Rail','Palm']:
 raw=(base/(n+'.glb')).read_bytes()
 d=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
 print(n,[a.get('name') for a in d['materials']])
 print(' '.join(t['name'] for t in d['nodes']))
 if n=='Astra':
  for t in d['nodes']:
   if 'mesh' in t:
    a=d['meshes'][t['mesh']]['primitives']
    print(t['name'],t.get('translation',''),[d['materials'][p['material']]['name'] for p in a])
