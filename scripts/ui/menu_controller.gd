class_name MainMenuController
extends Control

const Cascades := preload("res://scripts/ui/cascades.gd")

@export_file("*.tscn") var level_scene_path := "res://scenes/levels/episode_1_level_1.tscn"
@export_file("*.tscn") var level_select_scene_path := "res://scenes/menus/level_select.tscn"
@export_file("*.tscn") var doghouse_scene_path := "res://scenes/menus/doghouse_hub.tscn"
@export_file("*.tscn") var options_scene_path := "res://scenes/menus/options_menu.tscn"
@export_file("*.tscn") var credits_scene_path := "res://scenes/menus/credits.tscn"
@export_file("*.tscn") var input_setup_scene_path := "res://scenes/debug/input_diagnostics.tscn"

@onready var status_label: Label = %StatusLabel
@onready var continue_button: Button = %ContinueButton
@onready var sounds: ProceduralAudio = %ProceduralAudio
var _motion: Tween
var _routing := false

func _ready() -> void:
	GameState._set_phase(GameState.Phase.MENU)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_wire_button(%NewGameButton, _new_game)
	_wire_button(continue_button, _continue_game)
	_wire_button(%InputSetupButton, func() -> void: _route(input_setup_scene_path))
	_wire_button(%OptionsButton, func() -> void: _route(options_scene_path))
	_wire_button(%CreditsButton, func() -> void: _route(credits_scene_path))
	_wire_button(%QuitButton, _quit)
	%QuitButton.text = "RETURN TO SITE" if OS.has_feature("web") else "QUIT"
	%NewGameButton.text = "PLAY     /     DOGHOUSE"
	var checkpoint := CheckpointPayload.sanitize(SaveManager.load_slot(&"checkpoint"))
	continue_button.disabled = checkpoint.is_empty()
	continue_button.focus_mode = Control.FOCUS_NONE if continue_button.disabled else Control.FOCUS_ALL
	Cascades.opening(self, $Backdrop, $Cover, true)
	%Title.texture = Cascades.MARK
	%Title.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	Cascades.letter(%StatusLabel, 9, Cascades.MINT, false)
	var buttons := _choices()
	for index in buttons.size():
		Cascades.decorate(buttons[index], Cascades.Treatment.MENU, index)
	if not continue_button.disabled:
		var episode: EpisodeDefinition = preload("res://resources/campaign/episode_one.tres")
		var metadata := episode.metadata_for(StringName(checkpoint.level_id))
		if metadata != null:
			continue_button.text = "CONTINUE  /  " + metadata.title
		continue_button.grab_focus()
	else:
		%NewGameButton.grab_focus()
	for button in buttons:
		button.focus_entered.connect(_move_cue)
	_vertical_focus()
	resized.connect(_layout)
	_layout()
	SceneRouter.start_menu_theme()
	_open_menu()


func _choices() -> Array[Button]:
	return [%NewGameButton, continue_button, %InputSetupButton, %OptionsButton, %CreditsButton, %QuitButton]


func _vertical_focus() -> void:
	var available := _choices()
	if continue_button.disabled:
		available.erase(continue_button)
	for index in available.size():
		var current := available[index]
		current.focus_neighbor_top = current.get_path_to(available[index - 1])
		current.focus_neighbor_bottom = current.get_path_to(available[(index + 1) % available.size()])


func _layout() -> void:
	if _motion != null:
		_motion.kill()
		_motion = null
		%Title.scale = Vector2.ONE
		for button in _choices():
			button.modulate.a = 1
	var safe := Cascades.safe_bounds(self)
	var side := minf(size.y, size.x * .573)
	var inset := maxf(0, (size.x - size.y * 1.87) * .41)
	Cascades.place($Cover, inset, size.y - side, side, side)
	var h := safe.size.y
	var w := safe.size.x
	var scale := h / 360.0
	var width := minf(w * .426, h * .696)
	var left := minf(w - width - 14 * scale, w * .74 - width * .5)
	var panel := $MenuPanel as Control
	panel.offset_left = roundf(safe.position.x + left) - panel.anchor_left * size.x
	panel.offset_right = roundf(safe.position.x + left + width) - panel.anchor_right * size.x
	panel.offset_top = roundf(safe.position.y)
	panel.offset_bottom = roundf(safe.position.y + h) - size.y
	Cascades.place(%Title, 0, 5 * scale, width, 97 * scale)
	var buttons := _choices()
	var large := Cascades.type_scale(self)
	for i in buttons.size():
		var button := buttons[i]
		Cascades.fit(button, minf(22, 16 * large) * scale, width - 60, button.text)
		Cascades.place(button, 0, (112 + i * 36) * scale, width, 32 * scale)
	Cascades.place(status_label, -6, 326 * scale, width + 12, 30 * scale)


