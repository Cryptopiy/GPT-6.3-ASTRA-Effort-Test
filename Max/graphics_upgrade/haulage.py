"""Freight, public transport and farm traffic. Dimensions match traffic.gd."""
from geometry import *
def rounded(m,w,y0,y1,front,back,color,kind=13,rad=.126,rake=0.):
    def row(y,sw,off):
        pts=[]
        for sx,sz,z,a in [(1,1,back,0),(-1,1,back,pi/2),(-1,-1,front,pi),(1,-1,front,pi*1.5)]:
            for t in (a,a+pi/6,a+pi/3,a+pi/2):
                pts.append((sx*(sw-rad)+rad*cos(t),y,z+sz*rad*(sin(t)*sz-1.)+(off if sz<0 else 0)))
        return pts
    e=min((y1-y0)*.24,.058)
    rings=[row(y0,w-e*.65,0),row(y0+e,w,0),row(y1-e,w,rake),row(y1,w-e*.65,rake)]
    m.grid(rings,color,kind,flip=True,wrap=True)
    for outline,top in [(rings[0],False),(rings[-1],True)]:
        center=np.mean(outline,axis=0)
        for i in range(len(outline)):
            tri=[outline[i-1],center,outline[i]]
            m.face(tri if top else tri[::-1],color,kind)
def tire(m,w,z,r):
    for s in (-1,1):
        for start,end,rad,c,mat in [(-.29,.031,1.,'1e1e1e',0),(.026,.039,.717,'272929',7),(.038,.048,.602,'a59e87',7),(.041,.062,.374,'494949',7),(.052,.073,.193,'b4a997',7)]:
            m.tube((s*(w+start),r,z),(s*(w+end),r,z),r*rad,c,mat,18)
        for theta in np.arange(8)*pi/4:
            m.tube((s*(w+.043),r+r*.477*cos(theta),z+r*.477*sin(theta)),(s*(w+.051),r+r*.477*cos(theta),z+r*.477*sin(theta)),.035,'292a2a',0,6)
