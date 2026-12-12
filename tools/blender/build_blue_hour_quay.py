"""Blue Hour • public works. Blender 5.2 -b --factory-startup --disable-autoexec
-P tools/blender/build_blue_hour_quay.py -- OUTPUT. Y up. Pivots match the
collision centres of the original walkable route. Every family is one draw.
"""
from math import sin, cos, tau
from pathlib import Path
import sys
import bpy
from mathutils import Vector
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_blue_hour_cobie import (Part, X, Y, Z, PALETTE, SOURCE, BATCHES,
    make_mesh, finish, paw, ring)
PALETTE.update(bronze="d99457", mango="ffad28", shell="d6e3d8", lagoon="34787e",
    turquoise="b0ffff", cerulean="19628c", vermilion="e65727", amberlight="ffdf8a")


def bench():
    t=Part("SeawallBench","Pacific cedar • seat")
    for i in range(7):
        z=-.262+i*.087
        h=abs(z)*.104
        t.box((0,.053+h,z),(2.37,.065,.078),["cedar","oak","bronze","oak"][i%4])
        for side in [-1,1]:
            t.disc((.899*side,.087+h,z),.009,"nickel",8,X,-Z)
            t.box((side*1.184,.053+h,z),(.007,.058,.074),"bark")
    for side in [-1,1]:
        q=Part("SeawallBench","Gullwing support "+str(side))
        x=.899*side
        q.box((x,.003,0),(.078,.07,.66),"petrol")
        for j in [-1,1]:
            q.box((x,-.421,j*.192),(.141,.05,.191),"navy")
            q.beam((x,-.424,j*.19),(x,.016,-j*.25),.078,.068,"lapis")
            q.beam((x+side*.04,-.38,j*.156),(x+side*.04,-.05,-j*.183),.015,.017,"nickel")
            q.tube((x,.00,j*.237),(x,.244,j*.237),.031,"lapis")
        q.tube((x,.239,-.242),(x,.239,.242),.034,"bronze")
        for j in range(9):
            p=Vector((x,.239,.032*(j-4)))
            q.tube(p-Z*.013,p+Z*.013,.037,"navy" if j%2 else "iron")
        q.tube((x,-.194,0),(x+.059*side,-.194,0),.059,"brass")
    t.box((0,-.14,0),(1.84,.066,.054),"navy")
    t.box((0,-.14,.03),(1.84,.026,.022),"turquoise")
    t.disc((0,-.14,.042),.103,"navy",24)
    t.band((0,-.14,.043),.08,.094,"brass")
    paw(t,(0,-.14,.045),.073,"ivory")


def bollard():
    t=Part("PierBollard","Pier 404 • belaying post")
    for i,(y1,y2,r,col) in enumerate([
            (-.65,-.57,.346,"iron"),(-.57,-.51,.294,"navy"),(-.51,-.36,.219,"mango"),
            (-.36,-.293,.226,"ink"),(-.293,.31,.181,"mango"),(.31,.37,.19,"navy"),
            (.37,.45,.201,"turquoise"),(.45,.53,.223,"navy"),(.53,.6,.255,"mango"),
            (.6,.645,.211,"bronze"),(.645,.65,.162,"lapis")]):
        t.tube((0,y1,0),(0,y2,0),r,col,22)
    for k in range(8):
        a=ring(X,Z,k*tau/8)
        c=a*.312-Y*.57
        t.tube(c,c+Y*.038,.025,"shell",6)
        t.tube(a*.176+Y*.08,a*.176+Y*.24,.01,"amber",5)
    for k in range(3):
        t.band((0,-.23+k*.085,0),.186,.216,"navy",26,u=X,v=-Z)
        t.tube((0,-.24+k*.085,0),(0,-.18+k*.085,0),.204,"cocoa" if k!=1 else "bronze",22)
    paw(t,(0,.652,0),.148,"ivory",X,-Z)


