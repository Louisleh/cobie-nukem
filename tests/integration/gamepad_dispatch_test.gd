extends SceneTree
## Push actual viewport events so the GUI and both player input stages see
## the same event in order. A service-only check cannot catch a consumed edge.

const PAD := "res://resources/input_profiles/generic_gamepad.tres"
const PLAYER := preload("res://scenes/player/cobie_player.tscn")
const PAUSE := preload("res://scenes/ui/pause_menu.tscn")
const DEVICE := 3

class Bell extends Node3D:
	var rings := 0

	func interact(_actor: Node) -> void:
		rings += 1

var failures: Array[String] = []
var presses: Array[bool] = []
var retries := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var manager := root.get_node("InputManager") as InputManagerService
	if manager.load_profile(PAD) != OK:
		push_error("The gamepad preset could not be loaded")
		quit(1)
		return
	_check_defaults(manager.active_profile)
	manager.active_device_id = DEVICE
	root.get_node("GameState").begin_run(&"episode_1_level_1")
	var fixture := Node3D.new()
	root.add_child(fixture)
	current_scene = fixture
	var player := PLAYER.instantiate() as CobiePlayer
	fixture.add_child(player)
	player.set_physics_process(false)
	player.finish_spawn_equip()
	var menu := PAUSE.instantiate() as PauseMenu
	fixture.add_child(menu)
	var bell := Bell.new()
	fixture.add_child(bell)
	bell.position = player.camera.global_position - player.camera.global_basis.z
	root.get_node("WorldRegistry").register_interactable(bell)
	await _check_actions(player, menu, bell)
	_check_custom_bindings(manager, bell)
	player.is_dead = true
	player.restart_requested.connect(func() -> void: retries += 1)
	_button(JOY_BUTTON_A)
	_expect(retries == 1, "A reaches Retry once when dead")

	fixture.queue_free()
	await process_frame
	for message in failures:
		push_error(message)
	print("GAMEPAD DISPATCH: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)


func _check_defaults(profile: InputProfile) -> void:
	var gameplay := {}
	for action in InputProfile.UNIVERSAL_ACTIONS:
		var bindings := profile.bindings_for(action)
		_expect(not bindings.is_empty(), "Missing gamepad binding for %s" % action)
		if action in [&"menu_accept", &"menu_back"] or bindings.is_empty():
			continue
		for other in gameplay:
			_expect(not InputProfile.bindings_conflict(bindings[0], gameplay[other]),
				"Conflicting controls for %s and %s" % [action, other])
		gameplay[action] = bindings[0]


func _check_actions(player: CobiePlayer, menu: PauseMenu, bell: Bell) -> void:
	var active := player.weapons[player.current_weapon_index]
	active.fired.connect(func(_item: WeaponBase, secondary: bool) -> void: presses.append(secondary))
	await process_frame

	_button(JOY_BUTTON_X)
	_expect(bell.rings == 1, "X reaches Use")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_expect(presses == [false], "Right trigger reaches the primary action once")
	await create_timer(active.definition.primary_cooldown + 0.1).timeout
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.97)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_expect(presses == [false], "Holding a trigger after cooldown does not repeat it")
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_expect(presses == [false, true] and not paused, "Left trigger reaches the secondary action without pausing")
	await create_timer(active.definition.secondary_cooldown + 0.1).timeout
	active.set_ammo_state(active.definition.magazine_size - 1, 1)
	_button(JOY_BUTTON_Y)
	_expect(active.is_reloading, "Y starts reload")
	_button(JOY_BUTTON_START)
	_expect(paused and menu.visible, "Start opens the real pause menu")
	_button(JOY_BUTTON_START)
	_expect(not paused and not menu.visible, "Start resumes the game")
	if paused:
		menu.resume()


func _check_custom_bindings(manager: InputManagerService, bell: Bell) -> void:
	# Round-trip a saved profile in memory. Leave live profile files alone.
	var profile := manager.active_profile
	profile.set_binding(&"fire_secondary", {"type": "button", "index": JOY_BUTTON_LEFT_STICK})
	profile.set_binding(&"use", {"type": "axis", "index": JOY_AXIS_TRIGGER_LEFT})
	profile.set_axis_config(JOY_AXIS_TRIGGER_LEFT, InputProfile.make_axis_config(0.18, 1.1))
	var saved := InputProfile.from_dict(JSON.parse_string(JSON.stringify(profile.to_dict())))
	manager.set_active_profile(saved)
	manager.active_device_id = DEVICE
	_expect(int(saved.bindings_for(&"fire_secondary")[0].index) == JOY_BUTTON_LEFT_STICK, "Custom button survives loading")
	_expect(is_equal_approx(saved.axis_config(JOY_AXIS_TRIGGER_LEFT).sensitivity, 1.1), "Calibration survives loading")
	_button(JOY_BUTTON_X)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0, DEVICE + 1)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.35)
	_expect(bell.rings == 1, "Replaced binding, wrong device and low travel do not activate Use")
	for travel in [0.95, 0.8, 0.6, 1.0]:
		_axis(JOY_AXIS_TRIGGER_LEFT, travel)
	_expect(bell.rings == 2, "A custom axis crosses the press threshold exactly once")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_expect(bell.rings == 3, "Releasing rearms the custom Use axis")

	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	var before_resume := bell.rings
	_button(JOY_BUTTON_START)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_button(JOY_BUTTON_START)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_expect(bell.rings == before_resume + 1, "A release while paused rearms Use after resuming")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)

	var before_hold := bell.rings
	_button(JOY_BUTTON_START)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_button(JOY_BUTTON_START)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.98)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_expect(bell.rings == before_hold, "A press held from the menu stays in the menu")

	saved.reset_to_defaults()
	var before_reset := bell.rings
	_button(JOY_BUTTON_X)
	_expect(bell.rings == before_reset + 1, "Explicit reset restores the default Use binding")


func _button(index: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.device = DEVICE
		event.button_index = index
		event.pressed = down
		root.push_input(event, true)


func _axis(axis: JoyAxis, travel: float, device := DEVICE) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = travel
	root.push_input(event, true)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
