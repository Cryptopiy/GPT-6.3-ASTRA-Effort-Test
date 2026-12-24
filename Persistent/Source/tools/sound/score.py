"""SIGNAL 93.6 – Late Light. Original 64 bar arrangement at 120 BPM.
The broadcast can be heard near the stage or brought along in the car."""
from wavebank import *
from functools import lru_cache
from scipy.signal import fftconvolve
B=.50
L=4*B
bars=64
size=int(SR*L*bars)
channel=lambda:np.zeros((size,2),np.float32)
kit=channel()
music=channel()
echo=channel()
low=channel()
def add(dst,sec,sample,pan=.0,gain=1.):
    note(dst[:,0],sec,sample,gain*math.sqrt(.5-pan*.5),loop=True)
    note(dst[:,1],sec+.0006*pan,sample,gain*math.sqrt(.5+pan*.5),loop=True)
def midi(k):return 440.*2**((k-69)/12.)
def drums():
    q=time(.463)
    kick=(osc(47.+108*np.exp(-52*q)+52*np.exp(-182*q))+noise(q,1682,7644)*.281*np.exp(-320*q))*env(q,.126,.00083)
    kick=saturate(kick*2.13)*np.minimum(1.,(.463-q)*23.)
    snare=(osc(191+162*np.exp(-56*q))*env(q,.055,.00065)+.711*noise(q,953,8467)*env(q,.076,.001))
    for k in range(3):snare+=np.roll(noise(q,711,3667)*env(q,.059,.002),int(.0127*SR*k))*.541
    snare=saturate(snare*1.29)
    hat=noise(q,5124.,12821.)*env(q,.028,.00017)
    openhat=noise(q,5346.,11524.)*env(q,.105,.00068)
    rim=bell(q,503.)*env(q,.039,.00077)+noise(q,1934.,7258.)*env(q,.016,.00051)
    for j in range(bars):
        b=j*L
        sparse=j<4 or 24<=j<30 or j>=60
        for beat in range(4):
            s=b+beat*B
            if (beat==0 or not sparse or j<2) and not (j%8==7 and beat==3):
                add(kit,s,kick,0,.956)
            if beat%2 and j>=2 and j not in [24,25]:
                add(kit,s+.009,snare,.02,.501 if sparse else .606)
            if j>=4:
                add(kit,s+.257,openhat if not sparse and j%8>=2 else hat,.286,.196)
                add(kit,s+.134,hat,-.341,.111 if not sparse else .026)
                if beat in (1,3):
                    add(kit,s+.391,hat,-.467,.145)
        if j%4==3:
            add(kit,b+1.694,rim,-.276,.168)
            add(kit,b+1.879,rim,.365,.229)
        if j%8==7 and j<59:
            for k in range(4):
                add(kit,b+1.5+k*.125,snare,.13*(-1)**k,.125+.063*k)
        if j in [7,15,31,39,47,55]:
            q=time(3.5)
            y=noise(q,1278.,7276.)+noise(q,233.,1147.)*.39
            fade=np.linspace(.0,1.,len(q))
            add(kit,b-1.631,y*(fade**4)*np.minimum(1.,(1.-fade)*21.),-.23,.265)
            add(kit,b+L,y*env(q,.643,.002),.381,.176)
def partials(q,f,n=6,r=.46):
    return sum(sine(q,f*h,.174*h)*(h**(-1.3))*np.exp(-q*h*r) for h in range(1,n+1))
@lru_cache(None)
def pad(key):
    f=midi(key)
    q=time(2.703)
    x=sum(partials(q,f*2**(cents/1200.),7,.123) for cents in [-7.143,0.,6.91])
    return .42*x*np.minimum(1.,q/.214)*np.clip((2.702-q)/.684,.0,1.)
@lru_cache(None)
def brass(key):
    f=midi(key)
    q=time(1.52)
    y=sine(q,f,sine(q,f*2.012,.12)*1.818*np.exp(-6.*q))
    y+=sine(q,f*1.004)*.367+partials(q,f*.5,8,1.24)*.284
    return .76*saturate(y*1.15)*env(q,.281,.007)
@lru_cache(None)
def bass(key):
    f=midi(key)
    q=time(.551)
    y=sine(q,f+.053)+.236*sine(q,2*f)+.185*sine(q,3*f,.642)+.108*sine(q,4*f)*np.exp(-q*7.24)
    return saturate(y*1.474)*env(q,.287,.006)*np.clip((.529-q)/.22,.0,1.)
