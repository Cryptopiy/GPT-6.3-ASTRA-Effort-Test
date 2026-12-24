import numpy as np
def smooth(x):
    x=np.clip(x,0,1)
    return x*x*(3-2*x)
def hill(x,z,X,Z,a,b):
    return np.exp(-((x-X)/a)**2-((z-Z)/b)**2)
def river_x(z):
    return 390 + 164*np.sin((z-700)*.002) + 103*np.cos(z*.00327) - .223*z
def coast(z):
    return 1595 + 99*np.sin(.004*z+.3) + .081*np.abs(z) - 310*np.exp(-((z+192)/348)**2)+112*np.exp(-((z-1530)/488)**2)+165*np.exp(-((z+1730)/307)**2)
def regions(x,z):
    alpine=smooth((-z+170-x*.18)/805)*smooth((366-x)/801)
    desert=smooth((z-195-x*.124)/538)*smooth((-x+135)/642)
    sea=smooth((x-848)/624)
    return alpine,desert,sea
def height(x,z,on_road=False):
    a,d,c=regions(x,z)
    roll=7.21*np.sin(.0046*x+.002*z)+4.067*np.cos(.0088*z-.0041*x)+2.4*np.sin(.01432*x+.00963*z)+1.11*np.sin(.02851*x-.0187*z)
    roll+=3.4*np.cos(.00671*x)*np.cos(z*.0078)
    alpine=(109+82*np.cos(z*.0036+.95)*np.cos(x*.0035+1.4)+.034*(-x-z)+148*hill(x,z,-1340,-990,275,491)+92*hill(x,z,-819,-1709,336,307)+102*hill(x,z,-547,-625,233,284))
    alpine+=11*np.sin(z*.027)*np.sin(x*.022)+22*np.sin(z*.009+.7*x*.007)*np.sin(x*.014)
    dry=45+13*np.sin(.0095*z+.0035*x)+20*np.cos(.0081*x-.0011*z)
    for cx,cz,r,tall in [(-916,834,260,72),(-1470,742,266,63),(-960,1780,258,68),(-1362,1510,127,44),(-467,1392,149,67),(-1826,1074,191,79),(-1469,322,238,62),(-427,635,158,48)]:
        dr=np.hypot(x-cx,z-cz)+.94*roll+7*np.sin(.038*x+.043*z)
        dry+=tall*(smooth((r-dr)/(.27*r))*.73+smooth((1.25*r-dr)/(.55*r))*.27)
    h=33+roll+alpine*a+dry*d
    h+=38*hill(x,z,621,-1588,512,299)+23*hill(x,z,892,805,291,262)+24*hill(x,z,-394,110,472,460)
    h=h*(1-.57*c)+c*(9+6.51*np.sin(.007*z))
    if on_road: return h
    sea_dist=coast(z)-x
    beach=smooth((z-488)/332)
    cliff_edge=(1-beach)*32+beach*136
    h=h*smooth((sea_dist+.8)/cliff_edge)-smooth(-sea_dist/64)*5.9
    # A glacial river, tributaries and estuary below the windy orchards.
    dr=np.abs(x-river_x(z))
    riv=smooth((z+1467)/600)
    watercourse=-3.8+9*smooth((dr-14)/41)
    h=h*(1-riv*smooth((127-dr)/98))+watercourse*riv*smooth((127-dr)/98)
    h-=38*hill(x,z,650,258,139,242)
    return h
