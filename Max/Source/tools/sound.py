import numpy as np, wave,pathlib
from scipy.ndimage import gaussian_filter1d
folder=pathlib.Path('assets/sound')
folder.mkdir(exist_ok=True)
sr=22050
rng=np.random.default_rng(714)
t=np.arange(sr*2)/sr
def sine(hz):return np.sin(2*np.pi*hz*t)
def noise(rate,hi=0):
 x=gaussian_filter1d(rng.normal(size=len(t)),rate,mode='wrap')
 if hi:x-=gaussian_filter1d(x,hi,mode='wrap')
 return x/np.std(x)
def render(name,x):
 with wave.open(str(folder/(name+'.wav')),'wb') as w:
  w.setparams((1,2,sr,0,'NONE','NONE'))
  w.writeframes((x*26700/np.abs(x).max()).astype('<i2').tobytes())
for i,c in enumerate([4,4,8,6,12,10,4,6,8,4]):
 hz=c*15
 power=sum(sine(hz*(j+1))*(.76**j)*np.cos(.31*i*j) for j in range(11))
 base=.61*sine(hz*.5)+.39*sine(30)+.29*sine(45)
 render('motor'+str(i),np.tanh((power+base)*1.36)*(1+.106*sine(15))+.111*noise(5))
render('rubber',np.sin(6300*t+10*sine(6))+noise(2,4)*.47)
render('wind',noise(23,71))
render('stone',noise(4,22)*(.6+.32*sine(23)))
render('rain',noise(1,6))
render('horn',sine(396)+.61*sine(492)+.39*sine(792))
render('blow',noise(2,8)*np.exp(-6*t))
render('gear',(.44*noise(5)+sine(89))*np.exp(-32*t))
render('thump',(noise(4)+.76*noise(32)+sine(70))*np.exp(-9*t))
for j in range(4):
 x=noise([31,15,27,46][j])*np.sin(np.pi*t*.5)**2
 if j==0:x+=((np.sin(13932*t+24*sine(9))*.52)*np.exp(-((t-1.42)/.084)**2))
 if j==3:x+=noise(4)*np.sin(np.pi*t)**4*.51
 render('biome'+str(j),x)
