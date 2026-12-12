class_name MissionPresentation
extends Node

signal restart_requested

const HUDScene = preload("res://scenes/ui/hud.tscn")
const PauseScene = preload("res://scenes/ui/pause_menu.tscn")
const DeathScene = preload("res://scenes/ui/death_screen.tscn")
const VictoryScene = preload("res://scenes/ui/victory_screen.tscn")
const CombatAudioScene = preload("res://scenes/ui/combat_audio_bridge.tscn")
const MobileControlsScene = preload("res://scenes/ui/mobile_controls.tscn")
const DefaultAudioProfile: MissionAudioProfile = preload("res://resources/audio/salmon_mission_audio.tres")
const MissionAudioLibrary: AudioCueLibrary = preload("res://resources/audio/mission_audio_library.tres")

var _hud: GameHUD
var _pause_menu: PauseMenu
var _death_screen: DeathScreen
var _victory_screen: VictoryScreen
var _combat_audio: CombatAudioBridge
var _mobile_controls: MobileControls
var _mission_audio_director: MissionAudioDirector
var _enemy_cues: MissionEnemyCueRouter
var _player: Node3D
var _actors: Node
var _level: Node
var _game_state: Node
var _mission_runtime: MissionRuntime
var _encounter_runner: EncounterRunner
var _configured := false
var _level_connected := false
var _runtime_connected := false
var _encounter_runner_connected := false
var _game_state_connected := false
var _last_zone: StringName = &""
var _current_audio_state: StringName = &""
var _opening_staged := false
var _player_weather: GeometryInstance3D
var _zone_actor_counts: Dictionary = {}
var _zone_ambience: Dictionary = {}
var _zone_profiles: Dictionary = {}
var _boss_zone_id: StringName = &""
var _initial_zone_id: StringName = &""
var _boss_display_name := ""

func configure(level: Node, content_manifest: ContentManifest, actors: Node, encounter_runner: EncounterRunner = null, mission_runtime: MissionRuntime = null, player: Node3D = null, game_state: Node = null, initial_zone_id: StringName = &"", boss_zone_id: StringName = &"", zone_ambience: Dictionary = {}, boss_display_name: String = "") -> bool:
	if level == null:
		return false
	if _configured and (_level != level or _mission_runtime != mission_runtime or _encounter_runner != encounter_runner):
		push_warning("MissionPresentation cannot be reconfigured with different runtime owners")
		return false
	_level = level
	_actors = actors
	_encounter_runner = encounter_runner
	_mission_runtime = mission_runtime
	_game_state = game_state if game_state != null else get_node_or_null("/root/GameState")
	_initial_zone_id = initial_zone_id
	_boss_zone_id = boss_zone_id
	_boss_display_name = _resolve_boss_display_name(level, boss_display_name, boss_zone_id)
	_zone_ambience.clear()
	_zone_profiles.clear()
	for raw_zone_id: Variant in zone_ambience:
		_zone_ambience[StringName(raw_zone_id)] = StringName(zone_ambience[raw_zone_id])
	if content_manifest != null:
		for profile: ZonePresentationProfile in content_manifest.zone_presentations:
			if profile != null:
				_zone_ambience[profile.zone_id] = profile.ambience_cue_id
				_zone_profiles[profile.zone_id] = profile

	if _hud == null:
		_create_presentation_nodes()
	if not _configured:
		_connect_level(level)
		_combat_audio.bind_level(level)
		_connect_runtime(mission_runtime)
		_connect_encounter_runner(encounter_runner)
		_connect_game_state(_game_state)
		_configure_audio(content_manifest)
		_configured = true

	set_player(player)
	if _actors != null:
		_bind_existing_enemies()

	if _last_zone != &"":
		_apply_zone_state(_last_zone)
	elif _initial_zone_id != &"":
		_apply_zone_state(_initial_zone_id)
	_request_audio_state(&"exploration")
	return true

