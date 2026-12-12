"""Salmon Creek in-world actions, one normalized metre envelope per mesh.
Run Blender headless with factory startup and a destination after --.
"""
import sys
from pathlib import Path
import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_salmon_raincheck_facility import (
    Part, SOURCE, PALETTE, PIVOTS, finish, make_mesh, paw, ZERO, X, Y, Z,
)

PALETTE.update(danger="e23b26", yolk="ffd348", aqua="78f2dc", label="f8eed9")
PIVOTS.clear()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
bpy.context.scene.unit_settings.system = "METRIC"
finish("Enamel",.12,.55)
out = Path(sys.argv[-1]).resolve()
out.mkdir(exist_ok=True,parents=True)


def cabinet(name, case, trim):
    p=Part("salmon_"+name, name)
    p.box((0,0,0),(.958,.96,.916),case)
    for s in [-1,1]:
        p.box((0,s*.449,0),(.99,.10,.96),trim)
        for x in [-.424,.424]:
            p.box((x,0,s*.452),(.092,.92,.055),trim)
            for y in [-.438,.438]:
                p.tube((x,y,s*.481),(x,y,s*.491),.026,"edge",8)
        for y in [-.175,-.105,-.035,.035,.105,.175]:
            p.box((s*.485,y,0),(.015,.033,.485),"shadow")
        p.box((s*.485,.306,0),(.019,.107,.293),"rubber")
    return p


p=cabinet("breakable_console","brick","ink")
for s in [-1,1]:
    p.box((-.108,.053,s*.465),(.45,.51,.036),"coal")
    p.box((-.108,.122,s*.486),(.369,.273,.01),"glass")
    for i in range(6):
        p.box((-.247+.055*i,.12,s*.495),(.033,.049+i*.021,.008),"aqua")
    for x in [-.25,-.16,-.07,.02]:
        p.box((x,-.11,s*.492),(.065,.042,.009),"label")
    for y,c in [(-.11,"danger"),(.15,"yolk")]:
        p.tube((.246,y,s*.456),(.246,y,s*.495),.092,"iron")
        p.disc((.246,y,s*.497),.067,c,u=s*X)
p.box((0,.484,0),(.635,.026,.547),"iron")
paw(p,(0,.499,0),.24,"aqua",X,-Z)

p=cabinet("explosive_carton","danger","shadow")
for s in [-1,1]:
    for i in range(6):
        for y in [-.34,.34]:
            x=-.334+i*.123
            p.panel([(x,y-.056,s*.462),(x+.068,y-.056,s*.462),(x+.133,y+.056,s*.462),
                     (x+.065,y+.056,s*.462)],"yolk",s*Z)
    p.disc((0,0,s*.467),.246,"yolk",3,s*X,Y)
    p.box((0,0,s*.474),(.046,.167,.012),"coal")
    p.disc((0,-.137,s*.476),.028,"coal",8,s*X,Y)
    p.tube((0,.479,s*.274),(0,.498,s*.274),.086,"iron")
p.box((0,.489,0),(.6,.02,.125),"yolk")

p=cabinet("loot_crate","safety","bark")
for s in [-1,1]:
    for i in range(5):
        p.box((-.29+.145*i,0,s*.455),(.137,.79,.048),"oak" if i%2 else "wool")
    for z in [-.394,.394]:
        p.box((s*.28,0,z),(.074,1.0,.196),"hood")
    p.box((0,.115,s*.484),(.724,.05,.015),"bark")
    p.tube((0,.08,s*.467),(0,.08,s*.492),.186,"teal")
    paw(p,(0,.08,s*.495),.163,"label",s*X,Y)
    p.box((s*.28,.491,0),(.074,.014,.92),"hood")
p.box((0,.491,0),(.32,.014,.147),"ink")

p=cabinet("secret_hatch","iron","hood")
for s in [-1,1]:
    p.box((0,0,s*.464),(.704,.699,.022),"shadow")
    for i in range(8):
        p.box((0,-.27+i*.078,s*.482),(.655,.052,.026),"edge")
    p.tube((.233,-.193,s*.464),(.233,-.193,s*.497),.077,"brass")
    p.disc((.233,-.193,s*.499),.035,"ink",8,s*X,Y)

group=bpy.data.collections.new("Parks inventory")
bpy.context.scene.collection.children.link(group)
tris=0
for i,part in enumerate(SOURCE):
    (vertices,faces,colors),=part.parts.values()
    assert max(abs(axis) for v in vertices for axis in v) <= .50001
    obj=make_mesh(part.zone,vertices,faces,colors,"Enamel",group,ZERO)
    obj.location=(i*1.35,0,0)
    obj.data.calc_loop_triangles()
    assert all(t.area>1e-9 for t in obj.data.loop_triangles)
    tris+=len(obj.data.loop_triangles)
assert len(SOURCE)==4 and tris<5000
bpy.ops.wm.save_as_mainfile(filepath=str(out/"raincheck_interactions.blend"),compress=True)
for obj in group.objects:
    obj.location=(0,0,0)
bpy.ops.export_scene.gltf(filepath=str(out/"raincheck_interactions.glb"),export_format="GLB",export_yup=True,
    export_cameras=False,export_lights=False,export_animations=False,export_texcoords=False,
    export_tangents=False,export_normals=True)
print("INTERACTIONS",len(SOURCE),tris)
