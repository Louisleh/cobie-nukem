extends MeshInstance3D
## A cracked municipal seal. The seams are actual joints between 48 separate
## solid pieces. Draw all faces in one pass, with no runtime physics bodies.
const FOIL := preload("res://assets/materials/salmon_creek/loophole.gdshader")
const PLAQUE := preload("res://assets/textures/blue_hour/loophole.svg")
const STIPPLE := preload("res://assets/textures/blue_hour/aggregate.png")
const IMPACT := Vector2(.29, -.11)
const EDGE := [
	Vector2(-2,1.5), Vector2(-.79,1.5), Vector2(.11,1.5), Vector2(1.46,1.5),
	Vector2(2,1.5), Vector2(2,.35), Vector2(2,-.66), Vector2(2,-1.5),
	Vector2(.85,-1.5), Vector2(-.43,-1.5), Vector2(-1.73,-1.5), Vector2(-2,-1.5),
	Vector2(-2,-.78), Vector2(-2,.17), Vector2(-2,.68), Vector2(-2,1.25)]
var _coat := ShaderMaterial.new()
var _facet := SurfaceTool.new()


func _ready() -> void:
	_coat.shader = FOIL
	_coat.set_shader_parameter("plaque", PLAQUE)
	_coat.set_shader_parameter("stipple", STIPPLE)
	_facet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ray := _split(0)
	for i in EDGE.size():
		var next := _split((i+1) % EDGE.size())
		for r in 3:
			var poly := PackedVector2Array([ray[r], ray[r+1], next[r+1]])
			if r > 0:
				poly.append(next[r])
			_splinter(poly)
		ray = next
	mesh = _facet.commit()
	material_override = _coat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _split(i: int) -> PackedVector2Array:
	var rim: Vector2 = EDGE[i]
	var tangent := IMPACT.direction_to(rim).orthogonal()
	var drift := sin(i * 2.63) * .065
	return PackedVector2Array([
		IMPACT, IMPACT.lerp(rim, .28 + .084 * cos(i * 2.7)) + tangent * drift,
		IMPACT.lerp(rim, .64 + .078 * sin(i * 1.9)) - tangent * drift, rim])


func _splinter(poly: PackedVector2Array) -> void:
	var pivot := Vector2.ZERO
	for point in poly:
		pivot += point
	pivot /= float(poly.size())
	_facet.set_uv2(pivot)
	var half := Vector3(0., 0., .25)
	var c := Vector3(pivot.x, pivot.y, 0.)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i+1) % poly.size()]
		var front := Vector3(a.x, a.y, 0.)
		var rear := Vector3(b.x, b.y, 0.)
		var radial := absf((a - IMPACT).cross(b - IMPACT)) < .42
		var seam := 1.0 if radial else .51
		# Inset highlight extends roughly 1 cm onto either side of the seam.
		var delta := minf(.3, .017 / maxf(.06, pivot.distance_to(Geometry2D.get_closest_point_to_segment(pivot, a, b))))
		var border_a := front.lerp(c, delta)
		var border_b := rear.lerp(c, delta)
		for depth in [half, -half]:
			_vertex(c+depth)
			_vertex(border_a+depth)
			_vertex(border_b+depth)
			_vertex(border_a+depth)
			_vertex(front+depth, seam)
			_vertex(rear+depth, seam)
			_vertex(border_a+depth)
			_vertex(rear+depth, seam)
			_vertex(border_b+depth)
		for point: Vector3 in [front+half, rear+half, rear-half, rear-half, front-half, front+half]:
			_vertex(point, 0., 1.)


func _vertex(point: Vector3, light := 0.0, side := 0.0) -> void:
	_facet.set_uv(Vector2(.5 + point.x * .25, .5 - point.y / 3.))
	_facet.set_color(Color(light, 0., side))
	_facet.add_vertex(point)


func stress(wear: float) -> void:
	_coat.set_shader_parameter("damage", wear)


func collapse() -> void:
	var prefs := get_node_or_null("/root/SettingsManager")
	if prefs != null and bool(prefs.get_value(&"accessibility", &"reduced_motion", false)):
		queue_free()
		return
	custom_aabb = AABB(Vector3(-6., -4., -4.),Vector3(12., 8., 5.))
	var shot := create_tween()
	shot.tween_method(_slide, 0., 1., 1.)
	shot.tween_callback(queue_free)


func _slide(t: float) -> void:
	_coat.set_shader_parameter("open", t)
