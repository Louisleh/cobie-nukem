#!/usr/bin/env python3
"""MUD ON THE SEATS. Original Cobie Nukem theme. 12 bars in G minor at 128 BPM.

Render with Python 3 and NumPy, e.g. python3 build_mud_on_the_seats.py menu.wav
Stereo 32 kHz uncompressed PCM16. Forward loop [0,720000). No outside samples,
MIDI data, fonts, models or recordings. Every oscillator, room and raindrop
comes from this file. All tails and acoustic effects circle back into bar one.
"""
import argparse
from pathlib import Path
import wave
import numpy as np
from numpy import sin, exp, pi, tanh
from numpy.fft import rfft, irfft, rfftfreq

SR = 32000
Q = 60 / 128
STEP = Q / 4
N = round(12 * 16 * STEP * SR)
rng = np.random.default_rng(10607)
rnd = rng.uniform
TAU = 2*pi


def seconds(d):
    return np.arange(round(d*SR))/SR


def phase(f):
    return (TAU/SR)*np.cumsum(f)


def frequency(n):
    return 440 * 2**((n-69)/12)


def gate(t, a, end, rel):
    return (1 - exp(-t/a))*exp(-np.maximum(t-end, 0)/rel)


def spectrum(x, low, high, shape=2):
    h = rfftfreq(len(x), 1/SR)
    curve = (1 + (h/high)**(2*shape))**(-.5)
    if low:
        curve *= (1 + (low/np.maximum(h,.01))**(2*shape))**(-.5)
    return irfft(rfft(x)*curve, n=len(x))


def rms(x):
    return np.mean(x*x)**.5


def noise(t, lo, hi, shape=2):
    s = spectrum(rng.normal(size=len(t)), lo, hi, shape)
    return s / rms(s)


def channel():
    return np.zeros((2, N))


drums, bottom, rhythm, hook, air, room = [channel() for _ in range(6)]
duck = np.ones(N)


def stamp(dest, when, signal, level, pan=0, delay=0.):
    """Equal-power stereo placement, preserving the natural release at wrap."""
    p = round(SR * (when*STEP + delay)) % N
    gain = np.sqrt([[1-pan], [1+pan]]) * level
    signal = signal.copy()
    signal[:18] *= np.linspace(0,1,18)
    signal[-80:] *= np.linspace(1,0,80)
    take = min(len(signal), N-p)
    dest[:, p:p+take] += gain * signal[:take]
    if take < len(signal):
        dest[:, :len(signal)-take] += gain * signal[take:]


def kick(step, level):
    t = seconds(.4)
    body = sin(phase(49 + 103*exp(-t/.022) + 120*exp(-t/.005))+.18)
    skin = .25*noise(t, 1100, 4600)*exp(-t/.006)
    k = tanh(1.68 * body)*exp(-t/.104) + skin
    stamp(drums, step, k, level*.755)
    i = (round(step*STEP*SR)+np.arange(len(t))) % N
    duck[i] = np.minimum(duck[i], 1-.59*exp(-t/.067))


def snare(step, level):
    t = seconds(.46)
    membrane = sin(phase(191 + 125*exp(-t/.015))) + .45*sin(TAU*331*t)
    stick = noise(t, 680, 2400)*exp(-t/.009)
    wire = noise(t, 1950, 12200)*exp(-t/.071)
    s = membrane*exp(-t/.051) + .55*stick + .43*wire
    stamp(drums, step, .76*tanh(s*1.05)+.27*s, level*.438, -.045, .005)
    if level > .6:
        for n, p in enumerate([.52,-.45,.28]):
            slap = noise(t, 730, 5600)*exp(-t/(.028 if n < 2 else .082))
            stamp(drums, step, slap, .077*level, p, [.001,.014,.027][n])


def cymbal(step, length, level, pan):
    t = seconds(length * 7)
    clang = sum(sin(TAU*f*t) for f in [4107,5350,7259,8971,9744,11321])
    shimmer = .93*noise(t, 6200, 14400, 4) + .09*clang
    stamp(drums, step, shimmer*exp(-t/length), level, pan, rnd(.0005,.005))


def tom(step, pitch, p):
    t = seconds(.4)
    f = frequency(pitch)
    hit = sin(phase(f*(1+.55*exp(-t/.034))))
    hit += .32*sin(TAU*f*1.57*t)*exp(-t/.07)
    hit += .30*noise(t, 1300, 4900)*exp(-t/.013)
    stamp(drums, step, tanh(hit*1.24)*exp(-t/.094), .41, p, .005)