@lru_cache(None)
def keyhit(key):
    f=midi(key)
    q=time(1.37)
    pitch=f*(1.+.00112*sine(q,5.33))*np.exp(.023*np.exp(-q*34.))
    lead=saturate(.84*osc(pitch)+.52*osc(pitch*1.997)+.26*osc(pitch*2.999)+.36*osc(pitch*.9977))
    return lead*env(q,.376,.015)*np.clip((1.37-q)/.33,0.,1.)
# Three voicings per section. Lowered sevenths and added ninths keep the
# upper line continuous across the changing bass.
verse=[(40,[55,59,62,66]),(36,[55,60,64,71]),(31,[55,59,62,69]),(38,[54,57,62,64]),
       (40,[52,59,64,67]),(36,[52,59,62,67]),(33,[55,60,64,71]),(38,[54,57,62,69])]
turn=[(36,[55,59,64,67]),(38,[57,62,64,66]),(40,[55,59,64,71]),(35,[54,59,62,69])]
hook=[(36,[55,60,64,71]),(31,[55,59,62,69]),(38,[54,57,62,69]),(40,[55,59,64,67])]
motif=[[(0,76),(3,79),(6,83),(10,79),(13,76)],[(1,74),(5,71),(10,69),(14,67)],
       [(0,69),(3,74),(7,76),(10,78),(13,79)],[(2,83),(6,79),(8,78),(12,76)]]

def lines():
    for j in range(bars):
        b=L*j
        phrase=j%8
        intensity=(j in range(8,24) or j in range(32,56))
        chords=hook if j in range(16,24) or j in range(40,56) else (turn if j in range(24,32) else verse)
        root,keys=chords[j%len(chords)]
        for i,key in enumerate(keys):
            add(echo,b,pad(key),[-.536,.709,.274,-.768][i],.158 if not intensity else .112)
        if j>=2 and not 24<=j<28:
            seq=[(0,0),(3,12),(6,0),(8,0),(11,7),(14,12)] if phrase%2==0 else [(0,0),(3,12),(5,0),(8,0),(10,12),(14,7)]
            for ii,pitch in seq:
                add(low,b+ii*.125,bass(root+pitch),0.,.54 if pitch==0 else .233)
        if j>=4 and j<62 and not 24<=j<28:
            for k in [2,7,10,14]:
                for i,pitch in enumerate(keys):
                    add(music,b+k*.125+.0028*i,brass(pitch),.263 if i%2 else -.224,.096)
        if chords==hook:
            m=motif[j%4]
            if j%8==7:m=[(1,83),(3,81),(6,79),(8,76),(12,71)]
            for n,k in m:
                add(echo,b+n*.125,keyhit(k),.077,.334)
                add(music,b+n*.125,brass(k-12),-.196,.165)
        elif j%4!=3:
            pattern=[0,1,3,2,0,2,3,1] if phrase<4 else [2,1,2,3,0,2,3,2]
            for v,step in enumerate(pattern):
                octave=12 if phrase in [0,2,4,6] or v>=4 else 0
                if j<8 and v%2==1:continue
                if 24<=j<28 and v>4:continue
                add(echo,b+v*.25+.008*(v%2),brass(keys[step]+octave),.43*math.cos(5.48*v),.181 if v%2==0 else .108)
        else:
            for s,k in [(0,69),(3,74),(6,78),(10,74),(14,76)]:
                add(echo,b+.125*s,keyhit(k),.1,.216)
    # Left/right dotted echo, diffuse reverb and kick sidechain.
    q=time(1.93)
    for ch in range(2):
        imp=noise(q,349.,6036.)*env(q,.236,.033)
        imp*=.183/np.sqrt(np.sum(imp**2))
        r=fftconvolve(echo[:,ch],imp)
        music[:,ch]+=echo[:,ch]+r[:size]
        music[:len(r)-size,ch]+=r[size:]
        for step in range(1,5):
            d=int(SR*(.375*step+.013*ch))
            music[:,ch]+=np.roll(echo[:,(step+ch)%2],d)*(.367**step)
    t=np.remainder(np.arange(size,dtype=np.float32)/SR,B)
    sidechain=(.98-.455*np.exp(-t*14.5))[:,None]
    combined=music*sidechain+low*sidechain+kit
    for ch in range(2):
        combined[:,ch]=sosfilt(butter(2,31.,btype='highpass',fs=SR,output='sos'),combined[:,ch])
    radio=np.tanh(combined*1.028)
    print('SIGNAL / Late Light, bars',bars,'s',size/SR,'rms',np.sqrt(np.mean(radio**2)))
    save('radio/late_light',radio,level=.885,ogg=True)
if __name__=='__main__':
    drums()
    lines()
