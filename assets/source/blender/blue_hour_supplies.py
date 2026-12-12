#!/usr/bin/env python3
"""Blue Hour • lost property, snacks and equipment. Original low-poly artwork.

Blender 5.2 LTS, no dependencies or external assets.
blender -b --factory-startup --disable-autoexec --python-exit-code 1 \
  -P assets/source/blender/blue_hour_supplies.py -- <output-directory>

The editable shelf is saved as a .blend. The GLB contains the same thirteen
one-surface models at their local origins, named for the runtime IDs. All
measurements below are Godot metres (+Y up, +Z faces the player). The export
remaps coordinates to Blender's +Z up once. Paint lives on face corners.
UV stores two material coefficients, so there are no images to unpack.
"""
from math import cos, sin, pi, tau, radians, sqrt
from pathlib import Path
import sys

import bpy
from mathutils import Matrix, Vector


STEM = "blue_hour_supplies"
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
O = Vector((0, 0, 0))
MODELS = []

# sRGB, polish, luminous pigment. The last two channels become the GLB UV pair.
# Coloured bevels are part of the geometry, including on the undersides.
INKS = {
    "black": ("080f22", .36, .06), "ink": ("102442", .21, .12),
    "steel": ("294466", .56, .17), "steel_hi": ("547999", .58, .25),
    "rubber": ("1d2941", .04, .08), "leather": ("312441", .19, .12),
    "hide": ("744347", .16, .18), "suede": ("ae5941", .19, .2),
    "cream": ("fff4cd", .2, .47), "snow": ("fffef4", .53, .66),
    "silver": ("90c3d0", .89, .29), "flash": ("ddffff", .82, .69),
    "umber": ("874027", .34, .18), "bronze": ("c86915", .64, .31),
    "amber": ("ff9a1f", .65, .45), "gold": ("ffcb29", .72, .56),
    "lemon": ("ffed68", .55, .6), "glint": ("fffcb5", .84, .82),
    "crimson": ("8d1937", .48, .28), "scarlet": ("e83231", .42, .42),
    "cherry": ("ff5041", .5, .48), "peach": ("ff9372", .4, .48),
    "orange": ("ff721f", .39, .45), "orange_hi": ("ffae4f", .43, .54),
    "navy": ("133459", .59, .16), "deep": ("0f656f", .55, .21),
    "aqua": ("0fabb4", .56, .44), "teal": ("22d3c3", .54, .57),
    "mint": ("70f8cf", .52, .63), "mint_hi": ("caffeb", .73, .8),
    "pool": ("15c5f1", .69, .57), "tide": ("226ace", .47, .37),
    "crust": ("9d4d24", .1, .24), "roast": ("d38034", .12, .25),
    "honey": ("f7b24e", .07, .35), "butter": ("ffda7a", .09, .44),
    "jam": ("b1223c", .21, .26), "duck": ("ffdb32", .29, .47),
    "grass": ("539d3f", .03, .18), "lime": ("bde92a", .05, .49),
    "felt": ("ddff55", .06, .58),
}


def contour(pts):
    """CCW by convention, so backplates, badges and rolled edges agree."""
    pts = list(pts)
    area = sum(a[0]*b[1] - a[1]*b[0] for a, b in zip(pts, pts[1:]+pts[:1]))
    assert abs(area) > 1e-10, pts
    return pts if area > 0 else list(reversed(pts))


def oval(rx, ry=None, n=16, start=0):
    ry = rx if ry is None else ry
    return [(rx*cos(start+i*tau/n), ry*sin(start+i*tau/n)) for i in range(n)]


def chamfer(w, h, r):
    x, y = w/2, h/2
    return [(x,y-r), (x-r,y), (r-x,y), (-x,y-r),
            (-x,r-y), (r-x,-y), (x-r,-y), (x,r-y)]


def corners(w, h):
    return [(w/2,h/2), (-w/2,h/2), (-w/2,-h/2), (w/2,-h/2)]


def size(pts, scale):
    return [(x*scale,y*scale) for x,y in pts]


def turn(u, v, angle):
    a = radians(angle)
    return u*cos(a)+v*sin(a), v*cos(a)-u*sin(a)


def circle(angle):
    return X*cos(angle) + Z*sin(angle)


