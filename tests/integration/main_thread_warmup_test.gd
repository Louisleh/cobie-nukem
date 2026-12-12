extends SceneTree

var title_scene: PackedScene
var select_scene: PackedScene
const MENU_PATH := "res://scenes/menus/main_menu.tscn"
var failures: Array[String] = []
var destination_path := ""
var extra_path := ""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	title_scene = load("res://scenes/menus/title_screen.tscn") as PackedScene
	select_scene = load("res://scenes/menus/level_select.tscn") as PackedScene
	destination_path = "user://qa_warmup_%d.tscn" % OS.get_process_id()
	extra_path = "user://qa_warmup_%d.tres" % OS.get_process_id()
	var fixture := Node.new()
	var packed := PackedScene.new()
	_expect(packed.pack(fixture) == OK, "destination packs")
	fixture.free()
	_expect(ResourceSaver.save(packed, destination_path) == OK, "destination saves")
	_expect(ResourceSaver.save(Resource.new(), extra_path) == OK, "additional resource saves")
	await _test_title()
	await _test_select()
	_clear_scene()
	DirAccess.remove_absolute(destination_path)
	DirAccess.remove_absolute(extra_path)
	# The rejected cards exercise the real menu error cue. Eight simulated
	# frames can pass before the audio driver mixes the queued voice stops.
	# Allow a bounded interval of mixer time before checking process exit.
	var drain_until := Time.get_ticks_msec() + 320
	for frame in 8:
		await process_frame
	while Time.get_ticks_msec() < drain_until:
		await process_frame
	if failures.is_empty():
		print("MAIN THREAD WARMUP TESTS: PASS")
	else:
		for failure in failures:
			push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _test_title() -> void:
	for cycle in 3:
		var title := title_scene.instantiate()
		title.minimum_warmup_seconds = 0.0
		root.add_child(title)
		_expect(not title.can_accept_input(), "title initially guards launch")
		for frame in 90:
			if title.can_accept_input():
				break
			await process_frame
		_expect(title.can_accept_input() and title._preloaded_menu is PackedScene, "title readiness requires a real loaded menu")
		_expect(ResourceLoader.load_threaded_get_status(MENU_PATH) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "title never creates an outstanding worker transaction")
		title.free()
		await process_frame
	var cancelled := title_scene.instantiate()
	root.add_child(cancelled)
	cancelled.free()
	await process_frame
	_expect(ResourceLoader.load_threaded_get_status(MENU_PATH) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "early title cancellation leaves no worker transaction")
	var failed := title_scene.instantiate()
	failed.menu_scene_path = "user://missing_warmup_menu.tscn"
	failed.minimum_warmup_seconds = 0.0
	root.add_child(failed)
	for frame in 10:
		if failed.readiness == failed.Readiness.FAILED:
			break
		await process_frame
	_expect(failed.readiness == failed.Readiness.FAILED and not failed.can_accept_input(), "missing menu reports failure without enabling launch")
	failed.menu_scene_path = MENU_PATH
	failed._start_warmup()
	for frame in 90:
		if failed.can_accept_input():
			break
		await process_frame
	_expect(failed.can_accept_input(), "failed title load can retry successfully")
	failed.free()
	await process_frame


func _card(id: StringName, missing := false) -> LevelCardData:
	var card := LevelCardData.new()
	card.level_id = id
	card.title = String(id)
	card.unlock_policy = LevelCardData.UnlockPolicy.ALWAYS
	card.scene_path = destination_path
	var profile := MissionWarmupProfile.new()
	profile.critical_paths = PackedStringArray(["user://missing_warmup_resource.tres" if missing else extra_path])
	card.warmup_profile = profile
	return card


func _select_host() -> Node:
	_clear_scene()
	var host := Node.new()
	root.add_child(host)
	current_scene = host
	var menu := select_scene.instantiate()
	menu.episode_definition = null
	var cards: Array[LevelCardData] = [_card(&"qa_warmup"), _card(&"qa_missing", true)]
	menu.levels = cards
	menu.menu_scene_path = destination_path
	host.add_child(menu)
	menu.set_process(false)
	return menu


func _test_select() -> void:
	for cycle in 3:
		var menu := _select_host()
		_expect(not menu._warmup_ready and menu.play_button.disabled, "selection begins guarded with pending loads")
		menu._activate_selected()
		_expect(not menu._launching, "early Start cannot bypass pending loads")
		menu._process(0.0)
		_expect(menu._warmup_cache.size() == 1 and not menu._warmup_ready, "one process frame completes one real resource")
		_expect("50%" in menu.status_label.text, "progress counts completed resources truthfully")
		menu._select(1)
		_expect(not menu._warmup_requests.has(extra_path), "changing cards cancels obsolete unstarted work")
		menu._process(0.0)
		_expect(menu._warmup_failed and menu.play_button.disabled, "missing critical resource keeps Start disabled")
		menu._select(0)
		menu._process(0.0)
		_expect(menu._warmup_ready and menu._warmup_resources.size() == 2 and not menu.play_button.disabled, "successful retry retains real resources before readiness")
		_expect(ResourceLoader.load_threaded_get_status(destination_path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "selection leaves no worker request")
		menu._activate_selected()
		_expect(not menu.is_inside_tree(), "ready Start uses a real scene transition")
		for frame in 3:
			await process_frame
		_expect(current_scene != null and current_scene.scene_file_path == destination_path, "ready Start reaches destination")
		_expect(root.get_node("GameState").current_level_id == &"qa_warmup", "accepted Start initializes selected run")
	var cancelling := _select_host()
	_expect(not cancelling._warmup_requests.is_empty(), "Back test starts with pending work")
	var router := root.get_node("SceneRouter")
	router.is_transitioning = true
	cancelling._back()
	_expect(cancelling.is_inside_tree() and not cancelling._launching and not cancelling._warmup_requests.is_empty(), "rejected Back preserves unfinished work and usable menu")
	cancelling._process(0.0)
	cancelling._process(0.0)
	_expect(cancelling._warmup_ready and not cancelling.play_button.disabled, "preparation completes after rejected Back without card reselection")
	router.is_transitioning = false
	cancelling._select(1)
	cancelling._back()
	_expect(not cancelling.is_inside_tree() and cancelling._warmup_requests.is_empty(), "Back immediately cancels local work and routes")
	for frame in 3:
		await process_frame
	var synchronous := _select_host()
	synchronous.threaded_warmup_enabled = false
	synchronous._select(0)
	_expect(synchronous._warmup_ready and synchronous._warmup_resources.size() == 2, "synchronous compatibility flag loads actual resources")
	synchronous._select(1)
	_expect(synchronous._warmup_failed and synchronous.play_button.disabled, "synchronous mode preserves real failure handling")


func _clear_scene() -> void:
	if current_scene != null:
		var previous := current_scene
		current_scene = null
		previous.free()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
