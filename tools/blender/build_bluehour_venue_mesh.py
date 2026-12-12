"""Modelling, local co-ordinates, ambient occlusion and GLB assembly for Blue Hour.

Use metres and Godot world axes here. Only the Blender write step changes basis.
Each authoring unit becomes a named, editable object in the .blend. Join by
visible room or motion pivot for export, including lamps and painted signs.
"""
from collections import defaultdict
from math import pi, tau, sin, cos, sqrt
from pathlib import Path

import bpy
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[2]
X, Y, Z, O = (V(p) for p in [(1,0,0), (0,1,0), (0,0,1), (0,0,0)])
PARTS = []
PIVOTS = {}
# Plate indices line up with the shader. Each group reuses a physical detail
# map. Hues are separately authored so the relief can tile across adjoining bays.
PALETTE = {
    0: dict(ink="0b1925", tar="18232e", steel="324553", rail="576a71", pin="9fb3a7",
            shadow="071321", navy="203443", moss="375448", felt="60736c"),
    1: dict(bark="532e2b", fir="985133", grain="b77546", heart="773c28", maple="d39055",
            varnish="b05735", ash="67503d", oak="72402c", deep="372730"),
    2: dict(mesh="889490", grille="2c3945", pad="1e3740", slot="471f21", punch="3d6f71"),
    3: dict(patina="31736f", roof="2d565a", jade="2a6863", oxidized="588576",
            bronze="9a5433", copper="ca7840", brass="eca550", gold="f7c262", silver="adc1bc",
            cast="52606a", iron="31404b", cap="76685a"),
    4: dict(enamel="ebe0bf", paper="f4cc94", teal="175261", marine="1d7575", aqua="559c98",
            brick="a23429", wine="682326", flask="88bdb6", sun="efa03d", stripe="eed6a3",
            mossgreen="2e5957", peacock="35838a", cream="ecd8ac", chili="dc4b2d"),
    5: dict(glass="24516a", shade="2f4651", night="173649", pane="699796", reflection="728e93"),
    6: dict(ember="c36d37", orange="f69841", window="e9a861", sky="7dc5be",
            mint="83dfcf", haze="578890", sunset="ffb657", wash="6ea5ad"),
    7: dict(light="ffe1a0", lamp="ffc671", tube="cfede0", filament="ffedd0",
            peach="ffbf85", ice="aff9ec", fire="ff983a"),
    8: dict(sign="ffffff", paperboard="f8e5bf"),
    9: dict(cloth="cb472f", saffron="e79232", petrol="236977", canvas="f1d299", burgundy="962d2a"),
    10: dict(scope="154353"),
    11: dict(dial="ffe2a7"),
    12: dict(score="ffffff"),
    13: dict(fence="203038"),
}
PIGMENTS = {name: (k, tuple(channel/255 for channel in bytes.fromhex(code)))
            for k, plate in PALETTE.items() for name, code in plate.items()}


def rgb(color):
    gain = 1.0
    if isinstance(color, tuple):
        color, gain = color
    index, hue = PIGMENTS[color]
    return index, tuple(min(c*gain, 1.) for c in hue)


def vec(p):
    return p if isinstance(p, V) else V(p)


def xyz(p):
    return (p.x, -p.z, p.y)


def axes(d, up=Y):
    d = d.normalized()
    if abs(d.dot(up)) > .995:
        up = X if abs(d.x) <= .98 else Z
    u = up.cross(d).normalized()
    return u, d.cross(u)


def arc(t, u=X, v=Y):
    return u*cos(t) + v*sin(t)


def steps(n, start=0., sweep=tau):
    return [start + sweep*i/n for i in range(n+1)]


def frame(c, u, v, width, height, bevel=0.):
    """Cut the corners in the face plane, independently of extrusion depth."""
    w, h = width*.5, height*.5
    b = min(bevel, .96*w, .96*h)
    if b:
        profile = [(-w+b,-h),(w-b,-h),(w,-h+b),(w,h-b),
                   (w-b,h),(-w+b,h),(-w,h-b),(-w,-h+b)]
    else:
        profile = [(-w,-h),(w,-h),(w,h),(-w,h)]
    return [vec(c)+x*u+y*v for x,y in profile]


