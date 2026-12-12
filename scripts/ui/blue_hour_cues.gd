extends Control
## Signal-driven sign paint for three HUD labels. Each backing travels with its
## own label, including transitions, scaling, subtitle preferences, and fades.
const INK := Color("081729eb")
const HONEY := Color("ffca32")
const CYAN := Color("7af7e6")
var label: Label

static func install(hud: CanvasLayer) -> void:
	for id in ["ObjectiveLabel", "NotificationLabel", "InteractionLabel", "CaptionLabel"]:
		var backing := new() as Control
		backing.name = "Strip"
		var owner_label := hud.get_node("Root/" + id) as Label
		owner_label.add_child(backing)


func _ready() -> void:
	label = get_parent() as Label
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.draw.connect(queue_redraw)
	resized.connect(queue_redraw)


func _draw() -> void:
	if label == null or label.text.is_empty():
		return
	var font := label.get_theme_font("font")
	var em := label.get_theme_font_size("font_size")
	var measure := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, em)
	var left := label.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT
	var primary := label.name == &"ObjectiveLabel"
	var caption := label.name == &"CaptionLabel"
	var height := minf(size.y + 3.0, maxf(14, label.get_line_count() * font.get_height(em) + 7.0))
	var span := minf(size.x, measure.x)
	var start := -5.0 if left else (size.x - span)*0.5 - 7.0
	var y := (size.y - height)*0.5
	var end := start + span + 14.0
	var base := INK
	if label.name == &"NotificationLabel": base.a = 0.74
	if caption:
		draw_rect(Rect2(start,y,span+14,height), Color("051123c4"))
		return
	draw_colored_polygon(PackedVector2Array([
		Vector2(start,y),Vector2(end+4,y),
		Vector2(end,y+height), Vector2(start-4,y+height)
	]), base)
	if primary:
		var tip := end + 4
		for i in 2:
			var x := tip + (i+1)*3.4
			draw_line(Vector2(x,y+0.2),Vector2(x-4,y+height),HONEY,1.4,true)
		if left:
			var center := Vector2(-15,size.y*0.5)
			draw_circle(center,12, INK,true,-1,true)
			draw_circle(center,9.5,HONEY,true,-1,true)
			draw_circle(center+Vector2(0,2.2),3.6,INK,true,-1,true)
			for k in 4:
				var angle := 3.5 + k*0.81
				draw_circle(center+Vector2.from_angle(angle)*5.5,1.55,INK,true,-1,true)
	elif label.name == &"InteractionLabel":
		draw_line(Vector2(start-4,y+height),Vector2(end,y+height),CYAN,1.3,true)
