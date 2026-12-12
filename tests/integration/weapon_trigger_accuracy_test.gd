extends SceneTree
## Uses production hitscan pellets, burst timing, projectiles, and results UI.

class DamageTarget extends StaticBody3D:
	var contacts := 0

	func apply_damage(_amount: float, _source: Node, _position: Vector3) -> void:
		contacts += 1


const PLAYER := preload("res://scenes/player/cobie_player.tscn")
const VICTORY := preload("res://scenes/ui/victory_screen.tscn")
var failures: Array[String] = []
var fixture: Node3D
var game_state: Node
var player: CobiePlayer


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game_state = root.get_node("GameState")
	game_state.begin_run(&"episode_1_level_1")
	fixture = Node3D.new()
	root.add_child(fixture)
	current_scene = fixture
	player = PLAYER.instantiate() as CobiePlayer
	fixture.add_child(player)
	player.set_physics_process(false)
	var broad_target := _target(Vector3(0, 1.56, -5), Vector3(5, 4, 1))
	var barkshot := player.weapons[1]
	await _equip(barkshot)
	_expect(barkshot.fire_primary(), "Production Barkshot fires at the broad damage receiver")
	var pellet_contacts := broad_target.contacts
	_expect(pellet_contacts > 1 and game_state.run_stats.shots_fired == 1 and game_state.run_stats.shots_hit == 1, "Multiple real pellets credit one landed trigger")
	_expect(game_state.run_stats.damage_contacts == pellet_contacts, "Raw pellet contacts remain available")
	player.rotation.y = PI
	await create_timer(barkshot.definition.primary_cooldown + 0.15).timeout
	_expect(barkshot.fire_primary(), "Second production Barkshot trigger fires into empty space")
	_expect(game_state.run_stats.shots_fired == 2 and game_state.run_stats.shots_hit == 1, "Miss advances the trigger count without a hit")
	var victory := VICTORY.instantiate() as VictoryScreen
	fixture.add_child(victory)
	var summary: Dictionary = game_state.run_stats.duplicate(true)
	summary["level_id"] = &"episode_1_level_1"
	victory.show_summary(summary)
	_expect((victory.get_node("%AccuracyValue") as Label).text == "50%", "Victory displays one landed trigger in two as 50%")
	victory.queue_free()

	player.rotation.y = 0
	var pawstol := player.weapons[0]
	await _equip(pawstol)
	var before_burst := broad_target.contacts
	_expect(pawstol.fire_secondary(), "Production Pawstol fires a bark burst")
	await create_timer(0.22).timeout
	_expect(broad_target.contacts - before_burst == 3 and game_state.run_stats.shots_fired == 3 and game_state.run_stats.shots_hit == 2, "Three burst rounds credit one landed trigger")
	broad_target.queue_free()
	await process_frame

	var fetch := player.weapons[2] as FetchLauncher
	await _equip(fetch)
	var left := _target(Vector3(-0.9, 1.56, -5), Vector3(0.5, 1, 0.5))
	var right := _target(Vector3(0.9, 1.56, -5), Vector3(0.5, 1, 0.5))
	await physics_frame
	_expect(fetch.fire_primary(), "Production Fetch Launcher fires a ball")
	var ball := fetch.latest_projectile
	if is_instance_valid(ball):
		# Stage the launch's actual projectile between two real colliders. The
		# production splash query and damage-contact signal do the accounting.
		ball.global_position = Vector3(0, 1.56, -5)
		ball.explode()
	_expect(left.contacts == 1 and right.contacts == 1, "One projectile delivers real splash damage to two receivers")
	_expect(game_state.run_stats.shots_fired == 4 and game_state.run_stats.shots_hit == 3, "Two splash contacts credit one landed trigger")
	_expect(game_state.run_stats.damage_contacts == pellet_contacts + 5, "Pellet, burst, and splash contacts are retained separately")
	_expect(int(game_state.local_metrics.weapon_hits.get("fetch_launcher", 0)) == 2, "Raw splash contacts remain available for weapon challenges")
	print("TRIGGER ACCURACY | shots=%s | landed=%s | raw=%s" % [game_state.run_stats.shots_fired, game_state.run_stats.shots_hit, game_state.run_stats.damage_contacts])
	fixture.queue_free()
	await create_timer(0.35).timeout
	for failure in failures:
		push_error(failure)
	print("WEAPON TRIGGER ACCURACY: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)


func _equip(weapon: WeaponBase) -> void:
	player.unlock_weapon(weapon.definition.display_name)
	for tick in 100:
		player._process_weapon_selection_queue()
		if weapon.lifecycle_state == WeaponBase.LifecycleState.READY:
			return
		await process_frame
	_expect(false, weapon.definition.display_name + " equips through the real player selection queue")


func _target(point: Vector3, size: Vector3) -> DamageTarget:
	var target := DamageTarget.new()
	target.position = point
	target.collision_layer = 4 # Enemies layer used by Fetch's blast query.
	target.add_to_group(&"enemies")
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	target.add_child(collision)
	fixture.add_child(target)
	return target


func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