class Model:
    def __init__(self, name):
        self.name = name
        self.points = []
        self.faces = []
        self.colors = []
        self.smooth = []
        self._lookup = {}
        MODELS.append(self)

    def _vertex(self, pt):
        key = tuple(round(k, 7) for k in pt)
        if key not in self._lookup:
            self._lookup[key] = len(self.points)
            self.points.append(Vector(pt))
        return self._lookup[key]

    def face(self, pts, color, aim=None, smooth=False):
        pts = [Vector(p) for p in pts]
        if isinstance(color, str):
            color = [color] * len(pts)
        assert len(pts) == len(color)
        if aim is not None:
            normal = sum(((a-pts[0]).cross(b-pts[0]) for a,b in zip(pts[1:],pts[2:])), O.copy())
            if normal.dot(aim) < 0:
                pts.reverse()
                color = list(reversed(color))
        face = [self._vertex(p) for p in pts]
        assert len(face) == len(set(face)), (self.name, face)
        self.faces.append(face)
        self.colors.append(color)
        self.smooth.append(smooth)

    def panel(self, center, outline, color, u=X, v=Y):
        self.face([Vector(center)+u*x+v*y for x,y in contour(outline)],color)

    def stripe(self, a, b, w, color, normal=Z):
        a, b = Vector(a), Vector(b)
        edge = normal.cross(b-a).normalized() * (w*.5)
        self.face([a-edge, b-edge, b+edge, a+edge],color,normal)

    def solid(self, center, outline, depth, color, edge=None, bevel=0, rim=None, u=X, v=Y):
        center = Vector(center)
        n = u.cross(v).normalized()
        outline = contour(outline)
        edge = edge or color
        rim = rim or color
        s = min(max(abs(x) for x,y in outline), max(abs(y) for x,y in outline))
        assert 0 <= bevel < min(depth*.5, s)
        def band(d, k):
            return [center+n*d+(u*x+v*y)*k for x,y in outline]
        h = depth*.5
        bottom, top = band(-h,1-bevel/s), band(h,1-bevel/s)
        self.face(bottom[::-1], color)
        self.face(top, color)
        layers = [bottom]
        tints = []
        if bevel > 0:
            layers += [band(-h+bevel,1), band(h-bevel,1)]
            tints += [rim, edge, rim]
        else:
            tints += [edge]
        layers += [top]
        for low, high, tint in zip(layers,layers[1:],tints):
            for i in range(len(outline)):
                j = (i+1) % len(outline)
                self.face([low[i], low[j], high[j], high[i]], tint)

    def disc(self, center, radius, color, u=X, v=Y, n=14):
        self.panel(center, oval(radius, n=n), color, u, v)

    def plate(self, center, w, h, depth, ink, edge=None, r=0, bevel=0, rim=None, u=X, v=Y):
        outline = chamfer(w,h,r) if r else corners(w,h)
        self.solid(center,outline,depth,ink,edge,bevel,rim,u,v)

    def ring(self, center, hole, radius, color, u=X, v=Y, n=20, start=0, sweep=tau):
        center = Vector(center)
        outer, inner = [], []
        for i in range(n+1):
            angle = start + sweep*i/n
            axis = u*cos(angle) + v*sin(angle)
            outer.append(center+axis*radius)
            inner.append(center+axis*hole)
        for i in range(n):
            self.face([inner[i], outer[i], outer[i+1], inner[i+1]], color)

    def revolve(self, center, profile, n=24, axle=Y, u=X, start=0, sweep=tau):
        """Revolve a radial section. Pairs are (radius, height, outgoing colour)."""
        center = Vector(center)
        v = axle.cross(u)
        rings = []
        for r, h, _ in profile:
            rings.append([center + (u*cos(start+i*sweep/n)+v*sin(start+i*sweep/n))*r+axle*h
                          for i in range(n+1)])
        for (r0, _, color), (r1, _, _), low, high in zip(profile,profile[1:],rings,rings[1:]):
            for i in range(n):
                if r0 == 0:
                    pts = [low[i], high[i+1], high[i]]
                elif r1 == 0:
                    pts = [low[i], low[i+1], high[i]]
                else:
                    pts = [low[i], low[i+1], high[i+1], high[i]]
                self.face(pts, color)

    def ball(self, center, radii, color, n=14, rows=8, u=X, v=Y, smooth=True):
        center = Vector(center)
        z = u.cross(v)
        def point(i, j):
            a = tau * i/n
            b = pi * (j/rows-.5)
            return center + u*(radii[0]*cos(b)*cos(a)) + v*(radii[1]*sin(b)) + z*(radii[2]*cos(b)*sin(a))
        for j in range(rows):
            shade = color[j] if isinstance(color, list) else color
            for i in range(n):
                pts = [point(i,j),point(i+1,j),point(i+1,j+1),point(i,j+1)]
                if j == 0:
                    pts.pop(0)
                elif j == rows-1:
                    pts.pop()
                self.face(pts,shade,point(i+.5,j+.5)-center,smooth)

    def rotate(self, axis, degrees):
        matrix = Matrix.Rotation(radians(degrees),3,axis)
        self.points = [matrix @ p for p in self.points]
        self._lookup.clear()


