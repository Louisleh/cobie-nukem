"""Rain check • Parks Dept. groundskeeper patrol, original articulated Blender asset.
Build offline: blender --factory-startup -b --disable-autoexec --python-exit-code 1
    -P build_salmon_groundskeeper_atlas.py -- --out /path/to/staging
Pack: python3 build_salmon_groundskeeper_atlas.py --pack --out /path/to/staging
The blend holds an editable eight-pose rig. Frame 1 is front rest. Yaw the
top-level control to inspect a different facing. All measurements in meters.
"""
from pathlib import Path
from math import pi, cos, sin, radians
import json, hashlib, sys, time
OUT = Path(sys.argv[sys.argv.index('--out') + 1]) if '--out' in sys.argv else Path(__file__).resolve().parent
OUT.mkdir(exist_ok=True, parents=True)
SRC = OUT / 'salmon_creek_groundskeeper.blend'
ATLAS = OUT / 'salmon_creek_groundskeeper_foundry.png'
FRAMES = OUT / 'renders'
ROWS = ['idle','locomotion_a','locomotion_b','alert','telegraph','attack','stagger','death']
DIRS = ['front','front_left','left','back_left','back','back_right','right','front_right']
CELL = 192
HEIGHT = 1.85
SCALE = CELL * HEIGHT / 144
N = 40
SEED = 2371
TAU = 2*pi

def mesh(parent, name, pos, verts, faces, mat, bevel=0):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent = parent
    obj.location = pos
    data.materials.append(M[mat])
    if bevel > 0:
        b = obj.modifiers.new('Broken enamel edge','BEVEL')
        b.width, b.segments = bevel, 2
        obj.modifiers.new('Folded metal normals','WEIGHTED_NORMAL')
    return obj

def panel(p, name, pos, poly, depth, mat, bevel=.007):
    # Solid plate in the XZ plane, front facing -Y.
    if sum(a[0]*b[1]-a[1]*b[0] for a,b in zip(poly,poly[1:]+poly[:1])) < 0:
        poly = poly[::-1]
    n = len(poly)
    v = [(x,y,z) for y in (-depth/2,depth/2) for x,z in poly]
    f = [tuple(range(n)), tuple(reversed(range(n,2*n)))]
    f += [(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)]
    return mesh(p,name,pos,v,f,mat,bevel)

def box(p,name,pos,sz,mat,b=.006):
    w,h = sz[0]/2,sz[2]/2
    return panel(p,name,pos,[(-w,-h),(w,-h),(w,h),(-w,h)],sz[1],mat,b)

def drum(p,name,pos,r,d,mat,b=.004,n=16,axis='y'):
    poly = [(r*cos(TAU*(i+.5)/n),r*sin(TAU*(i+.5)/n)) for i in range(n)]
    part = panel(p,name,pos,poly,d,mat,b)
    if axis=='x': part.rotation_euler.z=pi/2
    if axis=='z': part.rotation_euler.x=pi/2
    return part

def ring(p,name,pos,outer,inner,depth,mat,n=24):
    verts = [(r*cos(i*TAU/n),y,r*sin(i*TAU/n)) for r,y in
             [(outer,-depth/2),(outer,depth/2),(inner,depth/2),(inner,-depth/2)] for i in range(n)]
    faces = []
    for a in range(4):
        for i in range(n):
            u,v = a*n, ((a+1)%4)*n
            j = (i+1)%n
            faces.append((u+i,v+i,v+j,u+j))
    return mesh(p,name,pos,verts,faces,mat,.003)

def control(p,name,pos):
    o=bpy.data.objects.new(name,None)
    bpy.context.scene.collection.objects.link(o)
    o.parent=p
    o.location=pos
    o.empty_display_type='PLAIN_AXES'
    o.empty_display_size=.08
    return o

def material(name,col,metal=.2,rough=.40,emit=0):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*col,1)
    if not m.node_tree:
        m.use_nodes=True
    s = m.node_tree.nodes.get('Principled BSDF')
    for key,v in [('Base Color',(*col,1)), ('Metallic',metal), ('Roughness',rough),
                  ('Emission Color',(*col,1)), ('Emission Strength',emit)]:
        s.inputs[key].default_value=v
    return m

