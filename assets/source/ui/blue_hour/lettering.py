#!/usr/bin/env python3
"""Draw original Blue Hour signage. Uses only integer outlines and the standard library.
Run: python3 assets/source/ui/blue_hour/lettering.py
The 100-unit cap height maps to 800 font units. Counters run counterclockwise on screen.
"""
from pathlib import Path
from struct import pack
import re

TARGET = Path(__file__).resolve().parents[3] / "ui" / "blue_hour"
# Cut an open notch in the R and a second crossbar in the 3. Let the set round
# overshoot cap/baseline by one unit to keep the straight stems visually level.
GLYPHS = {
" ": (20, ""),
"A": (67, "M0 100L17 0H50L67 100H43L41 82H25L22 100ZM27 63H39L33 21Z"),
"B": (59, "M0 0H36Q57 0 57 20V35Q57 46 47 49Q59 52 59 65V80Q59 100 38 100H0ZM23 18V41H29Q34 41 34 36V23Q34 18 29 18ZM23 58V82H30Q36 82 36 76V64Q36 58 30 58Z"),
"C": (58, "M58 39H35V25Q35 18 29 18Q23 18 23 25V75Q23 82 29 82Q35 82 35 75V59H58V77Q58 101 29 101Q0 101 0 77V23Q0 -1 29 -1Q58 -1 58 23Z"),
"D": (59, "M0 0H31Q59 0 59 25V75Q59 100 31 100H0ZM23 19V81H29Q36 81 36 74V26Q36 19 29 19Z"),
"E": (49, "M0 0H49V20H23V40H46V59H23V80H49V100H0Z"),
"F": (49, "M0 0H49V20H23V42H45V62H23V100H0Z"),
"G": (60, "M60 34H37V24Q37 18 30 18Q23 18 23 25V75Q23 82 30 82Q37 82 37 75V61H29V43H60V77Q60 101 30 101Q0 101 0 77V23Q0 -1 30 -1Q60 -1 60 23Z"),
"H": (61, "M0 0H23V39H38V0H61V100H38V59H23V100H0Z"),
"I": (23, "M0 0H23V100H0Z"),
"J": (53, "M30 0H53V77Q53 101 26 101Q0 101 0 79V61H20V77Q20 82 25 82Q30 82 30 77Z"),
"K": (65, "M0 0H23V39L40 0H65L43 46L65 100H40L27 64L23 72V100H0Z"),
"L": (47, "M0 0H23V80H47V100H0Z"),
"M": (84, "M0 0H31L42 59L53 0H84V100H63V41L51 100H33L21 41V100H0Z"),
"N": (62, "M0 0H23L41 54V0H62V100H40L21 46V100H0Z"),
"O": (60, "M0 23Q0 -1 30 -1Q60 -1 60 23V77Q60 101 30 101Q0 101 0 77ZM23 25V75Q23 82 30 82Q37 82 37 75V25Q37 18 30 18Q23 18 23 25Z"),
"P": (58, "M0 0H33Q58 0 58 22V44Q58 67 33 67H23V100H0ZM23 19V48H29Q35 48 35 42V25Q35 19 29 19Z"),
"Q": (63, "M0 23Q0 -1 30 -1Q60 -1 60 23V77Q60 86 55 91L64 99L52 111L40 100Q36 101 30 101Q0 101 0 77ZM23 25V75Q23 82 30 82Q37 82 37 75V25Q37 18 30 18Q23 18 23 25Z"),
"R": (61, "M0 0H33Q58 0 58 22V41Q58 55 48 60L62 100H38L27 65H23V100H0ZM23 19V46H29Q35 46 35 40V25Q35 19 29 19Z"),
"S": (58, "M0 64H22V76Q22 83 29 83Q36 83 36 77V73Q36 67 27 61L15 53Q0 43 0 30V23Q0 -1 29 -1Q57 -1 57 22V34H35V24Q35 17 29 17Q23 17 23 23V26Q23 31 30 36L44 46Q58 56 58 70V77Q58 101 29 101Q0 101 0 78Z"),
"T": (56, "M0 0H56V20H40V100H16V20H0Z"),
"U": (59, "M0 0H23V75Q23 82 30 82Q36 82 36 75V0H59V77Q59 101 30 101Q0 101 0 77Z"),
"V": (65, "M0 0H24L33 72L42 0H65L48 100H17Z"),
"W": (91, "M0 0H22L28 66L37 0H55L64 66L70 0H91L78 100H53L46 43L38 100H13Z"),
"X": (62, "M0 0H24L32 31L40 0H62L45 49L62 100H38L30 68L22 100H0L17 50Z"),
"Y": (64, "M0 0H23L33 40L42 0H64L44 65V100H20V65Z"),
"Z": (53, "M0 0H53V17L25 80H53V100H0V83L28 20H0Z"),
"1": (42, "M0 14L22 0H40V100H17V27L0 36Z"),
"2": (57, "M0 37V22Q0 -1 28 -1Q56 -1 56 22V30Q56 42 46 55L25 80H56V100H0V82Q0 75 6 68L26 43Q33 35 33 29V24Q33 18 28 18Q22 18 22 24V37Z"),
"3": (57, "M0 33V22Q0 -1 28 -1Q56 -1 56 22V35Q56 46 45 49Q57 52 57 64V78Q57 101 28 101Q0 101 0 78V65H22V76Q22 82 28 82Q34 82 34 76V65Q34 59 28 59H19V40H27Q33 40 33 34V24Q33 18 28 18Q22 18 22 24V33Z"),
"4": (61, "M0 61L27 0H54V61H61V79H54V100H32V79H0ZM19 61H32V30Z"),
"5": (58, "M2 0H55V19H22V40Q28 34 37 34Q56 34 56 53V78Q56 101 28 101Q0 101 0 78V67H22V76Q22 82 28 82Q34 82 34 76V57Q34 51 28 51Q22 51 22 57V59H2Z"),
"6": (58, "M0 22Q0 -1 29 -1Q56 -1 56 21V29H35V23Q35 17 29 17Q23 17 23 23V42Q28 36 39 36Q57 36 57 57V78Q57 101 29 101Q0 101 0 78ZM23 59V76Q23 82 29 82Q35 82 35 76V59Q35 53 29 53Q23 53 23 59Z"),
"7": (53, "M0 0H53V16L29 100H5L31 20H0Z"),
"8": (58, "M1 21Q1 -1 29 -1Q57 -1 57 21V35Q57 46 47 49Q58 53 58 64V78Q58 101 29 101Q0 101 0 78V64Q0 53 11 49Q1 46 1 35ZM23 23V35Q23 41 29 41Q35 41 35 35V23Q35 17 29 17Q23 17 23 23ZM23 64V76Q23 82 29 82Q35 82 35 76V64Q35 58 29 58Q23 58 23 64Z"),
"9": (58, "M57 78Q57 101 28 101Q1 101 1 79V71H22V77Q22 83 28 83Q34 83 34 77V58Q29 64 18 64Q0 64 0 43V22Q0 -1 28 -1Q57 -1 57 22ZM34 41V24Q34 18 28 18Q22 18 22 24V41Q22 47 28 47Q34 47 34 41Z"),
"-": (37, "M0 43H37V60H0Z"),
"–": (49, "M0 43H49V60H0Z"),
"—": (66, "M0 43H66V60H0Z"),
"+": (56, "M0 39H19V19H37V39H56V57H37V77H19V57H0Z"),
".": (22, "M0 79H22V100H0Z"),
":": (22, "M0 27H22V48H0ZM0 79H22V100H0Z"),
"•": (22, "M0 40H22V61H0Z"),
"/": (45, "M0 105L29 -5H46L17 105Z"),
"!": (23, "M0 0H23L20 71H3ZM1 79H22V100H1Z"),
"'": (17, "M0 0H17L11 27H0Z"),
"’": (17, "M0 0H17L11 27H0Z"),
",": (22, "M0 79H22V99L10 111H0L7 100H0Z"),
"…": (78, "M0 79H22V100H0ZM28 79H50V100H28ZM56 79H78V100H56Z"),
"[": (34, "M0 -5H34V10H18V90H34V105H0Z"),
"]": (34, "M0 -5H34V105H0V90H16V10H0Z"),
"(": (33, "M33 -6V8Q18 13 18 40V60Q18 87 33 92V106Q0 103 0 63V37Q0 -3 33 -6Z"),
")": (33, "M0 -6Q33 -3 33 37V63Q33 103 0 106V92Q15 87 15 60V40Q15 13 0 8Z"),
"×": (57, "M0 31L11 20L29 38L46 20L57 31L40 49L57 67L46 78L29 60L11 78L0 67L17 49Z"),
"<": (51, "M0 42L51 14V34L20 50L51 66V86L0 58Z"),
">": (51, "M0 14L51 42V58L0 86V66L31 50L0 34Z"),
"°": (40, "M0 17Q0 -2 20 -2Q40 -2 40 17Q40 36 20 36Q0 36 0 17ZM12 17Q12 25 20 25Q28 25 28 17Q28 9 20 9Q12 9 12 17Z"),
"%": (90, "M0 15Q0 -1 18 -1Q36 -1 36 15V30Q36 46 18 46Q0 46 0 30ZM13 15V30Q13 35 18 35Q23 35 23 30V15Q23 10 18 10Q13 10 13 15ZM16 100L60 0H74L30 100ZM54 70Q54 54 72 54Q90 54 90 70V85Q90 101 72 101Q54 101 54 85ZM67 70V85Q67 90 72 90Q77 90 77 85V70Q77 65 72 65Q67 65 67 70Z"),
"∞": (114, "M0 50Q0 15 30 15Q45 15 57 34Q70 15 85 15Q114 15 114 50Q114 85 85 85Q71 85 57 67Q43 85 29 85Q0 85 0 50ZM19 50Q19 65 30 65Q37 65 46 50Q37 35 30 35Q19 35 19 50ZM68 50Q79 65 85 65Q95 65 95 50Q95 35 85 35Q79 35 68 50Z"),
"?": (54, "M0 34V22Q0 -1 26 -1Q54 -1 54 22V31Q54 40 46 48L36 59V70H14V58Q14 51 20 45L29 35Q32 32 32 27V23Q32 17 27 17Q21 17 21 23V34ZM14 79H36V100H14Z"),
}
GLYPHS["0"] = GLYPHS["O"]

