"""Project-original Salmon Creek municipal walker, fixed-camera 8 x 8 atlas.

Reproduce with Blender 5.2:
  DISABLE_TELEMETRY=true /Applications/Blender.app/Contents/MacOS/Blender \
    --background --python tools/blender/build_salmon_walker_atlas.py
  uv run --with pillow python tools/blender/build_salmon_walker_atlas.py --pack

No external meshes, images, fonts or generated imagery are used. Numerals are
authored geometry. One Blender unit is one meter. The idle silhouette is 4.6 m.
All frames share one camera, one scale, one ground plane, and no crop/resizing.
"""

from __future__ import annotations

import hashlib
import json
import math
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/source/blender/salmon_creek_walker.blend"
FRAMES = ROOT / "builds/generated/salmon_creek_walker"
ATLAS = ROOT / "assets/sprites/enemies/atlases/salmon_creek_walker_foundry.png"
METADATA = ATLAS.with_suffix(".json")
CELL = 256
WORLD_HEIGHT = 4.6
ORTHO_SCALE = 5.5
CAMERA_HEIGHT = 2.3
DIRECTIONS = ["front", "front_left", "left", "back_left", "back", "back_right", "right", "front_right"]
ROWS = ["idle", "locomotion_a", "locomotion_b", "telegraph", "attack", "stagger", "milestone", "death"]


def material(name, color, metallic=0.0, roughness=0.5, emission=0.0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
    bsdf.inputs["Emission Strength"].default_value = emission
    return mat


def box(parent, name, location, dimensions, mat, bevel=0.04):
    bpy.ops.mesh.primitive_cube_add(size=1)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.parent = parent
    obj.location = location
    obj.data.materials.append(mat)
    if bevel:
        edge = obj.modifiers.new("Machined edge chamfer", "BEVEL")
        edge.width = bevel
        edge.segments = 2
        obj.modifiers.new("Weighted panel normals", "WEIGHTED_NORMAL")
    return obj


def cylinder(parent, name, location, radius, depth, mat, axis=(0, 0, 1), vertices=12):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth)
    obj = bpy.context.object
    obj.name = name
    obj.parent = parent
    obj.location = location
    obj.rotation_euler = Vector(axis).to_track_quat("Z", "Y").to_euler()
    obj.data.materials.append(mat)
    edge = obj.modifiers.new("Machined ring edge", "BEVEL")
    edge.width = 0.015
    edge.segments = 1
    obj.modifiers.new("Weighted ring normals", "WEIGHTED_NORMAL")
    return obj


def link(parent, name, start, end, width, depth, mat):
    delta = Vector(end) - Vector(start)
    obj = box(parent, name, (Vector(start) + Vector(end)) / 2, (width, depth, delta.length), mat)
    obj.rotation_euler = delta.to_track_quat("Z", "Y").to_euler()
    return obj


def piston(parent, name, start, end, mat):
    delta = Vector(end) - Vector(start)
    return cylinder(parent, name, (Vector(start) + Vector(end)) / 2, 0.055, delta.length, mat, delta, 10)


def empty(name, parent=None, location=(0, 0, 0)):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    obj.location = location
    return obj


def angular_panel(parent, name, location, width, height, depth, mat):
    """Cut-corner folded plate with a deliberate asymmetric shoulder edge."""
    outline = [(-.5, -.5), (.5, -.5), (.5, .23), (.20, .5), (-.5, .36)]
    verts = [(x*width, y*depth, z*height) for y in (-.5, .5) for x, z in outline]
    faces = [(4, 3, 2, 1, 0), (5, 6, 7, 8, 9)]
    faces += [(i, (i+1) % 5, (i+1) % 5+5, i+5) for i in range(5)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent, obj.location = parent, location
    obj.data.materials.append(mat)
    bevel = obj.modifiers.new("Folded plate edge", "BEVEL")
    bevel.width, bevel.segments = .025, 1
    obj.modifiers.new("Panel normals", "WEIGHTED_NORMAL")
    return obj


def hose(parent, name, points, mat):
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth, curve.bevel_resolution = .045, 1
    spline = curve.splines.new("BEZIER")
    spline.bezier_points.add(len(points)-1)
    for point, co in zip(spline.bezier_points, points):
        point.co = co
        point.handle_left_type = point.handle_right_type = "AUTO"
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    obj.data.materials.append(mat)


def ellipsoid(parent, label, center, scales, color, turns=28):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=turns, ring_count=16)
    mesh = bpy.context.object
    mesh.parent, mesh.name, mesh.location, mesh.scale = parent, label, center, scales
    mesh.data.materials.append(color)
    mesh.data.shade_smooth()
    return mesh