def paw(m, center, radius, color, u=X, v=Y):
    center = Vector(center)
    m.panel(center, size([(-.72,-.47),(-.59,-.20),(-.26,.15),(0,.20),
                          (.26,.15),(.60,-.20),(.72,-.47),(.66,-.71),
                          (.4,-.82),(0,-.72),(-.4,-.82),(-.66,-.71)], radius), color, u, v)
    for s in [-1,1]:
        for x,y,angle in [(.27,.62,-9),(.73,.29,-22)]:
            axes = turn(u,v,angle*s)
            m.panel(center+u*(s*x*radius)+v*(y*radius),oval(.20*radius,.28*radius,8),color,*axes)


def shine(m, center, radius, u=X, v=Y, ink="snow"):
    m.panel(center, size([(0,1),(.17,.15),(.8,0),(.17,-.15),(0,-1),
                          (-.17,-.15),(-.8,0),(-.17,.15)],radius),ink,u,v)


def cross(m, center, r, color, u=X, v=Y):
    m.panel(center, size([(-.3,1),(.3,1),(.3,.3),(1,.3),(1,-.3),(.3,-.3),
                          (.3,-1),(-.3,-1),(-.3,-.3),(-1,-.3),(-1,.3),(-.3,.3)],r),color,u,v)


def shackle(m, center, r, thick, metal="gold", n=16):
    t = thick*.5
    m.revolve(center,[(r,-t,"bronze"),(r+t,0,metal),(r,t,"glint"),
                       (r-t,t,"umber"),(r-t,-t,"bronze"),(r,-t,"bronze")],n,axle=Z)

# Pastry and picnic counter -------------------------------------------------

# Four lobes and a little pinch at the waist identify the biscuit at distance.
BONE_END = [(.12,.074),(.159,.10),(.177,.148),(.209,.177),(.261,.185),
            (.302,.171),(.33,.133),(.335,.089),(.315,.043),(.278,0),
            (.315,-.043),(.335,-.089),(.33,-.133),(.302,-.171),(.261,-.185),
            (.209,-.177),(.177,-.148),(.159,-.10),(.12,-.074)]
BONE = BONE_END + [(-x,-y) for x,y in BONE_END]


def snacks():
    m = Model("treat")
    m.solid(O,BONE,.11,"honey","crust",.018,"roast")
    for s in [-1,1]:
        u, v, z = X*s, Y, Z*s
        m.panel(z*.056,size(BONE,.856),"butter",u,v)
        for handed in [-1,1]:
            for top in [-1,1]:
                crumb = u*(.211*handed) + v*(.083*top)
                m.disc(crumb+z*.057,.023,"cream",u,v,8)
                m.disc(crumb+z*.058+v*.004,.018,"roast",u,v,8)
                m.disc(crumb+z*.059-u*(.058*handed)+v*(.01*top),.011,"honey",u,v,6)
        m.solid(z*.054,oval(.129,n=14),.034,"cherry","jam",.007,"orange_hi",u,v)
        cross(m,z*.073,.087,"cream",u,v)
    m.rotate("Z",17)
    m.rotate("X",-17)

    # The premium reward is a gusseted paper bag with two rising biscuits.
    m = Model("premium_treat")
    for x,angle,dy,dz in [(-.092,98,.115,.033),(.071,73,.139,-.045)]:
        u,v = turn(X,Y,angle)
        c = Vector((x,dy,dz))
        m.solid(c,size(BONE,.49),.069,"butter","crust",.008,"honey",u,v)
        for s in [-1,1]:
            for d in [-1,1]:
                m.disc(c+u*.115+v*(d*.044)+Z*(.036*s),.013,"roast",u*s,v,8)
    for s in [-1,1]:
        u, v, z = X*s, Y, Z*s
        base = z*.122
        outline = [(-.176,-.24),(.176,-.24),(.241,.109),(-.241,.109)]
        m.panel(base,outline,"scarlet",u,v)
        m.panel(base+z*.001,[(.12,-.24),(.176,-.24),(.241,.109),(.195,.109)],"crimson",u,v)
        m.panel(base+z*.001,[(-.175,-.24),(-.136,-.24),(-.207,.109),(-.241,.109)],"cherry",u,v)
        for i in range(4):
            a = -.166+i*.086
            m.panel(base+z*.002,[(a,-.217),(a+.036,-.217),(a+.072,-.183),(a+.036,-.183)],"amber",u,v)
        m.plate(base+Y*.09,.487,.042,.019,"gold","bronze",.01,.004,"lemon",u,v)
        m.plate(base-Y*.221,.365,.021,.017,"crimson","crust",.006,u=u,v=v)
        m.panel(z*.12,outline,"jam",-u,v)
        m.panel(u*.241+v*.09,corners(.26,.039),"amber",-z,v)
        m.panel(u*.176+v*(-.24), [(-.122,0),(.122,0),(.122,.35),(-.122,.35)],"crimson",-z,Y+u*.185)
        m.panel(u*.176+v*(-.24)+u*.001, [(-.106,0),(.106,0),(0,.33)],"jam",-z,Y+u*.185)
        m.panel(u*.174+v*(-.24), [(-.122,0),(.122,0),(.122,.35),(-.122,.35)],"jam",z,Y+u*.185)
        center = base - v*.049 + z*.006
        m.disc(center,.134,"crimson",u,v,16)
        m.disc(center+z*.001,.127,"cream",u,v,16)
        heart = [(0,.048),(.028,.074),(.064,.076),(.092,.053),(.099,.018),
                 (.083,-.016),(0,-.096),(-.083,-.016),(-.099,.018),
                 (-.092,.053),(-.064,.076),(-.028,.074)]
        m.panel(center+z*.002,heart,"scarlet",u,v)
        m.panel(center+z*.003,[(-.069,.033),(-.032,.054),(-.06,.054)],"peach",u,v)
        shine(m,center+u*.157+v*.069+z*.002,.032,u,v,"lemon")
        shine(m,center-u*.155+v*.023+z*.002,.021,u,v)
    m.panel(-Y*.24,corners(.352,.244),"crimson",X,Z)
    m.panel(Y*.038,corners(.450,.244),"umber",X,-Z)
    m.rotate("Z",-6)
    m.rotate("X",-8)


