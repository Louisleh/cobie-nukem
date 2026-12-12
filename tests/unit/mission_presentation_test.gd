extends SceneTree

const MANIFEST := preload("res://resources/content/salmon_creek_manifest.tres")
const PLAYER_SCENE := preload("res://scenes/player/cobie_player.tscn")
const FIELD_DRONE := preload("res://resources/enemies/leash_enforcement_drone.tres")

class FakeLevel extends Node:
	signal zone_entered(zone_id: StringName, title: String)
	signal narrative_message(text: String, duration: float)
	signal objective_changed(text: String)
	signal secret_found(secret_id: StringName, title: String, found: int, total: int)


class FakeEnemy extends Node:
	signal telegraph_started(kind: StringName, duration: float)


var failures: PackedStringArray = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	await _test_duplicate_configuration()
	await _test_null_player()
	await _test_ui_and_audio_ownership()
	await _test_item_sounds()
	await _test_enemy_binding_current_and_future()
	await _test_named_enemy_warning()
	await _test_state_and_zone_transitions()
	await _test_boss_defeat_replaces_obsolete_phase_captions()
	await _test_checkpoint_reset()
	await _test_death_touch_release_and_pause_suppression()
	await _test_result_input()
	await _test_teardown_without_leaks()
	if failures.is_empty():
		print("MISSION PRESENTATION TESTS: PASS")
		call_deferred("_finish", 0)
	else:
		for failure in failures: push_error(failure)
		call_deferred("_finish", 1)


func _finish(exit_code: int) -> void:
	# Let the async test stack unwind before SceneTree exits. This gives queued
	# presentation nodes, audio resources, particles, and signal closures two
	# complete frames to release. AudioServer needs real mixer time even when
	# a fixed frame rate advances simulation faster than its audio driver.
	await process_frame
	await process_frame
	var deadline := Time.get_ticks_msec() + 300
	while Time.get_ticks_msec() < deadline:
		await process_frame
	quit.call_deferred(exit_code)


func _make_level() -> FakeLevel:
	var level := FakeLevel.new()
	level.name = "MissionPresentationTestLevel"
	root.add_child(level)
	return level


func _make_presentation(level: FakeLevel, actors: Node, player: Node3D = null) -> MissionPresentation:
	var presentation := MissionPresentation.new()
	presentation.name = "MissionPresentationTestPresentation"
	root.add_child(presentation)
	# State routing is under test here, not platform audio playback. Avoid starting
	# real WAV voices immediately before SceneTree quit; the emitter contract has a
	# dedicated playback test.
	presentation._create_presentation_nodes()
	presentation.get_audio_director().playback_enabled = false
	_expect(presentation.configure(level, MANIFEST, actors, null, null, player, root.get_node_or_null("GameState"), &"forbidden_field", &"walker_arena", {
		&"forbidden_field": &"salmon_ambience_exterior",
		&"equipment_shed": &"salmon_ambience_shed",
		&"maintenance_tunnels": &"salmon_ambience_tunnel",
		&"compliance_lab": &"salmon_ambience_lab",
		&"walker_arena": &"salmon_ambience_arena",
	}), "presentation configures with mission-owned presentation data")
	return presentation


func _definition(zone_id: StringName) -> EncounterDefinition:
	var definition := EncounterDefinition.new()
	definition.id = zone_id
	definition.zone_id = zone_id
	return definition


func _count_playing_audio(node: Node) -> int:
	var total := 0
	for child in node.get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D:
			if child.playing:
				total += 1
	return total


func _test_duplicate_configuration() -> void:
	var level := _make_level()
	var actors := Node.new(); actors.name = "Actors"; level.add_child(actors)
	var existing_enemy := FakeEnemy.new(); actors.add_child(existing_enemy)
	await process_frame
	var presentation := _make_presentation(level, actors)
	_expect(presentation.bound_enemy_count() == 1, "first configure binds existing actor warnings")
	_expect(presentation.configure(level, MANIFEST, actors), "duplicate configure remains true")
	_expect(presentation.bound_enemy_count() == 1, "duplicate configure avoids duplicate actor warning bindings")
	_expect(presentation.is_enemy_bound(existing_enemy), "existing actor remains warning-bound")
	presentation.queue_free()
	level.queue_free()
	await process_frame


