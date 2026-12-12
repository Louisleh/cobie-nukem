extends SceneTree
## Use the real autoload signal without writing a settings file.
const MIX := {&"master": &"Master", &"music": &"Music", &"sfx": &"SFX"}
var failures := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings := root.get_node("SettingsManager")
	var manager := root.get_node("AudioManager")
	for key: StringName in MIX:
		var index := AudioServer.get_bus_index(MIX[key])
		if index < 0:
			failures.append("Missing audio bus " + str(MIX[key]))
			continue
		var original: float = settings.get_value(&"audio", key)
		settings.set_value(&"audio", key, 0.0, false)
		_expect(AudioServer.is_bus_mute(index), "%s mutes while moving the slider" % key)
		settings.set_value(&"audio", key, 0.37, false)
		_expect(not AudioServer.is_bus_mute(index), "%s unmutes without a reload" % key)
		var db := AudioServer.get_bus_volume_db(index)
		_expect(is_equal_approx(db, linear_to_db(0.37)), "%s reaches the selected live volume" % key)
		manager.apply_saved_levels()
		_expect(is_equal_approx(AudioServer.get_bus_volume_db(index), db), "%s uses the same bus on startup" % key)
		settings.set_value(&"audio", key, original, false)
	manager.apply_saved_levels()
	await _check_menu_feedback(settings, manager)
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("LIVE AUDIO SETTINGS TESTS: PASS")
	quit(int(not failures.is_empty()))


func _check_menu_feedback(settings: Node, manager: Node) -> void:
	var source := ProceduralAudio.new()
	root.add_child(source)
	var previous: bool = manager.get("_navigation_enabled")
	if DisplayServer.get_name() == "headless":
		source.play(ProceduralAudio.Cue.ACCEPT)
		_expect(manager.get("_navigation") == null, "headless runs allocate no menu voices")
	manager.set("_navigation_enabled", true)
	for key: StringName in [&"master", &"sfx"]:
		var level: float = settings.get_value(&"audio", key)
		settings.set_value(&"audio", key, 0.0, false)
		source.play(ProceduralAudio.Cue.MOVE)
		_expect(manager.get("_navigation") == null, "%s mute silences menu sounds" % key)
		settings.set_value(&"audio", key, level, false)
	var pause := load("res://scenes/ui/pause_menu.tscn").instantiate() as PauseMenu
	root.add_child(pause)
	pause.open()
	_expect(manager.get("_navigation") == null, "automatic focus does not tick on entry")
	pause.get_node("%OptionsButton").grab_focus()
	var voice := manager.get("_navigation") as AudioStreamPlayer
	if is_instance_valid(voice):
		_expect(voice.bus == &"UI" and voice.can_process(), "pause navigation still uses the UI bus")
		_expect(voice.stream == ProceduralAudio.NAVIGATION[ProceduralAudio.Cue.MOVE], "focus plays a tick")
	else:
		failures.append("pause navigation is silent")
	pause.resume()
	pause.free()
	if is_instance_valid(voice):
		_expect(voice.stream == ProceduralAudio.NAVIGATION[ProceduralAudio.Cue.BACK], "resume confirms return")
	source.play(ProceduralAudio.Cue.ACCEPT)
	source.free()
	if is_instance_valid(voice):
		_expect(voice.playing and voice.get_parent() == manager, "confirmation outlives its scene")
		ProceduralAudio.navigate(manager, ProceduralAudio.Cue.MOVE, -5.0)
		_expect(voice.stream == ProceduralAudio.NAVIGATION[ProceduralAudio.Cue.ACCEPT], "automatic focus keeps the confirmation intact")
		_expect(manager.get("_navigation") == voice, "all menu cues share one player")
	manager.set("_navigation_enabled", previous)
	# Fixed FPS can advance the game clock before the Dummy driver mixes.
	var deadline := Time.get_ticks_msec() + 320
	while Time.get_ticks_msec() < deadline:
		await process_frame


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
