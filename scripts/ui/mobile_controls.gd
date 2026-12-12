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
var _notice: Label
var _hint_covered := false
var _portrait := false
var _holds: Dictionary[StringName, int] = {}
var _release_glow: Dictionary[StringName, float] = {}
var _use_available := false
var _high_contrast := false
var _reduced_motion := false
var _reduced_flashes := false
var _text_scale := 1.0

const BRASS := preload("res://assets/ui/blue_hour/brass.ttf")
const WELL := preload("res://assets/ui/touch/well.svg")
const TICKS := preload("res://assets/ui/touch/graduations.svg")
const GRIP := preload("res://assets/ui/touch/grip.svg")
const KEY := preload("res://assets/ui/touch/key.svg")
const PAW := preload("res://assets/ui/touch/paw.svg")
const EYE := preload("res://assets/ui/touch/eye.svg")
const ROTATE := preload("res://assets/ui/touch/rotate.svg")
const INK := Color("06122a")
const CREAM := Color("fff8e4")
const MINT := Color("77f6dc")
const GOLD := Color("ffd03b")
const GLOW_SECONDS := 0.12
const HINT_FADE := 0.32

const DESIGN_SIZE := Vector2(320, 180)
# Logical design-space boundary shared with the gameplay HUD.
const STATUS_BAR_START_Y := 161.0
const RELOAD_LABEL := "RELOAD"
const BASE_STICK_RADIUS := 25.0
const STICK_DEAD_ZONE := 0.04
const STICK_KNOB_TRAVEL := 0.68
const STICK_KNOB_SIZE := 0.38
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
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_enabled = force_visible or touchscreen_expected()
	visible = _touch_enabled
	set_process_input(_touch_enabled)
	set_process(_touch_enabled)
	_notice = get_parent().get_node_or_null("NotificationLabel") as Label
	if _touch_enabled:
		get_viewport().size_changed.connect(_display_changed)
	_load_settings()
	_display_changed()

func _load_settings() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings == null or not settings.has_method("get_value"): return
	control_opacity = clampf(float(settings.get_value(&"gameplay", &"control_opacity", 0.75)), 0.25, 1.0)
	left_handed = bool(settings.get_value(&"gameplay", &"left_handed_touch", false))
	stick_size = _validated_choice(settings.get_value(&"gameplay", &"touch_stick_size", "medium"), STICK_SIZE_SCALE, &"medium")
	stick_position = _validated_choice(settings.get_value(&"gameplay", &"touch_stick_position", "standard"), STICK_CENTERS, &"standard")
	_text_scale = clampf(float(settings.get_value(&"accessibility", &"text_scale", 1.0)), 0.75, 1.5)
	_high_contrast = bool(settings.get_value(&"accessibility", &"high_contrast", false))
	_reduced_motion = bool(settings.get_value(&"accessibility", &"reduced_motion", false))
	_reduced_flashes = bool(settings.get_value(&"video", &"reduced_flashes", false))
	if settings.has_signal("setting_changed"): settings.setting_changed.connect(_on_setting_changed)

func _validated_choice(value: Variant, choices: Dictionary, fallback: StringName) -> StringName:
	var choice := StringName(String(value).to_lower())
	return choice if choices.has(choice) else fallback

func _on_setting_changed(section: StringName, key: StringName, value: Variant) -> void:
	if section == &"video" and key == &"reduced_flashes":
		_reduced_flashes = bool(value)
		_release_glow.clear()
		queue_redraw()
		return
	if section == &"accessibility":
		match key:
			&"text_scale": _text_scale = clampf(float(value), 0.75, 1.5)
			&"high_contrast": _high_contrast = bool(value)
			&"reduced_motion": _reduced_motion = bool(value)
			_: return
		queue_redraw()
		return
	if section != &"gameplay": return
	match key:
		&"control_opacity": control_opacity = clampf(float(value), 0.25, 1.0)
		&"left_handed_touch": left_handed = bool(value); release_all()
		&"touch_stick_size": stick_size = _validated_choice(value, STICK_SIZE_SCALE, &"medium"); release_all()
		&"touch_stick_position": stick_position = _validated_choice(value, STICK_CENTERS, &"standard"); release_all()
		_: return
	queue_redraw()
	layout_settings_changed.emit()

func bind_player(value: CobiePlayer) -> void:
	if player == value:
		return
	if is_instance_valid(player):
		release_all()
		if player.interaction_available.is_connected(_on_interaction):
			player.interaction_available.disconnect(_on_interaction)
	player = value
	_on_interaction("")
	if _touch_enabled and is_instance_valid(player):
		player.interaction_available.connect(_on_interaction)


