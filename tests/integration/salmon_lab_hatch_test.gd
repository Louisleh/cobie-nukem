extends SceneTree
## One real secret activation opens a service hatch and dispenses one Fetch refill.

const MISSION := preload("res://scenes/levels/episode_1_level_1.tscn")
const SECRET_ID := &"salmon_secret_hatch"
const PLACEMENT := &"compliance_lab_secret_hatch_1"
const SUPPLY_POSITION := Vector3(9.1, 0.8, -112.8)
var failures: Array[String] = []
var secret_events: Array[StringName] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		push_error("Salmon hatch test requires an isolated save root.")
		quit(1)
		return
	var save_manager := root.get_node("SaveManager")
	var game_state := root.get_node("GameState")
	var level := _load_mission()
	var player := level.player as CobiePlayer
	_stage(player, Vector3(0, 0.12, -87))
	await _frames(18)
	var checkpoint: Dictionary = save_manager.load_slot(&"checkpoint")
	_expect(checkpoint.get("checkpoint_id") == "lab_entry", "Fixture earns the real lab save")
	var hatch := level._interaction_runtime.interaction_for_id(PLACEMENT)
	_expect(hatch.visible and _supply_count(level) == 0, "Closed hatch conceals the refill")
	_stage(player, Vector3(9.1, 0.12, -110.45))
	await _frames(18)
	player.head.rotation.x = -0.65
	var pressed := InputEventAction.new()
	pressed.action = &"use"
	pressed.pressed = true
	Input.parse_input_event(pressed)
	await _frames(2)
	var released := InputEventAction.new()
	released.action = &"use"
	Input.parse_input_event(released)
	_expect(level.secrets.has(SECRET_ID) and secret_events == [SECRET_ID], "Use opens and credits the service hatch once")
	_expect(hatch.is_active() and not hatch.visible and _supply_count(level) == 1, "Hatch opens and reveals one real ammo pickup")
	_expect(not hatch.interact(player) and _supply_count(level) == 1, "Repeated use does not spawn a duplicate refill")
	level.restart_from_checkpoint()
	await _frames(4)
	_expect(hatch.is_active() and _supply_count(level) == 1, "Retry preserves an opened hatch and its uncollected refill")
	_expect(player.unlock_weapon("Fetch Launcher"), "Fixture equips the production Fetch Launcher")
	var fetch := player.weapons[2]
	fetch.reserve_ammo = 0
	_stage(player, Vector3(9.1, 0.12, -110.45))
	player.head.rotation.x = 0
	await _frames(12)
	Input.action_press(&"move_forward")
	await _frames(27)
	Input.action_release(&"move_forward")
	_expect(player.global_position.z < -112.5, "Player walks through the open hatch's former collision")
	_expect(fetch.reserve_ammo == 4 and _supply_count(level) == 0, "The real pickup grants four Fetch rounds exactly once")
	level.restart_from_checkpoint()
	await _frames(4)
	_expect(hatch.is_active() and _supply_count(level) == 0 and secret_events == [SECRET_ID], "Retry after collection does not recreate hatch loot")
	level.queue_free()
	await _frames(8)

	checkpoint.content_revision = 0
	checkpoint.secrets = {String(SECRET_ID): "COVERSLIDE LATCH OPEN"}
	_expect(save_manager.save_slot(&"checkpoint", checkpoint) == OK, "Fixture installs an older discovered-hatch checkpoint")
	game_state.continue_requested = true
	var continued := _load_mission()
	await _frames(10)
	var old_hatch := continued._interaction_runtime.interaction_for_id(PLACEMENT)
	_expect(old_hatch.is_active() and not old_hatch.visible, "Continue restores the old hatch discovery")
	_expect(not old_hatch.interact(continued.player) and _supply_count(continued) == 0 and secret_events == [SECRET_ID], "Continue never recreates old discovery loot")
	continued.queue_free()
	await _frames(8)
	for failure in failures:
		push_error(failure)
	print("SALMON SERVICE HATCH: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)


func _load_mission() -> EpisodeOneLevel:
	var level := MISSION.instantiate() as EpisodeOneLevel
	level.setup_presentation = false
	level.secret_found.connect(func(id: StringName, _title: String, _found: int, _total: int) -> void: secret_events.append(id))
	level.enemy_spawned.connect(func(enemy: Node, _zone: StringName) -> void: enemy.process_mode = Node.PROCESS_MODE_DISABLED)
	root.add_child(level)
	current_scene = level
	return level


func _supply_count(level: EpisodeOneLevel) -> int:
	var total := 0
	for node in level._actors.get_children():
		if node is CombatPickup and node.position.distance_to(SUPPLY_POSITION) < 0.05:
			total += 1
	return total


func _stage(player: CobiePlayer, point: Vector3) -> void:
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
