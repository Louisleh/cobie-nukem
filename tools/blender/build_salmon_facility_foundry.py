"""Original Salmon Creek facility presentation; no collision or navigation.
Blender 5.2: --background --python tools/blender/build_salmon_facility_foundry.py
Godot coordinates are authored in metres. Uses only original primitive geometry.
"""
from pathlib import Path
import sys
import math
import random
import bpy
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_salmon_opening_foundry import box, cylinder_between, material, reset_scene, consolidate_by_material

ROOT = Path(__file__).resolve().parents[2]


def build_grandstand(b, pipe):
    # The playable sideline ends at x=12.7. The spectator deck rises outside
    # that envelope so the canopy can shape the skyline without covering turf.
    for row in range(5):
        x = 13.25 + row * .72
        y = 4.16 + row * .37
        b('GrandstandRiser', (x, y, -9.0), (.73, .39, 16.4), 'steel')
        for z in [-15.25, -10.9, -6.55, -2.7]:
            b('GrandstandTimberSeat', (x, y + .22, z), (.47, .10, 3.5), 'cedar')
    b('GrandstandFascia', (12.69, 3.72, -9.0), (.12, .72, 16.8), 'dark')
    b('GrandstandFasciaRail', (12.63, 4.05, -9.0), (.09, .13, 16.9), 'panel')
    for z in [-16.9, -13.1, -9.0, -4.9, -1.1]:
        b('GrandstandFasciaPier', (12.61, 3.72, z), (.12, .62, .22), 'steel')
        pipe('GrandstandRaker', (13.05, 4.1, z), (17.15, 5.35, z), .11)
        b('CanopyUpright', (17.15, 6.42, z), (.20, 2.5, .20), 'steel')
        pipe('CanopyKnee', (17.15, 6.42, z), (15.75, 7.2, z), .077)
    canopy = b('GrandstandStandingSeamCanopy', (15.22, 7.28, -9.0), (4.65, .22, 17.6), 'steel', .034)
    canopy.rotation_euler.y = math.radians(4)
    b('CanopyDeepEdge', (12.99, 7.45, -9.0), (.18, .32, 17.65), 'dark')
    b('CanopyDripEdge', (12.89, 7.6, -9.0), (.10, .07, 17.7), 'panel')
    for z in [-14.6, -8.7, -2.8]:
        b('GrandstandRecessedPractical', (13.4, 7.25, z), (.2, .075, .88), 'light')
    # Three tall panes, a roof overhang and a mast give the box its silhouette.
    b('PressBoxPlinth', (15.77, 7.87, -13.65), (2.14, 1.0, 5.15), 'steel')
    b('PressBoxShell', (15.75, 9.33, -13.65), (2.3, 1.95, 5.9), 'cedar', .045)
    b('PressBoxGlazingRecess', (14.57, 9.44, -13.65), (.16, 1.17, 4.96), 'dark', .03)
    for z in [-15.22, -13.65, -12.08]:
        b('PressBoxGlazing', (14.478, 9.50, z), (.04, .79, 1.38), 'steel')
        b('PressBoxGlazingSill', (14.425, 9.06, z), (.14, .09, 1.45), 'panel')
    b('PressBoxOverhang', (15.65, 10.37, -13.65), (3.08, .17, 6.48), 'dark', .026)
    pipe('PressBoxAntenna', (16.25, 10.35, -15.9), (16.25, 11.63, -15.9), .045)
    pipe('PressBoxAntennaArray', (16.25, 11.43, -16.35), (16.25, 11.43, -15.45), .036)


