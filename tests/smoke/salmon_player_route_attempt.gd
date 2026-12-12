extends SceneTree
## Bounded, native rendered SCRIPTED INPUT attempt; neither human-play evidence
## nor a real-time performance benchmark. This starts the ordinary mission scene
## at its authored spawn, with its default loadout, enemies, gates and difficulty.
## The harness only reads gameplay state. Its control outputs are Input actions,
## physical weapon-selection keys and mouse motion through the normal adapters.
## It never retries, teleports, grants resources, calls gameplay callbacks, or
## directly changes pause state or accelerates simulation. A death or timeout is a valid FAILED ATTEMPT.
##
## Run from the repository with the serialized runner and isolated save slots:
## GODOT_TEST_USE_REAL_HOME=1 bash tools/run_godot_safe.sh --timeout 900 -- \
##   --path . --resolution 1280x720 --fixed-fps 30 \
##   --write-movie /tmp/salmon-player-route-attempt.avi \
##   --script res://tests/smoke/salmon_player_route_attempt.gd
## The 180-second bound is simulation time; --write-movie may take longer to
## render. The runner's 900-second wall-clock bound remains independent.
## Exit 0 means actual completion, 2 an honest death/timeout, 1 setup failure.
## Runtime JSON lines identify zone/waypoint changes and the terminal summary.

const MISSION := "res://scenes/levels/episode_1_level_1.tscn"
const LIMIT_SECONDS := 180.0
const LOOK_SECONDS := 3.0
const MOVE_ACTIONS: Array[StringName] = [
	&"move_forward", &"move_backward", &"strafe_left", &"strafe_right", &"run",
]
# Walkable authored route coordinates, NOT transform assignments. Gate/switch
# steps cannot advance until the corresponding real interaction has succeeded.
const ROUTE := [
	{"id": "field_approach", "point": Vector3(0, 0, -10)},
	{"id": "shed_gate", "point": Vector3(0, 0, -16.8), "door": "ShedGate"},
	{"id": "barkshot_pickup", "point": Vector3(0, 0, -22.5)},
	{"id": "shed_entry", "point": Vector3(0, 0, -30)},
	# Follow the aisle past the solid control box before turning to the wall switch.
	{"id": "generator_aisle", "point": Vector3(-1.4, 0, -38.5)},
	{"id": "shed_power", "point": Vector3(-4.6, 0, -38.7), "switch": &"shed_power"},
	{"id": "tunnel_approach", "point": Vector3(0, 0, -41)},
	{"id": "tunnel_gate", "point": Vector3(0, 0, -41.8), "door": "TunnelGate"},
	{"id": "tunnel_entry", "point": Vector3(0, 0, -51)},
	{"id": "tunnel_midpoint", "point": Vector3(0, 0, -63)},
	{"id": "access_collar", "point": Vector3(0, 0, -76)},
	{"id": "lab_gate", "point": Vector3(0, 0, -80.8), "door": "LabGate"},
	{"id": "lab_checkpoint", "point": Vector3(0, 0, -87)},
	{"id": "lab_entry", "point": Vector3(0, 0, -96)},
	{"id": "fetch_launcher", "point": Vector3(0, 0, -105)},
	{"id": "tennis_ball_ammo", "point": Vector3(6, 0, -110)},
	{"id": "lab_sign_flank", "point": Vector3(10.3, 0, -114.8)},
	{"id": "walker_release", "point": Vector3(10.3, 0, -117.4), "switch": &"walker_release"},
	{"id": "lab_sign_rear", "point": Vector3(10.3, 0, -118.5)},
	{"id": "arena_approach", "point": Vector3(0, 0, -118.5)},
	{"id": "arena_gate", "point": Vector3(0, 0, -121.8), "door": "ArenaGate"},
	{"id": "arena_entry", "point": Vector3(0, 0, -132)},
	{"id": "arena_combat", "point": Vector3(0, 0, -139)},
	{"id": "golden_ball", "point": Vector3(0, 0, -143.8), "reward": true},
]

