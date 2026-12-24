from geometry import *
random.seed(778)
R=random.uniform
pick=random.choice
library={}
def leaf(m,p,s,ang,texture,c='ffffff',lean=.0,root=0.,bend=0.):
    # Curved cards get separate normals to avoid the dark cross at the centre.
    a=v((cos(ang),0,sin(ang)))
    b=v((-sin(ang),0,cos(ang)))
    h=v((0,1,0))
    def pt(x,y):return v(p)+a*x*s[0]+b*(y*lean*s[1])+h*(s[1]*(y-root)-y*y*bend)
    ns=[unit(a*x+h*t+b*.15) for x,t in [(-.68,.22),(.68,.22),(.68,.93),(-.68,.93)]]
    m.face([pt(-.5,0),pt(.5,0),pt(.5,1),pt(-.5,1)],c,20+texture,n=ns)
def bush(tex,w,h,count,curve=.24):
    m=Mesh()
    for i in range(count):
        a=i*2*pi/count*1.63
        d=R(.02,.36) if i else 0
        leaf(m,(-w*sin(a)*d,-.086,w*cos(a)*d),(R(.66,1.14)*w,h*R(.79,1.27)*(1.-d)),a,pick(tex),scale('ffffff',R(.67,1.15)),R(.02,curve))
    return m
for tag,textures,width,height,count in [('Grass',[2],1.6,.6,3),('Tuft',[2,2,3],1.43,.67,4),('Dry',[3],1.87,.82,4),('Scrub',[1,0],2.42,1.45,7),('Brush',[0,0,1],2.46,1.68,9),('Gorse',[1,5,0],2.09,1.2,6),('Meadow',[0,2,2],1.57,.57,4),('Wheat',[2,3,3],1.66,.68,4),('Flowers',[7],1.2,.52,3)]:
    library[tag]=bush(textures,width,height,count)
for tag in ['Poplar','Blossom','Ash','Fir','Pine','Palm']:
    m=Mesh()
    height={'Poplar':11.4,'Ash':8.7,'Blossom':6.2,'Fir':12.6,'Pine':10.4,'Palm':11.8}[tag]
    w=.205 if tag!='Poplar' else .286
    trunk=height*(.98 if tag in ['Fir','Pine','Palm'] else .83)
    m.tube((0,-.52,0),(.14,trunk,.07),w,'a48e75',5,8,end=.156 if tag=='Palm' else .061)
    if tag=='Palm':
        for j in range(24):
            ang=j*2.399
            a=v((cos(ang),0,sin(ang)));b=v((-sin(ang),0,cos(ang)));y=v((0,1,0))
            size=R(2.93,4.59);rise=R(2.1,4.6)
            droop=5.1-j*.159
            shade=scale('ffebbf' if j<5 else 'ffffff',R(.61,1.03))
            def tip(t):
                return v((.14,trunk,.07))+a*t*size*(.55 if j<5 else 1.)+y*(rise*t-droop*t*t)
            for k in range(5):
                t=k*.2;u=t+.2;breadth=.897
                p,q=tip(t),tip(u)
                normal=unit(y+a*((t+u)*droop-rise)/size)
                m.face([p-b*breadth,p+b*breadth,q+b*breadth,q-b*breadth],shade,26,[(0,1-t),(1,1-t),(1,1-u),(0,1-u)],normal)
        for j in range(9):leaf(m,(.13,trunk-1.42,.05),(.9,1.5),j*2.4,6,'ab7846',.3)
    elif tag in ['Fir','Pine']:
        for i in range(61):
            t=i/61;a=i*2.4
            width=(.294 if tag=='Pine' else .229)*height*(1-t*.91)*R(.75,1.13)
            pos=v((.1,trunk*(.26+t*.727),0))
            leaf(m,pos,(width*1.34,width*1.02),a,1,'9bb79d' if tag=='Fir' else 'b1bdb5',.941,.176,width*R(.79,1.22))
        for j in range(17):
            t=j/17
            leaf(m,(.1,trunk*(.206+t*.729),0),(trunk*.334*(1-t*.76),trunk*.29*(1-t*.69)),j*2.412,1,'92a997',.27)
        for j in range(4):leaf(m,(.16,trunk-1.23,.05),(1.2,1.92),j*1.4,1,'a2c6bb',.24)
    else:
        for i in range(15):
            t=i/15;a=i*2.4
            radial=(1.03 if tag=='Poplar' else 2.45)*(1.-t**4)*R(.78,1.22)
            end=v((cos(a)*radial,height*(.411+t*.55),sin(a)*radial))
            start=v((.11,end[1]-.186*height,0))
            joint=.38*start+.62*end-v((0,R(.0,.47),0))
            m.tube(start,joint,R(.053,.108),'958677',5,4,.041,False)
            m.tube(joint,end,.045,'82735e',5,4,.018,False)
            for j in range(4):
                angle=R(0,pi*2);k=R(.83,1.28)
                width=(2.6 if tag=='Poplar' else 3.78)*k
                leaf(m,end-v((0,.93,0)),(width,width*.706),angle,4 if tag!='Blossom' else pick([4,7,5]),scale('e1eece' if tag!='Poplar' else 'f5f0c2',.69+t*.35),R(-.68,.68))
    library[tag]=m
