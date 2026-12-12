extends SceneTree
## Headless layout and native input regression. All temporary settings stay in
## memory. The script neither starts a run nor writes a checkpoint.

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings := root.get_node("SettingsManager")
	settings.set_value(&"accessibility", &"text_scale", 1.5, false)
	settings.set_value(&"accessibility", &"reduced_motion", true, false)
	for width in [480, 640, 860]:
		root.size = Vector2i(width, 360)
		root.content_scale_size = root.size
		await _opening()
		await _clubhouse()
		await _missions()
		await _options()
	root.get_node("SceneRouter").call("_stop_theme")
	await _frames(8)
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("BLUE HOUR FRONT TESTS: PASS")
	quit(int(not _failures.is_empty()))


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_failures.append("%s at logical size %s" % [message, root.content_scale_size])


func _scene(id: String) -> Control:
	var instance := (load("res://scenes/menus/%s.tscn" % id) as PackedScene).instantiate() as Control
	if id == "title_screen":
		instance.set("play_intro_audio", false)
		instance.set("runtime_warmup_enabled", false)
	elif id == "level_select":
		instance.set("threaded_warmup_enabled", false)
	root.add_child(instance)
	current_scene = instance
	return instance


func _inside(screen: Control, child: Control) -> void:
	_expect(screen.get_global_rect().grow(.5).encloses(child.get_global_rect()), "%s must fit in %s" % [child.name, screen.name])


func _tap(target: Control) -> void:
	var center := root.get_final_transform() * target.get_global_rect().get_center()
	for state in [true, false]:
		var event := InputEventScreenTouch.new()
		event.pressed = state
		event.index = 0
		event.position = center
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _frames(2)


func _opening() -> void:
	var title := _scene("title_screen")
	for i in 40:
		if title.can_accept_input():
			break
		await process_frame
	_expect(title.can_accept_input(), "Warm title must become ready")
	_inside(title, title.get_node("%Prompt"))
	await _tap(title.get_node("%Prompt"))
	await _frames(3)
	if current_scene == null or current_scene.name != "MainMenu":
		_expect(false, "A tap at the title prompt must show the main menu")
	else:
		var resume := current_scene.get_node("%ContinueButton") as Button
		var preferred := current_scene.get_node("%NewGameButton") as Button if resume.disabled else resume
		_expect(preferred.has_focus(), "Stationary pointer after a title tap must preserve Play or Continue focus")
		_expect(not current_scene.get_node("Backdrop/Rain").is_processing(), "Reduced motion must stop opening rain")
		for button in current_scene.find_children("*", "Button", true, false):
			_inside(current_scene, button)
	if current_scene != null:
		current_scene.queue_free()
	await _frames(2)


func _clubhouse() -> void:
	var hub := _scene("doghouse_hub")
	await _frames(3)
	var launch := hub.find_child("OpenMissionMap", true, false) as Button
	_inside(hub, launch)
	_expect(launch.has_focus(), "Map must be directly reachable on the first activation")
	_expect(not hub.get_node("%Scroll").get_v_scroll_bar().visible, "Map ledger and Play must fit together")
	for button in hub.get_node("%Stations").get_children():
		button.pressed.emit()
		await _frames(2)
		_expect(button.button_pressed, "Station selection must remain explicit")
		_expect(button.has_node(button.focus_neighbor_right), "All stations must link to their content")
		for item in hub.get_node("%Content").get_children():
			if item is Label:
				_expect(not item.text.contains("COMING SOON"), "An inactive collection must not suggest a locked mission")
	hub.queue_free()
	await _frames(2)


func _missions() -> void:
	var screen := _scene("level_select")
	await _frames(3)
	var start := screen.get_node("%PlayButton") as Button
	var cards := screen.get_node("%CardRow").get_children()
	var scene_art: Array[Texture2D] = []
	var previous: int = screen.get("_selected")
	for index in cards.size():
		var card := cards[index] as Button
		_inside(screen, card)
		card.grab_focus()
		_expect(screen.get("_selected") == previous, "Card focus cannot change a confirmed choice")
		await _tap(card)
		_expect(screen.get("_selected") == index and card.button_pressed, "Tap must select exactly the inspected card")
		_expect(not screen.get("_launching"), "Only Start may launch")
		var image: Texture2D = screen.get_node("%Preview").texture
		_expect(image != null and not scene_art.has(image), "Each illustrated mission needs distinct art")
		scene_art.append(image)
		var scene_layer := screen.get_node("%Preview/MovingScenery")
		_expect(not scene_layer.is_processing(), "Reduced motion must keep the scene still")
		_expect(not screen.get_node("%Preview/Rain").is_processing(), "Reduced motion must stop selector rain")
		var focus_target := card.get_node(card.focus_neighbor_bottom) as Button
		_expect(focus_target.button_pressed, "Down must return to the selected difficulty")
		_expect(focus_target.get_node(focus_target.focus_neighbor_top) == card, "Up must return to the selected mission")
		_inside(screen, start)
		previous = index
	screen.queue_free()
	await _frames(2)


func _options() -> void:
	var options := _scene("options_menu")
	var controls := options.get_node("Panel/VBox/Scroll/Grid").get_children()
	var exposed: Array[Control] = []
	for tab in options.get_node("Categories").get_children():
		tab.pressed.emit()
		await _frames(3)
		_expect(tab.button_pressed, "Option category must remain selected")
		for item in controls:
			if item is Label or not item.visible:
				continue
			_expect(not exposed.has(item), "A setting belongs to exactly one category")
			_expect(item.get_node(item.focus_neighbor_left) == tab, "Left must reach the active category")
			exposed.append(item)
			_expect(item.get_global_rect().end.x <= options.size.x, "Settings cannot clip at the viewport edge")
	_expect(exposed.size() * 2 == controls.size(), "Every setting must be visible in a category")
	options.queue_free()
	await _frames(2)
