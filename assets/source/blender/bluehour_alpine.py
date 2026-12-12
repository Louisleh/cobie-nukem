#!/usr/bin/env python3
"""Mount Hood • original club snowmen, ploughed banks and lift house art.

Blender 5.2 LTS. Regenerate with the companion blue_hour_supplies.py present.
The shared construction tools contain no model data from outside the project.
All coordinates are Godot metres (+Y up, +Z facing the player). UV.x selects
a surface finish and UV.y encodes the pigment's brightness in shade.
"""
from math import sin, cos, sqrt, pi, tau, radians
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from blue_hour_supplies import (
    X, Y, Z, O, Model, INKS, MODELS, make_object, enamel_material,
    oval, corners, chamfer, size, turn, paw, shine,
)

STEM = "bluehour_alpine"
# The low end of the finish channel carries powder, fibre and birch bark.
# The other ranges carry lacquer, glass, chrome and the power lamps.
INKS.update({
    "crystal": ("f4ffff", .015, .25), "milk": ("e5f4fc", .018, .25),
    "frost": ("d0e7f7", .017, .24), "blueice": ("adcfeb", .018, .21),
    "pack": ("89add4", .017, .19), "glacier": ("7196be", .016, .18),
    "firn": ("587494", .018, .15),
    "glaze": ("b7e5f8", .61, .29), "glaze_hi": ("f1ffff", .67, .46),
    "basalt": ("36495d", .225, .1), "slate": ("4b5e75", .225, .1),
    "shale": ("62788c", .225, .12), "flint": ("7893a6", .225, .13),
    "spruce": ("0c3943", .224, .12), "spruce_hi": ("27645b", .224, .14),
    "rind": ("4e2733", .228, .17), "bark": ("91543a", .229, .19),
    "bark_hi": ("d69057", .227, .19), "heartwood": ("efc57d", .219, .25),
    "coal": ("081328", .41, .07), "chip": ("1d3349", .375, .12),
    "coal_hi": ("436487", .395, .14),
    "root": ("e84c18", .29, .28), "carrot": ("ff7622", .29, .37),
    "peel": ("ffab45", .25, .38), "cheek": ("ff896e", .25, .32),
    "rose": ("ff6062", .254, .29),
    "wool_black": ("101d36", .117, .09), "wool_deep": ("122e50", .117, .16),
    "wool_blue": ("1b4970", .114, .17), "wool_wave": ("287593", .114, .22),
    "wool_cyan": ("34d8db", .115, .32), "wool_ice": ("a3f9ec", .119, .37),
    "wool_ivory": ("fff3c8", .117, .36), "wool_pink": ("ff7360", .119, .33),
    "wool_red": ("e62e49", .117, .28), "wool_orange": ("ff4a27", .114, .31),
    "wool_rust": ("831a37", .115, .18), "wool_gold": ("ffb522", .114, .36),
    "goggle_sea": ("09bfd2", .835, .27), "goggle_ice": ("55f9e4", .845, .42),
    "goggle_deep": ("164364", .81, .19), "goggle_haze": ("2d79ae", .83, .28),
    "hull": ("25405a", .396, .14), "hull_lit": ("37668b", .419, .18),
    "hull_edge": ("5894ab", .468, .21), "skid": ("182939", .326, .11),
    "seal": ("101d2a", .318, .08), "shadow": ("0d192a", .222, .06),
    "lift_red": ("ad3431", .47, .22), "lift_orange": ("e45c23", .47, .29),
    "lift_sun": ("ff9935", .49, .37), "lift_gold": ("ffbd4a", .46, .39),
    "lift_ivory": ("efdcbc", .45, .36), "lift_sage": ("146f79", .436, .24),
    "lift_tide": ("1fa2a8", .43, .32), "lift_ice": ("76d1c7", .47, .36),
    "lift_chrome": ("7fa6ba", .719, .25), "lift_flash": ("c1e4ea", .767, .35),
    "copper": ("994e31", .569, .22), "copper_hi": ("d98041", .593, .28),
    "indicator": ("ffb728", .986, .74),
})


def frame(axis):
    axis = axis.normalized()
    u = axis.cross(Y if abs(axis.y) < .91 else Z).normalized()
    return u, axis.cross(u)


class Part(Model):
    def __init__(self, name, preview=(0, 0, 0), yaw=0):
        super().__init__(name)
        self.preview = Vector(preview)
        self.yaw = radians(yaw)

    def pipe(self, a, b, radius, color, n=8, tip=None, cap=None):
        a, b = Vector(a), Vector(b)
        direction = (b-a).normalized()
        length = (b-a).length
        tip = radius if tip is None else tip
        cap = cap or color
        self.revolve(a, [(0,0,cap),(radius,0,color),(tip,length,cap),(0,length,cap)],
                     n, axle=direction, u=frame(direction)[0])

    def wrap(self, center, profile, n, ribs=False, smooth=False):
        # Each row is (Y, radius X, radius Z, offset X, colour of next band).
        # Deliberately uneven ribbing gives the woven garments a tactile edge.
        center = Vector(center)
        rows = []
        for y,rx,rz,swing,_ in profile:
            points = []
            for i in range(n):
                a = i*tau/n
                body = .984 if ribs and i % 2 else 1
                points.append(center + Vector((swing+sin(a)*rx*body,y,cos(a)*rz*body)))
            rows.append(points)
        for current, low, high in zip(profile,rows,rows[1:]):
            for i in range(n):
                j = (i+1) % n
                ink = current[4]
                if isinstance(ink,tuple):
                    ink = ink[i % len(ink)]
                points = [low[i], low[j], high[j], high[i]]
                if (low[i]-low[j]).length < 1e-8:
                    points.pop(0)
                if (high[i]-high[j]).length < 1e-8:
                    points.pop()
                self.face(points, ink, smooth=smooth)

    def stroke(self, pts, radius, shade, n=7):
        for a,b in zip(pts,pts[1:]):
            self.pipe(a,b,radius,shade,n)
        for v in pts:
            self.ball(v,(radius,)*3,shade,n,4)