for tag in ['Crag','Crag2','Rock','Mesa']:
    m=Mesh()
    for j in range(1 if tag=='Rock' else 5):
        h=R(.63,1.47) if j else 1.24
        x=R(-.83,.83) if j else 0
        z=R(-.62,.62) if j else 0
        w=R(.33,1.12) if j else 1.13
        lean=R(-.58,.65)
        profiles=[]
        arcs=[t+R(-.206,.206) for t in np.arange(8)*pi/4]
        for y,s in [(-.56,.64),(.07,1),(.54,.91),(.86,.64),(.96,.075)]:
            if tag=='Mesa' and y==.86:s=.85
            row=[]
            for a in arcs:
                b=w*s*R(.76,1.21);l=h*(y+R(-.088,.078))
                row.append(((x+cos(a)*b+l*lean)*(12 if tag=='Mesa' else 1.18),l*(21 if tag=='Mesa' else 1.48),(z-sin(a)*b*.78)*(12 if tag=='Mesa' else 1.)))
            profiles.append(row)
        m.grid(profiles,'b08468' if tag=='Mesa' else scale('dce2e1',R(.69,1)),4,wrap=True,smooth=False)
    # Shared fracture points prevent light leaks at triangle boundaries.
    # Average the lighting normals across small chips, retaining major breaks.
    if tag in ['Crag','Crag2','Rock','Mesa']:
        tri=np.array(m.ix).reshape(-1,3)
        facecolors=np.asarray(m.col)[tri[:,0]]
        points=np.asarray(m.pos)[tri]
        for level in range(1):
            a,b,c=points[:,0],points[:,1],points[:,2]
            def rough(x,y):
                mid=.5*(x+y)
                d=np.linalg.norm(y-x,axis=1,keepdims=True)
                q=mid*(6.17+12.6*level)+mid[:,[2,0,1]]*2.73
                return mid+(np.sin(q)+.45*np.cos(1.71*q+.76))*d*(.105-.035*level)
            ab,bc,ac=rough(a,b),rough(b,c),rough(c,a)
            points=np.concatenate([np.stack(t,1) for t in ((a,ab,ac),(b,bc,ab),(c,ac,bc),(ab,bc,ac))])
            facecolors=np.tile(facecolors,(4,1))
        ns=np.cross(points[:,2]-points[:,0],points[:,1]-points[:,0])
        def normalized(arr):
            return arr/np.maximum(np.linalg.norm(arr,axis=-1,keepdims=True),.0000001)
        ns=normalized(ns)
        pts=points.reshape(-1,3)
        unique,ids=np.unique(pts.round(5),axis=0,return_inverse=True)
        ids=ids.flatten()
        joint=np.zeros_like(unique)
        np.add.at(joint,ids,ns.repeat(3,0))
        avg=normalized(joint)[ids]
        face=ns.repeat(3,0)
        blend=.42+.31*np.clip(np.sum(avg*face,1,keepdims=True),0,1)
        norm=normalized(avg*blend+face*(1-blend))
        m=Mesh()
        m.pos=pts
        m.col=facecolors.repeat(3,0)
        m.norm=norm
        m.ix=list(range(len(pts)))
        m.uv=np.zeros((len(pts),2))
        m.mat=np.tile([4,0],(len(pts),1))
    library[tag]=m
m=Mesh()
for z in (-1.005,1.005):
    m.box((0,.197,z),(.181,1.32,.181),'ac9071',5)
    m.box((0,.839,z),(.185,.021,.185),'856844',5)
    for s in (-1,1):m.tube((s*.106,.624,z),(s*.164,.624,z),.023,'736150',7,6)
for s in [-1,1]:
    cross=[(.8,.119),(.764,.17),(.705,.149),(.648,.109),(.591,.158),(.523,.171),(.479,.132)]
    m.grid([[(s*x,y,z) for y,x in cross] for z in (-2.03,2.03)],'dfaf8a',6,flip=s==1,smooth=False)
    for y in (.481,.8):m.box((s*.118,y,0),(.043,.008,4.06),'99644e',6)
library['Rail']=m
m=Mesh()
m.box((0,.35,0),(.099,.87,.117),'ada48d',5)
for s in (-1,1):
    m.box((0,.653,s*.062),(.10,.126,.024),'252323')
    m.box((0,.657,s*.079),(.064,.061,.009),'d67a34',8)
library['Post']=m
bundle('botany',library)
