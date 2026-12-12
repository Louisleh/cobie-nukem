class_name MobileControls
extends Control

signal layout_settings_changed

@export var force_visible := false

var player: CobiePlayer
var _move_finger := -1
var _look_finger := -1
var _move_value := Vector2.ZERO
var _look_value := Vector2.ZERO
var _button_fingers: Dictionary = {}
var _touch_enabled := false
var control_opacity := 0.75
var left_handed := false
var stick_size := &"medium"
var stick_position := &"standard"

var _onboarding_remaining := 5.0
const ONBOARDING_LINES := ["LEFT STICK MOVES  •  RIGHT STICK AIMS", "TAP A BUTTON TO ACT"]

const DESIGN_SIZE := Vector2(320, 180)
# Logical design-space boundary shared with the gameplay HUD.
const STATUS_BAR_START_Y := 161.0
const RELOAD_LABEL := "RELOAD"
const BASE_STICK_RADIUS := 25.0
const STICK_DEAD_ZONE := 0.04
const STICK_KNOB_TRAVEL := 0.68
const STICK_KNOB_SIZE := 0.38
const ACTION_ICON_SCALE := 1.08
const STICK_SIZE_SCALE := {&"small": 0.85, &"medium": 1.0, &"large": 1.18}
const STICK_CENTERS := {
	&"compact": [Vector2(42, 131), Vector2(215, 131)],
	&"standard": [Vector2(48, 131), Vector2(220, 131)],
	&"wide": [Vector2(42, 131), Vector2(228, 131)],
}
const ACTION_ICONS := {
	&"fire_primary": preload("res://assets/ui/touch/fire.svg"),
	&"fire_secondary": preload("res://assets/ui/touch/alt.svg"),
	&"use": preload("res://assets/ui/touch/use.svg"),
	&"jump": preload("res://assets/ui/touch/jump.svg"),
	&"reload": preload("res://assets/ui/touch/reload.svg"),
	&"weapon_previous": preload("res://assets/ui/touch/previous.svg"),
	&"weapon_next": preload("res://assets/ui/touch/next.svg"),
	&"pause": preload("res://assets/ui/touch/menu.svg"),
}
const BUTTONS := {
	&"fire_primary": {"center": Vector2(292, 108), "radius": 20.0, "label": "FIRE"},
	&"fire_secondary": {"center": Vector2(292, 149), "radius": 11.0, "label": "ALT"},
	&"use": {"center": Vector2(255, 90), "radius": 12.0, "label": "USE"},
	&"jump": {"center": Vector2(291, 66), "radius": 13.0, "label": "JUMP"},
	&"reload": {"center": Vector2(259, 61), "radius": 11.0, "label": RELOAD_LABEL},
	&"weapon_previous": {"center": Vector2(274, 35), "radius": 10.0, "label": "<"},
	&"weapon_next": {"center": Vector2(303, 35), "radius": 10.0, "label": ">"},
	&"pause": {"center": Vector2(304, 13), "radius": 10.0, "label": "MENU"},
}

func _ready() -> void:
	add_to_group(&"mobile_controls")
	set_process_input(true)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_enabled = force_visible or touchscreen_expected()
	visible = _touch_enabled
	_load_settings()
	queue_redraw()

func _load_settings() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings == null or not settings.has_method("get_value"): return
	control_opacity = clampf(float(settings.get_value(&"gameplay", &"control_opacity", 0.75)), 0.25, 1.0)
	left_handed = bool(settings.get_value(&"gameplay", &"left_handed_touch", false))
	stick_size = _validated_choice(settings.get_value(&"gameplay", &"touch_stick_size", "medium"), STICK_SIZE_SCALE, &"medium")
	stick_position = _validated_choice(settings.get_value(&"gameplay", &"touch_stick_position", "standard"), STICK_CENTERS, &"standard")
	if settings.has_signal("setting_changed"): settings.setting_changed.connect(_on_setting_changed)

func _validated_choice(value: Variant, choices: Dictionary, fallback: StringName) -> StringName:
	var choice := StringName(String(value).to_lower())
	return choice if choices.has(choice) else fallback