def kit():
    for b in range(12):
        a = b*16
        changes = [[0,3,6,10,11],[0,2,6,8,14],[0,3,7,10],[0,6,8,11]]
        k = changes[b%4]
        if b in (8,9): k = [0,6,9]
        if b == 11: k = [0,3,6,8,14]
        for s in k:
            kick(a+s, .96 if s%2 == 0 else .77)
        for s in ([8] if b in (8,9) else [4,12]):
            snare(a+s, .97 if s == 4 else 1.05)
        if b%4 == 0:
            for p in [-.73,.73]:
                cymbal(a, .306, .045, p)
        if b%4 == 2:
            snare(a+7.08, .24)
            snare(a+15.05, .18)
        for s in range(0, 16, 2):
            opened = s in ([6,14] if b%2 else [14])
            cymbal(a+s, .088 if opened else .022, .076 if s%4 else .042, .33)
        for s in (1,3,5,7,9,11,13,15):
            if b in (8,9) or (b<4 and s%4==1): continue
            cymbal(a+s+.094, .017, rnd(.023,.044), -.61)
        if b == 3:
            tom(a+13.08,53,.5)
            tom(a+14,48,.1)
            tom(a+15,43,-.4)
        if b == 7:
            for i in range(4): snare(a+13.5+i*.5, .22+i*.12)
        if b == 11:
            tom(a+9,55,.61)
            tom(a+10,50,-.1)
            tom(a+11,43,-.5)
            snare(a+12.2,.42)
            snare(a+14.52,.31)
            snare(a+15,.54)


# Bass roots, four moving voices and a string hit in each voicing.
chart = [
    (31, [53,58,62,69]), (36, [52,58,62,67]),
    (39, [55,58,62,65]), (38, [54,57,60,65]),
    (31, [53,58,62,69]), (36, [52,58,62,67]),
    (34, [53,58,62,67]), (38, [54,57,60,65]),
    (39, [55,58,62,65]), (41, [53,57,62,67]),
    (36, [52,58,62,67]), (38, [54,57,60,63])
]


def bass(step, pitch, length, velocity=1):
    end = STEP*length
    t = seconds(end+.104)
    f = frequency(pitch)
    phi = phase(f*(1+.045*exp(-t/.018)))
    osc = sin(phi) + .4*sin(phi*2+.25)
    for h in range(3, 17):
        osc += .84/h * sin(h*phi) * exp(-t*(h-2)*1.7)
    snap = sin(phi*3.01)*exp(-t/.042)
    signal = tanh(1.42*osc+.32*snap)*gate(t,.002,end,.018)*exp(-t*.85)
    stamp(bottom, step, signal, .35*velocity)


def strings(step, pitch, duration, level, pan, bend=0, lag=0):
    """Partials of a steel string at a short bridge pickup, into an overdriven amp."""
    end = STEP*duration
    t = seconds(end+.245)
    f = frequency(pitch+rnd(-.06,.06))
    slide = bend*exp(-t/.038) + .09*exp(-t/.025)
    vibrato = .095*sin(TAU*t*5.8)*np.clip((t-.11)*8,0,1)
    phi = phase(f*2**((slide+vibrato)/12))
    strike = rnd(.185,.24)
    s = t*0
    for h in range(1, min(24, int(11600/f))):
        part = sin(pi*h*strike) * sin(pi*h*.22) / h**.95
        s += part*sin(h*(1+.000038*h*h)*phi)*exp(-t*(1.15+h*.71))
    s += .06*noise(t, 1800, 5400)*exp(-t/.009)
    s = tanh(s*3.8)*gate(t,.001,end,.031)
    s = spectrum(s,130,4200,3)
    stamp(rhythm, step, s, level, pan, lag)


def keys(step, notes, length, level):
    t = seconds(length*STEP+.62)
    for i,n in enumerate(notes):
        f = frequency(n+rnd(-.035,.035))
        p = TAU*f*t
        tine = sin(p + (1.22*exp(-t*4.4)+.24)*sin(2*p+.13))
        tine += .18*sin(p*2.004)*exp(-t*1.7)
        trem = 1 + .11*sin(TAU*4.3*t+.7*i)
        tone = tine*trem*gate(t,.015,STEP*length,.12)*exp(-t*.82)
        stamp(rhythm, step, tone, level, [-.39,.45,-.7,.77][i], i*.005)


