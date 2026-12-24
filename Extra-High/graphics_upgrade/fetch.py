from pathlib import Path
import sys,requests,json,hashlib,concurrent.futures as cf
d=Path(__file__).parent/'cc0'
d.mkdir(exist_ok=True)
cat=json.loads((d.parent/'catalog.json').read_text('utf8'))
def fetch(job):
    name,sz,*maps=job.split(':')
    if name not in cat:print('Unknown',name);return
    try:
        session=requests.Session()
        session.headers.update({'User-Agent':'SolaraLocalArt/1.0'})
        data=session.get('https://api.polyhaven.com/files/'+name,timeout=18).json()
        for m in maps:
            fmt='hdr' if m=='hdri' else 'jpg'
            obj=data[m][sz][fmt]
            link=obj['url']
            assert link.startswith(('https://dl.polyhaven.org/','https://dl.polyhaven.com/')) and link.endswith('.'+fmt)
            p=d/link.split('/')[-1]
            if not p.exists():
                raw=session.get(link,timeout=55).content
                assert hashlib.md5(raw).hexdigest()==obj['md5'],str(len(raw))
                p.write_bytes(raw)
            (d/(p.name+'.json')).write_text(json.dumps(dict(asset=name,author=cat[name].get('authors'),source='https://polyhaven.com/a/'+name,license='CC0 1.0',**obj),indent=2))
            print(p.name,p.stat().st_size,flush=True)
    except Exception as e: print('Failed',name,str(e),flush=True)
with cf.ThreadPoolExecutor(4) as pool:list(pool.map(fetch,sys.argv[1:]))

