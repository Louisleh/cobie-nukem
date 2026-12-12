extends SceneTree

const WORLD_BUILDER_PATH := "res://scripts/level/salmon_creek_world_builder.gd"
const ENVIRONMENT_KIT_PATH := "res://scripts/level/salmon_creek_environment_kit.gd"

const OPENING_SIGN_TEXT := "NO ANIMALS\nON SPORTS FIELD"
const OPENING_SIGN_SECRET_ID := &"optional_sign"
const OPENING_SIGN_SECRET_TITLE := "SIGN SEEMS OPTIONAL"
const OPENING_SIGN_POSITION := Vector3(-4.0, 1.4, 5.5)
const OPENING_SIGN_SCALE := Vector3(0.95, 0.95, 1.0)
const SHED_LABEL_TEXT := "EQUIPMENT SHED"
const SHED_LABEL_POSITION := Vector3(0.0, 5.18, -19.05)
const SHED_JOKE_TEXT := "AUTHORIZED GOOD DOGS ONLY"
const SHED_JOKE_POSITION := Vector3(-2.0, 3.15, -34.8)
const SHED_LIGHT_NAME := "ShedWorkLight"
const SHED_LIGHT_POSITION := Vector3(-2.0, 3.5, -33.8)
const SHED_LIGHT_COLOR := Color("ffdc97")
const SHED_LIGHT_ENERGY := 2.8
const SHED_LIGHT_RANGE := 12.0

var failures: Array[String] = []
func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	await _test_opening_sign_contracts()
	await _test_shed_landmark_contracts()
	await _test_impound_and_power()
	await _test_render_preview()
	await _test_parked_launch()
	await _await_cleanup_frames(2)
	if failures.is_empty():
		print("SALMON CREEK OPENING PRESENTATION TEST: PASS")
		call_deferred("_quit_after_cleanup", 0)
	else:
		for failure in failures:
			push_error("OPENING PRESENTATION: " + failure)
		call_deferred("_quit_after_cleanup", 1)


func _quit_after_cleanup(exit_code: int) -> void:
	# The last real trigger action queues WAV voices. As in audio_warning_budget_test,
	# wait for the mixer on its own clock, even during accelerated diagnostics.
	var deadline := Time.get_ticks_msec() + 180
	while Time.get_ticks_msec() < deadline:
		await process_frame
	quit(exit_code)


func _test_opening_sign_contracts() -> void:
	var interactables_parent := Node3D.new()
	var builder_script := load(WORLD_BUILDER_PATH) as Script
	if builder_script == null:
		_expect(false, "world builder script loads")
		return
	var builder := builder_script.new() as Node
	root.add_child(builder)
	root.add_child(interactables_parent)
	builder.set("interactables", interactables_parent)
	builder.call("_build_story_objects")
	await process_frame

	var opening_signs: Array[NarrativeSign] = []
	for child in interactables_parent.get_children():
		var sign := child as NarrativeSign
		if sign != null and sign.sign_id == &"no_animals":
			opening_signs.append(sign)

	_expect(opening_signs.size() == 1, "exactly one NarrativeSign has sign_id no_animals")
	if opening_signs.size() == 1:
		var sign := opening_signs[0]
		_expect(sign.sign_text == OPENING_SIGN_TEXT, "no_animals sign text is preserved")
		_expect(sign.secret_after_reads == 3, "no_animals sign preserves secret_after_reads")
		_expect(sign.secret_id == OPENING_SIGN_SECRET_ID, "no_animals sign preserves secret_id")
		_expect(sign.secret_title == OPENING_SIGN_SECRET_TITLE, "no_animals sign preserves secret_title")
		_expect(sign.position.is_equal_approx(OPENING_SIGN_POSITION), "no_animals sign position is preserved")
		_expect(sign.scale.is_equal_approx(OPENING_SIGN_SCALE), "no_animals sign scale is preserved")
		_expect(sign.position.x < 0.0, "no_animals sign remains left of route")

	for child in interactables_parent.get_children():
		var sign := child as NarrativeSign
		if sign != null:
			if sign.read.is_connected(Callable(builder, "_on_sign_read")):
				sign.read.disconnect(Callable(builder, "_on_sign_read"))
			if sign.secret_requested.is_connected(Callable(builder, "_on_secret_discovered")):
				sign.secret_requested.disconnect(Callable(builder, "_on_secret_discovered"))

	builder.queue_free()
	interactables_parent.queue_free()
	await _await_cleanup_frames(2)


