"""Raincheck • Salmon Creek parks stores and dewatering works, original geometry.

Blender 5.2: blender -b --factory-startup --disable-autoexec --python-exit-code 1
  -P tools/blender/build_salmon_raincheck_facility.py -- --output /private/tmp/raincheck

The output directory receives the editable assembly and GLB. Place the GLB at
world origin. Authored in Godot metres, +Y up. Paint lives on vertices, with
two practical lamp materials. Every static zone is independently culled.
RaincheckFanWest and RaincheckFanEast rotate about their local Z axes.
RaincheckSumpWest and RaincheckSumpEast rotate about their local X axes.
No collider, physics, script, light, external asset or scene dependency.
"""
from argparse import ArgumentParser
from math import cos, sin, pi, tau
from pathlib import Path
from random import Random
import sys

import bpy
from mathutils import Vector

NAME = "salmon_raincheck_facility"
X, Y, Z = Vector((1,0,0)), Vector((0,1,0)), Vector((0,0,1))
ZERO = Vector((0,0,0))
PALETTE = {
    "shadow":"14212a", "ink":"203035", "iron":"3f5556", "edge":"81918a",
    "porcelain":"ebe1bf", "safety":"e5a33d", "brass":"b06b32",
    "teal":"28736e", "jade":"58a095", "rubber":"172125", "brick":"c95d2d",
    "cedar":"985635", "bark":"633a28", "oak":"c38150", "wool":"d9be8b",
    "rain":"599494", "glass":"31626c", "hood":"244349", "glint":"a7c8bc",
    "lamp":"fff7dc", "ice":"dffbf2", "coal":"0b1318",
}
PIVOTS = {"RaincheckFanWest":(-5.93,2.42,-44.60),
          "RaincheckFanEast":(5.93,2.42,-44.60),
          "RaincheckSumpWest":(-4.37,2.06,-72.52),
          "RaincheckSumpEast":(4.37,1.61,-52.52)}
MATS = {}
SOURCE = []
BATCHES = {}


def xyz(point):
    return (point[0],-point[2],point[1])


def finish(name, metal, rough, emission=None, energy=0):
    mat = bpy.data.materials.new("Raincheck"+name)
    mat.use_backface_culling = True
    nodes = mat.node_tree.nodes
    shader = nodes["Principled BSDF"]
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = rough
    if emission:
        shader.inputs["Base Color"].default_value = (*emission,1)
        shader.inputs["Emission Color"].default_value = (*emission,1)
        shader.inputs["Emission Strength"].default_value = energy
    else:
        shader.inputs["Base Color"].default_value = (1,1,1,1)
        paint = nodes.new("ShaderNodeVertexColor")
        paint.layer_name = "Enamel"
        mat.node_tree.links.new(paint.outputs["Color"],shader.inputs["Base Color"])
    MATS[name] = mat


def make_mesh(name, verts, faces, colors, material, target, pivot=ZERO):
    data = bpy.data.meshes.new(name)
    data.from_pydata([xyz(Vector(v)-pivot) for v in verts], [], faces)
    data.update()
    assert not data.validate(), name
    assert all(f.area > 1e-8 and f.normal.length > .999 for f in data.polygons), name
    if material == "Enamel":
        attr = data.color_attributes.new(name="Enamel",type="BYTE_COLOR",domain="POINT")
        for vertex, color in zip(attr.data, colors):
            vertex.color_srgb = (*[x/255 for x in bytes.fromhex(PALETTE[color])],1)
    data.materials.append(MATS[material])
    obj = bpy.data.objects.new(name,data)
    obj.location = xyz(pivot)
    target.objects.link(obj)
    return obj


