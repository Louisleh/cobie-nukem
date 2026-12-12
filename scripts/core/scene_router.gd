extends Node

signal transition_started(scene_path: String)
signal transition_finished(scene_path: String)
signal transition_failed(scene_path: String, error: Error)

var current_scene_path := ""
var is_transitioning := false
var _retained_launch_scenes: Array = []

const LAUNCH_STAGE := NodePath("/root/SalmonEnvironmentWarmup")

var _theme: AudioStreamPlayer
var _fade: Tween


func start_menu_theme() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not is_instance_valid(_theme):
		_theme = AudioStreamPlayer.new()
		_theme.bus = &"Music"
		_theme.stream = preload("res://assets/audio/music/mud_on_the_seats.wav")
		_theme.volume_db = -8.0
		add_child(_theme)
		_theme.play()
	elif _fade != null and _fade.is_running():
		_fade.kill()
		_theme.volume_db = -8.0


func _leave_menu() -> void:
	if not is_instance_valid(_theme):
		return
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_theme, "volume_db", -48.0, 0.42)
	_fade.tween_callback(_stop_theme)


func _stop_theme() -> void:
	if is_instance_valid(_theme):
		_theme.stop()
		_theme.stream = null
		_theme.queue_free()
		_theme = null


func _exit_tree() -> void:
	_stop_theme()


func go_to(scene_path: String) -> Error:
	if is_transitioning:
		return ERR_BUSY
	if not ResourceLoader.exists(scene_path, "PackedScene"):
		transition_failed.emit(scene_path, ERR_FILE_NOT_FOUND)
		return ERR_FILE_NOT_FOUND
	is_transitioning = true
	_release_transition_input()
	transition_started.emit(scene_path)
	if not scene_path.begins_with("res://scenes/menus/"):
		_leave_menu()
	if OS.has_feature("web") or has_node(LAUNCH_STAGE):
		var stage := get_node_or_null(LAUNCH_STAGE)
		if stage != null:
			var prepared_scene: Node = stage.take_ready_scene(scene_path)
			if prepared_scene != null:
				current_scene_path = scene_path
				_activate_staged_scene.call_deferred(prepared_scene, scene_path)
				return OK
			stage.discard_for_other_route(scene_path)
		var previous := get_tree().current_scene
		if previous != null and previous.scene_file_path == scene_path and previous.has_method(&"loaded_encounter_resources"):
			# Replay reuses immutable assets across teardown. The destination
			# still starts with fresh actors, route state, loadout and run clock.
			_retained_launch_scenes = previous.loaded_encounter_resources()
	var error := get_tree().change_scene_to_file(scene_path)
	if error != OK:
		_retained_launch_scenes.clear()
		is_transitioning = false
		transition_failed.emit(scene_path, error)
		return error
	current_scene_path = scene_path
	_finish_when_ready.call_deferred(scene_path)
	return OK

func has_prepared_scene(scene_path: String) -> bool:
	var stage := get_node_or_null(LAUNCH_STAGE)
	return stage != null and stage.has_ready_scene(scene_path)


func _activate_staged_scene(staged: Node, scene_path: String) -> void:
	var tree := get_tree()
	if not is_instance_valid(staged) or staged.get_parent() != tree.root:
		is_transitioning = false
		transition_failed.emit(scene_path, ERR_CANT_CREATE)
		return
	var previous := tree.current_scene
	tree.current_scene = null
	if previous != null:
		previous.free()
	tree.current_scene = staged
	staged.activate_staged_launch()
	tree.scene_changed.emit()
	is_transitioning = false
	transition_finished.emit(scene_path)


func reload_current() -> Error:
	if is_transitioning:
		return ERR_BUSY
	var scene := get_tree().current_scene
	var path := scene.scene_file_path if scene != null else current_scene_path
	if path.is_empty():
		return ERR_DOES_NOT_EXIST
	return go_to(path)


func _finish_when_ready(scene_path: String) -> void:
	# change_scene_to_file() only schedules the replacement. Publishing completion
	# in the same call frame let menus re-enable input while the old scene was
	# still tearing down and the destination had not reached _ready().
	await get_tree().process_frame
	var destination := get_tree().current_scene
	if destination == null:
		_retained_launch_scenes.clear()
		is_transitioning = false
		transition_failed.emit(scene_path, ERR_CANT_CREATE)
		return
	if not destination.is_node_ready():
		await destination.ready
	_retained_launch_scenes.clear()
	is_transitioning = false
	transition_finished.emit(scene_path)


func _release_transition_input() -> void:
	get_tree().call_group(&"mobile_controls", &"release_all")
	for action in [
		&"move_forward", &"move_backward", &"strafe_left", &"strafe_right",
		&"look_left", &"look_right", &"look_up", &"look_down",
		&"fire_primary", &"fire_secondary", &"use", &"jump", &"run",
		&"weapon_next", &"weapon_previous", &"reload", &"pause",
		&"menu_accept", &"menu_back",
	]:
		Input.action_release(action)
