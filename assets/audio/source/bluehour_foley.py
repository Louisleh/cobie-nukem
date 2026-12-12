"""Original weather, interiors and Foley for Blue Hour. No field recordings."""
import numpy as np
from numpy import exp, sin, tanh

from bluehour_instruments import RATE, TAU, band, clock, finish, gate, hz, noise, phase, place, room


# Different lengths keep the weather independent of the four-bar score.
WORLD = {
    "salmon_exterior": 7.2,
    "salmon_shed": 6.24,
    "salmon_tunnel": 6.8,
    "salmon_lab": 5.32,
    "salmon_arena": 6.48,
    "vancouver_rain": 6.64,
    "vancouver_terminal": 5.44,
    "vancouver_harbour": 7.28,
    "mount_hood_forest": 6.4,
    "mount_hood_tunnel": 5.38,
    "mount_hood_lodge": 6.8,
    "mount_hood_summit": 7.16,
    "ventura_tide": 6.5,
    "ventura_pier": 6.76,
    "ventura_marina": 5.88,
    "ventura_platform": 5.74,
    "moon_pad": 5.8,
    "moon_habitat": 5.32,
    "moon_relay": 6.27,
    "moon_crater": 6.88,
}


def ambient(name):
    rng = np.random.default_rng(17_071 + list(WORLD).index(name))
    duration = WORLD[name]
    t = clock(duration)
    u = TAU*t / duration
    bed = np.zeros_like(t)

    def air(low, high, scale=1, speed=1):
        sway = .76 + .16*sin(u*speed) + .09*sin(u*(speed+2)+.32)
        bed[:] += scale*noise(rng, t, low, high)*sway

    def motor(frequency, level, speed=2):
        p = u*round(frequency*duration) + .16*sin(u*speed)
        bed[:] += level*(sin(p) + .44*sin(2*p+.4) + .17*sin(4*p))

    def drops(count, tone, level, length=.017):
        # Impacts on different substrates. The pitch turns upward as
        # the cavity collapses. Each tail wraps across the loop boundary.
        tt = clock(length*6)
        for _ in range(count):
            offset = rng.uniform(0, duration)
            f = tone * rng.uniform(.53, 1.63)
            p = phase(f * (1 - .47*exp(-tt/.007)))
            splash = sin(p) + .22*sin(2.26*p) + rng.standard_normal(len(tt))*.41
            sound = splash * gate(tt, .00075, .001, length*rng.uniform(.65, 1))
            place(bed, offset, sound, level*rng.uniform(.19, 1))

    def surf(strength):
        surf_pulse = (1+sin(2*u+.32))**1.7
        foam = (1+sin(2*u-.36))**2
        bed[:] += strength * (.54*noise(rng,t,93,600)*surf_pulse
                              + .22*noise(rng,t,600,4_100)*foam)

    if name in ("salmon_exterior", "vancouver_rain"):
        air(95, 700, 1.05)
        air(520, 4_100, .75)
        air(3_800, 10_200, .28, 2)
        drops(300, 1830, 1.16, .008)
        drops(72, 630, 2.01, .014)
        if name == "salmon_exterior":
            # Distant roll beyond the outfield fence.
            bed += noise(rng, t, 50, 168)*exp(-((t-4.36)/.86)**2)*1.52
        else:
            motor(61, .48)
            air(100, 280, .64, 3)
    elif name == "salmon_shed":
        # Corrugated roof resonances over occluded rainfall.
        air(69, 391)
        air(375, 1_760, .51)
        drops(175, 830, 1.36, .013)
        drops(94, 362, 1.87, .038)
        motor(60, .51)
        bed += .36*room(bed, rng, .47, .012, 2_550)
    elif name in ("salmon_tunnel", "mount_hood_tunnel"):
        air(68, 278)
        motor(109, .59)
        if name == "salmon_tunnel":
            air(432, 1_240, .28, 3)
            drops(11, 628, 3.81, .054)
        else:
            air(212, 1_155, .52, 2)
            drops(5, 985, 3.22, .045)
        bed += .9*room(bed, rng, 1.35, .049, 2_970)
    elif name == "salmon_lab":
        # Accelerating fan blades behind a glass partition.
        air(76, 434)
        air(350, 2_520, .28)
        motor(60, .51)
        motor(120, .38, 4)
        bed += sin(u*round(229*duration) + 4.2*sin(3*u))*.27
        bed += noise(rng,t,347,1_197) * (.21 + .17*sin(7*u))
    elif name == "salmon_arena":
        air(63, 293)
        air(312, 1_630, .53)
        air(1_000, 6_140, .36)
        drops(170, 920, 1.08, .008)
        # Fabric bunting in the crosswind. No tonal alarm transients.
        bed += noise(rng,t,146,805)*(.5+.36*sin(62*u+.7*sin(2*u)))*(.5+.48*sin(u))
        bed += .27*room(bed, rng, 1.35, .06)
    elif name in ("vancouver_terminal", "ventura_platform"):
        air(72, 621)
        motor(97, .66, 3)
        if name == "vancouver_terminal":
            air(540, 3_217, .49)
            drops(77, 645, .97)
            bed += .37*room(bed, rng, .81, .021)
        else:
            motor(65, .43, 6)
            surf(.42)
    elif name in ("vancouver_harbour", "ventura_marina", "ventura_tide", "ventura_pier"):
        air(80, 378)
        air(400, 4_510, .33)
        surf(1 if name == "ventura_tide" else .61)
        if name == "vancouver_harbour":
            motor(47, .51, 3)
            drops(100, 1_200, 1.91)
        elif name == "ventura_marina":
            drops(71, 492, 1.64, .022)
            motor(80, .27)
        elif name == "ventura_pier":
            drops(82, 654, 1.26, .028)
            bed += .27*room(bed, rng, .41, .024)
    elif name in ("mount_hood_forest", "mount_hood_summit"):
        air(102, 570)
        air(519, 2_370, .66)
        air(1_850, 7_100, .24)
        if name == "mount_hood_forest":
            bed += .61*noise(rng,t,270,1_571) * (1+sin(2*u+.39))
        else:
            # Aeolian whistle above the tree line.
            bed += sin(u*round(530*duration) + 31*sin(2*u)) * (.19 + .14*sin(3*u))
            bed += .63*noise(rng,t,109,258) * (1+sin(3*u+.2))
    elif name == "mount_hood_lodge":
        air(75, 340)
        air(300, 1_860, .42)
        motor(63, .26)
        # Hearth embers.
        drops(120, 2430, 1.04, .004)
        drops(16, 332, 1.66, .019)
    elif name.startswith("moon_"):
        # Suit-conducted machinery and air supply, never outdoor weather.
        air(72, 268)
        air(277, 910, .48, 2)
        motor(82, .51)
        if name == "moon_pad":
            motor(123, .28, 4)
            air(884, 2_330, .22, 3)
        elif name == "moon_habitat":
            motor(164, .45, 6)
            air(240, 1_600, .58)
            bed += .61*room(bed, rng, .47, .019)
        elif name == "moon_relay":
            motor(247, .37, 4)
            bed += .14*noise(rng,t,455,3_000) * (1+sin(8*u+.08))
        else:
            bed += .72*noise(rng,t,152,551)*(.83+.57*sin(2*u))
            motor(41, .33, 1)
    else:
        raise ValueError(name)
    return finish(band(bed, 48, 11_000), .091, .59)


