#!/usr/bin/env python3
"""The Ball Is Out There | five original Cobie Nukem selector paintings.

Art brief: WCB-SC1 from f3fb435. Distinguish each location without captions
at 285 x 77 logical pixels. A municipal prohibition, a slice and a dangling
bone, a ski lift, a lunar receiver and the pier are the big reads. The same
tennis ball has broken through every perimeter. Keep the silhouettes clear
of UI, fading to #091c23 at the margins. Static, presentation only. Python 3
standard library. No fonts, external images or imported geometry. Run this
file to rebuild all five editable 960x260 SVGs beside it.
"""
from pathlib import Path
from random import Random
from math import pi, sin, cos

OUT = Path(__file__).resolve().parent
ink = '091c23'
night = '0c2630'
ivory = 'fffbd3'
honey = 'ffba43'
fire = 'ef6337'
blue = '77dfda'


def svg(line):
    part.append(line)


def gradient(name, entries, horizontal=False):
    stops = ''.join(f'<stop offset="{x}%" stop-color="#{c}" stop-opacity="{a}"/>' for x,c,a in entries)
    axis = 'x2="100%" y2="0%"' if horizontal else 'x2="0%" y2="100%"'
    svg(f'<defs><linearGradient id="{name}" x1="0%" y1="0%" {axis}>{stops}</linearGradient></defs>')


def shade(name,*colors):
    gradient(name,[(round(i*100/(len(colors)-1)),c,1) for i,c in enumerate(colors)])


def fill(c):
    return f'url(#{c[1:]})' if c[0]=='@' else f'#{c}'


def p(c,d,a=1):
    svg(f'<path fill="{fill(c)}" opacity="{a}" d="{d}"/>')


def line(c,w,d,a=1):
    svg(f'<path stroke="{fill(c)}" stroke-width="{w}" fill="none" opacity="{a}" d="{d}"/>')


def box(c,x,y,w,h,a=1):
    p(c, f'M{x} {y}h{w}v{h}h-{w}Z',a)


def oval(c,x,y,r,h=None,a=1):
    svg(f'<ellipse cx="{x}" cy="{y}" rx="{r}" ry="{r if h is None else h}" fill="{fill(c)}" opacity="{a}"/>')


def group(x,y,s=1,angle=0):
    svg(f'<g transform="translate({x} {y}) rotate({angle}) scale({s})">')


def end():
    svg('</g>')


def begin(i, *sky):
    global part, rng
    rng = Random(197+i)
    part = ['<svg xmlns="http://www.w3.org/2000/svg" width="960" height="260" viewBox="0 0 960 260">']
    shade('sky',*sky)
    box('@sky',0,0,960,199)


def finish(i):
    gradient('sides', [(0,ink,1),(5,ink,.88),(13,ink,.28),(22,ink,0),(80,ink,0),(91,ink,.3),(97,ink,.96),(100,ink,1)],True)
    gradient('ends', [(0,ink,1),(8,ink,.45),(19,ink,0),(76,ink,0),(92,ink,.33),(99,ink,.98),(100,ink,1)])
    box('@sides',0,0,960,260)
    box('@ends',0,0,960,260)
    svg('</svg>')
    (OUT/f'panorama_{i}.svg').write_text('\n'.join(part)+'\n',encoding='utf8')


def row(c,x,y,count,w,h,pitch,odds=1):
    d = ''
    for j in range(count):
        if rng.random()<odds:
            d+=f'M{x+j*pitch} {y}h{w}v{h}h-{w}Z'
    if d: p(c,d)