def bezel(parent, label, center, radius, gauge, color, axis=(0, -1, 0)):
    bpy.ops.mesh.primitive_torus_add(major_segments=32, minor_segments=8,
                                    major_radius=radius, minor_radius=gauge)
    obj = bpy.context.object
    obj.name, obj.parent, obj.location = label, parent, center
    obj.rotation_euler = Vector(axis).to_track_quat("Z","Y").to_euler()
    obj.data.materials.append(color)
    obj.data.shade_smooth()
    return obj


def curved_panel(parent, label, rings, finish):
    # Rounded coachbuilt fairings. Each station gives Z, centre Y and XY radii.
    n = 32
    coords = []
    for z,y,rx,ry in rings:
        for i in range(n):
            t = i*math.tau/n
            def flat(x):
                return math.copysign(abs(x)**.63,x)
            coords.append((rx*flat(math.cos(t)), y+ry*flat(math.sin(t)), z))
    faces = [tuple(reversed(range(n)))]
    for j in range(len(rings)-1):
        for i in range(n):
            a = j*n+i
            b = j*n+(i+1)%n
            faces.append((a,b,b+n,a+n))
    faces.append(tuple(range(len(coords)-n,len(coords))))
    geo = bpy.data.meshes.new(label)
    geo.from_pydata(coords, [], faces)
    geo.update()
    obj = bpy.data.objects.new(label, geo)
    obj.parent = parent
    geo.materials.append(finish)
    bpy.context.collection.objects.link(obj)
    for p in geo.polygons:
        p.use_smooth = len(p.vertices)==4
    return obj


