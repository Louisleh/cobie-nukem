"""Run Blender -b --factory-startup --disable-autoexec -P this_file -- output_dir.
Godot axes and metres. Preserve separate fitted modules in the editable file.
"""
from math import tau, cos, sin
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_salmon_raincheck_facility import (X, Y, Z, Part, paw, make_mesh,
    finish, SOURCE, BATCHES, PIVOTS, MATS, PALETTE)

PALETTE.update(snow="e1ebed", navy="193245", cherry="bc3b31", surf="49bdb6",
               lemon="ffd454", peach="f08968", foil="a5bace", chalk="fff7df")


def ferry():
    p = Part("Harbour", "Double ended car deck")
    p.extrusion([(-5,0,0),(-4,-.66,0),(4,-.66,0),(5,0,0),(5,.46,0),(-5,.46,0)],Z*3.8,"navy")
    for y, h, c in [(.48,.14,"brick"),(.69,.32,"porcelain"),(1.65,.12,"jade"),
                    (1.87,.32,"porcelain"),(2.82,.19,"porcelain"),(2.97,.11,"teal")]:
        p.box((0,y,1.9),(10 if y<1 else 8.7,h,3.86),c)
    for s in [-1,1]:
        b = Part("Harbour", "Pilot house %d" % s)
        b.box((s*2.91,3.42,1.9),(1.76,.95,2.72),"porcelain")
        b.box((s*2.91,3.53,1.9),(1.82,.45,2.77),"glass")
        b.box((s*2.91,3.94,1.9),(2.02,.12,2.97),"safety")
        b.tube((s*2.91,4,1.9),(s*2.91,5.2,1.9),.046,"iron")
        b.box((s*2.91,5.13,1.9),(.63,.095,.21),"ice")
        for i in range(13):
            x=(i-6)*.64
            b.box((x,1.25,1.9+s*1.73),(.095,.81,.15),"porcelain")
            b.box((x,2.37,1.9+s*1.71),(.56,.42,.23),"lamp" if i%4 else "glass")
        for x in [-2.9,2.9]:
            b.band((x,1.98,1.9+s*1.98),.15,.245,"cherry",20,u=X*s,v=Y)
        b.box((0,.0,1.9+s*2.24),(8,.04,.3),"glint")
    p.box((0,1.75,1.9),(7.6,1.9,3.33),"navy")
    for x in [-.58,.58]:
        p.tube((x,3,1.9),(x,4.31,1.9),.4,"teal")
        p.tube((x,4.05,1.9),(x,4.2,1.9),.409,"safety")
    paw(p,(0,2.3,3.98),.41,"chalk")


def chair():
    p = Part("Lift", "Powder chair")
    p.box((0,0,0),(2.1,.2,.74),"cherry")
    p.box((0,.38,-.34),(2.1,.75,.13),"cherry")
    p.box((0,.81,-.34),(2.18,.14,.21),"snow")
    for x in [-.68,0,.68]:
        p.box((x,.11,.04),(.61,.085,.56),"navy")
        p.box((x,.44,-.26),(.61,.5,.085),"navy")
    for s in [-1,1]:
        f = Part("Lift", "Safety rail %d" % s)
        for a,b in [((s,0,0),(s,1.5,0)),((s,1.5,0),(0,2.1,0)),
                    ((s,.55,0),(s,.55,.64)),((s,.55,.64),(s,-.47,.64))]:
            f.tube(a,b,.048,"foil")
    p.tube((-1,.55,.64),(1,.55,.64),.056,"safety")
    p.tube((-1,-.47,.64),(1,-.47,.64),.073,"rubber")
    p.tube((0,2.1,0),(0,2.78,0),.08,"iron")
    p.box((0,2.78,0),(.25,.21,.6),"rubber")
    paw(p,(0,.45,-.414),.24,"chalk",-X,Y)


