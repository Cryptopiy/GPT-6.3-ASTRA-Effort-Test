import requests,concurrent.futures as cf,pathlib
from PIL import Image
from io import BytesIO
def get(k):
 try:
  d=requests.get('https://api.polyhaven.com/files/'+k,timeout=18).json()
  for typ in (['Diffuse','nor_gl'] if k=='worn_asphalt' else ['Diffuse']):
   u=d[typ]['2k' if k in ['worn_asphalt','rock_face'] else '1k']['jpg']['url']
   assert u.startswith('https://dl.polyhaven.org/')
   r=requests.get(u,timeout=45);Image.open(BytesIO(r.content)).verify()
   pathlib.Path('Source/'+k+typ+'.jpg').write_bytes(r.content)
   print(k,u,flush=True)
 except Exception as e: print(k,e,flush=True)
with cf.ThreadPoolExecutor(7) as pool:list(pool.map(get,'worn_asphalt rock_face sparse_grass brick_wall_04 cobblestone_pavement worn_brick_wall'.split()))
