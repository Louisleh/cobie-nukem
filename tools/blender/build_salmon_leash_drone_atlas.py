"""Rain check • Parks Dept. municipal leash warden, original articulated Blender asset.
Build offline: blender --factory-startup -b --disable-autoexec --python-exit-code 1
    -P build_salmon_leash_drone_atlas.py -- --out /path/to/staging
Pack: python3 build_salmon_leash_drone_atlas.py --pack --out /path/to/staging
The blend holds an editable eight-pose rig. Frame 1 is front rest. Yaw the
top-level control to inspect a different facing. All measurements in meters.
"""
from pathlib import Path
from math import pi, cos, sin, radians
import json, hashlib, sys, time
OUT = Path(sys.argv[sys.argv.index('--out') + 1]) if '--out' in sys.argv else Path(__file__).resolve().parent
OUT.mkdir(exist_ok=True, parents=True)
SRC = OUT / 'salmon_creek_leash_drone.blend'
ATLAS = OUT / 'salmon_creek_leash_drone_foundry.png'
FRAMES = OUT / 'renders'
ROWS = ['idle','locomotion_a','locomotion_b','alert','telegraph','attack','stagger','death']
DIRS = ['front','front_left','left','back_left','back','back_right','right','front_right']
CELL = 192
HEIGHT = 1.16
SCALE = CELL * HEIGHT / 104
N = 48
SEED = 4617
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
      'glass':material('Smoked optical glass',(.045,.004,.009),.45,.16),
    }