def paint():
    return {
      'black':material('Recesses • rubber',(.007,.011,.020),.13),
      'iron':material('Gunmetal • bearings',(.054,.081,.102),.65),
      'steel':material('Galvanised edge',(.39,.54,.58),.82,.27),
      'teal':material('Municipal deep teal',(.012,.143,.166),.42,.33),
      'mint':material('Enamel highlight',(.036,.36,.365),.33,.31),
      'ivory':material('Parking enforcement cream',(.88,.815,.63),.19,.32),
      'copper':material('Signal orange enamel',(.76,.146,.018),.25,.32),
      'amber':material('Mandarin hardcoat',(1.0,.416,.027),.18,.30),
      'red':material('Violation sensor',(.99,.004,.012),.13,.23,1.8),
      'orange':material('Flashing wing chevrons',(1,.134,.009),.15,.26,1.75),
      'light':material('Hot core',(1,.78,.48),.1,.26,2.2),
      'glass':material('Smoked optical glass',(.03,.014,.008),.34,.16),
      'moss':material('Moss green skin',(.215,.355,.041),.018,.75),
      'pea':material('Sunlit knuckles',(.43,.56,.084),.008,.72),
      'olive':material('Fir in shadow',(.056,.116,.023),.018,.73),
      'scar':material('Rusty moss',(.427,.216,.037),.02,.63),
      'brown':material('Brown canvas tape',(.123,.037,.012),.08,.62),
      'jade':material('Rain slicker',(.018,.175,.098),.08,.51),
      'vest':material('Safety yellow',(.91,.588,.017),.11,.36),
      'shadow':material('Forest green pants',(.012,.065,.057),.04,.73),
      'visor':material('Cracked visor • smoke blue',(.032,.109,.137),.48,.19),
      'pink':material('Gumline',(.267,.018,.035),.03,.51),
      'white':material('Reflective edge',(.92,.91,.81),.3,.3,.25),
    }


def ell(p,name,pos,dims,mat,sides=16,rows=10,soft=True):
    # Rings are wide across the cheeks and pinch gently toward the poles.
    verts=[(0,0,-dims[2]/2)]
    faces=[]
    for j in range(1,rows):
        a=pi*j/rows-pi/2
        for i in range(sides):
            b=TAU*i/sides
            verts.append((dims[0]*cos(a)*cos(b)/2,dims[1]*cos(a)*sin(b)/2,dims[2]*sin(a)/2))
    k=len(verts)
    verts.append((0,0,dims[2]/2))
    for i in range(sides):
        j=(i+1)%sides
        faces.append((0,1+j,1+i))
        for q in range(rows-2):
            u=1+q*sides
            faces.append((u+i,u+j,u+j+sides,u+i+sides))
        faces.append((k-sides+i,k-sides+j,k))
    out=mesh(p,name,pos,verts,faces,mat)
    for face in out.data.polygons:
        face.use_smooth=soft
    return out

def stripe(p,name,start,end,w,d,mat):
    delta=Vector(end)-Vector(start)
    o=box(p,name,(Vector(end)+Vector(start))/2,(w,d,delta.length),mat,.002)
    o.rotation_euler=delta.to_track_quat('Z','Y').to_euler()
    return o

def tuft(parent,name,base,end,size,mat,n=9):
    delta=Vector(end)-Vector(base)
    verts=[]
    faces=[]
    for j,(t,r) in enumerate([(0,.5),(.24,1),(.55,.78),(.78,.41),(1,.007)]):
        for i in range(n):
            a=TAU*i/n
            verts.append((cos(a)*size[0]*r,sin(a)*size[1]*r,t*delta.length))
            if j:
                u=(j-1)*n
                k=(i+1)%n
                faces.append((u+i,u+k,u+k+n,u+i+n))
    faces.append(tuple(reversed(range(n))))
    faces.append(tuple(range(4*n,5*n)))
    o=mesh(parent,name,base,verts,faces,mat)
    o.rotation_euler=delta.to_track_quat('Z','Y').to_euler()
    for face in o.data.polygons:face.use_smooth=True
    return o

def segment(v,a,b):
    ray=Vector(b)-Vector(a)
    v.location=a
    v.rotation_euler=ray.to_track_quat('Z','Y').to_euler()
    v.scale.z=ray.length


def badge(p,pos,size=1):
    stamp=control(p,'Parks Dept. • stamped fir',pos)
    stamp.scale=(size,size,size)
    panel(stamp,'Badge • brass', (0,0,0),[(-.065,.071),(.065,.071),(.07,-.01),(.0,-.075),(-.07,-.01)],.017,'amber',.004)
    panel(stamp,'Badge • fir tree',(0,-.012,0),[(0,.056),(.035,.012),(.019,.014),(.05,-.027),(-.05,-.027),(-.019,.014),(-.035,.012)],.01,'shadow',.001)
    return stamp

def helmet(p):
    cap=control(p,'04  RATTLE • Hardhat',(0,0,.156))
    ell(cap,'Parks • domed hardhat',(0,.009,.003),(.548,.528,.251),'jade',24,12)
    brim=drum(cap,'Oilskin • rolled brim',(0,-.042,-.028),.289,.046,'teal',.011,20,'z')
    brim.scale.y=1.14
    drum(cap,'Crown ring',(0,.004,.019),.272,.045,'vest',.007,20,'z')
    box(cap,'Armor ridge',(0,.016,.095),(.104,.359,.078),'teal',.032)
    for s in (-1,1):
        box(cap,'Raised ridge',(s*.114,.007,.08),(.04,.28,.052),'mint',.015)
        for j in range(3):
            slot=box(cap,'Hardhat • vent',(s*(.21-.017*j),.09+.027*j,.066),(.056,.014,.017),'black',.003)
            slot.rotation_euler.z=s*(.49+.1*j)
    badge(cap,(0,-.278,.036),.834)
    return cap