var _level: EpisodeOneLevel
var _player: CobiePlayer
var _game_state: Node
var _active := false
var _finished := false
var _elapsed := 0.0
var _startup_pause_seconds := 0.0
var _next_startup_resume := 0.0
var _wall_started_ms := 0
var _waypoint := 0
var _last_zone := ""
var _next_fire := 0.0
var _next_reload := 0.0
var _next_use := 0.0
var _next_weapon := 0.0
var _next_target_scan := 0.0
var _target: EnemyAgent
var _pending_releases: Array[StringName] = []
var _last_position := Vector3.ZERO
var _last_progress_time := 0.0
var _maximum_stall_seconds := 0.0
var _completion_observed := false
var _sight_mask := 0


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	# The documented rendered runner uses the real graphics-cache location while
	# isolating SaveManager. Refuse an accidental direct run against user saves.
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		_finish("setup_error", "Use GODOT_TEST_USE_REAL_HOME=1 with tools/run_godot_safe.sh", 1)
		return
	# Movie viewport is physical; retain the ordinary 640×360 logical HUD scale.
	root.content_scale_size = Vector2i(640, 360)
	_wall_started_ms = Time.get_ticks_msec()
	var error := change_scene_to_file(MISSION)
	if error != OK:
		_finish("setup_error", "Mission scene change failed: %s" % error, 1)
		return
	await process_frame
	await process_frame
	_level = current_scene as EpisodeOneLevel
	if _level == null:
		_finish("setup_error", "Normal mission scene did not become current", 1)
		return
	_player = _level.player as CobiePlayer
	_game_state = root.get_node_or_null("GameState")
	if _player == null or _game_state == null:
		_finish("setup_error", "Normal mission player or GameState missing", 1)
		return
	# Read-only assertion: a restored checkpoint is not an opening route attempt.
	if _player.global_position.distance_to(EpisodeOneLevel.CHECKPOINT_POSITIONS[&"start"]) > 2.0:
		_finish("setup_error", "Mission did not start at its authored opening spawn", 1)
		return
	_level.level_completed.connect(_on_level_completed)
	_sight_mask = _layer_mask("world") | _layer_mask("enemies")
	if _sight_mask == 0:
		_finish("setup_error", "Named World/Enemies collision layers missing", 1)
		return
	_last_position = _player.global_position
	_active = true
	_log("started", {"evidence_class": "scripted_player_input", "limit_simulation_seconds": LIMIT_SECONDS,
		"difficulty": String(_game_state.get("difficulty_id")), "spawn": _vector(_player.global_position)})


func _physics_process(delta: float) -> bool:
	if not _active or _finished:
		return false
	_release_pulses()
	if not is_instance_valid(_player) or not is_instance_valid(_level):
		_finish("scene_ended", "Player or mission disappeared without completion", 2)
		return false
	if _completion_observed:
		_finish("completed", "Normal level_completed signal observed", 0)
		return false
	if _player.is_dead:
		_finish("died", "Normal player death; no retry attempted", 2)
		return false
	if _elapsed >= LIMIT_SECONDS:
		_finish("time_limit", "180 simulation seconds reached", 2)
		return false
	if paused:
		# Native window creation can emit focus-out before the movie starts.
		# Recover via the ordinary pause key, never by changing SceneTree.paused.
		if _elapsed < 0.1 and _startup_pause_seconds < 2.0:
			_startup_pause_seconds += delta
			if _startup_pause_seconds >= _next_startup_resume:
				_log("startup_resume_input", {"action": "pause"})
				_pulse(&"pause")
				_next_startup_resume = _startup_pause_seconds + 0.5
			return false
		_finish("paused_externally", "Startup resume input failed or later focus was lost", 2)
		return false
	_elapsed += delta
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# Ordinary activation click; PointerCaptureController owns capture itself.
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		Input.parse_input_event(click)
		var release := InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_LEFT
		Input.parse_input_event(release)
		_stop_motion()
		return false
	if String(_level.current_zone) != _last_zone:
		_last_zone = String(_level.current_zone)
		_log("zone", {"zone": _last_zone})
	if _elapsed < LOOK_SECONDS:
		_stop_motion()
		# Small measured look, returning to the opening forward bearing at 3 s.
		_aim_point(_player.camera.global_position + Vector3(sin(_elapsed * TAU / LOOK_SECONDS) * 2.0, 0, -18), delta)
		return false
	if _player.global_position.distance_to(_last_position) > 0.8:
		_maximum_stall_seconds = maxf(_maximum_stall_seconds, _elapsed - _last_progress_time)
		_last_progress_time = _elapsed
		_last_position = _player.global_position
	if _elapsed >= _next_target_scan:
		_target = _find_visible_threat()
		_next_target_scan = _elapsed + 0.15
	var step: Dictionary = ROUTE[_waypoint]
	var destination: Vector3 = step.point
	var interaction := _interaction_for(step)
	if _step_satisfied(step, interaction):
		if _waypoint < ROUTE.size() - 1:
			_waypoint += 1
			step = ROUTE[_waypoint]
			destination = step.point
			interaction = _interaction_for(step)
			_log("waypoint", {"waypoint": String(step.id), "position": _vector(_player.global_position)})
	var offset := destination - _player.global_position
	offset.y = 0
	var motion := offset.normalized() if offset.length() > 0.65 else Vector3.ZERO
	var aim := destination + Vector3.UP * _player.camera.global_position.y
	if is_instance_valid(_target) and not _target.is_dead:
		aim = _target.global_position + Vector3.UP * _target.target_height
		var distance := _player.global_position.distance_to(_target.global_position)
		# Keep fighting input visible; narrow routes use modest evasive movement.
		var lateral := Vector3(-offset.z, 0, offset.x).normalized()
		var side := 1.0 if fmod(_elapsed, 3.0) < 1.5 else -1.0
		motion = motion * 0.35 + lateral * side * 0.45
		if distance < 5.0:
			var retreat := _player.global_position - _target.global_position
			retreat.y = 0
			motion += retreat.normalized() * 0.55
		if _level.current_zone == &"walker_arena" and _player.global_position.z < -134.0:
			# Orbit the actual threat through strafe/movement inputs; cover can block
			# this simple controller, which is recorded rather than bypassed.
			var away := _player.global_position - _target.global_position
			away.y = 0
			motion = Vector3(-away.z, 0, away.x).normalized() * side
			if distance < 10.0:
				motion += away.normalized() * 0.6
			elif distance > 20.0:
				motion -= away.normalized() * 0.5
		_select_weapon(distance)
		_aim_point(aim, delta)
		_fire_or_reload(aim)
	else:
		if interaction != null and offset.length() < 2.2:
			aim = interaction.global_position
		_aim_point(aim, delta)
		_reload_if_empty()
	if interaction != null and _player.camera.global_position.distance_to(interaction.global_position) <= _player.interaction_range + 0.4:
		if _elapsed >= _next_use:
			_pulse(&"use")
			_next_use = _elapsed + 0.5
	_set_motion(motion.limit_length(1.0))
	return false


