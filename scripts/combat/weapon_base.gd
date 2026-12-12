class_name WeaponBase
extends Node3D

signal fired(weapon: WeaponBase, secondary: bool)
# Additional rounds within one trigger action; does not debit ammo or record a trigger.
signal followup_fired(weapon: WeaponBase, secondary: bool)
signal ammo_changed(current: int, maximum: int)
signal ammo_state_changed(loaded: int, magazine_capacity: int, reserve: int, infinite_reserve: bool)
signal dry_fired(weapon: WeaponBase)
signal reload_started(weapon: WeaponBase, duration: float)
signal reload_step(weapon: WeaponBase)
signal reload_finished(weapon: WeaponBase)
signal reload_cancelled(weapon: WeaponBase)
signal hit_confirmed(target: Node, damage: float)
signal shot_resolved(kind: StringName, position: Vector3)
signal feedback_resolved(event: CombatFeedbackEvent)

enum LifecycleState { HOLSTERED, RAISING, READY, FIRING, RECOVERING, RELOADING, LOWERING }

@export var definition: WeaponDefinition
@export var camera: Camera3D
@export var auto_aim: AutoAimComponent
@export var feedback: TactileFeedback
@export var muzzle_flash: Light3D
@export var reload_motion: WeaponReloadMotion
@export var unlocked := true

var ammo := 0
var reserve_ammo := 0
var is_reloading := false
var _enabled := false
@export var enabled := false:
	get:
		return _enabled
	set(value):
		if _enabled == value:
			return
		_enabled = value
		if value:
			if lifecycle_state == LifecycleState.HOLSTERED or lifecycle_state == LifecycleState.LOWERING:
				_start_lifecycle(LifecycleState.RAISING)
		elif lifecycle_state == LifecycleState.HOLSTERED:
			visible = false
		else:
			_start_lifecycle(LifecycleState.LOWERING)
var _cooldown_remaining := 0.0
var _muzzle_flash_generation := 0
var _reload_remaining := 0.0
var _reload_origin := Vector3.ZERO
var _lifecycle_origin := Vector3.ZERO
var _lifecycle_remaining := 0.0
var lifecycle_state := LifecycleState.HOLSTERED
var _shot_sequence := 0
var _trigger_landed := false
var _muzzle_timer: Timer
var _impact_effect_pool: ImpactEffectPool
var _owns_impact_effect_pool := false

func _ready() -> void:
	_muzzle_timer = Timer.new()
	_muzzle_timer.name = "MuzzleTimer"
	_muzzle_timer.one_shot = true
	_muzzle_timer.wait_time = 0.09
	_muzzle_timer.timeout.connect(_hide_muzzle_flash)
	add_child(_muzzle_timer)
	if definition != null:
		ammo = definition.starting_ammo
		reserve_ammo = definition.starting_reserve
	_reload_origin = position
	_lifecycle_origin = position
	if muzzle_flash != null:
		muzzle_flash.visible = false
	var burst := get_node_or_null("MuzzleBurst") as GeometryInstance3D
	if burst != null:
		burst.visible = false
	if enabled:
		_start_lifecycle(LifecycleState.RAISING)
	else:
		lifecycle_state = LifecycleState.HOLSTERED
		visible = false

