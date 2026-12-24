"""Deterministic road builder. Meters in XZ, Y up. Everything shared by the map, driving and lane routing comes from this bake."""
from layout_check import roads,sample
from palette_map import *
from pathlib import Path
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter1d,gaussian_filter,map_coordinates
from scipy.sparse import coo_matrix, diags
from scipy.sparse.linalg import spsolve
from shapely.geometry import LineString,Point
from PIL import Image, ImageDraw
import sys,time,json,struct
ROOT=Path(__file__).resolve().parents[2]
D=ROOT/'data'/'world'
PREVIEW=ROOT/'backups'
SEED=29176
R=np.random.default_rng(SEED)
HALF=2000
RES=2.5
COUNT=int(HALF*2/RES)+1
DS=4.0
def mark(s): print(s,round(time.perf_counter()-tick,2),flush=True)
tick=time.perf_counter()
def align():
    for rd in roads:
        rd.p,rd.d=sample(rd,DS)
        rd.line=LineString(rd.p)
        rd.near=cKDTree(rd.p)
        rd.nodes=np.full(len(rd.p),-1,dtype=int)
        rd.jdist=np.full(len(rd.p),2000.)
    # Merge points of intersection including branch endpoints which may be a few cm off the curve.
    points=[]
    def add_cross(i,j,p,at_end=False):
        a,b=roads[i],roads[j]
        di,ia=a.near.query(p)
        dj,ib=b.near.query(p)
        if di>5 or dj>5: return
        v=np.array(p)
        key=-1
        for k,node in enumerate(points):
            if np.linalg.norm(v-node['p'])<13:
                key=k;break
        if key<0:
            key=len(points)
            points.append({'p':v,'links':{}})
        points[key]['links'][i]=int(ia)
        points[key]['links'][j]=int(ib)
    for i,a in enumerate(roads):
        for j,b in enumerate(roads[:i]):
            hit=a.line.intersection(b.line)
            if not hit.is_empty:
                for h in (hit.geoms if hasattr(hit,'geoms') else [hit]):
                    if h.geom_type=='Point':add_cross(i,j,h.coords[0])
            for p in [a.p[0],a.p[-1],b.p[0],b.p[-1]]:
                if a.line.distance(Point(p))<1.35 and b.line.distance(Point(p))<1.35:add_cross(i,j,p,True)
    for key,n in enumerate(points):
        for i,m in n['links'].items():
            r=roads[i]
            if m<2:m=0
            if m>=len(r.p)-2:m=len(r.p)-1
            if r.closed and m==len(r.p)-1:m=0
            r.nodes[m]=key
            n['links'][i]=int(m)
            base=r.p[m].copy()
            shift=n['p']-base
            dist=np.abs(r.d-r.d[m])
            if r.closed:dist=np.minimum(dist,r.d[-1]-dist)
            r.p+=shift[None,:]*np.maximum(0,1-dist/14.0)[:,None]
            r.jdist=np.minimum(r.jdist,dist)
            if r.closed:r.nodes[-1]=r.nodes[0]
    for k,n in enumerate(points):
        print(k, np.round(n['p']).astype(int).tolist(), ' '.join(roads[i].id+'@'+str(round(roads[i].d[m])) for i,m in n['links'].items()))
    for r in roads:
        if not r.closed: print(r.id,r.nodes[[0,-1]],'branch',len(set(r.nodes)-{-1}))
    return points