func _test_null_player() -> void:
	var level := _make_level()
	var actors := Node.new(); actors.name = "Actors"; level.add_child(actors)
	await process_frame
	var presentation := _make_presentation(level, actors)
	var player := PLAYER_SCENE.instantiate() as CobiePlayer
	root.add_child(player)
	await process_frame
	presentation.set_player(player)
	_expect(presentation.get_mobile_controls().player == player, "set_player binds mobile controls")
	presentation.set_player(null)
	_expect(presentation.get_mobile_controls().player == null, "set_player(null) safely unbinds controls")
	presentation.set_player(null)
	_expect(true, "idempotent null player setting does not crash")
	player.free()
	presentation.queue_free()
	level.queue_free()
	await process_frame


func _test_ui_and_audio_ownership() -> void:
	var level := _make_level()
	var actors := Node.new(); actors.name = "Actors"; level.add_child(actors)
	await process_frame
	var presentation := _make_presentation(level, actors)
	_expect(presentation.get_hud() != null, "mission presentation exposes HUD node")
	_expect(presentation.get_pause_menu() != null, "mission presentation exposes pause menu node")
	_expect(presentation.get_death_screen() != null, "mission presentation exposes death screen node")
	_expect(presentation.get_victory_screen() != null, "mission presentation exposes victory screen node")
	_expect(presentation.get_combat_audio_bridge() != null, "mission presentation exposes combat audio bridge")
	_expect(presentation.get_audio_director() != null, "mission presentation exposes mission audio director")
	_expect(presentation.get_mobile_controls() != null, "mission presentation exposes mobile controls")
	presentation.queue_free()
	level.queue_free()
	await process_frame


func _test_item_sounds() -> void:
	var level := _make_level()
	var registry := MissionSpawnRegistry.new()
	level.add_child(registry)
	var player := PLAYER_SCENE.instantiate() as CobiePlayer
	level.add_child(player)
	await process_frame
	var presentation := _make_presentation(level, null, player)
	var audio := presentation.get_combat_audio_bridge()
	registry.pickup_collected.emit("Normal")
	registry.pickup_collected.emit("Same tick")
	_expect(_count_playing_audio(audio.sounds) == 1, "cluster of pickups makes one clasp")
	audio.reset_gameplay_audio()
	player.pickup_message.emit("Special")
	registry.pickup_collected.emit("Special")
	_expect(_count_playing_audio(audio.sounds) == 0, "special item leaves the cue to the HUD")
	var collection := MissionCollectibleRuntime.new()
	level.add_child(collection)
	_expect(_count_playing_audio(audio.samples) == 0, "spawning a collection is silent")
	collection.collectible_found.emit(&"test", 1, 5)
	_expect(_count_playing_audio(audio.samples) == 1 and audio.samples.voice_count(&"mini_ball") == 1,
			"successful mini ball signal plays a single rubber bounce")
	presentation.queue_free()
	level.queue_free()
	await process_frame


func _test_enemy_binding_current_and_future() -> void:
	var level := _make_level()
	var actors := Node.new(); actors.name = "Actors"; level.add_child(actors)
	var existing_enemy := FakeEnemy.new(); actors.add_child(existing_enemy)
	await process_frame
	var presentation := _make_presentation(level, actors)
	_expect(presentation.is_enemy_bound(existing_enemy), "existing enemy is warning-bound on presentation setup")
	var future_enemy := FakeEnemy.new()
	presentation.bind_warning_enemy(future_enemy)
	_expect(presentation.bound_enemy_count() == 2, "future enemy can be warning-bound once")
	actors.add_child(future_enemy)
	var scripted_enemy := FakeEnemy.new()
	presentation.on_actor_spawned(scripted_enemy, _definition(&"maintenance_tunnels"))
	_expect(presentation.bound_enemy_count() == 3, "spawn callback warnings bind future actor")
	actors.add_child(scripted_enemy)
	for actor: Node in actors.get_children():
		actor.free()
	presentation.queue_free()
	level.queue_free()
	await process_frame