def compressor():
    t=Part("CargoMachine","Container lift • chassis")
    t.box((0,-.055,0),(2.86,2.16,2.01),"petrol")
    for s in [-1,1]:
        t.box((0,s*1.108,0),(2.988,.171,2.174),"navy")
        t.box((0,s*1.075,0),(2.996,.028,2.187),"bronze")
        for k in [-1,1]:
            t.box((s*1.39,0,k*.967),(.198,2.33,.233),"mango")
            t.box((s*1.461,0,k*1.013),(.067,2.17,.055),"lapis")
        for j in range(9):
            t.box((s*1.43,-.72+j*.184,0),(.084,.096,1.395),"navy")
            t.box((s*1.461,-.681+j*.184,0),(.036,.026,1.37),"iron")
        front=Part("CargoMachine","Rotary intake "+str(s))
        c=Vector((-.242,0,s*1.012))
        front.disc(c,.923,"night",32,s*X,Y)
        for r,dr,hue in [(.894,.039,"steel"),(.81,.06,"iron"),(.773,.025,"turquoise"),(.313,.039,"bronze")]:
            front.band(c+s*.012*Z,r-dr,r,hue,32,u=s*X,v=Y)
        for j in range(13):
            a=ring(X,Y,j*tau/13)
            b=ring(X,Y,j*tau/13+.129)
            front.beam(c+a*.32+.02*Z*s,c+b*.721+.02*Z*s,.102,.019,"mid",Z)
            front.disc(c+b*.84+Z*s*.02,.018,"shell",6,X*s,Y)
        front.disc(c+Z*s*.017,.253,"saffron",24,X*s,Y)
        paw(front,c+Z*s*.021,.212,"navy",X*s,Y)
        for j in range(4):
            front.box((.956,.788-j*.16,1.021*s),(.365,.094,.042),"turquoise" if j<3 else "night")
        for j in [-1,1]:
            front.tube((.941,-.729,j*1.032),(.941,-.12,j*1.032),.047,"steel")
            front.tube((.941,-.618,j*1.032),(.941,-.231,j*1.032),.061,"bronze")


def shelter():
    t=Part("GlassCanopyPost","Reeded standards")
    t.tube((0,-2.6,0),(0,2.6,0),.089,"iron",14)
    for y,h,r,color in [(-2.59,.17,.25,"navy"),(-2.42,.5,.141,"petrol"),(-1.92,.032,.152,"amberlight"),
                        (-1.81,.02,.127,"brass"),(1.16,.239,.115,"petrol"),(2.05,.279,.28,"bronze"),
                        (2.327,.154,.19,"lagoon"),(2.49,.041,.233,"steel"),(2.521,.052,.21,"turquoise")]:
        t.tube((0,y,0),(0,y+h,0),r,color,16)
    t.beam((0,1.22,0),(1.82,2.199,0),.12,.087,"petrol")
    for side in [-1,1]:
        t.tube((0,1.839,0),(0,2.199,side*1.1),.031,"brass")
    q=Part("GlassCanopy","Metered light • roof")
    for side in [-1,1]:
        q.box((0,-.039,side*2.072),(5.24,.154,.087),"lapis")
        q.box((0,-.116,side*2.072),(5.22,.036,.057),"nickel")
        q.box((side*2.582,-.039,0),(.087,.154,4.149),"petrol")
    for i in range(5):
        x=i*1.075-2.15
        q.box((x,-.085,0),(.056,.118,4.11),"steel")
        for j in range(7):
            q.box((x,-.14,j*.586-1.758),(.036,.036,.36),"turquoise" if (i+j)%3 else "amberlight")


def cabinet():
    u=Part("TowmasterDepartureControl","Departure cabinet")
    u.box((0,0,0),(3.,3.13,1.16),"navy")
    for s in [-1,1]:
        u.box((s*1.48,0,0),(.22,3.2,1.308),"petrol")
        u.box((s*1.5,0,0),(.087,3.08,1.338),"turquoise")
        for y in [-1.43,1.43]:
            u.box((0,y,s*.592),(2.736,.25,.123),"mid")
            u.box((0,y,s*.657),(2.706,.036,.019),"bronze")
        for j in range(8):
            u.box((s*1.057,-1.136+j*.306,.603),(.391,.155,.082),"iron")
            u.box((s*1.057,-1.089+j*.306,.65),(.343,.045,.031),"steel")
    u.disc((0,.188,.592),.803,"lapis",32)
    u.band((0,.188,.597),.722,.771,"brass",32)
    paw(u,(0,.188,.604),.559,"nickel")


def main(dst):
    dst.mkdir(parents=True,exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    finish("Enamel",.41,.38)
    bench()
    bollard()
    compressor()
    shelter()
    cabinet()
    scene=bpy.context.scene
    group=bpy.data.collections.new("Waterfront public works")
    scene.collection.children.link(group)
    for module in SOURCE:
        module.assemble(group)
    bpy.ops.wm.save_as_mainfile(filepath=str(dst/"blue_hour_quay.blend"),compress=True)
    scene.collection.children.unlink(group)
    count=0
    for (tag,mat),(verts,faces,colors) in BATCHES.items():
        obj=make_mesh(tag,verts,faces,colors,mat,scene.collection)
        obj.data.calc_loop_triangles()
        assert all(t.area>1e-11 for t in obj.data.loop_triangles)
        count+=len(obj.data.loop_triangles)
    assert count<31000
    print("QUAY",len(SOURCE),len(BATCHES),count)
    bpy.ops.export_scene.gltf(filepath=str(dst/"blue_hour_quay.glb"),export_format="GLB",
        export_yup=True,export_cameras=False,export_lights=False,export_animations=False,
        export_texcoords=False,export_tangents=False,export_normals=True)


if __name__=="__main__":
    main(Path(sys.argv[sys.argv.index("--")+1]).resolve())
