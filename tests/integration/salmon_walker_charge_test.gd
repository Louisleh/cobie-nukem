extends SceneTree

# Exercise the production Walker physics with real body collision. Only projectile
# creation is counted, keeping delayed-barrage checks independent of pool state.
class WalkerProbe extends AnimalControlWalker:
	var fired_bolts := 0

	func _spawn_projectile(_scene: PackedScene, _speed: float, _splash_radius := 0.0) -> Node3D:
		fired_bolts += 1
		return null


class TargetProbe extends CharacterBody3D:
	var is_dead := false
	var hit_count := 0
	var damage_received := 0.0

	func apply_damage(amount: float, _source: Node = null, _position := Vector3.ZERO) -> float:
		hit_count += 1
		damage_received += amount
		return amount


const WALKER_SCENE := preload("res://scenes/enemies/animal_control_walker.tscn")
const PROFILE := preload("res://resources/enemies/walker_combat_profile.tres")
const STEP := 1.0 / 60.0
var failures: Array[String] = []
var arena: Node3D
var walker: WalkerProbe
var target: TargetProbe


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_validate_profile()
	await _test_committed_dodge_and_duration()
	await _test_contact_and_one_hit()
	await _test_cover()
	await _test_phase_pursuit()
	await _test_interruptions_and_reset()
	await _test_followup_cancellation()
	await _test_authored_health_phases()
	await _test_first_attacks_survive_sustained_fire()
	await _test_unreachable_target_uses_timeout()
	await _test_reduced_flash_effect()
	await process_frame
	if failures.is_empty():
		print("SALMON WALKER CHARGE TEST: PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _validate_profile() -> void:
	_expect(PROFILE.validate().is_empty(), "authored charge profile validates")
	var invalid := PROFILE.duplicate(true) as WalkerCombatProfile
	invalid.charge_duration = NAN
	invalid.charge_recovery_seconds = -1.0
	invalid.charge_contact_distance = 10.0
	invalid.charge_damage_multiplier = INF
	_expect(invalid.validate().size() == 4, "nonfinite/unbounded charge tuning is rejected")


func _fixture(target_position: Vector3 = Vector3(0.0, 0.0, -4.5)) -> void:
	arena = Node3D.new()
	root.add_child(arena)
	target = TargetProbe.new()
	target.collision_layer = 2 # Player, matching project.godot's named layer.
	target.collision_mask = 0
	var target_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	target_shape.shape = capsule
	target_shape.position.y = 0.9
	target.add_child(target_shape)
	arena.add_child(target)
	target.position = target_position
	# Preserve the production scene's body shape and telegraph, replacing only
	# the projectile seam before _ready runs.
	var instance := WALKER_SCENE.instantiate() as AnimalControlWalker
	var definition := instance.definition
	var target_height := instance.target_height
	instance.set_script(WalkerProbe)
	walker = instance as WalkerProbe
	walker.definition = definition
	walker.combat_profile = PROFILE
	walker.target_height = target_height
	walker.death_linger_seconds = 2.8
	walker.uses_gravity = false
	arena.add_child(walker)
	walker.set_physics_process(false)
	walker.set_target(target)
	walker._set_boss_phase(AnimalControlWalker.BossPhase.CHARGE)
	await physics_frame


func _step(count: int = 1) -> void:
	for _index in count:
		await physics_frame
		walker._physics_process(STEP)


func _launch() -> void:
	walker._begin_attack()
	await _finish_telegraph()


func _finish_telegraph() -> void:
	for _index in ceili(walker.definition.telegraph_seconds / STEP) + 2:
		await _step()
		if walker._attack_committed:
			break
	_expect(walker._attack_committed and walker._charge_remaining > 0.0, "telegraph launches a timed charge")


func _cleanup() -> void:
	arena.queue_free()
	await process_frame
	await process_frame


func _has_token() -> bool:
	var pressure := root.get_node("CombatPressure")
	return pressure._tokens.has(walker.get_instance_id())


func _test_committed_dodge_and_duration() -> void:
	await _fixture()
	var tell: Array = []
	walker.telegraph_started.connect(func(kind: StringName, duration: float) -> void: tell.assign([kind, duration]))
	walker._begin_attack()
	_expect(walker.get_node("Telegraph").visible, "charge keeps its visible telegraph")
	_expect(tell.size() == 2 and tell[0] == &"walker_charge" and is_equal_approx(tell[1], PROFILE.phase_telegraph_seconds_for_phase(2)), "charge preserves the named telegraph/caption signal and authored warning duration")
	var heading := walker.rotation.y
	target.position.x = 4.0
	await _finish_telegraph()
	_expect(walker.position.length() < 0.01, "telegraph is stationary and never inflicts remote melee damage")
	_expect(not walker.get_node("Telegraph").visible, "telegraph closes when charge travel begins")
	_expect(target.hit_count == 0, "launch does not remotely hit a target within the old 10m damage range")
	var initial := walker.position
	await _step(4)
	var first := walker.position
	await _step(4)
	_expect(first.z < initial.z - 0.2 and walker.position.z < first.z - 0.2, "charge advances across multiple physics ticks")
	_expect(absf(walker.position.x) < 0.01 and is_equal_approx(walker.rotation.y, heading), "charge retains the telegraph heading after a strafe")
	await _step(40)
	_expect(target.hit_count == 0, "strafing out of the committed lane dodges the entire charge")
	var recovered_position := walker.position
	_expect(walker._charge_remaining == 0.0 and walker._charge_recovery_remaining > 0.0, "timed travel ends in recovery")
	_expect(_has_token(), "recovery retains the attack token")
	await _step(10)
	_expect(walker.position.is_equal_approx(recovered_position), "recovery does not drift")
	await _step(40)
	_expect(walker.state == EnemyAgent.State.CHASE and not _has_token(), "bounded recovery releases attack pressure")
	await _cleanup()


func _test_contact_and_one_hit() -> void:
	await _fixture()
	walker._damage_scale = 0.5
	await _launch()
	_expect(target.hit_count == 0, "target outside contact range is unharmed at launch")
	await _step(25)
	_expect(target.hit_count == 1, "charge damages a target reached by physical movement once")
	_expect(is_equal_approx(target.damage_received, walker.definition.attack_damage * 0.5 * PROFILE.charge_damage_multiplier), "charge respects difficulty damage scaling")
	_expect(walker.position.distance_to(target.position) <= PROFILE.charge_contact_distance + 0.1, "charge damage occurs only at genuine contact/proximity")
	await _step(20)
	_expect(target.hit_count == 1, "sustained proximity cannot deal a second hit in one attack")
	await _cleanup()


func _test_cover() -> void:
	await _fixture()
	var wall := StaticBody3D.new()
	wall.collision_layer = 1 # World, matching project.godot's named layer.
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8.0, 6.0, 0.3)
	shape.shape = box
	wall.add_child(shape)
	arena.add_child(wall)
	wall.position = Vector3(0.0, 2.0, -2.0)
	await physics_frame
	await _launch()
	await _step(12)
	_expect(walker.position.z > -0.8, "world cover physically stops charge travel")
	_expect(walker._charge_remaining == 0.0 and walker._charge_recovery_remaining > 0.0, "wall collision immediately enters recovery")
	_expect(target.hit_count == 0, "charge cannot damage through cover")
	# Also check LOS at proximity: a thin wall must block damage even when the
	# target is inside the configured contact envelope.
	walker.position = Vector3.ZERO
	target.position = Vector3(0.0, 0.0, -1.8)
	wall.position.z = -0.9
	await physics_frame
	walker._charge_hit = false
	walker._try_charge_damage(false)
	_expect(target.hit_count == 0, "line of sight blocks even proximity damage")
	await _cleanup()


