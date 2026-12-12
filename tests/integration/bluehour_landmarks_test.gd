extends SceneTree
## Landmark scene scope, imported mesh costs, motion and supporting cables.
const Kit := preload("res://scripts/level/bluehour_landmarks.gd")
const SURFACES := {Kit.VANCOUVER: 4, Kit.HOOD: 4, Kit.MOON: 7, Kit.PIER: 6}
# Check whole triangles, including overhanging signs. At Hood the corridor
# runs around the existing lodge. On the Moon a jump raises the camera past
# 5.5 metres. Leave that path open up to the existing far transmitter.
const PASSAGES := {
	Kit.VANCOUVER: AABB(Vector3(-4.7, 0.12, -65), Vector3(9.4, 2.9, 85)),
	Kit.HOOD: AABB(Vector3(2.0, 0.12, -124), Vector3(6.3, 2.9, 144)),
	Kit.MOON: AABB(Vector3(-4.6, 0.12, -171), Vector3(9.2, 5.71, 191)),
	Kit.PIER: AABB(Vector3(-5.9, 0.12, -150), Vector3(11.8, 2.9, 170)),
}

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, detail: String) -> void:
	if not condition:
		failures.append(detail)


func _run() -> void:
	var prefs := root.get_node("SettingsManager")
	var motion: bool = prefs.get_value(&"accessibility", &"reduced_motion", false)
	var flash: bool = prefs.get_value(&"video", &"reduced_flashes", false)
	prefs.set_value(&"video", &"reduced_flashes", false, false)
	for id in [Kit.VANCOUVER, Kit.HOOD, Kit.MOON, Kit.PIER]:
		prefs.set_value(&"accessibility", &"reduced_motion", true, false)
		var host := Node3D.new()
		root.add_child(host)
		Kit.install(host, &"unknown")
		_check(host.get_child_count() == 0, "Scenery installed outside the mission")
		Kit.install(host, id)
		Kit.install(host, id)
		_check(host.get_child_count() == 1, "Doubled landmark")
		var kit := host.get_node("BlueHourLandmarks") as Kit
		_check(not kit.is_processing(), "Startup preferences ignored")
		var pivots := _transforms(kit)
		_check_scene(kit, id)
		await process_frame
		await process_frame
		_check(pivots == _transforms(kit), "Moved with reduced motion")
		prefs.set_value(&"accessibility", &"reduced_motion", false, false)
		_check(kit.is_processing(), "No motion after live preference change")
		kit._process(0.75)
		_check(pivots[0] != kit._drive.transform, "Primary pivot stalled in " + id)
		_check(pivots[1] != kit._idler.transform, "Secondary pivot stalled in " + id)
		if kit._wheel != null:
			_check(pivots[2] != kit._wheel.transform, "Drive wheel stalled in " + id)
			_check(pivots[2].origin == kit._wheel.position, "Wheel left its bearing in " + id)
		if id == Kit.HOOD:
			_check_cables(kit)
		if id == Kit.VANCOUVER:
			prefs.set_value(&"video", &"reduced_flashes", true, false)
			var turn := kit._idler.transform
			kit._process(0.14)
			_check(turn == kit._idler.transform, "Marquee chase ignored reduced flashes")
			prefs.set_value(&"video", &"reduced_flashes", false, false)
			kit._process(0.0)
			_check(turn == kit._idler.transform, "Marquee jumped on release")
		prefs.set_value(&"accessibility", &"reduced_motion", true, false)
		var elapsed := kit._seconds
		await process_frame
		await process_frame
		_check(elapsed == kit._seconds, "Visual clock advanced under reduced motion")
		host.free()
	prefs.set_value(&"accessibility", &"reduced_motion", motion, false)
	prefs.set_value(&"video", &"reduced_flashes", flash, false)
	await process_frame
	for issue in failures:
		push_error(issue)
	if failures.is_empty():
		print("PASS Blue Hour landmarks | four destinations, ten pivots")
	quit(0 if failures.is_empty() else 1)


func _transforms(kit: Kit) -> Array[Transform3D]:
	var result: Array[Transform3D] = [kit._drive.transform, kit._idler.transform]
	if kit._wheel != null:
		result.append(kit._wheel.transform)
	return result


