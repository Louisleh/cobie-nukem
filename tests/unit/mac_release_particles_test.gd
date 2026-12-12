extends SceneTree

class CpuMissionPresentation extends MissionPresentation:
	func _uses_cpu_particles() -> bool:
		return true


class CpuFetchProjectile extends FetchProjectile:
	func _uses_cpu_particles() -> bool:
		return true


class CpuPrewarmer extends SalmonPipeline:
	func _uses_cpu_particles() -> bool:
		return true


const FETCH := preload("res://scenes/weapons/fetch_projectile.tscn")
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_expect(ParticleBackend.needs_cpu_particles(true, true, &"gl_compatibility"), "Only the macOS release Compatibility template selects CPU")
	_expect(not ParticleBackend.needs_cpu_particles(false, true, &"gl_compatibility"), "Web and other native targets retain GPU")
	_expect(not ParticleBackend.needs_cpu_particles(true, false, &"gl_compatibility"), "Editor and debug retain GPU")
	_expect(not ParticleBackend.needs_cpu_particles(true, true, &"forward_plus"), "Other macOS renderers retain GPU")
	_test_weather()
	await _test_fetch()
	await _test_prewarm()
	for failure in failures:
		push_error(failure)
	print("MAC RELEASE PARTICLES: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)


func _test_weather() -> void:
	var player := Node3D.new()
	root.add_child(player)
	var presentation := CpuMissionPresentation.new()
	root.add_child(presentation)
	presentation._player = player
	presentation._level = player
	presentation._add_player_weather()
	var weather := player.get_node_or_null("MissionWeather") as CPUParticles3D
	_expect(weather != null, "Production weather selects a CPU emitter under the fallback")
	if weather != null:
		var profile := ZonePresentationProfile.new()
		profile.particle_budget = 21
		profile.weather = &"rain"
		presentation._apply_zone_render_profile(profile)
		_expect(weather.amount == 21 and weather.emitting and is_equal_approx(weather.lifetime, 1.25), "Zone budget and rain lifetime are preserved")
		var rain_mesh := weather.mesh as QuadMesh
		var rain_shader := rain_mesh.material as ShaderMaterial
		_expect(rain_shader != null and rain_shader.shader != null and not rain_shader.get_shader_parameter("snow"), "Rain uses the tapered view-space material")
		_expect(rain_mesh.size.is_equal_approx(Vector2(0.018, 0.48)) and weather.emission_box_extents == Vector3(14, 1, 14), "Rain keeps billboard and authored volume")
		_expect(weather.direction.is_equal_approx(Vector3(0.12, -1, 0.05)) and weather.spread == 4 and weather.initial_velocity_min == 15 and weather.initial_velocity_max == 20, "Rain keeps spread, direction and speed")
		presentation._configure_player_weather(&"snow")
		var snow_shader := (weather.mesh as QuadMesh).material as ShaderMaterial
		_expect(snow_shader != null and snow_shader.get_shader_parameter("snow"), "Snow uses soft circular flakes")
		_expect((weather.mesh as QuadMesh).size.is_equal_approx(Vector2(0.075, 0.075)) and weather.spread == 20 and weather.initial_velocity_min == 2.5 and weather.initial_velocity_max == 4.5, "Snow keeps particle size and motion")
		presentation._configure_player_weather(&"none")
		_expect(not weather.emitting, "An indoor zone stops CPU weather emission")
	presentation.free()
	player.free()


func _test_fetch() -> void:
	var projectile := FETCH.instantiate() as FetchProjectile
	projectile.set_script(CpuFetchProjectile)
	root.add_child(projectile)
	var trail := projectile.get_node_or_null("GoldenTrail") as CPUParticles3D
	_expect(trail != null and projectile.find_children("*", "GPUParticles3D", true, false).is_empty(), "Live Fetch replaces its GPU placeholder before it allocates a process material")
	if trail != null:
		_expect(trail.mesh is SphereMesh and trail.amount == 18 and is_equal_approx(trail.lifetime, 0.4) and not trail.local_coords, "CPU trail keeps the mesh, particle count, lifetime and coordinates")
		_expect(trail.direction == Vector3.ZERO and trail.gravity == Vector3.ZERO and trail.spread == 180 and is_equal_approx(trail.initial_velocity_min, 0.1) and is_equal_approx(trail.initial_velocity_max, 0.35), "CPU trail keeps the authored movement")
		_expect(is_equal_approx(trail.scale_amount_min, 0.45) and is_equal_approx(trail.scale_amount_max, 1.0), "CPU trail keeps the authored scale range")
		for shot in 4:
			projectile.activate_from_pool()
			projectile.set_golden_trail(true)
			_expect(trail.emitting, "CPU trail emits on pooled activation")
			projectile.deactivate_for_pool()
			_expect(not trail.emitting and projectile.get_node("GoldenTrail") == trail, "CPU trail stops and survives pool return")
	projectile.queue_free()
	await process_frame


func _test_prewarm() -> void:
	var prewarmer := CpuPrewarmer.new()
	root.add_child(prewarmer)
	prewarmer.warm(PackedStringArray(["res://scenes/weapons/fetch_projectile.tscn"]))
	var observed := false
	for frame in 10:
		await process_frame
		if prewarmer._samples == null:
			continue
		var trail := prewarmer._samples.get_node_or_null("GoldenTrail") as CPUParticles3D
		if trail != null:
			observed = true
			_expect(trail.emitting and trail.amount == 3 and trail.mesh is SphereMesh, "Fetch prewarms an active, bounded CPU sample")
	_expect(observed and prewarmer._viewport == null, "CPU prewarm runs and frees the private viewport")
	prewarmer.queue_free()
	await process_frame


func _expect(condition: bool, reason: String) -> void:
	if not condition and reason not in failures:
		failures.append(reason)
