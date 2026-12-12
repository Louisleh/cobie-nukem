class_name SalmonCreekEnvironmentKit
extends Node3D

## Web-safe production dressing layered over Salmon Creek's proven
## collision route. The kit owns visuals only: no progression or navigation.

const ShelterScene := preload("res://assets/models/environment/salmon_rain_shelter.glb")
const OpeningFoundryScene := preload("res://assets/models/environment/salmon_creek_opening_foundry.glb")

const RidgelineScene := preload("res://assets/models/environment/salmon_creek_ridgeline.glb")
const RidgelineFinish := preload("res://resources/level/salmon_ridgeline_finish.tres")

const FacilityFoundryScene := preload("res://assets/models/environment/salmon_creek_facility_foundry.glb")
const LabTransferRelay := preload("res://scripts/level/salmon_lab_transfer_relay.gd")

const FacilityTextures: Dictionary = {
	"Facility_Oxidized_Steel": preload("res://assets/textures/salmon_creek/arena_plating.png"),
	"Facility_Bone_Enamel": preload("res://assets/textures/salmon_creek/lab_panels.png"),
	"Facility_Damp_Cedar": preload("res://assets/textures/materials/rain_city/wet_wood_albedo.png"),
}

const Works := preload("res://scripts/level/raincheck_works.gd")
var _works: Works
var _warning_lenses: ImmediateMesh
var _materials: Dictionary = {}
const OpeningTheft := preload("res://scenes/set_pieces/salmon_ball_impound.tscn")

const RecoveryIrisScene := preload("res://scenes/set_pieces/salmon_recovery_iris.tscn")

var _recovery_iris: SalmonRecoveryIris
var _arena_verdict: Label3D
var _shed_indicator: Label3D
var _lab_indicator: Label3D
var _lab_transfer_relay: LabTransferRelay


func build(parent: Node3D) -> void:
	if parent == null or get_child_count() > 0:
		return
	parent.add_child(self)
	var facility := FacilityFoundryScene.instantiate()
	facility.name = "SalmonCreekFacilityFoundry"
	add_child(facility)
	_apply_facility_surfaces(facility)
	_works = Works.new()
	_works.name = "RaincheckWorks"
	add_child(_works)
	_build_field_landmarks()
	preload("res://scripts/level/bluehour_venue.gd").install(self)
	preload("res://scripts/level/salmon_breeze.gd").new().install(self)
	_build_shed_landmarks()
	_build_tunnel_landmarks()
	_build_lab_landmarks()
	_build_arena_landmarks()
	_route_label("SALMON CREEK\nPARKS & RECREATION", Vector3(0, 4.32, -18.84), 42, Color("f0dcb1"))


func play_opening_theft(on_grab: Callable) -> void:
	var theft := OpeningTheft.instantiate()
	theft.connect(&"grabbed", on_grab, CONNECT_ONE_SHOT)
	theft.connect(&"grabbed", _record_impound, CONNECT_ONE_SHOT)
	add_child(theft)


func _record_impound(_at := Vector3.ZERO) -> void:
	get_node("BlueHourVenue").impound()


func set_shed_powered() -> void:
	_record_impound()
	_works.powered = true
	_shed_indicator.text = "INTAKE OPEN"
	_shed_indicator.modulate = Color("adf0ce")


func set_lab_released() -> void:
	_lab_indicator.text = "TRANSFER COMPLETE / BAY OPEN"
	_lab_indicator.modulate = Color("adf0ce")
	_works.released = true
	_lab_transfer_relay.engage()