def ball(x,y,s,angle=-12):
    group(x,y,s,angle)
    p('ffeb73','M-239 32 Q-117 -3 -15 -7 L-5 10 Q-100 2 -239 32',.34)
    p('ffbf26','M-163 13 Q-83 -4 0 -7 L0 6 Q-63 0 -163 13')
    p(ivory,'M-120 5 Q-48 -5 0 -4 L0 1 Q-52 -2 -120 5 M-70 16 L-12 9 L-24 13 Z')
    oval('fee55e',0,0,29,a=.15)
    oval('f6a712',0,0,19)
    oval('ffee4e',0,-2,17,15)
    line(ivory,3.4,'M-12 -13 Q-2 -7 -5 16 M12 -12 Q2 -6 14 10')
    p('ffffff','M-8 -13 Q-3 -17 5 -14 L-4 -10 Z')
    end()


def cloud(c,x,y,w,h,a=.32):
    group(x,y)
    svg(f'<g transform="scale({w} {h})">')
    p(c,'M0 0 L.23 -.19 .34 -.61 .46 -.58 .55 -.91 .68 -.64 .73 -.33 .87 -.24 .8 -.16 1 0 .54 -.04 .25 .11 Z',a)
    end()
    end()


def firs(c,x0,x1,y,h,step):
    d=''
    for x in range(x0,x1,step):
        height = int(h*rng.uniform(.42,1.18))
        base = y+rng.randint(-4,4)
        w = int(height*rng.uniform(.18,.29))
        d+=f'M{x} {base-height}'
        for side in (1,-1):
            for i in ([4,3,2,1] if side>0 else [1,2,3,4]):
                tip = f'L{x+int(side*w*(6-i)/5)} {base-int(height*i/6)}'
                inner = f'L{x+int(side*w*(6-i)/10)} {base-int(height*(i+.32)/6)}'
                d += tip+inner if side>0 else inner+tip
            if side>0: d += f'L{x+w} {base}H{x-w}'
        d+='Z'
    p(c,d)


def shimmer(c,x,y,w,count,h=55,a=.65):
    d=''
    for _ in range(count):
        u = rng.randint(x-w,x+w)
        v = rng.randint(y,y+h)
        d+=f'M{u} {v}l{rng.randint(8,max(w,11))} -1 -6 {rng.randint(1,4)}Z'
    p(c,d,a)


def rain(c):
    for alpha in (.13,.28,.43):
        d=''
        for _ in range(41):
            d+=f'M{rng.randint(20,930)} {rng.randrange(0,241)}l-5 12'
        line(c,1.3,d,alpha)


def lamps(x,y,s):
    group(x,y,s)
    p(ink,'M-3 0 L-6 189 H7 L3 0 Z M-39 -13 H39 V14 H-39 Z M-22 13 L0 28 22 13 Z')
    oval(ivory,0,0,64,28,.12)
    for j in (-6,5):
        for i in range(-29,30,12):
            oval('fff0a7',i,j,6)
            oval('ffffff',i,j,4)
    line('87b8ad',1.4,'M3 29 L5 156')
    end()


def bone(x,y,c,s,angle):
    group(x,y,s,angle)
    p(c,'M-17 -4 C-14 -18 -32 -18 -28 -5 C-39 3 -24 16 -16 5 L16 5 C22 19 40 6 28 -2 C34 -15 17 -16 16 -4 Z')
    end()