def incoming(torso, state, alternate):
    # A stubborn steel bulldog in a municipal peaked cap. Lit eyebrows and the
    # side hoops move on their own pivots. Feet and upper chassis retain the
    # original pose library, camera registration and ground contact.
    m = MATS
    b, d, s, t = (m[i] for i in ("ink","dark","steel","teal"))
    yellow, gold, cream, edge = (m[i] for i in ("ochre","gold","cream","silver"))
    red, hot, blue = (m[i] for i in ("red","hot","cyan"))
    alert = state in ("telegraph", "attack","milestone")
    off = state == "death"
    lens = b if off else hot if alert else red
    cold = b if off else blue
    axis = (0,-1,0)

    # The big outer shell reads as one recognizable cobalt silhouette even
    # when the Walker is at the far side of the court.
    curved_panel(torso, "Carapace", [
        (-.16,.04,.57,.51),(.06,.02,.93,.77),(.43,.02,1.13,.80),
        (1.13,.03,1.23,.76),(1.36,.06,1.06,.75),(1.53,.09,.75,.6)], t)
    curved_panel(torso, "Ribbed lower rubber",[
        (-.27,0,.55,.41),(-.24,0,.88,.61),(-.1,0,.96,.7),(.08,0,1.02,.73)], d)
    for z,r,col in [(-.15,.94,gold),(-.06,.98,b),(.025,1.0,yellow)]:
        curved_panel(torso,"Brass drip edge", [(z,0,r,.72),(z+.057,0,r+.027,.74)],col)
    curved_panel(torso, "Shoulder flange", [
        (.87,.0,1.21,.85),(1.21,.03,1.25,.81),(1.31,.03,1.14,.77)], b)

    for side in (-1,1):
        # Split cheek guards and the distinctive red hazard chevrons.
        for i,(x,y,z,w,h,dep,color) in enumerate([
            (.76,-.69,.55,.70,.91,.30,yellow),(.77,-.84,.57,.48,.66,.10,d),
            (.74,-.91,.64,.45,.17,.06,cream),(.72,-.91,.43,.40,.14,.07,m["orange"]),
            (.71,-.91,.29,.36,.09,.065,gold)]):
            panel = angular_panel(torso,"Gorget %d / %d"%(side,i),(side*x,y,z),w,h,dep,color)
            panel.rotation_euler.y = -side*.30
        for z in (.28,.84):
            cylinder(torso,"Brass rosette",(side*.96,-.914,z),.048,.043,edge,axis,8)
        hose(torso,"Brass lanyard",[(side*.23,-.49,-.13),(side*.62,-.95,-.19),
              (side*.94,-.88,.02),(side*1.24,-.38,.37)], m["copper"])
        box(torso,"Hazard cowl",(side*1.12,.05,1.15),(.58,1.17,.58),yellow,.18)
        for i in range(3):
            plate = box(torso,"Enameled fins",(side*1.405,i*.204-.23,1.14),(.05,.11,.31),b,.02)
            plate.rotation_euler.x = -.3
        # Turquoise electric hoops, raised to frame the face at the tell.
        roll = empty("Signal reel", torso, (side*1.27,-.04,.65))
        roll.rotation_euler.y = -side*(.19 if not alert else .61)
        roll.rotation_euler.x = -.34 if state=="telegraph" else .16 if state=="attack" else 0
        roll.location.z += .38 if alert else -.38 if off else 0
        for label,y,r,h,paint in [("Flange",.0,.419,.79,d),("Casting",-.43,.392,.43,t),
              ("Rim",-.67,.421,.117,gold),("Sill",-.747,.384,.11,b),
              ("Glass",-.812,.25,.045,d),("Lamp",-.842,.129,.032,lens)]:
            cylinder(roll,label,(0,y,0),r,h,paint,axis,24)
        bezel(roll,"Signal gasket",(0,-.839,0),.303,.044,lens if alert else cold)
        bezel(roll,"Polished lip",(0,-.807,0),.378,.02,cream)
        for i in range(6):
            a = i*math.tau/6
            marker = box(roll,"Count wheel",(.285*math.sin(a),-.873,.285*math.cos(a)),
                     (.04,.033,.099),b,.005)
            marker.rotation_euler.y = a
        if state=="attack":
            bezel(roll,"Authority seal",(0,-.92,0),.45,.047,hot)
            ellipsoid(roll,"Verdict star",(0,-.94,0),(.238,.469,.238),hot)

    # Ticket punch and embossed collar, turquoise hazard heart.
    cylinder(torso,"Seal",(0,-.85,.26),.43,.334,b,axis,12)
    bezel(torso,"Inner gold",(0,-1.019,.26),.358,.042,gold)
    bezel(torso,"Clockwise",(0,-1.047,.26),.292,.025,cream)
    for x,z,r in [(0,.189,.132),(-.153,.306,.052),(.153,.306,.052),(-.06,.388,.061),(.06,.388,.061)]:
        cylinder(torso,"Impound paw",(x,-1.027,z),r,.035,cold,axis,16)
    head = empty("The Commissioner",torso,(0,-.42,1.17))
    head.rotation_euler.x = .11 if alert else -.12 if state=="stagger" else 0
    head.rotation_euler.z = (.09 if alternate else -.09) if state=="walk" else 0
    head.rotation_euler.y = .28 if state=="stagger" else 0
    ellipsoid(head,"Cast head",(0,-.02,.075),(.87,.646,.735),t)
    box(head,"Windshield",(0,-.497,.147),(1.60,.515,.598),b,.238)
    for side in (-1,1):
        ear = empty("Antenna hinge",head,(side*.743,0,.31))
        ear.rotation_euler.y = side * (.75 if off else .21 if alert else .46)
        for z,x,r,col in [(0,0,.245,b),(.035,0,.188,yellow),(.075,0,.128,t),(.08,0,.088,cold)]:
            cylinder(ear, "Hinge jewel", (x,-.395-z,0),r,.168,col,axis,20)
        angular_panel(ear,"Upright ear",(0,-.022,.275),.357,.578,.24,b)
        angular_panel(ear,"Ear brass",(0,-.116,.286),.274,.442,.11,yellow)
        # The fixed gaze points at camera in the frontal pose.
        gaze = empty("Scowl",head,(side*.36,-.756,.145))
        gaze.rotation_euler.y = -side * (.59 if state=="telegraph" else .29)
        if off or (side<0 and state=="stagger"):
            for k in (-1,1):
                dash = box(gaze,"Out of service",(0,-.047,0),(.28,.05,.048),cream,.014)
                dash.rotation_euler.y = k*.78
        else:
            box(gaze,"Scarlet slit",(0,-.015,0),(.457,.057,.144 if alert else .104),lens,.027)
            box(gaze,"Firefly",(-side*.069,-.052,.008),(.172,.042,.064),hot,.021)
            box(gaze,"Brow",(0,-.03,.153),(.61,.17,.088),gold,.038)
        ellipsoid(head, "Ceramic cheek", (side*.27,-.668,-.186),(.369,.281,.235),cream)
        for dx,dz in [(0,.01),(.093,.045),(.073,-.064)]:
            cylinder(head,"Whisker",(side*(.324+dx),-.933,-.198+dz),.027,.03,d,axis)
        fang = angular_panel(head,"Ivory fang",(side*.432,-.811,-.325),.117,.286,.165,cream)
        fang.rotation_euler.y = side*.28
    box(head,"Jaw",(0,-.579,-.358),(1.15,.51,.272),d,.121)
    for x in (-.283,-.145,0,.145,.283):
        box(head,"Voice grille",(x,-.842,-.403),(.074,.048,.107),edge,.015)
    ellipsoid(head,"Bulldog nose",(0,-.836,-.077),(.26,.215,.143),b)
    for x in (-.114,.114):
        ellipsoid(head,"Nostril",(x,-1.016,-.08),(.057,.029,.041),s)
    curved_panel(head, "Peak",[(.378,-.35,.90,.67),(.424,-.35,.965,.696),(.498,-.3,.928,.696)],b)
    curved_panel(head, "Yellow braid",[(.44,-.31,.959,.708),(.482,-.31,.961,.707)],yellow)
    curved_panel(head,"Municipal cap",[(.49,-.15,.806,.623),(.76,-.125,.93,.636),
                 (.858,-.1,.765,.548),(.903,-.08,.44,.38)],t)
    cylinder(head,"Cap pin",(0,-.815,.693),.165,.099,gold,axis,8)
    cylinder(head,"Pin inset",(0,-.875,.693),.108,.057,b,axis,8)
    box(head,"Inspector",(0,-.914,.69),(.05,.03,.167),cream,.006)
    box(head,"Gold pill",(0,-.1,.951),(.44,.326,.152),yellow,.064)
    box(head,"Last light",(0,-.1,1.005),(.31,.284,.165),lens,.067)

    # Reverse views carry the same motifs and pose motion.
    box(torso,"Counterweight",(0,.77,.81),(1.49,.55,1.42),s,.18)
    for x in (-.89,.89):
        cylinder(torso,"Spool",(x,.75,.855),.215,1.26,d,vertices=24)
        for z in (.28,.56,1.09,1.38):
            cylinder(torso,"Braid",(x,.754,z),.229,.103,gold,vertices=24)
    for j in range(5):
        box(torso,"Return louvre",(0,1.061,.38+j*.131),(1.21,.091,.065),d,.023)
    box(torso,"Rear seal",(0,1.049,1.223),(1.33,.06,.277),cream,.043)
    for k in range(-3,4):
        bar = box(torso,"Rear stripe",(k*.177,1.085,1.227),(.105,.02,.234),m["orange"],.006)
        bar.rotation_euler.y = -.44


