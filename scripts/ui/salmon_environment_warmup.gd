class_name SalmonEnvironmentWarmup
extends SubViewport

## Draw the actual Salmon lighting and materials through the Compatibility
## renderer before the first play input. The preview camera renders in its own
## viewport. The staged mission contains static rendering nodes until activation.
signal prepared

var is_prepared := false
var _mission: EpisodeOneLevel
var _launch_assets: Array[Resource] = []

const CONTENT := preload("res://resources/content/salmon_creek_manifest.tres")
const CRITICAL := preload("res://resources/level/salmon_creek_warmup.tres")
const MISSION_PATH := "res://scenes/levels/episode_1_level_1.tscn"

const CAMERA_STATIONS := [10.0, -33.0, -62.0, -93.0, -146.0]


class TouchRenderSample extends MobileControls:
	func _ready() -> void:
		queue_redraw()


static func prepare_for_title(tree: SceneTree) -> void:
	var preview := tree.root.get_node_or_null("SalmonEnvironmentWarmup") as SalmonEnvironmentWarmup
	if preview != null:
		if not preview.is_prepared:
			await preview.prepared
		return
	preview = SalmonEnvironmentWarmup.new()
	preview.name = "SalmonEnvironmentWarmup"
	tree.root.add_child(preview)
	await preview._prepare()


func has_ready_scene(scene_path: String) -> bool:
	return is_prepared and is_instance_valid(_mission) and _mission.scene_file_path == scene_path


func take_ready_scene(scene_path: String) -> EpisodeOneLevel:
	if not has_ready_scene(scene_path):
		return null
	var mission := _mission
	_mission = null
	return mission


func discard_for_other_route(scene_path: String) -> void:
	if not scene_path.begins_with("res://scenes/menus/") and is_instance_valid(_mission):
		_mission.free()
		_mission = null


func _prepare() -> void:
	world_3d = get_tree().root.world_3d
	size = Vector2i(192, 108)
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var paths := CRITICAL.effective_paths(MISSION_PATH)
	for path in MissionSpawnRegistry.encounter_scene_paths(CONTENT.encounters):
		if not paths.has(path):
			paths.append(path)
	for path in paths:
		await get_tree().process_frame
		_launch_assets.append(ResourceLoader.load(path))
	var packed := ResourceLoader.load(MISSION_PATH) as PackedScene
	var instance := packed.instantiate() if packed != null else null
	_mission = instance as EpisodeOneLevel
	if _mission == null:
		if instance != null:
			instance.free()
		is_prepared = true
		queue_free()
		prepared.emit()
		return
	_mission.stage_launch()
	get_tree().root.add_child(_mission)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var camera := Camera3D.new()
	camera.fov = float(get_node("/root/SettingsManager").get_value(&"video", &"fov", 90.0))
	add_child(camera)
	camera.current = true
	for z: float in CAMERA_STATIONS:
		camera.position = Vector3(0, 1.65, z)
		await get_tree().process_frame
		await get_tree().process_frame
	# The title has an opaque backdrop. Warm the actual canvas framebuffer
	# through the launch camera once behind it, then remove every preview node.
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var root_camera := Camera3D.new()
	root_camera.fov = camera.fov
	root_camera.position = Vector3(0, 2.66, CAMERA_STATIONS[0])
	_mission.add_child(root_camera)
	root_camera.make_current()
	_add_opening_viewmodel(root_camera)
	_add_opening_weather(root_camera)
	var field_samples := _add_opening_field_samples()
	var hud := _add_opening_canvas()
	var response := _response_samples()
	_mission.add_child(response)
	# Exercise the actual viewport, UI, actor materials and lighting variants.
	# Only static geometry has been built. No combat or active pickup enters
	# the simulation. These views stay concealed by the opaque title.
	var lamp := response.get_node("Bulb") as OmniLight3D
	var second := lamp.duplicate() as OmniLight3D
	second.omni_range = 6.0
	response.add_child(second)
	var burst := root_camera.get_node("Spark") as Node3D
	for station: Vector3 in [Vector3(0.85,1.68,9.3), Vector3(0,1.68,-0.8), Vector3(0,1.68,-10.5), Vector3(-0.37,1.68,-23.9), Vector3(0.6,1.68,-28.9)]:
		root_camera.position = station
		root_camera.rotation.y = deg_to_rad(24.0) if station.z > 8.0 else 0.0
		response.rotation.y = root_camera.rotation.y
		field_samples.get_node("barkshot_weapon").visible = station.z > -21.5
		response.position = station - root_camera.basis.z * 3.0
		root_camera.reset_physics_interpolation()
		response.reset_physics_interpolation()
		lamp.hide()
		burst.hide()
		await RenderingServer.frame_post_draw
		lamp.show()
		burst.show()
		hud.get_node("Root/Crosshair").show_shot_result(&"enemy")
		await RenderingServer.frame_post_draw
		second.show()
		await RenderingServer.frame_post_draw
		second.hide()
	response.hide()
	hud.free()
	field_samples.free()
	root_camera.free()
	camera.free()
	# Retain compiled variants across the menu handoff without drawing another
	# frame or advancing simulation in the preview. The first mission owns them
	# after its initial draw. Menus and options may be visited in between.
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	process_mode = Node.PROCESS_MODE_DISABLED
	is_prepared = true
	get_tree().scene_changed.connect(_on_scene_changed)
	prepared.emit()
	_on_scene_changed()