# Two club mascots ----------------------------------------------------------
# Both are drawn relative to the same small flat at the base of the carrot.
# The first root stays centred on the pre-existing secret switch.
HEAD = Vector((0, 1.411, -.468))
BELLY = Vector((0, .556, -.461))
HEAD_RADII = (.503,.466,.468)
BODY_RADII = (.692,.644,.655)
PAL = Vector((-1.85,0,0))


def on_shell(x, y, center, radii, gap=0):
    dx = (x-center.x)/radii[0]
    dy = (y-center.y)/radii[1]
    z = center.z + radii[2]*sqrt(max(0,1-dx*dx-dy*dy)) + gap
    return Vector((x,y,z))


def cheek(x,y,gap=0):
    return on_shell(x,y,HEAD,HEAD_RADII,gap)


def breast(x,y,gap=0):
    return on_shell(x,y,BELLY,BODY_RADII,gap)


def stick(m, a, b, r0, r1):
    a, b = Vector(a), Vector(b)
    d = (b-a).normalized()
    u,v = frame(d)
    rings = [[center + (u*cos(i*tau/7)+v*sin(i*tau/7))*r for i in range(7)]
             for center,r in [(a,r0),(b,r1)]]
    for i in range(7):
        j = (i+1)%7
        shade = ("rind","bark","bark","bark_hi","bark","bark","rind")[i]
        m.face([rings[0][i],rings[0][j],rings[1][j],rings[1][i]],shade)
    m.face(list(reversed(rings[0])),"rind")
    m.face(rings[1],"heartwood")


def mitt(m, center, arm):
    axis = arm.normalized()
    x, z = Z.cross(axis).normalized(), Z
    # A warm wool mitten with a separate thumb, cuff and sewn-in paw patch.
    hand = center+axis*.105
    m.ball(hand,(.113,.148,.076),"wool_red",12,7,u=x,v=axis)
    m.ball(center+axis*.081+x*.098,(.058,.092,.053),"wool_orange",8,5,u=x,v=axis)
    m.revolve(center,[(.059,-.063,"wool_rust"),(.091,-.045,"wool_ivory"),
              (.095,-.031,"wool_red"),(.095,.01,"wool_gold"),
              (.097,.029,"wool_rust"),(.069,.035,"wool_rust")],12,axis,x)
    # Use the outward face regardless of arm orientation.
    x = axis.cross(Z).normalized()
    paw(m,hand+z*.078+axis*.018,.071,"wool_ivory",x,axis)


def forearms(m):
    # Screen-left hand salutes, the other holds up a forked twig.
    elbow = Vector((-.812,.957,-.443))
    wrist = Vector((-1.005,1.281,-.422))
    stick(m,(-.52,.795,-.452),elbow,.062,.046)
    stick(m,elbow-Vector((.004,.012,0)),wrist,.051,.034)
    stick(m,(-.858,1.032,-.437),(-1.024,1.101,-.454),.03,.014)
    mitt(m,wrist,wrist-elbow)
    stick(m,(.527,.73,-.443),(.789,.912,-.447),.065,.046)
    stick(m,(.775,.903,-.45),(1.065,1.042,-.407),.05,.032)
    stick(m,(.903,.959,-.431),(.949,1.177,-.444),.033,.019)
    stick(m,(.939,1.119,-.442),(1.007,1.206,-.422),.018,.011)
    stick(m,(1.043,1.038,-.414),(1.192,1.145,-.406),.035,.015)
    stick(m,(1.053,1.039,-.414),(1.193,1.03,-.477),.027,.012)
    m.ball((.795,.91,-.45),(.118,.047,.055),"milk",9,5)
    m.ball((1.151,1.066,-.449),(.055,.031,.038),"milk",8,4)


def coat(m):
    m.ball(BELLY,BODY_RADII, ["pack","blueice","blueice","frost","frost","milk",
                            "milk","milk","crystal","blueice","pack","pack"],22,12)
    m.ball(HEAD,HEAD_RADII, ["pack","blueice","frost","milk","milk","crystal",
                            "crystal","crystal","milk","frost","frost","blueice"],22,12)
    # Settled powder scatters in an uneven skirt around the base.
    for x,z,r in [(-.37,-.08,.18),(.395,-.125,.144),(.047,.03,.119),
                  (.484,-.488,.165),(-.45,-.41,.218),(.25,-.817,.126)]:
        m.ball((x,.015,z),(r*1.32,r*.77,r),"frost",8,4)
    for i in range(3):
        y = .305+i*.218
        origin = breast(.046,y)
        n = (origin-BELLY).normalized()
        x = Y.cross(n).normalized()
        v = n.cross(x).normalized()
        axes = turn(x,v,(-18,12,-33)[i])
        m.solid(origin,oval(.065,n=9),.064,"chip","coal",.013,"coal_hi",*axes)
        for j in [-1,1]:
            m.disc(origin+n*.033+axes[0]*(j*.019),.010,"coal",*axes,n=7)
        m.panel(origin+n*.034,corners(.04,.009),"wool_gold",*axes)


