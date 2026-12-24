"""Meter-space authoring helpers for the physical network. No game dependencies."""
import json, math, struct, os
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree
ROOT=Path(__file__).resolve().parents[2]
D=ROOT/'data'/'world'
data=json.loads((D/'network.json').read_text('utf8'))
routes=[np.array(rd['samples']) for rd in data['roads']]
road=np.concatenate(routes)
tree=cKDTree(road[:,[0,2]])
heightfield=np.fromfile(D/'relief.lfb','<f4').reshape(1601,1601)
def at(x,z):
    return map_coordinates(heightfield,[(np.atleast_1d(z)+2000)/2.5,(np.atleast_1d(x)+2000)/2.5],order=1,mode='nearest')
def place(i,s,lat=0,h=0):
    r=routes[i]
    if i==0:s=s%r[-1,-1]
    a=np.array([np.interp(s,r[:,-1],r[:,k]) for k in range(7)])
    x,y,z,fx,fz,bank,w=a
    return np.array([x-fz*lat,y+bank*lat+h,z+fx*lat,fx,fz,bank,w])
def clearance(points):
    dist,idx=tree.query(np.asarray(points))
    return dist-road[idx,6]
def frame(i,s,lat,offset=0):
    x,y,z,fx,fz,b,w=place(i,s,lat)
    return np.array([x,z]),np.array([fx,fz]),np.array([-fz,fx]),math.atan2(-fx,-fz)+offset
def closest_flat(point):
    return float(at(point[0],point[-1])[0])
def exclude_points():
    sites=D/'sites.json'
    protected=[]
    if sites.exists():protected.extend(json.loads(sites.read_text(encoding='utf8'))['exclusion'])
    # Clear the run-up and landing sectors as well as the discovery areas.
    for i,s in [(12,626),(6,709),(7,448)]:
        p,d,right,theta=frame(i,s-7.,2.)
        for k in range(0,136,10):protected.append([*(p+d*k),12.+k*.094])
    for i,s,lat in [(3,1206,9),(4,482,-9),(0,9337,-10),(10,140,8),(0,3768,10),(0,17247,-10),(7,222,9),(8,573,-9),(11,524,10)]:
        p,f,r,t=frame(i,s,lat)
        protected.append([*p,5.5])
    return np.asarray(protected)

