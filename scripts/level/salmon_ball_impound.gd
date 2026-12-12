extends Node3D
## The ball is free until the mechanical catch. The flight arcs above the
## gable, giving the pursuer a last gold silhouette against the sky.
signal grabbed(at: Vector3)

const GROUND := Vector3(1.35, 0.57, 3.4)
const GRIP := Vector3.UP * 0.90
@onready var ball: Node3D = $GoldenBall
@onready var drone: Node3D = $RetrievalDrone
var _rotors: Array[Node3D] = []
var _jaws: Array[Node3D] = []
var _reduced := false
var _elapsed := 0.0
@onready var _ribbon := preload("res://scripts/level/blue_hour_ribbon.gd").new()


static func dress_carrier(body: Node3D) -> void:
	var uniform := ShaderMaterial.new()
	uniform.shader = preload("res://assets/materials/salmon_creek/club.gdshader")
	uniform.set_shader_parameter("painted",true)
	uniform.set_shader_parameter("polish",.66)
	uniform.set_shader_parameter("noise_map",preload("res://assets/textures/blue_hour/aggregate.png"))
	for part: MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		part.material_override = uniform



func _ready() -> void:
	preload("res://scripts/level/afterlight.gd").trophy(ball)
	dress_carrier(drone)
	add_child(_ribbon)
	var settings := get_node_or_null("/root/SettingsManager")
	_reduced = settings != null and bool(settings.get_value(&"accessibility", &"reduced_motion", false))
	for side in [-1.0, 1.0]:
		for group in [_rotors, _jaws]:
			var pivot := Node3D.new()
			drone.add_child(pivot)
			pivot.position = Vector3(side * 0.75, 0.18, 0) if is_same(group, _rotors) else Vector3(side * 0.32, 0.02, 0)
			group.append(pivot)
	for mesh: MeshInstance3D in drone.find_children("*", "MeshInstance3D", true, false):
		var side := int(mesh.get_aabb().get_center().x > 0.0)
		if mesh.name.begins_with("Rotor paddle"):
			mesh.reparent(_rotors[side])
		elif mesh.name.begins_with("Capture jaw"):
			mesh.reparent(_jaws[side])
	ball.position = GROUND
	drone.position = GROUND + Vector3(2.6, 2.9, -2.0)
	var flight := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	flight.tween_interval(0.55)
	flight.tween_property(drone, "position", GROUND + GRIP, 0.8)
	flight.tween_callback(_catch)
	flight.tween_property(drone, "position:y", GROUND.y + GRIP.y - (0.0 if _reduced else 0.085), 0.10)
	flight.tween_property(drone, "position", GROUND + GRIP + Vector3(0.0, 1.6, -0.5), 0.58)
	flight.tween_method(_escape, 0.0, 1.0, 3.05)
	flight.tween_callback(queue_free)


func _catch() -> void:
	grabbed.emit(ball.global_position)
	ball.reparent(drone)


func _escape(t: float) -> void:
	var climb := smoothstep(0.13, 0.61, t)
	var drop := smoothstep(0.83, 1.0, t)
	var arc := sin(PI * t)
	drone.position = GRIP + Vector3(1.35 + 2.0 * arc, 2.17 + 7.65 * climb - 4.8 * drop, 2.9 - 33.0 * t)
	if not _reduced:
		drone.rotation.z = -0.19 * sin(TAU * t) * arc
		drone.rotation.x = 0.13 * arc
		ball.rotation.y = t * TAU


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed > 1.55 and not _reduced:
		_ribbon.step(drone.position,delta)
	var spread := lerpf(0.46, -0.087, smoothstep(1.18, 1.35, _elapsed))
	for i in 2:
		var sign_x := -1.0 if i == 0 else 1.0
		_jaws[i].rotation.z = sign_x * spread
		if not _reduced:
			_rotors[i].rotation.y += sign_x * delta * (11.0 + 5.0 * smoothstep(1.28, 1.82, _elapsed))
	if _elapsed < 1.35 and not _reduced:
		var turn := sin(PI*smoothstep(0.55,1.31,_elapsed))
		drone.rotation.z = .24*turn
		drone.rotation.y = -.24*(1.-smoothstep(.71,1.35,_elapsed))
		drone.rotation.x = .168*turn
