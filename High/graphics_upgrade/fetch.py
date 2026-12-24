from pathlib import Path
import urllib.request as u,concurrent.futures as cf,json
folder=Path('graphics_upgrade/maps')
folder.mkdir(exist_ok=True)
def get(url):
 return u.urlopen(u.Request(url,headers={'User-Agent':'DaybreakAssetPrep/1.0'}),timeout=30).read()
def load(k):
 try:
  if k.startswith('_'):
   name=k[1:];url=f'https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/2k/{name}_2k.hdr';d=folder/(name+'.hdr')
   if not d.exists():d.write_bytes(get(url))
   print(name,d.stat().st_size)
   return
  name,size,kind=k.split(':')
  url=f'https://dl.polyhaven.org/file/ph-assets/Textures/jpg/{size}k/{name}/{name}_{kind}_{size}k.jpg'
  d=folder/(name+'_'+kind+'.jpg')
  if not d.exists():d.write_bytes(get(url))
  print(d,d.stat().st_size)
 except Exception as e:print(k,e)
q=['_kloppenheim_06','_kloofendal_48d_partly_cloudy_puresky','_overcast_soil']
for a in 'worn_asphalt:2 asphalt_06:2 rock_face_03:2 grass_ground:1 gravel_road:1 rusty_metal_02:1 factory_brick:1 grey_plaster:1 cobblestone_05:1 rustic_stone_wall:1 palm_bark:1'.split():
 q += [a+':diff']
 if a[0] in 'warc':q += [a+':nor_gl']
with cf.ThreadPoolExecutor(4) as pool:list(pool.map(load,q))