func _build_field_landmarks() -> void:
	# Presentation-only Blender kit. The world builder retains every gameplay
	# collider and the baked navigation source, so art can iterate independently.
	var ridgeline := RidgelineScene.instantiate()
	add_child(ridgeline)
	for mesh: MeshInstance3D in ridgeline.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = RidgelineFinish
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var opening_foundry := OpeningFoundryScene.instantiate()
	opening_foundry.name = "SalmonCreekOpeningFoundry"
	add_child(opening_foundry)
	# Haul the rope up to the crossbar to leave a passable goal mouth.
	for net: MeshInstance3D in opening_foundry.find_children("*Goal*Rope*", "MeshInstance3D", true, false):
		net.transform = Transform3D(Basis.from_scale(Vector3(1, 0.11, 1)), Vector3(0, 2.48, 0)) * net.transform
	for old: MeshInstance3D in find_children("*Evergreen*", "MeshInstance3D", true, false):
		old.hide()
	preload("res://scripts/level/afterlight_forest.gd").creek(self)
	preload("res://scripts/level/afterlight.gd").park(self)
	var shelter := ShelterScene.instantiate()
	shelter.name = "RainShelter"
	add_child(shelter)
	for part: MeshInstance3D in shelter.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if String(part.name).ends_with("ShelterCedar"):
			var cedar := part.get_active_material(0).duplicate() as StandardMaterial3D
			cedar.albedo_texture = FacilityTextures["Facility_Damp_Cedar"]
			cedar.albedo_color = Color("d3a077")
			cedar.uv1_triplanar = true
			cedar.uv1_world_triplanar = true
			cedar.uv1_scale = Vector3.ONE * 0.65
			part.material_override = cedar
	# The scoreboard face points toward the playable field (+X). A -90 degree
	# rotation exposed Label3D's mirrored back face to the player on iPad.
	_label("SALMON CREEK\nHOME  0  •  DOGS  1", Vector3(-10.08, 3.45, -12.5), Vector3(0, 90, 0), 52, Color("ffd05a"))


# Two lit wing tips borrow the existing warning's visibility and lifetime.
# No timer, light, additional attack, input interception or depth override.
func dress_field_drone(actor: Node, zone: StringName) -> void:
	if zone != &"forbidden_field" or not actor is LeashEnforcementDrone:
		return
	var lamp := actor.get_node("Telegraph") as MeshInstance3D
	if lamp.has_node("WingLenses"):
		return
	if _warning_lenses == null:
		_warning_lenses = _build_warning_lenses()
	var lenses := MeshInstance3D.new()
	lenses.name = "WingLenses"
	lenses.mesh = _warning_lenses
	lenses.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The existing lamp is offset and scaled. Align the lenses to the actor.
	lenses.transform = lamp.transform.affine_inverse()
	lamp.add_child(lenses)
	actor.died.connect(lenses.hide.unbind(2), CONNECT_ONE_SHOT)


func _build_warning_lenses() -> ImmediateMesh:
	var lens := StandardMaterial3D.new()
	lens.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lens.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	lens.cull_mode = BaseMaterial3D.CULL_DISABLED
	lens.vertex_color_use_as_albedo = true
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, lens)
	for side in [-1.0, 1.0]:
		for layer in 3:
			var size := Vector2(0.36, 0.15) - Vector2(0.072, 0.052) * layer
			var tint: Color = [Color("330f19"), Color("ff391c"), Color("fff4c3")][layer]
			mesh.surface_set_color(tint)
			for corner: Vector2 in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,-1), Vector2(1,1), Vector2(-1,1)]:
				var xy := corner * size
				mesh.surface_add_vertex(Vector3(side * (0.72 + xy.x), 0.19 + xy.y + 0.32 * xy.x, 0.1 + layer * 0.02))
	mesh.surface_end()
	return mesh


