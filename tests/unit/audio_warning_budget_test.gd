extends SceneTree

const WEB_PROFILE := preload("res://resources/quality/web_ipad.tres")
const MISSION_LIBRARY := preload("res://resources/audio/mission_audio_library.tres")
const WALKER := preload("res://resources/enemies/animal_control_walker.tres")
const WARM_LOCAL := &"probe_warm_local"
const WARM_SPATIAL := &"probe_warm_spatial"

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var quality := root.get_node_or_null("QualityManager")
	if quality == null:
		push_error("Audio probe requires the production QualityManager")
		quit(1)
		return
	quality.apply_profile(WEB_PROFILE)
	var cap: int = WEB_PROFILE.audio_voice_budget
	var critical: StringName = WALKER.telegraph_sound
	var emitter := SampleAudioEmitter.new()
	emitter.library = MISSION_LIBRARY
	for index in cap:
		emitter.cues.append(_fixture_cue(StringName("probe_filler_%02d" % index), index % 2 == 1))
	emitter.cues.append(_fixture_cue(WARM_LOCAL, false))
	var near_enemy := _fixture_cue(WARM_SPATIAL, true)
	near_enemy.bus = &"Enemies"
	emitter.cues.append(near_enemy)
	root.add_child(emitter)

	var warnings := SampleAudioEmitter.new()
	warnings.library = MISSION_LIBRARY
	root.add_child(warnings)
	var unsupported := not emitter.play(WARM_LOCAL) or not emitter.play_at(WARM_SPATIAL, Vector3.ZERO)
	var enemy_headroom := false
	for voice in emitter.get_children():
		if voice is AudioStreamPlayer3D and voice.playing:
			enemy_headroom = voice.bus == &"Enemies" and voice.max_db <= -9.0
	await _drain_audio()
	emitter.stop_all()
	warnings.stop_all()
	await _drain_audio()
	var filled := _fill(emitter, cap)
	var at_cap := _active_voices(emitter) + _active_voices(warnings)
	var cold_critical_started := warnings.play_at(critical, Vector3.ZERO)
	var spatial_headroom := false
	for voice in warnings.get_children():
		if voice is AudioStreamPlayer3D and voice.playing:
			spatial_headroom = voice.max_db <= -3.0
	var after_cold := _active_voices(emitter) + _active_voices(warnings)
	var warm_local_started := emitter.play(WARM_LOCAL)
	var warm_spatial_started := emitter.play_at(WARM_SPATIAL, Vector3.ZERO)
	var after_warm := _active_voices(emitter) + _active_voices(warnings)

	await _drain_audio()
	emitter.stop_all()
	warnings.stop_all()
	await _drain_audio()
	var critical_available := warnings.play_at(critical, Vector3.ZERO)
	await _drain_audio()
	emitter.stop_all()
	warnings.stop_all()
	await _drain_audio()
	var refilled := _fill(emitter, cap)
	var before_warm_critical := _active_voices(emitter) + _active_voices(warnings)
	var warm_critical_started := warnings.play_at(critical, Vector3.ZERO)
	var after_warm_critical := _active_voices(emitter) + _active_voices(warnings)
	print("SALMON_AUDIO_VOICE_PROBE ", JSON.stringify({
		"quality": WEB_PROFILE.resource_path,
		"cap": cap,
		"critical_cue": critical,
		"spatial_headroom": spatial_headroom,
		"enemy_headroom": enemy_headroom,
		"filler_started": filled,
		"active_before_cold": at_cap,
		"cold_critical_started": cold_critical_started,
		"active_after_cold": after_cold,
		"warm_local_started": warm_local_started,
		"warm_spatial_started": warm_spatial_started,
		"active_after_warm": after_warm,
		"critical_available_below_cap": critical_available,
		"refill_started": refilled,
		"active_before_warm_critical": before_warm_critical,
		"warm_critical_started": warm_critical_started,
		"active_after_warm_critical": after_warm_critical,
	}))
	await _drain_audio()
	emitter.stop_all()
	warnings.stop_all()
	await _drain_audio()
	var detached_emitter: WeakRef = weakref(emitter)
	emitter.queue_free()
	warnings.queue_free()
	await _drain_audio()
	var valid := not unsupported and filled == cap and at_cap == cap
	valid = valid and critical_available and refilled == cap and before_warm_critical == cap
	valid = valid and cold_critical_started and after_cold == cap
	valid = valid and not warm_local_started and not warm_spatial_started and after_warm == cap
	valid = valid and warm_critical_started and after_warm_critical == cap
	valid = valid and detached_emitter.get_ref() == null
	if not valid:
		push_error("Warning playback must preempt an ordinary voice and keep the active Web/iPad cap.")
	if not spatial_headroom or not enemy_headroom:
		push_error("Nearby effects must leave headroom for the listener and priority warnings.")
		valid = false
	quit(0 if valid else 1)


func _drain_audio() -> void:
	# Leave the audio server real time to consume queued play/stop work, even when
	# a diagnostic engine invocation advances simulation with fixed FPS.
	var deadline := Time.get_ticks_msec() + 180
	while Time.get_ticks_msec() < deadline:
		await process_frame


func _fixture_cue(id: StringName, spatial: bool) -> AudioCueSet:
	var cue := AudioCueSet.new()
	cue.id = id
	cue.spatial = spatial
	cue.maximum_polyphony = 1
	cue.pitch_min = 1.0
	cue.pitch_max = 1.0
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 8000
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var samples := PackedByteArray()
	samples.resize(16000)
	stream.data = samples
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = 8000
	cue.streams.append(stream)
	return cue


func _fill(emitter: SampleAudioEmitter, cap: int) -> int:
	var started := 0
	for index in cap:
		var id := StringName("probe_filler_%02d" % index)
		var playing := emitter.play_at(id, Vector3.ZERO) if index % 2 == 1 else emitter.play(id)
		if playing:
			started += 1
	return started


func _active_voices(emitter: SampleAudioEmitter) -> int:
	var count := 0
	for child in emitter.get_children():
		if child is AudioStreamPlayer and child.playing:
			count += 1
		elif child is AudioStreamPlayer3D and child.playing:
			count += 1
	return count
