"""Original cast iron, quarter-sawn fir, knurled aluminium and painted copper.
Also the clubs' signwriter's board. Uses only Blender's own NumPy and stdlib.
No font, model, external images or OS drawing dependencies.
"""
from pathlib import Path
from struct import pack
from zlib import compress, crc32
import numpy as np

ROOT = Path(__file__).resolve().parents[2] / "assets/textures/bluehour_venue"
TAU = np.pi * 2


def png(name, a):
    """Raw channel bytes, no colour profile. Exports are linear data except the signs."""
    h, w, channels = a.shape
    raw = np.rint(a.clip(0, 255)).astype("uint8")
    def chunk(kind, data):
        return pack(">I", len(data)) + kind + data + pack(">I", crc32(kind + data))
    raw = b"".join(b"\0" + row.tobytes() for row in raw)
    header = pack(">2I5B", w, h, 8, {3: 2, 4: 6}[channels], 0, 0, 0)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
    data += chunk(b"IDAT", compress(raw, 9)) + chunk(b"IEND", b"")
    (ROOT / f"bluehour_{name}.png").write_bytes(data)


def relief():
    rng = np.random.default_rng(1938)
    size = 496
    v, u = np.indices((size, size)) / size

    def grain(x, y):
        # Band-limit a periodic random field. Narrow axes give drawn or rolled grain.
        f = np.fft.fftfreq(size)
        mask = np.exp(-2 * np.pi**2 * ((x*f[None, :])**2 + (y*f[:, None])**2))
        a = np.fft.ifft2(np.fft.fft2(rng.normal(size=u.shape)) * mask).real
        return a / a.std()

    def pack_tile(height, value, roughness):
        dx = np.roll(height, 1, 1) - np.roll(height, -1, 1)
        dy = np.roll(height, 1, 0) - np.roll(height, -1, 0)
        return np.stack([128 + 96*dx, 128 + 96*dy, 150*value, 255*roughness], axis=2)

    def smooth(a):
        a = a.clip(0, 1)
        return a*a*(3-2*a)

    grit = grain(.35, .35)
    water = grain(.9, 18) + .32*grain(.4, 34)
    veil = .48*grain(27, 41) + .27*grain(8, 11) + .12*grain(2.5, 2)
    bead = smooth((grain(1.2, 1.65) - 1.61) * 2)
    pits = smooth((grain(1.1, 1.1) + veil - 1.8)*2)
    scuff = grain(.5, 3.1)
    pitting = grain(1.5, 1.7)
    iron = pack_tile(.38*bead - .46*pits + .065*grit + .073*pitting,
                     1 - .26*pits + .085*veil + .04*grit + .03*water,
                     .48 - .21*bead + .11*pits + .063*scuff - .054*veil)
    # Nonuniform fibres break into tight vessels near small eccentric knots.
    warp = v + .0035*grain(64, 25) + .0009*grain(13, 7)
    knot = 0
    for x, y in [(.18,.39), (.64,.76), (.86,.18)]:
        d = np.hypot((u-x)*.64, v-y)
        warp += (v-y) * .61 * np.exp(-d*d*610)
        knot += np.exp(-d*d*1700)
    ring = np.sin(TAU*(55*warp + .18*np.cos(11*warp*TAU)))**7
    fibre = .46*grain(23,.44) + .39*grain(5.3,.62) + .25*grain(67,1.5)
    vessel = np.maximum(0, -fibre-1.06)
    fir = pack_tile(.31*ring + .16*fibre + .046*grit - .45*vessel,
                    1 + .17*ring + .13*fibre - .23*vessel - .33*knot + .062*veil,
                    .51 - .052*ring - .09*fibre + .054*water)
    # Drawn mesh screen, recessed slots on a staggered pitch with a milled bevel.
    d = np.hypot(((u*42 + .5*np.floor(v*48))%1-.5), ((v*48)%1-.5)*.88)
    rim = smooth((.34-d)*11)
    cut = smooth((.226-d)*19)
    grille = pack_tile(.19*rim - .71*cut + .018*grit, 1+.06*grit-.84*cut+.21*rim-.13*veil,
                       .42 + .40*cut - .12*rim + .068*grit)
    oxide = smooth((grain(4,5)*.3 + .13*grit + .1*water - veil - .36)*5)
    rub = smooth((grain(12,.55) + .18*grit + .18*veil - 1.59)*2)
    bronze = pack_tile(.22*oxide + .27*bead + .05*grit + .11*rub,
                       1 - .19*oxide + .19*rub + .074*water + .05*veil + .04*grit,
                       .35 + .27*oxide - .12*rub - .12*bead - .059*veil + .038*grit)
    # Each 496 px repeat has an 8 px wrapped collar for filtered mip reads.
    def tile(a):
        return np.pad(a, ((8, 8), (8, 8), (0, 0)), mode="wrap")
    png("relief", np.vstack([np.hstack([tile(iron), tile(fir)]),
                            np.hstack([tile(grille), tile(bronze)])]))