class Part:
    """Editable named module. Its runtime geometry is merged by zone and finish."""
    def __init__(self, zone, name):
        self.zone = zone
        self.name = name
        self.parts = {}
        SOURCE.append(self)

    def add(self, pts, faces, color):
        mat = {"lamp":"Amber", "ice":"Mint"}.get(color,"Enamel")
        v, f, c = self.parts.setdefault(mat, ([],[],[]))
        start = len(v)
        v.extend(pts)
        f.extend(tuple(start+i for i in face) for face in faces)
        c.extend([color]*len(pts))

    def panel(self, pts, color, normal):
        # Handedness is resolved at authoring time for mirror-paired fittings.
        verts = [Vector(p) for p in pts]
        cross = self.newell(verts)
        indices = tuple(range(len(verts)))
        self.add(verts, [indices if cross.dot(normal)>0 else indices[::-1]], color)

    @staticmethod
    def newell(verts):
        first = verts[0]
        return sum(((a-first).cross(b-first) for a,b in zip(verts[1:],verts[2:])), ZERO.copy())

    def extrusion(self, pts, travel, color):
        verts = [Vector(p) for p in pts]
        if self.newell(verts).dot(travel) < 0:
            verts.reverse()
        count = len(verts)
        faces = [tuple(reversed(range(count))),tuple(range(count,2*count))]
        for i in range(count):
            j = (i+1)%count
            faces.append((i,j,j+count,i+count))
        self.add(verts+[p+travel for p in verts],faces,color)

    def box(self, p, size, color):
        x,y,z = size[0]*X*.5,size[1]*Y*.5,size[2]*Z*.5
        a = Vector(p)-z
        self.extrusion([a-x-y,a+x-y,a+x+y,a-x+y],z*2,color)

    def beam(self, a, b, width, thickness, color, up=Y):
        a,b = Vector(a),Vector(b)
        ray = b-a
        r = ray.cross(up).normalized()*width*.5
        t = r.cross(ray).normalized()*thickness*.5
        self.extrusion([a-r-t,a+r-t,a+r+t,a-r+t],ray,color)

    def tube(self, a, b, radius, color, n=10):
        a,b = Vector(a),Vector(b)
        w = b-a
        u = w.cross(X if abs(w.normalized().x)<.8 else Y).normalized()
        v = w.normalized().cross(u)
        self.extrusion([a+radius*(u*cos(i*tau/n)+v*sin(i*tau/n)) for i in range(n)],w,color)

    def disc(self, origin, radius, color, n=16, u=X, v=Y):
        pts = [Vector(origin)+radius*(u*cos(i*tau/n)+v*sin(i*tau/n)) for i in range(n)]
        self.panel(pts,color,u.cross(v))

    def band(self, origin, inner, outer, color, n=24, start=0, sweep=tau, u=X, v=Y):
        for i in range(n):
            angles = [start+sweep*j/n for j in (i,i+1)]
            dirs = [u*cos(t)+v*sin(t) for t in angles]
            c = Vector(origin)
            self.panel([c+dirs[0]*inner,c+dirs[0]*outer,c+dirs[1]*outer,c+dirs[1]*inner],color,u.cross(v))

    def assemble(self, target):
        for mat, (points, faces, colors) in self.parts.items():
            name = self.zone if self.zone in PIVOTS else self.zone+mat
            p = Vector(PIVOTS[self.zone]) if self.zone in PIVOTS else sum(points, ZERO.copy())/len(points)
            make_mesh(self.name+" "+mat,points,faces,colors,mat,target,p)
            v,f,c = BATCHES.setdefault((name,mat),([],[],[]))
            first = len(v)
            v.extend(points)
            f.extend(tuple(first+i for i in face) for face in faces)
            c.extend(colors)


def paw(part, center, radius, color, u=X, v=Y):
    center = Vector(center)
    part.disc(center-v*radius*.20,.46*radius,color,10,u,v)
    for side in [-1,1]:
        for x,y in [(.25,.57),(.63,.20)]:
            part.disc(center+radius*(u*side*x+v*y),radius*.188,color,8,u,v)


