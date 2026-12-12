"""Build Salmon Creek's flush municipal recovery iris and its three sliding leaves.

Run Blender in background mode from any directory. Coordinates are meters in
Blender's Z-up space. The exported floor origin is the center of the hatch.
"""
from math import cos, pi, sin
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[2]


def finish(name, color, metallic, roughness, glow=0.0):
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*color, 1.0)
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    for key, value in {
        "Base Color": (*color, 1.0), "Metallic": metallic, "Roughness": roughness,
        "Emission Color": (*color, 1.0), "Emission Strength": glow,
    }.items():
        shader.inputs[key].default_value = value
    return material


class Assembly:
    def __init__(self, name):
        self.name = name
        self.vertices = []
        self.faces = []
        self.finishes = []
        self.face_materials = []

    def face(self, indices, material):
        if material not in self.finishes:
            self.finishes.append(material)
        self.faces.append(indices)
        self.face_materials.append(self.finishes.index(material))

    def prism(self, outline, low, high, material):
        start = len(self.vertices)
        size = len(outline)
        for height in [low, high]:
            self.vertices.extend((x, y, height) for x, y in outline)
        self.face(tuple(start + i for i in reversed(range(size))), material)
        self.face(tuple(start + size + i for i in range(size)), material)
        for i in range(size):
            j = (i + 1) % size
            self.face((start+i, start+j, start+size+j, start+size+i), material)

    def ring(self, inner, outer, low, high, start, end, steps, material):
        # Share every radial cross-section; there are no internal caps to draw.
        first = len(self.vertices)
        closed = abs(end - start - 2*pi) < 1e-6
        stations = steps if closed else steps + 1
        for i in range(stations):
            angle = start + (end-start)*i/steps
            for radius, elevation in [(inner,low), (outer,low), (outer,high), (inner,high)]:
                x, y = polar(radius, angle)
                self.vertices.append((x, y, elevation))
        for i in range(steps):
            current = first + 4*i
            following = first + 4*((i+1) % stations)
            for corner in range(4):
                after = (corner+1) % 4
                self.face((current+corner, following+corner, following+after, current+after), material)
        if not closed:
            self.face(tuple(first+j for j in range(4)), material)
            self.face(tuple(first+4*steps+j for j in reversed(range(4))), material)

    def build(self):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.vertices, [], self.faces)
        mesh.update()
        for item in self.finishes:
            mesh.materials.append(item)
        for face, index in zip(mesh.polygons, self.face_materials):
            face.material_index = index
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        return obj


def polar(radius, angle):
    return radius*cos(angle), radius*sin(angle)


def polygon(center, radius, rotation, sides):
    return [(center[0]+radius*cos(rotation+2*pi*i/sides),
             center[1]+radius*sin(rotation+2*pi*i/sides)) for i in range(sides)]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    iron = finish("Blackened iron", (.072, .095, .09), .53, .48)
    blue = finish("Deep petrol enamel", (.08, .23, .22), .36, .4)
    brass = finish("Weathered spun brass", (.66, .32, .085), .54, .36)
    ivory = finish("Warm enamel index", (.94, .75, .37), .2, .48, .14)
    deck = Assembly("RecoveryDeck")
    deck.prism(polygon((0,0),1.55,pi/36,36), .012,.043,iron)
    deck.ring(1.05,1.53,.042,.085,0,2*pi,36,blue)
    deck.ring(1.42,1.47,.084,.103,0,2*pi,48,brass)
    deck.ring(.90,1.04,.044,.078,0,2*pi,36,iron)
    deck.ring(.71,.76,.044,.056,0,2*pi,36,brass)
    deck.ring(.30,.32,.044,.055,0,2*pi,27,blue)
    for i in range(12):
        angle = i*pi/6
        center = polar(1.30,angle)
        deck.prism(polygon(center,.059,angle,6),.084,.103,iron)
        deck.prism(polygon(center,.036,angle,6),.102,.113,brass)
        deck.ring(1.2,1.35,.085,.094,angle+.065,angle+.103,2,ivory)
    for i in range(3):
        angle = i*2*pi/3
        deck.ring(.44,.62,.044,.050,angle+.30,angle+1.23,6,blue)
    deck.build()
    # The runtime moves these leaves into the petrol ring's three service bays.
    for i, letter in enumerate("ABC"):
        angle = i*2*pi/3
        leaf = Assembly("Blade"+letter)
        angles = [angle - pi/3 + .025 + j*(2*pi/3-.05)/12 for j in range(13)]
        leaf.prism([polar(.035,angle)] + [polar(.91, a) for a in angles], .060,.078,blue)
        leaf.ring(.75,.84,.078,.089,angles[0]+.05,angles[-1]-.05,11,brass)
        leaf.prism([polar(.30,angle),polar(.52,angle-.15),polar(.52,angle+.15)], .078,.090,ivory)
        leaf.build()
    model = ROOT / "assets/models/set_pieces/salmon_recovery_iris.glb"
    source = ROOT / "assets/source/blender/salmon_recovery_iris.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(source), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(model), export_format="GLB", export_yup=True,
                              export_cameras=False, export_lights=False)


if __name__ == "__main__":
    main()
