"""Rain check • Parks Dept. squirrel patrol, original articulated Blender asset.
Build offline: blender --factory-startup -b --disable-autoexec --python-exit-code 1
    -P build_salmon_squirrel_atlas.py -- --out /path/to/staging
Pack: python3 build_salmon_squirrel_atlas.py --pack --out /path/to/staging
The blend holds an editable eight-pose rig. Frame 1 is front rest. Yaw the
top-level control to inspect a different facing. All measurements in meters.
"""
from pathlib import Path
from math import pi, cos, sin, radians
import json, hashlib, sys, time
OUT = Path(sys.argv[sys.argv.index('--out') + 1]) if '--out' in sys.argv else Path(__file__).resolve().parent
OUT.mkdir(exist_ok=True, parents=True)
SRC = OUT / 'salmon_creek_squirrel.blend'
ATLAS = OUT / 'salmon_creek_squirrel_foundry.png'
FRAMES = OUT / 'renders'
ROWS = ['idle','locomotion_a','locomotion_b','alert','telegraph','attack','stagger','death']
DIRS = ['front','front_left','left','back_left','back','back_right','right','front_right']
CELL = 192
HEIGHT = .92
SCALE = CELL * HEIGHT / 128
N = 48
SEED = 1841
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
      'orangefur':material('Autumn • face and paws',(.535,.148,.034),.03,.81),
      'chestnut':material('Umber undercoat',(.232,.047,.009),.02,.89),
      'brown':material('Bitter chocolate fur',(.084,.019,.009),.02,.88),
      'flax':material('Warm cheek fur',(.92,.509,.188),.0,.85),
      'cream':material('Winter muzzle',(.96,.833,.57),.0,.79),
      'ginger':material('Rust fur catches',(.86,.271,.031),.02,.85),
      'lining':material('Velvet inner ears',(.71,.153,.089),.0,.89),
      'vest':material('Lemon yellow oilskin',(.94,.54,.011),.08,.41),
      'iris':material('Caramel iris',(.61,.119,.019),.18,.26),
      'ink':material('Glassy dark pupil',(.008,.003,.004),.14,.18),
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

def plume(p):
    """Swept S-curve with a cream brush stripe, chestnut heart and feathered guard hairs."""
    anchor=control(p,'02  SWEEP • Brush',(0,.089,.306))
    path=[(0,0,.046),(.111,.028,.067),(.234,.091,.095),(.341,.185,.123),
          (.406,.30,.139),(.402,.411,.148),(.351,.483,.132),(.267,.505,.102),
          (.199,.476,.063),(.167,.419,.035),(.179,.38,.002)]
    count=24
    verts=[];faces=[]; bind=[]
    for j,(x,z,r) in enumerate(path):
        ax,az,_=path[max(0,j-1)]
        bx,bz,_=path[min(len(path)-1,j+1)]
        dx,dz=bx-ax,bz-az
        mag=(dx*dx+dz*dz)**.5
        tx,tz=dx/mag,dz/mag
        for i in range(count):
            u=i*TAU/count
            spread=r*(1+.055*sin(5*u+.25*j))
            verts.append((x+spread*tz*cos(u),spread*.78*sin(u),z-spread*tx*cos(u)))
            if j:
                b=(j-1)*count
                k=(i+1)%count
                faces.append((b+i,b+k,b+k+count,b+i+count))
                distance=min(i,count-1-i)
                mat='cream' if j>=8 or distance<=1 and j>=4 else 'flax' if distance==2 or j>=7 else 'ginger' if distance<5 else 'orangefur' if distance<8 else 'chestnut'
                bind.append(mat)
        if j in range(2,8):
            for i,angle in enumerate([-.45,-1.14,-1.76,-2.33,.44,1.05,1.67,2.27]):
                dx=r*tz*cos(angle)
                dz=-r*tx*cos(angle)
                dy=r*.78*sin(angle)
                length=.119 if j<7 else .076
                tip=(x+dx*1.20+tx*length,dy*1.24,z+dz*1.18+tz*length)
                col=['cream','flax','ginger','chestnut'][i%4]
                tuft(anchor,'Tail • guard hair',(x+dx*.79,dy*.84,z+dz*.79),tip,(.029,.021),col)
    obj=mesh(anchor,'Brush • sculpted curl',(0,0,0),verts,faces,'chestnut')
    cols=['chestnut','orangefur','ginger','flax','cream']
    for mat in cols[1:]:obj.data.materials.append(M[mat])
    for face,mat in zip(obj.data.polygons,bind):
        face.material_index=cols.index(mat)
        face.use_smooth=True
    return anchor

