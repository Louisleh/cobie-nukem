class_name BreakableSecretWall
extends StaticBody3D

signal broken(secret_id: StringName, title: String)

@export var secret_id: StringName = &"cracked_wall"
@export var secret_title := "MAINTENANCE LOOPHOLE"
@export var health := 35.0
@export var size := Vector3(4.0, 3.0, 0.5)
var is_broken := false
const SealPanel := preload("res://scripts/level/blue_hour_loophole.gd")
var _seal: SealPanel
var _maximum := 35.0


func _ready() -> void:
	# Reachable through the proximity-interaction fallback used by touch players.
	add_to_group(&"interactables")
	_maximum = maxf(health, 1.0)
	if get_child_count() == 0: _build_visual()


func get_interaction_label() -> String:
	return "SUSPICIOUSLY CRACKED" if not is_broken else ""


func interact(actor: Node) -> void:
	apply_damage(health, actor)


func damage(amount: float) -> float:
	return apply_damage(amount)


func apply_damage(amount: float, _source: Node = null, _hit_position := Vector3.ZERO) -> float:
	if is_broken or amount <= 0.0:
		return 0.0
	var applied := minf(health, amount)
	health -= applied
	if _seal:
		_seal.stress(1.0 - health / _maximum)
	if health <= 0.0:
		is_broken = true
		collision_layer = 0
		collision_mask = 0
		remove_from_group(&"interactables")
		if _seal:
			_seal.collapse()
		else:
			hide()
		broken.emit(secret_id, secret_title)
	return applied


func _build_visual() -> void:
	_seal = SealPanel.new()
	_seal.name = "MunicipalSeal"
	_seal.scale = size / Vector3(4., 3., .5)
	add_child(_seal)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	add_child(shape)
