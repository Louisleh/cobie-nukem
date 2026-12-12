class_name InputDiagnosticsScreen
extends Control

signal back_requested

const Art := preload("res://scripts/ui/cascades.gd")
var _tabs: Array[Button] = []
var _sections: Array[VBoxContainer] = []
var _sample_in := 0.0
const ManagerScript = preload("res://scripts/input/input_manager_service.gd")
const ProfileScript = preload("res://scripts/input/input_profile.gd")
const PROFILES := [
	"res://resources/input_profiles/keyboard_mouse.tres",
	"res://resources/input_profiles/classic_1996.tres",
	"res://resources/input_profiles/hybrid.tres",
	"res://resources/input_profiles/generic_gamepad.tres",
]

var manager: InputManagerService
var owns_manager := false
var device_picker: OptionButton
var profile_picker: OptionButton
var axis_picker: OptionButton
var dead_zone: HSlider
var sensitivity: HSlider
var curve: HSlider
var inverted: CheckBox
var live_display: RichTextLabel
var action_display: RichTextLabel
var status: Label
var updating := false
var action_buttons: Dictionary = {}

func _ready() -> void:
	modulate.a = 0.0
	manager = get_node_or_null("/root/InputManager") as InputManagerService
	if manager == null:
		manager = ManagerScript.new()
		add_child(manager)
		owns_manager = true
	build_ui()
	manager.device_connected.connect(func(_a, _b, _c): refresh_devices())
	manager.device_disconnected.connect(func(_a): refresh_devices())
	manager.binding_captured.connect(binding_captured)
	manager.binding_capture_cancelled.connect(func(): status.text = "Remap cancelled."; refresh_action_labels())
	load_profiles()
	refresh_devices()
	refresh_axis_editor()
	refresh_action_labels()
	_reveal_after_layout()

func _reveal_after_layout() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	modulate.a = 1.0

func _process(delta: float) -> void:
	if _sections.size() < 3 or not _sections[2].visible:
		return
	_sample_in -= delta
	if _sample_in <= 0.:
		_sample_in = 1. / 30.
		_refresh_live()

func _refresh_live() -> void:
	if manager == null or live_display == null:
		return
	var snapshot := manager.diagnostic_snapshot()
	var lines := PackedStringArray(["[color=#76f4d6][b]DEVICE ACTIVITY[/b][/color]"])
	if snapshot.devices.is_empty():
		lines.append("[b]No stick detected.[/b]\n\nKeyboard and mouse are available.")
	for device in snapshot.devices:
		lines.append("[b]Device %d: %s[/b]\nGUID: %s" % [device.index, str(device.name).replace("[","[lb]"), device.guid])
		if int(device.index) == manager.active_device_id:
			for axis in range(device.axes.size()):
				lines.append("%02d   %+.3f   →   %+.3f" % [axis, device.axes[axis], device.processed_axes[axis]])
			var pressed := PackedStringArray()
			for button in range(device.buttons.size()):
				if device.buttons[button]: pressed.append(str(button))
			lines.append("Buttons pressed: " + (", ".join(pressed) if not pressed.is_empty() else "none"))
	live_display.text = "\n".join(lines)
	var actions := PackedStringArray(["[color=#76f4d6][b]LIVE ACTIONS[/b][/color]"])
	for action in ProfileScript.UNIVERSAL_ACTIONS:
		var live := float(snapshot.actions.get(String(action), 0.0))
		var text := "%.1f    %s" % [live, _short_action_name(action)]
		actions.append("[color=#ffca32]%s[/color]" % text if live > .01 else text)
	action_display.text = "\n".join(actions)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if manager.is_capturing_binding():
			manager.cancel_binding_capture()
		else:
			_request_back()

