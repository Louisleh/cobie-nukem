extends SceneTree

const EPISODE := preload("res://resources/campaign/episode_one.tres")
const THEME := preload("res://assets/audio/music/mud_on_the_seats.wav")
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures.append(reason)


func _run() -> void:
	_check(THEME.loop_mode == AudioStreamWAV.LOOP_FORWARD and THEME.loop_begin == 0 and THEME.loop_end == 720000
		and THEME.mix_rate == 32000 and THEME.stereo, "Menu stereo loop boundaries")
	for cpu in [true, false]:
		var emitter := MissionWeatherParticles.create(cpu, 12)
		root.add_child(emitter)
		emitter.preprocess = 0.6
		MissionWeatherParticles.configure(emitter, &"rain")
		var first: Mesh = emitter.mesh if cpu else emitter.draw_pass_1
		MissionWeatherParticles.configure(emitter, &"none")
		_check(not emitter.emitting, "Dry room stops precipitation")
		MissionWeatherParticles.configure(emitter, &"storm")
		_check(emitter.emitting and first == (emitter.mesh if cpu else emitter.draw_pass_1), "Reuses rain resources")
		MissionWeatherParticles.configure(emitter, &"snow")
		_check(first != (emitter.mesh if cpu else emitter.draw_pass_1), "Snow needs a distinct mesh")
		emitter.free()
	var icons := {}
	for id in ["access_collar", "barkshot_weapon", "fetch_launcher_weapon", "golden_tag", "leather_padding",
			"premium_treat", "shells", "squeaker", "tennis_balls", "treat", "water_bowl", "zoomies"]:
		var item := (load("res://scenes/pickups/%s.tscn" % id) as PackedScene).instantiate() as CombatPickup
		root.add_child(item)
		var visual := item.get_node("Mesh") as MeshInstance3D
		_check(visual.mesh is ArrayMesh and visual.mesh.get_surface_count() == 1, id + " has one authored mesh")
		icons[visual.mesh] = true
		item.free()
	_check(icons.size() == 12, "All supplies are distinct")
	var hud := preload("res://scenes/ui/hud.tscn").instantiate()
	root.add_child(hud)
	hud.show_caption("MINI BALL FOUND // 2 / 50")
	hud.show_caption("MINI BALL FOUND // 3 / 50")
	_check("3 / 50" in hud.get_caption_text(), "Count updates on screen")
	hud.show_enemy_warning_caption("INCOMING")
	hud.show_caption("MINI BALL FOUND // 4 / 50")
	hud.show_caption("MINI BALL FOUND // 5 / 50")
	_check(hud.get_caption_queue_size() == 1 and "INCOMING" in hud.get_caption_text(), "One pending count behind a warning")
	hud.free()
	for card: LevelCardData in EPISODE.cards:
		await _exercise(card)
	for i in 8:
		await process_frame
	if failures.is_empty():
		print("RAINCHECK: PASS (five live controllers, analogue, reversal, buffered jump, hit, camera, pickups, captions, audio)")
	else:
		for error in failures:
			push_error(error)
	quit(int(not failures.is_empty()))


