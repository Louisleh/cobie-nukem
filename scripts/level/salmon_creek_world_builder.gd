class_name SalmonCreekWorldBuilder
extends Node

signal facility_sound(id: StringName, at: Vector3)

const DoorScene = preload("res://scenes/interactables/level_door.tscn")
const SwitchScene = preload("res://scenes/interactables/level_switch.tscn")
const SignScene = preload("res://scenes/interactables/narrative_sign.tscn")
const WallScene = preload("res://scenes/interactables/breakable_secret_wall.tscn")
const CheckpointScene = preload("res://scenes/interactables/level_checkpoint.tscn")
const ZoneScene = preload("res://scenes/interactables/zone_trigger.tscn")
const BallReturnScene = preload("res://scenes/interactables/ball_return_secret.tscn")
const GoldenBallScene = preload("res://scenes/interactables/salmon_golden_ball.tscn")
const EnvironmentKitScript = preload("res://scripts/level/salmon_creek_environment_kit.gd")
const Shutter := preload("res://assets/materials/salmon_creek/shed_shutter.tres")

const GroundNavigation = preload("res://resources/navigation/salmon_creek_navigation.tres")

var pickup_spawn_callable: Callable
var on_zone_entered: Callable
var on_narrative_message: Callable
var on_sign_read: Callable
var on_secret_discovered: Callable
var on_objective_action: Callable
var on_checkpoint_activated: Callable
var on_golden_ball_claimed: Callable

var geometry: Node3D
var actors: Node3D
var interactables: Node3D
var golden_ball: GoldenBallFinale
var lab_checkpoint: LevelCheckpoint
var navigation_region: NavigationRegion3D

var _shed_switch: LevelSwitch
var _production_kit: SalmonCreekEnvironmentKit
var _build_parent: Node
var _is_built := false
var _render_preview := false
var _pickups_populated := false
var _finishes := preload("res://scripts/level/salmon_finishes.gd").new()
var _parked_collision: Dictionary[CSGBox3D, Vector2i] = {}


func build(owner: Node) -> void:
	if _is_built:
		return
	_build_parent = owner
	if _render_preview:
		# The staged level already owns these exact visual and physics RIDs.
		assert(geometry.get_parent() == owner)
		_render_preview = false
		for solid in _parked_collision:
			var masks: Vector2i = _parked_collision[solid]
			solid.collision_layer = masks.x
			solid.collision_mask = masks.y
		_parked_collision.clear()
	else:
		_build_static_geometry()
	actors = _container(&"Actors")
	interactables = _container(&"Interactables")
	_build_navigation()
	_bind_level_signals()
	_build_story_objects()
	_build_zone_triggers()
	_is_built = true


func build_render_preview(stage: Node3D) -> void:
	_render_preview = true
	_build_parent = stage
	_build_static_geometry()


func _container(node_name: StringName) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	_build_parent.add_child(node)
	return node


func _build_static_geometry() -> void:
	geometry = _container(&"Geometry")
	_build_lighting()
	_build_route_geometry()
	_build_field_dressing()


func prepare_parked_collision() -> void:
	for child in geometry.get_children():
		var solid := child as CSGBox3D
		if solid == null:
			continue
		_parked_collision[solid] = Vector2i(solid.collision_layer, solid.collision_mask)
		solid.collision_layer = 0
		solid.collision_mask = 0
		solid.use_collision = true


func populate_pickups() -> void:
	if not _is_built:
		push_error("SalmonCreekWorldBuilder.populate_pickups called before build")
		return
	if _pickups_populated:
		return
	_pickups_populated = true
	_build_pickups()


func _build_lighting() -> void:
	var environment := WorldEnvironment.new()
	environment.name = "WorldEnvironment"
	var sky_material := ShaderMaterial.new()
	sky_material.shader = preload("res://assets/materials/salmon_creek/incoming_front.gdshader")
	sky_material.set_shader_parameter("mountains", preload("res://assets/textures/blue_hour/last_light.png"))
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color("8da399")
	env.ambient_light_energy = 0.48
	env.fog_enabled = true
	env.fog_light_color = Color("667a78")
	# Preserve storm depth without washing out the field-to-shed threat lane.
	env.fog_density = 0.0045
	env.fog_aerial_perspective = 0.35
	environment.environment = env
	_build_parent.add_child(environment)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-58, -25, 0)
	moon.light_color = Color("a9c5d6")
	moon.light_energy = 1.25
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 38.0
	moon.directional_shadow_blend_splits = true
	_build_parent.add_child(moon)


