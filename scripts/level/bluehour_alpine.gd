class_name BlueHourAlpine
extends Node3D
## Presentation for the existing Mount Hood layout. The original bodies,
## shapes, interaction groups and navigation sources stay in their scene.

const KIT := preload("res://assets/models/environment/bluehour_alpine.glb")
const HALL := preload("res://assets/models/environment/bluehour_cable_hall.glb")
const HALL_SHADER := preload("res://assets/materials/bluehour_alpine/hall.gdshader")
const FINISH := preload("res://assets/materials/bluehour_alpine/ridge.tres")
const BANKS := {
	-3: &"drift_forest", -39: &"drift_road",
	-77: &"drift_lodge", -116: &"drift_ridge",
}
const BOOP := &"secret_snowman_nose"
const POWER := &"chairlift_power"
const DRIVE_PIVOT := Vector3(-0.356, 0.005, 0.901)

var _parts: Dictionary[StringName, Mesh] = {}
var _machine_finish: ShaderMaterial
var _hall_finish := ShaderMaterial.new()
var _drums: Array[MeshInstance3D] = []
var _sheaves: Array[MeshInstance3D] = []
var _face: MeshInstance3D
var _nose: MeshInstance3D
var _bounce: Tween
var _still := false
var _powered := false


static func install(geometry: Node3D, presentation: Node3D) -> void:
	if presentation.has_node("AlpineWorkshop"):
		return
	var workshop := BlueHourAlpine.new()
	workshop.name = "AlpineWorkshop"
	presentation.add_child(workshop)
	workshop._fit(geometry, presentation)


func _fit(geometry: Node3D, presentation: Node3D) -> void:
	set_process(false)
	for library: PackedScene in [KIT, HALL]:
		var source := library.instantiate()
		for piece: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
			_parts[piece.name] = piece.mesh
		source.free()
	_machine_finish = FINISH.duplicate() as ShaderMaterial
	_hall_finish.shader = HALL_SHADER
	_service_route(geometry)
	_snowmen(presentation)
	_cable_hall()
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		_still = bool(settings.get_value(&"accessibility", &"reduced_motion", false))
		settings.setting_changed.connect(_setting_changed)
	# The builder installs landmarks before adding switches and applying the
	# restored checkpoint. Read that final state once the level is assembled.
	_bind_switches.call_deferred(geometry.get_parent())


func _part(parent: Node3D, id: StringName, paint: ShaderMaterial, title: String) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.name = title
	visual.mesh = _parts[id]
	visual.material_override = paint
	visual.visibility_range_end = 70.0
	visual.visibility_range_end_margin = 5.0
	parent.add_child(visual)
	return visual


func _cable_hall() -> void:
	# The root owns only visual geometry. Existing side walls, trim, floor,
	# chairlift route, power switch and shutters stay in the world builder.
	var station := Node3D.new()
	station.name = "SummitLift"
	station.position.z = -116.0
	add_child(station)
	# Only the simple roof envelope casts a shadow. The nested ironwork and
	# lights are single-surface details with a shorter viewing range.
	var cover := _part(station, &"eaves", _hall_finish, "Cornice")
	cover.visibility_range_end = 0.0
	var frame := _part(station, &"trusses", _hall_finish, "Frame")
	frame.visibility_range_end = 144.0
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bays := _part(station, &"service_bays", _hall_finish, "Gallery")
	bays.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1.0, 1.0]:
		var wheel := _part(station, &"sheave", _hall_finish, "SpindleLeft" if side < 0 else "SpindleRight")
		wheel.position = Vector3(side * 2.73, 5.623, 0.327)
		wheel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sheaves.append(wheel)
	_work_light(station, "Inbound", Vector3(1.22, 3.49, 11.94), Color("ff9c53"), 6.4)
	_work_light(station, "Service", Vector3(3.91, 3.61, 1.12), Color("54d8fc"), 4.7)
	_work_light(station, "Boarding", Vector3(-4.28, 3.58, -11.9), Color("ffb968"), 6.1)