def dress_shed(b, pipe):
    # Tie the actual west generator and east equipment cage into the shed
    # carpentry. The face hardware hugs the existing dressed footprint.
    for z in [-24, -30, -36, -42]:
        for side in [-1, 1]:
            pipe('ShedTimberKnee', (side * 6.48, 3.08, z), (side * 5.19, 3.98, z), .14, 'cedar')
            b('ShedBraceShoe', (side * 6.49, 3.12, z), (.38, .26, .4), 'steel')
    for x in [-4.34, 4.34]:
        b('ShedLongitudinalPurlin', (x, 4.13, -32), (.2, .18, 22.5), 'cedar')
    for y in [.31, 2.46]:
        b('EquipmentCageFaceRail', (3.075, y, -34.0), (.085, .13, 4.05), 'steel')
    for z in [-35.96, -34.66, -33.34, -32.04]:
        b('EquipmentCageMullion', (3.06, 1.4, z), (.11, 2.68, .12), 'panel')
    b('EquipmentCageEndFrame', (4.62, 1.4, -31.96), (2.95, 2.62, .075), 'dark')
    for x in [3.22, 3.85, 4.62, 5.39, 6.02]:
        b('EquipmentCageEndStile', (x, 1.4, -31.89), (.10, 2.65, .10), 'steel')
    for y in [.32, 1.42, 2.46]:
        b('EquipmentCageEndRail', (4.62, y, -31.83), (2.95, .11, .10), 'panel')
    for z in [-35.31, -34, -32.69]:
        b('EquipmentCageSetback', (3.066, 1.43, z), (.08, 1.87, 1.18), 'dark')
        for y in [.79, 1.15, 1.51, 1.87, 2.23]:
            b('EquipmentCageLouver', (3.015, y, z), (.12, .105, 1.08), 'steel')
    b('GeneratorEndPlate', (-4.7, .74, -35.57), (2.3, 1.01, .08), 'steel', .044)
    b('GeneratorAirIntake', (-4.7, .73, -35.521), (1.65, .62, .03), 'dark')
    for x in [-5.37, -5.04, -4.70, -4.36, -4.03]:
        b('GeneratorGrille', (x, .73, -35.48), (.08, .54, .12), 'panel')
    pipe('GeneratorOverheadDischarge', (-4.43, 3.17, -36.5), (-4.43, 3.17, -41.95), .15)
    pipe('GeneratorOverheadElbow', (-4.43, 3.17, -41.95), (-4.58, 3.45, -42.5), .15)
    for z in [-37.2, -40.4, -41.83]:
        pipe('GeneratorCompressionCollar', (-4.43, 3.17, z), (-4.43, 3.17, z + .13), .209, 'panel')


def build_dewatering_works(b, pipe):
    # Keep the low-lane assembly in the wall-side fixture strip. Cant the
    # stem toward the tunnel entrance so the rim reads head-on early.
    b('DewateringBulkheadPlate', (-4.51, 1.55, -64.95), (.16, 2.74, 3.56), 'dark', .028)
    pipe('PumpIntake', (-4.15, .86, -61.8), (-4.15, .86, -64.4), .24)
    pipe('PumpVolute', (-4.25, 1.40, -65.3), (-3.93, 1.40, -64.95), .84, 'steel', 16)
    pipe('PumpVoluteEdge', (-3.98, 1.40, -64.97), (-3.89, 1.40, -64.88), .77, 'panel', 16)
    pipe('PumpTaperedHousing', (-3.91, 1.40, -64.90), (-3.86, 1.40, -64.84), .66, 'dark', 16)
    # The tangential shoe overlaps the circular casing and turns the rising
    # branch into a cast cutwater silhouette rather than stacked cylinders.
    b('PumpCutwaterShoe', (-4.19, 2.0, -65.66), (.41, .82, .48), 'steel', .06)
    pipe('PumpRise', (-4.2, 2.23, -65.67), (-4.2, 3.10, -65.67), .245)
    pipe('PumpDischargeElbow', (-4.2, 3.1, -65.67), (-4.2, 3.37, -65.93), .245)
    pipe('PumpReturnMain', (-4.2, 3.37, -65.93), (-4.2, 3.37, -76.2), .24)
    for z in [-61.95, -62.85, -63.98]:
        pipe('PumpIntakeFlange', (-4.15, .86, z), (-4.15, .86, z+.15), .31, 'amber')
    for z in [-66.1, -68.1, -72.2, -76.08]:
        pipe('PumpDischargeFlange', (-4.2, 3.37, z), (-4.2, 3.37, z+.14), .29, 'panel')
    # Keep the handwheel visibly open between the six cast spokes.
    wheel_center = (-3.86, 1.53, -64.44)
    rim = []
    for index in range(12):
        angle = math.tau * index / 12
        rim.append((wheel_center[0] - .48 * math.cos(angle),
                    wheel_center[1] + .71 * math.sin(angle),
                    wheel_center[2] + .52 * math.cos(angle)))
    for index, point in enumerate(rim):
        pipe('PumpHandwheelRim', point, rim[(index+1) % len(rim)], .053, 'amber', 6)
        if index % 2 == 0:
            pipe('PumpHandwheelSpoke', wheel_center, point, .037, 'amber', 6)
    pipe('PumpHandwheelAxle', (-4.19, 1.53, -64.70), wheel_center, .15, 'steel', 12)
    pipe('PumpHandwheelNut', wheel_center, (-3.77, 1.53, -64.36), .10, 'panel')
    for z in [-52, -57, -67, -72, -77]:
        for side in [-1, 1]:
            pipe('TunnelRibHaunch', (side * 4.61, 3.05, z), (side * 3.72, 3.78, z), .13)
            b('TunnelRibJoin', (side * 4.58, 3.1, z), (.24, .35, .66), 'panel')
    # Small side-marker cutouts follow the raised route, keeping its walking
    # surface and collar sightline clear. They sit in the existing divider.
    for z in [-62.65, -64.2, -65.8, -67.35]:
        b('RaisedLaneMarkerRecess', (1.29, .97, z), (.045, .23, .46), 'dark')
        b('RaisedLaneMarkerInlay', (1.26, .97, z), (.025, .055, .24), 'panel')


