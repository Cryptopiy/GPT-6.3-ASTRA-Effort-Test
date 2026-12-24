"""LINEFALL original motor and foley library. 100% synthetic oscillators,
combustion pulse trains and filtered noise. No source audio files required.
Run from a Python environment with numpy, scipy and ffmpeg (libvorbis)."""
from pathlib import Path
import subprocess, wave, re, math
import numpy as np
from scipy.signal import butter, sosfilt
from scipy.ndimage import gaussian_filter1d
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'audio'
SR=32000
T=np.pi*2
R=np.random.default_rng(6277531)
def time(s,sr=SR):return np.arange(int(sr*s),dtype=np.float64)/sr
def normalize(y):
    y-=y.mean(axis=0)
    return y/max(1e-7,np.sqrt(np.mean(y*y)))
def white(t):return R.normal(0,1,len(t))
def noise(t,lo,hi,sr=SR):
    f=np.fft.rfftfreq(len(t),1./sr)
    mag=np.exp(-.5*(f/hi)**4)*np.sqrt(1.-np.exp(-(.86*f/lo)**4))
    return normalize(np.fft.irfft(np.fft.rfft(white(t))*mag,n=len(t)))
def filter_band(x,lo,hi):
    return normalize(sosfilt(butter(3,[lo,hi],'bandpass',fs=SR,output='sos'),x))
def sine(t,hz,phi=0):
    return np.sin(T*hz*t+phi)
def osc(freq,sr=SR):
    return np.sin(np.cumsum(freq)*(T/sr))
def bell(t,freq,spread=.03):
    return sine(t,freq)+.34*sine(t,2.031*freq)*np.exp(-6.*t)+.19*sine(t,3.117*freq,.231)*np.exp(-9.*t)
def env(t,fall=.1,rise=.004):
    return (1-np.exp(-t/rise))*np.exp(-t/fall)
def note(x,start,y,gain=1.,sr=SR,loop=False):
    begin=int(start*sr)
    if begin<0:begin+=len(x)
    if loop:begin%=len(x)
    if begin>=len(x):return
    n=min(len(y),len(x)-begin)
    x[begin:begin+n]+=y[:n]*gain
    if loop and n<len(y):x[:len(y)-n]+=y[n:]*gain
def saturate(x):return np.tanh(x*.942)
def save(path,y,sr=SR,one=False,level=.78,ogg=False):
    p=OUT/path
    p.parent.mkdir(exist_ok=True,parents=True)
    if one:
        edge=int(.0045*sr)
        a=np.linspace(0.,1.,edge)
        if y.ndim>1:a=a[:,None]
        y[:edge]*=a;y[-edge:]*=1-a
    if y.ndim==1:y=y[:,None]
    assert np.isfinite(y).all() and np.abs(y).max()>1e-5
    y=(level/np.abs(y).max())*y
    data=np.rint(32767.*y).astype('<i2').tobytes()
    if ogg:
        args=['ffmpeg','-loglevel','error','-y','-f','s16le','-ar',str(sr),'-ac',str(y.shape[1]),'-i','-','-c:a','libvorbis','-q:a','6','-map_metadata','-1','-fflags','+bitexact','-flags:a','+bitexact',str(p)+'.ogg']
        subprocess.run(args,input=data,check=True)
    else:
        with wave.open(str(p)+'.wav','wb') as f:
            f.setparams((y.shape[1],2,sr,0,'NONE',''))
            f.writeframes(data)
