#!/usr/bin/env python3
"""Summit Lift workshop. Original Blue Hour architecture, service gallery and drive.

Blender 5.2 LTS. Points are in Godot metres, Y up. The centre of the 36 m
hall is z=0 on this shelf and z=-116 on the mountain. Its front is positive Z.
This master uses the original club construction tools and Civic Brass outlines.
"""
from math import cos, sin, tau
from pathlib import Path
import sys
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE.parent / "ui" / "blue_hour"))
import bluehour_alpine as club
from bluehour_alpine import Part, INKS, X, Y, Z, O, corners, chamfer, oval, turn, paw, ridge_badge
from lettering import GLYPHS, outlines

INKS.update({
    "tar": ("122139",.31,.12), "rivets": ("70899f",.67,.18),
    "beam": ("28415a",.53,.19), "edge": ("466887",.59,.22),
    "sky": ("7ac6d0",.47,.27), "ocean": ("177887",.48,.27),
    "paint": ("125566",.46,.27), "gasket": ("0e2430",.12,.10),
    "shingle": ("303b54",.35,.18), "crown": ("162f42",.35,.18),
    "cedar": ("895336",.07,.28), "plank": ("996547",.07,.26),
    "pine": ("c38452",.07,.31), "walnut": ("573335",.07,.14),
    "hickory": ("663d35",.07,.21), "bark_edge": ("dba36c",.07,.33),
    "clay": ("984032",.41,.27), "enamel": ("db562a",.47,.25),
    "trim": ("f89234",.51,.32), "safety": ("ffc14a",.43,.39),
    "vanilla": ("ffedbf",.19,.49), "coolwhite": ("d4f2fa",.26,.43),
    "lamp": ("ffdda0",.913,.95), "lamp_edge": ("fb9949",.91,.76),
    "lantern": ("abfff0",.923,.94), "lantern_edge": ("40ddd6",.926,.72),
    "ready": ("ffaf4c",.99,.91), "lantern_low": ("54cace",.923,.59),
    "hot": ("ffbe71",.915,.77), "frosted": ("ffe5b5",.915,.73),
    "pine_shadow": ("3f3237",.07,.12), "smoke": ("3e546c",.51,.17),
})

BAYS = (-17.64,-12,-6,0,6,12,17.64)
EAVE = 9.65
PEAK = 7.66
SLOPE = .325
SHEAVE = Vector((-2.73,5.623,.327))


class Assembly(Part):
    def box(self,at,dims,color,side=None):
        self.plate(at,*dims,color,side or color)

    def beam(self,a,b,h,d,face,side=None,n=Z):
        # Front follows a plane and the short axis stays perpendicular to it.
        a,b = Vector(a),Vector(b)
        u = (b-a).normalized()
        v = n.cross(u).normalized()
        self.plate((a+b)*.5,(b-a).length,h,d,face,side or face,u=u,v=v)

    def lit_strip(self,at,span,direction,frame,n,light):
        # A thin folded bezel visible from below and from both approaches.
        self.plate(at,span+.22,.41,.108,"tar","beam",.071,u=direction,v=frame)
        self.plate(at+n*.068,span+.08,.248,.068,light+"_edge","edge",.053,u=direction,v=frame)
        self.plate(at+n*.103,span,.183,.039,light,light,.031,u=direction,v=frame)
        for s in [-1,1]:
            tip = at+n*.074+direction*(s*(span*.5+.035))
            self.plate(tip,.098,.326,.112,"edge","tar",u=direction,v=frame)

    def lettering(self,at,text,height,ink,u=X,v=Y,space=11):
        # One continuous silhouette per glyph. A few short quadratic arcs
        # follow the same editable Civic Brass contours as the front end.
        scale = height/100
        width = sum(GLYPHS[c][0]+space for c in text)-space
        cursor = -width*.5
        for ch in text:
            w,path = GLYPHS[ch]
            loops = outlines(path)
            assert len(loops)<=1, "Use open-counter workshop characters"
            if loops:
                loop = loops[0]
                result = []
                i = 0
                while i<len(loop):
                    x,y,anchor = loop[i]
                    if anchor:
                        result.append((x,y))
                    else:
                        a,b = result[-1]
                        k,l,_ = loop[i+1]
                        for j in range(1,4):
                            t = j/4
                            result.append(((1-t)**2*a+2*t*(1-t)*x+t*t*k,
                                           (1-t)**2*b+2*t*(1-t)*y+t*t*l))
                    i += 1
                if result[-1] == result[0]:
                    result.pop()
                self.panel(at,[((cursor+x)*scale,(50-y)*scale) for x,y in result],ink,u,v)
            cursor += w+space


