"""Build the project-original Rain City Run presentation foundry.

The resulting GLB is presentation-only: Godot's authored gameplay-layout scene
owns collision, navigation, checkpoints, hazards, and progression. Coordinates
are authored in Godot space and converted to Blender's Y-up glTF convention.
"""

from __future__ import annotations

import math
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/source/blender/rain_city_run_foundry.blend"
OUTPUT = ROOT / "assets/models/environment/rain_city_run_foundry.glb"


def gp(x: float, y: float, z: float) -> tuple[float, float, float]:
    return (x, -z, y)


def reset() -> bpy.types.Collection:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for material in list(bpy.data.materials):
        bpy.data.materials.remove(material)
    for collection in list(bpy.data.collections):
        if collection.name != "Collection":
            bpy.data.collections.remove(collection)
    collection = bpy.data.collections.get("Collection")
    collection.name = "RAIN_CITY_RUN_FOUNDRY"
    bpy.context.scene.render.engine = "BLENDER_EEVEE"
    bpy.context.scene.unit_settings.system = "METRIC"
    return collection


def material(name: str, color: tuple[float, float, float, float], metallic: float, roughness: float, emission: float = 0.0) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = color
    mat.use_nodes = True
    mat["cobie_surface"] = name.lower()
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission > 0.0:
        bsdf.inputs["Emission Color"].default_value = color
        bsdf.inputs["Emission Strength"].default_value = emission
    return mat


def box(target, name, pos, size, mat, bevel=0.04, rotation=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_cube_add(location=gp(*pos), rotation=rotation)
    obj = bpy.context.object
    obj.name = name
    obj.scale = (size[0] * 0.5, size[2] * 0.5, size[1] * 0.5)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        mod = obj.modifiers.new("RainSoftenedEdges", "BEVEL")
        mod.width = bevel
        mod.segments = 2
    obj.data.materials.append(mat)
    return obj


def cylinder_between(target, name, start, end, radius, mat, vertices=10):
    a = Vector(gp(*start))
    b = Vector(gp(*end))
    delta = b - a
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=delta.length, location=(a + b) * 0.5)
    obj = bpy.context.object
    obj.name = name
    obj.rotation_euler = delta.to_track_quat("Z", "Y").to_euler()
    obj.data.materials.append(mat)
    return obj


def horizon_mesh(target, name, mat, verts, faces, colors):
    mesh = bpy.data.meshes.new(f"{name}Mesh")
    mesh.from_pydata([gp(*p) for p in verts], [], faces)
    mesh.update()
    assert not mesh.validate()
    tint = mesh.color_attributes.new(name="Night", type="BYTE_COLOR", domain="POINT")
    assert len(colors) == len(verts)
    for slot, value in zip(tint.data, colors):
        slot.color_srgb = (*value, 1)
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    target.objects.link(obj)
    return obj


