extends SceneTree
## Drag direction is physical. Only the location of a control is mirrored.
const PLAYER := preload("res://scenes/player/cobie_player.tscn")
const CONTROLS := preload("res://scenes/ui/mobile_controls.tscn")
var _controls: MobileControls
var _player: CobiePlayer
var _failures := PackedStringArray()
var _layouts := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_player = PLAYER.instantiate()
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(_player)
	_controls = CONTROLS.instantiate()
	_controls.force_visible = true
	_controls.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root.add_child(_controls)
	_controls.bind_player(_player)
	await process_frame
	for dimensions in [Vector2(320,180), Vector2(1024,768), Vector2(1280,720), Vector2(844,390)]:
		_controls.size = dimensions
		for mirrored: bool in [false, true]:
			_controls._on_setting_changed(&"gameplay", &"left_handed_touch", mirrored)
			for stick_size in MobileControls.STICK_SIZE_SCALE:
				_controls._on_setting_changed(&"gameplay", &"touch_stick_size", stick_size)
				for position in MobileControls.STICK_CENTERS:
					_controls._on_setting_changed(&"gameplay", &"touch_stick_position", position)
					_check_drag()
					_layouts += 1
			_check_shared_key()
			_check_boundaries()
	_controls.free()
	_player.free()
	await process_frame
	if _failures.is_empty():
		print("TOUCH GESTURE TESTS: PASS (%d layouts)" % _layouts)
	for failure in _failures:
		push_error(failure)
	quit(int(not _failures.is_empty()))


func _check_drag() -> void:
	var centers := _controls._stick_centers()
	var move := _controls._from_design(centers[0])
	var look := _controls._from_design(centers[1])
	var scale := _controls.size / MobileControls.DESIGN_SIZE
	var radius := minf(scale.x, scale.y) * _controls._stick_radius()
	_expect((move.x > look.x) == _controls.left_handed, "movement pad is on the selected side")
	_touch(0, move, true)
	_touch(1, look, true)
	for direction in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		_drag(0, move + radius * direction * 0.5)
		_drag(1, look - radius * direction * 0.5)
		var halfway := MobileControls._apply_dead_zone(direction * 0.5)
		_expect(_player._touch_move.is_equal_approx(halfway), "halfway on the visible ring gives the same response on each axis")
		_expect(_player._touch_look.is_equal_approx(-halfway), "halfway view deflection follows the visible ring")
		_drag(0, move + radius * direction)
		_drag(1, look - radius * direction)
		_expect(_player._touch_move.is_equal_approx(direction), "move follows the thumb")
		_expect(_player._touch_look.is_equal_approx(-direction), "look follows the other thumb")
		_expect(_controls._move_value.is_equal_approx(direction), "move knob follows the thumb")
		_expect(_controls._look_value.is_equal_approx(-direction), "look knob follows the thumb")
	_touch(1, Vector2.ZERO, true, true)
	_expect(_player._touch_look.is_zero_approx() and _controls._look_finger == -1, "cancel releases look")
	_expect(_controls._move_finger == 0 and not _player._touch_move.is_zero_approx(), "move survives look cancel")
	_touch(0, Vector2.ZERO, false)
	_expect(_player._touch_move.is_zero_approx(), "release outside the stick stops movement")


func _check_shared_key() -> void:
	var jump := _controls._from_design(MobileControls.BUTTONS[&"jump"].center)
	_touch(12, jump, true)
	_touch(13, jump, true)
	_touch(12, jump, false)
	_expect(Input.is_action_pressed(&"jump"), "the other contact keeps the same key down")
	_touch(13, jump, false, true)
	_expect(not Input.is_action_pressed(&"jump"), "last contact cancel releases the key")
	_touch(14, jump, true)
	_controls.hide()
	Input.flush_buffered_events()
	_expect(not Input.is_action_pressed(&"jump"), "hiding the overlay releases all actions")
	_controls.show()


func _check_boundaries() -> void:
	# The lower edge of Pause is also in the expanded margin of Next.
	var inside := _controls._from_design(Vector2(304, 22.9))
	_expect(_controls._button_at(_controls._to_design(inside)) == &"pause", "painted pause rim wins")
	var status := _controls._from_design(Vector2(292, MobileControls.STATUS_BAR_START_Y + 0.5))
	_touch(15, status, true)
	_expect(_controls._button_fingers.is_empty(), "status strip cannot start an action")
	_controls.release_all()
	Input.flush_buffered_events()


func _touch(finger: int, at: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = pressed
	event.canceled = canceled
	_controls._input(event)
	Input.flush_buffered_events()


func _drag(finger: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = at
	_controls._input(event)


func _expect(ok: bool, label: String) -> void:
	if not ok:
		_failures.append("%s @ %s, left=%s, %s/%s" % [label, _controls.size, _controls.left_handed, _controls.stick_size, _controls.stick_position])