class Part:
    def __init__(self, group, name, pivot=None):
        self.group, self.name = group, name
        if pivot is not None:
            PIVOTS[group] = vec(pivot)
        self.points, self.faces, self.paint, self.uv, self.flex = [], [], [], [], []
        PARTS.append(self)

    def panel(self, points, tone, normal=None, coords=None, motion=None, grain=None):
        ps = [vec(p) for p in points]
        n = len(ps)
        cross = sum(((a-ps[0]).cross(b-ps[0]) for a,b in zip(ps[1:],ps[2:])), O.copy())
        assert cross.length > 1e-7, (self.name, ps)
        axis = cross.normalized()
        flip = normal is not None and axis.dot(normal) < 0
        if flip:
            axis.negate()
        if coords is None:
            if grain is None:
                # Orient the grain along the longest edge of this piece.
                grain = max((a-b for a,b in zip(ps,ps[1:]+ps[:1])), key=lambda v: v.length_squared)
            tangent = grain.normalized()
            vertical = axis.cross(tangent)
            # Rebase metric UVs near zero to retain precision on distant geometry.
            density = .55 if rgb(tone)[0] == 1 else .46
            u0,v0 = round(ps[0].dot(tangent)*density), round(ps[0].dot(vertical)*density)
            coords = [(q.dot(tangent)*density-u0, q.dot(vertical)*density-v0) for q in ps]
        gains = motion if isinstance(motion, list) else [motion or 0.]*n
        assert len(coords) == n and len(gains) == n
        begin = len(self.points)
        self.points.extend(ps)
        ids = tuple(range(begin, begin+n))
        self.faces.append(ids[::-1] if flip else ids)
        self.paint.extend([rgb(tone)]*n)
        self.uv.extend(coords)
        self.flex.extend(gains)

    def skin(self, a, b, tone, close=True, inside=False):
        for i in range(len(a) if close else len(a)-1):
            j = (i+1)%len(a)
            quad = [a[i], a[j], b[j], b[i]]
            self.panel(quad[::-1] if inside else quad, tone)

    def extrude(self, points, travel, tone, back=True, front=True):
        a = [vec(p) for p in points]
        cross = sum(((p-a[0]).cross(q-a[0]) for p,q in zip(a[1:],a[2:])), O.copy())
        if cross.dot(travel) < 0:
            a.reverse()
        b = [p+travel for p in a]
        self.skin(a,b,tone)
        if back:
            self.panel(a[::-1], tone)
        if front:
            self.panel(b,tone)

    def box(self, c, size, tone, bevel=0., u=X, v=Y, back=True):
        w = u.cross(v)
        self.extrude(frame(vec(c)-w*size[2]*.5, u,v, *size[:2], bevel),
                     w*size[2], tone, back)

    def raised(self, c, size, tone, radius, u=X, v=Y, edge=None):
        """Metal or wood block with clipped corners and a front edge break."""
        w = u.cross(v)
        x,y,z = size
        radius = min(radius, x*.25, y*.25, z*.85)
        p = vec(c)+w*(z*.5)
        a = frame(p-z*w, u,v, x,y, radius*1.3)
        b = frame(p-radius*w, u,v, x,y, radius*1.3)
        d = frame(p, u,v, x-2*radius,y-2*radius, radius*.67)
        self.skin(a,b,tone)
        self.skin(b,d, edge or tone)
        self.panel(d,tone)

    def beam(self, a,b, width,height,tone, up=Y, bevel=0., caps=True):
        a,b = vec(a),vec(b)
        x,y = axes(b-a,up)
        self.extrude(frame(a,x,y,width,height,bevel),b-a,tone,caps,caps)

    def wire(self, path, radius, tone, sides=6, caps=True):
        """Mitered joins. A single swept surface instead of intersecting cylinders."""
        path = [vec(p) for p in path]
        dirs = [(b-a).normalized() for a,b in zip(path,path[1:])]
        x, _ = axes(dirs[0])
        prev = None
        for i,p in enumerate(path):
            axis = (dirs[max(i-1,0)]+dirs[min(i,len(dirs)-1)]).normalized()
            if abs(axis.dot(x)) > .999:
                x,_ = axes(axis)
            y = axis.cross(x).normalized()
            x = y.cross(axis)
            ring = [p + radius*arc(t,x,y) for t in steps(sides)[:-1]]
            if prev is not None:
                self.skin(prev,ring,tone)
            elif caps:
                self.panel(ring[::-1],tone)
            prev = ring
        if caps:
            self.panel(prev,tone)

    def cone(self, a,b, r0,r1,tone, n=12, caps=True, heading=0):
        a,b = vec(a),vec(b)
        x,y = axes(b-a)
        rays = [arc(t,x,y) for t in steps(n,heading)[:-1]]
        low, high = [a+r0*q for q in rays], [b+r1*q for q in rays]
        self.skin(low,high,tone)
        if caps:
            self.panel(low[::-1],tone)
            self.panel(high,tone)

    def rod(self, a,b,r,tone,n=8,caps=True):
        self.cone(a,b,r,r,tone,n,caps)

    def spun(self, c, profile, n, u=X, v=-Z, caps=False, inside=False):
        """Revolve a sequence of (height, radius, incoming finish) triples."""
        w = u.cross(v)
        dirs = [arc(t,u,v) for t in steps(n)[:-1]]
        reverse = (profile[0][0] > profile[-1][0]) != inside
        last = None
        for h,r,tone in profile:
            ring = [c+h*w+r*q for q in dirs]
            if last is not None:
                self.skin(last,ring,tone,inside=reverse)
            elif caps:
                self.panel(ring if reverse else ring[::-1], tone)
            last = ring
        if caps:
            self.panel(last[::-1] if reverse else last,tone)

    def plate(self, c,width,height,tone,u=X,v=Y,bevel=0.):
        self.panel(frame(c,u,v,width,height,bevel),tone)

    def graphic(self, c,width,height,index,u=X,v=Y,tone="sign"):
        x,y = index%2,index//2
        # Signs read top to bottom. Blender stores lower-left UVs.
        coords = [((x+i)/2,(8-y-j)/8) for i,j in [(.009,.973),(.991,.973),(.991,.027),(.009,.027)]]
        self.panel(frame(c,u,v,width,height),tone,coords=coords)

    def disc(self,c,r,tone,n=16,u=X,v=Y):
        self.panel([vec(c)+arc(t,u,v)*r for t in steps(n)[:-1]],tone)

    def band(self,c,r0,r1,tone,n=24,u=X,v=Y,start=0,sweep=tau):
        a = [arc(t,u,v) for t in steps(n,start,sweep)]
        for p,q in zip(a,a[1:]):
            self.panel([c+p*r0,c+p*r1,c+q*r1,c+q*r0],tone)