def ridgeline(target, name, z, depth, profile, mat):
    """Five scales of eroded crest over the original two harbour profiles.
    Draped snow follows the lee side. The light is painted per facet."""
    from random import Random
    from math import sin, cos, floor
    near = z > -260
    rng = Random(733 if near else 117)
    values = [rng.uniform(-1., 1.) for _ in range(827)]
    def wave(t):
        i = floor(t)
        u = t-i
        return values[i%827]*(1.-u)+values[(i+1)%827]*u
    ridges = []
    for (xa, ya), (xb, yb) in zip(profile, profile[1:]):
        for k in range(27):
            t = k/27
            u = xa*(1-t)+xb*t
            h = ya*(1-t)+yb*t
            v = sum((1.63**i)*wave((u-z)*.91/(2.16**i)) for i in range(5))
            ridges.append((u,max(.25,h+(.4+.43*sin(u*.11))*v),t))
    ridges.append((profile[-1][0],.25,1.))
    verts, faces, colors = [], [], []
    rows = 11
    stripes = []
    for i,(x,h,t) in enumerate(ridges):
        stripe = []
        key = x-z*.45
        peak = depth*(.38*sin(x*.17)+.19*wave(x*.31))
        for j in range(rows+1):
            k = 1-j/rows
            y = h*(1-k)-3*k
            y += rng.uniform(-1.5,1.5)*min(1.,h/24) if j not in [0,rows] else 0.
            runout = wave(key*.58)*1.2+wave(key*.35)*2.3
            px = x + k*wave(key*.084)*2.7 + rng.uniform(-.13, .13)
            pz = z + peak + k*(depth*.73 + runout) + .31*wave(y*.39+2*x)
            stripe.append(Vector((px, y, pz)))
        stripes.append(stripe)
    def face(a,b,c):
        p = (a+b+c)/3
        normal = (b-a).cross(c-a).normalized()
        x,y,hz = p
        local = y + .63*wave(x*1.22)*5 + wave(x*.117)*6 + normal.x*5
        slope = min(1.,max(0.,.38+.71*normal.x+.82*normal.y))
        height = min(1.,max(0.,y/(51 if near else 69)))
        snow = max(0.,min(1.,(local-(39.5 if near else 51))/7.))
        cool = Vector((.046,.098,.196)) if near else Vector((.099,.155,.306))
        rock = cool + Vector((.066,.11,.132))*(height*slope)
        milk = Vector((.312,.49,.644))+Vector((.44,.365,.308))*slope
        shade = rock.lerp(milk,snow*(.44+.56*height))
        if normal.z<0:
            a,b=b,a
        k=len(verts)
        faces.append((k,k+1,k+2))
        verts.extend([a,b,c])
        colors.extend([tuple(shade)]*3)
    for left,right in zip(stripes,stripes[1:]):
        for j in range(rows):
            a,b,c,d=left[j],right[j],right[j+1],left[j+1]
            if j%2:
                face(a,b,c)
                face(a,c,d)
            else:
                face(a,b,d)
                face(b,c,d)
    obj=horizon_mesh(target,name,mat,verts,faces,colors)
    print("RIDGE",name,len(faces))
    return obj


def city(target, mat, towers):
    """Small office floors, illuminated window bays and rooflines at dusk."""
    from random import Random
    rng=Random(1973)
    verts,faces,colors=[],[],[]
    def quad(a,b,c,d,shade):
        k=len(verts)
        verts.extend([a,b,c,d])
        faces.append((k,k+1,k+2,k+3))
        colors.extend([tuple(shade)]*4)
    def panel(x,y,z,w,h,shade):
        q=w*.5
        quad((x-q,y,z),(x+q,y,z),(x+q,y+h,z),(x-q,y+h,z),shade)
    def tower(x,y,z,width,height,depth,shade):
        d=depth*.5
        panel(x,y,z+d,width,height,shade)
        for s in [-1,1]:
            side=x+s*width*.5
            shade2=tuple(k*.64 for k in shade)
            quad((side,y,z+d*s),(side,y,z-d*s),(side,y+height,z-d*s),(side,y+height,z+d*s),shade2)
    midnight=(.048,.097,.186)
    blue=(.194,.521,.714)
    teal=(.239,.878,.948)
    ember=(1.,.488,.25)
    lamp=(1.,.869,.549)
    for index,(x,h,w,z) in enumerate(towers):
        shade=(.051+.034*rng.random(),.134,.191+.105*rng.random())
        tower(x,-.64,z,w,h+.64,3.5,shade)
        tower(x,h,z,w+.32,.42,3.64,midnight)
        crown=[2.1,.67,1.,2.9][index%4]
        tower(x,h+.41,z,w*.74,crown,2.8,shade)
        panel(x,h+.34,z+1.88,w*.89,.138,[teal,lamp,blue,ember][index%4])
        if index%3!=0:
            tower(x+w*.21,h+crown+.32,z,.136,4.1,1,midnight)
            panel(x+w*.21,h+crown+4.3,z+.52,.23,.28,ember)
        for side in [-1,1]:
            px=x+side*w*.475
            panel(px,.5,z+1.82,.24,h-.51,midnight)
            panel(px,h*.61,z+1.84,.065,h*.355,teal if index%2 else ember)
        count=int(h/1.85)
        for deck in range(count):
            py=deck*1.85+.54
            panel(x,py-.22,z+1.769,w*.90,.162,midnight)
            for bay in range(6):
                sx=x+w*(bay-2.5)*.142
                light=rng.choices([midnight,shade,blue,teal,ember,lamp],[6,3,4,1,1,1])[0]
                panel(sx,py,z+1.782,w*.123,1.08,light)
                if light!=midnight and rng.random()<.33:
                    panel(sx,py+.51,z+1.79,w*.123,.126,shade)
            if (deck+index)%4==0:
                panel(x,py+1.16,z+1.83,w-.46,.15,blue)
    # The civic signal tower has an octagonal lamp room and twin galleries.
    x,z=-23.,-208.
    tower(x,.0,z,1.38,44.37,1.57,midnight)
    for dx in [-.39, .39]:
        panel(x+dx,1.,z+.82,.157,41.1,teal)
    for y,w,h,col in [(39.,3.12,.9,blue),(39.9,5.7,.65,midnight),(40.55,5.6,.23,ember),
                       (40.78,4.36,2.33,lamp),(43.11,5.33,.7,midnight),
                       (43.81,4.62,.22,teal),(44.03,3.2,.59,blue),(44.62,1.77,.5,midnight),
                       (45.12,.21,4.75,teal),(49.87,.49,.4,ember)]:
        tower(x,y,z,w,h,min(3.,w),col)
    for j in range(-2,3):
        panel(x+j*.87,40.78,z+1.552,.17,2.33,midnight)
    obj=horizon_mesh(target,"BlueHourTowers",mat,verts,faces,colors)
    print("CITY",len(faces))
    return obj