def dress_impound(b, pipe):
    # Add the rear chord and cross ties in real depth. The beam frames the
    # arena sky, bracket, and Walker without hanging new shapes in its path.
    for y in [7.35, 8.55]:
        b('CraneRearChord', (0, y, -149.15), (29, .22, .35), 'steel')
    for x in range(-14, 15, 4):
        for y in [7.35, 8.55]:
            b('CraneChordCrossTie', (x, y, -148.6), (.22, .21, 1.2), 'panel')
        pipe('CraneInnerWeb', (x, 7.44, -149.08), (x+2, 8.46, -149.08), .071)
    for side in [-1, 1]:
        for y in [1.6, 3.3, 5.0, 6.7]:
            b('CraneColumnInset', (side * 13.7, y + .74, -147.50), (.41, 1.18, .1), 'dark')
            b('CraneColumnInlay', (side * 13.7, y + .78, -147.44), (.11, .72, .035), 'amber')
        pipe('CraneTopOutrigger', (side * 13.57, 6.1, -148), (side * 11.9, 7.39, -148), .19)
    for x in [-3.5, 3.5]:
        b('VaultDoorWingRecess', (x, 2.8, -165.94), (.74, 5.03, .18), 'steel', .03)
        for y in [1.25, 2.2, 3.15]:
            b('VaultDoorRaisedBatten', (x, y, -165.83), (.62, .14, .12), 'panel')
    b('HoistMagnetSole', (0, 4.74, -148), (2.27, .08, .87), 'dark')
    for x in [-.89, -.45, 0, .45, .89]:
        b('HoistMagnetPole', (x, 4.69, -148), (.16, .08, .68), 'steel')