func _test_phase_pursuit() -> void:
	var approach := PROFILE.phase_attack_range(AnimalControlWalker.BossPhase.CHARGE) + 1.0
	await _fixture(Vector3(0.0, 0.0, -approach))
	walker._set_boss_phase(AnimalControlWalker.BossPhase.EXPOSED_CORE)
	walker.definition.preferred_distance = 7.0
	walker.definition.retreat_distance = 4.5
	walker._set_boss_phase(AnimalControlWalker.BossPhase.CHARGE)
	walker._set_state(EnemyAgent.State.CHASE)
	await _step(10)
	_expect(walker.position.z < -0.1 and absf(walker.position.x) < 0.01, "charge phase pursues a target one metre beyond its authored range")
	await _step(35)
	_expect(walker.state == EnemyAgent.State.ATTACK, "pursuit reaches and starts a charge telegraph")
	await _cleanup()


func _test_interruptions_and_reset() -> void:
	for interruption in ["hurt", "stun", "distract", "phase", "target_lost", "death", "reset"]:
		await _fixture()
		await _launch()
		await _step(2)
		_expect(_has_token(), "%s owns attack pressure before interruption" % interruption)
		match interruption:
			"hurt": walker.apply_damage(1.0)
			"stun": walker.stun()
			"distract": walker.distract(Vector3.RIGHT, 0.5)
			"phase": walker._set_boss_phase(AnimalControlWalker.BossPhase.FINAL_VULNERABILITY)
			"target_lost":
				target.is_dead = true
				await _step()
			"death": walker._die(null)
			"reset":
				arena.remove_child(walker)
		_expect(not _has_token(), "%s releases the attack token" % interruption)
		if interruption != "reset":
			_expect(walker._charge_remaining == 0.0 and walker._charge_recovery_remaining == 0.0 and walker._charge_direction == Vector3.ZERO, "%s clears committed charge state" % interruption)
			_expect(walker.velocity == Vector3.ZERO, "%s clears charge momentum" % interruption)
		else:
			walker.free()
		await _cleanup()


