class_name MissionAudioDirector
extends Node

signal state_changed(state: StringName, cue_id: StringName)
signal zone_ambience_changed(cue_id: StringName)

const STATES := [&"exploration", &"tension", &"combat", &"boss", &"victory"]
const SILENCE_DB := -72.0
const ARRANGEMENT_FADE := 0.18
const ROOM_EXIT := 0.078
const ROOM_ENTRY := 0.16

var _profile: MissionAudioProfile
var _library: AudioCueLibrary
var _cues: Dictionary = {}
var _loop_copies: Dictionary[AudioStreamWAV, AudioStreamWAV] = {}
var _music_players: Array[AudioStreamPlayer] = []
var _ambience_player: AudioStreamPlayer
var _active_music_index := 0
var _state: StringName = &""
var _music_cue_id: StringName = &""
var _ambience_cue_id: StringName = &""
var _wanted_music: AudioCueSet
var _playing_music: AudioCueSet
var _wanted_room: AudioCueSet
var _playing_room: AudioCueSet
var _room_gain := 0.0
var _weather_trim_db := 0.0
var _phrase := 0
var _next_section: Dictionary[StringName, int] = {}
var _position := 0.0
var _ready_for_turn := false
var _fade_time := 0.0
var _fade_duration := 0.0
var _outgoing_db := 0.0
var _retry_db := 0.0
var _retry_target_db := 0.0
var playback_enabled := true


func configure(profile: MissionAudioProfile, library: AudioCueLibrary) -> bool:
	reset()
	_cues.clear()
	_loop_copies.clear()
	_profile = profile
	_library = library
	if _profile == null or _library == null:
		return false
	if not _profile.validate().is_empty() or not _library.validation_errors().is_empty():
		return false
	for cue in _library.cues:
		if cue != null:
			_cues[cue.id] = cue
	for required_id in _required_cue_ids() + _profile.ambience_cue_ids:
		var cue := _cues.get(required_id) as AudioCueSet
		if cue == null or cue.spatial or cue.streams.has(null):
			_cues.clear()
			return false
	_ensure_players()
	return true


func request_state(state: StringName) -> bool:
	if state not in STATES or _profile == null:
		return false
	var cue_id := _cue_for_state(state)
	var cue := _cues.get(cue_id) as AudioCueSet
	if cue == null:
		return false
	# One physics step can announce a zone, its encounter and its first actor.
	# Publish state immediately, but mix only the final request on the next frame.
	_wanted_music = cue
	_music_cue_id = cue_id
	_state = state
	state_changed.emit(state, cue_id)
	return true


func set_zone_ambience(cue_id: StringName) -> bool:
	if cue_id == _ambience_cue_id:
		return true
	var cue := _cues.get(cue_id) as AudioCueSet
	if cue == null or cue.spatial or cue.bus != &"Ambience" or cue.streams.has(null):
		return false
	_wanted_room = cue
	_ambience_cue_id = cue_id
	zone_ambience_changed.emit(cue_id)
	return true


func set_retry_mode(active: bool) -> void:
	# Leave weather and the UI audible while the player chooses a restart.
	_retry_target_db = -19.0 if active else 0.0


func reset() -> void:
	_wanted_music = null
	_playing_music = null
	_wanted_room = null
	_playing_room = null
	_room_gain = 0.0
	_weather_trim_db = 0.0
	_phrase = 0
	_next_section.clear()
	_position = 0.0
	_ready_for_turn = false
	_fade_time = 0.0
	_fade_duration = 0.0
	_retry_db = 0.0
	_retry_target_db = 0.0
	_active_music_index = 0
	for player in _music_players:
		if is_instance_valid(player):
			_stop(player)
	if is_instance_valid(_ambience_player):
		_stop(_ambience_player)
	_state = &""
	_music_cue_id = &""
	_ambience_cue_id = &""


