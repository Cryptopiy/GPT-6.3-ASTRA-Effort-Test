from pathlib import Path
import requests,json,hashlib,concurrent.futures as cf
folder=Path('graphics_upgrade/downloads')
folder.mkdir(exist_ok=True)
def get(url):
    response=requests.get(url,timeout=18,headers={'User-Agent':'SkylaneLocal/1.0'})
    response.raise_for_status()
    return response
def download(spec):
    key,kind,size=spec.split()
    try:
        table=get('https://api.polyhaven.com/files/'+key).json()
        f=table[kind][size+'k']['hdr' if kind=='hdri' else 'jpg']
        url=f['url']
        assert url.startswith('https://dl.polyhaven.org/') and url.endswith(('.jpg','.hdr'))
        path=folder/url.split('/')[-1]
        if not path.exists():
            data=get(url).content
            assert hashlib.md5(data).hexdigest()==f['md5']
            path.write_bytes(data)
        print(path.name,path.stat().st_size,flush=True)
        return dict(id=key,url=url,md5=f['md5'],file=path.name,license='CC0')
    except Exception as e: print('failed',spec,e,flush=True)
specs=['aerial_asphalt_01 Diffuse 2','aerial_asphalt_01 nor_gl 2','rock_boulder_dry Diffuse 2','rock_boulder_dry nor_gl 2','gravelly_sand Diffuse 1','grass_path_2 Diffuse 2','brown_brick_02 Diffuse 1','medieval_blocks_02 Diffuse 1','cobblestone_floor_08 Diffuse 1','rusty_metal_02 Diffuse 1','kloofendal_48d_partly_cloudy_puresky hdri 2','overcast_soil_puresky hdri 2','coast_sand_rocks_02 Diffuse 1','aerial_grass_rock Diffuse 2','bark_brown_02 Diffuse 1']
with cf.ThreadPoolExecutor(4) as pool:
    records=list(filter(bool,pool.map(download,specs)))
(folder/'license.json').write_text(json.dumps(records,indent=2))
