class_name WeaponReloadMotion
extends Node

## Scene-local viewmodel articulation sampled by WeaponBase's reload clock.
## These offsets affect existing presentation meshes only.

enum Mechanism { MAGAZINE, PUMP, CHAMBER }

@export var mechanism := Mechanism.MAGAZINE
@export var viewmodel: Node3D
@export var moving_part: Node3D
@export var insert: Node3D

var _rest: Dictionary[Node3D, Transform3D] = {}
var _pump_ribs: Array[Node3D] = []


func _ready() -> void:
	if viewmodel == null or moving_part == null or insert == null:
		push_error("%s reload motion is missing a viewmodel part" % get_parent().name)
		return
	for part in [viewmodel, moving_part, insert]:
		_rest[part] = part.transform
	if mechanism == Mechanism.PUMP:
		for mesh in viewmodel.find_children("PumpRib*", "MeshInstance3D"):
			var rib := mesh as Node3D
			_pump_ribs.append(rib)
			_rest[rib] = rib.transform


func sample(phase: float, reduced_motion: bool) -> void:
	if _rest.is_empty():
		return
	var local_scale := 0.4 if reduced_motion else 1.0
	var body_scale := 0.0 if reduced_motion else 1.0
	match mechanism:
		Mechanism.MAGAZINE:
			var show_grip := _gesture(phase, 0.0, 0.19, 0.76, 1.0)
			var remove_magazine := _gesture(phase, 0.13, 0.45, 0.53, 0.79) * local_scale
			var rack_slide := _gesture(phase, 0.72, 0.82, 0.85, 0.96) * local_scale
			_offset(viewmodel, Vector3(-0.36, 0.31, -0.07) * show_grip * body_scale,
				Vector3(-0.08, 0.20, -0.60) * show_grip * body_scale)
			_offset(insert, Vector3(-0.16, -0.59, -0.03) * remove_magazine,
				Vector3(0.0, 0.0, -0.11) * remove_magazine)
			_offset(moving_part, Vector3(0.0, 0.0, -0.21) * rack_slide)
		Mechanism.PUMP:
			var show_breech := _gesture(phase, 0.0, 0.20, 0.69, 1.0)
			var rack_pump := _gesture(phase, 0.03, 0.24, 0.73, 0.98) * local_scale
			var feed_shell := _gesture(phase, 0.23, 0.46, 0.55, 0.82) * local_scale
			_offset(viewmodel, Vector3(-0.34, 0.13, -0.04) * show_breech * body_scale,
				Vector3(0.17, -0.12, 0.31) * show_breech * body_scale)
			var pump_offset := Vector3(0.0, 0.0, -0.35) * rack_pump
			_offset(moving_part, pump_offset)
			for rib in _pump_ribs:
				_offset(rib, pump_offset)
			_offset(insert, Vector3(-0.47, 0.25, 0.24) * feed_shell,
				Vector3(0.6, 0.0, 0.85) * feed_shell)
		Mechanism.CHAMBER:
			var show_chamber := _gesture(phase, 0.0, 0.20, 0.79, 1.0)
			var swing_drum := _gesture(phase, 0.05, 0.30, 0.67, 0.92) * local_scale
			var place_ball := _gesture(phase, 0.23, 0.42, 0.52, 0.70) * local_scale
			_offset(viewmodel, Vector3(-0.30, 0.12, -0.08) * show_chamber * body_scale,
				Vector3(-0.18, -0.28, 0.13) * show_chamber * body_scale)
			var chamber_offset := Vector3(-0.48, 0.16, -0.08) * swing_drum
			_offset(moving_part, chamber_offset, Vector3(0.0, 0.0, 0.54) * swing_drum)
			_offset(insert, chamber_offset + Vector3(-0.06, 0.44, 0.04) * place_ball)


func reset_pose() -> void:
	for part in _rest:
		part.transform = _rest[part]


func _offset(part: Node3D, translation: Vector3, rotation := Vector3.ZERO) -> void:
	var rest: Transform3D = _rest[part]
	part.transform = Transform3D(rest.basis * Basis.from_euler(rotation), rest.origin + translation)


static func _gesture(phase: float, start: float, peak: float, release: float, end: float) -> float:
	return smoothstep(start, peak, phase) * (1.0 - smoothstep(release, end, phase))
