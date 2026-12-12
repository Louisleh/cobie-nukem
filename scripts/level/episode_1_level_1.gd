class_name EpisodeOneLevel
extends Node3D

signal level_ready(player: Node3D)
signal zone_entered(zone_id: StringName, title: String)
signal narrative_message(text: String, duration: float)
signal objective_changed(text: String)
signal secret_found(secret_id: StringName, title: String, found: int, total: int)
signal checkpoint_activated(checkpoint_id: StringName, respawn_position: Vector3)
signal checkpoint_save_failed(checkpoint_id: StringName, error: Error)
signal enemy_spawned(enemy: Node, zone_id: StringName)
signal enemy_defeated(enemy: Node, zone_id: StringName)
signal boss_state_changed(state: StringName, fraction: float)
signal boss_phase_caption(text: String, duration: float)
signal level_completed(summary: Dictionary)

const SalmonCreekWorldBuilderScene = preload("res://scripts/level/salmon_creek_world_builder.gd")
const SalmonCreekPacing = preload("res://resources/encounters/salmon_walker_pacing.tres")
const MissionInteractionRuntimeScript = preload("res://scripts/gameplay/mission_interaction_runtime.gd")
const CONTENT_REVISION := 1
const CHECKPOINT_POSITIONS: Dictionary = {
	&"start": Vector3(0, 1.1, 10),
	&"lab_entry": Vector3(0, 1.5, -87),
}
const ROUTE_PROGRESS := [
	[-22.0, &"equipment_shed", "EQUIPMENT SHED"],
	[-47.0, &"maintenance_tunnels", "MAINTENANCE TUNNELS"],
	[-87.0, &"compliance_lab", "ANIMAL COMPLIANCE LAB"],
	[-127.0, &"walker_arena", "ANIMAL CONTROL WALKER"],
]
const ZONE_AMBIENCE: Dictionary = {
	&"forbidden_field": &"salmon_ambience_exterior",
	&"equipment_shed": &"salmon_ambience_shed",
	&"maintenance_tunnels": &"salmon_ambience_tunnel",
	&"compliance_lab": &"salmon_ambience_lab",
	&"walker_arena": &"salmon_ambience_arena",
}
const OFF_LEASH_REINFORCEMENTS := {
	&"forbidden_field": {"scene": "res://scenes/enemies/squirrel_trooper.tscn", "position": Vector3(7, 0, -13)},
	&"equipment_shed": {"scene": "res://scenes/enemies/leash_enforcement_drone.tscn", "position": Vector3(4, 2, -42)},
	&"maintenance_tunnels": {"scene": "res://scenes/enemies/compliance_hound.tscn", "position": Vector3(-3, 0, -79)},
	&"compliance_lab": {"scene": "res://scenes/enemies/umbrella_shield_enforcer.tscn", "position": Vector3(5, 0, -119)},
}

@export var metadata: LevelMetadata = preload("res://resources/level/episode_1_level_1.tres")
@export var content_manifest: ContentManifest = preload("res://resources/content/salmon_creek_manifest.tres")
@export var encounter_pacing: SalmonCreekPacingProfile = SalmonCreekPacing
@export var spawn_player := true
@export var start_run_automatically := true
@export var setup_presentation := true

var player: Node3D
var current_zone: StringName = &""
var checkpoint_position := Vector3(0, 1.1, 10)
var secrets: Dictionary = {}
var spawned_zones: Dictionary = {}
var enemies_defeated := 0
var enemies_total := 0
var completion_started := false
var _completion_emitted := false
var _active_run_seconds := 0.0
var _run_time_recorded := true
var _committed_summary: Dictionary = {}
var _golden_ball: GoldenBallFinale
var _geometry: Node3D
var _actors: Node3D
var _interactables: Node3D
var _interaction_runtime: MissionInteractionRuntime
var _opening_enemies: Array[Node] = []
var _opening_encounter_active := false
var _objective_tracker: ObjectiveTracker
var _encounter_runner: EncounterRunner
var _last_combat_zone: StringName = &""
var _resetting_encounter := false
var _opening_grace_timer: Timer
var _completion_timer: Timer
var _route_recovery_timer: Timer
var _restored_checkpoint: Dictionary = {}
var _mission_runtime: MissionRuntime
var _mission_presentation: MissionPresentation
const Hands := preload("res://scripts/player/blue_hour_hands.gd")
var _paws: Hands
const Guide := preload("res://scripts/level/salmon_guide.gd")
var _guide: Guide
var _spawn_registry: MissionSpawnRegistry
var _navigation_region: NavigationRegion3D
var _world_builder: SalmonCreekWorldBuilder
var _boss_runtime: SalmonCreekBossRuntime
var _walker: Node:
	get: return _boss_runtime.walker if _boss_runtime != null else null
