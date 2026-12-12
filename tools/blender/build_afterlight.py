"""Blender -b --factory-startup --disable-autoexec -P tools/blender/build_afterlight.py -- output_directory [kit ...].
Metres in Godot space, visual geometry only. Edit each assembly individually
in the source or change its recipe below, then consolidate by finish for GLB.
"""
from math import cos, sin, tau, pi
from pathlib import Path
from random import Random
import sys
import bpy
from mathutils import Vector
sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from build_salmon_raincheck_facility import (Part,finish,make_mesh,paw,X,Y,Z,
    PALETTE,PIVOTS,SOURCE,BATCHES,MATS)
PALETTE.update(spruce="125651", lake="168686",mint="75cdc0",navy="132237",
    cherry="bc3328",scarlet="e14c2f",chrome="b7ccca", gold="f7bd51",
    paper="fff0c9", chalk="e1e7de",orange="d55b22", slate="36475a",
    lilac="96a9c6",concrete="746b64",deep="081620",walnut="573a34",
    wine="912632", badge="de8744",buff="d4a760",mist="62788a",
    smoke="414d65",snow="f6fafc",sun="f6db70",foam="c2eff6")
def medallion(t,c,r,u=X,v=Y):
    c=Vector(c)
    n=u.cross(v)
    t.disc(c,r,"deep",24,u,v)
    t.band(c+n*.004,.87*r,r,"gold",24,u=u,v=v)
    t.band(c+n*.007,.79*r,.821*r,"badge",24,u=u,v=v)
    paw(t,c+n*.011,.82*r,"paper",u,v)


def pressure():
    # Stepped shutters move with the actual door. Herringbone stops point
    # inward at a paw seal and mechanical key. No new collision shapes.
    p=Part("Pressure","Armored backplane")
    p.box((0,0,0),(7.99,3.98,.515),"navy")
    for i in range(13):
        y=(i-6)*.292
        p.box((0,y,.265),(7.95,.26,.05),"iron" if i%2 else "slate")
        p.box((0,y+.119,.295),(7.95,.015,.012),"mist")
    for s in (-1,1):
        q=Part("Pressure","Fly leaf "+str(s))
        for x in [.125,3.03,3.67]:
            q.box((s*x,0,.315),(.17,3.98,.11),"shadow")
            q.box((s*(x-.044),0,.374),(.016,3.96,.022),"chrome")
        for y in [-1.22,1.22]:
            q.box((s*1.64,y,.329),(2.83,.24,.092),"spruce")
            q.box((s*1.64,y+.11,.38),(2.83,.023,.02),"mint")
            for x in [.38,.6,2.68,2.88]:
                q.disc((s*x,y,.384),.042,"chrome",8)
        q.box((s*3.365,0,.333),(.405,3.92,.09),"safety")
        for i in range(9):
            y=-1.74+i*.44
            q.panel([(s*x,y+k,.385) for x,k in [(3.16,-.23),(3.56,.01),(3.56,.22),(3.16,-.02)]],"coal",Z)
        q.box((s*1.61,0,.335),(2.66,1.69,.06),"shadow")
        q.box((s*1.61,0,.379),(2.57,1.54,.043),"teal")
        for i in range(4):
            dx=1.24+i*.375
            q.panel([(s*(dx+x),y,.41) for x,y in [(0,0),(.42,.54),(.61,.54),(.19,0),(.61,-.54),(.42,-.54)]],"lamp" if i==0 else "safety",Z)
        for x in [.52,2.57]:
            for y in [-1.63,1.58]:
                q.box((s*x,y,.334),(.48,.3,.15),"edge")
                q.box((s*x,y,.415),(.32,.12,.046),"ink")
        q.box((s*3.82,0,.312),(.15,2.87,.095),"ink")
        q.box((s*3.82,0,.363),(.076,2.65,.02),"ice")
    p.tube((0,0,.296),(0,0,.449),1.01,"shadow",32)
    medallion(p,(0,0,.452),.925)
    p.box((0,-1.87,.337),(7.92,.2,.125),"rubber")
    p.box((0,-1.745,.34),(7.92,.046,.13),"orange")


def contact():
    p=Part("Contact","Inspection terminal")
    p.box((0,0,0),(.688,.96,.242),"navy")
    for s in (-1,1):
        p.box((s*.298,0,0),(.094,.98,.30),"gold")
        for y in [-.37,.37]:
            p.box((s*.305,y,0),(.106,.095,.32),"brass")
        for side in [-1,1]:
            p.box((s*.298,side*.37,s*.169),(.044,.047,.04),"paper")
        medallion(p,(0,.146,s*.128),.203,X*s,Y)
        p.box((0,-.237,s*.13),(.30,.26,.16),"iron")
        p.box((0,-.237,s*.22),(.235,.156,.032),"deep")
        p.tube((0,-.241,s*.234),(0,-.192,s*.313),.046,"chrome",12)
        p.box((0,-.192,s*.315),(.23,.09,.081),"scarlet")
    p.box((0,.46,0),(.51,.079,.265),"shadow")


def notice():
    p=Part("Notice","Enamel notice rim")
    for s in (-1,1):
        p.box((s*1.974,0,.082),(.054,1.82,.042),"spruce")
        p.box((0,s*.87,.082),(3.96,.069,.042),"spruce")
        p.box((0,s*.789,.083),(3.79,.018,.022),"spruce")
        p.box((s*1.45,-1.185,-.117),(.105,.77,.135),"iron")
        p.box((s*1.45,-1.203,-.041),(.021,.75,.02),"chrome")
        for u in [-1,1]:
            p.disc((s*1.869,u*.696,.088),.053,"iron",12)
            p.disc((s*1.869,u*.696,.09),.03,"chrome",8)
    p.box((0,.642,.084),(2.86,.137,.013),"spruce")
    p.box((0,-.655,.084),(1.48,.091,.01),"spruce")
    for s in (-1,1):
        for i in range(4):
            x=s*(.92+i*.12)
            p.panel([(x,-.58,.102),(x+s*.075,-.58,.102),(x,-.71,.102),(x-s*.075,-.71,.102)],"safety",Z)


def park():
    rng=Random(113)
    for s in [-1,1]:
        # Rails, cedar sleepers, field adverts and warming benches.
        p=Part("Stands","Touchline cap "+str(s))
        for y,h,c in [(.13,.2,"teal"),(2.05,.22,"jade"),(2.21,.062,"wool"),(3.92,.18,"cedar"),(4.064,.094,"oak")]:
            p.box((s*12.67,y,0),(.18,h,35.92),c)
        for i in range(10):
            z=17.79-3.96*i
            p.box((s*12.61,2,z),(.24,4.13,.15),"hood")
            p.box((s*12.47,2,z),(.04,4.13,.05),"edge")
            for y in [1.86,3.66]:
                p.box((s*12.525,y,z),(.266,.14,.235),"safety")
            if i==9:continue
            front=-s*X
            u=Z*s
            wall=Vector((s*12.646,3.06,z-1.98))
            p.box(wall,(.086,1.39,3.72),["teal","wine","navy"][i%3])
            medallion(p,wall+front*.053,.565,u,Y)
            for d in [-1,1]:
                for j in range(3):
                    p.box(wall+front*.051+u*d*(1.13-j*.07)+Y*(.195-j*.195),(.025,.057,.99-j*.14),"wool")
        # Floodlight towers and their wiring.
        for j,z in enumerate([-17.4,12.6]):
            q=Part("Stands","Park floods %d %d"%(s,j))
            c=Vector((s*(10.7 if j==0 else 11.4),9.31 if j==0 else 8.03,z))
            for dx in [-.26,.26]:
                q.tube(c+X*dx-Y*(c.y-.3),c+X*dx,.067,"iron",8)
            for i in range(9):
                q.beam(c-Y*(i+.43)-X*.25,c-Y*(i+1.38)+X*.25,.055,.055,"edge")
            q.box(c,(2.46,1.22,.20),"deep")
            for k in range(5):
                for y in [-.244,.244]:
                    center=c+X*((k-2)*.46)+Y*y
                    q.box(center+Z*.12,(.397,.4,.1),"edge")
                    q.disc(center+Z*.18,.168,"lamp",10)
                    q.disc(center-Z*.12,.148,"ice",10,-X,Y)
        # Glazed press box with awning and a full bank of seats.
        for i,z in enumerate([-14,-10,-6,-2]):
            t=Part("Stands","Seat bay "+str(s)+str(i))
            if s==-1:
                for y in [4.31,5.02,5.73]:
                    xx=s*(14.3+(y-4.31)*1.5)
                    t.box((xx,y-.18,z),(1,.24,3.9),"iron")
                    for seat in range(6):
                        zz=z-1.62+seat*.64
                        hue=rng.choice(["jade","spruce","teal","safety","brick"])
                        t.box((xx,y,zz),(.53,.12,.548),hue)
                        t.box((xx-.245,y+.251,zz),(.138,.54,.548),hue)
                t.tube((-13.42,4.03,z-2),(-13.42,5.16,z-2),.047,"edge")
                t.tube((-13.42,5.15,z-2),(-13.42,5.15,z+2),.043,"edge")
            else:
                for k in range(6):
                    t.box((13.25,4.83,z-1.6+k*.63),(.055,.59,.51),"teal" if (k+i)%3 else "safety")
                t.box((13.016,5.33,z),(.16,.1,3.98),"lamp")
    # Timber gable wings, copper downspouts and cedar shakes.
    for s in [-1,1]:
        p=Part("Stands","Gable gutters "+str(s))
        for i in range(3):
            p.box((s*(4.98+i*1.1),2.52,-18.79),(.89,1.52,.084),"navy")
            for j in range(2):
                for k in range(3):
                    p.box((s*(4.77+i*1.1+j*.421),2.08+.45*k,-18.74),(.356,.374,.04),"lamp" if (i+j+k)%5 else "safety")
        p.box((s*5.91,1.57,-18.73),(3.58,.19,.29),"cedar")
        p.tube((s*7.63,.21,-18.82),(s*7.63,4.79,-18.82),.085,"brass")
        for y in [.32,2.56,4.6]:
            p.tube((s*7.63,y,-18.82),(s*7.63,y+.13,-18.82),.127,"edge")


