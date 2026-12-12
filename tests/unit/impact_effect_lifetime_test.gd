extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await _test_explicit_clear()
	for owner_first in [true, false]:
		for removal in ["free", "queue_free", "detach"]:
			await _test_player_pool_teardown(owner_first, removal)
	await _test_owner_removed_with_live_mission()
	await _test_standalone_weapon_teardown()
	for _frame in 3:
		await process_frame
	for failure in failures:
		push_error(failure)
	print("IMPACT EFFECT LIFETIME TEST: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)


func _populate(pool: ImpactEffectPool, mission: Node3D) -> Array[Node]:
	pool.prewarm()
	# Keep both inactive previously-used nodes attached to the mission and live
	# effects, alongside the unused detached prewarm nodes owned by the pool.
	for _index in 3:
		pool.spawn_marker(mission, Vector3.ZERO, Vector3.UP, true)
		pool.spawn_enemy_hit_pop(mission, Vector3.ZERO, Vector3.UP, false)
	pool.update(1.0)
	pool.spawn_marker(mission, Vector3.ZERO, Vector3.UP, false)
	pool.spawn_enemy_hit_pop(mission, Vector3.ZERO, Vector3.UP, true)
	var nodes: Array[Node] = []
	for marker in pool._marker_pool + pool._active_markers:
		nodes.append(marker.node)
	for pop in pool._pop_pool + pool._active_pops:
		nodes.append(pop.node)
	_expect(pool.active_count() == 2 and nodes.size() == 20, "fixture contains live, cached, and detached effects within the fixed budget")
	var detached := 0
	for node in nodes:
		if node.get_parent() == null:
			detached += 1
	_expect(detached == 14, "fixture includes detached prewarm nodes that scene teardown cannot reclaim")
	return nodes


func _expect_reclaimed(pool: ImpactEffectPool, nodes: Array[Node], label: String) -> void:
	_expect(pool.active_count() == 0 and pool.allocated_count() == 0, "%s clears pool bookkeeping" % label)
	for node in nodes:
		_expect(not is_instance_valid(node), "%s reclaims every attached and detached effect" % label)
	# Both exit-tree and predelete notifications may clear the same pool.
	pool.clear(true)
	pool.clear()


func _test_explicit_clear() -> void:
	var mission := Node3D.new()
	root.add_child(mission)
	var pool := ImpactEffectPool.new()
	var nodes := _populate(pool, mission)
	pool.clear()
	_expect_reclaimed(pool, nodes, "explicit clear is synchronous")
	_expect(mission.get_child_count() == 0, "explicit clear removes effects from a live parent immediately")
	# Explicit checkpoint/reset cleanup can rebuild and reuse the pool.
	nodes = _populate(pool, mission)
	pool.clear()
	_expect_reclaimed(pool, nodes, "explicit clear after reuse")
	mission.queue_free()
	await process_frame


func _test_player_pool_teardown(owner_first: bool, removal: String) -> void:
	var mission := Node3D.new()
	root.add_child(mission)
	var owner := PlayerImpactEffects.new()
	if owner_first:
		mission.add_child(owner)
	var pool := owner.pool
	var nodes := _populate(pool, mission)
	if not owner_first:
		mission.add_child(owner)
	match removal:
		"free": mission.free()
		"queue_free": mission.queue_free()
		"detach": root.remove_child(mission)
	await process_frame
	await process_frame
	_expect_reclaimed(pool, nodes, "player pool %s owner_first=%s" % [removal, owner_first])
	if removal == "detach":
		mission.free()


func _test_owner_removed_with_live_mission() -> void:
	var mission := Node3D.new()
	root.add_child(mission)
	var owner := PlayerImpactEffects.new()
	mission.add_child(owner)
	var pool := owner.pool
	var nodes := _populate(pool, mission)
	owner.queue_free()
	await process_frame
	await process_frame
	_expect_reclaimed(pool, nodes, "owner removal with surviving external parent")
	_expect(mission.get_child_count() == 0, "surviving mission retains no orphaned impact nodes")
	mission.queue_free()
	await process_frame


func _test_standalone_weapon_teardown() -> void:
	var mission := Node3D.new()
	root.add_child(mission)
	var weapon := WeaponBase.new()
	mission.add_child(weapon)
	weapon._ensure_impact_effect_pool()
	var pool := weapon._impact_effect_pool
	var nodes := _populate(pool, mission)
	mission.queue_free()
	await process_frame
	await process_frame
	_expect_reclaimed(pool, nodes, "standalone weapon-owned pool teardown")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
