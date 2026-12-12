extends RefCounted
## Display the saved binding anywhere a player is asked for a control.


static func hint(owner: Node, action: StringName) -> String:
	var manager := owner.get_node_or_null("/root/InputManager") as InputManagerService
	var text := for_action(manager, action)
	return "" if text == "UNBOUND" or text.is_empty() else "[%s] " % text


static func for_action(manager: InputManagerService, action: StringName) -> String:
	if manager != null and manager.active_profile != null:
		var custom := manager.active_profile.bindings_for(action)
		if not custom.is_empty():
			return _binding_text(custom[0], manager.active_profile.preset == "generic_gamepad")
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

static func _binding_text(binding: Dictionary, gamepad: bool) -> String:
	# Only the standard pad profile uses the named button layout. A flight
	# stick with the same numeric indices must retain its printed numbers.
	if gamepad:
		var index := int(binding.get("index", -1))
		if binding.get("type") == "button":
			var buttons := {
				JOY_BUTTON_A:"A", JOY_BUTTON_B:"B", JOY_BUTTON_X:"X", JOY_BUTTON_Y:"Y", JOY_BUTTON_START:"START",
				JOY_BUTTON_LEFT_STICK:"L3", JOY_BUTTON_RIGHT_STICK:"R3",
				JOY_BUTTON_LEFT_SHOULDER:"LB", JOY_BUTTON_RIGHT_SHOULDER:"RB",
			}
			if index in buttons: return buttons[index]
		if binding.get("type") == "axis":
			var positive := float(binding.get("direction", 1.0)) > 0.
			match index:
				JOY_AXIS_LEFT_X: return "LS RIGHT" if positive else "LS LEFT"
				JOY_AXIS_LEFT_Y: return "LS DOWN" if positive else "LS UP"
				JOY_AXIS_RIGHT_X: return "RS RIGHT" if positive else "RS LEFT"
				JOY_AXIS_RIGHT_Y: return "RS DOWN" if positive else "RS UP"
				JOY_AXIS_TRIGGER_LEFT: return "LT" if positive else "LT −"
				JOY_AXIS_TRIGGER_RIGHT: return "RT" if positive else "RT −"
	match str(binding.get("type", "")):
		"key": return OS.get_keycode_string(int(binding.get("index", 0))).to_upper()
		"mouse_button": return _mouse_button_text(int(binding.get("index", 0)))
		"button": return "BTN %d" % int(binding.get("index", 0))
		"axis": return "AXIS %d%s" % [int(binding.get("index", 0)), "+" if float(binding.get("direction", 1.0)) > 0 else "−"]
	return "UNBOUND"

static func _mouse_button_text(index: int) -> String:
	match index:
		MOUSE_BUTTON_LEFT: return "LMB"
		MOUSE_BUTTON_RIGHT: return "RMB"
		MOUSE_BUTTON_MIDDLE: return "MMB"
		MOUSE_BUTTON_WHEEL_UP: return "WHEEL ↑"
		MOUSE_BUTTON_WHEEL_DOWN: return "WHEEL ↓"
	return "MOUSE %d" % index