def salmon():
    begin(0,'092437','296771','82b6a4','f5ce7c')
    cloud('8acecf',308,77,397,60)
    cloud('102f42',-24,85,487,60,.72)
    cloud('29505a',601,69,349,69,.62)
    cloud(ivory,174,113,334,28,.27)
    p('2f6667','M0 159 L116 101 201 121 284 89 390 144 534 86 650 122 832 71 960 153 V210 H0 Z')
    firs('265659',15,940,168,58,16)
    firs('124049',-6,960,182,57,18)
    firs(night,700,948,193,116,28)
    firs(ink,10,161,190,147,26)
    shade('beam','fff4ab','fae795')
    p('@beam','M234 62 H302 L497 202 H251 Z M688 90 H730 L604 203 H450 Z',.19)
    lamps(709,86,.66)
    lamps(264,59,.97)
    box('14413f',0,179,960,88)
    box(night,0,173,960,7)
    line('77a29a',2,'M0 145 H960 M0 170 H960')
    row('153339',6,144,33,4,37,29)
    box('285854',0,185,960,15)
    p('6c9b87','M100 216 L480 189 680 188 945 227 783 211 365 217 118 240 Z',.6)
    # Timber shed. The perspective gable fronts a blazing open shutter.
    p('1c3230','M443 139 L551 82 654 126 731 145 V186 L609 198 444 190 Z')
    p('754529','M466 136 L550 93 632 136 V192 H466 Z')
    row('4d3929',471,135,14,5,53,12)
    p(ink,'M430 141 L546 75 686 112 755 147 637 141 548 94 448 148 Z')
    p('326066','M548 75 L686 109 755 145 647 131 Z')
    line(honey,5,'M447 143 L548 87 643 139')
    box('223334',503,127,93,67)
    box(honey,513,138,72,54)
    box('fff6b7',519,140,61,48)
    box('ff9239',476,147,17,25)
    box('f9bd45',603,147,17,25)
    box(ivory,507,124,84,5)
    line('914729',3,'M517 145 H582 M517 150 H582 M517 155 H582')
    row(honey,648,151,6,8,14,14)
    p(ink,'M522 187 V167 H540 V179 H550 V191 H522 Z M570 190 V165 H580 V190 Z')
    p('ffc347','M514 192 H584 L662 238 H388 Z',.45)
    shimmer(honey,537,192,55,29,46,.73)
    shimmer(ivory,515,195,41,10,35)
    shimmer('a2d3bd',293,198,95,25)
    shimmer(blue,765,202,84,26)
    line('c4d2b1',4,'M236 260 L470 198 M605 198 L795 260 M231 212 H880',.79)
    line('c4d2b1',3,'M362 231 Q521 207 695 231 Q568 258 362 231 Z',.85)
    p(ink,'M0 217 L150 193 268 252 393 260 H0 Z M756 247 L960 175 V260 H731 Z')
    # Sign: the forbidden paw, already breached.
    group(167,142,1,-11)
    box(ink,-8,22,16,77)
    oval(ink,0,0,53)
    oval('ff5137',0,0,48)
    oval(ivory,0,0,38)
    p(ink,'M-21 12 Q0 -20 21 12 Q26 23 10 21 L0 18 -12 21 Q-25 22 -21 12')
    for x,y in [(-22,-7),(-9,-18),(9,-18),(22,-7)]: oval(ink,x,y,6,9)
    line('ff5137',9,'M-28 -31 L26 30')
    end()
    ball(452,61,.9,-8)
    rain('e2ffff')
    finish(0)