def water_bowl():
    m = Model("water_bowl")
    profile = [(0,-.151,"rubber"),(.343,-.151,"steel"),(.373,-.132,"ink"),
               (.373,-.099,"steel_hi"),(.349,-.093,"navy"),(.347,-.065,"cream"),
               (.342,-.036,"tide"),(.31,.111,"pool"),(.31,.124,"silver"),
               (.325,.132,"flash"),(.326,.154,"snow"),(.289,.164,"silver"),
               (.268,.146,"deep"),(.263,.10,"aqua"),(0,.1,"deep")]
    m.revolve(O,profile,22)
    for s in [-1,1]:
        u, z = X*s, Z*s
        v = (Y-z*.22).normalized()
        c = z*.339 + Y*.014
        m.solid(c,oval(.10,.088,14),.057,"cream","navy",.006,"silver",u,v)
        paw(m,c+u.cross(v)*.03,.077,"tide",u,v)
    m.disc(Y*.122,.27,"pool",X,-Z,24)
    for i,(rad,tint) in enumerate([(.188,"aqua"),(.144,"mint_hi"),(.106,"teal")]):
        m.ring(Y*.124+X*.041,rad-.015,rad,tint,X,-Z,14,start=i,sweep=pi*1.3)
    m.ring(Y*.125,.234,.257,"mint_hi",X,-Z,10,start=.26,sweep=2.1)
    for x,y,z,r in [(-.128,.244,.004,.036),(.097,.317,-.036,.056),(.181,.203,.038,.023)]:
        m.revolve(Vector((x,y,z)),[(0,-r,"tide"),(.8*r,-.65*r,"pool"),
                    (r,0,"pool"),(0,1.85*r,"mint_hi")],9)
        m.disc(Vector((x-.25*r,y+.05*r,z+.91*r)),.27*r,"flash",n=7)
    m.rotate("X",9)


# Brasswork -----------------------------------------------------------------

TAG = [(-.142,.253),(.142,.253),(.234,.158),(.234,-.146),(.15,-.239),
       (-.15,-.239),(-.234,-.146),(-.234,.158)]


def tags():
    m = Model("golden_tag")
    m.solid(O,TAG,.111,"gold","bronze",.023,"amber")
    shackle(m,Y*.26,.101,.041)
    for s in [-1,1]:
        u, v, z = X*s, Y, Z*s
        base = z*.057
        m.panel(base,size(TAG,.87),"glint",u,v)
        m.panel(base+z*.001,size(TAG,.79),"bronze",u,v)
        m.panel(base+z*.002,size(TAG,.716),"lemon",u,v)
        m.panel(base+z*.003,[(-.167,.022),(-.056,.181),(.044,.181),(-.167,-.118)],"glint",u,v)
        m.panel(base+z*.004,[(.008,-.17),(.107,-.17),(.167,-.10),(.167,.039)],"gold",u,v)
        m.disc(base+v*.213+z*.005,.027,"bronze",u,v,10)
        paw(m,base-v*.014+z*.006,.157,"umber",u,v)
        shine(m,base+u*.169+v*.149+z*.008,.065,u,v)
        shine(m,base-u*.18-v*.142+z*.008,.035,u,v)
    m.rotate("Z",-16)
    m.rotate("X",-12)

    # Small mint tokens read as real metal edge-on during their short spin.
    m = Model("compliance_token")
    m.solid(O,oval(.145,n=12,start=pi/12),.062,"teal","deep",.012,"mint")
    for s in [-1,1]:
        u,v,z = X*s,Y,Z*s
        base = z*.032
        m.disc(base,.122,"mint_hi",u,v,12)
        m.disc(base+z*.001,.105,"deep",u,v,12)
        paw(m,base+z*.002,.091,"lemon",u,v)
        shine(m,base+u*.092+v*.065+z*.003,.046,u,v)
    m.rotate("X",-18)


