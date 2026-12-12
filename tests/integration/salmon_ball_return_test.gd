extends SceneTree

const MISSION := preload("res://scenes/levels/episode_1_level_1.tscn")
const REWARD_POSITION := Vector3(25, 0.8, -105)
const SECRET_ID := &"ball_return"

var failures := PackedStringArray()
var awards: Array[StringName] = []
var ordinary_bodies := 0
var projectile_crossings: Dictionary[int, bool] = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		push_error("Salmon ball-return test requires an isolated save root")
		quit(1)
		return
	var level := MISSION.instantiate() as EpisodeOneLevel
	level.setup_presentation = false
	level.enemy_spawned.connect(func(enemy: Node, _zone: StringName) -> void: enemy.process_mode = Node.PROCESS_MODE_DISABLED)
	level.secret_found.connect(func(id: StringName, _title: String, _found: int, _total: int) -> void: awards.append(id))
	root.add_child(level)
	current_scene = level
	var player := level.player as CobiePlayer
	var machine := level._interactables.get_node("BallReturnSecret") as BallReturnSecret
	var trigger := machine.get_node("ProjectileTrigger") as CollisionShape3D
	var ordinary := CharacterBody3D.new()
	var ordinary_id := ordinary.get_instance_id()
	machine.body_entered.connect(func(body: Node3D) -> void:
		if body is FetchProjectile:
			projectile_crossings[body.get_instance_id()] = true
		elif body.get_instance_id() == ordinary_id:
			ordinary_bodies += 1
	)

	_stage(player, Vector3(0, 0.12, -106.7), 0.0)
	await _frames(7)
	await _walk(&"move_backward", 22)
	var fetch := player.weapons[2] as FetchLauncher
	_expect(fetch.unlocked, "Walking over the normal lab pickup unlocks Fetch")
	var select := InputEventKey.new()
	select.physical_keycode = KEY_3
	select.pressed = true
	Input.parse_input_event(select)
	await _frames(2)
	var release := InputEventKey.new()
	release.physical_keycode = KEY_3
	Input.parse_input_event(release)
	_expect(player.current_weapon_index == 2, "The ordinary weapon slot key selects Fetch")

	_stage(player, Vector3(9.2, 0.12, -103), -PI / 2.0)
	await _frames(8)
	await _tap(&"use")
	await _walk(&"move_forward", 70)
	_expect(player.global_position.x > 15.0 and player.is_on_floor(), "Cobie opens the real lab panel and walks across the dog-park bridge")

	# The production Fetch body retains bitmask 4, named Enemies in project.godot.
	# Bodies on that shared layer can reach the area, so the chute must still
	# require FetchProjectile or the existing fetch_projectiles group.
	ordinary.collision_layer = 4
	ordinary.collision_mask = 0
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.1
	shape.shape = sphere
	ordinary.add_child(shape)
	ordinary.position = level.to_local(trigger.global_position)
	level.add_child(ordinary)
	await _frames(6)
	_expect(ordinary_bodies > 0, "The physics trigger actually receives the non-projectile body")
	_expect(not machine.activated and _reward_count(level) == 0, "A normal body cannot activate or dispense the return")
	ordinary.queue_free()
	await _frames(2)

	_stage(player, Vector3(21.0, 0.12, -108), -PI / 2.0)
	await _frames(8)
	var ammo_before := fetch.ammo
	await _tap(&"fire_primary")
	await _frames(72)
	_expect(fetch.ammo == ammo_before - 1 and is_instance_valid(fetch.latest_projectile), "A real pooled Fetch projectile fires from the held weapon")
	_expect(is_instance_valid(fetch.latest_projectile)
		and projectile_crossings.has(fetch.latest_projectile.get_instance_id())
		and machine.activated, "The real shot enters the authored chute and activates it")
	_expect(awards.count(SECRET_ID) == 1 and _reward_count(level) == 1, "One activation credits the secret and reveals one Squeaker")
	await _tap(&"fire_primary")
	await _frames(28)
	_expect(fetch.ammo == ammo_before - 2 and projectile_crossings.size() >= 2, "A second real shot reaches the same chute")
	_expect(awards.count(SECRET_ID) == 1 and _reward_count(level) == 1, "Repeat shots never credit or spawn another reward")

	level.queue_free()
	await _frames(8)
	for failure in failures:
		push_error(failure)
	print("SALMON BALL RETURN: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(int(not failures.is_empty()))


func _reward_count(level: EpisodeOneLevel) -> int:
	var total := 0
	for node in level._actors.get_children():
		if node is CombatPickup and node.position.distance_to(REWARD_POSITION) < 0.05:
			total += 1
	return total


func _stage(player: CobiePlayer, point: Vector3, yaw: float) -> void:
	player.global_position = point
	player.rotation.y = yaw
	player.head.rotation.x = 0.0
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()


func _tap(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(2)
	event.pressed = false
	Input.parse_input_event(event)


func _walk(action: StringName, ticks: int) -> void:
	Input.action_press(action)
	await _frames(ticks)
	Input.action_release(action)


func _frames(count: int) -> void:
	for _tick in count:
		await physics_frame
		await process_frame


func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