func _on_setting_changed(section: StringName, key: StringName, value: Variant) -> void:
	if section != &"gameplay": return
	match key:
		&"control_opacity": control_opacity = clampf(float(value), 0.25, 1.0)
		&"left_handed_touch": left_handed = bool(value); release_all()
		&"touch_stick_size": stick_size = _validated_choice(value, STICK_SIZE_SCALE, &"medium"); release_all()
		&"touch_stick_position": stick_position = _validated_choice(value, STICK_CENTERS, &"standard"); release_all()
	queue_redraw()
	layout_settings_changed.emit()

func bind_player(value: CobiePlayer) -> void: player = value
func is_touch_enabled() -> bool: return _touch_enabled

static func touchscreen_expected() -> bool:
	if DisplayServer.is_touchscreen_available() or OS.has_feature("web_ios") or OS.has_feature("web_android"): return true
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("location.search.includes('touch=1') || ('ontouchstart' in window) || (navigator.maxTouchPoints > 0)", true))
	return false

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		release_all()
		queue_redraw()
	if what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_APPLICATION_FOCUS_OUT: release_all()

func _process(delta: float) -> void:
	if _onboarding_remaining <= 0.0 or not _touch_enabled:
		return
	_onboarding_remaining = maxf(0.0, _onboarding_remaining - delta)
	if _onboarding_remaining <= 1.0:
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible or player == null or player.is_dead or _portrait_viewport(): return
	if event is InputEventScreenTouch: _handle_touch(event)
	elif event is InputEventScreenDrag: _handle_drag(event)

func _handle_touch(event: InputEventScreenTouch) -> void:
	var position := _to_design(event.position)
	if event.pressed:
		_onboarding_remaining = minf(_onboarding_remaining, 1.0)
		if position.y >= STATUS_BAR_START_Y:
			return
		var action := _button_at(position)
		if action != &"":
			_button_fingers[event.index] = action
			_emit_action(action, true)
		elif _stick_at(position) == &"move" and _move_finger < 0:
			_move_finger = event.index; _update_stick(&"move", position)
		elif _stick_at(position) == &"look" and _look_finger < 0:
			_look_finger = event.index; _update_stick(&"look", position)
		else: return
	else:
		if _button_fingers.has(event.index):
			_emit_action(_button_fingers[event.index], false)
			_button_fingers.erase(event.index)
		if event.index == _move_finger:
			_move_finger = -1; _move_value = Vector2.ZERO; player.set_touch_move(Vector2.ZERO)
		if event.index == _look_finger:
			_look_finger = -1; _look_value = Vector2.ZERO; player.set_touch_look(Vector2.ZERO)
	queue_redraw()
	get_viewport().set_input_as_handled()

func _handle_drag(event: InputEventScreenDrag) -> void:
	if event.index == _move_finger: _update_stick(&"move", _to_design(event.position))
	elif event.index == _look_finger: _update_stick(&"look", _to_design(event.position))
	else: return
	get_viewport().set_input_as_handled()

func release_all() -> void:
	for action in _button_fingers.values(): _emit_action(action, false)
	_button_fingers.clear(); _move_finger = -1; _look_finger = -1
	_move_value = Vector2.ZERO; _look_value = Vector2.ZERO
	if player != null: player.clear_touch_input()
	queue_redraw()

func _emit_action(action: StringName, pressed: bool) -> void:
	var input_event := InputEventAction.new(); input_event.action = action; input_event.pressed = pressed
	Input.parse_input_event(input_event)

func _stick_centers() -> Array: return STICK_CENTERS.get(stick_position, STICK_CENTERS[&"standard"])
func _stick_radius() -> float: return BASE_STICK_RADIUS * float(STICK_SIZE_SCALE.get(stick_size, 1.0))

func _stick_at(position: Vector2) -> StringName:
	var centers := _stick_centers(); var capture_radius := _stick_radius() * 1.35
	if position.distance_to(centers[0]) <= capture_radius: return &"move"
	if position.distance_to(centers[1]) <= capture_radius: return &"look"
	return &""