func _test_followup_cancellation() -> void:
	for cancellation in ["none", "phase", "hurt", "death", "reset"]:
		await _fixture()
		walker._set_boss_phase(AnimalControlWalker.BossPhase.EXPOSED_CORE)
		walker._perform_attack()
		_expect(walker.fired_bolts == 1, "exposed barrage fires its initial bolt")
		match cancellation:
			"phase": walker._set_boss_phase(AnimalControlWalker.BossPhase.CHARGE)
			"hurt": walker.apply_damage(1.0)
			"death": walker._die(null)
			"reset":
				walker.queue_free()
		await create_timer(PROFILE.followup_bolt_delay + 0.05).timeout
		if cancellation != "reset":
			_expect(walker.fired_bolts == (2 if cancellation == "none" else 1), "%s has the correct delayed-bolt count" % cancellation)
			_expect(walker.get_node_or_null("FollowupBoltTimer") == null, "%s leaves no followup timer" % cancellation)
		else:
			_expect(not is_instance_valid(walker), "reset safely removes a Walker with a pending barrage")
		await _cleanup()


func _test_authored_health_phases() -> void:
	await _fixture()
	walker._set_boss_phase(AnimalControlWalker.BossPhase.CANNONS)
	walker.target = null
	for expected in [AnimalControlWalker.BossPhase.EXPOSED_CORE, AnimalControlWalker.BossPhase.CHARGE, AnimalControlWalker.BossPhase.FINAL_VULNERABILITY, AnimalControlWalker.BossPhase.DEFEATED]:
		walker.apply_damage(10000.0)
		_expect(walker.boss_phase == expected, "ordinary damage advances exactly one authored phase")
	_expect(walker.is_dead and walker.health == 0.0, "ordinary weapons finish the final vulnerability phase")
	await _cleanup()
	# Effects have bounded lifetimes and are independent of the removed actor.
	await create_timer(3.1).timeout