func _test_named_enemy_warning() -> void:
	var level := _make_level()
	var actors := Node.new(); actors.name = "Actors"; level.add_child(actors)
	await process_frame
	var presentation := _make_presentation(level, actors)
	var drone := EnemyAgent.new()
	drone.definition = FIELD_DRONE
	actors.add_child(drone)
	presentation.bind_warning_enemy(drone)
	drone.telegraph_started.emit(&"compliance_bolt", 0.52)
	var caption := presentation.get_hud().get_caption_text()
	_expect(caption.contains("LEASH ENFORCEMENT DRONE") and caption.contains("COMPLIANCE BOLT WARNING"), "real opening drone caption names attacker and attack")
	var remaining_ms: int = int(presentation.get_hud()._active_caption.get("expires_at_ms", 0)) - Time.get_ticks_msec()
	_expect(remaining_ms > 0 and remaining_ms <= 520, "opening drone warning queue validity follows its 0.52-second telegraph, not the longer reading hold")
	presentation.get_hud().clear_captions()
	var anonymous := FakeEnemy.new()
	actors.add_child(anonymous)
	presentation.bind_warning_enemy(anonymous)
	anonymous.telegraph_started.emit(&"generic_attack", 0.5)
	_expect(presentation.get_hud().get_caption_text().contains("GENERIC ATTACK WARNING"), "non-agent telegraph retains generic warning")
	presentation.get_hud().clear_captions()
	presentation._enemy_cues._on_enemy_telegraph(&"lost_target", 0.5, null)
	_expect(presentation.get_hud().get_caption_text().contains("LOST TARGET WARNING"), "expired enemy reference retains generic warning")
	drone.queue_free()
	presentation.queue_free()
	level.queue_free()
	await process_frame

func _test_state_and_zone_transitions() -> void:
	var level := _make_level()
	var actors := Node.new(); actors.name = "Actors"; level.add_child(actors)
	await process_frame
	var presentation := _make_presentation(level, actors)
	var director := presentation.get_audio_director()
	_expect(director.current_state() == &"exploration", "presentation initializes mission music state to exploration")
	presentation.on_zone_entered(&"forbidden_field", "FORBIDDEN FIELD")
	var staged_enemy := FakeEnemy.new()
	var staged_definition := _definition(&"forbidden_field")
	staged_definition.opening_grace_seconds = 12.0
	presentation.on_encounter_started(staged_definition)
	presentation.on_actor_spawned(staged_enemy, staged_definition)
	_expect(director.current_state() == &"tension", "spawned but dormant opening enemies retain tension cue")
	presentation.on_staged_encounter_activated(&"forbidden_field")
	_expect(director.current_state() == &"combat", "opening wake advances to combat cue")
	presentation.on_zone_entered(&"equipment_shed", "EQUIPMENT SHED")
	_expect(director.current_ambience_cue() == &"salmon_ambience_shed", "zone ambience tracks the Salmon shed interior")
	var regular_enemy := FakeEnemy.new()
	presentation.on_actor_spawned(regular_enemy, _definition(&"equipment_shed"))
	await process_frame
	_expect(director.current_state() == &"combat", "combat cue activates for active non-boss wave in current zone")
	presentation.on_actor_defeated(regular_enemy, _definition(&"equipment_shed"))
	await process_frame
	_expect(director.current_state() == &"tension", "combat resolves to tension when zone threat ends")
	var boss_enemy := FakeEnemy.new()
	presentation.on_actor_spawned(boss_enemy, _definition(&"walker_arena"))
	await process_frame
	_expect(director.current_state() == &"boss", "boss cue activates for walker zone")
	var combat_audio := presentation.get_combat_audio_bridge()
	var bark_voices_before := combat_audio.samples.voice_count(&"cobie_bark")
	presentation.on_secret_found(&"qa_secret", "QA SECRET", 1, 1)
	_expect(combat_audio.samples.voice_count(&"cobie_bark") == bark_voices_before + 1, "real secret presentation path plays original Cobie bark")
	combat_audio.samples.stop_all()
	presentation.celebrate_reward()
	_expect(_count_playing_audio(combat_audio.samples) == 1, "world claim gets a single Cobie bark")
	presentation.on_level_completed({})
	_expect(_count_playing_audio(combat_audio.samples) == 1, "result stamp does not repeat world claim bark")
	presentation.on_actor_spawned(regular_enemy, _definition(&"equipment_shed"))
	await process_frame
	_expect(director.current_state() == &"victory", "victory event sets victory music")
	_expect(combat_audio.samples.voice_count(&"cobie_bark") >= 1, "victory presentation retains bounded Cobie celebration family")
	regular_enemy.free()
	staged_enemy.free()
	boss_enemy.free()
	presentation.queue_free()
	level.queue_free()
	await process_frame