def build_walker(state="idle", alternate=False):
    """Named procedural joints keep feet planted; no per-frame image transforms."""
    root = empty("Municipal impound walker — original source")
    root["cobie_asset_id"] = "salmon_creek_walker_foundry"
    root["intended_world_height"] = WORLD_HEIGHT
    root["pose"] = state
    root["gait_alternate"] = alternate
    torso = empty("Articulated upper chassis", root, (0, 0, 2.4))
    tilt, lower, yaw = 0.0, 0.0, 0.0
    if state == "telegraph":
        lower, tilt = -0.16, 0.09
    elif state == "attack":
        lower, tilt = -0.1, -0.08
    elif state == "hurt":
        tilt, yaw = -0.10, 0.12
        torso.rotation_euler.y = -0.14
    elif state == "stagger":
        lower, tilt = -0.40, 0.24
        torso.rotation_euler.y = 0.17
    elif state == "milestone":
        lower, tilt = -0.18, -0.08
    elif state == "death":
        lower, tilt = -1.25, -0.38
        torso.rotation_euler.y = 0.27
    elif state == "brace":
        lower, tilt = -0.3, 0.12
    torso.location.z += lower
    torso.rotation_euler.x = tilt
    torso.rotation_euler.z = yaw
    m = MATS

    incoming(torso, state, alternate)

    for side, sign in enumerate((-1, 1)):
        foot_x, foot_y, foot_z = sign * .79, -.13, 0.0
        knee_y, knee_z = -.19, 1.16
        if state == "walk":
            stride = sign * (-1 if alternate else 1)
            foot_y += stride * .38
            foot_x += .08 * stride
            foot_z = .21 if stride > 0 else 0
            knee_y -= stride * .24
            knee_z += .12 if stride > 0 else -.04
        if state in ("telegraph", "stagger", "brace", "milestone"):
            foot_x += sign * .12
            knee_y -= .16
            knee_z += lower * .55
        if state == "death":
            foot_x += sign * .23
            foot_y += .15
            knee_z = .43
            knee_y = -.43
        hip = (sign * .73, .10, 2.40 + lower)
        knee = (foot_x, knee_y, knee_z)
        ankle = (foot_x, foot_y + .08, .35 + foot_z)
        link(root, f"Upper hydraulic leg {side}", hip, knee, .43, .51, m["dark"])
        link(root, f"Ochre thigh shell {side}", (hip[0], hip[1]-.17, hip[2]-.12), (knee[0], knee[1]-.17, knee[2]+.10), .50, .30, m["ochre"])
        cylinder(root, f"Visible knee hinge {side}", knee, .27, .66, m["steel"], (1, 0, 0))
        cylinder(root, f"Knee end cap {side}", (knee[0] + sign*.34, knee[1], knee[2]), .18, .04, m["dark"], (1, 0, 0))
        link(root, f"Teal lower leg shell {side}", knee, ankle, .48, .45, m["teal"])
        # Each lower shell has a bevelled inset, two crossing wind chevrons
        # and serial lights following the real ankle and knee positions.
        for j in range(3):
            point = Vector(hip).lerp(Vector(knee),.30+j*.116)
            point.y -= .342
            bar = box(root, "Clerk chevron", point,(.305,.054,.057),m["cream" if j==0 else "steel"],.009)
            bar.rotation_euler.y = sign*.22
        if state != "death":
            shin = Vector(knee).lerp(Vector(ankle),.53)
            shin.y -= .25
            box(root, "Shin inlay",shin,(.237,.064,.294),m["ink"],.032)
            for j in range(2):
                box(root, "Serial lamps",shin+Vector((j*.09-.047,-.042,0)),(.043,.023,.16),
                    m["amber" if state=="telegraph" else "cyan"],.012)
        piston(root, f"Exposed silver piston {side}", (hip[0] + sign*.28, hip[1]-.18, hip[2]-.16), (knee[0] + sign*.28, knee[1]-.24, knee[2]), m["silver"])
        piston(root, f"Shin piston {side}", (knee[0], knee[1]+.27, knee[2]), (ankle[0], ankle[1]+.24, ankle[2]), m["silver"])
        hose(root, f"External hip hydraulic hose {side}", [
            (hip[0]+sign*.20, hip[1]-.35, hip[2]),
            (hip[0]+sign*.44, hip[1]-.38, hip[2]-.27),
            (knee[0]+sign*.45, knee[1]-.34, knee[2]+.28),
            (knee[0]+sign*.30, knee[1]-.32, knee[2]),
        ], m["dark"])
        hose(root, f"Knee return hose {side}", [
            (knee[0]-sign*.23, knee[1]-.22, knee[2]+.10),
            (knee[0]-sign*.36, knee[1]-.36, knee[2]-.12),
            (ankle[0]-sign*.29, ankle[1]-.28, ankle[2]+.10),
        ], m["dark"])
        # Cuffed gaiters with a round forward-facing inspection stamp.
        for z,radius,thickness,mat in ((0,.29,.21,m["dark"]),(-.108,.229,.084,m["ochre"]),
                                      (-.157,.176,.08,m["ink"]),(-.204,.1,.047,m["silver"])):
            cylinder(root,"Inspection badge",(knee[0],knee[1]-.239+z,knee[2]),radius,thickness,mat,(0,-1,0),16)
        for offset,color in ((.0,m["dark"]),(.057,m["cream"])):
            cylinder(root,"Gaiter",(ankle[0],ankle[1],ankle[2]+.09+offset),.314,.069,color,vertices=16)
        box(root, f"Flat ground foot {side}", (foot_x, foot_y-.10, .16+foot_z), (.77, 1.10, .32), m["dark"], .08)
        for tread in range(5):
            box(root,"Pad tread",(foot_x+.372*sign,foot_y-.474+tread*.188,.103+foot_z),(.069,.103,.143),m["steel"],.014)
        box(root, f"Ochre toe armor {side}", (foot_x, foot_y-.42, .26+foot_z), (.70, .43, .20), m["ochre"], .04)
        for stripe in (-.22, 0, .22):
            band = box(root, f"Toe top hazard stripe {side} {stripe}", (foot_x+stripe, foot_y-.43, .366+foot_z), (.085, .29, .012), m["dark"], .002)
            band.rotation_euler.z = -.35
            front_band = box(root, f"Toe front hazard stripe {side} {stripe}", (foot_x+stripe, foot_y-.64, .265+foot_z), (.075, .012, .13), m["dark"], .002)
            front_band.rotation_euler.y = -.35
        for stripe in (-.20, .20):
            box(root, f"Toe cream witness {side} {stripe}", (foot_x+stripe, foot_y-.65, .27+foot_z), (.10, .02, .08), m["cream"], .005)
    return root


