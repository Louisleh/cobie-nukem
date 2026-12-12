extends SceneTree
## Save ids, field landmarks and approach geometry on the actual authored route.

const MISSION := preload("res://scenes/levels/episode_1_level_1.tscn")
const TRAIL := preload("res://resources/progression/salmon_creek_mini_balls.tres")
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)


func _run() -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		push_error("Blue Hour route fixture requires an isolated slot")
		quit(1)
		return
	var invalid := TRAIL.duplicate_deep() as MiniBallMissionDefinition
	invalid.zones[0].positions = PackedVector3Array([Vector3.ZERO])
	check(not invalid.validate().is_empty(), "Malformed trails rejected before spawning")
	check(TRAIL.validate().is_empty(), "Trail valid")
	var level := MISSION.instantiate() as Node3D
	level.set("setup_presentation", false)
	root.add_child(level)
	current_scene = level
	for frame in 8: await physics_frame
	var aim := AutoAimComponent.new()
	aim.tuning = preload("res://resources/balance/auto_aim_classic.tres")
	level.add_child(aim)
	var marks: Array[bool] = []
	aim.target_changed.connect(func(node: Node3D) -> void: marks.append(node != null))
	var sample := Node3D.new()
	level.add_child(sample)
	aim._set_target(sample)
	aim._lock_time_remaining = 0.1
	aim._process(0.15)
	aim._process(0.3)
	aim._set_target(sample)
	aim._lock_time_remaining = 0.2
	sample.free()
	aim._process(0.01)
	check(marks == [true,false,true,false], "Reticle releases both expired and freed targets exactly once")
	var space := level.get_world_3d().direct_space_state
	var sphere := SphereShape3D.new()
	sphere.radius = 0.39
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.collision_mask = 1
	var expected := {"field": 12, "shed": 8, "tunnels": 8, "lab": 10, "walker": 12}
	var visited: Array[Vector3] = []
	for zone in expected:
		for index in expected[zone]:
			var id := "%s_%02d" % [zone, index + 1]
			var pickup := level.get_node_or_null("MissionCollectibles/MiniBall_" + id) as MiniBallCollectible
			check(pickup != null and pickup.collectible_id == StringName(id), "Missing original save id " + id)
			if pickup == null: continue
			var at := pickup.global_position
			query.transform = Transform3D(Basis.IDENTITY, at)
			for hit in space.intersect_shape(query):
				failures.append("%s blocked by %s at %s" % [id, hit.collider.name, at])
			var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 1.12, 1))
			check(not floor_hit.is_empty() and at.y - floor_hit.position.y >= 0.56, id + " needs a reachable floor")
			for other in visited:
				check(at.distance_to(other) > 1.45, id + " separated from adjacent Mini Balls")
			check(at.distance_to(Vector3(0,1.2,-146)) > 5.0, id + " clear of the prize")
			visited.append(at)
	check(visited.size() == 50, "All 50 collectibles in production")
	var net := level.find_child("*Goal*Rope*", true, false) as MeshInstance3D
	if net != null:
		var bounds: AABB = net.global_transform * net.get_aabb()
		check(bounds.position.y > 2.35 and bounds.size.x > 9, "Goal mouth clear below the stowed net %s" % bounds)
	else:
		failures.append("Goal net not found")
	var switch_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(8.5,1.45,-114.2), Vector3(8.5,1.2,-117.45), 1))
	check(not switch_hit.is_empty() and switch_hit.collider is LevelSwitch, "Lab override unobstructed from aisle")
	level.queue_free()
	for frame in 8: await process_frame
	for failure in failures: push_error(failure)
	print("BLUE HOUR ROUTE %d PLACEMENTS: %s" % [visited.size(), "PASS" if failures.is_empty() else "FAIL"])
	quit(int(not failures.is_empty()))
