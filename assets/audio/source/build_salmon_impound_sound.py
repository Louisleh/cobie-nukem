"""A sprung clamp catches a rubber ball. Synthesized locally, no samples."""
import math
import sys

sys.dont_write_bytecode = True
from generate_production_sfx import _render


def catch(t, rng):
    latch = math.exp(-46*t) * (.38*math.sin(math.tau*225*t) + .32*rng.uniform(-1,1))
    u = min(1., max(0., (t-.038)/.185))
    phase = math.tau*.185*(630*u+605*u*u-423*u**3)
    squeak = math.sin(math.pi*u)**1.4 * (.24*math.sin(phase)+.047*math.sin(2*phase))
    v = max(0., t-.215)
    rebound = .16*math.sin(math.tau*(516+1490*v)*v)*math.exp(-28*v)
    return latch+squeak+rebound


if __name__ == '__main__':
    _render("set_pieces/salmon_facility/ball_grab.wav", .54, catch, 19612)
