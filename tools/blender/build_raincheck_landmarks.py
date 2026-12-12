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
    p=Part("Harbour","Burrard packet • sheer and strakes")
    # A double-ender. Both bows are chamfered so the water has a clear run
    # along either side. The water plane lies .175 m below the pivot.
    profile=[(-5,-1.16),(-4.27,-1.93),(4.27,-1.93),(5,-1.16),
             (5,1.16),(4.27,1.93),(-4.27,1.93),(-5,1.16)]
    def deck(y,h,width,paint):
        p.extrusion([(x*width,y,1.9+z*width) for x,z in profile],Y*h,paint)
    deck(-.65,1.11,1.,"navy")
    deck(.155,.067,1.009,"surf")
    deck(.365,.117,1.013,"cherry")
    deck(.48,.27,1.006,"porcelain")
    deck(.753,.079,1.017,"safety")
    deck(1.74,.228,.903,"porcelain")
    deck(1.94,.065,.926,"surf")
    deck(2.77,.136,.911,"porcelain")
    deck(2.91,.069,.922,"teal")
    p.box((0,1.264,1.9),(7.469,.933,2.95),"iron")
    p.box((0,2.394,1.9),(8.01,.846,3.16),"navy")
    for s in [-1,1]:
        side=Part("Harbour","Promenade and companionway %d"%s)
        for j in range(11):
            x=(j-5)*.739
            z=1.9+s*1.74
            side.box((x,1.28,z),(.093,.984,.1),"porcelain")
            if j%2==0:
                side.beam((x,1.38,z),(x+.25*(1 if j<5 else -1),1.76,z),.07,.066,"jade")
            side.box((x,2.373,1.9+s*1.615),(.62,.516,.104),"glass" if j%5==3 else "lamp")
            side.box((x+.117,2.373,1.9+s*1.681),(.024,.526,.04),"jade")
            side.box((x,3.19,1.9+s*1.68),(.037,.47,.037),"chalk")
            if j%3==1:
                side.box((x,.55,1.9+s*1.963),(.26,.128,.04),"ink")
                side.box((x,.577,1.9+s*1.99),(.168,.044,.015),"lamp")
        for y in [3.157,3.403]:
            side.box((0,y,1.9+s*1.682),(7.51,.032,.031),"porcelain")
        side.box((0,1.719,1.9+s*1.773),(7.94,.063,.071),"lamp")
        for x in [-2.9,2.9]:
            for k in range(8):
                side.band((x,1.953,1.9+s*1.99),.157,.239,"cherry" if k%2==0 else "chalk",2,
                           start=k*tau/8,sweep=tau/8,u=X*s,v=Y)
            side.tube((x,.026,1.9+s*1.963),(x,.736,1.9+s*1.963),.128,"rubber",7)
        b=Part("Harbour","Wheelhouse %d"%s)
        c=Vector((2.91*s,0,1.9))
        for h,d,w,span,col in [(3.234,.514,1.8,2.62,"porcelain"),(3.415,.084,1.88,2.68,"teal"),
                 (3.74,.553,1.84,2.65,"glass"),(4.018,.064,2.061,2.941,"lamp"),
                 (4.104,.128,2.19,3.03,"safety"),(4.18,.044,2.075,2.904,"teal")]:
            b.box(c+Y*h,(w,d,span),col)
        for j in [-1,1]:
            b.box(c+Y*3.74+X*j*.902,(.034,.533,2.589),"ice" if s*j==-1 else "lamp")
            for k in range(4):
                b.box(c+Y*3.74+X*j*.918+Z*(k-1.5)*.851,(.088,.566,.084),"navy")
                b.box(c+Y*3.74+Z*j*1.336+X*(k-1.5)*.594,(.081,.56,.051),"navy")
            b.box((4.028*s,2.356,1.9+j*.664),(.063,.409,.931),"lamp")
        b.tube(c+Y*4.202,c+Y*5.918,.045,"chalk",7)
        b.beam(c+Y*4.2-X*.62*s,c+Y*5.032,.039,.049,"foil")
        b.box(c+Y*5.126,(.143,.068,1.37),"chalk")
        b.box(c+Y*5.481,(.683,.092,.209),"ice")
        b.box(c+Y*5.93,(.148,.143,.147),"lamp")
        for j in [-1,1]:
            b.box(c+Y*5.226+Z*.623*j,(.103,.136,.139),"cherry" if j<0 else "ice")
        # Open safety chains across the car ramp.
        for j in [-1,0,1]:
            b.box((s*4.929,1.074,1.9+j*1.051),(.082,.544,.091),"teal")
            b.box((s*4.929,1.349,1.9+j*1.051),(.086,.09,.097),"lamp")
        for h in [1.067,1.247]:
            b.box((s*4.927,h,1.9),(.041,.036,2.157),"safety")
        for h0,h1,r,tone in [(2.994,4.12,.426,"teal"),(4.12,4.312,.434,"safety"),(4.312,4.521,.45,"ink")]:
            b.tube((s*.567,h0,1.9),(s*.567,h1,1.9),r,tone,10)
        paw(b,(0,2.347,1.9+s*1.718),.279,"cherry",X*s,Y)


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