def model():
    root=control(None,'01  TURN • Parks Dept. Rain Check K9',(0,0,0))
    root['source_license']='Project-original procedural meshes and materials. Repository license.'
    root['scale_m']=HEIGHT
    root['atlas_contract']='8 directions × 8 rows, fixed 192 px cells, unshifted camera'
    root['frame_order']=', '.join(ROWS)
    # A reinforced retractable-leash spool and two iron arresting jaws.
    drum(root,'Vertical spool • steel kingpin',(0,.018,.285),.092,.45,'iron',.008,12,'z')
    drum(root,'Spring cassette',(0,.018,.24),.149,.153,'copper',.008,16,'z')
    for k in range(3):
        drum(root,'Spool rib',(0,.018,.202+k*.042),.153,.016,'black',.003,16,'z')
    drum(root,'Rubber landing buffer',(0,.018,.069),.121,.105,'black',.01,12,'z')
    drum(root,'Heel • world reference',(0,.018,.021),.139,.042,'steel',.004,12,'z')
    drum(root,'Lower jaw drive',(0,0,.34),.186,.078,'teal',.006,12,'z')
    body=control(root,'02  PITCH • Optical bridge',(0,0,.665))
    def armor(name,y,d,w,h,k,mat,z=0):
        return panel(body,name,(0,y,z),[(-w+k,-h),(w-k,-h),(w,-h+k),(w,h-k),
                      (w-k,h),(-w+k,h),(-w,h-k),(-w,-h+k)],d,mat,.019)
    armor('Pressure shell',.012,.605,.431,.289,.13,'iron')
    armor('Teal structural wrap',-.069,.392,.449,.303,.142,'teal')
    armor('Split stripe • cream reveal',-.286,.061,.416,.282,.134,'ivory')
    armor('Mask • black gasket',-.343,.112,.383,.25,.1,'black')
    armor('Rear service housing',.304,.199,.371,.24,.1,'teal')
    armor('Rear utility hatch',.411,.057,.295,.198,.083,'iron')
    box(body,'Padded crown',(0,.018,.305),(.54,.398,.082),'mint',.028)
    box(body,'Amber crown stripe',(0,.018,.351),(.206,.42,.039),'amber',.01)
    box(body,'Underbite',(0,-.338,-.204),(.43,.195,.111),'copper',.027)
    for i in range(-2,3):
        box(body,'PA grille',(i*.066,-.439,-.204),(.035,.02,.068),'black',.005)
    # The big brass iris and hot red single eye remain legible at 30px.
    drum(body,'Optics • scalloped housing',(0,-.382,.019),.231,.15,'iron',.014,12)
    ring(body,'Optics • brass stop',(0,-.465,.021),.209,.166,.052,'amber',16)
    ring(body,'Optics • rubber hood',(0,-.483,.021),.17,.137,.059,'black',20)
    drum(body,'Optics • wine glass',(0,-.48,.021),.144,.034,'glass')
    eye=control(body,'03  IRIS • Ticket scanner',(0,-.513,.021))
    drum(eye,'Red sensor',(0,0,0),.117,.031,'red',.009,20)
    drum(eye,'Aperture',(0,-.021,0),.069,.024,'black',.003,12)
    drum(eye,'Aperture • exposed diode',(0,-.038,0),.042,.016,'orange',.003,12)
    drum(eye,'Catchlight',(-.041,-.049,.046),.024,.008,'light',.002,12)
    # Raised K-9 stamping faces backwards. Numerals are strokes, not a font.
    box(body,'Fleet ID • porcelain rear plaque',(0,.451,.068),(.348,.037,.173),'ivory',.016)
    for x,z,w,h,a in [(.119,.069,.024,.128,0),(.074,.096,.026,.088,-42),(.071,.039,.026,.092,40),
                        (.003,.07,.042,.019,0),(-.06,.097,.024,.069,0),(-.125,.069,.024,.127,0),
                        (-.095,.127,.074,.02,0),(-.095,.067,.074,.022,0),(-.095,.012,.074,.019,0)]:
        v=box(body,'Fleet K9 stroke',(x,.474,z),(w,.008,h),'black',.001)
        v.rotation_euler.y = radians(a)
    for j in range(5):
        box(body,'Tail vent',((j-2)*.073,.447,-.094),(.036,.026,.095),'black',.005)
    # Twin leaves close like a camera shutter around the eye as a ticket is issued.
    corona=control(body,'10  STROBE • Citation ring',(0,-.548,.021))
    ring(corona,'Red annulus',(0,0,0),.169,.128,.025,'red',20)
    for n in range(8):
        a=n*TAU/8
        ray=panel(corona,'Star • signal facet',(0,-.021,0),
                  [(.154,-.027),(.228 if n%2==0 else .188,0),(.154,.027)],.012,'orange',.002)
        ray.rotation_euler.y=a
    drum(corona,'Citation flash',(0,-.035,0),.082,.013,'light',.002,12)
    # Overlapping heat fins and hand-cut witness marks keep the profile distinct.
    for x in (-.125, .125):
        box(body,'Service hinge',(x,.382,.233),(.16,.125,.063),'steel',.01)
    ctrls = []
    for sign in (-1,1):
        def side(points): return [(sign*x,z) for x,z in points]
        # Two dog-ear aerials, each tipped in parking-inspector orange.
        ear=control(body,'04  FOLD • Aerial '+str(sign),(sign*.262,.04,.236))
        panel(ear,'Clipped ear', (0,0,0),side([(-.051,0),(.049,-.015),(.175,.193),(.154,.274),(.043,.228)]),.163,'iron',.012)
        panel(ear,'Ear • reflective laminate',(0,-.077,0),side([(-.024,.032),(.049,.027),(.148,.191),(.139,.24),(.061,.207)]),.03,'amber')
        panel(ear,'Ear • ivory notch',(0,.082,0),side([(.042,.108),(.098,.1),(.148,.19),(.115,.22),(.053,.178)]),.018,'ivory')
        panel(body,'Eyebrow • amber',(0,-.403,.012),side([(.027,.167),(.324,.26),(.379,.178),(.265,.109),(.173,.128)]),.094,'amber',.013)
        panel(body,'Curved cheek • ochre',(0,-.385,0),side([(.236,.085),(.38,.138),(.393,-.083),(.226,-.226),(.195,-.087)]),.116,'copper',.013)
        panel(body,'Cream inspection slash',(0,-.45,0),side([(.227,-.018),(.38,.062),(.38,.0),(.227,-.08)]),.018,'ivory',.003)
        drum(body,'Cheek screw',(sign*.294,-.464,-.106),.025,.029,'steel',.003,8)
        drum(body,'Shoulder swivel',(sign*.421,.018,.077),.127,.16,'iron',.009,12,'x')
        # Rear cooling slots and tail lamps.
        box(body,'Rear tail position lamp',(sign*.238,.446,.054),(.056,.032,.146),'orange')
        for j in range(3):
            box(body,'Side gill',(sign*.445,-.147+j*.073,-.079),(.031,.039,.127),'black')
        # A chimney and trailing brake fin break up the side silhouette.
        fin=panel(body,'Brake fin • bent trailing edge',(sign*.254,.355,.042),
            [(-.069,-.181),(.156,-.161),(.282,.149),(.252,.219),(.051,.122),(-.069,.071)],.092,'teal',.014)
        fin.rotation_euler.z=pi/2
        bevel=panel(body,'Brake fin • signal cap',(sign*.302,.355,.042),
            [(.137,.083),(.229,.042),(.279,.15),(.249,.217),(.138,.167)],.018,'amber',.006)
        bevel.rotation_euler.z=pi/2
        for offset in [0,.069]:
            stripe=box(body,'Brake fin • chevron',(sign*.316,.547+offset,.142),(.016,.029,.105),'black',.003)
            stripe.rotation_euler.x=-.28
        # Forked mechanical paws wrap around the spool, free to open.
        jaw=control(root,'05  GRIP • Arresting paw '+str(sign),(sign*.254,-.114,.453))
        drum(jaw,'Jaw pivot',(0,0,0),.082,.203,'steel',.005,12)
        drum(jaw,'Jaw pivot inset',(0,-.109,0),.046,.028,'black',.002,8)
        panel(jaw,'Leash clamp',(0,0,0),side([(-.038,-.02),(.051,.017),(.126,-.164),(.055,-.34),(-.093,-.374),(-.104,-.315),(-.009,-.255),(.016,-.171)]),.133,'iron',.012)
        panel(jaw,'Inspection toe',(0,-.072,0),side([(.106,-.174),(.045,-.331),(-.078,-.356),(-.085,-.319),(.01,-.261),(.045,-.162)]),.022,'amber',.005)
        # Cantilevered lift fans hinge, feather and counter-rotate independently.
        arm=control(body,'06  BANK • Wing '+str(sign),(sign*.403,.025,.063))
        panel(arm,'Lift arm',(0,0,0),side([(-.045,-.044),(.30,-.073),(.31,.044),(.126,.125),(-.04,.055)]),.156,'teal')
        box(arm,'Lift arm • ivory inlay',(sign*.139,-.081,.004),(.225,.016,.052),'ivory')
        fan=control(arm,'07  FEATHER • Duct '+str(sign),(sign*.315,.0,.048))
        ring(fan,'Rim • armoured fan duct',(0,0,0),.256,.201,.166,'iron')
        ring(fan,'Rim • orange surround',(0,-.065,0),.268,.219,.103,'copper')
        ring(fan,'Rim • amber lip',(0,-.118,0),.261,.219,.018,'amber')
        ring(fan,'Rim • back stripe',(0,.078,0),.257,.203,.041,'ivory')
        ring(fan,'Rim • inner bevel',(0,-.079,0),.221,.192,.079,'black')
        motor=control(fan,'08  SPIN • Impeller '+str(sign),(0,0,0))
        for index in range(7):
            a=TAU*index/7
            blade=panel(motor,'Swept fan blade',(0,-.02,0),[(.022,-.012),(.164,-.051),(.184,.007),(.065,.048)],.023,'steel' if index%3 else 'ivory',.003)
            blade.rotation_euler.y=a
        for a in (-.7,.7):
            seam=box(fan,'Duct inspection bands',(.24*sin(a),-.129,.24*cos(a)),(.062,.016,.043),'black',.003)
            seam.rotation_euler.y=a
        # Recessed locator bolts on the leading edge.
        for a in (-1.18,1.18,-2.13,2.13):
            drum(fan,'Duct boss',(.24*sin(a),-.127,.24*cos(a)),.014,.012,'iron',.001,8)
        drum(fan,'Motor housing',(0,-.036,0),.084,.141,'iron')
        drum(fan,'Rotor eye',(0,-.114,0),.049,.03,'mint')
        drum(fan,'Rotor boss',(0,.043,0),.071,.083,'teal')
        for dz in (-1,1):
            band=box(fan,'Duct • stop band',(0,-.117,dz*.24),(.112,.026,.046),'ivory',.005)
        pulse=control(fan,'09  RAISE • Semaphore '+str(sign),(0,.0,.201))
        box(pulse,'Signal backing',(0,0,.062),(.219,.085,.134),'black',.013)
        box(pulse,'Warning flag',(0,-.046,.064),(.19,.023,.089),'orange',.009)
        box(pulse,'Reflector',(0,-.059,.081),(.16,.009,.031),'light',.003)
        box(pulse,'Warning back',(0,.051,.064),(.164,.018,.073),'red')
        ctrls.append((sign,ear,jaw,arm,fan,motor,pulse))
    # Eight fully keyed poses in one editable master. All share a fixed keel.
    for i,pose in enumerate(ROWS):
        body.rotation_euler=(radians([0,7,7,-5,6,-14,-7,-16][i]),radians([0,3,-3,0,0,0,14,-24][i]),0)
        eye.scale=([1,1,1,1.06,1.16,1.11,.87,.65][i],1,[1,.85,.85,1.06,.68,1.13,.38,.055][i])
        corona.scale=(1,1,1) if i==5 else (.0001,.0001,.0001)
        for s,ear,jaw,arm,fan,motor,pulse in ctrls:
            ear.rotation_euler.y=s*radians([2,17,14,-17,26,-3,-4+s*18,60][i])
            jaw.rotation_euler.y=-s*radians([0,6,3,18,31,15,-2,26][i])
            arm.rotation_euler.y=-s*radians([4,13,-3,19,6,-19,-9+s*17,-35][i])
            fan.rotation_euler.x=radians([44,51,37,25,9,42,63,76][i])
            motor.rotation_euler.y=s*radians([0,15,39,36,5,19,28,21][i])
            pulse.scale=(1,1,1.15 if i==4 else .61) if i in [4,5] else (.0001,.0001,.0001)
        for c in [body,eye,corona]+[c for group in ctrls for c in group[1:]]:
            c.keyframe_insert(data_path='rotation_euler',frame=i+1)
            c.keyframe_insert(data_path='scale',frame=i+1)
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
    cam.name='Level orthographic camera • 104px idle'
    cam.data.type='ORTHO'
    cam.data.ortho_scale=SCALE
    cam.rotation_euler=(pi/2,0,0)
    scene.camera=cam
    for pos,energy,size,color,name in [
        ((-2.6,-3.3,4.0),375,2.7,(1,.86,.66),'Key'),
        ((2.4,-3.0,1.5),230,2.4,(.68,.86,1.0),'Rain fill'),
        ((.2,2.0,3.4),490,2,(.74,1.0,.99),'Storm rim')]:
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
            if bounds[3]!=148:
                raise ValueError(f'Keel alignment failed: {row} {direction}, {bounds}')
            x,y=c*CELL,r*CELL
            atlas.paste(frame,(x,y))
            sheet.paste(frame,(x,y),alpha)
            draw.text((x+7,y+9),row+' / '+direction,fill=(217,227,210))
            draw.line((x+6,y+148,x+CELL-6,y+148),fill=(50,81,81))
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
    if height!=104:
        raise ValueError(f'Review measured idle height change: {height}')
    px=HEIGHT/height
    atlas.save(ATLAS,optimize=True)
    sheet.save(OUT/'contact_sheet.png')
    meta={
        'asset_id':ATLAS.stem,'schema_version':2,
        'source':'res://assets/source/blender/'+SRC.name,
        'source_script':'res://tools/blender/'+Path(__file__).name,
        'runtime_atlas':'res://assets/sprites/enemies/atlases/'+ATLAS.name,
        'authoring':'Project-original articulated Blender geometry, enamel materials and K-9 lettering. No external assets, fonts, photography or generated imagery.',
        'license':'Original Cobie Nukem asset under repository license',
        'blender_version':'5.2.0 LTS','renderer':f'Cycles CPU, {N} samples, denoising, seed {SEED}, AgX medium high contrast',
        'grid':[8,8],'cell_size':[CELL,CELL],'atlas_size':list(atlas.size),
        'direction_order':DIRS,'direction_yaw_degrees':list(range(0,360,45)),
        'pose_rows':ROWS,'directional_reaction_rows':[3,4,5,6,6,3,7],
        'reaction_orientation':'All reactions retain the directional column',
        'reaction_pose_aliases':{'hurt':'stagger','milestone':'alert'},
        'opaque_alpha_threshold':128,'opaque_frame_height':height,'feet_baseline_px':front[3],
        'feet_baseline_convention':'Exclusive lower edge of the level spool keel, measured from cell top in all 64 frames.',
        'intended_world_height':HEIGHT,'pixel_size':px,'sprite_position_y':(front[3]-CELL/2)*px,
        'visual_root_local_y':-HEIGHT/2,'collision_policy':'Facing-independent 0.58 m sphere unchanged. Outer duct edges and fins are noncolliding art.',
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