def lens_frame(side):
    n = Vector((.37*side,.068,.925)).normalized()
    x = Y.cross(n).normalized()
    y = n.cross(x).normalized()
    return Vector((.203*side,1.718,.014)),x,y,n


def heart(m,side):
    # Another tiny reward for coming close. The delighted expression adds
    # warm enamel hearts to the glints in the ski goggles, in the same draw.
    center,x,y,n = lens_frame(side)
    center += n*.064+y*.013
    outline = [(0,.53),(.25,.78),(.56,.79),(.79,.63),(.91,.36),
               (.84,.014),(.67,-.193),(0,-.89),(-.67,-.193),
               (-.84,.014),(-.91,.36),(-.79,.63),(-.56,.79),(-.25,.78)]
    m.panel(center,size(outline,.069),"wool_ivory",x,y)
    m.panel(center+n*.003,size(outline,.055),"rose",x,y)
    m.panel(center+n*.005-x*.021+y*.022,oval(.009,.006,6),"crystal",*turn(x,y,28))


def face(happy):
    m = Part("beaming" if happy else "curious", PAL)
    for s in [-1,1]:
        at = cheek(s*.168,1.467,.009)
        n = (at-HEAD).normalized()
        x = Y.cross(n).normalized()
        y = n.cross(x).normalized()
        if happy:
            heart(m,s)
            line = [at+x*(i*.030)+y*(.032-i*i*.012) for i in range(-2,3)]
            m.stroke(line,.016,"coal",6)
        else:
            # Black-glass eyes, tiny cool reflections and an asymmetric brow.
            m.ball(at,(.048,.066,.028),"coal",10,7,x,y)
            m.ball(at+n*.025-x*.013+y*.022,(.016,.019,.009),"crystal",7,4,x,y)
            m.disc(at+n*.028+x*.013-y*.018,.008,"goggle_ice",x,y,8)
            start = at+y*(.104+s*.009)-n*.011
            m.stroke([start-x*.045-y*(s*.008),start+y*.014,
                      start+x*.042+y*(s*.007)],.011,"chip",6)
        blush = cheek(s*.277,1.332,.012)
        n = (blush-HEAD).normalized()
        x = Y.cross(n).normalized()
        y = n.cross(x).normalized()
        m.ball(blush,(.089 if happy else .072,.047 if happy else .032,.013),
               "rose" if happy else "cheek",10,5,x,y)
        for j in [-1,1]:
            m.panel(blush+n*.016+x*(.023*j),corners(.011,.025),"peach",*turn(x,y,-23))
    if not happy:
        # A gently upturned five-piece smile.
        for i in range(-2,3):
            c = cheek(.049*i,1.207+.009*i*i,.012)
            m.ball(c,(.020,.019,.019),"chip",7,4)
    else:
        # Open laugh drawn directly on the spherical face.
        rows = [(-.178,1.279,1.264,1.257),(-.131,1.26,1.210,1.179),
                (-.082,1.245,1.191,1.142),(0,1.24,1.197,1.127),
                (.082,1.245,1.191,1.142),(.131,1.26,1.213,1.179),
                (.178,1.279,1.264,1.257)]
        strips = [[cheek(x,y,.012) for y in ys] for x,*ys in rows]
        for i,(a,b) in enumerate(zip(strips,strips[1:])):
            m.face([a[0],a[1],b[1],b[0]],"coal")
            m.face([a[1],a[2],b[2],b[1]],"rose" if i in [2,3] else "coal")
        for s in [-1,1]:
            m.ball(cheek(s*.173,1.27,.012),(.024,.026,.021),"coal",7,4)


def nose():
    # The root of this part is the pivot for the tiny post-boop spring.
    m = Part("carrot", PAL+Y*1.369)
    axis = Vector((.165,.145,1)).normalized()
    u = Y.cross(axis).normalized()
    m.revolve((0,0,-.041),[(0,0,"root"),(.094,.005,"root"),
              (.106,.047,"carrot"),(.098,.111,"root"),(.093,.118,"carrot"),
              (.073,.173,"peel"),(.068,.181,"carrot"),(.049,.223,"root"),
              (.047,.231,"carrot"),(.029,.277,"peel"),(0,.306,"peel")],
              n=12,axle=axis,u=u)