def roofline(x):
    return PEAK-abs(x)*SLOPE


def canopy():
    # Only this light envelope casts a roof shadow. A shallow snow blanket
    # caps the dark folded edge. Exposed rafters belong to a separate draw.
    m = Assembly("eaves")
    for s in [-1,1]:
        ridge = Vector((0,PEAK,0))
        lip = Vector((s*EAVE,roofline(EAVE),0))
        m.beam(ridge,lip,.23,35.85,"walnut","cedar")
        m.beam(ridge+Y*.165,lip+Y*.165,.154,35.87,"tar","shingle")
        m.beam(ridge+Y*.365,lip+Y*.365,.277,35.91,"blueice","milk")
        m.box((s*9.19,4.42,0),(.47,.24,35.8),"tar","hickory")
    m.box((0,7.94,0),(.52,.42,35.94),"frost","milk")
    # Both gable ends share the same cut. The warm transom glazing and
    # painted fascia are installed separately in front of this wall.
    for s in [-1,1]:
        m.solid(Z*s*17.592,[(-9.32,4.41),(9.32,4.41),(0,7.50)],.124,
                "hickory","walnut",u=X*s,v=Y)


def ceiling(m):
    for s in [-1,1]:
        for i in range(12):
            x1 = s*(i*.78+.02)
            x2 = s*((i+1)*.78-.01)
            c = ["pine","plank","cedar","plank","cedar"][i%5]
            # Tongue-and-groove cedar boards and contrasting purlins.
            m.face([(x1,roofline(x1)-.13,-17.6),(x1,roofline(x1)-.13,17.6),
                    (x2,roofline(x2)-.13,17.6),(x2,roofline(x2)-.13,-17.6)],c,-Y)
        for x in [1.94,4.65,7.23]:
            y = roofline(x)-.24
            m.box((x*s,y,0),(.225,.215,35.33),"beam","walnut")
            m.box((x*s,y-.12,0),(.246,.04,35.36),"tar","pine")
        # A high, insulated service chase at the outer edge of the roof.
        m.box((8.73*s,4.387,0),(.61,.258,35.67),"paint","beam")
        m.box((8.41*s,4.341,0),(.085,.062,35.65),"trim","trim")
    m.box((0,7.31,0),(.411,.40,35.45),"tar","hickory")
    m.box((0,7.106,0),(.465,.071,35.53),"paint","edge")


def girder(m,z,outer):
    # Pratt trusses, gusset plates and through bolts. Broad colour changes
    # make the structure legible from the two opposed open approaches.
    span = 17.73
    m.box((0,4.433,z),(span,.239,.18),"beam","tar")
    for h in [4.29,4.573]:
        m.box((0,h,z),(span,.063,.313),"edge","paint")
    for s in [-1,1]:
        m.beam((0,PEAK-.24,z),(s*8.99,roofline(8.99)-.24,z),.244,.27,"pine","hickory")
        for j in range(3):
            a = 2.73*j
            b = a+2.73
            if not outer:
                # Shaped open voids above the tie beam admit cool light.
                m.beam((s*a,4.58,z),(s*b,roofline(b)-.27,z),.13,.152,"enamel","clay")
                m.beam((s*b,4.59,z),(s*b,roofline(b)-.26,z),.13,.16,"ocean","paint")
            if j and not outer:
                m.box((s*a,4.545,z),(.45,.414,.23),"smoke","edge")
                for f in [-1,1]:
                    m.disc(Vector((s*a,4.573,z+f*.119)),.066,"rivets",X*f,Y,6)
        # The rider travels beneath the left eave with a camera height of
        # approximately 3.31 m. Keep the entire haunch above that clearance.
        m.beam((s*8.87,3.955,z),(s*7.61,4.465,z),.179,.238,"enamel","clay")
        m.box((s*8.786,4.12,z),(.29,.568,.378),"beam","edge")
        if not outer:
            m.box((s*.082,5.86,z),(.103,2.76,.135),"beam","edge")
    if not outer:
        m.plate((0,4.58,z),.786,.57,.337,"ocean","beam",.084)
        for s in [-1,1]:
            m.panel((0,4.585,z+s*.175),chamfer(.252,.251,.063),"lamp_edge",X*s,Y)


