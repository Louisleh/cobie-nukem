class_name ProceduralAudio
extends Node

enum Cue { MOVE, ACCEPT, BACK, ERROR, PICKUP, SECRET, PAWSTOL, BARKSHOT, FETCH, HIT, HURT, VICTORY, DRY_FIRE, RELOAD_START, RELOAD_STEP, RELOAD_COMPLETE, FOOTSTEP_WALK, FOOTSTEP_RUN }

const NAVIGATION := {
	Cue.MOVE: preload("res://assets/audio/ui/move.wav"),
	Cue.ACCEPT: preload("res://assets/audio/ui/accept.wav"),
	Cue.BACK: preload("res://assets/audio/ui/back.wav"),
}

@export var bus := &"SFX"
var _player: AudioStreamPlayer
static var _shared_cache: Dictionary = {}

var _voices: Array[AudioStreamPlayer] = []

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = bus
	add_child(_player)
	_voices.append(_player)
	for index in 7:
		var voice := AudioStreamPlayer.new()
		voice.bus = bus
		add_child(voice)
		_voices.append(voice)


func _exit_tree() -> void:
	stop_all()
	_voices.clear()


func stop_all() -> void:
	for voice in _voices:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream = null


static func navigate(source: Node, cue: Cue, volume_db: float) -> void:
	var mixer := source.get_node_or_null("/root/AudioManager")
	if mixer != null:
		mixer.play_navigation(NAVIGATION[cue], volume_db, cue == Cue.MOVE)


func play(cue: Cue, volume_db := 0.0) -> void:
	if _player == null:
		return
	if NAVIGATION.has(cue):
		navigate(self, cue, volume_db)
		return
	prewarm(cue)
	var voice := _player
	for candidate in _voices:
		if not candidate.playing:
			voice = candidate
			break
	voice.stream = _shared_cache[cue]
	voice.volume_db = volume_db
	voice.pitch_scale = randf_range(0.97, 1.03) if cue in [Cue.FOOTSTEP_WALK, Cue.FOOTSTEP_RUN, Cue.HIT] else 1.0
	voice.play()


func prewarm(cue: Cue) -> void:
	if not _shared_cache.has(cue):
		_shared_cache[cue] = _build_cue(cue)


func prewarm_runtime() -> void:
	# Production weapon lifecycle, enemy, and surface-footstep cues are imported
	# WAVs. Prime short feedback cues here. Legacy gameplay
	# synthesis remains an emergency fallback and is built lazily if an authored
	# cue is ever missing.
	for cue in [
		Cue.PICKUP, Cue.SECRET, Cue.HIT, Cue.HURT, Cue.VICTORY,
	]:
		prewarm(cue)

func _build_cue(cue: Cue) -> AudioStreamWAV:
	if NAVIGATION.has(cue):
		return NAVIGATION[cue]
	match cue:
		Cue.ERROR:
			return preload("res://assets/audio/ui/error.wav")
		Cue.PICKUP:
			return preload("res://assets/audio/ui/pickup.wav")
		Cue.SECRET:
			return preload("res://assets/audio/ui/secret.wav")
		Cue.PAWSTOL:
			return _layered_blast(0.14, 0.58, 92.0, 0.42)
		Cue.BARKSHOT:
			return _layered_blast(0.31, 0.76, 48.0, 0.66)
		Cue.FETCH:
			return _pneumatic_launch()
		Cue.HIT:
			return preload("res://assets/audio/ui/hit.wav")
		Cue.HURT:
			return preload("res://assets/audio/ui/hurt.wav")
		Cue.VICTORY:
			return preload("res://assets/audio/ui/victory.wav")
		Cue.DRY_FIRE:
			return _tone(0.065, 105.0, 72.0, 0.24, "square")
		Cue.RELOAD_START:
			return _tone(0.09, 125.0, 82.0, 0.22, "triangle")
		Cue.RELOAD_STEP:
			return _layered_blast(0.07, 0.22, 62.0, 0.12)
		Cue.RELOAD_COMPLETE:
			return _tone(0.105, 110.0, 185.0, 0.25, "triangle")
		Cue.FOOTSTEP_WALK:
			return _footstep(false)
		Cue.FOOTSTEP_RUN:
			return _footstep(true)
	return _tone(0.05, 440.0, 440.0, 0.1, "square")

func _tone(duration: float, start_hz: float, end_hz: float, amplitude: float, shape: String) -> AudioStreamWAV:
	return _synthesize(duration, func(time: float) -> float:
		var progress := time / duration
		var frequency := lerpf(start_hz, end_hz, progress)
		var phase := fmod(time * frequency, 1.0)
		var sample := sin(TAU * phase)
		if shape == "square":
			sample = 1.0 if phase < 0.5 else -1.0
		elif shape == "triangle":
			sample = 1.0 - 4.0 * absf(phase - 0.5)
		elif shape == "saw":
			sample = phase * 2.0 - 1.0
		return sample * amplitude * (1.0 - progress)
	)

func _layered_blast(duration: float, amplitude: float, body_hz: float, noise_mix: float) -> AudioStreamWAV:
	var seed := 0xB0F1E
	return _synthesize(duration, func(time: float) -> float:
		seed = (seed * 1103515245 + 12345) & 0x7fffffff
		var noise := float(seed % 2000) / 1000.0 - 1.0
		var progress := time / duration
		var transient := exp(-time * 75.0) * noise
		var body := sin(TAU * body_hz * time) + 0.45 * sin(TAU * body_hz * 0.52 * time)
		var tail := pow(1.0 - progress, 2.4)
		return (body * (1.0 - noise_mix) + noise * noise_mix + transient * 0.5) * amplitude * tail
	)

func _pneumatic_launch() -> AudioStreamWAV:
	var seed := 0xFE7C4
	return _synthesize(0.24, func(time: float) -> float:
		seed = (seed * 1103515245 + 12345) & 0x7fffffff
		var noise := float(seed % 2000) / 1000.0 - 1.0
		var puff := noise * exp(-time * 14.0) * 0.28
		var spring := sin(TAU * lerpf(170.0, 68.0, time / 0.24) * time) * exp(-time * 9.0) * 0.34
		return puff + spring
	)

func _footstep(running: bool) -> AudioStreamWAV:
	var duration := 0.1 if running else 0.13
	var seed := 0x57E9
	return _synthesize(duration, func(time: float) -> float:
		seed = (seed * 1103515245 + 12345) & 0x7fffffff
		var grit := float(seed % 2000) / 1000.0 - 1.0
		var thump := sin(TAU * (62.0 if running else 52.0) * time) * exp(-time * 34.0)
		return (thump * 0.3 + grit * 0.12) * (0.85 if running else 0.62)
	)

func _synthesize(duration: float, sample_function: Callable, loop := false) -> AudioStreamWAV:
	const MIX_RATE := 22050
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED
	stream.loop_begin = 0
	stream.loop_end = int(duration * MIX_RATE)
	var bytes := PackedByteArray()
	bytes.resize(int(duration * MIX_RATE) * 2)
	for index in int(duration * MIX_RATE):
		var sample := clampf(float(sample_function.call(float(index) / MIX_RATE)), -1.0, 1.0)
		var value := int(sample * 32767.0)
		if value < 0:
			value += 65536
		bytes[index * 2] = value & 0xff
		bytes[index * 2 + 1] = (value >> 8) & 0xff
	stream.data = bytes
	return stream
