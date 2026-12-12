extends SceneTree

const LevelScene := preload("res://scenes/levels/episode_1_level_1.tscn")
const Pacing := preload("res://resources/encounters/salmon_walker_pacing.tres")
const WalkerProfile := preload("res://resources/enemies/walker_combat_profile.tres")

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_authored_pacing_contract()
	await _test_complete_route_spawns_every_wave()
	await _test_checkpoint_reset_cancels_pending_reinforcement()
	await _test_walker_phase_ordering_guardrail()
	await _test_walker_pressure_phases_summons_and_recovery()
	if failures.is_empty():
		print("SALMON CREEK ENCOUNTER PACING: PASS")
		quit(0)
	else:
		for failure in failures:
			push_error("ENCOUNTER PACING: " + failure)
		quit(1)


func _test_authored_pacing_contract() -> void:
	var manifest := load("res://resources/content/salmon_creek_manifest.tres") as ContentManifest
	_expect(manifest != null, "Salmon Creek manifest loads")
	if manifest == null:
		return
	var profile := WalkerProfile
	_expect(profile != null, "Walker combat profile resource loads")
	var profile_errors: PackedStringArray = profile.validate()
	for error in profile_errors:
		_expect(false, "Walker profile validates: %s" % error)
	_expect(profile.phase_transition_fractions.size() == profile.phase_ids.size() - 2, "Walker profile has one threshold per authored phase transition before zero-health defeat")
	for i in range(profile.phase_transition_fractions.size()):
		_expect(profile.phase_transition_fractions[i] > 0.0, "Walker phase boundary %d keeps positive health fraction" % i)
		_expect(profile.phase_transition_fractions[i] < 1.0, "Walker phase boundary %d stays under full health" % i)
		_expect(profile.phase_ids.size() == 5, "Walker profile includes 5 authored phases")
		if i > 0:
			_expect(profile.phase_transition_fractions[i] < profile.phase_transition_fractions[i - 1], "Walker phase boundaries remain ordered")
	_expect(profile.phase_attack_ranges.size() == profile.phase_ids.size(), "Walker profile includes per-phase authored attack range")
	_expect(profile.phase_attack_cooldowns.size() == profile.phase_ids.size(), "Walker profile includes per-phase authored cooldown")
	_expect(profile.phase_telegraph_seconds.size() == profile.phase_ids.size(), "Walker profile includes per-phase authored telegraph window")
	_expect(profile.phase_projectile_speeds.size() == profile.phase_ids.size(), "Walker profile includes per-phase authored projectile speed")
	_expect(profile.max_live_summons >= 1, "Walker summon cap is authored as positive")
	var expected_waves := {
		&"forbidden_field": 1,
		&"equipment_shed": 2,
		&"maintenance_tunnels": 2,
		&"compliance_lab": 2,
		&"walker_arena": 1,
	}
	var previous_intensity := -1.0
	var total_authored := 0
	for definition in manifest.encounters:
		_expect(definition.schema_version == 2, "%s uses encounter schema v2" % definition.id)
		_expect(definition.spawns.is_empty(), "%s has no duplicate legacy spawn table" % definition.id)
		_expect(definition.waves.size() == expected_waves.get(definition.zone_id, 0), "%s has its intended wave count" % definition.id)
		_expect(definition.validate().is_empty(), "%s passes typed encounter validation" % definition.id)
		_expect(definition.music_intensity > previous_intensity, "%s raises route music intensity" % definition.id)
		previous_intensity = definition.music_intensity
		for wave in definition.waves:
			total_authored += (wave.get("spawns", []) as Array).size()
	_expect(total_authored == 17, "The complete authored route contains 17 required actors")
	var opening := manifest.encounters[0] as EncounterDefinition
	_expect(opening.opening_grace_seconds == 12.0, "Opening retains the family-safe 12-second grace window")
	_expect(opening.maximum_simultaneous_attackers == 1, "Opening limits simultaneous pressure to one attacker")
	_expect(Pacing.validate().is_empty(), "Walker phase pacing resource validates")
	_expect(WalkerProfile.summon_attack_interval == 3, "Walker combat profile authors a reinforcement every third cannon attack")


