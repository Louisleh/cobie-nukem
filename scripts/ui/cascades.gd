class_name CivicFront
extends RefCounted
## Shared front-end art direction. Native Controls still own input and focus.
## The rain, glints and individual button responses have no gameplay state.

const BRASS := preload("res://assets/ui/blue_hour/brass.ttf")
const INK := Color("07132a")
const GOLD := Color("ffca32")
const IVORY := Color("fff7df")
const MINT := Color("76f4d6")
const MIST := Color("b7d5db")
const SMOKE := Color("87a4b5")
const EMBER := Color("ff8e61")
const HERO := preload("res://assets/ui/blue_hour/cobie.svg")
const MARK := preload("res://assets/ui/blue_hour/wordmark.svg")
const PARK := preload("res://assets/ui/blue_hour/stadium.svg")
const PICTOGRAMS := preload("res://assets/ui/blue_hour/symbols.svg")

enum Icon { NONE = -1, PLAY, CONTINUE, INPUT, OPTIONS, CREDITS, EXIT, MAP, GEAR, BALL, FLAG, BACKUP, BACK, SOUND, PAW, CHECK, ARROW }
enum Treatment { MENU, STATION, ACTION, BACK, DIFFICULTY, CARD, GEAR }


static func setting(node: Node, section: StringName, key: StringName, fallback: Variant) -> Variant:
	var settings := node.get_node_or_null("/root/SettingsManager")
	if settings == null:
		return fallback
	return settings.get_value(section, key, fallback)


static func reduced(node: Node) -> bool:
	return bool(setting(node, &"accessibility", &"reduced_motion", false))


static func type_scale(node: Node) -> float:
	return clampf(float(setting(node, &"accessibility", &"text_scale", 1.0)), 1.0, 1.5)


static func safe_bounds(parent: Control) -> Rect2:
	# Desktop windows can be arbitrarily positioned. OS cutout coordinates
	# describe a full-screen mobile viewport, never the origin of a desktop.
	var bounds := Rect2(Vector2.ZERO, parent.size)
	if not OS.has_feature("mobile"):
		return bounds
	var display := Vector2(DisplayServer.screen_get_size())
	var inset := Rect2(DisplayServer.get_display_safe_area())
	if display.x < 1 or display.y < 1 or not inset.has_area():
		return bounds
	var factor := parent.size / display
	return bounds.intersection(Rect2(inset.position * factor, inset.size * factor))


static func place(item: Control, x: float, y: float, w: float, h: float) -> void:
	item.position = Vector2(roundf(x), roundf(y))
	item.size = Vector2(maxf(1, roundf(w)), maxf(1, roundf(h)))


static func opening_bill(safe: Rect2) -> Rect2:
	var h := safe.size.y
	var w := safe.size.x
	var left := maxf(w * .475, minf(w * .51, h * .78))
	var span := minf(w - left - h / 36, h * .995)
	return Rect2(safe.position + Vector2(left, h*.05), Vector2(span, h*.9))


static func letter(item: Control, font_size: int, color := IVORY, display := true) -> void:
	if display:
		item.add_theme_font_override(&"font", BRASS)
	item.add_theme_font_size_override(&"font_size", font_size)
	item.add_theme_color_override(&"font_color", color)
	item.add_theme_color_override(&"font_shadow_color", Color.TRANSPARENT)
	if item is Label:
		item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


static func fit(item: Control, preferred: float, max_width: float, caption: String) -> void:
	var font := item.get_theme_font(&"font")
	var point := maxi(6, roundi(preferred))
	while point > 6 and font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, point).x > max_width:
		point -= 1
	item.add_theme_font_size_override(&"font_size", point)


static func symbol(icon: int) -> Texture2D:
	var art := AtlasTexture.new()
	art.atlas = PICTOGRAMS
	art.region = icon_region(icon)
	art.filter_clip = true
	return art


static func icon_region(icon: int) -> Rect2:
	return Rect2(icon % 4 * 96, floori(icon / 4.0) * 96, 96, 96)


