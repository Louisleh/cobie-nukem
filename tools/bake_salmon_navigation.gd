extends SceneTree
## Regenerate with Godot 4.7:
## bash tools/run_godot_safe.sh --timeout 90 -- --headless --path . --script res://tools/bake_salmon_navigation.gd -- --write
## Omit --write to check the asset against a fresh bake.

const MESH_PATH := "res://resources/navigation/salmon_creek_navigation.tres"
const SOURCE_LAYER := 1 << 19
const SOURCE_GROUP := &"salmon_navigation_source"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var started := Time.get_ticks_usec()
	var mesh := rebuild(root)
	print("SALMON NAVIGATION BAKE | %d us | %d vertices | %d polygons" % [Time.get_ticks_usec() - started, mesh.vertices.size(), mesh.get_polygon_count()])
	if mesh.get_polygon_count() == 0:
		push_error("Salmon Creek navigation bake returned no polygons.")
		quit(1)
		return
	if "--write" in OS.get_cmdline_user_args():
		var error := ResourceSaver.save(mesh, MESH_PATH)
		if error != OK:
			push_error("Could not write Salmon Creek navigation: %s" % error_string(error))
		quit(0 if error == OK else 1)
		return
	var stored := load(MESH_PATH) as NavigationMesh
	var matches := same_geometry(stored, mesh) if stored != null else false
	if not matches:
		push_error("Salmon Creek navigation drifted. Rebuild with --write.")
	print("SALMON NAVIGATION BAKE VERIFICATION: %s" % ("PASS" if matches else "FAIL"))
	quit(0 if matches else 1)


static func rebuild(parent: Node) -> NavigationMesh:
	var fixture := Node3D.new()
	parent.add_child(fixture)
	var builder := SalmonCreekWorldBuilder.new()
	fixture.add_child(builder)
	builder.geometry = Node3D.new()
	fixture.add_child(builder.geometry)
	builder._build_route_geometry()
	# Use exactly the collider size and local transform authored by the runtime
	# builder, including the two rotated service ramps. The old live bake used
	# the same BoxShape3D proxies to avoid CSG mesh readback.
	for node in builder.geometry.get_children():
		var box := node as CSGBox3D
		if box != null and box.use_collision:
			_add_source(builder.geometry, box)

	var mesh := NavigationMesh.new()
	mesh.agent_radius = 0.5
	mesh.agent_height = 2.0
	mesh.agent_max_climb = 0.5
	mesh.agent_max_slope = 45.0
	mesh.cell_size = 0.25
	mesh.cell_height = 0.25
	mesh.region_min_size = 1.0
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = SOURCE_LAYER
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_EXPLICIT
	mesh.geometry_source_group_name = SOURCE_GROUP
	# Exclude roof tops by height using the production bake's original bounds.
	mesh.filter_baking_aabb = AABB(Vector3(-20.0, -1.1, -170.0), Vector3(40.0, 4.0, 190.0))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, fixture)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	fixture.free()
	return mesh


static func same_geometry(left: NavigationMesh, right: NavigationMesh) -> bool:
	if left.vertices != right.vertices or left.get_polygon_count() != right.get_polygon_count():
		return false
	for index in left.get_polygon_count():
		if left.get_polygon(index) != right.get_polygon(index):
			return false
	return true


static func _add_source(parent: Node3D, box: CSGBox3D) -> void:
	var source := StaticBody3D.new()
	source.transform = box.transform
	source.collision_layer = SOURCE_LAYER
	source.collision_mask = 0
	source.add_to_group(SOURCE_GROUP)
	var box_shape := BoxShape3D.new()
	box_shape.size = box.size
	var shape := CollisionShape3D.new()
	shape.shape = box_shape
	source.add_child(shape)
	parent.add_child(source)