func _test_complete_route_spawns_every_wave() -> void:
	var level := _make_level()
	await process_frame
	var expected_first_wave := {
		&"forbidden_field": 3,
		&"equipment_shed": 2,
		&"maintenance_tunnels": 3,
		&"compliance_lab": 3,
	}
	var expected_reinforcement := {
		&"equipment_shed": 1,
		&"maintenance_tunnels": 2,
		&"compliance_lab": 2,
	}
	for zone_id: StringName in expected_first_wave:
		if zone_id != &"forbidden_field":
			level._enter_zone(zone_id, String(zone_id), null)
		var definition := level._encounter_runner.definitions[zone_id] as EncounterDefinition
		var pressure := root.get_node_or_null("CombatPressure")
		if pressure != null:
			_expect(pressure.maximum_attackers == mini(level._baseline_attack_budget, definition.maximum_simultaneous_attackers), "%s consumes its authored attack-token budget" % zone_id)
		var first_actors := _active_actors(level, zone_id)
		_expect(first_actors.size() == expected_first_wave[zone_id], "%s starts with its intended role composition" % zone_id)
		_defeat(first_actors)
		if expected_reinforcement.has(zone_id):
			await create_timer(1.05).timeout
			var reinforcement := _active_actors(level, zone_id)
			_expect(reinforcement.size() == expected_reinforcement[zone_id], "%s reinforcement appears after the authored delay" % zone_id)
			_expect(int(level._encounter_runner.active.get(zone_id, {}).get("wave", -1)) == 1, "%s advances to wave two" % zone_id)
			_defeat(reinforcement)
		_expect(level._encounter_runner.completed.has(zone_id), "%s completes only after every required wave" % zone_id)
	_expect(level.enemies_total == 16, "Normal pre-boss route spawns all 16 regular/elite actors")
	level.free()
	await process_frame


func _test_checkpoint_reset_cancels_pending_reinforcement() -> void:
	var level := _make_level()
	await process_frame
	level._enter_zone(&"maintenance_tunnels", "MAINTENANCE TUNNELS", null)
	_defeat(_active_actors(level, &"maintenance_tunnels"))
	level._last_combat_zone = &"maintenance_tunnels"
	level._reset_active_encounter_for_checkpoint()
	await create_timer(0.7).timeout
	var reset_wave := _active_actors(level, &"maintenance_tunnels")
	_expect(reset_wave.size() == 3, "Checkpoint reset restores exactly the tunnel opening wave")
	_expect(int(level._encounter_runner.active.get(&"maintenance_tunnels", {}).get("wave", -1)) == 0, "Cancelled reinforcement timer cannot advance the reset encounter")
	level.enemies_defeated = level.enemies_total
	_defeat(reset_wave)
	_expect(level.enemies_defeated == level.enemies_total, "Replayed checkpoint kills cannot exceed the authored enemy total")
	await create_timer(0.65).timeout
	_expect(_active_actors(level, &"maintenance_tunnels").size() == 2, "A fresh clear schedules exactly one fresh tunnel reinforcement")
	level.free()
	await process_frame