def vent(side):
    key = "RaincheckFanWest" if side<0 else "RaincheckFanEast"
    x,y,z = PIVOTS[key]
    p = Vector((x,y,z))
    a = Part("Shed",key+" • extractor housing")
    # End-wall infill lies past the last tread, leaving the opening free.
    a.box((x,2.09,-44.90),(3.48,4.33,.16),"hood")
    a.box((x,2.42,-44.80),(2.39,2.43,.14),"iron")
    for edge in [-1,1]:
        a.box((x+edge*1.12,2.41,-44.69),(.09,2.33,.10),"edge")
        a.box((x,2.42+edge*1.12,-44.69),(2.31,.09,.10),"edge")
        for row in [-1,1]:
            a.tube((x+edge*.95,y+row*.93,-44.76),(x+edge*.95,y+row*.93,-44.66),.072,"brass",6)
    a.tube(p-Z*.17,p-Z*.065,1.046,"shadow",32)
    a.disc(p-Z*.058,.91,"lamp",32)
    a.band(p+Z*.042,.91,1.025,"safety",32)
    a.band(p+Z*.045,.93,.96,"brass",32)
    a.band(p+Z*.049,.84,.912,"ink",32)
    a.band(p+Z*.067,.48,.50,"iron",28)
    for i in range(4):
        angle = pi*.25+i*pi*.5
        d = X*cos(angle)+Y*sin(angle)
        a.beam(p+Z*.071,p+Z*.071+d*.94,.029,.025,"iron",Z)
    a.tube(p+Z*.041,p+Z*.096,.19,"edge",12)
    a.tube(p+Z*.086,p+Z*.117,.14,"ink",12)
    paw(a,p+Z*.119,.125,"porcelain")
    a.box((x,.62,-44.75),(2.49,.88,.13),"shadow")
    for r in range(4):
        a.box((x,.34+.18*r,-44.65),(2.36,.08,.10),"iron")
    a.box((x,3.84,-44.7),(2.68,.11,.09),"brass")
    rotor = Part(key,"Swept extractor blades")
    for i in range(6):
        angle = i*tau/6
        def radial(t,r):
            return p + r * (cos(angle+t)*X + sin(angle+t)*Y)
        outline = [radial(t,r) for t,r in [(-.14,.13),(-.07,.45),(.06,.80),(.29,.875),(.60,.84),(.62,.72),(.38,.28),(.30,.13)]]
        rotor.extrusion(outline,Z*.023,"hood")
        rotor.panel([radial(t,r)+Z*.028 for t,r in [(.06,.8),(.29,.875),(.60,.84),(.58,.757),(.28,.79)]],"porcelain",Z)
        rotor.panel([radial(t,r)+Z*.028 for t,r in [(-.07,.45),(.06,.80),(.14,.77),(.013,.43)]],"jade",Z)


