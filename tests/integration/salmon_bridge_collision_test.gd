extends SceneTree
## Physics regression for the real ConnectorD route geometry. A player-sized
## capsule walks/strafe-slides under gravity; only each fixture's initial position
## is assigned. No gate callbacks, teleports, floor clamps, or mocked collision.
##
## Run: bash tools/run_godot_safe.sh --timeout 120 -- --headless --path . \
##   --script res://tests/integration/salmon_bridge_collision_test.gd
## The unguarded baseline must fail its lateral cases; protected sides must stop
## ordinary sidestepping while both directions of center traversal remain open.
## This isolates route collision; the integration owner separately verifies real
## gate interactions/navigation and player/boss behavior.

class WalkingCapsule extends CharacterBody3D:
	var wish_direction := Vector3.ZERO
	var minimum_y := INF
	var side_contacts := 0
	var outside_bridge_crossings := 0
	var travel_seconds := 0.0
	var walk_speed := 6.0
	var acceleration := 38.0

	func _physics_process(delta: float) -> void:
		travel_seconds += delta
		velocity.x = move_toward(velocity.x, wish_direction.x * walk_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, wish_direction.z * walk_speed, acceleration * delta)
		if not is_on_floor():
			velocity += get_gravity() * delta
		else:
			velocity.y = 0.0
		move_and_slide()
		minimum_y = minf(minimum_y, global_position.y)
		# Track the entire path so a capsule cannot briefly cross an unguarded
		# shoulder and later return to a superficially acceptable final position.
		if absf(global_position.x) > 5.0 and global_position.z < -122.0:
			outside_bridge_crossings += 1
		for index in get_slide_collision_count():
			if absf(get_slide_collision(index).get_normal().x) > 0.9:
				side_contacts += 1