func _test_walker_pressure_phases_summons_and_recovery() -> void:
	var level := _make_level()
	var target := CharacterBody3D.new()
	target.name = "WalkerPressureTarget"
	level.add_child(target)
	target.global_position = Vector3(0.0, 0.0, -130.0)
	level.player = target
	await process_frame
	level._enter_zone(&"walker_arena", "ANIMAL CONTROL WALKER", target)
	var walker := level._walker as AnimalControlWalker
	_expect(walker != null, "Walker encounter spawns its boss")
	if walker == null:
		level.free()
		await process_frame
		return
	var profile := walker.combat_profile as WalkerCombatProfile
	_expect(profile != null, "Walker combat profile is attached")
	if profile == null:
		level.free()
		await process_frame
		return
	var profile_errors: PackedStringArray = profile.validate()
	for error in profile_errors:
		_expect(false, "Walker profile validates in runtime: %s" % error)
	var initial_distance := walker.global_position.distance_to(target.global_position)
	var health_events: Array[float] = []
	level.boss_state_changed.connect(func(_state: StringName, fraction: float) -> void: health_events.append(fraction))
	var minimum_distance := initial_distance
	for frame in 360:
		await physics_frame
		minimum_distance = minf(minimum_distance, walker.global_position.distance_to(target.global_position))
	var settled_distance := walker.global_position.distance_to(target.global_position)
	print("WALKER PRESSURE EVIDENCE: initial=%.3f minimum=%.3f settled=%.3f state=%s cooldown=%.3f attack_range=%.3f authored=%s" % [initial_distance, minimum_distance, settled_distance, walker.state, walker._cooldown, walker.definition.attack_range, Pacing.pressure_distance])
	_expect(initial_distance > Pacing.pressure_distance.y, "Walker begins outside its pressure band")
	_expect(walker.summon_attack_interval == profile.summon_attack_interval, "Walker consumes the authored summon cadence")
	_expect(walker.definition.attack_range == profile.phase_attack_ranges[AnimalControlWalker.BossPhase.CANNONS], "Walker starts on authored attack range")
	_expect(walker.definition.attack_cooldown == profile.phase_attack_cooldowns[AnimalControlWalker.BossPhase.CANNONS], "Walker starts on authored attack cooldown")
	_expect(minimum_distance <= Pacing.pressure_distance.y, "Walker actively closes into the authored pressure band")
	_expect(settled_distance >= Pacing.pressure_distance.x and settled_distance <= Pacing.pressure_distance.y, "Walker settles at a readable pressure distance")

	var narrative: Array[String] = []
	var phase_ids: Array[StringName] = []
	level.narrative_message.connect(func(text: String, _duration: float) -> void: narrative.append(text))
	level.boss_state_changed.connect(func(id: StringName, _fraction: float) -> void:
		if phase_ids.is_empty() or phase_ids[-1] != id: phase_ids.append(id)
	)
	var pickups_before := _count_pickups(level)
	walker.apply_damage(50.0)
	await process_frame
	_expect(not health_events.is_empty() and is_equal_approx(health_events[-1], walker.health_fraction()), "Walker HUD updates on ordinary damage, not only phase thresholds")
	phase_ids.clear()
	walker.apply_damage(400.0)
	_expect(phase_ids == [&"exposed_core"], "First threshold communicates the exposed-core phase")
	_expect(_count_pickups(level) == pickups_before + 1, "Exposed core deploys one authored health recovery")
	walker.apply_damage(300.0)
	await _wait_for_walker_phase(walker, AnimalControlWalker.BossPhase.CHARGE)
	_expect(phase_ids == [&"exposed_core", &"charge"], "Second threshold communicates the charge phase")
	_expect(_count_pickups(level) == pickups_before + 2, "Charge phase deploys one authored ammunition recovery")
	walker.apply_damage(300.0)
	await _wait_for_walker_phase(walker, AnimalControlWalker.BossPhase.FINAL_VULNERABILITY)
	_expect(phase_ids == [&"exposed_core", &"charge", &"final_vulnerability"], "Final threshold communicates the exposed finishing core")
	_expect(narrative.any(func(text: String) -> bool: return "EXPOSED CORE" in text), "Weak-point phase has an explicit player cue")
	_expect(not level._golden_ball.enabled and not level._golden_ball.visible, "Golden Ball stays contained throughout live boss phases")

	# Recreate the cannon phase for an isolated public-behavior summon cadence check.
	walker.boss_phase = AnimalControlWalker.BossPhase.CANNONS
	current_scene = level
	var summons_before := get_nodes_in_group(&"boss_summons").size()
	var summon_interval := maxi(1, profile.summon_attack_interval)
	var summon_cap := maxi(1, profile.max_live_summons)
	for attack in summon_interval:
		walker._perform_attack()
		walker.attack_fired.emit(&"walker_cannons")
	_expect(get_nodes_in_group(&"boss_summons").size() == summons_before + 1, "Every %dth cannon attack creates one reinforcement drone" % summon_interval)
	for attack in summon_interval * summon_cap:
		walker._perform_attack()
		walker.attack_fired.emit(&"walker_cannons")
		_expect(get_nodes_in_group(&"boss_summons").size() <= summon_cap, "Summoned drones never exceed the authored live cap")
		await process_frame
	var running_summons := get_nodes_in_group(&"boss_summons")
	_expect(running_summons.size() == summon_cap, "Summon pool reaches the authored cap under pressure")
	if running_summons.size() > 0:
		running_summons[0].queue_free()
		await process_frame
		_expect(get_nodes_in_group(&"boss_summons").size() == summon_cap - 1, "Freed summon releases one slot")
		for replay in summon_interval:
			walker._perform_attack()
			walker.attack_fired.emit(&"walker_cannons")
		_expect(get_nodes_in_group(&"boss_summons").size() == summon_cap, "Summon slot recovers after cleanup")
	_expect(narrative.any(func(text: String) -> bool: return "REINFORCEMENT DEPLOYED" in text), "The summon cadence communicates the deployed pressure actor")

	level._last_combat_zone = &"walker_arena"
	level._reset_active_encounter_for_checkpoint()
	await process_frame
	_expect(level._walker != walker and is_instance_valid(level._walker), "Boss reset replaces the Walker with a clean instance")
	_expect(level._boss_runtime.phase_rewards.is_empty(), "Boss reset clears phase-reward cadence state")
	_expect(_count_pickups(level) == pickups_before, "Boss reset removes uncollected phase recovery without duplicating it")
	_expect(get_nodes_in_group(&"boss_summons").is_empty(), "Boss reset clears all summoned pressure actors")
	_expect(level.enemies_defeated <= level.enemies_total, "Checkpoint replay never reports more credited defeats than authored enemies")
	level.free()
	current_scene = null
	await process_frame


