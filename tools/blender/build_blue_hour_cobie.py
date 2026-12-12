"""Cobie's jacket, free paw, and the ball lift. Authoring units +Y up, forward -Z.
Use Blender 5.2 -b --factory-startup --disable-autoexec -P this_file -- OUTPUT
from a folder shared with build_salmon_raincheck_facility.py. Edit the named
coat layers in Blender or regenerate both runtime GLBs from the recipe.
"""
from math import sin, cos, pi, tau, exp
from pathlib import Path
from random import Random
import sys
import bpy
from mathutils import Vector
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_salmon_raincheck_facility import (Part, finish, make_mesh, paw, X, Y, Z,
    BATCHES, MATS, PALETTE, PIVOTS, SOURCE)
PALETTE.update(ink="11142a", saffron="ffb638", peach="ffcd68", biscuit="ffe79d",
    apricot="e88027", honey="f69a2a", amber="cc5b1c", cocoa="70322c", mahogany="4b2123",
    toffee="a9471b", nickel="8ae6dc", steel="adcada", night="10223a", lapis="153d56",
    petrol="20475e", mint="5ddcca", lining="268192", ivory="fff3c2", red="ec4423",
    cherry="ba2d23", wine="872125", russet="86371b", black="060f1c", navy="0a1929",
    glint="fefff2", pad="372031", bean="593142", bean_edge="955456", mid="396078")


def ring(u,v,t):
    return u*cos(t)+v*sin(t)


def ball(part, c, radii, color, nu=14, nv=7, u=X, v=Y, w=Z):
    """Pole fans plus latitude quads. No degenerate triangles at the poles."""
    c=Vector(c)
    a,b,d=radii
    pts=[c-v*b]
    for j in range(1,nv):
        phi=pi*j/nv
        for i in range(nu):
            theta=tau*i/nu
            pts.append(c+u*(a*cos(theta)*sin(phi))-v*(b*cos(phi))+w*(d*sin(theta)*sin(phi)))
    pts.append(c+v*b)
    faces=[]
    for i in range(nu):
        a,b=1+i,1+(i+1)%nu
        faces.append((0,a,b))
        for j in range(1,nv-1):
            faces.append((a,a+nu,b+nu,b))
            a,b=a+nu,b+nu
        faces.append((a,len(pts)-1,b))
    if u.cross(v).dot(w)<0:
        faces=[tuple(reversed(face)) for face in faces]
    part.add(pts,faces,color)


def revolve(p,center,u,v,w,profiles, hue,n=32, wrinkled=False):
    pts=[]
    faces=[]
    for j,(dist,r) in enumerate(profiles):
        for i in range(n):
            a=i*tau/n
            # Twisting ridges at the elbow of a thick leather jacket.
            fold=1
            if wrinkled:
                fold+=.018*cos(7*a+dist*6.0)+.012*sin(a*11-dist*9)
                fold-=.065*exp(-((dist-.71-.1*cos(2*a))*13)**2)
                fold+=.06*exp(-((dist-.86-.07*cos(a))*12)**2)
            pts.append(center+w*dist+r*fold*ring(u,v,a))
            if j:
                prev=(j-1)*n
                a0=prev+i
                a1=prev+(i+1)%n
                faces.append((a0,a1,a1+n,a0+n))
    p.add(pts,faces,hue)


def cord(p,pts,width,col,steps=6):
    for a,b in zip(pts,pts[1:]):
        p.tube(a,b,width,col,steps)