func _build_route_geometry() -> void:
	_box("WetSportsField", Vector3(0, -0.5, 0), Vector3(26, 1, 36), Color("315448"), &"soil")
	_box("ShedFloor", Vector3(0, -0.5, -32), Vector3(15, 1, 25), Color("495057"), &"wood")
	_box("TunnelFloor", Vector3(0, -0.5, -64), Vector3(10, 1, 39), Color("7e898c"), &"tunnel")
	_build_tunnel_fork()
	_box("LabFloor", Vector3(0, -0.5, -103), Vector3(24, 1, 38), Color("8798a3"), &"lab")
	_box("DogParkFloor", Vector3(22, -0.5, -103), Vector3(18, 1, 22), Color("3d6b45"))
	_box("SecretDogParkBridge", Vector3(12.5, -0.5, -103), Vector3(2, 1, 6), Color("46634f"))
	_box("ArenaFloor", Vector3(0, -0.5, -147), Vector3(36, 1, 40), Color("80736b"), &"arena")
	# Route connectors overlap neighboring collision to keep the navigation mesh
	# continuous, but their visible top faces sit 4 cm lower. Coplanar top faces
	# previously fought for the same depth values and flickered blue while aiming.
	_box("ConnectorA", Vector3(0, -0.52, -20), Vector3(8, 0.96, 5), Color("555b60"))
	_box("ConnectorB", Vector3(0, -0.52, -45), Vector3(8, 0.96, 4), Color("414b50"))
	_box("ConnectorC", Vector3(0, -0.52, -84), Vector3(8, 0.96, 4), Color("4b575d"))
	# Overlap the arena floor by more than one agent diameter. The previous
	# half-metre visual seam became a disconnected island after radius erosion.
	_box("ConnectorD", Vector3(0, -0.52, -124), Vector3(10, 0.96, 8), Color("564949"))
	# Boss-entry sidesteps must not fall through the five-meter gap beside the
	# bridge. Low solid rails preserve the gate width and the central nav route.
	for side in [-1.0, 1.0]:
		_box("ArenaBridgeGuard", Vector3(side * 5.15, 0.6, -124), Vector3(0.3, 1.2, 8), Color("626c69"), &"arena")
		# Close the lab's outer shoulders as well: entering the bridge from a
		# flank must not let ordinary combat movement step off the lab floor.
		_box("LabShoulderGuard", Vector3(side * 8.5, 0.6, -121.85), Vector3(7.0, 1.2, 0.3), Color("626c69"), &"arena")
	# Side boundaries leave the main route readable while stopping accidental skips.
	_wall_pair(13, 0, 36)
	_wall_pair(7.5, -32, 25)
	_wall_pair(5, -64, 39)
	# Split the lab's east wall around the breakable panel. The previous full
	# boundary left invisible collision behind after the panel disappeared.
	_box("LabWestBoundary", Vector3(-12, 2, -103), Vector3(0.6, 4, 38), Color("34434a"))
	_box("LabEastBoundaryRear", Vector3(12, 2, -113.75), Vector3(0.6, 4, 16.5), Color("34434a"))
	_box("LabEastBoundaryFront", Vector3(12, 2, -92.25), Vector3(0.6, 4, 15.5), Color("34434a"))
	_wall_pair(18, -147, 40)
	_box("ArenaRearBoundary", Vector3(0, 1.5, -166.75), Vector3(36, 3, 0.5), Color("626c69"), &"arena")
	# Tunnels and lab receive low ceilings; exterior zones remain storm-open.
	_box("TunnelCeiling", Vector3(0, 4.2, -64), Vector3(10, 0.5, 39), Color("6e7779"), &"tunnel")
	_box("LabCeiling", Vector3(0, 5.0, -103), Vector3(24, 0.5, 38), Color("7b8a92"), &"lab")
	_box("ShedRoof", Vector3(0, 4.5, -32), Vector3(15, 0.45, 25), Color("293338"))
	# Arena cover makes the boss readable under flight-stick auto-aim.
	for pos in [Vector3(-10, 1, -140), Vector3(10, 1, -140), Vector3(-10, 1, -156), Vector3(10, 1, -156)]:
		_box("ArenaCover", pos, Vector3(3, 2, 3), Color("70584d"))