def harbour():
    begin(1,'151b38','384074','c16e87','ffba72')
    cloud('fda7aa',223,74,448,35,.46)
    cloud('24335a',489,69,533,56,.52)
    p('515584','M0 153 L103 62 282 147 495 90 608 138 693 89 960 103 V197 H0 Z')
    for side,y,c in [(0,76,'455479'),(1,92,'1b354c')]:
        for x in range(0,955,38):
            h=rng.randrange(y,147)
            w=rng.randrange(32,56)
            box(c,x,h,w,185-h)
            box(c,x+6,h-5,w-16,6)
            for k in range(h+6,160,11): row(rng.choice((blue,'f49174','7da5bc')),x+5,k,4,5,3,8,.45)
    for x,y,w in [(298,66,52),(361,37,64),(420,95,43),(729,56,51)]:
        box('142b45',x,y,w,180-y)
        box('24637a',x+4,y+6,w-16,170-y)
        box('212a4b',x+13,y-11,w-25,12)
        box('202140',x+14,y-23,2,12)
        oval('ff5456',x+15,y-23,3)
        for h in range(y+8,165,8):
            row('113050',x,h,1,w,3,w)
            row(rng.choice([blue,ivory,'ffa88d']),x+5,h,4,6,3,9,.54)
    shade('bay','346979','124457','0f2237')
    box('@bay',0,176,960,84)
    for x,c in [(324,blue),(416,'ff917c'),(535,'ffb17f'),(618,ivory),(762,fire)]: shimmer(c,x,178,32,23,70,.67)
    shimmer(blue,464,184,291,28,58,.3)
    # Harbour crane with a suspicious piece of impounded freight.
    p(ink,'M777 183 L787 81 H806 L839 183 H818 L797 112 793 183 Z M667 78 L863 56 V71 L666 88 Z')
    line('102233',4,'M663 80 L791 28 851 61 M789 29 L789 70 M692 80 V122 M765 123 H842')
    line('ff8752',3,'M666 78 L863 56 M786 85 L781 150')
    bone(692,127,ivory,.92,-11)
    row('c95643',717,148,4,43,26,47)
    row(ink,724,152,15,4,19,11)
    p(ink,'M717 174 H960 V260 H859 L875 227 H825 L850 213 H785 L804 201 H751 Z')
    # Passenger ferry under way.
    group(535,174)
    p('f4e8c7','M-109 -7 H-89 L-78 -29 H-49 L-41 -47 H13 L23 -30 H85 L92 -14 H111 L92 6 H-98 Z')
    box(ink,-24,-67,5,23)
    box(ink,29,-51,20,21)
    box(fire,29,-52,20,8)
    row('164457',-75,-25,14,8,8,11)
    row(ink,-39,-43,5,8,8,11)
    p('d05540','M-109 -6 L111 -14 99 -2 -104 1 Z')
    p('a7d7dc','M-162 10 L-91 4 H88 L118 -1 99 9 148 11 6 15 -86 13 Z')
    end()
    # Rain City Slice fascia and sign.
    p('102738','M0 44 L179 75 280 133 V234 L0 267 Z')
    box('f27249',37,153,209,55)
    row('fea459',81,155,5,23,39,31)
    row(ink,77,151,6,7,51,31)
    p('e14d38','M44 124 H238 L284 157 H5 Z')
    for x in range(49,244,42):
        p(ivory,f'M{x} 124h18l20 33h-22Z')
    line(honey,4,'M4 157 H285')
    group(198,79,1,10)
    p(ink,'M-64 -27 Q0 -55 63 -27 L6 62 Z')
    line('fb616b',9,'M-49 -19 Q0 -47 48 -19 L3 43 Z')
    line('fff199',4,'M-49 -19 Q0 -47 48 -19 L3 43 Z M-39 -9 Q0 -29 40 -9')
    for x,y in [(-16,-5),(17,-6),(3,16)]: oval('ff7064',x,y,7)
    end()
    p(ink,'M0 201 H300 L443 260 H0 Z')
    shimmer('ef8553',181,207,70,21,37,.73)
    line(ink,6,'M219 174 L406 234 M275 188 V238 M328 208 V247')
    ball(576,60,.86,-21)
    rain('e5faff')
    finish(1)


