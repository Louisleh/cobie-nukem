extends "res://tests/smoke/salmon_player_route_attempt.gd"
## Passive observer on the existing ordinary-input route controller.
var intervals := {}
var active_window := ""
var last_render_usec := 0
var samples_by_zone := {}
var claimed_time := -1.0

func _initialize() -> void:
	node_added.connect(_observe_added)
	super._initialize()

func _observe_added(node: Node) -> void:
	if node is AnimalControlWalker:
		node.boss_phase_changed.connect(func(old: int, next: int):
			_note("phase", [AnimalControlWalker.BossPhase.keys()[old], AnimalControlWalker.BossPhase.keys()[next]]))
		node.attack_fired.connect(func(kind: StringName): _note("walker_attack", [kind]))
		node.walker_defeated.connect(func(): _note("walker_defeated", []))
	elif node is GoldenBallFinale:
		node.claimed.connect(func(_who: Node):
			claimed_time = _elapsed
			_note("ball_claim", []))
	elif node is WeaponBase:
		node.fired.connect(func(weapon: WeaponBase, secondary: bool):
			_note("shot", [weapon.definition.id, secondary]))
	elif node is EpisodeOneLevel:
		node.objective_changed.connect(func(message: String): _note("objective", [message]))
		node.checkpoint_activated.connect(func(id: StringName, _pos: Vector3): _note("checkpoint", [id]))
		node.secret_found.connect(func(id: StringName, _title: String, _found: int, _total: int): _note("secret", [id]))
	elif node is HealthArmor:
		node.damaged.connect(func(_amount: float, hp: float, armor: float, _source: Node):
			_note("damage", [hp, armor]))

func _process(_delta: float) -> bool:
	var now := Time.get_ticks_usec()
	if _active and is_instance_valid(_level):
		var zone := String(_level.current_zone)
		if active_window == zone and last_render_usec > 0:
			if not samples_by_zone.has(zone):
				samples_by_zone[zone] = []
			samples_by_zone[zone].append((now - last_render_usec) / 1000.0)
		active_window = zone
	last_render_usec = now
	return false

func _note(kind: String, details: Array) -> void:
	print("ASSESS_EVENT ", JSON.stringify({"s": snappedf(_elapsed, 0.001), "type": kind, "detail": details}))

func _finish(result: String, reason: String, exit_code: int) -> void:
	for zone in samples_by_zone:
		var values: Array = samples_by_zone[zone]
		values.sort()
		var n := values.size()
		var over := values.filter(func(ms): return ms > 100).size()
		print("ASSESS_NATIVE_FRAMES ", JSON.stringify({"zone": zone, "frames": n, "median_ms": values[ceili(n * 0.50) - 1], "p95_ms": values[ceili(n * 0.95) - 1], "p99_ms": values[ceili(n * 0.99) - 1], "max_ms": values.back(), "over100": over}))
	print("ASSESS_ROUTE_END ", JSON.stringify({"window": str(root.size), "texture": str(root.get_texture().get_size()), "driver": RenderingServer.get_current_rendering_method(), "claim_to_finish_sim_s": _elapsed - claimed_time if claimed_time >= 0 else -1}))
	super._finish(result, reason, exit_code)