func _exit_tree() -> void:
	# Clear all requests before relinquishing the voices. AudioServer drains
	# stopped playback on its own mixer thread.
	reset()
	# Do not free child players from their parent's exit callback. Godot tears down
	# children immediately after this callback; manually freeing them here can race
	# the audio mixer's playback release and intermittently retain a WAV resource.
	_music_players.clear()
	_ambience_player = null
	_cues.clear()
	_loop_copies.clear()
	_profile = null
	_library = null


func current_state() -> StringName: return _state
func current_music_cue() -> StringName: return _music_cue_id
func current_ambience_cue() -> StringName: return _ambience_cue_id


func owned_voice_count() -> int:
	return _music_players.size() + (1 if is_instance_valid(_ambience_player) else 0)


func active_voice_count() -> int:
	var count := 0
	for player in _music_players:
		if is_instance_valid(player) and player.playing:
			count += 1
	if is_instance_valid(_ambience_player) and _ambience_player.playing:
		count += 1
	return count


func _ensure_players() -> void:
	while _music_players.size() < 2:
		var player := AudioStreamPlayer.new()
		player.name = "MissionMusic%d" % _music_players.size()
		player.bus = &"Music"
		# Web sample playback can repeat only the offset tail when a
		# crossfade starts close to the loop point. Stream whole phrases.
		player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(player)
		_music_players.append(player)
	if _ambience_player == null:
		_ambience_player = AudioStreamPlayer.new()
		_ambience_player.name = "MissionAmbience"
		_ambience_player.bus = &"Ambience"
		_ambience_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(_ambience_player)


func _process(delta: float) -> void:
	if not playback_enabled:
		return
	if _wanted_room != null:
		_mix_room(delta)
	if _wanted_music != null:
		_mix_music(delta)


func _playback_loop(stream: AudioStream) -> AudioStream:
	# Godot 4.7 reads one sample past the final QOA block when interpolating
	# across a full-file loop. The score and room masters already duplicate
	# sample zero at the end. Keep that sample as the interpolation guard.
	var wav := stream as AudioStreamWAV
	if wav == null or wav.format != AudioStreamWAV.FORMAT_QOA or wav.loop_mode != AudioStreamWAV.LOOP_FORWARD:
		return stream
	if wav.loop_begin != 0 or wav.loop_end < 3 or wav.loop_end != roundi(wav.get_length() * wav.mix_rate):
		return stream
	if not _loop_copies.has(wav):
		var playback := wav.duplicate() as AudioStreamWAV
		playback.loop_end = wav.loop_end - 1
		_loop_copies[wav] = playback
	return _loop_copies[wav]


func _mix_room(delta: float) -> void:
	# Let weather sit further back as the quiet scorecard music arrives.
	var previous := _weather_trim_db
	_weather_trim_db = move_toward(previous, -8.0 if _state == &"victory" else 0.0, 3.2 * delta)
	# One ambience voice. Release before swapping samples, then open the new
	# room. A second doorway during the release replaces the pending room.
	if _playing_room != _wanted_room:
		if _room_gain > 0.0:
			_room_gain = maxf(0.0, _room_gain - delta / ROOM_EXIT)
			_ambience_player.volume_db = _gain(_playing_room.volume_db + _weather_trim_db, _room_gain)
			if _room_gain > 0.0:
				return
		_playing_room = _wanted_room
		_ambience_player.stream = _playback_loop(_playing_room.choose_stream())
		_ambience_player.bus = _playing_room.bus
		_ambience_player.volume_db = SILENCE_DB
		_ambience_player.play()
	if _room_gain < 1.0 or previous != _weather_trim_db:
		_room_gain = minf(1.0, _room_gain + delta / ROOM_ENTRY)
		_ambience_player.volume_db = _gain(_playing_room.volume_db + _weather_trim_db, _room_gain)


