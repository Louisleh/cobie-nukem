extends Control
## Two cut-paper side plates. The panorama below the reticle stays uncovered.
const INK := Color("081428")
const DEEP := Color("0d2234")
const BRASS := Color("ffcb36")
const AQUA := Color("64ebdc")
const RED := Color("ff6749")
const CREAM := Color("fff4d2")
var health := 1.0
var armor := 0.0
var capacity := 0
var rounds := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func ammo(loaded: int, total: int) -> void:
	rounds = loaded
	capacity = total
	queue_redraw()


func _draw() -> void:
	var h := size.y
	var w := size.x
	if not get_parent().get_node("CobiePortrait").visible:
		_draw_touch()
		return
	if h < 54:
		draw_rect(Rect2(Vector2.ZERO,size), INK)
		draw_line(Vector2.ZERO, Vector2(w,0), BRASS, 1.0)
		draw_line(Vector2(w * 0.51,0), Vector2(w,0), AQUA, 1.0)
		for i in 6:
			_slash(Vector2(5 + i*4,h-3), Vector2(2,2),BRASS)
		return
	# Status appears center-out on the two silhouettes.
	var long_bar := w >= 590.0
	var reach := 234.0 if long_bar else 206.0
	var tail := 175.0
	var warn := health <= 0.30
	var tone := RED if warn else BRASS
	var hp := PackedVector2Array([Vector2(39,6), Vector2(reach+8,6), Vector2(reach-3,54), Vector2(35,54)])
	_plate(hp, tone)
	draw_line(Vector2(90,29), Vector2(reach-5,29),Color("264459"),0.95,true)
	for y: int in [17,40]:
		var on: bool = y == 17
		var color := tone if on else AQUA
		var fill := clampf(health if on else armor,0,1)
		var length := (reach - 161.0) * 0.10
		var highlights := PackedVector2Array()
		for index in 10:
			var spot := Vector2(154 + length * index + (3.0 if on else 0.0),y - 5.3)
			var value := clampf(fill*10.0-index,0.0,1.0)
			if value < 1.0:
				_slash(spot,Vector2(length - 1,11),Color("3f5064"))
			if value > 0.0:
				_slash(spot, Vector2((length-1)*value,11), color)
				highlights.append(spot)
				highlights.append(spot+Vector2((length-1)*value,0))
		if not highlights.is_empty():
			draw_multiline(highlights,CREAM,0.73,true)
		draw_line(Vector2(reach + (2 if on else -3),y-6),Vector2(reach-1 if on else reach-6,y+6),color,1.9,true)
	# Collar state appears only after finding it.
	var badge := get_parent().get_node("AccessLabel") as Label
	if badge.visible:
		_slash(Vector2(87,-9), Vector2(120,15),INK)
		draw_line(Vector2(95,-9), Vector2(202,-9), AQUA, 1.1,true)
		var eyelet := Vector2(badge.position.x, -1)
		draw_circle(eyelet,3.6,AQUA,true,-1,true)
		draw_circle(eyelet,1.45,INK,true,-1,true)
	# Tactical numeral, magazine, and reload line share a compact plate.
	var start := w - tail
	var ammo_frame := PackedVector2Array([Vector2(w-9,6),Vector2(w-9,54),Vector2(start-1,54),Vector2(start+10,6)])
	var low := capacity > 0 and rounds <= maxi(1, capacity / 4)
	_plate(ammo_frame,RED if low else AQUA)
	var pitch := 45.0 / clampf(float(capacity),1.0,12.0)
	var bars := mini(12,capacity)
	for i in bars:
		var p := Vector2(start+21 + i * pitch,25)
		var hot := (i * capacity) < rounds * bars
		_slash(p,Vector2(maxf(1,pitch-1),10), (RED if low else AQUA) if hot else Color("364659"))
	draw_line(Vector2(start+12.5,12),Vector2(start+4,49),Color("577790"),1.0,true)
	draw_line(Vector2(w-14,13),Vector2(w-14,46),Color("43576a"),1.0,true)


