class_name SampleAudioEmitter
extends Node

const BUDGETED_VOICES := &"budgeted_sample_audio_voices"

@export var cues: Array[AudioCueSet] = []
@export var library: AudioCueLibrary
@export var extra_libraries: Array[AudioCueLibrary] = []
var _by_id: Dictionary = {}
var _voices: Dictionary = {}
var _spatial_voices: Dictionary = {}


func _ready() -> void:
	var quality := get_node_or_null("/root/QualityManager")
	if quality != null:
		quality.profile_changed.connect(_trim_to_profile)
	var registered: Array[AudioCueSet] = []
	registered.append_array(cues)
	if library != null:
		registered.append_array(library.cues)
	for extra_library in extra_libraries:
		if extra_library != null:
			registered.append_array(extra_library.cues)
	for cue in registered:
		if cue != null and cue.id != &"": _by_id[cue.id] = cue


func play(cue_id: StringName) -> bool:
	var cue: AudioCueSet = _by_id.get(cue_id)
	if cue == null or cue.spatial: return false
	var stream := cue.choose_stream()
	if stream == null: return false
	var pool: Array = _voices.get(cue_id, [])
	var voice: AudioStreamPlayer
	for candidate: Variant in pool:
		if is_instance_valid(candidate) and not candidate.playing:
			voice = candidate
			break
	if voice == null and pool.size() >= cue.maximum_polyphony:
		return false
	if not _reserve_playback(cue):
		return false
	if voice == null:
		voice = AudioStreamPlayer.new()
		voice.set_meta(&"priority_warning", cue.priority_warning)
		voice.bus = cue.bus
		add_child(voice)
		voice.add_to_group(BUDGETED_VOICES)
		pool.append(voice)
		_voices[cue_id] = pool
	voice.stream = stream
	voice.volume_db = cue.volume_db
	voice.pitch_scale = randf_range(cue.pitch_min, cue.pitch_max)
	voice.play()
	return true


func play_at(cue_id: StringName, world_position: Vector3) -> bool:
	var cue: AudioCueSet = _by_id.get(cue_id)
	if cue == null or not cue.spatial: return false
	var stream := cue.choose_stream()
	if stream == null: return false
	var pool: Array = _spatial_voices.get(cue_id, [])
	var voice: AudioStreamPlayer3D
	for candidate: Variant in pool:
		if is_instance_valid(candidate) and not candidate.playing:
			voice = candidate
			break
	if voice == null and pool.size() >= cue.maximum_polyphony:
		return false
	if not _reserve_playback(cue):
		return false
	if voice == null:
		voice = AudioStreamPlayer3D.new()
		voice.set_meta(&"priority_warning", cue.priority_warning)
		voice.bus = cue.bus
		voice.max_distance = cue.max_distance
		voice.unit_size = cue.unit_size
		# Nearby enemy sounds can land on the same frame as the local
		# damage cue. Keep them below the voice closest to the listener.
		voice.max_db = -9.0 if cue.bus == &"Enemies" else -3.0
		voice.max_polyphony = 1
		add_child(voice)
		voice.add_to_group(BUDGETED_VOICES)
		pool.append(voice)
		_spatial_voices[cue_id] = pool
	voice.stream = stream
	voice.volume_db = cue.volume_db
	voice.pitch_scale = randf_range(cue.pitch_min, cue.pitch_max)
	voice.global_position = world_position
	voice.play()
	return true


func stop_all() -> void:
	# Preserve pooled nodes and registration so restart paths can reuse existing audio
	# resources without churn.
	for pools in [_voices, _spatial_voices]:
		for pool: Array in pools.values():
			for voice: Variant in pool:
				if is_instance_valid(voice):
					voice.stop()
					voice.stream = null


func registered_cue_count() -> int:
	return _by_id.size()


func voice_count(cue_id: StringName, spatial := false) -> int:
	return (_spatial_voices if spatial else _voices).get(cue_id, []).size()


func total_voice_count() -> int:
	var total := 0
	for pools in [_voices, _spatial_voices]:
		for pool: Array in pools.values():
			total += pool.size()
	return total


func _reserve_playback(cue: AudioCueSet) -> bool:
	var active := 0
	var replaceable: Node = null
	for voice in get_tree().get_nodes_in_group(BUDGETED_VOICES):
		if not (voice is AudioStreamPlayer or voice is AudioStreamPlayer3D) or not voice.playing:
			continue
		active += 1
		if cue.priority_warning and replaceable == null and not voice.get_meta(&"priority_warning", false):
			replaceable = voice
	if active < _voice_budget():
		return true
	if replaceable == null:
		return false
	replaceable.stop()
	return true


func _trim_to_profile(profile: QualityProfile) -> void:
	var ordinary: Array[Node] = []
	var warnings: Array[Node] = []
	for voice in get_tree().get_nodes_in_group(BUDGETED_VOICES):
		if (voice is AudioStreamPlayer or voice is AudioStreamPlayer3D) and voice.playing:
			if voice.get_meta(&"priority_warning", false):
				warnings.append(voice)
			else:
				ordinary.append(voice)
	var excess := ordinary.size() + warnings.size() - maxi(1, profile.audio_voice_budget)
	if excess > 0:
		ordinary.append_array(warnings)
		for index in excess:
			ordinary[index].stop()


func _voice_budget() -> int:
	var quality := get_node_or_null("/root/QualityManager")
	if quality != null and quality.current != null:
		return maxi(1, quality.current.audio_voice_budget)
	return 32


func _exit_tree() -> void:
	for pools in [_voices, _spatial_voices]:
		for pool: Array in pools.values():
			for voice: Variant in pool:
				if is_instance_valid(voice):
					voice.stop()
					voice.stream = null
	_voices.clear()
	_spatial_voices.clear()
