class_name LevelSwitch
extends StaticBody3D

signal activated(switch_id: StringName, actor: Node)

@export var switch_id: StringName = &"switch"
@export var prompt := "USE SWITCH"
@export var one_shot := true
@export var target_path: NodePath
@export var enabled := true:
	set(value):
		enabled = value
		_sync_lamp()
var is_active := false:
	set(value):
		is_active = value
		_sync_lamp()
var _lamp: StandardMaterial3D


func _sync_lamp() -> void:
	if _lamp != null:
		_lamp.albedo_color = Color("70ffce") if is_active else (Color("ffdc61") if enabled else Color("7d6860"))


func _ready() -> void:
	# Group membership keeps switches reachable through the proximity-interaction
	# fallback that touch players rely on when precise aiming is hard.
	add_to_group(&"interactables")
	if get_child_count() == 0: _build_visual()


func get_interaction_label() -> String:
	return "" if not enabled or (is_active and one_shot) else prompt


func interact(actor: Node) -> void:
	if not enabled or (is_active and one_shot): return
	is_active = true
	var target := get_node_or_null(target_path)
	if target:
		if target.has_method("unlock"): target.unlock()
		if target.has_method("open"): target.open(actor)
	activated.emit(switch_id, actor)


func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled and not is_active:
		set_meta(&"interaction_locked", true)
	else:
		remove_meta(&"interaction_locked")


func _build_visual() -> void:
	_lamp = preload("res://scripts/level/afterlight.gd").contact(self)
	_sync_lamp()
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(0.7, 1.0, 0.25)
	shape.shape = box_shape
	add_child(shape)