def stores():
    rng = Random(19612)
    for side in [-1,1]:
        vent(side)
        wall = Part("Shed","Cedar weatherboards and clerestory")
        wall.box((side*7.18,4.1,-32),(.24,.34,25.0),"bark")
        wall.box((side*7.08,.22,-32),(.13,.32,24.92),"iron")
        for bay in range(4):
            z = -22.5-bay*6
            for r in range(6):
                wall.box((side*7.156,.56+r*.403,z),(.107,.383,5.96),rng.choice(["cedar","bark","cedar","oak"]))
            wall.box((side*7.067,3.36,z),(.156,1.23,5.78),"ink")
            wall.box((side*6.97,2.81,z),(.21,.102,5.9),"oak")
            for pane in range(5):
                zz = z-2.29+pane*1.146
                wall.box((side*6.968,3.37,zz),(.055,.91,1.056),"glass")
                wall.box((side*6.932,3.75,zz),(.024,.084,1.055),"glint")
                wall.box((side*6.944,3.21,zz),(.092,.055,1.056),"hood")
                # Backlit wedges of fir through rain-streaked high glass.
                h = rng.uniform(.24,.73)
                x = side*6.918
                wall.panel([(x,2.927,zz-.43),(x,2.927+h,zz-.07),(x,2.927,zz+.35)],"hood",-side*X)
                if pane in [0,2,3]:
                    wall.box((side*6.91,3.48,zz+.24),(.018,.418,.035),"rain")
            for zf in [z-2.99,z+1.6]:
                wall.box((side*7.025,1.61,zf),(.20,2.42,.10),"bark")
        wall.box((side*7.03,2.75,-31.9),(.16,.086,24.73),"brass")
        wall.box((side*6.88,4.005,-32),(.19,.13,24.96),"cedar")
        wall.box((side*7.035,1.0,-43.73),(.25,2.9,1.22),"iron")
        # Rain lockers. Each door has a different vent and numbered brass tally.
        for n in range(5):
            z = -24.90-.955*n
            rack = Part("Shed","Municipal gear locker %s/%d"%(side,n))
            rack.box((side*6.99,1.44,z),(.237,2.40,.946),"shadow")
            rack.box((side*6.837,1.44,z),(.075,2.25,.842),"teal" if n in (0,2,3) else "jade")
            rack.box((side*6.780,1.63,z+.31),(.071,.43,.092),"porcelain")
            for stripe in range(3):
                rack.box((side*6.785,2.03+stripe*.128,z),(.047,.054,.56),"ink")
            rack.box((side*6.783,1.63,z-.085),(.039,.29,.42),"iron")
            for i in range(n+1):
                rack.box((side*6.75,1.63,z-.084+.064*(i-n*.5)),(.025,.18,.036),"wool")
            if n == 2:
                paw(rack,Vector((side*6.793,.89,z)),.332,"porcelain",Z*side,Y)
        hook = Part("Shed","Peg rail and game-day bibs")
        hook.box((side*6.975,2.31,-32.72),(.25,.15,4.81),"oak")
        for j in range(4):
            z = -31.01 - 1.09*j
            hook.tube((side*7.04,2.32,z),(side*6.80,2.32,z),.066,"brass",8)
            # The final bib is tailored for a small, four-legged ball inspector.
            s = .55 if j==3 else 1.0
            c = Vector((side*6.78,2.285,z))
            def bib(u,v):
                return c + (Z*u-Y*v)*s
            hook.extrusion([bib(u,v) for u,v in [(-.4,.11),(-.16,0),(0,.11),(.16,0),(.4,.11),(.29,.43),(.38,1.17),(-.38,1.17),(-.29,.43)]], -X*side*.044, "brick" if j!=1 else "teal")
            hook.box((side*6.712,2.285-s*.87,z),(.034,.088*s,.685*s),"porcelain")
            paw(hook,bib(0,.49)-side*X*.053,.262*s,"wool",Z*side,Y)


def kit_cage():
    # This faces the player above the front rail of the original cage.
    # Shallow relief ends on the existing face; the aisle remains open.
    cage = Part("Shed","Drying rack • field kit")
    for x in [3.16,4.6,6.04]:
        cage.box((x,1.414,-31.735),(.080,2.61,.12),"edge")
    for y in [.28,1.425,2.52]:
        cage.box((4.6,y,-31.726),(2.95,.098,.115),"oak")
        cage.box((4.6,y+.046,-31.652),(2.91,.031,.026),"wool")
    for x in [3.88,5.32]:
        for y in [.862,1.973]:
            cage.box((x,y,-31.796),(1.36,1.013,.06),"hood")
        cage.box((x,.845,-31.723),(1.17,.735,.076),"teal")
        for r in range(4):
            cage.box((x,.571+.158*r,-31.655),(1.126,.061,.055),"jade")
        cage.box((x,1.108,-31.646),(.407,.11,.029),"shadow")
    # Three nested high-vis cones, one obviously overregulated soccer ball.
    for i in range(3):
        x = 3.472+.407*i
        cage.box((x,1.552,-31.681),(.38,.069,.121),"brick")
        cage.extrusion([(x-.17,1.587,-31.745),(x+.17,1.587,-31.745),(x+.045,2.144,-31.745),(x-.045,2.144,-31.745)],Z*.102,"brick")
        cage.box((x,1.822,-31.634),(.231,.106,.026),"porcelain")
    c = Vector((5.32,1.939,-31.722))
    cage.tube(c-Z*.021,c+Z*.067,.413,"porcelain",16)
    for angle in [i*tau/5 for i in range(5)]:
        u = X*cos(angle)+Y*sin(angle)
        v = Y*cos(angle)-X*sin(angle)
        cage.panel([c+Z*.07+u*r+v*w for r,w in [(.236,0),(.306,.10),(.389,.065),(.389,-.065),(.306,-.10)]],"hood",Z)
    cage.disc(c+Z*.072,.163,"ink",5)
    paw(cage,c+Z*.076,.14,"wool")
    for x in [4.79,5.85]:
        cage.box((x,1.95,-31.611),(.042,1.002,.052),"brass")
    # Large confiscation seal in relief on the cage's aisle face.
    c = Vector((2.932,1.48,-33.98))
    cage.tube(c-X*.038,c+X*.105,.60,"ink",20)
    cage.disc(c-X*.044,.527,"safety",20,-Z,Y)
    cage.disc(c-X*.049,.445,"teal",20,-Z,Y)
    paw(cage,c-X*.055,.428,"porcelain",Z,Y)
    cage.beam(c-X*.078-Z*.357-Y*.354,c-X*.078+Z*.357+Y*.354,.108,.04,"brick",X)