def relay():
    p = Part("Uplink", "Pedestal")
    p.tube((0,0,0),(0,.32,0),.87,"iron",12)
    p.tube((0,.32,0),(0,4,0),.22,"foil",12)
    for y in [.5,2.4,3.6]:
        p.tube((0,y,0),(0,y+.16,0),.31,"safety")
    c = Vector((0,4.12,0))
    n = Vector((0,.48,.877)).normalized()
    v = n.cross(X)
    def point(a,r):
        return c+(cos(a)*X+sin(a)*v)*r+n*.105*r*r
    for i in range(24):
        q=Part("Uplink","Reflector petal %02d"%i)
        a,b=tau*i/24,tau*(i+1)/24
        for r in [.22,.94,1.66]:
            pts=[point(a,r),point(b,r),point(b,r+.71),point(a,r+.71)]
            q.panel(pts,"foil" if i%4 else "snow",n)
            q.panel(pts,"iron",-n)
        q.tube(point(a,.22),point(a,2.38),.023,"navy",6)
        q.tube(point(a,2.38),point(b,2.38),.065,"safety" if i%6<2 else "chalk",6)
        if i%8==0:
            q.tube(point(a,2.38),c+n*2.25,.042,"iron",6)
    p.tube(c-n*.14,c+n*.38,.32,"navy")
    p.tube(c+n*2.08,c+n*2.42,.21,"ice")
    p.tube(c+n*2.41,c+n*2.54,.26,"safety")


def boardwalk():
    p=Part("Pier","Lifeguard arch")
    p.box((0,0,0),(18,.72,.6),"surf")
    for s in [-1,1]:
        p.box((0,s*.34,0),(18,.094,.72),"chalk")
        q=Part("Pier","Striped piling %d"%s)
        for y in range(8):
            q.box((s*8.75,-.3-.57*y,0),(.46,.585,.53),"chalk" if y%2 else "peach")
        q.beam((s*8.75,-1.86,0),(s*7,-.23,0),.23,.21,"cedar",Z)
        for j in range(13):
            q.box((s*(1.92+j*.52),-.464,0),(.11,.155,.12),"lamp")
        for k in range(3):
            x=s*(2.13+k*1.97)
            q.extrusion([(x-1,.39,0),(x+.47,.39,0),(x+.96,.94,0),(x,1.11,0)],Z*.18,"peach" if k%2 else "lemon")
    p.tube((0,0,-.42),(0,0,.42),1.28,"navy",32)
    p.band((0,0,.43),1.04,1.22,"lemon",32)
    paw(p,(0,0,.45),.86,"chalk")


out=Path(sys.argv[sys.argv.index("--")+1]).resolve()
out.mkdir(exist_ok=True,parents=True)
for build in [ferry,chair,relay,boardwalk]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    for store in [PIVOTS,MATS,SOURCE,BATCHES]:
        store.clear()
    finish("Enamel",.13,.53)
    finish("Amber",.04,.58,(.96,.46,.14),.72)
    finish("Mint",.04,.59,(.36,.81,.73),.78)
    build()
    name="raincheck_"+build.__name__
    scene=bpy.context.scene
    scene.unit_settings.system="METRIC"
    group=bpy.data.collections.new(name)
    scene.collection.children.link(group)
    for part in SOURCE:
        part.assemble(group)
    bpy.ops.wm.save_as_mainfile(filepath=str(out/(name+".blend")),compress=True)
    scene.collection.children.unlink(group)
    tris=0
    for (label,mat),(verts,faces,colors) in BATCHES.items():
        obj=make_mesh(label,verts,faces,colors,mat,scene.collection)
        obj.data.calc_loop_triangles()
        assert all(t.area>1e-9 for t in obj.data.loop_triangles)
        tris+=len(obj.data.loop_triangles)
    assert tris<5500 and len(BATCHES)<=3
    bpy.ops.export_scene.gltf(filepath=str(out/(name+".glb")),export_format="GLB",
        export_yup=True,export_cameras=False,export_lights=False,export_animations=False,
        export_texcoords=False,export_tangents=False,export_normals=True)
    print("LANDMARK",name,len(SOURCE),len(BATCHES),tris)
