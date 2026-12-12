extends SceneTree

const PREWARMER := preload("res://scripts/core/salmon_pipeline.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var prewarmer := PREWARMER.new()
	root.add_child(prewarmer)
	prewarmer.warm(PackedStringArray([
		"res://scenes/enemies/mutant_groundskeeper.tscn",
		"res://scenes/weapons/fetch_projectile.tscn",
		"res://scenes/enemies/animal_control_walker.tscn",
	]))
	_expect(prewarmer._samples == null, "Starting the warmup leaves the caller's current frame drawable")
	var completion_count := [0]
	prewarmer.completed.connect(func() -> void: completion_count[0] += 1)
	var expected_names := [&"DetailedSprite", &"GoldenTrail", &"Telegraph"]
	var next_batch := 0
	var last_scene := -1
	for _frame in 12:
		await process_frame
		var samples := prewarmer._samples
		if samples != null and prewarmer._next_scene != last_scene:
			last_scene = prewarmer._next_scene
			_expect(next_batch < expected_names.size() and samples.has_node(NodePath(expected_names[next_batch])),
				"Each frame batch includes its authored sprite, particle or hidden telegraph variant")
			_expect(prewarmer._viewport.own_world_3d, "Warmup owns a private world")
			var view := Rect2(Vector2.ZERO, Vector2(prewarmer._viewport.size))
			for child in samples.get_children():
				var sample := child as GeometryInstance3D
				_expect(sample != null and sample.get_script() == null and sample.get_child_count() == 0,
					"Only script-free visual proxies enter the warmup viewport")
				if sample.name == &"GoldenTrail":
					_expect((sample as GPUParticles3D).process_material is ParticleProcessMaterial,
						"Fetch warmup runs the production particle process variant")
				var center := sample.global_transform * sample.get_aabb().get_center()
				_expect(view.has_point(prewarmer._camera.unproject_position(center)),
					"Every variant lies in the camera viewport")
			next_batch += 1
		if completion_count[0] > 0:
			break
	_expect(next_batch == expected_names.size() and completion_count[0] == 1,
		"Scene batches dispatch separately and emit completion once")
	_expect(get_nodes_in_group(&"enemies").is_empty() and get_nodes_in_group(&"auto_aim_targets").is_empty(),
		"Prewarming never registers combat actors")
	await process_frame
	_expect(prewarmer.get_child_count() == 0, "Warmup frees all temporary view resources")
	prewarmer.free()
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("RUNTIME PIPELINE PREWARMER TEST: PASS")
	quit(int(not failures.is_empty()))


func _expect(condition: bool, message: String) -> void:
	if not condition and message not in failures:
		failures.append(message)