def scarf(m):
    m.wrap((0,0,-.466),[
        (.868,.565,.531,0,"wool_rust"),(.880,.619,.589,0,"wool_rust"),
        (.903,.632,.596,0,"wool_red"),(.939,.622,.588,0,"wool_ivory"),
        (.962,.608,.572,0,"wool_gold"),(.985,.592,.562,0,"wool_red"),
        (1.054,.557,.527,0,"wool_orange"),(1.086,.512,.477,0,"wool_pink"),
        (1.101,.44,.411,0,"wool_red"),(1.075,.393,.381,0,"wool_rust"),
        (.856,.423,.404,0,"wool_rust"),(.868,.565,.531,0,"wool_rust")],28,True)
    # The overlapping tails follow the belly and cast individual shadows.
    for short in [True,False]:
        rows = [
            (1.041 if not short else .966,"wool_rust"),
            (.904,"wool_red"),(.828,"wool_red"),(.723,"wool_red"),
            (.681,"wool_ivory"),(.652,"wool_gold"),(.618,"wool_red"),
            (.577,"wool_red"),(.508,"wool_ivory"),(.485,"wool_gold"),
            (.462,"wool_red"),(.429,"wool_rust"),(.387,"wool_red")]
        if short:
            rows = rows[:8]
        ribbon = []
        for h,tint in rows:
            t = 1-h
            x = -.281-t*.33 if short else -.27+.161*t+.024*sin(t*7)
            u = X*.094 if short else X*.089
            points = []
            for i in [-1,0,1]:
                height = h + i*(.038 if not short else -.023)
                pt = breast(x+u.x*i,height,.041 if short else .066)
                if height > .895:
                    pt.z = max(pt.z,.098+(.0 if short else .015))
                if i == 0:
                    pt.z += .011
                points.append(pt)
            ribbon.append(points)
        for (a,b),(_,tint) in zip(zip(ribbon,ribbon[1:]),rows):
            for j in [0,1]:
                m.face([a[j],b[j],b[j+1],a[j+1]],tint,Z)
                m.face([a[j]-.045*Z,b[j]-.045*Z,b[j+1]-.045*Z,a[j+1]-.045*Z],"wool_rust",-Z)
            for j in [0,-1]:
                m.face([a[j],b[j],b[j]-Z*.045,a[j]-Z*.045],"wool_rust",X*(-1 if j==0 else 1))
        end = ribbon[-1]
        for j in range(6):
            p = end[0].lerp(end[2],(j+.5)/6)-Z*.013
            tip = p + Vector((-.011 if short else .009,-.087-.014*(j%2),.012))
            m.pipe(p+Y*.009,tip,.015,"wool_red" if j%3 else "wool_ivory",5,.011)
    m.ball((-.259,.976,.064),(.162,.133,.105),"wool_red",12,6)
    m.plate((-.259,.978,.161),.144,.113,.031,"wool_ivory","wool_gold",.022,.007,"wool_ivory")
    paw(m,(-.259,.98,.178),.061,"wool_rust")


def cap(m):
    crown = Vector((0,0,-.464))
    m.wrap(crown,[
        (1.61,.413,.406,0,"wool_black"),
        (1.667,.489,.449,0,"wool_deep"),
        (1.783,.473,.446,-.011,"wool_blue"),
        (1.845,.454,.416,-.016,"wool_cyan"),
        (1.883,.439,.396,-.021,"wool_blue"),
        (1.933,.414,.381,-.031,("wool_wave","wool_blue")),
        (2.024,.372,.336,-.053,"wool_ice"),
        (2.054,.337,.302,-.069,"wool_cyan"),
        (2.105,.262,.263,-.096,"wool_blue"),
        (2.147,.195,.211,-.137,"wool_deep"),
        (2.195,.102,.135,-.191,"wool_wave"),
        (2.223,0,0,-.23,"wool_blue")],30,True)
    # Swept snowflake diamonds sewn into the woven band.
    for i in range(15):
        angle = tau*(i+.5)/15
        n = X*sin(angle) + Z*cos(angle)
        def stitch(a,y,w,d,offset):
            return crown+Vector((offset+sin(a)*w,y,cos(a)*d))
        p = [stitch(angle,2.015,.391,.349,-.052),
             stitch(angle-.13,1.954,.419,.384,-.036),
             stitch(angle,1.901,.447,.401,-.023),
             stitch(angle+.13,1.954,.419,.384,-.036)]
        m.face(p,"wool_ivory",n)
    m.wrap(crown,[
        (1.622,.473,.432,0,"wool_black"),
        (1.639,.502,.463,0,"wool_red"),
        (1.692,.513,.475,0,("wool_orange","wool_red")),
        (1.783,.506,.47,0,"wool_pink"),
        (1.819,.493,.453,0,"wool_rust"),
        (1.834,.437,.409,0,"wool_rust")],36,True)
    pom = Vector((-.242,2.21,-.462))
    m.ball(pom,(.153,.152,.155),"wool_ivory",12,6)
    for i in range(8):
        a = i*tau/8
        pt = pom+Vector((cos(a),sin(a),-.21+.44*(i%2)))*.128
        m.ball(pt,(.05,.053,.069),"wool_ivory" if i%2 else "wool_gold",7,4)
    # Goggles pushed onto the beanie keep both expressions visible.
    m.wrap(crown,[
        (1.662,.517,.488,0,"coal"),
        (1.685,.521,.491,0,"chip"),
        (1.744,.523,.493,0,"coal"),
        (1.769,.517,.488,0,"coal")],24)
    m.plate((0,1.711,.068),.192,.115,.083,"wool_black","chip",.031,.014,"coal_hi")
    lens = [(-.188,.052),(-.136,.112),(.086,.132),(.192,.084),
            (.197,-.036),(.137,-.107),(-.084,-.111),(-.159,-.052)]
    for s in [-1,1]:
        center,x,y,n = lens_frame(s)
        outline = [(s*u,v) for u,v in lens]
        m.solid(center,outline,.105,"goggle_sea","wool_black",.018,"coal_hi",x,y)
        m.panel(center+n*.054,size(outline,.864),"goggle_deep",x,y)
        m.panel(center+n*.056,[(u*s,v) for u,v in [
            (-.122,.023),(.154,.062),(.153,-.021),(.109,-.085),
            (-.068,-.084),(-.123,-.031)]],"goggle_haze",x,y)
        m.panel(center+n*.058,[(u*s,v) for u,v in [
            (-.119,-.028),(-.068,-.084),(.109,-.084),(.146,-.037),
            (.053,-.053),(-.051,-.025)]],"goggle_sea",x,y)
        m.panel(center+n*.059,[(u*s,v) for u,v in [
            (-.11,.054),(-.054,.082),(-.091,-.044),(-.13,-.012)]],"goggle_ice",x,y)
        shine(m,center+n*.061+x*(.088*s)+y*.04,.04,x,y,"crystal")
        # Side clasp follows the headband tangent.
        clasp = Vector((.846*s,0,.533)).normalized()
        m.plate((s*.442,1.715,-.191),.094,.129,.045,"lift_gold","wool_black",
                .016,.007,"wool_ivory",Y.cross(clasp),Y)