static func flat(color: Color, edge := Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = edge
	if edge.a > 0.0:
		box.border_width_bottom = 1
	return box


static func scroll_theme(container: ScrollContainer) -> void:
	var bar := container.get_v_scroll_bar()
	var track := flat(Color("0a1c31"))
	track.content_margin_left = 4
	track.content_margin_right = 4
	bar.add_theme_stylebox_override(&"scroll", track)
	bar.add_theme_stylebox_override(&"grabber", flat(Color("438484")))
	bar.add_theme_stylebox_override(&"grabber_highlight", flat(MINT))
	bar.add_theme_stylebox_override(&"grabber_pressed", flat(GOLD))
	var frame := flat(Color(INK, 0))
	frame.border_color = MINT
	frame.border_width_right = 1
	container.add_theme_stylebox_override(&"focus", frame)


static func veil(parent: Control, stops: PackedFloat32Array, colors: PackedColorArray, vertical := false) -> TextureRect:
	for i in colors.size():
		if colors[i].a == 0:
			colors[i] = Color(INK, 0)
	var gradient := Gradient.new()
	gradient.offsets = stops
	gradient.colors = colors
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2.DOWN if vertical else Vector2.RIGHT
	texture.width = 2 if vertical else 512
	texture.height = 512 if vertical else 2
	var layer := TextureRect.new()
	layer.name = "Shade"
	layer.texture = texture
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return layer


static func backdrop(layer: Control, texture: Texture2D) -> TextureRect:
	var art := TextureRect.new()
	art.name = "BackdropArt"
	art.texture = texture
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	layer.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return art


static func opening(root: Control, backdrop_node: Control, hero: TextureRect, main: bool) -> void:
	backdrop(backdrop_node, PARK)
	var dim := Color("061327f4") if main else Color("07173394")
	veil(backdrop_node, [0, .3, .55, .78, 1], [Color.TRANSPARENT, Color.TRANSPARENT, Color(dim, dim.a * .63), dim, Color("07152b9b")])
	veil(backdrop_node, [0, .57, 1], [Color.TRANSPARENT, Color.TRANSPARENT, Color("07142b98")], true)
	var weather := rain(backdrop_node, true) as Squall
	if not reduced(root):
		weather.elapsed = fmod(Time.get_ticks_msec() * .001, 4096.0)
	hero.texture = HERO
	hero.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not reduced(root) and not bool(setting(root, &"video", &"reduced_flashes", false)):
		var glint := Glint.new()
		glint.phase = fmod(Time.get_ticks_msec() * .001, 5.8)
		hero.add_child(glint)
		glint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func rain(parent: Control, enabled: bool, window := false) -> Control:
	var weather := Squall.new()
	weather.window = window
	weather.name = "Rain"
	weather.visible = enabled
	parent.add_child(weather)
	weather.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	weather.set_process(enabled and not reduced(parent))
	return weather


static func reveal(parent: Control) -> void:
	# The diagonal cut follows the lettering. Only the backdrop is affected.
	# Visible controls remain at their resting positions for immediate input.
	if reduced(parent) or setting(parent, &"video", &"reduced_flashes", false):
		return
	var width := parent.size.x
	var height := parent.size.y
	if width <= 1 or height <= 1:
		return
	var shape := Node2D.new()
	shape.name = "Reveal"
	parent.add_child(shape)
	var tilt := height * .21
	var shade := Polygon2D.new()
	shade.polygon = PackedVector2Array([Vector2(tilt, 0), Vector2(width*1.4, 0), Vector2(width*1.4, height), Vector2(0, height)])
	shade.color = Color(INK, .72)
	shape.add_child(shade)
	for i in 3:
		var ribbon := Polygon2D.new()
		var offset := tilt - 9 - 9 * i
		ribbon.polygon = PackedVector2Array([Vector2(offset, 0), Vector2(offset + 4, 0), Vector2(offset - tilt, height)])
		ribbon.color = Color(MINT if i != 1 else GOLD, .36)
		shape.add_child(ribbon)
	shape.position.x = -tilt
	var pull := shape.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pull.tween_property(shape, "position:x", width + tilt, .22)
	pull.tween_property(shape, "modulate:a", 0.0, .15).set_delay(.06)
	pull.chain().tween_callback(shape.queue_free)


static func decorate(button: Button, treatment: int, glyph := Icon.NONE, point := 15) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var native := StyleBoxEmpty.new()
	var listed := treatment in [Treatment.MENU, Treatment.STATION, Treatment.GEAR]
	if listed:
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		native.content_margin_left = 36 if glyph >= 0 else 10
	elif treatment == Treatment.BACK:
		native.content_margin_left = 17
	elif treatment == Treatment.ACTION:
		native.content_margin_right = 9
	for state in [&"normal", &"hover", &"focus", &"pressed", &"hover_pressed", &"disabled"]:
		button.add_theme_stylebox_override(state, native)
	var active := treatment == Treatment.ACTION
	letter(button, point, INK if active else IVORY)
	button.add_theme_color_override(&"font_hover_color", INK if active else IVORY)
	button.add_theme_color_override(&"font_focus_color", INK)
	button.add_theme_color_override(&"font_pressed_color", INK)
	button.add_theme_color_override(&"font_hover_pressed_color", INK)
	button.add_theme_color_override(&"font_disabled_color", SMOKE)
	button.add_theme_color_override(&"font_outline_color", Color.TRANSPARENT)
	var ribbon := Ribbon.new()
	ribbon.name = "Ribbon"
	ribbon.treatment = treatment
	ribbon.glyph = glyph
	ribbon.button = button
	ribbon.show_behind_parent = true
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(ribbon)
	ribbon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.draw.connect(ribbon.queue_redraw)
	button.focus_entered.connect(ribbon.arrive)
	button.gui_input.connect(ribbon.pointer)
	button.button_down.connect(ribbon.depress)
	button.button_up.connect(ribbon.release)
	button.focus_exited.connect(ribbon.leave)


class Ribbon extends Control:
	var treatment := Treatment.MENU
	var glyph := Icon.NONE
	var button: Button
	var response: Tween
	var offset := 0.0
	var down := false

	func _move(start: float, finish: float, duration: float) -> void:
		if not is_inside_tree():
			return
		if response != null:
			response.kill()
		if CivicFront.reduced(self):
			offset = 0
			queue_redraw()
			return
		response = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		response.tween_method(_shift, start, finish, duration)

	func _shift(value: float) -> void:
		offset = value
		queue_redraw()

	func arrive() -> void:
		if not button.disabled:
			button.add_theme_color_override(&"font_hover_color", INK)
			_move(-3.5 if treatment == Treatment.CARD else -6.0, 0, .17)

	func pointer(event: InputEvent) -> void:
		# Scene changes can place a new control under a stationary cursor,
		# including the synthetic cursor left by an emulated tap.
		if button.disabled or button.has_focus() or not event is InputEventMouseMotion:
			return
		if event.device != InputEvent.DEVICE_ID_EMULATION and not event.relative.is_zero_approx():
			button.grab_focus()

	func leave() -> void:
		button.add_theme_color_override(&"font_hover_color", INK if treatment == Treatment.ACTION else IVORY)
		release()

	func depress() -> void:
		down = true
		_move(offset, -3.0, .06)

	func release() -> void:
		down = false
		_move(offset, 0.0, .1)

	func _draw() -> void:
		if size.x < 3 or size.y < 3:
			return
		var selected := button.toggle_mode and button.button_pressed
		var focus := button.has_focus()
		var enabled := not button.disabled
		var menu := treatment == Treatment.MENU
		var primary := treatment == Treatment.ACTION
		var selector := treatment in [Treatment.CARD, Treatment.DIFFICULTY]
		var highlight := enabled and (selected or focus or primary)
		var w := size.x
		var h := size.y
		var center := h * .5
		var edge := minf(7, h * .18)
		var shift := offset if focus else 0.0
		var fg := (INK if highlight else MINT) if enabled else SMOKE
		var fill := GOLD if primary or menu else MINT
		if selected and selector:
			fill = GOLD
		if focus and selected and not selector:
			fill = Color("fcf7d9")
		if down:
			fill = Color("fff8e2")
		if highlight:
			var a := shift + (2.0 if down else 0.0)
			var b := w - a
			var shape := PackedVector2Array([
				Vector2(a + edge, 1), Vector2(b, 1), Vector2(b - edge, h - 2), Vector2(a, h - 2)])
			if not down:
				var shadow := shape.duplicate()
				for i in shadow.size():
					shadow[i].y += 2
				draw_colored_polygon(shadow, Color("cc671c") if fill == GOLD else Color("23777c"))
			draw_colored_polygon(shape, fill)
			draw_line(shape[1], shape[2], fill, 1, true)
			draw_line(shape[3], shape[0], fill, 1, true)
			draw_line(shape[0], shape[1], Color("fffce97e"), 1, true)
			if focus:
				draw_line(Vector2(a+edge-3, 1), Vector2(a-3, h-2), IVORY, 2, true)
				draw_line(Vector2(b+3, 1), Vector2(b-edge+3, h-2), IVORY, 2, true)
			if (menu or primary) and glyph != Icon.BACK:
				draw_texture_rect_region(PICTOGRAMS, Rect2(w - 24 + shift * .35, center - 8, 16, 16), CivicFront.icon_region(Icon.ARROW), INK)
			elif selector and selected:
				var check := Rect2(w - 15, 3, 11, 11) if treatment == Treatment.CARD else Rect2(w - 12, 1, 9, 9)
				draw_texture_rect_region(PICTOGRAMS, check, CivicFront.icon_region(Icon.CHECK), INK)
		elif treatment == Treatment.CARD or treatment == Treatment.DIFFICULTY:
			draw_colored_polygon(PackedVector2Array([Vector2(edge,1), Vector2(w,1), Vector2(w-edge,h-1), Vector2(0,h-1)]), Color("19314b"))
			draw_line(Vector2(edge,1), Vector2(0,h-1), Color("19314b"), 1, true)
			draw_line(Vector2(w,1), Vector2(w-edge,h-1), Color("19314b"), 1, true)
			draw_line(Vector2(1,h-1), Vector2(w-edge,h-1), Color("3d6072"), .7, true)
		elif treatment == Treatment.GEAR:
			draw_rect(Rect2(0, 0, w, h - 1), Color("15304bea"))
			draw_line(Vector2(0,h-1), Vector2(w,h-1), Color("2a5269"), .5)
		if glyph >= 0:
			var side := minf(18,h*.63)
			draw_texture_rect_region(PICTOGRAMS, Rect2(11 + shift * .4, center-side*.5, side, side), CivicFront.icon_region(glyph), fg)


class Squall extends Control:
	var elapsed := 0.0
	var window := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		elapsed = fmod(elapsed + delta, 4096)
		queue_redraw()

	func _draw() -> void:
		if size.x < 8 or size.y < 8:
			return
		var drops := PackedVector2Array()
		var area := Rect2(0, 0, size.x, size.y)
		if window:
			area = Rect2(size.x * .52, size.y * .08, size.x * .48, size.y * .44)
		for i in (36 if window else 96):
			var d := .34 + fmod(i * .347, .7)
			var y := fposmod(i * 79.4 + elapsed * d * 312, area.size.y + 20)
			var x := fposmod(i * 157.15 - y * .38, area.size.x + 24)
			var p := area.position + Vector2(x, y - 16)
			drops.append(p)
			drops.append(p + Vector2(-4,10)*d)
		draw_multiline(drops, Color(.72,.94,1,.21), .48, true)


class Glint extends Control:
	var phase := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		phase = fmod(phase + delta, 5.8)
		if phase <= 1.6 or phase - delta <= 1.6:
			queue_redraw()

	func _draw() -> void:
		if phase > 1.6:
			return
		var gain := sin(PI * phase / 1.6)
		var p := size * Vector2(.57,.234)
		var radius := size.y * .072 * gain
		var star := PackedVector2Array()
		for i in 8:
			star.append(p + Vector2.RIGHT.rotated(i * PI / 4 - .16) * (radius if i%2==0 else radius*.11))
		if radius > .5:
			draw_colored_polygon(star, Color(1,.98,.82,.88*gain))