def crest(m,c,u,n,scale):
    m.disc(c,.808*scale,"tar",u,Y,24)
    m.disc(c+n*.012,.749*scale,"trim",u,Y,24)
    m.disc(c+n*.024,.694*scale,"paint",u,Y,24)
    m.ring(c+n*.036,.604*scale,.628*scale,"coolwhite",u,Y,24)
    paw(m,c+n*.047,.476*scale,"vanilla",u,Y)


def gable(m,s):
    u,n = X*s,Z*s
    c = n*17.673
    # Each end is framed by stepped windboards and a stained-glass fan.
    for side in [-1,1]:
        for j in range(9):
            a = .48+j*.814
            b = a+.703
            h1,h2 = roofline(a)-.49,roofline(b)-.49
            tint = ["hot","frosted","lamp_edge","lamp"][j%4]
            m.panel(c,[(side*a,4.64),(side*b,4.64),(side*b,h2),(side*a,h1)],tint,u,Y)
            if j<7:
                m.panel(c+n*.005,[(side*a,4.93),(side*b,4.93),(side*b,5.04),(side*a,5.04)],
                        "walnut",u,Y)
        for y,dye,height in [(-.286,"clay",.226),(-.163,"enamel",.148),(-.061,"safety",.059)]:
            m.beam(c+n*.175+Y*(PEAK+y),
                   c+n*.175+Y*(roofline(9.54)+y)+u*(side*9.54),height,.146,dye,dye,n)
        for i in range(6):
            x = 8.91-i*.237
            length = (.119,.276,.167,.09,.243,.176)[i]
            m.revolve(c+n*.241+u*(x*side)+Y*(roofline(x)-.131),
                      [(0,-length,"glaze"),(.074,0,"glaze_hi"),(.048,.106,"glaze")],5)
    sign = c+n*.197+Y*5.17
    m.plate(sign,9.64,1.289,.169,"trim","clay",.224,.024,"safety",u,Y)
    m.panel(sign+n*.089,chamfer(9.46,1.116,.167),"crown",u,Y)
    m.lettering(sign+n*.11,"SUMMIT LIFT",.87,"lamp",u,Y,17)
    for side in [-1,1]:
        for j in range(2):
            origin = sign+n*.109+u*(side*(3.78+j*.384))
            m.panel(origin,[(-.164*side,.24),(.063*side,.24),(.205*side,0),
                    (.063*side,-.24),(-.164*side,-.24),(-.022*side,0)],"lantern_edge",u,Y)
    crest(m,c+n*.232+Y*6.544,u,n,.92)
    for side in [-1,1]:
        # Tapered ridge shadow over each door jamb.
        m.plate(c+n*.16+u*(side*7.21)+Y*4.41,2.6,.236,.17,"paint","tar",.053,u=u,v=Y)
        m.panel(c+n*.25+u*(side*7.21)+Y*4.41,corners(2.14,.074),"lantern",u,Y)


def wall_rib(m,s,z):
    u,n = Z*s,-X*s
    c = X*(s*8.904)+Z*z
    if s<0 and z< -10:
        # The existing seat is slightly wider than the boarding recess.
        # Leave all detailing in that recess above the seated rider's head.
        m.plate(c+Y*4.08,.46,.523,.091,"tar","beam",u=u,v=Y)
        return
    m.plate(c+Y*2.136,.52,4.29,.093,"smoke","beam",u=u,v=Y)
    m.plate(c+n*.071+Y*2.136,.337,4.27,.052,"paint","tar",u=u,v=Y)
    for t in [-1,1]:
        m.panel(c+n*.102+u*(t*.141)+Y*2.11,corners(.037,4.16),"ocean",u,Y)
    for y in [.43,2.66,3.78]:
        p = c+n*.076+Y*y
        m.plate(p,.386,.181,.121,"edge","beam",.026,u=u,v=Y)
        for t in [-1,1]:
            m.disc(p+n*.063+u*(t*.113),.036,"rivets",u,Y,6)
    m.plate(c+n*.056+Y*.234,.549,.469,.183,"beam","tar",.027,u=u,v=Y)
    m.panel(c+n*.149+Y*.283,corners(.531,.092),"trim",u,Y)
    m.panel(c+n*.149+Y*.406,corners(.531,.032),"safety",u,Y)
    if abs(z)>17:
        # Tall portal reflectors are visible from either end of the hall.
        for side in [-1,1]:
            at = c+Z*side*.271+n*.023
            m.panel(at+Y*1.98,corners(.225,3.91),"paint",X*side,Y)
            for y in [.42,1.15,1.88,2.61,3.34]:
                m.panel(at+Y*y+Z*(side*.004),[(-.109,-.22),(.109,-.055),
                        (.109,.221),(-.109,.055)],"safety",X*side,Y)