# Original single-stroke painted block caps. Coordinates are a 6 × 10 em square.
# A pair of small optical gaps inside A/R keeps the type open at oblique angles.
LETTERS = {
    "A": "0a20406a.1656",
    "B": "0a005061645505.5566695a0a", "C": "61501001091a5a69",
    "D": "0a004062684a0a", "E": "60000a6a.0555", "F": "60000a.0555",
    "G": "6150100109195a696535", "H": "000a.606a.0565", "I": "0060.303a.0a6a",
    "J": "60691909", "K": "000a.6006.246a", "L": "000a6a",
    "M": "0a0035606a", "N": "0a006a60", "O": "105061695a1a090110",
    "P": "0a005061645505", "Q": "105061685a1a090110.376a",
    "R": "0a005061645505.356a", "S": "6150100104155566695a1a09",
    "T": "0060.303a", "U": "00091a5a6960", "V": "003a60",
    "W": "000a356a60", "X": "006a.600a", "Y": "003560.353a",
    "Z": "00600a6a", "0": "105061695a1a090110.0862", "1": "12303a.1a5a",
    "2": "0210506164060a6a", "3": "005062445666695a1a09.2444",
    "4": "400665.505a", "5": "6000054566695a1a09", "6": "61501001091a5a69665505",
    "7": "00602a", "8": "105061645515040110.155566695a1a090615", "9": "091a5a6961501001041565",
    "/": "0a60", "-": "0565", "+": "0565.3238", ".": "393a", " ": "",
}


def rgb(color):
    return np.array(list(bytes.fromhex(color)), dtype=float)


PARCHMENT = "f7e4b7"
INK = "0d2028"
BRASS = "f3b65b"
RED = "bc452b"
MINT = "a3ebe0"


class Sign:
    def __init__(self, ground):
        self.im = np.zeros((128, 512, 3), float) + rgb(ground)
        self.y, self.x = np.indices(self.im.shape[:2], float)

    def fill(self, weight, col):
        self.im += (rgb(col)-self.im) * weight.clip(0, 1)[..., None]

    def poly(self, points, col):
        inside = np.zeros_like(self.x, dtype=bool)
        for (x,y), (a,b) in zip(points, points[1:]+points[:1]):
            if y != b:
                inside ^= ((y > self.y) != (b > self.y)) & (self.x < x + (a-x)*(self.y-y)/(b-y))
        self.fill(inside, col)

    def stroke(self, pts, thick, col):
        radius = .5 * thick
        for (x,y), (a,b) in zip(pts, pts[1:]):
            i1,i2 = max(0,int(min(y,b)-radius-1)), min(128,int(max(y,b)+radius+2))
            j1,j2 = max(0,int(min(x,a)-radius-1)), min(512,int(max(x,a)+radius+2))
            if i2 <= i1 or j2 <= j1:
                continue
            yy, xx = self.y[i1:i2,j1:j2]-y, self.x[i1:i2,j1:j2]-x
            dx, dy = a-x, b-y
            t = ((dx*xx + dy*yy) / max(.00001, dx**2 + dy**2)).clip(0,1)
            d = np.hypot(xx-dx*t, yy-dy*t)
            patch = self.im[i1:i2,j1:j2]
            patch += (rgb(col)-patch) * (radius+.5-d).clip(0, 1)[..., None]

    def text(self, label, box, col, weight=.14, slope=0):
        x,y,w,h = box
        em = min(w / (len(label)*10-4), h/7)
        thick = min(em*1.79, h*weight)
        x += (w - (len(label)*10-4)*em)*.5
        for char in label:
            for sequence in LETTERS[char].split('.'):
                points = []
                for a,b in zip(sequence[::2],sequence[1::2]):
                    v = int(b,16)*.1
                    points.append((x + em*int(a,16) + slope*(1-v), y + v*h))
                self.stroke(points, thick, col)
            x += 10*em

    def seal(self, x, y, r, col):
        self.fill(r+.5-np.hypot(self.x-x,self.y-y), col)

    def fish(self):
        # The club's leaping salmon. Two-tone flank, split tail and dorsal crest.
        self.seal(73, 63, 53, BRASS)
        self.seal(73, 63, 49, INK)
        for d in range(3):
            self.stroke([(27+d*4,83+d*7),(57,80+d*7),(94,61+d*8),(116,56+d*8)],2,MINT)
        self.poly([(32,68),(21,43),(43,55),(50,45),(71,36),(63,27),(80,30),
                   (92,35),(111,34),(128,41),(110,45),(128,48),(101,60),(78,60),
                   (65,75),(66,61),(47,62),(42,81)], PARCHMENT)
        self.poly([(26,49),(44,58),(68,42),(96,36),(108,37),(90,48),(67,51),
                   (43,60),(32,69)], RED)
        self.seal(105,42,3.5,INK)
        self.stroke([(92,40),(88,47),(93,56)],2,INK)

    def dog(self, x=70):
        self.seal(x, 64, 52, BRASS)
        self.seal(x, 64, 48, INK)
        self.poly([(x-23,53),(x-18,33),(x+12,28),(x+23,48),(x+44,51),
                   (x+35,69),(x+12,73),(x+10,94),(x-26,94)],PARCHMENT)
        self.seal(x+38,52,6,RED)
        self.seal(x+13,45,3,INK)
        self.poly([(x-6,32),(x-23,30),(x-36,58),(x-22,69),(x-11,61)],RED)
        self.stroke([(x-25,76),(x+10,80)], 8, BRASS)
        self.stroke([(x+12,59),(x+18,63),(x+33,64)], 2.8, INK)


