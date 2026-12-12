#!/usr/bin/env python3
"""Original Blue Hour backcloths. Pure vector paths, reproducible with Python 3.
All shapes are laid in by hand with a fixed stream for texture, clouds and stands.
"""
import math
from pathlib import Path
from random import Random

TARGET = Path(__file__).resolve().parents[3] / "ui" / "blue_hour"
rng = Random()
emit = []
put = emit.append


def stop(name, *colors, direction='x2="0" y2="1"'):
    put(f'<linearGradient id="{name}" {direction}>')
    for i, c in enumerate(colors):
        alpha = ""
        if len(c) == 8:
            alpha = f' stop-opacity="{int(c[-2:], 16)/255:.2f}"'
        put(f'<stop offset="{i/(len(colors)-1):.3f}" stop-color="#{c[:6]}"{alpha}/>')
    put('</linearGradient>')


def paint(c):
    return f'url(#{c[1:]})' if c.startswith("@") else "#" + c


def group(transform="", opacity=1):
    put(f'<g transform="{transform}" opacity="{opacity}">')


def end():
    put("</g>")


def path(c, d, opacity=1):
    put(f'<path fill="{paint(c)}" d="{d}" opacity="{opacity}"/>')


def line(c, d, width=2, alpha=1):
    put(f'<path fill="none" stroke="{paint(c)}" stroke-width="{width}" d="{d}" opacity="{alpha}"/>')