def hearing():
    for s in [-1,1]:
        for i in range(6):
            c=Vector((s*17.59,0,-129.5-i*6.42))
            t=Part("Hearing","Clerk gallery %d %d"%(s,i))
            for y,h,hue in [(.24,.38,"ink"),(1.4,.1,"safety"),(3.9,.32,"iron"),(4.13,.11,"brass"),(7.25,.6,"teal"),(7.56,.18,"oak")]:
                t.box(c+Y*y,(.18,h,6.39),hue)
            t.box(c+Y*5.73,(.18,2.89,6.37),"deep")
            for col in range(7):
                center=c+Y*5.76+Z*((col-3)*.862)
                t.box(center-X*s*.087,(.17,1.95,.77),"glass")
                for row in range(3):
                    t.box(center-X*s*.182+Y*((row-1)*.60),(.042,.54,.69),["lamp","teal","brass","teal","glass","safety"][(i*9+col**2+row+col*3)%6])
            for y in [.27,1.74,3.78,4.63,6.93]:
                t.box(c+Z*2.96+Y*y-X*s*.11,(.48,.18,.72),"safety")
            t.box(c+Z*2.96+Y*3.65-X*s*.14,(.43,7.32,.52),"ink")
            t.box(c+Z*2.96+Y*5.81-X*s*.36,(.056,1.06,.17),"ice")
            t.box(c+Y*7.78,(1.08,.23,6.42),"ink")
            if i%2==0:
                continue
            normal=-X*s
            u=Z*s
            wall=c+Y*4.96+normal*.32
            t.box(wall,(.08,4.63,2.08),"brick" if s==1 else "teal")
            medallion(t,wall+normal*.046,.854,u,Y)
            for d in [-1,1]:
                t.box(wall+normal*.046+u*d*.875,(.02,4.59,.045),"gold")
            for y in [-1.36,1.38]:
                t.box(wall+normal*.046+Y*y,(.022,.075,1.43),"gold")
        t=Part("Hearing","Lighting cage "+str(s))
        for z in [-137,-157]:
            center=Vector((s*14.68,10.3,z))
            for k in [-1,1]:
                t.tube(center+X*k*.48-Y*4.45,center+X*k*.48,.13,"slate")
                t.beam(center+X*k*.48-Y*3.8,center-X*k*.48-Y*1.74,.13,.12,"safety")
            t.box(center,(3.7,1.96,.26),"navy")
            for i in range(6):
                for j in range(3):
                    spot=center+X*((i-2.5)*.58)+Y*((j-1)*.60)
                    t.disc(spot+Z*.141,.228,"ice",10)
                    t.disc(spot-Z*.141,.23,"lamp",10,-X,Y)
        for z in [-140,-156]:
            p=Part("Hearing","Padded cover %d %d"%(s,z))
            a=Vector((s*10,1,z))
            for side in [-1,1]:
                for k in [-1,1]:
                    p.box(a+Vector((side*1.43,0,k*1.43)),(.213,1.98,.21),"safety")
                    p.box(a+Vector((side*1.45,0,k*1.45)),(.21,.914,.21),"slate")
                for y in [-.84,.84]:
                    p.box(a+X*side*1.507+Y*y,(.062,.096,2.98),"iron")
                    p.box(a+Z*side*1.507+Y*y,(2.98,.096,.062),"iron")
                medallion(p,a+Z*side*1.507,.51,X*side,Y)
    # Vault cupola visible above the gantry.
    t=Part("Hearing","Appeals rotunda")
    t.tube((0,2,-172),(0,9,-172),5,"teal",24)
    for y,r,c in [(7.52,5.36,"brass"),(8.98,5.42,"safety"),(9.16,5.66,"ink"),(10.5,4.0,"gold")]:
        t.tube((0,y,-172),(0,y+.18,-172),r,c,24)
    for i in range(16):
        x,z=cos(i*pi/8)*5,sin(i*pi/8)*5
        t.tube((x,5.25,z-172),(x,9.09,z-172),.13,"brass",8)
        t.tube((x,7.81,z-172),(x,8.68,z-172),.161,"lamp",8)
    for i in range(5):
        t.tube((0,9.27+i*.41,-172),(0,9.698+i*.41,-172),5-.83*i,"slate",24)
    medallion(t,(0,9.03,-166.3),1.72)


def tuft(p,c,axes,hue,rings=5,steps=9):
    # Named low-poly curls with softer highlight at top, dark recess below.
    pts=[Vector(c)-Y*axes[1]]
    for i in range(1,rings):
        phi=pi*i/rings
        for j in range(steps):
            theta=tau*j/steps
            pts.append(Vector(c)+Vector((axes[0]*sin(phi)*cos(theta),-axes[1]*cos(phi),axes[2]*sin(phi)*sin(theta))))
    pts.append(Vector(c)+Y*axes[1])
    faces=[]
    for j in range(steps):
        a=j+1
        b=(j+1)%steps+1
        faces.append((0,a,b))
        for i in range(1,rings-1):
            faces.append((a,a+steps,b+steps,b))
            a+=steps
            b+=steps
        faces.append((a,len(pts)-1,b))
    p.add(pts,faces,hue)


