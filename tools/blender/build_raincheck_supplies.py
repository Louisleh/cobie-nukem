"""Editable, one-surface pickup silhouettes. Blender -b --factory-startup -P script -- output_dir."""
from pathlib import Path
from math import sin, cos, tau
import sys
import bpy
from mathutils import Vector
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from build_salmon_raincheck_facility import Part, PALETTE, SOURCE, PIVOTS, X, Y, Z, ZERO, paw, finish, make_mesh

PALETTE.update(cherry="e94b41", chalk="fff1df", lime="c9f33b", aqua="32d9d3",
               lemon="ffd434", sky="559ac6", midnight="233040", copper="d88243")
PIVOTS.clear()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
scene.unit_settings.system="METRIC"
finish("Enamel",.12,.56)
out=Path(sys.argv[-1]).resolve()
out.mkdir(parents=True,exist_ok=True)


def orb(p, center, r, tint):
    def pt(i,j):
        a,b=i*tau/12,j*tau/12
        return Vector(center)+r*Vector((cos(a)*cos(b),sin(b),sin(a)*cos(b)))
    for i in range(12):
        for j in range(-3,3):
            pts=[pt(i,j),pt(i+1,j),pt(i+1,j+1),pt(i,j+1)]
            if j==-3: pts.pop(0)
            if j==2: pts.pop()
            p.panel(pts,tint,pt(i+.5,j+.5)-Vector(center))


def goodies():
    for name,c in [('treat','wool'),('premium_treat','lemon')]:
        p=Part(name,'Biscuit')
        p.box((0,0,0),(.49,.16,.12),c)
        for s in [-1,1]:
            for h in [-1,1]:
                p.tube((.235*s,h*.087,-.06),(.235*s,h*.087,.06),.101,c,12)
            paw(p,(0,0,.061*s),.086,'bark',X*s,Y)
        if c=='lemon':
            p.box((0,0,0),(.19,.174,.13),'cherry')
            for s in [-1,1]: paw(p,(0,0,.068*s),.086,'chalk',X*s,Y)
    p=Part("access_collar","Badge and buckle")
    for i in range(24):
        a,b=i*tau/24,(i+1)*tau/24
        p.beam((.38*cos(a),.12,.38*sin(a)),(.38*cos(b),.12,.38*sin(b)),.056,.146,"cherry")
        if i%2==1:
            ray=Vector((cos(a),0,sin(a)))
            p.tube(ray*.38+Y*.12,ray*.425+Y*.12,.031,"lemon",8)
    for s in [-1,1]:
        p.box((0,.12,.405*s),(.24,.171,.071),"safety")
        p.tube((0,-.105,.37*s),(0,-.105,.445*s),.187,"lemon",20)
        paw(p,(0,-.105,.448*s),.15,"midnight",s*X,Y)
    p=Part("golden_tag","County licence")
    p.tube((0,0,-.055),(0,0,.055),.256,"safety",10)
    for s in [-1,1]:
        p.band((0,0,.056*s),.18,.24,'lemon',10,u=X*s)
        paw(p,(0,0,.058*s),.19,"ink",X*s,Y)
    p.tube((0,.267,-.03),(0,.267,.03),.081,"porcelain")
    p=Part('leather_padding','Stitched vest')
    p.extrusion([(-.25,-.26,-.14),(.25,-.26,-.14),(.24,.12,-.14),(.32,.21,-.14),(.15,.32,-.14),
                 (0,.15,-.14),(-.15,.32,-.14),(-.32,.21,-.14),(-.24,.12,-.14)],Z*.28,'bark')
    for s in [-1,1]:
        p.box((.183*s,.02,0),(.068,.52,.293),'oak')
        p.box((0,-.18,0),(.535,.072,.324),'safety')
        paw(p,(0,.025,.142*s),.143,"aqua",X*s,Y)
    p=Part("water_bowl","Enamel rim")
    for y,r,c in [(-.13,.36,"midnight"),(-.07,.335,"sky"),(0,.316,"aqua"),(.07,.307,"chalk"),(.14,.275,"sky")]:
        p.tube((0,y,0),(0,y+.075,0),r,c,20)
    p.tube((0,.217,0),(0,.224,0),.246,"aqua",24)
    p=Part("squeaker","Duck")
    orb(p,(0,-.07,0),.226,"lemon")
    orb(p,(.065,.149,0),.149,"lemon")
    p.box((.224,.123,0),(.189,.058,.158),"brick")
    for s in [-1,1]:
        orb(p,(.108,.182,.137*s),.027,"coal")
        p.tube((-.043,-.062,.161*s),(-.043,-.062,.228*s),.128,"safety",12)
    p=Part("zoomies","Lightning bolt")
    p.extrusion([(-.233,-.039,-.079),(-.045,-.039,-.079),(-.114,-.35,-.079),(.243,.043,-.079),
                 (.062,.043,-.079),(.217,.35,-.079),(-.062,.35,-.079)],Z*.158,"lemon")
    for s in [-1,1]: p.band((0,0,.0),.24,.273,'aqua',24,u=X*s)
    p=Part("tennis_balls","Match three")
    for x,y in [(-.133,-.068),(.133,-.068),(0,.164)]:
        orb(p,(x,y,0),.137,"lime")
        p.tube((x,y-.012,0),(x,y+.012,0),.14,"chalk",12)
    for name,c,trim in [('barkshot_weapon','cherry','chalk'),('fetch_launcher_weapon','teal','lime'),('shells','safety','cherry')]:
        p=Part(name,"Padded kit")
        p.box((0,0,0),(.674,.372,.297),c)
        p.box((0,.007,0),(.685,.045,.308),"midnight")
        p.box((0,.25,0),(.248,.04,.05),"midnight")
        for s in [-1,1]:
            p.box((.107*s,.217,0),(.033,.076,.043),"midnight")
            p.box((.245*s,0,0),(.09,.395,.314),"midnight")
            p.box((.245*s,.022,0),(.059,.113,.325),trim)
            p.tube((0,0,.148*s),(0,0,.162*s),.142,"ink",16)
            paw(p,(0,0,.164*s),.122,trim,X*s,Y)


goodies()
group=bpy.data.collections.new("Lost property")
scene.collection.children.link(group)
tris=0
for i,part in enumerate(SOURCE):
    (vertices,faces,colors),=part.parts.values()
    obj=make_mesh(part.zone,vertices,faces,colors,'Enamel',group,ZERO)
    obj.location=(i%4,(i//4)*1.2,0)
    obj.data.calc_loop_triangles()
    assert all(t.area>1.e-9 for t in obj.data.loop_triangles)
    tris+=len(obj.data.loop_triangles)
assert len(SOURCE)==12 and tris<6000
bpy.ops.wm.save_as_mainfile(filepath=str(out/"raincheck_supplies.blend"),compress=True)
for obj in group.objects: obj.location=(0,0,0)
bpy.ops.export_scene.gltf(filepath=str(out/"raincheck_supplies.glb"),export_format="GLB",export_yup=True,
    export_cameras=False,export_lights=False,export_animations=False,export_texcoords=False,
    export_tangents=False,export_normals=True)
print("SUPPLIES",len(SOURCE),tris)