func _build_shed_landmarks() -> void:
	for z in [-42.0, -36.0, -30.0, -24.0]:
		for x in [-6.5, 6.5]:
			_box("ShedPost", Vector3(x, 2.0, z), Vector3(0.35, 4.0, 0.35), &"wood", Color("76563c"))
		_box("ShedRoofBeam", Vector3(0, 4.05, z), Vector3(13.4, 0.28, 0.38), &"wood", Color("76563c"))
	# The old threshold instrument protrudes to z = -42.965. Face the
	# service notice towards the aisle, ahead of that recessed screen.
	_box("IntakeBoard", Vector3(0, 3.46, -42.91), Vector3(4.3, 1.05, 0.14), &"painted_metal", Color("192e32"))
	_box("IntakeRule", Vector3(0, 3.31, -42.827), Vector3(3.95, 0.018, 0.02), &"display", Color("73c4b7"))
	_route_label("MUNICIPAL ANIMAL COMPLIANCE\nPUBLIC ACCESS: ABSOLUTELY NOT", Vector3(0, 3.65, -42.79), 26, Color("dfe8da"))
	_shed_indicator = _route_label("INTAKE OFFLINE", Vector3(0, 3.12, -42.79), 27, Color("f7bb62"))
	_box("EquipmentCage", Vector3(4.6, 1.4, -34.0), Vector3(3.0, 2.8, 4.0), &"painted_metal", Color("39484c"))
	_box("Generator", Vector3(-4.7, 0.8, -36.5), Vector3(2.6, 1.6, 1.8), &"hazard", Color("d2912b"))
	for index in 3:
		_cylinder("VentStack", Vector3(-5.4 + index * 1.0, 2.0, -36.5), 0.12, 2.4, &"metal", Color("839095"))
	_box("ShedSafetyStripe", Vector3(0, 0.035, -39.6), Vector3(12.0, 0.04, 0.16), &"hazard", Color("e0a632"))
	# Name the destination on the field-facing charcoal gable. Keep the smaller
	# authorization joke inside, where it can be read after reaching the gate.
	_label("EQUIPMENT SHED", Vector3(0.0, 5.18, -19.05), Vector3.ZERO, 88, Color("f4dda0"), 0.0073)
	_label("AUTHORIZED GOOD DOGS ONLY", Vector3(-2.0, 3.15, -34.8), Vector3.ZERO, 44, Color("f4dda0"))
	_omni_light("ShedWorkLight", Vector3(-2.0, 3.5, -33.8), Color("ffdc97"), 2.8, 12.0)
	_omni_light("GeneratorStatusLight", Vector3(-4.7, 1.8, -36.5), Color("ff8a38"), 1.3, 5.0)


func _build_tunnel_landmarks() -> void:
	for z in range(-80, -47, 5):
		_box("TunnelRibLeft", Vector3(-4.6, 2.0, z), Vector3(0.32, 4.0, 0.45), &"metal", Color("4b5b60"))
		_box("TunnelRibRight", Vector3(4.6, 2.0, z), Vector3(0.32, 4.0, 0.45), &"metal", Color("4b5b60"))
		_box("TunnelRibTop", Vector3(0, 3.85, z), Vector3(9.5, 0.3, 0.45), &"metal", Color("4b5b60"))
		_box("TunnelLight", Vector3(0, 3.62, z + 0.5), Vector3(2.2, 0.08, 0.28), &"lamp", Color("b7e1d3"))
	for z in [-76.0, -61.0, -50.0]:
		_cylinder("UtilityPipe", Vector3(3.9, 2.6, z), 0.18, 8.0, &"hazard", Color("d08d28"), Vector3(90, 0, 0))
	for z in [-75.0, -63.0, -51.0]:
		_omni_light("TunnelWorkLight", Vector3(0, 3.35, z), Color("b6d2c5"), 2.0, 10.5)
	_box("TunnelGuideStripe", Vector3(-4.42, 1.25, -64.0), Vector3(0.08, 0.18, 34.0), &"hazard", Color("d8982d"))
	_label("MAINTENANCE TUNNEL\nJOY DETECTORS ACTIVE", Vector3(0, 2.7, -79.15), Vector3.ZERO, 40, Color("f4dda0"))


