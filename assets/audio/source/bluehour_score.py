"""Off the Lead, a five-part adaptive suite for Cobie Nukem.

Each map has its own rhythm section, tonal centre and tempo. Within one map
the chase states share the same bar boundaries and harmonic rhythm. A held
state can continue into a second or third arrangement of the phrase. The
victory melody resolves to G in every map, answering Mud on the Seats.
"""
from dataclasses import dataclass
from bluehour_instruments import Band


@dataclass(frozen=True)
class Book:
    name: str
    tempo: int
    room: float
    tone: str
    chart: tuple
    melody: tuple
    reply: tuple
    drums: tuple
    accents: tuple


# Charts are (bass, upper voicing). The melody and reply are hand-scored
# (sixteenth, pitch, length). Replies leave room for the rhythm section.
BOOKS = {
    "salmon": Book(
        "Good Dog, Bad Sign", 128, .83, "reed",
        ((31, (53, 58, 62, 69)), (36, (52, 58, 62, 67)),
         (39, (55, 58, 62, 65)), (38, (54, 57, 60, 65))),
        ((0, 67, 1.35), (2, 70, .79), (3, 74, 2.85),
         (7, 72, .75), (8, 70, 1.58), (11, 67, 1.81),
         (19, 64, .86), (20, 67, 1.53), (22, 70, 3.16),
         (30, 65, .77), (31, 67, .73), (32, 70, 2.7),
         (36, 74, .9), (38, 77, 2.55), (41, 74, 1.52), (43, 70, 2.2),
         (48, 69, 1.6), (51, 66, 1.19), (54, 62, 4.6)),
        ((1, 55, .7), (3, 58, 1.13), (6, 62, 3.36),
         (12, 65, 1.49), (14, 62, .77), (15, 58, .75),
         (18, 60, 2.61), (22, 58, 1.61), (25, 55, 1.84),
         (35, 67, 1.22), (38, 65, 1.23), (40, 62, 3.9),
         (50, 57, .8), (51, 60, 2.6), (55, 57, .7), (56, 54, 3.45)),
        ((0, 3, 6, 10, 11), (0, 2, 6, 8, 14), (0, 3, 7, 10), (0, 6, 8, 11)),
        (0, 3, 6, 10, 13)
    ),
    "vancouver": Book(
        "Last Boat Across", 120, 1.12, "tines",
        ((35, (54, 57, 62, 66)), (31, (54, 59, 62, 69)),
         (38, (54, 57, 61, 66)), (33, (52, 55, 59, 62))),
        ((2, 66, .8), (3, 69, .8), (4, 71, 3.8),
         (10, 74, 1.8), (14, 71, .7), (15, 69, 1.66),
         (18, 66, 3.4), (24, 62, 4.25),
         (34, 69, .77), (35, 73, .75), (36, 74, 4.5),
         (42, 76, 1.7), (45, 74, 1.7),
         (49, 71, 2.4), (53, 69, 1.7), (58, 64, 2.66)),
        ((0, 59, 6.11), (8, 62, 3.56), (12, 66, 1.64),
         (19, 64, 1.45), (22, 62, 4.8), (30, 59, 1.74),
         (35, 57, .65), (36, 61, 4.14), (44, 62, 2.57),
         (49, 59, 1.29), (51, 57, 2.75), (54, 52, 3.89)),
        ((0, 4, 7, 10), (0, 5, 8, 14), (0, 4, 7, 12), (0, 3, 8, 11, 14)),
        (2, 4, 7, 10, 14)
    ),
    "mount_hood": Book(
        "White Pines", 112, 1.88, "whistle",
        ((28, (52, 55, 59, 66)), (36, (52, 55, 59, 62)),
         (31, (54, 57, 59, 62)), (38, (52, 54, 57, 64))),
        ((0, 71, 4.3), (6, 67, 2.35), (9, 66, 2.4), (12, 64, 3.38),
         (18, 62, 1.93), (21, 64, 2.26), (24, 67, 4.8),
         (32, 71, 2.75), (35, 74, 1.55), (38, 76, 3.77),
         (44, 74, 2.4), (48, 69, 4.7), (55, 66, 5.19)),
        ((3, 52, 1.16), (6, 59, 1.3), (9, 62, 2.38),
         (19, 64, 2.52), (24, 62, 2.43), (27, 59, 2.22),
         (32, 55, 1.48), (38, 59, 4.18), (44, 62, 1.93),
         (48, 64, 2.81), (54, 66, 2.8), (57, 62, 2.64)),
        ((0, 6, 9, 12), (0, 3, 8, 12), (0, 6, 9, 14), (0, 3, 6, 8)),
        (0, 3, 6, 9, 12)
    ),
    "ventura": Book(
        "Rip Current", 140, .69, "wire",
        ((38, (53, 57, 60, 64)), (34, (53, 57, 62, 67)),
         (29, (53, 57, 60, 67)), (33, (55, 61, 64, 69))),
        ((1, 62, .75), (2, 65, 1.5), (4, 69, 2.33), (8, 72, 1.52),
         (10, 69, .74), (11, 65, .75), (14, 62, 2.97),
         (18, 58, 1.5), (20, 62, .63), (21, 65, 3.4), (26, 69, 2.85),
         (33, 72, .72), (34, 69, 1.46), (36, 65, 3.63), (41, 67, 1.61),
         (43, 65, .78), (44, 64, 1.44), (46, 60, 1.1),
         (50, 61, 2.28), (54, 64, 2.64), (57, 69, 3.23)),
        ((0, 74, 2.6), (4, 72, .68), (5, 69, 2.12), (10, 65, 1.4),
         (16, 62, 1.35), (19, 65, .8), (20, 67, 2.58), (26, 65, 1.48),
         (32, 60, 1.7), (36, 65, 2.58), (40, 69, .8), (41, 72, 1.98),
         (48, 69, 2.8), (52, 67, .8), (53, 64, 1.27), (58, 61, 3.16)),
        ((0, 3, 6, 8, 11), (0, 2, 8, 10, 14), (0, 6, 8, 11), (0, 2, 6, 8)),
        (0, 2, 6, 8, 11, 14)
    ),
    "moon": Book(
        "Earth in the Rearview", 100, 2.37, "glass",
        ((33, (55, 59, 60, 64)), (29, (53, 57, 60, 64)),
         (36, (52, 55, 59, 62)), (28, (52, 56, 59, 65))),
        ((0, 69, 3.66), (6, 71, 2.77), (10, 72, 4.35),
         (19, 76, 1.41), (22, 72, 4.63), (28, 69, 1.45),
         (34, 67, 2.49), (38, 64, 3.24), (44, 62, 2.72),
         (48, 64, 1.87), (54, 68, 5.24)),
        ((2, 64, 2.4), (6, 60, 1.75), (12, 59, 3.12),
         (18, 57, 5.41), (25, 60, .93), (27, 64, 3.57),
         (34, 62, 1.37), (38, 60, 2.6), (42, 59, 3.85),
         (48, 56, 4.1), (56, 52, 4.71)),
        ((0, 6, 10), (0, 6, 10, 14), (0, 4, 10), (0, 3, 6, 11)),
        (0, 4, 6, 10, 14)
    ),
}

