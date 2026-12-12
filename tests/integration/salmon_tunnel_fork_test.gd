extends SceneTree
## Real player movement through both authoring lanes. Enemy collision and
## behavior are disabled in this fixture so walkability is independently tested.

const MISSION := preload("res://scenes/levels/episode_1_level_1.tscn")
var failures: Array[String] = []
var current_level: EpisodeOneLevel
var player: CobiePlayer
var shed_spawned := false
var barkshot_ready_at_first_shed_spawn := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		push_error("Salmon approach test requires an isolated save root.")
		quit(1)
		return
	var save_manager := root.get_node("SaveManager")
	for service_lane in [false, true]:
		save_manager.delete_slot(&"checkpoint")
		shed_spawned = false
		barkshot_ready_at_first_shed_spawn = false
		_load_mission()
		var label := "raised service lane" if service_lane else "ground lane"
		if not service_lane:
			await _test_shed()
		_stage(Vector3(0, 0.12, -52))
		await _frames(18)
		if service_lane:
			_test_navigation()
			await _move_until(&"strafe_right", Vector3.RIGHT, 3.0)
		await _move_until(&"move_forward", Vector3.FORWARD, 65.0)
		var deck_height := player.global_position.y
		_expect(player.is_on_floor(), label + " reaches its midpoint without jumping")
		if service_lane:
			_expect(deck_height > 0.68 and deck_height < 0.82, "Service path reaches the raised deck by ramp")
		else:
			_expect(absf(deck_height) < 0.06, "Main route remains flat and step-free")
		await _move_until(&"move_forward", Vector3.FORWARD, 75.6)
		_expect(absf(player.global_position.y) < 0.06 and player.is_on_floor(), label + " rejoins the lower floor")
		if service_lane:
			await _move_until(&"strafe_left", Vector3.LEFT, -0.24)
		_expect(player.is_in_group(&"has_access_collar"), label + " collects the shared collar")
		await _move_until(&"move_forward", Vector3.FORWARD, 81.4)
		var lab_gate := current_level._interactables.get_node("LabGate") as LevelDoor
		lab_gate.interact(player)
		_expect(lab_gate.is_open, label + " opens the real lab gate")
		await _move_until(&"move_forward", Vector3.FORWARD, 89.0)
		_expect(save_manager.load_slot(&"checkpoint").get("checkpoint_id") == "lab_entry", label + " reaches the same lab checkpoint")
		print("SALMON TUNNEL FORK | %s | deck height=%s | checkpoint=%s" % [label, deck_height, save_manager.load_slot(&"checkpoint").get("checkpoint_id")])
		current_level.queue_free()
		await _frames(8)

	var legacy: Dictionary = save_manager.load_slot(&"checkpoint")
	legacy.content_revision = 0
	legacy.position = [100.0, -20.0, 100.0]
	legacy.secrets = {"optional_sign": "SIGN SEEMS OPTIONAL"}
	_expect(save_manager.save_slot(&"checkpoint", legacy) == OK, "Old-save fixture uses the real checkpoint slot")
	root.get_node("GameState").continue_requested = true
	_load_mission()
	await _frames(55)
	_expect(current_level.checkpoint_position == EpisodeOneLevel.CHECKPOINT_POSITIONS[&"lab_entry"], "Legacy lab checkpoint remaps to the unchanged authored anchor")
	_expect(player.is_on_floor() and not player.is_dead, "Old save resumes safely past the fork")
	_expect(current_level.secrets.has(&"optional_sign"), "Old save retains its discovered secret")
	current_level.queue_free()
	await _frames(8)
	for failure in failures:
		push_error(failure)
	print("SALMON TUNNEL FORK: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)


func _load_mission() -> void:
	current_level = MISSION.instantiate() as EpisodeOneLevel
	current_level.setup_presentation = false
	current_level.enemy_spawned.connect(_on_enemy_spawned)
	root.add_child(current_level)
	current_scene = current_level
	player = current_level.player as CobiePlayer


func _test_shed() -> void:
	var shed_gate := current_level._interactables.get_node("ShedGate") as LevelDoor
	shed_gate.interact(player)
	_stage(Vector3(0, 0.12, -18))
	await _frames(14)
	var weapon := player.weapons[1]
	_expect(not weapon.unlocked, "Fresh mission starts without Barkshot")
	await _move_until(&"move_forward", Vector3.FORWARD, 26.0)
	_expect(shed_spawned and barkshot_ready_at_first_shed_spawn, "The actual Barkshot pickup precedes the first shed attacker")


func _test_navigation() -> void:
	var nav_map := current_level._navigation_region.get_navigation_map()
	var on_deck := NavigationServer3D.map_get_closest_point(nav_map, Vector3(3.25, 0.75, -65.0))
	var on_ground := NavigationServer3D.map_get_closest_point(nav_map, Vector3(0.0, 0.0, -65.0))
	print("SALMON TUNNEL NAV | deck=%s | ground=%s" % [on_deck, on_ground])
	_expect(on_deck.distance_to(Vector3(3.25, 0.75, -65.0)) < 0.6 and absf((on_deck.y - on_ground.y) - 0.75) < 0.26, "Navigation contains both physical elevations")
	var path := NavigationServer3D.map_get_path(nav_map, on_deck, Vector3(0, 0, -76.0), true)
	_expect(path.size() > 1 and path[path.size() - 1].distance_to(Vector3(0, 0, -76.0)) < 0.6, "Service deck navigation rejoins the collar chamber")


func _on_enemy_spawned(enemy: Node, zone: StringName) -> void:
	var agent := enemy as EnemyAgent
	if agent != null:
		agent.process_mode = Node.PROCESS_MODE_DISABLED
	if zone == &"equipment_shed" and not shed_spawned:
		shed_spawned = true
		barkshot_ready_at_first_shed_spawn = player != null and player.weapons[1].unlocked


func _move_until(action: StringName, axis: Vector3, target: float) -> void:
	Input.action_press(action)
	for tick in 260:
		await _frames(1)
		if player.global_position.dot(axis) >= target or player.is_dead:
			break
	Input.action_release(action)
	await _frames(8)
	_expect(player.global_position.dot(axis) >= target and not player.is_dead, "Ordinary %s reaches %s" % [action, target])


func _stage(point: Vector3) -> void:
	player.global_position = point
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()


func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)


func _frames(count: int) -> void:
	for tick in count:
		await physics_frame
		await process_frame