def backing():
    for b,(root, notes) in enumerate(chart):
        a = b*16
        up = chart[(b+1)%12][0]
        pattern = [(0,0,2.32),(3,12,.79),(5,0,.63),(6,0,1.3),(8,7,1.29),
                   (10,12,.75),(11,0,1.64),(14,7,.66),(15,up-root-1,.84)]
        if b%2:
            pattern = [(0,0,1.61),(2,0,.88),(4,12,.79),(6,0,1.51),
                       (8,0,2.51),(11,7,.85),(13,12,.59),(14,10,1.35)]
        if b in (3,7,11):
            pattern = [(0,0,2.62),(3,7,.7),(5,12,.7),(6,0,1.7),(8,0,2.8),
                       (11,12,.9),(14,-4,.77),(15,-6,.76)]
        if b in (8,9):
            pattern = [(0,0,5),(6,7,1.5),(9,0,3.15),(13,7,.76),(14,12,1.32)]
        for s,delta,length in pattern:
            bass(a+s, root+delta,length,.87 if s%2 else 1)
        keys(a, notes, 8.5 if b<8 else 12,.061 if b<8 else .072)
        if b<8 or b==10:
            keys(a+10, notes, 2.6, .052)
            for s,d in [(2,.91),(7,.56),(10,1.21),(13,.62)]:
                for j,n in enumerate(notes[:3]):
                    strings(a+s+.06, n,d,.065 if s!=10 else .082,-.74,0,j*.009)
        if b in (8,9):
            for j,n in enumerate(notes):
                strings(a, n, 6.6, .055, -.65, -.28, j*.018)
                strings(a+6, n, 2.4, .043, .72, -.41, .071-j*.012)
                strings(a+10, n+12, 3.72, .034, -.51, -.34, j*.024)
        # A lower answering guitar in the gap left by the whistle.
        for s,d,delta in [(0,1.84,12),(3,.6,19),(6,1.25,24)]:
            if b not in (8,9):
                strings(a+s,root+delta,d,.103,.53,-.8 if not s else 0,.005)


def sing(step,pitch,length,bend=0,level=1):
    """Three hand-detuned reeds driving a soft brass filter envelope."""
    end = length*STEP
    t = seconds(end+.26)
    vib = .118*sin(TAU*t*5.46) * np.clip((t-.095)*7,0,1)
    attack = (bend-.16)*exp(-t/.029)
    p = phase(frequency(pitch)*2**((attack+vib)/12))
    for i,(ratio,pan) in enumerate([(.996,-.79),(1.004,.79),(1.,0)]):
        ph = p*ratio + .41*i
        s = sin(ph)
        for h,v in enumerate([.49,.31,.245,.145,.12,.068,.039,.02],2):
            color = .45 + .9*exp(-t*(h-1)*1.05)
            s += v*sin(h*ph+.07*h)*color
        s = tanh(1.15*s)*gate(t,.006,end,.039)*exp(-t*.84)
        stamp(hook,step,s,.105*level,pan)
    if length>1.7:
        strings(step,pitch-12,length*.91,.075,-.42,bend,.012)


def melody():
    # Sixteenth-note grid. A bent two-syllable call, then space for guitar.
    first = [(0,67,1.65,-2),(2,70,.8,0),(3,74,3.55,-.65),(7,72,.76,0),
             (8,70,1.4,0),(10,67,2.6,-.65),(14,65,.85,0),(15,67,.74,0)]
    changes = [
        first,
        [(2,64,2.52,-1),(5,67,.68,0),(6,70,2.65,-.5)],
        first[:4]+[(8,70,2.41,0),(11,67,.75,0),(12,65,2.65,-.4)],
        [(0,66,1.72,-1),(3,69,.73,0),(4,72,1.12,0),(6,69,4.21,-1)],
        first,
        [(2,64,2.52,-1),(5,67,.68,0),(6,70,1.59,-.5),(8,72,1.52,0),(10,76,2.25,-1)],
        [(0,77,3.58,-2),(4,74,1.5,0),(6,70,2.88,-1),(10,67,1.5,0),(12,65,2.15,0)],
        [(0,66,1.52,-1),(3,69,.73,0),(4,72,1.12,0),(6,74,5.16,-1.3)],
        [(0,70,6,-.6),(7,74,.72,0),(8,77,2.71,-.8),(11,74,.83,0),(12,70,2.43,0)],
        [(0,69,5,-1),(6,72,1.26,0),(8,74,2.61,-1),(11,72,.73,0),(12,69,2.48,0)],
        [(0,67,2.1,-1),(3,64,1,0),(6,67,1.4,0),(8,70,1.65,-1),(11,72,3.6,-1)],
        [(0,69,2.38,-1),(3,66,2.26,0),(6,62,4.4,-.4)]
    ]
    for b,line in enumerate(changes):
        for s,n,d,bend in line:
            sing(b*16+s,n,d,bend,.95 if d>1 else .84)
    for b,line in [
        (1,[(9,55,.63),(10,58,1.72),(12,60,.74),(13,62,2.45)]),
        (3,[(10,62,1.4),(12,60,.7),(13,57,.8),(14,54,1.31)]),
        (5,[(12,72,.83),(13,70,.83),(14,67,1.81)]),
        (7,[(12,62,.75),(13,66,.84),(14,69,1.73)]),
        (11,[(10,50,1.4),(12,54,.8),(13,57,.8),(14,62,1.48)])]:
        for s,n,d in line:
            strings(b*16+s,n,d,.181,.32,-1.58 if d>1 else -.12)

