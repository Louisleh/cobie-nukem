class_name CobiePortrait
extends Control

enum State { HEALTHY, CRITICAL }

const HEALTHY_TEXTURE := preload("res://assets/ui/blue_hour/cobie_ready.svg")
const CRITICAL_TEXTURE := preload("res://assets/ui/blue_hour/cobie_hurt.svg")
const BRACE := preload("res://assets/ui/blue_hour/cobie_grit.svg")
const PRIZE := preload("res://assets/ui/blue_hour/cobie_fetch.svg")
const CRITICAL_THRESHOLD := 0.65

@export var ring_color := Color("ffd04b"):
	set(value):
		ring_color = value
		queue_redraw()

@export_range(0.0, 1.0) var health_ratio := 1.0:
	set(value):
		var before := health_ratio
		health_ratio = clampf(value, 0.0, 1.0)
		if _bound and not is_equal_approx(before, health_ratio):
			react(BRACE if health_ratio < before else PRIZE, 0.38 if health_ratio < before else 0.64)
		_bound = true
		queue_redraw()

var _expression: Texture2D
var _duration := 0.0
var _remaining := 0.0
var _still := false
var _bound := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(false)


func portrait_state() -> State:
	if health_ratio < CRITICAL_THRESHOLD:
		return State.CRITICAL
	return State.HEALTHY


func react(image: Texture2D, duration: float) -> void:
	if not is_inside_tree():
		return
	var settings := get_node_or_null("/root/SettingsManager")
	_still = settings != null and settings.get_value(&"accessibility", &"reduced_motion", false)
	_expression = image
	_remaining = duration
	_duration = duration
	queue_redraw()
	set_process(true)


func _process(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		_remaining = 0.0
		_expression = null
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var edge := minf(size.x, size.y)
	var tex: Texture2D = CRITICAL_TEXTURE if portrait_state() == State.CRITICAL else HEALTHY_TEXTURE
	if _expression != null:
		tex = _expression
	var center := size * 0.5
	var hurt := health_ratio < 0.30
	var tint := Color("ff6748") if hurt else ring_color
	var r := edge * 0.376
	draw_circle(center + Vector2(0,4),r + 3,Color("081527ec"),true,-1.0,true)
	draw_circle(center,r + 2.5,Color("081527"),true,-1.0,true)
	draw_circle(center,r,Color("154056"),true,-1.0,true)
	draw_arc(center,r-1,1.3,5.74,60,tint,3.0,true)
	draw_arc(center,r-5,2.48,4.05,26,Color("65ccd780"),1.4,true)
	for i in 6:
		var angle := 1.92 + i * 0.094
		var axis := Vector2.from_angle(angle)
		draw_line(center + axis * (r - 6),center + axis * (r - 2),tint,1.5,true)
	var phase := _remaining / maxf(_duration,0.001)
	var lift := 0.0 if _still else sin(2.0 * PI * phase) * phase
	draw_set_transform(center + Vector2(1.2, -3.0 + lift * 4.0), 0.06 * lift)
	draw_texture_rect(tex, Rect2(Vector2.ONE * -edge * 0.49,Vector2.ONE * edge * 0.98),false)