def mascot():
    m = Part("patroller", PAL)
    coat(m)
    forearms(m)
    scarf(m)
    cap(m)
    face(False)
    face(True)
    nose()

# The three service winches share a housing and a single rotating drum.
# The visible pieces sit inside the existing 3.0 × 2.4 × 2.0 m apron.
HOUSING = Vector((1.65,1.2,0))
DRIVE = Vector((-.356,.005,.901))


def ridge_badge(m, center, r, u=X,v=Y):
    center = Vector(center)
    n = u.cross(v)
    def patch(i, pts, tint):
        m.panel(center+n*(.002*i),size(pts,r),tint,u,v)
    patch(0,[(-1,-.59),(-.46,.22),(-.252,.011),(.12,.72),(.445,.146),
             (.535,.23),(1,-.59)],"lift_ice")
    patch(1,[(-.616,-.59),(.12,.72),(.858,-.59)],"lift_ivory")
    patch(2,[(-.351,-.59),(-.012,.023),(.094,-.115),(.18,.202),
             (.62,-.59)],"lift_sage")
    patch(3,[(-1,-.69),(1,-.69),(.884,-.795),(-.879,-.795)],"lift_sun")


def chevrons(m,center,span,height,count,u=X,v=Y):
    center = Vector(center)
    m.panel(center,chamfer(span,height,.026),"seal",u,v)
    step = (span - .1)/count
    for i in range(count):
        x = (i+.30)*step-span*.5+.05
        m.panel(center+u*x+u.cross(v)*.003,[(-.3,-.37),(.21,-.37),
                (.51,.37),(0,.37)],"lift_gold",u*step,v*height)


def machine_floor(m):
    m.plate((0,-1.089,0),2.96,.222,1.953,"skid","hull",.039,.028,"hull_lit")
    m.plate((0,-.921,0),2.79,.152,1.826,"hull_edge","hull",.019,.011,"lift_chrome")
    for s in [-1,1]:
        c = Z*(s*.98)-Y*1.087
        chevrons(m,c,1.493,.13,8,X*s,Y)
        for d in [-1,1]:
            m.panel(c+X*(d*1.115),chamfer(.537,.117,.033),"shadow",X*s,Y)
            m.panel(c+Z*(s*.003)+X*(d*1.115)-Y*.038,corners(.42,.012),"hull",X*s,Y)


def drive_housing(m):
    # Deep ridged housing, stepped flange, bolt seats and brake guard.
    c = Vector((DRIVE.x,DRIVE.y,.814))
    m.disc(c,.834,"shadow",n=24)
    m.revolve(c,[(.72,-.015,"seal"),(.84,-.015,"hull_lit"),
                  (.861,.043,"lift_chrome"),(.855,.081,"hull_edge"),
                  (.805,.121,"hull"),(.74,.121,"skid"),(.714,.087,"seal"),
                  (.713,.022,"shadow"),(.677,.018,"shadow"),(.677,-.02,"seal")],26,axle=Z)
    m.ring(c+Z*.124,.787,.806,"lift_orange",n=26)
    m.ring(c+Z*.125,.75,.766,"lift_chrome",n=26)
    for i in range(10):
        a = i*tau/10
        k = X*cos(a)+Y*sin(a)
        at = c+k*.777 + Z*.131
        m.disc(at,.038,"skid",n=8)
        m.disc(at+Z*.003,.025,"lift_flash",n=6)
    m.plate((-.36,.84,.841),1.55,.108,.068,"lift_orange","lift_red",.025,.013,"lift_sun")
    # Hide the rotating upper edge behind a painted safety brow.
    for s in [-1,1]:
        p = c+X*(s*.711)+Y*.705+Z*.091
        m.plate(p,.177,.384,.107,"lift_orange","lift_red",.034,.015,"lift_sun",*turn(X,Y,40*s))
        m.disc(p+Z*.055,.036,"hull",n=8)
        m.disc(p+Z*.058,.018,"lift_chrome",n=6)