func build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Art.INK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	Art.backdrop(bg, Art.PARK)
	Art.veil(bg, [0., .33, 1.], [Color("07132a96"), Color("07132aea"), Color("07132afa")])
	Art.rain(bg, true)

	var root := VBoxContainer.new()
	root.name = "Station"
	root.add_theme_constant_override("separation", 7)
	add_child(root)
	_place(root)
	resized.connect(_place.bind(root))
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	root.add_child(header)
	var title := Label.new()
	title.text = "INPUT SETUP"
	title.custom_minimum_size.x = 103
	Art.letter(title, 21, Art.IVORY)
	header.add_child(title)
	profile_picker = picker(header, "PROFILE")
	profile_picker.item_selected.connect(profile_selected)
	device_picker = picker(header, "DEVICE")
	device_picker.item_selected.connect(device_selected)
	var back := button(header, "BACK", _request_back)
	back.custom_minimum_size.x = 61
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	Art.decorate(back, Art.Treatment.BACK, Art.Icon.BACK, 12)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 115
	left.add_theme_constant_override("separation", 4)
	columns.add_child(left)
	var labels := ["BINDINGS","CALIBRATION","LIVE TEST"]
	var icons := [Art.Icon.INPUT,Art.Icon.OPTIONS,Art.Icon.PLAY]
	var group := ButtonGroup.new()
	for i in labels.size():
		var tab := button(left, labels[i], _change_view.bind(i))
		tab.toggle_mode = true
		tab.button_group = group
		tab.custom_minimum_size.y = 28
		Art.decorate(tab, Art.Treatment.STATION, icons[i], 12)
		_tabs.append(tab)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(spacer)
	Art.decorate(button(left, "EXPORT REPORT", export_report),Art.Treatment.GEAR,Art.Icon.NONE,11)
	Art.decorate(button(left, "RESET DEFAULTS", _reset_profile),Art.Treatment.GEAR,Art.Icon.NONE,11)
	Art.decorate(button(left, "SAVE PROFILE", save_profile),Art.Treatment.ACTION,Art.Icon.NONE,12)
	var scroll := ScrollContainer.new()
	scroll.name = "WorkArea"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	Art.scroll_theme(scroll)
	columns.add_child(scroll)
	for name_text in labels:
		var page := VBoxContainer.new()
		page.name = name_text
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation",5)
		scroll.add_child(page)
		_sections.append(page)
	_binding_page(_sections[0])
	_calibration_page(_sections[1])
	var monitors := HBoxContainer.new()
	monitors.add_theme_constant_override("separation",8)
	monitors.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sections[2].add_child(monitors)
	live_display = panel(monitors)
	action_display = panel(monitors)
	status = Label.new()
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status.clip_text = true
	Art.letter(status, 10, Art.GOLD, false)
	root.add_child(status)
	_change_view(0)
	_tabs[0].grab_focus()

func _place(section: Control) -> void:
	var safe := Art.safe_bounds(self)
	var w := minf(658., safe.size.x-25)
	Art.place(section, safe.get_center().x-w*.5, safe.position.y+9, w, safe.size.y-17)

func _binding_page(page: VBoxContainer) -> void:
	var bindings := GridContainer.new()
	bindings.columns = 2
	bindings.add_theme_constant_override("v_separation",3)
	bindings.add_theme_constant_override("h_separation",5)
	page.add_child(bindings)
	for action in ProfileScript.UNIVERSAL_ACTIONS:
		var target := button(bindings,"",_listen.bind(action))
		target.name = String(action)
		target.custom_minimum_size.y = 23
		target.alignment = HORIZONTAL_ALIGNMENT_LEFT
		target.clip_text = true
		Art.letter(target,11)
		_trim(target)
		var keycap := Label.new()
		keycap.name = "Keycap"
		keycap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		keycap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		keycap.clip_text = true
		Art.letter(keycap,10,Art.MINT)
		target.add_child(keycap)
		keycap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		keycap.anchor_left = .59
		keycap.offset_right = -7
		action_buttons[action] = target

func _listen(action: StringName) -> void:
	manager.begin_binding_capture(action)
	status.text = "Press a key or button for %s. Esc cancels." % _short_action_name(action)
	action_buttons[action].get_node("Keycap").text = "PRESS…"

func _calibration_page(edit: VBoxContainer) -> void:
	axis_picker = picker(edit, "SELECT AXIS")
	for axis in range(ManagerScript.MAX_DIAGNOSTIC_AXES):
		axis_picker.add_item("AXIS %d" % axis, axis)
	axis_picker.item_selected.connect(func(_i): refresh_axis_editor())
	var calibration := HBoxContainer.new()
	edit.add_child(calibration)
	button(calibration, "CALIBRATE REST", func(): manager.start_rest_calibration(); status.text = "Release the stick for one second.")
	button(calibration, "START RANGE", func(): manager.start_range_calibration(); status.text = "Move all axes fully, then choose Finish range.")
	button(calibration, "FINISH RANGE", func(): manager.finish_range_calibration(); refresh_axis_editor(); status.text = "Range recorded.")
	dead_zone = slider(edit, "DEAD ZONE", 0.0, 0.5, func(v): if not updating: manager.set_axis_dead_zone(selected_axis(), v))
	sensitivity = slider(edit, "SENSITIVITY", 0.1, 3.0, func(v): if not updating: manager.set_axis_sensitivity(selected_axis(), v))
	curve = slider(edit, "RESPONSE CURVE", 0.1, 3.0, func(v): if not updating: manager.set_axis_curve(selected_axis(), v))
	inverted = CheckBox.new()
	inverted.text = "INVERT SELECTED AXIS"
	Art.letter(inverted,12,Art.IVORY)
	inverted.toggled.connect(func(v): if not updating: manager.set_axis_inverted(selected_axis(), v))
	edit.add_child(inverted)
	var note := Label.new()
	note.text = "A curve of 1 is linear. Higher values soften movement near the centre."
	Art.letter(note,9,Art.MIST,false)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	edit.add_child(note)

