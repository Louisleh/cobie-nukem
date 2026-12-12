extends SceneTree
## Real-time headless score and room mix. No game scene or simulated input.
## Run through tools/run_godot_safe.sh with --headless --max-fps 60.
## An optional --dump-score writes stereo float32 to COBIE_TEST_SAVE_ROOT.

const PROFILE := preload("res://resources/audio/salmon_mission_audio.tres")
const LIBRARY := preload("res://resources/audio/mission_audio_library.tres")
const BRIDGE := preload("res://scenes/ui/combat_audio_bridge.tscn")
const ROUTE := [
	[0.0, &"tension", &"salmon_ambience_exterior"],
	[1.35, &"grab"],
	[3.2, &"combat"],
	[5.8, &"exploration", &"salmon_ambience_shed"],
	[6.9, &"mini_ball"],
	[7.9, &"combat", &"salmon_ambience_tunnel"],
	[9.3, &"pickup"],
	[10.9, &"exploration", &"salmon_ambience_lab"],
	[13.3, &"boss", &"salmon_ambience_arena"],
	[37.3, &"victory"],
	[40.8, &"seal"],
]
const DURATION := 61.0
var _failures: Array[String] = []
var _director: MissionAudioDirector
var _bridge: CombatAudioBridge
var _fx: AudioStreamPlayer
var _capture: AudioEffectCapture
var _dump: FileAccess
var _phrases: Array[int] = []
var _outro: Array[int] = []
var _frames := 0
var _gap := 0
var _longest_gap := 0
var _peak := 0.0
var _energy := 0.0
var _max_voices := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() != "headless":
		push_error("Use a headless Dummy audio driver.")
		quit(1)
		return
	if "--dump-score" in OS.get_cmdline_user_args():
		var destination := OS.get_environment("COBIE_TEST_SAVE_ROOT")
		if destination.is_empty():
			push_error("Dumping audio requires an isolated COBIE_TEST_SAVE_ROOT.")
			quit(1)
			return
		_dump = FileAccess.open(destination.path_join("score-stereo-f32.raw"), FileAccess.WRITE)
		if _dump == null:
			push_error("Cannot write score capture in isolated save root.")
			quit(1)
			return
	_director = MissionAudioDirector.new()
	root.add_child(_director)
	_bridge = BRIDGE.instantiate()
	root.add_child(_bridge)
	_fx = AudioStreamPlayer.new()
	_fx.bus = &"SFX"
	root.add_child(_fx)
	_capture = AudioEffectCapture.new()
	_capture.buffer_length = 1.0
	var effect_index := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, _capture)
	var rate := AudioServer.get_mix_rate()
	var deadline := Time.get_ticks_msec() + 95_000
	var event := 0
	var next_step := 0.24
	if not _director.configure(PROFILE, LIBRARY):
		_failures.append("Invalid mission score")
	var prior := ""
	while _frames < DURATION * rate and _failures.is_empty():
		var now := _frames / rate
		if Time.get_ticks_msec() > deadline:
			_failures.append("Audio mixer timed out")
			break
		while event < ROUTE.size() and ROUTE[event][0] <= now:
			_trigger(ROUTE[event])
			event += 1
		if now >= next_step and now < 15.0:
			var floor_id: StringName = {
				&"salmon_ambience_exterior": &"soil", &"salmon_ambience_shed": &"wood",
				&"salmon_ambience_tunnel": &"tunnel", &"salmon_ambience_lab": &"lab",
				&"salmon_ambience_arena": &"arena",
			}[_director.current_ambience_cue()]
			_bridge._on_surface_footstep(floor_id, false)
			next_step += 0.31
		await process_frame
		var voices := _director.active_voice_count()
		_max_voices = maxi(_max_voices, voices)
		if voices > 3 or _director.owned_voice_count() != 3:
			_failures.append("Exceeded the three mission voices")
		var cue := _director._playing_music
		if cue != null:
			var current := "%s/%d" % [cue.id, _director._phrase]
			if current != prior:
				print("MIX at %.3f s, %s, playhead %.3f s" % [now, current, _director._position])
				prior = current
				if cue.id == &"salmon_music_boss":
					_phrases.append(_director._phrase)
				elif cue.id == &"salmon_music_victory":
					_outro.append(_director._phrase)
		_read_buffer(rate)
	if _capture.get_discarded_frames() != 0:
		_failures.append("Mixer capture overrun")
	AudioServer.remove_bus_effect(0, effect_index)
	if _dump != null:
		_dump.close()
	_director.reset()
	_director.queue_free()
	_bridge.reset_gameplay_audio()
	_bridge.queue_free()
	_fx.stop()
	_fx.stream = null
	_fx.queue_free()
	if not _phrases.has(0) or not _phrases.has(1) or not _phrases.has(2):
		_failures.append("Long boss cue did not reach the answer and bridge")
	if _outro != [0, 1, 2, 1]:
		_failures.append("Fanfare should play once and lead into a two-part scorecard")
	var gap_ms := 1000.0 * _longest_gap / rate
	if gap_ms > 40.0 or _peak < 0.01 or _peak >= 1.0:
		_failures.append("Unexpected silence or hard clipping")
	print("MIX receipt ", JSON.stringify({
		"frames": _frames, "rate": rate, "longest_interior_gap_ms": gap_ms,
		"peak": _peak, "rms": sqrt(_energy / maxi(1, _frames)), "director_voices": _max_voices,
		"boss_phrases": _phrases, "outro": _outro, "failures": _failures,
	}))
	var drain := Time.get_ticks_msec() + 320
	while Time.get_ticks_msec() < drain:
		await process_frame
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _trigger(entry: Array) -> void:
	var state: StringName = entry[1]
	if state == &"mini_ball":
		_bridge._on_mini_ball(&"probe", 1, 5)
		return
	if state == &"pickup":
		_bridge._on_pickup("Probe")
		return
	if state == &"grab":
		_fx.stream = preload("res://assets/audio/set_pieces/salmon_facility/ball_grab.wav")
		_fx.volume_db = -5.5
		_fx.play()
		return
	if state == &"seal":
		_fx.stream = preload("res://assets/audio/ui/victory.wav")
		_fx.volume_db = 0.0
		_fx.play()
		return
	if state == &"victory":
		_fx.stream = preload("res://assets/audio/characters/cobie_bark_01.wav")
		_fx.volume_db = -7.0
		_fx.play()
	if entry.size() == 3 and not _director.set_zone_ambience(entry[2]):
		_failures.append("Missing room")
	if not _director.request_state(state):
		_failures.append("Missing music state")


func _read_buffer(rate: float) -> void:
	var available := _capture.get_frames_available()
	if available <= 0:
		return
	var samples := _capture.get_buffer(available)
	if _dump != null:
		_dump.store_buffer(samples.to_byte_array())
	for frame in samples:
		var amplitude := maxf(absf(frame.x), absf(frame.y))
		_energy += frame.length_squared() * 0.5
		_peak = maxf(amplitude, _peak)
		if amplitude < 0.000001 and _frames > rate * 0.5:
			_gap += 1
			_longest_gap = maxi(_longest_gap, _gap)
		else:
			_gap = 0
		_frames += 1
