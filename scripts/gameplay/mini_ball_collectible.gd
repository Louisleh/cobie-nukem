class_name MiniBallCollectible
extends Area3D

signal collected(collectible_id: StringName)

const FELT_BALL: SphereMesh = preload("res://assets/materials/blue_hour_supplies/mini_ball.tres")
const PICKUP_SHAPE: SphereShape3D = preload("res://resources/progression/mini_ball_shape.tres")

var collectible_id: StringName = &""
var _visual: MeshInstance3D
var _phase := 0.0
var _claimed := false


func configure(id: StringName) -> void:
	collectible_id = id


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = true
	_phase = float(abs(hash(String(collectible_id))) % 628) / 100.0
	_build_visual()
	body_entered.connect(_on_body_entered)
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		_motion(&"accessibility", &"reduced_motion", settings.get_value(&"accessibility", &"reduced_motion", false))
		settings.setting_changed.connect(_motion)


func _motion(section: StringName, key: StringName, value: Variant) -> void:
	if section == &"accessibility" and key == &"reduced_motion":
		set_process(not bool(value))
		if bool(value):
			_visual.position.y = 0.0


func _process(delta: float) -> void:
	if _visual == null: return
	_phase = fmod(_phase + 3.0 * delta, TAU)
	_visual.position.y = sin(_phase) * 0.08
	_visual.rotation.y += 1.08 * delta


func _build_visual() -> void:
	_visual = MeshInstance3D.new()
	_visual.mesh = FELT_BALL
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.visibility_range_end = 48.0
	_visual.visibility_range_end_margin = 3.0
	add_child(_visual)
	var shape := CollisionShape3D.new()
	shape.shape = PICKUP_SHAPE
	add_child(shape)


func _on_body_entered(body: Node) -> void:
	if _claimed or body is not CobiePlayer: return
	_claimed = true
	collected.emit(collectible_id)
	queue_free()
