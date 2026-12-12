class_name DoghouseHub
extends Control

const Cascades := preload("res://scripts/ui/cascades.gd")
const Campaign: EpisodeDefinition = preload("res://resources/campaign/episode_one.tres")
const CLUBHOUSE := preload("res://assets/brand/bluehour_doghouse.png")
const STATIONS: Array[StringName] = [&"mission_map", &"gear", &"balls", &"challenges", &"records"]
const MARGIN := 16.0
const MAP_LABELS := ["MISSION", "RANK", "BEST", "MINI BALLS"]

var _campaign: CampaignProgressRuntime
var _selected_station := &"mission_map"
var _routing := false
var _focus_audio := false
var _backup_edit: TextEdit
var _pending_import: Dictionary = {}
var _sheet: TextureRect
var _entrance: Tween
var _current_station: Button
var _primary: Button
var _large := 1.0
var _lamp: TextureRect
var _mode_button: Button
var _painting: TextureRect
var _remix_shade: TextureRect


func _ready() -> void:
	SceneRouter.start_menu_theme()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState._set_phase(GameState.Phase.MENU)
	_campaign = CampaignProgressRuntime.new()
	add_child(_campaign)
	_campaign.configure(SaveManager)
	_campaign.load_progress()
	_large = Cascades.type_scale(self)
	_mount_clubhouse()
	Cascades.letter(%Title, 28)
	Cascades.letter(%Guest, 11, Cascades.MINT)
	Cascades.letter(%WalletLabel, 12, Cascades.GOLD)
	Cascades.letter(%StatusLabel, 10, Cascades.IVORY, false)
	var ticket := Cascades.flat(Color("07152cf2"), Cascades.GOLD)
	ticket.skew = Vector2(.15, 0)
	%WalletLabel.add_theme_stylebox_override("normal", ticket)
	for i in STATIONS.size():
		var button := %Stations.get_child(i) as Button
		var station := STATIONS[i]
		Cascades.decorate(button, Cascades.Treatment.STATION, Cascades.Icon.MAP + i, 14)
		button.pressed.connect(_choose.bind(station))
		_wire(button)
	Cascades.decorate(%BackButton, Cascades.Treatment.BACK, Cascades.Icon.BACK, 13)
	_wire(%BackButton)
	%BackButton.pressed.connect(_back)
	%Scroll.gui_input.connect(_navigate_sheet)
	Cascades.scroll_theme(%Scroll)
	resized.connect(_layout)
	_show_station(&"mission_map")
	_primary.grab_focus()
	_focus_audio = true
	Cascades.reveal($Background)


func _mount_clubhouse() -> void:
	_painting = Cascades.backdrop($Background, CLUBHOUSE)
	_painting.set_anchors_preset(Control.PRESET_TOP_LEFT)
	Cascades.rain($Background, true, true)
	_lamp = TextureRect.new()
	_lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var glow := GradientTexture2D.new()
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5, .5)
	glow.fill_to = Vector2(.99, .5)
	glow.gradient = Gradient.new()
	glow.gradient.colors = PackedColorArray([Color("ffd4588c"), Color("f5972900")])
	_lamp.texture = glow
	_lamp.modulate.a = .23
	$Background.add_child(_lamp)
	if not Cascades.reduced(self) and not Cascades.setting(self, &"video", &"reduced_flashes", false):
		var warm := _lamp.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		warm.tween_property(_lamp, "modulate:a", .55, 2.6)
		warm.tween_property(_lamp, "modulate:a", .23, 2.3)
	Cascades.veil($Background, [0, .22, .41, .54, 1],
			[Color("071325fb"), Color("081327f2"), Color("07132b24"), Color.TRANSPARENT, Color.TRANSPARENT])
	Cascades.veil($Background, [0, .53, .62, .77, 1],
			[Color.TRANSPARENT, Color.TRANSPARENT, Color("061129e2"), Color("061128f5"), Color("070f26")], true)
	_remix_shade = Cascades.veil($Background, [0, .43, .51, .66, 1],
			[Color.TRANSPARENT, Color.TRANSPARENT, Color("061129be"), Color("061128b8"), Color("070f26")], true)
	_sheet = Cascades.veil($Background, [0, .15, .36, 1],
			[Color.TRANSPARENT, Color("07142a88"), Color("07142ae3"), Color("07142afa")])