var _baseline_attack_budget := 3
var _collectible_runtime: MissionCollectibleRuntime
var _launch_staged := false


func stage_launch() -> void:
	assert(not is_inside_tree())
	_launch_staged = true
	process_mode = Node.PROCESS_MODE_DISABLED


func activate_staged_launch() -> void:
	assert(_launch_staged and is_inside_tree())
	_launch_staged = false
	process_mode = Node.PROCESS_MODE_INHERIT
	_start_level()


func _ready() -> void:
	if _launch_staged:
		_world_builder = SalmonCreekWorldBuilderScene.new()
		_world_builder.name = "SalmonCreekWorldBuilder"
		add_child(_world_builder)
		_world_builder.build_render_preview(self)
		_world_builder.prepare_parked_collision()
		return
	_start_level()


func _start_level() -> void:
	_apply_requested_checkpoint()
	_setup_gameplay_systems()
	_build_level()
	_setup_interaction_runtime()
	_world_builder.lab_checkpoint.used = _restored_lab_checkpoint()
	if spawn_player: _spawn_player()
	if setup_presentation: _setup_presentation()
	if start_run_automatically and get_node_or_null("/root/GameState"):
		var game_state := get_node("/root/GameState")
		game_state.begin_run(metadata.level_id)
		if not _restored_checkpoint.is_empty():
			game_state.run_stats["checkpoint_id"] = String(_restored_checkpoint.get("checkpoint_id", "start"))
			game_state.restore_progression_checkpoint(int(_restored_checkpoint.get("pending_compliance_tags", 0)), String(_restored_checkpoint.get("run_mode", "standard")))
	_setup_collectibles()
	narrative_message.emit("EPISODE 1, LEVEL 1: %s\n%s" % [metadata.title, metadata.subtitle], 4.0)
	level_ready.emit(player)
	var announced := _mission_runtime.announce_available_objectives()
	if announced.is_empty():
		objective_changed.emit(metadata.opening_objective)
	# Seed the loaded checkpoint's zone before fallback route recovery, which
	# otherwise reads the lab respawn point as the end of the tunnels.
	if _restored_lab_checkpoint():
		_enter_zone(&"compliance_lab", "ANIMAL COMPLIANCE LAB", player)
	else:
		_enter_zone(&"forbidden_field", "FORBIDDEN FIELD", player)



func loaded_encounter_resources() -> Array:
	return _spawn_registry.loaded_scenes() if _spawn_registry != null else []


func _restored_lab_checkpoint() -> bool:
	return StringName(_restored_checkpoint.get("checkpoint_id", "")) == &"lab_entry"


func _process(delta: float) -> void:
	# Inherited pause processing stops the run clock with gameplay.
	if not completion_started and (not player is CobiePlayer or not player.is_dead):
		_active_run_seconds += delta


func _setup_collectibles() -> void:
	_collectible_runtime = MissionCollectibleRuntime.new(); _collectible_runtime.name = "MissionCollectibles"; add_child(_collectible_runtime)
	if not _collectible_runtime.configure(preload("res://resources/progression/salmon_creek_mini_balls.tres"), get_node_or_null("/root/SaveManager")):
		push_warning("Salmon Creek Mini Ball runtime could not start")
		return
	_collectible_runtime.collectible_found.connect(func(_id: StringName, found: int, total: int) -> void: narrative_message.emit("MINI BALL FOUND // %d / %d" % [found, total], 1.6))
	_collectible_runtime.milestone_unlocked.connect(func(text: String) -> void: narrative_message.emit(text, 3.0))

