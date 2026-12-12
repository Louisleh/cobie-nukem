extends SceneTree

const PLAYER := preload("res://scenes/player/cobie_player.tscn")
var failures: Array[String] = []
var capture_requests := 0
var gui_presses := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game_state := root.get_node("GameState")
	var player := PLAYER.instantiate() as CobiePlayer
	root.add_child(player)
	player.set_physics_process(false)
	var pointer := player.get_node("PointerCapture") as PointerCaptureController
	pointer.capture_requested.connect(func() -> void: capture_requests += 1)
	game_state.begin_run(&"episode_1_level_1")
	await process_frame
	_expect(capture_requests == 1, "Native launch captures after the mission enters PLAYING")
	capture_requests = 0

	var button := Button.new()
	button.text = "PLAY AGAIN"
	button.position = Vector2(20, 20)
	button.size = Vector2(120, 50)
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(button)
	button.pressed.connect(func() -> void: gui_presses += 1)
	await process_frame

	game_state.finish_run()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pointer._sync_capture_state()
	_click_button()
	_expect(gui_presses == 1 and capture_requests == 0 and not pointer.capture_required, "The first results click reaches its button without capture")

	game_state.begin_run(&"episode_1_level_1")
	game_state.set_paused(true)
	_click_button()
	_expect(gui_presses == 2 and capture_requests == 0 and not pointer.capture_required, "Pause UI clicks stay outside capture")
	game_state.set_paused(false)
	pointer._sync_capture_state()
	_expect(pointer.capture_required, "Resumed desktop gameplay requests recapture if the pointer is visible")
	var ammo := player.weapons[0].ammo
	_click_button()
	_expect(gui_presses == 2 and capture_requests == 1 and player.weapons[0].ammo == ammo, "Gameplay recapture consumes the click without firing or pressing GUI")

	button.queue_free()
	player.queue_free()
	await process_frame
	for failure in failures:
		push_error(failure)
	print("POINTER CAPTURE PHASE: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)


func _click_button() -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(70, 43)
	root.push_input(motion, true)
	for is_pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = motion.position
		click.pressed = is_pressed
		root.push_input(click, true)


func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
