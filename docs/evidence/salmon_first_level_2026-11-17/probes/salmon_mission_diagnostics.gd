extends SceneTree
## Focused staged diagnostics. The geometry probe uses live production colliders
## and a player-sized walking capsule. The retry probe stages objective state and
## calls the same public restart method as Retry. Neither is a full-route run.

const MISSION := preload("res://scenes/levels/episode_1_level_1.tscn")
const FEEL := preload("res://resources/player/classic_feel.tres")

class WalkerCapsule extends CharacterBody3D:
	var direction := Vector3.ZERO
	var minimum_y := INF

	func _physics_process(delta: float) -> void:
		velocity.x = move_toward(velocity.x, direction.x * 6.0, 38.0 * delta)
		velocity.z = move_toward(velocity.z, direction.z * 6.0, 38.0 * delta)
		if not is_on_floor():
			velocity += get_gravity() * delta
		else:
			velocity.y = 0.0
		move_and_slide()
		minimum_y = minf(minimum_y, global_position.y)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		push_error("Diagnostic requires the safe runner's isolated save root.")
		quit(1)
		return
	for flank in [0.0, -1.0, 1.0]:
		await _probe_checkpoint(flank)
	await _probe_arena_edge()
	var retry_fixture_valid := await _probe_preclaim_restart()
	quit(0 if retry_fixture_valid else 1)


func _new_geometry() -> SalmonCreekWorldBuilder:
	var builder := SalmonCreekWorldBuilder.new()
	root.add_child(builder)
	builder.geometry = Node3D.new()
	builder.interactables = Node3D.new()
	builder.add_child(builder.geometry)
	builder.add_child(builder.interactables)
	builder._build_route_geometry()
	builder._build_story_objects()
	return builder


func _spawn_capsule(parent: Node, origin: Vector3) -> WalkerCapsule:
	var body := WalkerCapsule.new()
	body.position = origin
	body.collision_layer = 2
	body.collision_mask = 1
	body.floor_snap_length = FEEL.floor_snap
	body.add_to_group(&"player")
	body.add_to_group(&"has_access_collar")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.78
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.89
	body.add_child(collision)
	parent.add_child(body)
	return body


func _probe_checkpoint(flank: float) -> void:
	var fixture := _new_geometry()
	var activated: Array[StringName] = []
	for child in fixture.interactables.get_children():
		if child is LevelCheckpoint:
			child.activated.connect(func(id: StringName, _point: Vector3) -> void: activated.append(id))
	var body := _spawn_capsule(fixture, Vector3(flank * 3.0, 0.12, -84.5))
	await _frames(20)
	var started_grounded := body.is_on_floor()
	if flank != 0.0:
		body.direction = Vector3(flank, 0, 0)
		await _frames(30)
	body.direction = Vector3.FORWARD
	await _frames(75)
	_report("lab_checkpoint", {
		"flank": flank, "started_grounded": started_grounded,
		"passed_checkpoint_band": body.position.z < -88.5,
		"activations": activated, "minimum_y": body.minimum_y, "end": str(body.position),
	})
	fixture.queue_free()
	await _frames(4)


func _probe_arena_edge() -> void:
	var fixture := _new_geometry()
	# Pass beside the finale sign rather than through its solid mesh.
	var body := _spawn_capsule(fixture, Vector3(5.0, 0.12, -162.0))
	await _frames(20)
	var started_grounded := body.is_on_floor()
	body.direction = Vector3.FORWARD
	await _frames(120)
	_report("arena_back_edge", {
		"started_grounded": started_grounded,
		"fell": body.minimum_y < -2.0, "minimum_y": body.minimum_y, "end": str(body.position),
	})
	fixture.queue_free()
	await _frames(4)


func _probe_preclaim_restart() -> bool:
	var level := MISSION.instantiate() as EpisodeOneLevel
	level.spawn_player = false
	level.setup_presentation = false
	level.start_run_automatically = false
	root.add_child(level)
	current_scene = level
	var objectives: Array[String] = []
	level.objective_changed.connect(func(label: String) -> void: objectives.append(label))
	level._enter_zone(&"compliance_lab", "ANIMAL COMPLIANCE LAB", null)
	level._mission_runtime.record_objective(ObjectiveDefinition.Kind.ACTIVATE, &"walker_release")
	level._enter_zone(&"walker_arena", "ANIMAL CONTROL WALKER", null)
	var original := level._walker as AnimalControlWalker
	if original == null:
		push_error("Staging failed to spawn the production Walker.")
		return false
	var original_id := original.get_instance_id()
	for _hit in 5:
		if not original.is_dead:
			original.apply_damage(10000.0)
	var original_defeated := original.is_dead
	await _frames(200)
	var staged := original_defeated and level._golden_ball.enabled and not level.completion_started
	var objective_at_reward: String = objectives.back() if not objectives.is_empty() else ""
	var count_before_retry := objectives.size()
	level.restart_from_checkpoint()
	await _frames(4)
	var replacement := level._walker as AnimalControlWalker
	var replacement_alive := is_instance_valid(replacement) and replacement.get_instance_id() != original_id and not replacement.is_dead
	var objective_after_retry: String = objectives.back() if not objectives.is_empty() else ""
	_report("preclaim_restart", {
		"staged_visible_unclaimed_reward": staged, "replacement_alive": replacement_alive,
		"reward_enabled_after_retry": level._golden_ball.enabled,
		"defeat_still_completed": level._objective_tracker.completed.has(&"defeat_walker"),
		"objective_at_reward": objective_at_reward, "objective_after_retry": objective_after_retry,
		"new_objective_events_after_retry": objectives.size() - count_before_retry,
	})
	level.queue_free()
	await _frames(4)
	return staged and replacement_alive


func _frames(count: int) -> void:
	for _index in count:
		await physics_frame
		await process_frame


func _report(probe: String, results: Dictionary) -> void:
	results["probe"] = probe
	print("SALMON_MISSION_DIAGNOSTICS " + JSON.stringify(results))