def signs():
    boards = []
    def board(tone):
        s = Sign(tone)
        boards.append(s)
        return s

    s = board("112731")
    s.fish()
    s.text("SALMON CREEK",(145,26,330,43),PARCHMENT,.159,6)
    s.text("ATHLETIC CLUB",(158,86,302,18),BRASS)
    for x in (148,443):
        s.stroke([(x,95),(x+29,95)],3,BRASS)
    s = board("952f28")
    s.dog()
    s.text("HOT DOGS",(145,20,315,52),PARCHMENT,.173,6)
    s.text("STILL ALLOWED",(162,90,277,17),BRASS)
    s = board("143a48")
    s.text("SALMON RUN",(34,24,438,52),PARCHMENT,.188,8)
    s.stroke([(30,108),(478,85)],5,BRASS)
    s.stroke([(30,96),(295,95)],2,BRASS)
    s = board("174046")
    s.text("PARKS",(64,18,385,55),PARCHMENT,.17)
    s.text("SALMON CREEK / 1938",(56,91,400,17),BRASS)
    s = board("142c39")
    s.text("HOME",(23,34,141,60),PARCHMENT,.169)
    s.text("DOGS",(278,34,141,60),PARCHMENT,.169)
    s.text("0",(185,23,47,82),BRASS,.169)
    s.text("1",(440,23,47,82),BRASS,.169)
    s.stroke([(255,15),(255,112)],6,"547879")
    s = board("173741")
    s.text("LOST / FETCHED",(25,24,454,52),PARCHMENT,.15)
    s.text("TAIL CLAIMS WEEKDAYS",(36,92,440,15),BRASS)
    s = board("c9c4ac")
    s.text("DRAINAGE",(24,25,465,45),INK,.156)
    s.text("SALMON CREEK / 02",(50,91,410,15),"8b421b")
    s = board("113e49")
    s.text("JOY INDEX",(26,20,454,49),MINT,.153)
    s.text("CRITICALLY HIGH",(49,91,410,16),PARCHMENT)
    s = board("2a3644")
    s.dog()
    s.text("NO COMMENT",(141,20,342,44),PARCHMENT,.175)
    s.text("OFFICE OF APPEALS",(148,87,332,16),BRASS)
    s = board("163442")
    s.text("NIGHT COURT",(25,22,460,49),PARCHMENT,.158)
    s.text("PARKS / ANIMAL CONTROL",(45,92,427,15),BRASS)
    s = board("b74c2b")
    s.text("PUMP 04",(35,22,442,54),PARCHMENT,.155)
    s.text("HIGH WATER",(30,95,450,14),INK)
    s = board("f1ce8c")
    s.dog()
    s.text("GOOD DOG",(144,25,324,51),INK,.16,7)
    s.text("SELF CERTIFIED",(157,90,301,16),"933222")
    s = board("132c39")
    s.text("SCOREKEEPER",(20,33,472,64),PARCHMENT,.15)
    s = board("234750")
    s.text("EQUIPMENT",(29,25,451,43),PARCHMENT,.147)
    s.text("BIBS / BOOTS / BALLS",(29,86,455,17),BRASS)
    s = board("8a261a")
    s.text("IMPOUND",(35,25,442,78),PARCHMENT,.186)
    s = board("f3d592")
    s.text("CLAIMS",(26,24,461,46),INK,.163)
    s.text("FORM K9 REQUIRED",(31,89,450,16),"8b3425")
    assert len(boards)==16
    a = np.vstack([np.hstack([s.im for s in boards[i:i+2]]) for i in range(0,16,2)])
    rng = np.random.default_rng(4483)
    y,x = np.indices(a.shape[:2])
    patina = rng.normal(0,.035,y.shape) + .027*np.cos(x*.18+y*.002) + .028*np.cos(x*.054-y*.10)
    a *= (1+patina[...,None])
    png("clubs",a)


def main():
    ROOT.mkdir(parents=True, exist_ok=True)
    signs()
    relief()


if __name__ == "__main__":
    main()