def facade(target, name, pos, size, wall, glass, warm, floors=4, columns=4):
    box(target, f"{name}_Mass", pos, size, wall, 0.10)
    front_x = pos[0] + (size[0] * 0.5 + 0.03 if pos[0] < 0 else -(size[0] * 0.5 + 0.03))
    for floor in range(floors):
        y = pos[1] - size[1] * 0.38 + floor * (size[1] * 0.76 / max(1, floors - 1))
        for column in range(columns):
            z = pos[2] - size[2] * 0.38 + column * (size[2] * 0.76 / max(1, columns - 1))
            window_mat = warm if (floor + column) % 5 == 0 else glass
            box(target, f"{name}_Window_{floor}_{column}", (front_x, y, z), (0.07, size[1] / (floors * 1.7), size[2] / (columns * 1.6)), window_mat, 0.015)


def build_downtown(target, m):
    for index, z in enumerate((-9.0, 0.0, 9.0)):
        facade(target, f"WestTower{index}", (-8.4, 5.0 + index, z), (5.1, 10.0 + index * 2.0, 7.0), m["brick"], m["glass"], m["warm"], 5, 4)
        facade(target, f"EastTower{index}", (8.4, 4.0 + index * 0.6, z - 3.0), (5.0, 8.0 + index, 7.0), m["concrete"], m["glass"], m["warm"], 4, 4)
    for level in range(3):
        y = 2.0 + level * 1.8
        box(target, f"FireEscapeLanding{level}", (-5.75, y, -7.0), (1.8, 0.13, 1.5), m["steel"], 0.015)
        cylinder_between(target, f"FireEscapeBrace{level}", (-5.75, y, -7.0), (-7.0, y - 1.3, -5.5), 0.045, m["steel"])
    box(target, "RainShelter", (4.8, 2.0, 7.0), (5.4, 0.18, 2.5), m["yellow"], 0.04)


def build_slice(target, m):
    box(target, "SliceBrickMass", (-8.7, 2.15, -37.0), (6.6, 4.3, 15.5), m["brick"], 0.14)
    box(target, "SliceShopfront", (-5.35, 1.45, -37.0), (0.14, 2.7, 11.5), m["glass"], 0.03)
    for z in (-41.0, -37.0, -33.0):
        cylinder_between(target, f"SliceMullion{z}", (-5.2, 0.15, z), (-5.2, 2.8, z), 0.055, m["steel"])
    box(target, "SliceAwning", (-4.75, 2.75, -37.0), (1.5, 0.18, 12.5), m["orange"], 0.05)
    box(target, "SliceSignCan", (-4.6, 3.55, -37.0), (0.24, 1.0, 7.2), m["charcoal"], 0.05)
    for offset in (-2.4, -1.2, 0.0, 1.2, 2.4):
        box(target, f"SliceSignLamp{offset}", (-4.45, 3.55, -37.0 + offset), (0.08, 0.38, 0.55), m["warm"], 0.03)
    box(target, "SliceDeliveryWindow", (-5.17, 1.25, -43.0), (0.08, 1.6, 2.8), m["warm"], 0.04)