def trooper_head(body):
    head=control(body,'04  LOOK • Head',(0,-.048,.237))
    ell(head,'Crown',(0,0,.007),(.348,.296,.290),'orangefur',24,18)
    ell(head,'Nape',(0,.069,-.056),(.311,.189,.19),'chestnut')
    ell(head,'Cheek ruff',(0,-.038,-.035),(.39,.25,.207),'orangefur',20)
    ell(head,'Chin',(0,-.11,-.096),(.178,.136,.094),'cream')
    ell(head,'Mouth',(0,-.177,-.098),(.093,.048,.052),'brown')
    for s in (-1,1):
        box(head,'Ivory incisor',(s*.012,-.198,-.094),(.021,.02,.036),'ivory',.004)
    ears=[];eyes=[]
    for s in (-1,1):
        def pair(poly):return [(s*x,z) for x,z in poly]
        ear=control(head,'05  LISTEN • Ear '+str(s),(s*.116,.012,.085))
        panel(ear,'Ear • terracotta rim',(0,0,0),pair([(-.04,.015),(.016,.085),(.076,.154),(.082,.069),(.066,.002),(.015,-.04)]),.055,'chestnut',.013)
        panel(ear,'Ear • fur lining',(0,-.028,0),pair([(-.012,.012),(.054,.117),(.054,.048),(.039,.007)]),.015,'lining',.005)
        tuft(ear,'Ear • tassel',(s*.048,.003,.095),(s*.084,.01,.169),(.018,.014),'brown')
        tuft(ear,'Ear • flyaway',(s*.049,.006,.085),(s*.095,.01,.146),(.013,.012),'ginger')
        ears.append(ear)
        for n,(z,t) in enumerate([(-.008,.197),(-.043,.218),(-.077,.199)]):
            tuft(head,'Cheek • ruff',(s*.117,-.079,z+.016),(s*t,-.046,z),(.038,.029),['ginger','flax','cream'][n])
        ell(head,'Biscuit cheek',(s*.089,-.105,-.050),(.168,.101,.103),'flax')
        ell(head,'Whisker pad',(s*.043,-.151,-.063),(.107,.087,.077),'cream')
        for x,z in [(.065,-.062),(.059,-.074),(.078,-.069)]:
            ell(head,'Freckle',(s*x,-.193+(x-.062)*.38,z),(.008,.01,.008),'brown',8,6)
        eye=control(head,'06  SQUINT • Eye '+str(s),(s*.079,-.127,.007))
        eye.rotation_euler.z=s*.33
        eye.rotation_euler.y=-s*.306
        ell(eye,'Dark eye socket',(0,0,0),(.105,.06,.113),'brown')
        ell(eye,'Ivory sclera',(0,-.013,0),(.098,.055,.094),'cream')
        ell(eye,'Iris',(-s*.008,-.038,.004),(.068,.031,.083),'iris')
        ell(eye,'Pupil',(-s*.01,-.051,.006),(.047,.024,.074),'ink')
        ell(eye,'Sky catchlight',(-s*.01-.011,-.061,.02),(.021,.008,.021),'light',10,6)
        eyes.append(eye)
        panel(head,'Furrowed brow',(0,-.174,0),pair([(.012,.03),(.121,.072),(.145,.043),(.118,.046),(.026,.005)]),.026,'brown',.006)
        # Brass aviator goggles sit on a leather band above the expressive eyes.
        glass=control(head,'Goggles • angled cup',(s*.081,-.12,.121))
        glass.rotation_euler.x=-.40
        glass.rotation_euler.z=s*.28
        drum(glass,'Goggle seal',(0,0,0),.078,.068,'black',.006,16)
        ring(glass,'Brass rim',(0,-.036,0),.070,.057,.027,'steel',20)
        ring(glass,'Knurled lens • hard stop',(0,-.048,0),.058,.052,.009,'copper',20)
        drum(glass,'Polarized lens',(0,-.041,0),.056,.017,'amber',.004,20)
        stripe(glass,'Reflected strip',(-.042,-.052,-.014),(.001,-.052,.046),.009,.004,'ivory')
        stripe(glass,'Reflected strip • narrow',(-.029,-.052,-.017),(.009,-.052,.037),.003,.003,'ivory')
        for a in (-1.11,1.11):
            drum(glass,'Lens hinge',(.068*sin(a),-.048,.068*cos(a)),.009,.012,'iron',.001,8)
        box(head,'Leather keeper',(s*.158,-.004,.076),(.039,.206,.06),'brown',.009)
        box(head,'Headband buckle',(s*.178,-.04,.076),(.018,.051,.051),'steel',.005)
    box(head,'Goggles • bridge',(0,-.144,.122),(.055,.032,.028),'iron')
    box(head,'Goggles • loop',(0,.108,.068),(.263,.049,.051),'brown',.011)
    ell(head,'Nose bridge',(0,-.136,-.013),(.076,.085,.121),'ginger')
    ell(head,'Button nose',(0,-.201,-.044),(.061,.043,.039),'ink',12)
    ell(head,'Nose shine',(-.011,-.221,-.039),(.013,.005,.006),'steel',8,6)
    for j in range(3):
        x=.024*(j-1)
        tuft(head,'Crown crest',(x,-.035,.128),(x+.035,-.007,.175+.019*(j%2)),(.023,.024),'ginger')
    for s in (-1,1):
        for j in range(2):
            stripe(head,'Whisker',(s*.066,-.169,-.06-j*.009),(s*.19,-.152,-.035-j*.043),.003,.002,'brown')
    return head,ears,eyes

