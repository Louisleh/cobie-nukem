class_name SalmonPipeline
extends Node

signal completed

const TILE_SIZE := 1.0
const DRAW_FRAMES := 2

var _viewport: SubViewport
var _camera: Camera3D
var _samples: Node3D
var _scene_paths := PackedStringArray()
var _next_scene := 0
var _frames_remaining := 0


func warm(scene_paths: PackedStringArray) -> void:
	if _viewport != null:
		return
	_scene_paths = scene_paths.duplicate()
	_next_scene = 0
	_frames_remaining = 0
	_viewport = SubViewport.new()
	_viewport.name = "PipelineWarmupViewport"
	_viewport.size = Vector2i(128, 128)
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.current = true
	_viewport.add_child(_camera)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45.0, -30.0, 0.0)
	_viewport.add_child(light)
	set_process(true)


func _process(_delta: float) -> void:
	if _frames_remaining > 0:
		_frames_remaining -= 1
		if _frames_remaining > 0:
			return
	if _samples != null:
		_samples.free()
		_samples = null
	if _next_scene >= _scene_paths.size():
		set_process(false)
		_viewport.queue_free()
		_viewport = null
		completed.emit()
		return

	var path := _scene_paths[_next_scene]
	_next_scene += 1
	_samples = _collect_samples(path)
	_viewport.add_child(_samples)
	_arrange_samples(_samples)
	for sample in _samples.get_children():
		if sample is CPUParticles3D:
			sample.emitting = true
	_frames_remaining = DRAW_FRAMES


func _collect_samples(path: String) -> Node3D:
	var result := Node3D.new()
	result.name = "RenderSamples"
	var packed := load(path) as PackedScene if ResourceLoader.exists(path, "PackedScene") else null
	if packed == null:
		return result

	# Keep the source detached so gameplay _ready() never runs. Only render
	# geometry enters the private world, without gameplay scripts or children.
	var source := packed.instantiate()
	if source == null:
		return result
	var geometry := source.find_children("*", "GeometryInstance3D", true, false)
	if source is GeometryInstance3D:
		geometry.push_front(source)
	for visual in geometry:
		var sample: GeometryInstance3D
		if visual is GPUParticles3D and source is FetchProjectile and _uses_cpu_particles():
			sample = FetchProjectile.create_cpu_trail(visual)
		else:
			sample = visual.duplicate(0) as GeometryInstance3D
		for child in sample.get_children():
			child.free()
		sample.visible = true
		if sample is GPUParticles3D and sample.process_material == null and source is FetchProjectile:
			sample.process_material = FetchProjectile.create_trail_process_material()
		if sample is GPUParticles3D or sample is CPUParticles3D:
			sample.amount = mini(sample.amount, 3)
			sample.preprocess = 0.2
			if sample is GPUParticles3D:
				sample.emitting = true
		result.add_child(sample)
	source.free()
	return result


func _uses_cpu_particles() -> bool:
	return ParticleBackend.requires_cpu_particles()


func _arrange_samples(samples: Node3D) -> void:
	var side := maxi(1, ceili(sqrt(float(samples.get_child_count()))))
	_camera.size = float(side) * TILE_SIZE
	_camera.position = Vector3(0.0, 0.0, 2.0)
	for index in samples.get_child_count():
		var sample := samples.get_child(index) as GeometryInstance3D
		var bounds := sample.get_aabb()
		if sample is CPUParticles3D and sample.mesh != null:
			bounds = sample.mesh.get_aabb()
		var max_extent := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
		var scale_factor := 0.63 * TILE_SIZE / maxf(max_extent, 0.001)
		var column := index % side
		@warning_ignore("integer_division")
		var row := index / side
		var tile := Vector2(column + 0.5, row + 0.5) - Vector2.ONE * _camera.size * 0.5
		var basis := Basis.from_euler(Vector3(0.35, -0.15, 0.0)).scaled(Vector3.ONE * scale_factor)
		sample.transform = Transform3D(basis, Vector3(tile.x, -tile.y, 0.0) - basis * bounds.get_center())
