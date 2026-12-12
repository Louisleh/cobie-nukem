extends SceneTree
## Exercise the actual picker, keyboard capture, cancel and live readouts.
var issues: Array[String] = []
var escaped := false


func _initialize() -> void:
	_run.call_deferred()


func _key(key: Key) -> void:
	for pressed in [true,false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.keycode = key
		e.pressed = pressed
		Input.parse_input_event(e)
		await process_frame


func _run() -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		push_error("Use an isolated test save root for input diagnostics.")
		quit(1)
		return
	var ui := preload("res://scenes/debug/input_diagnostics.tscn").instantiate() as InputDiagnosticsScreen
	root.add_child(ui)
	ui.back_requested.connect(func(): escaped = true)
	root.content_scale_size = Vector2i(480,360)
	for i in 4:
		await process_frame
	_expect(ui.action_buttons.size()==InputProfile.UNIVERSAL_ACTIONS.size(),"All mappings offered")
	var jump := ui.action_buttons[&"jump"] as Button
	var before := ui.binding_label(&"jump")
	jump.grab_focus()
	jump.pressed.emit()
	await _key(KEY_ESCAPE)
	_expect(is_instance_valid(ui) and not escaped,"Cancel stays in Input Setup")
	if escaped or not is_instance_valid(ui):
		_finish()
		return
	_expect(not ui.manager.is_capturing_binding() and ui.binding_label(&"jump")==before,"Cancel preserves key")
	jump.pressed.emit()
	await _key(KEY_ENTER)
	_expect(not ui.manager.is_capturing_binding(),"Captured Enter does not immediately rebind")
	_expect(ui.binding_label(&"jump")=="ENTER","Enter captured")
	ui.device_selected(0)
	_expect(ui.manager.active_device_id==-1,"Keyboard and mouse have no joystick index")
	ui.profile_picker.select(3)
	ui.profile_selected(3)
	_expect(ui.binding_label(&"reload")=="Y" and ui.binding_label(&"pause")=="START","Show named gamepad buttons")
	_expect(ui.binding_label(&"fire_primary")=="RT" and ui.binding_label(&"fire_secondary")=="LT","Show distinct triggers")
	_expect(ui.binding_label(&"look_up")=="RS UP","Right stick direction")
	var hud := preload("res://scenes/ui/hud.tscn").instantiate() as GameHUD
	root.add_child(hud)
	hud._touch_layout = false
	hud._on_interaction_available("Claim")
	hud._reload_available = true
	hud._update_reload_hint()
	_expect(hud.interaction_label.text == "[X] CLAIM" and hud.reload_hint.text == "[Y] RELOAD","Gamepad prompts follow the selected profile")
	ui.manager.active_profile.set_binding(&"use", {"type":"key", "index":KEY_F})
	hud._on_interaction_available("Claim")
	_expect(hud.interaction_label.text == "[F] CLAIM","Rebound controls reach the HUD")
	hud.queue_free()
	ui.profile_picker.select(0)
	ui.profile_selected(0)
	_expect(ui.manager.active_profile.preset=="keyboard_mouse","Profile picker changes preset")
	for k in 3:
		ui._tabs[k].grab_focus()
		ui._tabs[k].pressed.emit()
		for i in 4:
			await process_frame
		for n in 3:
			_expect(ui._sections[n].is_visible_in_tree()==(k==n),"One active page")
		_expect(ui.status.get_global_rect().end.y <= root.get_visible_rect().end.y+1.,"Status fits")
	_expect(ui.live_display.text.contains("DEVICE ACTIVITY") and ui.action_display.text.contains("JUMP"),"Live values visible")
	ui.queue_free()
	await process_frame
	_finish()


func _expect(ok: bool, label: String) -> void:
	if not ok:
		issues.append(label)


func _finish() -> void:
	for issue in issues:
		push_error(issue)
	if issues.is_empty():
		print("INPUT SETUP: PASS")
	quit(0 if issues.is_empty() else 1)
