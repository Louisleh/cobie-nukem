"""Blue Hour. Seven small pieces of municipal street furniture.

    DISABLE_TELEMETRY=true blender -b --factory-startup --python-exit-code 1 \
        --python tools/blender/build_bluehour_inventory.py

A 1 m cube centred on each pivot is the existing gameplay envelope. Furniture
is laid out on a shelf in Blender. The game takes only the individual meshes.
Original geometry, illustrations and in-house sign lettering. No fonts needed.
"""
from math import cos, sin, pi, tau
from pathlib import Path
from random import Random
import sys
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_bluehour_venue_maps as paint
from build_bluehour_venue_mesh import (
    X, Y, Z, O, V, Part, PARTS, PIVOTS, PIGMENTS, steps, frame, arc, export,
)
from build_bluehour_venue import brass_paw

for index, colors in [
    (0, dict(sable="17132b", midnight="1c3541", rubber="2b1c28")),
    (3, dict(tin="bfd3e0", rim="edf4ed", cast_iron="65778d", rust="a4432e")),
    (4, dict(pearl="fff4d1", grapefruit="ff8152", scarlet="ff4527", cherry="d21c24",
             sherbet="ffb124", mango="f87c21", prune="471123", blueberry="284161",
             wing="385871", dawn="7589a7", mist="acc8ce", skyblue="67c7cf",
             turquoise="27938c", kelp="144455", forest="125947", egg="fff1cc")),
    (6, dict(tart="dae835", safety="ffd33a", diode="77f3cd", mandarin="ff7f2c")),
    (7, dict(lustre="fffce0")),
]:
    for key, value in colors.items():
        assert key not in PIGMENTS
        PIGMENTS[key] = index, tuple(v/255 for v in bytes.fromhex(value))


def labels():
    """Eight pieces of lithographed tinplate. 2×4 on a 512-square sheet."""
    boards = []
    # Comic-book logotype, droplets and the two little fruit characters.
    s = paint.Sign("bf1028")
    boards.append(s)
    s.fill(np.exp(-((s.y-48)/91)**2)*.89, "ed2e2a")
    for i in range(4):
        x=84+i*93
        s.poly([(x-27,121),(x+58,15),(x+35,83),(x+84,59),
                (x+43,116),(x+22,98)],"d21d26")
    for x,y,r in [(23,35,10),(54,51,6),(28,74,8),(48,104,4),
                  (469,32,6),(495,66,8),(473,94,8)]:
        s.seal(x,y,r,"ffb445")
        s.seal(x,y,r*.65,"e5322b")
        s.seal(x+r*.39,y-r*.45,r*.31,"fff8e7")
    for dx,dy,color in [(4,8,"701426"),(0,3,"973226"),(0,0,"fffac6")]:
        s.text("FIZZ",(123+dx,17+dy,214,57),color,.228,16)
    s.stroke([(122,87),(346,84)],3,"ffdc67")
    s.text("CHERRY",(135,98,193,16),"fff1aa",.18,4)
    s.stroke([(374,68),(379,48),(402,24),(413,67)],6,"371632")
    s.poly([(398,30),(369,29),(356,10),(375,8),(393,16)],"83efa6")
    for i,x in enumerate([368,414]):
        y=75-i*3
        s.seal(x,y,32,"54122c")
        s.seal(x,y,27,"b0002a")
        s.seal(x-2,y-3,24,"e02e29")
        s.stroke([(x-18,y-8),(x-12,y-16),(x-7,y-17)],6,"ffd584")
        for q in [-1,1]:
            s.seal(x+q*8,y-1,3.9,"341632")
        s.stroke([(x-6,y+9),(x,y+13),(x+7,y+9)],3.5,"2d1020")
    # The side labels share a question-mark escutcheon in the actual metal.
    for i,(word,subtitle,hue,ink) in enumerate([
        ("ALARM","RAIN CITY","9a1822","fff1bc"),
        ("ROOST","BIRD RADIO","0b3445","d5fff0"),
        ("RETURN","RAIN LINE","195a63","c4ffef"),
        ("DRIP","DOCK SERVICE","104451","ffe397"),
        ("HATCH","PARKS DEPT","152638","ffd77e"),
        ("CAUTION","WET PAWS","412631","ffdf41"),
        ("1938","CITY PROPERTY","222f37","c0ecef"),
    ]):
        s=paint.Sign(hue)
        boards.append(s)
        for x in (20,488):
            s.seal(x,63,9,ink)
            s.seal(x,63,6,hue)
            s.stroke([(x-4,64),(x+4,62)],2,ink)
        s.text(word,(62,19,377,47),ink,.184,i%2*6)
        s.stroke([(74,81),(438,81)],2,"d3ab70")
        s.text(subtitle,(60,94,386,16),"ffe8b7",.17)
    atlas = np.vstack([np.hstack([boards[i].im,boards[i+1].im]) for i in range(0,8,2)])
    atlas = .5*(atlas[:,::2]+atlas[:,1::2])
    y,x = np.indices(atlas.shape[:2])
    # Little vertical rolls in the ink and pinholes at the edges.
    rng = np.random.default_rng(810)
    atlas *= (1 + rng.normal(0,.013,x.shape)+.025*np.sin(y*.343+x*.043))[...,None]
    paint.png("inventory",atlas)


