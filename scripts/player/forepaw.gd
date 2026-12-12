extends Node
## Camera-space animation is strictly visual. Speed and landing come from physics.
@onready var player := get_parent() as CobiePlayer
@onready var weapon_mount := player.weapon_mount
var _paw_rest := Vector3.ZERO
var _paw_dip := 0.0
var _last_climb := 0.0


func _ready() -> void:
	# A camera-space costume. Keep the existing child animations and action
	# origins intact, including the lower-priority views on reload.
	_paw_rest = weapon_mount.position + Vector3(-0.095, 0.095, -0.024)
	weapon_mount.position = _paw_rest
	for child in weapon_mount.get_children():
		var pose := child.get_node_or_null("FoundryViewmodel") as Node3D
		if pose != null:
			preload("res://scripts/player/blue_hour_club.gd").fit(pose,child.name)


func _process(delta: float) -> void:
	if weapon_mount == null or _paw_rest == Vector3.ZERO:
		return
	var motion := clampf(player.head_bob_amount / maxf(0.001, player._base_head_bob_amount), 0.0, 1.0)
	if _last_climb < -2.0 and player.is_on_floor():
		_paw_dip = minf(0.034, -_last_climb * 0.004)
	_last_climb = player.velocity.y
	_paw_dip *= exp(-11.0 * delta)
	var pace := clampf(Vector2(player.velocity.x, player.velocity.z).length() / maxf(1.0, player.walk_speed), 0.0, 1.25)
	var step := pace if player.is_on_floor() else 0.0
	var lean := clampf(player.velocity.dot(player.global_basis.x) / maxf(1.0, player.walk_speed), -1.0, 1.0)
	var arc := Vector3(0.017 * sin(player._head_bob_time * 0.5) * step - 0.015 * lean,
			-0.011 * cos(player._head_bob_time) * step - _paw_dip - clampf(player.velocity.y * 0.003, -0.012, 0.024),
			0.024 * step)
	# Hold a similar footprint at the narrowest FOV, particularly on 4:3.
	var framing := clampf(tan(deg_to_rad(player.camera.fov * 0.5)), 0.68, 1.15)
	var extent := get_viewport().get_visible_rect().size
	var ratio := clampf(extent.x / maxf(extent.y, 1.0) / 1.77778, 0.67, 1.0)
	var rest := _paw_rest * Vector3(framing * ratio, framing, 1)
	var damp := 1.0 - exp(-16.0 * delta)
	weapon_mount.position = weapon_mount.position.lerp(rest + motion * arc, damp)
	weapon_mount.rotation.z = lerpf(weapon_mount.rotation.z, (0.038 * lean - 0.023 * step) * motion, damp)