def collar():
    m = Model("access_collar")
    # Rolled leather edges wrap a true open ring.
    section = [(.321,.013,"umber"),(.383,.013,"crimson"),(.405,.028,"peach"),
               (.405,.046,"cherry"),(.405,.175,"peach"),(.405,.193,"scarlet"),
               (.385,.206,"peach"),(.337,.206,"hide"),(.321,.187,"leather"),(.321,.013,"hide")]
    m.revolve(O,section,24)
    for i in range(24):
        a = (i+.5)*tau/24
        if abs(cos(a)) < .34:
            continue
        normal, u = circle(a), circle(a-pi/2)
        c = normal*.407+Y*.11
        if i % 2 == 0:
            m.solid(c+normal*.01,oval(.044,n=7),.031,"lemon","bronze",.009,"gold",u,Y)
        else:
            m.disc(c,.022,"crimson",u,Y,8)
            m.disc(c+normal*.001,.012,"hide",u,Y,8)
        m.panel(c+Y*.048,corners(.052,.011),"butter",u,Y)

    for s in [-1,1]:
        u,v,z = X*s,Y,Z*s
        m.plate(Y*.112+z*.392,.265,.189,.074,"bronze","umber",.032,.011,"gold",u,v)
        m.plate(Y*.112+z*.428,.226,.146,.028,"scarlet","bronze",.019,.008,"lemon",u,v)
        for i in [-1,1]:
            m.disc(Y*.119+z*.444+u*(.071*i),.021,"lemon",u,v,8)
        if s < 0:
            # A brass keeper closes the back of the collar.
            m.plate(Y*.11+z*.449,.039,.14,.026,"gold","bronze",.008,u=u,v=v)
            continue
        m.plate(Y*.06+z*.449,.068,.146,.033,"lemon","bronze",.012,u=u,v=v)
        m.plate(-Y*.008+z*.446,.094,.068,.045,"silver","ink",.011,.009,"flash",u,v)
        # One pendant with a lock on the front and the club mark on the back.
        c = -Y*.142+z*.416
        badge = [(-.121,.132),(.121,.132),(.157,.061),(.137,-.068),(0,-.169),(-.137,-.068),(-.157,.061)]
        m.solid(c,badge,.06,"gold","bronze",.014,"lemon",u,v)
        m.panel(c+z*.031,size(badge,.78),"navy",u,v)
        m.disc(c+z*.032+v*.032,.052,"mint_hi",u,v,12)
        m.panel(c+z*.033,[(-.016,.016),(.016,.016),(.043,-.076),(-.043,-.076)],"mint_hi",u,v)
        m.panel(c-z*.031,size(badge,.78),"deep",-u,v)
        paw(m,c-z*.033,.094,"mint_hi",-u,v)
        shine(m,c+z*.034+u*.122+v*.072,.034,u,v)
    m.rotate("X",13)
    m.rotate("Z",9)

# Clubhouse favourites ------------------------------------------------------

def vest():
    m = Model("leather_padding")
    jacket = [(-.257,-.274),(.257,-.274),(.238,.083),(.32,.171),
              (.304,.25),(.159,.337),(.065,.237),(-.065,.237),
              (-.159,.337),(-.304,.25),(-.32,.171),(-.238,.083)]
    m.solid(O,jacket,.286,"steel","ink",.028,"steel_hi")
    for s in [-1,1]:
        u,v,z = X*s,Y,Z*s
        c = z*.145
        m.panel(c,size(jacket,.893),"ink",u,v)
        m.panel(c+z*.001,[(-.189,-.219),(.194,-.219),(.163,.15),
                          (.109,.215),(-.067,.18),(-.153,.23)],"leather",u,v)
        for side in [-1,1]:
            m.panel(c+z*.002,[(side*.213,.227),(side*.26,.177),
                              (side*.193,.089),(side*.196,-.206),
                              (side*.175,-.206),(side*.149,.107)],"mint",u,v)
        m.plate(c-v*.177,.524,.087,.042,"suede","umber",.019,.009,"hide",u,v)
        m.plate(c-v*.177+z*.02,.139,.10,.041,"gold","bronze",.016,.009,"lemon",u,v)
        m.panel(c-v*.177+z*.042,corners(.086,.05),"hide",u,v)
        if s < 0:
            paw(m,c+v*.046+z*.004,.168,"gold",u,v)
            continue
        # Asymmetrical lapels, zip and snaps match the cover drawing.
        m.stripe(c+v*.158+u*.032+z*.004,c-v*.124-u*.066+z*.004,.026,"silver")
        for i in range(9):
            d = c + v*(.112-.028*i) + u*(.015-.009*i) + z*.006
            m.panel(d,corners(.029,.009),"black",u,v)
        for side in [-1,1]:
            lapel = [(side*.115,.312),(side*.211,.182),(side*.14,.167),
                     (side*.163,.121),(-.018,-.057)]
            m.panel(c+z*.007,lapel,"black",u,v)
            m.panel(c+z*.008,[(side*.117,.285),(side*.184,.19),(side*.099,.159),
                              (side*.142,.124),(-.011,-.027)],"steel_hi",u,v)
            m.disc(c+v*.196+u*(side*.124)+z*.009,.018,"flash",u,v,8)
        badge = c+u*.103-v*.036+z*.011
        m.disc(badge,.073,"gold",u,v,14)
        paw(m,badge+z*.001,.064,"ink",u,v)
    for s in [-1,1]:
        m.plate(X*(.212*s)+Y*.288,.108,.039,.33,"ink","steel",.014,.008,"silver")
        m.disc(X*(.212*s)+Y*.312,.028,"gold",X,-Z,8)
    m.rotate("Y",-12)
    m.rotate("X",-7)