func _test_checkpoint_reset() -> void:
	var level := _make_level()
	var actors := Node.new(); actors.name = "Actors"; level.add_child(actors)
	var player := PLAYER_SCENE.instantiate() as CobiePlayer
	root.add_child(player)
	await process_frame
	var presentation := _make_presentation(level, actors, player)
	var audio := presentation.get_combat_audio_bridge()
	if audio.sounds != null:
		audio.sounds.play(ProceduralAudio.Cue.PAWSTOL)
	presentation.on_player_died(player)
	presentation.on_narrative_message("GOOD DOG DOWN. SELECT RETRY TO GET BACK UP.", 3.0)
	_expect(presentation.get_hud().notification_label.text.contains("GOOD DOG DOWN"), "death instruction is present before Retry")
	presentation.reset_for_checkpoint()
	await process_frame
	_expect(presentation.get_hud().notification_label.text.is_empty() and not presentation.get_hud().is_caption_visible(), "Retry clears stale death instruction and caption")
	_expect(not presentation.is_pause_suppressed(), "checkpoint reset clears pause suppression")
	_expect(presentation.get_death_screen().visible == false, "checkpoint reset hides death UI")
	_expect(_count_playing_audio(audio.sounds) == 0, "checkpoint reset stops procedural combat audio")
	if audio.samples != null:
		_expect(audio.samples.total_voice_count() == 0, "checkpoint reset stops sample combat audio")
	player.free()
	presentation.queue_free()
	level.queue_free()
	await process_frame


func _test_death_touch_release_and_pause_suppression() -> void:
	var level := _make_level()
	var actors := Node.new(); actors.name = "Actors"; level.add_child(actors)
	var player := PLAYER_SCENE.instantiate() as CobiePlayer
	root.add_child(player)
	await process_frame
	var presentation := _make_presentation(level, actors, player)
	var controls := presentation.get_mobile_controls()
	controls.force_visible = true
	controls.set_deferred("size", Vector2(320, 180))
	await process_frame
	var press := InputEventScreenTouch.new()
	press.index = 3
	press.pressed = true
	press.position = controls._from_design(Vector2(292, 111))
	controls._handle_touch(press)
	Input.flush_buffered_events()
	await process_frame
	_expect(Input.is_action_pressed(&"fire_primary"), "mobile touch input drives death-path release verification")
	presentation.on_player_died(player)
	Input.flush_buffered_events()
	await process_frame
	_expect(not Input.is_action_pressed(&"fire_primary"), "player death releases all held mobile inputs")
	_expect(presentation.is_pause_suppressed(), "player death suppresses pause menu and focus-open reentry")
	player.free()
	presentation.queue_free()
	level.queue_free()
	await process_frame