func _change_view(index: int) -> void:
	for k in _sections.size():
		_sections[k].visible = k == index
		_tabs[k].set_pressed_no_signal(k == index)
	var host := _sections[0].get_parent() as ScrollContainer
	host.scroll_vertical = 0
	status.text = [
		"Select an action, then press a key or button. Esc goes back.",
		"Choose an axis to adjust its response. Native Mac works best for flight sticks.",
		"Move a stick or press a key. Joystick support in browsers is experimental.",
	][index]
	if index == 2:
		_refresh_live()

func _trim(target: Button) -> void:
	for state in ["normal","hover","pressed","hover_pressed"]:
		var box := Art.flat(Color("17354d") if state=="normal" else Color("295468"))
		box.content_margin_left = 7
		box.content_margin_right = 7
		target.add_theme_stylebox_override(state,box)
	var line := Art.flat(Color.TRANSPARENT,Art.GOLD)
	line.set_border_width_all(1)
	target.add_theme_stylebox_override("focus",line)
	target.add_theme_color_override("font_focus_color",Art.GOLD)
	target.add_theme_color_override("font_hover_color",Art.GOLD)
	target.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _request_back() -> void:
	back_requested.emit()
	if owns_manager:
		get_tree().quit()
	elif get_node_or_null("/root/SceneRouter"):
		get_node("/root/SceneRouter").go_to("res://scenes/menus/main_menu.tscn")

func load_profiles(prefer_saved := false) -> void:
	profile_picker.clear()
	for path in PROFILES:
		var profile := load(path) as InputProfile
		if profile:
			profile_picker.add_item(_profile_picker_name(profile))
			profile_picker.set_item_metadata(profile_picker.item_count - 1, path)
			if manager.active_profile and profile.profile_id == manager.active_profile.profile_id:
				profile_picker.select(profile_picker.item_count-1)
	for saved in manager.list_saved_profiles():
		profile_picker.add_item("Saved: " + saved)
		profile_picker.set_item_metadata(profile_picker.item_count - 1, "user:" + saved)
		if prefer_saved and saved == manager.active_profile.profile_id + ".json":
			profile_picker.select(profile_picker.item_count-1)

func refresh_devices() -> void:
	device_picker.clear()
	device_picker.add_item("KB / MOUSE")
	var selection := 0
	for id in Input.get_connected_joypads():
		device_picker.add_item("%d: %s" % [id, Input.get_joy_name(id)])
		device_picker.set_item_metadata(device_picker.item_count-1,id)
		if id == manager.active_device_id: selection = device_picker.item_count - 1
	device_picker.select(selection)

func refresh_axis_editor() -> void:
	if axis_picker == null or manager.active_profile == null: return
	updating = true
	var config := manager.active_profile.axis_config(selected_axis())
	dead_zone.value = config.dead_zone
	sensitivity.value = config.sensitivity
	curve.value = config.curve
	inverted.button_pressed = config.invert
	updating = false

func profile_selected(index: int) -> void:
	var source := str(profile_picker.get_item_metadata(index))
	var error := manager.load_saved_profile(source.trim_prefix("user:")) if source.begins_with("user:") else manager.load_profile(source)
	status.text = "Profile loaded." if error == OK else "Profile load failed: %d" % error
	refresh_axis_editor()
	refresh_action_labels()

func device_selected(index: int) -> void:
	manager.select_device(-1 if index == 0 else int(device_picker.get_item_metadata(index)))

func binding_captured(action: StringName, binding: Dictionary, conflicts: Array[StringName]) -> void:
	status.text = "%s remapped%s" % [action, " (conflicts: %s)" % ", ".join(conflicts) if not conflicts.is_empty() else ""]
	refresh_action_labels()

func save_profile() -> void:
	var error := manager.save_active_profile()
	status.text = "Profile saved on this device." if error == OK else "Save failed: %d" % error
	if error == OK: load_profiles(true)

func export_report() -> void:
	var error := manager.export_diagnostic_report()
	status.text = "Report: user://input_diagnostics.txt" if error == OK else "Export failed: %d" % error

func selected_axis() -> int:
	return axis_picker.get_item_id(axis_picker.selected)

