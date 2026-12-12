extends RefCounted

## Layout calculations and placement for the gameplay HUD scene.



static func apply_caption(hud: CanvasLayer, viewport_size: Vector2) -> void:
	var caption := hud.get_node(^"%CaptionLabel") as Label
	var prompt := hud.get_node(^"%InteractionLabel") as Label
	var controls := hud.get_node_or_null(^"Root/MobileControls") as MobileControls
	var mixed := controls != null and controls.is_visible_in_tree()
	var viewport_width := maxf(320.0, viewport_size.x)
	var viewport_height := maxf(360.0, viewport_size.y)
	var target_width := minf(viewport_width - 224.0, 900.0)
	if viewport_width <= viewport_height * 1.5:
		target_width = viewport_width * 0.5
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var left_margin := maxf(12.0, (viewport_width - target_width) * 0.5)
	caption.anchor_left = 0.0
	caption.anchor_top = 1.0
	caption.anchor_right = 0.0
	caption.anchor_bottom = 1.0
	caption.offset_left = left_margin
	caption.offset_right = left_margin + target_width
	# Leave both lines above the collar. Mixed input already has a floating
	# readout below the reticle, so use the space just above it for captions.
	# Dedicated touch layouts use apply_touch and keep their separate lanes.
	var line := caption.get_theme_font("font").get_height(caption.get_theme_font_size("font_size"))
	caption.offset_bottom = -viewport_height * 0.5 - 13.0 if mixed else -80.0
	caption.offset_top = caption.offset_bottom - maxf(34.0, 2.0 * line + 4.0)
	prompt.offset_bottom = -94.0 if mixed else caption.offset_top - 8.0
	prompt.offset_top = prompt.offset_bottom - 23.0


static func apply_touch(hud: CanvasLayer, viewport_size: Vector2, boss_visible: bool) -> void:
	var width := viewport_size.x
	var height := viewport_size.y
	var safe_left := width * 0.25
	var lane_width := width - safe_left * 2.0
	var banners: Dictionary[Label, Rect2] = {
		hud.get_node(^"%ObjectiveLabel"): Rect2(safe_left, 12.0, lane_width, 36.0),
		hud.get_node(^"%NotificationLabel"): Rect2(safe_left, 48.0, lane_width, 30.0),
		hud.get_node(^"%CaptionLabel"): Rect2(safe_left, 128.0 if boss_visible else 79.0, lane_width, 48.0),
		hud.get_node(^"%InteractionLabel"): Rect2(safe_left, 195.0, lane_width, 40.0),
	}
	for label: Label in banners:
		label.set_anchors_preset(Control.PRESET_TOP_LEFT)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_apply_control_rect(label, banners[label])

	var bar := hud.get_node(^"Root/BottomBar") as Panel
	var bar_height := height * (1.0 - MobileControls.STATUS_BAR_START_Y / MobileControls.DESIGN_SIZE.y)
	bar.offset_top = -bar_height
	(hud.get_node(^"%CobiePortrait") as Control).hide()
	var health_tag := bar.get_node(^"HealthTag") as Label
	var armor_tag := bar.get_node(^"ArmorTag") as Label
	var health_value := hud.get_node(^"%HealthLabel") as Label
	health_tag.text = "HP"
	# Derive compact labels from the user's scaled count, not their last
	# layout pass. Repeated rotations must not compound the font scale.
	var points := clampi(roundi(health_value.get_theme_font_size("font_size") * 0.66), 8, 12)
	for item: Label in [health_tag, armor_tag, hud.get_node(^"%AccessLabel"), hud.get_node(^"%WeaponLabel"), hud.get_node(^"%ReloadHint")]:
		item.add_theme_font_size_override("font_size", points)
	var ammo_width := 115.0
	var weapon_width := 111.0
	var right := width - 12.0
	var weapon_left := right - ammo_width - weapon_width
	# Grow the two vital readouts into the extra space on wide phones.
	# Keep a clear lane under each number for the segmented meter.
	var slot := clampf(floorf(width * 0.17), 82.0, 128.0)
	var value_height := bar_height - 5.0
	var access_left := 10.0 + 2.0 * slot
	var cells: Dictionary[Label, Rect2] = {
		health_tag: Rect2(10.0, 0.0, 28.0, value_height),
		health_value: Rect2(38.0, 0.0, slot - 32.0, value_height),
		armor_tag: Rect2(10.0 + slot, 0.0, 28.0, value_height),
		hud.get_node(^"%ArmorLabel"): Rect2(38.0 + slot, 0.0, slot - 32.0, value_height),
		hud.get_node(^"%AccessLabel"): Rect2(access_left, 0.0, weapon_left - access_left - 4.0, bar_height),
		hud.get_node(^"%WeaponLabel"): Rect2(weapon_left, 0.0, weapon_width, bar_height * 0.52),
		hud.get_node(^"%ReloadHint"): Rect2(weapon_left, bar_height * 0.52, weapon_width, bar_height * 0.48),
		hud.get_node(^"%AmmoLabel"): Rect2(right - ammo_width, 0.0, ammo_width, value_height),
	}
	for label: Label in cells:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_apply_control_rect(label, cells[label])


