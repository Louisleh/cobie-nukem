extends MeshInstance3D
## A pair of warm vapour trails. Sample the flight in seconds so that
## a 30 Hz browser and a native high refresh display draw the same arc.
const LIFETIME := .41
const STOPS := 17
var _points := PackedVector3Array()
var _elapsed := 0.
var _batch := ImmediateMesh.new()
# Keep the compiled material from the title preview alive for the real flight.
# Only the paint is shared. Every ribbon owns its mesh and point history.
static var _tint: StandardMaterial3D


func _ready() -> void:
	mesh = _batch
	name = "BailiffSlipstream"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _tint == null:
		_tint = StandardMaterial3D.new()
		_tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tint.vertex_color_use_as_albedo = true
		_tint.vertex_color_is_srgb = true
		_tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_tint.cull_mode = BaseMaterial3D.CULL_DISABLED
		_tint.no_depth_test = false
	_points.resize(STOPS)


func step(at: Vector3, delta: float) -> void:
	if _points[0].is_zero_approx():
		_points.fill(at)
	_elapsed+=delta
	var interval := LIFETIME / (STOPS-1.)
	while _elapsed>=interval:
		for i in range(STOPS-1,0,-1):
			_points[i]=_points[i-1]
		_elapsed-=interval
	_points[0]=at
	_batch.clear_surfaces()
	_batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_tint)
	for side in [-1.,1.]:
		for i in range(STOPS-1):
			_knot(i,side,1.)
			_knot(i,side,-1.)
			_knot(i+1,side,-1.)
			_knot(i,side,1.)
			_knot(i+1,side,-1.)
			_knot(i+1,side,1.)
	_batch.surface_end()


func _knot(index: int, side: float, edge: float) -> void:
	var u := float(index)/(STOPS-1.)
	var wave := sin(u*PI)
	var x := side*(.74+.17*wave+.25*u)
	var point := _points[index]+Vector3(x,.03-.49*u*u,0.)
	var spread := Vector3(side*.063,.078,0.)*(.42+.84*wave)
	var color := Color(1.,.72-.29*u,.16,.71*(1.-u))
	_batch.surface_set_color(color)
	_batch.surface_add_vertex(point+spread*edge)