func set_player(player: Node3D) -> void:
	if _player == player:
		return
	if _player != null and _player.has_signal("died") and _player.died.is_connected(on_player_died):
		_player.died.disconnect(on_player_died)
	_player = player
	if _player == null:
		if _mobile_controls != null:
			_mobile_controls.bind_player(null)
		return
	if _hud != null: _hud.bind_player(_player)
	if _combat_audio != null: _combat_audio.bind_player(_player)
	if _mobile_controls != null: _mobile_controls.bind_player(_player)
	if _player is CobiePlayer:
		_add_player_weather()
	if _player.has_signal("died"):
		_player.died.connect(on_player_died)

func bind_warning_enemy(enemy: Node) -> void:
	if _enemy_cues != null:
		_enemy_cues.bind_enemy(enemy)

func bind_warning_enemies() -> void:
	if _actors == null:
		return
	for actor in _actors.get_children():
		bind_warning_enemy(actor)

func on_zone_entered(zone_id: StringName, _title: String) -> void:
	_last_zone = zone_id
	_apply_zone_state(zone_id)
	# A Retry can re-enter a zone whose actors have already been restored.
	if int(_zone_actor_counts.get(zone_id, 0)) == 0:
		_request_audio_state(&"exploration")
	elif zone_id == _boss_zone_id:
		_request_audio_state(&"boss")
	else:
		_request_audio_state(&"tension" if zone_id == _initial_zone_id and _opening_staged else &"combat")

func on_objective_changed(text: String) -> void:
	if _hud == null:
		return
	_hud.show_objective(text)
	_hud.show_objective_caption(text, 2.0)

func on_secret_found(_id: StringName, title: String, found: int, total: int) -> void:
	if _hud != null:
		_hud.show_secret("SECRET: %s (%d/%d)" % [title, found, total])
	if _combat_audio != null:
		_combat_audio.play_cobie_bark()

func on_narrative_message(text: String, duration: float) -> void:
	if _hud != null:
		# One event occupies one channel. Preserve essential pickup and room
		# messages when subtitles are off. Dialogue can use the lower caption.
		if text.begins_with("COBIE:") or text.begins_with("PA:"):
			_hud.show_caption(text, GameHUD.CaptionCategory.NARRATIVE, duration)
		else:
			_hud.show_notification(text, -1)

func on_checkpoint_caption(message: String) -> void:
	if _hud != null:
		if _hud.notification_label.text == message and _hud.notification_label.modulate.a > 0.0:
			return
		_hud.show_checkpoint_caption(message)

func on_boss_phase_caption(message: String, duration: float) -> void:
	if _hud != null:
		_hud.show_boss_phase_caption(message, duration)

func on_boss_state_changed(state: StringName, fraction: float) -> void:
	if _hud != null:
		_hud.set_boss_state(_boss_display_name, state, fraction)
		if state in [&"defeated", &"DESTROYED"]:
			# Phase instructions become false at defeat, including queued warnings.
			_hud.clear_captions()
			_hud.show_boss_phase_caption("BOSS DEFEATED — STAND CLEAR", 2.8)

func play_spatial_cue(cue_id: StringName, world_position: Vector3) -> bool:
	return _enemy_cues != null and _enemy_cues.play_at(cue_id, world_position)

func on_player_died(_source: Node) -> void:
	if _mission_audio_director != null:
		_mission_audio_director.set_retry_mode(true)
	if _mobile_controls != null:
		_mobile_controls.release_all()
	if _pause_menu != null:
		_pause_menu.close_for_death()
	var game_state := get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.mark_game_over()
	if _death_screen != null:
		_death_screen.show_death()

func celebrate_reward() -> void:
	if _hud != null:
		_hud.clear_captions()
		_hud.show_objective("GOLDEN BALL RECOVERED")
	# The claim deserves an audible beat in the world before the score screen.
	if _combat_audio != null:
		_combat_audio.play_cobie_bark()
	_request_audio_state(&"victory")


