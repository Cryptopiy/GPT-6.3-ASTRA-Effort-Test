"""Generate local crash sounds. Run from the Godot project directory."""
import numpy as np
from pathlib import Path
import wave
rng=np.random.default_rng(2731)
sr=32000
t=np.arange(int(sr*1.48))/sr
def randn(t):return rng.normal(0,1,len(t))
def low(t,n):return np.convolve(randn(t),np.ones(n)/np.sqrt(n),'same')
def save(tag,x):
 path=Path('assets/sound')/(tag+'.wav')
 with wave.open(str(path),'wb') as f:
  f.setparams((1,2,sr,0,'NONE','NONE'))
  sig=np.tanh(x*.78)*np.clip(t*1500,0,1)*np.clip((t[-1]-t)*12,0,1)
  f.writeframes((sig*28800).astype('<i2').tobytes())
def tone(hz,u):return np.sin(2*np.pi*hz*u)
metal=(low(t,32)+1.25*low(t,86)+low(t,4)*.29)*np.exp(-16*t)
metal+=.65*tone(78-60*t,t)*np.exp(-11*t)+.34*low(t,8)*np.exp(-7*t)
for j in range(24):
 u=t-rng.uniform(.004,.32)
 metal+=(u>0)*(tone(rng.uniform(126,814),u)*.24+low(t,3)*.46)*np.exp(-np.maximum(u,0)*rng.uniform(27,100))
for j in range(8):
 u=t-rng.uniform(.04,.25)
 metal+=(u>0)*tone(rng.choice([165,326,559,641,912,1260]),u)*.075*np.exp(-np.maximum(u,0)*rng.uniform(6,12))
save('crumple',metal)
glass=np.zeros_like(t)
for j in range(138):
 delay=.012+1.16*rng.random()**2.33
 u=t-delay
 hz=rng.uniform(1620,7940)
 glass+=(u>0)*(tone(hz,u)+.47*tone(hz*1.43,u)+randn(u)*.47)*np.exp(-np.maximum(u,0)*rng.uniform(45,210))*.45*np.exp(-delay*1.85)
save('fragments',glass)
