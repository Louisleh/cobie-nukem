extends Node3D

const GRIP := preload("res://assets/models/environment/blue_hour_grip.glb")
const PALM := preload("res://assets/models/environment/blue_hour_palm.glb")


static func dress(parent: Node3D, model := GRIP) -> Node3D:
	var root := model.instantiate() as Node3D
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var finish := ShaderMaterial.new()
		finish.shader = preload("res://assets/materials/salmon_creek/fleece.gdshader")
		finish.set_shader_parameter("weave", preload("res://assets/textures/materials/afterlight/pitch_surface.png"))
		finish.set_shader_parameter("gloss", 0.58 if part.name.begins_with("Hardware") else 0.13)
		finish.set_shader_parameter("free_paw", model == PALM)
		part.material_override = finish
	parent.add_child(root)
	return root


var _left: Node3D
var _right: Node3D
var _ball: Node3D
var _seconds := 0.0
var _holding := false
var _still := false
var _player: CobiePlayer


func prepare(actor: CobiePlayer, opening: bool) -> void:
	_player = actor
	actor.camera.add_child(self)
	name = "BlueHourHands"
	_left = dress(self, PALM)
	_right = dress(self, PALM)
	_ball = preload("res://assets/models/props/salmon_golden_ball.glb").instantiate()
	preload("res://scripts/level/afterlight.gd").trophy(_ball)
	for part: MeshInstance3D in _ball.find_children("*","MeshInstance3D",true,false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ball)
	_ball.hide()
	_right.hide()
	_still = _reduced_motion()
	if opening and not _still:
		_process(0.0)
	else:
		rest()


func _reduced_motion() -> bool:
	var settings := get_node_or_null("/root/SettingsManager")
	return settings != null and bool(settings.get_value(&"accessibility",&"reduced_motion",false))


func rest() -> void:
	hide()
	set_process(false)


func recover() -> void:
	_holding = true
	_still = _reduced_motion()
	_seconds = 0.0
	_player.weapon_mount.hide()
	_right.show()
	_ball.show()
	show()
	set_process(true)
	_process(0.0)


func _process(delta: float) -> void:
	_seconds += delta
	var frame := clampf(tan(deg_to_rad(_player.camera.fov * 0.5)), 0.68, 1.30)
	scale = Vector3.ONE * 0.224 * frame
	if _holding:
		_lift(2.0 if _still else _seconds, frame)
		if _still:
			set_process(false)
	elif _seconds > 2.48:
		rest()
	else:
		_reach(_seconds, frame)


func _reach(t: float, frame: float) -> void:
	var out := smoothstep(0.46, 1.34, t)
	var flinch := sin(PI * smoothstep(1.33, 1.90, t))
	var miss := smoothstep(1.76, 2.48, t)
	var reach := out * (1.0 - miss)
	var swing := sin(out * PI)
	position = Vector3((-0.32 + 0.246 * reach - 0.047 * swing) * frame,
			(-0.60 + 0.412 * reach + 0.07 * flinch) * frame, -0.40 - 0.096 * reach)
	_left.rotation = Vector3(0.13 + flinch * 0.26, -0.43 * reach, -0.40 - 0.39 * reach - 0.2 * flinch)
	_left.rotate_object_local(Vector3(0,-0.67,0.76).normalized(), -0.78 - 0.24 * flinch)
	_left.scale = Vector3.ONE * 1.09


func _lift(t: float, frame: float) -> void:
	# A low catch, elastic settle, one short toss, then the camera-facing badge.
	var raise := smoothstep(0.00, 0.62, t)
	var catch := maxf(0.0, t - 0.52)
	var bounce := sin(13.8 * catch) * exp(-5.1 * catch)
	var flick := smoothstep(1.04, 1.78, t)
	var toss := 4.0 * flick * (1.0 - flick)
	var release := sin(PI * smoothstep(1.62, 2.05, t))
	var breathe := 0.009 * sin(3.6 * t)
	position = Vector3((0.09 - 0.138 * raise) * frame,
			(-0.72 + 0.658 * raise + bounce * 0.068 + breathe - release * 0.026) * frame, -0.50)
	_ball.rotation = Vector3(-0.68 * toss, -1.56 + raise * 1.56 + TAU * flick, 0.20 * bounce)
	_ball.position = Vector3(0.0, toss * 0.94, -0.10 - 0.145 * toss)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var hand := _left if i == 0 else _right
		hand.rotation = Vector3(0.15 + 0.13 * bounce, side * 0.27, side * (0.74 - toss * 0.39))
		hand.position = Vector3(side * (0.53 + 0.13*toss), -0.456 - 0.12*toss, 0.018)
		hand.rotate_object_local(Vector3(0,-0.67,0.76).normalized(), side * (1.27 - 0.53*toss))
		hand.scale = Vector3.ONE * 1.18
