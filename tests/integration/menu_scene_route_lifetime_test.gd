extends SceneTree

const PAUSE_SCENE := preload("res://scenes/ui/pause_menu.tscn")
const VICTORY_SCENE := preload("res://scenes/ui/victory_screen.tscn")
var failures: Array[String] = []
var destination_path := ""
var router: Node
var game_state: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	router = root.get_node("SceneRouter")
	game_state = root.get_node("GameState")
	destination_path = "user://qa_menu_destination_%d.tscn" % OS.get_process_id()
	var destination := Node.new()
	destination.name = "RouteDestination"
	var packed := PackedScene.new()
	_expect(packed.pack(destination) == OK, "destination fixture packs")
	destination.free()
	_expect(ResourceSaver.save(packed, destination_path) == OK, "destination fixture saves")
	await _test_pause_route()
	await _test_victory_route(false)
	await _test_victory_route(true)
	_clear_current_scene()
	DirAccess.remove_absolute(destination_path)
	if failures.is_empty():
		print("MENU SCENE ROUTE LIFETIME TESTS: PASS")
	else:
		for failure in failures:
			push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _install_host() -> Node:
	_clear_current_scene()
	var host := Node.new()
	host.name = "OutgoingScene"
	host.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(host)
	current_scene = host
	return host


func _clear_current_scene() -> void:
	paused = false
	if current_scene != null:
		var previous := current_scene
		current_scene = null
		previous.free()


func _test_pause_route() -> void:
	var host := _install_host()
	var menu := PAUSE_SCENE.instantiate() as PauseMenu
	host.add_child(menu)
	game_state.begin_run(&"qa_pause_route")
	menu.open()
	var button := menu.get_node("%MainMenuButton") as Button
	button.grab_focus()
	# Exercise the real router's rejected transition, without replacing its API.
	router.is_transitioning = true
	menu._go_main_menu()
	_expect(paused and menu.visible and not menu._routing, "busy route retains pause and menu")
	_expect(button.has_focus() and not button.disabled, "busy route retains focus and usable buttons")
	_expect(current_scene == host, "busy route retains outgoing scene")
	router.is_transitioning = false
	menu._go_main_menu()
	_expect(not menu.is_inside_tree(), "real successful route immediately detaches pause menu")
	_expect(not paused, "accepted route unpauses through cached services")
	for frame in 3:
		await process_frame
	_expect(current_scene != null and current_scene.scene_file_path == "res://scenes/menus/main_menu.tscn", "real main menu becomes current scene")
	_expect(not router.is_transitioning, "main-menu transition completes")


func _test_victory_route(continue_route: bool) -> void:
	var host := _install_host()
	var screen := VICTORY_SCENE.instantiate() as VictoryScreen
	host.add_child(screen)
	screen.visible = true
	var metadata := LevelMetadata.new()
	metadata.level_id = &"qa_replay_route"
	metadata.replay_scene = "user://missing_menu_route_fixture.tscn"
	metadata.next_mission_id = &"qa_continue_route"
	metadata.next_mission_scene = metadata.replay_scene
	screen._mission_metadata = metadata
	var button := screen.get_node("%ContinueButton" if continue_route else "%ReplayButton") as Button
	button.visible = true
	button.focus_mode = Control.FOCUS_ALL
	button.grab_focus()
	game_state.begin_run(&"qa_previous_run")
	game_state.continue_requested = true
	game_state.request_run_mode("off_leash")
	var stats_before: Dictionary = game_state.run_stats.duplicate(true)
	if continue_route:
		screen._on_continue()
	else:
		screen._on_replay()
	_expect(current_scene == host and screen.is_inside_tree(), "failed victory route retains outgoing scene")
	_expect(not screen._routing and button.has_focus() and not button.disabled, "failed victory route retains focus and controls")
	_expect(game_state.current_level_id == &"qa_previous_run" and game_state.run_stats == stats_before, "failed victory route leaves run untouched")
	_expect(game_state.continue_requested and game_state.requested_run_mode == "off_leash", "failed victory route preserves pending run setup")
	metadata.replay_scene = destination_path
	metadata.next_mission_scene = destination_path
	if continue_route:
		screen._on_continue()
	else:
		screen._on_replay()
	_expect(not screen.is_inside_tree(), "real successful route immediately detaches victory screen")
	_expect(game_state.current_level_id == (metadata.next_mission_id if continue_route else metadata.level_id), "accepted victory route starts intended run after detachment")
	_expect(not game_state.continue_requested and game_state.run_stats.get("run_mode") == "off_leash", "accepted victory route initializes fresh run exactly once")
	for frame in 3:
		await process_frame
	_expect(current_scene != null and current_scene.scene_file_path == destination_path, "real gameplay destination becomes current scene")
	_expect(not router.is_transitioning, "victory transition completes")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