func _build_lab_landmarks() -> void:
	for z in [-116.0, -106.0, -96.0, -88.0]:
		_box("LabLight", Vector3(0, 4.58, z), Vector3(5.8, 0.08, 0.35), &"lamp", Color("d7f2ea"))
	# Flush fascia leaves the switch, hatch and east passage at eye height clear.
	for side in [-1.0, 1.0]:
		_box("LabFascia", Vector3(side * 11.93, 4.36, -103), Vector3(0.51, 0.82, 38), &"metal", Color("36474c"))
		for z in [-112.0, -96.0, -90.0]:
			_box("LabConsole", Vector3(side * 11.65, 1.1, z), Vector3(0.21, 1.45, 2.4), &"painted_metal", Color("415057"))
			_box("LabConsoleGlow", Vector3(side * 11.53, 1.28, z), Vector3(0.06, 0.48, 1.68), &"display", Color("55d3c4"))
	_route_label("CANINE COMPLIANCE / LAB 01", Vector3(0, 4.28, -109.34), 32, Color("f4dda0"))
	_route_label("TAIL WAGGING: UNDER INVESTIGATION", Vector3(0, 4.25, -119.5), 30, Color("d9e4db"))
	for z in [-112.0, -100.0, -89.0]:
		_omni_light("LabCeilingLight", Vector3(0, 4.25, z), Color("d1e5d8"), 2.3, 15.0)
	# The east bars end at the secret passage. The low ramp and wall sign
	# must also have a clear approach along this same side of the lab.
	for run: Vector3 in [Vector3(-10.8,-120,-86), Vector3(10.8,-120,-105.55), Vector3(10.8,-99.95,-86)]:
		_box("LabHazardBand", Vector3(run.x, 1.2, (run.y + run.z) * 0.5), Vector3(0.08, 0.22, run.z - run.y), &"hazard", Color("d4982b"))
	# The stripe leads from the scanner to the real override switch off to the right.
	_box("LabCenterGuide", Vector3(0, 0.035, -102.0), Vector3(0.14, 0.04, 27.0), &"display", Color("58c9ba"))
	_box("LabGuideTurn", Vector3(4.25, 0.037, -115.5), Vector3(8.6, 0.04, 0.14), &"display", Color("58c9ba"))
	_box("LabGuideSwitch", Vector3(8.5, 0.035, -116.2), Vector3(0.14, 0.04, 1.5), &"display", Color("58c9ba"))
	_lab_indicator = _route_label("PLAY ENERGY / DIVERT TO WALKER", Vector3(7.5, 2.75, -117.9), 25, Color("a1e1cf"))
	_lab_transfer_relay = LabTransferRelay.new()
	_lab_transfer_relay.name = "LabTransferRelay"
	_lab_transfer_relay.position = Vector3(8.06, 3.10, -117.48)
	add_child(_lab_transfer_relay)


func _build_arena_landmarks() -> void:
	_recovery_iris = RecoveryIrisScene.instantiate() as SalmonRecoveryIris
	_recovery_iris.position = Vector3(0, 0, -146)
	add_child(_recovery_iris)
	_arena_verdict = _route_label("ANIMAL CONTROL / FINAL REVIEW", Vector3(-8.1, 4.7, -147.5), 34, Color("ffd05a"))
	_route_label("PROPERTY OF THE CITY\nINCLUDING THE BALL", Vector3(0, 4.6, -165.65), 38, Color("e3ded0"))
	for x in [-11.0, 11.0]:
		_omni_light("ArenaKeyLight", Vector3(x, 5.6, -148.0), Color("ffc05c"), 2.15, 14.0)
	_omni_light("ArenaWeakPointFill", Vector3(0, 3.2, -157.0), Color("54dce2"), 1.35, 10.0)
	for z in [-136.0, -148.0, -160.0]:
		_box("ArenaLaneStripe", Vector3(0, 0.04, z), Vector3(22.0, 0.045, 0.16), &"hazard", Color("d99a2e"))


func _apply_facility_surfaces(facility: Node) -> void:
	for mesh: MeshInstance3D in facility.find_children("*", "MeshInstance3D", true, false):
		for family: String in FacilityTextures:
			if not String(mesh.name).ends_with(family):
				continue
			var base := mesh.get_active_material(0) as StandardMaterial3D
			if base == null:
				continue
			var surface := base.duplicate() as StandardMaterial3D
			surface.albedo_texture = FacilityTextures[family]
			surface.albedo_color = Color(0.88, 0.94, 0.9) if "Enamel" in family else Color(0.58, 0.65, 0.62)
			surface.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			surface.uv1_triplanar = true
			surface.uv1_world_triplanar = true
			surface.uv1_scale = Vector3.ONE * 0.45
			mesh.material_override = surface