def outfit(body):
    ell(body,'Parka • storm shell',(0,0,-.039),(.302,.227,.285),'teal',20)
    ell(body,'Parka • road yellow front',(0,-.029,-.018),(.322,.217,.268),'vest',20)
    drum(body,'Turned collar',(0,-.012,.094),.12,.06,'teal',.009,16,'z')
    box(body,'Front zip',(0,-.138,-.018),(.018,.01,.202),'iron',.003)
    box(body,'Zip pull',(0,-.15,.039),(.025,.008,.041),'steel',.003)
    drum(body,'Broad belt',(0,.0,-.133),.144,.067,'brown',.009,16,'z')
    box(body,'Buckle',(0,-.148,-.133),(.075,.018,.057),'steel')
    box(body,'Buckle • center',(0,-.16,-.133),(.049,.009,.034),'iron')
    for s in (-1,1):
        shoulder=(s*.126,-.071,.072)
        waist=(s*.04,-.132,-.102)
        stripe(body,'Crossed webbing',shoulder,waist,.047,.027,'iron')
        stripe(body,'Reflective piping',(s*.123,-.089,.069),(s*.052,-.149,-.089),.018,.011,'ivory')
        box(body,'Waxed pouch',(s*.12,-.093,-.128),(.087,.084,.094),'teal',.012)
        for dx in (-.016,.016):
            box(body,'Safety tab',(s*.12+dx,-.136,-.152),(.007,.007,.026),'amber',.002)
        box(body,'Pouch flap',(s*.12,-.137,-.109),(.088,.023,.044),'mint')
        drum(body,'Press stud',(s*.12,-.153,-.118),.011,.012,'ivory',.001,8)
    box(body,'Storm pack',(0,.119,-.004),(.205,.094,.19),'teal',.024)
    box(body,'Pack • high viz stripe',(0,.171,-.03),(.179,.012,.059),'vest')
    box(body,'Pack • reflective stripe',(0,.18,-.026),(.179,.007,.023),'ivory',.002)
    box(body,'Ranger shoulder patch',(.083,-.145,.021),(.065,.014,.064),'teal',.01)
    drum(body,'Patch • paw pad',(.083,-.154,.012),.015,.008,'ivory',.001,8)
    for j in range(3):
        drum(body,'Municipal paw',(.083+j*.016-.016,-.156,.03+(.007 if j==1 else 0)),.006,.008,'ivory',.001,10)