def alpine():
    begin(2,'243565','5c8dc2','aedce8','e5e5cf')
    cloud('f6d8c3',46,85,462,41,.89)
    cloud('fadbc2',531,95,362,48,.72)
    p('8798c6','M0 145 L148 69 229 105 265 97 353 121 650 127 761 91 823 123 940 76 968 190 H0 Z')
    p('476196','M99 196 L306 109 374 87 398 72 439 66 458 47 484 42 502 14 525 41 553 49 591 86 627 95 776 196 Z')
    p('f2f5f1','M188 160 L306 109 374 87 398 72 439 66 458 47 484 42 502 14 525 41 553 49 591 86 627 95 671 127 609 111 570 87 531 75 570 117 515 75 503 52 479 87 496 72 449 131 463 92 433 105 454 72 404 104 378 109 424 78 340 119 369 110 290 157 333 121 Z')
    p('ffceaa','M459 48 L485 42 502 14 501 36 469 67 484 50 422 79 439 66 Z M356 95 L399 72 424 70 Z')
    p('a2cde5','M514 93 L488 143 499 116 454 160 415 169 473 123 463 138 Z M510 99 L571 150 525 136 Z M586 116 L650 148 622 140 Z')
    firs('364f76',-10,952,182,69,17)
    firs('1b3c58',625,964,202,86,19)
    shade('snow','eaf7f1','92bad8','324569')
    p('@snow','M0 207 Q160 166 390 190 Q767 148 960 200 V260 H0 Z')
    p('538ab4','M318 216 L570 179 492 201 922 173 929 232 436 218 213 260 111 244 Z')
    p('d7f5ff','M502 214 Q715 154 912 209 L784 212 941 252 518 260 642 229 Z')
    # Timber lodge and its chimney entering the whiteout.
    group(260,204)
    cloud('f9d2bb',-92,-100,120,31,.67)
    box('412c39',-78,-99,20,62)
    box('ffe3d5',-81,-103,27,9)
    box('483245',-108,-45,222,48)
    row('ffb653',-101,-39,13,11,19,17)
    p('293553','M-149 -42 L-96 -82 H86 L138 -41 Z')
    p('e5f7ff','M-149 -42 L-96 -82 H86 L138 -41 85 -59 -94 -60 Z')
    p('693e41','M-46 -53 L0 -104 48 -53 V9 H-46 Z')
    p('20324c','M-72 -40 L0 -119 75 -42 1 -87 Z')
    line('f7fcf3',9,'M-69 -44 L0 -117 70 -45')
    box(honey,-29,-45,57,51)
    row(ivory,-26,-41,3,13,39,18)
    line('663833',4,'M-9 -46 V8 M10 -46 V8 M-37 -20 H36')
    oval(honey,0,-62,11)
    p('fffcc2','M-29 6 H31 L149 35 -43 27 Z',.57)
    end()
    firs(ink,36,162,237,175,32)
    firs(night,786,974,251,175,25)
    p('102c42','M0 224 Q180 217 329 260 H0 Z M628 260 Q822 208 960 212 V260 Z')
    # Chairlift spans the valley. One guest forgot their enormous dog biscuit.
    line(ink,5,'M543 134 L941 -16 M543 135 V192')
    for x,y,s in [(602,113,.58),(693,78,.86),(803,36,1.2)]:
        group(x,y,s)
        line(ink,6,'M-9 -2 H10 M1 -2 V24 L-26 36 V66 H28 V38 L1 24')
        box(ink,-28,58,61,13)
        line('dc4439',6,'M-27 54 H31')
        if x==803: bone(0,48,honey,.69,-11)
        else: box('b7e3ef',-19,40,41,10)
        end()
    ball(378,48,.77,-8)
    for _ in range(152): oval('f0ffff',rng.randrange(960),rng.randrange(258),rng.choice([1,1,2,3]),a=.7)
    finish(2)