func _setup_gameplay_systems() -> void:
	_spawn_registry = MissionSpawnRegistry.new()
	_spawn_registry.name = "MissionSpawnRegistry"
	add_child(_spawn_registry)
	_spawn_registry.prewarm_encounters(content_manifest.encounters)
	_spawn_registry.configure_staged_zone(&"forbidden_field")
	_spawn_registry.pickup_collected.connect(_on_spawn_registry_pickup_collected)
	spawned_zones = _spawn_registry.completed_zones
	_mission_runtime = MissionRuntime.new()
	_mission_runtime.name = "MissionRuntime"
	add_child(_mission_runtime)
	_mission_runtime.configure(content_manifest, _spawn_scene)
	_objective_tracker = _mission_runtime.objectives
	_encounter_runner = _mission_runtime.encounters
	if _off_leash_requested(): _apply_off_leash_encounters()
	_mission_runtime.objective_activated.connect(_on_mission_objective_activated)
	_mission_runtime.actor_spawned.connect(_on_encounter_actor_spawned)
	_mission_runtime.actor_defeated.connect(_on_mission_actor_defeated)
	_mission_runtime.encounter_completed.connect(_on_mission_encounter_completed)
	_mission_runtime.encounter_failed.connect(_on_mission_encounter_failed)
	var pressure := get_node_or_null("/root/CombatPressure")
	if pressure != null:
		_baseline_attack_budget = pressure.maximum_attackers
	_restore_mission_snapshot()
	# Level-owned timers die with the scene, so a pending opening-grace or
	# completion callback can never fire into a freed level, and restarting the
	# opening encounter replaces the pending grace window instead of stacking a
	# second, earlier activation.
	_opening_grace_timer = Timer.new()
	_opening_grace_timer.name = "OpeningGraceTimer"
	_opening_grace_timer.one_shot = true
	var opening_definition := _encounter_runner.definitions.get(&"forbidden_field") as EncounterDefinition
	_opening_grace_timer.wait_time = opening_definition.opening_grace_seconds if opening_definition != null else 12.0
	_opening_grace_timer.timeout.connect(_activate_opening_encounter)
	add_child(_opening_grace_timer)
	_completion_timer = Timer.new()
	_completion_timer.name = "CompletionTimer"
	_completion_timer.one_shot = true
	_completion_timer.wait_time = 3.5
	_completion_timer.timeout.connect(_finalize_level_completion)
	add_child(_completion_timer)
	_route_recovery_timer = Timer.new()
	_route_recovery_timer.name = "RouteRecoveryTimer"
	_route_recovery_timer.wait_time = 0.25
	_route_recovery_timer.timeout.connect(_check_route_recovery)
	add_child(_route_recovery_timer)
	_route_recovery_timer.start()

func _apply_requested_checkpoint() -> void:
	var game_state := get_node_or_null("/root/GameState")
	if game_state == null or not bool(game_state.get("continue_requested")):
		return
	var save_manager := get_node_or_null("/root/SaveManager")
	var saved := CheckpointPayload.sanitize(save_manager.load_slot(&"checkpoint")) if save_manager != null else {}
	if String(saved.get("level_id", "")) != String(metadata.level_id):
		game_state.continue_requested = false
		return
	_restored_checkpoint = saved
	_run_time_recorded = saved.has("active_time_msec")
	_active_run_seconds = float(saved.get("active_time_msec", 0)) / 1000.0
	var position_values: Array = saved.get("position", [])
	var checkpoint_id := StringName(saved.get("checkpoint_id", "start"))
	if int(saved.get("content_revision", 0)) == CONTENT_REVISION and position_values.size() == 3:
		checkpoint_position = Vector3(float(position_values[0]), float(position_values[1]), float(position_values[2]))
	elif CHECKPOINT_POSITIONS.has(checkpoint_id):
		# Old Salmon Creek checkpoints predate content revisions. Remap them to
		# authored anchors instead of trusting obsolete world coordinates.
		checkpoint_position = CHECKPOINT_POSITIONS[checkpoint_id]
	game_state.continue_requested = false

func _restore_mission_snapshot() -> void:
	if _restored_checkpoint.is_empty():
		return
	_mission_runtime.restore(_restored_checkpoint)
	secrets.clear()
	for raw_id: Variant in _restored_checkpoint.get("secrets", {}):
		secrets[StringName(raw_id)] = String(_restored_checkpoint.secrets[raw_id])
	_spawn_registry.completed_zones.clear()
	for zone_id: Variant in _encounter_runner.completed:
		_spawn_registry.completed_zones[zone_id] = true
	if _interaction_runtime != null:
		_interaction_runtime.restore_checkpoint_secrets(_restored_checkpoint.get("secrets", {}))

