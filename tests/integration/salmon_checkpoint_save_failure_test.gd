extends SceneTree

const MISSION := preload("res://scenes/levels/episode_1_level_1.tscn")
var failures := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		push_error("Salmon checkpoint failure test requires an isolated save root")
		quit(1)
		return

	var save_manager := root.get_node("SaveManager")
	var game_state := root.get_node("GameState")
	var path: String = save_manager.call("_slot_path", &"checkpoint")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var newer_save := JSON.stringify({"version": save_manager.SAVE_VERSION + 1, "payload": {"untouched": true}})
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not stage the protected save failure fixture")
		quit(1)
		return
	file.store_string(newer_save)
	file.close()

	var level := _load_mission()
	var player := level.player as CobiePlayer
	var activated: Array[StringName] = []
	var rejected: Array[int] = []
	level.checkpoint_activated.connect(func(id: StringName, _point: Vector3) -> void: activated.append(id))
	level.checkpoint_save_failed.connect(func(_id: StringName, error: Error) -> void: rejected.append(error))

	await _stage(player, Vector3(6.0, 0.1, -84.8))
	await _stage(player, Vector3(6.0, 0.1, -87.2))
	_expect(rejected == [ERR_FILE_UNRECOGNIZED], "Lab entry reports the protected write rejection exactly once")
	_expect(activated.is_empty() and not level._world_builder.lab_checkpoint.used, "Failed write does not consume durable activation")
	_expect(game_state.run_stats.get("checkpoint_id") != "lab_entry", "Run summary does not advertise a durable checkpoint on failure")
	_expect(FileAccess.get_file_as_string(path) == newer_save, "Write rejection leaves the protected slot byte-identical")
	_expect(level.checkpoint_position.is_equal_approx(Vector3(0, 2.5, -86)), "Failed write still sets the safe in-session respawn")
	await _frames(5)
	_expect(rejected.size() == 1, "Standing in the trigger does not retry the save on every tick")

	_expect(DirAccess.remove_absolute(path) == OK, "Test can clear its write failure condition")
	await _stage(player, Vector3(6.0, 0.1, -84.8))
	await _stage(player, Vector3(6.0, 0.1, -87.2))
	var saved: Dictionary = save_manager.load_slot(&"checkpoint")
	_expect(activated == [&"lab_entry"] and level._world_builder.lab_checkpoint.used, "Re-entering commits and emits the recovered checkpoint once")
	_expect(saved.get("checkpoint_id") == "lab_entry"
		and "reach_lab" in saved.get("objective_snapshot", {}).get("completed", []),
		"Recovered slot stores the lab arrival objective and anchor")
	level.queue_free()
	await _frames(5)

	game_state.continue_requested = true
	var continued := _load_mission()
	_expect(continued.player.global_position.is_equal_approx(continued.checkpoint_position),
		"Cold Continue starts at the recovered checkpoint anchor")
	_expect(continued.player.is_in_group(&"has_access_collar"), "Cold Continue restores the required lab access collar")
	_expect(continued.current_zone == &"compliance_lab", "Cold Continue immediately identifies the lab")
	await _frames(35)
	_expect(continued.current_zone == &"compliance_lab", "Route recovery cannot relabel a lab restart as the maintenance tunnels")
	_expect(save_manager.load_slot(&"checkpoint") == saved, "Cold Continue preserves the recovered payload")
	continued.queue_free()
	await _frames(5)
	for failure in failures:
		push_error(failure)
	print("SALMON CHECKPOINT SAVE FAILURE: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(int(not failures.is_empty()))


func _load_mission() -> EpisodeOneLevel:
	var level := MISSION.instantiate() as EpisodeOneLevel
	level.setup_presentation = false
	root.add_child(level)
	current_scene = level
	return level


func _stage(player: CobiePlayer, point: Vector3) -> void:
	player.global_position = point
	player.velocity = Vector3.ZERO
	player.health_armor.invulnerable_remaining = 20.0
	player.reset_physics_interpolation()
	await _frames(6)


func _frames(count: int) -> void:
	for _tick in count:
		await physics_frame
		await process_frame


func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