FINALE = ((31, (55, 59, 62, 69)), (35, (55, 59, 62, 67)),
          (36, (52, 55, 60, 64)), (38, (54, 57, 60, 64)))
RETURN = ((3, 67, 1.7), (5, 71, .85), (6, 74, 3.72), (10, 79, 3.86),
          (18, 78, 2.55), (22, 74, 1.71), (25, 71, 2.69),
          (32, 72, 2.61), (35, 76, .77), (36, 79, 3.14), (41, 76, 1.38),
          (43, 72, 2.61), (48, 69, 1.61), (51, 66, 1.34), (54, 62, 4.6))
LEVELS = {"exploration": .093, "tension": .114, "combat": .144,
          "boss": .148, "victory": .119}
PARTS = ("", "_reply", "_bridge")


def arrangements(map_id, state):
    """Count complete phrases. Each of them is independently loop-safe."""
    if map_id == "salmon":
        return 3 if state in ("combat", "boss", "victory") else 2
    return 1 if state == "tension" else 2


def kit(band, book, state, part):
    half = state in ("tension", "boss") or part == 2 or book.tempo <= 112
    for b in range(4):
        at = 16 * b
        pulse = book.drums[(b + 2 * part) % 4]
        if state == "exploration":
            if not part:
                band.kick(at, .47)
                band.snare(at+8, .40, rim=True)
            for s in book.accents[1:]:
                band.cymbal(at+s, .027, .22)
            continue
        if state == "tension":
            # A clean pocket around the grab on the first pass.
            pulse = (0, 6) if not b and not part else (0, 6, 10)
        if part == 2:
            pulse = (0, 3, 10) if b % 2 else (0, 3, 6, 8)
        for s in pulse:
            band.kick(at+s, (1 if s % 2 == 0 else .79) * (.78 if state == "tension" else 1))
        for s in ((8,) if half else (4, 12)):
            band.snare(at+s, .7 if state == "tension" else .96, rim=state == "tension")
        if state == "boss":
            for s in (3, 6, 12):
                band.tom(at+s, 50 if s == 3 else 43, .38)
            band.iron(at+8, book.chart[b][0]+24, 1.06)
            if b == 3:
                band.intake(64, 5)
        if state in ("combat", "boss") and not b:
            band.cymbal(at, .375, .66)
        for s in range(0, 16, 2):
            if state == "tension" and (s % 4 == 0 or not b and not part and s >= 8):
                continue
            offset = .14 if book.tempo == 120 and s % 4 else .017
            band.cymbal(at+s+offset, .068 if s == 14 else .025, .61 if s % 4 == 0 else .41)
            if s in (6, 10) and state in ("combat", "boss"):
                band.cymbal(at+s+1.1, .014, .32)
        if b % 2 and state != "tension":
            band.snare(at+10.94, .26)
            if b == 3:
                for i, n in enumerate(((55, 52, 47), (50, 47, 43), (55, 45, 43))[part]):
                    band.tom(at+13+i, n, .47 + .097*i)