func _build_tunnel_fork() -> void:
	# The flat main lane stays open through the fork. An east-side ramp and
	# shallow divider lead to a raised service lane with a view of the collar
	# chamber. The exit ramp rejoins the main floor before the collar.
	var ramp_degrees := rad_to_deg(atan2(0.75, 6.0))
	var deck_color := Color("606d78")
	_box("TunnelServiceRampIn", Vector3(3.25, 0.256, -59), Vector3(2.9, 0.24, 6.07), deck_color, &"tunnel", ramp_degrees)
	_box("TunnelServiceDeck", Vector3(3.25, 0.375, -65), Vector3(2.9, 0.75, 6), deck_color, &"tunnel")
	_box("TunnelServiceRampOut", Vector3(3.25, 0.256, -71), Vector3(2.9, 0.24, 6.07), deck_color, &"tunnel", -ramp_degrees)
	_box("TunnelServiceDivider", Vector3(1.55, 0.7, -65), Vector3(0.5, 1.4, 5.6), Color("a58243"), &"tunnel")


func _build_navigation() -> void:
	navigation_region = NavigationRegion3D.new()
	navigation_region.name = "GroundNavigation"
	# Regenerate from the route colliders with tools/bake_salmon_navigation.gd.
	navigation_region.navigation_mesh = GroundNavigation
	_build_parent.add_child(navigation_region)
	call_deferred("_register_navigation")


func _register_navigation() -> void:
	if not is_instance_valid(navigation_region):
		return
	# Publish to the server before physics-only tests and the first agent tick.
	var navigation_map := navigation_region.get_navigation_map()
	NavigationServer3D.region_set_map(navigation_region.get_rid(), navigation_map)
	NavigationServer3D.region_set_navigation_mesh(navigation_region.get_rid(), GroundNavigation)
	NavigationServer3D.map_set_active(navigation_map, true)
	NavigationServer3D.map_force_update(navigation_map)


func _build_field_dressing() -> void:
	for z in [-12.0, -4.0, 4.0, 12.0]:
		_prop_box("FieldStripe", Vector3(0, 0.025, z), Vector3(23, 0.035, 0.10), Color("b7c9aa"))
	for x in [-10.0, 10.0]:
		_prop_box("Touchline", Vector3(x, 0.03, 0), Vector3(0.10, 0.04, 32), Color("b7c9aa"))
	_production_kit = EnvironmentKitScript.new() as SalmonCreekEnvironmentKit
	_production_kit.name = "SalmonCreekProductionKit"
	_production_kit.build(geometry)


func _bind_level_signals() -> void:
	if _build_parent.has_signal("enemy_spawned"):
		_build_parent.enemy_spawned.connect(_production_kit.dress_field_drone)
	if _build_parent.has_signal("level_ready"):
		_build_parent.level_ready.connect(_on_player_ready, CONNECT_ONE_SHOT)
	if _build_parent.has_signal("boss_state_changed"):
		_build_parent.boss_state_changed.connect(_on_boss_state_changed)


func _on_player_ready(actor: Node3D) -> void:
	if actor == null:
		return
	if lab_checkpoint.used:
		# A cold Continue behind the lab gate must also preserve the way back.
		_shed_switch.is_active = true
		var gate := _shed_switch.get_node(_shed_switch.target_path) as LevelDoor
		gate.unlock()
		gate.open()
		_production_kit.set_shed_powered()
	else:
		_production_kit.play_opening_theft(func(at: Vector3) -> void: facility_sound.emit(&"salmon_ball_grab", at))


func _on_boss_state_changed(state: StringName, _fraction: float) -> void:
	if _production_kit.set_arena_state(state):
		facility_sound.emit(&"salmon_recovery_iris", golden_ball.global_position)