def drum():
    m = Part("drive",HOUSING+DRIVE)
    m.revolve(O,[(.61,-.05,"lift_red"),(.68,-.05,"copper"),
                 (.682,.002,"lift_sun"),(.655,.027,"lift_orange"),
                 (.567,.027,"lift_red"),(.548,.004,"copper"),(.548,-.044,"lift_red"),
                 (.61,-.05,"lift_red")],24,axle=Z)
    for i in range(6):
        a = i*tau/6
        u,v = turn(X,Y,60*i)
        origin = u*.372
        spoke = [(-.233,.084),(.209,.053),(.249,-.063),(.15,-.059),(-.242,-.122)]
        m.solid(origin,spoke,.067,"lift_orange","lift_red",u=u,v=v)
        m.panel(origin+Z*.035,[(-.185,.049),(.18,.025),(.198,-.021),(-.169,-.056)],"copper",u,v)
        m.panel(origin+Z*.038,[(-.165,.037),(.185,.024),(.154,.009),(-.178,.014)],"lift_sun",u,v)
        m.disc(u*.608+Z*.038,.041,"copper",u,v,n=7)
        m.disc(u*.608+Z*.041,.023,"lift_ivory",u,v,n=6)
        m.ring(Z*.03,.633,.655,"lift_gold",n=3,start=a+.06,sweep=.73)
    m.revolve(O,[(0,-.04,"seal"),(.209,-.04,"copper"),(.229,.018,"lift_red"),
                 (.216,.048,"lift_sun"),(.187,.057,"hull_lit"),(.139,.057,"lift_chrome"),
                 (.132,.073,"skid"),(0,.073,"skid")],14,axle=Z)
    m.panel(Z*.077,oval(.097,n=6),"lift_chrome")
    m.panel(Z*.08,oval(.066,n=6),"hull")
    m.panel(Z*.083,oval(.031,n=6),"shadow")


def panel(m):
    c = Vector((.857,.001,.837))
    m.plate(c,.646,1.623,.108,"lift_sage","skid",.044,.019,"lift_tide")
    m.plate(c+Y*.462+Z*.051,.575,.588,.068,"skid","hull",.045,.014,"hull_edge")
    # Aneroid dial with a broad needle. Fine marks stop before the danger arc.
    dial = c + Y*.463 + Z*.099
    m.solid(dial,oval(.231,n=20),.044,"lift_ivory","lift_chrome",.009,"lift_flash")
    m.ring(dial+Z*.024,.143,.184,"hull_edge",n=10,start=0,sweep=pi*1.2)
    m.ring(dial+Z*.026,.143,.184,"lift_red",n=4,start=-.59,sweep=.72)
    for i in range(8):
        n = X*cos(i*.59-.52) + Y*sin(i*.59-.52)
        m.stripe(dial+Z*.027+n*.128,dial+Z*.027+n*.191,.014,"seal")
    m.panel(dial+Z*.029,[(-.045,-.041),(.112,.139),(.001,-.069)],"lift_red")
    m.disc(dial+Z*.032,.039,"skid",n=10)
    m.panel(dial+Z*.028-Y*.133,corners(.12,.032),"coal_hi")
    # Three small telltales change colour when the chairlift comes online.
    m.panel(c+Z*.059+Y*.044,chamfer(.542,.13,.018),"seal")
    for i in range(3):
        m.panel(c+Z*.062+X*((i-1)*.157)+Y*.044,chamfer(.124,.075,.015),"indicator")
    m.plate(c-Y*.389+Z*.061,.54,.58,.046,"shadow","deep",.028,.011,"lift_ice")
    for i in range(5):
        m.panel(c+Z*.086-Y*(.196+.095*i),chamfer(.411,.051,.014),"hull_lit")
        m.panel(c+Z*.088-Y*(.182+.095*i),corners(.367,.012),"lift_chrome")


def flank(m,s):
    u, v, n = -Z*s, Y, X*s
    center = n*1.384
    m.plate(center,1.393,1.831,.092,"hull","skid",.103,.016,"hull_lit",u,v)
    c = center+n*.049
    m.panel(c+Y*.349,chamfer(1.195,.811,.075),"lift_sage",u,v)
    m.panel(c+n*.003+Y*.349,chamfer(1.089,.712,.062),"skid",u,v)
    ridge_badge(m,c+n*.007+Y*.369,.395,u,v)
    for i in [-1,1]:
        # Recessed conduits and their steel unions.
        x = u*(i*.683)
        base = n*1.421+x
        m.pipe(base-Y*.823,base+Y*.834,.061,"copper_hi",8)
        for level in [-.705,.007,.726]:
            m.pipe(base+Y*(level-.056),base+Y*(level+.056),.078,"lift_chrome",8)
    m.panel(c-Y*.45,chamfer(1.176,.579,.042),"shadow",u,v)
    for j in range(5):
        p = c-Y*(.237+.107*j)
        m.panel(p+n*.003,chamfer(1.083,.059,.015),"hull_lit",u,v)
        m.panel(p+n*.006+Y*.017,corners(1.03,.015),"hull_edge",u,v)
    m.panel(c-Y*.109,corners(1.15,.026),"lift_sun",u,v)


def machine():
    m = Part("housing",HOUSING)
    machine_floor(m)
    m.plate((0,.033,0),2.773,1.873,1.598,"hull","hull_lit",.134,.048,"hull_edge")
    for s in [-1,1]:
        for t in [-1,1]:
            p = X*(1.338*s)+Z*(.828*t)
            m.plate(p,.205,1.914,.218,"lift_sage","hull_lit",.044,.021,"lift_tide")
            for i in [-1,1]:
                m.plate(p+Y*(i*.691),.236,.135,.24,"lift_chrome","hull_lit",.011)
        flank(m,s)
    # Stepped lid and a recessed slatted intake.
    m.plate((0,.971,0),2.92,.186,1.879,"lift_orange","lift_red",.044,.018,"lift_sun")
    m.plate((0,1.102,0),2.721,.171,1.741,"hull_lit","hull",.054,.018,"hull_edge")
    m.panel(Y*1.191,chamfer(1.883,1.087,.099),"seal",X,-Z)
    for j in range(11):
        m.panel(Y*1.194+X*((j-5)*.151),chamfer(.097,.912,.021),"hull_edge",X,-Z)
    # Service door on the return approach.
    back = Vector((0,.011,-.804))
    m.panel(back,chamfer(2.327,1.527,.124),"skid",-X,Y)
    m.panel(back-Z*.004,chamfer(2.172,1.37,.095),"lift_sage",-X,Y)
    m.panel(back-Z*.008,chamfer(1.95,1.188,.082),"hull",-X,Y)
    ridge_badge(m,back-Z*.012,.684,-X,Y)
    for s in [-1,1]:
        m.plate(back+X*(1.062*s),.164,.271,.089,"lift_chrome","skid",.013,.009,"lift_flash")
    drive_housing(m)
    panel(m)
    drum()

