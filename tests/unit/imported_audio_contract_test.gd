extends SceneTree

const LIBRARY_PATH := "res://resources/audio/production_audio_library.tres"
const MISSION_LIBRARY_PATH := "res://resources/audio/mission_audio_library.tres"
const BRIDGE_SCENE := preload("res://scenes/ui/combat_audio_bridge.tscn")
const WEAPON_SCENES := [
	"res://scenes/weapons/pawstol.tscn",
	"res://scenes/weapons/barkshot.tscn",
	"res://scenes/weapons/fetch_launcher.tscn",
]

class RecordingSamples extends SampleAudioEmitter:
	var played: Array[StringName] = []

	func play(cue_id: StringName) -> bool:
		played.append(cue_id)
		return true


class AudioTestPlayer extends CharacterBody3D:
	var current_weapon_index := 0


var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var library := load(LIBRARY_PATH) as AudioCueLibrary
	_expect(library != null, "production audio library loads")
	if library == null:
		_finish()
		return
	_expect(library.validation_errors().is_empty(), "cue contracts are valid: %s" % [library.validation_errors()])
	var required: Array[StringName] = []
	for weapon in [&"pawstol", &"barkshot", &"fetch_launcher"]:
		for suffix in [&"shot", &"mechanical", &"reload_start", &"reload_step", &"reload_complete", &"empty", &"switch"]:
			required.append(StringName("%s_%s" % [weapon, suffix]))
	required.append_array([&"enemy_alert", &"enemy_attack", &"enemy_hurt", &"enemy_death"])
	required.append_array([&"footstep_soil", &"footstep_concrete", &"footstep_wood", &"footstep_metal"])
	var ids := library.cue_ids()
	for cue_id in required:
		_expect(cue_id in ids, "required cue is authored: %s" % cue_id)
	_expect(ids.size() == required.size(), "library contains the intended 29 bounded cue families")

	var hashes: Dictionary = {}
	var stream_count := 0
	for cue in library.cues:
		_expect(cue.maximum_polyphony <= 6, "%s has bounded polyphony" % cue.id)
		for stream in cue.streams:
			stream_count += 1
			_expect(stream is AudioStreamWAV, "%s uses a low-latency WAV" % cue.id)
			if stream is AudioStreamWAV:
				var wav := stream as AudioStreamWAV
				_expect(not wav.stereo, "%s is mono for consistent first-person/spatial playback" % stream.resource_path)
				_expect(wav.mix_rate == 44100, "%s uses the authored 44.1 kHz rate" % stream.resource_path)
				_expect(wav.get_length() <= 1.0, "%s remains a short Web-safe SFX" % stream.resource_path)
			var digest := FileAccess.get_sha256(stream.resource_path)
			_expect(not hashes.has(digest), "variation is byte-distinct: %s" % stream.resource_path)
			hashes[digest] = stream.resource_path
	_expect(stream_count == 60, "all 60 authored variations are imported")
	var mission_library := load(MISSION_LIBRARY_PATH) as AudioCueLibrary
	_expect(mission_library != null, "mission audio library loads")
	if mission_library != null:
		_expect(mission_library.validation_errors().is_empty(), "mission cue contracts are valid: %s" % [mission_library.validation_errors()])
		var mission_ids := mission_library.cue_ids()
		for cue_id in [&"salmon_music_exploration", &"salmon_music_tension", &"salmon_music_combat", &"salmon_music_boss", &"salmon_music_victory", &"vancouver_music_exploration", &"vancouver_music_tension", &"vancouver_music_combat", &"vancouver_music_boss", &"vancouver_music_victory", &"walker_windup", &"salmon_facility_relay", &"salmon_ambience_shed", &"salmon_ambience_exterior", &"salmon_ambience_tunnel", &"salmon_ambience_lab", &"salmon_ambience_arena", &"vancouver_ambience_dock", &"vancouver_ambience_terminal", &"vancouver_ambience_harbour", &"cobie_bark", &"hound_vocal", &"walker_vocal", &"rain_city_gull_mark", &"rain_city_gull_dive", &"rain_city_gull_death", &"rain_city_shield_brace", &"rain_city_shield_open", &"rain_city_shield_break", &"rain_city_convoy_move", &"rain_city_module_break", &"rain_city_convoy_defeat"]:
			_expect(cue_id in mission_ids, "mission cue is authored: %s" % cue_id)
		for cue in mission_library.cues:
			_expect(cue.maximum_polyphony <= 2, "%s has a strict mission voice bound" % cue.id)
			if String(cue.id).begins_with("footstep_") or cue.id == &"mini_ball":
				_expect(cue.streams.size() == 3, "%s has three variations" % cue.id)
			for stream in cue.streams:
				_expect(stream is AudioStreamWAV, "%s uses imported WAV playback" % cue.id)
				if stream is AudioStreamWAV:
					var mission_wav := stream as AudioStreamWAV
					_expect(not mission_wav.stereo, "%s remains mono" % stream.resource_path)
					_expect(mission_wav.mix_rate == 44100, "%s uses 44.1 kHz" % stream.resource_path)
					_expect(mission_wav.get_length() <= 10.0, "%s stays within the Web mission-bed budget" % stream.resource_path)
					if cue.bus in [&"Music", &"Ambience"]:
						_expect(mission_wav.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s continues beyond its first phrase" % stream.resource_path)
						_expect(mission_wav.loop_begin == 0 and mission_wav.loop_end > 0 and
								mission_wav.loop_end == roundi(mission_wav.get_length() * mission_wav.mix_rate),
								"%s loops the entire imported waveform" % stream.resource_path)
					else:
						_expect(mission_wav.loop_mode == AudioStreamWAV.LOOP_DISABLED, "%s is a one-shot" % stream.resource_path)

	# Exercise the real bridge callbacks rather than only proving files exist.
	var bridge := BRIDGE_SCENE.instantiate() as CombatAudioBridge
	root.add_child(bridge)
	await process_frame
	var weapon_nodes: Array[WeaponBase] = []
	for scene_path in WEAPON_SCENES:
		var weapon := (load(scene_path) as PackedScene).instantiate() as WeaponBase
		root.add_child(weapon)
		weapon_nodes.append(weapon)
		await process_frame
		bridge._on_weapon_fired(weapon, false)
		bridge._on_weapon_dry_fired(weapon)
		bridge._on_weapon_reload_started(weapon, 0.9)
		bridge._on_weapon_reload_step(weapon)
		bridge._on_weapon_reload_finished(weapon)
		bridge._play_weapon_lifecycle(weapon, "_switch", ProceduralAudio.Cue.RELOAD_START, -4.0)
		for suffix in [&"shot", &"mechanical", &"empty", &"reload_start", &"reload_step", &"reload_complete", &"switch"]:
			var cue_id := StringName("%s_%s" % [weapon.definition.id, suffix])
			_expect(bridge.samples.voice_count(cue_id) == 1, "bridge routes %s to imported playback" % cue_id)
	for surface in [&"soil", &"concrete", &"wood", &"metal"]:
		bridge._on_surface_footstep(surface, false)
		_expect(bridge.samples.voice_count(StringName("footstep_%s" % surface)) == 1, "surface footstep routes to %s samples" % surface)
	_test_route_surfaces(bridge)
	_expect(bridge.samples.play_at(&"enemy_alert", Vector3(2.0, 1.0, -3.0)), "enemy cue accepts positional playback")
	_expect(bridge.samples.voice_count(&"enemy_alert", true) == 1, "enemy playback uses a bounded 3D voice")
	_expect(bridge.samples.play_at(&"enemy_attack", Vector3(2.0, 1.0, -3.0)), "enemy attacks use authored positional playback")
	_expect(bridge.samples.voice_count(&"enemy_attack", true) == 1, "enemy attack playback uses a bounded 3D voice")
	_expect(bridge.samples.registered_cue_count() == required.size() + mission_library.cue_ids().size(), "scene installs production and mission cue libraries")
	_expect(bridge.play_cobie_bark(), "bridge routes original nonverbal Cobie barks")
	_expect(bridge.samples.play_at(&"hound_vocal", Vector3.ZERO), "Hound family uses bounded positional playback")
	_expect(bridge.samples.play_at(&"walker_vocal", Vector3.ZERO), "Walker family uses bounded positional playback")
	for weapon in weapon_nodes:
		weapon.queue_free()
	bridge.queue_free()
	for frame in 12:
		await process_frame
	var quality := root.get_node_or_null("QualityManager")
	if quality != null:
		quality.apply_profile(quality.WEB)
		var capped_bridge := BRIDGE_SCENE.instantiate() as CombatAudioBridge
		root.add_child(capped_bridge)
		await process_frame
		for cue in library.cues:
			if cue.spatial:
				capped_bridge.samples.play_at(cue.id, Vector3.ZERO)
			else:
				capped_bridge.samples.play(cue.id)
		_expect(capped_bridge.samples.total_voice_count() <= quality.WEB.audio_voice_budget, "Web profile bounds concurrent imported-audio voices")
		capped_bridge.queue_free()
		quality.apply_profile(quality.NATIVE)
		for frame in 12:
			await process_frame
	await _test_pawstol_burst_audio()
	_finish()


func _test_route_surfaces(bridge: CombatAudioBridge) -> void:
	var installed := bridge.samples
	var recorded := RecordingSamples.new()
	bridge.samples = recorded
	var floors := {
		"soil": ["soil"], "wood": ["wood", "timber_pier"], "arena": ["arena"],
		"tunnel": ["tunnel"], "lab": ["lab", "ice", "insulated_floor"],
		"metal": ["metal", "steel", "marina_steel", "offshore_metal"],
		"concrete": ["concrete", "stone", "asphalt", "promenade_concrete"],
		"snow": ["packed_snow", "powder"], "sand": ["wet_sand"],
		"regolith": ["regolith", "crater_basalt"],
	}
	for material: String in floors:
		var cue := StringName("footstep_" + material)
		_expect(installed._by_id.has(cue), "sample library contains %s" % cue)
		for surface: String in floors[material]:
			recorded.played.clear()
			bridge._on_surface_footstep(StringName(surface), true)
			_expect(recorded.played == [cue], "route floor %s plays %s" % [surface, cue])
	bridge.samples = installed
	recorded.free()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print("PASS: imported audio contract")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _test_pawstol_burst_audio() -> void:
	var player := AudioTestPlayer.new()
	var head := Node3D.new()
	head.name = "Head"
	player.add_child(head)
	var camera := Camera3D.new()
	camera.name = "Camera"
	head.add_child(camera)
	var mount := Node3D.new()
	mount.name = "WeaponMount"
	camera.add_child(mount)
	var weapon := (load(WEAPON_SCENES[0]) as PackedScene).instantiate() as Pawstol
	weapon.camera = camera
	mount.add_child(weapon)
	root.add_child(player)
	var bridge := BRIDGE_SCENE.instantiate() as CombatAudioBridge
	root.add_child(bridge)
	var recorded := RecordingSamples.new()
	bridge.add_child(recorded)
	bridge.samples = recorded
	bridge.bind_player(player)
	var triggers: Array[bool] = []
	weapon.fired.connect(func(_weapon: WeaponBase, secondary: bool) -> void: triggers.append(secondary))
	weapon.enabled = true
	await create_timer(0.25).timeout
	var initial_ammo := weapon.ammo
	_expect(weapon.fire_secondary(), "Pawstol burst starts")
	_expect(recorded.played.count(&"pawstol_shot") == 1, "burst starts with one immediate shot cue")
	await create_timer(0.20).timeout
	_expect(weapon._shot_sequence == 3, "burst resolves three actual rounds")
	_expect(recorded.played.count(&"pawstol_shot") == 3, "each burst round routes its existing shot cue")
	_expect(recorded.played.count(&"pawstol_mechanical") == 3, "each burst round retains its mechanical layer")
	_expect(triggers.size() == 1 and triggers[0], "burst preserves one secondary trigger event")
	_expect(weapon.ammo == initial_ammo - weapon.definition.ammo_per_secondary, "burst debits ammo once")
	await create_timer(0.35).timeout
	recorded.played.clear()
	_expect(weapon.fire_secondary(), "cancellation burst starts")
	weapon.enabled = false
	await create_timer(0.20).timeout
	_expect(recorded.played.count(&"pawstol_shot") == 1, "holstering cancels follow-up audio")
	_expect(weapon._shot_sequence == 4, "holstering also cancels follow-up rounds")
	weapon.enabled = true
	await create_timer(0.30).timeout
	recorded.played.clear()
	_expect(weapon.fire_primary(), "primary remains available after holstering")
	await create_timer(0.20).timeout
	_expect(recorded.played.count(&"pawstol_shot") == 1, "primary emits exactly one shot cue")
	_expect(triggers.size() == 3 and not triggers[2], "follow-up audio never adds trigger metric events")
	player.queue_free()
	bridge.queue_free()
	await process_frame