def coordinates(tile, u, v):
    # Inset the art slightly from the bleed edge to protect mip levels.
    return ((tile%2+.015+.97*u)*.5,(4-tile//2-.035-.93*v)*.25)


def badge(p,a,width,height,tile,u=X,v=Y):
    n = u.cross(v)
    p.raised(a-n*.021,(width+.038,height+.036,.041),"ink",.014,u,v,"brass")
    p.panel(frame(a+n*.004,u,v,width,height),"sign",
            coords=[coordinates(tile,x,y) for x,y in [(0,1),(1,1),(1,0),(0,0)]])


def mark(p,start,code):
    # UV2.y is an ornament identifier. All vertices of a moving piece
    # share a rigid transform. No additional surface or joint at runtime.
    p.flex[start:] = [code]*(len(p.points)-start)


def oval(p,c,size,tone,u=X,v=Y,sides=14):
    p.panel([c+size[0]*cos(t)*u+size[1]*sin(t)*v for t in steps(sides)[:-1]],tone,u.cross(v))


def puff(p,c,size,pal,u=X,v=Y,count=10):
    """Smooth silhouettes on the feathered pigeon and the striped ball."""
    n=u.cross(v)
    prev=None
    for i in range(len(pal)+1):
        angle=(i/len(pal)-.5)*2.871
        radius=cos(angle)
        line=[c+v*size[1]*sin(angle)+radius*(u*size[0]*cos(t)-n*size[2]*sin(t))
              for t in steps(count)[:-1]]
        if i:
            p.skin(prev,line,pal[i-1])
        else:
            p.panel(line,pal[0],-v)
        prev=line
    p.panel(prev,pal[-1],v)


def warning(p,c,r,u=X,v=Y):
    """Raised yellow exclamation lozenge on rounded enamel."""
    n=u.cross(v)
    def face(depth,scale,hue):
        p.panel([c+n*depth+r*scale*(x*u+y*v) for x,y in
                 [(-1.,-.723),(-.937,-.856),(.947,-.856),(.994,-.723),
                  (.096,.937),(0.,1.),(-.096,.937)]],hue,n)
    face(0.,1.,"sable")
    face(.003,.872,"safety")
    p.panel([c+n*.006+r*(x*u+y*v) for x,y in [(-.112,.383),(.112,.383),
             (.082,-.199),(-.082,-.199)]],"sable",n)
    p.disc(c+n*.006-v*r*.433,.127*r,"sable",9,u,v)


def secret(p,c,r,u=X,v=Y):
    n=u.cross(v)
    p.disc(c,r,"brass",16,u,v)
    p.disc(c+n*.003,r*.892,"midnight",16,u,v)
    line=[(-.434,.253),(-.36,.49),(-.135,.624),(.177,.609),(.396,.458),
          (.38,.21),(.258,.057),(-.016,-.055),(-.019,-.247)]
    path=[x*u+y*v for x,y in line]
    dirs=[(b-a).normalized() for a,b in zip(path,path[1:])]
    for i,pt in enumerate(path):
        d=(dirs[max(i-1,0)]+dirs[min(i,len(dirs)-1)]).normalized()
        across=n.cross(d)*.114
        edge=[c+n*.006+r*(pt+sign*across) for sign in (-1,1)]
        if i:
            p.panel([prev[0],edge[0],edge[1],prev[1]],"diode",n)
        prev=edge
    p.disc(c+n*.006-r*.528*v,r*.128,"diode",8,u,v)


def bottle():
    """An improbably large cherry soda. Crimped seams and a real ring pull."""
    p=Part("Pop","Cherry soda • enamel and rolled shoulders")
    p.spun(O,[(-.5,.399,"iron"),(-.489,.436,"cast_iron"),(-.458,.443,"tin"),
              (-.414,.438,"rubber"),(-.386,.484,"prune"),
              (-.31,.484,"prune"),(-.296,.484,"safety"),(.249,.484,"cherry"),
              (.27,.484,"safety"),(.321,.484,"scarlet"),(.4,.425,"cherry"),
              (.431,.419,"rust"),(.45,.448,"cast_iron"),(.474,.452,"rim"),
              (.489,.439,"tin"),(.489,.418,"rim"),(.462,.403,"cast_iron")],24,caps=True)
    # Heavy printed tinplate on the front and reverse. The die is split
    # into eight curved panels on each side to follow the cylinder.
    for sign in (-1,1):
        u=X*sign
        n=Z*sign
        p=Part("Pop","Cherry soda • printed foil "+str(sign))
        def at(t,y,r=.487):
            return (n*cos(t)+u*sin(t))*r+Y*y
        for i in range(8):
            t0,t1=(i-4)*tau/24,(i-3)*tau/24
            p.panel([at(t0,-.24),at(t1,-.24),at(t1,.224),at(t0,.224)],"sign",
                    coords=[coordinates(0,x/8,y) for x,y in [(i,1),(i+1,1),(i+1,0),(i,0)]])
        for t in [-.926,-.624,-.267,.014,.241,.593,.817]:
            d = u*cos(t)-n*sin(t)
            p.disc(at(t,.295,.488),.012,"egg",6,d)
        # Rounded side cap, danger graphic and the printed stream of bubbles.
        p=Part("Pop","Cherry soda • stamped cheek "+str(sign))
        a=X*sign*.491-Y*.013
        d=-Z*sign
        p.cone(a-u*.107,a,.258,.244,"prune",16)
        p.disc(a+u*.001,.233,"cherry",16,d)
        warning(p,a+u*.003,.222,d)
        for k in [-1,1]:
            for i in range(4):
                t=k*(1.153+.069*(i%2))
                axis = u*cos(t)-n*sin(t)
                y=-.24+.145*i
                q=at(t,y,.488)
                # A short buoyant rise on the printed bubbles. They stay
                # inside the frame and never affect the outer footprint.
                begin=len(p.points)
                p.disc(q,[.027,.032,.041,.029][i],"pearl" if i%2 else "safety",8,axis)
                p.disc(q+n*.003+u*.006*k+Y*.007,.014,"cherry",7,axis)
                mark(p,begin,4+i%2)
    p=Part("Pop","Cherry soda • stripes, lid and tab")
    for i in range(24):
        t=i*tau/24
        # Each stripe follows the faceted metal instead of projecting
        # through it at grazing angles.
        a=arc(t,X,-Z)*.487
        b=arc(t+tau/24,X,-Z)*.487
        p.panel([a.lerp(b,.018)-Y*.38,a.lerp(b,.54)-Y*.38,
                 b-Y*.317,a.lerp(b,.464)-Y*.317],"safety",a)
    c=Y*.465
    p.band(c,.347,.386,"cast_iron",24,X,-Z)
    p.band(c,.317,.341,"rim",24,X,-Z)
    oval(p,c-Z*.155,(.143,.111),"iron",X,-Z)
    oval(p,c+Y*.004-Z*.155,(.119,.095),"cast_iron",X,-Z)
    p.plate(c+Y*.009-Z*.035,.21,.169,"rim",X,-Z,.046)
    p.plate(c+Y*.012-Z*.031,.162,.106,"tin",X,-Z,.041)
    p.band(c+Z*.131+Y*.031,.094,.147,"rim",20,X,-Z)
    p.band(c+Z*.131+Y*.035,.128,.139,"tin",20,X,-Z)
    for r in (.094,.146):
        ring=[c+Z*.131+Y*.031+r*arc(t,X,-Z) for t in steps(20)[:-1]]
        p.skin([q-Y*.021 for q in ring],ring,"cast_iron",inside=r<.1)
    p.rod(c,c+Y*.035,.038,"rim",12)
    p.disc(c+Y*.032+Z*.131,.067,"cherry",12,X,-Z)
    brass_paw(p,c+Y*.035+Z*.131,.125,X,-Z)


def base(name,tint,waist,high=.115):
    """The park uses a common die-cast sill. The four corner bolts register
    each cabinet against its existing width, height and depth."""
    p=Part(name,name+" • storm sill and cast body")
    p.box(O-Y*.469,(.951,.931,.062),"rubber",.082,X,-Z)
    p.box(O-Y*.416,(1.,1.,.092),"iron",.097,X,-Z)
    p.box(O-Y*.374,(.983,.968,.037),"brass",.085,X,-Z)
    p.box(O+Y*((high-.369)/2),(.906,.782,high+.369),tint,.113,X,-Z)
    for s in (-1,1):
        u=X*s
        n=Z*s
        for k in (-1,1):
            c=n*.414+u*.383*k
            p.box(c+Y*((high-.364)/2),(.084,high+.364,.082),waist,.023,u,Y)
            p.disc(c-Y*.284+n*.044,.022,"tin",8,u)
            p.disc(c+Y*(high-.048)+n*.044,.022,"gold",7,u)
        # Front near the path, less fussy but fully dressed from behind.
        c=n*.391
        p.raised(c+Y*((high-.354)/2),(.706,high+.354,.038),waist,.019,u,Y,"copper")
    for s in (-1,1):
        u=-Z*s
        n=X*s
        c=n*.455+Y*((high-.354)/2)
        h=high+.334
        p.raised(c,(.613,h,.059),"rubber",.026,u,Y,"bronze")
        p.plate(c+n*.032,.491,h-.083,"grille",u,Y,.041)
        for j in range(4):
            p.plate(c+n*.037+u*(j-1.5)*.129,.043,h-.134,"cast_iron",u,Y,.015)
        p.band(c+n*.038,.134,.16,"rubber",15,u)
        secret(p,c+n*.04,.143,u)
    depth=.778 if name=="Gauge" else .942
    p.box(O+Y*(high+.027),(.984,depth,.064),waist,.124,X,-Z)
    p.box(O+Y*(high+.062),(.971,depth-.025,.018),"copper",.111,X,-Z)
    return p


def rear(p,high,tile,body):
    u,n=-X,-Z
    q=n*.444+Y*(high-.143)
    badge(p,q,.591,.182,tile,u)
    for i in range(3):
        p.box(q-Y*(.145+i*.048),(.562,.027,.049),body,.009,u)
    for x in [-.231,.231]:
        p.box(q+u*x-Y*.238,(.03,.157,.064),"tin",.009,u)


def alarm():
    p=base("Bell","cherry","prune",.195)
    rear(p,.195,1,"cherry")
    p=Part("Bell","Station one • red enamel and hand lettering")
    c=Y*.056
    p.raised(c+Z*.426,(.672,.242,.074),"grapefruit",.026,X,Y,"copper")
    badge(p,c+Z*.474,.589,.165,1)
    for sign in (-1,1):
        a=X*sign*.228-Y*.203+Z*.447
        p.raised(a-Z*.021,(.136,.174,.082),"cherry",.022,X,Y,"scarlet")
        p.disc(a+Z*.023,.034,"brass",9)
    p.box(Z*.464-Y*.219,(.472,.058,.057),"tin",.016)
    p.plate(Z*.494-Y*.217,.294,.043,"pearl",X)
    # Curled bell shell, clapper and brass inscription on the rear valve.
    p=Part("Bell","Station one • nickel service bell")
    a=Y*.27
    p.spun(a,[(0.,.293,"prune"),(.025,.319,"rubber"),(.039,.322,"tin"),
              (.053,.299,"rim"),(.114,.268,"cherry"),(.163,.181,"scarlet"),
              (.183,.123,"scarlet"),(.191,.035,"grapefruit"),(.217,.044,"brass"),
              (.23,.031,"safety")],16,caps=True)
    for i,t in enumerate(steps(12)[:-1]):
        q=a+Y*.046+.315*arc(t,X,-Z)
        p.disc(q,.015,"cast_iron",7,Y.cross(arc(t,X,-Z)))
    # Quiet rocking indicator. It never illuminates, sounds or sends events.
    first=len(p.points)
    p.beam(Y*.279+Z*.382,Y*.411+Z*.382,.026,.035,"tin")
    p.rod(Y*.432+Z*.352,Y*.432+Z*.407,.046,"midnight",10)
    p.disc(Y*.432+Z*.41,.031,"copper",9)
    mark(p,first,1)


def roost():
    p=base("Roost","fir","kelp",.071)
    rear(p,.071,2,"brass")
    p=Part("Roost","Roost • bakelite dial and radio cloth")
    c=Y*(-.141)+Z*.425
    p.raised(c,(.673,.381,.046),"grille",.017,X,Y,"brass")
    # A circular speaker and station tuning indicator. The small
    # perforated arcs sit behind the vertical members of the grille.
    q=c-X*.152
    p.disc(q+Z*.027,.161,"sable",15)
    p.band(q+Z*.029,.128,.144,"copper",15)
    for j in range(7):
        x=(j-3)*.038
        h=(.141**2-x*x)**.5
        p.plate(q+X*x+Z*.034,.017,h*2,"brass")
    q=c+X*.158+Z*.036
    badge(p,q+Y*.08,.302,.135,2)
    p.plate(q-Y*.048,.273,.036,"diode")
    for i in range(7):
        p.plate(q+X*(i-3)*.038-Y*.045+Z*.004,.008,.026,"sable")
    for s in [-1,1]:
        a=q+X*s*.078-Y*.119
        p.rod(a-Z*.01,a+Z*.028,.051,"bronze",10)
        p.disc(a+Z*.032,.043,"safety" if s<0 else "scarlet",10)
        p.plate(a+Z*.034+Y*.017,.009,.032,"sable")
    # Hand-carved pigeon. Its little head scans the footpath while
    # the folded wings and curled feet remain firmly on the radio.
    p=Part("Roost","Roost • the municipal pigeon")
    c=V((-.076,.282,.082))
    for s in (-1,1):
        a=c+Z*s*.049-Y*.131
        p.rod(a,a+Y*.054,.013,"mango",6)
        p.rod(a-X*.069,a+X*.028,.011,"mango",6)
    puff(p,c,(.201,.104,.161),["blueberry","dawn","dawn","mist","dawn"])
    for s in (-1,1):
        q=c+Z*s*.131
        u=X*s
        p.panel([q+X*x+Y*y for x,y in [(-.076,-.043),(-.088,.037),(-.031,.076),
                 (.113,.069),(.273,.006),(.104,-.068),(-.015,-.072)]],"wing",u.cross(Y))
        for i in range(3):
            q1=q+Z*(.009+i*.007)*s+Y*(.034-i*.028)
            p.panel([q1+X*x+Y*y for x,y in [(-.024,.017),(.071,.029),
                     (.227-i*.044,-.014),(.061,-.023)]],"mist" if i==0 else "dawn",Z*s)
    q=c+V((-.114,.102,0))
    puff(p,q-Y*.045,(.091,.064,.087),["teal","turquoise","skyblue"],count=8)
    first=len(p.points)
    puff(p,q+Y*.016,(.088,.079,.083),["wing","blueberry","wing","dawn"],count=10)
    for s in (-1,1):
        a=q+Y*.031-X*.027+Z*s*.077
        p.disc(a,.023,"safety",9,X*s)
        p.disc(a+Z*s*.004,.014,"sable",9,X*s)
        p.disc(a+Z*s*.007-X*.005+Y*.005,.006,"lustre",7,X*s)
    p.extrude([q+X*x+Y*y-Z*.029 for x,y in
               [(-.068,.012),(-.092,.009),(-.151,-.024),(-.079,-.028)]],Z*.058,"sherbet")
    mark(p,first,2)
    a=V((.369,.144,-.241))
    p.rod(a,a+Y*.077,.043,"iron",8)
    p.rod(a+Y*.048,a+Y*.327-X*.047,.012,"tin",7)
    p.rod(a+Y*.317-X*.047,a+Y*.356-X*.047,.021,"mandarin",7)



def chute():
    """Rain Line ball return. Three striped tennis balls waiting for play."""
    p=base("Return","forest","teal",.115)
    rear(p,.115,3,"tin")
    c=Z*.473-Y*.107
    badge(p,c,.589,.202,3)
    for x in (-.288,-.117,.117,.288):
        p.disc(c+X*x+Y*.156,.017,"diode" if x<.2 else "lamp",8)
    for j in range(3):
        p.plate(c+X*(j-1)*.218-Y*.161,.178,.024,"ink")
    p=Part("Return","Ball return • cradle and brass rollers")
    p.raised(Y*.241,(.918,.662,.121),"midnight",.043,X,-Z,"tin")
    for x in [-.406,.406]:
        a=X*x+Y*.207
        p.raised(a,(.088,.21,.691),"jade",.029,X,Y,"brass")
        p.disc(a+Y*.04+Z*.355,.029,"safety",8)
    for s in [-1,1]:
        a=Y*.329+Z*.19*s
        p.rod(a-X*.455,a+X*.455,.036,"brass",10)
        p.rod(a-X*.335,a+X*.335,.039,"tin",10)
    for i in [-1,0,1]:
        c=Y*.393+X*i*.228+Z*i*.028
        first=len(p.points)
        puff(p,c,(.098,.098,.098),["tart"]*5,count=12)
        for s in [-1,1]:
            path=[]
            for t in steps(12):
                y=.497+.304*cos(2*t-.456*i)
                path.append(c+.099*(y*Y*s+arc(t,X,Z)*(1-y*y)**.5))
            p.wire(path,.005,"pearl",4,False)
        mark(p,first,4+(i%2))
    # Crown corners peak at the exact authored height.
    for x in (-.406,.406):
        a=Y*.394+X*x
        p.box(a,(.078,.212,.238),"marine",.021)
        for z in (-.124,.124):
            p.disc(a+Y*.064+Z*z,.027,"safety",8,X if z>0 else -X)


def meter():
    p=base("Gauge","mango","blueberry",.094)
    rear(p,.094,4,"copper")
    p=Part("Gauge","Drip alarm • municipal gauge and glazed pipe")
    # Two return hoses and a bevelled backing behind the gauge.
    for s in [-1,1]:
        p.wire([V((.359*s,.161,-.069)),V((.357*s,.26,-.069)),
                V((.284*s,.342,-.068)),V((.173*s,.34,-.065))],.038,"rust",8)
        p.rod(X*.358*s-Y*.01-Z*.069,X*.358*s+Y*.207-Z*.069,.06,"brass",8)
        p.disc(X*s*.282+Z*.431-Y*.269,.031,"diode",8)
    p.box(Y*.272+Z*.114,(.181,.327,.362),"kelp",.037)
    c=V((0.,.186,.422))
    p.spun(c,[(-.49,.241,"iron"),(-.425,.29,"blueberry"),
              (-.309,.283,"kelp"),(-.277,.298,"bronze"),
              (-.134,.291,"teal"),(-.099,.308,"tin"),
              (-.026,.314,"brass"),(.018,.281,"gold"),
              (.021,.26,"cast_iron")],20,X,Y,True)
    p.disc(c+Z*.024,.248,"egg",24)
    p.band(c+Z*.027,.157,.202,"marine",18,X,Y,.281,2.561)
    p.band(c+Z*.029,.157,.202,"scarlet",7,X,Y,.281,.628)
    for j in range(13):
        d=arc(.281+j*.2125)
        c1=c+Z*.033+d*.198
        p.plate(c1,.014,.072 if j%3==0 else .041,"sable",d.cross(Z),d)
    for s in [-1,1]:
        p.disc(c+Z*.032-Y*.141+X*.124*s,.016,"iron",8)
    begin=len(p.points)
    q=c+Z*.038
    p.panel([q+X*x+Y*y for x,y in [(-.031,-.084),(.033,-.081),(.008,.184),
             (-.008,.184)]],"cherry",Z)
    mark(p,begin,3)
    p.rod(q,q+Z*.027,.047,"iron",12)
    p.disc(q+Z*.03,.033,"gold",9)
    badge(p,Z*.467-Y*.218,.476,.146,4)


def hatch():
    p=base("Hatch","cast_iron","turquoise",.429)
    rear(p,.427,5,"tin")
    # Deep louvres, corner straps and a three-spoke handwheel. This is
    # the brass paw of the big clock again, here just a few inches across.
    p=Part("Hatch","Service hatch • side hinges and louvres")
    for s in [-1,1]:
        a=X*.324*s+Z*.424
        p.box(a+Y*.017,(.064,.718,.087),"kelp",.022)
        for y in (-.209,.231):
            q=a+Y*y
            p.rod(q-Y*.064,q+Y*.064,.051,"brass",10)
            p.rod(q+Y*.022,q+Y*.064,.052,"tin",10)
    p.plate(Z*.42-Y*.041,.571,.534,"midnight",X,Y,.024)
    for i in range(7):
        q=Z*.429+Y*(i*.062-.245)
        p.raised(q,(.52,.052,.03),"cast_iron",.012,X,Y,"tin")
    badge(p,Z*.47+Y*.297,.486,.148,5)
    c=Z*.463-Y*.044
    p.rod(c-Z*.03,c+Z*.037,.074,"bronze",12)
    p.disc(c+Z*.038,.064,"rubber",12)
    brass_paw(p,c+Z*.041,.134)
    first=len(p.points)
    p.band(c+Z*.026,.135,.178,"gold",20)
    p.band(c+Z*.028,.165,.176,"tin",20)
    for j in range(3):
        d=arc(j*tau/3+.183)
        p.beam(c+d*.053,c+d*.151,.034,.035,"copper",Z)
    mark(p,first,6)
    # Recessed top strap.
    p.plate(Y*.501,.59,.524,"iron",X,-Z,.09)
    secret(p,Y*.504,.189,X,-Z)
    badge(p,-Y*.247-Z*.464,.448,.131,7,-X)


def grate():
    """Swirling water under a slotted drain. No emitter or extra physics."""
    p=Part("Slick","Splash • chamfered caution plinth")
    p.box(-Y*.465,(1.,1.,.07),"iron",.163,X,-Z)
    p.box(-Y*.259,(.899,.899,.373),"sherbet",.129,X,-Z)
    p.box(-Y*.031,(.976,.976,.086),"rubber",.094,X,-Z)
    for s in range(4):
        n=arc(s*pi/2,X,Z)
        u=Y.cross(n)
        a=n*.478-Y*.251
        badge(p,a,.521,.179,6,u)
        for k in [-1,1]:
            p.disc(a+Y*.141*k,.021,"safety",7,u)
    p=Part("Slick","Splash • rotary sprinkler and scuppers")
    p.spun(O,[(.011,.43,"iron"),(.046,.47,"cast_iron"),(.079,.471,"tin"),
              (.104,.418,"sherbet"),(.079,.381,"brass"),(.07,.356,"ink")],20,caps=True)
    c=Y*.083
    first=len(p.points)
    for s in range(3):
        line=[c+arc(s*tau/3+t*1.189,X,-Z)*(.108+t*.073) for t in steps(9,0.,3.133)]
        p.wire(line,.015,"diode",4,False)
    mark(p,first,7)
    for i in range(6):
        d=arc(i*pi/3,X,Z)
        p.beam(d*.121+Y*.107,d*.409+Y*.107,.038,.027,"iron")
    p.spun(O,[(.063,.161,"rubber"),(.141,.184,"iron"),(.39,.142,"mango"),
              (.405,.159,"safety"),(.467,.149,"midnight"),(.5,.106,"tin")],12,caps=True)
    for s in (-1,1):
        p.cone(Y*.281+Z*.04*s,Y*.281+Z*.183*s,.124,.147,"wine",12)
        warning(p,Y*.281+Z*.187*s,.137,X*s)


def dispenser():
    """Two placements are cut into existing furniture. Build a recessed
    dispenser for these, leaving its fasteners and back inside the housing."""
    p=Part("Dispenser","Fountain • cast sill and hidden backplate")
    p.box(Z*(-.095),(.913,.899,.81),"iron",.087)
    p.raised(Z*.261,(1.,1.,.155),"prune",.044,X,Y,"rust")
    p.raised(Z*.33,(.961,.969,.073),"cherry",.034,X,Y,"scarlet")
    p.plate(Z*.368-Y*.111,.843,.465,"midnight",X,Y,.042)
    p.plate(Z*.372-Y*.083,.767,.266,"grille",X,Y,.029)
    p.raised(Z*.395+Y*.279,(.939,.369,.159),"cherry",.041,X,Y,"tin")
    badge(p,Z*.491-X*.144+Y*.279,.529,.269,0)
    warning(p,Z*.487+X*.281+Y*.281,.151)
    p.raised(Z*.42-Y*.366,(.939,.174,.16),"prune",.035,X,Y,"bronze")
    for i in range(9):
        q=Z*.503-Y*.366+X*(i-4)*.091
        p.panel([q+x*X+y*Y for x,y in [(-.038,-.047),(.012,-.047),
                 (.042,.047),(-.008,.047)]],"safety",Z)
    for s in (-1,1):
        q=X*.412*s-Y*.099+Z*.406
        p.raised(q,(.09,.414,.147),"brick",.026,X,Y,"copper")
        for y in (-.111,.119):
            p.disc(q+Y*y+Z*.077,.027,"tin",7)
    p.plate(Y*.079+Z*.442,.686,.025,"lustre")
    p.rod(V((-.381,-.213,.475)),V((.381,-.213,.475)),.016,"brass",8)
    p=Part("Dispenser","Fountain • chilled row of cans")
    for i in range(4):
        a=X*(i-1.5)*.171-Y*.123+Z*.393
        begin=len(p.points)
        p.spun(a,[(-.153,.062,"tin"),(-.132,.074,"tin"),(-.105,.074,"wine"),
                  (.084,.074,"cherry"),(.119,.059,"scarlet"),(.13,.066,"rim")],10,caps=True)
        q=a+Z*.076
        p.plate(q,.104,.028,"pearl",X,Y,.012)
        p.disc(q+Y*.047,.019,"safety",8)
        p.disc(q-Y*.054,.011,"mandarin",7)
        mark(p,begin,4+i%2)


def main():
    labels()
    for i,build in enumerate([bottle,alarm,roost,chute,meter,hatch,grate,dispenser]):
        first=len(PARTS)
        build()
        pieces=PARTS[first:]
        group=pieces[0].group
        points=[p for part in pieces for p in part.points]
        limits=[(min(p[k] for p in points),max(p[k] for p in points)) for k in range(3)]
        print(group,[(round(lo,6),round(hi,6)) for lo,hi in limits])
        # Calibrate all six extremities. Match the catalog transform exactly,
        # including non-uniform placement scales at the shed and tunnels.
        assert all(-.515<lo<-.47 and .47<hi<.515 for lo,hi in limits)
        shift=X*(i-3)*2.0
        PIVOTS[group]=shift
        for part in pieces:
            assert part.group == group
            part.points=[shift+V(tuple((p[k]-lo)/(hi-lo)-.5
                          for k,(lo,hi) in enumerate(limits))) for p in part.points]
    export("bluehour_inventory")


if __name__=="__main__":
    main()
