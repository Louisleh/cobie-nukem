extends SceneTree

const FETCH_PROJECTILE := preload("res://scenes/weapons/fetch_projectile.tscn")

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await _test_fetch_projectile_reuse()
	await _test_trail_material_lifetime()
	if failures == 0:
		print("FETCH PROJECTILE POOL TEST: PASS")
	else:
		push_error("FETCH PROJECTILE POOL TEST: %d FAILURE(S)" % failures)
	quit(failures)


func _test_fetch_projectile_reuse() -> void:
	var pool: Node = get_root().get_node_or_null("ProjectilePool")
	_expect(pool != null, "ProjectilePool autoload exists")
	if pool == null:
		return
	var scene: Node = get_root()
	var owner := Node3D.new()
	scene.add_child(owner)
	await process_frame
	var start_created: int = int(pool.created_count_for_scene(FETCH_PROJECTILE))
	var start_available: int = int(pool.available_count_for_scene(FETCH_PROJECTILE))
	if start_created <= 0:
		_expect(false, "fetch projectile pool is prewarmed before lifecycle assertions")
	var contamination_probe := pool.acquire(FETCH_PROJECTILE) as FetchProjectile
	_expect(contamination_probe != null, "fetch pool provides a contamination probe")
	if contamination_probe != null:
		var expected := {
			"speed": contamination_probe.speed,
			"blast_radius": contamination_probe.blast_radius,
			"blast_mask": contamination_probe.collision_mask_for_blast,
			"recall_damage": contamination_probe.recall_damage,
		}
		contamination_probe.speed = 99.0
		contamination_probe.blast_radius = 99.0
		contamination_probe.collision_mask_for_blast = 1
		contamination_probe.recall_damage = 99.0
		pool.release_projectile(contamination_probe)
		var reset_probe := pool.acquire(FETCH_PROJECTILE) as FetchProjectile
		_expect(reset_probe != null, "fetch pool reacquires the contamination probe")
		if reset_probe != null:
			_expect(is_equal_approx(reset_probe.speed, float(expected.speed)), "fetch reuse resets speed")
			_expect(is_equal_approx(reset_probe.blast_radius, float(expected.blast_radius)), "fetch reuse resets blast radius")
			_expect(reset_probe.collision_mask_for_blast == int(expected.blast_mask), "fetch reuse resets blast mask")
			_expect(is_equal_approx(reset_probe.recall_damage, float(expected.recall_damage)), "fetch reuse resets recall damage")
			pool.release_projectile(reset_probe)
	for index in 12:
		var projectile := pool.acquire(FETCH_PROJECTILE) as FetchProjectile
		_expect(projectile != null, "fetch pool returns a valid projectile")
		if projectile == null:
			continue
		var shot_id := index + 1
		projectile.begin_shot(shot_id, owner, 0)
		projectile.speed = 0.0
		projectile.fuse_seconds = 0.01
		projectile.launch(Vector3(0.0, 1.0, -2.0), Vector3.BACK, owner)
		await physics_frame
		await physics_frame
		_expect(not projectile.can_recall(shot_id), "recalled token is inactive after automatic return")
		if projectile.can_recall(shot_id):
			break
	_expect(pool.created_count_for_scene(FETCH_PROJECTILE) == start_created, "fetch projectile pool has fixed creation budget")
	_expect(pool.available_count_for_scene(FETCH_PROJECTILE) == start_available, "fetch pool fully returns projectiles after repeated reuse")
	_expect(pool.active_count_for_scene(FETCH_PROJECTILE) == 0, "fetch pool has zero active projectiles after cycle")
	var held: Array[FetchProjectile] = []
	for index in start_created + 4:
		var projectile := pool.acquire(FETCH_PROJECTILE) as FetchProjectile
		_expect(projectile != null, "bounded fetch pool recycles under capacity pressure")
		if projectile != null:
			projectile.begin_shot(1000 + index, owner, 0)
			held.append(projectile)
	_expect(pool.created_count_for_scene(FETCH_PROJECTILE) == start_created, "capacity pressure does not instantiate overflow fetch projectiles")
	_expect(pool.active_count_for_scene(FETCH_PROJECTILE) <= start_created, "capacity pressure keeps active fetch projectiles bounded")
	var unique_projectiles: Dictionary = {}
	for projectile in held:
		unique_projectiles[projectile.get_instance_id()] = projectile
	for projectile in unique_projectiles.values():
		pool.release_projectile(projectile)
	_expect(pool.available_count_for_scene(FETCH_PROJECTILE) == start_available, "capacity-pressure projectiles fully return to the pool")
	owner.queue_free()
	await process_frame


func _test_trail_material_lifetime() -> void:
	var first := FETCH_PROJECTILE.instantiate() as FetchProjectile
	var second := FETCH_PROJECTILE.instantiate() as FetchProjectile
	var first_trail := first.get_node("GoldenTrail") as GPUParticles3D
	var second_trail := second.get_node("GoldenTrail") as GPUParticles3D
	_expect(first_trail.process_material == null and second_trail.process_material == null, "preloaded scene does not retain a particle shader material")
	root.add_child(first)
	root.add_child(second)
	var material := first_trail.process_material as ParticleProcessMaterial
	_expect(material != null and second_trail.process_material != null and material != second_trail.process_material, "live emitters own separate trail materials")
	_expect(material.direction == Vector3.ZERO and material.gravity == Vector3.ZERO and is_equal_approx(material.spread, 180.0), "runtime trail preserves authored direction, gravity, and spread")
	_expect(is_equal_approx(material.initial_velocity_min, 0.1) and is_equal_approx(material.initial_velocity_max, 0.35) and is_equal_approx(material.scale_min, 0.45) and is_equal_approx(material.scale_max, 1.0), "runtime trail preserves authored velocity and scale ranges")
	_expect(first_trail.amount == 18 and is_equal_approx(first_trail.lifetime, 0.4) and not first_trail.local_coords, "trail count, lifetime, and world coordinates are unchanged")
	var material_id := material.get_instance_id()
	for _index in 12:
		first.activate_from_pool()
		first.set_golden_trail(true)
		_expect(first_trail.emitting, "golden trail can emit after pool activation")
		first.deactivate_for_pool()
		_expect(not first_trail.emitting and first_trail.process_material.get_instance_id() == material_id, "pool return stops emission without reallocating its material")
	var lifetime_probe: WeakRef = weakref(material)
	material = null
	root.remove_child(first)
	_expect(first_trail.process_material == null and lifetime_probe.get_ref() == null, "tree exit releases the material while the scene remains preloaded")
	_expect(second_trail.process_material != null, "one emitter's teardown cannot clear another emitter's material")
	root.add_child(first)
	_expect(first_trail.process_material != null and first_trail.process_material.get_instance_id() != material_id, "tree re-entry restores a fresh owned trail material")
	first.queue_free()
	second.queue_free()
	await process_frame
	await process_frame


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + label)