func _exit_tree() -> void:
	if _owns_impact_effect_pool and _impact_effect_pool != null:
		_impact_effect_pool.clear(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _owns_impact_effect_pool and _impact_effect_pool != null:
		_impact_effect_pool.clear(true)

func _process(delta: float) -> void:
	if _owns_impact_effect_pool and _impact_effect_pool != null:
		_impact_effect_pool.update(delta)
	_cooldown_remaining = maxf(0.0, _cooldown_remaining - delta)
	if lifecycle_state == LifecycleState.RAISING:
		_lifecycle_remaining = maxf(0.0, _lifecycle_remaining - delta)
		_apply_lifecycle_motion(true)
		if _lifecycle_remaining <= 0.0:
			lifecycle_state = LifecycleState.READY
			position = _lifecycle_origin
			visible = true
	elif lifecycle_state == LifecycleState.LOWERING:
		_lifecycle_remaining = maxf(0.0, _lifecycle_remaining - delta)
		_apply_lifecycle_motion(false)
		if _lifecycle_remaining <= 0.0:
			lifecycle_state = LifecycleState.HOLSTERED
			position = _lifecycle_origin
			visible = false
	elif lifecycle_state == LifecycleState.FIRING:
		lifecycle_state = LifecycleState.RECOVERING
	if lifecycle_state == LifecycleState.RECOVERING and _cooldown_remaining <= 0.0:
		lifecycle_state = LifecycleState.READY
	if is_reloading:
		_reload_remaining -= delta
		var duration := maxf(definition.reload_seconds, 0.01)
		var phase := clampf(1.0 - _reload_remaining / duration, 0.0, 1.0)
		if reload_motion != null:
			reload_motion.sample(phase, _reduced_motion())
		else:
			position = _reload_origin + Vector3(0.0, -sin(phase * PI) * 0.16, sin(phase * PI) * 0.08)
		if _reload_remaining <= 0.0:
			_complete_reload_step()

func configure(aim_camera: Camera3D, aim_component: AutoAimComponent, tactile: TactileFeedback, shared_impact_pool: ImpactEffectPool = null) -> void:
	camera = aim_camera
	auto_aim = aim_component
	feedback = tactile
	if _owns_impact_effect_pool and _impact_effect_pool != null:
		_impact_effect_pool.clear()
	_impact_effect_pool = shared_impact_pool
	_owns_impact_effect_pool = false
	if _impact_effect_pool == null:
		_ensure_impact_effect_pool()

func can_fire(secondary := false) -> bool:
	if not unlocked or not enabled or definition == null or camera == null or lifecycle_state != LifecycleState.READY or is_reloading:
		return false
	var cost := definition.ammo_per_secondary if secondary else definition.ammo_per_primary
	return _has_ammo(cost)

func fire_primary() -> bool:
	if not _begin_fire(false):
		return false
	_hitscan(definition.primary_damage, definition.range, 0.0, definition.knockback)
	return true

func fire_secondary() -> bool:
	if not _begin_fire(true):
		return false
	_hitscan(definition.secondary_damage, definition.range, 0.0, definition.knockback)
	return true

func add_ammo(amount: int) -> int:
	if definition == null or amount <= 0 or definition.magazine_size <= 0 or definition.infinite_reserve:
		return 0
	var previous := reserve_ammo
	reserve_ammo = mini(definition.reserve_capacity, reserve_ammo + amount)
	_emit_ammo_state()
	return reserve_ammo - previous


func set_ammo_state(loaded: int, reserve: int) -> bool:
	if definition == null:
		return false
	if loaded < 0 or reserve < 0:
		return false
	ammo = mini(loaded, definition.magazine_size)
	reserve_ammo = 0 if definition.infinite_reserve else mini(reserve, definition.reserve_capacity)
	_emit_ammo_state()
	return true

func request_reload() -> bool:
	if definition == null or is_reloading or ammo >= definition.magazine_size or definition.magazine_size <= 0:
		return false
	if not definition.infinite_reserve and reserve_ammo <= 0:
		return false
	is_reloading = true
	lifecycle_state = LifecycleState.RELOADING
	_reload_remaining = definition.reload_seconds
	_reload_origin = position
	reload_started.emit(self, definition.reload_seconds)
	return true

func cancel_reload() -> bool:
	if not is_reloading:
		return false
	is_reloading = false
	lifecycle_state = LifecycleState.READY if enabled else LifecycleState.HOLSTERED
	_reload_remaining = 0.0
	position = _reload_origin
	if reload_motion != null:
		reload_motion.reset_pose()
	reload_cancelled.emit(self)
	return true

func _complete_reload_step() -> void:
	var needed := definition.magazine_size - ammo
	var amount := 1 if definition.reload_per_round else needed
	if not definition.infinite_reserve:
		amount = mini(amount, reserve_ammo)
	ammo += amount
	if not definition.infinite_reserve:
		reserve_ammo -= amount
	reload_step.emit(self)
	_emit_ammo_state()
	if definition.reload_per_round and ammo < definition.magazine_size and (definition.infinite_reserve or reserve_ammo > 0):
		_reload_remaining = definition.reload_seconds
		return
	is_reloading = false
	lifecycle_state = LifecycleState.READY if enabled else LifecycleState.HOLSTERED
	position = _reload_origin
	if reload_motion != null:
		reload_motion.reset_pose()
	reload_finished.emit(self)

func _begin_fire(secondary: bool) -> bool:
	if not can_fire(secondary):
		if enabled and _cooldown_remaining <= 0.0:
			dry_fired.emit(self)
			if not is_reloading and definition != null and ammo <= 0:
				request_reload()
		return false
	var cost := definition.ammo_per_secondary if secondary else definition.ammo_per_primary
	if definition.ammo_type != "none":
		ammo -= cost
		_emit_ammo_state()
	_cooldown_remaining = definition.secondary_cooldown if secondary else definition.primary_cooldown
	lifecycle_state = LifecycleState.FIRING
	_trigger_landed = false
	fired.emit(self, secondary)
	_flash_muzzle()
	return true

func _has_ammo(cost: int) -> bool:
	return ammo >= cost

func _emit_ammo_state() -> void:
	ammo_changed.emit(ammo, definition.magazine_size)
	ammo_state_changed.emit(ammo, definition.magazine_size, reserve_ammo, definition.infinite_reserve)

func _aim_direction(range_limit: float) -> Vector3:
	if auto_aim != null:
		return auto_aim.get_aim_direction(camera, range_limit)
	return -camera.global_basis.z.normalized()

func _hitscan(damage: float, range_limit: float, spread_degrees: float, knockback: float) -> Dictionary:
	var direction := _aim_direction(range_limit)
	if spread_degrees > 0.0:
		direction = _spread_direction(direction, spread_degrees)
	var from := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * range_limit)
	query.exclude = [_find_player_rid()]
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	_shot_sequence += 1
	var event := CombatFeedbackEvent.new()
	event.shot_id = _shot_sequence
	event.weapon_id = definition.id
	event.origin = from
	event.damage = damage
	if hit.is_empty():
		event.destination = from + direction * range_limit
		event.hit_type = CombatFeedbackEvent.HitType.MISS
		_emit_feedback(event)
		return hit
	var impact_position: Vector3 = hit.get("position", from + direction * range_limit)
	var impact_normal: Vector3 = hit.get("normal", -direction)
	var target := _find_damage_receiver(hit.get("collider"))
	event.destination = impact_position
	event.surface_type = _surface_type(hit.get("collider"))
	event.target = target
	if target != null:
		var destructible := not target.is_in_group(&"enemies") and target.get("is_dead") == null
		if target.has_method("apply_damage"):
			target.apply_damage(damage, get_parent(), hit.get("position", Vector3.ZERO))
		elif target.has_method("damage"):
			target.damage(damage)
		hit_confirmed.emit(target, damage)
		event.hit_type = CombatFeedbackEvent.HitType.DESTRUCTIBLE if destructible else CombatFeedbackEvent.HitType.ENEMY
		event.killed = target.get("is_dead") == true
		event.first_damage_contact = not _trigger_landed
		_trigger_landed = true
		_emit_feedback(event)
		_spawn_impact_marker(impact_position, impact_normal, event.legacy_kind())
		if knockback > 0.0 and target.has_method("apply_knockback"):
			target.apply_knockback(direction * knockback)
	else:
		event.hit_type = CombatFeedbackEvent.HitType.WORLD
		_emit_feedback(event)
		_spawn_impact_marker(impact_position, impact_normal, &"world")
	return hit