func _layout() -> void:
	var safe := Cascades.safe_bounds(self)
	var w := minf(724, safe.size.x - MARGIN * 2)
	var x := safe.position.x + (safe.size.x - w) * .5
	var y := safe.position.y
	var h := safe.size.y
	var nav := minf(w * .35, 175)
	var width := w - nav - 20
	var right := x + w
	var map := _selected_station == &"mission_map"
	var short := map and _mode_button != null
	_remix_shade.visible = short
	var top := h - (178 if short else 149) if map else 70.0
	var crop := maxf(size.x/CLUBHOUSE.get_width(), size.y/CLUBHOUSE.get_height())
	var shift := clampf(264 - size.x * .42, 0, 50)
	var image_size := Vector2(CLUBHOUSE.get_size()) * crop
	Cascades.place(_painting, (size.x - image_size.x)*.5 + shift, (size.y - image_size.y)*.5 - h*.17, image_size.x, image_size.y)
	var desk := Vector2(747,414) * crop + _painting.position
	Cascades.place(_lamp, desk.x - 64, desk.y - 46, 135, 105)
	Cascades.place(%Guest, x+4, y+20, nav, 14)
	Cascades.place(%Title, x+3, y+36, nav + 24, 34)
	Cascades.fit(%Title, 30, nav, %Title.text)
	Cascades.place(%WalletLabel, right-162, y+14, 157, 23)
	Cascades.place(%Stations, x, y + h * .241, nav, 180)
	for button in %Stations.get_children():
		Cascades.fit(button, 14 * _large, nav - 42, button.text)
	Cascades.place(%ContentPanel, right-width, y+top, width, h-top-(12 if map else 49))
	Cascades.place(%BackButton, x, y+h-48, 74, 34)
	Cascades.place(%StatusLabel, x+nav, y+h-45, w-nav, 34)
	if map:
		Cascades.place(%StatusLabel, right-width, y+top-35, width, 32)
		if short:
			Cascades.fit(_mode_button, 12, width - 24, _mode_button.text)


func _wire(button: Button) -> void:
	button.focus_entered.connect(_move_cue)


func _move_cue() -> void:
	if _focus_audio and not _routing:
		%ProceduralAudio.play(ProceduralAudio.Cue.MOVE, -9.0)


func _choose(station: StringName) -> void:
	if _routing:
		return
	%ProceduralAudio.play(ProceduralAudio.Cue.ACCEPT, -6.0)
	_show_station(station)


func _show_station(station: StringName) -> void:
	_selected_station = station
	_sheet.visible = station != &"mission_map"
	_primary = null
	_mode_button = null
	_pending_import.clear()
	_backup_edit = null
	%StatusLabel.text = ""
	%Scroll.scroll_vertical = 0
	for child in %Content.get_children():
		%Content.remove_child(child)
		child.queue_free()
	%WalletLabel.text = "%04d    /    COMPLIANCE TAGS" % _campaign.compliance_tags()
	Cascades.fit(%WalletLabel, 12, 146, %WalletLabel.text)
	%Content.add_theme_constant_override("separation", 2 if station == &"mission_map" else 5)
	_current_station = %Stations.get_child(STATIONS.find(station)) as Button
	for button in %Stations.get_children():
		button.set_pressed_no_signal(button == _current_station)
	match station:
		&"mission_map": _show_mission_map()
		&"gear": _show_gear()
		&"balls": _show_ball_shelf()
		&"challenges": _show_challenges()
		&"records": _show_records()
	var target: Control = _primary if _primary != null else %Scroll
	%Scroll.focus_mode = Control.FOCUS_ALL if target == %Scroll else Control.FOCUS_NONE
	%Scroll.focus_neighbor_left = %Scroll.get_path_to(_current_station)
	for button in %Stations.get_children():
		button.focus_neighbor_right = button.get_path_to(target)
	%BackButton.focus_neighbor_right = %BackButton.get_path_to(target)
	_layout()
	if not Cascades.reduced(self):
		if _entrance != null:
			_entrance.kill()
		_entrance = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_entrance.tween_property(%Scroll, "modulate:a", 1, .18).from(.45)


func _navigate_sheet(event: InputEvent) -> void:
	if not %Scroll.has_focus():
		return
	if event.is_action_pressed(&"ui_down", true) or event.is_action_pressed(&"ui_up", true):
		%Scroll.scroll_vertical += 34 if event.is_action_pressed(&"ui_down", true) else -34
		%Scroll.accept_event()


