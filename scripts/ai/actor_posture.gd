extends Node
## Actor-local poses have no effect on collisions or aiming.
@onready var actor := get_parent() as EnemyAgent
@onready var visual := actor.get_node_or_null("Visual") as Node3D
var _visual_base_position := Vector3.ZERO
var _stride_angle := 0.0
var _stride_height := 0.0
var still := false
var _uses_atlas := false

var _presentation_tween: Tween


func _ready() -> void:
	if visual != null: _visual_base_position = visual.position
	_uses_atlas = actor.get_node_or_null("EnemySpritePresentation") != null
	var preferences := get_node_or_null("/root/SettingsManager")
	if preferences != null:
		still = bool(preferences.get_value(&"accessibility", &"reduced_motion", false))
		preferences.setting_changed.connect(_motion_changed)


func settle() -> void:
	if _presentation_tween != null:
		_presentation_tween.kill()
	if visual != null:
		visual.position = _visual_base_position
		visual.scale = Vector3.ONE


func _motion_changed(section: StringName, key: StringName, value: Variant) -> void:
	if section == &"accessibility" and key == &"reduced_motion":
		still = bool(value)
		if still and not actor.is_dead:
			_stride_height = 0.0
			settle()


func step() -> void:
	# Atlas characters already ease their gait in the billboard controller.
	# For rigid characters drive the stride by metres, never wall clock.
	if _uses_atlas or still or actor.is_dead:
		return
	if visual == null or _presentation_tween != null and _presentation_tween.is_running():
		return
	var speed := Vector2(actor.velocity.x, actor.velocity.z).length()
	var dt := get_physics_process_delta_time()
	_stride_angle = fmod(_stride_angle + speed * 3.5 * dt, TAU)
	_stride_height = lerpf(_stride_height, sin(_stride_angle) * minf(speed * 0.012, 0.035), 1.0 - exp(-16.0 * dt))
	visual.position.y = _visual_base_position.y + _stride_height


func transition(next: EnemyAgent.State) -> void:
	if visual == null:
		return
	if _presentation_tween != null:
		_presentation_tween.kill()
	if next == EnemyAgent.State.DEAD or still or _uses_atlas:
		return
	_presentation_tween = visual.create_tween()
	_presentation_tween.set_trans(Tween.TRANS_SINE)
	_presentation_tween.set_ease(Tween.EASE_IN_OUT)
	match next:
		EnemyAgent.State.ALERT:
			_presentation_tween.tween_property(visual, "scale", Vector3(1.1, 1.1, 1.1), 0.08)
			_presentation_tween.tween_property(visual, "scale", Vector3.ONE, 0.12)
		EnemyAgent.State.ATTACK:
			_presentation_tween.tween_property(visual, "position", _visual_base_position + Vector3(0.0, 0.08, -0.12), maxf(0.08, actor.definition.telegraph_seconds * 0.75))
			_presentation_tween.tween_property(visual, "position", _visual_base_position, 0.12)
		EnemyAgent.State.HURT, EnemyAgent.State.STUNNED:
			_presentation_tween.tween_property(visual, "scale", Vector3(1.12, 0.86, 1.0), 0.05)
			_presentation_tween.tween_property(visual, "scale", Vector3.ONE, 0.14)
		_:
			_presentation_tween.tween_property(visual, "scale", Vector3.ONE, 0.12)
			_presentation_tween.parallel().tween_property(visual, "position", _visual_base_position, 0.12)
