from pathlib import Path
import numpy as np, requests,hashlib,json
def get(url):
    assert url.startswith(('https://api.polyhaven.com/','https://dl.polyhaven.org/'))
    r=requests.get(url,headers={'User-Agent':'RidgewayGodot/1.0 graphics local rebuild'},timeout=70)
    r.raise_for_status()
    return r
def grab(d):
    data=get(d["url"]).content
    assert hashlib.md5(data).hexdigest()==d["md5"]
    return data
def scan(name,out,detail):
    d=get('https://api.polyhaven.com/files/'+name).json()['gltf']['1k']['gltf']
    g=json.loads(grab(d));data=grab(d['include'][g['buffers'][0]['uri']])
    def view(i):
        a=g['accessors'][i];v=g['bufferViews'][a['bufferView']]
        n={'VEC3':3,'SCALAR':1}[a['type']]
        return np.frombuffer(data,dtype={5126:'f',5125:'I',5123:'H'}[a['componentType']],count=n*a['count'],offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n)
    part=max([p for m in g['meshes'] for p in m['primitives']],key=lambda p:g['accessors'][p['indices']]['count'])
    verts=view(part['attributes']['POSITION'])
    tris=view(part['indices']).reshape(-1,3)
    print(name,g['nodes'][:1],verts.shape,verts.min(0),verts.max(0),flush=True)
    # Spatial vertex clustering to keep rock batches affordable on the GPU.
    v=(verts-verts.min(0))/np.ptp(verts,axis=0)-[.5,.5,.5]
    q=np.round(v*detail).astype('i')+detail
    key=q[:,0]+q[:,1]*512+q[:,2]*512**2
    _,idx=np.unique(key,return_inverse=True)
    pts=np.stack([np.bincount(idx,weights=k)/np.bincount(idx) for k in v.T],axis=1)
    t=idx[tris]
    t=t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,2]!=t[:,0])]
    print(pts.shape,t.shape,flush=True)
    # Store only the vertices and indices, triplanar shading is shared with terrain.
    Path('Source/data/'+out+'.json').write_text(json.dumps([pts.round(5).ravel().tolist(),t.ravel().tolist()],separators=(',',':')))
for model,out,n in [('coast_rocks_03','shore_stone',11),('namaqualand_boulder_02','boulder',9)]:
    try:scan(model,out,n)
    except Exception as e: print(repr(e))