const FEEL := preload("res://resources/player/classic_feel.tres")
var failures: Array[String] = []
var fixture: Node3D
var builder: SalmonCreekWorldBuilder


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	fixture = Node3D.new()
	root.add_child(fixture)
	builder = SalmonCreekWorldBuilder.new()
	fixture.add_child(builder)
	builder.geometry = Node3D.new()
	builder.geometry.name = "ProductionRouteGeometry"
	fixture.add_child(builder.geometry)
	# Calls the production geometry authoring seam, including CSG colliders and
	# any bridge guardrails. No duplicate simplified test floor can hide a gap.
	builder._build_route_geometry()
	await _frames(8)
	var bridge := builder.geometry.get_node("ConnectorD") as CSGBox3D
	_expect(bridge != null and bridge.use_collision, "ConnectorD uses production collision")
	if bridge != null:
		_expect(bridge.size.is_equal_approx(Vector3(10, 0.96, 8)), "bridge retains its authored width/length")
		_expect(bridge.position.is_equal_approx(Vector3(0, -0.52, -124)), "bridge retains its authored route position")
	# -122.76 is the actual input recording's failed approach latitude. -125.5
	# additionally checks the arena end before the wide arena floor starts -127.
	for z in [-122.76, -125.5]:
		await _test_side(-1.0, z)
		await _test_side(1.0, z)
	for side in [-1.0, 1.0]:
		await _test_lab_shoulder(side, false)
		await _test_lab_shoulder(side, true)
	await _test_center(false)
	await _test_center(true)
	fixture.queue_free()
	await process_frame
	await process_frame
	if failures.is_empty():
		print("SALMON BRIDGE COLLISION: PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		print("SALMON BRIDGE COLLISION: FAIL (%d)" % failures.size())
		quit(1)


func _spawn_capsule(initial_position: Vector3) -> WalkingCapsule:
	var capsule := WalkingCapsule.new()
	capsule.collision_layer = 2 # Player, named in project.godot.
	capsule.collision_mask = 1 # World; ignores temporary navigation-only sources.
	capsule.floor_snap_length = FEEL.floor_snap
	capsule.floor_max_angle = deg_to_rad(50.0)
	capsule.floor_constant_speed = FEEL.constant_slope_speed
	capsule.walk_speed = FEEL.walk_speed
	capsule.acceleration = FEEL.ground_acceleration
	# Match cobie_player.tscn; the body origin is at the feet, not capsule center.
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.78
	collision.shape = shape
	collision.position.y = 0.89
	capsule.add_child(collision)
	capsule.position = initial_position
	fixture.add_child(capsule)
	capsule.reset_physics_interpolation()
	return capsule


func _test_side(sign_value: float, bridge_z: float) -> void:
	var label := "%s_edge_z_%s" % ["left" if sign_value < 0 else "right", bridge_z]
	var capsule := _spawn_capsule(Vector3(sign_value * 3.8, 0.12, bridge_z))
	await _frames(15)
	_expect(capsule.is_on_floor(), "%s starts standing on the actual bridge" % label)
	capsule.wish_direction = Vector3(sign_value, 0, 0)
	await _walk_for(capsule, 2.0)
	capsule.wish_direction = Vector3.ZERO
	await _walk_for(capsule, 0.2)
	_report(label, capsule)
	_expect(capsule.minimum_y >= -0.2, "%s ordinary sidestep never falls below the bridge" % label)
	_expect(absf(capsule.global_position.x) <= 4.75, "%s is stopped inside the bridge edge by real collision" % label)
	_expect(capsule.side_contacts > 0, "%s registers a physical side-wall contact" % label)
	_expect(capsule.is_on_floor(), "%s remains grounded after sustained sideways movement" % label)
	capsule.queue_free()
	await process_frame


func _test_center(reverse: bool) -> void:
	var label := "center_arena_to_lab" if reverse else "center_lab_to_arena"
	var capsule := _spawn_capsule(Vector3(0, 0.12, -130.0 if reverse else -119.0))
	await _frames(15)
	_expect(capsule.is_on_floor(), "%s starts grounded" % label)
	capsule.wish_direction = Vector3.BACK if reverse else Vector3.FORWARD
	await _walk_for(capsule, 2.1)
	capsule.wish_direction = Vector3.ZERO
	await _walk_for(capsule, 0.2)
	_report(label, capsule)
	_expect(capsule.minimum_y >= -0.2, "%s does not fall through either floor seam" % label)
	_expect(capsule.is_on_floor(), "%s ends grounded on the destination floor" % label)
	_expect(absf(capsule.global_position.x) < 0.1, "%s remains in the center lane" % label)
	if reverse:
		_expect(capsule.global_position.z > -120.0, "%s reaches the lab through the bridge" % label)
	else:
		_expect(capsule.global_position.z < -129.0, "%s reaches the arena through the bridge" % label)
	capsule.queue_free()
	await process_frame


func _test_lab_shoulder(sign_value: float, diagonal: bool) -> void:
	var label := "lab_%s_shoulder_%s" % [
		"left" if sign_value < 0 else "right",
		"diagonal_outward" if diagonal else "forward",
	]
	var capsule := _spawn_capsule(Vector3(sign_value * 8.5, 0.12, -119.0))
	await _frames(15)
	_expect(capsule.is_on_floor(), "%s starts grounded on the actual lab floor" % label)
	# Forward movement reaches the shoulder beside ConnectorD; the outward
	# diagonal also exercises its join with the production lab side boundary.
	capsule.wish_direction = Vector3(sign_value * 0.5 if diagonal else 0.0, 0, -1).normalized()
	await _walk_for(capsule, 2.0)
	capsule.wish_direction = Vector3.ZERO
	await _walk_for(capsule, 0.2)
	_report(label, capsule)
	_expect(capsule.minimum_y >= -0.2, "%s never falls from the outer lab shoulder" % label)
	_expect(capsule.outside_bridge_crossings == 0, "%s never crosses south of z=-122 outside the bridge" % label)
	_expect(capsule.is_on_floor(), "%s remains grounded after sustained forward/diagonal pressure" % label)
	capsule.queue_free()
	await process_frame


func _walk_for(capsule: WalkingCapsule, seconds: float) -> void:
	var until := capsule.travel_seconds + seconds
	while capsule.travel_seconds < until:
		await physics_frame
		await process_frame


func _frames(count: int) -> void:
	for _index in count:
		await physics_frame
		await process_frame


func _report(label: String, capsule: WalkingCapsule) -> void:
	print("SALMON_BRIDGE_COLLISION " + JSON.stringify({
		"case": label,
		"position": [capsule.global_position.x, capsule.global_position.y, capsule.global_position.z],
		"minimum_y": capsule.minimum_y,
		"side_contacts": capsule.side_contacts,
		"outside_bridge_crossings": capsule.outside_bridge_crossings,
		"grounded": capsule.is_on_floor(),
	}))


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