func _mix_music(delta: float) -> void:
	var current := _music_players[_active_music_index]
	var previous_retry := _retry_db
	_retry_db = move_toward(_retry_db, _retry_target_db, 64.0 * delta)
	if _fade_duration > 0.0:
		# Fade amplitudes in equal power. Interpolating dB to silence on
		# both voices used to leave a deep hole in the middle of every cut.
		_fade_time += delta
		var blend := minf(1.0, _fade_time / _fade_duration)
		var outgoing := _music_players[1 - _active_music_index]
		outgoing.volume_db = _gain(_outgoing_db + _retry_db, cos(blend * PI * 0.5))
		current.volume_db = _gain(_playing_music.volume_db + _retry_db, sin(blend * PI * 0.5))
		if blend < 1.0:
			return
		_stop(outgoing)
		_fade_duration = 0.0
	elif _playing_music != null and previous_retry != _retry_db:
		current.volume_db = _playing_music.volume_db + _retry_db

	if not current.playing:
		# Continuous WAVs do not end naturally. Respect an explicit stop
		# from a capture or other owner during its final mixer drain.
		if _playing_music != _wanted_music:
			_begin_phrase(_entry_section(), 0.0, 0.0)
		return
	var length := current.stream.get_length()
	var playhead := current.get_playback_position()
	# A sample backend without a reported playhead can still advance in
	# musical time. Pausing the tree stops this clock as well as the voices.
	_position = fposmod(playhead if playhead > 0.0 else _position + delta, length)
	if _playing_music != _wanted_music:
		var verdict := _state == &"victory"
		_begin_phrase(_entry_section(), 0.0 if verdict else _position,
				minf(0.12, _profile.crossfade_seconds) if verdict else _profile.crossfade_seconds)
	elif _playing_music.streams.size() > 1:
		# Start the next arrangement in the pickup to bar one. The outgoing
		# WAV itself loops, so a delayed frame cannot introduce a gap.
		if _position < length - 0.4:
			_ready_for_turn = true
		elif _ready_for_turn and _position >= length - 0.24:
			var next := _next_section[_playing_music.id]
			if next != _phrase:
				_begin_phrase(next, _position, minf(ARRANGEMENT_FADE, _profile.crossfade_seconds))


func _entry_section() -> int:
	# Return to a new arrangement after interruptions. The fanfare always
	# starts on bar one and gives way to a quieter scorecard vamp.
	return 0 if _state == &"victory" else _next_section.get(_wanted_music.id, 0)


func _begin_phrase(section: int, offset: float, fade: float) -> void:
	var outgoing := _music_players[_active_music_index]
	_active_music_index = 1 - _active_music_index
	var incoming := _music_players[_active_music_index]
	_outgoing_db = _playing_music.volume_db if _playing_music != null else 0.0
	_playing_music = _wanted_music
	_phrase = section
	var next := (section + 1) % _playing_music.streams.size()
	if _state == &"victory" and _playing_music.streams.size() > 1:
		next = maxi(1, next)
	_next_section[_playing_music.id] = next
	_ready_for_turn = false
	_fade_time = 0.0
	_fade_duration = fade if outgoing.playing else 0.0
	incoming.stream = _playback_loop(_playing_music.streams[section])
	incoming.bus = _playing_music.bus
	_position = fposmod(offset, incoming.stream.get_length())
	if _fade_duration > 0.0:
		incoming.volume_db = SILENCE_DB
	else:
		_stop(outgoing)
		incoming.volume_db = _playing_music.volume_db + _retry_db
	incoming.play(_position)


static func _gain(nominal_db: float, amplitude: float) -> float:
	return maxf(SILENCE_DB, nominal_db + linear_to_db(maxf(0.0001, amplitude)))


static func _stop(player: AudioStreamPlayer) -> void:
	player.stop()
	player.stream = null


func _cue_for_state(state: StringName) -> StringName:
	match state:
		&"exploration": return _profile.exploration_ambience_cue_id
		&"tension": return _profile.tension_ambience_cue_id
		&"combat": return _profile.combat_ambience_cue_id
		&"boss": return _profile.boss_ambience_cue_id
		&"victory": return _profile.victory_ambience_cue_id
	return &""


func _required_cue_ids() -> Array[StringName]:
	return [_profile.exploration_ambience_cue_id, _profile.tension_ambience_cue_id, _profile.combat_ambience_cue_id, _profile.boss_ambience_cue_id, _profile.victory_ambience_cue_id]
