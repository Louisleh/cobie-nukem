extends SceneTree
## Uses the production CobiePlayer and full Salmon Creek scene. Each lab probe
## stages the player just past the LabGate, upstream of the real lab checkpoint.
## The arena probe stages the center case's player near the far edge after the
## checkpoint was earned normally. No earlier route segments are exercised.
## Presentation is disabled so the headless probe observes the player restart
## action and mission state, independently of the death-overlay interaction.

const MISSION := preload("res://scenes/levels/episode_1_level_1.tscn")
const FORWARD := &"move_forward"
const LEFT := &"strafe_left"
const RIGHT := &"strafe_right"
const RETRY := &"fire_primary"

var checkpoint_signals: Array[StringName] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		push_error("Diagnostic requires the safe runner's isolated save root.")
		quit(1)
		return
	var all_paths_traversed := true
	for flank in [0.0, -1.0, 1.0]:
		var level := MISSION.instantiate() as EpisodeOneLevel
		level.setup_presentation = false
		checkpoint_signals.clear()
		level.checkpoint_activated.connect(_on_checkpoint)
		root.add_child(level)
		current_scene = level
		var player := level.player as CobiePlayer
		if player == null:
			push_error("Production mission did not spawn CobiePlayer.")
			quit(1)
			return
		var traversed := await _probe_lab(flank, level, player)
		all_paths_traversed = all_paths_traversed and traversed
		if flank == 0.0:
			await _probe_arena(level, player)
		level.queue_free()
		await _frames(8)
	quit(0 if all_paths_traversed else 1)


func _probe_lab(flank: float, level: EpisodeOneLevel, player: CobiePlayer) -> bool:
	_stage(player, Vector3(flank * 3.0, 0.12, -84.5))
	await _frames(20)
	var before := _snapshot(level, player)
	if flank != 0.0:
		var strafe := LEFT if flank < 0.0 else RIGHT
		Input.action_press(strafe)
		await _frames(30)
		Input.action_release(strafe)
	var after_strafe := _snapshot(level, player)
	Input.action_press(FORWARD)
	for _attempt in 90:
		await _frames(1)
		if player.global_position.z < -89.5 or player.is_dead:
			break
	Input.action_release(FORWARD)
	await _frames(4)
	var traversed := player.global_position.z < -89.5 and player.is_on_floor() and not player.is_dead
	_report("lab_checkpoint", {
		"flank": flank, "before": before, "after_strafe": after_strafe, "after": _snapshot(level, player),
		"traversed": traversed, "checkpoint_signals": checkpoint_signals.duplicate(),
	})
	return traversed


func _probe_arena(level: EpisodeOneLevel, player: CobiePlayer) -> void:
	# Stay beside the verdict sign. The player is staged, then remains under
	# normal gravity, movement, out-of-bounds handling and restart during the test.
	_stage(player, Vector3(5.0, 0.12, -162.0))
	await _frames(20)
	var before := _snapshot(level, player)
	Input.action_press(FORWARD)
	for _attempt in 150:
		await _frames(1)
		if player.is_dead:
			break
	Input.action_release(FORWARD)
	var after_walk := _snapshot(level, player)
	await _frames(90)
	var after_idle := _snapshot(level, player)
	if player.is_dead:
		_send_retry_action(true)
		await _frames(1)
		_send_retry_action(false)
		await _frames(24)
	_report("arena_back_edge", {
		"before": before, "after_walk": after_walk, "after_idle": after_idle,
		"after_explicit_retry": _snapshot(level, player), "scene_unchanged": current_scene == level,
	})


func _stage(player: CobiePlayer, position: Vector3) -> void:
	player.global_position = position
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()


func _snapshot(level: EpisodeOneLevel, player: CobiePlayer) -> Dictionary:
	var game_state := root.get_node("GameState")
	var stats: Dictionary = game_state.get("run_stats")
	var position := player.global_position
	var checkpoint := level.checkpoint_position
	return {
		"xyz": [position.x, position.y, position.z], "grounded": player.is_on_floor(),
		"health": player.health_armor.health, "armor": player.health_armor.armor, "dead": player.is_dead,
		"checkpoint": String(stats.get("checkpoint_id", "start")),
		"checkpoint_xyz": [checkpoint.x, checkpoint.y, checkpoint.z],
		"deaths": int(stats.get("deaths", 0)),
	}


func _send_retry_action(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = RETRY
	event.pressed = pressed
	Input.parse_input_event(event)


func _on_checkpoint(id: StringName, _position: Vector3) -> void:
	checkpoint_signals.append(id)


func _frames(count: int) -> void:
	for _index in count:
		await physics_frame
		await process_frame


func _report(probe: String, results: Dictionary) -> void:
	results["probe"] = probe
	print("SALMON_PRODUCTION_PLAYER_DIAGNOSTICS " + JSON.stringify(results))