def outlines(path):
    """Parse only absolute commands used by the engravings above."""
    it = iter(re.findall(r"[A-Z]|-?\d+", path))
    contours = []
    for token in it:
        if token == "Z":
            continue
        if token == "M":
            contours.append([])
        if token == "Q":
            contours[-1].append((int(next(it)), int(next(it)), False))
        if token != "V":
            x = int(next(it))
        if token != "H":
            y = int(next(it))
        contours[-1].append((x, y, True))
    return contours


def pad(data):
    return data + bytes(-len(data) % 4)


def checksum(data):
    return sum(int.from_bytes(data[i:i+4], "big") for i in range(0, len(data), 4)) & 0xffffffff


def ttf():
    # A compact unhinted TrueType. Format 4 character map, simple quadratic
    # outlines, signed 16-bit coordinate deltas, fixed revision timestamp.
    glyf, hmtx, loca, tables = b"", b"", b"", {}
    glyph_ids = {}
    order = [None, *sorted(GLYPHS)]
    n = len(order)
    xmax = 0
    for gid, key in enumerate(order):
        if key is not None:
            glyph_ids[ord(key)] = gid
        width, path = GLYPHS.get(key, (52, "M0 100V0H52V100ZM8 92H44V8H8Z"))
        loca += pack(">I", len(glyf))
        contours = outlines(path)
        if not contours:
            hmtx += pack(">Hh", width * 8 + 64, 0)
            continue
        vertices = [(x * 8 + 32, 800 - y * 8, is_on)
                    for curve in contours for x, y, is_on in curve]
        xs, ys, on = zip(*vertices)
        xmax = max(xmax, max(xs))
        hmtx += pack(">Hh", width * 8 + 64, min(xs))
        shape = pack(">5h", len(contours), min(xs), min(ys), max(xs), max(ys))
        idx = -1
        for curve in contours:
            idx += len(curve)
            shape += pack(">H", idx)
        shape += b"\0\0" + bytes(on)
        for coords in (xs, ys):
            previous = 0
            for value in coords:
                shape += pack(">h", value - previous)
                previous = value
        glyf += pad(shape)
    tables["glyf"] = glyf
    tables["loca"] = loca + pack(">I", len(glyf))
    tables["hmtx"] = hmtx
    tables["head"] = pack(">IIIIHHqq4h3H2h", 65536, 65536, 0, 0x5f0f3cf5,
                          3, 1000, 3858883200, 3858883200, 32, -88, xmax, 840, 0, 7, 2, 1, 0)
    tables["hhea"] = pack(">I3hH11hH", 65536, 900, -120, 0, xmax + 32, 32, 24, xmax, 1, 0,
                          0, 0, 0, 0, 0, 0, n)
    tables["maxp"] = pack(">I14H", 65536, n, 90, 8, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
    tables["post"] = pack(">IIhhIIIII", 3 << 16, 0, -82, 42, 0, 0, 0, 0, 0)
    tables["OS/2"] = (pack(">Hh3H11h", 4, 520, 900, 3, 0, 680, 680, 0, 75, 680, 680, 0, 350, 66, 300, 0)
                       + bytes([2, 11, 10, 6, 2, 2, 2, 2, 2, 4]) + pack(">IIII", 3 | (1<<31), 1<<6, 0, 0)
                       + b"COBI" + pack(">3H3hHH2I2h3H", 192, 32, max(glyph_ids), 900, -120, 0, 900,
                                         120, 0, 0, 800, 800, 0, 32, 1))
    # Same display caps for mixed-case revision IDs on export targets
    # without an operating-system fallback font.
    glyph_ids.update({code+32: glyph_ids[code] for code in range(65,91)})
    segments = [*sorted(glyph_ids), 65535]
    count = len(segments)
    power = count.bit_length()-1
    cmap = pack(">7H", 4, 16 + 8 * count, 0, 2*count, 2<<power, power, 2*count-(2<<power))
    codes = b"".join(pack(">H", code) for code in segments)
    cmap += codes + bytes(2) + codes
    cmap += b"".join(pack(">H", (glyph_ids.get(code, 0) - code) & 65535) for code in segments)
    tables["cmap"] = pack(">HHHHI", 0, 1, 3, 1, 12) + cmap + bytes(2 * count)
    names = ["Original Cobie project lettering", "Civic Brass", "Regular",
             "COBI:Civic Brass Regular:1.0", "Civic Brass", "Version 1.00", "CivicBrass"]
    name = pack(">3H", 0, len(names), 6 + 12 * len(names))
    string_data = b""
    for i, text in enumerate(names):
        encoded = text.encode("utf-16-be")
        name += pack(">6H", 3, 1, 1033, i, len(encoded), len(string_data))
        string_data += encoded
    tables["name"] = name + string_data
    count = len(tables)
    header = pack(">I4H", 65536, count, 128, 3, count*16-128)
    body = b""
    for tag, block in sorted(tables.items()):
        offset = 12 + 16*count + len(body)
        if tag == "head":
            correction = offset + 8
        header += pack(">4sIII", tag.encode(), checksum(pad(block)), offset, len(block))
        body += pad(block)
    output = header + body
    delta = (0xb1b0afba - checksum(output)) & 0xffffffff
    (TARGET / "brass.ttf").write_bytes(output[:correction] + pack(">I", delta) + output[correction+4:])


def word(text, width, top, left, height, fill, stroke, thickness, shift=0):
    size = sum(GLYPHS[c][0] + 7 for c in text) - 7
    lines = [f'<g transform="translate({left} {top+shift}) scale({width/size:.5f} {height/100:.5f})" fill="{fill}" stroke="{stroke}" stroke-width="{thickness}" stroke-linejoin="round">']
    x = 0
    for c in text:
        advance, shape = GLYPHS[c]
        if text == "COBIE" and c == "O":
            shape = "M0 24Q0 -1 30 -1Q60 -1 60 24V76Q60 101 30 101Q0 101 0 76Z"
        if text == "NUKEM" and c == "K":
            shape = "M0 0H23V39L40 0H66L41 42L50 42L43 53L66 100H40L27 64L23 72V100H0Z"
        lines.append(f'<path transform="translate({x} 0)" d="{shape}"/>')
        x += advance + 7
    lines.append('</g>')
    return "\n".join(lines)


def mark():
    svg = ['''<svg xmlns="http://www.w3.org/2000/svg" width="1440" height="864" viewBox="-38 -40 676 406">
<!-- Blue Hour • regatta lockup. Drawn by assets/source/ui/blue_hour/lettering.py -->
<defs>
<linearGradient id="pearl" x2="0" y2="1">
<stop stop-color="#ffffff"/><stop offset=".1" stop-color="#fffdfa"/>
<stop offset=".67" stop-color="#fffae2"/><stop offset=".68" stop-color="#e8f2df"/>
<stop offset=".99" stop-color="#a8e3dc"/></linearGradient>
<linearGradient id="medal" x2=".08" y2="1">
<stop stop-color="#fff6ae"/><stop offset=".16" stop-color="#ffe65e"/>
<stop offset=".62" stop-color="#ffbc22"/><stop offset=".63" stop-color="#ff991e"/>
<stop offset=".98" stop-color="#f9651c"/></linearGradient>
<linearGradient id="felt" x2=".7" y2=".82">
<stop stop-color="#fffd97"/><stop offset=".52" stop-color="#ffdf38"/>
<stop offset="1" stop-color="#ff921d"/></linearGradient>
</defs>
<g transform="matrix(1 -.088 -.177 1 34 21)">
<path fill="#60f7de" d="M1 127L136 119L125 127ZM432 76L554 16L505 67L575 55L483 118ZM36 300L103 320L-9 331Z"/>
<path fill="#ffb528" d="M45 86L-12 56L43 70ZM505 38L524 10L522 33ZM576 77L532 101L536 88Z"/>
<path fill="#132445" d="M27 165L564 158L550 279L416 319L54 319Z"/>''']
    for text, width, top, left, height, fill in [("COBIE", 440, 37, 74, 125, "url(#pearl)"),
                                                ("NUKEM", 509, 177, 35, 117, "url(#medal)")]:
        for face, stroke, thickness, shift in [
                ("#081128", "#081128", 19, 13), ("#0d5266", "#0d5266", 16, 15),
                ("#09152c", "#09152c", 17, 8), ("#0b1830", "#0b1830", 16, 0),
                ("#09152c", "#09152c", 7, 0), ("#286578", "#286578", 2.2, 7),
                ("#fff3b5", "#fff3b5", 1.4, 0), (fill, "none", 0, 2)]:
            svg.append(word(text, width, top, left, height, face, stroke, thickness, shift))
    # Seam double curvature is designed to read at both 200 and 1400 pixels.
    svg.append('''<ellipse cx="228" cy="101" rx="43" ry="48" fill="#0c1932"/>
<circle cx="228" cy="101" r="36" stroke="#ffd847" stroke-width="3" fill="url(#felt)"/>
<path fill="#fff8dd" d="M195 86Q231 86 219 136L211 133Q224 96 192 94ZM235 66Q220 102 264 103L263 109Q214 109 227 65Z"/>
<path fill="#fff" d="M196 83Q209 65 225 66L216 71L227 69Z"/>
<path fill="#b8ecde" d="M100 127L115 123L156 127L98 131ZM418 69L472 71L445 74L409 74Z"/>
<path fill="#09152c" d="M114 88L44 89L126 84L78 88ZM110 105L18 109L119 109ZM452 148L560 144L495 143L501 145ZM486 211L583 209L579 211L494 215ZM377 250L412 252L408 251L438 248ZM69 289L103 245L87 273ZM510 275L541 240L529 261ZM334 194L359 177L342 184Z"/>
<path fill="#ffcd30" d="M61 306L535 315L468 324L124 318L-3 304Z"/>
<path fill="#fffae9" d="M75 24L83 57L116 66L83 74L75 109L66 74L33 66L66 57ZM502 133L507 150L530 156L507 161L502 182L497 161L473 156L496 150Z"/>
<path fill="#71ffe0" d="M48 8L51 21L67 24L51 28L48 42L44 28L30 24L44 22ZM554 275L562 299L586 306L561 311L554 338L547 312L519 306L548 299Z"/>
</g></svg>''')
    (TARGET / "wordmark.svg").write_text("\n".join(svg) + "\n")


if __name__ == "__main__":
    ttf()
    mark()