func on_level_completed(summary: Dictionary) -> void:
	# Only the final sheet owns A and Space. The earlier reward beat stays playable.
	if is_instance_valid(_player):
		_player.set_process_input(false)
		_player.set_process_unhandled_input(false)
		_player.set_physics_process(false)
	if _hud != null:
		_hud.visible = false
	if _pause_menu != null:
		_pause_menu.set_suppressed(true)
		_pause_menu.visible = false
	if _victory_screen != null:
		_victory_screen.show_summary(summary)
	# The Golden Ball claim has its own bark. Let the verdict stamp answer it.
	if _combat_audio != null and _current_audio_state != &"victory":
		_combat_audio.play_cobie_bark()
	_request_audio_state(&"victory")

func on_actor_spawned(enemy: Node, definition: EncounterDefinition) -> void:
	bind_warning_enemy(enemy)
	if definition == null:
		return
	var zone_id := definition.zone_id
	var current_count := int(_zone_actor_counts.get(zone_id, 0))
	_zone_actor_counts[zone_id] = current_count + 1
	if zone_id == _boss_zone_id:
		_request_audio_state(&"boss")
		return
	# A grace-staged opening has spawned actors, but none can threaten the player
	# until its level owner wakes them by contact, firing, or the timeout.
	if zone_id == _initial_zone_id and _opening_staged:
		return
	if zone_id == _last_zone and _current_audio_state in [&"exploration", &"tension"]:
		_request_audio_state(&"combat")

func on_staged_encounter_activated(zone_id: StringName) -> void:
	if zone_id == _initial_zone_id:
		_opening_staged = false
	if zone_id == _last_zone and int(_zone_actor_counts.get(zone_id, 0)) > 0:
		_request_audio_state(&"combat")

func on_actor_defeated(_enemy: Node, definition: EncounterDefinition) -> void:
	if definition == null:
		return
	var zone_id := definition.zone_id
	var current_count := int(_zone_actor_counts.get(zone_id, 0))
	current_count = maxi(0, current_count - 1)
	_zone_actor_counts[zone_id] = current_count
	if zone_id == _boss_zone_id and current_count == 0:
		return
	if zone_id == _last_zone and current_count <= 0:
		_request_audio_state(&"tension")

func on_encounter_started(definition: EncounterDefinition) -> void:
	if definition == null:
		return
	if definition.zone_id == _initial_zone_id:
		_opening_staged = definition.opening_grace_seconds > 0.0
	_request_audio_state(&"boss" if definition.zone_id == _boss_zone_id else &"tension")

func on_encounter_completed(definition: EncounterDefinition) -> void:
	_end_encounter_audio(definition, &"exploration")

func on_encounter_failed(definition: EncounterDefinition, _reason: String) -> void:
	_end_encounter_audio(definition, &"tension")

func _end_encounter_audio(definition: EncounterDefinition, state: StringName) -> void:
	if definition == null:
		return
	var zone_id := definition.zone_id
	_zone_actor_counts.erase(zone_id)
	if zone_id == _last_zone:
		_request_audio_state(state)
		_apply_zone_state(zone_id)

func bind_restart_requests(callback: Callable) -> void:
	if not restart_requested.is_connected(callback):
		restart_requested.connect(callback)

func reset_for_checkpoint() -> void:
	var game_state := get_node_or_null("/root/GameState")
	if game_state != null and game_state.phase == game_state.Phase.GAME_OVER:
		game_state.set_paused(false)
	if _hud != null:
		_hud.clear_captions()
		_hud.show_notification("", -1)
	if _combat_audio != null:
		_combat_audio.reset_gameplay_audio()
	if _pause_menu != null:
		_pause_menu.set_suppressed(false)
	if _death_screen != null:
		_death_screen.visible = false
	if _mobile_controls != null:
		_mobile_controls.release_all()
	if _enemy_cues != null:
		_enemy_cues.stop_all()
	_zone_actor_counts.clear()
	_opening_staged = false
	if _mission_audio_director != null:
		_mission_audio_director.set_retry_mode(false)
	_current_audio_state = &""
	_request_audio_state(&"exploration")
	if _last_zone != &"":
		_apply_zone_state(_last_zone)