def backing(band, book, state, part):
    chart = FINALE if state == "victory" else book.chart
    for b, (root, voicing) in enumerate(chart):
        at = b * 16
        quiet = state in ("exploration", "tension")
        heavy = state == "boss"
        # A third arrangement drops the riff into half time for a less
        # crowded bridge. The bass anchors the same progression throughout.
        if state == "exploration":
            bass = [(0, 0, 6), (9, 7, 2.4)] if not part else [(0, 0, 9.56)]
        elif part == 2:
            bass = [(0, 0, 2.55), (3, 7, .65), (6, 0, 4.66), (12, 12, 2.56)]
        else:
            intervals = (0, 0, 7, 12, 0, 7) if not part else (0, 12, 7, 0, 12, 7)
            bass = [(s, intervals[i], 1.29 if s % 2 else 1.62) for i, s in enumerate(book.accents)]
            if state == "tension":
                bass = [(s, i, length) for s, i, length in bass if s < (8 if b == 0 else 12)]
            else:
                up = chart[(b+1) % 4][0]
                band.low(at+15, up-1, .77, .75, slide=-.52)
        for s, interval, length in bass:
            band.low(at+s, root+interval, length, .96 if s % 2 == 0 else .72,
                     drive=1.7 if heavy else 1, slide=-.58 if part and not s else 0)
            if heavy and part != 2:
                # The Walker tramples on Cobie's upbeat. A chromatic
                # neighbour replaces the clean octave once per bar.
                band.crush(at+s, root+12+(1 if s == 6 else 0), length*.76, 1.05)
        for i, n in enumerate(voicing):
            band.bell(at, n, 11.35 if quiet else 6.8, .42 if quiet else .31,
                      "pad" if quiet or book.tempo <= 112 else "tines", lead=False, lag=.008*i)
        if state == "exploration" or part == 2:
            for i, s in enumerate((1, 4, 7, 10, 13)):
                n = voicing[((3-i) if part else i) % 4]
                band.bell(at+s, n, 2.27, .52, "glass" if book.tempo <= 112 else "tines",
                          lead=False)
        elif not heavy:
            for s in ((3, 11) if quiet else (2, 7, 10, 13)):
                if quiet and not b and s > 8:
                    continue
                for i, n in enumerate(voicing[:3]):
                    band.wire(at+s+.05, n, .71, .3, 1.13, lag=.009*i)