def setup():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 32
    scene.cycles.use_denoising = True
    scene.cycles.seed = 237
    scene.cycles.max_bounces = 4
    scene.render.resolution_x = CELL
    scene.render.resolution_y = CELL
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "8"
    scene.render.filter_size = 1.0
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.world.color = (.045, .045, .045)
    bpy.ops.object.camera_add(location=(0, -12, CAMERA_HEIGHT))
    camera = bpy.context.object
    camera.name = "Fixed level orthographic atlas camera"
    camera.rotation_euler = (math.pi/2, 0, 0)
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = ORTHO_SCALE
    scene.camera = camera
    for location, energy, size, color in (
        ((-4, -5, 8), 1170, 3.0, (1, .77, .531)),
        ((4, -4, 4), 671, 4, (.41, .74, 1)),
        ((3, 4, 6), 2130, 2.1, (.32, .71, 1)),
        ((-4, 4, 3.7), 2510, 1.71, (1.0, .343, .067)),
    ):
        bpy.ops.object.light_add(type="AREA", location=location)
        light = bpy.context.object
        light.data.energy, light.data.size, light.data.color = energy, size, color
        light.rotation_euler = (Vector((0, 0, 2.3)) - light.location).to_track_quat("-Z", "Y").to_euler()
    return {
        "ink": material("Pitch lacquer", (.004,.008,.019),.322,.218),
        "gold": material("Daylight brass", (.97,.552,.087),.82,.22),
        "copper": material("Weathered trim", (.514,.16,.078),.62,.41),
        "orange": material("Fire engine", (.776,.052,.023),.456,.30),
        "hot": material("Flare", (1.0,.61,.12),.09,.24,8.3),
        "teal": material("Municipal teal enamel", (.019, .187, .233), .49, .326),
        "ochre": material("Ochre impound armor", (.97, .383, .027), .49, .361),
        "steel": material("Charcoal structural steel", (.09, .12, .135), .65, .49),
        "dark": material("Dark joint steel", (.011, .020, .038), .45, .348),
        "silver": material("Hydraulic piston steel", (.55, .72, .78), .81, .218),
        "cream": material("Cream municipal markings", (.84, .85, .71), .12, .50),
        "red": material("Compact red threat sensor", (1.0, .009, .001), .2, .26, 4.7),
        "cyan": material("Recoverable cyan core", (.008, .83, .971), .2, .25, 4.2),
        "amber": material("Restrained amber warning", (.95, .30, .016), .2, .28, 1.3),
    }


