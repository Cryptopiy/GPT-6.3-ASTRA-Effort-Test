import numpy as np,json,sys
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter1d
from numpy import sin,cos,exp,clip,maximum as mx,minimum as mn
# Clockwise elevation tour + radial roads and southern farm tracks.
knots={'A':(1580,1480),'B':(1590,-1300),'C':(120,-1710),'D':(-1700,-1180),'E':(-1760,420),'F':(-1470,1610),'G':(250,1770),
'H':(800,-710),'I':(-960,-660),'J':(-710,970),'K':(860,985),'L':(0,130),'M':(1730,75),'N':(-380,-1810),'O':(-1190,40),'P':(320,780)}
roads=[];network=[]
def way(ab,kind,points):
 arr=np.array([knots[ab[0]],*points,knots[ab[1]]])
 ds=np.r_[0,np.cumsum(np.linalg.norm(np.diff(arr,axis=0),axis=1))]
 interp=CubicSpline(ds,arr,bc_type='natural')
 pp=interp(np.arange(0,ds[-1],.35))
 s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pp,axis=0),axis=1))]
 out=interp(np.interp(np.linspace(0,s[-1],int(round(s[-1]/4))+1),s,np.arange(0,ds[-1],.35)))
 out[0]=arr[0];out[-1]=arr[-1]
 roads.append(out);network.append([ab,kind,len(out)])
way('AM',0,[(1590,1210),(1660,890),(1730,630),(1750,300)])
way('MB',1,[(1710,-160),(1630,-350),(1665,-610),(1775,-850),(1720,-1130)])
way('BC',1,[(1460,-1510),(1210,-1660),(950,-1680),(820,-1580),(820,-1440),(1110,-1340),(1250,-1190),(1160,-1060),(900,-1140),(640,-1270),(510,-1180),(390,-950),(190,-1020),(130,-1190),(410,-1410),(450,-1540)])
way('CN',1,[(-70,-1810)])
way('ND',1,[(-670,-1790),(-870,-1640),(-790,-1490),(-530,-1380),(-470,-1190),(-670,-1090),(-1030,-1310),(-1290,-1530),(-1520,-1570),(-1810,-1420)])
way('DE',1,[(-1500,-1040),(-1360,-830),(-1490,-650),(-1840,-610),(-1910,-360),(-1690,-160),(-1570,20)])
way('EF',1,[(-1800,620),(-1640,795),(-1370,760),(-1230,940),(-1420,1080),(-1800,1130),(-1890,1320),(-1740,1540)])
way('FG',0,[(-1190,1550),(-870,1340),(-690,1420),(-755,1630),(-1050,1730),(-1040,1855),(-650,1885),(-360,1635),(-120,1660)])
way('GA',0,[(595,1660),(735,1395),(1010,1340),(1305,1600),(1180,1810),(1380,1865),(1540,1735)])
loop=len(roads)
way('MH',0,[(1470,-5),(1260,-205),(1080,-510)])
way('HI',0,[(490,-786),(-40,-745),(-580,-580)])
way('ID',2,[(-1110,-850),(-1350,-1110)])
way('IO',0,[(-1020,-390)])
way('OJ',0,[(-1220,350),(-1030,725)])
way('JK',0,[(-405,1020),(80,1170),(560,1140)])
way('KA',1,[(1060,1160),(1400,1230)])
way('KM',1,[(1110,842),(1320,515),(1500,290)])
way('HL',1,[(635,-505),(460,-226),(220,-150)])
way('IL',1,[(-730,-395),(-540,-80),(-205,100)])
way('LP',1,[(205,395),(220,610)])
way('PK',2,[(520,850)])
way('JP',1,[(-315,780),(70,700)])
way('OL',3,[(-970,190),(-735,193),(-520,312),(-240,250)])
way('IE',3,[(-1180,-530),(-1390,-235),(-1365,220)])
way('FJ',2,[(-1070,1280)])
way('GJ',3,[(135,1530),(-230,1240)])
way('KH',3,[(826,730),(680,570),(800,225),(660,-70),(878,-285)])
way('CL',2,[(-150,-1480),(-190,-995),(-180,-690),(-140,-370),(0,-150)])
way('IN',3,[(-1200,-900),(-1180,-1310),(-1085,-1660),(-832,-1880)])
lengths=np.array([len(r)-1 for r in roads])*4
print('LENGTHS',lengths,'LOOP',sum(lengths[:loop]),'TOTAL',sum(lengths))
if 'stats' in sys.argv:quit()
def smooth(x):
 t=clip(x,0,1);return t*t*(3-2*t)