func _on_scene_changed() -> void:
	var scene := get_tree().current_scene
	if scene != null and not scene.scene_file_path.begins_with("res://scenes/menus/"):
		await get_tree().process_frame
		queue_free()


func _add_opening_viewmodel(camera: Camera3D) -> void:
	var packed := ResourceLoader.load("res://scenes/player/cobie_player.tscn") as PackedScene
	if packed == null:
		return
	# The source remains detached. Use only the weapon's authored mesh hierarchy
	# for the opening material variants, with no camera input or actor logic.
	var player := packed.instantiate()
	var mount := player.get_node("Head/Camera/WeaponMount") as Node3D
	var pawstol := mount.get_node("Pawstol") as Node3D
	var preview_mount := Node3D.new()
	preview_mount.transform = mount.transform * pawstol.transform
	camera.add_child(preview_mount)
	var muzzle := pawstol.get_node("MuzzleBurst").duplicate(0) as Node3D
	muzzle.name = "Spark"
	muzzle.transform = preview_mount.transform * muzzle.transform
	camera.add_child(muzzle)
	var model := pawstol.get_node("FoundryViewmodel") as Node3D
	var fit := model.duplicate(0) as Node3D
	preview_mount.add_child(fit)
	preview_mount.position += Vector3(-0.095, 0.095, -0.024)
	preload("res://scripts/player/blue_hour_club.gd").fit(fit,&"Pawstol")
	player.free()


func _add_opening_weather(camera: Camera3D) -> void:
	var weather := MissionWeatherParticles.create(ParticleBackend.requires_cpu_particles(), 32)
	weather.position = Vector3(0.0, 3.0, -6.0)
	# CPU particles sample their global transform synchronously on emission.
	camera.add_child(weather)
	weather.preprocess = 0.6
	weather.process_mode = Node.PROCESS_MODE_ALWAYS
	MissionWeatherParticles.configure(weather, &"storm")
	if weather is CPUParticles3D:
		_launch_assets.append((weather as CPUParticles3D).mesh)
	elif weather is GPUParticles3D:
		_launch_assets.append((weather as GPUParticles3D).process_material)
		_launch_assets.append((weather as GPUParticles3D).draw_pass_1)


func _add_opening_canvas() -> CanvasLayer:
	var packed := ResourceLoader.load("res://scenes/ui/hud.tscn") as PackedScene
	var hud := packed.instantiate() as CanvasLayer
	hud.layer = -1
	# The preview canvas has authored layout, but cannot bind save/input/audio.
	hud.set_script(null)
	hud.get_node("Root/ProceduralAudio").free()
	var root_control := hud.get_node("Root") as Control
	if MobileControls.touchscreen_expected():
		var touch := TouchRenderSample.new()
		root_control.add_child(touch)
		touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mission.add_child(hud)
	return hud


# Keep these harmless draw resources resident until the mission is freed.
# No actor, collision, world registration or attack enters the preview.
func _response_samples() -> Node3D:
	var keeper := Node3D.new()
	keeper.name = "ResponseMaterials"
	var actor := (load("res://scenes/enemies/leash_enforcement_drone.tscn") as PackedScene).instantiate() as EnemyAgent
	actor._build_health_bar()
	var bar := actor.get_node("EnemyHealthBar") as Node3D
	actor.remove_child(bar)
	actor.free()
	keeper.add_child(bar)
	bar.position.y = 0.0
	bar.scale = Vector3.ONE * 0.14
	var points := bar.get_node("HealthPoints") as Label3D
	points.text = "89 / 100 HP"
	points.show()
	bar.show()
	var kit := SalmonCreekEnvironmentKit.new()
	var lens := MeshInstance3D.new()
	lens.mesh = kit._build_warning_lenses()
	keeper.add_child(lens)
	kit.free()
	var effects := ImpactEffectPool.new()
	for sample in effects.create_pipeline_samples():
		sample.position = Vector3(keeper.get_child_count() * 0.36 - 1.0, -0.73, 0.0)
		keeper.add_child(sample)
	# Draw the close-range translucent warning with the live viewport's
	# lighting and depth state. A first draw in the little preview alone
	# stalls the camera as the Groundskeeper approaches the service ramp.
	var source := (load("res://scenes/enemies/mutant_groundskeeper.tscn") as PackedScene).instantiate()
	var disc := source.get_node("Telegraph").duplicate(0) as MeshInstance3D
	source.free()
	disc.position = Vector3(0.0, 0.65, 0.0)
	disc.show()
	keeper.add_child(disc)
	AnimalControlWalker.WalkerDefeatEffect.warm_materials(keeper)
	var bulb := OmniLight3D.new()
	bulb.omni_range = 3.6
	bulb.position = Vector3(0.3,0.0,2.45)
	bulb.light_energy = 1.0
	bulb.name = "Bulb"
	bulb.hide()
	keeper.add_child(bulb)
	return keeper


