"""Recreate Ridgeway's original PCM samples. Python 3 + NumPy, no audio inputs."""
from pathlib import Path
import struct
import numpy as np

ROOT = Path(__file__).resolve().parents[1] / "assets" / "audio"
ROOT.mkdir(parents=True, exist_ok=True)
RATE = 22050
RNG = np.random.default_rng(113042)
TAU = 2 * np.pi


def write(name, raw, loop=True, level=.21):
    """A 'smpl' chunk passes the loop points to Godot without import overrides."""
    x = np.asarray(raw, dtype=np.float64).copy()
    ch = 1 if x.ndim == 1 else x.shape[1]
    x -= x.mean(axis=0)
    x *= min(.95 / abs(x).max(), level / np.sqrt(np.mean(x*x)))
    if not loop:
        fade = np.linspace(0, 1, int(RATE*.003))
        x[:len(fade)] *= fade
        x[-len(fade):] *= fade[::-1]
    pcm = np.clip(np.rint(x*32767), -32767, 32767).astype('<i2').tobytes()
    hdr = struct.pack('<4sIHHIIHH', b'fmt ', 16, 1, ch, RATE, RATE*ch*2, 2*ch, 16)
    if loop:
        hdr += struct.pack('<4sI15I', b'smpl', 60, 0, 0, round(1e9/RATE), 60, 0,
                           0, 0, 1, 0, 0, 0, 0, len(x), 0, 0)
    data = hdr+struct.pack('<4sI', b'data', len(pcm))+pcm
    (ROOT / (name + '.wav')).write_bytes(struct.pack('<4sI4s', b'RIFF', len(data)+4, b'WAVE')+data)


def time(seconds):
    return np.arange(round(seconds*RATE)) / RATE


def noise(t, hz, width):
    """Band noise calculated on the loop's FFT grid. No discontinuity at wrap."""
    f = np.fft.rfftfreq(len(t), 1/RATE)
    h = np.exp(-.5*((f-hz)/width)**2) * (1-np.exp(-(f/28)**2))
    x = np.fft.irfft(np.fft.rfft(RNG.normal(size=len(t)))*h, n=len(t))
    return x / x.std()


def roughness(t, intensity, gap, falloff, hz, width):
    pulses = (RNG.random(len(t)) < 1/(RATE*gap)) * RNG.random(len(t))
    decay = np.exp(-t/falloff)
    events = np.fft.irfft(np.fft.rfft(pulses)*np.fft.rfft(decay), n=len(t))
    return intensity*events*noise(t,hz,width)


def envelope(t, start, attack, decay):
    s = np.maximum(0, t-start)
    return (1-np.exp(-s/attack)) * np.exp(-s/decay)


# Relative combustion strength of each cylinder over the 720° cycle, harmonic
# colour, intake resonance, irregularity. Each entry follows the garage order.
MOTORS = [
    ([1, .83, .95, .87], 1.05, 600, .018),
    ([.96, .92, 1, .95, .92], .86, 505, .013),
    ([1, .44, .49, 1, .39, 1, .96, .44], .78, 440, .025),
    ([1, .64, .96, .69, .94, .65], 1.2, 905, .016),
    ([1, .62, .91, .83, 1, .69, .90, .64, .97, .68], 1.32, 1070, .012),
    ([1, .51, .93, .60, .97, .67, .97, .62, .98, .51, .93, .60], 1.52, 1460, .011),
    ([1, .59, 1, .65], 1.12, 665, .055),
    ([1, .90, .75, 1, .94, .72], .83, 515, .018),
    ([.98, .49, .36, .95, .32, 1, 1, .42], .72, 340, .034),
    ([.92, 1, .84, .89], .96, 465, .038),
]


def motor(index, rpm):
    cylinders, timbre, air, ragged = MOTORS[index]
    t = time(1.2)
    n = len(t)
    cycles = int(round(1.2*rpm/120))
    fire = cycles * len(cylinders)
    phase = np.arange(fire)
    power = np.take(cylinders, phase, mode='wrap')*RNG.normal(1, .06, fire)
    # Simulate slightly unequal pipe lengths and variations in crank speed.
    phase = phase + (phase%2-.5)*ragged + RNG.normal(0, .009, fire)
    k = np.rint(phase*n/fire).astype(int)%n
    pulses = np.zeros(n)
    pulses[k] = power
    rev = rpm/7200
    f = np.fft.rfftfreq(n, 1/RATE)
    fc = 108*timbre + rev*330
    # An exhaust body resonance plus pipe reflections and a higher intake formant.
    shape = (.82/(1+(f/fc)**1.30) + .46*np.exp(-((f-112*timbre)/65)**2)
             + (.08+.11*rev)*np.exp(-((f-air)/(.32*air))**2)
             + .065*np.exp(-((f-1860*timbre)/730)**2))
    shape *= (1-np.exp(-(f/35)**2))/(1+(f/(3300+rev*1700))**5)
    shape *= (1+.25*np.exp(-1j*TAU*f*.0036/timbre)).real
    exhaust = np.fft.irfft(np.fft.rfft(pulses)*shape, n=n)
    exhaust /= exhaust.std()
    combustion = np.fft.irfft(np.fft.rfft(pulses)*np.fft.rfft(np.exp(-t/.0045)), n=n)
    hiss = (.13*noise(t, 380, 220)+.055*noise(t, 2130, 1260))*combustion/combustion.mean()
    crank = .20*np.sin(TAU*t*rpm/60)+.13*np.sin(TAU*t*rpm/30)
    x = np.tanh(.76*exhaust + crank + hiss)
    write(f'motor_{index}_{rpm}', x, level=.32)