func is_pause_suppressed() -> bool:
	return _pause_menu != null and _pause_menu._suppressed

func bound_enemy_count() -> int:
	return 0 if _enemy_cues == null else _enemy_cues.bound_enemy_count()

func is_enemy_bound(enemy: Node) -> bool:
	return _enemy_cues != null and _enemy_cues.is_enemy_bound(enemy)

func get_hud() -> GameHUD:
	return _hud

func get_pause_menu() -> PauseMenu:
	return _pause_menu

func get_death_screen() -> DeathScreen:
	return _death_screen

func get_victory_screen() -> VictoryScreen:
	return _victory_screen

func get_combat_audio_bridge() -> CombatAudioBridge:
	return _combat_audio

func get_mobile_controls() -> MobileControls:
	return _mobile_controls

func get_audio_director() -> MissionAudioDirector:
	return _mission_audio_director

func add_player_rain() -> void:
	# Backward-compatible entry point for older Rain City hosts. New missions
	# select their weather from ZonePresentationProfile.
	_add_player_weather()
	_configure_player_weather(&"rain")

func _create_presentation_nodes() -> void:
	_hud = HUDScene.instantiate() as GameHUD
	_pause_menu = PauseScene.instantiate() as PauseMenu
	_death_screen = DeathScene.instantiate() as DeathScreen
	_victory_screen = VictoryScene.instantiate() as VictoryScreen
	_combat_audio = CombatAudioScene.instantiate() as CombatAudioBridge
	_mobile_controls = MobileControlsScene.instantiate() as MobileControls
	add_child(_hud)
	add_child(_pause_menu)
	add_child(_death_screen)
	add_child(_victory_screen)
	add_child(_combat_audio)
	_hud.get_node("Root").add_child(_mobile_controls)
	_hud.bind_mobile_controls(_mobile_controls)
	if _pause_menu != null:
		_pause_menu.restart_requested.connect(_on_pause_restart)
	if _death_screen != null:
		_death_screen.retry_requested.connect(_on_pause_restart)
	if _mobile_controls != null:
		_mobile_controls.release_all()
	_mission_audio_director = MissionAudioDirector.new()
	_mission_audio_director.name = "MissionAudioDirector"
	add_child(_mission_audio_director)
	_enemy_cues = MissionEnemyCueRouter.new()
	_enemy_cues.name = "MissionEnemyCueRouter"
	add_child(_enemy_cues)
	_enemy_cues.configure(_hud, MissionAudioLibrary)

func _on_pause_restart() -> void:
	restart_requested.emit()

func _connect_level(level: Node) -> void:
	if _level_connected:
		return
	if level.has_signal("zone_entered"):
		level.zone_entered.connect(on_zone_entered)
	if level.has_signal("narrative_message"):
		level.narrative_message.connect(on_narrative_message)
	if level.has_signal("objective_changed"):
		level.objective_changed.connect(on_objective_changed)
	if level.has_signal("secret_found"):
		level.secret_found.connect(on_secret_found)
	if level.has_signal("boss_phase_caption"):
		level.boss_phase_caption.connect(on_boss_phase_caption)
	if level.has_signal("boss_state_changed"):
		level.boss_state_changed.connect(on_boss_state_changed)
	_level_connected = true

func _connect_runtime(runtime: MissionRuntime) -> void:
	if runtime == null or _runtime_connected:
		return
	runtime.actor_spawned.connect(on_actor_spawned)
	runtime.actor_defeated.connect(on_actor_defeated)
	runtime.encounter_completed.connect(on_encounter_completed)
	runtime.encounter_failed.connect(on_encounter_failed)
	_runtime_connected = true

func _connect_encounter_runner(runner: EncounterRunner) -> void:
	if runner == null or _encounter_runner_connected:
		return
	runner.encounter_started.connect(on_encounter_started)
	_encounter_runner_connected = true

func _connect_game_state(state_node: Node) -> void:
	if state_node == null or _game_state_connected:
		return
	if state_node.has_signal("run_ended"):
		state_node.run_ended.connect(on_level_completed)
		_game_state_connected = true