STEPS = {
    # Sole pitch, nail edge, upper edge of scuff noise, room tail in seconds.
    "soil": (68, .10, 1_650, 0),
    "wood": (94, .32, 2_280, .118),
    "concrete": (88, .47, 3_300, .094),
    "metal": (117, .55, 4_400, .096),
    "lab": (104, .42, 5_460, .131),
    "tunnel": (83, .40, 3_180, .214),
    "arena": (116, .45, 4_230, .178),
    "snow": (66, .06, 3_990, 0),
    "sand": (58, .08, 2_320, 0),
    "regolith": (67, .12, 990, 0),
}


def paw(surface, variant):
    """Stagger toe contact, pad compression, release and a trace of collar."""
    rng = np.random.default_rng(44_220 + list(STEPS).index(surface)*10 + variant)
    t = clock(.245)
    f, nails, high, reflection = STEPS[surface]
    loose = surface in ("soil", "sand", "snow", "regolith")
    pitch = f * rng.uniform(.90, 1.07)
    weight = (.81, 1.12, .95)[variant]
    pad = np.maximum(t - rng.uniform(.010, .028), 0)
    p = phase(pitch * (1 + .41*exp(-pad*75)))
    sole = sin(p) + .43*sin(1.6*p) + .16*sin(2.51*p)
    step = (sole + .87*noise(rng,t,78,310))*gate(pad, .004, .008, .024)*weight
    # A loose surface slides as weight moves forward. On solid floors
    # the toe tips land first and a quieter skip follows on lift.
    drag = (.084, .052, .105)[variant] if loose else (.058, .037, .071)[variant]
    lift = np.maximum(t-drag, 0)
    scuff = noise(rng, t, 219, high)
    step += (.46 if loose else .28)*scuff*gate(t, .008, .019, .018)
    step += (.38 if loose else .12)*scuff*gate(lift, .013, .019, .026)
    for i in range(4):
        tap = .002 + (.007, .012, .009)[variant]*i + rng.uniform(0,.004)
        local = np.maximum(0, t-(tap if i != 3 else drag+.018))
        tip = 420 + rng.uniform(0, 1350)
        strike = .61*noise(rng, t, 1_760, 7_800) + sin(TAU*tip*local)
        step += nails*strike*gate(local, .00042, .002, .004)*rng.uniform(.75, 1.58)
    if loose:
        # Little grains of loose material travel behind the pad.
        for _ in range(28 if surface == "snow" else 15):
            local = np.maximum(0, t-rng.uniform(.002, drag+.069))
            grit = rng.uniform(high*.19, high)
            p = phase(grit*(1 - .37*exp(-local/.006)))
            grain = (.67*sin(p)+.33*scuff)*gate(local, .00059, .003, .0048)
            step += grain*rng.uniform(.13, .36)
        if surface == "soil":
            step += .17*noise(rng,t,790,4_930)*gate(t,.016,.029,.021)
            step += .14*noise(rng,t,2_100,6_080)*gate(lift,.009,.010,.014)
        elif surface == "snow":
            step += .56*noise(rng,t,600,3_890)*gate(t,.011,.044,.040)
            step += .53*noise(rng,t,465,730)*gate(lift,.010,.023,.021)
        elif surface == "sand":
            step += .46*noise(rng,t,370,1_240)*gate(lift,.013,.025,.026)
        else:
            step = band(step, 40, 878)
        if variant == 2 and surface != "regolith":
            step += .037*sin(2_610*TAU*lift)*gate(lift,.004,.007,.023)
    elif surface in ("metal", "arena"):
        notes = (211, 380, 547, 1220) if surface == "metal" else (149, 284, 641, 911)
        for k, tone in enumerate(notes):
            plate = sin(TAU*tone*pad)*gate(pad,.002,.009,.055-k*.007)
            step += plate*(.38-.057*k)
    elif surface == "wood":
        step += .64*sin(TAU*pitch*2.16*pad)*gate(pad,.003,.022,.028)
        step += .25*sin(TAU*pitch*3.34*lift)*gate(lift,.003,.006,.020)
    elif surface == "lab":
        step += .12*noise(rng,t,1_700,2_700)*gate(lift,.004,.014,.011)
    if reflection:
        # Slightly longer than the effect, so the tail cannot wrap to the attack.
        dry = np.pad(step, (0, len(step)))
        wet = room(dry, rng, reflection, .046 if surface == "tunnel" else .021)
        step += (.62 if surface == "tunnel" else .27)*wet[:len(step)]
    return finish(band(step, 42, 7_600), (.039, .045, .042)[variant], .37, False)