def forepaw():
    rng=Random(20261211)
    p=Part("Forepaw","Windblown caramel curls")
    tuft(p,(0,-.309,.245),(.253,.215,.204),"cedar",8,14)
    # Separate outer coat and short curls, distributed over the upper pad.
    coat=["gold","badge","oak","buff","wool","badge","oak"]
    for i in range(85):
        theta=rng.uniform(-.3,3.52)
        phi=rng.uniform(-1.2,1.17)
        x=.221*cos(theta)*cos(phi)
        y=.196*sin(phi)
        z=.193*sin(theta)*cos(phi)
        r=rng.uniform(.035,.064)
        hue=rng.choice(coat[:5] if y>.045 else ["oak","cedar","badge","oak"])
        tuft(p,(x,-.31+y,.25+z),(r,r*.95,r*1.22),hue,4,6)
    for j in range(3):
        c=Vector((-.166,-.14-j*.094,.147+.02*j))
        tuft(p,c,(.091,.069,.133),"oak")
        for k in range(6):
            a=k*.5
            tuft(p,c+Vector((-.082*sin(a),.038,.102*cos(a))),(.036,.038,.044),rng.choice(coat),4,7)
    # Jacket rounds toward the camera. Two piping seams and a stitched patch.
    t=Part("Forepaw","Aviator jacket and piping")
    origin=Vector((.018,-.401,.337))
    w=Vector((.27,-.64,.88)).normalized()
    for z1,z2,r,key in [(0,.962,.235,"navy"),(.03,.27,.251,"walnut"),
                     (.035,.061,.26,"gold"),(.078,.098,.255,"brass"),
                     (.224,.247,.257,"gold"),(.27,.321,.258,"ink"),
                     (.425,.451,.245,"iron"),(.47,.49,.246,"shadow")]:
        t.tube(origin+w*z1,origin+w*z2,r,key,20)
    u=Vector((.9,.26,-.06))
    u=(u-w*u.dot(w)).normalized()
    v=w.cross(u)
    for i in range(20):
        f=i*tau/20
        edge=u*cos(f)+v*sin(f)
        t.tube(origin+edge*.252+w*.113,origin+edge*.252+w*.193,.009,"wool",6)
    medallion(t,origin+w*.365+v*.262,.133,u,-w)


def mountain(part,base,w,h,depth,colors,seed):
    """A tilted strata fan. Split the leeward ribs into shadow and snow faces."""
    rand=Random(seed)
    n=24
    strata=[[Vector(base)+Vector((w*.072,h,0))]*n]
    for i in range(1,6):
        row=[]
        for j in range(n):
            u=tau*j/n
            r=(i/5)**1.27*rand.uniform(.81,1.19)
            y=1-i*.209+rand.uniform(-.058,.058)
            row.append(Vector(base)+Vector((w*(cos(u)*r+y*.072),y*h,depth*sin(u)*r)))
        strata.append(row)
        up=strata[-2]
        for j in range(n):
            a,b,c,d=up[j-1],up[j],row[j],row[j-1]
            hue=colors[int(i>2)*2+(j%2)]
            part.add([a,c,d],[(0,1,2)],hue)
            if i>1:
                part.add([a,b,c],[(0,1,2)],rand.choice(colors[:2] if i<4 else colors))


def highland():
    # The continuous Palmer sky now provides the far summit.
    for s in [-1,1]:
        for j in range(7):
            q=Part("Hood","Andesite spur %d %d"%(s,j))
            mountain(q,(s*(35+7*(j%3)),-2,20-38*j),16,16+j%4*4,33,["chalk","lilac","slate","mist"],30+j*7+s)
            mountain(q,(s*(50+12*j),-3,-221),31,32+(j%3)*9,27,["snow","chalk","mist","smoke"],290+j*5+s)
    for s in [-1,1]:
        q=Part("Lodge","Snow apron "+str(s))
        q.panel([(-5,8.72,-70),(-5,8.72,-88),(-5+7*s,5.1,-88),(-5+7*s,5.1,-70)],"snow",Y)
        q.extrusion([(-5,8.7,-71.95),(-5+6.92*s,5,-71.95),(-5,5,-71.95)],-Z*14.1,"cedar")
        for z in [-71.7,-86.32]:
            q.beam((-5,8.62,z),(-5+s*6.98,5.01,z),.44,.31,"walnut")
            for k in range(4):
                q.box((-5+s*(.59+1.12*k),5.92,z),(.897,1.24-.247*k,.088),"lamp")
        for k in range(11):
            z=-71.04-1.6*k
            q.beam((-5,8.71,z),(-5+s*6.99,5.11,z),.132,.13,"chalk")
    p=Part("Lodge","Hearth and arcade")
    for x in [-10,-7.5,-5,-2.5,0]:
        p.box((x,2.61,-71.7),(2.12,2.73,.14),"walnut")
        p.box((x,2.95,-71.58),(1.72,1.61,.08),"lamp")
        for y in [2.11,2.81,3.79]:
            p.box((x,y,-71.48),(1.91,.083,.15),"cedar")
        p.box((x,2.93,-71.46),(.087,1.66,.16),"cedar")
    p.box((-6.47,7.88,-77),(1.3,4.7,1.42),"concrete")
    p.box((-6.47,10.32,-77),(1.64,.18,1.66),"walnut")
    p.box((-6.47,10.48,-77),(1.62,.17,1.64),"snow")
    medallion(p,(-5,5.042,-71.29),1.13)
    p.box((0,4.74,-71.51),(3.1,.16,1.2),"snow")
    for z in range(-85,-72,2):
        p.box((1.13,3.82,z),(.16,1.72,1.66),"lamp")
        p.box((1.24,3.82,z),(.11,.11,1.76),"walnut")
        p.box((1.24,3.82,z),(.11,1.76,.119),"walnut")
    # The working lift gallery is fitted at runtime by the alpine kit.
    for j,z in enumerate([-137,-151,-166]):
        p=Part("Lift","Bullwheel "+str(j))
        for x in [-11.8,-8.2]:
            for offset in [-.57,0,.57]:
                p.tube((x-.23,9.07,z+offset),(x+.23,9.07,z+offset),.275,"rubber")
                p.tube((x-.254,9.07,z+offset),(x+.254,9.07,z+offset),.158,"gold")
            p.beam((x,9.07,z),(-10,6.29,z),.17,.17,"orange")
        p.box((-10,9.57,z),(6.1,.32,1.4),"snow")
        p.box((-10,6,z),(.92,.43,.94),"cherry")
    # The boop switch and animated powder pups belong to the alpine kit.


def orbit():
    for s in [-1,1]:
        for i in range(11):
            z=14-i*19
            p=Part("Horizon","Breccia upland %d %d"%(s,i))
            mountain(p,(s*(28+6*(i%2)),-2,z),12,11+(i*5%9),17,["mist","smoke","navy","slate"],94+i*7+s)
        for i in range(5):
            x=s*11.42
            z=-40*i
            t=Part("Orbit","Service rail %d %d"%(s,i))
            t.box((x,.61,z),(.24,.19,39.88),"chrome")
            t.box((x,.43,z),(.19,.043,39.87),"ice")
            for j in range(6):
                c=Vector((x,0,z+16-j*6.55))
                t.box(c+Y*.59,(.39,1.18,.43),"slate")
                t.box(c+Y*1.2,(.44,.06,.48),"ice")
                if j%2==0:
                    t.box(c+Y*1.64,(.27,2.51,.24),"mist")
                    t.box(c+Y*3,(.35,.31,.35),"brass")
                    t.box(c+Y*3.18,(.48,.096,.48),"lamp")
    for i,z in enumerate([-14,-27,-35,-47,-55,-103,-135,-147]):
        t=Part("Orbit","Pressurized rib "+str(i))
        for s in [-1,1]:
            t.box((s*9.8,2.61,z),(.88,5.24,.95),"mist")
            t.box((s*9.8,2.61,z+.48),(.55,3.66,.09),"deep")
            t.box((s*9.8,2.66,z+.534),(.164,2.56,.07),"ice")
            t.beam((s*9.8,4.77,z),(s*7.36,7.52,z),.94,.74,"chalk")
            t.beam((s*9.8,4.72,z+.49),(s*7.36,7.45,z+.49),.15,.19,"safety")
            t.box((s*8.51,7.54,z),(4.21,.71,1.03),"slate")
        t.box((0,7.57,z),(14.24,.53,.88),"mist")
        t.box((0,7.25,z),(7.86,.14,.52),"ice")
        if i in [0,3,6]:
            medallion(t,(0,7.56,z+.56),1.3)
    for side in [-1,1]:
        t=Part("Orbit","Thermal banks "+str(side))
        for z in [-116,-131]:
            c=Vector((side*8.88,.14,z))
            t.tube(c,c+Y*4.55,.14,"chrome")
            for i in range(6):
                t.box(c+Y*4+Z*(i-2.5)*1.1,(.16,2.6,1.06),"navy")
                for k in [-1,0,1]:
                    t.box(c+X*.11*-side+Y*(4+k*.83)+Z*(i-2.5)*1.1,(.048,.69,.91),"glass")
        for z in [-155,-165,-175]:
            n=Vector((side*10,0,z))
            t.tube(n,n+Y*4.45,.914,"slate",8)
            t.tube(n+Y*4.04,n+Y*4.29,.971,"ice",8)
            t.tube(n+Y*4.49,n+Y*5.92,.561,"gold",8)
    t=Part("Orbit","Transmission tower")
    t.tube((0,0,-188),(0,19,-188),2.74,"slate",8)
    for h in [6,9,12,17]:
        t.tube((0,h,-188),(0,h+.35,-188),3.18,"ice",12)
    for i in range(5):
        mountain(t,(-33+17*i,-2,-200),13,11+i%2*9,12,["mist","smoke","navy","slate"],45+i)


