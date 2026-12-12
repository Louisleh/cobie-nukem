extends Node3D
## Decorative pieces only. The impound event belongs to the existing theft.
## No local time, file access, lights, collision, navigation or timers.

const VENUE := preload("res://assets/models/environment/bluehour_venue.glb")
const ENAMEL := preload("res://assets/materials/salmon_creek/bluehour_venue.gdshader")
const PLATE := preload("res://assets/textures/bluehour_venue/bluehour_relief.png")
const SIGNS := preload("res://assets/textures/bluehour_venue/bluehour_clubs.png")
const FACE_NORMAL := Vector3(0.428, 0.0, 0.904)
const TICK := TAU / 60.0
const SCORE_SECONDS := 0.54
const NOTICE_SECONDS := 1.2

# Visibility is measured at batch centres. The drum must be visible over the
# final bridge before the gate rises. The records hall's return wall closes
# the reverse view all the way from the far end of court.
const DISTANCE := {
	&"Waterworks": 63.0,
	&"Rafters": 37.0,
	&"Governor": 35.0,
	&"KitRoom": 37.0,
	&"Needle": 35.0,
	&"Laboratory": 65.0,
	&"Carousel": 65.0,
	&"Registry": 74.0,
	&"Clearing": 42.0,
	&"Crossing": 54.0,
	&"Gantry": 55.0,
	&"Rotunda": 73.0,
	&"Tribunal": 55.0,
}

var _paint := ShaderMaterial.new()
var _hour: MeshInstance3D
var _minute: MeshInstance3D
var _second: MeshInstance3D
var _governor: MeshInstance3D
var _needle: MeshInstance3D
var _carousel: MeshInstance3D
var _seconds := 0.0
var _still := false
var _quiet := false
var _since_grab := -1.0


static func install(parent: Node3D) -> void:
	var venue := new()
	venue.name = "BlueHourVenue"
	venue._fit()
	parent.add_child(venue)


func _fit() -> void:
	var model := VENUE.instantiate() as Node3D
	_paint.shader = ENAMEL
	_paint.set_shader_parameter(&"relief", PLATE)
	_paint.set_shader_parameter(&"clubs", SIGNS)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.material_override = _paint
		mesh.extra_cull_margin = 0.25
		mesh.visibility_range_end = DISTANCE.get(mesh.name, 46.0)
		mesh.visibility_range_end_margin = 3.0
	_hour = model.get_node("Hour") as MeshInstance3D
	_minute = model.get_node("Minute") as MeshInstance3D
	_second = model.get_node("Second") as MeshInstance3D
	_governor = model.get_node("Governor") as MeshInstance3D
	_needle = model.get_node("Needle") as MeshInstance3D
	_carousel = model.get_node("Carousel") as MeshInstance3D
	add_child(model)
	_sample_clock()


func _ready() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		_preferences(&"video", &"reduced_flashes", settings.get_value(&"video", &"reduced_flashes", false))
		_preferences(&"accessibility", &"reduced_motion", settings.get_value(&"accessibility", &"reduced_motion", false))
		settings.setting_changed.connect(_preferences)


func _preferences(section: StringName, key: StringName, value: Variant) -> void:
	if section == &"accessibility" and key == &"reduced_motion":
		_still = bool(value)
		set_process(not _still)
	elif section == &"video" and key == &"reduced_flashes":
		_quiet = bool(value)
	if _since_grab >= 0.0 and (_quiet or _still):
		_since_grab = NOTICE_SECONDS
		_sample_score()


func impound() -> void:
	if _since_grab >= 0.0:
		return
	_since_grab = NOTICE_SECONDS if _still or _quiet else 0.0
	_sample_score()


func _sample_score() -> void:
	var phase := _since_grab / NOTICE_SECONDS
	var warmth := smoothstep(0.0, 0.34, phase) * (1.0 - smoothstep(0.34, 1.0, phase))
	_paint.set_shader_parameter(&"impounded", minf(_since_grab / SCORE_SECONDS, 1.0))
	_paint.set_shader_parameter(&"notice", warmth)


func _process(delta: float) -> void:
	_seconds += delta
	_paint.set_shader_parameter(&"seconds", _seconds)
	_sample_clock()
	if _since_grab >= 0.0 and _since_grab < NOTICE_SECONDS:
		_since_grab = minf(_since_grab + delta, NOTICE_SECONDS)
		_sample_score()


func _sample_clock() -> void:
	# Start at eight past eight on match night. The escapement moves in
	# sixty increments per turn and the hand settles under spring tension.
	var phase := fmod(_seconds, 1.0)
	var step := floorf(_seconds) + smoothstep(0.78, 0.93, phase) * 1.07 - 0.07 * smoothstep(0.93, 1.0, phase)
	var axis := FACE_NORMAL.normalized()
	var minutes := 8.0 + _seconds / 60.0
	_hour.quaternion = Quaternion(axis, -(8.0 + minutes / 60.0) * TAU / 12.0)
	_minute.quaternion = Quaternion(axis, -minutes * TICK)
	_second.quaternion = Quaternion(axis, -(step + 33.0) * TICK)
	# A flywheel and a damped pressure needle share a three-cycle drive.
	var stroke := _seconds * 1.23
	_governor.rotation.z = fmod(-stroke + 0.06 * sin(stroke * 3.0), TAU)
	_needle.rotation.z = -0.53 + 0.23 * sin(stroke * 3.0 - 0.57) + 0.043 * sin(stroke * 6.0)
	_carousel.rotation.y = fmod(0.24 * _seconds, TAU)
