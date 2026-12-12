extends SceneTree
## Visual-only, one opaque surface per spatial batch, proper motion preferences.
## Run with res://tests/integration/bluehour_venue_test.gd.

const Venue := preload("res://scripts/level/bluehour_venue.gd")
# Sample from approach height to the original signs, controls and reward.
const SIGHT_LINES := {
	"parks": [Vector3(0, 1.56, 10), Vector3(0, 4.32, -18.84)],
	"shed switch": [Vector3(-2, 1.56, -30), Vector3(-5.8, 1.32, -39)],
	"shed header": [Vector3(-2, 1.1, -24), Vector3(0, 3.65, -42.79)],
	"intake": [Vector3(2, 1.56, -30), Vector3(0, 3.12, -42.79)],
	"upper lane": [Vector3(3.1, 2.31, -58), Vector3(3.3, 2.31, -72)],
	"lab header": [Vector3(0, 1.56, -91), Vector3(0, 4.28, -109.34)],
	"park entrance": [Vector3(5, 1.56, -100), Vector3(11.8, 1.5, -103)],
	"return": [Vector3(14, 1.56, -103), Vector3(25, 1.4, -108)],
	"lab switch": [Vector3(0, 1.56, -110), Vector3(8.5, 1.32, -117)],
	"transfer": [Vector3(3, 1.56, -119), Vector3(0, 2, -124)],
	"verdict": [Vector3(0, 1.56, -138), Vector3(-8.1, 4.7, -147.5)],
	"claim": [Vector3(-5, 1.56, -160), Vector3(0, 4.6, -165.65)],
	"reward": [Vector3(0, 1.56, -129), Vector3(0, 1.2, -146)],
}
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, issue: String) -> void:
	if not ok:
		failures.append(issue)