def occlusion(parts):
    """Contact occlusion baked at the painted corners; no runtime AO pass."""
    verts, faces = [], []
    for part in parts:
        base = len(verts)
        verts.extend(part.points)
        faces.extend(tuple(base+i for i in f) for f in part.faces)
    tree = BVHTree.FromPolygons(verts,faces)
    samples = [(.83*arc(t,X,Y)+.558*Z) for t in steps(6)[:-1]]
    for part in parts:
        for f in part.faces:
            if part.paint[f[0]][0] in (6,7,8,9,10,11):
                continue
            ps = [part.points[i] for i in f]
            center = sum(ps,O.copy())/len(ps)
            n = sum(((a-ps[0]).cross(b-ps[0]) for a,b in zip(ps[1:],ps[2:])), O.copy()).normalized()
            u,v = axes(n)
            rays = [q.x*u+q.y*v+q.z*n for q in samples] + [n]
            for i in f:
                pos = part.points[i]
                p = pos + n*.003 + (center-pos).normalized()*.012
                shade = 0.
                for d in rays:
                    distance = tree.ray_cast(p,d,.80)[3]
                    if distance is not None:
                        shade += 1./(1.+distance*4.5)
                gain = (1.-.082*shade) * (.95+.05*n.y)
                style,color = part.paint[i]
                part.paint[i] = (style,tuple(c*gain for c in color))


