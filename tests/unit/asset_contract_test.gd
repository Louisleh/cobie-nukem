extends SceneTree

const BALL_RETURN_SCENE := preload("res://scenes/interactables/ball_return_secret.tscn")
const OPENING_FOUNDRY_SCENE := preload("res://assets/models/environment/salmon_creek_opening_foundry.glb")
const MOUNT_HOOD_FOUNDRY_SCENE := preload("res://assets/models/environment/mount_hood_foundry.glb")
const MOUNT_HOOD_CARD := preload("res://resources/level/mountain_card.tres")
const RAIN_CITY_PRESENTATION_SCENE := preload("res://scenes/levels/vancouver/rain_city_presentation.tscn")
const SALMON_ENVIRONMENT_KIT := preload("res://scripts/level/salmon_creek_environment_kit.gd")
const WEAPON_VIEWMODELS: Dictionary = {
	&"pawstol": preload("res://assets/models/weapons/pawstol_viewmodel.glb"),
	&"barkshot": preload("res://assets/models/weapons/barkshot_viewmodel.glb"),
	&"fetch_launcher": preload("res://assets/models/weapons/fetch_launcher_viewmodel.glb"),
}
const PILOT_MODELS: Dictionary = {
	&"field_kit": preload("res://assets/models/pilot/salmon_creek_field_kit.glb"),
	&"tunnel_module": preload("res://assets/models/pilot/maintenance_tunnel_module_a.glb"),
	&"lod_crate": preload("res://assets/models/pilot/compliance_supply_crate_lod.glb"),
	&"pickup_pedestal": preload("res://assets/models/pilot/fetch_charge_pedestal.glb"),
	&"future_landmark": preload("res://assets/models/pilot/rain_city_wayfinding_beacon.glb"),
}
const SENTRY_FRAMES: Array[Texture2D] = [
	preload("res://assets/sprites/experiments/compliance_sentry/sentry_front.png"),
	preload("res://assets/sprites/experiments/compliance_sentry/sentry_right.png"),
	preload("res://assets/sprites/experiments/compliance_sentry/sentry_back.png"),
	preload("res://assets/sprites/experiments/compliance_sentry/sentry_left.png"),
	preload("res://assets/sprites/experiments/compliance_sentry/sentry_hit_front.png"),
]

var failures: Array[String] = []