def lights(t,center,span,s,rows,cols,style):
    c=Vector(center)
    dx=span/cols
    for i in range(cols):
        for j in range(rows):
            tint=style[(i*31+j*19+i*j)%len(style)]
            t.box(c+Z*dx*(i-(cols-1)*.5)+j*Y*2.12,(.07,1.18,dx*.72),tint)
    for j in range(rows):
        t.box(c+(j*2.12-.78)*Y,(.23,.137,span),"chrome" if s==1 else "jade")


def string_lights(t,a,b,sag,bays,festive=False):
    a,b=Vector(a),Vector(b)
    tip=a
    # Slack is held between the two fixings, independent of unequal heights.
    for j in range(1,bays+1):
        u=j/bays
        mount=a.lerp(b,u)-Y*(sag*4*u*(1-u))
        t.beam(tip,mount,.036,.036,"navy")
        tip=mount
        if j==bays:continue
        if festive:
            tone=["jade","paper","cherry","gold","teal"][j%5]
            t.extrusion([mount-X*.298,mount+X*.298,mount+X*.12-Y*.76],Z*.022,tone)
            t.beam(mount-X*.231-Y*.14,mount+X*.23-Y*.14,.028,.045,"paper")
        else:
            t.box(mount-Y*.062,(.117,.115,.117),"brass")
            t.tube(mount-Y*.13,mount-Y*.303,.095,"lamp" if j%4 else "ice",6)


def night_market():
    for i,z in enumerate([6.,-3.,-12.,-30.,-44.]):
        row=Part("Downtown","Light net %d"%i)
        begin=(-5.2,6.19+(i%3)*.47,z)
        end=(5.2 if i<3 else 9.2,6.97-(i%3)*.61,z-3)
        string_lights(row,begin,end,.87,14)
        for k in [-1,1]:
            post=Vector(begin if k<0 else end)
            row.box(post,(.28,.57,.27),"iron")
            row.tube(post-X*k*.15,post-X*k*.24,.128,"brass",8)
    for s in [-1,1]:
        for j,z in enumerate([8,1,-6,-13]):
            z-=1.5 if s>0 else 0
            h=[9,12,14,8][(j+s)%4]
            t=Part("Downtown","Gastown cornice %d %d"%(s,j))
            for x,y,depth,breadth,color in [(5.14,.28,.29,.56,"slate"),(5.01,.58,.31,.084,"brass"),
                (5.0,3.49,.55,.113,"buff"),(5.12,3.64,.36,.14,"brick"),
                (5.18,h-.49,.31,.18,"wool"),(5.09,h,.54,.33,"navy"),(5.01,h+.192,.77,.077,"gold")]:
                t.box((s*x,y,z),(depth,breadth,6.947),color)
            for k in range(-3,4):
                t.box((s*5.12,h-.636,z+k*.93),(.37,.28,.27),"brass")
            for k in [-1,1]:
                zz=z+k*3.31
                t.box((s*5.11,.5*h,zz),(.46,h,.27),"walnut")
                t.box((s*4.866,.5*h,zz),(.06,h,.089),"buff")
                for y in [1.07,3.86,h-.73]:
                    t.box((s*5.087,y,zz),(.57,.164,.41),"oak")
            # Recessed transoms, louvres, alternating bay windows.
            for k in range(4):
                zz=z+(k-1.5)*(6.61/4)
                t.box((s*5.152,1.82,zz),(.17,1.27,.063),"navy")
                t.box((s*5.117,2.09,zz),(.115,.048,1.21),"iron")
                t.box((s*5.137,2.46,zz),(.23,.102,1.33),"brass")
                t.box((s*5.08,.891,zz),(.31,.47,1.38),"spruce")
                t.box((s*4.91,.88,zz),(.068,.288,1.188),"teal")
                for r in range(1,int(h/2.12)):
                    y=1.83+2.12*r
                    t.box((s*5.128,y,zz),(.096,1.222,.059),"iron")
                    t.box((s*5.112,y+.28,zz),(.12,.047,1.234),"walnut")
                    if (r+k+j)%2:
                        t.box((s*5.082,y-.61,zz),(.39,.126,1.34),"concrete")
            # Bracket lanterns cast the alternating amber pools.
            for offset in [-1,1]:
                zz=z+offset*2.71
                c=Vector((s*4.39,2.963,zz))
                t.beam(c,c+X*s*.88,.07,.098,"coal")
                t.beam(c+X*s*.81-Y*.364,c+X*s*.27,.052,.03,"brass")
                t.tube(c-Y*.18,c-Y*.556,.144,"lamp",8)
                t.tube(c-Y*.11,c-Y*.208,.234,"brass",8)
                t.tube(c-Y*.56,c-Y*.628,.175,"iron",8)
            t.box((s*5.48,h+.42,z),(.64,.85,5.6),"ink")
            for x in [4.5,8.25]:
                t.box((s*x,h+.91,z-2),(.29,2.24,.32),"walnut")
                t.box((s*x,h+2.07,z-2),(.47,.13,.48),"brass")
        for j,z in enumerate([-65,-74,-83,-93,-110]):
            t=Part("Waterfront","Globe lantern %d %d"%(j,s))
            foot=Vector((s*(14.34 if j<4 else 10.6),0,z))
            t.tube(foot,foot+Y*5.49,.092,"navy",9)
            t.tube(foot,foot+Y*.87,.22,"iron",9)
            t.tube(foot+Y*.89,foot+Y*.97,.178,"gold",9)
            tip=foot+Y*5.14-X*s*1.15
            t.beam(foot+Y*5.12,tip,.13,.142,"iron")
            t.beam(foot+Y*4.0,tip+X*s*.19,.103,.112,"brass")
            t.tube(tip-Y*.49,tip,.26,"lamp",10)
            t.tube(tip+Y*.061,tip-Y*.104,.37,"ink",10)
            t.tube(tip-Y*.49,tip-Y*.553,.31,"brass",10)
        for j in range(14):
            t=Part("Waterfront","Lit tower %d %d"%(s,j))
            rng=Random(630+j*5+s)
            x=s*(43+rng.uniform(0,12))
            z=-59-j*11.78
            h=rng.randint(3,11)
            t.box((x,h*1.68,z),(8,h*3.36,9.8),rng.choice(["navy","slate","hood"]))
            t.box((x,h*3.36+.7,z),(6,1.38,6),"iron")
            t.box((x,h*3.36+1.47,z),(6.2,.12,6.18),"ice" if j%3==0 else "brick")
            for level in range(h):
                d=1.62+level*3.36
                for k in range(4):
                    zz=z+2.29*(k-1.5)
                    glass=rng.choice(["ice","glass","lake","ink","navy","lamp","iron"])
                    t.panel([(x-s*4.022,d+a,zz+b) for a,b in [(-.77,-.82),(.77,-.82),(.77,.82),(-.77,.82)]],glass,-s*X)
                    t.panel([(x+2.0*(k-1.5)+b,d+a,z+4.928) for a,b in [(-.77,-.7),(.77,-.7),(.77,.7),(-.77,.7)]],glass,Z)
    # Catenary street names are drawn separately by Godot with the game's own lettering.


