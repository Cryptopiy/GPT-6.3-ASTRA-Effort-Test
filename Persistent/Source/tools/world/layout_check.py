from map_layout import roads
import numpy as np
from scipy.interpolate import CubicSpline
from shapely.geometry import LineString
def sample(road,ds=4):
    pts=np.array(road.points,dtype=float)
    lengths=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]
    spline=CubicSpline(lengths,pts,bc_type='periodic' if road.closed else 'natural')
    t=np.linspace(0,lengths[-1],int(lengths[-1]//.65))
    values=spline(t)
    arc=np.r_[0,np.cumsum(np.linalg.norm(np.diff(values,axis=0),axis=1))]
    params=np.linspace(0,arc[-1],1+round(arc[-1]/ds))
    p=spline(np.interp(params,arc,t))
    return p,params
if __name__=='__main__':
    total=0
    for i,r in enumerate(roads):
        a,d=sample(r)
        line=LineString(a)
        total+=d[-1]
        k=np.unwrap(np.arctan2(*np.gradient(a,axis=0).T))
        radius=(d[1]/np.maximum(np.abs(np.gradient(k)),1e-9)).min()
        print(r.id,'%.1f'%d[-1],'curve %.1f'%radius,'simple',line.is_simple)
    print('total',total)