def jacket(c,w):
    """Full-length cuff, separate satin lining, binding, saddle stitch and enamel patch."""
    w=w.normalized()
    u=(X-w*w.dot(X)).normalized()
    v=w.cross(u)
    s=Part("Satin","Blue windbreaker • gathered sleeve")
    revolve(s,c,u,v,w,[(0,.223),(.08,.234),(.29,.232),(.32,.244),(.39,.244),
        (.47,.265),(.5,.241),(.56,.258),(.61,.27),(.68,.262),(.74,.271),(.81,.268),
        (.92,.26),(1.09,.29),(1.29,.275),(1.36,.297),(1.92,.32),(2.5,.35)],"night",36,True)
    detail=Part("Hardware","Running seam • bound varsity stripes")
    # Longitudinal piping follows the silhouette past the near plane.
    for angle,shade,width in [(.77,"mint",.013),(.85,"lining",.021),(2.29,"lining",.018),
                             (2.37,"nickel",.009),(2.46,"black",.011),(1.79,"petrol",.01)]:
        r=ring(u,v,angle)
        seam=[c+w*t+r*rad for t,rad in [(.32,.242),(.54,.257),(.87,.273),(1.1,.284),(1.5,.31),(2.4,.35)]]
        cord(detail,seam,width,shade,8)
    for a,b,r,tone in [(0,.055,.255,"black"),(.015,.048,.264,"saffron"),
                     (.058,.266,.252,"wine"),(.08,.188,.256,"red"),(.092,.119,.258,"ivory"),
                     (.2,.267,.256,"cherry"),(.249,.283,.263,"saffron"),
                     (.284,.355,.264,"navy"),(.31,.331,.266,"steel"),
                     (.35,.38,.254,"ink"),(.41,.45,.269,"petrol")]:
        revolve(detail,c,u,v,w,[(a-.004,r-.024),(a,r),(b,r),(b+.004,r-.02)],tone)
    for i in range(36):
        d=i*tau/36
        axis=ring(u,v,d)
        detail.tube(c+w*.059+axis*.253,c+w*.245+axis*.254,.0045,"mahogany",5)
        for t in [.141,.224]:
            detail.tube(c+w*t+axis*.258,c+w*t+ring(u,v,d+.086)*.258,.004,"ivory",5)
    plate=Part("Hardware","Sunburst patch • double row piping")
    u2=ring(u,v,.17)
    n=w.cross(u2)
    v2=-w
    core=c+w*.63+n*.272
    plate.tube(core-n*.065,core,.184,"black",40)
    plate.band(core+n*.001,.149,.177,"saffron",40,u=u2,v=v2)
    plate.band(core+n*.002,.128,.139,"lining",40,u=u2,v=v2)
    for i in range(30):
        t=tau*i/30
        plate.band(core+n*.003,.156,.17,"apricot" if i%3 else "biscuit",2,t,.086,u2,v2)
    paw(plate,core+n*.007,.119,"ivory",u2,v2)
    buckle=Part("Hardware","Double keeper • riveted brass")
    face=ring(u,v,2.72)
    right=face.cross(w)
    base=c+face*.264+w*.152
    for side in [-1,1]:
        for r1,r2 in [(-.091,.091)]:
            axis=base+right*(side*.087)
            buckle.tube(axis+w*r1,axis+w*r2,.014,"saffron",7)
            axis=base+w*(side*.088)
            buckle.tube(axis+right*r1,axis+right*r2,.014,"peach",7)
        bolt=base+right*side*.135-face*.032
        ball(buckle,bolt,(.017,.017,.017),"peach",8,4)
    buckle.tube(base-right*.08,base+right*.03,.009,"ivory",7)


def lock(p,c,q,rad,hue,rng):
    # Three-dimensional hooked curls, not textured alpha ribbons.
    normal=q.normalized()
    x=normal.cross(X if abs(normal.dot(X))<.84 else Z).normalized()
    y=normal.cross(x)
    t=rng.random()*tau
    a=x*cos(t)+y*sin(t)
    b=normal.cross(a)
    r=rad
    roll=rng.uniform(-.45,.45)
    pts=[]
    faces=[]
    segments=7
    for j,(rise,bend,width) in enumerate([(-.63,0,.47),(.05,.06,.78),(.51,.42,.7),
                                          (.78,.87,.46),(.64,1.32,.24),(.36,1.59,.045)]):
        tilt=j*.49
        across=normal*(-sin(tilt))+b*cos(tilt)
        for i in range(segments):
            t=tau*i/segments
            pts.append(c+r*(rise*normal+b*bend+a*roll*bend*bend*.38+
                        width*(a*cos(t)+.88*across*sin(t))))
            if j:
                n=(j-1)*segments
                k=n+i
                l=n+(i+1)%segments
                faces.append((k,l,l+segments,k+segments))
    faces.append(tuple(range(5*segments,6*segments)))
    p.add(pts,faces,hue)


