"""Cosmetic blue ribbon club pins for Cobie's three arcade props.
blender --background --factory-startup --disable-autoexec --python-exit-code 1
-P tools/blender/build_blue_hour_badges.py -- /path/to/out
"""
from math import sin, cos, tau
from pathlib import Path
import sys
import bpy
from mathutils import Vector
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from build_blue_hour_cobie import (Part, X, Y, Z, PALETTE, PIVOTS, MATS, SOURCE,
    BATCHES, make_mesh, ball, finish, paw)


def cameo(body,c,r,style):
    # Concentric stepped face, paired club colours and cream dial.
    front=-Z
    for i,(radius,colour) in enumerate([(1.14,"ink"),(1.07,"amber"),(1.006,"saffron"),
            (.936,"ivory"),(.89,"russet"),(.82,"lapis"),(.72,"navy")]):
        body.tube(c+front*i*.005,c+front*(i+1)*.005,radius*r,colour,28)
    face=c+front*.036
    for j in range(20):
        u=tau*j/20
        v=X*cos(u)+Y*sin(u)
        d=face+v*r*.757
        body.disc(d,r*(.051 if j%5==0 else .021),"ivory" if j%5==0 else "mint",7,-X,Y)
    if style==0:
        paw(body,face+front*.003,r*.73,"saffron",-X,Y)
    elif style==1:
        for s in [-1,1]:
            body.disc(face+X*s*r*.39-Y*r*.08,r*.169,"ivory",12,-X,Y)
            body.disc(face+X*s*r*.39+Y*r*.08,r*.169,"ivory",12,-X,Y)
        body.box(face,(r*.816,r*.259,.014),"ivory")
    else:
        body.disc(face,r*.515,"mint",23,-X,Y)
        body.disc(face+front*.003,r*.426,"lapis",23,-X,Y)
        body.disc(face+front*.006,r*.339,"saffron",23,-X,Y)
        body.disc(face+front*.009+Y*r*.13-X*r*.117,r*.103,"glint",14,-X,Y)


def festival():
    for i,(zone,rise,width,hue,glow) in enumerate([
            ("Dash",.184,.17,"saffron","mint"),
            ("Rally",.273,.23,"red","saffron"),
            ("Orbit",.411,.275,"lining","mint")]):
        badge=Part(zone,zone+" • lapel pin")
        r=[.144,.197,.221][i]
        back=Vector((0.,rise-.092,-.398))
        badge.box(back+Z*.034,(width*1.83,.24,.098),"night")
        cameo(badge,back,r,i)
        for s in [-1,1]:
            # Spun brass ears, each with a tiny illuminated inlay.
            ear=back+Y*r*.67+X*s*r*.83+Z*.023
            for j,(factor,tint) in enumerate([(.392,"russet"),(.363,hue),(.29,"ink"),(.18,glow)]):
                badge.tube(ear-Z*.021*j,ear-Z*.021*(j+1),factor*r,tint,16)
            card=Part(zone,zone+" • enamel invitation "+str(s))
            x=s*(width+.012)
            card.box((x,.023,.013),(.059,.235,.739),hue)
            card.box((x+s*.026,.063,.015),(.028,.132,.707),"wine" if i==1 else "night")
            card.box((x+s*.045,.017,.012),(.011,.019,.669),glow)
            card.box((x+s*.024,-.073,.013),(.026,.027,.718),"ivory")
            for j in range(6):
                z=.292-.099*j
                card.beam((x+s*.048,.045,z),(x+s*.048,.115,z-.042),.017,.044,glow if j<5 else hue,X)
            for z in [-.287,.301]:
                card.tube((x,-.044,z),(x+s*.038,-.044,z),.022,"steel",9)
            card.box((s*.134,rise+.027,.045),(.043,.046,.493),"night")
            card.box((s*.138,rise+.041,.052),(.024,.034,.447),"saffron")
            card.box((s*.138,rise+.063,.047),(.017,.014,.421),glow)
        hood=Part(zone,zone+" • racing stripes and enamel")
        hood.box((0,rise-.001,.07),(.247,.031,.562),hue)
        hood.box((0,rise+.015,.071),(.181,.025,.54),"navy")
        for j in range(5):
            z=.192-.067*j
            for s in [-1,1]:
                hood.beam((s*.067,rise+.034,z-.04),(0,rise+.034,z),.026,.013,glow)
        if i==2:
            # Tennis champion crown.
            ball(hood,(0,.293,.303),(.178,.178,.178),"saffron",23,11)
            for j in range(7):
                u=j*tau/7.
                hood.tube((.185*cos(u),.293+.185*sin(u),.281),
                    (.185*cos(u),.293+.185*sin(u),.371),.017,"mint",8)


def main(folder):
    folder.mkdir(parents=True,exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    finish("Enamel",.32,.34)
    festival()
    scene=bpy.context.scene
    group=bpy.data.collections.new("Blue ribbon members club")
    scene.collection.children.link(group)
    for part in SOURCE:
        part.assemble(group)
    base=folder/"blue_hour_badges"
    bpy.ops.wm.save_as_mainfile(filepath=str(base.with_suffix(".blend")),compress=True)
    scene.collection.children.unlink(group)
    for (label,material),(verts,faces,colors) in BATCHES.items():
        obj=make_mesh(label,verts,faces,colors,material,scene.collection)
        obj.data.calc_loop_triangles()
        assert all(t.area>1e-11 for t in obj.data.loop_triangles)
        print("PIN",label,len(obj.data.loop_triangles))
    assert len(BATCHES)==3
    bpy.ops.export_scene.gltf(filepath=str(base.with_suffix(".glb")),export_format="GLB",
        export_yup=True,export_cameras=False,export_lights=False,export_animations=False,
        export_texcoords=False,export_tangents=False,export_normals=True)


if __name__=="__main__":
    main(Path(sys.argv[sys.argv.index("--")+1]).resolve())
