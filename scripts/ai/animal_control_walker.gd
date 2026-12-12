class_name AnimalControlWalker
extends EnemyAgent

signal boss_phase_changed(previous: BossPhase, current: BossPhase)
signal armor_panels_broken
signal walker_defeated

enum BossPhase { CANNONS, EXPOSED_CORE, CHARGE, FINAL_VULNERABILITY, DEFEATED }

const BOLT := preload("res://scenes/enemies/enemy_bolt.tscn")
const DRONE := preload("res://scenes/enemies/leash_enforcement_drone.tscn")
const WalkerDefeatEffect := preload("res://scripts/ai/walker_defeat_effect.gd")

@export var combat_profile: WalkerCombatProfile

var boss_phase := BossPhase.CANNONS
var _attack_count := 0
var _defeat_effect_spawned := false
var summon_attack_interval := 3
var _charge_direction := Vector3.ZERO
var _charge_remaining := 0.0
var _charge_recovery_remaining := 0.0
var _charge_hit := false
var _followup_bolt_timer: Timer
var _opening_time_left := 0.0
var _opening_attack_delivered := false


func _ready() -> void:
	if combat_profile == null:
		push_error("AnimalControlWalker requires a WalkerCombatProfile: %s" % name)
		combat_profile = WalkerCombatProfile.new()
	var errors: PackedStringArray = combat_profile.validate()
	if not errors.is_empty():
		for error in errors:
			push_error("Invalid WalkerCombatProfile for %s: %s" % [name, error])
	if definition != null:
		definition = definition.duplicate(true)
	super._ready()
	auto_aim_threat = 2.0
	summon_attack_interval = maxi(1, combat_profile.summon_attack_interval)
	attack_kind = combat_profile.phase_attack_kind(BossPhase.CANNONS)
	_apply_phase_tuning(BossPhase.CANNONS)


func _physics_process(delta: float) -> void:
	if _opening_time_left > 0.0:
		# The deadline bounds time spent seeking a target. Once the tell is on
		# screen, let its finite attack and recovery finish before changing phase.
		if state != State.ATTACK or not _target_valid():
			_opening_time_left = maxf(0.0, _opening_time_left - delta)
		if _opening_attack_delivered and state != State.ATTACK:
			_opening_time_left = 0.0
		if _opening_time_left <= 0.0:
			_update_phase()
	if boss_phase != BossPhase.CHARGE or state != State.ATTACK or is_dead:
		super._physics_process(delta)
		return
	if not _target_valid():
		_set_state(State.IDLE)
		return
	_stabilize_ground_height()
	if is_dead:
		return
	posture.step()
	_update_health_bar_presentation()
	_state_time += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	# The telegraph and recovery hold the committed heading. Strafing after the
	# tell begins must never steer the Walker back onto the player's new lane.
	velocity.x = 0.0
	velocity.z = 0.0
	if uses_gravity and not is_on_floor():
		velocity += get_gravity() * delta
	elif not uses_gravity:
		velocity.y = 0.0
	if not _attack_committed:
		move_and_slide()
		if _state_time >= definition.telegraph_seconds:
			_attack_committed = true
			_perform_attack()
			_set_telegraph_visual(false)
			attack_fired.emit(attack_kind)
		return
	if _charge_remaining > 0.0:
		var step := minf(delta, _charge_remaining)
		var speed := definition.move_speed * _speed_scale * combat_profile.phase_charge_speed_multiplier(boss_phase)
		velocity.x = _charge_direction.x * speed * step / maxf(delta, 0.001)
		velocity.z = _charge_direction.z * speed * step / maxf(delta, 0.001)
		move_and_slide()
		_charge_remaining = maxf(0.0, _charge_remaining - delta)
		var target_contact := false
		var blocked := false
		for index in get_slide_collision_count():
			var collision := get_slide_collision(index)
			if collision.get_collider() == target:
				target_contact = true
			elif collision.get_normal().dot(_charge_direction) < -0.1:
				blocked = true
		if not blocked:
			_try_charge_damage(target_contact)
		if blocked or target_contact or _charge_hit:
			_charge_remaining = 0.0
		if _charge_remaining <= 0.0:
			velocity.x = 0.0
			velocity.z = 0.0
			_charge_recovery_remaining = combat_profile.charge_recovery_seconds
		return
	move_and_slide()
	_charge_recovery_remaining = maxf(0.0, _charge_recovery_remaining - delta)
	if _charge_recovery_remaining <= 0.0:
		_cooldown = definition.attack_cooldown / maxf(_aggression_scale, 0.1)
		_set_state(State.CHASE)


func _begin_attack() -> void:
	if boss_phase == BossPhase.CHARGE and _target_valid():
		_reset_charge()
		var offset := target.global_position - global_position
		_charge_direction = Vector3(offset.x, 0.0, offset.z).normalized()
		if not _charge_direction.is_zero_approx():
			rotation.y = atan2(-_charge_direction.x, -_charge_direction.z)
	super._begin_attack()
	if state != State.ATTACK:
		_reset_charge()


