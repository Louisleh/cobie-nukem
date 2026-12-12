extends SceneTree

const PipelinePrewarmer := preload("res://scripts/core/runtime_pipeline_prewarmer.gd")
const WARMUP_FRAMES := 24
const SAMPLE_FRAMES := 300
const MAX_RENDERED_P95_MSEC := 33.0
const MAX_RENDERED_P99_MSEC := 33.3
const MAX_ORDINARY_STALL_MSEC := 100.0
const MAX_ISOLATED_STALLS_PER_ZONE := 1

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var quality := root.get_node_or_null("QualityManager")
	print("PROFILE CONDITIONS: window=%s logical=%s texture=%s quality=%s render_scale=%s target_fps=%s" % [root.size, root.content_scale_size, root.get_texture().get_size(), quality.current.id, quality.current.render_scale, quality.current.target_fps])
	AudioServer.set_bus_mute(0, true)
	await _warm_runtime_pipelines()
	await _profile_menu()
	await _profile_mission()
	await _profile_rain_city()
	AudioServer.set_bus_mute(0, false)
	if failures.is_empty():
		print("ZONE PERFORMANCE PROFILE: PASS")
	else:
		for failure in failures:
			push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _warm_runtime_pipelines() -> void:
	var audio := ProceduralAudio.new()
	root.add_child(audio)
	audio.prewarm_runtime()
	audio.queue_free()
	await process_frame
	var prewarmer := PipelinePrewarmer.new()
	root.add_child(prewarmer)
	prewarmer.warm(PackedStringArray([
		"res://scenes/enemies/enemy_bolt.tscn",
		"res://scenes/weapons/fetch_projectile.tscn",
		"res://scenes/enemies/mutant_groundskeeper.tscn",
		"res://scenes/enemies/leash_enforcement_drone.tscn",
		"res://scenes/enemies/compliance_hound.tscn",
		"res://scenes/enemies/squirrel_trooper.tscn",
		"res://scenes/enemies/animal_control_walker.tscn",
		"res://scenes/enemies/umbrella_shield_enforcer.tscn",
		"res://scenes/enemies/compliance_gull.tscn",
		"res://scenes/set_pieces/citation_convoy.tscn",
		"res://assets/models/environment/rain_city_slice_landmark.glb",
	]))
	await prewarmer.completed
	prewarmer.queue_free()
	await process_frame


func _profile_menu() -> void:
	var load_started := Time.get_ticks_usec()
	var packed := load("res://scenes/menus/main_menu.tscn") as PackedScene
	var load_ms := float(Time.get_ticks_usec() - load_started) / 1000.0
	var instantiate_started := Time.get_ticks_usec()
	var menu := packed.instantiate()
	var instantiate_ms := float(Time.get_ticks_usec() - instantiate_started) / 1000.0
	root.add_child(menu)
	current_scene = menu
	print("ZONE LOAD: main_menu load=%.3fms instantiate=%.3fms" % [load_ms, instantiate_ms])
	await _measure("main_menu")
	menu.queue_free()
	await process_frame


func _profile_mission() -> void:
	var load_started := Time.get_ticks_usec()
	var packed := load("res://scenes/levels/episode_1_level_1.tscn") as PackedScene
	var load_ms := float(Time.get_ticks_usec() - load_started) / 1000.0
	var instantiate_started := Time.get_ticks_usec()
	var level := packed.instantiate() as EpisodeOneLevel
	var instantiate_ms := float(Time.get_ticks_usec() - instantiate_started) / 1000.0
	root.add_child(level)
	# Match real scene routing so spawned actors belong to the measured mission.
	current_scene = level
	print("ZONE LOAD: salmon_creek load=%.3fms instantiate=%.3fms" % [load_ms, instantiate_ms])
	for _frame in 4:
		await process_frame
	var stages := [
		["opening_field", Vector3(0.0, 1.1, 10.0), &"forbidden_field", "PROFILE: OPENING FIELD"],
		["lab", Vector3(0.0, 1.1, -100.0), &"compliance_lab", "PROFILE: LAB"],
		["tunnels", Vector3(0.0, 1.1, -60.0), &"maintenance_tunnels", "PROFILE: TUNNELS"],
		["walker_arena", Vector3(0.0, 1.1, -139.0), &"walker_arena", "PROFILE: WALKER ARENA"],
	]
	for stage in stages:
		_stage_level(level, stage[1], stage[2], stage[3])
		await _measure(stage[0])
	level._finalize_level_completion()
	await _measure("victory")
	level.queue_free()
	await process_frame
	await process_frame