func _emit_feedback(event: CombatFeedbackEvent) -> void:
	feedback_resolved.emit(event)
	shot_resolved.emit(event.legacy_kind(), event.destination)


func finish_spawn_equip(equipped: bool) -> void:
	# Deployment starts with the selected weapon already in hand. Normal
	# in-mission weapon switches still use the full raise and lower lifecycle.
	_enabled = equipped
	_lifecycle_remaining = 0.0
	lifecycle_state = LifecycleState.READY if equipped else LifecycleState.HOLSTERED
	position = _reload_origin
	visible = equipped


func request_raise() -> void:
	if not enabled:
		enabled = true


func request_lower() -> void:
	if enabled:
		enabled = false


func _start_lifecycle(state: LifecycleState) -> void:
	match state:
		LifecycleState.RAISING:
			_lifecycle_remaining = _feel_raise_seconds()
			_lifecycle_origin = _reload_origin
			if _lifecycle_remaining <= 0.0:
				lifecycle_state = LifecycleState.READY
				position = _lifecycle_origin
				visible = true
			else:
				lifecycle_state = LifecycleState.RAISING
				visible = true
				_apply_lifecycle_motion(true)
		LifecycleState.LOWERING:
			_lifecycle_remaining = _feel_lower_seconds()
			_lifecycle_origin = _reload_origin
			if _lifecycle_remaining <= 0.0:
				lifecycle_state = LifecycleState.HOLSTERED
				position = _lifecycle_origin
				visible = false
			else:
				lifecycle_state = LifecycleState.LOWERING
				visible = true
		_:
			return


