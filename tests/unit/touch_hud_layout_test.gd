extends SceneTree

const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const CONTROLS_SCENE := preload("res://scenes/ui/mobile_controls.tscn")

var failures := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	var hud := HUD_SCENE.instantiate() as GameHUD
	viewport.add_child(hud)
	hud._touch_layout = true
	var controls := CONTROLS_SCENE.instantiate() as MobileControls
	controls.force_visible = true
	hud.get_node("Root").add_child(controls)

	hud._on_setting_changed(&"accessibility", &"text_scale", 1.5)
	hud._on_weapon_ammo_state_changed("Fetch Launcher", 99, 100, 99, false)
	_expect(hud.reload_hint.text == "TAP RELOAD", "Available reload refers to the named touch target")
	hud._reload_active = true
	hud._update_reload_hint()
	_expect(hud.reload_hint.text == "RELOADING...", "Reload animation keeps its progress message")
	hud._reload_active = false
	hud._on_weapon_ammo_state_changed("Fetch Launcher", 100, 100, 99, false)
	_expect(not hud.reload_hint.visible, "Full magazine suppresses the reload hint")
	hud._on_weapon_ammo_state_changed("Fetch Launcher", 99, 100, 99, false)

	hud.show_objective("Expose the Animal Compliance Facility")
	hud.show_objective_caption("Expose the Animal Compliance Facility")
	_expect(not hud.is_caption_visible(), "Touch does not echo the objective as a duplicate caption")
	hud.show_enemy_warning_caption("Groundskeeper incoming from the equipment shed", 3.0)
	_expect(hud.is_caption_visible(), "Combat warnings remain available")
	hud.set_boss_state("ANIMAL CONTROL WALKER", &"charge", 0.5)
	hud._on_interaction_available("CLAIM THE GOLDEN TENNIS BALL")

	for dimensions in [Vector2i(640, 360), Vector2i(480, 360), Vector2i(576, 360), Vector2i(864, 360)]:
		viewport.size = dimensions
		await process_frame
		await process_frame
		for left_handed: bool in [false, true]:
			controls.left_handed = left_handed
			for stick_position: StringName in MobileControls.STICK_CENTERS:
				controls.stick_position = stick_position
				controls.stick_size = &"large"
				_check_layout(hud, controls)

	hud.boss_panel.hide()
	var caption := hud.get_node("%CaptionLabel") as Label
	_expect(caption.get_rect().end.y < viewport.size.y * 0.4, "Opening captions clear the theft and central aiming lane")
	hud.set_boss_state("WALKER", &"charge", 0.5)
	_expect(not hud.boss_panel.get_rect().intersects(caption.get_rect()), "Walker caption moves below the visible boss card")
	viewport.queue_free()
	await process_frame
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("TOUCH HUD LAYOUT TEST: PASS")
	quit(int(not failures.is_empty()))


func _check_layout(hud: GameHUD, controls: MobileControls) -> void:
	var bar := hud.get_node("Root/BottomBar") as Panel
	var status := bar.get_global_rect()
	var banners := [
		hud.get_node("%ObjectiveLabel") as Label,
		hud.notification_label,
		hud.boss_panel,
		hud.get_node("%CaptionLabel") as Label,
		hud.interaction_label,
	]
	var view := Rect2(Vector2.ZERO, controls.size)
	var scale_value := minf(controls.size.x / MobileControls.DESIGN_SIZE.x, controls.size.y / MobileControls.DESIGN_SIZE.y)
	for banner: Control in banners:
		var bounds := banner.get_global_rect()
		_expect(view.encloses(bounds), "%s remains within the screen" % banner.name)
		var minimum := banner.get_combined_minimum_size()
		_expect(bounds.size.x >= minimum.x and bounds.size.y >= minimum.y, "%s text fits at maximum size" % banner.name)
		for action: StringName in MobileControls.BUTTONS:
			var data: Dictionary = MobileControls.BUTTONS[action]
			var target := _circle_bounds(controls._from_design(data.center), float(data.radius) * scale_value)
			_expect(not bounds.intersects(target), "%s clears %s" % [banner.name, action])

	for center: Vector2 in controls._stick_centers():
		var bounds := _circle_bounds(controls._from_design(center), controls._stick_radius() * scale_value)
		_expect(view.encloses(bounds), "Both large stick rings remain inside the visible viewport")
		_expect(not bounds.intersects(status), "The status strip remains clear of large stick rings")
	for action: StringName in MobileControls.BUTTONS:
		var data: Dictionary = MobileControls.BUTTONS[action]
		var button := _circle_bounds(controls._from_design(data.center), float(data.radius) * scale_value)
		_expect(not status.intersects(button), "The status strip remains clear of %s" % action)
		_expect(controls._button_at(controls._to_design(button.get_center())) == action, "Mirrored visible %s center lands on its own hit target" % action)

	var readout_rects: Array[Rect2] = []
	for node in bar.get_children():
		if node is Label:
			var label := node as Label
			var bounds := label.get_global_rect()
			var minimum := label.get_combined_minimum_size()
			_expect(status.encloses(bounds), "%s stays inside the reserved status strip, %s in %s" % [label.name, bounds, status])
			_expect(bounds.size.x >= minimum.x and bounds.size.y >= minimum.y, "%s remains laid out at 150%%" % label.name)
			for other in readout_rects:
				_expect(not other.intersects(bounds), "%s clears the other status readouts" % label.name)
			readout_rects.append(bounds)


func _circle_bounds(center: Vector2, radius: float) -> Rect2:
	var half_size := Vector2.ONE * radius
	return Rect2(center - half_size, half_size * 2.0)


func _expect(condition: bool, message: String) -> void:
	if not condition and message not in failures:
		failures.append(message)