func _setup_interaction_runtime() -> void:
	if _interactables == null:
		_interaction_runtime = null
		return
	_interaction_runtime = MissionInteractionRuntimeScript.new()
	_interaction_runtime.name = "MissionInteractionRuntime"
	add_child(_interaction_runtime)
	if not _interaction_runtime.configure(content_manifest, _interactables, _spawn_registry):
		push_warning("Mission interaction runtime failed to initialize from catalog; catalog interactions are disabled.")
		_interaction_runtime.queue_free()
		_interaction_runtime = null
		return
	_interaction_runtime.secret_requested.connect(_on_interaction_secret_requested)
	_interaction_runtime.loot_requested.connect(_on_interaction_loot_requested)
	_interaction_runtime.restore_checkpoint_secrets(_restored_checkpoint.get("secrets", {}))

func _check_route_recovery() -> void:
	if not is_instance_valid(player):
		return
	# Advancing past midfield opts into contact; a player who waits at spawn
	# retains the authored grace window, while the shed cannot be reached
	# before the staged field actors wake. Firing remains the other early trigger.
	if current_zone == &"forbidden_field" and not _opening_grace_timer.is_stopped():
		var field_z := player.global_position.z
		if checkpoint_position.z > -22.0 and field_z <= -5.0 and field_z > -22.0:
			_activate_opening_encounter()
	# Low-frequency indexed recovery keeps the route playable if a browser drops
	# an Area3D transition without spending every physics frame scanning progress.
	var resumed_at_lab := _restored_lab_checkpoint()
	for milestone in ROUTE_PROGRESS:
		var zone_id := StringName(milestone[1])
		# A cold lab restart already traversed the shed and tunnels. Their real
		# zone triggers still handle a deliberate return to those areas.
		if resumed_at_lab and (zone_id == &"equipment_shed" or zone_id == &"maintenance_tunnels"):
			continue
		if player.global_position.z <= float(milestone[0]) and not spawned_zones.has(zone_id):
			_enter_zone(zone_id, String(milestone[2]), player)

func _build_level() -> void:
	if _world_builder == null:
		_world_builder = SalmonCreekWorldBuilderScene.new()
		_world_builder.name = "SalmonCreekWorldBuilder"
		add_child(_world_builder)
	_world_builder.pickup_spawn_callable = Callable(self, "_spawn_pickup")
	_world_builder.on_zone_entered = Callable(self, "_enter_zone")
	_world_builder.on_narrative_message = Callable(self, "_emit_narrative_message")
	_world_builder.on_sign_read = Callable(self, "_on_sign_read")
	_world_builder.on_secret_discovered = Callable(self, "_discover_secret")
	_world_builder.on_objective_action = Callable(_objective_tracker, "record")
	_world_builder.on_checkpoint_activated = Callable(self, "_on_checkpoint")
	_world_builder.on_golden_ball_claimed = Callable(self, "_on_golden_ball_claimed")
	_world_builder.build(self)
	_geometry = _world_builder.geometry
	_actors = _world_builder.actors
	_interactables = _world_builder.interactables
	_golden_ball = _world_builder.golden_ball
	_navigation_region = _world_builder.navigation_region
	_spawn_registry.actor_parent = _actors
	_world_builder.populate_pickups()
	_boss_runtime = SalmonCreekBossRuntime.new()
	_boss_runtime.name = "SalmonCreekBossRuntime"
	add_child(_boss_runtime)
	if not _boss_runtime.configure(encounter_pacing, _golden_ball, _objective_tracker, _spawn_pickup):
		push_error("Salmon Creek boss runtime failed to configure")
	_boss_runtime.set_off_leash(_off_leash_requested())
	_boss_runtime.boss_state_changed.connect(boss_state_changed.emit)
	_boss_runtime.narrative_message.connect(narrative_message.emit)
	_boss_runtime.phase_caption.connect(boss_phase_caption.emit)


func _off_leash_requested() -> bool:
	if not _restored_checkpoint.is_empty(): return String(_restored_checkpoint.get("run_mode", "standard")) == "off_leash"
	var game_state := get_node_or_null("/root/GameState")
	return game_state != null and (String(game_state.requested_run_mode) == "off_leash" or String(game_state.run_stats.get("run_mode", "standard")) == "off_leash")