func set_arena_state(state: StringName) -> bool:
	if _arena_verdict == null:
		return false
	var moved := _recovery_iris.set_open(state == &"defeated")
	if moved:
		_works.set_verdict(state == &"defeated")
	_arena_verdict.modulate = Color("ffe799") if state == &"defeated" else Color("ffd05a")
	match state:
		&"exposed_core": _arena_verdict.text = "ARMOR BREACHED / CORE EXPOSED"
		&"charge": _arena_verdict.text = "RUNAWAY ENFORCEMENT / SIDESTEP"
		&"final_vulnerability": _arena_verdict.text = "COMPLIANCE SYSTEM FAILURE"
		&"defeated":
			_arena_verdict.text = "GOOD DOG STATUS: UNDENIABLE"
		_: _arena_verdict.text = "ANIMAL CONTROL / FINAL REVIEW"
	return moved and state == &"defeated"


func _route_label(text: String, at: Vector3, font_size: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.visibility_range_end = 56.0
	label.visibility_range_end_margin = 3.0
	label.text = text
	label.position = at
	label.font_size = font_size
	label.pixel_size = 0.008
	label.modulate = color
	label.outline_size = 4
	label.double_sided = false
	add_child(label)
	return label


func _box(node_name: String, position_value: Vector3, size: Vector3, surface: StringName, color: Color) -> void:
	var node := MeshInstance3D.new(); node.name = node_name; node.position = position_value
	var mesh := BoxMesh.new(); mesh.size = size; mesh.material = _material(surface, color); node.mesh = mesh
	node.visibility_range_end = 56.0
	node.visibility_range_end_margin = 3.0
	add_child(node)


func _cylinder(node_name: String, position_value: Vector3, radius: float, height: float, surface: StringName, color: Color, rotation_value := Vector3.ZERO) -> void:
	var node := MeshInstance3D.new(); node.name = node_name; node.position = position_value; node.rotation_degrees = rotation_value
	var mesh := CylinderMesh.new(); mesh.top_radius = radius; mesh.bottom_radius = radius * 1.12; mesh.height = height; mesh.radial_segments = 12; mesh.material = _material(surface, color); node.mesh = mesh
	node.visibility_range_end = 56.0
	node.visibility_range_end_margin = 3.0
	add_child(node)


func _sphere(node_name: String, position_value: Vector3, radius: float, surface: StringName, color: Color) -> void:
	var node := MeshInstance3D.new(); node.name = node_name; node.position = position_value
	var mesh := SphereMesh.new(); mesh.radius = radius; mesh.height = radius * 2.0; mesh.radial_segments = 16; mesh.rings = 8; mesh.material = _material(surface, color); node.mesh = mesh
	node.visibility_range_end = 56.0
	node.visibility_range_end_margin = 3.0
	add_child(node)


func _label(text: String, position_value: Vector3, rotation_value: Vector3, font_size: int, color: Color, pixel_size := 0.0028) -> void:
	var label := Label3D.new()
	label.visibility_range_end = 56.0
	label.visibility_range_end_margin = 3.0
	label.text = text; label.position = position_value; label.rotation_degrees = rotation_value; label.font_size = font_size; label.pixel_size = pixel_size; label.modulate = color; label.outline_size = 6; label.double_sided = false; add_child(label)


func _omni_light(node_name: String, position_value: Vector3, color: Color, energy: float, range_value: float) -> void:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = position_value
	light.light_color = color
	light.light_energy = energy
	light.omni_range = range_value
	light.shadow_enabled = false
	light.distance_fade_enabled = true
	light.distance_fade_begin = range_value * 1.25
	light.distance_fade_length = range_value * 0.75
	add_child(light)


func _material(surface: StringName, color: Color) -> StandardMaterial3D:
	var key := "%s:%s" % [surface, color.to_html()]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	if surface in [&"metal", &"painted_metal", &"hazard"]:
		material.metallic = 0.58
		material.roughness = 0.38
		if surface == &"hazard":
			material.emission_enabled = true
			material.emission = color * 0.18
			material.emission_energy_multiplier = 0.45
	if surface in [&"display", &"lamp", &"warning"]:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.8 if surface != &"warning" else 3.0
	_materials[key] = material
	return material
