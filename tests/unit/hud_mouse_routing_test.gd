extends SceneTree

const HUD_SCENE := preload("res://scenes/ui/hud.tscn")


class InputSink extends Node:
	var presses := 0

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed():
			presses += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	var sink := InputSink.new()
	viewport.add_child(sink)
	var hud := HUD_SCENE.instantiate() as GameHUD
	viewport.add_child(hud)
	hud.set_boss_state("COMPLIANCE WALKER", &"charge", 0.5)
	hud.set_pointer_capture_required(true)
	await process_frame
	await process_frame

	var failures := PackedStringArray()
	var manager := root.get_node("InputManager")
	var emulated := InputEventMouseButton.new()
	emulated.button_index = MOUSE_BUTTON_LEFT
	emulated.pressed = true
	emulated.device = InputEvent.DEVICE_ID_EMULATION
	if PlayerInputAdapter.event_action(manager, emulated) != &"":
		failures.append("Menu and stick touches must never become a gameplay mouse shot")
	emulated.device = 0
	if PlayerInputAdapter.event_action(manager, emulated) != &"fire_primary":
		failures.append("A physical primary mouse press must still shoot")
	var touch_fire := InputEventAction.new()
	touch_fire.action = &"fire_primary"
	touch_fire.pressed = true
	if PlayerInputAdapter.event_action(manager, touch_fire) != &"fire_primary":
		failures.append("A named touch Fire action must still shoot")
	var anchors := {
		"launch coordinates": Vector2(594, 348.5),
		"opposite edge": Vector2(24, 348.5),
		"aim prompt": Vector2(320, 175),
		"portrait": _center(hud, "Root/BottomBar/CobiePortrait"),
		"boss panel": _center(hud, "Root/BossPanel"),
		"boss health": _center(hud, "Root/BossPanel/BossHealthBar"),
	}
	for anchor: String in anchors:
		var previous := sink.presses
		_click(viewport, anchors[anchor])
		if sink.presses != previous + 1:
			failures.append("HUD blocked gameplay click at %s" % anchor)

	# A GUI control above the HUD still gets priority over unhandled gameplay.
	var menu := Button.new()
	menu.text = "Resume"
	menu.position = Vector2(272, 155)
	menu.size = Vector2(96, 40)
	var menu_presses: Array[bool] = []
	menu.pressed.connect(func() -> void: menu_presses.append(true))
	hud.add_child(menu)
	var previous := sink.presses
	_click(viewport, Vector2(320, 175))
	if menu_presses.size() != 1 or sink.presses != previous:
		failures.append("Interactive overlay must consume its own click")

	viewport.queue_free()
	await process_frame
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("HUD MOUSE ROUTING TEST: PASS")
	quit(int(not failures.is_empty()))


func _center(hud: GameHUD, path: NodePath) -> Vector2:
	return (hud.get_node(path) as Control).get_global_rect().get_center()


func _click(viewport: Viewport, pos: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	viewport.push_input(move, true)
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.position = pos
	button.global_position = pos
	button.pressed = true
	viewport.push_input(button, true)
	button.pressed = false
	viewport.push_input(button, true)
