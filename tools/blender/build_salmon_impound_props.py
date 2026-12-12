"""Create the original Salmon Creek Golden Ball and its municipal retrieval drone."""
from math import cos, pi, sin, sqrt
from pathlib import Path
import sys
import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_salmon_opening_foundry import material, reset_scene

ROOT = Path(__file__).resolve().parents[2]


def sphere(name, position, radii, finish):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=18, location=position)
    obj = bpy.context.object
    obj.name = name
    obj.scale = radii
    obj.data.materials.append(finish)
    for face in obj.data.polygons:
        face.use_smooth = True
    return obj


def tube(name, points, radius, finish, cyclic=False):
    data = bpy.data.curves.new(name, "CURVE")
    data.dimensions = '3D'
    data.resolution_u = 1
    data.bevel_depth = radius
    data.bevel_resolution = 2
    spline = data.splines.new('POLY')
    spline.points.add(len(points) - 1)
    for p, xyz in zip(spline.points, points):
        p.co = (*xyz, 1)
    spline.use_cyclic_u = cyclic
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(finish)
    return obj


def export_group(filename, objects):
    bpy.ops.object.select_all(action='DESELECT')
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models/props'/filename),
                              use_selection=True, export_format='GLB', export_yup=True)


def main():
    reset_scene()
    gold = material('Marigold ball felt', (.96, .44, .028, 1), .20, .58, .42)
    stitch = material('Ivory bound seam', (.96, .89, .57, 1), .12, .44, .33)
    inset = material('Cognac seam channel', (.20, .061, .012, 1), .15, .58)
    steel = material('Petrol impound enamel', (.055, .17, .18, 1), .65, .36)
    brass = material('Crane safety brass', (.71, .33, .035, 1), .64, .35)
    lens = material('Red inspection lens', (.94, .033, .012, 1), .20, .25, .8)
    ball = sphere('Golden tennis ball', (0, 0, 0), (.56, .56, .56), gold)
    ball_parts = [ball]
    for radius, thick, finish in [(.558, .032, inset), (.575, .014, stitch)]:
        pts = []
        for i in range(128):
            t = 2*pi*i/128
            height = .66*cos(2*t)
            radial = sqrt(1-height*height)
            pts.append((radius*radial*cos(t), radius*radial*sin(t), radius*height))
        ball_parts.append(tube('Saddle stitch', pts, thick, finish, True))
    carrier = [sphere('Impound body', (0, 0, .14), (.55, .42, .27), steel),
               sphere('Inspected seal', (0, -.39, .18), (.15, .06, .09), lens)]
    for side in [-1, 1]:
        rotor_x = side*.75
        hoop = [(rotor_x+.39*cos(i*pi/24), .39*sin(i*pi/24), .18) for i in range(48)]
        carrier.append(tube('Ducted lift ring', hoop, .055, brass, True))
        carrier.append(tube('Lift spar', [(side*.3,0,.12),(rotor_x,0,.18)], .075, steel))
        for blade in range(3):
            t = blade*2*pi/3
            carrier.append(tube('Rotor paddle', [(rotor_x,0,.18),(rotor_x+.34*cos(t), .34*sin(t), .20)], .046, steel))
        carrier.append(tube('Capture jaw', [(side*.32,0,.02),(side*.49,0,-.35),(side*.41,0,-.52)], .052, brass))
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'assets/source/blender/salmon_impound_props.blend'),compress=True)
    # Convert evaluated tubes for the GLBs; the saved Blender file keeps editable splines.
    for obj in ball_parts + carrier:
        if obj.type == 'CURVE':
            bpy.ops.object.select_all(action='DESELECT')
            obj.select_set(True)
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.convert(target='MESH')
    export_group('salmon_golden_ball.glb', ball_parts)
    export_group('salmon_impound_drone.glb', carrier)


if __name__ == '__main__':
    main()