func _build_story_objects() -> void:
	var opening_sign := SignScene.instantiate() as NarrativeSign
	opening_sign.sign_id = &"no_animals"
	opening_sign.sign_text = "NO ANIMALS\nON SPORTS FIELD"
	opening_sign.secret_after_reads = 3
	opening_sign.secret_id = &"optional_sign"
	opening_sign.secret_title = "SIGN SEEMS OPTIONAL"
	opening_sign.scale = Vector3(0.95, 0.95, 1.0)
	opening_sign.position = Vector3(-4.0, 1.4, 5.5)
	opening_sign.rotation_degrees.y = 0
	opening_sign.read.connect(_on_sign_read)
	opening_sign.secret_requested.connect(_on_secret_discovered)
	interactables.add_child(opening_sign)
	_sign("MUTANT-FREE ZONE\n(Inspection Pending)", Vector3(5, 1.5, -27), 0, "ShedPolicySign")
	# Mount the tunnel policy board flat against the west wall, facing inward.
	# Its former across-corridor orientation buried half the four-metre board in
	# the boundary and created a large invisible collision obstruction.
	_sign("LEASH LENGTH SUBJECT TO\nALGORITHMIC REVIEW", Vector3(-4.32, 2.05, -57.5), 90, "TunnelPolicySign")
	_sign("GOOD DOG STATUS:\nREVOKED", Vector3(6, 1.5, -91), 0, "LabStatusSign")
	_sign("EMPLOYEE OF THE MONTH:\nVACUUM CLEANER", Vector3(-7, 1.5, -108), 0, "LabEmployeeSign")
	_sign("JOY EVENT DETECTED.\nINCIDENT CREATED.", Vector3(10.38, 2.05, -115.55), -90, "LabIncidentSign")
	_sign("FETCH THIS!", Vector3(0, 2.0, -164), 0, "ArenaFinaleSign")

	var shed_gate := DoorScene.instantiate() as LevelDoor
	shed_gate.name = "ShedGate"
	shed_gate.position = Vector3(0, 2, -19)
	shed_gate.size = Vector3(8, 4, 0.6)
	shed_gate.access_denied.connect(_on_narrative_request)
	interactables.add_child(shed_gate)
	for panel: MeshInstance3D in shed_gate.find_children("*", "MeshInstance3D", false, false):
		panel.material_override = Shutter
	var tunnel_gate := DoorScene.instantiate() as LevelDoor
	tunnel_gate.name = "TunnelGate"
	tunnel_gate.position = Vector3(0, 2, -44)
	tunnel_gate.size = Vector3(8, 4, 0.6)
	tunnel_gate.starts_locked = true
	tunnel_gate.locked_interaction_label = "LOCKED — SWITCH BACK LEFT"
	tunnel_gate.switch_locked_message = "SHED POWER SWITCH ON THE BACK-LEFT WALL."
	tunnel_gate.access_denied.connect(_on_narrative_request)
	interactables.add_child(tunnel_gate)
	preload("res://scripts/level/afterlight.gd").stop(tunnel_gate)
	_shed_switch = SwitchScene.instantiate() as LevelSwitch
	_shed_switch.switch_id = &"shed_power"
	_shed_switch.position = Vector3(-5.8, 1.2, -39)
	interactables.add_child(_shed_switch)
	_shed_switch.target_path = _shed_switch.get_path_to(tunnel_gate)
	_shed_switch.activated.connect(_on_shed_switch_activated)
	var lab_gate := DoorScene.instantiate() as LevelDoor
	lab_gate.name = "LabGate"
	lab_gate.position = Vector3(0, 2, -83)
	lab_gate.size = Vector3(8, 4, 0.6)
	lab_gate.requires_access_collar = true
	lab_gate.locked_message = "ACCESS COLLAR REQUIRED. NO EXCEPTIONS, EXCEPT COBIE."
	lab_gate.access_denied.connect(_on_narrative_request)
	interactables.add_child(lab_gate)
	preload("res://scripts/level/afterlight.gd").stop(lab_gate)
	var arena_gate := DoorScene.instantiate() as LevelDoor
	arena_gate.name = "ArenaGate"
	arena_gate.position = Vector3(0, 2, -124)
	arena_gate.size = Vector3(10, 4, 0.6)
	arena_gate.starts_locked = true
	arena_gate.switch_locked_message = "LOCKED — OVERRIDE ANIMAL CONTROL IN THE LAB"
	arena_gate.access_denied.connect(_on_narrative_request)
	interactables.add_child(arena_gate)
	preload("res://scripts/level/afterlight.gd").stop(arena_gate)
	var lab_switch := SwitchScene.instantiate() as LevelSwitch
	lab_switch.switch_id = &"walker_release"
	lab_switch.prompt = "OVERRIDE ANIMAL CONTROL"
	lab_switch.position = Vector3(8.5, 1.2, -117)
	interactables.add_child(lab_switch)
	lab_switch.target_path = lab_switch.get_path_to(arena_gate)
	lab_switch.activated.connect(_on_lab_switch_activated)
	var secret_wall := WallScene.instantiate() as BreakableSecretWall
	secret_wall.position = Vector3(11.8, 1.5, -103)
	secret_wall.rotation_degrees.y = -90
	secret_wall.broken.connect(_on_secret_discovered)
	interactables.add_child(secret_wall)
	var ball_return := BallReturnScene.instantiate() as BallReturnSecret
	ball_return.position = Vector3(25, 1.4, -108)
	ball_return.rotation_degrees.y = -90
	ball_return.secret_requested.connect(_on_secret_discovered)
	interactables.add_child(ball_return)
	golden_ball = GoldenBallScene.instantiate() as GoldenBallFinale
	golden_ball.position = Vector3(0, 1.2, -146)
	if on_golden_ball_claimed.is_valid():
		golden_ball.claimed.connect(on_golden_ball_claimed)
	interactables.add_child(golden_ball)
	lab_checkpoint = CheckpointScene.instantiate() as LevelCheckpoint
	lab_checkpoint.checkpoint_id = &"lab_entry"
	lab_checkpoint.position = Vector3(0, 1.5, -87)
	# The room widens immediately after ConnectorC. A player can reach either
	# side wall before crossing this threshold. All lanes share one save.
	lab_checkpoint.trigger_size = Vector3(24, 3, 2)
	lab_checkpoint.activated.connect(_on_checkpoint_activated)
	interactables.add_child(lab_checkpoint)


