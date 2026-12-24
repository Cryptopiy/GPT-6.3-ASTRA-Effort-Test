import requests,hashlib,concurrent.futures as cf
from pathlib import Path
src=Path('Source/assets/surfaces')
src.mkdir(exist_ok=True)
def get(url):
    assert url.startswith(('https://api.polyhaven.com/','https://dl.polyhaven.org/'))
    r=requests.get(url,headers={'User-Agent':'RidgewayGodot/1.0 graphics local rebuild'},timeout=40)
    r.raise_for_status()
    return r
def asset(a):
    for attempt in range(3):
        try:
            files=get('https://api.polyhaven.com/files/'+a).json()
            for k in (['hdri'] if 'hdri' in files else ['Diffuse','nor_gl'] if a not in ['rusty_metal_02','aerial_grass_rock','forest_ground_04','gravel_road'] else ['Diffuse']):
                ext='hdr' if k=='hdri' else 'jpg'
                size=('4k' if k=='hdri' else '2k' if a in ['worn_asphalt','aerial_asphalt_01','rock_face_03'] else '1k')
                f=files[k][size][ext]
                dest=src/(a+('_n' if k=='nor_gl' else '')+'.'+ext)
                if dest.exists():continue
                data=get(f['url']).content
                assert hashlib.md5(data).hexdigest()==f['md5']
                dest.write_bytes(data)
                print(dest,flush=True)
            return
        except Exception as e: print(e,flush=True)
assets='worn_asphalt aerial_asphalt_01 rock_face_03 gravel_road cobblestone_05 rusty_metal_02 forest_ground_04 aerial_grass_rock kloofendal_38d_partly_cloudy_puresky kloofendal_overcast_puresky qwantani_night_puresky'.split()
with cf.ThreadPoolExecutor(4) as pool:list(pool.map(asset,assets))