def after_the_whistle(band, book, part):
    """The verdict has landed. Settle into a lighter scorecard groove in G."""
    # G6/9, Bm7, Cmaj9, D13. The second pass turns the opening
    # three-note call upside down and leaves the first bar almost empty.
    answer = part == 2
    chart = ((31, (55, 59, 64, 69)), (35, (54, 59, 62, 69)),
             (36, (55, 59, 62, 64)), (38, (54, 60, 64, 71)))
    for b, (root, voicing) in enumerate(chart):
        at = b * 16
        band.low(at, root, 5.81, .89)
        band.low(at+9, root+7, 2.06, .59)
        if b % 2:
            band.low(at+14, chart[(b+1) % 4][0]-1, .73, .36, slide=-.21)
        band.kick(at, .35)
        band.snare(at+8, .27, rim=True)
        for s in (2.16, 4, 6.12, 11.13, 14.14):
            band.cymbal(at+s, .035, .29 if s == 4 else .17)
        for i, n in enumerate(voicing):
            band.bell(at, n, 8.1, .34, "pad", lead=False, lag=.014*i)
            band.bell(at+(8 if answer else 3), n, 3.66, .46, "tines", lead=False, lag=.019*i)
        if not answer and b % 2:
            for i in range(4):
                band.wire(at+10+i*.94, voicing[i], .73, .49-i*.05, 1, lead=False)
    calls = ((1, 67, 1.87), (3, 71, 1.14), (6, 74, 4.4), (14, 71, 1.1),
             (17, 69, 2.19), (22, 66, 3.26), (36, 64, 2.76), (39, 67, 1.38),
             (42, 71, 4.1), (51, 69, 2.71), (55, 66, 4.16))
    replies = ((14, 62, 1.3), (17, 59, 2.16), (20, 55, 4.06),
               (32, 59, 2.76), (35, 57, .84), (36, 55, 4.1), (44, 52, 2.61),
               (49, 57, 1.84), (51, 59, 1.46), (54, 62, 5.7))
    tone = "glass" if book.tone in ("glass", "whistle") else "tines"
    for at, note, length in (replies if answer else calls):
        if answer or book.tone == "wire":
            band.wire(at, note, length, .56, 1.08, -.18, lead=True)
        else:
            band.bell(at, note, length, .67, tone, -.16)