func _test_shed_landmark_contracts() -> void:
	var kit_parent := Node3D.new()
	var kit_script := load(ENVIRONMENT_KIT_PATH) as Script
	if kit_script == null:
		_expect(false, "environment kit script loads")
		return
	var shed_kit := kit_script.new() as Node3D
	kit_parent.add_child(shed_kit)
	root.add_child(kit_parent)
	shed_kit.call("_build_shed_landmarks")
	await process_frame

	_expect(shed_kit._shed_indicator.text == "INTAKE OFFLINE", "the shed shutter begins unpowered")

	var board := shed_kit.get_node("IntakeBoard") as MeshInstance3D
	var face_z := board.position.z + board.get_aabb().end.z
	_expect(face_z > -42.965, "The intake panel covers the old protruding instrument")
	var notice := false
	for line in shed_kit.get_children():
		if line is Label3D and line.text.contains("PUBLIC ACCESS"):
			notice = line.position.z > face_z and line.position.y - shed_kit._shed_indicator.position.y > 0.48
	_expect(notice and shed_kit._shed_indicator.position.z > face_z, "Intake status and notice occupy separate visible rows")

	var matching_labels: Array[Label3D] = []
	var matching_jokes: Array[Label3D] = []
	var matching_lights: Array[OmniLight3D] = []
	for child in shed_kit.get_children():
		if child is Label3D and (child as Label3D).text == SHED_LABEL_TEXT:
			matching_labels.append(child)
		if child is Label3D and (child as Label3D).text == SHED_JOKE_TEXT:
			matching_jokes.append(child)
		if child is OmniLight3D and child.name == SHED_LIGHT_NAME:
			matching_lights.append(child)

	_expect(matching_labels.size() == 1, "exactly one shed label exists for equipment shed authorization")
	if matching_labels.size() == 1:
		var label := matching_labels[0]
		_expect(label.position.is_equal_approx(SHED_LABEL_POSITION), "shed label faces the field-facing crest")
		_expect(is_equal_approx(label.font_size, 88.0) and is_equal_approx(label.pixel_size, 0.0073), "shed destination has distinct display size")
		_expect(label.rotation_degrees.is_zero_approx() and not label.double_sided, "shed label faces the field only")
		_expect(label.position.z > -19.5 and label.position.y > 4.725 and label.position.y < 6.55, "shed label is on field-facing gable, above roof and gate")
	_expect(matching_jokes.size() == 1, "original authorization joke remains inside shed")
	if matching_jokes.size() == 1:
		_expect(matching_jokes[0].position.is_equal_approx(SHED_JOKE_POSITION), "shed authorization joke preserves interior position")

	_expect(matching_lights.size() == 1, "exactly one ShedWorkLight exists")
	if matching_lights.size() == 1:
		var light := matching_lights[0]
		_expect(light.position.is_equal_approx(SHED_LIGHT_POSITION), "shed work light position is unchanged")
		_expect(light.light_color == SHED_LIGHT_COLOR, "shed work light color is unchanged")
		_expect(is_equal_approx(light.light_energy, SHED_LIGHT_ENERGY), "shed work light energy is unchanged")
		_expect(is_equal_approx(light.omni_range, SHED_LIGHT_RANGE), "shed work light range is unchanged")

	kit_parent.queue_free()
	await _await_cleanup_frames(2)