func _exercise(card: LevelCardData) -> void:
	var level := (load(card.scene_path) as PackedScene).instantiate()
	for key in ["setup_presentation", "build_navigation"]:
		if key in level:
			level.set(key, false)
	root.add_child(level)
	await process_frame
	var player := level.get("player") as CobiePlayer
	var tag := String(card.level_id)
	var metadata := level.get("metadata") as LevelMetadata
	_check(metadata != null and card.secrets == metadata.total_secrets, tag + " map and results agree on secret count")
	if card.level_id == &"episode_1_level_1":
		var cases := level.find_children("ParksInventory", "MeshInstance3D", true, false)
		_check(cases.size() == 16, "All Salmon interactions have authored surfaces")
		for mesh: MeshInstance3D in cases:
			var owner := mesh.get_parent() as WorldInteraction
			_check(owner != null and mesh.scale.is_equal_approx(owner.definition.visual_size), "Real authored envelope")
		for console: MeshInstance3D in level.find_children("*LabConsole*", "MeshInstance3D", true, false):
			_check(absf(console.global_position.x) > 11.4, "Hatch and panel are clear")
	_check(player != null, tag + " spawns Cobie")
	if player == null:
		level.free()
		return
	# Test on each actual spawn floor, before the first encounter closes in.
	for tick in 96:
		await physics_frame
		if player.is_on_floor():
			break
	_check(player.is_on_floor(), tag + " grounded at spawn")
	player.set_touch_move(Vector2(0.35, 0))
	for i in 11:
		await physics_frame
	var slow := player.velocity.length()
	player.set_touch_move(Vector2.RIGHT)
	for i in 15:
		await physics_frame
	var fast := player.velocity.length()
	_check(fast > 2.0 and slow / fast > 0.23 and slow / fast < 0.50, tag + " preserves partial input")
	var previous := player.velocity
	player.set_touch_move(Vector2.LEFT)
	for i in 11:
		await physics_frame
	_check(previous.dot(player.velocity) < 0.0, tag + " reverses within 11 ticks")
	player.clear_touch_input()
	var aim := player.camera.global_basis
	player.health_armor.invulnerable_remaining = 0
	player.apply_damage(2)
	_check(player.feedback._trauma > 0 and player.camera.global_basis.is_equal_approx(aim), tag + " hit leaves aim stable")
	var spot := player.global_position
	player.respawn(spot + Vector3.UP * 0.48)
	player.velocity.y = -4.0
	await physics_frame
	await physics_frame
	player._coyote_remaining = 0.0
	_check(not player.is_on_floor(), tag + " button arrives before landing")
	var press := InputEventAction.new()
	press.action = &"jump"
	press.pressed = true
	player._input(press)
	var jumped := false
	for i in 10:
		await physics_frame
		if player.velocity.y > 0.5:
			jumped = true
			break
	_check(jumped and player._jump_remaining == 0.0, tag + " consumes one buffered jump")
	player._input(press)
	player.respawn(spot)
	_check(player._jump_remaining == 0.0, tag + " reset clears buffered input")
	player.begin_external_transport()
	player._input(press)
	player.end_external_transport()
	_check(player._jump_remaining == 0.0, tag + " dismount drops jump input from the ride")
	var checkpoint := {}
	if level is BiomeMissionController or level is MountHoodWhiteout:
		_test_finale(level, player, tag, checkpoint)
	print("CONTROLLER ", tag, " slow=", slow, " fast=", fast, " jumped=", jumped)
	level.queue_free()
	await process_frame
	await process_frame
	if not checkpoint.is_empty():
		var fresh := (load(card.scene_path) as PackedScene).instantiate() as BiomeMissionController
		fresh.spawn_player = false
		fresh.build_navigation = false
		fresh.setup_presentation = false
		fresh._restored_checkpoint = checkpoint
		root.add_child(fresh)
		_check(not fresh._world_builder._relays[0].running, "Cold restore silences the array")
		fresh.queue_free()
		await process_frame


# Advance the route and encounter objectives directly. Use production switches,
# the real claim signal, persistence, and a temporarily unavailable save service.
func _test_finale(level: Node, player: Node, tag: String, checkpoint: Dictionary) -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		_check(false, "The finale test requires an isolated profile")
		return
	var world: Node = level.get("_world_builder")
	var runtime := level.get("_mission_runtime") as MissionRuntime
	var ball := world.get("golden_ball") as GoldenBallFinale
	var controls := {}
	for child in world.get("interactables").get_children():
		if child is LevelSwitch:
			controls[child.switch_id] = child
	ball.interact(player)
	_check(not ball.claimed_once and not level.get("_completion_started"), tag + " reward locked")
	var last := &""
	var finish := &""
	for goal in runtime.manifest.objectives:
		if goal.kind == ObjectiveDefinition.Kind.ACTIVATE:
			last = goal.target_id
		if goal.kind == ObjectiveDefinition.Kind.COMPLETE_LEVEL:
			finish = goal.id
	var control := controls.get(last) as LevelSwitch
	_check(control != null, tag + " final switch exists")
	if not control:
		return
	control.interact(player)
	_check(not control.is_active and not control.get_interaction_label().is_empty(), tag + " early press can retry")
	if tag == "dark_side_fetch":
		_check(not world._relays.is_empty() and world._relays[0].running, "Rejected press keeps dishes moving")
	for goal in runtime.manifest.objectives:
		if goal.id == finish:
			continue
		if goal.kind == ObjectiveDefinition.Kind.ACTIVATE:
			controls[goal.target_id].interact(player)
			if goal.id == &"moon_silence_satellite_array":
				checkpoint.merge(runtime.snapshot(), true)
		else:
			runtime.record_objective(goal.kind, goal.target_id)
		_check(runtime.objectives.completed.has(goal.id), tag + " accepts " + String(goal.id))
	if tag == "dark_side_fetch":
		_check(not world._relays[0].running, "An accepted press stops the dishes")
	world.enable_golden_ball()
	var manager := root.get_node("SaveManager")
	manager.name = "UnavailableDuringClaim"
	ball.interact(player)
	manager.name = "SaveManager"
	_check(ball.enabled and ball.visible and not ball.claimed_once and ball.is_in_group(&"interactables")
		and not runtime.objectives.completed.has(finish) and not level.get("_completion_started"), tag + " failed save restores the reward")
	ball.interact(player)
	_check(not ball.enabled and ball.claimed_once and runtime.objectives.is_complete()
		and level.get("_completion_started"), tag + " real claim starts victory")
	var saved := CampaignProgressRuntime.new()
	level.add_child(saved)
	saved.configure(manager)
	saved.load_progress()
	_check(saved.is_mission_completed(StringName(tag)), tag + " durable campaign win")
	print("CLAIM ", tag, " completed=", runtime.objectives.is_complete(), " persisted=", saved.is_mission_completed(StringName(tag)))