def assemble(parts, name, pivot, material, collection):
    points,faces = [],[]
    for part in parts:
        begin = len(points)
        points.extend(xyz(v-pivot) for v in part.points)
        faces.extend(tuple(i+begin for i in f) for f in part.faces)
    data = bpy.data.meshes.new(name)
    data.from_pydata(points,[],faces)
    data.update()
    assert not data.validate(), name
    assert all(f.area > 1e-8 and f.normal.length > .99 for f in data.polygons),name
    data.color_attributes.new(name="Paint",type="BYTE_COLOR",domain="POINT")
    data.uv_layers.new(name="Material")
    data.uv_layers.new(name="Finish")
    pigment = data.color_attributes["Paint"]
    uv = data.uv_layers["Material"]
    codes = data.uv_layers["Finish"]
    data.uv_layers.active_index = 0
    colors,coords,channels = [],[],[]
    for part in parts:
        for style, hue in part.paint:
            colors.append(hue)
        for face in part.faces:
            for i in face:
                coords.extend(part.uv[i])
                # Godot flips the glTF UV convention. Store (plate ID, wind).
                channels.extend((part.paint[i][0],1.-part.flex[i]))
    for i,c in enumerate(pigment.data):
        c.color_srgb = (*colors[i],1.)
    uv.uv.foreach_set("vector",coords)
    codes.uv.foreach_set("vector",channels)
    data.materials.append(material)
    obj = bpy.data.objects.new(name,data)
    obj.location = xyz(pivot)
    collection.objects.link(obj)
    return len(points) - 2*len(faces)


def export(name="bluehour_venue", draft=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene["author"] = "Cobie Nukem / Salmon Creek"
    scene["contract"] = "Visuals only. Metres. Finish UV encodes the material ID and cloth weight."
    mat = bpy.data.materials.new("Clubs of Salmon Creek")
    mat.use_backface_culling = True
    nodes = mat.node_tree.nodes
    ink = nodes.new("ShaderNodeVertexColor")
    ink.layer_name = "Paint"
    shader = nodes["Principled BSDF"]
    mat.node_tree.links.new(ink.outputs["Color"],shader.inputs["Base Color"])
    mat.diffuse_color = (1,1,1,1)
    batches = defaultdict(list)
    for part in PARTS:
        batches[part.group].append(part)
    if not draft:
        occlusion(PARTS)
        for key,parts in batches.items():
            collection = bpy.data.collections.new(key)
            scene.collection.children.link(collection)
            for p in parts:
                center = sum(p.points,O.copy())/len(p.points)
                assemble([p],p.name,PIVOTS.get(key,center),mat,collection)
        bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/f"assets/source/blender/{name}.blend"), compress=True)
        for obj in list(bpy.data.objects):
            bpy.data.objects.remove(obj, do_unlink=True)
    totals = {}
    for key,parts in batches.items():
        # The pivot is local to the batch. Rendering/culling always uses its true extents.
        points = [q for p in parts for q in p.points]
        center = sum(points,O.copy())/len(points)
        totals[key] = assemble(parts,key,PIVOTS.get(key,center),mat,scene.collection)
    bpy.ops.export_scene.gltf(filepath=str(ROOT/f"assets/models/environment/{name}.glb"),
        export_format="GLB", export_yup=True, export_animations=False, export_cameras=False,
        export_lights=False, export_skins=False, export_morph=False,
        export_vertex_color="ACTIVE", export_texcoords=True)
    print("Blue Hour - triangles by surface", totals)
    print(len(PARTS), "editable assemblies,", len(batches), "runtime surfaces,", sum(totals.values()), "triangles")