def build_seawall(target, m):
    # Seats and glazing are rendered by the public works kit. Wooden runners
    # and fenders belong to the dock along the far edge of the promenade.
    for j in range(9):
        z = -59.0 - j*4.0
        box(target, f"QuayFender{j}", (15.42,.17,z), (.31,.92,.75),m["rubber"],.044)
        box(target, f"QuayRail{j}", (15.41,1.26,z), (.31,.115,3.98),m["wood"],.026)
    for z in range(-92, -56, 3):
        cylinder_between(target, f"HarbourRailPost{z}", (15.4, 0.05, z), (15.4, 1.25, z), 0.045, m["steel"])
    for y in (0.42, 1.1):
        cylinder_between(target, f"HarbourRail{y}", (15.4, y, -92), (15.4, y, -56), 0.055, m["steel"])


def build_terminal(target, m):
    for x in (-11.5, 11.5):
        for z in (-123.0, -115.0, -107.0, -99.0):
            cylinder_between(target, f"TerminalColumn{x}_{z}", (x, 0.0, z), (x, 6.2, z), 0.18, m["steel"], 12)
    for z in (-123.0, -115.0, -107.0, -99.0):
        cylinder_between(target, f"TerminalRoofTruss{z}", (-11.5, 6.2, z), (11.5, 6.2, z), 0.16, m["yellow"], 10)
    box(target, "TerminalControlGlass", (-5.9, 3.3, -116.0), (0.14, 2.7, 6.0), m["glass"], 0.03)


def build_pier(target, m):
    for x in (-13.0, 12.0):
        cylinder_between(target, f"CraneMast{x}", (x, 0.0, -167.0), (x, 11.0, -167.0), 0.32, m["yellow"], 12)
        cylinder_between(target, f"CraneArm{x}", (x, 10.5, -167.0), (x + 7.0, 10.5, -167.0), 0.26, m["yellow"], 12)
        cylinder_between(target, f"CraneCable{x}", (x + 6.0, 10.4, -167.0), (x + 6.0, 2.4, -167.0), 0.035, m["steel"], 8)


def build_harbour_backdrop(target, m):
    """Author a broad original harbour skyline and north-shore silhouette."""
    # The old shallow strip disappeared into the sky gradient from the seawall.
    # This low-poly layer stays presentation-only and reuses existing batches.
    skyline = (
        (-54.0, 18.0, 6.0, -218.0),
        (-44.0, 27.0, 5.0, -214.0),
        (-34.0, 21.0, 7.0, -220.0),
        (-23.0, 34.0, 5.0, -211.0),
        (-12.0, 24.0, 7.0, -216.0),
        (0.0, 31.0, 6.0, -212.0),
        (12.0, 20.0, 6.0, -219.0),
        (23.0, 29.0, 6.0, -214.0),
        (35.0, 19.0, 8.0, -220.0),
        (47.0, 26.0, 6.0, -215.0),
        (56.0, 16.0, 6.0, -219.0),
    )
    for mat in [m["mountain"], m["skyline"]]:
        mat.use_backface_culling = True
        tint = mat.node_tree.nodes.new("ShaderNodeVertexColor")
        tint.layer_name = "Night"
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        mat.node_tree.links.new(tint.outputs["Color"], bsdf.inputs["Base Color"])
    city(target, m["skyline"], skyline)

    far_ridge = (
        (-170.0, 0.0), (-150.0, 24.0), (-132.0, 38.0), (-112.0, 29.0),
        (-94.0, 54.0), (-76.0, 42.0), (-58.0, 69.0), (-37.0, 47.0),
        (-16.0, 62.0), (4.0, 43.0), (24.0, 76.0), (45.0, 55.0),
        (66.0, 70.0), (88.0, 39.0), (108.0, 57.0), (132.0, 31.0),
        (154.0, 20.0), (174.0, 0.0),
    )
    near_ridge = (
        (-150.0, 0.0), (-128.0, 18.0), (-108.0, 35.0), (-88.0, 23.0),
        (-66.0, 46.0), (-42.0, 31.0), (-20.0, 49.0), (2.0, 28.0),
        (24.0, 51.0), (48.0, 34.0), (72.0, 45.0), (96.0, 26.0),
        (122.0, 38.0), (150.0, 0.0),
    )
    ridgeline(target, "NorthShoreFarSilhouette", -278.0, 16.0, far_ridge, m["mountain"])
    ridgeline(target, "NorthShoreNearSilhouette", -248.0, 12.0, near_ridge, m["mountain"])