def lunar():
    begin(3,'080e21','0a1437','193254','367a99')
    for _ in range(139): oval('d5effa',rng.randrange(960),rng.randrange(161),rng.choice([1,1,1,2]),a=.77)
    for x,y in [(128,65),(378,79),(732,31),(593,114),(807,86),(455,130)]:
        group(x,y)
        p(ivory,'M-12 0 L-2 -2 0 -10 2 -2 12 0 2 2 0 10 -2 2 Z')
        end()
    group(255,102)
    for r in [80,87,98]: oval('4cbbff',0,0,r,a=.07)
    shade('earth','72ebff','1c92dd','1a3c91')
    oval('@earth',0,0,73)
    p('96f1df','M-65 -26 L-58 -38 -46 -42 -31 -55 -23 -53 2 -66 30 -49 14 -38 34 -31 29 -22 6 -24 -23 -6 -16 3 -38 6 -49 -18 Z M-25 12 L-4 2 21 10 41 6 32 17 5 29 -7 58 -14 45 -17 28 Z M68 -15 L59 -25 49 -5 42 4 59 25 69 13 Z')
    p('ecfff8','M-67 -17 Q-52 -39 24 -43 L-7 -34 11 -31 -36 -21 -24 -28 Z M-53 -1 Q-2 -1 53 -28 L27 -10 39 -7 -19 4 Z M11 23 Q35 20 61 3 L47 20 28 26 Z M-57 21 L-22 28 -56 29 Z')
    p('0d234c','M-55 -48 Q-76 50 62 36 A73 73 0 1 1 -55 -48 Z',.84)
    line('a7f9ff',4,'M-72 -8 A73 73 0 0 1 73 0')
    end()
    p('455874','M0 107 L87 134 159 126 248 168 372 142 418 158 563 136 636 141 735 98 849 133 930 91 960 112 V220 H0 Z')
    p('a0bcce','M0 103 L145 148 225 153 282 175 161 151 220 176 357 161 291 185 558 152 681 154 731 110 750 145 914 124 960 114 V260 H0 Z')
    p('567594','M0 158 L115 149 290 188 421 198 686 184 856 139 960 151 V260 H0 Z')
    p('273c59','M0 191 H194 L369 221 466 260 H0 Z M521 253 L720 184 795 171 923 130 960 242 895 260 H525 Z')
    for x,y,w in [(326,196,104),(723,226,151),(467,231,48),(87,218,124),(275,252,63)]:
        oval('adc2d3',x,y,w,w*.13)
        oval('17243e',x,y-1,w*.92,w*.103)
        oval('6e88a2',x+w*.2,y+2,w*.54,w*.074)
    # Tracks in the dust.
    for k in range(13):
        w = 7+k*2
        for dx in (0,1): box('293f52',539-k*k+dx*w*2,181+6*k,w,3)
    # Moon base has a dish array and an official bone flag.
    for x,y,s in [(640,184,.79),(550,181,1.23)]:
        group(x,y,s)
        p('e6f6f4','M-44 0 V-37 L-25 -64 H38 L68 -44 V-2 Z')
        p('8197b1','M-44 0 V-35 H19 L38 -60 70 -44 V0 Z')
        p('1c3050','M18 0 V-35 L37 -58 68 -40 V-1 Z')
        box('13253f',-43,-31,57,24)
        row(blue,-39,-26,4,9,12,13)
        box(honey,28,-25,20,19)
        box('194169',-12,-88,4,29)
        oval(fire,-10,-89,4)
        end()
    group(768,139,1.02,-11)
    p('142740','M-6 -51 L-25 61 H41 L12 -48 Z')
    line('dae8f2',6,'M-24 49 L-2 -46 32 48 M-51 -77 L-32 -103 19 -60')
    p('f0faf6','M-62 -97 Q-74 -14 64 -43 Z')
    p('6996af','M-58 -90 Q-68 -12 65 -42 L-24 -60 Z')
    oval(honey,-32,-104,7)
    end()
    group(392,168)
    box('cbe8f4',0,-70,4,70)
    p('ff593e','M3 -70 H64 L53 -54 64 -35 H3 Z')
    bone(31,-52,ivory,.63,0)
    end()
    for x,y in [(92,174),(151,180),(843,170)]:
        group(x,y)
        p('121f36','M-127 94 L-48 6 22 1 73 39 109 44 152 94 Z')
        p('87adc6','M-47 6 L22 1 73 39 15 16 -7 29 Z')
        end()
    ball(563,45,.85,-8)
    finish(3)


