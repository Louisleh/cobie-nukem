extends RefCounted
## Standalone Options presentation. Existing controls and service bindings
## stay in the same tree. The embedded pause screen does not load this layer.

const Art := preload("res://scripts/ui/cascades.gd")
const TABS := ["GAMEPLAY", "TOUCH", "ACCESSIBILITY", "PICTURE", "SOUND"]
const ICONS := [Art.Icon.PLAY, Art.Icon.INPUT, Art.Icon.PAW, Art.Icon.OPTIONS, Art.Icon.SOUND]
const TAB_GROUPS := [
	["MouseSensitivitySlider", "RunModeChoice", "SurfaceMovementChoice", "AutoAimChoice", "GoreChoice"],
	["TouchHorizontalSensitivitySlider", "TouchVerticalSensitivitySlider", "TouchInvertY",
	"TouchAimPresetChoice", "TouchTurnBoost", "TouchAimFrictionChoice", "TouchStickSizeChoice",
	"TouchStickPositionChoice", "ControlOpacitySlider", "LeftHandedTouch"],
	["TextScaleSlider", "ShakeSlider", "BobSlider", "ReducedFlashes", "Subtitles", "HighContrast", "ReducedMotion"],
	["FovSlider", "QualityChoice"],
	["MasterSlider", "MusicSlider", "SfxSlider"],
]
var _root: Control
var _grid: GridContainer
var _panel: Panel
var _tabs: VBoxContainer
var _group := ButtonGroup.new()
var _title: Label
var _current := 0
var _hint: Label


func _init(screen: Control) -> void:
	_root = screen
	_grid = _root.get_node("Panel/VBox/Scroll/Grid")
	_panel = screen.get_node("Panel")
	var backdrop: Control = screen.get_node("Background")
	Art.backdrop(backdrop, preload("res://assets/brand/bluehour_doghouse.png"))
	Art.veil(backdrop,[0,.32,.46,1], [Color("061633bb"),Color("07152ade"),Color("07152af8"),Color("07132bf9")])
	_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_panel.get_node("VBox").add_theme_constant_override("separation", 7)
	_grid.add_theme_constant_override("v_separation", 5)
	_grid.add_theme_constant_override("h_separation", 9)
	Art.scroll_theme(screen.get_node("%Scroll"))
	_tabs = VBoxContainer.new()
	_tabs.name = "Categories"
	_tabs.add_theme_constant_override("separation", 5)
	screen.add_child(_tabs)
	_title = Label.new()
	_title.text = "OPTIONS"
	Art.letter(_title, 25)
	screen.add_child(_title)
	Art.letter(screen.get_node("Panel/VBox/Title"), 20, Art.MINT)
	_hint = Label.new()
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Art.letter(_hint, 9, Art.IVORY, false)
	screen.add_child(_hint)
	for i in TABS.size():
		var button := Button.new()
		button.text = TABS[i]
		button.toggle_mode = true
		button.button_group = _group
		button.custom_minimum_size.y = 30
		_tabs.add_child(button)
		Art.decorate(button, Art.Treatment.STATION, ICONS[i], 13)
		button.pressed.connect(_switch.bind(i))
		button.focus_entered.connect(_focus.bind(button))
	for i in range(0, _grid.get_child_count(), 2):
		var caption := _grid.get_child(i) as Label
		var control := _grid.get_child(i+1) as Control
		_control(caption, control)
	var buttons := screen.get_node("Panel/VBox/Buttons") as HBoxContainer
	buttons.add_theme_constant_override("separation", 12)
	var reset := screen.get_node("%ResetButton") as Button
	var back := screen.get_node("%BackButton") as Button
	reset.custom_minimum_size = Vector2(105,29)
	back.custom_minimum_size = Vector2(89,29)
	Art.decorate(reset, Art.Treatment.DIFFICULTY, Art.Icon.NONE, 12)
	Art.decorate(back, Art.Treatment.BACK, Art.Icon.BACK, 13)
	_switch(0)
	screen.resized.connect(_layout)
	_layout()
	Art.reveal(backdrop)


