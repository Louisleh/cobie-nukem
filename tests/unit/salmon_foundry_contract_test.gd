extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var manifest := load("res://resources/content/salmon_creek_manifest.tres") as ContentManifest
	_expect(manifest.validate().is_empty(), "procedural Salmon presentation matches all real encounter zones")
	var invalid_manifest := manifest.duplicate() as ContentManifest
	invalid_manifest.zone_presentations = manifest.zone_presentations.duplicate()
	invalid_manifest.zone_presentations.pop_back()
	_expect(not invalid_manifest.validate().is_empty(), "procedural mission still rejects missing zone presentation")
	invalid_manifest = manifest.duplicate() as ContentManifest
	invalid_manifest.presentation_uses_encounter_zones = false
	_expect(not invalid_manifest.validate().is_empty(), "route-less presentation requires explicit legacy ownership opt-in")
	var profile := load("res://resources/enemies/animal_control_walker_presentation.tres") as EnemyPresentationProfile
	_expect(profile != null and profile.validate().is_empty(), "production Walker profile validates")
	_expect(profile.scale_metadata_required, "production Walker requires measured scale")
	var invalid := profile.duplicate() as EnemyPresentationProfile
	invalid.opaque_frame_height = 0
	_expect(not invalid.validate().is_empty(), "missing opaque height is rejected")
	invalid = profile.duplicate() as EnemyPresentationProfile
	invalid.intended_world_height = 100.0
	_expect(not invalid.validate().is_empty(), "implausible world scale is rejected")
	invalid = profile.duplicate() as EnemyPresentationProfile
	invalid.feet_baseline = 300
	_expect(not invalid.validate().is_empty(), "feet outside cell are rejected")
	invalid = profile.duplicate() as EnemyPresentationProfile
	invalid.direction_order = invalid.direction_order.duplicate()
	invalid.direction_order[1] = invalid.direction_order[0]
	_expect(not invalid.validate().is_empty(), "duplicate directions are rejected")
	var image := profile.atlas_texture.get_image()
	if image.is_compressed():
		image.decompress()
	var metadata: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/enemies/atlases/salmon_creek_walker_foundry.json"))
	var hashes: Dictionary = {}
	_expect(profile.atlas_row_count() == 8 and image.get_size() == Vector2i(2048, 2048), "Walker directional sheets stay within a single 2048 texture")
	_expect(image.has_mipmaps(), "Walker atlas retains mipmaps")
	var legacy := EnemyPresentationProfile.new()
	_expect(legacy.atlas_row_count() == 4 and legacy.reaction_attack_frame(5) == 26,
		"Legacy profiles retain single-row pose lookup")
	var reaction_rows := [3, 3, 3, 4, 5, 5, 7]
	for direction in 8:
		for state in range(1, 7):
			if state == EnemySpritePresentation.STATE_CHASE:
				continue
			_expect(EnemySpritePresentation.atlas_frame_for_profile(profile, state, direction) == reaction_rows[state] * 8 + direction,
				"Walker reaction state %d preserves direction %d" % [state, direction])
		_expect(profile.reaction_telegraph_frame(direction) == 24 + direction
			and profile.reaction_milestone_frame(direction) == 48 + direction,
			"Telegraph and phase transition preserve direction %d" % direction)
	for index in profile.frame_budget():
		var cell := image.get_region(Rect2i(Vector2i(index % 8, index / 8) * 256, Vector2i(256, 256)))
		var left := 256
		var top := 256
		var right := 0
		var bottom := 0
		for y in 256:
			for x in 256:
				if cell.get_pixel(x, y).a >= 0.5:
					left = mini(left, x)
					top = mini(top, y)
					right = maxi(right, x + 1)
					bottom = maxi(bottom, y + 1)
		var bounds: Array = metadata.frames[index].opaque_bbox_xyxy_exclusive
		_expect(left == int(bounds[0]) and top == int(bounds[1]) and right == int(bounds[2]) and bottom == int(bounds[3]), "cell %d opaque bounds match source record: %s / %s" % [index, [left, top, right, bottom], bounds])
		_expect(left > 0 and top > 0 and right < 256 and bottom < 256, "cell %d is nonblank and unclipped" % index)
		if metadata.frames[index].state != "death":
			_expect(bottom == profile.feet_baseline, "living cell %d shares feet baseline" % index)
		var hash_value := hash(cell.get_data())
		_expect(not hashes.has(hash_value), "cell %d has distinct authored pixels" % index)
		hashes[hash_value] = true
	var actor := (load("res://scenes/enemies/animal_control_walker.tscn") as PackedScene).instantiate() as EnemyAgent
	root.add_child(actor)
	await process_frame
	var sprite := actor.get_node("Visual/DetailedSprite") as Sprite3D
	_expect(is_equal_approx(sprite.pixel_size * profile.opaque_frame_height, 4.6), "opaque silhouette is 4.6 world meters")
	_expect(is_equal_approx(sprite.position.y, profile.sprite_center_height()), "sprite placement derives from feet baseline")
	var collision := actor.get_node("CollisionShape3D") as CollisionShape3D
	_expect(collision != null and collision.shape is BoxShape3D and (collision.shape as BoxShape3D).size.is_equal_approx(Vector3(3.0, 4.6, 2.5)), "Walker gameplay collision retains original 3×4.6×2.5-meter box")
	actor.queue_free()
	var facility := (load("res://assets/models/environment/salmon_creek_facility_foundry.glb") as PackedScene).instantiate()
	var pending: Array[Node] = [facility]
	var meshes := 0
	var triangle_indices := 0
	while not pending.is_empty():
		var node := pending.pop_back() as Node
		_expect(not node is CollisionObject3D and not node is NavigationRegion3D, "facility presentation owns no physics or navigation")
		if node is MeshInstance3D:
			meshes += 1
			var mesh := (node as MeshInstance3D).mesh
			_expect(mesh != null and mesh.get_surface_count() == 1,
				"each facility material batch imports as one draw surface")
			if mesh != null and mesh.get_surface_count() == 1:
				var indices: PackedInt32Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
				triangle_indices += indices.size()
		for child in node.get_children():
			pending.append(child)
	_expect(meshes == 8, "facility retains eight material batches")
	_expect(triangle_indices > 0 and triangle_indices <= 23_000 * 3,
		"indexed facility geometry stays within 23,000 triangles")
	facility.free()
	for zone in ["forbidden_field", "equipment_shed", "maintenance_tunnels", "compliance_lab", "walker_arena"]:
		var zone_profile := load("res://resources/presentation/salmon_%s.tres" % zone) as ZonePresentationProfile
		_expect(zone_profile != null and zone_profile.validate().is_empty(), "zone %s has explicit valid presentation identity" % zone)
	for _frame in 6:
		await process_frame
	for failure in failures:
		push_error(failure)
	print("SALMON FOUNDRY CONTRACT: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
