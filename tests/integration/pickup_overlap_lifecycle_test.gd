extends SceneTree
## Real Area3D/body overlap regression for signal-safe collection, reentrancy,
## failed-grant retry, and bounded respawn lifetime. Production polling is only
## disabled in the signal fixture so it cannot mask the body_entered path.
## Run: bash tools/run_godot_safe.sh --timeout 120 -- --headless --path . \
##   --script res://tests/integration/pickup_overlap_lifecycle_test.gd

class CollectorProbe extends CharacterBody3D:
	var grants := 0
	var reentry_results: Array[bool] = []
	var watched_pickup: CombatPickup
	var accept_effect := false
	var _inside_callback := false

	func heal(amount: float) -> float:
		grants += 1
		# A finite reentrant grant attempt detects the pre-result callback window.
		if not _inside_callback and is_instance_valid(watched_pickup):
			_inside_callback = true
			reentry_results.append(watched_pickup.try_collect(self))
			_inside_callback = false
		return amount

	func receive_pickup_effect(_kind: PickupDefinition.Kind, _amount: float) -> bool:
		if accept_effect:
			grants += 1
		return accept_effect


var failures: Array[String] = []
var fixture: Node3D
var pickup: CombatPickup
var collectors: Array[CollectorProbe] = []
var collected_count := 0
var overlap_count := 0
var signal_reentry_results: Array[bool] = []
var _inside_collected := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _test_overlap_and_respawn()
	await _test_failed_grant_retry()
	await _test_nonrespawning_overlap()
	await process_frame
	if failures.is_empty():
		print("PICKUP OVERLAP LIFECYCLE: PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _make_fixture(respawns: bool, kind: PickupDefinition.Kind = PickupDefinition.Kind.HEALTH) -> void:
	collected_count = 0
	overlap_count = 0
	signal_reentry_results.clear()
	collectors.clear()
	fixture = Node3D.new()
	root.add_child(fixture)
	for index in 2:
		var collector := CollectorProbe.new()
		collector.name = "Collector%d" % index
		collector.collision_layer = 2 # Player, as named in project.godot.
		collector.collision_mask = 0
		collector.position = Vector3(5 + index, 0, 0)
		var body_shape := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.height = 1.8
		capsule.radius = 0.35
		body_shape.shape = capsule
		body_shape.position.y = 0.9
		collector.add_child(body_shape)
		fixture.add_child(collector)
		collectors.append(collector)
	pickup = preload("res://scenes/pickups/pickup_base.tscn").instantiate() as CombatPickup
	pickup.definition = PickupDefinition.new()
	pickup.definition.kind = kind
	pickup.definition.amount = 10
	pickup.definition.respawns = respawns
	pickup.definition.respawn_seconds = 0.3
	pickup.position = Vector3(0, 0.8, 0)
	pickup.collected.connect(_on_collected)
	pickup.body_entered.connect(_on_overlap)
	fixture.add_child(pickup)
	# Real physics still runs and emits Area3D.body_entered; only its competing
	# polling fallback is disabled so this test necessarily exercises the signal.
	pickup.set_physics_process(false)
	for collector in collectors:
		collector.watched_pickup = pickup
	await _physics_steps(3)


func _test_overlap_and_respawn() -> void:
	await _make_fixture(true)
	var timer_id := 0
	for cycle in 3:
		# Two real bodies enter together; only one may claim this availability.
		collectors[0].position = Vector3(-0.25, 0, 0)
		collectors[1].position = Vector3(0.25, 0, 0)
		await _physics_steps(3)
		_expect(overlap_count >= (cycle + 1) * 2, "both bodies produce real overlap signals each cycle")
		_expect(_total_grants() == cycle + 1, "exactly one grant per respawn despite simultaneous overlap")
		_expect(collected_count == cycle + 1, "exactly one collected signal per availability")
		_expect(not pickup._available and not pickup.visible, "consumed pickup is synchronously unavailable and hidden")
		_expect(not pickup.monitoring, "monitoring is disabled after the deferred signal-safe update")
		_expect(not pickup.try_collect(collectors[0]), "repeated attempt while consumed is rejected")
		_expect(signal_reentry_results.size() == cycle + 1 and not signal_reentry_results.has(true), "collected listener cannot collect reentrantly")
		for collector in collectors:
			_expect(not collector.reentry_results.has(true), "grant callback cannot collect reentrantly")
		var timers := _timers()
		_expect(timers.size() == 1, "one bounded respawn timer exists")
		if timers.size() == 1:
			if cycle == 0:
				timer_id = timers[0].get_instance_id()
			_expect(timers[0].get_instance_id() == timer_id, "respawn reuses the same timer across cycles")
		collectors[0].position = Vector3(5, 0, 0)
		collectors[1].position = Vector3(6, 0, 0)
		var respawned := false
		for _frame in 90:
			await _physics_steps(1)
			if pickup._available and pickup.monitoring:
				respawned = true
				break
		_expect(respawned and pickup.visible, "timer restores visible monitored availability without manual respawn")
		_expect(_total_grants() == cycle + 1, "respawn alone does not grant to distant collectors")
	await _dispose_fixture()
	_expect(not is_instance_id_valid(timer_id), "fixture removal frees its single respawn timer")


func _test_failed_grant_retry() -> void:
	await _make_fixture(true, PickupDefinition.Kind.ZOOMIES)
	collectors[0].position = Vector3.ZERO
	await _physics_steps(3)
	_expect(overlap_count >= 1, "rejected grant originates from a real body overlap")
	_expect(_total_grants() == 0 and collected_count == 0, "failed effect emits no grant or collection")
	_expect(pickup._available and pickup.monitoring and pickup.visible, "rejected grant remains available and monitored")
	_expect(_timers().is_empty(), "rejected grant does not allocate a respawn timer")
	# The production poll must be able to retry a collector that remains inside
	# the Area after its failed body-entered grant, without a second enter signal.
	collectors[0].accept_effect = true
	pickup.set_physics_process(true)
	await _physics_steps(3)
	_expect(_total_grants() == 1 and collected_count == 1, "poll retries the unchanged overlap exactly once after rejection")
	_expect(not pickup.monitoring and not pickup._available, "successful retry consumes the pickup normally")
	await _dispose_fixture()


func _test_nonrespawning_overlap() -> void:
	await _make_fixture(false)
	var pickup_id := pickup.get_instance_id()
	collectors[0].position = Vector3.ZERO
	collectors[1].position = Vector3(0.25, 0, 0)
	await _physics_steps(3)
	_expect(_total_grants() == 1 and collected_count == 1, "nonrespawning overlap grants once including reentrant listeners")
	_expect(not is_instance_id_valid(pickup_id), "nonrespawning pickup is freed after physics-safe collection")
	await _dispose_fixture()


func _on_overlap(_body: Node) -> void:
	overlap_count += 1


func _on_collected(item: CombatPickup, collector: Node, _message: String) -> void:
	collected_count += 1
	# Finite recursion guard lets the original implementation fail assertions
	# rather than overflowing the stack, while still exposing duplicate grants.
	if not _inside_collected:
		_inside_collected = true
		signal_reentry_results.append(item.try_collect(collector))
		_inside_collected = false


func _total_grants() -> int:
	var total := 0
	for collector in collectors:
		total += collector.grants
	return total


func _timers() -> Array[Timer]:
	var timers: Array[Timer] = []
	for child in pickup.get_children():
		if child is Timer:
			timers.append(child)
	return timers


func _physics_steps(count: int) -> void:
	for _index in count:
		await physics_frame
		await process_frame


func _dispose_fixture() -> void:
	fixture.queue_free()
	await process_frame
	await process_frame
	collectors.clear()
	pickup = null
	fixture = null


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