def mix(a,b,t):return a+(b-a)*t
def coast(z):return 1820+46*sin(z/102)+33*sin(z/245)-248*exp(-((z-532)/161)**4)
def river(x):return -410+100*sin(x/200)+65*cos(x/170)
def terrain(x,z,land=False):
 mountain=smooth((-z-490)/1070)*smooth((1800-x)/900)
 desert=smooth((z-450)/640)*smooth((1190-x)/820)
 f=32+7*sin(x*.009+sin(z*.01))+7*cos(z*.008)+5*cos(x*.012+z*.01)
 high=166+40*sin(x*.006+.7)*cos(z*.007)+39*sin(x*.003+z*.002)
 arid=56+11*sin(x*.008+z*.007)+5*sin(z*.019)
 f=mix(mix(f,high,mountain),arid,desert)
 if land:
  f+=mountain*(13*cos(x*.03)+11*sin(z*.038)+7*cos(x*.067+z*.057))
  f+=desert*62*smooth((sin(x*.013)+cos(z*.019)-.77)*4)
  f+=2.4*sin(x*.039)*cos(z*.031)+.4*sin(z*.18+x*.119)
 margin=coast(z)-x if land else 1810-x
 f=mix(-7 if land else 8,f,smooth((margin+10)/570))
 if not land:f=mx(8,f)
 if land:
  f=mn(f,mix(-4,220,smooth((abs(z-river(x))-17)/155))+smooth((x-1030)/350)*205)
  f=mn(f,(margin-6)*.13)
 return f
xy=np.vstack(roads);tree=cKDTree(xy)
raw=terrain(*xy.T)
starts=np.cumsum([0]+[len(r) for r in roads])
heights=[];banks=[];vec=[];types=[]
for j,r in enumerate(roads):
 grad=np.gradient(r,axis=0);grad/=np.linalg.norm(grad,axis=1)[:,None]
 vec.append(grad);bank=-np.gradient(np.unwrap(np.arctan2(grad[:,1],grad[:,0])))*.85
 bank=gaussian_filter1d(clip(bank,-.068,.068),6);banks.extend(bank)
 seg=raw[starts[j]:starts[j+1]]
 h=gaussian_filter1d(seg,23,mode='nearest')
 h=mix(h,seg,smooth(1-np.minimum(np.arange(len(r)),np.arange(len(r))[::-1])/26))
 heights.extend(h)
 types.extend([network[j][1]]*len(r))
tang=np.vstack(vec);right=np.column_stack([-tang[:,1],tang[:,0]])
h=np.array(heights);bank=np.array(banks);types=np.array(types)
links={}
for j,k in tree.query_pairs(3.35):
 if abs(j-k)<2 and k not in starts:continue
 links.setdefault(j,[]).append(k);links.setdefault(k,[]).append(j)
d,_=cKDTree(xy[list(links)]).query(xy)
bank*=smooth((d-8)/65)
h=mix(raw,h,smooth((d-5)/190))
for i in range(len(roads)):
 sl=slice(starts[i],starts[i+1]);h[sl]=mix(h[sl],gaussian_filter1d(h[sl],9),smooth((d[sl]-6)/52))
# Project onto a grade-limited graph, then smooth both approaches to junctions.
for repeat in range(112):
 for i in range(len(roads)):
  segment=h[starts[i]:starts[i+1]]
  step=np.arange(len(segment))*.526
  segment[:]=np.minimum.accumulate(segment-step)+step
  segment[::-1]=np.minimum.accumulate(segment[::-1]-step)+step
  if repeat>39:segment[:]=gaussian_filter1d(segment,1.8,mode='nearest')
 for j,others in links.items():
  cluster=[j]+others
  h[cluster]=min(h[cluster]) if repeat<40 else h[cluster].mean()
# Vertical material transitions and viaduct decks
bridge=((coast(xy[:,1])-xy[:,0]<31)&(xy[:,0]>1530))|((abs(xy[:,1]-river(xy[:,0]))<42)&(xy[:,0]<1110))
tunnel=(xy[:,0]>-800)&(xy[:,0]<-500)&(xy[:,1]<-1580)&(np.arange(len(h))>=starts[4])&(np.arange(len(h))<starts[5])
width=np.choose(types,[7.35,5.88,4.83,4.23])
info=np.column_stack([xy[:,0],h,xy[:,1],tang,bank,types,width,bridge,tunnel,d])
np.float32(info).tofile('data/road.bin')
json.dump(dict(roads=network,loop=loop,links=links),open('data/graph.json','w'))
print('box',xy.min(0),xy.max(0),'bridges/tunnel',bridge.sum(),tunnel.sum(),'junctions',len(links),'slope',max(max(abs(np.diff(h[starts[i]:starts[i+1]]))) for i in range(len(roads)))/4)
N=2049
field=np.empty((N,N),np.float32);ids=np.empty((N,N),np.int32)
for j in range(0,N,96):
 z,x=np.mgrid[j:min(j+96,N),:N]*2.-2048
 dist,ix=tree.query(np.stack([x,z],axis=2),workers=4)
 lateral=(x-xy[ix,0])*right[ix,0]+(z-xy[ix,1])*right[ix,1]
 along=(x-xy[ix,0])*tang[ix,0]+(z-xy[ix,1])*tang[ix,1]
 interp=h[ix]+(h[clip(ix+np.sign(along).astype(int),0,len(h)-1)]-h[ix])*abs(along)/4
 target=interp+bank[ix]*lateral
 land=terrain(x,z,True)
 span=width[ix]+4.5
 base=mix(target,land,smooth((dist-span)/(26+mn(62,abs(target-land)*.67))))
 # retain the bottom of water courses beneath elevated sections
 field[j:j+96]=mix(base,mn(land,-3),smooth((width[ix]+6-dist)/4)*bridge[ix])
 ids[j:j+96]=ix
field.tofile('data/land.bin');ids.astype(np.uint16).tofile('data/index.bin')
print('spawn',info[11])
