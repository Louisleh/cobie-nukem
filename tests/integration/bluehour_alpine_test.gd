extends SceneTree
## Mount Hood presentation contract. Use a disposable checkpoint profile as
## for mount_hood_passage_continue_test.gd. No files outside that profile.
const MISSION := preload("res://scenes/levels/mount_hood_whiteout.tscn")
const ART := preload("res://scripts/level/bluehour_alpine.gd")

var _failures: Array[String] = []
var _checks := 0


func _initialize() -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		push_error("The alpine test needs a disposable COBIE_TEST_SAVE_ROOT")
		quit(1)
		return
	_run.call_deferred()


func _expect(ok: bool, reason: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(reason)


func _mission(bake := true) -> MountHoodWhiteout:
	var level := MISSION.instantiate() as MountHoodWhiteout
	level.spawn_player = false
	level.setup_presentation = false
	level.build_navigation = bake
	root.add_child(level)
	for frame in 90:
		await process_frame
		if not bake or level._world_builder.navigation_region.navigation_mesh.get_polygon_count() > 0:
			break
	await physics_frame
	await physics_frame
	return level


func _switch(level: MountHoodWhiteout, id: StringName) -> LevelSwitch:
	for item in level._world_builder.interactables.get_children():
		if item is LevelSwitch and item.switch_id == id:
			return item
	return null


func _profile(level: MountHoodWhiteout) -> Array:
	var nav := level._world_builder.navigation_region.navigation_mesh
	var physical: Array = []
	for body: CollisionObject3D in level.find_children("*", "CollisionObject3D", true, false):
		for shape: CollisionShape3D in body.find_children("*", "CollisionShape3D", true, false):
			var entry := [body.global_transform, body.collision_layer, body.collision_mask,
				shape.global_transform, shape.disabled, shape.shape.get_class()]
			for field in [&"radius", &"height", &"size"]:
				if field in shape.shape:
					entry.append(shape.shape.get(field))
			physical.append(entry)
	var polygons: Array[PackedInt32Array] = []
	for i in nav.get_polygon_count():
		polygons.append(nav.get_polygon(i))
	return [physical, nav.get_vertices(), polygons]


func _check_static_works(world: MountHoodWorldBuilder, art: BlueHourAlpine) -> void:
	var shells := 0
	var cores := 0
	var links := 0
	var banks := 0
	var hubs := 0
	var aligned := true
	for piece: MeshInstance3D in world.geometry.find_children("*", "MeshInstance3D", true, false):
		if piece.name == &"ShadowCore" and piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			cores += 1
		if piece.name == &"SnowLine" and piece.visibility_range_begin > 39.0 and piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			shells += 1
		var expected := Vector3.ZERO
		if piece.mesh == art._parts[&"housing"]:
			hubs += 1
			expected = Vector3(3, 2.4, 2)
		for cut in ART.BANKS.values():
			if piece.mesh != art._parts[cut]:
				continue
			banks += 1
			expected = Vector3(2, 1.3, roundf(piece.mesh.get_aabb().size.z))
			if not piece.visibility_parent.is_empty() and piece.get_node(piece.visibility_parent).name == &"SnowLine":
				links += 1
		if expected != Vector3.ZERO:
			var shape := piece.get_parent().get_child(1) as CollisionShape3D
			aligned = aligned and shape != null and shape.shape is BoxShape3D
			aligned = aligned and (shape.shape as BoxShape3D).size.is_equal_approx(expected)
	_expect(cores == 11, "Simple shadow cores under eight banks and three housings")
	_expect(shells == 8, "Both sides have distant contours")
	_expect(links == 8, "Single owner of each near to far transition")
	_expect(hubs == 3 and banks == 8, "All three winches and all four lengths of drift fitted")
	_expect(aligned, "Authored static box extents match the visible installations")
	_expect(world.presentation.find_children("ClubPatroller", "Node3D", true, false).size() == 2, "Both snowmen installed")
	_expect(art._drums.size() == 3, "Three working drums")


func _check_hall(art: BlueHourAlpine) -> void:
	var station := art.get_node("SummitLift") as Node3D
	_expect(station.global_position == Vector3(0, 0, -116), "Hall stays between the two gates")
	_expect(station.find_children("*", "CollisionObject3D", true, false).is_empty(), "No visual colliders")
	_expect(station.find_children("*", "NavigationRegion3D", true, false).is_empty(), "No visual navigation")
	var lamps := station.find_children("*", "OmniLight3D", true, false)
	var limited := true
	for lamp: OmniLight3D in lamps:
		limited = limited and not lamp.shadow_enabled and lamp.distance_fade_enabled
		limited = limited and lamp.distance_fade_begin + lamp.distance_fade_length <= 24.0
	_expect(lamps.size() == 3 and limited, "Three local lights with bounded range")
	var meshes := station.find_children("*", "MeshInstance3D", true, false)
	var casters := 0
	var surfaces := 0
	var inside := true
	var clear_lane := true
	var clear_ride := true
	for piece: MeshInstance3D in meshes:
		surfaces += piece.mesh.get_surface_count()
		if piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			casters += 1
		var points: PackedVector3Array = piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for p in points:
			var at: Vector3 = piece.global_transform * p
			inside = inside and at.z >= -134.01 and at.z <= -97.99
			if absf(at.x) < 8.7 and at.y < 3.44:
				clear_lane = false
			if at.z < -128.01 and at.x < -6.8 and at.y < 3.75:
				# The painted panorama hugs the outside wall above seat level.
				clear_ride = clear_ride and at.x <= -8.86 and at.y >= 1.75
	_expect(surfaces == 5 and casters == 1, "Five surfaces with just the roof casting shadows")
	_expect(art._sheaves.size() == 2, "Two driven cable sheaves")
	_expect(inside, "Portal geometry clears both shutters")
	_expect(clear_lane, "Unobstructed central lane")
	_expect(clear_ride, "Open boarding recess and clearance above rider")


func _check_ride(world: MountHoodWorldBuilder, art: BlueHourAlpine) -> void:
	var ride := world.chairlift
	_expect(ride.start_position == Vector3(-8, 1.2, -129) and ride.end_position == Vector3(-8, 1.2, -153),
		"Original ride endpoints")
	var visuals := ride.find_children("*", "MeshInstance3D", true, false)
	var shapes := ride.find_children("*", "CollisionShape3D", true, false)
	var line := art.get_node_or_null("RideLine") as MeshInstance3D
	_expect(visuals.size() == 1 and shapes.size() == 1 and line != null, "One suspended seat on the original body")
	if visuals.size() != 1 or shapes.size() != 1 or line == null:
		return
	var seat := visuals[0] as MeshInstance3D
	var shape := (shapes[0] as CollisionShape3D).shape as BoxShape3D
	_expect(shape != null and shape.size.is_equal_approx(Vector3(2.2, 0.22, 1.2)), "Original platform collision")
	_expect(seat.mesh == art._parts[&"passenger"] and line.mesh == art._parts[&"ride_line"], "Both articulated pieces fitted")
	_expect(seat.material_override == art._hall_finish and line.material_override == art._hall_finish,
		"Boarding indicators use the same power state as the hall")
	var forward_clear := true
	var points: PackedVector3Array = seat.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for point in points:
		var p: Vector3 = seat.transform * point
		# Keep the upright behind the rider and all forward parts below eye level.
		forward_clear = forward_clear and (p.z > 0.25 or p.y < 1.0) and p.x > -0.91
	_expect(forward_clear, "Suspension is aft of the passenger and the seat clears the wall")
	var cable := line.global_transform * line.get_aabb()
	var cabin := seat.global_transform * seat.get_aabb()
	_expect(cable.position.z < ride.end_position.z and cable.end.z > ride.start_position.z and
		cable.position.y > 3.6 and cabin.end.y < 3.9, "Complete cable run and portal headroom")
	# All five high chairs turn in the horizontal plane. Allow for a full
	# 0.032 radian rocking motion at the bottom of their local bounds.
	var air_gap := INF
	for rig in world._return_chairs:
		for piece: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
			var bounds := rig.global_transform.affine_inverse() * piece.global_transform * piece.get_aabb()
			var reach := maxf(absf(bounds.position.x), absf(bounds.end.x))
			var low := rig.global_position.y + bounds.position.y - reach * 0.032
			air_gap = minf(air_gap, low - maxf(cable.end.y, cabin.end.y))
	_expect(world._return_chairs.size() == 5 and is_finite(air_gap) and air_gap > 0.5,
		"Return chairs clear even the summit bracket by half a metre")


func _check_approach(level: MountHoodWhiteout, visitor: CharacterBody3D, nose: LevelSwitch) -> void:
	_expect(nose != null and nose.global_position == Vector3(6, 1.25, 3), "Nose stays in its original location")
	_expect(nose.get_interaction_label() == "BOOP THE VERY COLD NOSE", "Original prompt available")
	var camera := Camera3D.new()
	visitor.add_child(camera)
	for angle in [-79, -39, 0, 31]:
		var radians := deg_to_rad(float(angle))
		camera.global_position = nose.global_position + Vector3(sin(radians) * 2.43, 0.4, cos(radians) * 2.43)
		camera.look_at(nose.global_position + Vector3(-0.126, 0.154, 0.144))
		var direct := PlayerInteractionResolver.resolve(visitor, camera, 3.0, 1, &"interact")
		_expect(direct == nose, "Direct nose target at %s degrees" % angle)
		camera.rotate_y(0.34)
		var nearby := PlayerInteractionResolver.resolve(visitor, camera, 3.0, 1, &"get_interaction_label")
		_expect(nearby == nose, "Proximity fallback at %s degrees" % angle)
	camera.free()
	var art := level._world_builder.presentation.get_node("AlpineWorkshop") as BlueHourAlpine
	_expect(art._face.mesh == art._parts[&"curious"], "Initially curious")
	_expect(art._nose.global_position.distance_to(nose.global_position) < 0.15, "Carrot at the switch")
	var showing := 0
	for piece: MeshInstance3D in nose.find_children("*", "MeshInstance3D", true, false):
		if piece.is_visible_in_tree():
			showing += 1
	_expect(showing == 0, "No terminal artwork through the mascot")


func _check_activation(level: MountHoodWhiteout, art: BlueHourAlpine) -> void:
	var visitor := CharacterBody3D.new()
	level.add_child(visitor)
	var settings := root.get_node("SettingsManager")
	var nose := _switch(level, ART.BOOP)
	var power := _switch(level, ART.POWER)
	_check_approach(level, visitor, nose)
	power.interact(visitor)
	_expect(not power.is_active, "Early power rejected")
	_expect(not art.is_processing() and not art._powered, "No false start")
	nose.interact(visitor)
	nose.interact(visitor)
	_expect(nose.is_active and level.secrets.size() == 1, "Exactly one boop")
	_expect(art._face.mesh == art._parts[&"beaming"], "Boop changes smile")
	for frame in 4:
		await process_frame
	_expect(not is_zero_approx(art._nose.rotation.x), "Carrot reacts")
	settings.set_value(&"accessibility", &"reduced_motion", true, false)
	_expect(is_zero_approx(art._nose.rotation.x), "Reduced motion interrupts the reaction")
	level._mission_runtime.record_objective(ObjectiveDefinition.Kind.REACH_ZONE, &"snowbound_lodge")
	_switch(level, &"lodge_power").interact(visitor)
	power.interact(visitor)
	_expect(power.is_active and level._world_builder.lodge_power_switch.is_active, "Accepted mission switches")
	_expect(art._powered and not art.is_processing(), "Power visible while parked")
	_expect(bool(art._hall_finish.get_shader_parameter(&"powered")), "Boarding indicators online")
	var hub := art._drums[0].basis
	var pulley := art._sheaves[0].basis
	for frame in 4:
		await process_frame
	_expect(hub.is_equal_approx(art._drums[0].basis), "Reduced motion keeps the winch still")
	_expect(pulley.is_equal_approx(art._sheaves[0].basis), "Reduced motion keeps the overhead drive still")
	settings.set_value(&"accessibility", &"reduced_motion", false, false)
	for frame in 4:
		await process_frame
	_expect(not hub.is_equal_approx(art._drums[0].basis), "Winch rotates when powered")
	_expect(not pulley.is_equal_approx(art._sheaves[0].basis), "Cable sheave rotates when powered")


func _run() -> void:
	var settings := root.get_node("SettingsManager")
	var initial := bool(settings.get_value(&"accessibility", &"reduced_motion", false))
	settings.set_value(&"accessibility", &"reduced_motion", false, false)
	var level := await _mission()
	var world := level._world_builder
	var signature := _profile(level)
	_expect(signature[2].size() > 0, "Navigation baked")
	_expect(signature[0].size() == 49 and signature[1].size() == 36 and signature[2].size() == 34,
		"Original mission shape, navigation vertex and polygon counts")
	var art := world.presentation.get_node_or_null("AlpineWorkshop") as BlueHourAlpine
	_expect(art != null, "World builder installed the workshop")
	if art == null:
		level.free()
		_finish()
		return
	_check_static_works(world, art)
	_check_hall(art)
	_check_ride(world, art)
	ART.install(world.geometry, world.presentation)
	_expect(world.geometry.find_children("LiftDrive", "MeshInstance3D", true, false).size() == 3,
		"Second install does not duplicate the drives")
	_expect(_profile(level) == signature, "Idempotent installation preserves collision and navigation")
	await _check_activation(level, art)
	var err := level._save_checkpoint(&"checkpoint_lift_restored", Vector3(0, 1.1, -100), false)
	_expect(err == OK, "Test checkpoint saved")
	level.free()
	for frame in 6:
		await process_frame
	root.get_node("GameState").continue_requested = true
	var restored := await _mission(false)
	art = restored._world_builder.presentation.get_node("AlpineWorkshop")
	_expect(restored.secrets.size() == 1 and _switch(restored, ART.BOOP).is_active, "Boop restored")
	_expect(_switch(restored, ART.POWER).is_active, "Power restored")
	_expect(art._powered and art.is_processing(), "Restored motion")
	_expect(art._face.mesh == art._parts[&"beaming"] and art._bounce == null, "Restored smile without replay")
	_expect(bool(art._hall_finish.get_shader_parameter(&"powered")), "Restored boarding indicators")
	var ride := restored._world_builder.chairlift
	var rider := CharacterBody3D.new()
	restored.add_child(rider)
	ride.interact(rider)
	for frame in 180:
		if rider.global_position.z < -135.0:
			break
		await physics_frame
	_expect(ride.riding and rider.global_position.z < -135.0 and rider.global_position.y < 2.0, "Rider clears the new upper portal")
	for frame in 360:
		if not ride.riding:
			break
		await physics_frame
	_expect(not ride.riding and ride.position.distance_to(ride.end_position) < 0.03
		and rider.global_position.z < -154.0, "Rider disembarks beyond the summit stop")
	ride.reset_lift()
	restored.free()
	for frame in 6:
		await process_frame
	settings.set_value(&"accessibility", &"reduced_motion", true, false)
	var quiet := await _mission(false)
	art = quiet._world_builder.presentation.get_node("AlpineWorkshop")
	_switch(quiet, ART.BOOP).interact(null)
	_expect(art._face.mesh == art._parts[&"beaming"] and art._bounce == null, "Quiet boop has no autonomous movement")
	quiet.free()
	settings.set_value(&"accessibility", &"reduced_motion", initial, false)
	for frame in 5:
		await process_frame
	_finish()


func _finish() -> void:
	for issue in _failures:
		push_error(issue)
	print("BLUE HOUR ALPINE: ", "PASS" if _failures.is_empty() else "FAILED", " checks=", _checks)
	quit(int(not _failures.is_empty()))