def acorn(hand):
    nut=control(hand,'10  WINDUP • Signal acorn',(0,-.018,.108))
    ell(nut,'Acorn heart',(0,0,-.011),(.145,.145,.172),'amber',16)
    drum(nut,'Acorn • stripe',(0,0,-.031),.073,.031,'vest',.005,14,'z')
    drum(nut,'Acorn • lower cuff',(0,0,-.055),.056,.027,'copper',.004,12,'z')
    ringmat='iron'
    drum(nut,'Acorn • band',(0,0,.028),.086,.034,ringmat,.003,12,'z')
    ell(nut,'Acorn cap',(0,0,.047),(.166,.166,.103),'chestnut',14,8,False)
    for i in range(9):
        a=TAU*i/9
        ell(nut,'Acorn scale',(.061*cos(a),.061*sin(a),.054),(.043,.043,.052),'copper',8,6,False)
        v=box(nut,'Acorn facet',(.071*cos(a),.071*sin(a),-.019),(.014,.014,.065),'iron',.003)
        v.rotation_euler.z=a
        drum(nut,'Acorn rivet',(.086*cos(a),.086*sin(a),.027),.007,.011,'ivory',.001,8).rotation_euler.z=a+pi/2
    stem=drum(nut,'Acorn stem',(0,0,.104),.014,.052,'brown',.002,10,'z')
    stem.rotation_euler.y=.34
    lamp=control(nut,'11  NOTICE • Windup light',(.008,0,.128))
    ell(lamp,'Signal corona',(0,0,0),(.075,.075,.075),'orange')
    ell(lamp,'Hot spot',(0,-.032,0),(.038,.018,.045),'light')
    return nut,lamp

def limb(p,name,kind):
    v=control(p,name,(0,0,0))
    if kind=='arm':
        ell(v,'Jacket sleeve',(0,0,.43),(.112,.112,1.29),'teal')
        drum(v,'Oilskin shoulder',(0,0,.36),.068,.47,'vest',.006,12,'z')
        drum(v,'Road stripe',(0,0,.61),.067,.13,'ivory',.003,12,'z')
    elif kind=='forearm':
        ell(v,'Forearm',(0,0,.47),(.089,.091,1.27),'orangefur')
        drum(v,'Wrister',(0,0,.71),.054,.45,'iron',.006,12,'z')
        drum(v,'Wrister • trim',(0,0,.56),.055,.11,'amber',.004,12,'z')
    elif kind=='thigh':
        ell(v,'Trouser leg',(0,0,.45),(.125,.131,1.36),'teal')
        drum(v,'Leg stripe',(0,0,.63),.072,.16,'amber',.005,12,'z')
    elif kind=='shin':
        ell(v,'Shin',(0,0,.51),(.092,.086,1.3),'orangefur')
        drum(v,'Boot cuff',(0,0,.77),.061,.39,'iron',.007,12,'z')
        drum(v,'Reflective cuff',(0,0,.59),.06,.12,'ivory',.003,12,'z')
    return v

def segment(v,a,b):
    ray=Vector(b)-Vector(a)
    v.location=a
    v.rotation_euler=ray.to_track_quat('Z','Y').to_euler()
    v.scale.z=ray.length

