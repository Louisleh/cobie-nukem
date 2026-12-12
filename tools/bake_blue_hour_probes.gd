extends SceneTree
## Bake the static venue into five-face probes with Godot's own camera.
## Run windowed with --resolution 512x512 --fixed-fps 30, through the
## isolated runner. Pass -- --output=/absolute/path/to/empty/directory.
## Never load player state, gameplay or the live mission for these renders.
const FACE := 512
const PROBES := {
	"ballpark": Vector3(0,0.19,0),
	"court": Vector3(0,0.19,-147),
	"lockers": Vector3(0,0.19,-32),
	"registry": Vector3(0,0.19,-103)
}
const RAIN := preload("res://scripts/level/bluehour_ground.gd")
const FORWARD := [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.UP,Vector3.DOWN]


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	var destination := ""
	var avenue := false
	for arg in OS.get_cmdline_user_args():
		if arg == "--harbour": avenue = true
		if arg.begins_with("--output="):
			destination = arg.trim_prefix("--output=")
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty() or not destination.is_absolute_path():
		push_error("Run the probe bake in isolated storage with an absolute output directory.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(destination)
	root.content_scale_size = Vector2i(FACE,FACE)
	root.msaa_3d = Viewport.MSAA_4X
	var scene := Node3D.new()
	root.add_child(scene)
	var probes := PROBES.duplicate()
	if avenue:
		probes.clear()
		for i in RAIN.ROOMS.size():
			probes[RAIN.ROOMS[i]] = Vector3(0,.19,RAIN.CENTRES[i])
		scene.add_child(preload("res://scenes/levels/vancouver/rain_city_presentation.tscn").instantiate())
		var rain := VancouverWaterfrontWorldBuilder.new()
		rain.build_navigation = false
		scene.add_child(rain)
		rain.build(scene)
		for body: StaticBody3D in scene.find_children("*","StaticBody3D",true,false):
			if body.has_meta(&"surface_id"):
				body.hide()
	else:
		var layout := SalmonCreekWorldBuilder.new()
		scene.add_child(layout)
		layout.build_render_preview(scene)
		# Prevent feedback when refreshing an existing probe.
		for mesh: CSGBox3D in scene.find_children("*","CSGBox3D",true,false):
			if mesh.name.ends_with("Floor") or mesh.name == &"WetSportsField":
				mesh.hide()
	var camera := Camera3D.new()
	camera.fov = 91.0
	scene.add_child(camera)
	camera.make_current()
	for key: String in probes:
		var atlas := Image.create(FACE*3,FACE*2,false,Image.FORMAT_RGB8)
		for i in FORWARD.size():
			var point: Vector3 = probes[key]
			var up := Vector3.UP if i < 4 else Vector3.BACK
			camera.look_at_from_position(point,point+FORWARD[i],up)
			camera.reset_physics_interpolation()
			for j in 4: await process_frame
			await RenderingServer.frame_post_draw
			var tile := root.get_texture().get_image()
			if tile.get_size() != Vector2i(FACE,FACE):
				push_error("Probe edges require a square 512 pixel window.")
				quit(1)
				return
			tile.convert(Image.FORMAT_RGB8)
			atlas.blit_rect(tile,Rect2i(0,0,FACE,FACE),Vector2i(i%3,i/3)*FACE)
		var file := destination.path_join(key+"_probe.webp")
		var err := atlas.save_webp(file,false,0.94)
		if err != OK:
			push_error(error_string(err))
			quit(1)
			return
		print("BAKED ",key," ",atlas.get_size())
	scene.queue_free()
	for j in 8: await process_frame
	quit(0)
