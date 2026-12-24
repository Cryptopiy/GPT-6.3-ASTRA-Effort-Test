from landmarks_lib import *
def profile(i,s,side):
    p,f,r,theta=frame(i,s,0)
    a=place(i,s)
    dd=np.array(side)
    pts=p+dd[:,None]*r
    y=at(*pts.T)
    c=clearance(pts)
    print(f'{i:2d} {s:5d} {p[0]:6.0f} {p[1]:6.0f} {a[1]:4.0f} {theta:5.2f} |'+' '.join(f'{int(z):4d}'+('!' if d<10 else ' ') for z,d in zip(y,c)))
if __name__=='__main__':
    dd=[-192,-116,-80,-56,-40,-33,-22,-15,15,22,33,40,56,80,116,192]
    print('id   s     X     Z   Y  theta |'+' '.join(f'{s:4d} ' for s in dd))
    for i,marks in [(1,range(1840,2100,40)),(1,[2219,2260,2390,2440]),(3,range(1100,1370,50)),(0,range(14630,15100,62)),(1,range(5110,5250,25)),(0,range(10100,10440,58)),(0,[1888,1982,2032,2190,2583,16949,17330]),(4,[576,1550,2605,3200]),(9,[556,813,1888]),(11,[524]),(0,[7320,7530,7640]),(2,[2285]),(5,[1394,1480])]:
        for s in marks:profile(i,s,dd)