def engine(model,n,colour,shape,power):
    # Integer cycles per loop for the crank, cams and all deterministic side bands.
    # The alternating exhaust paths give the V8 low sub-orders and a split bark.
    for track,rpm in enumerate([960.,3240.,6360.,3360.]):
        idle=track==0;off=track==3;high=track==2
        duration=2.
        t=time(duration)
        ncycles=round(duration*rpm/120.)
        span=SR*duration/ncycles
        impulses=np.zeros(len(t));induction=np.zeros(len(t))
        bank_amp={4:[1.,.76,.873,.91],6:[1.,.72,.92,.81,.98,.84],8:[1.,.72,.71,1.05,.82,1.,1.04,.68],10:[1.,.87,.962,.844,1.08,.77,.86,.789,.924,.846]}[n]
        clock={4:[0,-.048,.018,.037],6:[.002,.024,.017,-.011,.048,.013],8:[0,-.141,.109,.025,-.068,-.076,.061,.138],10:[0,.037,-.023,.018,-.026,.014,.032,.005,.041,-.014]}[n]
        spacing=span/n
        for i in range(ncycles):
            swing=math.sin(2*math.pi*i*3/ncycles)*.025+math.sin(2*math.pi*i*7/ncycles)*.013
            for j in range(n):
                phase=(i*n+j+clock[j]*(1.16 if idle else .72)+swing*(2.7 if idle else .56))
                phase+=R.normal(0,.013 if idle else .005)
                bank=bank_amp[j]
                shot=round(phase*spacing)%len(t)
                amp=bank*R.uniform(.84,.98)*(1.+.077*math.sin(shape*5+j*.77))
                impulses[shot]+=amp
                impulses[(shot+round((.00135+.00068*shape)*SR))%len(t)]-=amp*(.073 if idle else .33)
                induction[(shot+round(spacing*(1.604+.059*j)))%len(t)]+=R.uniform(.75,1.02)
        freq=np.fft.rfftfreq(len(t),1/SR)
        def resonance(f,b,g):return g/np.sqrt(1+((freq-f)/b)**2)
        def system(signal,centres,ceiling,highpass):
            H=np.zeros_like(freq)
            for f,b,g in centres:H+=resonance(f*colour,b,g)
            H*=1./np.sqrt(1+(freq/ceiling)**6)
            H*=1.-np.exp(-(freq/highpass)**4)
            return normalize(np.fft.irfft(np.fft.rfft(signal)*H))
        f0=rpm*n/120.
        low=system(impulses,[(97,47,1.43),(194,57,.89),(314+21*shape,63,.41),(526,64,.214)],515+286*colour,34.)
        top=system(impulses,[(415+65*shape,177,.756),(935,99,1.143),(1480+157*shape,214,.569),(2442,223,.249),(3590,450,.137)],2800+1111*colour,197.)
        air=system(induction,[(453,149,.72),(737,123,.61),(1691,198,.42),(2038,372,.28)],2587.,219.)
        rasp=noise(t,541.*colour,3647.*colour)*(.63+.233*air+.194*low)
        crank=np.sin(T*rpm/60.*t+.83)*.281+np.sin(T*rpm/120.*t)*.137
        v=1.+.08*np.tanh(noise(t,1,5))+.032*sine(t,6.)
        x=low+crank+top*[.153,.421,.735,.215][track]+air*[.127,.268,.506,.122][track]
        x+=.135*noise(t,41,211)+rasp*[.173,.239,.34,.153][track]
        x=saturate(x*v*[.743,.794,1.037,.719][track])
        x+=.171*system(impulses,[(79.,25.,.628),(141.,53.,1.0),(236.,113.,.68)],436.,30.)
        x+=.017*noise(t,3828.,6240.)+.032*noise(t,177.,361.)
        if idle:x*=.971+.071*sine(t,2.,.47)+.053*sine(t,3.5)
        if off:
            x*=.969+.075*sine(t,5.5,.791)
            x+=noise(t,138.,623.)*.123
        # Unequal length exhaust resonator. The fractional delay wraps with the wave.
        x=x+.178*np.roll(x,int(SR*(.0175+.0031*shape)))-.073*np.roll(x,int(SR*.0067))
        x=normalize(x)
        save('motors/'+model+str(track),saturate(x*.636),level=.625 if not off else .517)
    print('Motor',model,n,colour,'hp',round(power*1.341))
def motors():
    def field(n):return re.search(r'^'+n+r' = (.+)$',content,re.M)[1].strip('"')
    for j,p in enumerate(sorted((ROOT/'data'/'cars').glob('*.tres'))):
        content=p.read_text(encoding='utf8')
        engine(field('model'),int(field('cylinders')),float(field('timbre')),float(j+1)/10,float(field('kw')))

