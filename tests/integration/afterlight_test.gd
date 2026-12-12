extends SceneTree
## Run against the working tree and the exported resource pack.
const Trim := preload("res://scripts/level/afterlight.gd")
const Episode := preload("res://resources/campaign/episode_one.tres")
const PARTS := [
	"pressure", "contact", "notice", "park", "hearing", "forepaw", "highland", "orbit",
	"port", "coast", "midway", "powdercat", "lunar", "tug", "seabird", "pelican", "orb", "docket",
	"cowl", "parcel", "cycle", "oceanfront", "bulkhead", "railing"
]
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)


func _run() -> void:
	var set_piece := Node3D.new()
	root.add_child(set_piece)
	for id in PARTS:
		var kit := load("res://assets/models/environment/afterlight_%s.glb" % id) as PackedScene
		_check(kit != null, "Missing " + id)
		if kit == null:
			continue
		var model := Trim.fit(set_piece, kit)
		var surfaces := model.find_children("*", "MeshInstance3D", true, false)
		_check(not surfaces.is_empty(), id + " has no surfaces")
		_check(model.find_children("*", "CollisionObject3D", true, false).is_empty(), id + " adds collision")
		for part: MeshInstance3D in surfaces:
			_check(part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, id + " casts a shadow")
			_check(part.mesh.get_surface_count() > 0 and part.get_aabb().size.length() > 0.01, id + " empty mesh")
		model.free()
	var sample := Node3D.new()
	set_piece.add_child(sample)
	AnimalControlWalker.WalkerDefeatEffect.warm_materials(sample)
	_check(sample.get_child_count() == 2 and sample.has_node("CoreBurst"), "Missing finale preview draw")
	_check(sample.find_children("*", "Light3D", true, false).is_empty()
			and sample.find_children("*", "Timer", true, false).is_empty(), "Active preview effect")
	for paper: MeshInstance3D in sample.get_children():
		_check(paper.mesh != null and paper.material_override != null, "Missing finale material")
	sample.free()
	Trim.park(set_piece)
	var pools := set_piece.get_node("LampHaze") as MeshInstance3D
	_check(pools.mesh.get_surface_count() == 1, "Lamp haze requires one batch")
	var materials := preload("res://scripts/level/salmon_finishes.gd").new()
	var finishes := {}
	for z in [-33, -65, -94, -146]:
		var here := Vector3(0, 0, z)
		var finish := materials.architecture("Floor", here, &"concrete", Color.WHITE) as ShaderMaterial
		_check(finish == materials.architecture("Floor", here, &"concrete", Color.WHITE), "Repeated floor allocates")
		for field in ["paint", "relief"]:
			var image := finish.get_shader_parameter(field) as Texture2D
			_check(image != null and image.get_size() == Vector2(1024,1024), "Map " + field)
			finishes[image] = true
	_check(finishes.size() == 8, "Missing floor family")
	for id in ["municipal_snowcat", "lunar_leashmaster", "ventura_tidebreaker",
			"compliance_gull", "vacuum_compliance_orb", "citation_pelican"]:
		var actor := (load("res://scenes/enemies/%s.tscn" % id) as PackedScene).instantiate() as EnemyAgent
		set_piece.add_child(actor)
		if actor is MunicipalSnowcat:
			_check(actor.has_node("Visual/Coachwork"), "Missing body " + id)
			for side in ["Left", "Right"]:
				var flap := actor.get_node("Visual/Panel" + side) as MeshInstance3D
				_check(flap.mesh == null and flap.get_child_count() > 0, "Old full-width panel " + id)
				flap.hide()
				_check(not flap.get_child(0).is_visible_in_tree() and actor.get_node("Visual/Core").visible, "Phase visibility " + id)
		else:
			_check(actor.has_node("Visual/Patrol"), "Missing flier " + id)
			if id != "vacuum_compliance_orb":
				_check(actor._aerofoils.size() >= 2, "Wing pivots " + id)
		actor.posture._motion_changed(&"accessibility", &"reduced_motion", true)
		_check(actor.posture.still and actor.get_node("Visual").scale == Vector3.ONE, "Motion reset " + id)
		actor.free()
	var grove := Node3D.new()
	set_piece.add_child(grove)
	preload("res://scripts/level/afterlight_forest.gd").creek(grove)
	_check(grove.get_child_count() == 2, "Expected two grove batches")
	var interior := Rect2(-7.5, -85, 15, 65.5)
	for trees: MeshInstance3D in grove.get_children():
		var points: PackedVector3Array = trees.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		_check(points.size() > 0 and points.size() % 6 == 0, "Incomplete canopy")
		for i in range(0, points.size(), 6):
			var bounds := Rect2(Vector2(points[i].x, points[i].z), Vector2.ZERO)
			for j in range(i + 1, i + 6):
				bounds = bounds.expand(Vector2(points[j].x, points[j].z))
			_check(not bounds.intersects(interior, true), "Fir inside intake at %s" % bounds)
	set_piece.free()
	for index in [3, 4]:
		var level := (load(Episode.cards[index].scene_path) as PackedScene).instantiate()
		level.spawn_player = false
		level.build_navigation = false
		level.setup_presentation = false
		root.add_child(level)
		var kit := level.get_node("AuthoredPresentation/MissionPresentationKit")
		var mark := kit.find_child("*__LanderBody" if index == 3 else "*__MarinaOffice", true, false) as MeshInstance3D
		_check(mark != null and mark.is_visible_in_tree() and is_equal_approx(mark.global_position.z, -8 if index == 3 else -61)
			and mark.global_position.y > 1, "Imported location fell below the world")
		var wall := level.get_node("AuthoredGameplayLayout").find_child("*_LeftBoundary", true, false)
		_check(wall != null and wall.get_child_count() >= 3 and wall.collision_layer != 0, "Boundary missing")
		level.free()
	await process_frame
	if failures.is_empty():
		print("AFTERLIGHT: PASS (%d kits, grove clearance, floors, light batch, 6 silhouettes, motion, Moon and Ventura)" % PARTS.size())
	else:
		for failure in failures:
			push_error(failure)
	quit(0 if failures.is_empty() else 1)