def fleece(c,radii,n,under=False,seed=42):
    rng=Random(seed)
    top=Part("Fleece","Tumbling caramel curls " + str(seed))
    for i in range(n):
        z=1-2*(i+.5)/n
        phase=i*2.39996+rng.uniform(-.17,.17)
        ray=Vector((cos(phase)*(1-z*z)**.5,z,sin(phase)*(1-z*z)**.5))
        if under and ray.y>.4: continue
        place=Vector(c)+Vector([ray[j]*radii[j] for j in range(3)])
        tone=rng.choice(["saffron","peach","honey","apricot","biscuit"] if z>.34 else
                        ["apricot","amber","honey","saffron"] if z>-.3 else
                        ["russet","amber","toffee","apricot"])
        if under:
            tone=rng.choice(["amber","honey","apricot","saffron"])
        lock(top,place,ray,rng.uniform(.026,.046),tone,rng)


def grip():
    p=Part("Fleece","Right forepaw • foundation")
    c=Vector((-.004,-.288,.246))
    ball(p,c,(.255,.234,.205),"toffee",20,10)
    fleece(c,(.253,.236,.203),163,seed=223)
    for j in range(3):
        tip=Vector((-.187,-.134-j*.098,.148+.023*j))
        ball(p,tip,(.102,.074,.138),"honey" if j==0 else "apricot")
        fleece(tip,(.095,.062,.128),27,seed=212+j)
    jacket(Vector((.02,-.407,.361)),Vector((.26,-.65,.9)))


def palm():
    hand=Part("Fleece","Cup • metacarpal and heel")
    beans=Part("Pads","Chocolate pads • quatrefoil")
    ball(hand,(0,0,.02),(.274,.147,.29),"honey",22,11)
    fleece((0,0,.04),(.258,.132,.275),118,True,338)
    # Whorls wrap the exposed heel on the camera side.
    for j in [-1,1]:
        ball(beans,(j*.067,.126,.025),(.097,.046,.11),"bean",16,8)
    ball(beans,(0,.142,-.043),(.115,.052,.112),"pad",16,8)
    for i in range(4):
        dx=i-1.5
        x=dx*.143
        y=.076-abs(dx)*.022
        z=-.293+.042*dx**2
        c=Vector((x,y,z))
        ball(hand,c,(.087,.119,.156),"apricot" if i in (0,3) else "peach",16,8)
        fleece(c,(.071,.101,.136),22,True,863+i)
        ball(beans,c+Y*.103,(.061,.034,.084),"pad",12,6)
        ball(beans,c+Y*.13,(.039,.012,.061),"bean",9,5)
        ball(beans,c+Vector((-.005,.139,-.02)),(.014,.005,.018),"bean_edge",8,4)
    jacket(Vector((0,-.08,.17)),Vector((0,-.67,.76)))


def export(build,folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    for store in [PIVOTS,MATS,SOURCE,BATCHES]:
        store.clear()
    finish("Enamel",.02,.64)
    build()
    name="blue_hour_"+build.__name__
    scene=bpy.context.scene
    scene.unit_settings.system="METRIC"
    group=bpy.data.collections.new(name)
    scene.collection.children.link(group)
    for part in SOURCE: part.assemble(group)
    for obj in group.objects:
        if obj.name.startswith(("Tumbling","Right","Cup","Chocolate","Blue windbreaker")):
            obj.data.shade_smooth()
    bpy.ops.wm.save_as_mainfile(filepath=str(folder/(name+".blend")),compress=True)
    scene.collection.children.unlink(group)
    tris=0
    for (tag,mat),(verts,faces,colors) in BATCHES.items():
        obj=make_mesh(tag,verts,faces,colors,mat,scene.collection)
        if not tag.startswith("Hardware"):
            obj.data.shade_smooth()
        obj.data.calc_loop_triangles()
        assert all(t.area>1e-10 for t in obj.data.loop_triangles)
        tris+=len(obj.data.loop_triangles)
    assert tris<35000 and len(BATCHES)<=5
    bpy.ops.export_scene.gltf(filepath=str(folder/(name+".glb")),export_format="GLB",
        export_yup=True,export_cameras=False,export_lights=False,export_animations=False,
        export_texcoords=False,export_tangents=False,export_normals=True)
    print("HERO",name,len(SOURCE),len(BATCHES),tris)


if __name__=="__main__":
    dst=Path(sys.argv[sys.argv.index("--")+1]).resolve()
    dst.mkdir(exist_ok=True,parents=True)
    for build in (grip,palm):
        export(build,dst)
