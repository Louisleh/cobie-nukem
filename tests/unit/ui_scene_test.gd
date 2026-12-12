extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	for bus_name in [&"Master", &"Music", &"SFX"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			failures.append("Missing audio bus: %s" % bus_name)
	for path in [
		"res://scenes/menus/title_screen.tscn",
		"res://scenes/menus/main_menu.tscn",
		"res://scenes/menus/level_select.tscn",
		"res://scenes/menus/options_menu.tscn",
		"res://scenes/menus/credits.tscn",
		"res://scenes/ui/hud.tscn",
		"res://scenes/ui/pause_menu.tscn",
		"res://scenes/ui/death_screen.tscn",
		"res://scenes/ui/victory_screen.tscn",
		"res://scenes/ui/end_rank_screen.tscn",
		"res://scenes/ui/retro_overlay.tscn",
		"res://scenes/ui/weapon_overlay.tscn",
		"res://scenes/ui/combat_audio_bridge.tscn",
	]:
		_check_scene(path)
	_check_level_select_contract()
	await _check_level_select_activation_contract()
	await _check_difficulty_selector_contract()
	await _check_responsive_title_contract()
	_check_responsive_main_menu_contract()
	_check_site_landing_paths()
	_check_cobie_portrait_contract()
	await _check_hud_safe_area_contract()
	await _check_hud_reticle_alignment_contract()
	await _check_death_screen_contract()
	await _check_pause_restart_contract()
	await _check_caption_contracts()
	await _check_boss_hud_contract()
	await _check_pause_main_menu_return_contract()
	if failures.is_empty():
		print("UI SCENE TESTS: PASS")
		call_deferred("_quit_after_cleanup", 0)
	else:
		for failure in failures:
			push_error(failure)
		call_deferred("_quit_after_cleanup", 1)


func _quit_after_cleanup(exit_code: int) -> void:
	# Let _initialize() return so coroutine locals and temporary Resources release
	# before SceneTree teardown. Quitting inside the awaited initializer leaves one
	# RefCounted alive during ObjectDB cleanup on Godot 4.7.
	await process_frame
	quit(exit_code)


func _check_pause_main_menu_return_contract() -> void:
	var game_state := root.get_node("GameState")
	var mission := Node.new()
	root.add_child(mission)
	current_scene = mission
	var pause := load("res://scenes/ui/pause_menu.tscn").instantiate() as PauseMenu
	mission.add_child(pause)
	game_state.begin_run(&"qa_pause_main_menu")
	pause.open()
	var router := root.get_node("SceneRouter")
	router.is_transitioning = true
	pause.get_node("Panel/VBox/MainMenuButton").pressed.emit()
	if not paused or not pause.visible or current_scene != mission:
		failures.append("Rejected Pause Main Menu routing must retain the paused mission")
	router.is_transitioning = false
	pause.get_node("Panel/VBox/MainMenuButton").pressed.emit()
	if paused:
		failures.append("Pause Main Menu must release tree pause after the real router detaches the old scene")
	# Recover the red fixture so it can prove the destination is otherwise live.
	paused = false
	for frame in 3:
		await process_frame
	# Dynamic scene typing preserves autoload resolution during script bootstrap.
	var menu := current_scene
	if menu == null or menu.scene_file_path != "res://scenes/menus/main_menu.tscn":
		failures.append("Pause Main Menu must reach the real main menu")
	else:
		menu.get_node("%NewGameButton").pressed.emit()
		for frame in 3:
			await process_frame
		if current_scene == null or current_scene.scene_file_path != "res://scenes/menus/doghouse_hub.tscn":
			failures.append("Returned main menu Play must route to Doghouse")
	if current_scene != null:
		current_scene.queue_free()
		current_scene = null
	await process_frame
	await process_frame
	await create_timer(0.25).timeout

func _check_scene(path: String) -> void:
	var packed := load(path) as PackedScene
	if packed == null:
		failures.append("Could not load: " + path)
		return
	var instance := packed.instantiate()
	if instance == null:
		failures.append("Could not instantiate: " + path)
	else:
		instance.free()

func _check_level_select_contract() -> void:
	var packed := load("res://scenes/menus/level_select.tscn") as PackedScene
	if packed == null:
		return
	var instance := packed.instantiate()
	var levels: Array = instance.get("levels")
	if levels.size() != 5:
		failures.append("Level select needs the complete five-mission campaign")
	else:
		var always_available := 0
		var campaign_routes := 0
		var locked_teasers := 0
		var beta_cards := 0
		for data in levels:
			if data.preview == null:
				failures.append("Every level card needs illustrated preview art: %s" % data.level_id)
			match data.unlock_policy:
				LevelCardData.UnlockPolicy.ALWAYS:
					always_available += 1
					if data.scene_path.is_empty():
						failures.append("Always-available level card has no route")
				LevelCardData.UnlockPolicy.CAMPAIGN:
					campaign_routes += 1
					if data.scene_path.is_empty() or data.prerequisite_mission_id == &"":
						failures.append("Campaign level card needs a route and prerequisite")
				LevelCardData.UnlockPolicy.LOCKED_TEASER:
					locked_teasers += 1
					if not data.scene_path.is_empty():
						failures.append("Locked teaser card must not route to a scene")
			if data.release_badge.strip_edges().to_upper() == "BETA":
				beta_cards += 1
				if data.launch_notice.strip_edges().is_empty():
					failures.append("Beta level card needs a visible work-in-progress notice")
		if always_available != 5 or campaign_routes != 0 or locked_teasers != 0:
			failures.append("All five public-development missions must be independently selectable")
		if beta_cards != 4:
			failures.append("Rain City, Mount Hood, Moon, and Ventura must carry honest public BETA badges")
	var scroll := instance.get_node_or_null("SafeArea/Main/CourseScroll") as ScrollContainer
	if scroll == null or scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
		failures.append("Level cards must remain reachable in narrow viewports")
	instance.free()


func _check_level_select_activation_contract() -> void:
	var packed := load("res://scenes/menus/level_select.tscn") as PackedScene
	if packed == null:
		return
	# Keep the test dynamically typed so loading this scene does not force its
	# global class ahead of the project's autoload names in a fresh headless HOME.
	var instance := packed.instantiate()
	instance.set("threaded_warmup_enabled", false)
	root.add_child(instance)
	await process_frame
	var sounds := instance.get_node_or_null("ProceduralAudio")
	if sounds != null:
		sounds.set("_player", null)
	var row := instance.get_node_or_null("SafeArea/Main/CourseScroll/CardRow") as HBoxContainer
	if row == null or row.get_child_count() == 0:
		failures.append("Level select needs selectable mission cards")
	else:
		var first_card := row.get_child(0) as Button
		var rain_city_card := row.get_child(1) as Button
		var moon_card := row.get_child(3) as Button
		var title := instance.get_node_or_null("SafeArea/Main/MissionPanel/MissionMargin/Mission/Info/LevelTitle") as Label
		var play := instance.get_node_or_null("SafeArea/Main/Footer/PlayButton") as Button
		var selects_only := false
		for connection in first_card.pressed.get_connections():
			var callable: Callable = connection.get("callable", Callable())
			if callable.is_valid() and callable.get_method() == &"_on_card_pressed":
				selects_only = true
				break
		if not selects_only:
			failures.append("Mission-card press must select only; explicit Start owns scene launch")
		var initial_title := title.text if title != null else ""
		var initial_action := play.text if play != null else ""
		moon_card.emit_signal("mouse_entered")
		moon_card.emit_signal("focus_entered")
		if int(instance.get("_selected")) != 0 or (title != null and title.text != initial_title) or (play != null and play.text != initial_action):
			failures.append("Hover and focus must not commit a different mission selection")
		moon_card.emit_signal("pressed")
		if int(instance.get("_selected")) != 3 or (play != null and (play.text != "START BETA" or play.disabled)):
			failures.append("Activating Moon must commit its details and an enabled explicit START BETA action")
		rain_city_card.emit_signal("pressed")
		if not bool(instance.get("_warmup_ready")) or (play != null and (play.text != "START BETA" or play.disabled)):
			failures.append("Rain City warmup paths must validate before enabling START BETA")
		moon_card.emit_signal("mouse_entered")
		if int(instance.get("_selected")) != 1 or (play != null and play.text != "START BETA"):
			failures.append("Crossing a locked card on the way to Start must preserve the committed Rain City selection")
		first_card.emit_signal("pressed")
		if int(instance.get("_selected")) != 0 or bool(instance.get("_launching")):
			failures.append("Mission-card click must update selection without entering launch state")
		var back_button := instance.get_node_or_null("SafeArea/Main/Footer/BackButton") as Button
		if first_card.disabled or (back_button != null and back_button.disabled):
			failures.append("Mission preparation must not trap the player on one card or disable Back")
		instance.call("_set_launch_controls_disabled", true)
		if not first_card.disabled or back_button == null or not back_button.disabled:
			failures.append("Accepted mission launch must lock cards and Back transactionally")
		var difficulty_row := instance.get_node_or_null("SafeArea/Main/DifficultySection/DifficultyRow")
		if difficulty_row != null:
			for child in difficulty_row.get_children():
				if child is Button and not child.disabled:
					failures.append("Accepted mission launch must lock difficulty changes")
					break
		instance.call("_set_launch_controls_disabled", false)
		var status := instance.get_node_or_null("SafeArea/Main/Footer/StatusLabel") as Label
		if status == null or ("PREPARING" not in status.text and "PRESS START" not in status.text):
			failures.append("Selected mission must clearly show preparation or instruct the player to press Start")
	# Threaded ResourceLoader jobs retain zero-reference cleanup records until the
	# main loop has consumed their completion queue. Release them deliberately so
	# this short-lived headless test cannot report false ObjectDB leaks at exit.
	var warmed: Array = instance.get("_warmup_resources")
	warmed.clear()
	instance.set("_warmup_paths", PackedStringArray())
	instance.set_process(false)
	instance.free()
	for frame in 12:
		await process_frame

func _check_difficulty_selector_contract() -> void:
	var packed := load("res://scenes/menus/level_select.tscn") as PackedScene
	var game_state := root.get_node_or_null("GameState")
	var save_manager := root.get_node_or_null("SaveManager")
	if packed == null or game_state == null:
		failures.append("Difficulty selector contract needs level_select and GameState")
		return
	game_state.select_difficulty(&"classic")
	if save_manager != null:
		save_manager.save_slot(&"qa_difficulty_guard", {"marker": true})
	var instance := packed.instantiate()
	instance.set("threaded_warmup_enabled", false)
	root.add_child(instance)
	await process_frame
	var sounds := instance.get_node_or_null("ProceduralAudio")
	if sounds != null:
		# Headless runs never release started WAV playbacks before quit(); keep
		# this contract check silent so the leaked-instance gate stays meaningful.
		sounds.set("_player", null)
	var row := instance.get_node_or_null("SafeArea/Main/DifficultySection/DifficultyRow")
	if row == null:
		failures.append("Level select is missing the difficulty row")
		instance.queue_free()
		return
	var buttons: Array[Button] = []
	for child in row.get_children():
		if child is Button and child.toggle_mode:
			buttons.append(child)
	var options: Array = game_state.difficulty_options()
	if buttons.size() != 3:
		failures.append("Difficulty selector must offer exactly three profiles, found %d" % buttons.size())
	else:
		for index in 3:
			if buttons[index].text != options[index].display_name:
				failures.append("Difficulty button label must come from the profile resource: %s" % options[index].id)
		if not buttons[1].button_pressed:
			failures.append("Classic must be the default pressed difficulty")
		if buttons[0].button_pressed or buttons[2].button_pressed:
			failures.append("Only the selected difficulty may appear pressed")
		for button in buttons:
			if button.focus_mode != Control.FOCUS_ALL:
				failures.append("Difficulty buttons must be keyboard/controller focusable")
		buttons[0].emit_signal("pressed")
		if game_state.difficulty_id != &"story":
			failures.append("Pressing a difficulty button must update GameState")
		buttons[2].emit_signal("pressed")
		if game_state.difficulty_id != &"mayhem":
			failures.append("Difficulty selection must be re-selectable")
		var blurb := instance.get_node_or_null("SafeArea/Main/DifficultySection/DifficultyBlurb") as Label
		if blurb == null or blurb.text.is_empty():
			failures.append("Difficulty selector must describe the selected profile")
	if save_manager != null:
		var guard: Dictionary = save_manager.load_slot(&"qa_difficulty_guard")
		if not bool(guard.get("marker", false)):
			failures.append("Opening or using the difficulty selector must not delete saved runs")
		save_manager.delete_slot(&"qa_difficulty_guard")
	game_state.select_difficulty(&"classic")
	instance.free()
	await process_frame


func _check_responsive_title_contract() -> void:
	var packed := load("res://scenes/menus/title_screen.tscn") as PackedScene
	if packed == null:
		return
	var instance := packed.instantiate()
	var root: Window = self.root
	var original_root_size: Vector2i = root.size
	instance.minimum_warmup_seconds = 0.0
	instance.play_intro_audio = false
	instance.runtime_warmup_enabled = false
	var art := instance.get_node_or_null("ArtColumn") as Control
	var cover := instance.get_node_or_null("ArtColumn/Cover") as TextureRect
	var brand := instance.get_node_or_null("BrandPanel") as Control
	if art == null or brand == null or cover == null:
		failures.append("Title needs separate responsive art and brand safe areas")
	elif cover.stretch_mode != TextureRect.STRETCH_KEEP_ASPECT_CENTERED:
		failures.append("Title art must preserve the complete Cobie composition")
	root.add_child(instance)
	var title_prompt := instance.get_node_or_null("BrandPanel/Margin/VBox/Prompt") as Label
	var loading_bar := instance.get_node_or_null("BrandPanel/Margin/VBox/LoadingBar") as ProgressBar
	var build_label := instance.get_node_or_null("BrandPanel/Margin/VBox/BuildLabel") as Label
	var dossier_critical_nodes: Array[Control] = []
	var dossier_minimum_tolerance := 0.5
	var dossier_paths := [
		"BrandPanel/Margin/VBox/Eyebrow",
		"BrandPanel/Margin/VBox/Title",
		"BrandPanel/Margin/VBox/MissionBrief",
		"BrandPanel/Margin/VBox/Prompt",
		"BrandPanel/Margin/VBox/LoadingBar",
		"BrandPanel/Margin/VBox/BuildLabel",
	]
	for path in dossier_paths:
		var required_node := instance.get_node_or_null(path) as Control
		if required_node == null:
			failures.append("Dossier must include required node: " + path)
		else:
			dossier_critical_nodes.append(required_node)
	if title_prompt == null or loading_bar == null or build_label == null:
		failures.append("Title requires Prompt, LoadingBar, and BuildLabel nodes for live identity")
	if title_prompt == null or not title_prompt.text.begins_with("PREPARING COBIE"):
		failures.append("Title must show an honest loading state before accepting input")
	# Threaded resource completion is scheduler-dependent. Poll the product state
	# with a strict bound instead of assuming Linux and macOS finish in six frames.
	for _frame in 60:
		if instance.can_accept_input():
			break
		await process_frame
	if not instance.can_accept_input():
		failures.append("Title must become input-ready after menu preload completes")
	elif title_prompt != null and "PRESS" not in title_prompt.text:
		failures.append("Title may show the continue prompt only after readiness")

	for logical_size in [
		Vector2i(640, 480),
		Vector2i(1280, 720),
		Vector2i(1680, 1050),
		Vector2i(1024, 768),
		Vector2i(3440, 1440),
	]:
		root.size = logical_size
		instance.size = logical_size
		instance._resized()
		await process_frame
		var viewport := Rect2(Vector2.ZERO, logical_size)
		var art_rect := art.get_global_rect()
		var brand_rect := brand.get_global_rect()
		if not viewport.encloses(art_rect):
			failures.append("ArtColumn must remain fully in viewport at %dx%d" % [int(logical_size.x), int(logical_size.y)])
		if not viewport.encloses(brand_rect):
			failures.append("BrandPanel must remain fully in viewport at %dx%d" % [int(logical_size.x), int(logical_size.y)])
		var left_margin := brand_rect.position.x - viewport.position.x
		var right_margin := viewport.end.x - brand_rect.end.x
		var top_margin := brand_rect.position.y - viewport.position.y
		var bottom_margin := viewport.end.y - brand_rect.end.y
		var safe_margin := minf(minf(left_margin, right_margin), minf(top_margin, bottom_margin))
		if safe_margin <= 0.0:
			failures.append("BrandPanel should keep nonzero safe margins at %dx%d" % [int(logical_size.x), int(logical_size.y)])
		if cover.stretch_mode != TextureRect.STRETCH_KEEP_ASPECT_CENTERED:
			failures.append("Cover must remain complete-composition-safe at %dx%d" % [int(logical_size.x), int(logical_size.y)])
		var brand_minimum := brand.get_combined_minimum_size()
		if brand_minimum.x > brand_rect.size.x + dossier_minimum_tolerance or brand_minimum.y > brand_rect.size.y + dossier_minimum_tolerance:
			failures.append("BrandPanel minimum content must fit inside panel at %dx%d: min=%s bounds=%s" % [int(logical_size.x), int(logical_size.y), brand_minimum, brand_rect.size])
		if title_prompt != null and (title_prompt.size.x <= 0.0 or title_prompt.size.y <= 0.0):
			failures.append("Prompt must have positive size at %dx%d" % [int(logical_size.x), int(logical_size.y)])
		if loading_bar != null and (loading_bar.size.x <= 0.0 or loading_bar.size.y <= 0.0):
			failures.append("LoadingBar must have positive size at %dx%d" % [int(logical_size.x), int(logical_size.y)])
		if build_label != null and (build_label.size.x <= 0.0 or build_label.size.y <= 0.0):
			failures.append("BuildLabel must have positive size at %dx%d" % [int(logical_size.x), int(logical_size.y)])
		for node in dossier_critical_nodes:
			var node_rect := node.get_global_rect()
			if not brand_rect.encloses(node_rect):
				failures.append("Dossier critical text must stay inside BrandPanel at %dx%d: %s" % [int(logical_size.x), int(logical_size.y), node.name])
			if node.size.x <= 0.0 or node.size.y <= 0.0:
				failures.append("Dossier critical node has no size at %dx%d: %s" % [int(logical_size.x), int(logical_size.y), node.name])
			if not viewport.encloses(node_rect):
				failures.append("Dossier critical node must remain inside viewport at %dx%d: %s" % [int(logical_size.x), int(logical_size.y), node.name])
	instance.free()
	root.size = original_root_size
	await process_frame

func _check_responsive_main_menu_contract() -> void:
	var packed := load("res://scenes/menus/main_menu.tscn") as PackedScene
	if packed == null:
		return
	var instance := packed.instantiate()
	var cover := instance.get_node_or_null("Cover") as TextureRect
	var menu := instance.get_node_or_null("MenuPanel") as Control
	if cover == null or menu == null:
		failures.append("Main menu needs separate art and interaction columns")
	elif cover.stretch_mode != TextureRect.STRETCH_KEEP_ASPECT_CENTERED:
		failures.append("Main menu must preserve the complete Cobie composition")
	elif menu.anchor_left < 0.4 or menu.anchor_right != 1.0:
		failures.append("Main menu interaction column must use responsive anchors")
	instance.free()


func _check_cobie_portrait_contract() -> void:
	for path in [
		"res://assets/ui/portraits/cobie_healthy.png",
		"res://assets/ui/portraits/cobie_critical.png",
	]:
		var texture := load(path) as Texture2D
		if texture == null or texture.get_width() != 512 or texture.get_height() != 512:
			failures.append("Cobie HUD portrait must be a loadable 512x512 Retina-ready texture: " + path)
	if ResourceLoader.exists("res://assets/ui/portraits/cobie_hurt.png"):
		failures.append("Cobie HUD must expose only the selected healthy and critical portrait assets")
	var portrait := CobiePortrait.new()
	portrait.health_ratio = 1.0
	if portrait.portrait_state() != CobiePortrait.State.HEALTHY: failures.append("65-100% health must use healthy Cobie portrait")
	portrait.health_ratio = 0.65
	if portrait.portrait_state() != CobiePortrait.State.HEALTHY: failures.append("65% boundary must remain healthy")
	portrait.health_ratio = 0.649
	if portrait.portrait_state() != CobiePortrait.State.CRITICAL: failures.append("Below 65% health must use critical Cobie portrait")
	portrait.free()
	var packed := load("res://scenes/ui/hud.tscn") as PackedScene
	if packed != null:
		var hud := packed.instantiate()
		var runtime_portrait := hud.get_node_or_null("Root/BottomBar/CobiePortrait") as Control
		if runtime_portrait == null or minf(runtime_portrait.size.x, runtime_portrait.size.y) < 100.0:
			failures.append("Cobie portrait must retain at least a 100px logical edge for 4:3 iPad readability")
		hud.free()


func _check_hud_safe_area_contract() -> void:
	var packed := load("res://scenes/ui/hud.tscn") as PackedScene
	if packed == null:
		failures.append("HUD scene must load for safe-area contracts")
		return
	var logical_sizes := [
		Vector2(640.0, 360.0),
		Vector2(576.0, 360.0),
		Vector2(480.0, 360.0),
		Vector2(619.0, 360.0),
		Vector2(620.0, 360.0),
		Vector2(629.0, 360.0),
		Vector2(630.0, 360.0),
		Vector2(860.0, 360.0),
	]
	var test_viewport := SubViewport.new()
	test_viewport.size = Vector2i(logical_sizes[0])
	root.add_child(test_viewport)
	var hud := packed.instantiate() as GameHUD
	test_viewport.add_child(hud)
	await process_frame
	if not hud.has_method("_bottom_bar_layout_for") or not hud.has_method("_apply_bottom_bar_layout"):
		failures.append("HUD must expose one responsive bottom-bar layout contract")
		test_viewport.queue_free()
		await process_frame
		return
	var nodes := {
		&"access": hud.get_node_or_null("Root/BottomBar/AccessLabel") as Label,
		&"weapon": hud.get_node_or_null("Root/BottomBar/WeaponLabel") as Label,
		&"ammo": hud.get_node_or_null("Root/BottomBar/AmmoLabel") as Label,
		&"reload": hud.get_node_or_null("Root/BottomBar/ReloadHint") as Label,
	}
	var missing_node := false
	for key in nodes:
		if nodes[key] == null:
			missing_node = true
			failures.append("HUD safe-area contract is missing %s" % key)
	if missing_node:
		test_viewport.queue_free()
		await process_frame
		return
	(nodes[&"access"] as Label).text = "NO ACCESS COLLAR"
	(nodes[&"weapon"] as Label).text = "FETCH LAUNCHER"
	(nodes[&"ammo"] as Label).text = "99 / 99"
	(nodes[&"reload"] as Label).text = "RELOADING..."
	hud.call("_on_setting_changed", &"accessibility", &"text_scale", 1.5)
	var maximum_font_sizes := {}
	for key in nodes:
		maximum_font_sizes[key] = (nodes[key] as Label).get_theme_font_size("font_size")
	hud.call("_on_setting_changed", &"accessibility", &"text_scale", 2.0)
	for key in nodes:
		if (nodes[key] as Label).get_theme_font_size("font_size") != maximum_font_sizes[key]:
			failures.append("HUD %s font must clamp at the 1.5 accessibility maximum" % key)
	for index in logical_sizes.size():
		var logical_size: Vector2 = logical_sizes[index]
		if index > 0:
			test_viewport.size = Vector2i(logical_size)
			await process_frame
		var layout: Dictionary = hud.call("_bottom_bar_layout_for", logical_size)
		var viewport_safe_rect := Rect2(Vector2(8.0, 0.0), Vector2(logical_size.x - 20.0, logical_size.y))
		for key in nodes:
			var expected: Variant = layout.get(key)
			var node := nodes[key] as Control
			if typeof(expected) != TYPE_RECT2:
				failures.append("HUD safe-area layout is missing %s at %s" % [key, logical_size])
				continue
			var expected_rect: Rect2 = expected
			var actual_rect := Rect2(node.position, node.size)
			if not viewport_safe_rect.encloses(node.get_global_rect()):
				failures.append("HUD %s leaves the viewport safe area at %s: %s" % [key, logical_size, node.get_global_rect()])
			if not actual_rect.is_equal_approx(expected_rect):
				failures.append("HUD %s did not apply its responsive layout at %s: %s != %s" % [key, logical_size, actual_rect, expected_rect])
			var minimum_size := node.get_combined_minimum_size()
			if minimum_size.x > expected_rect.size.x + 0.01 or minimum_size.y > expected_rect.size.y + 0.01:
				failures.append("HUD %s text clips at %s: minimum %s > bounds %s" % [key, logical_size, minimum_size, expected_rect.size])
		var access_rect: Rect2 = layout[&"access"]
		var weapon_rect: Rect2 = layout[&"weapon"]
		var ammo_rect: Rect2 = layout[&"ammo"]
		var reload_rect: Rect2 = layout[&"reload"]
		if logical_size.x < 630.0:
			var compact_rects := [access_rect, weapon_rect, ammo_rect, reload_rect]
			for first_index in compact_rects.size():
				for second_index in range(first_index + 1, compact_rects.size()):
					if compact_rects[first_index].intersects(compact_rects[second_index]):
						failures.append("HUD compact controls overlap at %s: %s and %s" % [logical_size, compact_rects[first_index], compact_rects[second_index]])
		elif access_rect.intersects(weapon_rect) or access_rect.intersects(ammo_rect) or access_rect.intersects(reload_rect):
			failures.append("HUD access status overlaps the lower-right weapon cluster at %s" % logical_size)
	test_viewport.queue_free()
	await process_frame


func _check_hud_reticle_alignment_contract() -> void:
	# Shipping HUD and camera share a viewport; the bottom bar does not crop 3D.
	# Extract the real camera without starting player physics or weapon services.
	var player := load("res://scenes/player/cobie_player.tscn").instantiate() as Node
	var camera := player.get_node("Head/Camera") as Camera3D
	var camera_pose := (player.get_node("Head") as Node3D).transform * camera.transform
	camera.get_parent().remove_child(camera)
	for child in camera.get_children():
		child.free()
	player.free()
	camera.transform = camera_pose
	var test_viewport := SubViewport.new()
	test_viewport.own_world_3d = true
	test_viewport.size = Vector2i(640, 360)
	root.add_child(test_viewport)
	test_viewport.add_child(camera)
	camera.make_current()
	var hud := load("res://scenes/ui/hud.tscn").instantiate() as GameHUD
	test_viewport.add_child(hud)
	var crosshair := hud.get_node("Root/Crosshair") as Control
	for viewport_size in [Vector2i(640, 360), Vector2i(576, 360), Vector2i(480, 360), Vector2i(860, 360)]:
		test_viewport.size = viewport_size
		await process_frame
		await process_frame
		var forward_point := camera.global_position - camera.global_basis.z * 10.0
		var projected_forward := camera.unproject_position(forward_point)
		var reticle_center := crosshair.get_global_transform_with_canvas() * (crosshair.size * 0.5)
		if crosshair.size.x <= 0.0 or crosshair.size.y <= 0.0 or not projected_forward.is_finite() or not reticle_center.is_finite():
			failures.append("Shipping HUD/camera must expose valid reticle geometry at %s" % viewport_size)
		elif reticle_center.distance_to(projected_forward) > 0.5:
			failures.append("Shipping HUD reticle must align with camera forward at %s: reticle=%s projected=%s" % [viewport_size, reticle_center, projected_forward])
	test_viewport.queue_free()
	await process_frame


func _check_boss_hud_contract() -> void:
	var packed := load("res://scenes/ui/hud.tscn") as PackedScene
	if packed == null:
		failures.append("HUD scene must load for boss presentation contracts")
		return
	var hud := packed.instantiate() as GameHUD
	root.add_child(hud)
	await process_frame
	hud.set_boss_state("ANIMAL CONTROL WALKER", &"cannons", 1.0)
	if not hud.boss_panel.visible or not is_equal_approx(hud.boss_health_bar.value, 1.0):
		failures.append("Boss HUD shows the live Walker at full health")
	var viewport_width := root.get_visible_rect().size.x
	if hud.boss_panel.size.y > 48.0 or hud.boss_panel.size.x > 461.0 or hud.boss_panel.position.x < viewport_width * 0.5:
		failures.append("Boss HUD remains compact and anchored to the right half of the viewport")
	var tablet_layout := hud._boss_layout_for(Vector2(480.0, 360.0))
	if tablet_layout.position.x > 20.0 or tablet_layout.size.x > 221.0 or tablet_layout.end.x > 240.0 or tablet_layout.position.y < 48.0 or tablet_layout.end.y > 100.0:
		failures.append("Boss HUD stays in the shallow left top band at tablet 4:3, above boss silhouette and touch actions: %s" % tablet_layout)
	hud.set_boss_state("ANIMAL CONTROL WALKER", &"defeated", 0.0)
	if not hud.boss_panel.visible or not is_zero_approx(hud.boss_health_bar.value) or hud.boss_health_label.text != "0% HEALTH":
		failures.append("Boss HUD visibly reaches zero during the defeat spectacle")
	hud._hide_boss_panel()
	hud.queue_free()
	await process_frame

func _check_caption_contracts() -> void:
	var packed := load("res://scenes/ui/hud.tscn") as PackedScene
	if packed == null:
		failures.append("HUD scene must load for caption contracts")
		return
	var settings := root.get_node_or_null("/root/SettingsManager")
	if settings == null:
		failures.append("SettingsManager autoload required for caption contract")
		return
	var old_subtitles := bool(settings.get_value("accessibility", "subtitles", true))
	var old_text_scale := float(settings.get_value("accessibility", "text_scale", 1.0))
	var hud := packed.instantiate()
	var pointer_prompt := hud.get_node_or_null("Root/PointerCapturePrompt") as Control
	if pointer_prompt == null:
		failures.append("HUD needs a click-to-aim pointer recovery prompt")
	elif pointer_prompt.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		failures.append("Pointer recovery prompt must not consume its activation click")
	root.add_child(hud)
	await process_frame
	hud.show_caption("storyline cue", 0, 0.05, "caption-story")
	hud.show_caption("enemy telegraph warning", 2, 0.05, "caption-warning")
	if not hud.get_caption_text().contains("ENEMY TELEGRAPH WARNING"):
		failures.append("Higher-priority enemy warning should preempt narrative cue")
	hud.show_caption("enemy telegraph warning", 2, 0.05, "caption-warning")
	if hud.get_caption_queue_size() > 4 - 1:
		failures.append("Duplicate dedupe key should not overfill caption queue")
	for index in 6:
		hud.show_caption("CAPTION SPAM %d" % index, 0, 0.05, "caption-spam-%d" % index)
	if hud.get_caption_queue_size() > 4:
		failures.append("Caption queue must remain within hard cap")
	hud.clear_captions()
	hud.show_boss_phase_caption("armor panels broken", 3.0)
	hud.show_enemy_warning_caption("drone approaching", 1.0)
	hud.show_caption("stale boss cue", GameHUD.CaptionCategory.BOSS_PHASE, 3.0)
	hud.show_boss_phase_caption("Walker charging", 0.05)
	if not hud.get_caption_text().contains("WALKER CHARGING") or hud.get_caption_queue_size() != 1:
		failures.append("New boss phase replaces the stale active and queued phase captions")
	await create_timer(0.1).timeout
	if not hud.get_caption_text().contains("DRONE APPROACHING"):
		failures.append("Replacing a boss phase preserves independent enemy warnings")
	hud.clear_captions()
	hud.show_boss_phase_caption("BOSS PHASE", 0.3)
	hud.show_caption("past attack warning", GameHUD.CaptionCategory.ENEMY_WARNING, 1.2, "past-attack", 0.05)
	if hud.get_caption_queue_size() != 1:
		failures.append("Warning queues behind a visible boss cue")
	else:
		hud._caption_queue[0]["expires_at_ms"] = Time.get_ticks_msec() - 1
		hud._caption_visible = false
		hud._display_next_caption()
		if hud.get_caption_text().contains("PAST ATTACK") or hud.get_caption_queue_size() != 0:
			failures.append("Expired queued attack warning must not replay after the attack")
	hud.clear_captions()
	hud.show_caption("old attack warning", GameHUD.CaptionCategory.ENEMY_WARNING, 1.2, "old-attack", 0.05)
	hud.show_boss_phase_caption("BOSS PHASE", 0.3)
	if hud.get_caption_queue_size() != 1:
		failures.append("Preempted warning remains queued until its telegraph expires")
	else:
		hud._caption_queue[0]["expires_at_ms"] = Time.get_ticks_msec() - 1
		hud._caption_visible = false
		hud._display_next_caption()
		if hud.get_caption_text().contains("OLD ATTACK"):
			failures.append("Preempted warning must not replay after its telegraph")
	hud.clear_captions()
	hud.show_caption("repeat attack warning", GameHUD.CaptionCategory.ENEMY_WARNING, 1.2, "repeat-attack", 0.05)
	var prior_expiry: int = int(hud._active_caption.get("expires_at_ms", 0))
	hud._active_caption["expires_at_ms"] = Time.get_ticks_msec() - 1
	hud.show_caption("repeat attack warning", GameHUD.CaptionCategory.ENEMY_WARNING, 1.2, "repeat-attack", 0.52)
	if int(hud._active_caption.get("expires_at_ms", 0)) <= prior_expiry or hud.get_caption_queue_size() != 0:
		failures.append("Fresh repeated telegraph must refresh an expired active warning without queuing a stale echo")
	hud.clear_captions()
	settings.set_value("accessibility", "subtitles", false, false)
	hud.show_caption("subtitles disabled", 0, 0.05, "caption-disabled")
	if hud.get_caption_queue_size() != 0 or hud.is_caption_visible():
		failures.append("Captions should hide and stop when subtitles are disabled")
	settings.set_value("accessibility", "subtitles", old_subtitles, false)
	settings.set_value("accessibility", "text_scale", old_text_scale, false)
	for viewport in [Vector2i(1280, 720), Vector2i(1680, 1050), Vector2i(1024, 768), Vector2i(3440, 1440)]:
		root.size = viewport
		hud.clear_captions()
		await process_frame
		hud.show_caption("VIEWPORT CAPTION BOUNDS CHECK", 0, 0.05, "caption-viewport-%s" % viewport)
		await process_frame
		var caption: Control = hud.get_node_or_null("Root/CaptionLabel")
		if caption == null:
			failures.append("HUD caption label should exist for bounds checks")
			continue
		var bounds: Rect2 = caption.get_global_rect()
		var viewport_rect := Rect2(Vector2.ZERO, viewport)
		if not viewport_rect.encloses(bounds):
			failures.append("Caption label must stay within viewport in bounds %s: x=%s y=%s w=%s h=%s" % [viewport, bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y])
		var actual_viewport := hud.get_viewport().get_visible_rect().size
		if actual_viewport.x / actual_viewport.y <= 1.5 and bounds.position.x < actual_viewport.x * 0.25 - 1.0:
			failures.append("Tablet captions must reserve the portrait lane: %s x=%s" % [actual_viewport, bounds.position.x])
	root.size = Vector2i(1280, 720)
	hud.queue_free()
	await process_frame


func _check_death_screen_contract() -> void:
	var packed := load("res://scenes/ui/death_screen.tscn") as PackedScene
	if packed == null:
		failures.append("Death screen scene must load")
		return
	var screen := packed.instantiate() as DeathScreen
	root.add_child(screen)
	await process_frame
	screen.show_death()
	var fallback_text := String(screen.get_node("Panel/VBox/QuipLabel").text)
	if not screen.visible or fallback_text.is_empty():
		failures.append("Default death path must show a fallback quip")
	var authored: Array[String] = ["TEST QUIP"]
	screen.show_death(authored)
	if screen.get_node("Panel/VBox/QuipLabel").text != "TEST QUIP":
		failures.append("Authored death quips must retain their typed-array contract")
	var saved_size := root.size
	for size in [Vector2i(640, 360), Vector2i(480, 360)]:
		root.size = size
		await process_frame
		screen._layout_panel()
		var viewport_bounds := Rect2(Vector2.ZERO, size)
		for path in ["Panel", "Panel/VBox/Buttons/RetryButton", "Panel/VBox/Buttons/MainMenuButton"]:
			var control := screen.get_node(path) as Control
			if not viewport_bounds.encloses(control.get_global_rect()):
				failures.append("Death %s must fit the %s logical canvas" % [path, size])
	root.size = saved_size
	await process_frame
	var retry_count := [0]
	screen.retry_requested.connect(func() -> void: retry_count[0] += 1)
	PointerCaptureController._launch_capture_requested_msec = -1
	screen._retry()
	screen._retry()
	if retry_count[0] != 1:
		failures.append("Death Retry must emit exactly once under rapid repeated activation")
	if not screen.get_node("Panel/VBox/Buttons/RetryButton").disabled or not screen.get_node("Panel/VBox/Buttons/MainMenuButton").disabled:
		failures.append("Death Retry must lock both actions before handing off the scene")
	if not MobileControls.touchscreen_expected() and not PointerCaptureController.launch_capture_pending():
		failures.append("Death Retry must request pointer capture from its trusted activation gesture")
	PointerCaptureController._launch_capture_requested_msec = -1
	screen.queue_free()
	await process_frame


func _check_pause_restart_contract() -> void:
	var packed := load("res://scenes/ui/pause_menu.tscn") as PackedScene
	var game_state := root.get_node_or_null("/root/GameState")
	if packed == null or game_state == null:
		failures.append("Pause restart contract needs the pause scene and GameState")
		return
	var pause := packed.instantiate() as PauseMenu
	root.add_child(pause)
	await process_frame
	game_state.begin_run(&"qa_pause_restart")
	pause.open()
	var restart_count := [0]
	pause.restart_requested.connect(func() -> void: restart_count[0] += 1)
	PointerCaptureController._launch_capture_requested_msec = -1
	pause._restart()
	pause._restart()
	if restart_count[0] != 1:
		failures.append("Pause Restart must emit exactly once under rapid repeated activation")
	if pause.visible or paused:
		failures.append("Pause Restart must hide the overlay and unpause before handing off")
	for path in [
		"Panel/VBox/ResumeButton",
		"Panel/VBox/RestartButton",
		"Panel/VBox/OptionsButton",
		"Panel/VBox/FeedbackButton",
		"Panel/VBox/MainMenuButton",
	]:
		var button := pause.get_node(path) as Button
		if not button.disabled:
			failures.append("Pause Restart must lock every pause action: %s" % path)
	if not MobileControls.touchscreen_expected() and not PointerCaptureController.launch_capture_pending():
		failures.append("Pause Restart must request pointer capture from its trusted activation gesture")
	PointerCaptureController._launch_capture_requested_msec = -1
	await process_frame
	game_state.begin_run(&"qa_pause_reopen")
	pause.open()
	if not pause.visible or not paused:
		failures.append("Pause menu must reopen after an in-place checkpoint restart completes")
	pause.resume()
	game_state._set_phase(game_state.Phase.MENU)
	pause.queue_free()
	await process_frame


func _check_site_landing_paths() -> void:
	var cases := {
		"/": "/",
		"/play/": "/",
		"/play/index.html": "/",
		"/games/cobie-nukem/play/": "/games/cobie-nukem/",
		"/games/cobie-nukem/play/index.html": "/games/cobie-nukem/",
		"/nested/preview/": "/nested/preview/",
	}
	var controller := load("res://scripts/ui/menu_controller.gd") as GDScript
	for path: String in cases:
		var target := String(controller.call("site_landing_path", path))
		if target != cases[path]:
			failures.append("Return to Site at %s must target %s, got %s" % [path, cases[path], target])