func _check_scene(kit: Kit, id: StringName) -> void:
	for kind in ["CollisionObject3D", "NavigationRegion3D", "Light3D", "Timer", "AudioStreamPlayer3D"]:
		_check(kit.find_children("*", kind, true, false).is_empty(), "Unexpected " + kind)
	var meshes := kit.find_children("*", "MeshInstance3D", true, false)
	_check(meshes.size() == SURFACES[id], "Wrong scene or extra draws")
	var tris := 0
	for m: MeshInstance3D in meshes:
		_check(m.material_override == kit._paint, "Material split in " + m.name)
		_check(m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Unexpected shadow")
		_check(m.visibility_range_end > 0.0, "Unbounded object in " + m.name)
		_check(m.mesh.get_surface_count() == 1, "Extra surface")
		var surface := m.mesh.surface_get_arrays(0)
		var indices: PackedInt32Array = surface[Mesh.ARRAY_INDEX]
		var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
		_check(not indices.is_empty() and indices.size() % 3 == 0, "Empty geometry")
		tris += floori(indices.size() / 3.0)
		var world := m.global_transform * vertices
		_check_triangles(world, indices, PASSAGES[id], m.name)
		for p in world:
			if p.y < 0.12 or p.y > 3.0:
				continue
			var ok := false
			match id:
				Kit.VANCOUVER:
					ok = absf(p.x) > 5.0
				Kit.HOOD:
					var lodge := p.x < 1.25 and p.z < -70.9 and p.z > -86.6
					ok = lodge or absf(p.x) > 10.84
				Kit.MOON:
					# Thin skins fixed to the original landing pod and hatch bays.
					var pod := m.name == &"Arrivals" and p.x < -5.8 and absf(p.z + 8.0) < 2.3
					var bay := m.name == &"Laboratory" and absf(p.x) > 7.73 and p.z < -37.0 and p.z > -52.4
					ok = absf(p.x) > 11.0 or pod or bay
				Kit.PIER:
					var base := m.name == &"Tideworks" and Vector2(p.x - 7.0, p.z + 136.0).length() < 0.6
					ok = absf(p.x) > 13.5 or p.z < -155.0 or base
			if not ok:
				_check(false, "Scenery on the route at %s in %s" % [p, id])
				break
	for slot in [&"clubs", &"relief"]:
		var tile := kit._paint.get_shader_parameter(slot) as Texture2D
		_check(tile != null and tile.get_size() == Vector2(1024,1024), "Missing lettering or detail")
		_check(tile.get_image().has_mipmaps(), "Unfiltered texture")
	_check(tris < 24000, "Heavy scenery in " + id)
	print(id, " | ", meshes.size(), " surfaces, ", tris, " triangles")


func _check_triangles(
		world: PackedVector3Array, indices: PackedInt32Array, lane: AABB, label: StringName
) -> void:
	for i in range(0, indices.size(), 3):
		var bounds := AABB(world[indices[i]], Vector3.ZERO)
		bounds = bounds.expand(world[indices[i + 1]]).expand(world[indices[i + 2]])
		if not bounds.grow(0.005).intersects(lane):
			continue
		var face := PackedVector3Array([world[indices[i]], world[indices[i + 1]], world[indices[i + 2]]])
		# A diagonal bridge may span the whole slab yet stay safely above
		# the centre of it. Clip the actual face against all six boundaries.
		for axis in range(3):
			face = _clip(face, axis, lane.position[axis], -1.0)
			face = _clip(face, axis, lane.end[axis], 1.0)
		if not face.is_empty():
			_check(false, "Triangle in the throughway at %s in %s" % [bounds, label])
			return


func _clip(face: PackedVector3Array, axis: int, edge: float, side: float) -> PackedVector3Array:
	if face.is_empty():
		return face
	var inside := PackedVector3Array()
	var start := face[-1]
	var a := (start[axis] - edge) * side
	for end in face:
		var b := (end[axis] - edge) * side
		if (a > 0.0) != (b > 0.0):
			inside.append(start.lerp(end, a / (a - b)))
		if b <= 0.0:
			inside.append(end)
		start = end
		a = b
	return inside


func _check_cables(kit: Kit) -> void:
	var line := Kit.TRAM_HIGH - Kit.TRAM_LOW
	var along := Vector3(line.x, 0.0, line.z)
	for step in range(160):
		kit._process(0.2)
		var sum := 0.0
		for car: MeshInstance3D in [kit._drive, kit._idler]:
			var travel := car.position - Kit.TRAM_LOW
			var t := along.dot(travel) / along.length_squared()
			var span := Kit.TRAM_LOW.lerp(Kit.TRAM_HIGH, t)
			span.y -= 4.0 * Kit.SAG * t * (1.0 - t)
			_check(t > 0.15 and t < 0.85, "Car enters a terminal")
			_check(absf(car.position.y - span.y) < 0.001, "Carrier leaves sagging rope")
			_check(absf(car.position.distance_to(span) - Kit.LANE) < 0.001, "Carrier leaves its lane")
			sum += t
		_check(absf(sum - 1.0) < 0.001, "Cable length changed")
