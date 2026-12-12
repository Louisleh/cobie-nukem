extends "res://tests/smoke/salmon_player_route_attempt.gd"
## Continuous input from boot. Use the serialized runner with an isolated save
## root. Intervals are wall time between callbacks, never a movie FPS claim.

var _frames: Array[float] = []
var _previous_us := 0
var _peak_draws := 0
var _peak_memory := 0
var _peak_video := 0
var _next_mark := 0.0
var _duration := 32.0
var _shed_entered := false
var _last_stats := Vector2i(-1, -1)


func _start() -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		push_error("Journey requires isolated slots")
		quit(1)
		return
	seed(9061)
	_duration = clampf(float(OS.get_environment("SC1_DURATION")), 1.0, 180.0) if OS.has_environment("SC1_DURATION") else 32.0
	_wall_started_ms = Time.get_ticks_msec()
	root.content_scale_size = Vector2i(640, 360)
	print("JOURNEY_CONFIG ", root.size, " ", RenderingServer.get_video_adapter_name(), " ", RenderingServer.get_current_rendering_method(), " ", AudioServer.get_driver_name())
	if change_scene_to_file("res://scenes/boot/boot.tscn") != OK:
		quit(1)
		return
	var seen := ""
	var wait := 0.0
	var total := 0.0
	while total < 24.0:
		await process_frame
		var dt := root.get_process_delta_time()
		total += dt
		if not is_instance_valid(current_scene):
			continue
		if current_scene is EpisodeOneLevel:
			_level = current_scene as EpisodeOneLevel
			break
		var path := current_scene.scene_file_path.get_file()
		if seen != path:
			seen = path
			print("JOURNEY_SCENE ", path, " frame=", Engine.get_process_frames())
			wait = 0.0
		wait += dt
		if wait < 0.65:
			continue
		if path == "title_screen.tscn" and current_scene.call("can_accept_input"):
			for press in [true, false]:
				var key := InputEventKey.new()
				key.keycode = KEY_ENTER
				key.pressed = press
				Input.parse_input_event(key)
			wait = -1.0
		else:
			var control := {"main_menu.tscn": "NewGameButton", "doghouse_hub.tscn": "MissionMapButton", "level_select.tscn": "PlayButton"}.get(path, "") as String
			if control.is_empty():
				continue
			var button := current_scene.find_child(control, true, false) as Button
			if path == "doghouse_hub.tscn":
				button = null
				for choice in current_scene.find_children("*", "Button", true, false):
					if choice.text == "OPEN MISSION MAP":
						button = choice as Button
						break
			if button == null or button.disabled or not button.is_visible_in_tree():
				continue
			print("JOURNEY_CLICK ", button.text, " frame=", Engine.get_process_frames())
			for press in [true, false]:
				var mouse := InputEventMouseButton.new()
				mouse.position = button.get_global_rect().get_center() * root.content_scale_factor
				mouse.position = root.get_final_transform() * mouse.position
				mouse.global_position = mouse.position
				mouse.button_index = MOUSE_BUTTON_LEFT
				mouse.pressed = press
				Input.parse_input_event(mouse)
			wait = -1.0
	if _level == null:
		_finish("launch_failed", "Timed out in %s" % seen, 1)
		return
	await process_frame
	_player = _level.player as CobiePlayer
	_game_state = root.get_node("GameState")
	if _player == null or _player.global_position.distance_to(EpisodeOneLevel.CHECKPOINT_POSITIONS[&"start"]) > 2.0:
		_finish("launch_failed", "Expected opening spawn", 1)
		return
	_level.level_completed.connect(_on_level_completed)
	_sight_mask = _layer_mask("world") | _layer_mask("enemies")
	_last_position = _player.global_position
	print("JOURNEY_FIELD ", Engine.get_process_frames(), " difficulty=", _game_state.get("difficulty_id"), " cap=", Engine.max_fps, " window=", root.size)
	_active = true


func _process(_delta: float) -> bool:
	if not _active or _finished:
		return false
	var now := Time.get_ticks_usec()
	if _previous_us > 0:
		_frames.append((now - _previous_us) * 0.001)
	_previous_us = now
	_peak_draws = maxi(_peak_draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	_peak_memory = maxi(_peak_memory, OS.get_static_memory_usage())
	_peak_video = maxi(_peak_video, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)))
	if not is_instance_valid(_level) or not is_instance_valid(_player):
		return false
	if _level.current_zone == &"equipment_shed":
		_shed_entered = true
	var stats: Dictionary = _game_state.get("run_stats")
	var tally := Vector2i(int(stats.get("shots_fired", 0)), int(stats.get("enemies_defeated", 0)))
	if _elapsed >= _next_mark or tally != _last_stats:
		_log("sample", {"frame": Engine.get_process_frames(), "zone": String(_level.current_zone),
			"location": _vector(_player.global_position), "shots": tally.x, "kills": tally.y, "hp": _player.health_armor.health})
		_last_stats = tally
		if _elapsed >= _next_mark:
			_next_mark += 1.0
	if _elapsed >= _duration:
		var ok := _shed_entered or _duration < 25.0
		_finish("opening" if ok else "shortfall", "Reached duration", 0 if ok else 2)
	return false


func _finish(result: String, reason: String, exit_code: int) -> void:
	if not _finished and not _frames.is_empty():
		print("JOURNEY_PROFILE ", JSON.stringify({"frame_ms": _frames, "draw_calls_max": _peak_draws,
			"static_bytes_max": _peak_memory, "render_bytes_max": _peak_video, "entered_shed": _shed_entered}))
	super._finish(result, reason, exit_code)