def road():
    t = time(3)
    for name, low, high, gap, bump in [
        ('asphalt', 115, 1230, .130, .08), ('concrete', 155, 620, .210, .35),
        ('dirt', 215, 720, .042, .60), ('gravel', 310, 2550, .015, 1.25),
        ('grass', 155, 3390, .026, .50), ('sand', 345, 1650, .050, .38),
        ('wet', 565, 4600, .011, .82)]:
        x = .70*noise(t, low, .48*low)+.30*noise(t, high, .43*high)
        x += roughness(t, bump, gap, .022, high, .55*high)
        if name == 'concrete':
            x += .9*noise(t,86,34)*np.exp(-(t%.25)*80)
        if name == 'grass':
            x *= 1+.2*np.sin(TAU*t*14)+.13*np.sin(TAU*t*19)
        write(name, x)
    write('wind', (noise(t,100,65)+.28*noise(t,725,400)+.08*noise(t,2340,1300))
          *(1+.075*np.sin(TAU*t*3)+.065*np.sin(TAU*t*5)))
    write('skid', (.54*np.sin(TAU*(t*980+.42*np.sin(TAU*t*11)))+
                   .32*np.sin(TAU*(t*1160+.47*np.sin(TAU*t*17)))+
                   noise(t,1145,216)+.50*noise(t,3100,1300)))
    write('scrub', .88*noise(t,610,255)+roughness(t,1.3,.009,.012,2540,920))
    write('intake', .78*noise(t,460,136)+.6*noise(t,1000,280)+.20*noise(t,1520,500))
    write('spool', .15*np.sin(TAU*1430*t)+.09*np.sin(TAU*2600*t)+noise(t,1580,310))


def ambience():
    def chirp(t, start, pitch, length):
        s = np.maximum(0, t-start)
        phase = TAU*(pitch*s+(pitch*.2/length)*s*s+.83*np.sin(TAU*s*17))
        return np.sin(phase)*np.sin(np.clip(s/length,0,1)*np.pi)**2
    for region in ['coast', 'ridge', 'mesa', 'valley', 'rain']:
        t = time(6)
        stereo = []
        for channel in (0, 1):
            gust = 1+.29*np.sin(TAU*t/3+.26*channel)+.21*np.sin(TAU*t/6)
            if region == 'coast':
                x = (.80*noise(t, 138, 75)+.58*noise(t, 1560, 840)) * gust**2
                x += (2-channel)*chirp(t, 3.4, 1030, .58)
            elif region == 'ridge':
                x = (.65*noise(t, 77, 44)+.19*noise(t, 552, 210)+.13*noise(t, 840, 42))*gust
            elif region == 'mesa':
                x = .64*noise(t, 168, 84) + (.35+.20*np.sin(TAU*t*12))*noise(t, 4360, 120)*gust
            elif region == 'valley':
                x = .72*noise(t, 560, 355)*gust+.15*noise(t, 2830, 1340)
                for k in range(3):
                    x += (channel+1)*chirp(t,1.28+.24*k,2100+160*k,.19)
                    x += (2-channel)*chirp(t,4.62+.17*k,3100-150*k,.13)
            else:
                x = .8*noise(t, 2220, 1050)+.60*noise(t, 295, 168)
                x += roughness(t,1.9,.009,.004,1150,420)
            stereo.append(x)
        write(region, np.stack(stereo,axis=1))


def effects():
    t = time(1)
    for name, notes in [('horn', (393,495)), ('beep',(352,441))]:
        body = sum(np.sin(TAU*t*f)+.42*np.sin(TAU*t*f*2)+.38*np.sin(TAU*t*f*3)
                   for f in notes)
        write(name, np.tanh(body*.80) if name == 'horn' else np.tanh(body*.80)[:int(RATE*.37)],
              loop=name == 'horn', level=.29)
    write('dump', (noise(t,2690,1220)+.43*noise(t,595,295)) *
          envelope(t,.002,.016,.18)*(1+.35*np.sin(TAU*(12*t+21*t*t))),False)
    write('shift', (noise(t,134,70)+.32*noise(t,1500,600))*envelope(t,0,.002,.043)
          +noise(t,76,36)*envelope(t,.068,.003,.06),False)
    write('thud', (noise(t,93,52)+.35*noise(t,421,150))*envelope(t,0,.002,.086),False)
    write('metal', (noise(t,77,37)+.46*noise(t,870,400)+.17*noise(t,2810,1200))
          *envelope(t,.002,.002,.17)+.6*roughness(t,.83,.016,.01,1350,500)*np.exp(-4*t),False)
    write('pop', noise(t,135,48)*envelope(t,.012,.001,.073)
          +noise(t,348,175)*envelope(t,.12,.003,.035),False)
    for name, notes in [('notice',[659,988]), ('best',[659,831,988,1319])]:
        x = sum((np.sin(TAU*t*f)+.16*np.sin(TAU*t*f*2.01)) *
                envelope(t,i*.084,.008,.127) for i,f in enumerate(notes))
        write(name,x,False)
    t = time(4.5)
    x = (noise(t,69,34)+.23*noise(t,204,108))*envelope(t,.001,.042,1.15)
    write('thunder', x+.68*noise(t,102,59)*envelope(t,.96,.04,1.6),False)


if __name__ == '__main__':
    for car in range(10):
        for rate in (900, 1800, 3600, 7200):
            motor(car, rate)
    road()
    ambience()
    effects()
    print('Wrote PCM files to', ROOT)