func _interaction_for(step: Dictionary) -> Node3D:
	var container := _level.get_node_or_null("Interactables")
	if container == null:
		return null
	if step.has("door"):
		return container.get_node_or_null(NodePath(String(step.door))) as Node3D
	for node in container.get_children():
		if step.has("switch") and node is LevelSwitch and node.switch_id == step["switch"]:
			return node as Node3D
		if step.has("reward") and node is GoldenBallFinale:
			return node as Node3D
	return null


func _step_satisfied(step: Dictionary, interaction: Node3D) -> bool:
	if step.has("door"):
		return interaction is LevelDoor and interaction.is_open
	if step.has("switch"):
		return interaction is LevelSwitch and interaction.is_active
	if step.has("reward"):
		return interaction is GoldenBallFinale and interaction.claimed_once
	var target_point: Vector3 = step.point
	var planar := _player.global_position - target_point
	planar.y = 0
	return planar.length() < 0.75


func _find_visible_threat() -> EnemyAgent:
	var best: EnemyAgent
	var best_distance := 32.0
	# Read-only test instrumentation, sampled ~7 Hz; no production registry changes.
	for node in get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyAgent
		if enemy == null or enemy.is_dead or not enemy.is_inside_tree():
			continue
		var distance := _player.global_position.distance_to(enemy.global_position)
		if distance >= best_distance:
			continue
		var point := enemy.global_position + Vector3.UP * enemy.target_height
		# Layer names are resolved from project.godot instead of magic masks.
		var query := PhysicsRayQueryParameters3D.create(_player.camera.global_position, point, _sight_mask)
		query.exclude = [_player.get_rid()]
		var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
		var collider := hit.get("collider") as Node
		if collider != null and collider != enemy and not enemy.is_ancestor_of(collider):
			continue
		best = enemy
		best_distance = distance
	return best


func _layer_mask(layer_name: String) -> int:
	for index in range(1, 33):
		if String(ProjectSettings.get_setting("layer_names/3d_physics/layer_%d" % index, "")).to_lower() == layer_name:
			return 1 << (index - 1)
	return 0


func _aim_point(point: Vector3, delta: float) -> void:
	var direction := point - _player.camera.global_position
	if direction.length_squared() < 0.001:
		return
	var desired_yaw := atan2(-direction.x, -direction.z)
	var desired_pitch := atan2(direction.y, Vector2(direction.x, direction.z).length())
	var yaw_error := wrapf(desired_yaw - _player.rotation.y, -PI, PI)
	var pitch_error := desired_pitch - _player.head.rotation.x
	var maximum_turn := deg_to_rad(110.0) * delta
	var sensitivity := maxf(_player.mouse_sensitivity, 0.00001)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(-clampf(yaw_error, -maximum_turn, maximum_turn), -clampf(pitch_error, -maximum_turn, maximum_turn)) / sensitivity
	motion.screen_relative = motion.relative
	Input.parse_input_event(motion)