def loops():
    t=time(3.)
    def store(k,y,vol=.674):save('loops/'+k,saturate(normalize(y)*.519),level=vol)
    h=0.
    for f,v in [(370,.931),(466.333,.69),(555,.329)]:
        h+=v*(sine(t,f)+.39*sine(t,2*f+.333)+.134*sine(t,3*f)+.097*sine(t,5*f))
    store('horn',h*(.933+.04*sine(t,13.)),.622)
    flutter=np.sin(t*T*6.333)
    store('compressor',.358*noise(t,4431,7600)+.345*noise(t,1122,5241)+.432*sine(t,2547.,.875*flutter+.83*noise(t,1,12))+.136*sine(t,4983.,.543*flutter))
    store('gear',.478*sine(t,1160.,.441*flutter)+.257*sine(t,1740.,.319*flutter)+.167*sine(t,581.)+.37*noise(t,349,1343))
    store('rush',noise(t,44,340)+.354*noise(t,366,1189)+.233*noise(t,811,4781)+.174*noise(t,1904,9102))
    store('skid',.42*noise(t,558,967)+.21*noise(t,1100,3244)+.149*noise(t,3926,7431)+.48*sine(t,942.,noise(t,5,66)*1.34)+.189*sine(t,1730.,noise(t,9,84)*.97)+.147*sine(t,3011.,noise(t,7,77)))
    store('grind',.531*noise(t,88,487)+.349*noise(t,337,2439)+.263*noise(t,2442,5443)+.24*sine(t,559.,noise(t,5,89)*1.234))
    store('spray',noise(t,462,2409)+.514*noise(t,2428,9357)+.256*noise(t,66,218))
    store('burn',noise(t,58,204)+.283*noise(t,256,1348)+.326*noise(t,1437,4956)*np.maximum(0.,noise(t,2,204))**2)
    store('reverse',noise(t,229,1211)*.433+sine(t,371,.265*flutter)+.421*sine(t,741.,.421*flutter)+.198*sine(t,1113.,.51*flutter))
    store('passby',sine(t,109.)+.591*sine(t,218)+.413*sine(t,327)+.221*sine(t,491)+.572*noise(t,96,310)+.493*noise(t,312,2775))
    store('tape',(.431+.289*sine(t,8.))*noise(t,158,3612)+.246*sine(t,642.,11.7*flutter)+.19*sine(t,382.,4.37*sine(t,26.)))
    store('rattle',noise(t,161,731)*(.43+.387*np.maximum(.0,sine(t,20.,noise(t,2,15)*.83)))+.789*noise(t,678,2485)*np.maximum(0,noise(t,5,62)))
    for k,(low,mid,high,pulses,crackle) in enumerate([
        (278,1097,3255,7,.035),(158,787,2385,24,.067),(163,438,2315,206,.69),
        (238,1187,4587,447,.926),(108,726,6564,141,.336),(163,492,1689,55,.21),(263,2322,7811,526,.13)]):
        y=noise(t,59,low)+.492*noise(t,low,mid)+(.256 if k!=6 else .76)*noise(t,mid,high)
        if k==0:y+=.1*sine(t,227.,.633*sine(t,6.333))
        if k==1:y+=.147*sine(t,131.,.714*flutter)+.308*(np.maximum(0.,sine(t,2.333))**54)*noise(t,42,611)
        q=time(.062)
        for j in range(pulses):
            fw=R.uniform(.31,.92)
            y0=env(q,R.uniform(.005,.016),.0005)*(noise(q,mid*.455,high)*1.243+sine(q,low*fw)*.529)
            note(y,R.uniform(.0,3.),y0,6.14*crackle*R.uniform(.33,1.),loop=True)
        store('road'+str(k),y)
    # Stochastic rain sheet with individual drops on glass and bodywork.
    t=time(6.)
    y=.443*noise(t,112,1265)+.43*noise(t,1774,8199)+.129*noise(t,7323,13535)
    q=time(.076)
    for j in range(813):
        f=R.uniform(224.,4624.)
        a=R.uniform(.064,2.291)
        tap=env(q,R.uniform(.0024,.0141),.0006)*(white(q)+.194*osc(f*(1.+q*12.5)))
        note(y,R.uniform(0.,6.),tap,a,loop=True)
    store('rain',y)
