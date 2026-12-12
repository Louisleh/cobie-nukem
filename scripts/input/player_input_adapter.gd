class_name PlayerInputAdapter
extends RefCounted

# Axis matching consumes a press edge. Query each binding only in the
# stage that acts on it, leaving Use and both triggers behind the GUI.
const IMMEDIATE_ACTIONS: Array[StringName] = [
	&"jump",
	&"run",
	&"reload",
	&"weapon_next",
	&"weapon_previous",
]
const UNHANDLED_ACTIONS: Array[StringName] = [
	&"fire_primary",
	&"fire_secondary",
	&"use",
]
const EVENT_ACTIONS := IMMEDIATE_ACTIONS + UNHANDLED_ACTIONS


static func resolve_service(current: Node, owner: Node) -> Node:
	if current != null:
		return current
	return owner.get_node_or_null("/root/InputManager") if owner != null else null


static func event_action(
	service: Node,
	event: InputEvent,
	actions: Array[StringName] = EVENT_ACTIONS
) -> StringName:
	# Godot also creates a mouse event for the first touchscreen finger. The
	# touch overlay already translates that finger into its own named action.
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		return &""
	if service == null or not service.has_method("is_action_event_pressed"):
		return &""
	for action in actions:
		if service.is_action_event_pressed(event, action):
			return action
	return &""


static func unhandled_action(service: Node, event: InputEvent, is_dead: bool) -> StringName:
	# Dead players skip _input, so Jump can still reach Retry here.
	return event_action(service, event, EVENT_ACTIONS if is_dead else UNHANDLED_ACTIONS)


static func observe_paused_motion(service: Node, event: InputEventJoypadMotion) -> void:
	# The player skips events while paused. Track presses and releases so
	# held controls stay consumed on resume and fresh presses still work.
	for action in EVENT_ACTIONS:
		service.is_action_event_pressed(event, action)


static func run_mode(owner: Node) -> String:
	var settings := owner.get_node_or_null("/root/SettingsManager") if owner != null else null
	if settings != null and settings.has_method("get_value"):
		return String(settings.call("get_value", &"gameplay", &"run_mode", "hold"))
	return "hold"


static func captured_motion(event: InputEventMouseMotion) -> Vector2:
	# Mouse sensitivity was tuned at 1280 x 720 on a 640 x 360 canvas.
	# The viewport scales relative with the menus. Keep that original 2:1
	# feel at every window size, even after entering Retina fullscreen.
	var travel := event.screen_relative * 0.5
	if event.screen_relative == Vector2.ZERO:
		# Local synthetic events may only carry viewport coordinates.
		travel = event.relative
	return travel.limit_length(180.0)


static func look_axes(service: Node) -> Vector2:
	if service == null:
		return Vector2.ZERO
	return Vector2(
		service.get_axis(&"look_left", &"look_right"),
		service.get_axis(&"look_up", &"look_down")
	)


static func weapon_shortcut(event: InputEvent, last_wheel_time_ms: int) -> Dictionary:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_UP:
				return {"delta": -1}
			KEY_DOWN:
				return {"delta": 1}
			KEY_1:
				return {"slot": 0}
			KEY_2:
				return {"slot": 1}
			KEY_3:
				return {"slot": 2}
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var now := Time.get_ticks_msec()
		return {
			"delta": -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1,
			"wheel_time_ms": now,
			"debounced": now - last_wheel_time_ms < 180,
		}
	return {}
