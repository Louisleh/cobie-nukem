extends Control
## Small animated cels in the same 1,920 × 810 space as the mission artwork.
## These follow the same centered crop as the parent TextureRect. An idle
## render contains the same landmarks when motion and flashes are suppressed.

const Art := preload("res://scripts/ui/cascades.gd")
const FERRY := preload("res://assets/ui/blue_hour/ferry.svg")
const CHAIR := preload("res://assets/ui/blue_hour/chair.svg")
const WHEEL := preload("res://assets/ui/blue_hour/wheel.svg")
const TOWER := preload("res://assets/ui/blue_hour/tower.svg")
const CARS := [preload("res://assets/ui/blue_hour/car_mint.svg"), preload("res://assets/ui/blue_hour/car_red.svg")]
const EXTENT := Vector2(1920, 810)
const HUB := Vector2(1323, 234)

var _page := -1
var _time := 0.0
var _glints := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func show_page(index: int) -> void:
	if _page == index:
		return
	_page = index
	_time = 0
	_glints = not Art.reduced(self) and not Art.setting(self, &"video", &"reduced_flashes", false)
	set_process(not Art.reduced(self) and (index in [1, 2, 4] or _glints))
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if size.x < 1 or size.y < 1:
		return
	var factor := maxf(size.x / EXTENT.x, size.y / EXTENT.y)
	var origin := (size - EXTENT * factor) * .5
	draw_set_transform(origin, 0, Vector2.ONE * factor)
	match _page:
		0:
			if _glints:
				_star(Vector2(1325, 153), 33, 5.0)
		1:
			var drift := Vector2(sin(_time * .24) * 34.0, sin(_time * 1.92) * 4)
			draw_texture(FERRY, Vector2(880, 240) + drift)
			if _glints:
				_star(Vector2(1422, 357) + drift, 25, 6.1)
		2:
			_lift()
		3:
			if _glints:
				_meteor()
		4:
			_pier(origin, factor)


func _lift() -> void:
	for i in 8:
		var x := fposmod(124 + i * 267 + 24 * _time, 2136) - 64
		draw_texture(CHAIR, Vector2(x - 50, 245 - 257 * x / 1920 - 8))
	var flakes := PackedVector2Array()
	for i in 93:
		var y := fposmod(i * 49.13 + _time * (59 + i % 34), 566)
		var x := fposmod(i * 327.15 + y * .26 + 18 * sin(i + _time), 1920)
		flakes.append(Vector2(x, y))
		flakes.append(Vector2(x + 1.5, y + 3))
	draw_multiline(flakes, Color("e9fbffbb"), 3, true)


func _pier(origin: Vector2, factor: float) -> void:
	# Only the spokes rotate. Each car stays upright on its own pivot.
	var angle := _time * .105
	draw_set_transform(origin + HUB * factor, angle, Vector2.ONE * factor)
	draw_texture(WHEEL, Vector2(-156, -156))
	draw_set_transform(origin, 0, Vector2.ONE * factor)
	for i in 16:
		var pos := HUB + Vector2.RIGHT.rotated(i * TAU / 16.0 + angle) * 146
		draw_texture(CARS[i % 2], pos - Vector2(21, 8))
	draw_texture(TOWER, HUB - Vector2(100, 40))


func _meteor() -> void:
	var t := fmod(_time, 8.0) / 1.7
	if t >= 1:
		return
	var p := Vector2(1165, -7).lerp(Vector2(731, 164), t)
	var beam := Color(Color("fff2b4"), sin(t * PI))
	draw_line(p, p + Vector2(136, -53), beam, 2, true)
	draw_circle(p, 4, beam, true, -1, true)


func _star(p: Vector2, radius: float, period: float) -> void:
	var t := fmod(_time, period) / 1.8
	if t >= 1 or t <= 0:
		return
	var glow := sin(t * PI)
	if glow * radius < .8:
		return
	var path := PackedVector2Array()
	for i in 8:
		var r := radius if i % 2 == 0 else radius * .15
		path.append(p + Vector2.RIGHT.rotated(i * PI / 4 - .23) * r * glow)
	draw_colored_polygon(path, Color(Color("fffef2"), glow))