def bounce(variant):
    """The collectible answers with a rubber pop and two quiet felt taps."""
    rng = np.random.default_rng(4628 + variant)
    t = clock(.225)
    base = hz((67, 70, 74)[variant])
    p = phase(base*(1 + .8*exp(-t*59)))
    shell = (sin(p)+.21*sin(2.001*p))*gate(t, .001, .007, .026)
    for start, level in ((.011, .48), (.084, .24)):
        a = np.maximum(0, t-start)
        tap = .68*noise(rng, t, 2_150, 5_980) + sin(TAU*base*a*.52)
        shell += tap*gate(a, .001, .003, .011)*level
    return finish(shell, .109, .55, False)


def bark(variant):
    """Formant model of Cobie's short, non-verbal 'ruff'."""
    rng = np.random.default_rng(81_732 + variant)
    pitch, rise, hold = [(155, 232, .09), (187, 257, .068), (146, 213, .119)][variant]
    t = clock(.415)
    q = np.clip((t-.014) / hold, 0, 1)
    f0 = pitch + (rise-pitch)*sin(q*3.14159) - q*33
    f0 += 3.76*sin(157*t) + 4.5*noise(rng, t, 21, 330)
    pulse = phase(f0)
    throat = np.zeros_like(t)
    # The open 'ah' rounds off to a darker 'uf' as the jaw closes.
    for k in range(1, 24):
        freq = f0*k
        vowel = .91*exp(-((freq-(841-404*q))/213)**2)
        vowel += .46*exp(-((freq-(1_631-647*q))/290)**2)
        vowel += .19*exp(-((freq-2_615)/388)**2)
        throat += (vowel+.51/k)*sin(k*pulse+.27*k)/k**.36
    grit = .37 * noise(rng,t,237,2_810)
    voice = tanh(throat*1.48 + grit) * (1+.23*sin(.5*pulse))
    voice *= gate(t, .012, hold, .039)
    voice += .23*noise(rng,t,320,1_628)*gate(t, .044, hold+.039, .055)
    voice = band(voice, 121, 6_840)
    return finish(voice + .19*room(voice,rng,.22,.024), .187, .74, False)


