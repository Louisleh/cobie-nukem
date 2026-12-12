extends Control
## A full-height illustrated cutaway with native, focusable action controls.
## Owns layout and navigation feedback. The UI owns every state transition.
const TYPE := preload("res://assets/ui/blue_hour/brass.ttf")
const ART := [
	preload("res://assets/ui/blue_hour/halftime.png"),
	preload("res://assets/ui/blue_hour/comeback.png"),
	preload("res://assets/ui/blue_hour/champion.png")
]
const CAMPAIGN := preload("res://resources/campaign/episode_one.tres")
const INK := Color("071026")
const CLOUD := Color("fff6df")
const MINT := Color("79f1d7")
const RED := Color("ff6242")
const GOLD := Color("ffca32")
enum Page { PAUSE, RETRY, RESULT }
var page: Page
var panel: Control
var box: Control
var slug: Label
var _active: Button
var _bounds := Vector2(640,360)
var _margin := 30.0
var _edge := 290.0
var _scale := 1.0
var _rise := 0.0
var _tween: Tween
var _buttons: Array[Button] = []


func mount(layer: CanvasLayer, mode: Page) -> void:
	page = mode
	var shade := layer.get_node("Dim" if mode == Page.PAUSE else "Background") as ColorRect
	panel = layer.get_node("Panel")
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	box = panel.get_node("VBox")
	shade.color = INK
	shade.add_child(self)
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	slug = Label.new()
	box.add_child(slug)
	for item: Button in panel.find_children("*","Button",true,false):
		_skin_button(item)
	for item: Label in panel.find_children("*","Label",true,false):
		item.add_theme_font_override("font", TYPE)
		item.add_theme_constant_override("outline_size", 0)
		item.add_theme_constant_override("shadow_offset_x", 0)
		item.add_theme_constant_override("shadow_offset_y", 0)
		item.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		item.clip_text = true
		item.mouse_filter = MOUSE_FILTER_IGNORE
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.custom_minimum_size = Vector2.ZERO
		item.size_flags_vertical = 0
		item.size_flags_horizontal = 0
		item.set_anchors_preset(PRESET_TOP_LEFT)
	shade.resized.connect(arrange)
	layer.visibility_changed.connect(_enter)
	arrange()


func _enter() -> void:
	_active = null
	if not is_visible_in_tree():
		return
	arrange()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var settings := get_node_or_null("/root/SettingsManager")
	_rise = 0.0
	if settings == null or not bool(settings.get_value(&"accessibility",&"reduced_motion",false)):
		_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_method(_cut_in,1.0,0.0,0.24)


func _cut_in(t: float) -> void:
	_rise = t
	queue_redraw()


func _skin_button(button: Button) -> void:
	button.add_theme_font_override("font",TYPE)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.clip_text = true
	button.custom_minimum_size = Vector2.ZERO
	button.add_theme_constant_override("outline_size",0)
	for key: String in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
		var style := StyleBoxFlat.new()
		var highlight := key in ["focus","pressed","hover","hover_pressed"]
		style.skew = Vector2(-0.11,0)
		style.bg_color = Color("132c46") if not highlight else MINT
		if key == "focus":
			style.bg_color = GOLD
		if key == "pressed":
			style.bg_color = CLOUD
		if key == "normal":
			style.border_width_left = 2
			style.border_color = Color("32566a")
		style.content_margin_left = 12
		style.content_margin_right = 8
		style.content_margin_bottom = 0
		style.content_margin_top = 0
		style.anti_aliasing_size = 0.5
		button.add_theme_stylebox_override(key,style)
		button.add_theme_color_override("font_"+key+"_color",INK if highlight else CLOUD)
	button.add_theme_color_override("font_color",CLOUD)
	button.focus_entered.connect(_focus.bind(button))
	button.mouse_entered.connect(_hover.bind(button))
	button.pressed.connect(_press.bind(button))


func _hover(button: Button) -> void:
	if button.is_visible_in_tree() and not button.disabled and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		button.grab_focus()


func _focus(button: Button) -> void:
	# Automatic focus on entry stays quiet under the result stinger.
	if _active != null and _active != button:
		ProceduralAudio.navigate(self, ProceduralAudio.Cue.MOVE, -7.0)
	_active = button
	queue_redraw()