func _layout() -> void:
	var safe := Art.safe_bounds(_root)
	var w := minf(634, safe.size.x - 28)
	var x := safe.position.x + (safe.size.x - w) * .5
	var nav := minf(w*.31, 161)
	Art.place(_title, x+4, safe.position.y+21, nav, 30)
	Art.place(_tabs, x, safe.position.y+68, nav, 170)
	Art.place(_hint, x+5, safe.position.y+241, nav-10, 82)
	_panel.offset_left = x + nav + 9
	_panel.offset_top = safe.position.y + 11
	_panel.offset_right = x + w - _root.size.x
	_panel.offset_bottom = safe.end.y - _root.size.y - 8


func _control(caption: Label, item: Control) -> void:
	Art.letter(caption, 11, Art.IVORY)
	item.custom_minimum_size = Vector2(130, 26)
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.accessibility_name = caption.text
	if item is HSlider:
		var slider := item as HSlider
		var name := caption.text
		_slider_text(slider.value, name, caption)
		slider.value_changed.connect(_slider_text.bind(name, caption))
		var track := Art.flat(Color("344967"))
		track.content_margin_top = 3
		track.content_margin_bottom = 3
		slider.add_theme_stylebox_override("slider", track)
		slider.add_theme_stylebox_override("grabber_area", Art.flat(Art.MINT))
		slider.add_theme_stylebox_override("grabber_area_highlight", Art.flat(Art.GOLD))
	elif item is CheckButton:
		var toggle := item as CheckButton
		toggle.text = "ON" if toggle.button_pressed else "OFF"
		toggle.toggled.connect(_toggle_text.bind(toggle))
		Art.letter(toggle, 12, Art.MINT)
	elif item is OptionButton:
		Art.letter(item, 12, Art.IVORY)
		var popup := (item as OptionButton).get_popup()
		popup.add_theme_font_override("font", Art.BRASS)
		popup.add_theme_font_size_override("font_size", 13)
		popup.add_theme_constant_override("v_separation", 10)
	if item is BaseButton:
		for state in ["normal","pressed","hover","hover_pressed"]:
			var box := Art.flat(Color("18374e") if state=="normal" else Color("24546a"))
			box.content_margin_left = 8
			box.content_margin_right = 8
			item.add_theme_stylebox_override(state, box)
		item.add_theme_color_override("font_pressed_color", Art.GOLD)
		item.add_theme_color_override("font_hover_color", Art.IVORY)
		item.add_theme_color_override("font_hover_pressed_color", Art.IVORY)
	var focus := Art.flat(Color.TRANSPARENT, Art.GOLD)
	focus.set_border_width_all(1)
	item.add_theme_stylebox_override("focus", focus)
	item.focus_entered.connect(_focus.bind(item))


func _focus(item: Control) -> void:
	_hint.text = item.tooltip_text
	if DisplayServer.get_name() != "headless" and _root.is_node_ready():
		_root.get_node("%ProceduralAudio").play(ProceduralAudio.Cue.MOVE, -10.0)


func _slider_text(value: float, caption: String, label: Label) -> void:
	var suffix := "°" if caption == "FIELD OF VIEW" else "%"
	label.text = "%s   •   %d%s" % [caption, roundi(value), suffix]


func _toggle_text(pressed: bool, item: CheckButton) -> void:
	item.text = "ON" if pressed else "OFF"


func _switch(index: int) -> void:
	_current = index
	var tab := _tabs.get_child(index) as Button
	for item: Button in _tabs.get_children():
		item.set_pressed_no_signal(item == tab)
	_root.get_node("Panel/VBox/Title").text = TABS[index]
	var compact: bool = TAB_GROUPS[index].size() > 8
	_grid.add_theme_constant_override("v_separation", 3 if compact else 5)
	var first: Control
	for i in range(0, _grid.get_child_count(), 2):
		var label := _grid.get_child(i) as Label
		var control := _grid.get_child(i+1) as Control
		control.visible = String(control.name) in TAB_GROUPS[index]
		label.visible = control.visible
		if control.visible:
			control.custom_minimum_size.y = 23 if compact else 26
			if first == null:
				first = control
			control.focus_neighbor_left = control.get_path_to(tab)
	if first != null:
		for button in _tabs.get_children():
			button.focus_neighbor_right = button.get_path_to(first)
		first.focus_neighbor_top = first.get_path_to(tab)
		_hint.text = first.tooltip_text
	_root.get_node("%Scroll").scroll_vertical = 0
