extends Control

const Cascades := preload("res://scripts/ui/cascades.gd")

const PipelinePrewarmer := preload("res://scripts/core/salmon_pipeline.gd")

enum Readiness { WARMING, READY, FAILED, TRANSITIONING }

@export_file("*.tscn") var menu_scene_path := "res://scenes/menus/main_menu.tscn"
@export var minimum_warmup_seconds := 0.35
@export var play_intro_audio := true
@export var runtime_warmup_enabled := true

var readiness := Readiness.WARMING
var _accepting := false
var _warmup_elapsed := 0.0
var _stable_frames := 0
var _prompt_tween: Tween
var _preloaded_menu: PackedScene
var _layout_frames_remaining := 2
var _pipeline_warmup_started := false
var _pipeline_prewarmer: Node
@onready var _art_cover: TextureRect = %ArtColumn.get_node("Cover") as TextureRect


func _ready() -> void:
	modulate.a = 0.0
	%BuildLabel.text = BuildInfo.label()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Cascades.opening(self, $Backdrop, _art_cover, false)
	%Wordmark.texture = Cascades.MARK
	%Wordmark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	Cascades.letter(%Eyebrow, 10, Cascades.MINT)
	Cascades.letter(%MissionBrief, 13)
	Cascades.letter(%Prompt, 14)
	%Prompt.clip_text = false
	Cascades.letter(%BuildLabel, 6, Cascades.MIST, false)
	var track := StyleBoxFlat.new()
	track.bg_color = Color("203840")
	%LoadingBar.add_theme_stylebox_override("background", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("83e8ce")
	%LoadingBar.add_theme_stylebox_override("fill", fill)
	if play_intro_audio and not OS.has_feature("web"):
		get_node("/root/SceneRouter").start_menu_theme()
	_start_warmup()
	_reveal_after_layout()
	_resized()
	resized.connect(_resized)


func _process(delta: float) -> void:
	if readiness != Readiness.WARMING or _pipeline_warmup_started:
		return
	_warmup_elapsed += delta
	if modulate.a < 1.0:
		return
	if _preloaded_menu == null:
		# Loading this scene on a worker leaks zero-reference loader objects in
		# Godot 4.7, even after load_threaded_get(). Defer the real main-thread
		# load until the loading UI exists; readiness still requires its result.
		if ResourceLoader.exists(menu_scene_path, "PackedScene"):
			_preloaded_menu = ResourceLoader.load(menu_scene_path, "PackedScene") as PackedScene
		if _preloaded_menu == null:
			_set_failed()
			return
		%LoadingBar.value = 90.0
		%Prompt.text = "PREPARING THE FIELD…"
	if not runtime_warmup_enabled or _warmup_elapsed >= minimum_warmup_seconds:
		_stable_frames += 1
		if _stable_frames >= 2:
			if runtime_warmup_enabled:
				_start_pipeline_warmup()
			else:
				_set_ready()


func _start_warmup() -> void:
	readiness = Readiness.WARMING
	_accepting = false
	_warmup_elapsed = 0.0
	_stable_frames = 0
	_pipeline_warmup_started = false
	%LoadingBar.visible = true
	%LoadingBar.value = 0.0
	%Prompt.modulate.a = 1.0
	%Prompt.text = "PREPARING COBIE… 0%"
	_preloaded_menu = null


func _start_pipeline_warmup() -> void:
	if _preloaded_menu == null:
		_set_failed()
		return
	_pipeline_warmup_started = true
	%LoadingBar.value = 96.0
	%Prompt.text = "CHECKING THE GEAR…"
	# Let the revised loading text draw before starting synchronous setup.
	await get_tree().process_frame
	%ProceduralAudio.prewarm_runtime()
	_pipeline_prewarmer = PipelinePrewarmer.new()
	_pipeline_prewarmer.name = "RuntimePipelinePrewarmer"
	add_child(_pipeline_prewarmer)
	_pipeline_prewarmer.completed.connect(_set_ready, CONNECT_ONE_SHOT)
	_pipeline_prewarmer.warm(PackedStringArray([
		"res://scenes/enemies/enemy_bolt.tscn",
		"res://scenes/weapons/pawstol.tscn",
		"res://scenes/weapons/barkshot.tscn",
		"res://scenes/weapons/fetch_launcher.tscn",
		"res://scenes/weapons/fetch_projectile.tscn",
		"res://scenes/enemies/mutant_groundskeeper.tscn",
		"res://scenes/enemies/leash_enforcement_drone.tscn",
		"res://scenes/enemies/compliance_hound.tscn",
		"res://scenes/enemies/squirrel_trooper.tscn",
		"res://scenes/enemies/animal_control_walker.tscn",
	]))


func _set_ready() -> void:
	if _pipeline_prewarmer != null:
		_pipeline_prewarmer.queue_free()
		_pipeline_prewarmer = null
	if runtime_warmup_enabled and DisplayServer.get_name() != "headless":
		%Prompt.text = "PREPARING SALMON CREEK…"
		%LoadingBar.value = 98.0
		await get_tree().process_frame
		# Compile against the actual Compatibility framebuffer while the title is opaque.
		var stage_script := load("res://scripts/ui/salmon_environment_warmup.gd") as Script
		await stage_script.prepare_for_title(get_tree())
	readiness = Readiness.READY
	var invitation := StyleBoxFlat.new()
	invitation.bg_color = Cascades.GOLD
	invitation.border_color = Color("f37c25")
	invitation.border_width_bottom = 2
	invitation.skew = Vector2(.18, 0)
	invitation.shadow_color = Color("08112be0")
	invitation.shadow_size = 3
	invitation.shadow_offset = Vector2(1, 2)
	%Prompt.add_theme_stylebox_override("normal", invitation)
	%Prompt.add_theme_color_override("font_color", Cascades.INK)
	%LoadingBar.visible = false
	%Prompt.text = "TAP / PRESS A KEY TO DISOBEY" if OS.has_feature("web") else "PRESS ANY BUTTON TO DISOBEY"
	_resized()
	if _prompt_tween != null: _prompt_tween.kill()
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null and settings.get_value(&"accessibility", &"reduced_motion", false):
		return
	%Prompt.pivot_offset = %Prompt.size * .5
	%Prompt.scale = Vector2(.92, .92)
	_prompt_tween = create_tween()
	_prompt_tween.tween_property(%Prompt, "scale", Vector2.ONE, .32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_failed() -> void:
	readiness = Readiness.FAILED
	_accepting = false
	%LoadingBar.visible = false
	%Prompt.remove_theme_stylebox_override("normal")
	%Prompt.add_theme_color_override(&"font_color", Cascades.IVORY)
	%Prompt.scale = Vector2.ONE
	%Prompt.modulate.a = 1.0
	%Prompt.text = "LOAD FAILED — PRESS TO RETRY"
	_resized()


func can_accept_input() -> bool:
	return readiness == Readiness.READY and not _accepting


func _resized() -> void:
	if not is_inside_tree() or size.x < 1 or size.y < 1:
		return
	var safe := Cascades.safe_bounds(self)
	var hero_side := minf(size.y, size.x * .573)
	var inset := maxf(0, (size.x - size.y * 1.87) * .41)
	Cascades.place(%ArtColumn, inset, size.y - hero_side, hero_side, hero_side)
	var h := safe.size.y
	var scale := h / 360.0
	var bill := Cascades.opening_bill(safe)
	Cascades.place(%BrandPanel, bill.position.x, bill.position.y, bill.size.x, bill.size.y)
	var width: float = %BrandPanel.size.x
	var center := width * .5
	var text_scale := Cascades.type_scale(self)
	var strip := minf(width * .87, 254 * scale * text_scale)
	Cascades.place(%Eyebrow, 0, 16 * scale, width, 20 * scale)
	Cascades.fit(%Eyebrow, 10 * scale * text_scale, width - 6, %Eyebrow.text)
	Cascades.place(%Title, 0, 32 * scale, width, 157 * scale)
	Cascades.place(%MissionBrief, 0, 185 * scale, width, 22 * scale)
	Cascades.fit(%MissionBrief, 13 * scale * text_scale, width - 4, %MissionBrief.text)
	Cascades.fit(%Prompt, 16 * scale * text_scale, strip - 16, %Prompt.text if readiness != Readiness.WARMING else "PREPARING SALMON CREEK…")
	Cascades.place(%Prompt, center - strip * .5, 229 * scale, strip, 34 * scale)
	Cascades.place(%LoadingBar, center - strip * .5, 267 * scale, strip, 4 * scale)
	Cascades.place(%BuildLabel, 1, 285 * scale, width - 2, 12 * scale)


func _reveal_after_layout() -> void:
	if _layout_frames_remaining > 0:
		_layout_frames_remaining -= 1
		get_tree().process_frame.connect(_reveal_after_layout, CONNECT_ONE_SHOT)
		return
	modulate.a = 1.0


func _exit_tree() -> void:
	if _prompt_tween != null:
		_prompt_tween.kill()
	_preloaded_menu = null
	_pipeline_prewarmer = null


# Handled in _input rather than _unhandled_input: with emulate_mouse_from_touch
# enabled, a tap on the brand panel that holds the prompt is consumed by the GUI
# before it can reach _unhandled_input, so "tap to continue" felt dead when the
# player tapped the prompt itself. _input sees the event first, everywhere.
func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event is InputEventMouseMotion or event is InputEventScreenDrag:
		return
	var supported := event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventScreenTouch
	if not supported:
		return
	if readiness == Readiness.FAILED:
		_start_warmup()
		get_viewport().set_input_as_handled()
		return
	if not can_accept_input():
		return
	get_viewport().set_input_as_handled()
	_accepting = true
	readiness = Readiness.TRANSITIONING
	if _prompt_tween != null: _prompt_tween.kill()
	%Prompt.modulate.a = 1.0
	%Prompt.text = "OPENING KENNEL…"
	%LoadingBar.visible = true
	%LoadingBar.value = 100.0
	if play_intro_audio and OS.has_feature("web"):
		get_node("/root/SceneRouter").start_menu_theme()
	%ProceduralAudio.play(ProceduralAudio.Cue.ACCEPT)
	if SceneRouter.go_to(menu_scene_path) != OK:
		_set_failed()
