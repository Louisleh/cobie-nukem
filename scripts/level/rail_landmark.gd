extends Node3D
## Decorative rigs only. The chairlift body and satellite objective continue
## to own travel, activation and checkpoint state.
enum Motion { STILL, FERRY, CHAIR, ARRAY }
var motion := Motion.STILL
var running := true
var _seconds := 0.0
var _rest := Vector3.ZERO
var _settings: Node


static func fit(parent: Node3D, packed: PackedScene, label: String, at: Vector3, kind := Motion.STILL):
	var rig := new()
	rig.name = label
	rig.position = at
	rig._rest = at
	rig.motion = kind
	var model := packed.instantiate()
	rig.add_child(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := mesh.get_active_material(0) as StandardMaterial3D
		if mat != null and not mat.emission_enabled:
			var finish := mat.duplicate() as StandardMaterial3D
			finish.vertex_color_use_as_albedo = true
			finish.vertex_color_is_srgb = false
			if kind == Motion.FERRY:
				finish.emission_enabled = true
				finish.emission = Color.WHITE
				finish.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				finish.emission_energy_multiplier = .32
			mesh.material_override = finish
	parent.add_child(rig)
	return rig


func _ready() -> void:
	_settings = get_node_or_null("/root/SettingsManager")
	set_process(motion != Motion.STILL)
	_sample()


func _process(delta: float) -> void:
	if not running or (_settings != null and _settings.get_value(&"accessibility", &"reduced_motion", false)):
		return
	_seconds += delta
	_sample()


func _sample() -> void:
	match motion:
		Motion.FERRY:
			position.y = _rest.y + sin(_seconds * 1.75) * 0.084
			rotation.z = 0.015 * sin(_seconds * 1.4)
		Motion.ARRAY:
			rotation.y = 0.72 * sin(_seconds * 0.51 + _rest.x)
		Motion.CHAIR:
			# Two parallel strands with a semicircular bullwheel at either end.
			var length := 29.0
			var arc := PI * 1.8
			var t := fposmod(_seconds * 3.2 + _rest.z + 166.0, 2.0 * (length + arc))
			var returning := t > length + arc
			var u := fmod(t, length + arc)
			var turn := maxf(0.0, u - length) / 1.8
			var side := -1.0 if returning else 1.0
			position.x = _rest.x + side * 1.8 * cos(turn)
			position.z = -151.5 + side * (minf(u, length) - length * 0.5 + 1.8 * sin(turn))
			rotation.y = (PI if returning else 0.0) - turn
			rotation.z = 0.032 * sin(_seconds * 2.4)