def heightfield_network(junctions):
    # A common sparse least-squares height problem. Crossings share one unknown.
    count=len(junctions)
    for rd in roads:
        ids=rd.nodes.copy()
        n=np.sum(ids<0)
        ids[ids<0]=count+np.arange(n)
        if rd.closed:ids[-1]=ids[0]
        rd.ix=ids
        count+=n
    diag=np.zeros(count);rhs=np.zeros(count)
    sr=[];sc=[];sv=[];rows=0
    def equation(indices,weights,mult):
        nonlocal rows
        x=np.arange(len(indices[0]))+rows
        for col,val in zip(indices,weights):
            sr.extend(x);sc.extend(col);sv.extend(np.broadcast_to(val*mult,x.shape))
        rows+=len(x)
    for r in roads:
        x,z=r.p.T
        a,d,c=regions(x,z)
        target=height(x,z,True)
        target=target*.613+.387*(31+a*(136-0.028*x-.038*z)+d*44-12*c)
        if r.id=='meridian':
            target=.45*target+.55*(35.7+16.3*d+4.5*np.cos(x*.007))
        if r.id=='crown':
            # The panorama section climbs to the ridge once. A gentle descent to the sea follows.
            high=np.interp(r.d,[4230,4900,5860,7420,8610,9500,10650,11850,12950,13920,14800],[67,86,114,161,207,226,205,182,113,60,25])
            select=smooth((r.d-4220)/860)*smooth((14980-r.d)/980)
            target=target*(1-select*.858)+high*(select*.858)
        target=np.maximum(target,14.1)
        np.add.at(diag,r.ix,1.)
        np.add.at(rhs,r.ix,target)
        grade_limit=(183 if r.kind==0 else 137) if r.id!='meridian' else 148
        slope=grade_limit/DS*(1+12.2*np.exp(-np.square(r.jdist[:-1]/24.0)))
        equation([r.ix[1:],r.ix[:-1]],[1.,-1.],slope)
        if r.closed:
            u=r.ix[:-1];equation([np.roll(u,1),u,np.roll(u,-1)],[1.,-2.,1.],(79/DS)**2)
        else:equation([r.ix[:-2],r.ix[1:-1],r.ix[2:]],[1.,-2.,1.],((78 if r.kind==0 else 62)/DS)**2)
    # Force merges that run side-by-side for a short distance to share crossfall.
    for i,r in enumerate(roads):
        for b in roads[:i]:
            d,ii=b.near.query(r.p)
            rr=np.flatnonzero(d<r.width+b.width+2)
            if len(rr)>0:
                equation([r.ix[rr],b.ix[ii[rr]]],[1.,-1.],np.full(len(rr),60.))
    mat=coo_matrix((sv,(sr,sc)),shape=(rows,count)).tocsc()
    # Reweight the steepest intervals until every climb is in the target range.
    system=diags(np.maximum(diag,1e-6),format="csc")+mat.T@mat
    H=spsolve(system,rhs)
    hard=np.zeros(sum(len(r.p)-1 for r in roads))
    a=np.concatenate([r.ix[1:] for r in roads])
    b=np.concatenate([r.ix[:-1] for r in roads])
    spans=np.concatenate([np.linalg.norm(np.diff(r.p,axis=0),axis=1) for r in roads])
    grades=np.concatenate([np.full(len(r.p)-1,.118 if r.kind==0 else .155) for r in roads])
    ids=np.arange(len(a))
    diff=coo_matrix((np.r_[1/spans,-1/spans],(np.tile(ids,2),np.r_[a,b])),shape=(len(a),count)).tocsc()
    for _ in range(24):
        observed=np.abs(diff@H)
        if (observed/grades).max()<1.056:break
        hard+=np.maximum(observed/grades-1,0)*38600
        H=spsolve((system+diff.T@diags(hard)@diff).tocsc(),rhs)
    for j,rd in enumerate(roads):
        rd.h=H[rd.ix]
        x,z=rd.p.T
        gaps=np.linalg.norm(np.diff(rd.p,axis=0),axis=1)
        tangent=np.gradient(rd.p,axis=0)
        if rd.closed:tangent[0]=tangent[-1]=(tangent[0]+tangent[-1])*.5
        rd.f=tangent/np.linalg.norm(tangent,axis=1)[:,None]
        rd.side=np.stack([-rd.f[:,1],rd.f[:,0]],axis=1)
        curv=np.gradient(np.unwrap(np.arctan2(rd.f[:,1],rd.f[:,0])))/DS
        rd.bank=-np.clip(gaussian_filter1d(curv,4)*5.4,-.062,.062)*smooth((rd.jdist-24)/44)
        rd.curv=curv
        rd.widths=np.full(len(x),rd.width)
        if rd.closed:
            rd.widths-=.767*smooth((rd.d-4610)/580)*smooth((13006-rd.d)/580)
        rd.bridge=np.zeros(len(x),bool)
        distance_from_river=np.abs(x-river_x(z))
        over_water=((z>-980)&(distance_from_river<68))|(coast(z)-x<9)
        if rd.id=='crown':
            over_water|=((rd.d>15790)&(rd.d<16664))
        # Keep bridge endpoints off junctions unless the intersection itself forms part of the deck.
        rd.bridge=over_water & (rd.jdist>16)
        rd.tunnel=np.zeros(len(x),bool)
        if rd.id=='crown':rd.tunnel=(rd.d>8795)&(rd.d<9250)
        if rd.id=='summit':rd.tunnel=(rd.d>1724)&(rd.d<1974)&(rd.jdist>55)
        rd.bridge[rd.tunnel]=False
        # Stair-step-free grades for vehicle suspension. Include height in meter readings.
        dist3=np.hypot(gaps,np.diff(rd.h))
        rd.km=np.r_[0,np.cumsum(dist3)]
        grades=np.abs(np.diff(rd.h))/gaps
        print('%s len %.1f grade %.2f%% @ %.1f elevation %.1f–%.1f span %.0f tube %.0f'%(rd.id,rd.km[-1],100*grades.max(),rd.d[grades.argmax()],rd.h.min(),rd.h.max(),rd.bridge.sum()*DS,rd.tunnel.sum()*DS))
    print('total %.2f'%sum(r.km[-1] for r in roads))
    mark('Height solve')