def fleet(lib):
    glass='36444b'
    dark='22282a'
    steel='938f83'
    cream='d0c3ab'
    for bus in [True,False]:
        m=Mesh()
        w,L,H= (1.222,5.55,3.2) if bus else (1.161,3.86,2.95)
        col='b2aea0' if bus else '914739'
        stripe='436361' if bus else '9c674f'
        m.box((0,.611,0),(w*1.605,.45,2*L-.226),dark)
        for z in ([-3.85,3.58] if bus else [-2.661,1.693,2.78]):tire(m,w,z,.51 if bus else .465)
        cab=L if bus else -1.623
        rounded(m,w,.481,1.278,-L,cab,col)
        rounded(m,w*.998,1.181,1.50,-L+.009,cab,stripe)
        rounded(m,w*.994,1.46,H-.39,-L+.024,cab,glass,15,.168,.188)
        rounded(m,w*.985,H-.418,H-.218,-L+.176,cab,dark)
        rounded(m,w*.976,H-.253,H-.012,-L+.197,cab,cream)
        m.box((0,.536,-L-.031),(w*1.89,.159,.079),dark,7)
        m.box((0,.906,-L-.027),(1.095,.481,.106),dark)
        m.box((0,.584,-L-.095),(.522,.141,.029),cream,7)
        m.box((0,.584,-L-.111),(.394,.082,.014),'3c4341')
        for j in range(7):m.box((0,.724+j*.061,-L-.087),(.94,.022,.021),steel,7)
        for s in [-1,1]:
            m.box((s*w*.728,.912,-L-.016),(.48,.244,.09),'55575a',7)
            m.box((s*w*.70,.928,-L-.071),(.352,.18,.033),'d3cfb6',7)
            m.box((s*w*.89,.928,-L-.06),(.099,.156,.038),'ca7836',13)
            m.tube((s*(w-.094),1.46,-L+.026),(s*(w-.116),H-.274,-L+.211),.068,col,13,7)
            m.tube((s*(w-.108),2.34,-L+.31),(s*(w+.182),2.34,-L-.195),.034,dark,7,5)
            m.box((s*(w+.175),2.156,-L-.186),(.186,.369,.135),dark,7)
            m.box((s*(w+.175),2.156,-L-.115),(.148,.328,.016),'848688',7)
            m.tube((s*.286,1.505,-L-.031),(s*.88,1.631,-L-.012),.019,dark,7,5)
            m.box((s*w,1.353,(cab-L)*.5),(.018,.048,L+cab-.23),cream,7)
            m.box((s*w,1.566,(cab-L)*.5),(.021,.071,L+cab-.22),dark)
            m.box((s*w*.78,.87,L-.01),(.32,.204,.062),'8c2924',13)
            m.box((s*w*.78,.94,L+.026),(.285,.051,.019),'d87d38',13)
            m.box((s*w*1.003,2.058,-L+1.463),(.075,1.36,.097),dark)
            m.box((s*w,1.288,-L+1.262),(.067,.039,.213),steel,7)
            for x in np.linspace(.42,w-.21,3):m.box((s*x,H-.155,-L+.188),(.094,.052,.051),'cc7727',13)
            if bus:
                for z in np.linspace(-3.241,5.274,8):
                    m.box((s*w,2.138,z),(.042,1.186,.097),dark)
                    m.box((s*w,1.938,z+.091),(.021,.598,.132),'665b4e',3)
                    m.box((s*(w+.007),.926,z),(.031,.507,.022),dark)
                m.box((s*w,2.616,0),(.032,.039,L*1.93),'aaa69b',7)
                m.box((s*w,.68,0),(.041,.046,L*1.89),steel,7)
                m.box((s*w,2.1,L-.199),(.062,1.44,.102),cream)
                for k in range(6):m.box((s*w,1.739+k*.118,L-.744),(.041,.063,.804),dark)
            else:
                m.box((s*w,1.57,-1.827),(.047,1.971,.326),col,13)
                m.box((s*w*.883,.697,.16),(.14,.426,2.53),steel,7)
                for z in np.linspace(-1.3,3.706,21):
                    m.box((s*w,1.994,z),(.038,1.732,.041),'94958e',7)
                for y in [1.124,2.817]:m.box((s*w,y,1.161),(.053,.081,5.239),steel,7)
                m.box((s*.553,1.997,L-.052),(1.066,1.716,.125),'a8a597',3)
                m.box((s*.32,1.961,L+.019),(.058,1.695,.056),steel,7)
        if bus:
            m.box((0,2.926,.26),(1.87,.56,4.35),'aaa69d',7)
            m.box((0,2.006,-L+.104),(.048,1.071,.201),dark)
            m.box((0,2.914,-L+.185),(1.3,.222,.074),dark)
            for i in range(13):m.box((i*.065-.391,2.92,-L+.135),(.048,.061*(1+i%2),.032),'bc8d4a',8)
            for i in range(5):m.box((0,1.077+i*.091,L+.002),(1.377,.046,.062),dark)
        else:
            rounded(m,w-.004,1.034,H,-1.48,L-.06,'bcb8ae',3,.068)
        m.box((0,.519,L),((2*w)-.162,.138,.074),steel,7)
        m.box((0,.784,L),(.461,.142,.066),cream,7)
        m.box((0,.78,L+.037),(.37,.084,.013),'3c4143')
        lib['Coach' if bus else 'Truck']=m
    m=Mesh()
    tire(m,.844,1.09,.701)
    tire(m,.756,-1.271,.444)
    rounded(m,.477,.463,1.30,-1.921,.399,'765138',13,.113)
    rounded(m,.656,.835,1.31,-.347,1.631,'695340')
    rounded(m,.621,1.282,2.24,-.31,1.453,glass,15,.124,.133)
    rounded(m,.762,2.196,2.364,-.414,1.583,'a48454')
    m.box((0,.922,-1.941),(.708,.506,.053),dark)
    for j in range(9):m.box(((j-4)*.068,.92,-1.983),(.032,.458,.048),steel,7)
    for s in (-1,1):
        m.box((s*.765,1.437,1.11),(.388,.091,1.339),'76644b',13)
        m.box((s*.397,1.063,-1.946),(.181,.133,.119),'cabd93',7)
        for z in (-.166,1.33):m.box((s*.573,1.719,z),(.127,1.11,.15),dark)
    m.tube((.347,1.211,-.863),(.347,2.177,-.863),.082,dark,7,8)
    lib['Tractor']=m
    # Ribbed, branched desert succulent, with tapered tips.
    m=Mesh()
    for x,z,height,y in [(0,0,3.5,-.32),(.59,.163,2.81,1.31),(-.477,-.27,2.13,.731),(.054,-.62,2.172,1.518)]:
        r=.186 if y<0 else .132
        rows=[]
        for hh,sc,t in [(y,.78,.045),(y+.083,1,.71),(y+.231,1.,.959),(y+.371,.98,1.),(height-.13,.951,1.),(height-.042,.751,1.),(height,.21,1.)]:
            rows.append([(x*t+cos(i*pi/10)*r*sc*(.8+.2*(i%2)),hh,z*t-sin(i*pi/10)*r*sc*(.8+.2*(i%2))) for i in range(20)])
        m.grid(rows,'717545' if y>0 else '636949',3,wrap=True,smooth=False)
        m.ball((x,height-.05,z),(.078,.066,.089),'948353',3,7,3)
    lib['Cactus']=m