def midway():
    """Fourteen individual counter fronts, merged by finish at the pier."""
    for side in (-1,1):
        n=-X*side
        u=Z*side
        for bay in range(7):
            z=21.-bay*4.65
            t=Part("Midway","Cabinet %s %02d"%("Pacific" if side<0 else "Channel",bay))
            c=Vector((6.51*side,.983,z))
            tint=["lake","cherry","teal","brick","teal","wine","navy"][(bay+side)%7]
            fruit=["scarlet","jade","sun","cherry","orange","mint","buff"]
            # Timber bar, brass edge, red footrest and recessed lamp boxes.
            t.box(c,(.34,.091,4.35),"cedar")
            t.box(c+n*.164,(.037,.09,4.38),"brass")
            t.box(c+n*.185+Y*.022,(.018,.018,4.36),"paper")
            t.box(c-Y*.739,(.068,.07,4.08),"walnut")
            t.box(c-Y*.722+n*.034,(.022,.027,4.08),"gold")
            t.box(c-Y*.481-n*.103,(.104,.38,1.44),"navy")
            for k in [-1,1]:
                t.box(c-Y*.481-n*.038+u*k*.466,(.039,.035,.4),"buff")
                t.box(c+u*1.665*k+Y*1.26,(.17,.58,.065),"brass")
                t.box(c+u*1.665*k+Y*1.324+n*.06,(.088,.31,.132),"lamp")
                t.beam(c+u*1.82*k+Y*1.636,c+u*1.25*k+Y*1.001,.084,.066,"oak")
            medallion(t,c-n*.037-Y*.481,.213,u,Y)
            # Inset fan canopy over a row of cloth scallops. Each gore has a
            # sunlit cream underside and a slightly darker radius at the edge.
            for j in range(11):
                a=c+Y*1.78+n*.585+u*((j-5)*.406)
                b=a+Y*.477-n*1.011
                stripe=tint if j%2 else "paper"
                t.panel([a-u*.203,a+u*.203,b+u*.203,b-u*.203],stripe,Y)
                t.panel([a-u*.203,a+u*.203,b+u*.203,b-u*.203],"wool",-Y)
                edge=[a+u*.202*cos(k*pi/6)-Y*(.084+.136*sin(k*pi/6)) for k in range(7)]
                t.panel([a+u*.202]+edge+[a-u*.202],stripe,n)
                t.panel([a+u*.202]+edge+[a-u*.202],"wool",-n)
                if not j%2:
                    t.disc(a+n*.008-Y*.121,.042,"gold",6,u,Y)
            # The shutter behind each display remains visible between goods.
            t.box(c+Y*.812-n*.15,(.09,1.446,3.29),"deep")
            for k in range(4):
                t.box(c+Y*(.235+.224*k)-n*.09,(.016,.022,3.13),"slate")
            kind=(bay+(2 if side>0 else 0))%4
            if kind==0:
                # Lacquered rental boards with contrasting stringers and crests.
                for j in range(4):
                    a=c+u*(j-1.5)*.716+Y*.817
                    lean=(Y-u*.153).normalized()
                    across=lean.cross(n)
                    outline=[a+across*.229*cos(k*tau/16)+lean*.78*sin(k*tau/16) for k in range(16)]
                    t.extrusion(outline,n*.071,fruit[(j+bay)%7])
                    t.panel([a+n*.074+lean*d+across*w for d,w in [(-.743,-.026),(.743,-.026),(.743,.026),(-.743,.026)]],"paper",n)
                    t.disc(a+n*.075+lean*.338,.157,"navy",10,u,Y)
                    t.disc(a+n*.079+lean*.338,.088,"lamp",10,u,Y)
            elif kind==1:
                # Soda pumps, striped tumblers, tall paper straws.
                for j in range(3):
                    a=c+u*(j-1)*.965
                    t.box(a+Y*.59,(.23,1.067,.681),"chrome")
                    t.box(a+Y*.54+n*.121,(.12,.763,.592),"navy")
                    t.box(a+Y*1.204,(.27,.45,.774),fruit[(j+bay+1)%7])
                    t.disc(a+Y*1.204+n*.141,.181,"paper",10,u,Y)
                    t.disc(a+Y*1.204+n*.144,.121,"lamp",10,u,Y)
                    t.box(a+Y*.856+n*.243,(.19,.12,.136),"brass")
                    cup=a+n*.207+Y*.065
                    for y0,y1,r,color in [(0,.235,.097,"paper"),(.044,.136,.101,tint),(.235,.271,.119,"gold")]:
                        t.tube(cup+Y*y0,cup+Y*y1,r,color,8)
                    t.tube(cup+Y*.268,cup+Y*.449+u*.064,.019,"cherry",6)
            elif kind==2:
                # Ribbon candy in three rows of round glass jars.
                for row in range(3):
                    a=c+Y*(.094+.451*row)
                    t.box(a,(.292,.068,3.124),"oak")
                    t.box(a+n*.156,(.028,.048,3.089),"gold")
                    for j in range(6):
                        b=a+Y*.207+u*((j-2.5)*.49)
                        t.disc(b+n*.127,.181,fruit[(j+row*2+side)%7],9,u,Y)
                        t.disc(b+n*.13+u*.049+Y*.072,.048,"paper",7,u,Y)
                        t.box(b+Y*.161,(.236,.052,.212),"teal")
                        t.box(b+Y*.195,(.229,.023,.192),"gold")
            else:
                # Illuminated prize wheels. The arrow hangs from the lintel.
                for j in [-1,1]:
                    a=c+Y*.732+u*(j*.761)
                    t.disc(a,.666,"wool",24,u,Y)
                    for sector in range(12):
                        t.band(a+n*.018,.21,.61,fruit[(sector+j+bay)%7],2,
                            start=sector*tau/12+.013,sweep=tau/12-.026,u=u,v=Y)
                        ang=(sector+.5)*tau/12
                        t.disc(a+n*.023+(u*cos(ang)+Y*sin(ang))*.52,.042,"lamp",6,u,Y)
                    medallion(t,a+n*.038,.211,u,Y)
                    pin=a+n*.087+Y*.677
                    t.panel([pin-u*.095,pin+u*.095,pin-Y*.237],"navy",n)
                    t.disc(pin+n*.012,.05,"paper",8,u,Y)


def resort():
    for j,z in enumerate([12,4,-5,-15]):
        t=Part("Coast","Boardwalk pennants %d"%j)
        string_lights(t,(-7.42,6.86,z),(7.45,6.14,z-3.27),1.27,19,True)
    for s in [-1,1]:
        for j in range(7):
            z=21-j*4.65
            color=["teal","cherry","spruce","brick","navy"][j%5]
            t=Part("Coast","Arcade %d %d"%(s,j))
            t.box((s*6.67,1.53,z+2.13),(.47,3.12,.45),color)
            t.box((s*6.63,2.62,z+2.13),(.61,.29,.6),"brass")
            t.box((s*6.65,.42,z+2.13),(.58,.84,.52),"teal")
            t.box((s*6.32,2.88,z),(.098,.34,4.61),color)
            t.box((s*6.23,2.73,z),(.131,.071,4.61),"lamp")
            t.box((s*7.04,2.33,z),(.31,.077,4.57),"oak")
            t.box((s*6.98,.49,z),(.51,.79,4.61),color)
            t.box((s*6.91,.92,z),(.71,.11,4.61),"wool")
            for k in range(7):
                zz=z+(k-3)*.579
                t.box((s*6.708,.49,zz),(.052,.53,.51),"jade" if j%2 else "oak")
            for k in [-1,1]:
                t.box((s*6.71,1.74,z+k*1.9),(.209,1.761,.17),"oak")
        for i,z in enumerate([-19,-28,-42,-57,-86,-99,-109]):
            t=Part("Coast","Sun shelter %d %d"%(s,i))
            c=Vector((s*(9.37 if i<3 else 10.52),0,z))
            t.tube(c,c+Y*3.34,.068,"oak",8)
            for j in range(12):
                def rib(k):
                    angle=k*tau/12
                    return c+1.67*(X*cos(angle)+Z*sin(angle))+Y*2.56
                a,b=rib(j),rib(j+1)
                tone="paper" if j%2==0 else ["cherry","jade","gold","teal"][i%4]
                t.panel([c+Y*3.34,a,b],tone,Y)
                t.panel([c+Y*3.34,a,b],"brass",-Y)
                t.panel([a,b,b-Y*.22,a-Y*.22],tone,a-c)
                t.panel([a,b,b-Y*.22,a-Y*.22],tone,c-a)
            t.tube(c+Y*3.3,c+Y*3.58,.042,"gold",8)