func _test_walker_phase_ordering_guardrail() -> void:
	var level := _make_level()
	var target := CharacterBody3D.new()
	target.name = "WalkerOrderingTarget"
	level.add_child(target)
	target.global_position = Vector3(0.0, 0.0, -130.0)
	level.player = target
	await process_frame
	level._enter_zone(&"walker_arena", "ANIMAL CONTROL WALKER", target)
	var walker := level._walker as AnimalControlWalker
	_expect(walker != null, "Walker ordering guardrail can instantiate the boss")
	if walker == null:
		level.free()
		await process_frame
		return
	var profile := walker.combat_profile as WalkerCombatProfile
	_expect(profile != null, "Walker ordering guardrail sees a profile")
	if profile == null:
		level.free()
		await process_frame
		return
	for error in profile.validate():
		_expect(false, "Walker ordering guardrail profile validates: %s" % error)
	var phase_events: Array[StringName] = []
	level.boss_state_changed.connect(func(id: StringName, _fraction: float) -> void:
		if phase_events.is_empty() or phase_events[-1] != id: phase_events.append(id)
	)
	walker.apply_damage(walker.health * 0.9)
	_expect(phase_events.size() == 1, "A single oversized hit advances at most one phase")
	_expect(phase_events == [&"exposed_core"], "A single oversized hit advances exactly one phase in order")
	_expect(is_equal_approx(walker.health_fraction(), profile.phase_transition_fractions[0]), "Oversized damage stops at the authored phase floor")
	_expect(not walker.is_dead, "Phase guardrail preserves intermediate telegraphs")
	walker.apply_damage(100000.0)
	await _wait_for_walker_phase(walker, AnimalControlWalker.BossPhase.CHARGE)
	walker.apply_damage(100000.0)
	await _wait_for_walker_phase(walker, AnimalControlWalker.BossPhase.FINAL_VULNERABILITY)
	_expect(phase_events == [&"exposed_core", &"charge", &"final_vulnerability"], "Oversized follow-up hits still traverse every authored phase in order")
	var defeated_events := [0]
	walker.walker_defeated.connect(func() -> void: defeated_events[0] += 1)
	walker.death_linger_seconds = 0.05
	_expect(not level._golden_ball.enabled, "Final reward is absent before the killing hit")
	walker.apply_damage(100000.0, target)
	_expect(walker.is_dead and is_zero_approx(walker.health) and walker.boss_phase == AnimalControlWalker.BossPhase.DEFEATED, "Weapon damage reaches zero and the explicit defeated phase")
	_expect(defeated_events[0] == 1, "Walker defeated event emits exactly once")
	_expect(not level._golden_ball.enabled, "Golden Ball cannot appear on the same frame as boss defeat")
	await create_timer(0.16).timeout
	_expect(level._golden_ball.enabled and level._golden_ball.visible, "Golden Ball appears only after the complete defeat linger")
	_expect(level._encounter_runner.completed.has(&"walker_arena"), "Zero-health defeat completes the authored boss encounter")
	level.free()
	await process_frame


func _make_level() -> EpisodeOneLevel:
	var level := LevelScene.instantiate() as EpisodeOneLevel
	level.spawn_player = false
	level.start_run_automatically = false
	level.setup_presentation = false
	root.add_child(level)
	return level


func _active_actors(level: EpisodeOneLevel, zone_id: StringName) -> Array:
	return level._encounter_runner.active.get(zone_id, {}).get("actors", []).duplicate()


func _defeat(actors: Array) -> void:
	for actor in actors:
		if is_instance_valid(actor) and actor.has_method("apply_damage"):
			actor.apply_damage(1000000.0)


func _count_pickups(level: EpisodeOneLevel) -> int:
	var count := 0
	for actor in level.get_node("Actors").get_children():
		if actor is CombatPickup:
			count += 1
	return count


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)


func _wait_for_walker_phase(walker: AnimalControlWalker, phase: AnimalControlWalker.BossPhase) -> void:
	var ticks := ceili((walker.combat_profile.phase_opening_timeout + 0.1) * Engine.physics_ticks_per_second)
	for _tick in ticks:
		if walker.boss_phase >= phase:
			break
		await physics_frame
