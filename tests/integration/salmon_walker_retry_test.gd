extends SceneTree
## Runs the actual Walker, collapse timer, HUD, Pause Restart, Death Retry and claim.

const MISSION := preload("res://scenes/levels/episode_1_level_1.tscn")
const DEFEAT_TEXT := "DEFEAT THE ANIMAL CONTROL WALKER"
const FETCH_TEXT := "RECOVER THE GOLDEN TENNIS BALL"
var failures: Array[String] = []
var objectives: Array[String] = []
var completions: Array[Dictionary] = []
var ended_runs: Array[Dictionary] = []
var iris_cues: Array[Vector3] = []
var campaign_writes: Array[StringName] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var save_root := OS.get_environment("COBIE_TEST_SAVE_ROOT")
	if save_root.is_empty():
		push_error("Salmon Walker test requires an isolated save root.")
		quit(1)
		return
	var game_state := root.get_node("GameState")
	var save_manager := root.get_node("SaveManager")
	game_state.begin_run(&"episode_1_vancouver_waterfront")
	game_state.run_stats.started_at_msec = Time.get_ticks_msec() - 1000
	var fallback: Dictionary = game_state.finish_run()
	_expect(int(fallback.duration_msec) >= 1000 and fallback.duration_msec == fallback.finished_at_msec - fallback.started_at_msec, "Missions without an explicit clock retain elapsed wall time")
	game_state.run_ended.connect(func(summary: Dictionary) -> void: ended_runs.append(summary))
	save_manager.save_completed.connect(func(slot: StringName) -> void:
		if slot == CampaignProgressRuntime.SLOT:
			campaign_writes.append(slot)
	)
	var level := MISSION.instantiate() as EpisodeOneLevel
	level.objective_changed.connect(func(title: String) -> void: objectives.append(title))
	level.level_completed.connect(func(summary: Dictionary) -> void: completions.append(summary))
	root.add_child(level)
	current_scene = level
	var iris := level.find_child("RecoveryIris", true, false) as SalmonRecoveryIris
	if iris == null:
		_expect(false, "The arena contains the recovery mechanism")
		await _finish(level)
		return
	_expect(iris._leaves.size() == 3 and not iris.is_open, "Three separate authored iris blades start closed")
	_expect(iris.find_children("*", "CollisionObject3D", true, false).is_empty(), "The flush iris preserves arena collision")
	level._world_builder.facility_sound.connect(func(id: StringName, at: Vector3) -> void:
		if id == &"salmon_recovery_iris":
			iris_cues.append(at)
	)
	var settings := root.get_node("SettingsManager")
	settings.set_value(&"accessibility", &"reduced_motion", false, false)
	var player := level.player as CobiePlayer
	_stage(player, Vector3(0, 0.12, -87.0))
	await _frames(32)
	var checkpoint: Dictionary = save_manager.load_slot(&"checkpoint")
	_expect(checkpoint.get("checkpoint_id") == "lab_entry", "Fixture earned the real lab checkpoint")
	for node in level._interactables.get_children():
		if node is LevelSwitch and node.switch_id == &"walker_release":
			node.interact(player)
	_stage(player, Vector3(0, 0.12, -129.0))
	await _frames(22)
	var walker := level._walker as AnimalControlWalker
	if walker == null:
		_expect(false, "Fixture activated the real Walker encounter")
		await _finish(level)
		return
	_expect(_objective_is(level, DEFEAT_TEXT), "Release displays the defeat objective")
	var first_id := walker.get_instance_id()
	_defeat(walker)
	_expect(iris.is_open and iris._travel != null, "The actual Walker defeat starts mechanical travel")
	_expect(iris_cues == [level._golden_ball.global_position], "The release cue plays once at the recovery site")
	var canceled_timer := level._boss_runtime._reward_timer
	_expect(is_instance_valid(canceled_timer) and not canceled_timer.is_stopped(), "First defeat starts the collapse reward timer")
	_expect(not level._golden_ball.enabled and _objective_is(level, DEFEAT_TEXT), "Pending reward keeps the defeat objective")
	var pause_menu := level._mission_presentation.get_pause_menu()
	var before_pause := int(level.get_level_summary().completion_time_msec)
	pause_menu.open()
	_expect(paused, "The production pause menu pauses the game")
	await create_timer(0.25).timeout
	_expect(int(level.get_level_summary().completion_time_msec) == before_pause, "Paused time does not count toward mission completion")
	(pause_menu.get_node("%RestartButton") as Button).pressed.emit()
	_expect(not paused and not pause_menu.visible, "Pause Restart resumes and closes the menu")
	_expect(is_instance_valid(canceled_timer) and canceled_timer.is_stopped(), "Pause Restart immediately stops the old timer")
	walker = level._walker as AnimalControlWalker
	_expect_retry_state(level, walker, first_id, "Pause Restart")
	_expect(not iris.is_open and iris._travel == null, "Restart immediately stops a pending release")
	for blade in iris._leaves:
		_expect(blade.position.is_zero_approx(), "Restart reseats each blade")
	await create_timer(3.2).timeout
	_expect(not is_instance_valid(canceled_timer) and not level._golden_ball.enabled, "Canceled collapse cannot reveal a stale reward")
	_expect(save_manager.load_slot(&"checkpoint") == checkpoint, "Pause Restart preserves the on-disk checkpoint")
	if not is_instance_valid(walker):
		await _finish(level)
		return
	var second_id := walker.get_instance_id()
	settings.set_value(&"accessibility", &"reduced_motion", true, false)
	_defeat(walker)
	await create_timer(3.2).timeout
	_expect(iris.is_open and iris._travel == null and iris_cues.size() == 2, "Reduced motion reveals the mechanism once without a tween")
	for blade in iris._leaves:
		_expect(blade.position.length() >= 0.65, "Each blade reaches its open endpoint")
	_expect(level._golden_ball.enabled and _objective_is(level, FETCH_TEXT), "A replacement defeat reveals the ball and fetch objective")
	_expect(not level.completion_started, "A visible reward alone never commits the campaign")
	player.health_armor.invulnerable_remaining = 0.0
	player.apply_damage(1000000.0)
	var death_menu := level._mission_presentation.get_death_screen()
	_expect(death_menu.visible and player.is_dead and game_state.phase == game_state.Phase.GAME_OVER, "Production death shows Retry")
	(death_menu.get_node("%RetryButton") as Button).pressed.emit()
	walker = level._walker as AnimalControlWalker
	_expect_retry_state(level, walker, second_id, "Death Retry")
	_expect(not death_menu.visible and not player.is_dead and game_state.phase == game_state.Phase.PLAYING, "Death Retry returns to gameplay")
	_expect(save_manager.load_slot(&"checkpoint") == checkpoint, "Death Retry preserves the on-disk checkpoint")
	_expect(campaign_writes.is_empty(), "Neither unclaimed defeat writes campaign progress")
	if not is_instance_valid(walker):
		await _finish(level)
		return

	_defeat(walker)
	await create_timer(3.2).timeout
	_expect(level._golden_ball.enabled and _objective_is(level, FETCH_TEXT), "Fetch objective can activate again following two retries")
	var blocker := "%s/%s.json.tmp" % [save_root, CampaignProgressRuntime.SLOT]
	_expect(DirAccess.make_dir_absolute(blocker) == OK, "Test can fail the transactional campaign write")
	level._golden_ball.interact(player)
	_expect(not level.completion_started and level._golden_ball.enabled, "Failed save reopens the same Golden Ball")
	_expect(not level._objective_tracker.completed.has(&"fetch_ball") and _objective_is(level, FETCH_TEXT), "Failed save leaves the fetch objective active")
	_expect(save_manager.load_slot(&"checkpoint") == checkpoint and campaign_writes.is_empty(), "Failed claim preserves the checkpoint and writes no campaign result")
	_expect(DirAccess.remove_absolute(blocker) == OK, "Test restores normal campaign writes")
	var failed_claim_time := int(level.get_level_summary().completion_time_msec)
	await create_timer(0.12).timeout
	var claim_time := int(level.get_level_summary().completion_time_msec)
	_expect(claim_time > failed_claim_time, "The run clock continues after an unsuccessful claim")
	level._golden_ball.interact(player)
	_expect(level.completion_started and level._golden_ball.claimed_once and level._objective_tracker.completed.has(&"fetch_ball"), "Successful claim completes reward and objective")
	_expect(save_manager.load_slot(&"checkpoint").is_empty(), "Successful claim removes the old checkpoint")
	var campaign: Dictionary = save_manager.load_slot(CampaignProgressRuntime.SLOT)
	var persisted_record: Dictionary = campaign.get("mission_records", {}).get("episode_1_level_1", {})
	var persisted_time := int(persisted_record.get("best_time_msec", -1))
	_expect(persisted_time == claim_time, "Personal best freezes at the successful claim")
	level._golden_ball.interact(player)
	level.restart_from_checkpoint()
	_expect(level._golden_ball.claimed_once and not level._boss_runtime.has_active_walker(), "Committed victory rejects further claims and restart")
	await create_timer(3.7).timeout
	_expect(completions.size() == 1 and campaign_writes.size() == 1, "Claim commits one campaign result and emits one completion")
	_expect(completions.size() == 1 and int(completions[0].completion_time_msec) == claim_time, "Celebration delay does not change the completion report")
	_expect(ended_runs.size() == 1 and int(ended_runs[0].duration_msec) == claim_time, "Victory screen receives the same duration as the personal best")
	var victory := level._mission_presentation.get_victory_screen()
	var seconds := floori(float(claim_time) / 1000.0)
	var display_time := "%02d:%02d" % [floori(float(seconds) / 60.0), seconds % 60]
	_expect(victory.visible and (victory.get_node("%TimeValue") as Label).text == display_time, "Victory screen displays the frozen run time")
	_expect((victory.get_node("%RankLabel") as Label).text.begins_with("%s // " % persisted_record.get("rank", "UNKNOWN")), "Victory rank agrees with the campaign record")
	print("SALMON RESULTS | claim time=%s | persisted=%s | displayed=%s" % [claim_time, persisted_time, display_time])
	print("SALMON WALKER RETRY | HUD objectives=%s | campaign writes=%s | completions=%s" % [objectives, campaign_writes.size(), completions.size()])
	await _finish(level)


