class_name MissionWeatherParticles
extends RefCounted


static func create(use_cpu: bool, weather_amount: int) -> GeometryInstance3D:
	var weather: GeometryInstance3D
	if use_cpu:
		weather = CPUParticles3D.new()
	else:
		var gpu_weather := GPUParticles3D.new()
		gpu_weather.visibility_aabb = AABB(Vector3(-16, -12, -16), Vector3(32, 24, 32))
		weather = gpu_weather
	weather.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	weather.name = "MissionWeather"
	weather.position.y = 8.0
	weather.amount = weather_amount
	weather.lifetime = 1.25
	weather.local_coords = false
	weather.emitting = false
	return weather


static func configure(weather: GeometryInstance3D, weather_id: StringName) -> void:
	var snowing := weather_id == &"snow"
	var raining := weather_id in [&"rain", &"storm"]
	weather.visible = snowing or raining
	weather.emitting = weather.visible
	if not weather.emitting:
		return
	# Rain and storm use the same emitter. Preserve its render resources
	# through a dry room or a same-zone encounter state change.
	var style := &"rain" if raining else &"snow"
	if weather.get_meta(&"flake_style", &"") == style:
		return
	weather.set_meta(&"flake_style", style)
	var direction := Vector3(0.12, -1, 0.05) if raining else Vector3(0.18, -1, 0.08)
	var spread := 4.0 if raining else 20.0
	var minimum_speed := 15.0 if raining else 2.5
	var maximum_speed := 20.0 if raining else 4.5
	var flake := QuadMesh.new()
	flake.size = Vector2(0.018, 0.48) if raining else Vector2(0.075, 0.075)
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = Color(0.58, 0.76, 0.86, 0.5) if raining else Color(0.92, 0.97, 1.0, 0.78)
	flake.material = material
	if weather is CPUParticles3D:
		var cpu := weather as CPUParticles3D
		cpu.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		cpu.emission_box_extents = Vector3(14, 1, 14)
		cpu.direction = direction
		cpu.spread = spread
		cpu.initial_velocity_min = minimum_speed
		cpu.initial_velocity_max = maximum_speed
		cpu.mesh = flake
	else:
		var process := ParticleProcessMaterial.new()
		process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		process.emission_box_extents = Vector3(14, 1, 14)
		process.direction = direction
		process.spread = spread
		process.initial_velocity_min = minimum_speed
		process.initial_velocity_max = maximum_speed
		weather.process_material = process
		weather.draw_pass_1 = flake