def port():
    night_market()
    rng=Random(703)
    for s in [-1,1]:
        for j,z in enumerate([8,1,-6,-13]):
            p=Part("Downtown","Rowhouse %d %d"%(s,j))
            x=s*5.21
            z-=1.5 if s>0 else 0
            h=[9,12,14,8][(j+s)%4]
            p.box((s*8.25,h*.5,z),(5.98,h,6.95),["walnut","brick","teal","slate"][j])
            lights(p,(x,1.83,z),6.61,s,int(h/2.12),4,["lamp","glass","ink","brass","glass","glass"])
            for y in [3.3,h-.25]:
                p.box((s*5.06,y,z),(.81,.174,7.05),"ink")
            p.box((s*4.893,3.201,z),(.15,.083,6.75),"lamp")
            p.tube((s*5.08,0,z+3.04),(s*5.08,h,z+3.04),.085,"iron")
            if j%2:
                p.box((s*4.89,4.86,z),(1.26,2.38,.19),"cherry")
                medallion(p,(s*4.89,4.9,z+.11),.53)
        for i in range(6):
            z=-24-5*i
            t=Part("Downtown","Pizzeria gallery %d %d"%(s,i))
            x=s*(5.32 if s<0 else 9.2)
            t.box((x+s*2.3,3.5,z),(4.56,6.91,4.97),"walnut" if s<0 else "smoke")
            lights(t,(x,1.8,z),4.85,s,3,4,["lamp","brick","glass","lamp","glass"])
            t.box((x,3.18,z),(1.43,.235,5.06),"cherry")
            for k in range(4):
                t.box((x,3.185,z-2+k*1.24),(1.48,.247,.463),"paper")
        for i in range(14):
            n=Part("Waterfront","Far skyline %d %d"%(s,i))
            x=s*rng.uniform(61,88)
            z=-38-i*13.75
            height=rng.uniform(7,42)
            n.box((x,height*.5,z),(9,height,11.34),rng.choice(["mist","slate","teal","ink","iron"]))
            for j in range(3,int(height)-1,4):
                n.box((x-s*4.57,j,z),(.16,.65,7.8),rng.choice(["lamp","ice","glass"]))
            n.tube((x,height,z),(x,height+rng.random()*6,z),.13,"ink")
        t=Part("Waterfront","Shipping cranes "+str(s))
        x=-13 if s==-1 else 12
        for d in [-1,1]:
            t.beam((x+d*2.6,.2,-167),(x,8.94,-167),.38,.27,"orange")
            t.beam((x,13,-167),(x+3+d*4,9.24,-167),.095,.073,"ink")
        t.box((x,11,-167),(.62,4.2,.65),"safety")
        t.box((x,13.27,-167),(.7,.3,.7),"lamp")
        t.box((x,7.7,-166.11),(2.36,1.63,1.58),"orange")
        t.box((x,7.94,-165.26),(2.14,.72,.15),"glass")
        for j in range(13):
            x=s*17.12
            z=-64-j*6.74
            t.tube((x,-1.29,z),(x,1.08,z),.265,"bark")
            t.tube((x,.9,z),(x,1.11,z),.296,"wool")
            t.tube((x,1.14,z),(x,1.26,z),.24,"lamp")
            t.band((x+s*.33,-.04,z),.33,.63,"rubber",16,u=-Z*s,v=Y)
    t=Part("Waterfront","Pierhead rail")
    for j in range(20):
        p=Vector((-65+j*7.0,0,-228))
        h=rng.uniform(7,24)
        t.box(p+Y*h*.5,(6.8,h,10),rng.choice(["smoke","slate","teal"]))
        t.box(p+Y*(h-2)+Z*5.01,(5.62,1,.075),"lamp")


def coast():
    resort()
    rng=Random(47)
    for side in [-1,1]:
        for i,(z,half,length) in enumerate([(8,10,34),(-26,12,32),(-60,13,32),(-94,12,34),(-132,14,36)]):
            t=Part("Coast","Balustrade %d %d"%(side,i))
            x=(half-.3)*side
            t.box((x,.67,z),(.24,.13,length),"chalk" if i<3 else "oak")
            for j in range(10):
                a=z-length*.5+length*j/9
                t.box((x,.58,a),(.24,1.16,.24),"cedar" if i>0 else "slate")
                t.box((x,1.17,a),(.34,.091,.36),"wool")
                if j%3:continue
                t.box((x,1.32,a),(.20,.24,.21),"lamp")
        for z in [14,3,-17,-26,-37,-79,-97,-111]:
            p=Part("Coast","Fan palm %d %d"%(side,z))
            h=rng.uniform(5.8,10.1)
            c=Vector((side*8.36,0,z))
            lean=side*rng.uniform(-.8,1.55)
            for k in range(10):
                def point(f):return c+Y*h*f+X*lean*f*f
                p.tube(point(k*.1),point((k+1)*.1),.21-k*.009,"cedar" if k%2 else "bark",7)
            top=point(1)
            for k in range(13):
                a=k*2.399
                out=X*cos(a)+Z*sin(a)
                u=out.cross(Y)
                limit=rng.uniform(1.83,3.6)
                slope=rng.uniform(.42,2.68)
                for q in range(5):
                    def blade(f):return top+out*limit*f+Y*(f*slope-2.58*f*f)
                    b=blade(q*.2)
                    d=blade((q+1)*.2)
                    w=(.21+.31*sin(q*.77))*(1-q*.101)
                    for s in [-1,1]:
                        fan=[b,d,d+s*u*w+out*.18-Y*.21,b+s*u*w+out*.22-Y*.14]
                        p.panel(fan,rng.choice(["jade","spruce","teal"]),Y)
                        p.panel(fan,["spruce","lake","jade","teal"][(q+k+s)%4],-Y)
        for j in range(7):
            p=Part("Coast","Walkup %d %d"%(j,side))
            x=side*7.2
            z=21-j*4.65
            p.box((x,3,z),(1.71,.25,4.87),"wine" if j%2 else "teal")
            for k in range(5):
                p.box((x,3.01,z-2+k*.917),(1.78,.28,.473),"paper")
            p.box((x,1.48,z),(.25,2.54,4.58),["glass","jade","lake"][j%3])
            for v in [-1.8,0,1.8]:
                p.box((x-side*.142,1.55,z+v),(.11,2.87,.093),"wool")
        for z in [-87,-101]:
            t=Part("Coast","Kiosk roof %d %d"%(side,z))
            t.box((side*10,3.67,z),(4.31,.22,4.91),"cherry" if side>0 else "teal")
            for j in range(7):
                t.box((side*10,3.69,z-2.26+j*.74),(4.38,.24,.33),"paper")
    p=Part("Wheel","Pier gondolas")
    c=Vector((-24,12.8,-66))
    for x in [-7,7]:
        p.beam(c,c+X*x-Y*13.2,.37,.47,"cherry")
    p.band(c,10.35,10.82,"paper",48)
    p.band(c,8.89,9.29,"cherry",48)
    for k in range(16):
        ray=X*cos(k*tau/16)+Y*sin(k*tau/16)
        end=c+ray*10.5
        p.beam(c,end,.097,.097,"chrome",up=Z)
        p.box(end-Y*.82,(1.24,1.13,1.31),["cherry","gold","teal","jade"][k%4])
        p.box(end-Y*.48,(1.26,.37,1.33),"lamp")
    medallion(p,c+Z*.23,2.02)