func _try_charge_damage(target_contact: bool) -> void:
	if _charge_hit or not _target_valid() or not target.has_method("apply_damage"):
		return
	var reach := combat_profile.charge_contact_distance
	if target_contact:
		reach = maxf(reach, global_position.distance_to(target.global_position) + 0.01)
	if _can_damage_target(reach):
		_charge_hit = true
		target.apply_damage(definition.attack_damage * _damage_scale * combat_profile.charge_damage_multiplier, self, target.global_position)


func _reset_charge() -> void:
	_charge_direction = Vector3.ZERO
	_charge_remaining = 0.0
	_charge_recovery_remaining = 0.0
	_charge_hit = false
	velocity = Vector3.ZERO


func _set_telegraph_visual(active: bool) -> void:
	if active:
		var indicator := get_node_or_null("Telegraph") as GeometryInstance3D
		if indicator != null:
			if boss_phase == BossPhase.CHARGE:
				var runway := definition.move_speed * _speed_scale * combat_profile.phase_charge_speed_multiplier(boss_phase) * combat_profile.charge_duration
				indicator.scale = Vector3(0.42, 1.0, runway / 5.6)
				indicator.position.z = -runway * 0.5
			else:
				indicator.scale = Vector3.ONE
				indicator.position.z = -2.8
	super._set_telegraph_visual(active)


func _set_state(next: State) -> void:
	# The first attack in a new phase must have a chance to finish its tell
	# and recovery. Damage and hit feedback still apply during this window.
	if _opening_time_left > 0.0 and (next == State.HURT or next == State.STUNNED):
		return
	if state == State.ATTACK and next != State.ATTACK:
		_reset_charge()
		_set_telegraph_visual(false)
	if next == State.HURT or next == State.STUNNED or next == State.DEAD:
		_cancel_followup_bolt()
	super._set_state(next)


func _exit_tree() -> void:
	_reset_charge()
	_cancel_followup_bolt()
	# Encounter/checkpoint removal must release immediately, before the director's
	# next lazy prune, including a reset during the telegraph or recovery.
	var pressure := get_node_or_null("/root/CombatPressure")
	if pressure != null:
		pressure.release_attack(self)


func _cancel_followup_bolt() -> void:
	if is_instance_valid(_followup_bolt_timer):
		_followup_bolt_timer.stop()
		_followup_bolt_timer.queue_free()
	_followup_bolt_timer = null


func apply_damage(amount: float, source: Node = null, hit_position := Vector3.ZERO) -> float:
	# One weapon hit may reach one authored phase boundary but cannot skip several
	# telegraphs at once. The first core barrage and charge protect their next
	# phase boundary only, until delivery and recovery or the opening timeout.
	# Once the final core is exposed, weapon damage can drive health to zero.
	var bounded_amount := amount
	if boss_phase < BossPhase.FINAL_VULNERABILITY:
		var floor_health := _max_health * combat_profile.phase_transition_fraction(boss_phase)
		var multiplier := maxf(_damage_multiplier(hit_position), 0.001)
		bounded_amount = minf(amount, maxf(0.0, health - floor_health) / multiplier)
	var applied := super.apply_damage(bounded_amount, source, hit_position)
	_update_phase()
	if is_dead and not _defeat_effect_spawned:
		_defeat_effect_spawned = true
		WalkerDefeatEffect.spawn(self)
	return applied


func strike_with_golden_ball(source: Node = null) -> void:
	# Legacy development hook retained for old QA fixtures. The Golden Ball is now
	# the post-defeat mission reward, not a hidden mandatory damage type.
	if boss_phase != BossPhase.FINAL_VULNERABILITY or is_dead:
		return
	apply_damage(maxf(health, 1.0), source, get_auto_aim_position())


func _damage_multiplier(hit_position: Vector3) -> float:
	var weak_point := super._damage_multiplier(hit_position)
	var exposed_bonus := combat_profile.phase_weak_point_multiplier(boss_phase) if weak_point > 1.0 else 1.0
	return weak_point * combat_profile.phase_damage_multiplier(boss_phase) * exposed_bonus


func _perform_attack() -> void:
	_attack_count += 1
	match boss_phase:
		BossPhase.CANNONS:
			_spawn_projectile(BOLT, combat_profile.phase_projectile_speed(boss_phase))
			if _attack_count % summon_attack_interval == 0 and _can_spawn_summon():
				_spawn_drone()
		BossPhase.EXPOSED_CORE:
			_spawn_projectile(BOLT, combat_profile.phase_projectile_speed(boss_phase))
			# Bound method rather than a lambda: the connection dies with the
			# walker instead of firing into a freed instance after a reset.
			_cancel_followup_bolt()
			var followup := Timer.new()
			_followup_bolt_timer = followup
			followup.name = "FollowupBoltTimer"
			followup.one_shot = true
			followup.wait_time = combat_profile.followup_bolt_delay
			followup.timeout.connect(_fire_followup_bolt)
			followup.timeout.connect(followup.queue_free)
			add_child(followup)
			followup.start()
		BossPhase.CHARGE:
			if _target_valid() and not _charge_direction.is_zero_approx():
				_charge_remaining = combat_profile.charge_duration
				_opening_attack_delivered = true
				_charge_recovery_remaining = 0.0
				_charge_hit = false