def events():
    def hit(k,t,y,vol=.87):
        save('foley/'+k,np.tanh(.58*y/np.std(y)),one=True,level=vol)
    t=time(.53)
    hit('shift',t,env(t,.062,.002)*(noise(t,92,233)*1.29+noise(t,864,2565)*.332)+.193*env(t,.026,.0008)*noise(t,3207,8143)+np.roll(env(t,.095,.0017)*noise(t,59,312),int(SR*.051))*.578)
    t=time(.813)
    hit('valve',t,env(t,.176,.013)*(noise(t,1168,5784)+.513*noise(t,2582,8876)+.327*sine(t,2845,-927.*np.exp(1.7*t)))*(.773+.277*sine(t,29.,-48.*t**2)))
    hit('landing',t,env(t,.116,.002)*(noise(t,37,143)+.247*noise(t,284,1612)+.566*osc(46+145*np.exp(-t*19)))+.261*env(t,.218,.021)*noise(t,76,333))
    hit('pop',t,env(t,.065,.001)*(.53*white(t)+noise(t,72,215)+.49*noise(t,189,1144))+.3*env(t,.121,.014)*noise(t,44,259))
    t=time(1.435)
    for k in range(3):
        y=env(t,.115,.001)*(noise(t,48.,153)*1.336+.457*noise(t,127.,643)+.262*noise(t,878.,3769))
        for j in range(24+6*k):
            f=R.uniform(89,1490)
            d=R.uniform(.034,.203)
            x=time(.687)
            clang=env(x,d,.0018)*(osc(f*(1+.221*np.exp(-58.*x)))+.453*noise(x,max(43.,f*.61),f*2.243)+.213*sine(x,f*2.583))
            note(y,.012+R.exponential(.163),clang,R.uniform(.057,.359))
        y+=.141*noise(t,542.,2634.)*env(t,.379,.123)
        hit('metal'+str(k),t,y)
    y=np.zeros(len(t))
    q=time(.47)
    for k in range(118):
        f=R.uniform(1447.,7541.)
        sliver=env(q,R.uniform(.023,.094),.00072)*(sine(q,f)+.473*sine(q,f*1.721)+.294*white(q))
        note(y,R.exponential(.244),sliver,R.uniform(.21,.95))
    hit('glass',t,y*.48+env(t,.093,.003)*noise(t,2321,13382),.63)
    t=time(2.722)
    y=env(t,.347,.012)*(noise(t,32.,226)*1.25+.676*noise(t,198.,1081)+.189*noise(t,1032.,3935))
    y+=env(t,.506,.001)*osc(39.+144.*np.exp(-t*22.))*.616
    for j in range(15):
        q=time(.642)
        note(y,R.exponential(.377),env(q,.112,.002)*noise(q,193.,764.),R.uniform(.17,.784))
    hit('collapse',t,y)
    t=time(6.)
    y=env(t,1.49,.034)*noise(t,23,124)*.841+env(t,.624,.025)*noise(t,219,741)*.278
    for j in range(9):
        q=time(3.3)
        note(y,R.uniform(0.,2.792),env(q,.661,.019)*noise(q,46,272),R.uniform(.16,.77))
    hit('thunder',t,y)
    t=time(.47)
    hit('beep',t,env(t,.426,.014)*(sine(t,358)+.917*sine(t,439)+.314*sine(t,879)+.297*sine(t,719)))
    for name,notes in {'win':[57,64,71,76,81],'find':[76,83,88],'gate':[64,71],'go':[76,88],'tick':[69],'select':[74,81],'focus':[77],'back':[72,64],'click':[96],'bettered':[57,69,73,76,83,85],'repair':[57,69,76,78]}.items():
        t=time(1.66 if len(notes)>2 else (.469 if len(notes)>1 else .18))
        y=np.zeros_like(t)
        for j,n in enumerate(notes):
            step=.095 if len(notes)>2 else .045
            f=440*2**((n-69.)/12.)
            b=bell(t,f)*env(t,.166 if len(notes)>2 else .048,.00249)
            if name=='go':b=sine(t,f)*env(t,.157,.003)
            note(y,j*step,b,.641)
        save('foley/'+name,saturate(y*.87),one=True,level=.571)
    print('Foley and notifications rendered')