func _press(button: Button) -> void:
	if button.name == &"ResumeButton":
		return # PauseMenu.resume also covers Escape and the controller's Back button.
	var returning := button.name in [&"MainMenuButton", &"DoghouseButton", &"CloseButton"]
	var cue := ProceduralAudio.Cue.BACK if returning else ProceduralAudio.Cue.ACCEPT
	ProceduralAudio.navigate(self, cue, -4.0)


func _fit(text: String, max_width: float, preferred: float) -> int:
	var point := roundi(preferred)
	while point > 8 and TYPE.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x > max_width:
		point -= 1
	return point


func _label(item: Label, x: float, y: float, width: float, h: float, point: float, color: Color) -> void:
	var f := _fit(item.text,width, minf(h * 0.90, point * _scale))
	item.add_theme_font_size_override("font_size",f)
	item.add_theme_color_override("font_color",color)
	item.position = Vector2(roundf(x),roundf(y))
	item.size = Vector2(roundf(width),roundf(h))


func _action(item: Button, x: float, y: float, width: float, h: float, point: float) -> void:
	if not item.visible:
		return
	_buttons.append(item)
	item.add_theme_font_size_override("font_size", _fit(item.text, width-24.0, minf(h * 0.65,point*_scale)))
	item.position = Vector2(roundf(x),roundf(y))
	item.size = Vector2(roundf(width),roundf(h))


func arrange() -> void:
	if not is_inside_tree() or not is_instance_valid(panel):
		return
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		_scale = clampf(float(settings.get_value(&"accessibility",&"text_scale",1.0)),1.0,1.5)
	var screen := get_viewport()
	var ratio := float(screen.size.x) / maxf(1,screen.size.y)
	_bounds = Vector2(minf(screen.get_visible_rect().size.x,roundf(360.0*ratio)),360)
	var width := _bounds.x
	_margin = roundf(0.055 * width) + maxf(0.0, width - 700.0)*0.38
	var base := 0.495 if page == Page.RESULT else 0.43
	var span := clampf(width*base,198.0 if page != Page.RESULT else 241.0,316.0)
	_edge = _margin + span + (14.0 if width < 540 else 24.0)
	panel.position = Vector2(_margin,0)
	panel.size = Vector2(span,360)
	box.position = Vector2.ZERO
	box.size = panel.size
	_buttons.clear()
	var state := get_node_or_null("/root/GameState")
	var meta := CAMPAIGN.metadata_for(state.current_level_id) if state != null else null
	slug.text = meta.title if meta != null else "COBIE NUKEM"
	match page:
		Page.PAUSE: _pause(span)
		Page.RETRY: _retry(span)
		Page.RESULT: _result(span)
	_focus_ring()
	queue_redraw()


func _pause(span: float) -> void:
	_label(slug,0,16,span,18,13,MINT)
	_label(box.get_node("Title"),0,32,span,50,43,CLOUD)
	var line := box.get_node("Quip") as Label
	line.text = "THE INCIDENT CAN WAIT."
	var view := panel.get_parent().get_parent()
	if view.has_method("get_hud"):
		var hud := view.call("get_hud") as GameHUD
		if is_instance_valid(hud) and not hud._objective_text.is_empty():
			line.text = hud._objective_text
	_label(line,0,79,span,22,14,GOLD)
	var j := 0
	for key: String in ["ResumeButton","OptionsButton","RestartButton","FeedbackButton","MainMenuButton"]:
		var button := box.get_node(key) as Button
		_action(button,0,114 + j*41,span-4,35,17)
		j += 1
	_label(box.get_node("BuildLabel"),0,323,span,21,10,Color("8ea7bd"))


func _retry(span: float) -> void:
	var actions := box.get_node("Buttons") as Control
	_label(slug,0,72,span,22,15,RED)
	_label(box.get_node("Title"),0,94,span,52,42,CLOUD)
	_label(box.get_node("QuipLabel"),0,149,span,24,16,GOLD)
	_action(actions.get_node("RetryButton"),0,202,span-5,39,18)
	_action(actions.get_node("MainMenuButton"),0,247,span-5,39,18)


