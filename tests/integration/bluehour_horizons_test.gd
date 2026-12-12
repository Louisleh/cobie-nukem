extends SceneTree
## Apply real runtime zone transitions. The builder's sky alone cannot
## detect a profile replacing its fog as the encounter starts.
const EPISODE := preload("res://resources/campaign/episode_one.tres")
const LIMIT := [0.0,0.014,0.006,0.003,0.014]
var _errors: Array[String] = []


func _initialize() -> void:
	_travel.call_deferred()


func _travel() -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		push_error("Requires isolated player data")
		quit(1)
		return
	var output := OS.get_environment("COBIE_HORIZON_STILLS")
	if not output.is_empty():
		DirAccess.make_dir_recursive_absolute(output)
	var count := 0
	for index in range(1,EPISODE.cards.size()):
		var scene := (load(EPISODE.cards[index].scene_path) as PackedScene).instantiate() as Node3D
		scene.set("build_navigation",false)
		root.add_child(scene)
		current_scene = scene
		for layer in scene.find_children("*","CanvasLayer",true,false):
			if layer is PauseMenu:
				layer.set_suppressed(true)
				if layer.visible: layer.resume()
		paused = false
		for i in 12: await process_frame
		var show := scene.get_node_or_null("MissionPresentation") as MissionPresentation
		var backdrop := scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if show == null or show._hud == null or show._player == null or backdrop == null:
			_errors.append("Missing live mission presentation in " + str(scene.name))
		else:
			if not output.is_empty():
				await RenderingServer.frame_post_draw
				var frame := root.get_texture().get_image()
				var err := frame.save_png(output.path_join("live-%d.png" % index))
				if err != OK: _errors.append(error_string(err))
			var env := backdrop.environment
			for key: StringName in show._zone_profiles:
				show.on_zone_entered(key,"")
				var profile := show._zone_profiles[key] as ZonePresentationProfile
				count += 1
				if env.sky == null or env.sky.sky_material == null:
					_errors.append("No horizon in "+str(key))
				if env.fog_enabled != profile.fog_enabled or not is_equal_approx(env.fog_density,profile.fog_density):
					_errors.append("Runtime atmosphere did not follow "+str(key))
				if env.fog_enabled and env.fog_density > LIMIT[index]:
					_errors.append("Near-field wash in %s (%s)" % [key,env.fog_density])
		scene.queue_free()
		current_scene = null
		for i in 8: await process_frame
	var deadline := Time.get_ticks_msec() + 320
	while Time.get_ticks_msec() < deadline: await process_frame
	if count != 20: _errors.append("Expected 20 zone transitions, observed %d" % count)
	for error in _errors: push_error(error)
	print("BLUE HOUR HORIZONS: ", count," zones, ", "PASS" if _errors.is_empty() else "FAIL")
	quit(0 if _errors.is_empty() else 1)