func _work_light(parent: Node3D, title: String, at: Vector3, tint: Color, energy: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.name = title
	lamp.position = at
	lamp.light_color = tint
	lamp.light_energy = energy
	lamp.omni_range = 8.4
	lamp.omni_attenuation = 0.84
	lamp.shadow_enabled = false
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 15.0
	lamp.distance_fade_length = 8.0
	parent.add_child(lamp)


func _service_route(geometry: Node3D) -> void:
	# Repeated generated siblings have engine-assigned names. Identify the
	# authored forms by their envelope, then replace just the visible mesh.
	for child in geometry.get_children():
		if not child is StaticBody3D or child.get_child_count() == 0:
			continue
		var body := child as StaticBody3D
		var visual := body.get_child(0) as MeshInstance3D
		if visual == null or not visual.mesh is BoxMesh:
			continue
		var size := (visual.mesh as BoxMesh).size
		if size.is_equal_approx(Vector3(3.0, 2.4, 2.0)) and is_equal_approx(body.position.x, 6.5):
			# A simple inset core casts the cabinet shadow. The gauge, vents
			# and drive teeth do not need to be redrawn in every light pass.
			_shadow(body, visual.mesh, Vector3(0.91, 0.97, 0.78))
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			visual.mesh = _parts[&"housing"]
			visual.material_override = _machine_finish
			var rotor := _part(body, &"drive", FINISH, "LiftDrive")
			rotor.position = DRIVE_PIVOT
			rotor.rotation.z = _drums.size() * 0.39
			rotor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_drums.append(rotor)
		elif is_equal_approx(size.x, 2.0) and is_equal_approx(size.y, 1.3):
			var key := roundi(body.position.z)
			if BANKS.has(key):
				_bank(body, visual, BANKS[key])


func _shadow(parent: Node3D, mesh: Mesh, stretch: Vector3, yaw := 0.0) -> void:
	var core := MeshInstance3D.new()
	core.name = "ShadowCore"
	core.mesh = mesh
	core.rotation.y = yaw
	core.scale = stretch
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	parent.add_child(core)


func _bank(body: StaticBody3D, visual: MeshInstance3D, id: StringName) -> void:
	visual.mesh = _parts[id]
	visual.material_override = FINISH
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if body.position.x < 0.0:
		visual.rotation.y = PI
	# Reuse the coarser contour in the distance. Its visibility range drives
	# the switch for both meshes, including their shared hysteresis.
	var distant := MeshInstance3D.new()
	distant.name = "SnowLine"
	distant.mesh = _parts[StringName(String(id) + "_shell")]
	distant.material_override = FINISH
	distant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	distant.rotation.y = visual.rotation.y
	distant.visibility_range_begin = 47.0
	distant.visibility_range_begin_margin = 2.0
	body.add_child(distant)
	visual.visibility_parent = visual.get_path_to(distant)
	_shadow(body, distant.mesh, Vector3(0.83, 0.87, 0.997), visual.rotation.y)


func _snowmen(presentation: Node3D) -> void:
	for child in presentation.get_children():
		if not child is Node3D:
			continue
		var root := child as Node3D
		var secret := root.position.is_equal_approx(Vector3(6, 0, 3))
		if not secret and not root.position.is_equal_approx(Vector3(-10, 0, -72)):
			continue
		var rounds: Array[MeshInstance3D] = []
		for shape in root.get_children():
			if shape is MeshInstance3D and shape.mesh is SphereMesh:
				rounds.append(shape)
		if rounds.size() != 2:
			continue
		for shape in rounds:
			shape.hide()
		var mascot := Node3D.new()
		mascot.name = "ClubPatroller"
		root.add_child(mascot)
		# The first patroller pivots about the original nose. The second sits
		# just in front of the lodge facade and faces the approach from the road.
		mascot.rotation.y = deg_to_rad(-39.0 if secret else 32.0)
		var paint := FINISH
		if not secret:
			mascot.position.z = 1.27
			paint = FINISH.duplicate() as ShaderMaterial
			paint.set_shader_parameter(&"lodge_colours", true)
		_part(mascot, &"patroller", paint, "KnitAndPowder")
		var nose := _part(mascot, &"carrot", paint, "Carrot")
		nose.position.y = 1.369
		var face := _part(mascot, &"curious" if secret else &"beaming", paint, "Expression")
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if secret:
			_face = face
			_nose = nose


func _bind_switches(level: Node) -> void:
	if not is_instance_valid(level):
		return
	var switches := level.get_node_or_null("Interactables")
	if switches == null:
		return
	for child in switches.get_children():
		if child is MountHoodChairlift:
			_fit_ride(child)
			continue
		if not child is LevelSwitch:
			continue
		var switch := child as LevelSwitch
		if switch.switch_id == BOOP and is_instance_valid(_face):
			# Retain the real LevelSwitch and its original CollisionShape3D.
			for terminal: MeshInstance3D in switch.find_children("*", "MeshInstance3D", true, false):
				terminal.hide()
		elif switch.switch_id != POWER:
			continue
		switch.activated.connect(_on_activation.bind(switch))
		_sync(switch, false)


func _fit_ride(chair: MountHoodChairlift) -> void:
	# Replace only the placeholder plank. The matching line follows the same
	# fixed endpoints and sits beneath the five decorative return chairs.
	for piece in chair.get_children():
		if not piece is MeshInstance3D or not piece.mesh is BoxMesh:
			continue
		if not (piece.mesh as BoxMesh).size.is_equal_approx(Vector3(2.2, 0.22, 1.2)):
			continue
		piece.mesh = _parts[&"passenger"]
		piece.material_override = _hall_finish
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.visibility_range_end = 58.0
		var carrier := _part(self, &"ride_line", _hall_finish, "RideLine")
		carrier.position = Vector3(-7.134, 3.808, -141.0)
		carrier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return


func _on_activation(_id: StringName, _actor: Node, switch: LevelSwitch) -> void:
	# MountHoodWorldBuilder handles this signal first and may reject an
	# out-of-order activation. Read the accepted state, never set it here.
	_sync(switch, true)


func _sync(switch: LevelSwitch, animate: bool) -> void:
	if switch.switch_id == POWER:
		_powered = switch.is_active
		_machine_finish.set_shader_parameter(&"powered", _powered)
		_hall_finish.set_shader_parameter(&"powered", _powered)
		set_process(_powered and not _still and not _drums.is_empty())
	elif switch.switch_id == BOOP and switch.is_active and is_instance_valid(_face):
		_face.mesh = _parts[&"beaming"]
		if animate and not _still:
			_bounce = create_tween().set_ease(Tween.EASE_OUT)
			_bounce.tween_property(_nose, "rotation:x", -0.35, 0.09).set_trans(Tween.TRANS_QUAD)
			_bounce.tween_property(_nose, "rotation:x", 0.0, 0.28).set_trans(Tween.TRANS_BACK)


func _setting_changed(section: StringName, key: StringName, value: Variant) -> void:
	if section != &"accessibility" or key != &"reduced_motion":
		return
	_still = bool(value)
	if _still and _bounce != null and _bounce.is_valid():
		_bounce.kill()
		_nose.rotation.x = 0.0
	set_process(_powered and not _still and not _drums.is_empty())


func _process(delta: float) -> void:
	for drum in _drums:
		drum.rotate_z(delta * 0.62)
	for wheel in _sheaves:
		wheel.rotate_z(delta * 0.44)