def main():
    kit = reset_scene()
    kit.name = 'SALMON_FACILITY_FOUNDRY'
    mats = {
        'steel': material('Facility Oxidized Steel', (0.095, .15, .155, 1), .55, .48),
        'panel': material('Facility Bone Enamel', (.54, .61, .57, 1), .22, .55),
        'dark': material('Facility Recess', (.018, .032, .036, 1), .15, .76),
        'amber': material('Facility Safety Ochre', (.66, .34, .065, 1), .15, .55),
        'cedar': material('Facility Damp Cedar', (.19, .105, .055, 1), 0, .85),
        'light': material('Facility Practical Warm', (.86, .64, .30, 1), 0, .5, 1.1),
        'screen': material('Facility Instrument Green', (.14, .40, .35, 1), 0, .5, .45),
        'fir': material('Facility Evergreen', (.035, .09, .065, 1), 0, .9),
    }
    def b(name, p, size, mat, bevel=0):
        return box(kit, name, p, size, mats[mat], bevel)
    def pipe(name, a, c, r=.07, mat='steel', vertices=10):
        return cylinder_between(kit, name, a, c, r, mats[mat], vertices)
    build_grandstand(b, pipe)
    # Layered fir skyline outside the authoritative field walls, no lane occlusion.
    for side in [-1, 1]:
        for i in range(11):
            x = side*(15.5 + (i%3)*1.5 + math.sin(i*2.1)*.6)
            z = 15-i*4.1 + math.sin(i*1.7)*1.3
            if side == 1 and -20 < z < 0:
                x += 5.8
            h = 6.6+(i%4)*1.2 + math.sin(i*1.3)*1.5
            pipe('FirTrunk', (x,0,z),(x,h*.8,z),.16,'cedar')
            for tier in range(4):
                y = h*(.3+tier*.17)
                bpy.ops.mesh.primitive_cone_add(vertices=9, radius1=(h*.24)*(1-tier*.17), radius2=0, depth=h*.43, location=(x,-z,y))
                obj=bpy.context.object; obj.name='LayeredFir'; obj.data.materials.append(mats['fir'])
                rng=random.Random(1100+side*100+i*4+tier)
                for vertex in obj.data.vertices:
                    if vertex.co.z < 0:
                        vertex.co.x *= rng.uniform(.72,1.18)
                        vertex.co.y *= rng.uniform(.72,1.18)
                        vertex.co.z += rng.uniform(-.22,.22)
                obj.rotation_euler.z=i*.73+tier*.33
                obj.rotation_euler.x=math.sin(i*1.3)*.045
    # Shed gateway: deep eaves and raised gable frame, leave door opening +/-4m.
    for x in [-5.6,5.6]:
        b('ShedFrontTimber', (x,2.1,-19.7),(2.8,4.2,.55),'cedar',.04)
        for y in [.35,1.05,1.75,2.45,3.15,3.85]:
            b('CedarBoardSeam',(x,y,-19.39),(2.75,.035,.035),'dark')
    b('ShedLintel',(0,4.3,-19.5),(15,.7,1.2),'cedar',.045)
    b('ShedCanopy',(0,4.75,-19.6),(16,.18,3.0),'steel',.03)
    pipe('GableWest',(-7.5,4.9,-19),(0,6.1,-19),.15,'cedar')
    pipe('GableEast',(0,6.1,-19),(7.5,4.9,-19),.15,'cedar')
    for x in [-4.5,4.5]:
        b('EntryLampHousing',(x,3.65,-18.95),(.65,.4,.4),'dark',.04)
        b('EntryWarmLamp',(x,3.6,-18.71),(.5,.22,.05),'light')
    dress_shed(b, pipe)
    # A sports-service facade becomes institutional at the shed's far threshold.
    for x in [-4.35,4.35]:
        b('FacilityThresholdPier',(x,2,-43.45),(.55,4,.8),'panel',.06)
        b('ThresholdAmberEdge',(x,1.7,-42.98),(.1,3.25,.08),'amber')
    b('FacilityThresholdHeader',(0,3.75,-43.45),(8.2,.45,.8),'panel',.05)
    b('ThresholdInstrument',(0,3.73,-42.99),(2.8,.17,.05),'screen')
    # Trace the real switch to the shutter motor using one overhead conduit.
    pipe('RelayRise',(-6.16,1.25,-39),(-6.16,3.42,-39),.09,'amber')
    pipe('RelayFeed',(-6.16,3.42,-39),(-6.16,3.42,-43.0),.09,'amber')
    pipe('ShutterFeed',(-6.16,3.42,-43.0),(-4.38,3.42,-43.0),.09,'amber')
    b('ShutterMotor',(-4.38,3.42,-43.0),(.76,.63,.58),'steel',.055)
    for x in [-4.56,-4.38,-4.2]:
        b('RelayVent',(x,3.42,-42.69),(.07,.33,.04),'dark')
    # Tunnel surface articulation stays against side boundaries and ceiling.
    for z in range(-79,-47,6):
        for side in [-1,1]:
            b('UtilityRecess',(side*4.65,1.85,z),(.1,2.6,4.8),'dark')
            b('UtilityPanel',(side*4.56,1.65,z),(.13,1.95,4.55),'steel',.035)
            b('UtilitySkirting',(side*4.4,.35,z),(.24,.38,5.8),'panel')
            for zz in [z-2.2,z+2.2]:
                b('RibFoot',(side*4.45,.65,zz),(.6,1.3,.6),'steel',.04)
            b('BulkheadLamp',(side*4.25,2.9,z),(.2,.16,1.0),'light')
        b('CableTray',(2.8,3.8,z),(1.0,.16,5.9),'steel')
        for x in [2.55,2.85,3.15]:
            pipe('OverheadCable',(x,3.65,z-2.8),(x,3.65,z+2.8),.06,'dark')
    build_dewatering_works(b, pipe)
    # Lab: paired processing bays, bone-white panels with dark seams. Keep the
    # secret-panel east opening (-107..-100) completely clear.
    for side in [-1,1]:
        for z in [-117,-111,-105,-99,-93,-87]:
            if side==1 and z in [-105,-99]:
                continue
            x=side*11.55
            b('InspectionBayPanel',(x,2.35,z),(.3,4.2,5.7),'panel',.045)
            b('InspectionBayRecess',(side*11.34,2.1,z),(.16,2.5,4.5),'dark')
            for zz in [z-1.7,z,z+1.7]:
                b('KennelMullion',(side*11.2,2.1,zz),(.18,2.45,.12),'steel')
            b('BaySafetyRail',(side*10.95,.85,z),(.12,.12,5.3),'amber')
            b('BayTaskLamp',(side*11.1,3.8,z),(.22,.1,2.4),'light')
    # Inspection arch with open silhouette: the old solid box falsely looked
    # like a wall across the walkable centre. Lens is above head height.
    for x in [-2.75,2.75]:
        b('ScannerPier',(x,2.15,-110),(.5,4.3,.65),'panel',.065)
        b('ScannerSensor',(x,1.8,-109.63),(.23,1.8,.08),'screen')
    b('ScannerHeader',(0,4.1,-110),(5.5,.55,.8),'steel',.06)
    b('ScannerCore',(0,3.96,-109.53),(1.15,.25,.12),'amber',.04)
    # Paired accumulator cells at the release station, over the existing bench.
    for z in [-113.1,-112.22]:
        pipe('CellCore',(9.38,1.86,z),(9.38,2.76,z),.27,'screen')
        for y in [1.86,2.24,2.7]:
            pipe('CellBand',(9.38,y,z),(9.38,y+.09,z),.32,'steel')
        pipe('CellTerminal',(9.38,2.76,z),(9.38,2.97,z),.13,'amber')
    pipe('TransferBus',(9.38,2.98,-112.22),(9.38,2.98,-117.6),.071,'amber')
    b('SwitchBackplate',(8.5,1.38,-117.82),(1.48,2.26,.18),'steel',.09)
    b('SwitchHeader',(8.5,2.44,-117.7),(1.26,.1,.08),'light')
    # Safety caps/ribs dress gameplay-owned solid bridge guardrails.
    for x in [-5.15,5.15]:
        b('BridgeRailCap',(x,1.25,-124),(.44,.15,8.0),'amber',.035)
        for z in [-127.6,-125.2,-122.8,-120.4]:
            b('BridgeRailRib',(x,0.65,z),(.36,1.1,.12),'steel',.025)
    for side in [-1,1]:
        b('LabShoulderCap',(side*8.5,1.25,-121.85),(7.0,.15,.44),'amber',.035)
        for x in [5.4,7.4,9.4,11.4]:
            b('LabShoulderRib',(side*x,.65,-121.85),(.12,1.1,.36),'steel',.025)
    # Arena: industrial truss, mechanical hoist and impound back wall, all
    # outside the combat lane and all cover remains owned by the world builder.
    for x in [-14,14]:
        b('CraneFoot',(x,.35,-148),(2.4,.7,2.3),'steel',.12)
        b('CraneUpright',(x,4.2,-148),(.8,7.7,.9),'amber',.055)
        for y in [1.6,3.3,5,6.7]:
            b('CraneJoint',(x,y,-148),(1.05,.22,1.05),'steel')
    for y in [7.35,8.55]:
        b('CraneChord',(0,y,-148),(29,.22,.65),'steel')
    for x in range(-14,14,2):
        pipe('CraneLattice',(x,7.4,-147.8),(x+2,8.5,-147.8),.09,'amber')
        pipe('CraneLattice',(x,8.5,-147.8),(x+2,7.4,-147.8),.09,'amber')
    b('VerdictBoard',(-8.1,4.7,-147.65),(9.2,.75,.18),'dark',.04)
    for x in [-11.9,-4.3]:
        pipe('VerdictHanger',(x,5.1,-147.65),(x,7.35,-147.65),.035,'steel')
    b('CraneTrolley',(0,7.6,-148),(3.2,.8,1.5),'steel',.1)
    for x in [-.65,.65]:
        pipe('HoistCable',(x,7.1,-148),(x,5.1,-148),.04,'dark')
    b('HoistMagnet',(0,5,-148),(2.6,.45,1.0),'amber',.08)
    b('ContainmentBackplate',(0,3.7,-166.7),(34,7.4,.5),'steel',.06)
    for x in range(-15,16,3):
        b('BackplateRib',(x,3.5,-166.3),(.2,7,.28),'panel')
    b('RewardVaultRecess',(0,3,-166.05),(8,5.8,.18),'dark')
    for x in [-4.15,4.15]:
        b('VaultJamb',(x,3,-165.85),(.42,6,.4),'amber',.04)
    b('VaultLintel',(0,5.95,-165.85),(8.7,.4,.4),'amber',.04)
    for x in [-8,8]:
        b('ContainmentLamp',(x,5,-166.0),(2.8,.15,.18),'light')
    dress_impound(b, pipe)
    # Dress the four actual cover blocks without increasing their footprint.
    for x in [-10,10]:
        for z in [-140,-156]:
            b('CoverCap',(x,2.03,z),(3.02,.08,3.02),'steel',.03)
            for side in [-1,1]:
                b('CoverStripe',(x,1.25,z+side*1.51),(2.7,.22,.03),'amber')
    parts = len(kit.objects)
    kit['presentation_only'] = True
    kit['license'] = 'Project-original geometry and materials'
    kit['source_part_count'] = parts
    source = ROOT / 'assets/source/blender/salmon_creek_facility_foundry.blend'
    output = ROOT / 'assets/models/environment/salmon_creek_facility_foundry.glb'
    # Preserve individually named objects and live bevel modifiers for editing.
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(source), compress=True)
    for obj in list(kit.objects):
        bpy.context.view_layer.objects.active = obj
        for modifier in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
    consolidate_by_material(kit)
    for obj in kit.objects:
        obj.name = obj.name.replace('OpeningKit_', 'FacilityKit_')
    # Godot overrides textured facility surfaces with world-triplanar mapping.
    # Keep editable UVs in the .blend, and omit the unused channel from Web data.
    bpy.ops.export_scene.gltf(
        filepath=str(output),
        export_format='GLB',
        use_selection=False,
        export_apply=True,
        export_yup=True,
        export_texcoords=False,
        export_extras=True,
    )
    triangles = 0
    for obj in kit.objects:
        obj.data.calc_loop_triangles()
        triangles += len(obj.data.loop_triangles)
    print(f'SALMON FACILITY: parts={parts} batches={len(kit.objects)} triangles={triangles} bytes={output.stat().st_size}')

if __name__=='__main__': main()
