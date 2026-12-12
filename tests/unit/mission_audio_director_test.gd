extends SceneTree

const PROFILE := preload("res://resources/audio/salmon_mission_audio.tres")
const LIBRARY := preload("res://resources/audio/mission_audio_library.tres")
const BOOKS := {
	"salmon_creek": 128, "vancouver_waterfront": 120,
	"mount_hood": 112, "ventura": 140, "moon": 100,
}

var failures: Array[String] = []


func _initialize() -> void: call_deferred("_run")


func _run() -> void:
	var director := MissionAudioDirector.new()
	director.playback_enabled = false
	root.add_child(director)
	_expect(director.configure(PROFILE, LIBRARY), "valid Salmon audio contract configures")
	_expect(director.owned_voice_count() == 3, "director owns exactly two music voices and one ambience voice")
	var states: Array[StringName] = [&"exploration", &"tension", &"combat", &"boss", &"victory"]
	for transition in 100:
		var state := states[transition % states.size()]
		_expect(director.request_state(state), "transition %d accepts %s" % [transition, state])
		_expect(director.current_state() == state, "transition %d records requested state" % transition)
		_expect(director.owned_voice_count() == 3, "transition %d does not allocate voices" % transition)
	_expect(director.set_zone_ambience(&"salmon_ambience_exterior"), "exterior ambience resolves")
	_expect(director.set_zone_ambience(&"salmon_ambience_tunnel"), "tunnel ambience resolves")
	_expect(not director.set_zone_ambience(&"missing_ambience"), "missing ambience fails closed")
	_expect(director.active_voice_count() <= 3, "active mission voices remain bounded")
	director.reset()
	_expect(director.active_voice_count() == 0, "reset stops every owned voice")
	_expect(director.owned_voice_count() == 3, "reset preserves the bounded pool")
	_test_all_maps(director)
	_test_mix(director)
	director.queue_free()
	# Fixed FPS can advance hundreds of simulated frames during one Dummy
	# audio callback. Allow three real mix intervals after this stress test.
	var deadline := Time.get_ticks_msec() + 300
	while Time.get_ticks_msec() < deadline:
		await process_frame
	if failures.is_empty():
		print("MISSION AUDIO DIRECTOR TESTS: PASS")
		quit(0)
		return
	for failure in failures: push_error(failure)
	quit(1)


func _test_all_maps(director: MissionAudioDirector) -> void:
	var seen_music: Dictionary = {}
	var seen_rooms: Dictionary = {}
	for key: String in BOOKS:
		var manifest := load("res://resources/content/%s_manifest.tres" % key) as ContentManifest
		var profile := manifest.audio_profile
		_expect(director.configure(profile, LIBRARY), "%s resolves a complete score" % key)
		var frames := roundi(16.0 * 60.0 * 44100.0 / int(BOOKS[key]))
		for state: StringName in MissionAudioDirector.STATES:
			_expect(director.request_state(state), "%s state %s resolves" % [key, state])
			var cue := director._wanted_music
			_expect(cue.bus == &"Music" and not cue.spatial, "%s belongs to the music bus" % cue.id)
			if state in [&"combat", &"boss", &"victory"]:
				_expect(cue.streams.size() >= 2, "%s has a distinct answer phrase" % cue.id)
			for stream: AudioStreamWAV in cue.streams:
				_expect(stream.loop_end == frames, "%s stays on its four-bar grid" % stream.resource_path)
				_expect(not seen_music.has(stream), "%s owns a distinct score" % cue.id)
				seen_music[stream] = true
		for zone: ZonePresentationProfile in manifest.zone_presentations:
			_expect(zone.ambience_cue_id in profile.ambience_cue_ids, "%s declares its zone sound" % zone.id)
			_expect(director.set_zone_ambience(zone.ambience_cue_id), "%s resolves ambience" % zone.id)
			var room := director._wanted_room
			_expect(seen_rooms.get(room, key) == key, "%s has local ambience" % key)
			seen_rooms[room] = key
	_expect(seen_music.size() == 49 and seen_rooms.size() == 20, "all 49 phrases and 20 rooms are reachable")


func _test_mix(director: MissionAudioDirector) -> void:
	# Exercise the real voices with deterministic mix steps. The diagnostic
	# probe separately captures sustained output from the audio device.
	director.set_process(false)
	director.playback_enabled = true
	_expect(director.configure(PROFILE, LIBRARY), "playback configures")
	_expect(director.request_state(&"tension"), "tension starts")
	_expect(director.set_zone_ambience(&"salmon_ambience_exterior"), "weather starts")
	director._process(0.2)
	_expect(director.active_voice_count() == 2, "one music and one ambience voice play")
	var original := director._music_players[director._active_music_index]
	director.request_state(&"exploration")
	director.request_state(&"tension")
	director.request_state(&"combat")
	director._process(0.01)
	_expect(director._playing_music.id == &"salmon_music_combat", "same-frame requests coalesce")
	_expect(director.active_voice_count() == 3, "two music and one ambience voice during crossfade")
	director._process(PROFILE.crossfade_seconds * 0.5)
	var incoming := director._music_players[director._active_music_index]
	_expect(absf(incoming.volume_db - (director._playing_music.volume_db - 3.01)) < 0.05 and
			absf(original.volume_db - (director._outgoing_db - 3.01)) < 0.05, "no midpoint dip")
	director.request_state(&"tension")
	director.request_state(&"boss")
	director.set_zone_ambience(&"salmon_ambience_shed")
	director._process(0.04)
	director.set_zone_ambience(&"salmon_ambience_arena")
	director._process(0.2)
	director._process(0.3)
	_expect(director._playing_music.id == &"salmon_music_boss", "latest request survives an interrupted fade")
	_expect(director._playing_room.id == &"salmon_ambience_arena", "latest doorway wins a short crossing")
	_expect(director.active_voice_count() == 2, "outgoing voice stops")
	director.set_retry_mode(true)
	director._process(0.4)
	_expect(director._music_players[director._active_music_index].volume_db < -20.0, "retry dims the score")
	director.set_retry_mode(false)
	director._process(0.4)
	_expect(is_equal_approx(director._music_players[director._active_music_index].volume_db,
			director._playing_music.volume_db), "retry restores mix")
	director.request_state(&"combat")
	director._process(0.01)
	_expect(director._phrase == 1, "returning to combat answers the prior phrase")
	director._process(0.35)
	director.request_state(&"victory")
	director._process(0.01)
	director._process(2.5)
	_expect(is_equal_approx(director._ambience_player.volume_db,
			director._playing_room.volume_db - 8.0), "weather drops behind the scorecard")
	director._music_players[director._active_music_index].stop()
	director._ambience_player.stop()
	director._process(0.033)
	_expect(director.active_voice_count() == 0, "capture teardown does not restart stopped loops")
	director.reset()
	_expect(director._next_section.is_empty(), "retry starts a clean arrangement")
	director.set_zone_ambience(&"salmon_ambience_tunnel")
	for transition in 100:
		director.request_state(MissionAudioDirector.STATES[transition % 5])
		director._process(0.037)
		_expect(director.active_voice_count() in [2, 3], "rapid transition %d retains both layers" % transition)
	director.reset()
	director._process(0.3)
	_expect(director.active_voice_count() == 0 and director.owned_voice_count() == 3, "reset cancels pending fades and retains pool")


func _expect(condition: bool, message: String) -> void:
	if not condition: failures.append(message)