def model():
    root=control(None,'01  TURN • Parks Dept. Squirrel Trooper',(0,0,0))
    root['source_license']='Project-original geometry, clothing, canted brass goggles and swept tail. Repository license.'
    root['scale_m']=HEIGHT
    root['atlas_contract']='8 directions × 8 poses, fixed 192 px cells, grounded footwear'
    root['frame_order']=', '.join(ROWS)
    tail=plume(root)
    body=control(root,'03  LEAN • Shoulder girdle',(0,0,.438))
    outfit(body)
    head,ears,eyes=trooper_head(body)
    limbs=[]
    for s in (-1,1):
        arm=limb(body,'07  LIFT • Sleeve '+str(s),'arm')
        fore=limb(body,'08  SWING • Wrist '+str(s),'forearm')
        hand=control(body,'09  TOSS • Paw '+str(s),(0,0,0))
        ell(hand,'Palm',(0,0,0),(.11,.115,.095),'brown')
        for d in [-1,0,1]:
            ell(hand,'Finger',(d*.033,-.042,.018),(.035,.045,.069),'orangefur',12,8)
        ell(hand,'Thumb',(-s*.053,-.01,.024),(.047,.059,.064),'chestnut')
        if s==-1:
            nut,lamp=acorn(hand)
        thigh=limb(root,'12  STEP • Thigh '+str(s),'thigh')
        shin=limb(root,'13  LAND • Shin '+str(s),'shin')
        knee=control(root,'14  BRACE • Knee '+str(s),(0,0,0))
        ell(knee,'Knee shield',(0,-.029,0),(.123,.102,.12),'iron',12,8)
        drum(knee,'Outer pin',(s*.05,-.016,0),.029,.019,'steel',.005,10,'x')
        box(knee,'Pip',(0,-.08,.008),(.058,.007,.021),'amber')
        foot=control(root,'15  PLANT • Boot '+str(s),(0,0,0))
        box(foot,'Rubber sole',(0,-.041,.021),(.136,.196,.042),'black',.012)
        ell(foot,'Toecap',(0,-.056,.058),(.138,.179,.087),'chestnut',14,8)
        for d in [-1,0,1]:
            ell(foot,'Toe grip',(d*.036,-.117,.047),(.039,.047,.038),'flax',10,8)
        box(foot,'Laces',(0,-.065,.099),(.071,.028,.017),'ivory',.003)
        limbs.append((s,arm,fore,hand,thigh,shin,knee,foot))
    positions=[
        # elbows and wrists, relative to the shoulder girdle
        [(-.244,-.019,-.061),(-.335,-.126,.016),(.252,.008,-.06),(.283,-.122,-.143)],
        [(-.242,.036,-.063),(-.318,-.091,.011),(.249,-.099,-.037),(.183,-.231,.023)],
        [(-.23,-.117,-.018),(-.323,-.198,.047),(.245,.123,-.063),(.30,.219,-.127)],
        [(-.266,-.058,-.03),(-.324,-.153,.094),(.26,-.104,-.03),(.249,-.215,.014)],
        [(-.313,.043,.127),(-.341,.113,.275),(.266,-.109,.005),(.32,-.237,.059)],
        [(-.214,-.134,.09),(-.159,-.332,.114),(.284,.071,-.032),(.327,.199,-.116)],
        [(-.263,-.01,-.051),(-.302,-.14,-.123),(.25,.036,.079),(.313,.008,.198)],
        [(-.24,-.076,-.114),(-.303,-.103,-.081),(.228,-.011,-.115),(.312,-.081,-.074)]]
    moving=[body,head,tail,nut,lamp]+ears+eyes+[j for limbset in limbs for j in limbset[1:]]
    for i,pose in enumerate(ROWS):
        body.location=(0,[0,-.014,-.014,0,.008,-.036,0,.022][i],[.438,.415,.415,.453,.395,.37,.389,.271][i])
        body.rotation_euler=(radians([0,9,9,-5,-7,20,-15,18][i]),radians([0,-4,4,0,8,-7,14,-16][i]),radians([0,-8,8,2,-19,26,-11,2][i]))
        head.rotation_euler=(radians([0,-5,-5,-2,12,-11,-3,27][i]),radians([0,1,-1,6,-4,3,10,-7][i]),radians([0,7,-7,-5,15,-21,7,0][i]))
        tail.rotation_euler=(radians([0,-4,5,-6,-8,14,12,-10][i]),radians([5,13,-2,-6,10,9,23,24][i]),radians([29,32,28,22,32,32,16,12][i]))
        tail.location.z=body.location.z-.132+(.03 if i==7 else 0)
        tail.scale=([.886,.825,.902,.90,.829,.887,.820,.750][i],.93,[.943,.945,.923,.945,.91,.86,.82,.635][i])
        for j,s in enumerate([-1,1]):
            ears[j].rotation_euler.y=radians(s*[0,7,6,-10,18,10,22,38][i])
            eyes[j].scale.z=[1,.94,.94,1.09,.79,.76,.39,.065][i]
        nut.scale=(1,1,1) if i not in [5,7] else (.0001,.0001,.0001)
        nut.rotation_euler.y=radians([-8,-4,-11,-16,-10,11,-31,0][i])
        lamp.scale=(1,1,1) if i==4 else (.0001,.0001,.0001)
        for s,arm,fore,hand,thigh,shin,knee,foot in limbs:
            elbow,wrist=positions[i][0:2] if s<0 else positions[i][2:4]
            segment(arm,(s*.119,0,.054),elbow)
            segment(fore,elbow,wrist)
            hand.location=wrist
            hand.rotation_euler.x=radians(71 if i==5 and s==-1 else 0)
            step=s if i==1 else (-s if i==2 else 0)
            lift=.063 if step<0 else 0
            runner=.126*step
            plant=(s*[.116,.092,.092,.103,.162,.156,.168,.165][i],runner+[0,0,0,0,-s*.073,s*.075,-s*.047,-.054][i],lift)
            foot.location=plant
            foot.rotation_euler.z=s*radians([10,5,5,7,17,12,11,21][i])
            knee.location=(s*[.119,.109,.109,.096,.147,.144,.165,.181][i],-.053+runner*.76,[.175,.177,.177,.188,.161,.142,.15,.107][i]+lift*.67)
            segment(thigh,body.location + body.rotation_euler.to_matrix()@Vector((s*.082,0,-.125)),knee.location)
            segment(shin,knee.location,(plant[0],plant[1],lift+.061))
        for c in moving:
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
    cam.name='Level orthographic camera • 128px idle'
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
        l.rotation_euler=(Vector((0,0,.65))-l.location).to_track_quat('-Z','Y').to_euler()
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
            if bounds[3]!=160:
                raise ValueError(f'Foot contact failed: {row} {direction}, {bounds}')
            x,y=c*CELL,r*CELL
            atlas.paste(frame,(x,y))
            sheet.paste(frame,(x,y),alpha)
            draw.text((x+7,y+9),row+' / '+direction,fill=(217,227,210))
            draw.line((x+6,y+160,x+CELL-6,y+160),fill=(50,81,81))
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
    if height!=128:
        raise ValueError(f'Review measured idle height change: {height}')
    px=HEIGHT/height
    atlas.save(ATLAS,optimize=True)
    sheet.save(OUT/'contact_sheet.png')
    meta={
        'asset_id':ATLAS.stem,'schema_version':2,
        'source':'res://assets/source/blender/'+SRC.name,
        'source_script':'res://tools/blender/'+Path(__file__).name,
        'runtime_atlas':'res://assets/sprites/enemies/atlases/'+ATLAS.name,
        'authoring':'Original sculpted Blender mesh and keyed rig inspired by the project’s Squirrel Trooper concept. Oilskin jacket, stamped paw insignia, swept plume, goggles and acorn modeled as geometry. No outside assets, textures or fonts.',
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
        'visual_root_local_y':0.0,'collision_policy':'Original 0.92 m high capsule at 0.46 m offset retained. Tail, acorn and fur tips remain noncolliding.',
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