func _expect_retry_state(level: EpisodeOneLevel, walker: AnimalControlWalker, old_id: int, label: String) -> void:
	_expect(is_instance_valid(walker) and walker.get_instance_id() != old_id and not walker.is_dead and is_equal_approx(walker.health_fraction(), 1.0), label + " replaces Walker at full health")
	_expect(not level._golden_ball.enabled and not level._golden_ball.claimed_once, label + " seals the reward")
	for id in [&"defeat_walker", &"fetch_ball"]:
		_expect(not level._objective_tracker.completed.has(id) and not level._objective_tracker.progress.has(id), label + " clears both finale objective states")
	_expect(level._objective_tracker.completed.has(&"release_walker"), label + " preserves the lab release")
	_expect(level._boss_runtime.phase_rewards.is_empty() and level._boss_runtime.phase_pickups.is_empty(), label + " clears the old attempt's recovery drops")
	_expect(_objective_is(level, DEFEAT_TEXT), label + " displays the renewed defeat objective")


func _objective_is(level: EpisodeOneLevel, title: String) -> bool:
	var label := level._mission_presentation.get_hud().get_node("%ObjectiveLabel") as Label
	return label.visible and label.text == title and not objectives.is_empty() and objectives.back() == title


func _defeat(walker: AnimalControlWalker) -> void:
	# Stage the defeated encounter. Live counterplay has its own sustained-fire test.
	walker.target = null
	for hit in 5:
		if not walker.is_dead:
			walker.apply_damage(1000000.0)
	_expect(walker.is_dead, "Staged damage defeats the production Walker")


func _stage(player: CobiePlayer, point: Vector3) -> void:
	player.global_position = point
	player.velocity = Vector3.ZERO
	player.health_armor.invulnerable_remaining = 30.0
	player.reset_physics_interpolation()


func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)


func _frames(count: int) -> void:
	for tick in count:
		await physics_frame
		await process_frame


func _finish(level: EpisodeOneLevel) -> void:
	level.queue_free()
	await _frames(12)
	for failure in failures:
		push_error(failure)
	print("SALMON WALKER RETRY: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)
