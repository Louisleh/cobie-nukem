class_name SalmonRecoveryIris
extends Node3D
## The authored floor mechanism follows the Walker's actual defeat and retry.
## The reward and its existing timer retain exclusive ownership of the claim.

const LEAF_NAMES := [&"BladeA", &"BladeB", &"BladeC"]
const SLIDE_METERS := 0.66
const DURATION := 0.73
var is_open := false
var _leaves: Array[Node3D] = []
var _travel: Tween


func _ready() -> void:
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		# A floor fitting is below a pixel at the far end of the sports field.
		mesh.visibility_range_end = 45.0
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for blade_name: StringName in LEAF_NAMES:
		var leaf := find_child(blade_name, true, false) as Node3D
		if leaf == null:
			push_error("Recovery iris is missing blade %s" % blade_name)
			return
		_leaves.append(leaf)


func set_open(opened: bool) -> bool:
	if is_open == opened:
		return false
	is_open = opened
	if _travel != null:
		_travel.kill()
		_travel = null
	var settings := get_node_or_null("/root/SettingsManager")
	var reduced := settings != null and bool(settings.get_value(&"accessibility", &"reduced_motion", false))
	var animate := opened and not reduced and is_visible_in_tree()
	if animate:
		_travel = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in _leaves.size():
		var angle := TAU * i / 3.0
		var position_target := Vector3(cos(angle)*SLIDE_METERS, -0.012, -sin(angle)*SLIDE_METERS) if opened else Vector3.ZERO
		if animate:
			_travel.tween_property(_leaves[i], "position", position_target, DURATION).set_delay(0.11*i)
		else:
			_leaves[i].position = position_target
	return true