func _apply_off_leash_encounters() -> void:
	for zone_id in OFF_LEASH_REINFORCEMENTS:
		var original := _encounter_runner.definitions.get(zone_id) as EncounterDefinition
		if original == null: continue
		var remix := original.duplicate(true) as EncounterDefinition
		var remix_waves: Array[Dictionary] = remix.effective_waves().duplicate(true)
		if remix_waves.is_empty(): continue
		var final_wave: Dictionary = remix_waves[remix_waves.size() - 1].duplicate(true)
		var spawns: Array = final_wave.get("spawns", []).duplicate(true)
		spawns.append(OFF_LEASH_REINFORCEMENTS[zone_id].duplicate(true))
		final_wave["spawns"] = spawns
		remix_waves[remix_waves.size() - 1] = final_wave
		remix.waves = remix_waves
		remix.enemy_budget += 1
		remix.maximum_simultaneous_attackers = mini(4, remix.maximum_simultaneous_attackers + 1)
		_encounter_runner.definitions[zone_id] = remix

func _emit_narrative_message(text: String, duration: float) -> void:
	narrative_message.emit(text, duration)

func _enter_zone(zone_id: StringName, title: String, _actor: Node) -> void:
	current_zone = zone_id; zone_entered.emit(zone_id, title); narrative_message.emit(title, 2.0)
	var game_state := get_node_or_null("/root/GameState")
	if game_state:
		game_state.run_stats["last_zone"] = String(zone_id)
	_mission_runtime.record_objective(ObjectiveDefinition.Kind.REACH_ZONE, zone_id)
	_spawn_wave(zone_id)

func _spawn_wave(zone_id: StringName) -> void:
	if _spawn_registry.completed_zones.has(zone_id):
		return
	if _encounter_runner.definitions.has(zone_id):
		_last_combat_zone = zone_id
		var definition := _encounter_runner.definitions[zone_id] as EncounterDefinition
		var pressure := get_node_or_null("/root/CombatPressure")
		if pressure != null:
			pressure.configure_limit(mini(_baseline_attack_budget, definition.maximum_simultaneous_attackers))
		_spawn_registry.prepare_encounter(definition, _resetting_encounter)
		var spawned_actors := _mission_runtime.activate_zone(zone_id, player)
		if spawned_actors.size() > 0 or _encounter_runner.active.has(zone_id) or _encounter_runner.completed.has(zone_id):
			_spawn_registry.mark_zone_spawned(zone_id)
		elif _encounter_runner.failed.has(zone_id):
			_spawn_registry.clear_zone(zone_id)
	else:
		_spawn_registry.mark_zone_spawned(zone_id)
	if zone_id == &"walker_arena" and not _boss_runtime.has_active_walker():
		# Never convert a failed critical boss spawn into progression. Keep the
		# reward sealed and expose a recoverable, named failure to the player/log.
		_golden_ball.reset_reward()
		narrative_message.emit("WALKER DEPLOYMENT FAILED — RESTARTING CHECKPOINT REQUIRED.", 4.0)
	if zone_id == &"forbidden_field":
		_opening_grace_timer.start()

func _on_mission_objective_activated(definition: ObjectiveDefinition) -> void:
	objective_changed.emit(definition.title)

func _on_mission_actor_defeated(enemy: Node, definition: EncounterDefinition) -> void:
	_on_enemy_died(enemy, definition.zone_id)

func _on_mission_encounter_failed(definition: EncounterDefinition, _reason: String) -> void:
	_spawn_registry.finish_encounter(definition.zone_id)
	_spawn_registry.clear_zone(definition.zone_id)

func _on_mission_encounter_completed(definition: EncounterDefinition) -> void:
	_spawn_registry.finish_encounter(definition.zone_id)

func _on_encounter_actor_spawned(enemy: Node, definition: EncounterDefinition) -> void:
	if enemy is ComplianceHound: enemy.name = "FetchGuard"
	_spawn_registry.register_encounter_actor(enemy, definition, _resetting_encounter)
	enemy_spawned.emit(enemy, definition.zone_id)
	if _mission_presentation != null:
		_mission_presentation.bind_warning_enemy(enemy)
	if enemy is AnimalControlWalker: _boss_runtime.bind_walker(enemy)
	_sync_spawn_runtime_state()

func _activate_opening_encounter(_weapon: WeaponBase = null, _secondary := false) -> void:
	_opening_grace_timer.stop()
	_spawn_registry.activate_staged_enemies(player)
	_sync_spawn_runtime_state()
	if _opening_encounter_active and _mission_presentation != null:
		_mission_presentation.on_staged_encounter_activated(&"forbidden_field")