func _configure_audio(content_manifest: ContentManifest) -> void:
	var profile := DefaultAudioProfile
	if content_manifest != null and content_manifest.audio_profile != null:
		profile = content_manifest.audio_profile
	if not _mission_audio_director.configure(profile, MissionAudioLibrary):
		push_warning("MissionPresentation could not configure audio director")

func _request_audio_state(state: StringName) -> void:
	if state == _current_audio_state or _current_audio_state == &"victory":
		return
	if _mission_audio_director != null and _mission_audio_director.request_state(state):
		_current_audio_state = state

func _apply_zone_state(zone_id: StringName) -> void:
	_apply_zone_render_profile(_zone_profiles.get(zone_id) as ZonePresentationProfile)
	var cue_id: StringName = _zone_ambience.get(zone_id, &"")
	if cue_id != &"" and _mission_audio_director != null:
		_mission_audio_director.set_zone_ambience(cue_id)

func _apply_zone_render_profile(profile: ZonePresentationProfile) -> void:
	if profile == null or _level == null:
		return
	var environment := _level.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if environment != null and environment.environment != null:
		environment.environment.fog_enabled = profile.fog_enabled
		environment.environment.fog_light_color = profile.fog_color
		environment.environment.fog_density = profile.fog_density
	if _player_weather != null and is_instance_valid(_player_weather):
		var quality := get_node_or_null("/root/QualityManager")
		var quality_cap: int = 420 if quality == null or quality.current == null else quality.current.particle_budget
		var budget := mini(profile.particle_budget, quality_cap)
		if profile.weather in [&"rain", &"snow", &"storm"] and _player_weather.amount != budget:
			_player_weather.amount = budget
		_configure_player_weather(profile.weather)

func _add_player_weather() -> void:
	if _player == null or _player.has_meta(&"mission_presentation_weather"):
		return
	var quality := get_node_or_null("/root/QualityManager")
	var weather_amount := 420 if quality == null or quality.current == null else mini(420, quality.current.particle_budget)
	var weather := MissionWeatherParticles.create(_uses_cpu_particles(), weather_amount)
	_player.add_child(weather)
	_player.set_meta(&"mission_presentation_weather", true)
	_player_weather = weather

func _configure_player_weather(weather_id: StringName) -> void:
	if _player_weather == null or not is_instance_valid(_player_weather):
		return
	MissionWeatherParticles.configure(_player_weather, weather_id)


func _uses_cpu_particles() -> bool:
	return ParticleBackend.requires_cpu_particles()


func _bind_existing_enemies() -> void:
	if _actors == null:
		return
	for actor in _actors.get_children():
		bind_warning_enemy(actor)

func _resolve_boss_display_name(level: Node, configured_name: String, boss_zone_id: StringName) -> String:
	var requested: String = configured_name.strip_edges()
	if not requested.is_empty():
		return requested.to_upper()
	if level == null:
		return &""
	if level.has_meta(&"boss_display_name"):
		var meta_name: Variant = level.get_meta(&"boss_display_name")
		if meta_name is String:
			var text: String = (meta_name as String).strip_edges()
			if not text.is_empty():
				return text.to_upper()
	# Mission-specific names are configuration, not shared presentation policy.
	# Retain a neutral fallback only for legacy or test hosts.
	if boss_zone_id != &"":
		return "BOSS"
	return &""

func _exit_tree() -> void:
	if _player != null and is_instance_valid(_player):
		_player.remove_meta(&"mission_presentation_weather")
	if _player_weather != null and is_instance_valid(_player_weather):
		_player_weather.emitting = false
		_player_weather.queue_free()
	_player_weather = null
	if _combat_audio != null:
		_combat_audio.reset_gameplay_audio()
	if _mobile_controls != null:
		_mobile_controls.release_all()
	if _mission_audio_director != null:
		_mission_audio_director.reset()
	if _enemy_cues != null:
		_enemy_cues.stop_all()