def face(body):
    h=control(body,'03  GLARE • Mossjaw',(0,-.229,.390))
    ell(h,'Occiput',(0,.015,-.011),(.44,.425,.448),'olive',20,14)
    ell(h,'Face',(0,-.068,-.03),(.415,.358,.428),'moss',20,14)
    box(h,'Protruding chin',(0,-.149,-.174),(.33,.228,.169),'moss',.068)
    ell(h,'Lower lip',(0,-.259,-.188),(.246,.077,.073),'pea')
    ell(h,'Mouth cavity',(0,-.251,-.132),(.256,.064,.095),'black')
    ell(h,'Angry lip',(0,-.278,-.146),(.156,.019,.052),'pink')
    eyes=[]
    for s in (-1,1):
        def flip(poly):return [(s*x,z) for x,z in poly]
        # Raised hair tufts and one chipped helmet visor over the left eye.
        ell(h,'Cheekbone',(s*.143,-.155,-.071),(.127,.15,.132),'moss')
        panel(h,'Chiselled cheek',(0,-.201,-.032),flip([(.061,-.023),(.176,.015),(.189,-.048),(.115,-.084)]),.052,'pea',.012)
        eye=control(h,'05  GLINT • Eye '+str(s),(s*.09,-.214,.016))
        eye.rotation_euler.y=-s*.34
        eye.rotation_euler.z=s*.33
        ell(eye,'Deep eye orbit',(0,0,0),(.17,.085,.113),'black')
        ell(eye,'Amber eye',(0,-.033,.001),(.124,.043,.072),'orange')
        ell(eye,'Yellow iris',(-s*.01,-.049,0),(.065,.033,.069),'light')
        ell(eye,'Pinprick pupil',(-s*.01,-.061,0),(.024,.018,.054),'black')
        eyes.append(eye)
        brow=panel(h,'Serrated brow',(0,-.219,0),flip([(.002,.094),(.1,.123),(.198,.088),(.16,.068),(.012,-.003)]),.094,'olive',.013)
        panel(h,'Moss brow edge',(0,-.266,.008),flip([(.018,.066),(.118,.103),(.166,.084),(.031,.036)]),.018,'moss',.004)
        for j in range(2):
            fold=stripe(h,'Brow furrow',(s*(.031+j*.028),-.28,.066+j*.009),(s*(.04+j*.032),-.28,.034+j*.014),.009,.007,'olive')
        # Ear defenders, gasket, screw heads.
        for x,r,d,mat in ((.208,.146,.09,'black'),(.251,.119,.065,'amber'),(.29,.101,.032,'iron'),(.311,.07,.013,'teal')):
            drum(h,'Ear defender',(s*x,0,-.005),r,d,mat,.006,16,'x')
        for j in range(3):
            box(h,'Phone slot',(s*.32,0,-.036+j*.034),(.014,.087,.014),'black',.003)
        box(h,'Helmet cantilever',(s*.255,-.091,.084),(.054,.053,.188),'steel',.013)
        for x in [.022,.064,.096]:
            tooth=box(h,'Chipped enamel',(s*x,-.289,-.105+(.007 if x==.096 else 0)),(.035,.028,.043 if x==.022 else .036),'ivory',.007)
            tooth.rotation_euler.y=.088*s
        tuft(h,'Tusk',(s*.104,-.275,-.176),(s*.139,-.285,-.07),(.026,.022),'ivory')
        stripe(h,'Jaw crease',(s*.132,-.263,-.106),(s*.151,-.243,-.147),.011,.009,'olive')
        for x,z in ((.138,-.074),(.151,-.061),(.124,-.056)):
            ell(h,'Bark fleck',(s*x,-.235,z),(.013,.012,.014),'olive',8,6)
    ell(h,'Bridge of nose',(0,-.209,.007),(.102,.137,.173),'moss')
    ell(h,'Bulbous nose',(0,-.251,-.039),(.152,.133,.106),'pea')
    for s in (-1,1):
        ell(h,'Nostril',(s*.037,-.302,-.063),(.033,.022,.019),'olive',10,8)
    trim=panel(h,'Remnant • broken plexi',(0,-.309,0),[(-.211,.12),(-.067,.12),(-.11,.073),(-.147,.054),(-.119,.031),(-.211,-.067)],.009,'visor',.003)
    for a,b in [((-.211,.12),(-.147,.054)),((-.177,.086),(-.204,.024)),((-.147,.054),(-.119,.031)),((-.119,.031),(-.211,-.067))]:
        stripe(h,'Visor • rim light',(a[0],-.315,a[1]),(b[0],-.315,b[1]),.008,.006,'steel')
    cap=helmet(h)
    return h,cap,eyes