def duck():
    m = Model("squeaker")
    m.ball((0,-.087,-.016),(.246,.179,.249),
            ["amber","amber","gold","duck","duck","duck","lemon","lemon"],16,8)
    m.ball((0,.134,.054),(.176,.169,.164),
            ["amber","gold","duck","duck","duck","duck","lemon","lemon"],16,8)
    # Flip of the tail, raised wings and enamel bandana.
    m.revolve((0,-.084,-.197),[(0,0,"gold"),(.071,.006,"gold"),(.093,.069,"duck"),
               (.067,.105,"lemon"),(.038,.14,"lemon"),(0,.184,"lemon")],
               n=10,axle=Vector((0,.721,-.693)).normalized())
    for s in [-1,1]:
        m.ball((.21*s,-.063,-.055),(.072,.092,.166),"gold",10,6)
        m.panel((.283*s,-.068,-.07),[(-.054,0),(.019,.032),(.072,.036),(.025,-.014)],
                "lemon",-Z*s,Y)
        m.ball((.087*s,.162,.196),(.033,.044,.024),"black",10,6)
        m.ball((.087*s-.009,.178,.219),(.011,.013,.008),"snow",7,4)
        m.ball((.122*s,.116,.169),(.027,.012,.016),"orange_hi",8,4)
    m.ball((0,.087,.229),(.103,.038,.083),"orange",12,6)
    m.ball((0,.113,.233),(.114,.032,.081),"orange_hi",12,6)
    m.panel((0,.099,.312),[(-.061,.007),(.057,.008),(.033,-.006),(-.027,-.009)],"crimson")
    m.revolve((0,.014,.05),[(.153,-.028,"deep"),(.177,-.012,"teal"),
                            (.177,.015,"mint"),(.141,.024,"mint")],16)
    m.solid((0,-.054,.235),[(-.093,.071),(.092,.071),(.064,-.018),
                             (0,-.092),(-.078,.014)],.027,"teal","deep",.006,"mint")
    m.panel((0,-.045,.251),[(0,.035),(.033,0),(0,-.034),(-.033,0)],"mint_hi")
    m.rotate("Y",34)


def zoomies():
    m = Model("zoomies")
    flash = [(-.105,.333),(.19,.333),(.044,.059),(.24,.059),
             (-.133,-.351),(-.062,-.047),(-.24,-.047)]
    # Brass flash and a cool enamel loop, with three speed feathers per end.
    m.revolve(O,[(.243,-.047,"deep"),(.282,-.02,"aqua"),(.282,.02,"teal"),
                  (.243,.047,"mint"),(.223,.04,"deep"),(.223,-.04,"mint"),(.243,-.047,"deep")],
              n=24,axle=Z)
    m.solid(O,flash,.152,"gold","bronze",.022,"lemon")
    for s in [-1,1]:
        u,v,z = X*s,Y,Z*s
        m.panel(z*.077,[(s*x*.8,y*.8) for x,y in flash],"lemon",u,v)
        facet = [(-.092,.244),(.115,.244),(-.049,.168),(-.132,.044)]
        m.panel(z*.078,[(s*x,y) for x,y in facet],"glint",u,v)
        shine(m,z*.08+X*.12+Y*.244,.063,u,v)
        for i in range(3):
            c = z*.054 + u*(.272 - .005*i) + v*(.077-.069*i)
            width = .121-.028*i
            m.solid(c,[(-.068,-.018),(width*.5,-.022),(width,.052),
                       (-.036,.022)],.032,"mint_hi" if i == 0 else "mint","deep",u=u,v=v)
    m.rotate("X",-9)