func _test_first_attacks_survive_sustained_fire() -> void:
	await _fixture()
	walker._set_boss_phase(AnimalControlWalker.BossPhase.CANNONS)
	var attacks: Array[StringName] = []
	walker.attack_fired.connect(func(kind: StringName) -> void: attacks.append(kind))

	walker.apply_damage(10000.0)
	_expect(walker.apply_damage(19.0) > 0.0, "Damage still lands throughout the exposed-core phase")
	walker.apply_damage(10000.0)
	_expect(walker.boss_phase == AnimalControlWalker.BossPhase.EXPOSED_CORE, "Burst damage stops at the floor while the first barrage starts")
	for _frame in ceili(PROFILE.phase_opening_timeout / STEP):
		walker.apply_damage(10000.0)
		await _step()
		if walker.boss_phase == AnimalControlWalker.BossPhase.CHARGE:
			break
	_expect(walker.fired_bolts == 2 and attacks.has(&"core_barrage"), "Initial and follow-up bolts fire despite sustained damage")
	_expect(walker.boss_phase == AnimalControlWalker.BossPhase.CHARGE, "Completed barrage immediately opens the next phase at its damage floor")

	target.position = walker.position + Vector3(0.0, 0.0, -10.0)
	var dodged := false
	var recovered := false
	for _frame in ceili(PROFILE.phase_opening_timeout / STEP):
		walker.apply_damage(10000.0)
		await _step()
		if walker._charge_remaining > 0.0 and not dodged:
			target.position.x += 4.0
			dodged = true
		if walker._charge_recovery_remaining > 0.0:
			recovered = true
		if walker.boss_phase == AnimalControlWalker.BossPhase.FINAL_VULNERABILITY:
			break
	_expect(attacks.has(&"walker_charge") and dodged and recovered, "The first charge launches, can be dodged and completes its recovery under sustained fire")
	_expect(target.hit_count == 0, "Walking off the committed line avoids damage")
	_expect(walker.boss_phase == AnimalControlWalker.BossPhase.FINAL_VULNERABILITY, "Final vulnerability begins after charge recovery")
	await _cleanup()


func _test_unreachable_target_uses_timeout() -> void:
	await _fixture(Vector3(200.0, 0.0, 0.0))
	walker._set_boss_phase(AnimalControlWalker.BossPhase.CANNONS)
	walker.apply_damage(10000.0)
	walker.apply_damage(10000.0)
	await _step(5)
	_expect(walker.boss_phase == AnimalControlWalker.BossPhase.EXPOSED_CORE, "Out-of-range target does not bypass the initial attack opportunity")
	await _step(ceili(PROFILE.phase_opening_timeout / STEP))
	_expect(walker.boss_phase == AnimalControlWalker.BossPhase.CHARGE and walker.fired_bolts == 0, "Unable-to-attack Walker yields the earned phase at a bounded deadline")
	await _cleanup()


func _test_reduced_flash_effect() -> void:
	await _fixture()
	var settings := root.get_node("SettingsManager")
	var previous := bool(settings.get_value(&"video", &"reduced_flashes", false))
	settings.set_value(&"video", &"reduced_flashes", true)
	var effect := AnimalControlWalker.WalkerDefeatEffect.spawn(walker)
	var core := effect.get_node("CoreBurst") as MeshInstance3D
	var material := core.material_override as StandardMaterial3D
	_expect(material.albedo_color.a <= 0.2 and is_zero_approx(material.emission_energy_multiplier), "Reduced flash core is visibly translucent and has zero emissive energy")
	_expect(effect.get_node_or_null("ExplosionKeyLight") == null and effect.get_node_or_null("Fragment08") == null, "Reduced flash omits the light and limits fragment count")
	var ring := effect.get_node("Shockwave00") as MeshInstance3D
	_expect(ring.mesh is TorusMesh, "A hollow ground ring leaves the chassis visible")
	effect.queue_free()
	settings.set_value(&"video", &"reduced_flashes", previous)
	await _cleanup()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
