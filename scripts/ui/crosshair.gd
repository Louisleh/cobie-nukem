class_name RetroCrosshair
extends Control

@export var target_locked := false:
	set(value):
		target_locked = value
		queue_redraw()
@export var high_contrast := false:
	set(value): high_contrast = value; queue_redraw()

var _shot_result: StringName = &""
var _shot_result_time := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

func show_shot_result(kind: StringName) -> void:
	_show_shot_result(kind)


func show_shot_feedback(event: CombatFeedbackEvent) -> void:
	var kind := event.legacy_kind()
	if event.hit_type == CombatFeedbackEvent.HitType.ENEMY and event.killed:
		kind = &"kill"
	_show_shot_result(kind)


func _show_shot_result(kind: StringName) -> void:
	var priority_map := {
		&"": 0,
		&"miss": 1,
		&"world": 2,
		&"destructible": 3,
		&"enemy": 4,
		&"kill": 5,
	}
	if _shot_result_time > 0.0 and priority_map.get(_shot_result, 0) >= priority_map.get(kind, 0):
		return
	if not priority_map.has(kind):
		return
	# A pellet hitting an enemy takes priority over later pellets hitting scenery.
	_shot_result = kind
	_shot_result_time = 0.2 if kind == &"kill" or kind == &"enemy" or kind == &"destructible" else 0.13
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	_shot_result_time = maxf(0.0, _shot_result_time - delta)
	if _shot_result_time <= 0.0:
		_shot_result = &""
		set_process(false)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var color := (Color("00ffff") if target_locked else Color("ffff00")) if high_contrast else (Color("ffd34d") if target_locked else Color("fffcf1"))
	var ink := Color("081529dc")
	var contact := _shot_result in [&"enemy", &"kill", &"destructible"]
	var flare := clampf(_shot_result_time * 5.0, 0.0, 1.0)
	draw_circle(center, 1.4, ink, true, -1.0, true)
	draw_circle(center, 0.82, color, true, -1.0, true)
	var feedback_color := Color("ff603b") if _shot_result == &"enemy" else Color("ffd137")
	if _shot_result == &"world":
		draw_circle(center, 2.4, Color("ffbf57"), false, 0.85, true)
	elif _shot_result == &"miss":
		draw_arc(center, 7.0, 0.0, TAU, 32, Color("ccdfff90"), 0.7, true)
	for quadrant in 4:
		var angle := PI * 0.5 * quadrant
		var axis := Vector2.from_angle(angle)
		var gap := 3.2 + 1.4 * flare
		draw_line(center + axis * (gap-0.4), center + axis * (gap+4.6), ink, 2.0, true)
		draw_line(center + axis * gap, center + axis * (gap+4.1), color, 1.0, true)
		if target_locked:
			draw_arc(center, 9.4, angle-0.27, angle+0.27, 8, ink, 2.4, true)
			draw_arc(center, 9.4, angle-0.24, angle+0.24, 8, color, 1.35, true)
		if contact:
			var slash := Vector2.from_angle(angle + PI * 0.25)
			var tip := 5.8 + 2.5 * flare
			var foot := center + slash * (tip-3.0)
			var end := center + slash * (tip + (4.0 if _shot_result == &"kill" else 1.5))
			draw_line(foot, end, ink, 3.6, true)
			draw_line(foot, end, feedback_color if not high_contrast else Color.YELLOW, 2.15, true)
			if _shot_result == &"kill":
				draw_circle(end + slash * 2.8, 1.3, Color.WHITE,true,-1,true)