func _stage_level(level: EpisodeOneLevel, position_value: Vector3, zone_id: StringName, label: String) -> void:
	var player := level.player as CobiePlayer
	player.global_position = position_value
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player.reset_physics_interpolation()
	if "--profile-invulnerable" in OS.get_cmdline_user_args():
		player.health_armor.invulnerable_remaining = 999.0
	level._enter_zone(zone_id, label, player)
	if "--profile-static" in OS.get_cmdline_user_args():
		for enemy in level.get_tree().get_nodes_in_group(&"enemies"):
			enemy.process_mode = Node.PROCESS_MODE_DISABLED


func _profile_rain_city() -> void:
	var load_started := Time.get_ticks_usec()
	var packed := load("res://scenes/levels/episode_1_vancouver_waterfront.tscn") as PackedScene
	var load_ms := float(Time.get_ticks_usec() - load_started) / 1000.0
	var instantiate_started := Time.get_ticks_usec()
	var level := packed.instantiate() as EpisodeOneVancouverWaterfront
	level.build_navigation = false
	level.start_run_automatically = false
	var instantiate_ms := float(Time.get_ticks_usec() - instantiate_started) / 1000.0
	root.add_child(level)
	# Match real scene routing so spawned actors belong to the measured mission.
	current_scene = level
	print("ZONE LOAD: rain_city load=%.3fms instantiate=%.3fms" % [load_ms, instantiate_ms])
	for _frame in 4:
		await process_frame
	var stages := [
		["rain_city_alley", Vector3(0.0, 1.1, 8.0), &"downtown_alley"],
		["rain_city_slice", Vector3(0.0, 1.1, -36.0), &"ruse_block"],
		["rain_city_seawall", Vector3(0.0, 1.1, -73.0), &"waterfront_seawall"],
		["rain_city_terminal", Vector3(0.0, 1.1, -111.0), &"terminal_service"],
		["rain_city_pier", Vector3(0.0, 1.1, -145.0), &"harbour_pier"],
	]
	var previous_zone := &""
	for stage in stages:
		if previous_zone != &"":
			level._spawn_registry.clear_zone(previous_zone)
			level._mission_runtime.reset_zone(previous_zone)
			level._mission_runtime.encounters.completed[previous_zone] = true
			level._world_builder.set_route_gate_open(previous_zone, true)
		_stage_rain_city(level, stage[1], stage[2])
		await _measure(stage[0])
		previous_zone = stage[2]
	level.queue_free()
	await process_frame
	await process_frame


func _stage_rain_city(level: EpisodeOneVancouverWaterfront, position_value: Vector3, zone_id: StringName) -> void:
	var player := level.player as CobiePlayer
	player.global_position = position_value
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player.reset_physics_interpolation()
	if "--profile-invulnerable" in OS.get_cmdline_user_args():
		player.health_armor.invulnerable_remaining = 999.0
	level._submit_route_position(position_value)
	if "--profile-static" in OS.get_cmdline_user_args():
		for enemy in level.get_tree().get_nodes_in_group(&"enemies"):
			enemy.process_mode = Node.PROCESS_MODE_DISABLED