def palms(x,y,s,angle):
    group(x,y,s,angle)
    p(ink,'M-12 183 Q12 72 -6 0 H3 Q25 80 11 183 Z')
    for r in [-122,-72,-33,9,49,105,140,190]:
        group(0,0,1,r)
        p(ink,'M0 2 Q22 -42 73 -1 L53 -6 50 -14 49 -7 40 -11 31 -16 33 -9 23 -9 14 -14 16 -7 Z')
        end()
    oval(ink,0,0,8)
    end()


def pier():
    begin(4,'714071','e5685b','ffb761','ffe797')
    cloud('ffe379',111,85,292,31,.85)
    cloud('a53c53',550,64,299,47,.66)
    cloud('fff9b0',515,90,391,22,.61)
    for r in [87,74]: oval('ffd163',454,112,r,a=.22)
    oval('fff59b',454,112,59)
    box('ffa557',366,107,198,5)
    box('fe9455',372,120,181,7)
    box('eb8358',331,138,277,12)
    p('a05264','M0 64 L81 86 117 84 251 134 329 132 412 160 546 154 662 120 706 92 782 102 873 54 960 107 V205 H0 Z')
    p('463957','M0 104 L221 126 296 156 490 168 617 140 688 149 790 131 935 101 960 114 V202 H0 Z')
    shade('ocean','ff9370','3fa4ad','106875','103547')
    box('@ocean',0,159,960,101)
    shimmer('fffab0',438,160,67,57,84)
    shimmer('ff8f63',465,161,109,43,82)
    shimmer('77fff0',250,171,132,24,79)
    # Pier, worn trusses and a sunset lifeguard shack.
    row('38243a',562,156,15,9,68,29)
    for x in range(562,930,58):
        line('2a2739',5,f'M{x} 164l57 50 M{x+57} 164l-57 50')
    box('281f35',539,150,421,15)
    row(ink,544,130,18,4,27,24)
    line('482438',4,'M540 132 H960')
    for x in [554,632,839]:
        box(ink,x,100,5,50)
        oval('ffcf54',x+2,97,10,a=.34)
        oval(ivory,x+2,97,5)
    group(732,104)
    p('352137','M-44 -16 H44 V23 H-44 Z M-59 -17 L-21 -40 30 -34 60 -17 Z')
    box('ff8356',-42,6,85,14)
    row('ffe189',-40,-13,5,14,16,17)
    box(ink,3,-65,3,29)
    p('ff4b29','M6 -64 L44 -56 6 -48 Z')
    line(ink,6,'M-30 19 L-34 48 M27 19 L34 48 M24 45 L-30 19')
    end()
    # Long curling surf cut through the pier shadows.
    p('0b6476','M100 238 Q275 157 384 206 Q469 244 639 191 Q731 166 750 207 Q712 191 697 222 Q710 246 850 211 L960 205 V260 H0 Z')
    p('40cebf','M0 220 Q249 171 374 206 Q229 195 215 236 L394 229 Q526 242 623 198 Q708 166 750 207 Q699 186 661 231 L712 225 Q618 245 370 260 H0 Z')
    p('fffad5','M156 209 Q253 172 377 205 L320 202 334 207 291 201 216 207 Z M444 230 Q556 221 625 193 Q722 162 751 207 L722 196 704 200 718 190 681 193 689 187 641 201 637 196 536 225 Z M695 223 Q742 248 848 211 L879 218 Q767 252 695 223 Z')
    p(ink,'M0 182 Q245 200 363 260 H0 Z M751 260 L960 190 V260 Z')
    palms(141,64,1.06,-13)
    palms(235,104,.72,19)
    palms(868,45,1.33,9)
    for x,y,s in [(564,93,1),(592,106,.7),(342,81,.7),(322,66,.5)]:
        group(x,y,s)
        p(ink,'M-23 -8 Q-8 -9 0 -1 Q11 -10 24 -6 Q10 -4 0 6 Q-11 -3 -23 -8')
        end()
    ball(622,42,.79,-13)
    finish(4)


if __name__=='__main__':
    for draw in (salmon,harbour,alpine,lunar,pier):
        draw()