def match_ball(m, center, r, angle):
    # The stitch shares the ball's vertices. Its curve is part of the latitude
    # grid and stays flush all the way around the silhouette.
    center = Vector(center)
    def column(t):
        latitude = .52*cos(2*t+angle)
        low, high = latitude-.079, latitude+.079
        heights = [-1, -.923, -.615+low*.333, -.308+low*.667, low,
                   high, .308+high*.667, .615+high*.333, .923, 1]
        return [center+r*(Y*y+circle(t)*sqrt(1-y*y)) for y in heights]
    cols = [column(tau*i/16) for i in range(16)]
    dye = ["grass","lime","lime","lime","snow","felt","felt","felt","felt"]
    for a,b in zip(cols,cols[1:]+cols[:1]):
        for j,color in enumerate(dye):
            points = [a[j],a[j+1],b[j+1],b[j]]
            if j == 0:
                points.pop()
            elif j == len(dye)-1:
                points.pop(1)
            m.face(points,color,a[j]-center,True)


def tennis():
    m = Model("tennis_balls")
    for center,angle in [((-.132,-.054,0),.87),((.132,-.054,0),2.03),((0,.168,-.03),-1.16)]:
        match_ball(m,center,.136,angle)
    m.plate((0,-.187,0),.51,.068,.217,"aqua","deep",.021,.012,"teal")
    for s in [-1,1]:
        c = Z*(s*.125) - Y*.145
        m.plate(c,.478,.076,.044,"deep","navy",.013,.007,"mint",X*s,Y)
        for i in range(3):
            m.disc(c+Z*(s*.023)+X*((i-1)*.094),.022,"lime",X*s,Y,9)
    m.rotate("Z",-7)


# Sealed equipment and supply cases. The carrier shapes and team crests are
# visible from both long sides. The contents never appear in these models.
def cases():
    m = Model("barkshot_weapon")
    trunk = chamfer(.685,.384,.075)
    m.solid(O,trunk,.31,"cherry","crimson",.039,"scarlet")
    m.plate((0,.253,0),.248,.055,.089,"steel","ink",.013,.011,"steel_hi")
    for s in [-1,1]:
        m.plate((.105*s,.213,0),.036,.081,.055,"silver","steel")
        m.plate((.228*s,0,0),.069,.398,.33,"ink","rubber",.017,.009,"steel")
        u,v,z = X*s,Y,Z*s
        c = z*.159
        m.panel(c,corners(.374,.039),"crimson",u,v)
        for d in [-1,1]:
            buckle = c+u*(.228*d)+v*.031+z*.006
            m.plate(buckle,.081,.101,.036,"silver","steel",.013,.005,"flash",u,v)
            m.panel(buckle+z*.019,corners(.049,.049),"ink",u,v)
        m.solid(c+z*.009,oval(.138,n=12),.041,"cream","crimson",.009,"gold",u,v)
        paw(m,c+z*.032,.118,"scarlet",u,v)
        m.plate(u*.342,.211,.114,.024,"steel","ink",.021,.006,"steel_hi",-z,v)
        m.panel(u*.355, chamfer(.158,.06,.013),"rubber",-z,v)
        m.panel(u*.356+v*.017,corners(.136,.013),"black",-z,v)
    m.rotate("Y",-10)

    m = Model("fetch_launcher_weapon")
    outline = [(-.307,-.106),(-.248,-.194),(.243,-.194),(.331,-.105),
               (.331,.054),(.218,.178),(-.224,.178),(-.307,.09)]
    m.solid(O,outline,.351,"aqua","deep",.038,"teal")
    m.plate((0,.25,0),.264,.057,.072,"lime","grass",.013,.011,"felt")
    for s in [-1,1]:
        m.plate((.12*s,.211,0),.057,.124,.066,"ink","navy",.017,.012,"steel_hi")
        m.plate((.23*s,-.022,0),.061,.329,.38,"deep","navy",.021,.008,"mint")
        u,v,z = X*s,Y,Z*s
        c = z*.179
        m.panel(c,corners(.39,.067),"navy",u,v)
        m.solid(c,oval(.15,n=14),.046,"ink","deep",.01,"mint",u,v)
        m.disc(c+z*.024,.119,"lime",u,v,20)
        # Twin white seams also identify the teal case at small scale.
        for d in [-1,1]:
            m.panel(c+z*.026,[(x*d,y*d) for x,y in [
                (-.100,.05),(-.048,.039),(-.031,-.019),(-.047,-.103),
                (-.027,-.111),(-.007,-.014),(-.032,.053),(-.081,.079)]],
                "snow",u,v)
            m.panel(c+z*.012+u*(.23*d),corners(.045,.068),"lemon",u,v)
        side = u*(.331 if s > 0 else .307) - v*.024
        m.plate(side,.181,.091,.027,"teal","deep",.014,.006,"mint",-z,v)
        m.panel(side+u*.015,chamfer(.148,.055,.014),"navy",-z,v)
        m.panel(side+u*.016+v*.017,corners(.119,.009),"aqua",-z,v)
    m.rotate("Y",13)

    m = Model("shells")
    m.plate((0,-.034,0),.558,.304,.321,"orange","bronze",.044,.018,"amber")
    m.plate((0,.104,0),.596,.045,.35,"black","ink",.012,.009,"steel")
    m.plate((0,.16,0),.612,.096,.364,"orange_hi","orange",.032,.012,"butter")
    m.panel(Y*.209,chamfer(.156,.156,.033),"navy",X,-Z)
    paw(m,Y*.21,.07,"cream",X,-Z)
    for s in [-1,1]:
        for j in range(2):
            m.panel(Y*.209+X*(s*(.119+j*.035)),chamfer(.019,.254,.007),"bronze",X,-Z)
        m.plate((.216*s,.018,0),.046,.406,.388,"navy","steel",.012)
        u,v,z = X*s,Y,Z*s
        c = z*.167 - v*.037
        m.panel(c,chamfer(.336,.201,.034),"ink",u,v)
        for i in [-1,0,1]:
            origin = c + u*(i*.092) + z*.003
            m.panel(origin,[(-.048,-.071),(-.004,0),(-.048,.071),(.001,.071),
                            (.047,0),(.001,-.071)],"lemon" if i else "snow",u,v)
        m.plate(u*.29-v*.012,.151,.057,.019,"steel","navy",.014,u=-z,v=v)
    m.rotate("Y",-14)