func _initialize() -> void:
	await _test_ball_return_production_asset()
	await _test_opening_foundry_asset()
	await _test_mount_hood_foundry_asset()
	await _test_rain_city_runtime_materials()
	await _test_slice_material_warmup()
	await _test_salmon_sign_faces()
	await _test_weapon_viewmodels()
	await _test_production_pipeline_pilot()
	if failures.is_empty():
		print("ASSET CONTRACT TESTS: PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _test_ball_return_production_asset() -> void:
	var machine := BALL_RETURN_SCENE.instantiate() as BallReturnSecret
	get_root().add_child(machine)
	await process_frame
	var production_model := machine.get_node_or_null("ProductionModel")
	_expect(production_model != null, "ball return instantiates its authored production model")
	if production_model != null:
		var meshes := production_model.find_children("*", "MeshInstance3D", true, false)
		_expect(meshes.size() >= 9, "ball return retains its authored mesh-part vocabulary")
		_expect(not production_model.find_children("*", "StaticBody3D", true, false).is_empty(), "ball return import retains physical collision")
		_expect(is_equal_approx((production_model as Node3D).position.y, -1.4), "ball return model sits on the authored level ground plane")
	var trigger := machine.get_node_or_null("ProjectileTrigger") as CollisionShape3D
	_expect(trigger != null and trigger.shape != null, "ball return has a dedicated projectile trigger")
	var activations := [0]
	machine.secret_requested.connect(func(_id: StringName, _title: String) -> void: activations[0] += 1)
	var ordinary_body := Node3D.new()
	machine._on_body_entered(ordinary_body)
	_expect(activations[0] == 0, "ordinary actors cannot bypass the projectile puzzle")
	var fetch_body := Node3D.new()
	fetch_body.add_to_group(&"fetch_projectiles")
	machine._on_body_entered(fetch_body)
	machine._on_body_entered(fetch_body)
	_expect(activations[0] == 1 and machine.activated, "fetch projectile activates the secret exactly once")
	ordinary_body.free()
	fetch_body.free()
	machine.queue_free()
	await process_frame


func _test_weapon_viewmodels() -> void:
	var minimum_parts := {&"pawstol": 16, &"barkshot": 20, &"fetch_launcher": 18}
	for asset_id: StringName in WEAPON_VIEWMODELS:
		var packed := WEAPON_VIEWMODELS[asset_id] as PackedScene
		_expect(packed != null, "%s viewmodel imports as a PackedScene" % asset_id)
		if packed == null:
			continue
		var instance := packed.instantiate()
		get_root().add_child(instance)
		await process_frame
		var meshes := instance.find_children("*", "MeshInstance3D", true, false)
		_expect(meshes.size() >= int(minimum_parts[asset_id]), "%s retains its authored mechanical, grip, and Cobie-paw silhouette" % asset_id)
		_expect(instance.find_children("*", "StaticBody3D", true, false).is_empty(), "%s remains a presentation-only first-person asset" % asset_id)
		instance.queue_free()
		await process_frame


func _test_opening_foundry_asset() -> void:
	var instance := OPENING_FOUNDRY_SCENE.instantiate()
	get_root().add_child(instance)
	await process_frame
	var meshes := instance.find_children("*", "MeshInstance3D", true, false)
	_expect(meshes.size() == 8, "opening foundry consolidates 251 authored parts into eight material batches")
	var crest_parts: Array[String] = []
	var crest_batches := 0
	var apex_present := false
	var front_face_present := false
	var left_eave_present := false
	var right_eave_present := false
	var canopy_height := 0.0
	var high_canopy_clear_of_field := true
	var preserved_bevel_batches := 0
	for mesh_node in meshes:
		var mesh_instance := mesh_node as MeshInstance3D
		_expect(mesh_instance.mesh != null and mesh_instance.mesh.get_surface_count() == 1, "each opening foundry material batch exports as exactly one draw surface")
		if mesh_instance.mesh == null or mesh_instance.mesh.get_surface_count() != 1:
			continue
		var extras := mesh_instance.get_meta(&"extras", {}) as Dictionary
		var bevel_owner := String(extras.get("bevel_source_part", ""))
		if bevel_owner == "BleacherSeat_0" or bevel_owner == "DugoutRoof":
			var expected_width := 0.035 if bevel_owner == "BleacherSeat_0" else 0.05
			_expect(is_equal_approx(float(extras.get("bevel_width", 0.0)), expected_width), "opening batch preserves its baseline bevel width")
			preserved_bevel_batches += 1
		var names := String(extras.get("shed_crest_parts", ""))
		if not names.is_empty():
			crest_batches += 1
			_expect(String(extras.get("shed_crest_bounds_godot", "")) == "x=-6.55..6.55;y=4.05..6.83;z=-19.61..-19.03", "crest metadata documents its field-facing roof-lip envelope")
			for name in names.split(",", false):
				crest_parts.append(name)
			var surface_material := mesh_instance.mesh.surface_get_material(0) as BaseMaterial3D
			_expect(surface_material != null and surface_material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, "crest reuses an opaque material batch")
		var arrays := mesh_instance.mesh.surface_get_arrays(0)
		var points := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var normals := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
		for index in points.size():
			var world_point := mesh_instance.global_transform * points[index]
			canopy_height = maxf(canopy_height, world_point.y)
			if world_point.y > 8.4 and absf(world_point.x) <= 14.0:
				high_canopy_clear_of_field = false
			if absf(world_point.z + 19.38) > 0.05:
				continue
			if absf(world_point.x) < 0.03 and absf(world_point.y - 6.55) < 0.03:
				apex_present = true
				if index < normals.size() and (mesh_instance.global_transform.basis * normals[index]).normalized().dot(Vector3.BACK) > 0.9:
					front_face_present = true
			if world_point.x < -5.9 and world_point.x > -6.4 and absf(world_point.y - 4.78) < 0.05:
				left_eave_present = true
			if world_point.x > 5.9 and world_point.x < 6.4 and absf(world_point.y - 4.78) < 0.05:
				right_eave_present = true
	_expect(instance.find_children("*", "CollisionObject3D", true, false).is_empty(), "opening foundry remains presentation-only, with no collision object of any type")
	var source_parts := 0
	for child in instance.find_children("*", "", true, false):
		var extras := child.get_meta(&"extras", {}) as Dictionary
		source_parts += int(extras.get("source_part_count", 0))
	_expect(source_parts == 251, "opening foundry retains all 251 source parts in import metadata")
	_expect(canopy_height >= 11.9 and canopy_height <= 12.2 and high_canopy_clear_of_field, "layered evergreen crowns rise above the perimeter while staying outside the playable field")
	_expect(preserved_bevel_batches == 2, "new perimeter parts must not replace the existing cedar/charcoal bevel owners")
	crest_parts.sort()
	_expect(crest_batches == 3 and crest_parts == ["ShedCrestCedarUprightLeft", "ShedCrestCedarUprightRight", "ShedCrestCharcoalInfill", "ShedCrestPitchedBeamLeft", "ShedCrestPitchedBeamRight"], "five crest parts reuse exactly the charcoal, cream, and cedar batches")
	_expect(apex_present and left_eave_present and right_eave_present and front_face_present, "imported pitched charcoal infill has a field-facing front above the gate: apex=%s left=%s right=%s front=%s" % [apex_present, left_eave_present, right_eave_present, front_face_present])
	instance.queue_free()
	await process_frame


func _test_mount_hood_foundry_asset() -> void:
	var instance := MOUNT_HOOD_FOUNDRY_SCENE.instantiate()
	get_root().add_child(instance)
	await process_frame
	var meshes := instance.find_children("*", "MeshInstance3D", true, false)
	_expect(meshes.size() == 11, "Mount Hood pilot consolidates its authored parts into eleven material batches")
	_expect(instance.find_children("*", "CollisionObject3D", true, false).is_empty(), "Mount Hood pilot remains presentation-only")
	_expect(MOUNT_HOOD_CARD.unlock_policy == LevelCardData.UnlockPolicy.ALWAYS, "Mount Hood mission card is an always-available public beta")
	_expect(not MOUNT_HOOD_CARD.scene_path.is_empty() and MOUNT_HOOD_CARD.release_badge == "BETA", "Mount Hood owns a public beta route and honest badge")
	instance.queue_free()
	await process_frame


func _test_rain_city_runtime_materials() -> void:
	var instance := RAIN_CITY_PRESENTATION_SCENE.instantiate()
	get_root().add_child(instance)
	await process_frame
	var textured_surfaces := 0
	for candidate in instance.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := candidate as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for surface_index in range(mesh_instance.mesh.get_surface_count()):
			var override := mesh_instance.get_surface_override_material(surface_index) as StandardMaterial3D
			if override != null and override.albedo_texture != null and override.normal_texture != null:
				textured_surfaces += 1
	_expect(textured_surfaces >= 7, "Rain City presentation applies manifested albedo/normal material families at runtime")
	var mountain_batch := instance.find_child("*RC_Mountain*", true, false) as MeshInstance3D
	var skyline_batch := instance.find_child("*RC_Skyline*", true, false) as MeshInstance3D
	_expect(mountain_batch != null, "Rain City foundry retains its authored north-shore silhouette batch")
	_expect(skyline_batch != null, "Rain City foundry retains its authored harbour skyline batch")
	if mountain_batch != null:
		var mountain_bounds := mountain_batch.get_aabb()
		_expect(mountain_bounds.size.x >= 300.0 and mountain_bounds.size.y >= 70.0, "Rain City north-shore silhouette spans the waterfront horizon at production scale")
		var mountain_material := mountain_batch.get_surface_override_material(0) as StandardMaterial3D
		_expect(mountain_material != null and mountain_material.vertex_color_use_as_albedo and mountain_material.resource_name == "rain_city_mountain_silhouette", "Rain City mountain backdrop uses its restrained silhouette material")
	if skyline_batch != null:
		var skyline_bounds := skyline_batch.get_aabb()
		_expect(skyline_bounds.size.x >= 100.0 and skyline_bounds.size.y >= 40.0, "Rain City harbour skyline and beacon read above the terminal roofline")
		var skyline_material := skyline_batch.get_surface_override_material(0) as StandardMaterial3D
		_expect(skyline_material != null and skyline_material.vertex_color_use_as_albedo and skyline_material.resource_name == "rain_city_skyline_silhouette", "Rain City skyline uses its dedicated distance-readable material")
	_expect(instance.find_children("*", "CollisionObject3D", true, false).is_empty(), "Rain City production presentation remains independent from gameplay collision")
	var landmark := instance.get_node_or_null("SliceLandmark") as Node3D
	_expect(landmark != null, "Slice landmark is installed in the playable presentation wrapper")
	if landmark != null:
		var batches := landmark.find_children("*", "MeshInstance3D", true, false)
		_expect(batches.size() <= 6 and batches.size() >= 4, "Slice landmark stays inside its six-batch rendering budget")
		var triangles := 0
		var warm_surfaces := 0
		var mapped_uv_surfaces := 0
		for candidate in batches:
			var mesh_instance := candidate as MeshInstance3D
			var bounds: AABB = mesh_instance.global_transform * mesh_instance.get_aabb()
			_expect(bounds.end.x <= -4.1 and bounds.position.z >= -45.0 and bounds.end.z <= -29.0 and bounds.end.y <= 8.1, "Slice dressing stays outside the playable lane and inside the roof envelope")
			for surface_index in mesh_instance.mesh.get_surface_count():
				var arrays := mesh_instance.mesh.surface_get_arrays(surface_index)
				var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				triangles += indices.size() / 3
				var mat := mesh_instance.mesh.surface_get_material(surface_index) as StandardMaterial3D
				_expect(mat != null and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, "Slice landmark uses opaque materials on Web")
				if mat != null and mat.resource_name == "SL_ShelterGlow" and mat.emission_enabled:
					warm_surfaces += 1
				if mat != null and mat.resource_name == "RC_HarbourSteel":
					_test_slice_hood_uv(mesh_instance, arrays)
				if mat != null and mat.resource_name in ["RC_RainBrick", "RC_HarbourSteel"]:
					mapped_uv_surfaces += 1
					# Raw palette materials are replaced with textured production
					# families. Reproducible export must preserve spatial mapping.
					var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
					var minimum_uv := Vector2(INF, INF)
					var maximum_uv := Vector2(-INF, -INF)
					for uv in uvs:
						minimum_uv = minimum_uv.min(uv)
						maximum_uv = maximum_uv.max(uv)
					_expect(not uvs.is_empty() and (maximum_uv - minimum_uv).length() > 0.05, "Textured Slice brick and steel retain spatial UV variation")
		_expect(mapped_uv_surfaces == 2, "Slice retains both mapped brick and steel material surfaces")
		_expect(triangles <= 6000, "Slice landmark stays inside its six-thousand-triangle budget")
		_expect(warm_surfaces == 1, "Slice service bays retain one shared emissive shelter material")
		_expect(landmark.find_children("*", "Light3D", true, false).is_empty(), "Slice warmth adds no dynamic light cost")
		_expect(FileAccess.get_file_as_bytes("res://assets/models/environment/rain_city_slice_landmark.glb").size() <= 350 * 1024, "Slice GLB stays inside its 350 KiB download budget")
	instance.queue_free()
	await process_frame


func _test_slice_hood_uv(mesh_instance: MeshInstance3D, arrays: Array) -> void:
	# The authored hood faces +X above the oven. Joined steel elsewhere must
	# not mask collapsed UVs on these two large textured front triangles.
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var front_faces := 0
	for offset in range(0, indices.size(), 3):
		var a := indices[offset]
		var b := indices[offset + 1]
		var c := indices[offset + 2]
		var points := [mesh_instance.global_transform * vertices[a], mesh_instance.global_transform * vertices[b], mesh_instance.global_transform * vertices[c]]
		var inside_front := true
		for point: Vector3 in points:
			if point.x < -4.56 or point.x > -4.54 or point.y < 1.85 or point.y > 2.24 or point.z < -38.2 or point.z > -35.8:
				inside_front = false
		var area := (Vector3(points[1]) - Vector3(points[0])).cross(Vector3(points[2]) - Vector3(points[0])).length() * 0.5
		if not inside_front or area < 0.1:
			continue
		front_faces += 1
		var uv_area := 0.0
		if uvs.size() == vertices.size():
			uv_area = absf((uvs[b] - uvs[a]).cross(uvs[c] - uvs[a])) * 0.5
		_expect(uv_area > 0.0001, "Each broad oven hood front face retains nondegenerate texture UVs")
	_expect(front_faces == 2, "Slice oven retains both broad textured hood front faces")


func _test_salmon_sign_faces() -> void:
	var parent := Node3D.new()
	var kit := SALMON_ENVIRONMENT_KIT.new() as Node3D
	get_root().add_child(parent)
	kit.build(parent)
	await process_frame
	var labels := kit.find_children("*", "Label3D", true, false)
	_expect(labels.size() == 12, "Salmon Creek keeps its ten landmarks and two facility state displays")
	var scoreboard: Label3D
	for candidate in labels:
		var label := candidate as Label3D
		_expect(not label.double_sided, "Landmark labels never expose mirrored back-face text")
		if label.text == "SALMON CREEK\nHOME  0  •  DOGS  1":
			scoreboard = label
	_expect(scoreboard != null, "Salmon Creek scoreboard label exists")
	if scoreboard != null:
		_expect(is_equal_approx(scoreboard.rotation_degrees.y, 90.0), "Scoreboard text faces the playable field instead of rendering backwards")
		_expect(scoreboard.transform.basis.z.dot(Vector3.RIGHT) > 0.9, "Scoreboard front face—not its mirrored back—points east toward the playable field")
	parent.queue_free()
	await process_frame


func _test_production_pipeline_pilot() -> void:
	var minimum_mesh_parts: Dictionary = {
		&"field_kit": 8,
		&"tunnel_module": 7,
		&"lod_crate": 5,
		&"pickup_pedestal": 7,
		&"future_landmark": 6,
	}
	for asset_id: StringName in PILOT_MODELS:
		var packed := PILOT_MODELS[asset_id] as PackedScene
		_expect(packed != null, "%s imports as a PackedScene" % asset_id)
		if packed == null:
			continue
		var instance := packed.instantiate()
		get_root().add_child(instance)
		await process_frame
		var meshes := instance.find_children("*", "MeshInstance3D", true, false)
		var collision_bodies := instance.find_children("*", "StaticBody3D", true, false)
		_expect(meshes.size() >= int(minimum_mesh_parts[asset_id]), "%s retains its authored visual vocabulary" % asset_id)
		_expect(not collision_bodies.is_empty(), "%s retains an explicit collision proxy" % asset_id)
		instance.queue_free()
		await process_frame
	var lod_scene := (PILOT_MODELS[&"lod_crate"] as PackedScene).instantiate()
	_expect(lod_scene.find_child("LOD0_Crate", true, false) != null, "LOD pilot contains a detailed LOD0 mesh")
	_expect(lod_scene.find_child("LOD1_Crate", true, false) != null, "LOD pilot contains a simplified LOD1 mesh")
	_expect(lod_scene.find_child("LOD2_Crate", true, false) != null, "LOD pilot contains a minimal LOD2 mesh")
	lod_scene.free()
	for index in SENTRY_FRAMES.size():
		var texture := SENTRY_FRAMES[index]
		_expect(texture != null and texture.get_width() == 384 and texture.get_height() == 384, "directional sentry frame %d imports at the authored resolution" % index)
	var normal_image := SENTRY_FRAMES[0].get_image()
	var hit_image := SENTRY_FRAMES[4].get_image()
	_expect(normal_image.get_data() != hit_image.get_data(), "sentry hit reaction is visually distinct from its neutral front frame")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _test_slice_material_warmup() -> void:
	var prewarmer := RuntimePipelinePrewarmer.new()
	root.add_child(prewarmer)
	prewarmer.warm(PackedStringArray(["res://assets/models/environment/rain_city_slice_landmark.glb"]))
	var viewport := prewarmer.get_node("PipelineWarmupViewport") as SubViewport
	var camera := viewport.get_camera_3d()
	var meshes := viewport.find_children("*", "MeshInstance3D", true, false)
	_expect(meshes.size() == 6 and camera != null, "Slice warmup submits all six material batches to its render viewport")
	for candidate in meshes:
		var mesh_instance := candidate as MeshInstance3D
		var bounds: AABB = mesh_instance.global_transform * mesh_instance.get_aabb()
		_expect(camera.is_position_in_frustum(bounds.get_center()), "World-coordinate Slice batches are framed in the warmup camera")
	await prewarmer.completed
	await process_frame
	_expect(not prewarmer.has_node("PipelineWarmupViewport"), "Slice warmup releases its temporary viewport before gameplay")
	prewarmer.queue_free()
	await process_frame