func _apply_lifecycle_motion(raising: bool) -> void:
	if _reduced_motion():
		position = _lifecycle_origin
		return
	var duration := _feel_raise_seconds() if raising else _feel_lower_seconds()
	var progress := 1.0 if duration <= 0.0 else clampf(1.0 - _lifecycle_remaining / duration, 0.0, 1.0)
	var eased := smoothstep(0.0, 1.0, progress)
	var drop := (1.0 - eased) if raising else eased
	position = _lifecycle_origin + Vector3(0.0, -0.34 * drop, 0.08 * drop)


func _feel_raise_seconds() -> float:
	if definition == null or definition.feel == null:
		return 0.0
	return maxf(definition.feel.raise_seconds, 0.0)


func _feel_lower_seconds() -> float:
	if definition == null or definition.feel == null:
		return 0.0
	return maxf(definition.feel.lower_seconds, 0.0)


func _surface_type(collider: Variant) -> StringName:
	var node := collider as Node
	while node != null:
		if node.has_meta(&"surface_type"): return StringName(String(node.get_meta(&"surface_type")))
		for type in [&"metal", &"wood", &"glass", &"water", &"soil", &"concrete", &"shield"]:
			if node.is_in_group(type): return type
		node = node.get_parent()
	return &"flesh" if collider is Node and (collider as Node).is_in_group(&"enemies") else &"concrete"

func _spread_direction(forward: Vector3, spread_degrees: float) -> Vector3:
	var cone := tan(deg_to_rad(spread_degrees))
	var right := camera.global_basis.x.normalized()
	var up := camera.global_basis.y.normalized()
	return (forward + right * randf_range(-cone, cone) + up * randf_range(-cone, cone)).normalized()

func _find_damage_receiver(value: Variant) -> Node:
	var node := value as Node
	while node != null:
		if node.has_method("apply_damage") or node.has_method("damage"):
			return node
		node = node.get_parent()
	return null

func _find_player_rid() -> RID:
	var node := get_parent()
	while node != null:
		if node is CollisionObject3D:
			return node.get_rid()
		node = node.get_parent()
	return RID()

func _flash_muzzle() -> void:
	var burst := get_node_or_null("MuzzleBurst") as GeometryInstance3D
	if muzzle_flash == null and burst == null:
		return
	_muzzle_flash_generation += 1
	if muzzle_flash != null and not _reduced_flashes():
		muzzle_flash.visible = true
	if burst != null:
		burst.visible = true
		burst.scale = Vector3.ONE * randf_range(0.85, 1.2)
		burst.rotation.z = randf_range(0.0, TAU)
	if _muzzle_timer != null:
		_muzzle_timer.start()


func _hide_muzzle_flash() -> void:
	if is_instance_valid(muzzle_flash):
		muzzle_flash.visible = false
	var burst := get_node_or_null("MuzzleBurst") as GeometryInstance3D
	if burst != null:
		burst.visible = false

func _spawn_impact_marker(position_value: Vector3, normal: Vector3, kind: StringName) -> void:
	if not is_inside_tree():
		return
	_ensure_impact_effect_pool()
	var parent := get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	_impact_effect_pool.spawn_marker(parent, position_value, normal, kind == &"enemy")
	if kind == &"enemy":
		_spawn_enemy_hit_pop(position_value, normal, parent)


func _spawn_enemy_hit_pop(position_value: Vector3, normal: Vector3, parent: Node) -> Node3D:
	if not is_instance_valid(parent):
		return null
	_ensure_impact_effect_pool()
	return _impact_effect_pool.spawn_enemy_hit_pop(parent, position_value, normal, _reduced_flashes())


func _ensure_impact_effect_pool() -> void:
	if _impact_effect_pool != null:
		return
	_impact_effect_pool = ImpactEffectPool.new()
	_impact_effect_pool.prewarm()
	_owns_impact_effect_pool = true


func _reduced_flashes() -> bool:
	if not is_inside_tree(): return false
	var settings := get_node_or_null("/root/SettingsManager")
	return settings != null and bool(settings.get_value(&"video", &"reduced_flashes", false))


func _reduced_motion() -> bool:
	if not is_inside_tree(): return false
	var settings := get_node_or_null("/root/SettingsManager")
	return settings != null and bool(settings.get_value(&"accessibility", &"reduced_motion", false))
