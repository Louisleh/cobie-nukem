"""Salmon Creek parks department. Metres, Y-up at export, field origin pivot.

blender -b --factory-startup --disable-autoexec --python-exit-code 1 \
    -P tools/blender/build_salmon_rain_shelter.py

Only project-original mesh parts. The editable file keeps each component.
The GLB is batched after the save. No animation, lights, collision or scripts.
"""
from pathlib import Path
import math
import sys

import bpy
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_salmon_opening_foundry import box, cylinder_between, material, reset_scene, consolidate_by_material

ROOT = Path(__file__).resolve().parents[2]
STEM = "salmon_rain_shelter"


def build():
    target = reset_scene()
    target.name = "Parks department • rain shelter"
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.scene.unit_settings.system = 'METRIC'
    low = '--low' in sys.argv
    dark = material('MidnightSteel', (.021, .045, .053, 1), .26, .47)
    oak = material('ShelterCedar', (.31, .103, .033, 1), .01, .68, .12)
    eave = material('WeatheredCopper', (.15, .31, .31, 1), .42, .37, .11)
    bone = material('ParksEnamel', (.70, .72, .51, 1), .13, .46, .21)
    amber = material('AmberGlass', (1.0, .285, .052, 1), .01, .39, .55)
    milk = material('OpalGlass', (1.0, .72, .32, 1), .01, .34, 1.05)
    ember = material('Louver', (.73, .174, .028, 1), .06, .52, .34)

    def plank(label, x, y, z, w, h, depth, mat, tilt=0):
        obj = box(target, label, (x,y,z), (w,h,depth), mat)
        obj.rotation_euler.y = -tilt
        return obj

    def coin(label, x, y, z, radius, mat, count=16):
        return cylinder_between(target, label, (x,y,z-.075), (x,y,z), radius, mat, count)

    # Frame the exact existing 3.8 × 1.71 m sign. Leave every glyph unhindered.
    for y in [.604,2.196]:
        plank('Enamel reveal',-4,y,5.586,3.68,.046,.018,dark)
    for side in [-1,1]:
        x = -4 + side * 1.39
        plank('Cedar stake', x,.65,5.37,.145,1.30,.16,oak)
        plank('Galvanised shoe', x,.19,5.37,.2,.38,.2,dark)
        plank('Rolled rim',-4+side*1.821,1.4,5.586,.045,1.615,.018,dark)
        for y in [.727,2.073]:
            coin('Carriage bolt',-4+side*1.7,y,5.598,.036,dark,8)
    plank('Sign backing',-4,1.4,5.405,3.89,1.8,.11,dark)
    plank('Drip edge',-4,2.288,5.5,3.97,.058,.27,eave)
    # The real moving shutter is 8 m wide. All fixed supports stay outside it.
    for side in [-1,1]:
        x = 4.22*side
        plank('Jamb', x,2.0,-18.74,.36,4.0,.36,dark)
        plank('Door guide',x,1.92,-18.535,.11,3.84,.065,amber)
        for y in [.33,.72,1.11]:
            plank('Guide stripe',x,y,-18.47,.31,.10,.04,bone,side*.34)
        plank('Kick rail',side*5.75,.35,-19.05,2.55,.7,.5,dark)
        plank('Louver backing',side*5.76,2.54,-19.01,2.55,2.16,.16,dark)
        for i in range(4):
            plank('Workshop glass',side*(4.89+.575*i),2.55,-18.90,.48,1.75,.08,ember if i!=2 else amber)
        for y in [1.61,2.87,3.47]:
            plank('Transom rail',side*5.75,y,-18.81,2.6,.09,.15,oak)
        plank('Canopy post',side*7.17,2.26,-18.74,.34,4.52,.39,oak)
        plank('Post foot',side*7.17,.51,-18.74,.41,1.02,.46,eave)
        plank('Knee',side*6.47,3.84,-18.55,1.82,.19,.18,oak,side*.78)
        plank('Downlight',side*4.21,3.72,-18.42,.59,.25,.23,milk)
        plank('Lamp shade',side*4.21,3.93,-18.42,.79,.16,.4,dark)
        for run in range(3):
            z=-22.6-run*6
            plank('Interior runway',side*2.72,3.82,z,.2,.15,4.05,amber)
            plank('Suspended tray',side*2.72,3.96,z,.36,.15,4.25,dark)
        # A slim reveal along the inner posts is visible once the gate rises.
        for z in [-24,-30,-36,-42]:
            plank('Post reflector',side*6.5,2.4,z+.20,.19,1.25,.07,amber)
    plank('Copper gutter',0,4.77,-18.03,16.4,.22,.32,eave)
    plank('Under eave',0,4.59,-18.09,15.78,.082,.14,milk)
    if not low:
        # A glazed gable. Dark weather cap, lit clerestory, municipal paw roundel.
        rise = .40
        pitch = math.atan(rise)
        for i in range(-13,14):
            height = 3.02 - abs(i)*.535*rise
            x = i*.535
            plank('Lightbox',x,4.92+height*.5,-18.80,.547,height+.12,.50,dark)
            plank('Pitched glass',x,4.99+height*.5,-18.53,.448,height-.08,.055,amber if abs(i)%4 else ember)
        for side in [-1,1]:
            plank('Deep eave',side*4.04,6.54,-20.63,8.94,.32,6.06,dark,-side*pitch)
            plank('Standing seam',side*4.04,6.72,-20.63,9.12,.115,6.25,eave,-side*pitch)
            plank('Rake',side*4.04,6.37,-17.58,8.93,.2,.21,oak,-side*pitch)
            plank('Rake edge',side*4.04,6.56,-17.43,8.96,.083,.11,bone,-side*pitch)
            plank('King brace',side*2.9,5.87,-18.27,3.55,.18,.19,oak,side*.54)
        plank('Sill',0,4.98,-18.22,15,.18,.32,dark)
        coin('Seal rim',0,6.24,-18.06,1.285,bone,32)
        coin('Seal ground',0,6.24,-17.96,1.171,dark,32)
        coin('Paw',0,5.98,-17.84,.451,milk)
        for side in [-1,1]:
            coin('Pad',side*.29,5.85,-17.84,.257,milk)
            coin('Toe',side*.255,6.875,-17.84,.199,milk)
            coin('Toe',side*.671,6.535,-17.84,.181,milk)
    bpy.context.scene['contract'] = 'Original static visual layer • world origin • no collision, nav or embedded lights'
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / f'assets/source/blender/{STEM}.blend'), compress=True)
    consolidate_by_material(target)
    tris = 0
    for obj in target.objects:
        obj.data.transform(obj.matrix_world)
        obj.matrix_world.identity()
        obj.name = 'Shelter_' + obj.data.materials[0].name
        assert not obj.data.validate() and len(obj.data.materials)==1
        assert all(p.normal.length > .99 for p in obj.data.polygons)
        tris += sum(len(p.vertices)-2 for p in obj.data.polygons)
    assert tris <= 6000 and len(target.objects)<=8
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=str(ROOT / f'assets/models/environment/{STEM}.glb'),
        export_format='GLB', use_selection=True, export_apply=True, export_yup=True,
        export_animations=False, export_cameras=False, export_lights=False)
    print("SHELTER VALIDATED", "low" if low else "gable", tris, "triangles", len(target.objects), "batches")


if __name__ == '__main__':
    build()
