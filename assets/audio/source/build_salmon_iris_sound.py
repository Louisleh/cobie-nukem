"""Synthesize the Salmon evidence hatch. No source recordings or external samples."""
import math
import sys

sys.dont_write_bytecode = True
from generate_production_sfx import _render


def tone(frequency, t):
    return math.sin(math.tau * frequency * t)


def latch(t, rng):
    return math.exp(-42*t) * (.23*tone(174,t) + .13*tone(461,t) + .14*rng.uniform(-1,1))


def iris():
    filtered = 0.0

    def release(t, rng):
        nonlocal filtered
        # A low worm drive, three staggered catches and a struck bronze stop.
        drive_t = min(1.0, max(0.0, (t-.07)/.84))
        drive = math.sin(math.pi*drive_t)**1.3
        filtered += .13*(rng.uniform(-1,1)-filtered)
        motor = drive*(.15*tone(73+15*drive_t,t) + .048*tone(144,t) + .075*filtered)
        teeth = sum(latch(t-start,rng)*level for start,level in [(0.014,.9),(.28,.46),(.52,.37)] if t>=start)
        age = t-.79
        bell = 0.0
        if age >= 0:
            bell = min(1.0,age/.009)*(.18*tone(370,age)*math.exp(-6*age)
                                     + .075*tone(557,age)*math.exp(-9*age)
                                     + .035*tone(983,age)*math.exp(-13*age))
        tail = min(1.0, max(0.0,(1.58-t)/.06))
        return (motor+teeth+bell)*tail

    _render("set_pieces/salmon_facility/recovery_iris.wav",1.58,release,1711)


if __name__ == "__main__":
    iris()
