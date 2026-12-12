extends SceneTree
## Production player and weapon scenes. The test advances WeaponBase's actual
## reload clock deterministically. Set COBIE_RELOAD_CAPTURE_DIR to record PNGs
## from a rendered Compatibility session in addition to the functional checks.

const PLAYER := preload("res://scenes/player/cobie_player.tscn")
var failures: Array[String] = []
var captures := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	captures = OS.get_environment("COBIE_RELOAD_CAPTURE_DIR")
	var fixture := Node3D.new()
	fixture.name = "WeaponReloadFixture"
	root.add_child(fixture)
	current_scene = fixture
	_build_lighting(fixture)
	for index in 3:
		var player := PLAYER.instantiate() as CobiePlayer
		fixture.add_child(player)
		await _frames(3)
		await _test_weapon(player, index)
		player.queue_free()
		await _frames(4)
	fixture.queue_free()
	await _frames(8)
	for failure in failures:
		push_error(failure)
	print("WEAPON RELOAD MOTION: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)


func _test_weapon(player: CobiePlayer, index: int) -> void:
	var weapon := player.weapons[index]
	var label := weapon.definition.display_name
	player.unlock_weapon(label)
	# Uncapped headless draw frames can finish before one transition.
	for tick in 60:
		if weapon.lifecycle_state == WeaponBase.LifecycleState.READY:
			break
		await physics_frame
	_expect(weapon.lifecycle_state == WeaponBase.LifecycleState.READY, label + " equips through the real player")
	var motion := weapon.reload_motion
	_expect(is_instance_valid(motion) and is_instance_valid(motion.moving_part) and is_instance_valid(motion.insert), label + " reload is wired to real viewmodel parts")
	if motion == null or motion.moving_part == null or motion.insert == null:
		return

	player.set_physics_process(false)
	weapon.set_process(false)
	var body_rest := motion.viewmodel.transform
	var part_rest := motion.moving_part.transform
	var insert_rest := motion.insert.transform
	var weapon_rest := weapon.transform
	var event_order: Array[String] = []
	weapon.reload_started.connect(func(_weapon: WeaponBase, _duration: float) -> void: event_order.append("start"))
	weapon.reload_step.connect(func(_weapon: WeaponBase) -> void: event_order.append("step"))
	weapon.reload_finished.connect(func(_weapon: WeaponBase) -> void: event_order.append("finish"))
	weapon.reload_cancelled.connect(func(_weapon: WeaponBase) -> void: event_order.append("cancel"))
	var duration := weapon.definition.reload_seconds
	var capacity := weapon.definition.magazine_size
	var missing := mini(2, capacity)
	var idle_ammo := capacity - missing
	weapon.set_ammo_state(idle_ammo, 8)
	await _capture(label, "ready")
	_expect(weapon.request_reload(), label + " starts through the normal reload entry point")
	weapon._process(duration * 0.48)
	_expect(not weapon.can_fire() and weapon.ammo == idle_ammo, label + " holds firing and ammo before the load step")
	_expect(weapon.transform.is_equal_approx(weapon_rest), label + " reload stays on the weapon's presentation meshes")
	var part_offset := motion.moving_part.position - part_rest.origin
	var insert_offset := motion.insert.position - insert_rest.origin
	var body_rotation := motion.viewmodel.rotation - body_rest.basis.get_euler()
	match index:
		0:
			_expect(insert_offset.y < -0.50 and body_rotation.z < -0.48, "Pawstol rolls to expose a dropped magazine")
		1:
			_expect(part_offset.z < -0.27 and insert_offset.x < -0.38 and body_rotation.z > 0.24, "Barkshot opens the pump and feeds a shell across the breech")
			_expect(motion._pump_ribs.size() == 5, "Barkshot pump motion includes all attached ribs")
			for rib in motion._pump_ribs:
				_expect(is_equal_approx(rib.position.z - motion._rest[rib].origin.z, part_offset.z), "Barkshot pump rib travels with the pump")
		2:
			_expect(part_offset.x < -0.38 and insert_offset.y > 0.51 and body_rotation.x < -0.12, "Fetch Launcher swings its drum out and seats a raised tennis ball")
	print("WEAPON RELOAD POSE %s | body rotation=%s | mechanism offset=%s | insertion offset=%s" % [label, body_rotation, part_offset, insert_offset])
	await _capture(label, "reload")
	if index == 0:
		weapon._process(duration * 0.35)
		_expect(motion.moving_part.position.z < part_rest.origin.z - 0.16, "Pawstol racks its actual slide after seating the magazine")
		await _capture(label, "rack")
	_expect(weapon.cancel_reload(), label + " cancels the active reload")
	_expect(event_order == ["start", "cancel"] and weapon.ammo == idle_ammo, label + " cancellation grants no rounds")
	_expect(_is_resting(motion, body_rest, part_rest, insert_rest), label + " cancellation restores the exact authored pose")

	motion.sample(0.48, true)
	_expect(motion.viewmodel.transform.is_equal_approx(body_rest), label + " reduced motion keeps the body anchored")
	_expect(motion.insert.position.distance_to(insert_rest.origin) < insert_offset.length() * 0.5, label + " reduced motion softens the mechanical gesture")
	motion.reset_pose()
	event_order.clear()
	var reserve_before := weapon.reserve_ammo
	_expect(weapon.request_reload(), label + " can restart after cancellation")
	weapon._process(duration + 0.001)
	if weapon.definition.reload_per_round and missing > 1:
		_expect(weapon.ammo == idle_ammo + 1 and weapon.is_reloading and event_order == ["start", "step"], "Barkshot retains its one-shell cadence")
		_expect(_is_resting(motion, body_rest, part_rest, insert_rest), "The per-shell boundary returns the pump to the authored rest pose")
		weapon._process(duration * 0.48)
		_expect(motion.moving_part.position.z < part_rest.origin.z - 0.27, "The next shell repeats the real pump movement")
		weapon._process(duration)
	_expect(weapon.ammo == capacity and not weapon.is_reloading and weapon.can_fire(), label + " restores original capacity and fire readiness")
	_expect(weapon.definition.infinite_reserve or weapon.reserve_ammo == reserve_before - missing, label + " preserves reserve accounting")
	_expect(event_order.size() == missing + 2 if weapon.definition.reload_per_round else event_order == ["start", "step", "finish"], label + " preserves reload signal order")
	_expect(not event_order.is_empty() and event_order.back() == "finish" and _is_resting(motion, body_rest, part_rest, insert_rest), label + " finishes at the exact authored pose")


func _is_resting(motion: WeaponReloadMotion, body: Transform3D, part: Transform3D, insert: Transform3D) -> bool:
	return motion.viewmodel.transform.is_equal_approx(body) and motion.moving_part.transform.is_equal_approx(part) and motion.insert.transform.is_equal_approx(insert)


func _build_lighting(fixture: Node3D) -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("203043")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("d6e6f9")
	world.environment.ambient_light_energy = 0.75
	fixture.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-25.0, 35.0, 0.0)
	key.light_color = Color("ffedcc")
	key.light_energy = 1.2
	fixture.add_child(key)


func _capture(label: String, pose: String) -> void:
	if captures.is_empty():
		return
	await RenderingServer.frame_post_draw
	var target := "%s/%s-%s.png" % [captures, label.to_snake_case(), pose]
	var captured := root.get_texture().get_image()
	_expect(captured != null and not captured.is_empty() and captured.save_png(target) == OK, "Generated " + target)


func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)


func _frames(count: int) -> void:
	for frame in count:
		await process_frame
