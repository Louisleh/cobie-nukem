"""Original canine bailiff. Blender -b --factory-startup --disable-autoexec
-P this_script -- --out work_dir, then python3 this_script --pack --out work_dir.
The guide camera is 2.496 m wide, 192x192 per facing. Toe pads sit at Z=0.
"""
from math import radians, pi, sin, cos
from pathlib import Path
import sys, json, hashlib
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
import build_salmon_groundskeeper_atlas as shop
from build_salmon_groundskeeper_atlas import control, ell, box, panel, ring, drum, segment
out=shop.OUT
source=out/'afterlight_hound.blend'
atlas=out/'afterlight_hound.png'
unit=.013


def hound():
    shop.M['cyan']=shop.material('Collar light',(.045,.68,1),.2,.24,2.3)
    root=control(None,"Inspector • facing",(0,0,0))
    body=control(root,"Carriage",(0,0,.737))
    ell(body,"Powder coat",(0,0,0),(.74,1.29,.613),'teal')
    for i in range(5):
        y=.066+i*.109
        ell(body,"Flex rib",(0,y,.012),(.769,.119,.652),'steel' if i in [0,4] else 'iron')
    ell(body,"Bib",(0,-.341,.029),(.786,.63,.673),'ivory')
    for s in [-1,1]:
        box(body,"Saddle box",(s*.426,.109,.081),(.207,.491,.32),'iron',.029)
        box(body,"Enamel cover",(s*.525,.109,.081),(.083,.46,.294),'amber',.022)
        for j in range(4):
            box(body,"Slot",(s*.571,-.041+.09*j,.1),(.008,.048,.129),'black',.002)
    head=control(body,"Swivel",(0,-.53,.25))
    ell(head,"Helmet",(0,0,0),(.754,.639,.56),'teal')
    ell(head,"Windshield",(0,-.182,.027),(.674,.411,.311),'black')
    ears=[]
    for s in [-1,1]:
        ear=control(head,"Receiver hinge",(s*.248,.025,.114))
        ears.append(ear)
        panel(ear,"Folded receiver",(0,0,0),[(0,0),(s*.195,.355),(-s*.104,.258)],.173,'ivory',.021)
        panel(ear,"Lining",(0,-.091,0),[(0,.082),(s*.13,.29),(-s*.061,.215)],.014,'iron')
        drum(head,"Hinge",(s*.374,.004,0),.132,.059,'steel',axis='x')
        drum(head,"Data disc",(s*.406,.004,0),.079,.027,'cyan',axis='x')
        box(head,"Tracking eye",(s*.144,-.362,.045),(.173,.05,.059),'cyan',.015)
        ell(head,"Muzzle",(s*.103,-.317,-.116),(.274,.279,.211),'ivory')
        drum(head,"Rivet",(s*.25,-.36,-.122),.018,.014,'copper')
    ell(head,"Nose",(0,-.445,-.078),(.191,.104,.125),'iron')
    box(head,"Peak",(0,-.24,.164),(.679,.31,.057),'amber',.028)
    box(head,"Unit stripe",(0,-.257,.193),(.148,.32,.015),'copper')
    ell(head,"Chin",(0,-.301,-.237),(.317,.254,.121),'black')
    for x in [-.12,0,.12]:
        box(head,"Jaw bar",(x,-.414,-.233),(.032,.032,.069),'steel')
    drum(body,"Identification disk",(0,-.662,-.037),.153,.109,'amber')
    ring(body,"Bezel",(0,-.716,-.037),.134,.108,.012,'black')
    for x,z in [(0,-.062),(-.06,.006),(0,.024),(.06,.006)]:
        drum(body,"Seal",(x,-.725,z),.05 if z<0 else .02,.016,'black')
    levers=[]
    for side in [-1,1]:
        for back in [-1,1]:
            hip=control(root,"Hip",(0,0,0))
            drum(hip,"Cylinder",(0,0,0),.156,.204,'iron',axis='x')
            drum(hip,"Bell cap",(side*.104,0,0),.12,.044,'ivory',axis='x')
            drum(hip,"Axis",(side*.132,0,0),.061,.052,'copper',axis='x')
            links=[]
            for key in ['teal','steel']:
                link=control(root,"Leg segment",(0,0,0))
                box(link,"Strut",(0,0,.5),(.146,.172,1),key,.037)
                box(link,"Indicator",(side*.071,0,.53),(.016,.044,.69),'mint')
                links.append(link)
            knee=control(root,"Knee",(0,0,0))
            drum(knee,"Hock",(0,0,0),.102,.205,'black',axis='x')
            drum(knee,"Pin",(side*.108,0,0),.063,.028,'amber',axis='x')
            paw=control(root,"Track pad",(0,0,0))
            box(paw,"Heel",(0,0,.074),(.216,.291,.148),'black',.034)
            box(paw,"Cuff",(0,.034,.146),(.226,.232,.124),'ivory',.032)
            for i in [-1,0,1]:
                box(paw,"Toe",(i*.073,-.128,.051),(.066,.117,.101),'amber',.019)
            levers.append((side,back,hip,knee,paw,*links))
    tail=control(body,"Whip",(0,.526,.025))
    drum(tail,"Cable",(0,0,.193),.047,.403,'iron',axis='z')
    ell(tail,"Amber blink",(0,0,.42),(.125,.125,.154),'amber')
    for i in range(8):
        base=[.743,.71,.728,.793,.573,.774,.67,.38][i]
        move=[0,.02,-.036,.05,.043,-.107,.067,.06][i]
        body.location=(0,move,base)
        body.rotation_euler.x=radians([0,4,-4,-6,9,-8,6,6][i])
        head.rotation_euler.x=radians([0,-7,5,-7,14,-10,-14,22][i])
        head.rotation_euler.z=radians([0,5,-5,-13,0,0,21,-28][i])
        tail.rotation_euler.x=radians([-40,-30,-46,-7,-63,-56,-33,-70][i])
        tail.rotation_euler.y=radians([16,32,-32,0,-6,0,-32,-11][i])
        for s,ear in zip([-1,1],ears):
            ear.rotation_euler.y=s*radians([0,7,-3,-11,39,23,17,56][i])
        controls=[body,head,tail,*ears]
        for side,back,hip,knee,paw,top,bottom in levers:
            beat=side*back*(1 if i==1 else -1 if i==2 else 0)
            lift=.128 if beat==1 else .0
            hip.location=(.32*side,.41*back+move,base+.036*back)
            paw.location=(side*(.343 if i<7 else .43),back*(.405+.091*(i in [4,5,7]))+.242*beat,lift)
            knee.location=(side*(.36 if i<7 else .491),paw.location.y*.53+hip.location.y*.47+(.124 if back>0 else -.045),max(.135,(base+lift)*.52))
            segment(top,hip.location,knee.location)
            segment(bottom,knee.location,paw.location+Vector((0,.022,.111)))
            controls.extend([paw,knee,top,bottom,hip])
        for obj in controls:
            for field in ('location','rotation_euler','scale'):
                obj.keyframe_insert(data_path=field,frame=i+1)
    return root