func _build_pickups() -> void:
	_spawn_pickup("res://scenes/pickups/treat.tscn", Vector3(-5, 0.8, 1))
	_spawn_pickup("res://scenes/pickups/barkshot_weapon.tscn", Vector3(0, 0.8, -22.5))
	_spawn_pickup("res://scenes/pickups/shells.tscn", Vector3(4, 0.8, -38))
	_spawn_pickup("res://scenes/pickups/access_collar.tscn", Vector3(0, 0.8, -76))
	_spawn_pickup("res://scenes/pickups/premium_treat.tscn", Vector3(3.25, 1.55, -67))
	_spawn_pickup("res://scenes/pickups/fetch_launcher_weapon.tscn", Vector3(0, 0.8, -105))
	_spawn_pickup("res://scenes/pickups/tennis_balls.tscn", Vector3(6, 0.8, -110))
	_spawn_pickup("res://scenes/pickups/leather_padding.tscn", Vector3(22, 0.8, -99))
	_spawn_pickup("res://scenes/pickups/water_bowl.tscn", Vector3(27, 0.8, -102))
	_spawn_pickup("res://scenes/pickups/zoomies.tscn", Vector3(-10, 0.8, -132))


func _build_zone_triggers() -> void:
	_add_zone(&"equipment_shed", "EQUIPMENT SHED", Vector3(0, 1.5, -24), Vector3(12, 3, 3))
	_add_zone(&"maintenance_tunnels", "MAINTENANCE TUNNELS", Vector3(0, 1.5, -48), Vector3(8, 3, 3))
	_add_zone(&"compliance_lab", "ANIMAL COMPLIANCE LAB", Vector3(0, 1.5, -88), Vector3(18, 3, 3))
	_add_zone(&"secret_dog_park", "SECRET DOG PARK", Vector3(15, 1.5, -103), Vector3(3, 3, 15))
	_add_zone(&"walker_arena", "ANIMAL CONTROL WALKER", Vector3(0, 1.5, -128), Vector3(28, 3, 3))


