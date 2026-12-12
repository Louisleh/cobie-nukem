class_name AuthoredWorldSign
extends Label3D

@export var placement_id: StringName = &"sign"
@export var authored_text := ""
@export var route_facing_anchor := Vector3.ZERO
@export var authored_double_sided := false
@export_range(0.01, 2.0, 0.01) var minimum_wall_clearance := 0.04


func configure(id: StringName, value: String, world_position: Vector3, route_anchor: Vector3, color: Color) -> void:
	placement_id = id
	authored_text = value
	text = value
	position = world_position
	route_facing_anchor = route_anchor
	modulate = color
	font_size = 44
	pixel_size = 0.0052
	outline_size = 3
	double_sided = false
	no_depth_test = false
	if not world_position.is_equal_approx(route_anchor):
		look_at_from_position(world_position, Vector3(route_anchor.x, world_position.y, route_anchor.z), Vector3.UP, true)


func _ready() -> void:
	if authored_text.is_empty():
		return
	var lines := authored_text.split("\n")
	var extent := 0.0
	for row in lines:
		extent = maxf(extent, float(row.length()) * 0.149)
	var span := Vector3(extent + 0.44, 0.32 + 0.314 * lines.size(), 0.085)
	var trim := preload("res://scripts/level/afterlight.gd")
	trim.fixture(self, Vector3(0,0,-0.054), span, Color("102a34"))
	trim.fixture(self, Vector3(0,span.y*0.49, -0.05), Vector3(span.x,0.031,0.098), modulate, true)
	if position.y > span.y:
		var post_height := position.y - 0.4 * span.y
		trim.fixture(self, Vector3(0, -position.y+post_height*0.5, -0.14), Vector3(0.079,post_height,0.08), Color("425967"))


func validate_authored() -> PackedStringArray:
	var errors := PackedStringArray()
	if placement_id == &"": errors.append("authored sign has no placement id")
	if authored_text.strip_edges().is_empty() or text.strip_edges().is_empty(): errors.append("authored sign %s has no text" % placement_id)
	if scale.x < 0.0 or scale.y < 0.0 or scale.z < 0.0: errors.append("authored sign %s uses mirrored negative scale" % placement_id)
	if not authored_double_sided and not global_position.is_equal_approx(route_facing_anchor):
		var toward_route := global_position.direction_to(route_facing_anchor)
		if global_basis.z.dot(toward_route) < 0.35:
			errors.append("authored sign %s faces away from its route anchor" % placement_id)
	if minimum_wall_clearance <= 0.0: errors.append("authored sign %s has invalid wall clearance" % placement_id)
	return errors