def clerestory(m,s,z,index):
    # The side walls are inset into the concrete cut. Pairs of frosted
    # panes and louvred vents throw alternating glints into the interior.
    u,n = Z*s,-X*s
    center = X*(s*8.899)+Z*z
    rim = center + Y*3.381
    m.plate(rim,4.997,1.072,.096,"tar","beam",.086,u=u,v=Y)
    for j in range(5):
        k = j-2
        p = rim+u*(k*.948)+n*.055
        if (j+index+(1 if s>0 else 0))%5 == 0:
            m.panel(p,corners(.866,.778),"gasket",u,Y)
            for b in range(4):
                v = p+Y*((b-1.5)*.16)
                m.panel(v+n*.007,corners(.777,.072),"edge",u,Y)
                m.panel(v+n*.011+Y*.04,corners(.777,.017),"rivets",u,Y)
            continue
        cool = (index+(1 if s<0 else 0))%3 == 1
        lit = "lantern" if cool else "lamp"
        base = "lantern_low" if cool else "lamp_edge"
        pts = [p+u*x+Y*y for x,y in corners(.864,.795)]
        m.face(pts,[lit,lit,base,base],n)
        m.panel(p+n*.006-Y*.107,corners(.864,.048),"hickory",u,Y)
        m.panel(p+n*.009,[(.024,.046),(.101,.334),(.193,.334),(.112,.046)],
                "coolwhite" if cool else "frosted",u,Y)
    if s<0 and z< -10:
        return
    m.plate(rim-Y*.548+n*.036,5.022,.107,.18,"pine","walnut",u=u,v=Y)
    # Low paint bands tie the exposed sections of maintenance wall together.
    for y,h,ink in [(.189,.371,"tar"),(.415,.076,"trim"),(.516,.026,"safety"),
                    (2.47,.073,"ocean"),(2.573,.021,"sky")]:
        m.panel(center+Y*y,corners(5.7,h),ink,u,Y)


def bay_number(m,s,z,number):
    u,n = Z*s,-X*s
    c = X*(s*8.87)+Y*1.522+Z*z
    m.plate(c,2.17,1.363,.086,"paint","tar",.164,u=u,v=Y)
    m.panel(c+n*.046,chamfer(2.054,1.25,.126),"ocean",u,Y)
    m.panel(c+n*.052+u*.502,chamfer(.735,1.096,.068),"crown",u,Y)
    m.lettering(c+n*.061+u*.502,str(number),.781,"vanilla",u,Y)
    ridge_badge(m,c+n*.066-u*.398+Y*.034,.496,u,Y)
    for t in [-1,1]:
        for h in [-1,1]:
            m.disc(c+n*.059+u*(.918*t)+Y*(.519*h),.025,"rivets",u,Y,6)


def cabinet(m,s,z):
    # A shuttered service hatch and flush lock. The switches remain visibly
    # distinct and occupy their original clearance in front of this wall.
    u,n = Z*s,-X*s
    c = X*(s*8.87)+Y*1.521+Z*z
    m.plate(c,2.652,1.576,.091,"tar","beam",.117,u=u,v=Y)
    m.panel(c+n*.053,chamfer(2.54,1.476,.094),"paint",u,Y)
    for i in range(6):
        p = c+n*.058+Y*((i-2.5)*.197)
        m.panel(p,chamfer(2.219,.156,.046),"gasket",u,Y)
        m.panel(p+n*.007+Y*.021,corners(2.16,.094),"beam",u,Y)
        m.panel(p+n*.011+Y*.062,corners(2.13,.019),"rivets",u,Y)
    for side in [-1,1]:
        m.panel(c+n*.063+u*(side*1.177),corners(.061,1.084),"trim",u,Y)