def jacket(p):
    # One continuous flared coat with reflective vertical stripes following each fold.
    levels=[(-.367,.293,.233),(-.318,.304,.238),(-.246,.279,.219),(-.071,.339,.266),
            (.099,.398,.279),(.176,.426,.249),(.218,.344,.218),(.267,.224,.187)]
    steps=48
    verts=[];faces=[];ids=[]
    for j,(z,rx,ry) in enumerate(levels):
        for i in range(steps):
            a=i*TAU/steps
            verts.append((rx*sin(a),-ry*cos(a),z))
            if j:
                u=(j-1)*steps
                k=(i+1)%steps
                faces.append((u+i,u+k,u+k+steps,u+i+steps))
                d=min(i,steps-1-i)
                ids.append(2 if d==5 else 1 if d in [4,6] else 0)
    shell=mesh(p,'Storm jacket • fitted gores',(0,0,0),verts,faces,'jade')
    shell.data.materials.append(M['vest']);shell.data.materials.append(M['white'])
    for f,idx in zip(shell.data.polygons,ids):
        f.material_index=idx
        f.use_smooth=True
    for a,b in zip(levels[1:],levels[2:]):
        stripe(p,'Storm zipper',(0,-a[2]-.002,a[0]),(0,-b[2]-.003,b[0]),.027,.023,'iron')
    for s in [-1,1]:
        flap=panel(p,'Collar • deep teal',(0,-.234,.103),[(s*x,z) for x,z in [(.012,.042),(.093,.162),(.21,.106),(.195,-.032),(.116,.023),(.031,-.061)]],.057,'shadow',.008)
        pocket=box(p,'Patch pocket',(s*.141,-.252,-.012),(.151,.071,.148),'teal',.014)
        pocket.rotation_euler.z=.25*s
        snap=box(p,'Pocket flap',(s*.136,-.286,.04),(.158,.028,.062),'mint',.008)
        snap.rotation_euler.z=.25*s
        drum(p,'Pocket snap',(s*.137,-.306,.034),.014,.012,'steel',.002,10)
    badge(p,(-.143,-.299,-.033),.58)
    # Fleet number hand-cut into enamel, no typeface dependency.
    box(p,'Roster tag • 07',(.14,-.296,-.034),(.127,.015,.071),'shadow',.006)
    for x,z,w,d in ((.099,-.034,.009,.044),(.129,-.034,.009,.044),(.114,-.054,.036,.009),(.114,-.014,.036,.009),(.167,-.014,.038,.009),(.179,-.034,.01,.046)):
        part=box(p,'07 • cream stroke',(x,-.305,z),(w,.007,d),'white',.001)
        if x==.179:part.rotation_euler.y=.29
    drum(p,'Wide leather belt',(0,0,-.247),.308,.1,'brown',.01,18,'z').scale.y=.81
    box(p,'Chrome buckle',(0,-.249,-.246),(.156,.029,.097),'steel',.008)
    box(p,'Chrome inlay',(0,-.267,-.246),(.114,.018,.065),'iron',.004)
    for s in [-1,1]:
        box(p,'Oiled utility pouch',(s*.262,-.142,-.266),(.156,.179,.178),'shadow',.018)
        box(p,'Rain flap',(s*.262,-.232,-.233),(.155,.035,.075),'teal',.011)
        drum(p,'Brass rivet',(s*.262,-.254,-.243),.018,.014,'amber',.002,10)
    ell(p,'Trouser seat',(0,0,-.328),(.563,.43,.287),'shadow')
    # Backpack power unit has a high-contrast number and two scuffed green canisters.
    box(p,'Field service unit',(0,.286,.02),(.545,.277,.625),'teal',.067)
    box(p,'Grille',(0,.436,.064),(.387,.039,.353),'iron',.026)
    for i in range(5):
        box(p,'Recessed plenum',(0,.465,-.072+i*.048),(.30,.036,.025),'black')
    box(p,'Pack service stripe',(0,.46,.188),(.359,.033,.066),'vest')
    # The pack carries a tiny reminder of the park's forbidden-animals rule.
    drum(p,'No pets • enamel disk',(0,.487,.044),.155,.021,'ivory',.006,24)
    ring(p,'No pets • red rim',(0,.499,.044),.156,.128,.023,'copper')
    ell(p,'Pad',(0,.512,.003),(.133,.014,.093),'shadow')
    for j in range(4):
        toe=ell(p,'Toe',((j-1.5)*.049,.513,.062+(.041 if j in (1,2) else .013)),(.04,.012,.049),'shadow',10,8)
        toe.rotation_euler.y=(j-1.5)*.27
    stripe(p,'No pets • slash',(-.111,.525,-.056),(.111,.525,.152),.036,.014,'copper')
    for j in range(4):
        box(p,'Rear serial ID',(j*.079-.116,.43,-.173),(.043,.017,.028),'white' if j<3 else 'copper',.005)
    for s in [-1,1]:
        drum(p,'Shoulder canister',(s*.276,.317,.041),.094,.533,'amber',.012,12,'z')
        for z in (-.179,.212):
            drum(p,'Securing band',(s*.276,.317,z),.102,.072,'iron',.006,12,'z')
        drum(p,'Valve cap',(s*.276,.317,.308),.071,.095,'steel',.006,12,'z')
        for i in range(11):
            a=(i+1)*pi/12
            center=(s*(.276+.045*sin(a)),.321-.119*(1-cos(a)),.305+.118*sin(a))
            ell(p,'Ribbed hose',center,(.078,.082,.08),'black',10,6)
        drum(p,'Hose coupling',(s*.276,.084,.257),.069,.108,'iron',.008,12,'z')
        drum(p,'Connector',(s*.276,.084,.213),.071,.043,'amber',.005,12,'z')