def cabin(tag,paint,housing):
    p=Part(tag,"Fender and nose")
    p.tube((0,2.1,-1.87),(0,2.1,-2.16),.74,"iron",24)
    p.band((0,2.1,-2.17),.532,.67,"brass",24,u=-X,v=Y)
    for i in range(12):
        a=tau*i/12
        p.disc((.615*cos(a),2.1+.615*sin(a),-2.176),.025,"paper",6,-X,Y)
    p.box((0,1.69,.14),(3.24,1.41,4.1),"navy")
    for s in [-1,1]:
        p.box((1.548*s,1.77,.14),(.44,1.023,4.077),paint)
        p.box((s*1.16,1.36,-1.963),(.675,.17,.121),"lamp")
        p.box((s*1.388,2.319,-1.927),(.394,.224,.184),"iron")
        p.box((s*1.388,2.319,-2.034),(.298,.149,.051),"ice")
        for i in range(5):
            p.box((1.774*s,1.846,.71+i*.264),(.053,.617,.142),"ink")
    p.box((0,2.424,.01),(3.55,.24,4.08),"iron")
    p.box((0,2.612,.018),(3.64,.14,4.042),housing)
    p.box((0,3.083,-.143),(2.616,.951,2.418),paint)
    p.box((0,3.138,-.26),(2.668,.637,2.27),"glass")
    for s in [-1,1]:
        p.box((s*1.308,3.16,-1.371),(.113,.82,.156),"brass")
        p.box((s*.602,3.132,-1.406),(.668,.156,.076),"lamp")
        p.box((s*1.134,3.828,-.68),(.22,.312,.26),"orange")
        p.box((s*1.134,3.991,-.68),(.19,.112,.25),"lamp")
    p.box((0,3.663,-.162),(3,.217,2.79),housing)
    p.box((0,3.144,-1.426),(.078,.631,.111),housing)
    medallion(p,(0,1.873,2.23),.563)
    return p


def powdercat():
    p=cabin("Powdercat","cherry","paper")
    for s in [-1,1]:
        t=Part("Powdercat","Snowshoe track "+str(s))
        x=1.587*s
        for z in [-1.47,-.49,.49,1.47]:
            c=Vector((x,.772,z))
            t.tube(c-X*.486,c+X*.486,.705,"rubber",16)
            t.tube(c-X*.505,c+X*.505,.48,"cherry",14)
            t.tube(c-X*.521,c+X*.521,.199,"gold")
        for j in range(16):
            t.box((x,.095,-1.858+j*.244),(1.051,.134,.19),"iron")
        t.beam((s*1.51,.817,-1.46),(s*.813,.45,-2.28),.144,.142,"gold")
    p.box((0,.587,-2.46),(4.183,1.012,.295),"cherry")
    for i in range(11):
        p.box((-1.99+i*.399,.52,-2.626),(.098,.802,.105),"brass")
    p.box((0,.077,-2.534),(4.21,.142,.29),"chrome")
    p.box((0,1.11,-2.461),(4.187,.14,.41),"snow")


def lunar():
    p=cabin("Leashmaster","chalk","orange")
    for s in [-1,1]:
        x=1.74*s
        for z in [-1.49,0,1.49]:
            c=Vector((x,.682,z))
            p.tube(c-X*.309,c+X*.309,.664,"iron",12)
            p.tube(c-X*.334,c+X*.334,.441,"chalk",12)
            p.tube(c-X*.364,c+X*.364,.22,"gold",10)
            for i in range(12):
                a=tau*i/12
                p.box(c+Y*.602*cos(a)+Z*.602*sin(a),(.697,.114,.174),"slate")
        tracker=Part("Leashmaster","Photovoltaic sail "+str(s))
        tracker.beam((s*1.28,2.08,.076),(s*1.89,3.14,.076),.16,.207,"iron")
        for j in range(3):
            tracker.box((s*1.971,3.234+.296*j,.1),(.573,.31,.18),"chrome")
            for k in [-1,1]:
                tracker.box((s*1.971+.132*k,3.234+.296*j,-.001),(.216,.244,.07),"glass")
    p.tube((0,3.741,-.1),(0,4.141,-.1),.136,"slate")
    p.band((0,4.168,-.1),.332,.411,"ice",22,u=-X,v=Y)
    p.box((0,1.14,-2.125),(2.28,.272,.4),"orange")


def tug():
    p=cabin("Tidebreaker","teal","gold")
    p.extrusion([(-2,.48,-1.64),(-.82,.48,-2.512),(.82,.48,-2.512),(2,.48,-1.64),
                 (2,.48,2.07),(-2,.48,2.07)],Y*.66,"cherry")
    p.tube((0,.09,0),(0,.512,0),1.81,"navy",18)
    p.tube((0,.182,0),(0,.224,0),1.84,"ice",18)
    for s in [-1,1]:
        t=Part("Tidebreaker","Rescue ring "+str(s))
        t.tube((s*1.11,2.57,1.62),(s*1.11,4.046,1.62),.257,"cherry")
        t.tube((s*1.11,3.56,1.62),(s*1.11,3.81,1.62),.276,"paper")
        for z in [-1.31,-.41,.49,1.37]:
            c=Vector((s*2.004,1.051,z))
            t.tube(c-X*.134,c+X*.134,.44,"rubber",18)
            t.tube(c-X*.137,c+X*.137,.24,"iron",18)
            t.tube(c+Y*.121,c+Y*1.44,.043,"wool",7)
        t.band((s*1.275,1.16,-2.104),.207,.349,"orange",20,u=-X,v=Y)
    p.tube((0,3.719,0),(0,4.45,0),.048,"gold")
    p.box((.29,4.26,0),(.579,.31,.024),"cherry")


def flier(tag,pelican):
    t=Part(tag,"Air mail")
    tuft(t,(0,0,0),(.297,.262,.526),"paper" if pelican else "chalk",7,14)
    tuft(t,(0,.17,-.294),(.254,.221,.249),"chalk",7,12)
    t.box((0,.213,-.47),(.419,.103,.106),"navy")
    for s in [-1,1]:
        t.box((s*.11,.21,-.532),(.086,.042,.02),"lamp")
        t.box((s*.114,-.165,.291),(.095,.106,.271),"orange")
        t.box((s*.071,.037,.496),(.123,.042,.337),"slate")
        p=Part("Left" if s<0 else "Right","Primary feathers "+str(s))
        p.extrusion([(s*.182,0,-.299),(s*.622,.171,-.253),(s*.978,.085,.2),
                     (s*.592,.096,.414),(s*.182,0,.238)],Y*.063,"paper" if pelican else "mist")
        for i in range(6):
            p.beam((s*(.34+i*.087),.094,-.127),(s*(.45+i*.144),.16-i*.036,.448-i*.081),.104,.061,"navy" if i>=3 else "chalk")
        p.box((s*.678,.197,-.186),(.211,.028,.15),"safety")
    if pelican:
        tuft(t,(0,.008,-.656),(.164,.141,.341),"orange")
        t.box((0,.108,-.702),(.296,.079,.635),"gold")
        t.box((0,.38,-.316),(.369,.098,.388),"cherry")
    else:
        t.box((0,.115,-.603),(.209,.108,.321),"gold")
    return t


def seabird():
    flier("Gull",False)


def pelican():
    flier("Pelican",True)


def orb():
    t=Part("Orb","Lunar vacuum")
    tuft(t,(0,0,0),(.426,.43,.417),"chalk",8,16)
    t.tube((0,0,-.347),(0,0,-.451),.249,"navy",18)
    t.band((0,0,-.459),.137,.203,"ice",24,u=-X,v=Y)
    t.disc((0,0,-.465),.074,"lamp",12,-X,Y)
    for side in [-1,1]:
        t.box((side*.46,0,0),(.312,.128,.126),"chrome")
        t.box((side*.722,0,0),(.437,.126,.68),"slate")
        for i in range(4):
            t.box((side*.722,.069,-.209+i*.141),(.362,.036,.102),"glass")
        t.box((side*.866,0,-.273),(.087,.147,.181),"gold")
    t.tube((0,.38,0),(0,.549,0),.034,"iron")
    t.tube((0,.555,0),(0,.636,0),.088,"lamp")


def docket():
    t=Part("Receipt","Parking ticket")
    t.box((0,0,0),(.245,.38,.014),"paper")
    t.box((0,.145,.009),(.226,.043,.009),"orange")
    for j in range(6):
        t.box((-.022,.091-.022*j,.009),(.103+(j%2)*.043,.009,.007),"ink")
    medallion(t,(.034,-.099,.015),.066)


