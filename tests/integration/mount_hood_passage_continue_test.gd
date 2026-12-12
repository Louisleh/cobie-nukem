extends SceneTree
## Real player movement, gate collision, checkpoint trigger, disk and menu route.
## Combat is accelerated by applying damage to the production encounter actors.

const MISSION := "res://scenes/levels/mount_hood_whiteout.tscn"
const MENU := "res://scenes/menus/main_menu.tscn"
const START_ZONE := &"forest_pullout"
const ROAD_ZONE := &"mountain_road"
const ROAD_CHECKPOINT := "checkpoint_road_clear"

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		push_error("Mount Hood passage test requires a disposable COBIE_TEST_SAVE_ROOT")
		quit(1)
		return
	var router := root.get_node("SceneRouter")
	var save_manager := root.get_node("SaveManager")
	if not _expect((save_manager.load_slot(&"checkpoint") as Dictionary).is_empty(), "checkpoint fixture starts empty"):
		quit(1)
		return
	var mission := await _go_to(router, MISSION) as MountHoodWhiteout
	if not _expect(mission != null and mission.player is CobiePlayer, "fresh Mount Hood boots the actual player"):
		quit(1)
		return
	var player := mission.player as CobiePlayer
	player.health_armor.grant_invulnerability(120.0)
	_expect(not mission._world_builder.is_route_gate_open(START_ZONE), "forest starts with its passage closed")
	for tick in range(180):
		if mission._world_builder.is_route_gate_open(START_ZONE):
			break
		for actor in mission._world_builder.actors.get_children():
			if actor is EnemyAgent and not (actor as EnemyAgent).is_dead:
				(actor as EnemyAgent).apply_damage(100000.0)
		await physics_frame
	_expect(mission._world_builder.is_route_gate_open(START_ZONE), "defeating the forest encounter opens the real road passage")
	Input.action_press(&"move_forward")
	var checkpoint: Dictionary = {}
	for tick in range(480):
		await physics_frame
		if tick % 10 == 0:
			checkpoint = save_manager.load_slot(&"checkpoint")
			if checkpoint.get("checkpoint_id", "") == ROAD_CHECKPOINT:
				break
	Input.action_release(&"move_forward")
	_expect(player.global_position.z < -20.0, "forward input moves the player across the forest gate")
	_expect(mission._route_runtime.current_zone == ROAD_ZONE, "crossing registers Mountain Road")
	_expect(checkpoint.get("checkpoint_id", "") == ROAD_CHECKPOINT, "body overlap persists the road checkpoint to disk")
	var menu := await _go_to(router, MENU)
	var continue_button := menu.get_node_or_null("%ContinueButton") as Button if menu != null else null
	if _expect(continue_button != null and not continue_button.disabled, "fresh menu offers Continue from the real checkpoint"):
		# Exercise immediate keyboard-capable activation, before the layout reveal.
		continue_button.pressed.emit()
		for tick in range(120):
			await process_frame
			if current_scene is MountHoodWhiteout and not router.is_transitioning:
				break
		var continued := current_scene as MountHoodWhiteout
		if _expect(continued != null and continued.player is CobiePlayer, "Continue opens the Mount Hood scene"):
			_expect(continued._route_runtime.current_zone == ROAD_ZONE, "Continue restores Mountain Road as the active zone")
			_expect(continued._route_runtime.current_checkpoint_id == StringName(ROAD_CHECKPOINT), "Continue restores the disk checkpoint id")
			_expect(continued.player.global_position.z < -20.0, "Continue respawns beyond the passed forest gate")
			_expect(continued._world_builder.is_route_gate_open(START_ZONE), "Continue preserves the cleared forest gate")
			_expect(not continued._world_builder.is_route_gate_open(ROAD_ZONE), "Continue does not skip the current encounter")
			_expect(continued._mission_runtime.encounters.active.has(ROAD_ZONE), "Continue reactivates the unfinished road encounter")
	if current_scene != null:
		current_scene.queue_free()
		await process_frame
		# Let headless audio playback release its references after scene teardown.
		await create_timer(0.5).timeout
	if failures.is_empty():
		print("MOUNT HOOD PASSAGE AND CONTINUE: PASS")
	else:
		for failure in failures:
			push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _go_to(router: Node, path: String) -> Node:
	if router.go_to(path) != OK:
		return null
	for tick in range(120):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path and not router.is_transitioning:
			return current_scene
	return null


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		failures.append(message)
	return condition