def mower(root):
    carriage=control(root,'06  LIFT • Turf caretaker',(0,-.613,.644))
    deck=control(carriage,'07  ROCK • Fairway brush',(0,0,0))
    # Rounded deck and ornamental cylindrical roller, styled like a rain-soaked
    # parks machine. The sprite contributes no runtime hazard or geometry.
    box(deck,'Enamel deck',(0,.028,0),(.742,.39,.209),'copper',.057)
    box(deck,'Raised bonnet',(0,.015,.104),(.557,.315,.127),'amber',.035)
    box(deck,'Cooling plate',(0,.035,.173),(.328,.238,.047),'iron',.02)
    for j in range(5):
        box(deck,'Vent',(j*.049-.098,.035,.2),(.024,.153,.022),'black',.003)
    box(deck,'Bumper • shadow reveal',(0,-.179,.056),(.803,.075,.118),'black',.014)
    box(deck,'Bumper • orange',(0,-.204,.055),(.742,.058,.078),'amber',.009)
    for s in (-1,1):
        for j in range(3):
            band=box(deck,'Diagonal caution band',(s*(.163+.071*j),-.236,.055),(.037,.01,.077),'black',.003)
            band.rotation_euler.y=-s*.4
    badge(deck,(0,-.249,.051),.65)
    rotor=control(deck,'08  ROLL • Sweeper',(0,-.097,-.114))
    drum(rotor,'Brush • spindle',(0,0,0),.122,.664,'iron',.004,20,'x')
    for j in range(7):
        x=(j-3)*.086
        shaft=drum(rotor,'Bristle collar',(x,0,0),.139,.048,'steel' if j%2 else 'ivory',.004,12,'x')
        shaft.rotation_mode='XYZ'
        shaft.rotation_euler.y=.153
        drum(rotor,'Axle ring',(x+.031,0,0),.126,.009,'black',.002,16,'x')
    flash=control(deck,'09  LIGHT • Attention',(0,-.257,.121))
    for s in (-1,1):
        box(deck,'End guard',(s*.35,-.075,-.104),(.067,.286,.241),'teal',.023)
        drum(deck,'Wheel tire',(s*.40,-.061,-.115),.13,.079,'black',.011,16,'x')
        drum(deck,'Wheel boss',(s*.443,-.061,-.115),.079,.019,'amber',.006,14,'x')
        drum(deck,'Wheel cap',(s*.458,-.061,-.115),.033,.019,'iron',.003,10,'x')
        stripe(carriage,'Lift bar',(s*.265,.088,.057),(s*.312,.108,.301),.043,.051,'steel')
        box(deck,'Marker • bezel',(s*.246,-.184,.138),(.137,.05,.063),'iron',.009)
        box(deck,'Marker • amber glass',(s*.246,-.214,.138),(.116,.018,.038),'orange',.005)
        box(flash,'Warning • center',(s*.246,0,.015),(.134,.029,.063),'light',.006)
    drum(carriage,'Handle crosspiece',(0,.109,.301),.032,.803,'iron',.005,12,'x')
    # Semaphore tabs pivot into a bright V and retract before the actual charge.
    for s in (-1,1):
        shape=[(s*x,z) for x,z in ((.285,.026),(.33,-.014),(.477,.121),(.477,.191),(.41,.18))]
        panel(flash,'Signal tab',(0,.027,0),shape,.044,'iron')
        panel(flash,'Signal • road red',(0,.0,0),[(s*x,z) for x,z in ((.312,.029),(.334,.017),(.463,.134),(.456,.172),(.421,.163))],.022,'red')
        stripe(flash,'Signal • edge',(s*.352,-.018,.061),(s*.445,-.018,.15),.024,.011,'light')
    return carriage,deck,rotor,flash