func _show_mission_map() -> void:
	_ledger_row(MAP_LABELS, true)
	for profile in Campaign.progression_catalog.mission_profiles:
		var metadata := Campaign.metadata_for(profile.mission_id)
		var record := _campaign.mission_record(profile.mission_id)
		var best := "--:--"
		if record.has("best_time_msec"):
			var seconds := floori(float(record.best_time_msec) / 1000.0)
			best = "%02d:%02d" % [floori(seconds/60.0), seconds % 60]
		var balls := "—"
		if profile.collection_status == &"active":
			balls = "%d / %d" % [_campaign.collection_count(profile.mission_id), profile.collectible_total]
		_ledger_row([metadata.title, String(record.get("rank", "UNRANKED")), best, balls], false)
	var gap := Control.new()
	gap.custom_minimum_size.y = 3
	%Content.add_child(gap)
	var play := _add_button("OPEN MISSION MAP", true)
	play.name = "OpenMissionMap"
	play.custom_minimum_size = Vector2(183, 34)
	play.size_flags_horizontal = Control.SIZE_SHRINK_END
	play.pressed.connect(func() -> void: _route("res://scenes/menus/level_select.tscn"))
	if _campaign.has_campaign_upgrade(&"new_game_plus"):
		_mode_button = _add_button("SALMON CREEK   /   OFF-LEASH REMIX   /   1.5X TAGS")
		_mode_button.tooltip_text = "A denser Salmon Creek remix with faster Walker reinforcements."
		_mode_button.pressed.connect(_start_off_leash)
		# A newly unlocked mode must never take the usual Play tap target.
		%Content.move_child(_mode_button, play.get_index())
		play.focus_neighbor_top = play.get_path_to(_mode_button)
		_mode_button.focus_neighbor_bottom = _mode_button.get_path_to(play)


func _ledger_row(data: Array, heading: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 1)
	row.custom_minimum_size.y = 13
	for i in data.size():
		var item := Label.new()
		var tone := Cascades.MINT if heading else (Cascades.IVORY if i == 0 else Cascades.MIST)
		item.text = data[i]
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.size_flags_stretch_ratio = [2.12, 1.12, .74, 1.13][i]
		item.clip_text = true
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_CENTER
		Cascades.letter(item, 9 if heading else 10, tone)
		row.add_child(item)
	%Content.add_child(row)


