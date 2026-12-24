import requests,hashlib,pathlib
for name in ['kloofendal_48d_partly_cloudy_puresky','overcast_soil_puresky']:
 try:
  item=requests.get('https://api.polyhaven.com/files/'+name,timeout=18).json()['hdri']['2k']['hdr']
  u=item['url'];assert u.startswith('https://dl.polyhaven.org/')
  b=requests.get(u,timeout=40).content
  assert hashlib.md5(b).hexdigest()==item['md5']
  pathlib.Path('Source/art/'+name+'.hdr').write_bytes(b)
  print(u)
 except Exception as e: print(name,e)
