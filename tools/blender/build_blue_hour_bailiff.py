"""Sworn to fetch. A five-piece batched aerial spaniel automaton.
Blender 5.2 headless, -P this_file -- output_folder. Original model in
Godot axes. Keep the existing two hinge centres and the ball's hook height.
"""
from math import sin, cos, tau
from pathlib import Path
import sys
import bpy
from mathutils import Vector
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from build_blue_hour_cobie import (Part, X, Y, Z, PALETTE, SOURCE, BATCHES,
    make_mesh, ball, finish, paw, ring)
PALETTE.update(garnet="960c30",led="fff9c7",chilli="ff4e25",prism="6cffed")


def spaniel():
    body=Part("Bailiff","Bailiff • enamel fairing")
    ball(body,(0,.13,0),(.497,.341,.427),"lapis",32,16)
    ball(body,(0,.077,0),(.513,.205,.438),"saffron",32,12)
    ball(body,(0,-.028,0),(.429,.167,.361),"navy",28,10)
    ball(body,(0,.171,.299),(.444,.268,.204),"night",32,14)
    # Brass plate and red glass beacon under a knurled guard.
    for a,b,r,hue in [(.319,.405,.414,"ink"),(.401,.465,.368,"saffron"),
            (.462,.489,.337,"peach"),(.484,.535,.254,"night"),(.529,.579,.199,"steel")]:
        body.tube((0,a,0),(0,b,0),r,hue,28)
    ball(body,(0,.573,0),(.159,.178,.157),"chilli",24,12)
    ball(body,(-.057,.654,.097),(.041,.051,.024),"led",12,6)
    face=Part("Bailiff","Face • warning visor")
    for side in [-1,1]:
        s=side
        ball(face,(s*.148,.219,.453),(.115,.066,.046),"garnet",18,8)
        ball(face,(s*.142,.221,.479),(.084,.043,.031),"chilli",18,8)
        ball(face,(s*.139,.221,.504),(.073,.031,.014),"led")
        face.beam((s*.028,.245,.531),(s*.287,.332,.444),.067,.055,"peach",Z)
        ball(face,(s*.102,.061,.461),(.148,.121,.086),"ivory",20,10)
        for k,offset in enumerate([(.024,.026),(-.044,-.011),(.037,-.029)]):
            x,y=offset
            face.disc((s*(.128+x),.057+y,.549),.011,"amber",9)
        for j in range(2):
            a=s*(.32+j*.044)
            face.beam((a,.077,.387),(a,.163,.387),.022,.046,"nickel",Z)
        part=Part("Bailiff","Ears "+str(s))
        c=Vector((s*.401,.261,.154))
        for k,(r,col) in enumerate([(.163,"ink"),(.136,"lining"),(.115,"saffron"),(.094,"night")]):
            part.tube(c+Z*.031*k,c+Z*.031*(k+1),r,col,18)
        paw(part,c+Z*.132,.108,"prism")
        part.beam(c+Y*.05,c+X*s*.141+Y*.251,.159,.138,"saffron",Z)
        ball(part,c+X*s*.141+Y*.243,(.091,.09,.078),"honey")
        part.beam(c+Y*.09+Z*.073,c+X*s*.131+Y*.228+Z*.074,.017,.074,"cherry",Z)
        # A matching pair of lift pods with a running light in each hoop.
        o=Vector((s*.75,.18,0))
        part.tube((s*.29,.18,0),o,.093,"petrol",12)
        for g in range(3):
            p=Vector((s*(.39+.099*g),.18,0))
            part.tube(p,p+X*s*.046,.103,"peach" if g!=1 else "cherry")
        for k,(h,r,t,clr) in enumerate([(-.072,.39,.032,"night"),(-.016,.392,.032,"saffron"),
                (.025,.392,.016,"prism"),(.061,.39,.023,"petrol"),(.086,.389,.013,"saffron")]):
            for j in range(28):
                a=o+ring(X,Z,tau*j/28)*r+Y*h
                b=o+ring(X,Z,tau*(j+1)/28)*r+Y*h
                part.beam(a,b,t*1.81,t*2.,clr)
        part.tube(o-Y*.133,o+Y*.105,.092,"night",14)
        part.tube(o-Y*.146,o-Y*.085,.061,"prism",14)
        rotor=Part("Rotor paddle "+str(s),"Spinning vanes "+str(s))
        for k in range(4):
            v=ring(X,Z,k*tau*.25)
            u=v.cross(Y)
            rotor.extrusion([o+v*.031-u*.038,o+v*.133-u*.077,o+v*.331-u*.029,
                 o+v*.348+u*.069,o+v*.086+u*.029],Y*.029,"lining")
            rotor.beam(o+Y*.031+v*.324-u*.021,o+Y*.031+v*.327+u*.058,.038,.021,"ivory",Y)
        rotor.tube(o,o+Y*.151,.074,"saffron",14)
        jaw=Part("Capture jaw "+str(s),"Catch mitt "+str(s))
        start=Vector((s*.32,.02,0))
        elbow=Vector((s*.613,-.341,0))
        knuckle=Vector((s*.62,-.733,0))
        jaw.beam(start,elbow,.179,.138,"saffron")
        jaw.beam(start+Z*.102,elbow+Z*.102,.048,.041,"cherry")
        jaw.beam(elbow,knuckle,.174,.105,"navy")
        jaw.beam(elbow+Z*.094,knuckle+Z*.094,.028,.051,"amber")
        for spot in (elbow,knuckle):
            jaw.tube(spot-Z*.129,spot+Z*.129,.119,"cherry",16)
            jaw.tube(spot+Z*.127,spot+Z*.145,.081,"peach",16)
            jaw.tube(spot+Z*.14,spot+Z*.164,.04,"petrol",6)
        for z in [-.089,.089]:
            finger=Vector((s*.577,-.948,z))
            jaw.beam(knuckle+Z*z,finger,.127,.129,"saffron")
            ball(jaw,finger,(.073,.077,.073),"ivory")
    ball(face,(0,.14,.551),(.117,.073,.049),"ink",16,8)
    ball(face,(-.02,.163,.595),(.042,.016,.009),"steel")
    body.tube((0,-.12,0),(0,-.237,0),.179,"brass",18)
    body.tube((0,-.23,0),(0,-.317,0),.238,"nickel",18)


def main(dst):
    dst.mkdir(exist_ok=True,parents=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    finish("Enamel",.41,.38)
    spaniel()
    scene=bpy.context.scene
    group=bpy.data.collections.new("Sworn to Fetch")
    scene.collection.children.link(group)
    for module in SOURCE: module.assemble(group)
    bpy.ops.wm.save_as_mainfile(filepath=str(dst/"blue_hour_bailiff.blend"),compress=True)
    scene.collection.children.unlink(group)
    count=0
    for (tag,mat),(verts,faces,colors) in BATCHES.items():
        obj=make_mesh(tag,verts,faces,colors,mat,scene.collection)
        obj.data.calc_loop_triangles()
        assert all(t.area>1e-11 for t in obj.data.loop_triangles)
        count+=len(obj.data.loop_triangles)
    assert len(BATCHES)==5 and count<18500
    print("BAILIFF",len(SOURCE),len(BATCHES),count)
    bpy.ops.export_scene.gltf(filepath=str(dst/"blue_hour_bailiff.glb"),export_format="GLB",
        export_yup=True,export_cameras=False,export_lights=False,export_animations=False,
        export_texcoords=False,export_tangents=False,export_normals=True)


if __name__=="__main__":
    main(Path(sys.argv[sys.argv.index("--")+1]).resolve())