def guide(m,s,z):
    # A simple hanging sign above the lift platform, visible before arrival.
    # It sits high enough for the player to pass freely underneath.
    c = Vector((-3.77,3.926,z))
    u,n = X*s,Z*s
    m.plate(c,3.725,.93,.146,"tar","beam",.108,u=u,v=Y)
    p = c+n*.079
    m.panel(p,chamfer(3.61,.813,.082),"paint",u,Y)
    m.lettering(p+n*.007+u*.111,"LIFT",.586,"lamp",u,Y,15)
    m.panel(p+n*.012+u*1.448,chamfer(.255,.447,.037),"ready",u,Y)
    a = p+n*.012-u*1.37
    m.panel(a,[(-.256,0),(.03,.239),(.216,.239),(.057,.079),(.327,.079),
               (.327,-.079),(.057,-.079),(.216,-.239),(.03,-.239)],"lantern",u,Y)
    for side in [-1,1]:
        m.box((c.x+1.371*side,4.473,z),(.084,.273,.107),"edge","beam")


def platform_mural(m):
    # Enamel panorama alongside the boarding recess. All paint sits well
    # above the chair seat and within five centimetres of the trim. The
    # small returning dog keeps the uncluttered silhouette of the paw crest.
    origin = Vector((-8.91,2.776,-14.925))
    u,n = -Z,X

    def point(x,y,layer):
        return origin+u*x+Y*y+n*(layer*.0031)

    def field(layer,pts,ink):
        m.panel(point(0,0,layer),pts,ink,u,Y)

    def bar(layer,a,b,width,ink):
        m.stripe(point(*a,layer),point(*b,layer),width,ink,n)

    def disc(layer,x,y,r,ink,steps=16):
        m.disc(point(x,y,layer),r,ink,u,Y,steps)

    field(0,chamfer(5.418,1.975,.123),"tar")
    field(1,chamfer(5.309,1.858,.099),"trim")
    field(2,chamfer(5.221,1.776,.089),"crown")
    field(3,[(-2.57,-.735),(-2.57,.053),(-1.71,.278),(-.54,.121),(.24,.236),
             (1.065,.145),(1.993,.392),(2.57,.219),(2.57,-.735)],"ocean")
    disc(4,-1.59,.353,.408,"safety",24)
    for i,(x,y) in enumerate([(-2.27,.57),(-.74,.603),(.004,.748),(.473,.616),(2.21,.461)]):
        club.shine(m,point(x,y,4),.073 if i%2 else .044,u,Y,"lamp")
    field(5,[(-2.568,-.791),(-2.568,-.157),(-2.123,.034),(-1.96,-.059),
             (-1.675,.113),(-1.409,.029),(-.554,.46),(-.382,.35),(-.084,.49),
             (.591,.094),(1.08,-.064),(1.66,.211),(1.956,.07),(2.57,.333),
             (2.57,-.79)],"sky")
    field(6,[(-1.934,-.524),(-.554,.46),(-.395,.326),(-.084,.49),
             (.729,-.202),(.917,-.586),(.046,-.496)],"coolwhite")
    field(7,[(-2.562,-.818),(-2.562,-.441),(-1.983,-.254),(-1.647,-.42),
             (-1.05,-.127),(-.787,-.124),(-.543,.349),(-.584,-.068),(-.197,.138),
             (-.011,-.13),(.243,.008),(.792,-.33),(1.964,-.151),(2.561,-.293),
             (2.561,-.818)],"paint")
    field(8,[(-2.565,-.793),(-2.565,-.344),(-1.37,-.651),(-.14,-.486),(.82,-.543),
             (2.565,-.062),(2.565,-.801)],"tar")
    for i,(x,h) in enumerate([(-2.322,.88),(-2.046,.643),(-1.788,.429),(-1.532,.272),
                              (2.299,1.057),(2.119,.773),(1.865,.665),(1.617,.478)]):
        pts = [(x-.254*h,-.766),(x-.121*h,-.463*h-.764+h),
               (x-.221*h,-.512*h-.764+h),(x,-.754+h),
               (x+.221*h,-.512*h-.764+h),(x+.124*h,-.463*h-.764+h),(x+.254*h,-.766)]
        field(9+i%2,pts,"gasket" if i%2 else "crown")
    # A little passenger is already on the way up. The scarf streams left.
    bar(6,(.585,.317),(2.518,.786),.024,"vanilla")
    bar(7,(1.329,.504),(1.329,.313),.035,"coolwhite")
    bar(7,(1.331,.318),(1.60,.186),.042,"coolwhite")
    bar(7,(1.596,.199),(1.596,-.226),.038,"coolwhite")
    bar(8,(1.609,-.227),(1.051,-.227),.077,"trim")
    bar(9,(1.185,-.241),(1.149,-.387),.073,"safety")
    bar(9,(1.295,-.241),(1.269,-.407),.064,"safety")
    field(9,[(1.218,-.19),(1.184,.041),(1.453,.028),(1.486,-.19)],"pine")
    for x,y,r in [(1.193,.171,.159),(1.37,.159,.181),(1.275,.257,.128),
                  (1.137,.113,.104),(1.488,.182,.082)]:
        disc(9.5,x,y,r,"safety",10)
    disc(10,1.123,.105,.112,"vanilla",10)
    field(10,[(1.365,.201),(1.48,.291),(1.573,.154),(1.551,.022),
              (1.445,-.028),(1.359,.043)],"walnut")
    disc(11,1.023,.155,.051,"tar",8)
    field(11,[(1.132,.259),(1.412,.259),(1.373,.159),(1.213,.145),
              (1.142,.172)],"tar")
    bar(12,(1.262,.235),(1.233,.171),.026,"lantern")
    bar(11,(1.062,.066),(1.131,.078),.016,"walnut")
    disc(12,1.102,.042,.026,"rose",8)
    field(11,[(1.391,.011),(1.288,-.056),(.708,-.139),(.768,-.069),
              (.625,-.014),(.957,-.021),(1.249,.018)],"enamel")
    bar(12,(1.194,.006),(1.435,-.025),.075,"trim")