# Road cuts ----------------------------------------------------------------
# These are local-sized meshes for the eight original snowbank boxes. Inside
# the route the plough leaves a near-vertical compacted face. The rounded top
# stays close to 1.30 m above the snow. More wind-scour appears toward the
# inaccessible outside edge, with a handful of sunlit basalt inclusions.

def ice_teeth(m,position,scale):
    position = Vector(position)
    for i,length in enumerate([.115,.223,.142,.068]):
        a = position+Z*((i-1.5)*.066*scale)
        t = a+Vector((-.006,-length*scale,-.014))
        m.revolve(a,[(0,-length*scale,"glaze"),(.031*scale,-.044*scale,"glaze_hi"),
                     (.027*scale,.015*scale,"glaze")],5)
        m.stripe(a-X*.029*scale-Y*.021,t-X*.004+Y*.029,.006,"crystal",-X)


def boulder(m,at,r,depth,angle):
    center = Vector(at)
    rows = []
    for y,scale,offset in [(-.82,.52,0),(-.15,1,.09),(.39,.91,.04),(.73,.53,.07)]:
        row = []
        for i in range(7):
            t = tau*i/7+angle
            k = scale*(1+.15*sin(3*t+.6))
            row.append(center+Vector((depth*k*sin(t),r*(y+.061*cos(t)),r*(k*cos(t)+offset))))
        rows.append(row)
    shade = ["basalt","slate","shale","flint","slate","basalt","slate"]
    for i,(low,high) in enumerate(zip(rows,rows[1:])):
        for k in range(7):
            j = (k+1)%7
            if i >= 2:
                ink = "milk" if k%2 else "frost"
            else:
                ink = shade[(k+i)%7]
            m.face([low[k],low[j],high[j],high[k]],ink)
    m.face(rows[-1],"crystal",Y)


def sprig(m,at,hand):
    at = Vector(at)
    u = Z*hand
    end = at+Y*.168+u*.33
    m.pipe(at,end,.012,"bark",5,.006)
    for i in range(5):
        start = at+(end-at)*(i*.178)
        for n in [-1,1]:
            tip = start + u*(.102-.008*i) + Y*(n*.074+.025)-X*.033
            a = start+u*.03
            m.face([a,tip,start+u*.084], "spruce" if n < 0 else "spruce_hi", -X)
    m.ball(end,(.031,.032,.038),"crystal",7,4,smooth=False)


def plough_section(z,length,seed):
    phase = z+seed*5.11
    slow = sin(.77*phase+.4)
    fast = sin(2.38*phase+.67)
    crust = .7*cos(1.66*phase+.16)+.3*fast
    cut = 1-min(1,(length*.5-abs(z))/.66)
    x = -.973+.045*fast+.084*cut
    lip = .413+.054*crust+.047*slow-.069*cut
    powder = min(.118+.072*slow+.117*fast,lip-.141)
    peak = .634+.035*slow+.021*fast-.048*cut
    light = "frost" if fast+.77*slow > .1 else "blueice"
    shadow = "pack" if fast < 0 else "glacier"
    # Start at the underside facing the route. Wind-carved striations taper
    # into a broad smooth drift, punctuated by an occasional shelf of ice.
    return [
        (x+.008,-.696,"firn"),
        (x-.027,-.543+.064*crust,"pack"),
        (x+.036,-.416+.037*fast+.069*slow,light),
        (x-.026,-.258+.053*slow+.065*crust,"blueice"),
        (x+.091,-.163+.041*slow+.045*crust,shadow if crust < .2 else light),
        (x+.069,powder-.083,"blueice"),
        (x+.011,powder-.046,light),
        (x+.088,powder,"frost" if fast < .3 else shadow),
        (x+.126,lip-.104,"pack" if fast < .4 else light),
        (x+.023,lip-.046,"blueice"),
        (x-.027,lip,"frost"),
        (x+.046,lip+.041,"milk"),
        (x+.109+.068*fast,peak-.067,"frost" if crust < -.3 else "milk"),
        (-.637+.091*crust,peak+.012+.036*crust,"crystal"),
        (-.181+.105*slow,peak+.023+.049*crust,"milk"),
        (.306+.12*fast,peak+.018+.119*slow,light),
        (.742+.028*crust,peak-.033+.124*fast,"frost"),
        (.959,.378+.099*slow,"blueice"),
        (.984,-.692,"pack")]