func _await_cleanup_frames(frames: int) -> void:
	for _i in frames:
		await process_frame

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _test_impound_and_power() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var builder := SalmonCreekWorldBuilder.new()
	host.add_child(builder)
	builder.build(host)
	var player := Node3D.new()
	host.add_child(player)
	var catches: Array[Vector3] = []
	builder.facility_sound.connect(func(id: StringName, at: Vector3) -> void:
		if id == &"salmon_ball_grab":
			catches.append(at)
	)
	builder._on_player_ready(player)
	var kit := builder._production_kit
	var works := kit._works
	_expect(works.find_children("*", "CollisionObject3D", true, false).is_empty(), "works do not own collision")
	_expect(works.find_children("*", "NavigationRegion3D", true, false).is_empty(), "works do not own navigation")
	for part in ["FanWest", "FanEast", "SumpWest", "SumpEast", "Ticket", "Scanner", "Lottery", "WingWest", "WingEast", "Pennants"]:
		_expect(works.parts.has(StringName("Raincheck" + part)), "authored pivot " + part)
	works.set_verdict(true)
	works.set_verdict(false)
	_expect(is_equal_approx(works.parts[&"RaincheckPennants"].scale.y, 0.05), "retry retracts pennants")
	_expect(is_zero_approx(works.parts[&"RaincheckWingWest"].rotation.z), "retry closes wings")
	var shelter := kit.get_node_or_null("RainShelter")
	_expect(shelter != null, "the shed has its rain shelter")
	if shelter != null:
		_expect(shelter.find_children("*", "CollisionObject3D", true, false).is_empty(), "the rain shelter owns no collision")
		_expect(shelter.find_children("*", "NavigationRegion3D", true, false).is_empty(), "the rain shelter owns no navigation")
		var surfaces := 0
		var triangles := 0
		for part: MeshInstance3D in shelter.find_children("*", "MeshInstance3D", true, false):
			surfaces += part.mesh.get_surface_count()
			triangles += floori(part.mesh.get_faces().size() / 3.0)
			_expect(part.get_active_material(0) != null, "shelter surfaces have materials")
		_expect(surfaces > 0 and surfaces <= 8 and triangles > 0 and triangles <= 6000, "field kit stays within budget")
	var turf := builder.geometry.get_node("WetSportsField") as CSGBox3D
	_expect(turf.material is ShaderMaterial and turf.use_collision, "wet surface retains field collision")
	var impound := kit.get_node_or_null("OpeningBallImpound")
	_expect(impound != null, "a fresh spawn sees the theft")
	if impound != null:
		_expect(impound.find_children("*", "CollisionObject3D", true, false).is_empty(), "the theft cannot interrupt player movement")
		_expect(impound.get_node("GoldenBall").scene_file_path == builder.golden_ball.get_node("GoldenBall").scene_file_path, "the stolen and claimed ball share the hero model")
		var live := impound.get_node("BailiffSlipstream") as MeshInstance3D
		var preview := preload("res://scripts/level/blue_hour_ribbon.gd").new()
		host.add_child(preview)
		preview.step(Vector3.UP, 0.03)
		preview.step(Vector3.UP * 1.5, 0.03)
		var paint := preview.get_active_material(0)
		_expect(preview.mesh != live.mesh and live.mesh.get_surface_count() == 0, "preview has independent geometry")
		preview.free()
		impound._ribbon.step(Vector3.RIGHT, 0.03)
		_expect(paint != null and live.get_active_material(0) == paint, "live flight retains the prepared paint")
		var elapsed := 0.0
		var crossed := false
		var drone := impound.get_node("RetrievalDrone") as Node3D
		var stolen := impound.get_node("GoldenBall") as Node3D
		for pair in [impound._rotors, impound._jaws]:
			for pivot: Node3D in pair:
				_expect(pivot.get_child_count() > 0, "theft mechanism has a moving part")
		while is_instance_valid(impound) and elapsed < 6.0:
			await process_frame
			elapsed += maxf(host.get_process_delta_time(), 0.001)
			if is_instance_valid(stolen) and stolen.global_position.z < -17.4 and stolen.global_position.z > -23.8:
				crossed = true
				_expect(stolen.get_parent() == drone and stolen.global_position.y > 9.1, "gripped ball clears shutter and roof")
		_expect(crossed, "impound crosses the gable")
		_expect(not is_instance_valid(impound), "the theft removes its actors after the flyby")
	_expect(catches.size() == 1 and catches[0].is_equal_approx(Vector3(1.35, 0.57, 3.4)), "one spatial grab at the ball before lift")
	builder._shed_switch.interact(player)
	_expect(kit._shed_indicator.text == "INTAKE OPEN" and builder.interactables.get_node("TunnelGate").is_open, "the indicator follows the real shed shutter")
	for node in builder.interactables.get_children():
		if node is LevelSwitch and node.switch_id == &"walker_release":
			node.interact(player)
	_expect(kit._lab_indicator.text == "TRANSFER COMPLETE / BAY OPEN" and builder.interactables.get_node("ArenaGate").is_open, "the lab equipment acknowledges the released arena door")
	builder.lab_checkpoint.used = true
	builder._on_player_ready(player)
	_expect(not kit.has_node("OpeningBallImpound"), "lab Continue skips the opening theft")
	host.queue_free()
	await _await_cleanup_frames(8)