func _select_weapon(distance: float) -> void:
	if _elapsed < _next_weapon:
		return
	var selected := 0
	for index in range(1, _player.weapons.size()):
		var candidate := _player.weapons[index]
		if not candidate.unlocked or candidate.ammo + candidate.reserve_ammo <= 0:
			continue
		if (index == 1 and distance < 15.0) or (index == 2 and distance > 9.0):
			selected = index
	if selected != _player.current_weapon_index:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_1 if selected == 0 else (KEY_2 if selected == 1 else KEY_3)
		key.pressed = true
		Input.parse_input_event(key)
		var release := InputEventKey.new()
		release.physical_keycode = key.physical_keycode
		Input.parse_input_event(release)
		_next_weapon = _elapsed + 1.2


func _fire_or_reload(aim: Vector3) -> void:
	_reload_if_empty()
	var weapon := _player.weapons[_player.current_weapon_index]
	if weapon.is_reloading or weapon.ammo <= 0 or _elapsed < _next_fire:
		return
	var aim_direction := _player.camera.global_position.direction_to(aim)
	if (-_player.camera.global_basis.z).dot(aim_direction) < cos(deg_to_rad(5.0)):
		return
	_pulse(&"fire_primary")
	_next_fire = _elapsed + maxf(weapon.definition.primary_cooldown, 0.12)


func _reload_if_empty() -> void:
	if _player.weapons.is_empty() or _elapsed < _next_reload:
		return
	var weapon := _player.weapons[_player.current_weapon_index]
	if weapon.ammo == 0 and not weapon.is_reloading:
		_pulse(&"reload")
		_next_reload = _elapsed + 0.5


func _pulse(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	_pending_releases.append(action)


func _release_pulses() -> void:
	for action in _pending_releases:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = false
		Input.parse_input_event(event)
	_pending_releases.clear()


func _set_motion(direction: Vector3) -> void:
	var local := _player.global_basis.inverse() * direction
	_set_action(&"move_forward", maxf(-local.z, 0))
	_set_action(&"move_backward", maxf(local.z, 0))
	_set_action(&"strafe_left", maxf(-local.x, 0))
	_set_action(&"strafe_right", maxf(local.x, 0))
	_set_action(&"run", 0)


func _set_action(action: StringName, strength: float) -> void:
	if strength > 0.05:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func _stop_motion() -> void:
	for action in MOVE_ACTIONS:
		Input.action_release(action)


func _on_level_completed(_summary: Dictionary) -> void:
	_completion_observed = true


func _log(event: String, fields: Dictionary) -> void:
	var record := fields.duplicate()
	record["event"] = event
	record["elapsed_simulation_seconds"] = snappedf(_elapsed, 0.001)
	print("SALMON_PLAYER_ROUTE_ATTEMPT " + JSON.stringify(record))


func _vector(value: Vector3) -> Array[float]:
	return [snappedf(value.x, 0.001), snappedf(value.y, 0.001), snappedf(value.z, 0.001)]


func _finish(result: String, reason: String, exit_code: int) -> void:
	if _finished:
		return
	_finished = true
	_active = false
	_stop_motion()
	_release_pulses()
	var stats: Dictionary = _game_state.get("run_stats") if is_instance_valid(_game_state) else {}
	_log("summary", {
		"result": result, "reason": reason, "evidence_class": "scripted_player_input",
		"elapsed_wall_seconds": float(Time.get_ticks_msec() - _wall_started_ms) / 1000.0 if _wall_started_ms > 0 else 0.0,
		"zone": String(_level.current_zone) if is_instance_valid(_level) else "unavailable",
		"checkpoint": String(stats.get("checkpoint_id", "unavailable")),
		"checkpoint_position": _vector(_level.checkpoint_position) if is_instance_valid(_level) else [],
		"health": _player.health_armor.health if is_instance_valid(_player) else -1.0,
		"kills": int(stats.get("enemies_defeated", 0)), "shots": int(stats.get("shots_fired", 0)),
		"waypoint": String(ROUTE[_waypoint].id),
		"position": _vector(_player.global_position) if is_instance_valid(_player) else [],
		"maximum_stationary_seconds": maxf(_maximum_stall_seconds, _elapsed - _last_progress_time),
		"completed_signal_observed": _completion_observed,
	})
	_cleanup_and_quit.call_deferred(exit_code)


func _cleanup_and_quit(exit_code: int) -> void:
	if is_instance_valid(current_scene):
		current_scene.queue_free()
	for _frame in 8:
		await process_frame
	quit(exit_code)
