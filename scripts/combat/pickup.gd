class_name CombatPickup
extends Area3D

signal collected(pickup: CombatPickup, collector: Node, message: String)

@export var definition: PickupDefinition
@export var spin_speed := 1.7
@export var bob_height := 0.12
@export var bob_speed := 2.4

const SUPPLIES := preload("res://assets/models/props/blue_hour_supplies.glb")
const ENAMEL := preload("res://assets/materials/blue_hour_supplies/enamel.tres")
static var _supply_meshes: Dictionary[String, Mesh] = {}
var _settings: Node
var _anchor := Vector3.ZERO
var _time := 0.0
var _available := true
var _collecting := false
var _respawn_timer: Timer
var _visual_nodes: Array[Node3D] = []
var _visual_anchors: Dictionary = {}

static func dress(model: MeshInstance3D, id: String) -> void:
	if _supply_meshes.is_empty():
		var source := SUPPLIES.instantiate()
		for piece: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
			_supply_meshes[String(piece.name)] = piece.mesh
		source.free()
	if not _supply_meshes.has(id):
		return
	model.mesh = _supply_meshes[id]
	model.material_override = ENAMEL
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.visibility_range_end = 48.0
	model.visibility_range_end_margin = 3.0


func _ready() -> void:
	_settings = get_node_or_null("/root/SettingsManager") if is_inside_tree() else null
	if definition != null and has_node("Mesh"):
		dress($Mesh, definition.resource_path.get_file().get_basename())
	_anchor = position
	# All current level floors meet at y=0. Keep a readable minimum even if an
	# authored spawn was accidentally placed inside the floor.
	_anchor.y = maxf(_anchor.y, 0.72)
	position = _anchor
	for child in get_children():
		# Light follows availability through parent visibility. Keep its volume
		# fixed as the prop floats so it doesn't dirty the light grid every tick.
		if child is OmniLight3D:
			child.distance_fade_enabled = true
			child.distance_fade_begin = 12.0
			child.distance_fade_length = 8.0
		elif child is Node3D and not child is CollisionShape3D:
			var visual := child as Node3D
			_visual_nodes.append(visual)
			_visual_anchors[visual] = visual.position
	monitoring = true
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	if not _available:
		return
	var still := _settings != null and bool(_settings.get_value(&"accessibility", &"reduced_motion", false))
	if still:
		delta = 0.0
	_time += delta
	var bob_offset := Vector3.UP * sin(_time * bob_speed) * bob_height
	for visual in _visual_nodes:
		if not is_instance_valid(visual):
			continue
		visual.rotation.y = 0.0 if still else sin(_time * spin_speed) * 0.62
		visual.position = (_visual_anchors.get(visual, Vector3.ZERO) as Vector3) + (Vector3.ZERO if still else bob_offset)

func _physics_process(_delta: float) -> void:
	if not _available:
		return
	# Polling makes collection reliable when an Area begins overlapped, a frame is
	# dropped, or the player crosses the edge between body-enter notifications.
	for body in get_overlapping_bodies():
		if try_collect(body):
			return
	var registry := get_node_or_null("/root/WorldRegistry")
	var player: Node3D = registry.primary_player() if registry != null else null
	if player != null and global_position.distance_to(player.global_position) <= 1.35:
		try_collect(player)

func try_collect(collector: Node) -> bool:
	if not _available or _collecting or definition == null:
		return false
	# Collector callbacks can emit signals synchronously, before their result is
	# known. Reserve this attempt without consuming a rejected grant.
	_collecting = true
	var applied := false
	match definition.kind:
		PickupDefinition.Kind.HEALTH:
			if collector.has_method("heal"):
				collector.heal(_scaled_amount())
				applied = true
		PickupDefinition.Kind.ARMOR:
			if collector.has_method("add_armor"):
				collector.add_armor(_scaled_amount())
				applied = true
		PickupDefinition.Kind.AMMO:
			if collector.has_method("add_ammo"):
				collector.add_ammo(definition.ammo_type, _scaled_ammo())
				applied = true
		PickupDefinition.Kind.WEAPON:
			if collector.has_method("unlock_weapon"):
				collector.unlock_weapon(definition.ammo_type)
				applied = true
		PickupDefinition.Kind.FULL_RESTORE:
			if collector.has_method("restore_full"):
				collector.restore_full()
				applied = true
		_:
			if collector.has_method("receive_pickup_effect"):
				applied = collector.receive_pickup_effect(definition.kind, definition.amount)
	_collecting = false
	if not applied:
		return false
	# Polling, another overlapping body, or a collected listener must not grant
	# the same availability window again, even before deferred physics changes.
	_available = false
	collected.emit(self, collector, definition.message)
	_consume()
	return true

func _on_body_entered(body: Node) -> void:
	try_collect(body)


func _scaled_amount() -> float:
	var profile := _difficulty_profile()
	return profile.scaled_pickup_amount(definition.amount) if profile != null else definition.amount


func _scaled_ammo() -> int:
	var profile := _difficulty_profile()
	return profile.scaled_pickup_ammo(int(definition.amount)) if profile != null else int(definition.amount)


func _difficulty_profile() -> DifficultyProfile:
	# Unit-authored and editor-preview pickups can be queried before entering a
	# SceneTree. Absolute autoload lookup is invalid in that state, so preserve
	# the authored amount until the pickup belongs to a live run.
	if not is_inside_tree():
		return null
	var game_state := get_node_or_null("/root/GameState")
	if game_state != null and game_state.has_method("get_difficulty_profile"):
		return game_state.get_difficulty_profile()
	return null

func _consume() -> void:
	_available = false
	visible = false
	# Collection may occur inside Area3D.body_entered, where changing the
	# physics monitoring state synchronously is forbidden. _available is the
	# immediate guard until the deferred state change is applied.
	set_deferred("monitoring", false)
	if definition.respawns:
		if _respawn_timer == null:
			_respawn_timer = Timer.new()
			_respawn_timer.name = "RespawnTimer"
			_respawn_timer.one_shot = true
			_respawn_timer.timeout.connect(_respawn)
			add_child(_respawn_timer)
		_respawn_timer.start(maxf(definition.respawn_seconds, 0.001))
	else:
		queue_free()


func _respawn() -> void:
	_available = true
	visible = true
	set_deferred("monitoring", true)