def generator():
    g = Part("Shed","Parks boiler • three chimneys")
    for n in range(3):
        x = -5.4 + n
        for y, r, h, color in [(1.68,.181,.17,"iron"),(2.84,.161,.079,"brass"),
                                (3.04,.173,.102,"ink"),(3.185,.209,.074,"edge")]:
            g.tube((x,y,-36.5),(x,y+h,-36.5),r,color,12)
        g.tube((x,3.246,-36.5),(x,3.271,-36.5),.144,"coal")
    for y in [.145,1.515]:
        g.box((-4.7,y,-36.509),(2.67,.126,1.867),"ink")
        g.box((-4.7,y,-35.553),(2.647,.045,.065),"brass")
    for x in [-5.936,-3.464]:
        g.box((x,.824,-35.54),(.101,1.26,.106),"edge")
        for y in [.343,1.19]:
            g.tube((x,y,-35.51),(x,y,-35.449),.051,"ink",6)
    # Vitreous pressure dial and tactile gauge pointer.
    p = Vector((-4.62,1.196,-35.409))
    g.tube(p-Z*.127,p,.338,"hood",24)
    g.band(p+Z*.007,.278,.33,"brass")
    g.disc(p+Z*.012,.272,"porcelain",24)
    g.band(p+Z*.018,.176,.228,"brick",5,-.3,.86)
    for i in range(13):
        t = -.236 + 3.68*i/12
        g.band(p+Z*.024,.166 if i%3==0 else .194,.233,"ink",1,t,.063)
    g.disc(p+Z*.032,.048,"ink",10)
    g.beam(p+Z*.036-X*.051-Y*.05,p+Z*.036+X*.143+Y*.141,.026,.017,"brick",Z)
    for x in [-5.264,-3.99]:
        g.box((x,1.262,-35.451),(.42,.237,.061),"iron")
        g.box((x,1.262,-35.403),(.314,.108,.029),"lamp")
    g.box((-3.358,.814,-36.502),(.088,1.181,1.476),"hood")
    for r in range(6):
        g.box((-3.305,.406+.147*r,-36.502),(.049,.065,1.237),"edge")
    # Lamp over the real switch. Avoid the collider and face exposed to input.
    g.box((-6.159,2.225,-39.0),(.312,.464,.455),"iron")
    g.box((-5.992,2.225,-39.0),(.076,.31,.356),"ink")
    g.box((-5.94,2.225,-39.0),(.058,.194,.239),"lamp")
    for j in [-1,1]:
        g.beam((-5.92,2.019,-39.0+j*.23),(-5.92,1.845,-39.0),.067,.067,"safety",X)