static func bottom_bar_layout_for(viewport_size: Vector2) -> Dictionary[StringName, Rect2]:
	var w := maxf(320.0, viewport_size.x)
	var start := w - 175.0
	return {
		&"access": Rect2(106, -10, 103, 16),
		&"weapon": Rect2(start + 21, 5, 116, 16),
		&"ammo": Rect2(start + 79, 21, 80, 32),
		&"reload": Rect2(start + 13, 36, 66, 16),
	}


static func apply_bottom_bar(hud: CanvasLayer, viewport_size: Vector2) -> void:
	var layout := bottom_bar_layout_for(viewport_size)
	_apply_control_rect(hud.get_node(^"%AccessLabel") as Label, layout[&"access"])
	_apply_control_rect(hud.get_node(^"%WeaponLabel") as Label, layout[&"weapon"])
	_apply_control_rect(hud.get_node(^"%AmmoLabel") as Label, layout[&"ammo"])
	_apply_control_rect(hud.get_node(^"%ReloadHint") as Label, layout[&"reload"])


static func apply_desktop_banners(hud: CanvasLayer, viewport_size: Vector2) -> void:
	var objective := hud.get_node(^"%ObjectiveLabel") as Label
	var notice := hud.get_node(^"%NotificationLabel") as Label
	var boss := hud.get_node(^"%BossPanel") as Panel
	objective.offset_right = minf(519.0, viewport_size.x - 30.0)
	# At 4:3 the boss occupies the upper left. Give the ribbon the opposite
	# half of that row so the full 150% lettering clears both neighbours.
	var paired := boss.visible and viewport_size.x <= 1.5 * viewport_size.y
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.offset_left = boss.get_rect().end.x + 18.0 if paired else 15.0
	notice.offset_top = boss.position.y if paired else 34.0
	notice.offset_bottom = boss.get_rect().end.y if paired else 62.0


static func apply_boss(boss_panel: Panel, viewport_size: Vector2, touch_layout: bool) -> void:
	var layout := boss_layout_for(viewport_size)
	if touch_layout:
		var width := minf(360.0, viewport_size.x * 0.5)
		layout = Rect2((viewport_size.x - width) * 0.5, 79.0, width, 48.0)
	boss_panel.anchor_left = 0.0
	boss_panel.anchor_top = 0.0
	boss_panel.anchor_right = 0.0
	boss_panel.anchor_bottom = 0.0
	boss_panel.offset_left = layout.position.x
	boss_panel.offset_top = layout.position.y
	boss_panel.offset_right = layout.end.x
	boss_panel.offset_bottom = layout.end.y


static func boss_layout_for(viewport_size: Vector2) -> Rect2:
	# Keep the final-boss treatment visually distinct without covering the
	# crosshair or dominating tablet layouts. Desktop keeps the upper-right boss
	# card; 4:3 uses a narrower left card in the same shallow top band.
	# Keeping it above the boss silhouette also avoids the touch action cluster.
	var aspect := viewport_size.x / maxf(viewport_size.y, 1.0)
	var tablet_layout := aspect <= 1.5
	var panel_width := clampf(viewport_size.x * 0.46, 220.0, 360.0) if tablet_layout else clampf(viewport_size.x * 0.34, 260.0, 460.0)
	var left_margin := 12.0 if tablet_layout else maxf(12.0, viewport_size.x - panel_width - 12.0)
	var top_margin := 50.0 if tablet_layout else 65.0
	var panel_height := 48.0
	return Rect2(left_margin, top_margin, panel_width, panel_height)


static func _apply_control_rect(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size