def ui_sound(kind):
    """Tag, clasp and rubber sounds for non-verbal interface feedback."""
    duration = {"move": .059, "accept": .171, "back": .12, "pickup": .208, "hurt": .208,
                "secret": .427, "victory": .57, "hit": .066, "error": .156}[kind]
    rng = np.random.default_rng(18_093)
    t = clock(duration)
    result = np.zeros_like(t)

    def tag(start, note, length, level):
        a = np.maximum(0, t-start)
        p = TAU*hz(note)*a
        tone = sin(p) + .34*sin(2.18*p+.15) + .11*sin(3.774*p)
        result[:] += level*tone*gate(a, .001, .002, length)

    def clasp(start, base, length, level):
        a = np.maximum(0, t-start)
        material = noise(rng, t, 1_275, 5_873)
        strike = sin(TAU*base*a*1.1) + .66*material
        result[:] += level*strike*gate(a, .00045, .001, length)

    if kind == "move":
        clasp(0, 536, .0061, .74)
        tag(.003, 81, .009, .71)
    elif kind == "accept":
        clasp(0, 334, .009, .83)
        tag(.008, 74, .031, .71)
        tag(.049, 79, .043, .87)
    elif kind == "back":
        tag(0, 72, .027, .79)
        clasp(.027, 250, .012, .79)
        tag(.032, 67, .023, .6)
    elif kind == "error":
        clasp(0, 154, .019, .91)
        clasp(.049, 143, .026, .65)
        tag(.05, 54, .034, .81)
    elif kind == "hit":
        clasp(0, 966, .007, .91)
        tag(.005, 74, .012, .67)
    elif kind == "hurt":
        # Jacket and buckle. Preserve the warning without a pain vocal.
        clasp(0, 83, .031, 1.05)
        clasp(.042, 480, .008, .46)
        result += .56*noise(rng, t, 81, 661)*gate(t, .004, .015, .046)
    elif kind == "pickup":
        clasp(0, 419, .011, .72)
        tag(.002, 74, .041, .8)
        tag(.056, 81, .048, .71)
    elif kind == "secret":
        for i,n in enumerate((62,67,70,74)):
            tag(.069*i, n, .048+.016*i, .81)
    elif kind == "victory":
        # The municipal seal hits paper. A loose tag answers the stamp.
        clasp(0, 112, .024, 1.29)
        clasp(.081, 225, .016, .67)
        tag(.127, 74, .086, .58)
        tag(.154, 79, .095, .59)
    rms = {"move": .051, "hit": .063, "hurt": .107, "victory": .057}.get(kind, .078)
    return finish(result, rms, .47 if kind == "victory" else .57, False)
