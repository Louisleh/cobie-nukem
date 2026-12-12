extends Node3D
## World-space batches. Only the ten pieces with authored mechanical pivots move.
const STORES := preload("res://assets/models/environment/salmon_raincheck_facility.glb")
const APPEALS := preload("res://assets/models/environment/salmon_raincheck_appeals.glb")
var parts: Dictionary[StringName, MeshInstance3D] = {}
var powered := false
var released := false
var _fan := 0.0
var _speed := 1.3
var _time := 0.0
var _opening: Tween
var _settings: Node


func _ready() -> void:
	_settings = get_node_or_null("/root/SettingsManager")
	for packed: PackedScene in [STORES, APPEALS]:
		var batch := packed.instantiate()
		add_child(batch)
		for part: MeshInstance3D in batch.find_children("*", "MeshInstance3D", true, false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.visibility_range_end = 64.0
			part.visibility_range_end_margin = 3.0
			var base := part.get_active_material(0) as StandardMaterial3D
			if base != null and not base.emission_enabled:
				var finish := base.duplicate() as StandardMaterial3D
				finish.vertex_color_use_as_albedo = true
				finish.vertex_color_is_srgb = false
				# A little diffuse return under the deck, retaining the paint.
				finish.emission_enabled = true
				finish.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				finish.emission = Color.WHITE
				finish.emission_energy_multiplier = 0.18
				part.material_override = finish
			if part.name.begins_with("Raincheck"):
				parts[part.name] = part
	set_verdict(false)


func _reduced() -> bool:
	return _settings != null and bool(_settings.get_value(&"accessibility", &"reduced_motion", false))


func _process(delta: float) -> void:
	if _reduced():
		return
	_time += delta
	_speed = move_toward(_speed, 4.45 if powered else 1.3, delta * 2.2)
	_fan = fmod(_fan + delta * _speed, TAU)
	parts[&"RaincheckFanWest"].rotation.z = _fan
	parts[&"RaincheckFanEast"].rotation.z = -_fan
	parts[&"RaincheckSumpWest"].rotation.x = _time * 2.0
	parts[&"RaincheckSumpEast"].rotation.x = -_time * 2.0
	parts[&"RaincheckLottery"].rotation.x = _time * 0.77
	var tick := _time / 2.75
	parts[&"RaincheckTicket"].rotation.x = (floorf(tick) + smoothstep(0.9, 1.0, fmod(tick, 1.0))) * TAU / 10.0
	var scanner := parts[&"RaincheckScanner"]
	scanner.position.y = move_toward(scanner.position.y, 2.59, delta) if released else 1.91 + 0.68 * sin(_time * 1.6)


func set_verdict(won: bool) -> void:
	if _opening != null:
		_opening.kill()
	var west := parts[&"RaincheckWingWest"]
	var east := parts[&"RaincheckWingEast"]
	var flags := parts[&"RaincheckPennants"]
	if not won or _reduced() or not is_visible_in_tree():
		west.rotation.z = -0.55 if won else 0.0
		east.rotation.z = 0.55 if won else 0.0
		flags.scale.y = 1.0 if won else 0.05
		return
	_opening = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_opening.tween_property(west, "rotation:z", -0.55, 0.76)
	_opening.tween_property(east, "rotation:z", 0.55, 0.76)
	_opening.tween_property(flags, "scale:y", 1.0, 0.58).set_delay(0.33)