def consolidate_by_material(target: bpy.types.Collection) -> int:
    groups: dict[str, list[bpy.types.Object]] = {}
    for obj in list(target.objects):
        if obj.type != "MESH" or not obj.data.materials:
            continue
        groups.setdefault(obj.data.materials[0].name, []).append(obj)
    count = 0
    for material_name, objects in groups.items():
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        bpy.ops.object.convert(target="MESH")
        if len(objects)>1:
            bpy.ops.object.join()
        objects[0].name = f"RainCity_{material_name}_Batch"
        count += 1
    return count


def main() -> None:
    SOURCE.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    target = reset()
    mats = {
        "charcoal": material("RC_Charcoal", (0.035, 0.055, 0.065, 1.0), 0.15, 0.63),
        "concrete": material("RC_WetConcrete", (0.22, 0.29, 0.31, 1.0), 0.02, 0.48),
        "brick": material("RC_RainBrick", (0.30, 0.12, 0.10, 1.0), 0.0, 0.64),
        "glass": material("RC_GlassPanels", (0.09, 0.26, 0.31, 1.0), 0.42, 0.20),
        "steel": material("RC_HarbourSteel", (0.24, 0.31, 0.32, 1.0), 0.74, 0.31),
        "yellow": material("RC_ComplianceYellow", (0.93, 0.52, 0.06, 1.0), 0.32, 0.34),
        "orange": material("RC_SliceOrange", (0.82, 0.19, 0.06, 1.0), 0.06, 0.46),
        "wood": material("RC_RainWood", (0.28, 0.15, 0.07, 1.0), 0.0, 0.72),
        "rubber": material("RC_Rubber", (0.015, 0.02, 0.022, 1.0), 0.0, 0.89),
        "warm": material("RC_WarmLight", (1.0, 0.48, 0.12, 1.0), 0.08, 0.25, 1.2),
        "cyan": material("RC_WayfindingCyan", (0.03, 0.78, 0.82, 1.0), 0.18, 0.22, 1.1),
        "skyline": material("RC_Skyline", (0.055, 0.11, 0.14, 1.0), 0.0, 0.86),
        "mountain": material("RC_Mountain", (0.10, 0.18, 0.20, 1.0), 0.0, 0.91),
    }
    build_downtown(target, mats)
    build_slice(target, mats)
    build_seawall(target, mats)
    build_terminal(target, mats)
    build_pier(target, mats)
    build_harbour_backdrop(target, mats)
    source_parts = len([obj for obj in target.objects if obj.type == "MESH"])
    batches = consolidate_by_material(target)
    bpy.context.scene["cobie_asset_id"] = "rain_city_run_foundry"
    bpy.context.scene["presentation_only"] = True
    bpy.context.scene["source_parts"] = source_parts
    bpy.context.scene["material_batches"] = batches
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE),compress=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT), export_format="GLB", use_selection=True, export_apply=True, export_materials="EXPORT", export_yup=True)
    print(f"Rain City foundry: parts={source_parts} batches={batches}")
    print(f"Saved {SOURCE}")
    print(f"Exported {OUTPUT}")


if __name__ == "__main__":
    main()