func _start_off_leash() -> void:
	if _routing:
		return
	if not MobileControls.touchscreen_expected():
		PointerCaptureController.request_from_launch_gesture()
	if not _route("res://scenes/levels/episode_1_level_1.tscn"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	CheckpointPayload.retire(SaveManager)
	GameState.continue_requested = false
	GameState.request_run_mode("off_leash")
	GameState.begin_run(&"episode_1_level_1")


func _show_gear() -> void:
	_heading("GEAR BENCH", "Equip one mod per weapon. Spend tags earned on the field.")
	var snapshot := _campaign.snapshot()
	var purchased: Array = snapshot.get("purchased_rewards", [])
	var equipped: Dictionary = snapshot.get("equipped_weapon_mods", {})
	var completed: Array = snapshot.get("completed_challenges", [])
	for mod in Campaign.progression_catalog.weapon_mods:
		var owned := String(mod.id) in purchased
		var eligible := mod.unlock_challenge_id == &"" or String(mod.unlock_challenge_id) in completed
		var active := String(equipped.get(String(mod.weapon_id), "")) == String(mod.id)
		var action := "EQUIPPED" if active else ("EQUIP" if owned else ("BUY %d" % mod.cost if eligible else "LOCKED"))
		var title := "%s    /    %s    /    %s" % [mod.title, String(mod.weapon_id).to_upper().replace("_", " "), action]
		var button := _add_button(title, false, active or not eligible)
		var description: String = mod.description
		if not eligible and not owned:
			for challenge in Campaign.progression_catalog.challenges:
				if challenge.id == mod.unlock_challenge_id:
					description += " Complete “%s” to unlock." % challenge.title.capitalize()
					break
		_add_label(description, 9, Cascades.MIST, false)
		button.pressed.connect(_buy_mod.bind(mod, owned, button))
	_add_label("COSMETICS", 15, Cascades.MINT)
	for cosmetic in Campaign.progression_catalog.cosmetics:
		var owned := String(cosmetic.id) in purchased
		var milestone := cosmetic.cost == 0 and cosmetic.milestone_collectibles > 0
		var selected := String(snapshot.get("selected_cosmetics", {}).get(String(cosmetic.slot), "")) == String(cosmetic.id)
		var action := "SELECTED" if selected else ("SELECT" if owned else ("BUY %d" % cosmetic.cost))
		if milestone and not owned:
			action = "%d MINI BALLS" % cosmetic.milestone_collectibles
		var button := _add_button("%s    /    %s" % [cosmetic.title, action], false, selected or milestone and not owned)
		button.pressed.connect(_buy_cosmetic.bind(cosmetic, owned, button))


func _buy_mod(mod: Resource, owned: bool, button: Button) -> void:
	if not owned and _campaign.compliance_tags() < mod.cost:
		_shortfall(mod.cost)
		return
	var error := OK if owned else _campaign.purchase_reward(mod.id, mod.cost)
	if error == OK:
		error = _campaign.equip_weapon_mod(mod.weapon_id, mod.id)
	_refresh_loadout(error, button)


func _buy_cosmetic(item: Resource, owned: bool, button: Button) -> void:
	if not owned and _campaign.compliance_tags() < item.cost:
		_shortfall(item.cost)
		return
	var error := OK if owned else _campaign.purchase_reward(item.id, item.cost)
	if error == OK:
		error = _campaign.select_cosmetic(item.slot, item.id)
	_refresh_loadout(error, button)


func _shortfall(cost: int) -> void:
	%StatusLabel.text = "Earn %d more tags to buy this." % (cost - _campaign.compliance_tags())
	%ProceduralAudio.play(ProceduralAudio.Cue.ERROR)


func _refresh_loadout(result: Error, button: Button) -> void:
	var saved_y: int = %Scroll.scroll_vertical
	var index := button.get_index()
	_show_station(&"gear")
	%StatusLabel.text = "Gear saved." if result == OK else "Couldn't equip that item."
	%ProceduralAudio.play(ProceduralAudio.Cue.ACCEPT if result == OK else ProceduralAudio.Cue.ERROR)
	_current_station.grab_focus()
	for i in range(index, %Content.get_child_count()):
		var candidate := %Content.get_child(i) as Button
		if candidate != null and not candidate.disabled:
			candidate.grab_focus()
			break
	%Scroll.set_deferred(&"scroll_vertical", saved_y)


func _show_ball_shelf() -> void:
	_heading("BALL SHELF", "Mini Balls save as you find them.")
	for profile in Campaign.progression_catalog.mission_profiles:
		var metadata := Campaign.metadata_for(profile.mission_id)
		if profile.collection_status != &"active":
			_add_label("%s    /    NO COLLECTION YET" % metadata.title, 11, Cascades.MIST)
			continue
		var found := _campaign.collection_count(profile.mission_id)
		var ratio := float(found) / maxf(1, profile.collectible_total)
		_add_label("%s     %d / %d     •     %d%%" % [metadata.title, found, profile.collectible_total, roundi(100 * ratio)], 14)
		var bar := ProgressBar.new()
		bar.custom_minimum_size.y = 7
		bar.show_percentage = false
		bar.value = 100.0 * ratio
		bar.add_theme_stylebox_override(&"background", Cascades.flat(Color("364968")))
		bar.add_theme_stylebox_override(&"fill", Cascades.flat(Cascades.GOLD))
		%Content.add_child(bar)


func _show_challenges() -> void:
	var catalog := Campaign.progression_catalog
	_heading("CHALLENGE BOARD", "%d of %d complete. No expiry." % [_campaign.challenge_count(), catalog.challenges.size()])
	var completed: Array = _campaign.snapshot().get("completed_challenges", [])
	var previous := &""
	for challenge in catalog.challenges:
		if challenge.mission_id != previous:
			previous = challenge.mission_id
			_add_label(Campaign.metadata_for(previous).title, 15, Cascades.GOLD)
		var state := "COMPLETE" if String(challenge.id) in completed else "+%d TAGS" % challenge.tag_reward
		_add_label("%s    /    %s" % [challenge.title, state], 12, Cascades.MINT if state == "COMPLETE" else Cascades.IVORY)
		var description: String = challenge.description.replace("authored ", "").replace("Classic or Mayhem", "Good Dog or Off Leash").replace("Classic+", "Good Dog or harder")
		_add_label(description, 9, Cascades.MIST, false)


func _show_records() -> void:
	_heading("KENNEL RECORDS", "Backup codes contain campaign progress only.")
	if OS.has_feature("web") or not OS.is_userfs_persistent():
		_add_label("Private browsing can erase saves. Keep a backup.", 9, Cascades.EMBER, false)
	_backup_edit = TextEdit.new()
	_backup_edit.custom_minimum_size.y = 72
	_backup_edit.placeholder_text = "Paste your COBIE1 backup code"
	_backup_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_backup_edit.add_theme_font_size_override("font_size", 10)
	_backup_edit.add_theme_stylebox_override("normal", Cascades.flat(Color("0c233b"), Cascades.MIST))
	_backup_edit.focus_neighbor_left = NodePath()
	%Content.add_child(_backup_edit)
	var export_button := _add_button("EXPORT BACKUP CODE", true)
	var import_button := _add_button("PREVIEW IMPORT")
	export_button.pressed.connect(func() -> void:
		_cancel_preview(import_button)
		_backup_edit.text = CampaignBackupCodec.encode(_campaign.snapshot())
		_backup_edit.select_all()
		DisplayServer.clipboard_set(_backup_edit.text)
		%StatusLabel.text = "Backup ready. Keep your code somewhere safe."
	)
	_backup_edit.text_changed.connect(_cancel_preview.bind(import_button))
	import_button.pressed.connect(_handle_import.bind(import_button))


func _cancel_preview(button: Button) -> void:
	_pending_import.clear()
	button.text = "PREVIEW IMPORT"
	%StatusLabel.text = ""


func _handle_import(button: Button) -> void:
	if _pending_import.is_empty():
		_pending_import = CampaignBackupCodec.decode(_backup_edit.text.strip_edges())
		if _pending_import.is_empty():
			%StatusLabel.text = "Check your code and try again."
			return
		%StatusLabel.text = "Preview    •    %d missions    •    %d challenges    •    %d tags" % [
			_pending_import.completed_missions.size(), _pending_import.completed_challenges.size(), int(_pending_import.wallet.compliance_tags)]
		button.text = "CONFIRM REPLACE PROFILE"
		return
	if SaveManager.save_slot(&"campaign_progress_import_backup", _campaign.snapshot()) != OK:
		%StatusLabel.text = "Can't back up your current profile. Import canceled."
		return
	if _campaign.replace_profile_from_import(_pending_import) == OK:
		_show_station(&"records")
		%StatusLabel.text = "Profile imported. Previous profile backed up."
		_current_station.grab_focus()
	else:
		%StatusLabel.text = "Import failed. Previous profile backed up."


func _heading(title: String, subtitle: String) -> void:
	_add_label(title, 22, Cascades.MINT)
	_add_label(subtitle, 10, Cascades.MIST, false)


func _add_label(caption: String, point: int, tone := Cascades.IVORY, display := true) -> Label:
	var label := Label.new()
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cascades.letter(label, roundi(point * (_large if not display else minf(_large, 1.1))), tone, display)
	%Content.add_child(label)
	return label


func _add_button(caption: String, action := false, unavailable := false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 27
	button.disabled = unavailable
	button.focus_mode = Control.FOCUS_NONE if unavailable else Control.FOCUS_ALL
	Cascades.decorate(button, Cascades.Treatment.ACTION if action else Cascades.Treatment.GEAR, Cascades.Icon.NONE, 15 if action else 12)
	%Content.add_child(button)
	button.focus_neighbor_left = button.get_path_to(_current_station)
	_wire(button)
	if _primary == null and not unavailable:
		_primary = button
	return button


func _back() -> void:
	if not _routing:
		_route("res://scenes/menus/main_menu.tscn", ProceduralAudio.Cue.BACK)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"menu_back") or event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()


func _route(path: String, cue := ProceduralAudio.Cue.ACCEPT) -> bool:
	if _routing:
		return false
	%ProceduralAudio.play(cue, -5.0)
	if SceneRouter.go_to(path) == OK:
		_routing = true
		return true
	%StatusLabel.text = "Couldn’t open that screen. Please try again."
	%ProceduralAudio.play(ProceduralAudio.Cue.ERROR)
	return false