func _test_render_preview() -> void:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	root.add_child(viewport)
	var stage := Node3D.new()
	viewport.add_child(stage)
	var builder := SalmonCreekWorldBuilder.new()
	stage.add_child(builder)
	builder.build_render_preview(stage)
	_expect(not stage.find_children("*", "WorldEnvironment", true, false).is_empty(), "preview renders the real mission environment")
	_expect(stage.find_children("*", "CollisionObject3D", true, false).is_empty(), "preview contains no actors or pickups")
	for solid: CSGBox3D in stage.find_children("*", "CSGBox3D", true, false):
		_expect(not solid.use_collision, "preview geometry has no gameplay physics")
	_expect(stage.find_children("*", "NavigationRegion3D", true, false).is_empty(), "preview owns no navigation")
	viewport.queue_free()
	await _await_cleanup_frames(4)


func _test_parked_launch() -> void:
	var packed := load("res://scenes/levels/episode_1_level_1.tscn") as PackedScene
	var staged := packed.instantiate() as EpisodeOneLevel
	var game_state := root.get_node("GameState")
	var pressure := root.get_node("CombatPressure")
	var start_phase: int = game_state.phase
	var start_budget: int = pressure.maximum_attackers
	var start_stats: Dictionary = game_state.run_stats.duplicate(true)
	var menu := Control.new()
	root.add_child(menu)
	current_scene = menu
	staged.stage_launch()
	root.add_child(staged)
	await _await_cleanup_frames(4)
	var geometry := staged.get_node("Geometry")
	var field := geometry.get_node("WetSportsField") as CSGBox3D
	_expect(current_scene == menu and staged.player == null, "staging keeps the menu active and owns no player")
	_expect(not staged.has_node("Interactables") and staged._opening_grace_timer == null, "staging creates no progression objects or timers")
	_expect(staged._active_run_seconds == 0.0 and game_state.phase == start_phase and game_state.run_stats == start_stats, "staging cannot advance a run or its clock")
	_expect(pressure.maximum_attackers == start_budget, "staging cannot change difficulty pressure")
	_expect(field.collision_layer == 0 and field.collision_mask == 0, "parked route collision stays inert")

	var router := root.get_node("SceneRouter")
	router._activate_staged_scene(staged, staged.scene_file_path)
	_expect(current_scene == staged and not is_instance_valid(menu), "router adopts the exact mission and frees the previous menu")
	_expect(staged.get_node("Geometry") == geometry and field.use_collision and field.collision_layer != 0, "activation retains the visual RIDs and enables route collision")
	_expect(staged.player is CobiePlayer and staged._opening_grace_timer.time_left > 0.0, "activation starts real player and encounter state")
	_expect(staged._active_run_seconds == 0.0, "play time begins with active gameplay")
	var warnings := staged.find_children("WingLenses", "MeshInstance3D", true, false)
	_expect(warnings.size() == 2, "both field drones have warning lenses")
	if warnings.size() == 2:
		_expect(warnings[0].mesh == warnings[1].mesh, "two drones share one static warning mesh")
		for lenses: MeshInstance3D in warnings:
			var lamp := lenses.get_parent() as MeshInstance3D
			_expect(lamp.name == "Telegraph" and not lenses.is_visible_in_tree(), "warning is dark during grace")
			lamp.show()
			_expect(lenses.is_visible_in_tree(), "the existing warning controls both tips")
			lamp.hide()
	var weapon := staged.player.weapons[staged.player.current_weapon_index] as WeaponBase
	var opening_ammo := weapon.ammo
	var first_fire := InputEventAction.new()
	first_fire.action = &"fire_primary"
	first_fire.pressed = true
	staged.player._unhandled_input(first_fire)
	_expect(weapon.ammo == opening_ammo - 1, "the selected weapon accepts one real trigger action on the first playable frame")
	current_scene = null
	staged.queue_free()
	await _await_cleanup_frames(4)