func _reset_profile() -> void:
	manager.active_profile.reset_to_defaults()
	status.text = "Default bindings and response restored."
	refresh_axis_editor()
	refresh_action_labels()

func refresh_action_labels() -> void:
	for action in action_buttons:
		var target := action_buttons[action] as Button
		target.text = _short_action_name(action)
		target.get_node("Keycap").text = binding_label(action)
		target.tooltip_text = target.text + "     /     " + binding_label(action)
		target.accessibility_name = target.tooltip_text

func binding_label(action: StringName) -> String:
	if manager != null and manager.active_profile != null:
		var custom := manager.active_profile.bindings_for(action)
		if not custom.is_empty():
			return _binding_text(custom[0])
	if InputMap.has_action(action):
		var events := InputMap.action_get_events(action)
		if not events.is_empty():
			var event := events[0]
			if event is InputEventKey:
				return OS.get_keycode_string(event.physical_keycode if event.physical_keycode != 0 else event.keycode).to_upper()
			if event is InputEventMouseButton:
				return _mouse_button_text(event.button_index)
	if String(action).begins_with("look_"):
		return "MOUSE"
	return "UNBOUND"

func _binding_text(binding: Dictionary) -> String:
	match str(binding.get("type", "")):
		"key": return OS.get_keycode_string(int(binding.get("index", 0))).to_upper()
		"mouse_button": return _mouse_button_text(int(binding.get("index", 0)))
		"button": return "BTN %d" % int(binding.get("index", 0))
		"axis": return "AXIS %d%s" % [int(binding.get("index", 0)), "+" if float(binding.get("direction", 1.0)) > 0 else "−"]
	return "UNBOUND"

func _mouse_button_text(index: int) -> String:
	match index:
		MOUSE_BUTTON_LEFT: return "LMB"
		MOUSE_BUTTON_RIGHT: return "RMB"
		MOUSE_BUTTON_MIDDLE: return "MMB"
		MOUSE_BUTTON_WHEEL_UP: return "WHEEL ↑"
		MOUSE_BUTTON_WHEEL_DOWN: return "WHEEL ↓"
	return "MOUSE %d" % index

func _short_action_name(action: StringName) -> String:
	return String(action).replace("_", " ").to_upper()

func _profile_picker_name(profile: InputProfile) -> String:
	match profile.preset:
		"keyboard_mouse": return "KB + MOUSE"
		"classic_1996": return "FLIGHT STICK: CLASSIC"
		"hybrid": return "STICK + KB: HYBRID"
		"generic_gamepad": return "GAMEPAD"
	return profile.display_name

func picker(parent: Control, text: String) -> OptionButton:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",2)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	var label := Label.new()
	label.text = text
	Art.letter(label,10,Art.MINT)
	box.add_child(label)
	var result := OptionButton.new()
	result.accessibility_name = text
	result.fit_to_longest_item = false
	result.clip_text = true
	result.custom_minimum_size.y = 23
	Art.letter(result,11)
	_trim(result)
	result.get_popup().add_theme_font_size_override("font_size",11)
	result.get_popup().add_theme_constant_override("v_separation",10)
	box.add_child(result)
	return result

func slider(parent: Control, text: String, min_value: float, max_value: float, callback: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 26
	parent.add_child(row)
	var label := Label.new()
	label.custom_minimum_size.x = 97
	label.text = text
	Art.letter(label,11)
	row.add_child(label)
	var result := HSlider.new()
	result.accessibility_name = text
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.min_value = min_value
	result.max_value = max_value
	result.step = 0.01
	result.value_changed.connect(callback)
	result.add_theme_stylebox_override("grabber_area",Art.flat(Art.MINT))
	result.add_theme_stylebox_override("grabber_area_highlight",Art.flat(Art.GOLD))
	row.add_child(result)
	var reading := Label.new()
	reading.custom_minimum_size.x = 34
	reading.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	reading.text = "%.2f" % result.value
	Art.letter(reading,13,Art.MINT)
	row.add_child(reading)
	result.value_changed.connect(func(v): reading.text = "%.2f" % v)
	return result

func panel(parent: Control) -> RichTextLabel:
	var result := RichTextLabel.new()
	result.bbcode_enabled = true
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.add_theme_font_size_override("normal_font_size",9)
	result.add_theme_font_size_override("bold_font_size",10)
	result.add_theme_color_override("default_color",Art.IVORY)
	var box := Art.flat(Color("112a42"))
	box.set_content_margin_all(6)
	result.add_theme_stylebox_override("normal", box)
	parent.add_child(result)
	return result

func button(parent: Control, text: String, callback: Callable) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size.y = 26
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Art.letter(result,11)
	_trim(result)
	result.pressed.connect(callback)
	parent.add_child(result)
	return result