func _on_enemy_died(enemy: Node, zone_id: StringName) -> void:
	# Checkpoint retries rebuild an authored encounter without increasing its
	# mission total. Clamp credited defeats to that total so retry kills cannot
	# corrupt completion reports or produce impossible >100% enemy statistics.
	enemies_defeated = _spawn_registry.record_enemy_defeat(); enemy_defeated.emit(enemy, zone_id)
	var game_state := get_node_or_null("/root/GameState")
	if game_state: game_state.run_stats.enemies_defeated = enemies_defeated
	_sync_spawn_runtime_state()

func _discover_secret(secret_id: StringName, title: String) -> void:
	if secrets.has(secret_id): return
	secrets[secret_id] = title
	secret_found.emit(secret_id, title, secrets.size(), metadata.total_secrets)
	narrative_message.emit("SECRET FOUND: %s (%d/%d)" % [title, secrets.size(), metadata.total_secrets], 3.0)
	var game_state := get_node_or_null("/root/GameState")
	if game_state: game_state.run_stats.secrets_found = secrets.size()
	if secret_id == &"optional_sign": _spawn_pickup("res://scenes/pickups/golden_tag.tscn", Vector3(-6, 0.8, 7))
	elif secret_id == &"ball_return": _spawn_pickup("res://scenes/pickups/squeaker.tscn", Vector3(25, 0.8, -105))
	elif secret_id == &"salmon_secret_hatch":
		_spawn_pickup("res://scenes/pickups/tennis_balls.tscn", Vector3(9.1, 0.8, -112.8))

func _on_sign_read(_id: StringName, text: String, _actor: Node, times: int) -> void:
	var suffix := "\nSIGN SEEMS OPTIONAL." if times >= 2 else ""
	narrative_message.emit(text + suffix, 2.5)

func _on_checkpoint(id: StringName, position_value: Vector3) -> void:
	# A checkpoint Area can enter before the wider encounter registers the lab.
	if id == &"lab_entry":
		_mission_runtime.record_objective(ObjectiveDefinition.Kind.REACH_ZONE, &"compliance_lab")
	checkpoint_position = position_value
	var save_error := _save_checkpoint_payload(id, position_value)
	if save_error != OK:
		if id == &"lab_entry":
			_world_builder.lab_checkpoint.rearm()
		checkpoint_save_failed.emit(id, save_error)
		narrative_message.emit("SESSION CHECKPOINT ACTIVE — RE-ENTER TO SAVE", 2.5)
		return
	checkpoint_activated.emit(id, position_value)
	if _mission_presentation != null:
		_mission_presentation.on_checkpoint_caption("CHECKPOINT: GOOD DOG STATUS TEMPORARILY RESTORED.")
	narrative_message.emit("CHECKPOINT: GOOD DOG STATUS TEMPORARILY RESTORED.", 2.5)
	var game_state := get_node_or_null("/root/GameState")
	if game_state:
		game_state.run_stats["checkpoint_id"] = String(id)

func _save_checkpoint_payload(id: StringName, position_value: Vector3) -> Error:
	var save_manager := get_node_or_null("/root/SaveManager")
	if save_manager == null:
		return ERR_UNCONFIGURED
	var difficulty_state := get_node_or_null("/root/GameState")
	var runtime_snapshot := _mission_runtime.snapshot()
	var active_loadout: Dictionary = player.mission_loadout_snapshot(metadata.level_id) if player is CobiePlayer else {}
	var player_state := {}
	if player is CobiePlayer and (player as CobiePlayer).health_armor != null:
		player_state = {
			"health": (player as CobiePlayer).health_armor.health,
			"armor": (player as CobiePlayer).health_armor.armor,
		}
	var payload := RainCityCheckpointState.build_payload(
		"res://scenes/levels/episode_1_level_1.tscn",
		metadata,
		id,
		CONTENT_REVISION,
		position_value,
		difficulty_state.difficulty_id if difficulty_state != null else StringName(CheckpointPayload.DEFAULT_DIFFICULTY),
		runtime_snapshot,
		{},
		secrets,
		active_loadout,
		player_state,
	)
	if _run_time_recorded:
		payload["active_time_msec"] = roundi(_active_run_seconds * 1000.0)
	return save_manager.save_slot(&"checkpoint", payload)

