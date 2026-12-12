class_name BlueHourLaurels
extends MeshInstance3D
## One small batch of view-aligned glints around the golden ball. Camera
## scale is applied by the vertex stage for the close-up catch.
const GOLD := preload("res://assets/materials/salmon_creek/winner.gdshader")
const FELT := preload("res://assets/materials/salmon_creek/championship.gdshader")
const NAP := preload("res://assets/textures/materials/afterlight/pitch_surface.png")
var _shine := ShaderMaterial.new()
var _elapsed := 0.0


static func decorate(model: Node3D) -> void:
	if model == null or model.has_node("Laurels"): return
	var needle := 0
	for piece: MeshInstance3D in model.find_children("*","MeshInstance3D",false,false):
		if piece.name != &"Golden tennis ball" and not piece.name.begins_with("Saddle stitch"):
			continue
		var coat := ShaderMaterial.new()
		coat.shader = FELT
		coat.set_shader_parameter("nap",NAP)
		if piece.name.begins_with("Saddle stitch"):
			needle += 1
			coat.set_shader_parameter("braid",needle)
		piece.material_override = coat
	if needle > 0:
		var light := BlueHourLaurels.new()
		light.name = "Laurels"
		model.add_child(light)


func _ready() -> void:
	var stars := SurfaceTool.new()
	stars.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		stars.set_color(Color(i/20.,fmod(i*.711,.999),fmod(i*.618,.999),1.))
		for corner: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			stars.set_uv(corner)
			stars.add_vertex(Vector3(corner.x,corner.y,0))
	mesh=stars.commit()
	custom_aabb=AABB(-Vector3.ONE*1.5,Vector3.ONE*3.)
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shine.shader=GOLD
	material_override=_shine
	var prefs := get_node_or_null("/root/SettingsManager")
	if prefs!=null:
		prefs.setting_changed.connect(_option)
		_option(&"accessibility",&"reduced_motion",prefs.get_value(&"accessibility",&"reduced_motion",false))


func _option(section: StringName, key: StringName, value: Variant) -> void:
	if section==&"accessibility" and key==&"reduced_motion":
		_shine.set_shader_parameter("still",bool(value))
		set_process(not bool(value))


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_elapsed += delta
		_shine.set_shader_parameter("seconds",_elapsed)