func _run() -> void:
	var settings := root.get_node("SettingsManager")
	var original_motion: bool = settings.get_value(&"accessibility", &"reduced_motion", false)
	var original_flash: bool = settings.get_value(&"video", &"reduced_flashes", false)
	settings.set_value(&"accessibility", &"reduced_motion", false, false)
	settings.set_value(&"video", &"reduced_flashes", false, false)
	var host := Node3D.new()
	root.add_child(host)
	Venue.install(host)
	var venue := host.get_node("BlueHourVenue") as Venue
	for kind in ["CollisionObject3D", "NavigationRegion3D", "Light3D", "Timer", "AudioStreamPlayer3D"]:
		_check(venue.find_children("*", kind, true, false).is_empty(), "Unexpected " + kind)
	var parts := venue.find_children("*", "MeshInstance3D", true, false)
	_check(parts.size() >= 9 and parts.size() <= 24, "Unexpected surface count")
	var tris := 0
	var plates := {}
	var wind := false
	for m: MeshInstance3D in parts:
		_check(m.mesh != null and m.mesh.get_surface_count() == 1, "Extra batch in " + m.name)
		_check(m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Shadow in " + m.name)
		_check(m.material_override == venue._paint, "Private override in " + m.name)
		_check(m.visibility_range_end > 0.0, "Infinite range in " + m.name)
		_sight_lines(m)
		var arrays := m.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var plate: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		_check(plate.size() == vertices.size() and not plate.is_empty(), "Missing material codes")
		_check(not indices.is_empty() and indices.size() % 3 == 0, "Missing triangles")
		for uv in plate:
			if absf(uv.x - roundf(uv.x)) > 0.015 or uv.y < -0.001 or uv.y > 1.001:
				_check(false, "Corrupt finish index or cloth weight in " + m.name)
				break
			plates[roundi(uv.x)] = true
			wind = wind or uv.y > 0.99
		tris += floori(indices.size() / 3.0)
		# Keep the transfer opening and the entire chase axis unobstructed.
		for vertex in vertices:
			var p := m.global_transform * vertex
			if p.y <= 0.14 or p.y >= 2.89:
				continue
			var center := absf(p.x) < 2.7 and p.z > -165.5 and p.z < 18.0
			var park := p.x > 8.0 and p.x < 30.7 and absf(p.z + 103.0) < 2.48
			# Copper skin on the original 0.5 m wide, 1.4 m tall service divider.
			var divider := absf(p.x - 1.55) < 0.303 and p.y <= 1.405 and absf(p.z + 65.0) < 2.91
			if (center and not divider) or park:
				_check(false, "Venue blocks travel at %s in %s" % [p,m.name])
				break
	_check(tris > 0 and tris < 100000, "Unexpected total triangle cost")
	_check(wind, "Pennants have lost their cloth weights")
	for index in range(14):
		_check(plates.has(index), "Missing finish %s" % index)
	for uniform in [&"clubs", &"relief"]:
		var atlas := venue._paint.get_shader_parameter(uniform) as Texture2D
		_check(atlas != null and atlas.get_size() == Vector2(1024, 1024), "Invalid atlas size")
		_check(atlas.get_image().has_mipmaps(), "Missing mipmaps")
	var drives := [venue._second, venue._minute, venue._hour, venue._carousel, venue._needle, venue._governor]
	for drive: MeshInstance3D in drives:
		var old_transform := drive.transform
		venue._process(2.0)
		_check(not old_transform.is_equal_approx(drive.transform), drive.name + " never turns")
	venue.impound()
	venue._process(0.25)
	var progress: float = venue._paint.get_shader_parameter(&"impounded")
	_check(progress > 0.0 and progress < 1.0, "Score did not start to change")
	settings.set_value(&"accessibility", &"reduced_motion", true, false)
	_check(not venue.is_processing(), "Live motion setting ignored")
	_score_is_still(venue)
	var seconds := venue._seconds
	var fixed: Array[Transform3D] = []
	for drive: MeshInstance3D in drives:
		fixed.append(drive.transform)
	await process_frame
	await process_frame
	for index in drives.size():
		_check(fixed[index].is_equal_approx(drives[index].transform), drives[index].name + " still turning")
	_check(venue._seconds == seconds, "Shader time advances in reduced motion")
	var quiet := Node3D.new()
	root.add_child(quiet)
	Venue.install(quiet)
	var next := quiet.get_node("BlueHourVenue") as Venue
	_check(not next.is_processing(), "Restored motion setting ignored")
	_check(next._paint != venue._paint, "Score and time leak into next mission")
	settings.set_value(&"accessibility", &"reduced_motion", false, false)
	settings.set_value(&"video", &"reduced_flashes", true, false)
	next.impound()
	_score_is_still(next)
	host.free()
	quiet.free()
	settings.set_value(&"accessibility", &"reduced_motion", original_motion, false)
	settings.set_value(&"video", &"reduced_flashes", original_flash, false)
	await process_frame
	for issue in failures:
		push_error(issue)
	if failures.is_empty():
		print("PASS Blue Hour venue | %s surfaces, %s triangles" % [parts.size(), tris])
	quit(0 if failures.is_empty() else 1)


func _sight_lines(m: MeshInstance3D) -> void:
	var bounds := m.get_aabb()
	var points := m.mesh.get_faces()
	for label in SIGHT_LINES:
		var line: Array = SIGHT_LINES[label]
		var a := m.to_local(line[0])
		var b := m.to_local(line[1])
		if not bounds.intersects_segment(a, b):
			continue
		for i in range(0, points.size(), 3):
			if Geometry3D.segment_intersects_triangle(a, b, points[i], points[i+1], points[i+2]) != null:
				_check(false, "%s hides %s" % [m.name, label])
				break


func _score_is_still(venue: Venue) -> void:
	_check(venue._paint.get_shader_parameter(&"impounded") == 1.0, "Score did not settle")
	_check(venue._paint.get_shader_parameter(&"notice") == 0.0, "Score still pulses")