func _update_stick(kind: StringName, position: Vector2) -> void:
	var center: Vector2 = _stick_centers()[0 if kind == &"move" else 1]
	var raw := (position - center) / _stick_radius()
	if raw.length() > 1.0: raw = raw.normalized()
	var value := _apply_dead_zone(raw)
	if kind == &"move": _move_value = value; player.set_touch_move(value)
	else: _look_value = value; player.set_touch_look(value)
	queue_redraw()

static func _apply_dead_zone(value: Vector2) -> Vector2:
	var magnitude := value.length()
	if magnitude <= STICK_DEAD_ZONE: return Vector2.ZERO
	var scaled := clampf((magnitude - STICK_DEAD_ZONE) / (1.0 - STICK_DEAD_ZONE), 0.0, 1.0)
	return value.normalized() * scaled

func _button_at(position: Vector2) -> StringName:
	for action in BUTTONS:
		var data: Dictionary = BUTTONS[action]
		if position.distance_to(data.center) <= float(data.radius) * 1.25: return action
	return &""

func _to_design(position: Vector2) -> Vector2:
	var result := Vector2(position.x * DESIGN_SIZE.x / maxf(size.x, 1.0), position.y * DESIGN_SIZE.y / maxf(size.y, 1.0))
	if left_handed: result.x = DESIGN_SIZE.x - result.x
	return result

func _from_design(position: Vector2) -> Vector2:
	var result := position
	if left_handed: result.x = DESIGN_SIZE.x - result.x
	return Vector2(result.x * size.x / DESIGN_SIZE.x, result.y * size.y / DESIGN_SIZE.y)

func _portrait_viewport() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("window.innerHeight > window.innerWidth", true))
	return size.y > size.x

func _draw() -> void:
	if not visible: return
	var scale_value := _draw_scale(); var centers := _stick_centers()
	if _portrait_viewport():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.025, 0.9), true)
		var rotate_font := ThemeDB.fallback_font; var rotate_text := "ROTATE IPAD TO LANDSCAPE"; var rotate_size := maxi(16, roundi(11.0 * scale_value)); var rotate_measure := rotate_font.get_string_size(rotate_text, HORIZONTAL_ALIGNMENT_LEFT, -1, rotate_size)
		draw_string(rotate_font, size * 0.5 - Vector2(rotate_measure.x * 0.5, -rotate_measure.y * 0.3), rotate_text, HORIZONTAL_ALIGNMENT_LEFT, -1, rotate_size, Color(1.0, 0.75, 0.24))
		return
	_draw_stick(_from_design(centers[0]), _move_value, "MOVE", scale_value)
	_draw_stick(_from_design(centers[1]), _look_value, "AIM", scale_value)
	if _onboarding_remaining > 0.0:
		_draw_onboarding_hint(ThemeDB.fallback_font, scale_value)
	for action in BUTTONS:
		var center := _action_center(action); var radius := _action_radius(action)
		var active: bool = action in _button_fingers.values()
		draw_circle(center, radius, Color(0.95, 0.45, 0.12, control_opacity) if active else Color(0.05, 0.08, 0.09, 0.65 * control_opacity))
		draw_arc(center, radius, 0.0, TAU, 32, Color(1.0, 0.75, 0.24, 0.9), _outline_width())
		var icon := ACTION_ICONS.get(action) as Texture2D
		if icon != null:
			draw_texture_rect(icon, _action_icon_rect(action), false, Color(1.0, 0.86, 0.48) if active else Color.WHITE)