def weather():
    t = seconds(N/SR)
    for i in (0,1):
        air[i] = (.005*noise(t,250,4200) + .003*noise(t,1100,10300))
        air[i] *= 1 + .44*sin(TAU*t*3/(N/SR)+i*.8)
    # A little more wind over the stand as the kit falls back for the bridge.
    air[:] *= 1.12 + 1.44*exp(-((t-15.36)/1.39)**2)
    for _ in range(460):
        t = seconds(.098)
        plink = sin(phase(rnd(600,4400)*(1-.22*exp(-t/.005))))*exp(-t/.008)
        stamp(air, rnd(0,192), plink, rnd(.004,.042),rnd(-1.,1.))


def send(source, decay, wet, start):
    t = seconds(decay)
    for i in (0, 1):
        ir = noise(t, 310, 5700)*exp(-t*6.4/decay)
        ir = np.roll(np.pad(ir, (0,N-len(t))), round((start+.004*i)*SR))
        ir *= wet / np.linalg.norm(ir)
        room[i] += irfft(rfft(source[i]*.7+source[1-i]*.3)*rfft(ir))


def master():
    kit()
    backing()
    melody()
    weather()
    send(drums,.54,.15,.011)
    send(rhythm,1.43,.32,.013)
    send(hook,1.92,.245,.028)
    for i in (0,1):
        slap = spectrum(hook[1-i],360,3750)
        for j in range(1,4):
            room[i] += np.roll(slap,round(STEP*SR*(3+i*1.5)*j)) * .227**j
    mix = drums + bottom*duck + (rhythm+hook+room)*duck**.23 + air
    for i in (0,1):
        mix[i] = spectrum(mix[i],30,13200,3)
    mix = tanh(mix*1.08)
    mix *= 10**(-3.25/20) / np.max(np.abs(mix))
    # Rotate the loop by 1.1875 ms to land a standalone start near a stereo zero.
    # Do not fade the tail or truncate echoes at the bar line.
    return np.roll(mix,38,axis=1)


def write(path):
    signal = master()
    pcm = np.rint(signal.T * 32767).astype('<i2')
    with wave.open(str(path), 'wb') as out:
        out.setparams((2,2,SR,N,'NONE','PCM'))
        out.writeframes(pcm.tobytes())
    with wave.open(str(path), 'rb') as reader:
        data = np.frombuffer(reader.readframes(N),'<i2').reshape(-1,2)/32768.
        print(reader.getparams())
    peak = np.max(np.abs(data))
    def db(x):
        return round(20*np.log10(x),2)
    print('Peak dBFS',db(peak), 'RMS dBFS',db(rms(data)), 'L/R correlation',np.corrcoef(data.T)[0,1])
    print('Max DC',abs(data.mean(axis=0)).max(), 'Seam jump',abs(data[0]-data[-1]),
          '95% absolute adjacent step',np.percentile(abs(np.diff(data,axis=0)),95,axis=0))
    print('Bars dBFS',[float(db(rms(s))) for s in np.split(data,12)])
    assert data.shape==(N,2) and peak<.89
    assert np.max(abs(data[0]-data[-1]))<.025 and np.max(abs(data.mean(axis=0)))<.001


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output',type=Path)
    write(parser.parse_args().output)