func _on_interaction(label: String) -> void:
	var available := not label.is_empty()
	if available != _use_available:
		_use_available = available
		queue_redraw()

func is_touch_enabled() -> bool: return _touch_enabled

static func touchscreen_expected() -> bool:
	if DisplayServer.is_touchscreen_available() or OS.has_feature("web_ios") or OS.has_feature("web_android"): return true
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("location.search.includes('touch=1') || ('ontouchstart' in window) || (navigator.maxTouchPoints > 0)", true))
	return false

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_RESIZED:
			_display_changed()
		NOTIFICATION_EXIT_TREE, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			release_all()
		NOTIFICATION_VISIBILITY_CHANGED:
			if not is_visible_in_tree():
				release_all()
			elif _touch_enabled:
				set_process_input(true)
				set_process(_onboarding_remaining > 0.0)


func _display_changed() -> void:
	# Read browser geometry on resize, never while tracking either thumb.
	_portrait = _touch_enabled and _portrait_viewport()
	release_all()


func _process(delta: float) -> void:
	if not _touch_enabled:
		set_process(false)
		return
	if _onboarding_remaining > 0.0:
		var visible_toast := is_instance_valid(_notice) and _notice.visible and _notice.modulate.a > 0.0 and not _notice.text.is_empty()
		_onboarding_remaining = maxf(0.0, _onboarding_remaining - delta)
		if _onboarding_remaining <= HINT_FADE or visible_toast != _hint_covered:
			_hint_covered = visible_toast
			queue_redraw()
	if not _release_glow.is_empty():
		for action in _release_glow.keys():
			_release_glow[action] -= delta
			if _release_glow[action] <= 0.0:
				_release_glow.erase(action)
		queue_redraw()
	if _release_glow.is_empty() and _onboarding_remaining <= 0.0:
		set_process(false)


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	if not is_visible_in_tree() or not is_instance_valid(player) or player.is_dead:
		return
	if event is InputEventScreenTouch:
		if not event.pressed or event.canceled or not _portrait:
			_handle_touch(event)
	elif event.index == _move_finger or event.index == _look_finger:
		_handle_drag(event)


func _handle_touch(event: InputEventScreenTouch) -> void:
	var finger := event.index
	if event.pressed and not event.canceled:
		var position := _to_design(event.position)
		if position.y >= STATUS_BAR_START_Y or finger in [_move_finger, _look_finger] or _button_fingers.has(finger):
			return
		var action := _button_at(position)
		var stick := _stick_at(position)
		if action != &"":
			_button_fingers[finger] = action
			_holds[action] = int(_holds.get(action, 0)) + 1
			_release_glow.erase(action)
			if _holds[action] == 1:
				_emit_action(action, true)
		elif stick == &"move" and _move_finger < 0:
			_move_finger = finger
			_update_stick(stick, position)
		elif stick == &"look" and _look_finger < 0:
			_look_finger = finger
			_update_stick(stick, position)
		else:
			return
		_onboarding_remaining = minf(_onboarding_remaining, HINT_FADE)
	elif _button_fingers.has(finger):
		var action: StringName = _button_fingers[finger]
		_button_fingers.erase(finger)
		_holds[action] -= 1
		if _holds[action] == 0:
			_holds.erase(action)
			if not event.canceled and not _reduced_flashes:
				_release_glow[action] = GLOW_SECONDS
				set_process(true)
			_emit_action(action, false)
	elif finger == _move_finger:
		_move_finger = -1
		_move_value = Vector2.ZERO
		player.set_touch_move(Vector2.ZERO)
	elif finger == _look_finger:
		_look_finger = -1
		_look_value = Vector2.ZERO
		player.set_touch_look(Vector2.ZERO)
	else:
		return
	queue_redraw()
	get_viewport().set_input_as_handled()


func _handle_drag(event: InputEventScreenDrag) -> void:
	if event.index == _move_finger: _update_stick(&"move", _to_design(event.position))
	elif event.index == _look_finger: _update_stick(&"look", _to_design(event.position))
	else: return
	get_viewport().set_input_as_handled()