def rect(c, x, y, w, h, opacity=1):
    put(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{paint(c)}" opacity="{opacity}"/>')


def disk(c, x, y, r, opacity=1):
    put(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{paint(c)}" opacity="{opacity}"/>')


def glow(c, x, y, r, strength=1):
    disk("@" + c, x, y, r, strength)


def star(x, y, size, col="fff8ca"):
    group(f'translate({x} {y}) scale({size/10:g})')
    path(col, "M0 -12L2 -2L10 0L2 2L0 12L-2 2L-10 0L-2 -2Z")
    end()


def start(name, sky, seed):
    emit.clear()
    rng.seed(seed)
    put(f'<svg xmlns="http://www.w3.org/2000/svg" width="1920" height="810" viewBox="0 0 1920 810">\n<!-- {name} | assets/source/ui/blue_hour/parks.py -->\n<defs>')
    stop("sky", *sky)
    stop("field", "237470", "135159", "0d2b43", "091127")
    stop("dark", "111e46", "09162e", "080b22")
    stop("beam", "fff4c1ac", "ffc45755", "ff8e3100")
    stop("pool", "fff8de98", "a7f7e655", "a7f7e600")
    stop("ink", "080d2600", "071128f6")
    stop("cloud", "1b2962", "1c5998", "39b2b2")
    stop("awning", "132b42", "11656d")
    stop("cedar", "802823", "b5461c", "ec7d27")
    stop("window", "fc7c1c", "ffdc4c", "fffeae")
    stop("medal", "fff5aa", "ffcd27", "ff7c12")
    stop("sea", "185b75", "152c5b", "090f2a")
    stop("night", "10193c00", "11173e92", "080c22f3", direction='x2="1" y2="0"')
    for key, c in [("sun", "ffb52d"), ("frost", "75f5fb"), ("halo", "fff8c5"), ("ruby", "ff472b"), ("violet", "be50ea")]:
        put(f'<radialGradient id="{key}"><stop stop-color="#{c}"/><stop offset=".34" stop-color="#{c}" stop-opacity=".48"/><stop offset="1" stop-color="#{c}" stop-opacity="0"/></radialGradient>')
    put("</defs>")
    rect("@sky",0,0,1920,810)


def save(name):
    put('</svg>')
    (TARGET / f"{name}.svg").write_text("\n".join(emit)+"\n")


def cut(mark, name, x, y, w, h):
    """Move a group to its own small transparent, tightly cropped cel."""
    defs = emit[1:emit.index("</defs>")+1] if any("url(#" in s for s in emit[mark:]) else []
    header = f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{x} {y} {w} {h}">'
    if defs:
        header += "\n<defs>"
    (TARGET / f"{name}.svg").write_text("\n".join([header, *defs, *emit[mark:], "</svg>"])+"\n")
    del emit[mark:]


def sky_streaks(count, top, bottom, palette):
    for _ in range(count):
        x = rng.randint(-200, 1880)
        y = rng.randint(top, bottom)
        w = rng.randint(60, 420)
        h = rng.randint(4, 28)
        path(rng.choice(palette),
             f"M{x} {y}l{w*3//4} {-h}l{-w//5} {h//2}l{w//2} -2l{-w//2} {h//4}Z",
             rng.choice((.14,.22,.33)))


def stars(n, height):
    for i in range(n):
        x, y = rng.randrange(1920), rng.randrange(height)
        if i % 23 == 0:
            star(x, y, rng.randint(3, 7))
        else:
            disk("d3fbfa", x, y, rng.choice([.6,1,1.3,2]),rng.choice([.28,.4,.65,.86]))


def crest(x, y, r, col):
    group(f'translate({x} {y}) scale({r/40:g})')
    path(col, "M-28 17C-31 7 -9 -5 -8 -9Q0 -17 9 -9Q13 -2 26 11C37 32 14 29 5 26C-11 22 -26 40 -28 17Z")
    for a, b, rot in [(-26, -10, -30), (-10,-25,-14), (11,-24,15), (26,-9,28)]:
        put(f'<ellipse cx="{a}" cy="{b}" rx="7" ry="10" fill="#{col}" transform="rotate({rot} {a} {b})"/>')
    end()


def ridge(y, distance, color):
    shape = f"M-100 {y}"
    for x in range(-80, 2040, 36):
        h = math.sin(x / 160 + y / 46) + .47 * math.sin(x / 59) + .25 * math.cos(x / 23)
        shape += f"L{x} {round(y + distance*h + rng.randrange(-9,9))}"
    path(color, shape + "V814H-100Z")


def fir_path(x, y, h):
    points = []
    for s in (-1, 1):
        side = []
        for at, ratio in [(.16,.029),(.15,.014),(.25,.058),(.22,.029),(.38,.082),
                          (.33,.036),(.46,.077),(.45,.058),(.53,.103),(.48,.049),
                          (.66,.099),(.64,.092),(.70,.126),(.65,.071),(.82,.121),
                          (.78,.107),(.89,.159),(.82,.098),(.97,.177),(1,.051)]:
            side.append(f"L{round(x+s*h*ratio)} {round(y+(at-1)*h)}")
        points += side if s < 0 else reversed(side)
    return f"M{x} {y-h}" + "".join(points) + "Z"


def forest(y, spacing, low, high, col, gap=0):
    shape = ""
    for x in range(0,1940,spacing):
        x += rng.randint(-8,8)
        h = rng.randint(low,high)
        if abs(x-1220) < gap:
            h = int(h*.36)
        shape += fir_path(x, y, h)
    path(col, shape)


def ripples(top, bottom, start_x, radius, count, palette, amount=.7):
    for i in range(count):
        y = rng.randrange(top, bottom)
        scale = (y-top)/(bottom-top)
        x = int(start_x + rng.uniform(-radius,radius) * (.42 + scale))
        width = int(rng.uniform(6, 55)*(scale+.6))
        height = rng.randint(1, 4)
        path(rng.choice(palette), f"M{x} {y}l{width} {-height}l{-width//3} {height}l{-width} 1Z",
             round(amount * rng.uniform(.32,1),2))


def floodlights(x, y, size, angle, casts=True):
    group(f"translate({x} {y}) scale({size}) rotate({angle})")
    if casts:
        path("@pool", "M-78 -22L73 -22L355 606L-268 607Z",.32)
    path("081332","M-18 638L-7 9H7L19 638ZM-62 20L-2 69L63 20L-2 85Z")
    path("6395a7","M3 25L9 29L19 638H9Z")
    for ystep in range(57,430,28):
        rect("203750",-17,ystep,35,5)
        rect("89b9bf",-17,ystep,35,1)
    rect("0a1533",-99,-46,198,92)
    rect("5e7580",-92,-39,184,78)
    rect("162744",-89,-36,178,72)
    for xstep in range(-72,73,36):
        for ystep in (-17,17):
            disk("0b1c34",xstep,ystep,17)
            disk("ffca49",xstep,ystep,15)
            disk("ffffdc",xstep,ystep,12.5)
            glow("halo",xstep,ystep,30,.56)
    glow("sun",0,0,200,.28)
    glow("halo",0,-12,120,.27)
    path("fff3be","M-221 8L-73 5L247 6L58 8Z",.6)
    star(35,-18,23)
    end()


def cedar(x, y, s):
    group(f"translate({x} {y}) scale({s})")
    # Cedar equipment barn, rim-lit windows and a half-open permit desk.
    path("081534","M-180 0V-180L-220 -172L-222 -192L-30 -324L321 -263L476 -122L471 -104L456 -109V-28Z")
    path("0d485b","M-30 -317L320 -257L453 -144L173 -181Z")
    for x in range(0,300,38):
        path("16717a",f"M{x} {-311+x//6}l191 133l8 2Z")
    path("278c90","M-28 -315L319 -257L330 -248L-26 -311Z")
    path("5d322b","M168 -176L444 -127V-32L169 -7Z")
    for i in range(22):
        rect("89452c",178+i*12,-163+i*2,3,150-i*2.7)
    path("152237","M177 -112L439 -91V-61L177 -69Z")
    for i in range(8):
        a = i * 32
        rect("@window",186+a,-105+i*2,18,27-i)
        rect("904129",186+a,-97+i*1.5,18,2)
    path("a5552b","M-170 -190L-29 -289L153 -173V-8L-170 -5Z")
    for j in range(-164,149,12):
        length = 290 - abs(j+29)*.65
        rect("69302a",j,-int(length),4,int(length)-10)
    path("142034","M-187 -195L-32 -302L176 -174V-144L-35 -264L-181 -165Z")
    path("ffb02c","M-226 -190L-33 -325L171 -182L167 -174L-32 -314L-228 -179Z")
    path("ffd874","M-225 -191L-32 -328L175 -183L170 -181L-32 -321L-229 -189Z")
    rect("112032",-100,-160,182,156)
    rect("@window",-85,-149,152,145)
    for i in range(5):
        rect("b75e2b",-85,-146+i*10,152,4)
        rect("fffcdc",-85,-141+i*10,152,1)
    rect("0f2430",-74,-72,42,68)
    rect("213b3b",-51,-51,44,47)
    path("192b34","M53 -76L67 -90V-4H49Z")
    rect("233948",-169,-128,53,70)
    rect("@window",-163,-122,40,57)
    rect("213742",-159,-95,37,5)
    rect("253448",95,-128,46,70)
    rect("@window",101,-122,35,57)
    rect("233948",103,-95,36,5)
    for i in (-107,90):
        rect("ffb241",i,-162,6,157)
    rect("12273a",-81,-178,141,14)
    rect("fff7bb",-77,-175,133,7)
    glow("sun",-18,-132,161,.54)
    glow("halo",-15,-35,123,.26)
    disk("ffcc4b",-15,-222,38)
    disk("0c293a",-15,-222,33)
    crest(-15,-222,28,"ffc544")
    for i in (-126,110,161):
        rect("162335",i,-47,8,43)
        rect("ffbd2e",i,-44,8,8)
    end()


def fence(y, h, col="101f36"):
    lines = ""
    for i in range(-120,2030,23):
        lines += f"M{i} {y}l{h} {-h}M{i} {y}l{-h} {-h}"
    line(col, lines, 1.3, .7)
    rect(col,0,y-h,1920,6)
    rect("689eab",0,y-h,1920,1)
    for i in range(0,1920,116):
        rect(col,i,y-h-9,9,h+10)
        rect("43717b",i+6,y-h-5,2,h)


def turf(y, vanishing_x):
    rect("@field",0,y,1920,820-y)
    for i in range(-6,7):
        path("041732", f"M{vanishing_x+i*111} {y}h52L{vanishing_x+i*420+186} 810h-210Z",.24)
    for i in range(26):
        x = rng.randint(0,1920)
        d = rng.randint(y,810)
        path("09293e",f"M{x} {d}l80 -4l50 5l-23 2l41 3l-248 4Z",.54)
    line("b0f6ce",f"M0 {y+38}H1920M0 {y+102}H1920",3,.54)
    for sc in (-1, 1):
        path("e2ffe1",f"M{vanishing_x+sc*62} {y}L{vanishing_x+sc*462} 810h{sc*49}L{vanishing_x+sc*68} {y}Z",.56)
    ripples(y,798,vanishing_x,190,67,["ff9325","ffce4f","fffaac"])
    ripples(y,810,982,1520,170,["1b888a","254764","2b9891"],.5)

def front():
    start("Still open | Salmon Creek",
          ["08152e","172862","2059ae","2d9ed1","ffad72","ffc67a"], 58)
    glow("sun",670,580,535,.58)
    glow("frost",380,394,508,.64)
    # A strip of late sunshine between running cloud banks.
    path("245ca2","M0 0H1920V274L1424 342L1355 342L1124 381L1182 362L934 387L765 374L535 421L577 397L270 441L0 440Z")
    path("193575","M0 0H1920V192L1665 300L1362 337L1399 321L1165 339L1275 295L962 326L933 309L802 358L674 343L586 371L430 353L245 394L178 388L0 445Z")
    path("102655","M0 0H1920V190L1535 250L1644 211L1200 305L1183 271L892 287L963 256L654 280L782 236L633 229L687 201L535 223L397 193L263 256L295 186L100 243L0 230Z")
    path("081535","M0 0H1920V197L1621 159L1547 196L1389 159L1109 181L1198 142L1050 134L1117 110L812 144L893 109L622 127L544 105L385 165L457 128L277 163L343 134L145 153L245 112L0 148Z")
    stars(107,301)
    sky_streaks(42,160,420,["2d75aa","36a8da","70ffe1","2484c0"])
    sky_streaks(34,423,553,["ffa468","ffe798","ffe8c4","3b6095"])
    glow("frost",523,400,414,.73)
    disk("ffcf67",593,490,330)
    disk("ffda7d",593,490,321)
    for k in range(7):
        x = round(math.sqrt(320**2-(k*21)**2))
        rect("ffb464",593-x,490+k*21,x*2,k+5,.82)
    path("4cbecb","M15 424L347 346L432 339L295 363L373 363L70 432Z")
    path("ffedbf","M117 321L429 280L294 302L461 300L306 317Z")
    path("ffe58a","M65 430L440 365L297 407L388 403L99 457Z")
    path("42c1d4","M849 246L1030 214L1026 218L957 238L1144 232L848 260Z")
    path("fff6bd","M753 170L1054 128L916 156L968 151L926 165Z")
    ridge(517,70,"465b96")
    ridge(553,60,"20517e")
    forest(603,25,53,160,"1c4568")
    ridge(608,39,"1c4167")
    forest(691,32,92,193,"132f53")
    ridge(655,14,"15314d")
    forest(699,42,85,194,"0a2036")
    for x,h in [(47,484),(81,470),(134,560),(153,530),(215,420),(305,372),(924,195),(973,239),(1667,340),(1719,312),(1775,420),(1821,396),(1883,620)]:
        path("0b192e",fir_path(x,707,h))
    floodlights(945,491,.46,-5)
    floodlights(1580,415,.8,-4)
    fence(688,80)
    turf(692,1167)
    cedar(1172,703,.43)
    path("@ink","M0 695H1920V810H0Z",.48)
    floodlights(338,176,1.08,10)
    # Curved stream of reflected light toward the start line.
    line("fce8a2","M51 362Q438 156 1061 98",4,.54)
    line("ffe0ac","M106 350Q438 163 1026 102",2,.43)
    path("fff7d8","M82 332L467 197L298 246Z")
    for _ in range(36):
        x = rng.randrange(335,1150)
        y = int(340-0.23*x+rng.uniform(-40,30))
        disk("fff3a7",x,y,rng.choice([1,1.5,2.2,3.3]),.9)
    for x,y,r in [(292,328,10),(380,348,19),(434,171,15),(807,212,14),(886,449,12),(464,70,18),(828,610,14),(1040,87,10),(1599,338,5)]:
        star(x,y,r)
    save("stadium")


def creek():
    start("No dogs allowed | Blue Hour",["061334","174085","347abe","258baa","f68052","ffd388","081325"],57)
    stars(91,253)
    glow("sun",1250,326,488,.72)
    disk("ffd878",1210,280,157)
    disk("ffe499",1210,280,146)
    sky_streaks(90,66,343,["ffe391","f57a40","80cdde","164c9f","234773"])
    # A serrated ridge below a break in the storm.
    path("145180","M0 399L670 300L875 343L911 282L956 255L1052 319L1114 311L1209 336L1323 259L1349 268L1380 216L1478 264L1514 243L1647 350L1920 307V589H0Z")
    path("94c2cb","M1140 397L1323 259L1349 268L1380 216L1408 231L1382 228L1378 258L1359 254L1369 279L1326 267Z")
    ridge(359,45,"174066")
    forest(451,21,51,174,"123a5c")
    ridge(412,20,"113056")
    forest(504,32,88,220,"09223d",192)
    for x,h in ((42,400),(116,488),(706,390),(775,300),(827,248),(1560,320),(1698,420),(1820,487)):
        path("081b35",fir_path(x,528,h))
    floodlights(988,174,.9,7)
    floodlights(1497,208,.63,-5)
    fence(481,102)
    turf(481,1226)
    cedar(1235,487,.73)
    # Reflections interrupted by field stripes.
    path("@beam","M1173 484L1280 480L1539 763L961 764Z",.72)
    ripples(485,669,1217,174,73,["ffedb3","ffba3c","ffd364"])
    # The first rule is left in the rain.
    group("translate(885 408) rotate(-8)")
    rect("111732",-10,0,25,440)
    rect("94b2b4",9,16,6,410)
    rect("0a1428",-89,-100,178,192)
    rect("b1d5d1",-81,-92,162,176)
    rect("ffefc9",-74,-85,148,162)
    disk("eb4726",0,-4,66)
    disk("fff1d1",0,-4,52)
    crest(0,-4,47,"132639")
    line("e73f24","M-45 -49L45 41",15)
    for y in (-81,73):
        disk("133957",0,y,3)
    end()
    # The prize.
    group("translate(1310 177) rotate(-17)")
    glow("sun",0,0,134,.84)
    path("ffbd30","M-513 43Q-290 -15 0 -13V9Q-279 -17 -513 43Z")
    path("fff5b2","M-368 16Q-161 -11 0 -9V-2Q-117 -9 -368 16Z")
    path("fff5b2","M-287 -5L-73 -25L-116 -18Z")
    disk("ffef8e",0,0,35)
    disk("@medal",0,0,31)
    line("fffad1","M-28 -15Q0 -15 -10 31M9 -29Q3 6 31 7",5)
    star(21,-19,13)
    end()
    save("creek")




def highrise(x, base, w, h, c, windows, beacon):
    y = base-h
    rect(c,x,y,w,h)
    rect("071432",x+w*.72,y,w*.28,h,.56)
    path("43b7c8",f"M{x} {y}h{w}v3H{x}Z",.68)
    rect("142846",x+5,y-12,w*.43,12)
    if beacon:
        rect("142b48",x+w//3,y-47,3,36)
        glow("ruby",x+w//3,y-48,22,.58)
        disk("ff7854",x+w//3,y-47,3)
    for yy in range(y+10,base-5,18):
        for xx in range(x+5,x+w-10,15):
            if rng.random() > .37:
                rect(rng.choice(windows),xx,yy,9,6,rng.choice((.25,.47,.84)))


def city():
    start("Rain City ferry | Vancouver waterfront",["060d33","152867","3564aa","56ccc7","fcd99d","234262"],7)
    stars(90,200)
    sky_streaks(49,37,299,["a2bced","6865b8","9af4e9"])
    glow("violet",1108,206,378,.43)
    disk("96f4ec",1268,154,86)
    disk("b5fff7",1268,154,75)
    path("1c4079","M994 149L1243 123L1191 139L1467 132L1299 159L1264 155L896 179Z",.62)
    sky_streaks(15,148,296,["f19576","fff6c0"])
    ridge(331,45,"255386")
    for i,x in enumerate(range(45,2025,73)):
        highrise(x,443,rng.randint(54,100),rng.randint(90,205),"21557b",["53abae","5190ca","67dbdf","ffb563"],i%3==0)
    for x,w,h in [(620,105,301),(740,87,213),(816,72,281),(890,118,239),(995,119,307),
                  (1113,89,223),(1213,68,165),(1460,72,272),(1520,78,176),(1622,123,305),
                  (1745,52,299),(1800,79,191),(1880,71,231)]:
        highrise(x,422,w,h,"112b52",["53afd3","47e1e4","ffab42","ffd899"],True)
    rect("324485",1006,96,95,22)
    rect("132850",1014,87,79,9)
    rect("132850",1077,31,5,58)
    glow("ruby",1079,29,27)
    disk("fff0d7",1079,29,3)
    for ii in range(3):
        rect("53ffde",1005,96+6*ii,96,3)
        rect("53ffde",1004+46*ii,119,2,206,.67)
    # The pet hearing office, hovering over the peninsula.
    rect("0d1a37",1377,146,35,265)
    rect("365487",1387,144,11,259)
    rect("0e2341",1390,61,5,70)
    path("08142c","M1304 146H1482L1452 170H1338ZM1334 138L1354 114H1422L1458 138Z")
    path("ec5e42","M1310 142L1348 134H1432L1476 142L1459 154H1325Z")
    rect("ffa458",1324,140,139,8)
    for i in range(13):
        rect("702943",1334+10*i,138,3,11)
    glow("ruby",1392,61,27)
    disk("ffb093",1392,61,3)
    for i in range(0,1980,130):
        rect("0c223d",i,363,119,59)
        rect("ffbe69",i,369,115,4)
    # An original dock crane over the car ferry.
    group("translate(1495 260) scale(-.96 .95)")
    path("0a253c","M-12 180L16 -25H46L77 180H45L30 33L10 180Z")
    path("ff8048","M-7 155L17 -24H22L1 156Z")
    path("142242","M-79 -34H214V-14H-79ZM2 -29L26 -88H34L59 -34Z")
    rect("ffae4d",-81,-34,294,5)
    for i in range(13):
        path("b95433",f"M{-73+22*i} -16l8 -13h4l-8 13Z")
    line("091633","M-31 -31L28 -86L198 -31M176 -31V78M189 -31V78",3)
    rect("ff9e3c",160,78,49,12)
    glow("ruby",30,-85,24)
    end()
    rect("@sea",0,418,1920,405)
    for i in range(0,2000,143):
        ripples(420,729,i,106,66,["72ece1","6cd9f7","ff9568","ffca7e"],.61)
    # Seawall steps and line of orange buoys.
    path("08152e","M510 452L878 433L1050 499L1048 562L961 576L942 631L1037 626L1226 795H510Z")
    line("69cbc7","M660 450L884 438L1050 500L811 540M960 579L794 605M1036 627L835 647",5)
    for i in range(6):
        x = 809+i*45
        y = 449+i*10
        rect("101e31",x,y-49,8,53)
        rect("d9f9da",x,y-53,8,6)
        glow("halo",x,y-52,13)
        if i:
            line("0b1a2e", f"M{x-41} {y-47}Q{x-29} {y-10} {x+4} {y-36}",4)
    ferry = len(emit)
    group("translate(1200 414) rotate(-4)")
    # Ferry in motion across the frame, in the old harbour livery.
    path("0c1b33","M-148 -130H-74V-70H-145ZM13 -145H23V-88H13Z")
    rect("e3502d",-148,-123,74,23)
    rect("ffda76",-148,-96,76,5)
    path("ffdb80","M18 -147L98 -138L16 -120Z")
    rect("d5ebd9",-194,-76,396,69)
    rect("09334b",-194,-69,396,40)
    for i in range(15):
        rect("@window",-183+i*25,-60,17,20)
    rect("f7f0c2",-71,-109,223,46)
    rect("111f37",-67,-102,213,25)
    for i in range(8):
        rect("7de4db",-61+i*26,-98,19,17)
    rect("147285",-94,-116,269,11)
    path("fff3ba","M-241 -23H147L257 -48L238 29L146 53L-170 42Z")
    path("096575","M-237 -16H143L259 -38L223 34L-175 36Z")
    path("071831","M-212 15L237 0L223 36L-179 40Z")
    for i in range(7):
        disk("fff5be",-165+i*43,-1,6)
    disk("ffcb49",158,-2,22)
    crest(158,-2,20,"09223b")
    rect("fb5137",-197,-27,37,7)
    glow("sun",225,-41,73,.78)
    star(225,-41,13)
    path("86f2e1","M-310 50L-252 28L17 46L171 38L248 13L235 28L305 14L237 43L284 49L-227 64Z",.71)
    end()
    cut(ferry, "ferry", 880, 240, 640, 272)
    glow("frost",812,423,119,.38)
    path("0a1e3a","M1440 585L1660 460L1920 418V810H1517Z")
    ripples(505,692,1270,190,75,["f2be73","88d8d8","138f93"],.76)
    save("harbour")


def hood():
    start("Last chair | Mount Hood",["091646","285499","6db4e7","ffeada","ed8165","726786"],94)
    stars(82,208)
    sky_streaks(46,72,226,["ffcfc3","7dc6dc","ffffff"])
    glow("sun",1388,207,346,.48)
    disk("fff9ca",1388,206,109)
    ridge(331,51,"526da1")
    # Break the snow mantle into planes rather than a symmetrical cone.
    path("35558b","M640 402L885 246L977 213L1019 169L1081 149L1122 93L1167 83L1200 61L1248 106L1261 134L1312 154L1351 186L1436 209L1511 233L1726 419Z")
    path("83abd4","M726 348L885 246L977 213L1019 169L1081 149L1122 93L1167 83L1200 61L1241 101L1214 99L1209 127L1176 112L1151 149L1170 139L1161 176L1124 219L1073 254L1098 228L1101 211L937 303L996 241L894 305L856 306Z")
    path("fff2eb","M862 263L880 244L975 207L1022 160L1082 142L1117 91L1163 79L1200 58L1249 100L1265 126L1312 151L1349 187L1262 143L1249 154L1215 118L1250 202L1218 171L1196 126L1181 103L1155 155L1166 112L1127 179L1134 121L1100 165L1089 157L1034 198L1072 156L1049 187L1028 187L945 236L957 227Z")
    path("ffcba2","M1110 99L1153 76L1198 57L1210 68L1182 76L1173 91L1147 92L1060 166Z")
    path("c9e3ff","M918 269L1016 212L980 250L928 287L944 268ZM1181 139L1204 164L1213 220L1263 275L1207 244L1177 177L1142 238ZM1298 179L1403 212L1352 211L1440 258L1370 244Z")
    sky_streaks(19,209,318,["ffffff","f6dcce"])
    ridge(357,40,"34558b")
    forest(412,24,53,119,"263d70")
    forest(422,36,64,177,"112a52",222)
    rect("dae9fa",0,413,1920,408)
    path("9db9d9","M0 450L466 455L993 390L1200 424L1490 366L1920 365V810H0Z")
    path("e0effc","M0 391L513 426L924 400L1137 426L795 460L448 556L0 510Z")
    path("fbf6e6","M702 497L1054 410L1352 411L1503 355L1512 419L1415 439L1113 461L826 506Z")
    path("6586c0","M752 550L1098 462L1465 390L1293 452L1432 435L1730 415L1920 565L978 684Z")
    # Lodge with two gables and secondary extension.
    group("translate(1230 418) scale(.76)")
    rect("82372a",-230,-129,453,126)
    rect("282539",-251,-29,501,38)
    rect("c4512c",-243,-71,470,35)
    for x in range(-228,241,37):
        rect("20344e",x,-139,10,121)
        rect("@window",x+11,-99,21,45)
        rect("93452a",x+11,-79,21,4)
        rect("@window",x+11,-25,19,17)
    path("2b314c","M-280 -110L-189 -228H177L293 -110Z")
    path("ecf8fc","M-278 -133L-199 -240H173L293 -137V-119H-279Z")
    path("9fc4e8","M-175 -223L-72 -226L119 -130L-276 -127Z")
    path("96432d","M-108 -164L-13 -236L73 -173V-3H-108Z")
    for x in (-98,-79,-60,-41,-22,-3,16,35,54):
        rect("5d322b",x,-168,5,141)
    path("161f41","M-151 -129L-18 -280L121 -128L94 -117L-17 -232L-128 -112Z")
    path("fffbea","M-150 -160L-16 -297L126 -154L114 -143L-15 -273L-147 -136Z")
    line("ffc965","M-126 -122L-18 -244L95 -121",6)
    rect("1a2944",-62,-118,95,121)
    rect("@window",-52,-111,75,111)
    rect("7e3021",-18,-110,7,109)
    disk("ffd349",-14,-171,33)
    disk("1c3351",-14,-171,29)
    crest(-14,-171,27,"ffd349")
    glow("sun",-14,-72,142,.66)
    end()
    for x,h in ((656,365),(755,413),(847,304),(980,227),(1005,163),(1388,215),(1498,287),(1597,339),(1753,417)):
        path("0d2040",fir_path(x,462,h))
        path("a8dbf6",fir_path(x-4,455,h//2))
    # Chairs on the last run, separated from the bright hillside.
    line("121d36","M0 245L1920 -12",5)
    seat = len(emit)
    line("0f203d","M-20 4L20 -2M0 0L6 78L-29 95V127H42V92L9 77",6)
    rect("0f1830",-42,115,91,23)
    rect("ef4b31",-38,107,83,19)
    rect("fc9270",-36,107,80,5)
    rect("ffe2ac",-34,130,74,2)
    cut(seat, "chair", -50, -8, 104, 150)
    for i in range(169):
        disk("fdfbf2",rng.randint(0,1920),rng.randint(0,622),rng.choice([1,1.2,1.6,2,3]),rng.choice([.49,.7,1]))
    save("hood")

def moon():
    start("Dark Side | the Moon",["02051c","060e30","182d61","725581","af7e7e"],277)
    glow("violet",1040,282,380,.29)
    path("2b1f57","M0 408L1712 0H1920V94L190 540Z",.4)
    stars(311,413)
    glow("frost",1203,201,237,.42)
    disk("92fcf2",1203,196,144)
    disk("2365ad",1208,191,140)
    path("47c9bc","M1084 132L1125 87L1151 66L1219 53L1266 69L1273 84L1241 102L1199 97L1186 108L1192 120L1152 142L1145 187L1119 182L1092 165Z")
    path("67cec5","M1129 206L1195 196L1236 220L1224 252L1193 263L1198 281L1161 312L1166 272L1132 250Z")
    path("0e4487","M1232 54Q1343 137 1272 307Q1350 270 1348 183Q1341 82 1232 54Z")
    path("153660","M1254 84L1294 106L1292 126L1342 176L1335 242L1286 251L1270 201L1244 170L1281 132Z")
    path("d2fbfa","M1079 148L1114 117L1187 96L1126 123ZM1137 140L1223 110L1297 134L1220 130ZM1084 196L1196 149L1230 150L1150 166ZM1152 217L1262 198L1264 203L1180 225ZM1180 251L1263 237L1243 257L1207 265ZM1080 229L1107 214L1141 216Z")
    path("8ddbe3","M1134 299L1205 286L1283 265L1242 288L1170 319Z")
    line("ffc1a1","M1652 46L1484 112",1.3)
    star(1484,112,11)
    path("1d3358","M635 368L795 312L826 325L935 234L970 241L1110 342L1238 308L1417 327L1505 271L1582 307L1690 293L1800 346L1920 307V599H635Z")
    path("baaeaa","M812 340L932 234L967 243L942 248L886 297L919 254ZM971 243L1073 320L1007 290ZM1238 308L1417 327L1320 329L1310 323ZM1452 409L1505 272L1580 305L1499 290Z")
    ridge(401,43,"151b39")
    rect("5e647b",0,414,1920,413)
    path("ad9a97","M0 386L604 433L1032 391L1091 411L1368 387L1622 416L1920 388V520L1640 477L1472 550L1267 481L1201 495L904 447L982 499L472 516Z")
    path("30314c","M674 540L980 477L1050 511L1274 486L1471 568L1769 478L1920 500V810H0Z")
    for _ in range(68):
        x,y = rng.randint(683,1748),rng.randint(402,579)
        r = rng.randint(4,34)
        path("1f243c",f"M{x-r} {y}l{r//2} {-r//3}l{r} 2l{r//2} {r//3}Z",.65)
    # A thin line of lit footlights guides the arrival.
    path("0c1428","M1122 414L1183 406L1476 690L795 651Z")
    for i in range(6):
        for side in (-1,1):
            x,y = 1154 + side*(26+22*i),413+20*i
            path("72ffed", f"M{x} {y}h{6+4*i}l{5*side} 4h{-6-4*i}Z")
    group("translate(1158 411)")
    # Airlock shell, black heat shields, triple seals, staff door.
    path("19203d","M-229 5L-195 -104L-75 -146L195 -95L241 -70L254 -3Z")
    path("373b53","M-136 -80L-79 -181H93L184 -108L198 -9L141 13H-127Z")
    path("939896","M-130 -105L-77 -184H90L175 -111L71 -142H-51Z")
    path("fbe9c1","M-124 -115L-78 -188H86L102 -172H-69Z")
    path("121733","M-98 -100L-60 -150H41L95 -107V18H-91Z")
    path("455777","M-84 19V-89L-49 -135H30L80 -96V18Z")
    path("121a37","M-68 17V-78L-33 -120H22L65 -87V15Z")
    line("8ffff7","M-70 15V-79L-34 -121H24L66 -90V13",6)
    path("547182","M-41 10V-61L-21 -86H15L41 -65V10Z")
    path("69e4e0","M-38 -21V-60L-16 -80H16L36 -62V-21Z")
    rect("10152c",-4,-83,5,93)
    for side in (-1,1):
        rect("e46e2d",side*116-13,-82,26,88)
        rect("ffd760",side*116-12,-76,18,9)
        for j in range(4):
            rect("263653",side*116-11,-59+j*14,16,5)
    glow("frost",0,-59,127,.41)
    # Broadcast receiver, truss and red flight beacon.
    group("translate(207 -104)")
    path("0c142e","M-29 74H28L4 -78H-7Z")
    line("ffb635","M-5 -63L-23 57H21L-16 16H11L-10 -21H5",5)
    group("translate(-1 -78) rotate(-28)")
    path("616985","M-92 -30Q-5 98 96 -32Z")
    path("d0c4bb","M-92 -29Q2 -3 96 -32Q12 -52 -92 -29Z")
    line("242842","M-87 -30L7 -95L90 -32M4 2V-91",4)
    disk("ff562c",6,-92,9)
    glow("ruby",6,-92,39)
    end()
    end()
    # Survey mast.
    group("translate(-218 -6)")
    rect("101c34",-6,-211,13,211)
    rect("ffc34a",-5,-210,4,211)
    path("ff703b","M-2 -210H-132L-122 -187L-138 -149H-3Z")
    crest(-69,-178,26,"fff4cd")
    disk("ffb435",0,-211,6)
    end()
    end()
    save("moon")


def palm(x,y,s,rot):
    group(f"translate({x} {y}) rotate({rot}) scale({s})")
    path("141631","M-16 80Q35 -43 6 -228Q57 -57 18 80Z")
    for angle in (-25,-6,26,63,98):
        for direction in (-1, 1):
            group(f"translate(6 -220) scale({direction} 1) rotate({angle})")
            path("11152e","M0 0Q62 -53 130 20L102 7L111 17L78 1L82 10L47 1L57 9L24 3L29 9Z")
            end()
    end()


def beach():
    start("Pier Pressure | Ventura",["441b58","b83655","fc6b36","ffa644","ffee95","de5154"],578)
    glow("sun",1163,280,546,.69)
    disk("ffeca2",1152,301,197)
    disk("fff6c3",1152,301,177)
    for i in range(7):
        width = round(math.sqrt(197**2-(23*i)**2))
        rect("ff9b49",1152-width,304+23*i,width*2,3+i)
    sky_streaks(79,40,323,["ffd683","ffffae","ffc35b","f12e40"])
    for x,y,s in [(879,127,.89),(942,154,.48),(986,129,.55),(1180,173,.62),(1490,76,.6),(1516,115,.45)]:
        group(f"translate({x} {y}) scale({s}) rotate(-12)")
        path("512342","M-44 -7Q-24 -16 0 -1Q18 -21 44 -11Q21 -11 3 8H-3Q-26 -9 -44 -7Z")
        end()
    ridge(396,46,"a44459")
    ridge(414,32,"663459")
    rect("@sea",0,424,1920,410)
    for x in range(0,1930,200):
        ripples(426,700,x,147,64,["fbc8b3","80e8e2","f08971"],.81)
    ripples(424,690,1122,191,135,["ffc467","fff695"],.89)
    # Wharf and chalky white wheel with individual cars.
    wheel = len(emit)
    for i in range(16):
        group(f"rotate({i*22.5})")
        line("633551","M0 0V-150",5)
        line("fff0bc","M0 0V-150",2)
        end()
    for radius in (146,117):
        put(f'<circle r="{radius}" fill="none" stroke="#45264b" stroke-width="9"/>')
        put(f'<circle r="{radius}" fill="none" stroke="#ffde86" stroke-width="4"/>')
    cut(wheel, "wheel", -156, -156, 312, 312)
    for i in range(2):
        line("412344","M0 -2L-13 24H15Z",3)
        path("412447","M-19 15H19L14 36H-12Z")
        rect("fc5d3d" if i%2 else "29bec2",-15,18,30,11)
        disk("fff6bd",0,0,5)
        cut(wheel, "car_red" if i else "car_mint", -21, -8, 42, 46)
    path("342843","M-91 199L-11 -10H11L99 199H61L1 19L-56 199Z")
    line("ef795c","M-70 193L0 -1L77 195",4)
    disk("542148",0,0,39)
    disk("ff9d29",0,0,31)
    crest(0,0,26,"361835")
    cut(wheel, "tower", -100, -40, 202, 240)
    for x in range(521,1883,52):
        line("0d1636",f"M{x} 419V489M{x-10} 437L{x+8} 454L{x+40} 436",11)
        rect("ef6e4e",x-4,445,3,40)
        rect("211837",x,392,5,33)
    rect("151733",517,418,1358,25)
    rect("ec5f37",517,423,1359,4)
    rect("39203e",520,390,1355,5)
    for x in range(525,1880,26):
        disk("fff099",x,424,3)
        glow("sun",x,424,15,.38)
    # Pavilion, snack windows and striped awnings.
    for x in (734,952,1112,1493,1651):
        group(f"translate({x} 422)")
        rect("352042",-63,-91,135,94)
        rect("@window",-53,-54,114,38)
        rect("0c3b48",-53,-53,114,11)
        for i in range(4):
            rect("752642",-47+31*i,-54,6,42)
        path("0c2038","M-94 -72L-71 -112H82L102 -72Z")
        for i in range(6):
            path("ff5940" if i%2 else "ffe287", f"M{-85+i*31} -75l{17-i*6} -33h25l{-11+i*6} 33Z")
        rect("ffbe67",-78,-72,165,6)
        glow("sun",0,-30,76,.36)
        end()
    for x,y,s,r in [(617,349,1.19,-11),(873,448,1.22,5),(914,445,.81,18),
                    (1603,428,1.03,13),(1671,478,1.34,-5),(1795,365,1.47,16)]:
        palm(x,y,s,r)
    path("df9759","M0 518L851 446L1260 616L1543 845H0Z")
    path("8a4049","M0 561L851 462L1260 650L1543 845H0Z")
    for i in range(13):
        line("431c37",f"M{851+i*29} {462+i*13}L{680+i*13} {484+i*22}",4)
    save("ventura")


if __name__ == "__main__":
    front()
    creek()
    city()
    hood()
    moon()
    beach()