def atmosphere():
    for k in range(5):
        t=time(24)
        flow=.83+.227*sine(t,.125)+.125*sine(t,5/24,.83)+.139*noise(t,.151,1.24)
        base=noise(t,61.,276+73*k)*.178+noise(t,78.,419+168*k)*.148
        stereo=[]
        for s in range(2):
            x=noise(t,423.,2656.)*.073+noise(t,2351,6349)*.032
            stereo.append(x+base)
        bus=np.stack(stereo,axis=1)*flow[:,None]
        def near(tempo,y,pan,g=.41):
            note(bus[:,0],tempo,y,g*math.sqrt(1.-pan),loop=True)
            note(bus[:,1],tempo+.00044*(.5-pan),y,g*math.sqrt(pan),loop=True)
        if k==0:
            for j in range(18):
                sec=R.uniform(0.,24.)
                freq=R.uniform(1435.,3274.)
                pan=R.uniform(.05,.95)
                for i in range(R.integers(2,6)):
                    q=time(R.uniform(.099,.228))
                    f=freq*(1.+.146*np.sin(T*3.39*q)+.296*q+R.uniform(-.12,.084))
                    y=osc(f)+.084*osc(f*2.)
                    near(sec,y*np.sin(np.pi*np.arange(len(y))/len(y))**1.399,pan,R.uniform(.097,.38))
                    sec+=R.uniform(.169,.326)
        elif k==1:
            for j in range(4):
                q=time(11.)
                f=R.uniform(196.,479.)*(1.+.013*sine(q,.73)+.001*noise(q,1.,24.))
                y=(osc(f)+noise(q,236.,847.)*.698)*np.sin(np.pi*q/11.)**2
                near(j*5.854,y,R.uniform(.05,.95),.077)
            bus*=1.376
        elif k==2:
            for j in range(9):
                q=time(4.5)
                y=noise(q,366.,3864.)*(.57+.189*sine(q,7./4.5)+.21*sine(q,5./4.5))
                near(R.uniform(.0,24.),y*np.sin(q*np.pi/4.5)**2,R.uniform(.04,.94),.109)
            for j in range(24):
                q=time(.373)
                y=osc(3450.+428.*np.sin(q*134.))*(.1+.86*np.maximum(0.,sine(q,47.1)))**1.45
                near(R.uniform(.0,24.),y*env(q,.109,.016),R.uniform(.03,.97),.229)
        elif k==3:
            for i in range(9):
                q=time(6.)
                h=noise(q,36.,353.)+.298*noise(q,891.,2672.)+.22*noise(q,2116.,7172.)
                near(i*2.666,h*env(q,1.561,.724)*np.sin(q*np.pi/6.)**1.1,R.uniform(.09,.92),1.891)
            for j in range(7):
                q=time(.972)
                y=osc(812.+411.*np.sin(q*2.89)+26.*sine(q,13.837))+.041*noise(q,764.,2334.)
                near(R.uniform(0.,24.),y*env(q,.245,.079),R.uniform(.06,.94),.681)
        else:
            # Night insects with separate rhythms across the stereo field.
            for j in range(5):
                pan=R.uniform(.02,.98)
                base_hz=R.uniform(3493.,5138.)
                q=time(.731)
                chirp=osc(base_hz+29.*sine(q,49.1))*np.maximum(0.,sine(q,R.uniform(17.,31.3)))**1.27
                chirp*=np.maximum(0.,sine(q,4.18))*np.sin(np.pi*q/.731)**1.143
                for i in range(14):
                    near(R.uniform(.0,24.),chirp,pan,R.uniform(.051,.13))
        bus=saturate(normalize(bus)*.411)
        save('ambient/'+['orchard','mountain','canyon','surf','night'][k],bus,level=.633,ogg=True)
    print('five stereo beds')
if __name__=='__main__':
    motors();loops();events();atmosphere()
