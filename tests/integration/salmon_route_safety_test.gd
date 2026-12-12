extends SceneTree
## Production CobiePlayer, gates, Area3D, checkpoint slot and fresh mission bootstrap.

const MISSION := preload("res://scenes/levels/episode_1_level_1.tscn")
var failures: Array[String] = []
var checkpoint_signals: Array[StringName] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		push_error("Salmon route test requires an isolated save root.")
		quit(1)
		return
	var save_manager := root.get_node("SaveManager")
	var game_state := root.get_node("GameState")
	var checkpoint := {}
	for flank in [0.0, -1.0, 1.0]:
		save_manager.delete_slot(&"checkpoint")
		var level := _load_mission()
		var player := level.player as CobiePlayer
		checkpoint_signals.clear()
		var interactables := level._world_builder.interactables
		var lab_gate := interactables.get_node("LabGate") as LevelDoor
		if flank == 0.0:
			_test_denials(interactables, player)
		player.add_to_group(&"has_access_collar")
		lab_gate.interact(player)
		_expect(lab_gate.is_open, "The lab gate accepts a valid collar")
		_stage(player, Vector3(flank * 3.0, 0.12, -81.5))
		await _frames(15)
		Input.action_press(&"move_forward")
		for tick in 60:
			await _frames(1)
			if player.global_position.z <= -84.5:
				break
		Input.action_release(&"move_forward")
		if flank != 0.0:
			var strafe := &"strafe_left" if flank < 0.0 else &"strafe_right"
			Input.action_press(strafe)
			await _frames(30)
			Input.action_release(strafe)
			_expect(absf(player.global_position.x) > 4.5, "The flank reaches the former trigger's blind spot")
		Input.action_press(&"move_forward")
		for tick in 90:
			await _frames(1)
			if player.global_position.z < -89.5 or player.is_dead:
				break
		Input.action_release(&"move_forward")
		await _frames(4)
		checkpoint = save_manager.load_slot(&"checkpoint")
		var label := "lab approach %s" % flank
		_expect(player.global_position.z < -89.5 and player.is_on_floor() and not player.is_dead, label + " reaches the lab grounded and alive")
		_expect(checkpoint_signals == [&"lab_entry"], label + " emits one checkpoint")
		_expect(checkpoint.get("checkpoint_id") == "lab_entry", label + " writes the lab slot")
		_expect("reach_lab" in checkpoint.get("objective_snapshot", {}).get("completed", []), label + " saves lab arrival")
		_expect(game_state.run_stats.get("checkpoint_id") == "lab_entry", label + " sets the run checkpoint")
		print("SALMON ROUTE %s | position=%s | checkpoint=%s" % [label, player.global_position, checkpoint.get("checkpoint_id")])
		if flank == 0.0:
			for lane in [-16.4, 5.0, 16.4]:
				await _test_arena_rear(player, lane)
		level.queue_free()
		await _frames(8)
	# Destroyed mission and reloaded slot, through the production Continue path.
	game_state.continue_requested = true
	checkpoint_signals.clear()
	var continued := _load_mission()
	var continued_player := continued.player as CobiePlayer
	_expect(continued_player.global_position.is_equal_approx(continued.checkpoint_position), "Continue uses the saved respawn anchor")
	await _frames(55)
	_expect(not game_state.continue_requested, "Continue consumes the request")
	_expect(continued_player.is_on_floor() and not continued_player.is_dead, "Continue respawn settles safely")
	_expect(checkpoint_signals.is_empty(), "Continue does not award or rewrite the checkpoint on overlap")
	_expect(save_manager.load_slot(&"checkpoint") == checkpoint, "Continue preserves the saved payload")
	var active := continued._objective_tracker.active_objectives()
	_expect(active.size() == 1 and active[0].id == &"release_walker", "Continue restores the lab release objective")
	continued.queue_free()
	await _frames(8)
	for failure in failures:
		push_error(failure)
	print("SALMON ROUTE SAFETY: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)


func _load_mission() -> EpisodeOneLevel:
	var level := MISSION.instantiate() as EpisodeOneLevel
	level.setup_presentation = false
	level.checkpoint_activated.connect(func(id: StringName, _point: Vector3) -> void: checkpoint_signals.append(id))
	root.add_child(level)
	current_scene = level
	return level


func _test_denials(interactables: Node, player: CobiePlayer) -> void:
	for gate_name in ["TunnelGate", "ArenaGate", "LabGate"]:
		var gate := interactables.get_node(gate_name) as LevelDoor
		var denials: Array[String] = []
		gate.access_denied.connect(func(message: String) -> void: denials.append(message))
		gate.interact(player)
		_expect(not gate.is_open and denials.size() == 1, "%s remains closed and explains why" % gate_name)
		if denials.size() != 1:
			continue
		match gate_name:
			"TunnelGate":
				_expect(gate.get_interaction_label().contains("SWITCH BACK LEFT") and denials[0].contains("SHED POWER SWITCH") and denials[0].contains("BACK-LEFT WALL"), "Tunnel denial names its switch")
			"ArenaGate":
				_expect(denials[0] == gate.get_interaction_label() and denials[0].contains("OVERRIDE ANIMAL CONTROL"), "Arena denial names its release control")
			"LabGate":
				_expect(gate.get_interaction_label().contains("COLLAR") and denials[0].contains("COLLAR"), "Lab denial names the missing collar")


func _test_arena_rear(player: CobiePlayer, lane: float) -> void:
	_stage(player, Vector3(lane, 0.12, -162.0))
	await _frames(12)
	Input.action_press(&"move_forward")
	var lowest_height := player.global_position.y
	for tick in 95:
		await _frames(1)
		lowest_height = minf(lowest_height, player.global_position.y)
	Input.action_release(&"move_forward")
	_expect(player.global_position.z < -165.5 and player.global_position.z > -167.0, "Rear boundary stops lane %s at the wall" % lane)
	_expect(lowest_height >= -0.2 and player.is_on_floor() and not player.is_dead, "Rear boundary keeps lane %s grounded and alive" % lane)
	print("SALMON ROUTE arena lane=%s | position=%s | lowest_height=%s" % [lane, player.global_position, lowest_height])


func _stage(player: CobiePlayer, point: Vector3) -> void:
	player.global_position = point
	player.velocity = Vector3.ZERO
	player.health_armor.invulnerable_remaining = 30.0
	player.reset_physics_interpolation()


func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)


func _frames(count: int) -> void:
	for tick in count:
		await physics_frame
		await process_frame
