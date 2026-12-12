extends SceneTree

const BAKE_TOOL := preload("res://tools/bake_salmon_navigation.gd")
const HOUND := preload("res://scenes/enemies/compliance_hound.tscn")
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var fixture := Node3D.new()
	root.add_child(fixture)
	current_scene = fixture
	var builder := SalmonCreekWorldBuilder.new()
	fixture.add_child(builder)
	var started := Time.get_ticks_usec()
	builder.build(fixture)
	var construction_us := Time.get_ticks_usec() - started
	for frame in 8:
		await physics_frame
		await process_frame

	var region := builder.navigation_region
	var stored := region.navigation_mesh
	_expect(stored.resource_path == BAKE_TOOL.MESH_PATH, "Runtime uses the committed navigation resource")
	_expect(get_nodes_in_group(BAKE_TOOL.SOURCE_GROUP).is_empty(), "Runtime creates no temporary bake geometry")
	var rebuilt := BAKE_TOOL.rebuild(root)
	_expect(BAKE_TOOL.same_geometry(stored, rebuilt), "Committed navigation exactly matches a collider-derived rebuild")
	var nav_map := region.get_navigation_map()
	_expect(NavigationServer3D.map_get_iteration_id(nav_map) > 0, "The map is published before agent motion")
	var ground := NavigationServer3D.map_get_closest_point(nav_map, Vector3(0, 0, -65))
	var ledge := NavigationServer3D.map_get_closest_point(nav_map, Vector3(3.25, 0.75, -65))
	_expect(absf(ledge.y - ground.y - 0.75) < 0.26, "The packed map preserves both tunnel elevations")
	for origin in [ground, ledge]:
		_expect(_connects(nav_map, origin, Vector3(0, 0, -76)), "Both tunnel elevations connect to the shared collar: %s" % origin)
	for path in [[Vector3(0, 0, -120), Vector3(0, 0, -135)], [Vector3(0, 0, -135), Vector3(0, 0, -120)]]:
		_expect(_connects(nav_map, path[0], path[1]), "Lab and arena connect across the bridge in both directions")
	# Check paths through the production ground agent as well as direct map
	# queries. Separate collision tests walk the full routes with a player.
	await _exercise_hound(builder, Vector3(-7, 0.2, -119), Vector3(0, 0, -135))
	await _exercise_hound(builder, Vector3(3.25, 0.9, -64), Vector3(0, 0, -79))
	print("SALMON NAVIGATION ASSET | construction=%d us | vertices=%d | polys=%d" % [construction_us, stored.vertices.size(), stored.get_polygon_count()])
	fixture.queue_free()
	for frame in 5:
		await process_frame
	for failure in failures:
		push_error(failure)
	print("SALMON NAVIGATION ASSET: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)


func _exercise_hound(builder: SalmonCreekWorldBuilder, spawn: Vector3, destination: Vector3) -> void:
	var target := Marker3D.new()
	target.position = destination
	builder.actors.add_child(target)
	var hound := HOUND.instantiate() as EnemyAgent
	hound.position = spawn
	hound.initial_target = target
	builder.actors.add_child(hound)
	var path := PackedVector3Array()
	for frame in 160:
		await physics_frame
		await process_frame
		if path.is_empty():
			path = hound._navigator.agent.get_current_navigation_path()
		if not path.is_empty():
			break
	_expect(path.size() > 1 and path[path.size() - 1].distance_to(destination) < 0.6, "Production hound receives an end-to-end path from %s" % spawn)
	print("SALMON NAV AGENT | spawn=%s | target=%s | end=%s | points=%d" % [spawn, destination, hound.global_position, path.size()])
	hound.queue_free()
	target.queue_free()
	await process_frame


func _connects(nav_map: RID, origin: Vector3, destination: Vector3) -> bool:
	var path := NavigationServer3D.map_get_path(nav_map, origin, destination, true)
	return path.size() > 1 and path[path.size() - 1].distance_to(destination) < 0.6


func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
