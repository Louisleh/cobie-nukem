extends SceneTree
## Disk-backed checkpoint and two reconstructed missions, one with a known
## active clock and one from an older checkpoint without elapsed time.

const MISSION := preload("res://scenes/levels/episode_1_level_1.tscn")
const VICTORY := preload("res://scenes/ui/victory_screen.tscn")
const CAMPAIGN_PROFILES := preload("res://resources/campaign/episode_one_progression.tres")
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		push_error("Salmon checkpoint clock test needs an isolated save root.")
		quit(1)
		return
	var save_manager := root.get_node("SaveManager")
	var game_state := root.get_node("GameState")
	var fresh := _load_mission()
	await create_timer(0.22).timeout
	var player := fresh.player as CobiePlayer
	player.global_position = Vector3(0, 0.12, -87)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	# Allow the production lab Area to write the checkpoint.
	await create_timer(0.22).timeout
	var checkpoint: Dictionary = save_manager.load_slot(&"checkpoint")
	var actual_saved_time := int(checkpoint.get("active_time_msec", -1))
	_expect(checkpoint.get("checkpoint_id") == "lab_entry" and actual_saved_time >= 190, "The real lab checkpoint writes active elapsed time")
	fresh.queue_free()
	await process_frame
	await process_frame

	# Amplify the time prefix to ensure a reset-to-zero cannot pass.
	const PREFIX_MSEC := 62000
	checkpoint.active_time_msec = PREFIX_MSEC
	_expect(save_manager.save_slot(&"checkpoint", checkpoint) == OK, "Known-time checkpoint writes to the production slot")
	game_state.begin_boot()
	game_state.continue_requested = true
	var continued := _load_mission()
	_expect(int(continued.get_level_summary().completion_time_msec) == PREFIX_MSEC, "Continue restores the saved active time before gameplay")
	await create_timer(0.28).timeout
	_expect(int(continued.get_level_summary().completion_time_msec) > PREFIX_MSEC + 220, "Resumed gameplay adds to the saved prefix")
	var timed_claim := await _complete(continued)
	var timed_record := _campaign_record(save_manager)
	var best := int(timed_record.get("best_time_msec", -1))
	_expect(best >= PREFIX_MSEC and best == int(timed_claim.completion_time_msec), "Continued personal best includes both recorded segments")
	# The player can still collect balls during the Golden Ball celebration.
	var won: Dictionary = save_manager.load_slot(CampaignProgressRuntime.SLOT)
	var extra := continued.get_node_or_null("MissionCollectibles/MiniBall_walker_03") as MiniBallCollectible
	_expect(extra != null, "An unclaimed ball remains near the prize")
	if extra != null:
		extra.body_entered.emit(continued.player)
		var updated: Dictionary = save_manager.load_slot(CampaignProgressRuntime.SLOT)
		_expect("walker_03" in updated.get("mission_collectibles", {}).get("episode_1_level_1", []), "Celebration pickup persists")
		for key: String in ["mission_records", "unlocked_missions", "completed_missions", "wallet", "completed_challenges"]:
			_expect(won.get(key) == updated.get(key), "Celebration pickup preserves " + key)
	continued.queue_free()
	await process_frame
	await process_frame

	checkpoint.erase("active_time_msec")
	_expect(save_manager.save_slot(&"checkpoint", checkpoint) == OK, "Legacy checkpoint without a time field remains writable")
	game_state.begin_boot()
	game_state.continue_requested = true
	var untimed := _load_mission()
	var legacy := await _complete(untimed)
	var untimed_record := _campaign_record(save_manager)
	_expect(not bool(legacy.get("time_recorded", true)), "Legacy Continue flags an unknown total")
	_expect(int(untimed_record.get("best_time_msec", -1)) == best, "Untimed legacy completion cannot overwrite a genuine personal best")
	_expect(int(untimed_record.get("completion_count", 0)) == 2, "Legacy completion remains durable")
	var canonical := RunResultCalculator.calculate(legacy, CAMPAIGN_PROFILES.profile_for(&"episode_1_level_1"))
	_expect(not bool(canonical.medals.par_time), "An unknown total cannot earn the par medal")
	_test_challenges(canonical)
	var victory := VICTORY.instantiate() as VictoryScreen
	untimed.add_child(victory)
	victory.show_summary(legacy)
	_expect((victory.get_node("%TimeValue") as Label).text == "UNRECORDED", "Victory identifies missing prior time")
	var malformed := checkpoint.duplicate(true)
	for value: Variant in [-1, 3.75, 1.0e100, "62"]:
		malformed.active_time_msec = value
		_expect(not CheckpointPayload.sanitize(malformed).has("active_time_msec"), "Invalid time %s is treated as unknown" % value)
	print("SALMON CHECKPOINT CLOCK | saved=%s | resumed claim=%s | legacy result=%s | completion count=%s" % [actual_saved_time, best, canonical.time_recorded, untimed_record.get("completion_count")])
	untimed.queue_free()
	await create_timer(0.4).timeout
	for failure in failures:
		push_error(failure)
	print("SALMON CHECKPOINT CLOCK: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)


func _load_mission() -> EpisodeOneLevel:
	var level := MISSION.instantiate() as EpisodeOneLevel
	level.setup_presentation = false
	root.add_child(level)
	current_scene = level
	var player := level.player as CobiePlayer
	player.health_armor.invulnerable_remaining = 12.0
	return level


func _complete(level: EpisodeOneLevel) -> Dictionary:
	for node in level._interactables.get_children():
		if node is LevelSwitch and node.switch_id == &"walker_release":
			node.interact(level.player)
	level._enter_zone(&"walker_arena", "ANIMAL CONTROL WALKER", level.player)
	var walker := level._walker as AnimalControlWalker
	if walker == null:
		_expect(false, "The real encounter deploys a Walker")
		return level.get_level_summary()
	# Stage the defeated encounter. Live counterplay has its own sustained-fire test.
	walker.target = null
	for hit in 5:
		if not walker.is_dead:
			walker.apply_damage(1000000.0)
	await create_timer(3.1).timeout
	_expect(level._golden_ball.enabled, "The defeated Walker yields the real reward")
	level._golden_ball.interact(level.player)
	_expect(level.completion_started, "The actual claim commits the campaign")
	return level.get_level_summary()


func _campaign_record(save_manager: Node) -> Dictionary:
	var campaign: Dictionary = save_manager.load_slot(CampaignProgressRuntime.SLOT)
	return campaign.get("mission_records", {}).get("episode_1_level_1", {})


func _test_challenges(result: Dictionary) -> void:
	var timed := ProgressionChallengeDefinition.new()
	timed.id = &"timed_test"
	timed.requirements = {"max_time_msec": 500000}
	var untimed := ProgressionChallengeDefinition.new()
	untimed.id = &"untimed_test"
	untimed.requirements = {"max_deaths": 0}
	var matched := ProgressionChallengeEvaluator.newly_completed(result, [timed, untimed], [])
	_expect(matched == [untimed], "Legacy completion can earn untimed challenges only")


func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