def shed_ceiling():
    for bay in range(3):
        z = -27 - 6*bay
        truss = Part("Shed","Warren truss and drain chain")
        truss.box((0,4.011,z),(13.1,.172,.16),"cedar")
        truss.box((0,3.443,z),(12.76,.114,.178),"oak")
        for i in range(-6,6):
            a,b = (3.45,4.015) if i%2==0 else (4.015,3.45)
            truss.beam((i,a,z),(i+1,b,z),.116,.093,"bark",Z)
        for x in [-6,-4,0,4,6]:
            truss.box((x,3.449,z+.099),(.226,.184,.04),"iron")
            truss.tube((x,3.449,z+.116),(x,3.449,z+.14),.049,"brass",6)
        for side in [-1,1]:
            truss.box((side*4.801,3.32,z),(.76,.139,.319),"hood")
            truss.box((side*4.801,3.254,z+.061),(.53,.089,.165),"lamp")
            for end in [-1,1]:
                truss.box((side*4.801+.297*end,3.26,z+.082),(.043,.188,.181),"brass")
    floor = Part("Shed","Threshold slotted drain and directional wear")
    for z in [-20.146,-40.98]:
        floor.box((0,.004,z),(7.78,.018,.394),"ink")
        for row in [-1,1]:
            floor.box((0,.016,z+.18*row),(7.78,.018,.039),"edge")
        for n in range(43):
            x = (n-21)*.178
            floor.panel([(x-.046,.021,z-.128),(x+.046,.021,z-.128),(x+.077,.021,z+.128),(x-.015,.021,z+.128)],"iron",Y)
    # Painted perimeter with a worn turn to the switch. Avoid the safety stripe.
    for side in [-1,1]:
        for z in [-22,-25,-28,-31,-34,-37]:
            floor.box((2.503*side,.011,z),(.075,.012,2.654),"wool")
        for z in [-21.77,-30.79,-33.79]:
            floor.box((2.722*side,.012,z),(.318,.013,.096),"wool")
    for x in [-3.64,-3.02,-2.40]:
        for d in [-1,1]:
            floor.beam((x,.019,-38.69),(x+.24,.019,-38.69+d*.31),.124,.018,"safety")
    # Alternating wet paw impressions stop at a single immaculate boot print.
    for i in range(6):
        x = -.775 - i*.214 + .125*(-1)**i
        paw(floor,(x,.015,-21.12-.689*i),.16,"iron",X,-Z)


def pressure_window(side,z):
    c = Vector((4.404*side,1.966,z))
    u, v, normal = Z*side,Y,-side*X
    rim = Part("Works","Sump level glass and protective rim")
    rim.tube(c-normal*.125,c,.609,"hood",24)
    rim.band(c+normal*.012,.517,.596,"brass",24,u=u,v=v)
    rim.disc(c+normal*.018,.511,"ink",24,u,v)
    rim.band(c+normal*.020,.465,.488,"glint",24,u=u,v=v)
    # Stylized water line under a trapped toy duck, two beads of air above.
    center = c+normal*.023
    rim.panel([center+.455*(cos(t)*u+sin(t)*v) for t in [pi+.21+i*(pi-.42)/12 for i in range(13)]],"jade",normal)
    q = c+normal*.034 - Y*.047
    rim.panel([q+u*a+v*b for a,b in [(-.264,.073),(-.166,.011),(.164,.011),(.204,-.034),(.164,-.107),(.088,-.139),(-.111,-.139),(-.216,-.087)]],"safety",normal)
    rim.disc(q+normal*.006+u*.129+Y*.083,.117,"safety",12,u,v)
    rim.disc(q+normal*.012+u*.171+Y*.102,.023,"ink",8,u,v)
    rim.panel([q+normal*.017+u*a+v*b for a,b in [(.212,.081),(.346,.061),(.215,.017)]],"brick",normal)
    for x,y in [(-.21,.154),(-.138,.277)]:
        rim.band(c+normal*.043+x*u+y*Y,.032,.048,"ice",8,u=u,v=v)
    for i in range(6):
        a = tau*i/6
        rim.disc(c+normal*.038+.554*(cos(a)*u+sin(a)*v),.029,"edge",6,u,v)