func _open_menu() -> void:
	if Cascades.reduced(self):
		return
	# The title folds up into the same painted sky. All targets are already
	# live at their final coordinates, including during a fast double tap.
	var safe := Cascades.safe_bounds(self)
	var bill := Cascades.opening_bill(safe)
	var logo: TextureRect = %Title
	var height := safe.size.y / 360.0
	var center := bill.position + Vector2(bill.size.x * .5, 110.5 * height)
	var extent := minf(bill.size.x, 157 * height / .6)
	var ratio := extent / minf(logo.size.x, logo.size.y / .6)
	var start := logo.position + center - logo.get_global_rect().get_center()
	logo.pivot_offset = logo.size * .5
	_motion = create_tween().set_parallel().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_motion.tween_property(logo, "scale", Vector2.ONE, .21).from(Vector2.ONE * ratio)
	_motion.tween_property(logo, "position", logo.position, .21).from(start)
	var buttons := _choices()
	for i in buttons.size():
		buttons[i].modulate.a = 0
		_motion.tween_property(buttons[i], "modulate:a", 1.0, .115).set_delay(.051 + i * .011)

func _wire_button(button: Button, callback: Callable) -> void:
	button.pressed.connect(func() -> void:
		if _routing:
			return
		sounds.play(ProceduralAudio.Cue.ACCEPT)
		callback.call()
	)


func _move_cue() -> void:
	if not _routing:
		sounds.play(ProceduralAudio.Cue.MOVE, -5.0)

func _new_game() -> void:
	if _route(doghouse_scene_path):
		GameState.continue_requested = false

func _continue_game() -> void:
	if _routing:
		return
	var checkpoint := CheckpointPayload.sanitize(SaveManager.load_slot(&"checkpoint"))
	if checkpoint.is_empty():
		continue_button.disabled = true
		continue_button.focus_mode = Control.FOCUS_NONE
		_vertical_focus()
		%NewGameButton.grab_focus()
		status_label.visible = true
		status_label.text = "Can't read this checkpoint. Choose Play to start again."
		sounds.play(ProceduralAudio.Cue.ERROR)
		return
	if not MobileControls.touchscreen_expected():
		PointerCaptureController.request_from_launch_gesture()
	if _route(String(checkpoint.scene_path)):
		GameState.select_difficulty(StringName(String(checkpoint.difficulty_id)))
		GameState.continue_requested = true
		GameState.begin_run(StringName(String(checkpoint.level_id)))
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _route(path: String) -> bool:
	if _routing:
		return false
	var result := SceneRouter.go_to(path)
	if result != OK:
		status_label.visible = true
		status_label.text = "Couldn’t open that screen. Please try again."
		sounds.play(ProceduralAudio.Cue.ERROR)
		return false
	_routing = true
	_set_buttons_disabled(true)
	return true

func _set_buttons_disabled(value: bool) -> void:
	for button in [%NewGameButton, continue_button, %InputSetupButton, %OptionsButton, %CreditsButton, %QuitButton]:
		button.disabled = value

static func site_landing_path(game_path: String) -> String:
	var segments := game_path.split("/", false)
	if not segments.is_empty() and segments[-1] == "index.html":
		segments.remove_at(segments.size() - 1)
	if not segments.is_empty() and segments[-1] == "play":
		segments.remove_at(segments.size() - 1)
	if segments.is_empty():
		return "/"
	return "/" + "/".join(segments) + "/"


func _quit() -> void:
	if OS.has_feature("web"):
		# Derive the game landing page from the deployed path. This works for the
		# public /play/ subdirectory, previews, and custom mount points without a
		# hard-coded production URL.
		JavaScriptBridge.eval("(() => { const here = new URL(window.location.href); const parts = here.pathname.split('/').filter(Boolean); if (parts.at(-1) === 'index.html') parts.pop(); if (parts.at(-1) === 'play') parts.pop(); const target = new URL('/' + parts.join('/') + (parts.length ? '/' : ''), here).href; if (window.top !== window) window.top.location.href = target; else window.location.href = target; })();", true)
		return
	if _routing:
		return
	_routing = true
	_set_buttons_disabled(true)
	# Retire native playback while the mixer is still running, before final
	# tree teardown. Exit-tree cleanup alone can occur too late for immediate Quit.
	sounds.stop_all()
	SceneRouter._stop_theme()
	get_tree().quit()