def plot(junctions,base=None):
    if base is not None:
        h=base
        q=np.gradient(h)
        t=smooth((np.maximum(0,h)+1)/263)
        img=np.zeros((COUNT,COUNT,3))
        img[:]=[94,147,97]
        step=np.linspace(-HALF,HALF,COUNT)
        a,d,c=regions(step[None,:],step[:,None])
        for b,col in [(d,[217,129,66]),(a,[99,113,134]),(c,[208,190,121]),(t,[217,219,220])]:img=img*(1-b[...,None])+np.array(col)*b[...,None]
        img*=np.clip(1-.14*(q[0]+q[1]),.4,1.41)[...,None]
        img[h<=0]=[29,97,145]
        im=Image.fromarray(np.uint8(np.clip(img,0,255)))
    else:im=Image.new('RGB',(COUNT,COUNT),(23,35,58))
    pen=ImageDraw.Draw(im)
    def pix(p):return tuple(np.round((p+HALF)/RES).astype(int))
    for j,r in reversed(list(enumerate(roads))):
        col='#fff2cb' if r.kind>0 else ('#f9fe3b' if r.closed else '#eaf3f7')
        pen.line(list(map(pix,r.p)),fill='#333843',width=10 if j<2 else 7)
        pen.line(list(map(pix,r.p)),fill=col,width=6 if j<2 else 3)
        for p,k,cover in zip(r.p,r.bridge,r.tunnel):
            if k or cover:
                x,y=pix(p)
                pen.ellipse((x-2,y-2,x+2,y+2),fill='#29d9e3' if k else '#ff6699')
        for k in range(0,len(r.p),125):
            x,y=pix(r.p[k])
            pen.text((x+5,y-15),r.id[:3]+str(k*4),stroke_width=2,stroke_fill='#18212d')
    for j,c in enumerate(junctions):
        x,y=pix(c['p'])
        pen.ellipse((x-5,y-5,x+5,y+5),fill='#ff5535')
    im.resize((1100,1100),Image.Resampling.LANCZOS).save(PREVIEW/('world.png' if base is not None else 'network.png'))
if __name__=='__main__':
    junctions=align()
    heightfield_network(junctions)
    plot(junctions)