func restart_from_checkpoint() -> void:
	# A committed result owns the short victory beat; retry must not revive its boss.
	if completion_started:
		return
	if _interaction_runtime != null:
		# Secrets are permanent for the current run even when the player dies;
		# checkpoint saves persist the same dictionary across app restarts.
		_interaction_runtime.reset_for_checkpoint({"secrets": secrets})
	if _mission_presentation != null:
		_mission_presentation.reset_for_checkpoint()
	if _paws != null:
		_paws.rest()
	_reset_active_encounter_for_checkpoint()
	if player:
		if player.has_method("respawn"):
			player.respawn(checkpoint_position)
		else:
			player.global_position = checkpoint_position
			if player.has_method("restore_full"): player.restore_full()
			if "velocity" in player: player.velocity = Vector3.ZERO
	var respawn_zone: StringName = &"forbidden_field"
	var respawn_title := "FORBIDDEN FIELD"
	for milestone in ROUTE_PROGRESS:
		if checkpoint_position.z <= float(milestone[0]):
			respawn_zone = milestone[1]
			respawn_title = milestone[2]
	current_zone = respawn_zone
	zone_entered.emit(respawn_zone, respawn_title)
	var game_state := get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.run_stats["last_zone"] = String(respawn_zone)
	if game_state != null and game_state.phase == game_state.Phase.GAME_OVER:
		game_state.set_paused(false)

func _reset_active_encounter_for_checkpoint() -> void:
	if _encounter_runner == null or _last_combat_zone == &"" or not _encounter_runner.definitions.has(_last_combat_zone): return
	var zone_id := _last_combat_zone
	_mission_runtime.reset_zone(zone_id)
	_spawn_registry.clear_zone(zone_id)
	if zone_id == &"forbidden_field":
		_spawn_registry.reset_staged_enemies()
	if zone_id == &"walker_arena":
		_boss_runtime.reset()
		_mission_runtime.reset_objectives([&"defeat_walker", &"fetch_ball"])
	_resetting_encounter = true
	_spawn_wave(zone_id)
	_resetting_encounter = false
	_sync_spawn_runtime_state()
	if zone_id == &"walker_arena":
		_mission_runtime.announce_available_objectives()

func _on_golden_ball_claimed(_actor: Node) -> void:
	if completion_started: return
	if _golden_ball == null or not _golden_ball.claimed_once or not _objective_tracker.completed.has(&"defeat_walker"):
		narrative_message.emit("GOLDEN BALL CONTAINMENT ACTIVE — WALKER STILL ONLINE.", 2.0)
		return
	# A finished run must not offer a stale mid-level Continue from the menu.
	completion_started = true
	var summary := get_level_summary()
	var save_manager := get_node_or_null("/root/SaveManager")
	var game_state := get_node_or_null("/root/GameState")
	var save_error := _mission_runtime.record_campaign_completion(metadata.level_id, summary, save_manager, game_state.difficulty_id if game_state != null else &"classic", [&"episode_1_vancouver_waterfront"])
	if save_error != OK:
		completion_started = false
		_golden_ball.reset_reward()
		_golden_ball.enable_as_reward()
		narrative_message.emit("CAMPAIGN SAVE FAILED // CLAIM THE GOLDEN BALL TO RETRY", 4.0)
		return
	_committed_summary = summary
	_objective_tracker.record(ObjectiveDefinition.Kind.COLLECT_ITEM, &"golden_tennis_ball")
	if save_manager != null and save_manager.delete_slot(&"checkpoint") != OK:
		push_warning("Campaign result saved, but Salmon Creek checkpoint cleanup failed")
	if player is CobiePlayer:
		player.health_armor.invulnerable_remaining = maxf(player.health_armor.invulnerable_remaining, 4.0)
	if _mission_presentation != null:
		_mission_presentation.celebrate_reward()
	if _paws != null:
		_paws.recover()
		_guide.celebrate()
	narrative_message.emit("THEY SAID NO ANIMALS. THEY SHOULD HAVE SAID PLEASE.", 5.0)
	_completion_timer.start()

func _finalize_level_completion() -> void:
	if _completion_emitted:
		return
	_completion_emitted = true
	var summary := get_level_summary(); level_completed.emit(summary)
	var game_state := get_node_or_null("/root/GameState")
	if game_state: game_state.finish_run(summary)