func _add_opening_field_samples() -> Node3D:
	var root := Node3D.new()
	var panel := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(8.0, 4.0, 0.6)
	panel.mesh = box
	panel.material_override = SalmonCreekWorldBuilder.Shutter
	panel.position = Vector3(0, 2, -19)
	root.add_child(panel)
	var path := preload("res://resources/progression/salmon_creek_mini_balls.tres")
	for i in 2:
		for at in path.zones[i].positions:
			var felt := MeshInstance3D.new()
			felt.mesh = MiniBallCollectible.FELT_BALL
			felt.position = at
			felt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(felt)
	var pickup := preload("res://scenes/pickups/pickup_base.tscn").instantiate()
	for item: String in ["treat","barkshot_weapon","shells"]:
		var station := Node3D.new()
		station.name = item
		station.position = {"treat":Vector3(-5,0.8,1), "barkshot_weapon":Vector3(0,0.8,-22.5), "shells":Vector3(4,0.8,-38)}[item]
		root.add_child(station)
		for node_name in ["Mesh", "Glow"]:
			var part := pickup.get_node(node_name).duplicate(0) as Node3D
			if part is MeshInstance3D:
				CombatPickup.dress(part,item)
			elif part is OmniLight3D:
				part.distance_fade_enabled = true
				part.distance_fade_begin = 12.0
				part.distance_fade_length = 8.0
			station.add_child(part)
	pickup.free()
	var theft_scene := ResourceLoader.load("res://scenes/set_pieces/salmon_ball_impound.tscn") as PackedScene
	var theft := theft_scene.instantiate() as Node3D
	theft.set_script(null)
	var ball := theft.get_node("GoldenBall") as Node3D
	preload("res://scripts/level/afterlight.gd").trophy(ball)
	ball.position = Vector3(1.35, 0.57, 3.4)
	var drone := theft.get_node("RetrievalDrone") as Node3D
	preload("res://scripts/level/salmon_ball_impound.gd").dress_carrier(drone)
	drone.position = Vector3(3.95, 3.47, 1.4)
	root.add_child(theft)
	for definition: EncounterDefinition in CONTENT.encounters:
		if definition.zone_id != &"forbidden_field":
			continue
		for wave in definition.effective_waves():
			for spawn: Dictionary in wave.get("spawns", []):
				var packed := ResourceLoader.load(spawn["scene"]) as PackedScene
				if packed == null:
					continue
				var enemy := packed.instantiate()
				var presentation := enemy.get_node_or_null("EnemySpritePresentation") as EnemySpritePresentation
				if presentation != null and (presentation.atlas_texture != null or presentation.presentation_profile != null):
					var sprite := presentation.get_node_or_null(presentation.sprite_path) as Sprite3D
					if sprite != null:
						var sample := sprite.duplicate(0) as Sprite3D
						var profile := presentation.presentation_profile
						if profile != null:
							sample.texture = profile.atlas_texture
							sample.hframes = EnemyPresentationProfile.HORIZONTAL_FRAMES
							sample.vframes = profile.atlas_row_count()
							if profile.scale_metadata_required:
								sample.pixel_size = profile.sprite_pixel_size()
								sample.position.y = profile.sprite_center_height() + (sprite.get_parent() as Node3D).position.y
						else:
							sample.texture = presentation.atlas_texture
							sample.hframes = 4
							sample.vframes = 2
						sample.position += spawn["position"] as Vector3
						root.add_child(sample)
				enemy.free()
	_mission.add_child(root)
	# Submit a moving segment through the same framebuffer used by the flight.
	# The sample leaves with the rest of the field, before title input.
	var trail := preload("res://scripts/level/blue_hour_ribbon.gd").new()
	theft.add_child(trail)
	trail.step(Vector3(1.35, 1.5, 3.4), 0.03)
	trail.step(Vector3(1.35, 1.95, 3.4), 0.03)
	trail.reset_physics_interpolation()
	return root


func _exit_tree() -> void:
	if is_instance_valid(_mission):
		_mission.queue_free()