func _add_zone(id: StringName, title: String, position_value: Vector3, size: Vector3) -> void:
	var trigger := ZoneScene.instantiate() as LevelZoneTrigger
	trigger.zone_id = id
	trigger.title = title
	trigger.trigger_size = size
	trigger.position = position_value
	trigger.entered.connect(_on_zone_entered)
	interactables.add_child(trigger)


func _sign(text: String, position_value: Vector3, rotation_y: float, node_name := "NarrativeSign") -> void:
	var sign := SignScene.instantiate() as NarrativeSign
	sign.name = node_name
	sign.sign_id = StringName(node_name.to_snake_case())
	sign.sign_text = text
	sign.position = position_value
	sign.rotation_degrees.y = rotation_y
	sign.read.connect(_on_sign_read)
	interactables.add_child(sign)


func _wall_pair(x: float, z: float, length: float) -> void:
	_box("Boundary", Vector3(-x, 2, z), Vector3(0.6, 4, length), Color("34434a"))
	_box("Boundary", Vector3(x, 2, z), Vector3(0.6, 4, length), Color("34434a"))


func _box(node_name: String, center: Vector3, size: Vector3, color: Color, surface_type: StringName = &"concrete", pitch_degrees := 0.0) -> CSGBox3D:
	var box := CSGBox3D.new()
	box.name = node_name
	box.position = center
	box.size = size
	box.rotation_degrees.x = pitch_degrees
	box.use_collision = not _render_preview
	box.set_meta(&"surface_type", surface_type)
	box.material = _finishes.architecture(node_name, center, surface_type, color)
	if size.y < 0.55 or node_name.ends_with("Floor") or node_name == "WetSportsField":
		box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	geometry.add_child(box)
	return box


func _prop_box(node_name: String, center: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var prop := MeshInstance3D.new()
	prop.name = node_name
	prop.position = center
	var mesh := BoxMesh.new()
	mesh.size = size
	prop.mesh = mesh
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Shared renderer-owned material for repeated pitch markings.
	mesh.material = _finishes.coat(&"paint", color)
	geometry.add_child(prop)
	return prop


func _on_zone_entered(zone_id: StringName, title: String, _actor: Node) -> void:
	if on_zone_entered.is_valid():
		on_zone_entered.call(zone_id, title, _actor)


func _on_sign_read(_id: StringName, text: String, _actor: Node, times: int) -> void:
	if on_sign_read.is_valid():
		on_sign_read.call(_id, text, _actor, times)


func _on_secret_discovered(secret_id: StringName, title: String, _source: Node = null) -> void:
	if on_secret_discovered.is_valid():
		on_secret_discovered.call(secret_id, title)


func _on_shed_switch_activated(_id: StringName, _actor: Node) -> void:
	if _production_kit != null:
		_production_kit.set_shed_powered()
	facility_sound.emit(&"salmon_facility_relay", _shed_switch.global_position)
	_emit_narrative_message("MAINTENANCE ACCESS: NEEDLESSLY DRAMATIC.", 2.5)


func _on_lab_switch_activated(_id: StringName, _actor: Node) -> void:
	if _production_kit != null:
		_production_kit.set_lab_released()
	facility_sound.emit(&"salmon_facility_relay", Vector3(8.5, 1.2, -117))
	if on_objective_action.is_valid():
		on_objective_action.call(ObjectiveDefinition.Kind.ACTIVATE, &"walker_release")


func _on_narrative_request(text: String) -> void:
	_emit_narrative_message(text, 2.5)


func _on_checkpoint_activated(id: StringName, position_value: Vector3) -> void:
	if on_checkpoint_activated.is_valid():
		on_checkpoint_activated.call(id, position_value)


func _emit_narrative_message(text: String, duration: float) -> void:
	if on_narrative_message.is_valid():
		on_narrative_message.call(text, duration)


func _spawn_pickup(path: String, position_value: Vector3) -> void:
	if pickup_spawn_callable.is_valid():
		pickup_spawn_callable.call(path, position_value)