func release_all() -> void:
	var held := _holds.keys()
	_holds.clear()
	_release_glow.clear()
	_button_fingers.clear()
	_move_finger = -1
	_look_finger = -1
	_move_value = Vector2.ZERO
	_look_value = Vector2.ZERO
	for action in held:
		_emit_action(action, false)
	if is_instance_valid(player):
		player.clear_touch_input()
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
	# Mirror control positions, never thumb direction. The painted ring is
	# round on tablets and wide phones even when the capture region stretches.
	var radius := maxf(1.0, _stick_radius() * _draw_scale())
	var raw := (_from_design(position) - _from_design(center)) / radius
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
	# Resolve overlaps between the enlarged capture margins by normalized
	# distance. A visible key always wins over its neighbour's invisible edge.
	var best := &""
	var distance := 1.25
	for action in BUTTONS:
		var data: Dictionary = BUTTONS[action]
		var ratio := position.distance_to(data.center) / float(data.radius)
		if ratio <= distance:
			distance = ratio
			best = action
	return best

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

func _draw_scale() -> float:
	return minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)


func _round_box(center: Vector2, radius: float) -> Rect2:
	return Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)


func _button_box(action: StringName) -> Rect2:
	var data: Dictionary = BUTTONS[action]
	return _round_box(_from_design(data.center), float(data.radius) * _draw_scale())


func _hint_box() -> Rect2:
	var span := Vector2(119.0, 11.5) * _draw_scale()
	return Rect2(_from_design(Vector2(160, 31.5)) - span * 0.5, span)


func get_paint_bounds() -> Dictionary:
	# All faces, glyphs and hold effects sit inside these silhouettes.
	var bounds: Dictionary = {}
	for action in BUTTONS:
		bounds[action] = _button_box(action)
	var reach := _stick_radius() * _draw_scale() * (STICK_KNOB_TRAVEL + STICK_KNOB_SIZE)
	var centers := _stick_centers()
	bounds[&"move"] = _round_box(_from_design(centers[0]), reach)
	bounds[&"look"] = _round_box(_from_design(centers[1]), reach)
	if _onboarding_remaining > 0.0:
		bounds[&"onboarding"] = _hint_box()
	return bounds


func _draw() -> void:
	if not visible:
		return
	if _portrait:
		draw_rect(Rect2(Vector2.ZERO, size), INK)
		var width := minf(size.x * 0.44, size.y * 0.4)
		draw_texture_rect(ROTATE, Rect2(size * 0.5 - Vector2(width * 0.5, width * 0.64), Vector2(width, width * 0.8)), false)
		_letter("ROTATE TO PLAY", size * 0.5 + Vector2(0, width * 0.38), width * 0.27, size.x * 0.9, GOLD)
		return
	var centers := _stick_centers()
	_draw_stick(_from_design(centers[0]), _move_value, _move_finger >= 0, true)
	_draw_stick(_from_design(centers[1]), _look_value, _look_finger >= 0, false)
	for action in BUTTONS:
		_draw_key(action)
	if _onboarding_remaining > 0.0 and not _hint_covered:
		_draw_hint()


func _letter(text: String, center: Vector2, preferred: float, width: float, color: Color, limit := INF) -> void:
	var point := maxi(5, roundi(minf(preferred * _text_scale, limit)))
	var span := BRASS.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, point).x
	while span > width and point > 5:
		point -= 1
		span = BRASS.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, point).x
	var baseline := center + Vector2(-span * 0.5, BRASS.get_ascent(point) - BRASS.get_height(point) * 0.5)
	if (_high_contrast or control_opacity < 0.6) and color.r > 0.3:
		draw_string_outline(BRASS, baseline.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, point, 1, Color(INK, color.a))
	draw_string(BRASS, baseline.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, point, color)


func _draw_hint() -> void:
	# Use the short notification lane until the first pickup or thumb press.
	var box := _hint_box()
	var alpha := minf(1.0, _onboarding_remaining / HINT_FADE)
	var start := box.position
	var end := box.end
	var h := box.size.y
	var corners := PackedVector2Array([start + Vector2(h*0.18, 0), Vector2(end.x, start.y), end - Vector2(h*0.18, 0), Vector2(start.x, end.y)])
	draw_colored_polygon(corners, Color(INK, 0.91 * alpha))
	var mid := box.get_center()
	var slash := Vector2(h*0.06, -h*0.32)
	draw_line(mid - slash, mid + slash, Color(CREAM, alpha), 1.3, true)
	var offset := Vector2(box.size.x * 0.24, 0)
	_letter("LEFT TO AIM" if left_handed else "LEFT TO MOVE", mid - offset, h*0.66, box.size.x*0.4, Color(GOLD if left_handed else MINT, alpha), h*0.86)
	_letter("RIGHT TO MOVE" if left_handed else "RIGHT TO AIM", mid + offset, h*0.66, box.size.x*0.4, Color(MINT if left_handed else GOLD, alpha), h*0.86)


