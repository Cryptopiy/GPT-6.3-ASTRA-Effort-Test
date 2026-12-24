import requests,concurrent.futures as cf,pathlib,hashlib
def get(name):
 try:
  meta=requests.get('https://api.polyhaven.com/files/'+name,timeout=35).json()
  for typ in ['Diffuse','nor_gl'] if name in ['rock_face','worn_asphalt'] else ['Diffuse']:
   item=meta[typ]['2k' if name in ['rock_face','worn_asphalt'] else '1k']['jpg']
   u=item['url']
   assert u.startswith('https://dl.polyhaven.org/')
   r=requests.get(u,timeout=70);r.raise_for_status()
   assert hashlib.md5(r.content).hexdigest()==item['md5']
   pathlib.Path('graphics_upgrade/'+name+('_n' if typ=='nor_gl' else '')+'.jpg').write_bytes(r.content)
   print(u,flush=True)
 except Exception as e: print(name,e,flush=True)
with cf.ThreadPoolExecutor(5) as pool:list(pool.map(get,'rock_face worn_asphalt grass_path_2 brick_wall_04 cobblestone_01 worn_brick_wall stone_brick_wall_001'.split()))
