"""Instruments and circular mix stages for Cobie's original Blue Hour score.

All instruments start from equations, impulses, and seeded noise. The score
uses MIDI pitch numbers as notation only. No MIDI files or recordings.
"""
import numpy as np
from numpy import exp, pi, sin, tanh
from numpy.fft import irfft, rfft, rfftfreq

RATE = 44_100
TAU = 2.0 * pi


def clock(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def phase(frequency):
    return TAU / RATE * np.cumsum(frequency)


def gate(t, rise, end, release):
    return (1 - exp(-t / rise)) * exp(-np.maximum(0, t - end) / release)


def band(samples, lo, hi, poles=3):
    """Zero-phase band filter. FFT boundaries wrap into the downbeat."""
    f = rfftfreq(len(samples), d=1 / RATE)
    edge = 1 / np.sqrt(1 + (f / hi) ** (2 * poles))
    edge *= 1 - 1 / np.sqrt(1 + (f / lo) ** (2 * poles))
    return irfft(rfft(samples) * edge, n=len(samples))


def noise(rng, t, lo, hi):
    result = band(rng.standard_normal(len(t)), lo, hi)
    return result / max(np.std(result), 0.00001)


def place(channel, start, wave, gain=1):
    """Print an attack and its whole tail onto a circular buffer."""
    offset = round(start * RATE) % len(channel)
    count = min(len(channel) - offset, len(wave))
    channel[offset:offset + count] += wave[:count] * gain
    if count < len(wave):
        channel[:len(wave) - count] += wave[count:] * gain


def room(source, rng, decay, predelay, hi=5_200):
    """Circular convolution with a short, dark, early-reflection room."""
    impulse = np.zeros_like(source)
    t = clock(decay)
    tail = noise(rng, t, 360, hi) * exp(-6.9 * t / decay)
    place(impulse, predelay, tail, .86 / np.linalg.norm(tail))
    for arrival, level in [(0, .34), (.014, -.21), (.023, .13)]:
        impulse[round((predelay + arrival) * RATE)] += level
    return irfft(rfft(source) * rfft(impulse), n=len(source))


def finish(samples, target_rms, peak, circular=True):
    """Match programme levels without sacrificing the attack of each phrase."""
    samples = samples - np.mean(samples)
    samples *= target_rms / max(1e-6, np.std(samples))
    samples = peak * tanh(samples / peak)
    if circular:
        # Avoid an isolated large boundary delta, even on busy cymbal tails.
        # Keep the neighbouring waveform and never fade the loop to silence.
        edge = .5 * (samples[-1] + samples[0])
        weight = np.linspace(1, 0, 12) ** 2
        samples[:12] += (edge - samples[0]) * weight
        samples[-12:] += (edge - samples[-1]) * weight[::-1]
    else:
        samples[:16] *= np.linspace(0, 1, 16)
        samples[-256:] *= np.linspace(1, 0, 256)
    return samples


class Band:
    """Small live band. A step is one sixteenth, not a rendered sample."""

    def __init__(self, bpm, seed, distance):
        self.rng = np.random.default_rng(seed)
        self.step = 15.0 / bpm
        self.distance = distance
        n = round(64 * self.step * RATE)
        self.kit, self.bass, self.chords, self.lead = np.zeros((4, n))

    def play(self, track, step, sound, level, lag=0.0):
        place(track, step * self.step + lag, sound, level)

    def kick(self, at, level=1, note=32):
        t = clock(.45)
        p = phase(hz(note) + 99 * exp(-t * 62) + 25 * exp(-t * 16))
        drum = sin(p) * exp(-t * 13) + .24 * sin(2*p) * exp(-t * 32)
        beater = noise(self.rng, t, 1_100, 5_200) * exp(-t * 195)
        self.play(self.kit, at, tanh(1.8 * drum + .28 * beater), .77 * level)

    def snare(self, at, level=1, rim=False):
        t = clock(.38)
        base = self.rng.uniform(183, 193)
        p = phase(base * (1 + .34 * exp(-t * 76)))
        membrane = sin(p) + .36*sin(1.51*p) - .17*sin(2.21*p)
        strike = noise(self.rng, t, 870, 6_200)
        if rim:
            body = .5 * membrane + .75 * sin(p * 4.92) + .63 * sin(p * 7.04)
            sound = (body + .63 * strike) * exp(-t * 84)
        else:
            body = membrane * exp(-t * 31)
            wires = noise(self.rng, t, 2_400, 12_500) * gate(t, .005, .009, .044)
            sound = body + .43 * wires + .55 * strike * exp(-t * 75)
        self.play(self.kit, at, tanh(1.46 * sound), .57 * level, self.rng.uniform(.003, .008))

    def cymbal(self, at, length, level=1):
        t = clock(length * 6.1)
        wash = noise(self.rng, t, 5_600 if length < .2 else 3_600, 14_100)
        alloy = sum(sin(TAU * f * t) for f in (3891, 4357, 6830, 9304, 11057))
        sound = (.65 * wash + .08 * alloy) * gate(t, .001, .001, length)
        self.play(self.kit, at, sound, .18 * level, self.rng.uniform(-.002, .004))

    def tom(self, at, note, level=1):
        t = clock(.58)
        p = phase(hz(note) * (1 + .39 * exp(-t * 33)))
        skin = sin(p) + .48*sin(1.55*p)*exp(-t * 13)
        mallet = .55*noise(self.rng, t, 700, 3_700)*exp(-t * 92)
        self.play(self.kit, at, tanh(skin + mallet)*exp(-t * 11), level * .64, .003)

    def iron(self, at, note, level=1):
        """Plate strike with a measurable pitch and an uneven metal tail."""
        t = clock(.63)
        f = hz(note)
        plate = np.zeros_like(t)
        for i, ratio in enumerate((1, 1.544, 2.116, 3.018, 4.79, 6.901, 8.224)):
            plate += sin(TAU*f*ratio*t+.21*i)*exp(-t*(8+i*2)) / (1+.26*i)
        rasp = noise(self.rng, t, 1_800, 8_100) * exp(-t * 37)
        self.play(self.kit, at, tanh(plate+.69*rasp), .19*level, .003)

    def intake(self, at, length, level=1):
        """Open the filter on an inhaled cymbal before the next downbeat."""
        t = clock(length * self.step)
        u = t / t[-1]
        rising = noise(self.rng, t, 1_500, 5_700) + u**2*noise(self.rng, t, 5_900, 12_000)
        self.play(self.kit, at-length, rising * u**2 * np.minimum(1, (1-u)*51), .086*level)

    def low(self, at, note, length, level=1, drive=1, slide=0):
        end = length * self.step
        t = clock(end + .105)
        f = hz(note) * 2 ** ((slide * exp(-t * 40)) / 12)
        p = phase(f * (1 + .04*exp(-t * 37)))
        osc = sin(p) + .4*sin(2*p+.16)
        for h in range(3, 11):
            osc += .88/h * sin(h*p) * exp(-t * (h-1) * 3.7)
        tone = tanh(1.43*drive*osc) * gate(t, .002, end, .018) * exp(-t * 1.13)
        self.play(self.bass, at, tone, .39 * level, .002)

    def wire(self, at, note, length, level=1, drive=1, bend=0, lead=False, lag=0):
        """Steel string, bridge pickup and a soft-clipped cabinet."""
        end = length * self.step
        t = clock(end + .18)
        vibrato = .107*sin(TAU*5.6*t) * np.clip((t-.12)*7, 0, 1)
        pitch = note + bend * exp(-t*30) + vibrato + self.rng.uniform(-.046, .046)
        p = phase(hz(pitch))
        strike = self.rng.uniform(.18, .29)
        signal = np.zeros_like(t)
        for h in range(1, min(20, int(11_000 / hz(note)))):
            response = sin(pi*h*strike) * sin(pi*h*.169) / h**.92
            signal += response * sin(h*(1+.000039*h*h)*p) * exp(-t*(1+.63*h))
        pick = noise(self.rng, t, 1_350, 6_600) * exp(-t * 160)
        signal = tanh(drive * (2.91 * signal + .105 * pick))
        signal = band(signal, 96, 4_070) * gate(t, .001, end, .03)
        self.play(self.lead if lead else self.chords, at, signal, .25 * level, lag)

    def crush(self, at, note, length, level=1):
        """Different pick speeds through one saturated amp. The two courses
        create their own intermodulation before the speaker rolls off treble.
        """
        end = length * self.step
        t = clock(end + .134)
        strings = np.zeros_like(t)
        for k, offset in enumerate((0, 7, 12)):
            f = hz(note + offset + self.rng.uniform(-.07, .07))
            p = phase(f * (1+.041*exp(-t*45))) - k * .85
            for h in range(1, 18):
                strings += (sin(p*h + .02*h*h) * sin(pi*h*.198)
                            * exp(-t*(1.56+h*.63)) / h**.9) / (1+.17*k)
        pick = noise(self.rng, t, 920, 5_200)*exp(-t*57)
        amp = tanh(5.21*strings + .84*pick + .16)
        cabinet = band(amp, 120, 3_670, 5) + .36*band(amp, 780, 1_280)
        tone = cabinet * gate(t, .002, end, .018) * exp(-t*2.6)
        self.play(self.chords, at, tone, .45*level, self.rng.uniform(0, .004))

    def bell(self, at, note, length, level=1, color="reed", bend=0, lead=True, lag=0):
        """Muted brass, tines or glass with independent attack and release."""
        end = length * self.step
        t = clock(end + .68)
        drift = .084 * sin(TAU * t * 5.28) * np.clip((t-.093)*6, 0, 1)
        p = phase(hz(note + drift + bend*exp(-t*30)))
        if color == "reed":
            tone = sin(p + .18*sin(2*p)) + .08*sin(2*p)
            for h in range(2, 9):
                tone += .99/h * sin(h*p+h*.14) * exp(-t*(h-1)*1.73)
            sound = tanh(1.19*tone) * gate(t, .007, end, .044) * exp(-t * .95)
        elif color == "brass":
            # A small choir with independent slides into the same note.
            # The upper partials speak slightly behind the low pressure wave.
            sound = np.zeros_like(t)
            for offset, attack in ((0, .004), (-.087, .012), (.081, .017)):
                tone = note + offset + drift + bend*exp(-t*26)
                lip = phase(hz(tone) * (1+.00061*sin(TAU*t*17.6)))
                air = noise(self.rng,t,264,6_300)
                breath = .13*air*exp(-t*39) + .014*air
                body = np.zeros_like(t)
                for h in range(1, 18):
                    horn = .8 + 1.2*exp(-((h*hz(note)-660)/471)**2)
                    body += (horn*sin(h*lip+.05*h*h)*gate(t, attack+h*.0011,end,.041)
                             * exp(-t*h*.23) / h**.83)
                sound += tanh(1.08*body + breath)*gate(t,attack,end,.048)
            sound = band(sound, 65, 3_875)*.43
        elif color == "tines":
            tone = sin(p + (1.6*exp(-t*5)+.24)*sin(p*1.999+.05))
            sound = (tone + .18*sin(p*2.002)) * gate(t, .006, end, .092) * exp(-t*1.94)
        elif color == "glass":
            tone = sin(p) + .30*sin(2.011*p)*exp(-t*3) + .2*sin(4.14*p)*exp(-t*7)
            sound = tone * gate(t, .004, end, .121) * exp(-t*2.6)
        elif color == "pad":
            tone = .47*sin(p*.997) + .49*sin(p*1.004+.12) + .16*sin(p*2.01)
            sound = tone * gate(t, .105, end, .142)
        elif color == "whistle":
            air = .032*noise(self.rng,t,1_200,7_800)
            tone = sin(p) + .1*sin(2*p) + air
            sound = tone * gate(t, .019, end, .065) * exp(-t*1.54)
        else:
            raise ValueError(color)
        self.play(self.lead if lead else self.chords, at, sound, .227 * level, lag)

    def print_mix(self, target):
        # Dip the accompaniment on rhythmic attacks. The lead survives the dip
        # and throws a quiet dotted-eighth reflection into the following rest.
        t = clock(.21)
        follow = np.zeros_like(self.kit)
        follow[:len(t)] = exp(-t * 32)
        follow /= follow.sum()
        response = irfft(rfft(abs(self.kit)) * rfft(follow), n=len(self.kit))
        rhythm = (.89 * self.chords + self.bass) * np.clip(1 - .51*response, .73, 1)
        echo = .18 * np.roll(self.lead, round(self.step * 3 * RATE))
        echo += .067 * np.roll(self.lead, round(self.step * 6 * RATE))
        echo = band(echo, 420, 4_300)
        dry = self.kit + rhythm + self.lead + echo
        reflections = room(self.kit, self.rng, .36, .014) * .13
        reflections += room(self.chords + self.lead + echo, self.rng, self.distance, .029) * .23
        return finish(band(dry + reflections, 21, 13_500), target, .81)