func _draw_key(action: StringName) -> void:
	var box := _button_box(action)
	var radius := box.size.x * 0.5
	var held := _holds.has(action)
	var glow := float(_release_glow.get(action, 0.0)) / GLOW_SECONDS
	var primary := action == &"fire_primary"
	var ready := action == &"use" and _use_available
	var lit := held or glow > 0.0 or primary or ready
	var alpha := lerpf(control_opacity, 1.0, 0.6 if _high_contrast else 0.0)
	var face := Color.WHITE
	if primary:
		face = MINT if held else GOLD.lerp(MINT, glow)
	elif lit:
		face = GOLD if held else MINT
	var strength := sqrt(alpha) if lit else alpha
	draw_texture_rect(GRIP if lit else KEY, box, false, Color(face, strength))
	if (held or glow > 0) and not _reduced_flashes:
		var stroke := maxf(1.0, radius * 0.09)
		draw_arc(box.get_center(), radius - stroke, 0, TAU, 44, Color(CREAM, 1.0 if held else glow), stroke, true)
	elif primary or ready:
		draw_arc(box.get_center(), radius*0.735, 3.59, 4.81, 21, Color(CREAM, alpha), radius*0.033, true)
	elif _high_contrast:
		draw_arc(box.get_center(), radius*0.92, 0, TAU, 48, CREAM, radius*0.045, true)
	var center := box.get_center()
	if held and not _reduced_motion:
		center.y += radius * 0.055
	var ink := INK if lit else (Color.WHITE if _high_contrast else CREAM)
	if action == &"fire_secondary" and not lit:
		ink = GOLD
	var mark := Color(ink, sqrt(sqrt(alpha)))
	var icon := _round_box(center - Vector2(0, radius*0.05), radius*0.57)
	if float(BUTTONS[action].radius) > 10.0:
		icon = _round_box(center - Vector2(0, radius*0.334), radius*0.366)
		_letter(BUTTONS[action].label, center + Vector2(0, radius*0.31), radius*0.47, radius*1.31, mark, radius*0.54)
	if not lit and alpha < 0.6:
		draw_texture_rect(ACTION_ICONS[action], icon.grow(1.2), false, Color(INK, 0.88 - alpha))
	draw_texture_rect(ACTION_ICONS[action], icon, false, mark)


func _draw_stick(center: Vector2, value: Vector2, held: bool, movement: bool) -> void:
	var radius := _stick_radius() * _draw_scale()
	var box := _round_box(center, radius)
	var accent := MINT if movement else GOLD
	var alpha := lerpf(control_opacity, 1.0, 0.6 if _high_contrast else 0.0)
	var knob_radius := radius * STICK_KNOB_SIZE
	var knob := center + value * radius * STICK_KNOB_TRAVEL
	knob.y = minf(knob.y, size.y * STATUS_BAR_START_Y / DESIGN_SIZE.y - knob_radius)
	draw_texture_rect(WELL, box, false, Color(Color.WHITE, alpha))
	draw_texture_rect(TICKS, box, false, Color(accent, sqrt(alpha)))
	if held and not value.is_zero_approx():
		var angle := value.angle()
		draw_arc(center, radius*0.75, angle-0.56, angle+0.56, 24, accent, radius*0.055, true)
		var trail := Color(accent, alpha*0.53)
		draw_line(center, knob, trail, knob_radius*0.54, true)
		draw_circle(center, knob_radius*0.31, trail, true, -1.0, true)
	else:
		_letter("MOVE" if movement else "AIM", center + Vector2(0, radius*0.54), radius*0.3, radius*0.78, Color(CREAM, sqrt(sqrt(alpha))), radius*0.35)
	var fill := CREAM if held else accent
	draw_texture_rect(GRIP, _round_box(knob, knob_radius), false, Color(fill, sqrt(alpha)))
	draw_arc(knob, knob_radius*0.715, 3.54, 4.78, 16, Color(CREAM, alpha), knob_radius*0.06, true)
	draw_texture_rect(PAW if movement else EYE, _round_box(knob - Vector2(0, knob_radius*0.065), knob_radius*0.56), false, Color(INK, sqrt(alpha)))