def cowl():
    p=Part("Fairing","Breakaway wing")
    p.box((0,0,0),(1.16,.903,.285),"brass")
    p.box((0,.004,-.151),(1.112,.848,.066),"navy")
    p.box((0,.041,-.198),(.847,.536,.061),"teal")
    for s in [-1,1]:
        for t in [-1,1]:
            p.disc((s*.494,t*.342,-.193),.044,"chrome",6,-X,Y)
    for j in range(3):
        p.box((0,.188-j*.151,-.244),(.736,.073,.071),"ice" if j==0 else "iron")
    for j in range(7):
        x=j*.11-.33
        p.beam((x-.04,-.39,-.202),(x+.04,-.262,-.202),.068,.019,"gold",up=Z)


def parcel():
    p=Part("LostProperty","Brass-bound parks trunk")
    for axis in [X,Z]:
        for s in [-1,1]:
            u=axis*s
            v=u.cross(Y)
            c=u*.501
            for j in range(6):
                p.box(c+v*(j*.167-.417), Vector((.026,.945,.159)) if axis==X else (.159,.945,.026),
                      ["oak","cedar","walnut","cedar","oak","cedar"][j])
            for side in [-1,1]:
                p.box(c+v*side*.389+u*.022,(.032,.97,.074) if axis==X else (.074,.97,.032),"iron")
                for h in [-.34,.34]:
                    p.disc(c+u*.045+Y*h+v*side*.389,.022,"brass",6,-v,Y)
            medallion(p,c+u*.028,.208,-v,Y)
    for h in [-.447,.45]:
        p.box((0,h,0),(1.066,.102,1.066),"hood")
        p.box((0,h,0),(1.071,.025,1.071),"gold")
    for i in range(6):
        p.box((i*.145-.36,.504,0),(.139,.018,.891),"cedar")
    p.box((0,.529,0),(.283,.036,.127),"brass")


def cycle():
    t=Part("Pizza","Rain City Slice bike")
    for z in [-.645,.645]:
        t.tube((-.087,.255,z),(.087,.255,z),.25,"rubber",16)
        t.tube((-.104,.255,z),(.104,.255,z),.157,"chrome",12)
        t.tube((-.123,.255,z),(.123,.255,z),.079,"gold",9)
        t.beam((0,.25,z),(0,.62,z*.735),.129,.15,"iron")
    t.box((0,.39,0),(.447,.114,1.011),"cherry")
    tuft(t,(0,.525,-.414),(.323,.221,.423),"orange",6,11)
    t.box((0,.73,-.287),(.54,.111,.583),"rubber")
    t.beam((0,.43,.298),(0,1.008,.548),.324,.18,"cherry")
    t.tube((0,.921,.506),(0,.921,.701),.154,"chrome",14)
    t.disc((0,.921,.706),.118,"lamp",12)
    t.tube((-.39,1.002,.519),(.39,1.002,.519),.027,"rubber",9)
    t.box((0,.836,-.712),(.636,.469,.36),"wine")
    t.box((0,1.093,-.712),(.668,.072,.376),"gold")
    for s in [-1,1]:
        medallion(t,(.32*s,.836,-.712),.154,-s*Z,Y)


def oceanfront():
    for i,(x,y,z,w,h,d) in enumerate([(-7,2,-30,4,2.8,3.6),(-11.4,2.2,-61,4.4,4.4,6),
                                     (-10,1.7,-87,3.6,3.4,4.4),(-10,1.7,-101,3.6,3.4,4.4),
                                     (-10.4,3.2,-135,5.4,4.2,6.6)]):
        p=Part("Retreat","Marina cabana "+str(i))
        c=Vector((x,y,z))
        roof=c+Y*(h*.5)
        p.box(roof,(w+.6,.222,d+.54),"wool")
        p.box(roof+Y*.138,(w+.38,.088,d+.44),"cherry")
        p.box(c-Y*h*.42,(w+.12,.33,d+.13),"teal")
        for s in [-1,1]:
            for r in [-1,1]:
                p.box((x+s*w*.5,(h*.5+y)*.5,z+r*d*.5),(.168,h*.5+y,.168),"wool")
        for axis,span,depth in [(X,d,w),(Z,w,d),(-Z,w,d)]:
            a=Y.cross(axis)
            face=c+axis*(depth*.5+.108)
            for j in range(4):
                center=face+a*((j-1.5)*span*.2)+Y*(h*.072)
                p.box(center,(.084,h*.43,span*.185) if axis==X else (span*.185,h*.435,.087),"glass" if j!=1 else "lake")
                p.box(center+axis*.059+Y*.26,(.028,.09,span*.166) if axis==X else (span*.166,.09,.028),"mint")
            for j in [-1,1]:
                p.box(face+Y*(h*(.072+j*.224)),(.36,.125,span*.87) if axis==X else (span*.87,.125,.36),"wool")
            medallion(p,face+Y*h*.4+axis*.14,.422,a,Y)
    t=Part("Offshore","Wave power substation")
    for side in [-1,1]:
        for z in [-121,-137,-148]:
            c=Vector((side*13.1,0,z))
            for x in [-.62,.62]:
                t.tube(c+X*x,c+X*x+Y*6.8,.117,"slate")
            for j in range(6):
                t.beam(c+X*.62*(-1)**j+Y*j,c-X*.62*(-1)**j+Y*(j+1),.131,.113,"safety")
            t.box(c+Y*6.54,(2.17,.29,1.55),"orange")
            for s in [-1,1]:
                t.box(c+Y*6.36+X*s*.72,(.53,.19,.89),"lamp")
            t.tube(c+Y*6.6,c+Y*(7.6+abs(z%3)),.051,"iron")


def bulkhead():
    p=Part("Orbit","Habitat service hull")
    for z in [-35,-49]:
        p.box((7.8,2.2,z),(5.09,4.42,.09),"slate")
        for j in range(6):
            p.box((5.79+j*.804,2.24,z),(.71,3.75,.151),"chalk")
        for h in [.46,3.98]:
            p.box((7.8,h,z),(5.23,.221,.193),"safety")
        medallion(p,(7.8,2.28,z+.084),1.26)
    for j in range(8):
        q=Vector((5.17,2.25,-35.25-1.92*j))
        p.box(q,(.268,4.27,.165),"iron")
        p.box(q-Y*.2,(.28,1.41,.18),"orange")
    for j in range(7):
        q=Vector((5.214,2.27,-36.21-1.92*j))
        p.box(q,(.241,1.86,1.57),"navy")
        p.box(q-X*.126,(.085,1.44,1.205),"glass")
        for k in range(3):
            p.box(q-X*.174+Y*(.49-k*.42),(.067,.118,1.042),"ice" if k==0 else "slate")
    for h in [.31,3.91]:
        p.tube((5.16,h,-35),(5.16,h,-49),.121,"chrome",9)


def railing():
    p=Part("Fencing","Cable balustrade")
    for j in range(11):
        z=-16+3.2*j
        p.box((0,.28,z),(.098,3.44,.112),"iron")
        p.box((0,1.9,z),(.15,.113,.129),"gold")
        p.box((0,-.805,z),(.122,.236,.154),"paper")
    for h in [-.663,.423,1.94]:
        p.box((0,h,0),(.054,.051,32),"chrome")

KITS = [midway,pressure,contact,notice,park,hearing,forepaw,highland,orbit,port,coast,powdercat,lunar,tug,seabird,pelican,orb,docket,cowl,parcel,cycle,oceanfront,bulkhead,railing]

args=sys.argv[sys.argv.index("--")+1:]
out=Path(args[0]).resolve()
out.mkdir(exist_ok=True,parents=True)
for build in KITS:
    if args[1:] and build.__name__ not in args[1:]:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    for store in [PIVOTS,MATS,SOURCE,BATCHES]:
        store.clear()
    finish("Enamel",.15,.49)
    finish("Amber",.04,.58,(.96,.52,.16),.79)
    finish("Mint",.04,.59,(.55,.97,.94),.83)
    build()
    name="afterlight_"+build.__name__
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
    assert tris<45000 and len(BATCHES)<=12
    bpy.ops.export_scene.gltf(filepath=str(out/(name+".glb")),export_format="GLB",
        export_yup=True,export_cameras=False,export_lights=False,export_animations=False,
        export_texcoords=False,export_tangents=False,export_normals=True)
    print("KIT",name,len(SOURCE),len(BATCHES),tris)