func _result(span: float) -> void:
	var summary: Dictionary = panel.get_parent().get("_summary")
	slug.text = String(summary.get("title",slug.text)).to_upper()
	_label(slug,0,7,span,19,13,MINT)
	_label(box.get_node("Title"),0,26,span,39,34,CLOUD)
	_label(box.get_node("RankLabel"),0,65,span,22,17,GOLD)
	box.get_node("Tagline").hide()
	var stats := box.get_node("Stats") as Control
	var column := (span-10.0) * 0.5
	for i in 6:
		var key: String = ["Time","Secrets","Enemies","Accuracy","Damage","Control"][i]
		var left := column * (i%2) + (2 if i%2 else 0)
		var top := 96 + (i/2) * 28
		var caption := stats.get_node(key+"Label") as Label
		var value := stats.get_node(key+"Value") as Label
		var a := roundf(column * (0.39 if key == "Control" else 0.49))
		_label(caption,left,top,a-3,24,12,Color("a2c0cd"))
		_label(value,left+a,top,column-a-11,24,15,CLOUD)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var next := box.get_node("Buttons/ContinueButton") as Button
	var group := box.get_node("Buttons")
	var replay := group.get_node("ReplayButton") as Button
	var other := group.get_node("MainMenuButton") as Button
	var report := group.get_node("FeedbackButton") as Button
	var home := group.get_node("DoghouseButton") as Button
	var w := roundf((span-14)*0.5)
	_action(next if next.visible else replay,0,192,span-6,37,16)
	if next.visible:
		_action(replay,0,235,w,34,15)
		_action(home,w+8,235,w,34,15)
		_action(other,0,275,w,34,15)
		_action(report,w+8,275,w,34,15)
	else:
		_action(home,0,235,span-6,34,15)
		_action(other,0,275,w,34,15)
		_action(report,w+8,275,w,34,15)
	_label(box.get_node("BuildLabel"),0,319,span,20,10,Color("8ea7bd"))


func _focus_ring() -> void:
	for i in _buttons.size():
		var a := _buttons[i]
		var b := _buttons[(i+1)%_buttons.size()]
		a.focus_next = a.get_path_to(b)
		b.focus_previous = b.get_path_to(a)
		if page == Page.RESULT:
			# Godot can prefer the wide button above a pair to its closer sibling.
			var previous := _buttons[i - 1]
			a.focus_neighbor_left = a.focus_previous if previous.position.y == a.position.y else NodePath(".")
			a.focus_neighbor_right = a.focus_next if b.position.y == a.position.y else NodePath(".")
		else:
			a.focus_neighbor_bottom = a.focus_next
			b.focus_neighbor_top = b.focus_previous


func _draw() -> void:
	var w := _bounds.x
	var accent := RED if page == Page.RETRY else MINT
	var texture := ART[page] as Texture2D
	var start := _edge-38
	var wide := w-start
	var crop := 360.0 / wide
	var uv := Vector2(minf(1.0,1.0/crop),minf(1.0,crop))
	var src := Vector2(texture.get_size())
	draw_texture_rect_region(texture,Rect2(start,0,wide,360),
			Rect2(src*(Vector2.ONE-uv)*0.5,src*uv))
	var x := _edge - 22*_rise
	var edge := PackedVector2Array([Vector2(0,0),Vector2(x+50,0),Vector2(x-22,360),Vector2(0,360)])
	draw_polygon(edge,PackedColorArray([INK,Color("0a1b37"),Color("08152d"),INK]))
	# Run the opaque border beneath the accent to seal the cut at every scale.
	draw_line(edge[1]+Vector2(4,0),edge[2]+Vector2(4,0),INK,9.0,true)
	draw_line(edge[1],edge[2],accent,2.4,true)
	for i in 4:
		var p := Vector2(x+26-i*6,0)
		draw_line(p,p+Vector2(-5,25),GOLD,3.5,true)
	if page == Page.RESULT:
		for j in 4:
			draw_line(Vector2(_margin,93+j*28),Vector2(_edge-32,93+j*28),Color("304763"),0.65)
	if is_instance_valid(_active) and _active.has_focus() and _active.is_visible_in_tree():
		var p := _active.get_global_rect().position + Vector2(-7,_active.size.y*0.5)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-7,-6),p,p+Vector2(-7,6)]),GOLD)