func _measure(label: String) -> void:
	for _frame in WARMUP_FRAMES:
		await process_frame
	var samples: Array[float] = []
	var maximum_draw_calls := 0
	var maximum_objects := 0
	var maximum_nodes := 0
	var maximum_memory := 0
	var maximum_active_physics_bodies := 0
	var maximum_navigation_agents := 0
	var maximum_sample := 0
	var ordinary_stall_count := 0
	for sample_index in SAMPLE_FRAMES:
		var started := Time.get_ticks_usec()
		await process_frame
		var elapsed := float(Time.get_ticks_usec() - started) / 1000.0
		samples.append(elapsed)
		if elapsed > MAX_ORDINARY_STALL_MSEC:
			ordinary_stall_count += 1
		if elapsed >= samples[maximum_sample]:
			maximum_sample = sample_index
		maximum_draw_calls = maxi(maximum_draw_calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		maximum_objects = maxi(maximum_objects, int(Performance.get_monitor(Performance.OBJECT_COUNT)))
		maximum_nodes = maxi(maximum_nodes, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		maximum_memory = maxi(maximum_memory, int(Performance.get_monitor(Performance.MEMORY_STATIC)))
		maximum_active_physics_bodies = maxi(maximum_active_physics_bodies, int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)))
		maximum_navigation_agents = maxi(maximum_navigation_agents, int(Performance.get_monitor(Performance.NAVIGATION_AGENT_COUNT)))
	var ordered := samples.duplicate()
	ordered.sort()
	var total := 0.0
	for sample in samples:
		total += sample
	var average := total / samples.size()
	var p95 := _percentile(ordered, 0.95)
	var p99 := _percentile(ordered, 0.99)
	var maximum: float = ordered.back()
	print("ZONE PROFILE: %s average=%.3fms p95=%.3fms p99=%.3fms max=%.3fms@sample%d stalls_gt_100ms=%d draw_calls=%d objects=%d nodes=%d memory=%d" % [label, average, p95, p99, maximum, maximum_sample, ordinary_stall_count, maximum_draw_calls, maximum_objects, maximum_nodes, maximum_memory])
	var populations := _runtime_populations()
	print("ZONE POPULATION: %s enemies=%d physics_bodies=%d nav_agents=%d audio_voices=%d particles=%d decals=%d" % [label, populations.enemies, maximum_active_physics_bodies, maximum_navigation_agents, populations.audio_voices, populations.particles, populations.decals])
	if DisplayServer.get_name() != "headless" and (p95 > MAX_RENDERED_P95_MSEC or p99 > MAX_RENDERED_P99_MSEC or ordinary_stall_count > MAX_ISOLATED_STALLS_PER_ZONE):
		failures.append("%s exceeded rendered frame budget (p95 %.3fms, p99 %.3fms, max %.3fms, stalls >100ms %d)" % [label, p95, p99, maximum, ordinary_stall_count])


func _percentile(ordered: Array[float], fraction: float) -> float:
	if ordered.is_empty():
		return 0.0
	var index := clampi(ceili(fraction * ordered.size()) - 1, 0, ordered.size() - 1)
	return ordered[index]


func _runtime_populations() -> Dictionary:
	var counts := {
		"enemies": get_nodes_in_group(&"enemies").size(),
		"audio_voices": 0,
		"particles": 0,
		"decals": 0,
	}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node := stack.pop_back() as Node
		if node is AudioStreamPlayer and (node as AudioStreamPlayer).playing:
			counts.audio_voices += 1
		elif node is AudioStreamPlayer2D and (node as AudioStreamPlayer2D).playing:
			counts.audio_voices += 1
		elif node is AudioStreamPlayer3D and (node as AudioStreamPlayer3D).playing:
			counts.audio_voices += 1
		elif node is GPUParticles3D and (node as GPUParticles3D).emitting:
			counts.particles += 1
		elif node is CPUParticles3D and (node as CPUParticles3D).emitting:
			counts.particles += 1
		elif node is Decal and (node as Decal).visible:
			counts.decals += 1
		for child in node.get_children():
			stack.append(child)
	return counts