func _plate(poly: PackedVector2Array, color: Color) -> void:
	var ring := poly.duplicate()
	ring.append(ring[0])
	draw_colored_polygon(poly, DEEP)
	draw_polyline(ring, INK, 5.0,true)
	draw_line(poly[0],poly[-1],color,1.35,true)
	draw_line(poly[1],poly[2],color,1.35,true)
	draw_line(poly[0],poly[1],color,1.35,true)


func _slash(pos: Vector2, extent: Vector2, color: Color) -> void:
	var lower := Vector2(-extent.y * 0.23,extent.y)
	var across := Vector2(extent.x,0)
	draw_primitive(PackedVector2Array([pos,pos+across,pos+across+lower,pos+lower]),PackedColorArray([color]),PackedVector2Array())


# Touch uses the same live values as the desktop rail. Derive all three
# gauges from the labels so they stay beneath the counts at every width.
func _draw_touch() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	var bar := get_parent()
	var hp := (bar.get_node("HealthTag") as Label).get_rect().merge((bar.get_node("HealthLabel") as Label).get_rect())
	var arm := (bar.get_node("ArmorTag") as Label).get_rect().merge((bar.get_node("ArmorLabel") as Label).get_rect())
	var ammo_box := (bar.get_node("AmmoLabel") as Label).get_rect()
	var name_box := (bar.get_node("WeaponLabel") as Label).get_rect()
	var tag := bar.get_node("AccessLabel") as Label
	var low := capacity > 0 and rounds <= maxi(1, capacity / 4)
	var load_color := RED if low else AQUA
	_touch_plate(hp, RED if health <= 0.30 else BRASS)
	_touch_plate(arm, AQUA)
	_touch_plate(ammo_box.merge(name_box), load_color)
	_touch_meter(hp, health, 10, RED if health <= 0.30 else BRASS)
	_touch_meter(arm, armor, 10, AQUA)
	if capacity > 0:
		_touch_meter(ammo_box, float(rounds) / capacity, mini(15, capacity), load_color)
	var divider := Vector2(ammo_box.position.x, 6)
	draw_line(divider, divider + Vector2(-5, size.y - 12), Color("447089"), 1.0, true)
	if not (bar.get_node("ReloadHint") as Label).visible:
		for i in 5:
			_slash(name_box.get_center() + Vector2(i*5-11, 13), Vector2(3, 4), BRASS)
	if tag.visible:
		var mid := tag.get_rect().get_center()
		var active := not tag.text.begins_with("NO ")
		var hue := BRASS if active else Color("376578")
		var width := minf(tag.size.x - 3.0, tag.get_combined_minimum_size().x + 19.0)
		var margin := (tag.size.x - width) * 0.5
		_slash(mid + Vector2(2 - width*0.5, -9), Vector2(width, 18), DEEP)
		for side in [-1, 1]:
			var end := mid + Vector2(side*width*0.5, 0)
			draw_line(end + Vector2(2,-9), end + Vector2(-2,9), hue, 1.1, true)
			if margin > 14:
				draw_line(end + Vector2(8*side,0), end + Vector2((margin-5)*side,0), hue, 0.8)


func _touch_plate(box: Rect2, color: Color) -> void:
	var origin := Vector2(box.position.x + 3, 2)
	var span := Vector2(box.size.x - 4, size.y - 4)
	_slash(origin, span, DEEP)
	draw_line(origin, origin + Vector2(-span.y*0.23, span.y), color, 1.5, true)
	draw_line(origin, origin + Vector2(span.x, 0), color, 0.9, true)


func _touch_meter(box: Rect2, fraction: float, segments: int, color: Color) -> void:
	var step := (box.size.x - 12) / segments
	for i in segments:
		var pos := Vector2(box.position.x + 1 + step*i, size.y - 7)
		var amount := clampf(fraction*segments - i, 0, 1)
		if amount < 1:
			_slash(pos, Vector2(step-1, 3.5), Color("3c5269"))
		if amount > 0:
			_slash(pos, Vector2((step-1)*amount, 3.5), color)