func _test_result_input() -> void:
	var manager := root.get_node("InputManager")
	var state := root.get_node("GameState")
	var original: InputProfile = manager.active_profile
	for mission: StringName in [&"episode_1_level_1", &"ventura_pier_pressure"]:
		state.begin_run(mission)
		var level := _make_level()
		var player := PLAYER_SCENE.instantiate() as CobiePlayer
		level.add_child(player)
		var presentation := _make_presentation(level, null, player)
		var screen := presentation.get_victory_screen()
		var next := screen.get_node("%ContinueButton") as Button
		var replay := screen.get_node("%ReplayButton") as Button
		var home := screen.get_node("%DoghouseButton") as Button
		var menu := screen.get_node("%MainMenuButton") as Button
		var report := screen.get_node("%FeedbackButton") as Button
		await process_frame
		presentation.celebrate_reward()
		_expect(player.is_processing_input() and player.is_physics_processing(), "the world celebration stays live")
		state.finish_run({"level_id": mission})
		await process_frame
		_expect(not player.is_processing_input() and not player.is_processing_unhandled_input(), "result sheet owns input")
		_expect(not player.is_physics_processing(), "gameplay motion stops when results appear")
		var continuing := mission == &"episode_1_level_1"
		_expect(root.gui_get_focus_owner() == (next if continuing else replay), "results focus the primary action")
		if continuing:
			await _result_neighbor(replay, JOY_BUTTON_DPAD_RIGHT, home)
			await _result_neighbor(home, JOY_BUTTON_DPAD_LEFT, replay)
		await _result_neighbor(report, JOY_BUTTON_DPAD_LEFT, menu)
		await _result_neighbor(menu, JOY_BUTTON_DPAD_RIGHT, report)
		for preset: String in ["generic_gamepad", "keyboard_mouse"]:
			var profile := load("res://resources/input_profiles/%s.tres" % preset) as InputProfile
			manager.set_active_profile(profile.duplicate(true))
			# Report exercises a real activation without routing away from the fixture.
			report.grab_focus()
			await _press_input(JOY_BUTTON_A, preset == "keyboard_mouse")
			var overlay := screen.get("_feedback_report") as PlaytestReport
			_expect(is_instance_valid(overlay) and overlay.visible, "%s activates the focused result action" % preset)
			if is_instance_valid(overlay):
				overlay.close()
			await process_frame
			_expect(root.gui_get_focus_owner() == report, "closing the report restores focus")
		presentation.queue_free()
		level.queue_free()
		await process_frame
	manager.set_active_profile(original)


func _result_neighbor(origin: Button, direction: JoyButton, target: Button) -> void:
	origin.grab_focus()
	await _press_input(direction)
	_expect(root.gui_get_focus_owner() == target, "%s leads across its row to %s" % [origin.name, target.name])


func _press_input(index: JoyButton, space := false) -> void:
	for down in [true, false]:
		var event: InputEvent
		if space:
			var key := InputEventKey.new()
			key.keycode = KEY_SPACE
			key.physical_keycode = KEY_SPACE
			key.pressed = down
			event = key
		else:
			var pad := InputEventJoypadButton.new()
			pad.device = 0
			pad.button_index = index
			pad.pressed = down
			event = pad
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame


func _test_teardown_without_leaks() -> void:
	var level := _make_level()
	var actors := Node.new(); actors.name = "Actors"; level.add_child(actors)
	await process_frame
	var presentation := _make_presentation(level, actors)
	var player := PLAYER_SCENE.instantiate() as CobiePlayer
	root.add_child(player)
	presentation.set_player(player)
	await process_frame
	var rain := presentation._player_weather
	_expect(rain != null and is_instance_valid(rain), "presentation owns bounded player weather while configured")
	presentation._exit_tree()
	await process_frame
	_expect(presentation._player_weather == null, "presentation clears player weather ownership during teardown")
	_expect(not player.has_meta(&"mission_presentation_weather"), "presentation clears player weather metadata during teardown")
	player.free()
	var director := presentation.get_audio_director()
	var bridge := presentation.get_combat_audio_bridge()
	var mobile := presentation.get_mobile_controls()
	presentation.queue_free()
	await process_frame
	_expect(not is_instance_valid(director), "mission presentation frees mission audio director")
	_expect(not is_instance_valid(bridge), "mission presentation frees combat audio bridge")
	_expect(not is_instance_valid(mobile), "mission presentation frees mobile controls")
	level.queue_free()
	await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _test_boss_defeat_replaces_obsolete_phase_captions() -> void:
	var level := _make_level()
	var actors := Node.new(); level.add_child(actors)
	var presentation := _make_presentation(level, actors)
	var hud := presentation.get_hud()
	presentation.on_boss_phase_caption("ARMOR PANELS BROKEN — HIT THE EXPOSED CORE", 3.0)
	presentation.on_boss_phase_caption("CHARGE ACTIVE — SIDESTEP", 3.0)
	presentation.on_boss_state_changed(&"defeated", 0.0)
	_expect(hud.get_caption_queue_size() == 0, "defeat clears queued obsolete combat instructions")
	_expect(hud.get_caption_text().contains("BOSS DEFEATED"), "defeat immediately replaces active phase instructions")
	presentation.queue_free()
	level.queue_free()
	await process_frame
	await process_frame