def model():
    root=control(None,'01  TURN • Parks Dept. Mutant Groundskeeper',(0,0,0))
    root['atlas_contract']='Eight facings, eight keyed poses, fixed 192 pixel grid'
    root['source_license']='Project-original geometry and materials under repository license.'
    root['intended_world_height']=HEIGHT
    root['frame_order']=', '.join(ROWS)
    body=control(root,'02  LEAN • Storm jacket',(0,0,1.17))
    jacket(body)
    head,hat,eyes=face(body)
    carriage,deck,rotor,flash=mower(root)
    rig=[]
    for s in (-1,1):
        upper=control(root,'10  RAISE • Sleeve '+str(s),(0,0,0))
        ell(upper,'Heavy oilskin',(0,0,.431),(.332,.318,1.44),'jade',16)
        drum(upper,'High visibility band',(0,0,.44),.176,.269,'vest',.007,16,'z')
        drum(upper,'Scotchlite',(0,0,.44),.18,.119,'white',.003,16,'z')
        drum(upper,'Ribbed cuff',(0,0,.866),.16,.24,'shadow',.003,16,'z')
        fore=control(root,'11  HAUL • Forearm '+str(s),(0,0,0))
        ell(fore,'Forearm',(0,0,.49),(.236,.23,1.28),'olive' if s<0 else 'jade')
        if s<0:
            for j in range(4):
                drum(fore,'Linked cuff',(0,0,.219+j*.139),.157-j*.005,.125,'iron',.01,12,'z')
                drum(fore,'Brace',(0,0,.183+j*.139),.163-j*.005,.034,'steel',.003,12,'z')
        drum(fore,'Wrist armor',(0,0,.813),.145,.276,'teal',.009,12,'z')
        drum(fore,'Cuff • reflective safety band',(0,0,.772),.149,.096,'amber',.005,12,'z')
        elbow=control(root,'12  BEND • Elbow '+str(s),(0,0,0))
        ell(elbow,'Elbow cup',(0,0,0),(.292,.292,.277),'iron')
        drum(elbow,'Pin',(s*.139,0,0),.084,.045,'steel',.005,12,'x')
        drum(elbow,'Inner retaining ring',(s*.164,0,0),.053,.012,'black',.003,12,'x')
        drum(elbow,'Brass thumb screw',(s*.173,0,0),.029,.019,'amber',.004,8,'x')
        hand=control(carriage,'13  LOCK • Gauntlet '+str(s),(s*.294,.107,.294))
        box(hand,'Leather work glove',(0,0,.012),(.219,.179,.172),'shadow',.049)
        for j in range(4):
            x=(j-1.5)*.049
            box(hand,'Knuckle',(x,-.081,-.011),(.046,.085,.144),'jade' if s>0 else 'iron',.015)
            box(hand,'Grip',(x,-.117,-.013),(.037,.018,.026),'black',.004)
        ell(hand,'Thumb',(-s*.104,-.035,.014),(.087,.102,.093),'teal')
        thigh=control(root,'14  STEP • Thigh '+str(s),(0,0,0))
        ell(thigh,'Trouser leg',(0,0,.491),(.331,.311,1.40),'shadow',14)
        drum(thigh,'Protective cuff',(0,0,.731),.158,.132,'teal',.006,14,'z')
        shin=control(root,'15  HEEL • Shin '+str(s),(0,0,0))
        drum(shin,'Wellington boot shaft',(0,0,.5),.133,1.05,'black',.012,12,'z')
        for k in (.23,.73):
            drum(shin,'Gaiter',(0,0,k),.141,.152,'iron',.008,12,'z')
        drum(shin,'Boot marker',(0,0,.58),.136,.117,'amber',.002,12,'z')
        knee=control(root,'16  BRACE • Knee '+str(s),(0,0,0))
        ell(knee,'Knee protection',(0,-.033,.0),(.289,.269,.267),'iron',12)
        panel(knee,'Guard',(0,-.149,0),[(-.108,.076),(.108,.076),(.088,-.055),(.0,-.093),(-.088,-.055)],.062,'teal',.012)
        for x in (-.068,.068):
            drum(knee,'Fastener',(x,-.185,.035),.018,.016,'steel',.002,8)
        foot=control(root,'17  PLANT • Boot '+str(s),(0,0,0))
        box(foot,'Heavy traction sole',(0,-.076,.044),(.302,.431,.088),'black',.025)
        box(foot,'Rubber rain boot',(0,-.074,.137),(.291,.411,.188),'iron',.051)
        for sx in (-1,1):
            box(foot,'Boot seam',(sx*.144,-.097,.154),(.018,.138,.018),'teal',.003)
        box(foot,'Safety toe',(0,-.20,.12),(.29,.19,.123),'shadow',.033)
        for j in range(3):
            box(foot,'Tongue grip',(0,-.111+j*.046,.23),(.19,.023,.021),'black',.004)
            box(foot,'Moulded tread',((j-1)*.078,-.286,.032),(.036,.012,.037),'iron',.003)
        rig.append((s,upper,fore,elbow,hand,thigh,shin,knee,foot))
    animated=[body,head,hat,carriage,deck,rotor,flash]+eyes+[ctrl for m in rig for ctrl in m[1:]]
    # Directed arcs: alternate planted boots, a readable lift before the
    # charge, then a dropped stance with slack shoulders on defeat.
    for i,pose in enumerate(ROWS):
        body.location=(0,[0,-.012,-.012,0,.087,-.109,-.01,.063][i],[1.17,1.138,1.138,1.202,1.032,.972,1.057,.78][i])
        body.rotation_euler=(radians([0,7,7,-3,-10,25,-14,17][i]),radians([0,4,-4,0,0,0,12,16][i]),radians([3,7,-7,-8,-7,8,14,-7][i]))
        head.rotation_euler=(radians([0,-6,-6,-7,15,-16,-7,31][i]),radians([1,0,0,-6,-4,5,8,-8][i]),radians([-2,-7,7,8,7,-8,-22,4][i]))
        hat.rotation_euler.y=radians([0,1,-1,-4,0,-4,-13,12][i])
        for eye in eyes:eye.scale.z=[1,.87,.87,1.15,.65,.81,.54,.07][i]
        carriage.location=([0,.062,-.062,-.071,-.144,.026,.142,-.061][i],
           [-.554,-.614,-.614,-.55,-.486,-.782,-.474,-.421][i],
           [.644,.662,.662,.728,.838,.485,.594,.308][i])
        carriage.rotation_euler=(radians([0,-4,-3,3,4,-7,12,-4][i]),radians([7,-6,11,-12,-18,0,22,-4][i]),radians([0,7,-7,-10,-7,4,17,-3][i]))
        deck.rotation_euler.x=radians([4,-4,3,-7,-18,15,7,0][i])
        rotor.rotation_euler.x=radians([0,12,22,3,16,33,22,4][i])
        flash.scale=(1,1,1) if i==4 else (.0001,.0001,.0001)
        for s,upper,fore,elbow,hand,thigh,shin,knee,foot in rig:
            shoulder=body.location+body.rotation_euler.to_matrix()@Vector((s*.364,-.025,.095))
            wrist=carriage.location+carriage.rotation_euler.to_matrix()@hand.location
            elbow.location=(shoulder+wrist)*.5+Vector((s*[.17,.181,.181,.19,.219,.081,.191,.142][i],.046,[ -.119,-.131,-.131,-.1,-.062,-.012,-.109,-.131][i]))
            segment(upper,shoulder,elbow.location)
            segment(fore,elbow.location,wrist)
            step=s if i==1 else (-s if i==2 else 0)
            lift=.12 if step<0 else 0
            runner=.279*step
            plant=(s*[.207,.198,.198,.235,.28,.23,.246,.275][i],runner+[s*.049,0,0,0,-s*.16,s*.211,-s*.108,-.045][i],lift)
            foot.location=plant
            foot.rotation_euler.z=s*radians([11,5,5,7,16,10,13,19][i])
            knee.location=(s*[.233,.206,.206,.209,.307,.284,.279,.304][i],-.081+runner*.73-[0,.036,.036,-.061,.092,.143,.087,.124][i]+[0,0,0,0,-s*.091,s*.177,-s*.096,0][i],
                [.459,.447,.447,.474,.387,.365,.411,.294][i]+lift*.61)
            segment(thigh,body.location+body.rotation_euler.to_matrix()@Vector((s*.146,0,-.293)),knee.location)
            segment(shin,knee.location,(plant[0],plant[1],lift+.134))
        for c in animated:
            for attr in ['location','rotation_euler','scale']:
                c.keyframe_insert(data_path=attr,frame=i+1)
    return root