def pressure_drive(side):
    key = "RaincheckSumpEast" if side>0 else "RaincheckSumpWest"
    p = Vector(PIVOTS[key])
    u,v,w = Z*side,Y,-X*side
    h = Part("Works","Circulation impeller • cast race and dial")
    blade = Part(key,"Triple-vane water meter")
    h.tube(p-w*.153,p-w*.035,.654,"teal",24)
    h.disc(p-w*.03,.557,"ice",24,u,v)
    h.band(p+w*.019,.54,.646,"brass",24,u=u,v=v)
    h.band(p+w*.022,.524,.563,"ink",24,u=u,v=v)
    for i in range(12):
        t = i*tau/12
        h.band(p+w*.029,.552,.626,"wool",1,t,.099,u,v)
    for i in range(3):
        def point(a,r):
            t = i*tau/3 + a
            return p + r*(cos(t)*u + sin(t)*v)
        blade.extrusion([point(a,r) for a,r in [(-.52,.06),(-.33,.356),(-.118,.474),(.34,.486),(.438,.364),(.195,.154),(.14,.063)]],w*.021,"hood")
        blade.panel([point(a,r)+w*.027 for a,r in [(-.34,.353),(-.11,.46),(.34,.46),(.407,.407),(-.068,.4)]],"safety",w)
    h.tube(p+w*.016,p+w*.061,.139,"ink",12)
    h.disc(p+w*.065,.082,"brass",6,u,v)
    for n in [-1,1]:
        h.beam(p+w*.045+u*(n*.39)+v*.39,p+w*.045-u*(n*.39)-v*.39,.022,.028,"iron",w)

def tunnel():
    pressure_drive(-1)
    pressure_drive(1)
    pressure_window(-1,-52.39)
    pressure_window(1,-67.56)
    main = Part("Works","Pressure main • continuous couplings")
    # Join the three disconnected pipe runs already in the scene.
    for z1,z2 in [(-54,-57),(-65,-72)]:
        main.tube((3.9,2.6,z1+.07),(3.9,2.6,z2-.07),.143,"iron",12)
    for z in [-46,-54,-57,-65,-72,-80]:
        main.tube((3.9,2.6,z-.112),(3.9,2.6,z+.112),.237,"ink",12)
        main.tube((3.9,2.6,z-.052),(3.9,2.6,z+.052),.259,"edge",12)
        main.box((4.17,2.6,z),(.548,.162,.154),"iron")
    for z in [-53,-62,-74]:
        truss = Part("Works","Pipe saddle and segmented lock beam")
        for side in [-1,1]:
            truss.beam((4.449*side,2.896,z),(3.408*side,3.822,z),.211,.17,"iron",Z)
            truss.beam((4.38*side,2.832,z+.127),(3.31*side,3.82,z+.127),.044,.057,"wool",Z)
            truss.box((side*2.054,3.72,z),(.232,.389,.58),"iron")
            truss.box((side*2.054,3.626,z+.308),(.147,.097,.048),"safety")
            truss.box((side*1.01,3.586,z),(.203,.245,.496),"ink")
            truss.box((side*1.01,3.501,z+.24),(.145,.081,.092),"ice")
        truss.tube((-2.211,3.739,z),(2.221,3.739,z),.109,"teal",12)
        truss.box((0,3.558,z),(2.154,.118,.257),"iron")
        truss.box((0,3.516,z+.137),(1.648,.046,.08),"ice")
    for z in [-48.82,-53.84,-63.77,-68.78,-73.79,-78.89]:
        channel = Part("Works","Recessed wall raceway")
        for s in [-1,1]:
            if s > 0 and z == -68.78:
                continue
            channel.box((s*4.365,1.821,z),(.16,1.738,.328),"hood")
            for j in range(3):
                channel.box((s*4.268,1.62+.277*j,z),(.063,.134,.211),"jade" if j!=1 else "glint")
            channel.box((s*4.248,2.412,z),(.077,.079,.241),"ice")
            channel.box((s*4.316,.616,z),(.161,.11,.403),"brass")
    deck = Part("Works","Service walk • cast toe edge and ramp grips")
    deck.box((1.558,1.413,-65),(.484,.031,5.585),"safety")
    for j in range(9):
        z = -62.56-.609*j
        deck.panel([(1.321,1.432,z-.225),(1.321,1.432,z+.067),(1.792,1.432,z+.232),(1.792,1.432,z-.062)],"ink",Y)
    for x in [1.909,4.039]:
        deck.box((x,.762,-65),(.093,.019,5.996),"wool")
        for side in [-1,1]:
            deck.beam((x,.762,-65+3*side),(x,.019,-65+9*side),.104,.019,"safety")
    for side in [-1,1]:
        for i in range(9):
            d = .22+.656*i
            y,z = .774-.125*d,-65+side*(3+d)
            deck.box((2.964,y,z),(1.878,.025,.077),"edge")
    for x in [-1.32,.679]:
        for i in range(12):
            deck.box((x,.012,-48.21-2.91*i),(.061,.014,2.51),"jade")
    # Subtle measuring strokes lead the low lane down to the collar chamber.
    for z in [-55.4,-58.31,-61.22,-70.95,-73.86]:
        for x in [-1.32,.679]:
            deck.box((x,.02,z),(.26,.011,.068),"glint")
    arch = Part("Works","Collar chamber • cast portal")
    for side in [-1,1]:
        x = side*4.23
        arch.box((x,1.826,-82.567),(.37,3.656,.22),"teal")
        arch.box((x,1.861,-82.438),(.215,3.605,.057),"ink")
        for y in [.45,1.155,1.86,2.565,3.27]:
            arch.box((x,y,-82.391),(.07,.406,.038),"ice" if y>2.5 else "safety")
        arch.beam((side*4.154,2.905,-82.42),(side*3.002,3.776,-82.42),.162,.114,"jade",Z)
    arch.box((0,3.739,-82.42),(8.424,.21,.248),"hood")
    arch.box((0,3.712,-82.284),(5.667,.08,.074),"ice")