def render():
    global MATS
    MATS = setup()
    FRAMES.mkdir(parents=True, exist_ok=True)
    SOURCE.parent.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    canonical = build_walker()
    scene = bpy.context.scene
    scene["atlas_contract"] = "8x8, 256 pixel cells; no crop or per-frame normalization"
    scene["direction_order"] = ",".join(DIRECTIONS)
    scene["source_license"] = "Project-original geometry and materials; repository license"
    scene["procedural_pose_source"] = "tools/blender/build_salmon_walker_atlas.py"
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE),compress=True)
    current = canonical
    for row, pose in enumerate(ROWS):
        if "--proof" in sys.argv and row not in (0,3,7): continue
        for obj in list(current.children_recursive) + [current]:
            bpy.data.objects.remove(obj, do_unlink=True)
        state = "walk" if pose.startswith("locomotion") else pose
        current = build_walker(state, row == 2)
        for col, direction in enumerate(DIRECTIONS):
            if "--proof" in sys.argv and col not in (0,1,3):
                continue
            # Godot forward.cross(observer).y is positive for an observer on actor left.
            # Positive Blender +Z turns expose that same left flank.
            current.rotation_euler.z = col * math.pi/4
            scene.render.filepath = str(FRAMES / f"frame_{row}_{col}.png")
            bpy.ops.render.render(write_still=True)
    print(f"Rendered {9 if '--proof' in sys.argv else len(ROWS)*len(DIRECTIONS)} fixed-camera frames: {FRAMES}", flush=True)