def render():
    global M
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.samples=N
    scene.cycles.seed=SEED
    scene.cycles.use_denoising=True
    scene.cycles.max_bounces=3
    scene.render.threads_mode='FIXED'
    scene.render.threads=5
    scene.render.resolution_x=scene.render.resolution_y=CELL
    scene.render.resolution_percentage=100
    scene.render.film_transparent=True
    scene.render.image_settings.file_format='PNG'
    scene.render.image_settings.color_mode='RGBA'
    scene.render.image_settings.color_depth='8'
    scene.render.filter_size=1.0
    scene.view_settings.look='AgX - Medium High Contrast'
    scene.world=bpy.data.worlds.new('Clouded morning • Salmon Creek')
    scene.world.color=(.18,.2,.24)
    scene.frame_start=1
    scene.frame_end=8
    scene.render.fps=10
    for n,key in enumerate(ROWS):
        scene.timeline_markers.new(key,frame=n+1)
    bpy.ops.object.camera_add(location=(0,-8,HEIGHT/2))
    cam=bpy.context.object
    cam.name='Level orthographic camera • 144px idle'
    cam.data.type='ORTHO'
    cam.data.ortho_scale=SCALE
    cam.rotation_euler=(pi/2,0,0)
    scene.camera=cam
    for pos,energy,size,color,name in [
        ((-2.6,-3.3,4.0),335,2.7,(1,.86,.66),'Key'),
        ((2.4,-3.0,1.5),218,2.4,(.68,.86,1.0),'Rain fill'),
        ((.2,2.0,3.4),410,2,(.74,1.0,.99),'Storm rim')]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        l=bpy.context.object
        l.name=name
        l.data.energy,l.data.size,l.data.color=energy,size,color
        l.rotation_euler=(Vector((0,0,.91))-l.location).to_track_quat('-Z','Y').to_euler()
    M=paint()
    root=model()
    scene.frame_set(1)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(SRC),compress=True)
    FRAMES.mkdir(exist_ok=True)
    single='--sample' in sys.argv
    for row in range(8):
        scene.frame_set(row+1)
        for col in range(8):
            if single and col not in [0,1,2,4]:continue
            root.rotation_euler.z=col*pi/4
            scene.render.filepath=str(FRAMES / f'frame_{row}_{col}.png')
            start=time.monotonic()
            bpy.ops.render.render(write_still=True)
            print(f'Pose {row} view {col} {time.monotonic()-start:.2f}s',flush=True)