func get_level_summary() -> Dictionary:
	if not _committed_summary.is_empty():
		return _committed_summary.duplicate(true)
	var elapsed_msec := roundi(_active_run_seconds * 1000.0)
	var summary := {
		"level_id": metadata.level_id, "title": metadata.title,
		"completion_time_msec": elapsed_msec, "duration_msec": elapsed_msec,
		"time_recorded": _run_time_recorded,
		"enemies_defeated": enemies_defeated, "enemies_total": enemies_total,
		"secrets_found": secrets.size(), "secrets_total": metadata.total_secrets,
		"control_method": get_node("/root/InputManager").active_control_method if get_node_or_null("/root/InputManager") else &"unknown",
		"victory_line": "THEY SAID NO ANIMALS. THEY SHOULD HAVE SAID PLEASE.",
	}
	var game_state := get_node_or_null("/root/GameState")
	if game_state != null:
		summary.merge(game_state.run_stats, false)
	return summary

func _spawn_player() -> void:
	player = _spawn_scene("res://scenes/player/cobie_player.tscn", checkpoint_position) as Node3D
	if player:
		if player is CobiePlayer:
			var cobie := player as CobiePlayer
			if metadata.mission_loadout != null:
				cobie.apply_mission_loadout(metadata.mission_loadout, _restored_checkpoint)
			RainCityCheckpointState.restore_player_state(cobie, _restored_checkpoint)
			cobie.finish_spawn_equip()
			# The lab gate only admits a player with a collar. Treat the checkpoint
			# milestone as proof of possession for both existing and new saves.
			if _restored_lab_checkpoint():
				cobie.add_to_group(&"has_access_collar")
		if _mission_presentation != null:
			_mission_presentation.set_player(player)
		for weapon in player.weapons:
			weapon.fired.connect(_activate_opening_encounter)
		if player.has_signal("died"): player.died.connect(func(_source):
			narrative_message.emit("GOOD DOG DOWN. SELECT RETRY TO GET BACK UP.", 3.0)
			var game_state := get_node_or_null("/root/GameState")
			if game_state: game_state.run_stats["deaths"] = int(game_state.run_stats.get("deaths", 0)) + 1
		)
		if player.has_signal("restart_requested"): player.restart_requested.connect(restart_from_checkpoint)

func _setup_presentation() -> void:
	if _mission_presentation == null:
		_mission_presentation = MissionPresentation.new()
		_mission_presentation.name = "MissionPresentation"
		add_child(_mission_presentation)
	_mission_presentation.configure(self, content_manifest, _actors, _encounter_runner, _mission_runtime, player, get_node_or_null("/root/GameState"), &"forbidden_field", &"walker_arena", ZONE_AMBIENCE, "ANIMAL CONTROL WALKER")
	_mission_presentation.bind_restart_requests(restart_from_checkpoint)
	if player is CobiePlayer and _paws == null:
		_paws = Hands.new()
		_paws.prepare(player, not _restored_lab_checkpoint())
		_guide = Guide.new()
		_guide.follow(self,_world_builder,player,_mission_presentation.get_hud())
	if not _world_builder.facility_sound.is_connected(_mission_presentation.play_spatial_cue):
		_world_builder.facility_sound.connect(_mission_presentation.play_spatial_cue)

func _spawn_enemy_drop(drop_id: StringName, position_value: Vector3) -> Node:
	return _spawn_registry.spawn_enemy_drop(drop_id, position_value)

func _spawn_pickup(path: String, position_value: Vector3) -> Node:
	return _spawn_registry.spawn_pickup(path, position_value)

func _on_interaction_secret_requested(secret_id: StringName, title: String, _source: Node) -> void:
	_discover_secret(secret_id, title)

func _on_interaction_loot_requested(loot_scene: String, count: int, source: Node) -> void:
	var actor := source as Node3D
	if actor == null:
		actor = player
	_spawn_registry.spawn_loot_burst(loot_scene, count, actor, player)

func _spawn_scene(path: String, position_value: Vector3) -> Node:
	return _spawn_registry.spawn_scene(path, position_value)

func _on_spawn_registry_pickup_collected(message: String) -> void:
	narrative_message.emit(message, 2.0)
	var game_state := get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.record_pickup()

func _sync_spawn_runtime_state() -> void:
	enemies_total = _spawn_registry.enemies_total
	enemies_defeated = _spawn_registry.enemies_defeated
	_opening_enemies = _spawn_registry.opening_enemies_snapshot()
	_opening_encounter_active = _spawn_registry.opening_enemies_active()

func _exit_tree() -> void:
	if _launch_staged:
		return
	var pressure := get_node_or_null("/root/CombatPressure")
	if pressure != null:
		pressure.configure_limit(_baseline_attack_budget, true)