def hook(band, book, state, part):
    notes = book.melody if not part else book.reply
    tone = book.tone
    if state == "victory":
        notes = RETURN
        tone = "reed"
    elif state == "boss":
        notes = book.reply if not part else book.melody
        tone = "wire" if not part else book.tone
        if book is BOOKS["salmon"]:
            # The Walker answers Cobie in clipped low brass over its
            # double-time machinery. The third pass gives the room back.
            if part == 0:
                notes = ((0, 43, 2.6), (5, 44, .71), (6, 43, 3.2),
                         (12, 55, 1.73), (14, 54, .86), (15, 55, .78),
                         (16, 60, 6.45), (27, 58, 1.66), (31, 55, .82),
                         (32, 51, 2.4), (35, 53, .9), (36, 55, 3.9),
                         (43, 62, 2.65), (47, 62, .62), (48, 60, 2.6),
                         (51, 57, 1.46), (54, 54, 3.71))
                tone = "brass"
            elif part == 2:
                notes = ((3, 62, 3), (7, 60, 1.73), (10, 58, 4.38),
                         (19, 55, 3.1), (23, 58, 2.1), (27, 60, 4.36))
                tone = "glass"
    elif state == "tension":
        notes = book.reply
        tone = "wire" if not part else "tines"
    elif part:
        tone = "glass" if book.tone == "wire" else "wire"
    elif state == "exploration" and book.tone == "reed":
        tone = "tines"
    for i, (at, n, duration) in enumerate(notes):
        if state == "exploration" and (at < 16 or 32 <= at < 48):
            continue
        if state == "tension" and not (17 <= at < 29 or 45 < at):
            continue
        if part == 2 and at >= 32:
            continue
        if state == "boss" and not part and tone != "brass":
            if 16 <= at < 32:
                continue
            n -= 12 if n > 63 else 0
        bend = -.91 if i % 3 == 0 else -.23
        if tone == "wire":
            band.wire(at, n, duration, 1.19, 2.12 if state == "boss" else 1.21,
                      bend, lead=True, lag=.009)
        elif tone == "brass":
            band.bell(at, n, duration, 1.6, tone, bend-.26)
        else:
            band.bell(at, n, duration, .84 if state == "exploration" else .99, tone, bend)
        if duration > 2.5 and state in ("boss", "combat", "victory") and tone != "brass":
            band.bell(at, n-12, duration*.89, .58, "reed", bend, lag=.014)


def local_colour(band, map_id, state, part, book):
    """Counterpoint and local percussion above the same five chase states."""
    if state == "victory":
        band.intake(32, 3, .54)
        return
    for b, (root, voicing) in enumerate(book.chart):
        at = 16 * b
        if map_id == "salmon":
            if state == "combat":
                for s in (0, 3, 6) if b % 2 == 0 else (0, 8, 11):
                    band.crush(at+s, root+12, .74, .49 if part != 2 else .32)
            if state == "boss" and part != 1:
                band.bell(at, root+12, 4.23, .93, "reed", -1.34)
                if b % 2:
                    band.iron(at+14, root+24, .69)
        elif map_id == "vancouver":
            # Rain City. Rails in swung pairs and a high trolley bell.
            for s in (1.18, 3, 9.18, 11):
                band.iron(at+s, root+35, .29 if b % 2 else .17)
            if b % 2 == 0:
                band.bell(at+13.17, voicing[2]+12, 2.34, .49, "glass")
        elif map_id == "mount_hood":
            # Three against four in the toms and two high, distant chimes.
            for s in (0, 3, 6, 9, 12):
                band.tom(at+s, root+19 if s in (0, 9) else root+12, .26 if s else .42)
            if not b % 2:
                for i, s in enumerate((3, 9)):
                    band.bell(at+s, voicing[2-i]+12, 2.58, .5, "glass", -.08)
        elif map_id == "ventura":
            # Muted surf tremolo picking in the space opposite the soloist.
            for j in range(6):
                band.wire(at+7+j*.5, voicing[b % 3], .32, .35-j*.025, 1.68)
            if b % 2:
                band.intake(at+16, 3, .47)
        elif map_id == "moon":
            # Leave a floating fifth behind the square-grid pulses.
            band.bell(at+1, root+19, 11, .73, "pad", -1.18)
            for i, s in enumerate((1, 3, 5, 7, 11, 13, 15)):
                step = (i + b + part) % 4
                band.bell(at+s, voicing[step]+12, .48, .25 if i % 2 else .37, "tines")


def arrange(map_id, state, part):
    book = BOOKS[map_id]
    seed = 76_040 + list(BOOKS).index(map_id)*100 + list(LEVELS).index(state)*10 + part
    band = Band(book.tempo, seed, book.room)
    if state == "victory" and part:
        after_the_whistle(band, book, part)
        return band.print_mix(.075)
    kit(band, book, state, part)
    backing(band, book, state, part)
    hook(band, book, state, part)
    local_colour(band, map_id, state, part, book)
    return band.print_mix(LEVELS[state])