def file_hash(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()

def pack():
    # No per-cell scaling, registration adjustments, painting or cropping.
    from PIL import Image, ImageChops, ImageDraw
    atlas = Image.new('RGBA',(8*CELL,8*CELL))
    sheet = Image.new('RGB',(8*CELL,8*CELL),(25,45,53))
    draw = ImageDraw.Draw(sheet)
    frames,records = [],[]
    for r,row in enumerate(ROWS):
        for c,direction in enumerate(DIRS):
            with Image.open(FRAMES / f'frame_{r}_{c}.png') as image:
                if image.size != (CELL,CELL) or image.mode != 'RGBA':
                    raise ValueError(f'Unexpected render type for {row} {direction}')
                frame=image.copy()
            alpha=frame.getchannel('A')
            bounds=alpha.point(lambda a: 255 if a>=128 else 0).getbbox()
            padding=alpha.getbbox()
            if not bounds or not padding or min(*padding[:2],CELL-max(padding[2:]))<4:
                raise ValueError(f'Blank or clipped: {row} {direction}, {padding}')
            if bounds[3]!=168:
                raise ValueError(f'Foot contact failed: {row} {direction}, {bounds}')
            x,y=c*CELL,r*CELL
            atlas.paste(frame,(x,y))
            sheet.paste(frame,(x,y),alpha)
            draw.text((x+7,y+9),row+' / '+direction,fill=(217,227,210))
            draw.line((x+6,y+168,x+CELL-6,y+168),fill=(50,81,81))
            draw.line((x+6,y+176,x+CELL-6,y+176),fill=(44,63,63))
            frames.append(frame)
            records.append(dict(index=r*8+c,row=r,column=c,state=row,direction=direction,
                opaque_bbox_xyxy_exclusive=list(bounds),alpha_bbox_xyxy_exclusive=list(padding),
                sha256_rgba=hashlib.sha256(frame.tobytes()).hexdigest()))
    if len(set(rec['sha256_rgba'] for rec in records))!=64:
        raise ValueError('Duplicate pose or facing')
    gait=[]
    for c in range(8):
        delta=ImageChops.difference(frames[8+c],frames[16+c]).convert('RGB')
        rgb=delta.get_flattened_data() if hasattr(delta,'get_flattened_data') else delta.getdata()
        gait.append(sum(max(px)>10 for px in rgb))
    if min(gait)<500:
        raise ValueError(f'Insufficient authored gait motion: {gait}')
    front=records[0]['opaque_bbox_xyxy_exclusive']
    height=front[3]-front[1]
    if height!=144:
        raise ValueError(f'Review measured idle height change: {height}')
    px=HEIGHT/height
    atlas.save(ATLAS,optimize=True)
    sheet.save(OUT/'contact_sheet.png')
    meta={
        'asset_id':ATLAS.stem,'schema_version':2,
        'source':'res://assets/source/blender/'+SRC.name,
        'source_script':'res://tools/blender/'+Path(__file__).name,
        'runtime_atlas':'res://assets/sprites/enemies/atlases/'+ATLAS.name,
        'authoring':'Original articulated Blender sculpt inspired by the project’s Mutant Groundskeeper concept. Storm slicker, parks badges, hand-cut 07 lettering, broken face shield, hardhat, work boots, grooming deck and pack modeled as geometry. No outside assets, textures or fonts.',
        'license':'Original Cobie Nukem asset under repository license',
        'blender_version':'5.2.0 LTS','renderer':f'Cycles CPU, {N} samples, denoising, seed {SEED}, AgX medium high contrast',
        'grid':[8,8],'cell_size':[CELL,CELL],'atlas_size':list(atlas.size),
        'direction_order':DIRS,'direction_yaw_degrees':list(range(0,360,45)),
        'pose_rows':ROWS,'directional_reaction_rows':[3,4,5,6,6,3,7],
        'reaction_orientation':'All reactions retain the directional column',
        'reaction_pose_aliases':{'hurt':'stagger','milestone':'alert'},
        'opaque_alpha_threshold':128,'opaque_frame_height':height,'feet_baseline_px':front[3],
        'feet_baseline_convention':'Exclusive lower edge of the lower boot, measured from cell top in all 64 frames.',
        'intended_world_height':HEIGHT,'pixel_size':px,'sprite_position_y':(front[3]-CELL/2)*px,
        'visual_root_local_y':0.0,'collision_policy':'Original 1.85 m capsule preserved. Grooming deck and elbow pads remain noncolliding.',
        'camera':{'projection':'orthographic','ortho_scale_m':SCALE,'position_m':[0,-8,HEIGHT/2],
                  'target_m':[0,0,HEIGHT/2],'fixed_for_all_frames':True},
        'lighting':'Warm upper-left key, cool fill, blue-green rim, transparent film, no floor',
        'filter':'linear_mipmap','alpha_mode':'alpha_cut_discard','compression':'lossless','mipmaps':True,
        'animation_fps':10.0,'far_animation_fps':4.0,'far_distance':28.0,
        'gait_changed_pixels_over_10_rgb':gait,'source_sha256':file_hash(SRC),
        'source_script_sha256':file_hash(Path(__file__)),'atlas_sha256':file_hash(ATLAS),
        'frames':records,
    }
    ATLAS.with_suffix('.json').write_text(json.dumps(meta,indent=2)+'\n')
    print(json.dumps({k:v for k,v in meta.items() if k!='frames'},indent=2))


if __name__ == '__main__':
    if '--pack' in sys.argv:
        pack()
    else:
        import bpy
        from mathutils import Vector
        render()