func _update_phase() -> void:
	if is_dead:
		_set_boss_phase(BossPhase.DEFEATED)
		return
	var fraction: float = health_fraction()
	if boss_phase == BossPhase.FINAL_VULNERABILITY or _opening_time_left > 0.0:
		return
	var next_phase := boss_phase + 1
	if next_phase < BossPhase.DEFEATED:
		var threshold: float = combat_profile.phase_transition_fraction(boss_phase)
		if fraction <= threshold:
			_set_boss_phase(next_phase, _target_valid())


func _set_boss_phase(next: BossPhase, arm_opening := false) -> void:
	if boss_phase == next:
		return
	var previous := boss_phase
	_opening_time_left = 0.0
	_opening_attack_delivered = false
	_cancel_followup_bolt()
	_reset_charge()
	_attack_committed = false
	_cooldown = 0.0
	_state_time = 0.0
	if state == State.ATTACK:
		_set_state(State.CHASE)
	boss_phase = next
	_apply_phase_tuning(next)
	if arm_opening and (boss_phase == BossPhase.EXPOSED_CORE or boss_phase == BossPhase.CHARGE):
		_opening_time_left = combat_profile.phase_opening_timeout
		_set_state(State.CHASE)
	match boss_phase:
		BossPhase.EXPOSED_CORE:
			armor_panels_broken.emit()
			for panel_name in ["PanelLeft", "PanelRight"]:
				var panel := get_node_or_null("Visual/%s" % panel_name) as Node3D
				if panel != null:
					panel.visible = false
		BossPhase.FINAL_VULNERABILITY:
			velocity = Vector3.ZERO
		BossPhase.DEFEATED:
			walker_defeated.emit()
		_:
			pass
	boss_phase_changed.emit(previous, boss_phase)


func _fire_followup_bolt() -> void:
	_followup_bolt_timer = null
	if not is_dead and boss_phase == BossPhase.EXPOSED_CORE:
		_spawn_projectile(BOLT, combat_profile.phase_projectile_speed(BossPhase.EXPOSED_CORE), 1.5)
		_opening_attack_delivered = _target_valid()


func _spawn_drone() -> void:
	if not is_inside_tree():
		return
	var summon_source: PackedScene = combat_profile.summon_scene if combat_profile.summon_scene != null else DRONE
	var drone := summon_source.instantiate() as EnemyAgent
	# Summons live outside the encounter runner's actor list; the group lets a
	# checkpoint reset clear them together with the walker.
	drone.add_to_group(&"boss_summons")
	drone.set_meta(&"walker_owner_id", get_instance_id())
	get_tree().current_scene.add_child(drone)
	drone.global_position = global_position + global_basis.x * (2.5 if _attack_count % 2 == 0 else -2.5) + Vector3.UP * 1.0
	drone.set_target(target)


func _can_spawn_summon() -> bool:
	var owned := 0
	for summon in get_tree().get_nodes_in_group(&"boss_summons"):
		if summon.get_meta(&"walker_owner_id", 0) == get_instance_id():
			owned += 1
	return owned < combat_profile.max_live_summons


func _apply_phase_tuning(phase: BossPhase) -> void:
	if definition == null:
		return
	definition.attack_range = combat_profile.phase_attack_range(phase)
	# Runtime pacing seeds these distances in the cannon phase. Reconcile them
	# when the shorter charge range becomes active so a 6m target is pursued.
	definition.preferred_distance = definition.attack_range
	definition.retreat_distance = minf(definition.retreat_distance, definition.attack_range * 0.9)
	definition.attack_cooldown = combat_profile.phase_attack_cooldown(phase)
	definition.telegraph_seconds = combat_profile.phase_telegraph_seconds_for_phase(phase)
	attack_kind = combat_profile.phase_attack_kind(phase)


func _play_death_animation(visual: Node3D) -> void:
	# The authored death pose keeps its feet at ground height and the chassis
	# remains readable while debris settles, then gives way to the reward.
	visual.rotation = Vector3.ZERO
	posture.settle()
	var tween := visual.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(visual, "scale", Vector3(1.04, 0.82, 1.04), 0.22)
	tween.tween_property(visual, "scale", Vector3(1.08, 0.66, 1.08), 0.42)
	tween.tween_interval(0.42)
	tween.tween_property(visual, "scale", Vector3(1.08, 0.12, 1.08), 0.32)
	tween.tween_callback(visual.hide)