def wall_line(m,s):
    for z in BAYS:
        wall_rib(m,s,z)
    for i,z in enumerate([-15,-9,-3,3,9,15]):
        if s<0 and z==-15:
            # A narrow luminous boarding canopy, clear of the lift rail.
            m.plate((-8.905,4.048,-14.895),4.786,.366,.081,"paint","tar",u=-Z,v=Y)
            m.panel((-8.859,4.048,-14.895),corners(4.515,.143),"ready",-Z,Y)
            continue
        clerestory(m,s,z,i)
        if i%2==1:
            bay_number(m,s,z,3-i//2)
        else:
            cabinet(m,s,z)
    # Raised twin mains hug the eave, with short coupling rings.
    for i,ink in enumerate(["clay","paint"]):
        x = (8.31-.285*i)*s
        y = 4.087 if not i else 4.115
        m.pipe((x,y,-17.39),(x,y,17.39),.102 if not i else .075,ink,8)
        for z in [-14.84,-8.84,-2.84,3.16,9.16,15.16]:
            m.pipe((x,y,z-.074),(x,y,z+.074),.125 if not i else .098,"rivets",7)
    # Boarding edge and frame at the far end. This is a continuation of
    # the wall finish above the platform, with full clearance below.
    if s<0:
        guide(m,1,-5.84)
        platform_mural(m)


def pendants(m):
    # Centreline lengths match the lamp reflections already on the deck.
    # Positions -104, -112, -120, -128 are multiples of eight in world space.
    for z in [-12,-4,4,12]:
        h = 3.964
        m.lit_strip(Vector((0,h,z)),3.15,X,Z,-Y,"lamp")
        for x in [-1.32,1.32]:
            top = 4.43 if abs(z)>10 else roofline(x)-.16
            m.box((x,(top+h)*.5,z),(.055,top-h,.064),"beam","tar")
            m.box((x,h+.122,z),(.196,.134,.441),"enamel","clay")
    for side in [-1,1]:
        x = side*5.93
        m.box((x,4.266,0),(.169,.109,35.21),"beam","tar")
        for z in [-15,-9,-3,3,9,15]:
            m.lit_strip(Vector((x,4.146,z)),1.947,Z,-X,-Y,"lantern")
    # Offset steel track above the chair return. The ribs make the long
    # perspective read all the way to the portal without extra light nodes.
    for x in [-7.05,-6.67]:
        m.box((x,4.251,0),(.099,.159,35.58),"tar","beam")
        m.box((x,4.165,0),(.15,.064,35.56),"trim","clay")
    for z in [-16.57,-14.52,-12.47,-10.42,-8.37,-6.32]:
        m.box((-6.87,4.073,z),(.625,.107,.234),"paint","beam")
        m.panel((-6.875,4.013,z),corners(.313,.157),"ready",X,Z)


def overhead(m):
    # A paired flywheel on an exposed cross-shaft over the middle bay.
    wheel = Assembly("sheave",SHEAVE)
    wheel.revolve(O,[(.804,-.117,"beam"),(.946,-.117,"tar"),
                     (.971,-.094,"enamel"),(.971,.084,"trim"),(.956,.115,"enamel"),
                     (.818,.115,"clay"),(.801,.091,"tar"),(.804,-.117,"tar")],24,axle=Z)
    wheel.revolve(O,[(0,-.165,"beam"),(.237,-.165,"trim"),
                     (.255,-.137,"paint"),(.255,.137,"edge"),
                     (.194,.157,"trim"),(.183,.181,"beam"),(0,.181,"beam")],12,axle=Z)
    wheel.disc(Z*.186,.119,"tar",n=8)
    wheel.disc(Z*.19,.076,"rivets",n=6)
    for i in range(8):
        u,v = turn(X,Y,45*i+12)
        wheel.plate(u*.516,.625,.113,.121,"enamel","clay",u=u,v=v)
        wheel.panel(u*.493+Z*.064,corners(.438,.033),"trim",u,v)
        wheel.disc(u*.882+Z*.12,.038,"safety",u,v,n=6)
    for i in [-1,1]:
        anchor = Vector((SHEAVE.x*i,SHEAVE.y,0))
        m.plate(anchor,.774,1.973,.351,"beam","tar",.128,.035,"edge")
        m.pipe(anchor-Z*.362,anchor+Z*.346,.129,"rivets",10)
        m.disc(anchor-Z*.368,.256,"trim",-X,Y,10)
        m.disc(anchor-Z*.372,.114,"tar",-X,Y,6)
    for sign in [-1,1]:
        m.pipe((SHEAVE.x,SHEAVE.y+sign*.974,SHEAVE.z),
               (-SHEAVE.x,SHEAVE.y+sign*.974,SHEAVE.z),.034,"tar",6)
    # The shaft's turning indicator matches the manual service lamps.
    m.plate((0,5.816,.17),2.176,.956,.332,"paint","tar",.126,.035,"edge")
    m.panel((0,5.816,.341),chamfer(1.961,.743,.085),"crown")
    for i in range(3):
        m.panel(((i-1)*.54,5.813,.352),chamfer(.382,.296,.033),"ready")


def roof_caps(m):
    # Small, paired louvres and a snow shelf break up the skyline. Recessed
    # slats are single-sided enamel strips, visible from each approach.
    for z in [-9,9]:
        m.plate((0,7.611,z),3.696,1.437,3.361,"paint","beam",.195,.047,"edge")
        m.plate((0,8.369,z),4.072,.153,3.715,"enamel","clay",.058)
        m.plate((0,8.551,z),4.083,.244,3.697,"milk","frost",.091,.037,"crystal")
        for side in [-1,1]:
            at = Vector((0,7.908,z+1.687*side))
            m.panel(at,chamfer(3.274,.534,.063),"tar",X*side,Y)
            for i in [-1,0,1]:
                m.panel(at+Y*(i*.141)+Z*(side*.01),corners(3.08,.066),"sky",X*side,Y)


def passenger_seat():
    # The game seat stays low. Its camera is 2.11 m above the pivot. Mount
    # the suspension aft of the passenger, on the right, under the return line.
    seat = Assembly("passenger",(-8,1.2,-13))
    seat.plate((.08,-.059,0),1.88,.128,1.176,"paint","tar",.042,.014,"edge")
    seat.plate((.08,.043,0),1.828,.125,1.103,"enamel","clay",.045,.021,"trim")
    for s in [-1,1]:
        x = .08+.431*s
        seat.plate((x,.102,-.059),.823,.075,.861,"enamel","enamel",.027,.012,"trim")
        seat.plate((x,.471,.448),.839,.694,.159,"clay","tar",.073,.029,"enamel")
        seat.plate((x,.481,.388),.758,.579,.143,"enamel","clay",.059,.023,"trim")
        seat.panel((x,.453,.312),corners(.61,.038),"safety",-X,Y)
        p = Vector((.08+.849*s,0,.421))
        seat.pipe(p-Y*.078,p+Y*.875,.047,"beam",8)
        seat.pipe(p+Y*.386,p+Y*.386-Z*.691,.038,"edge",8)
        seat.pipe(p+Y*.386-Z*.688,p-Z*.71,.043,"beam",8)
        seat.plate(p+Y*.426-Z*.361,.126,.095,.576,"paint","ocean",.021)
        seat.disc((x,.454,.537),.23,"clay",n=16)
        seat.disc((x,.454,.543),.208,"paint",n=16)
        paw(seat,(x,.454,.554),.141,"vanilla")
    seat.plate((.08,.854,.442),1.86,.137,.207,"trim","enamel",.035,.016,"safety")
    seat.panel((.08,.854,.554),corners(1.441,.053),"ready")
    seat.box((.08,-.054,.596),(1.562,.057,.041),"safety","tar")
    for x in [-.578,.733]:
        seat.beam((x,-.009,-.47),(x,-.443,-.692),.067,.078,"beam","edge",X)
    seat.plate((.077,-.447,-.692),1.497,.067,.198,"trim","beam",.014)
    # A rigid single-sided hanger. It stays behind the camera, including
    # the cantilevered arm and the bolted pivot at the top of the seat.
    seat.pipe((.866,.091,.491),(.866,2.601,.491),.057,"rivets",8)
    seat.pipe((.866,.96,.491),(.866,1.476,.491),.07,"trim",8)
    seat.beam((-.646,.801,.454),(.868,1.412,.469),.101,.087,"paint","beam")
    seat.plate((.864,2.544,.473),.222,.217,.421,"enamel","clay",.043)
    for y in [.838,1.392,2.53]:
        seat.disc((.855,y,.56 if y<2 else .689),.082,"beam",n=8)
        seat.disc((.855,y,.568 if y<2 else .697),.041,"safety",n=6)
    # The carrier runs beneath the decorative high loop. Its outer clamp
    # aligns with the existing exterior tower, clear of the moving chairs.
    runner = Assembly("ride_line",(-7.134,3.808,-25))
    runner.box((0,.016,.227),(.128,.087,25.266),"beam","tar")
    runner.box((0,.08,.227),(.205,.058,25.266),"paint","edge")
    for z in [-12.28,12.776]:
        runner.plate((0,.033,z),.275,.21,.121,"enamel","clay",.036)
    runner.box((0,.206,12.639),(.105,.351,.269),"beam","edge")
    runner.box((-1.426,.179,-10),(3.103,.159,.266),"paint","beam")
    runner.beam((-2.877,.829,-10),(-.459,.189,-10),.088,.163,"edge","beam")


def build():
    canopy()
    frame = Assembly("trusses")
    ceiling(frame)
    for z in BAYS:
        girder(frame,z,abs(z)>17)
    for side in [-1,1]:
        gable(frame,side)
    roof_caps(frame)
    gallery = Assembly("service_bays")
    for s in [-1,1]:
        wall_line(gallery,s)
    pendants(gallery)
    overhead(gallery)
    passenger_seat()
    # Keep this kit out of the encounter gates and within the 36 m cut.
    for piece in club.MODELS:
        if piece.name in ("ride_line","passenger"):
            continue
        assert all(-18<=p.z<=18 for p in piece.points),(piece.name,max(piece.points,key=lambda p:abs(p.z)))
        for v in piece.points:
            # No overhead solids below 3.45 m in the walkable lane. Preserve
            # the complete 2.2 m chair corridor past the boarding platform.
            if piece.name=="sheave":
                continue
            if abs(v.x)<8.71:
                assert v.y>=3.45, (piece.name,v)
            if v.x<=-6.8 and v.z<=-12:
                paint = v.x<=-8.865 and v.y>=1.76
                assert paint or v.y>=3.76, (piece.name,v)


if __name__ == "__main__":
    build()
    club.STEM = "bluehour_cable_hall"
    club.save(Path(sys.argv[-1]).resolve())