def pack():
    from PIL import Image
    image=Image.new('RGBA',(1536,1536))
    cells=[]
    for r,row in enumerate(shop.ROWS):
        for d,direction in enumerate(shop.DIRS):
            snap=Image.open(shop.FRAMES/f'frame_{r}_{d}.png')
            bounds=snap.getchannel('A').point(lambda k:255 if k>=128 else 0).getbbox()
            assert bounds and min(*bounds[:2],192-max(bounds[2:]))>=4,(r,d,bounds)
            assert bounds[3]==156,(r,d,bounds)
            image.paste(snap,(192*d,192*r))
            cells.append(dict(pose=row,angle=direction,bbox=bounds))
    image.save(atlas)
    height=156-cells[0]['bbox'][1]
    data=dict(camera_m=2.496,feet_baseline=156,cell=192,opaque_frame_height=height,
              intended_world_height=height*unit,cycles_samples=shop.N,poses=cells,
              source_sha256=shop.file_hash(source),atlas_sha256=shop.file_hash(atlas))
    atlas.with_suffix('.json').write_text(json.dumps(data,indent=2)+'\n')
    print(height,height*unit)

if __name__=='__main__':
    if '--pack' in sys.argv:
        pack()
    else:
        import bpy
        from mathutils import Vector
        shop.SRC,shop.HEIGHT,shop.SCALE=source,1.56,2.496
        shop.bpy,shop.Vector,shop.model=bpy,Vector,hound
        shop.render()