def drift_shell(m,columns):
    # Same ridge and end points at a fraction of the cost. One light mesh
    # casts the shadow at all distances and serves as the far silhouette.
    shell = Part(m.name+"_shell",m.preview,90)
    profile = [0,1,2,3,4,6,7,8,10,11,12,14,16,17,18]
    stations = list(range(0,len(columns)-1,3))+[len(columns)-1]
    edges = [[columns[i][j] for j in profile] for i in stations]
    for a,b in zip(edges,edges[1:]):
        for i in range(len(profile)-1):
            pts,colors = zip(a[i],b[i],b[i+1],a[i+1])
            shell.face(pts,colors,smooth=(profile[i]>=12))
    for end,direction in [(edges[0],-Z),(edges[-1],Z)]:
        shell.face([p for p,c in end],[c for p,c in end],direction)
    return shell


def drift(name,length,seed):
    m = Part("drift_"+name,(0,.65,-3.0-seed*3.1),90)
    count = int(length*1.32)
    positions = []
    for i in range(count+1):
        z = length*(i/count-.5)
        z += .116*sin(i*41.81+seed) if i and i<count else 0
        positions.append(z)
    # Dry build check: contact points along the route and crest remain
    # close to the live bank's edges. Each run has its own silhouette.
    columns = []
    for z in positions:
        section = plough_section(z,length,seed)
        assert min(p[0] for p in section) >= -1.055
        assert section[14][1] < .793
        cols = []
        for j,(x,y,tint) in enumerate(section):
            skew = .176*sin(y*4.6+z*.61+seed) if abs(z)<length*.49 else 0
            cols.append((Vector((x,y,z+skew)),tint))
        columns.append(cols)
    shell = drift_shell(m,columns)
    for k,(a,b) in enumerate(zip(columns,columns[1:])):
        for i in range(len(a)-1):
            quad = [a[i],b[i],b[i+1],a[i+1]]
            xyz,ink = zip(*quad)
            # Cut each bank into alternating facets. The gentle vertex tints
            # guard against a repeating horizontal layer-cake appearance.
            diagonal = (i+k)%2
            for t in [(0,1,2),(0,2,3)]:
                m.face([xyz[(v+diagonal)%4] for v in t],
                       [ink[(v+diagonal)%4] for v in t],smooth=(i>=12))
    for end,direction in [(columns[0],-Z),(columns[-1],Z)]:
        m.face([p for p,c in end],[c for p,c in end],direction)
    for i in range(5):
        idx = 3+int((i+.2)*((count-4)/5))
        edge = columns[idx][10][0]
        ice_teeth(m,edge+Vector((-.017,.019,.006)),.94+.2*cos(i*1.57))
    for i in range(6):
        idx = 2+int((i+.41)*(count-5)/6)
        x,y,z = columns[idx][3][0]
        r = .209+.148*(1+sin(1.73*i+seed))
        boulder(m,(max(x+.122,-.869),y-.066,z),r,.181,i)
        boulder(m,(max(x+.054,-.947),y-.095,z+r*.923),r*.565,.11,i+.23)
        # Keep the rhythm of the dark outcrops in the distant road cuts.
        base = Vector((-.999,y-.066,z))
        tip = base-X*.072
        rim = [base+r*(Z*(.19+.94*cos(j*tau/6))+Y*.66*sin(j*tau/6)) for j in range(6)]
        for j,ink in enumerate(["slate","frost","shale","slate","basalt","slate"]):
            shell.face([tip,rim[j],rim[(j+1)%6]],ink,-X)
        # Soft caps break up the ridgeline above the sharp ploughed edge.
        cornice = columns[idx][12][0]+Vector((.021,-.03,0))
        m.ball(cornice,(.129,.123,.42+r*.45),"frost",8,4)
    for i in range(4):
        idx = 3+int((i+.44)*(count-7)/4)
        x,y,z = columns[idx][15][0]
        boulder(m,(x,y-.092,z),.259,.23,i+seed)
        if seed != 3:
            center = columns[idx][14][0]
            sprig(m,center+Vector((-.088,-.039,0)),-1 if i%2 else 1)


def banks():
    drift("forest",34,0)
    drift("road",36,1)
    drift("lodge",40,2)
    drift("ridge",36,3)

# Produce a poseable Blender inspection shelf and a compact zero-pivot GLB.
def save(out):
    out.mkdir(parents=True,exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    shelf = bpy.data.collections.new("Ridge maintenance • Mount Hood")
    scene.collection.children.link(shelf)
    material = enamel_material()
    material.name = "Lodge colours"
    material.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = .04
    total = 0
    for part in MODELS:
        obj = make_object(part,shelf,material)
        p = part.preview
        obj.location = (p.x,-p.z,p.y)
        obj.rotation_euler.z = part.yaw
        tris = len(obj.data.loop_triangles)
        total += tris
        print("MODEL",obj.name,len(obj.data.vertices),"vertices",tris,"triangles")
    bpy.context.view_layer.update()
    for obj in shelf.objects:
        if obj.name == "beaming" or obj.name.endswith("_shell"):
            obj.hide_set(True)
            obj.hide_render = True
    bpy.ops.wm.save_as_mainfile(filepath=str(out/(STEM+".blend")),compress=True)
    for obj in shelf.objects:
        obj.hide_set(False)
        obj.hide_render = False
        obj.location = (0,0,0)
        obj.rotation_euler.z = 0
    bpy.ops.export_scene.gltf(filepath=str(out/(STEM+".glb")),export_format="GLB",export_yup=True,
        export_cameras=False, export_lights=False, export_animations=False,
        export_texcoords=True, export_tangents=False, export_normals=True)
    print("ALPINE",len(MODELS),total,"triangles")


if __name__ == "__main__":
    mascot()
    machine()
    banks()
    save(Path(sys.argv[-1]).resolve())