# Authoring and export ------------------------------------------------------

def blender_space(point):
    return point.x, -point.z, point.y


def enamel_material():
    material = bpy.data.materials.new("Blue Hour • sporting goods")
    material.use_backface_culling = True
    paint = material.node_tree.nodes.new("ShaderNodeVertexColor")
    paint.layer_name = "Dye"
    shader = material.node_tree.nodes["Principled BSDF"]
    paint.location = shader.location + Vector((-255,0))
    material.node_tree.links.new(paint.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = .52
    shader.inputs["Metallic"].default_value = .14
    return material


def make_object(model, shelf, material):
    data = bpy.data.meshes.new(model.name)
    data.from_pydata([blender_space(p) for p in model.points], [], model.faces)
    data.update()
    assert not data.validate(), model.name
    data.materials.append(material)
    attr = data.color_attributes.new(name="Dye",type="BYTE_COLOR",domain="CORNER")
    uv = data.uv_layers.new(name="Finish")
    for polygon, colors, smooth in zip(data.polygons,model.colors,model.smooth):
        assert polygon.area > 1e-9 and polygon.normal.length > .99, (model.name,polygon.index,polygon.area)
        polygon.use_smooth = smooth
        for loop,color in zip(polygon.loop_indices,colors):
            tone, finish, energy = INKS[color]
            attr.data[loop].color_srgb = (*[x/255 for x in bytes.fromhex(tone)],1)
            uv.data[loop].uv = finish, 1 - energy
    data.calc_loop_triangles()
    assert all(tri.area > 1e-9 for tri in data.loop_triangles), model.name
    obj = bpy.data.objects.new(model.name,data)
    shelf.objects.link(obj)
    return obj


def save(out):
    out.mkdir(parents=True,exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    shelf = bpy.data.collections.new("Park supply desk")
    scene.collection.children.link(shelf)
    material = enamel_material()
    count = 0
    for i, model in enumerate(MODELS):
        obj = make_object(model,shelf,material)
        obj.location = ((i%5 - 2)*1.14,0,(1-i//5)*1.13)
        triangles = len(obj.data.loop_triangles)
        print("MODEL", obj.name, len(obj.data.vertices), "vertices", triangles, "triangles")
        count += triangles
    assert len(MODELS) == len({m.name for m in MODELS}) == 13
    bpy.ops.wm.save_as_mainfile(filepath=str(out/(STEM+".blend")),compress=True)
    for obj in shelf.objects:
        obj.location = (0,0,0)
    bpy.ops.export_scene.gltf(filepath=str(out/(STEM+".glb")),export_format="GLB",export_yup=True,
        export_cameras=False, export_lights=False, export_animations=False,
        export_texcoords=True, export_tangents=False, export_normals=True)
    print("SUPPLIES",len(MODELS),count,"triangles")


if __name__ == "__main__":
    snacks()
    water_bowl()
    duck()
    zoomies()
    collar()
    tags()
    vest()
    tennis()
    cases()
    save(Path(sys.argv[-1]).resolve())
