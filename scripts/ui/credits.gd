extends Control

const Art := preload("res://scripts/ui/cascades.gd")
@export_file("*.tscn") var back_scene_path := "res://scenes/menus/main_menu.tscn"
var _portrait: TextureRect


func _ready() -> void:
	Art.backdrop($Background, Art.PARK)
	Art.veil($Background, [0,.2,.4,.6,1], [
		Color("08152b55"),Color("07162930"),Color("071629ad"),Color("071328f9"),Color("071328fc")])
	Art.rain($Background, true)
	_portrait = Art.backdrop($Background, preload("res://assets/ui/blue_hour/cobie_fetch.svg"))
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.set_anchors_preset(Control.PRESET_TOP_LEFT)
	$Panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	Art.letter($Panel/VBox/Title, 27, Art.GOLD)
	$Panel/VBox/Title.text = "CREDITS"
	$Panel/VBox/Text.visible = false
	$Panel/VBox.add_theme_constant_override("separation", 4)
	_credit("STARRING COBIE", "Very good dog. Repeat offender.")
	_credit("DESIGN AND ENGINEERING", "The original Cobie team")
	_credit("ART AND SOUND", "Original art and audio\nCover reference from the owner")
	_credit("SPECIAL THANKS", "To the groundskeeper\nfor putting up the sign.")
	_credit("BUILT WITH GODOT 4.7", "Cobie Nukem    •    v%s" % BuildInfo.VERSION.get_slice("-", 0))
	$Panel/VBox.move_child(%BackButton, -1)
	%BackButton.custom_minimum_size = Vector2(140, 32)
	%BackButton.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Art.decorate(%BackButton, Art.Treatment.BACK, Art.Icon.BACK)
	%BackButton.pressed.connect(_back)
	%BackButton.grab_focus()
	resized.connect(_layout)
	_layout()
	Art.reveal($Background)


func _credit(role: String, line: String) -> void:
	var heading := Label.new()
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Art.letter(heading, 12, Art.MINT)
	heading.text = role
	$Panel/VBox.add_child(heading)
	var copy := Label.new()
	copy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	copy.size_flags_vertical = Control.SIZE_EXPAND_FILL
	Art.letter(copy, roundi(minf(11,10 * Art.type_scale(self))), Art.IVORY, false)
	copy.add_theme_constant_override("line_spacing", 0)
	copy.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	copy.text = line
	$Panel/VBox.add_child(copy)


func _layout() -> void:
	var safe := Art.safe_bounds(self)
	var width := minf(safe.size.x*.49,306)
	var side := minf(safe.size.x*.51,324)
	var x := safe.position.x + (safe.size.x - side - width) * .5
	Art.place(_portrait, x, safe.get_center().y - side*.5, side, side)
	Art.place($Panel, x + side, safe.position.y + 13, width, safe.size.y - 26)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu_back") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()


func _back() -> void:
	%ProceduralAudio.play(ProceduralAudio.Cue.BACK)
	SceneRouter.go_to(back_scene_path)
