extends Node

# Settings use lowercase keys. Mixer identifiers are case-sensitive, including SFX.
const BUS_BY_SETTING := {&"master": &"Master", &"music": &"Music", &"sfx": &"SFX"}
var _navigation: AudioStreamPlayer
var _navigation_enabled := DisplayServer.get_name() != "headless"

func _ready() -> void:
	SettingsManager.setting_changed.connect(_on_setting_changed)
	apply_saved_levels()


func _exit_tree() -> void:
	if is_instance_valid(_navigation):
		_navigation.stop()
		_navigation.stream = null


# The requesting menu can leave the tree in the same frame as a press. Keep
# one short voice here so confirmation survives a route, even while paused.
func play_navigation(stream: AudioStream, gain_db: float, focus: bool) -> void:
	if not _navigation_enabled:
		return
	for bus: StringName in [&"Master", &"SFX", &"UI"]:
		var index := AudioServer.get_bus_index(bus)
		if index < 0 or AudioServer.is_bus_mute(index):
			return
	if _navigation == null:
		_navigation = AudioStreamPlayer.new()
		_navigation.process_mode = Node.PROCESS_MODE_ALWAYS
		_navigation.bus = &"UI"
		add_child(_navigation)
	# A new screen can focus a control under the pointer before the cue ends.
	if focus and _navigation.playing and _navigation.stream != stream:
		return
	_navigation.stream = stream
	_navigation.volume_db = gain_db
	_navigation.play()


func apply_saved_levels() -> void:
	for key: StringName in BUS_BY_SETTING:
		var fallback: float = SettingsManager.DEFAULTS.audio[String(key)]
		set_bus_linear(BUS_BY_SETTING[key], float(SettingsManager.get_value(&"audio", key, fallback)))

func set_bus_linear(bus_name: StringName, linear: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		DebugLog.warn("Audio bus is not configured", {"bus": String(bus_name)})
		return
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(clampf(linear, 0.0001, 1.0)))
	AudioServer.set_bus_mute(bus_index, linear <= 0.0)

func _on_setting_changed(section: StringName, key: StringName, value: Variant) -> void:
	if section == &"audio" and BUS_BY_SETTING.has(key):
		set_bus_linear(BUS_BY_SETTING[key], float(value))

