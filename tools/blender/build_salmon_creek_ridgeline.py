"""Build the original wet foothill panorama around Salmon Creek, in meters."""
from math import cos, exp, pi, sin
from pathlib import Path
from random import Random

import bpy

ROOT = Path(__file__).resolve().parents[2]
TAU = 2 * pi
STEPS = 256
# The open saddle points downfield along Blender +Y (Godot -Z).
# Each stack is arranged from the far blue ridge to the dark near treeline.
LAYERS = [
    (270, 37, (.205, .255, .273), [(-.56, 32, .31), (1.15, 19, .35), (2.85, 22, .41)]),
    (228, 26, (.165, .211, .224), [(-.76, 23, .38), (.84, 18, .30), (-2.1, 15, .46)]),
    (190, 17, (.130, .180, .185), [(-1.13, 11, .65), (.95, 11, .31), (2.5, 16, .49)]),
]


def elevation(a, baseline, peaks, layer):
    height = baseline
    for center, rise, width in peaks:
        distance = (a - center + pi) % TAU - pi
        height += rise * exp(-(distance / width) ** 2)
    return height + 2.2 * sin(5*a + layer) + 1.5 * cos(11*a + 2*layer) + .75 * sin(23*a - layer)


def vertex(a, radius, height):
    return (radius*sin(a), radius*cos(a) + 65, height)


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
coords, faces, colors = [], [], []
material = bpy.data.materials.new("Ridge pigments")
material.use_nodes = True
nodes = material.node_tree.nodes
pigment = nodes.new("ShaderNodeVertexColor")
pigment.layer_name = "RidgeColor"
material.node_tree.links.new(pigment.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])


def add(points, color):
    start = len(coords)
    coords.extend(points)
    faces.append(tuple(range(start, start + len(points))))
    colors.extend([color + (1.0,)] * len(points))


for layer, (radius, base, color, peaks) in enumerate(LAYERS):
    for i in range(STEPS):
        a, b = TAU*i/STEPS, TAU*(i+1)/STEPS
        h1, h2 = elevation(a, base, peaks, layer), elevation(b, base, peaks, layer)
        add([vertex(a,radius,-20), vertex(b,radius,-20), vertex(b,radius,h2), vertex(a,radius,h1)], color)
    if layer == 2:
        rng = Random(2952)
        for i in range(720):
            angle = (i + rng.uniform(-.25,.25)) * TAU / 720
            width = rng.uniform(.002,.009)
            h = elevation(angle, base, peaks, layer)
            add([vertex(angle-width,radius-.2,h-.75), vertex(angle+width,radius-.2,h-.75),
                 vertex(angle,radius-.2,h+rng.uniform(.4,2.4))], color)

mesh = bpy.data.meshes.new("Salmon Creek watershed")
mesh.from_pydata(coords, [], faces)
mesh.materials.append(material)
mesh.update()
attr = mesh.color_attributes.new(name="RidgeColor", type="FLOAT_COLOR", domain="POINT")
for item, value in zip(attr.data, colors):
    item.color = value
ridge = bpy.data.objects.new("CreekWatershed", mesh)
bpy.context.collection.objects.link(ridge)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "assets/source/blender/salmon_creek_ridgeline.blend"), compress=True)
bpy.ops.export_scene.gltf(filepath=str(ROOT / "assets/models/environment/salmon_creek_ridgeline.glb"),
    export_format="GLB", export_normals=False, export_texcoords=False, export_cameras=False, export_lights=False)