func _onboarding_layout(font: Font, scale_value: float) -> Dictionary:
	var font_size := maxi(7, roundi(7.0 * scale_value))
	var max_width := size.x * 0.68
	var line_widths: Array[float] = []
	for line in ONBOARDING_LINES:
		line_widths.append(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	while line_widths.max() > max_width and font_size > 7:
		font_size -= 1
		line_widths.clear()
		for line in ONBOARDING_LINES:
			line_widths.append(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return {
		"font_size": font_size, "line_widths": line_widths,
		"line_height": font.get_height(font_size),
		"center": _from_design(Vector2(160, 39)),
		"panel_size": Vector2(line_widths.max() + 12.0 * scale_value, font.get_height(font_size) * 2.35),
	}


func _draw_onboarding_hint(font: Font, scale_value: float) -> void:
	var layout := _onboarding_layout(font, scale_value)
	var hint_center: Vector2 = layout.center
	var panel_size: Vector2 = layout.panel_size
	draw_rect(Rect2(hint_center - panel_size * 0.5, panel_size), Color(0.02, 0.04, 0.04, 0.78 * control_opacity), true)
	var color := Color(1.0, 0.82, 0.32, minf(1.0, _onboarding_remaining))
	for index in ONBOARDING_LINES.size():
		var line: String = ONBOARDING_LINES[index]
		var baseline: float = hint_center.y - float(layout.line_height) * 0.58 + float(layout.line_height) * float(index)
		draw_string(font, Vector2(hint_center.x - float(layout.line_widths[index]) * 0.5, baseline), line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(layout.font_size), color)


func _draw_scale() -> float:
	return minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)


func _outline_width() -> float:
	return maxf(1.0, _draw_scale())


func _action_center(action: StringName) -> Vector2:
	return _from_design(BUTTONS[action].center)


func _action_radius(action: StringName) -> float:
	return float(BUTTONS[action].radius) * _draw_scale()


func _action_icon_rect(action: StringName) -> Rect2:
	var icon_size := Vector2.ONE * _action_radius(action) * ACTION_ICON_SCALE
	return Rect2(_action_center(action) - icon_size * 0.5, icon_size)


func _draw_stick_radius() -> float:
	return _stick_radius() * _draw_scale()


func _circle_bounds(center: Vector2, radius: float) -> Rect2:
	return Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)


func get_paint_bounds() -> Dictionary:
	# Local-space conservative envelopes shared with production drawing. Idle
	# and held states retain the same envelope; the knob can reach1.06radius.
	var bounds: Dictionary = {}
	for action in BUTTONS:
		bounds[action] = _circle_bounds(_action_center(action), _action_radius(action) + _outline_width() * 0.5).merge(_action_icon_rect(action))
	var font := ThemeDB.fallback_font
	var font_size := maxi(6, roundi(7.0 * _draw_scale()))
	var radius := _draw_stick_radius()
	for index in 2:
		var center := _from_design(_stick_centers()[index])
		var label := "MOVE" if index == 0 else "AIM"
		var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var label_rect := Rect2(center + Vector2(-width * 0.5, radius * 0.72 - font.get_ascent(font_size)), Vector2(width, font.get_height(font_size)))
		bounds[&"move" if index == 0 else &"look"] = _circle_bounds(center, maxf(radius * (STICK_KNOB_TRAVEL + STICK_KNOB_SIZE), radius + _outline_width() * 0.5)).merge(label_rect)
	if _onboarding_remaining > 0.0:
		var layout := _onboarding_layout(font, _draw_scale())
		var center: Vector2 = layout.center
		var panel_size: Vector2 = layout.panel_size
		var hint_bounds := Rect2(center - panel_size * 0.5, panel_size)
		for index in ONBOARDING_LINES.size():
			var line_height := float(layout.line_height)
			var width := float(layout.line_widths[index])
			var baseline := center.y - line_height * 0.58 + line_height * float(index)
			hint_bounds = hint_bounds.merge(Rect2(Vector2(center.x - width * 0.5, baseline - font.get_ascent(int(layout.font_size))), Vector2(width, line_height)))
		bounds[&"onboarding"] = hint_bounds
	return bounds


func _draw_stick(center: Vector2, value: Vector2, label: String, scale_value: float) -> void:
	var radius := _draw_stick_radius()
	draw_circle(center, radius, Color(0.03, 0.06, 0.07, 0.48 * control_opacity))
	draw_circle(center, radius * STICK_DEAD_ZONE, Color(0.95, 0.7, 0.18, 0.12 * control_opacity))
	draw_arc(center, radius, 0.0, TAU, 40, Color(0.78, 0.72, 0.42, 0.8), _outline_width())
	var knob := center + value * radius * STICK_KNOB_TRAVEL
	draw_circle(knob, radius * STICK_KNOB_SIZE, Color(0.95, 0.7, 0.18, 0.82 * control_opacity))
	var font := ThemeDB.fallback_font; var font_size := maxi(6, roundi(7.0 * scale_value)); var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, center + Vector2(-text_size.x * 0.5, radius * 0.72), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 1, 1, 0.75))
