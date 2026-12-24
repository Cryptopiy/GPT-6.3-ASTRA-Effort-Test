"""Rebuild three original damage sounds from seeded oscillators and noise."""
import struct
from pathlib import Path
import numpy as np

RATE = 22050
TAU = np.pi * 2.0
RNG = np.random.default_rng(78528)
OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
OUT.mkdir(parents=True, exist_ok=True)


def save(tag, a, loop=False):
    a -= a.mean()
    a = np.tanh(a * (.38 / a.std()))
    if not loop:
        ramp = np.linspace(0, 1, 48)
        a[:48] *= ramp
        a[-48:] *= ramp[::-1]
    data = (a * 28200).astype('<i2').tobytes()
    fmt = struct.pack('<4sIHHIIHH', b'fmt ', 16, 1, 1, RATE, 2*RATE, 2, 16)
    if loop:
        fmt += struct.pack('<4sI15I', b'smpl', 60, 0, 0, round(1e9/RATE), 60,
                           0, 0, 0, 1, 0, 0, 0, 0, len(a)-1, 0, 0)
    raw = fmt + struct.pack('<4sI', b'data', len(data)) + data
    (OUT / ('crash_' + tag + '.wav')).write_bytes(
        struct.pack('<4sI4s', b'RIFF', len(raw)+4, b'WAVE') + raw)


def band(t, center, width):
    freq = np.fft.rfftfreq(len(t), 1/RATE)
    envelope = np.exp(-.5*((freq-center)/width)**2)*(1-np.exp(-(freq/32)**2))
    p = np.fft.irfft(np.fft.rfft(RNG.normal(size=len(t)))*envelope, n=len(t))
    return p / p.std()


def crush():
    # Heavy body flex followed by a series of overlapping panel buckles.
    t = np.arange(int(RATE*1.1))/RATE
    s = np.exp(-10*t)*(1.7*np.sin(TAU*(42*t+.68*(1-np.exp(-120*t)))) + .9*band(t, 96, 64))
    rough = band(t, 900, 620) + .42*band(t, 3400, 2100)
    for onset in [0, .019, .042, .066, .084, .139, .2, .23, .33, .45, .59]:
        u = np.maximum(0, t-onset)
        attack = (1-np.exp(-1700*u))*np.exp(-4.8*onset)
        s += attack * rough * np.exp(-u*RNG.uniform(52, 124))
        for hz in [104, 173, 431, 731]:
            s += .33*attack*np.exp(-u*16)*np.sin(TAU*hz*RNG.uniform(.7, 1.3)*u*(1-.74*u))
    save('crush', s)


def glass():
    t = np.arange(int(1.45*RATE))/RATE
    s = np.exp(-23*t)*band(t, 5400, 2500)
    for onset in RNG.random(208)**2*1.13:
        i = int(onset*RATE)
        u = t[:int(.24*RATE)]
        f = RNG.uniform(1550, 6750)
        v = np.sin(TAU*f*u) + .6*np.sin(TAU*f*1.35*u)
        v *= np.exp(-u*RNG.uniform(23, 99))*(1-np.exp(-4200*u))
        s[i:i+len(u)] += v * RNG.uniform(.05,.65)*np.exp(-2.15*onset)
    save('shatter', s)


def fire():
    # Circular synthesis keeps the low roar and random pops seamless.
    t = np.arange(3*RATE)/RATE
    s = (.69*band(t, 138, 72)+.24*band(t, 415, 270))*(1+.18*np.sin(TAU*t)+.19*np.sin(TAU*t*7/3))
    for n, hz, width, decay, gain in [(210, 1550, 990, 110, .8), (48, 4300, 1850, 355, 1.52)]:
        hits = np.zeros_like(t)
        hits[RNG.integers(0, len(t), size=n)] = RNG.uniform(.08, 1, size=n)
        env = np.fft.irfft(np.fft.rfft(hits)*np.fft.rfft(np.exp(-t*decay)))
        s += gain * env * band(t,hz,width)
    save('fire', s, True)


if __name__ == '__main__':
    crush()
    glass()
    fire()