def main():
    parser = ArgumentParser()
    parser.add_argument("--output", type=Path, required=True, help="Output directory for .blend and .glb")
    directory = parser.parse_args(sys.argv[sys.argv.index("--")+1:]).output.resolve()
    directory.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    finish("Enamel",.16,.495)
    finish("Amber",.04,.58,(.96,.385,.086),.82)
    finish("Mint",.04,.59,(.36,.81,.733),.71)
    stores()
    kit_cage()
    generator()
    shed_ceiling()
    tunnel()
    editable = bpy.data.collections.new("Parks stores and dewatering works")
    scene.collection.children.link(editable)
    for part in SOURCE:
        part.assemble(editable)
    count = len(editable.objects)
    bpy.ops.wm.save_as_mainfile(filepath=str(directory/(NAME+".blend")),compress=True)
    # The file on disk retains the editable modules. Consolidate only the GLB.
    scene.collection.children.unlink(editable)
    group = bpy.data.collections.new("Raincheck")
    scene.collection.children.link(group)
    tris = 0
    for (name,mat),(v,f,c) in BATCHES.items():
        pivot = Vector(PIVOTS.get(name,(0,0,0)))
        obj = make_mesh(name,v,f,c,mat,group,pivot)
        obj.data.calc_loop_triangles()
        t = len(obj.data.loop_triangles)
        assert all(triangle.area>1.e-9 for triangle in obj.data.loop_triangles), name
        tris += t
        print(f"RAIN {name}: triangles={t} pivot={tuple(pivot)}")
    assert len(BATCHES)<=8 and tris < 23000
    assert all(p in group.objects for p in PIVOTS)
    target = directory/(NAME+".glb")
    bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB",export_yup=True,
        export_cameras=False,export_lights=False,export_animations=False,
        export_texcoords=False, export_tangents=False, export_normals=True)
    print(f"RAINCHECK: source modules={count} surfaces={len(BATCHES)} triangles={tris} bytes={target.stat().st_size}")


if __name__=="__main__":
    main()