def pack():
    from PIL import Image, ImageChops, ImageDraw
    atlas = Image.new("RGBA", (CELL * len(DIRECTIONS), CELL * len(ROWS)))
    records, frames = [], []
    for row, pose in enumerate(ROWS):
        for col, direction in enumerate(DIRECTIONS):
            frame = Image.open(FRAMES / f"frame_{row}_{col}.png").convert("RGBA")
            if frame.size != (CELL, CELL):
                raise ValueError("Unexpected render dimensions")
            alpha = frame.getchannel("A")
            bbox = alpha.point(lambda value: 255 if value >= 128 else 0).getbbox()
            full_bbox = alpha.getbbox()
            if not bbox or not full_bbox or min(full_bbox[:2]) < 4 or max(full_bbox[2:]) > CELL-4:
                raise ValueError(f"Blank or clipped cell {row},{col}: {full_bbox}")
            records.append({"index": row*8+col, "row": row, "column": col,
                            "state": pose, "direction": direction,
                            "opaque_bbox_xyxy_exclusive": list(bbox), "alpha_bbox_xyxy_exclusive": list(full_bbox),
                            "sha256_rgba": hashlib.sha256(frame.tobytes()).hexdigest()})
            frames.append(frame)
            atlas.alpha_composite(frame, (col*CELL, row*CELL))
    baselines = {record["opaque_bbox_xyxy_exclusive"][3] for record in records if record["state"] != "death"}
    if len(baselines) != 1:
        raise ValueError(f"Inconsistent living-frame ground baseline: {sorted(baselines)}")
    if len({record["sha256_rgba"] for record in records}) != len(ROWS) * len(DIRECTIONS):
        raise ValueError("Duplicated cells")
    gait_deltas = []
    for col in range(8):
        changed = ImageChops.difference(frames[8+col], frames[16+col]).convert("RGB")
        samples = changed.get_flattened_data() if hasattr(changed, "get_flattened_data") else changed.getdata()
        pixels = sum(1 for pixel in samples if max(pixel) > 10)
        if pixels < 150:
            raise ValueError(f"Gait not visibly distinct in direction {col}: {pixels}")
        gait_deltas.append(pixels)
    baseline = baselines.pop()
    height = records[0]["opaque_bbox_xyxy_exclusive"][3] - records[0]["opaque_bbox_xyxy_exclusive"][1]
    pixel_size = WORLD_HEIGHT / height
    ATLAS.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(ATLAS, optimize=True)
    metadata = {
        "asset_id": "salmon_creek_walker_foundry", "schema_version": 2,
        "source": "res://assets/source/blender/salmon_creek_walker.blend",
        "source_script": "res://tools/blender/build_salmon_walker_atlas.py",
        "runtime_atlas": "res://assets/sprites/enemies/atlases/salmon_creek_walker_foundry.png",
        "authoring": "Project-original Blender geometry and materials; no third-party assets or generated imagery",
        "blender_version": "5.2.0 LTS", "renderer": "Cycles CPU, 32 samples, denoising, seed 237",
        "grid": [len(DIRECTIONS), len(ROWS)], "cell_size": [CELL, CELL], "atlas_size": list(atlas.size),
        "direction_order": DIRECTIONS, "direction_yaw_degrees": [0, 45, 90, 135, 180, 225, 270, 315],
        "pose_rows": ROWS, "reaction_orientation": "eight directional views in every reaction row",
        "reaction_pose_aliases": {"alert": "telegraph", "hurt": "stagger"},
        "opaque_alpha_threshold": 128, "opaque_frame_height": height,
        "feet_baseline_px": baseline, "feet_baseline_convention": "exclusive bottom edge, measured from top of cell",
        "intended_world_height": WORLD_HEIGHT, "pixel_size": pixel_size,
        "sprite_position_y": (baseline-CELL/2)*pixel_size,
        "camera": {"projection": "orthographic", "ortho_scale_m": ORTHO_SCALE, "position_m": [0, -12, CAMERA_HEIGHT], "target_m": [0, 0, CAMERA_HEIGHT], "fixed_for_all_frames": True},
        "lighting": "Sunset key, blue fill and twin amber and cyan rims; transparent film; no ground mesh",
        "filter": "linear_mipmap", "alpha_mode": "alpha_cut_discard", "compression": "lossless", "mipmaps": True,
        "animation_fps": 7.0, "far_animation_fps": 2.5,
        "gait_changed_pixels_over_10_rgb": gait_deltas,
        "source_sha256": hashlib.sha256(SOURCE.read_bytes()).hexdigest(),
        "source_script_sha256": hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
        "atlas_sha256": hashlib.sha256(ATLAS.read_bytes()).hexdigest(),
        "frames": records,
    }
    METADATA.write_text(json.dumps(metadata, indent=2) + "\n")
    preview = Image.new("RGB", atlas.size, (40, 48, 55))
    preview.paste(atlas, mask=atlas.getchannel("A"))
    draw = ImageDraw.Draw(preview)
    for record in records:
        x, y = record["column"]*CELL, record["row"]*CELL
        draw.text((x+5, y+5), f'{record["index"]}: {record["state"]} {record["direction"]}', fill=(220, 225, 225))
        draw.line((x, y+baseline, x+CELL, y+baseline), fill=(65, 85, 85))
    preview.save(FRAMES / "contact_sheet.png")
    print(json.dumps({key: metadata[key] for key in ("opaque_frame_height", "feet_baseline_px", "pixel_size", "sprite_position_y", "gait_changed_pixels_over_10_rgb", "atlas_sha256", "source_sha256")}, indent=2))
    print(f"Preview: {FRAMES / 'contact_sheet.png'}")


if __name__ == "__main__":
    if "--pack" in sys.argv:
        pack()
    else:
        import bpy
        from mathutils import Vector
        render()
