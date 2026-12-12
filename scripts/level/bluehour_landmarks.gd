extends Node3D
## Four independent, decorative landmarks. The gameplay builders own
## all paths, lights and gates, including Mount Hood's actual chairlift.

const VANCOUVER := &"episode_1_vancouver_waterfront"
const HOOD := &"mount_hood_whiteout"
const MOON := &"dark_side_fetch"
const PIER := &"ventura_pier_pressure"
# Each mission loads only its own model. These are exported with all_resources.
const ASSETS := {
	VANCOUVER: "res://assets/models/environment/bluehour_landmarks_slice.glb",
	HOOD: "res://assets/models/environment/bluehour_landmarks_lodge.glb",
	MOON: "res://assets/models/environment/bluehour_landmarks_orbit.glb",
	PIER: "res://assets/models/environment/bluehour_landmarks_pier.glb",
}
const MOVING := {
	VANCOUVER: ["Slice", "Bulbs"],
	HOOD: ["Ascent", "Descent"],
	MOON: ["Rotor", "Focus", "Sifter"],
	PIER: ["Optic", "Vane", "Turbine"],
}
const FINISH := preload("res://assets/materials/salmon_creek/bluehour_venue.gdshader")
const RELIEF := preload("res://assets/textures/bluehour_venue/bluehour_relief.png")
const LEGENDS := preload("res://assets/textures/bluehour_venue/bluehour_landmarks.png")
const TRAM_LOW := Vector3(-3.065, 15.877, -80.019)
const TRAM_HIGH := Vector3(24.981, 26.379, -101.864)
const SAG := 1.182
const LANE := 1.846
const HALF_TRIP := 14.5

var _mission: StringName
var _paint := ShaderMaterial.new()
var _drive: MeshInstance3D
var _idler: MeshInstance3D
var _wheel: MeshInstance3D
var _axis := Vector3.UP
var _wheel_axis := Vector3.BACK
var _chase_seconds := 0.0
var _seconds := 0.0
var _quiet := false


static func install(parent: Node3D, mission_id: StringName) -> void:
	if not ASSETS.has(mission_id) or parent.has_node("BlueHourLandmarks"):
		return
	var scene := load(ASSETS[mission_id]) as PackedScene
	if scene == null:
		push_error("Missing Blue Hour scenery for %s" % mission_id)
		return
	var landmark := new()
	landmark.name = "BlueHourLandmarks"
	landmark._mission = mission_id
	landmark._fit(scene)
	parent.add_child(landmark)


func _fit(scene: PackedScene) -> void:
	var model := scene.instantiate() as Node3D
	_paint.shader = FINISH
	_paint.set_shader_parameter(&"relief", RELIEF)
	_paint.set_shader_parameter(&"clubs", LEGENDS)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.material_override = _paint
		mesh.extra_cull_margin = 0.25
		mesh.visibility_range_end = 133.0
		mesh.visibility_range_end_margin = 5.0
		match mesh.name:
			&"Oven", &"Arcade", &"Slice", &"Bulbs", &"Shelter", &"Arrivals", &"Laboratory":
				mesh.visibility_range_end = 83.0
			&"Rift", &"Sifter", &"Tideworks", &"Turbine":
				mesh.visibility_range_end = 169.0
	_drive = model.get_node(MOVING[_mission][0]) as MeshInstance3D
	_idler = model.get_node(MOVING[_mission][1]) as MeshInstance3D
	if MOVING[_mission].size() > 2:
		_wheel = model.get_node(MOVING[_mission][2]) as MeshInstance3D
	match _mission:
		VANCOUVER:
			_axis = Vector3(0.134, 0.0, 0.991).normalized()
		HOOD:
			_axis = (TRAM_HIGH - TRAM_LOW).cross(Vector3.UP).normalized()
		MOON:
			_axis = Vector3(0.594, -0.232, 0.77).normalized()
			_wheel_axis = Vector3(0.288, 0.0, 0.958).normalized()
	add_child(model)
	_sample()


func _ready() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		_preferences(&"video", &"reduced_flashes", settings.get_value(&"video", &"reduced_flashes", false))
		_preferences(&"accessibility", &"reduced_motion", settings.get_value(&"accessibility", &"reduced_motion", false))
		settings.setting_changed.connect(_preferences)


func _preferences(section: StringName, key: StringName, value: Variant) -> void:
	if section == &"accessibility" and key == &"reduced_motion":
		set_process(not bool(value))
	elif section == &"video" and key == &"reduced_flashes":
		_quiet = bool(value)


func _process(delta: float) -> void:
	_seconds += delta
	if _mission == VANCOUVER and not _quiet:
		_chase_seconds += delta
	_paint.set_shader_parameter(&"seconds", _seconds)
	_sample()


func _sample() -> void:
	match _mission:
		VANCOUVER:
			var tick := _seconds * 1.19
			_drive.quaternion = Quaternion(_axis, -0.14 + 0.123 * sin(tick) + 0.014 * sin(3.0 * tick))
			_idler.quaternion = Quaternion(_axis, fmod(_chase_seconds * 0.184, TAU))
		HOOD:
			# The cars share a rope. A cosine eases them to a complete stop at
			# opposite ends. Each hanging body swings away from acceleration.
			var turn := PI * _seconds / HALF_TRIP + 0.873
			var acceleration := cos(turn)
			var t := 0.5 - 0.327 * acceleration
			var angle := -0.054 * acceleration + 0.008 * sin(2.6 * _seconds)
			_car(_drive, t, 1.0, angle)
			_car(_idler, 1.0 - t, -1.0, -angle)
		MOON:
			_drive.quaternion = Quaternion(_axis, fmod(0.142 * _seconds, TAU))
			_idler.quaternion = Quaternion(_axis, fmod(-0.364 * _seconds, TAU))
			_wheel.quaternion = Quaternion(_wheel_axis, fmod(-0.258 * _seconds, TAU))
		PIER:
			_drive.rotation.y = fmod(_seconds * 0.393, TAU)
			_idler.rotation.y = 0.27 * sin(_seconds * 0.63) + 0.039 * sin(_seconds * 1.77)
			var tide := _seconds * 0.173 + 0.028 * sin(_seconds * 0.527)
			_wheel.rotation.z = fmod(tide, TAU)


func _car(car: MeshInstance3D, t: float, side: float, angle: float) -> void:
	var centre := TRAM_LOW.lerp(TRAM_HIGH, t) - Vector3.UP * (4.0 * SAG * t * (1.0 - t))
	car.position = centre + _axis * side * LANE
	car.quaternion = Quaternion(_axis, angle)
