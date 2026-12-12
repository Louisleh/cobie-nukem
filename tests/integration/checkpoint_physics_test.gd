extends SceneTree

class WalkingPlayer extends CharacterBody3D:
	func _physics_process(_delta: float) -> void:
		move_and_slide()

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var fixture := Node3D.new()
	root.add_child(fixture)
	var checkpoint := preload("res://scenes/interactables/level_checkpoint.tscn").instantiate() as LevelCheckpoint
	checkpoint.checkpoint_id = &"lab_entry"
	checkpoint.position = Vector3(0, 1.5, 0)
	var activations: Array[Vector3] = []
	checkpoint.activated.connect(func(_id: StringName, point: Vector3) -> void: activations.append(point))
	fixture.add_child(checkpoint)
	var player := WalkingPlayer.new()
	player.add_to_group(&"player")
	player.collision_layer = 2 # Player layer from project.godot.
	player.collision_mask = 0
	player.position = Vector3(0, 0, 3)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = 0.35
	shape.shape = capsule
	shape.position.y = 0.9
	player.add_child(shape)
	fixture.add_child(player)
	for direction in [-1.0, 1.0, -1.0]:
		player.velocity = Vector3(0, 0, direction * 4.0)
		for _frame in 60:
			await physics_frame
			await process_frame
		if activations.size() != 1:
			failures.append("Walking through the real checkpoint Area must activate exactly once, including re-entry")
	if activations.size() == 1 and not activations[0].is_equal_approx(checkpoint.position + checkpoint.respawn_offset):
		failures.append("Checkpoint retains its authored respawn position")
	fixture.queue_free()
	for _frame in 4:
		await process_frame
	for failure in failures:
		push_error(failure)
	print("CHECKPOINT PHYSICS TEST: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)
