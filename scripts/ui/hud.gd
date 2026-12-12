class_name GameHUD
extends CanvasLayer

const Binding := preload("res://scripts/input/binding_label.gd")

const HUDLayout := preload("res://scripts/ui/hud_layout.gd")

@onready var health_label: Label = %HealthLabel
@onready var armor_label: Label = %ArmorLabel
@onready var ammo_label: Label = %AmmoLabel
@onready var weapon_label: Label = %WeaponLabel
@onready var reload_hint: Label = %ReloadHint
@onready var interaction_label: Label = %InteractionLabel
@onready var notification_label: Label = %NotificationLabel
@onready var portrait: CobiePortrait = %CobiePortrait
@onready var crosshair: RetroCrosshair = %Crosshair
@onready var sounds: ProceduralAudio = %ProceduralAudio
@onready var boss_panel: Panel = %BossPanel
@onready var boss_name_label: Label = %BossNameLabel
@onready var boss_state_label: Label = %BossStateLabel
@onready var boss_health_label: Label = %BossHealthPercentLabel
@onready var boss_health_bar: ProgressBar = %BossHealthBar

var _notification_tween: Tween
var _caption_tween: Tween
var _touch_layout := false
var _objective_text := ""
var _reload_active := false
var _reload_available := false
var _bound_player: CobiePlayer
var _boss_hide_tween: Tween
var _caption_queue: Array[Dictionary] = []
var _active_caption: Dictionary = {}
var _caption_visible := false
var _clock := 0.0
var _base_label_font_sizes: Dictionary[NodePath, int] = {}
var _base_label_colors: Dictionary[NodePath, Color] = {}
var _caption_viewport: Viewport
var _touch_ammo_layout: Node

enum CaptionCategory {
	NARRATIVE,
	OBJECTIVE,
	ENEMY_WARNING,
	BOSS_PHASE,
	CHECKPOINT,
	PA_CUE,
}

const CATEGORY_PRIORITY: Dictionary = {
	CaptionCategory.NARRATIVE: 0,
	CaptionCategory.PA_CUE: 1,
	CaptionCategory.OBJECTIVE: 2,
	CaptionCategory.CHECKPOINT: 3,
	CaptionCategory.ENEMY_WARNING: 4,
	CaptionCategory.BOSS_PHASE: 5,
}
const CAPTION_QUEUE_LIMIT := 4
const CAPTION_DEFAULT_SECONDS := 1.15

const StatusRail := preload("res://scripts/ui/status_rail.gd")
var _rail: StatusRail


func _ready() -> void:
	_rail = StatusRail.new()
	preload("res://scripts/ui/blue_hour_cues.gd").install(self)
	$Root/BottomBar.add_child(_rail)
	$Root/BottomBar.move_child(_rail, 0)
	_apply_progression_cosmetics()
	_touch_layout = MobileControls.touchscreen_expected()
	var settings := get_node_or_null("/root/SettingsManager")
	if settings == null: return
	var text_scale := clampf(float(settings.get_value(&"accessibility", &"text_scale", 1.0)), 0.75, 1.5)
	for label in $Root.find_children("*", "Label", true, false):
		var label_path: NodePath = label.get_path()
		_base_label_font_sizes[label_path] = maxi(7, roundi(label.get_theme_font_size("font_size")))
		_base_label_colors[label_path] = label.get_theme_color("font_color")
		label.add_theme_font_size_override("font_size", maxi(7, roundi(label.get_theme_font_size("font_size") * text_scale)))
	var contrast := bool(settings.get_value(&"accessibility", &"high_contrast", false))
	_apply_high_contrast(contrast)
	if settings.has_signal("setting_changed"):
		settings.setting_changed.connect(_on_setting_changed)
	_caption_viewport = get_viewport()
	boss_panel.visibility_changed.connect(_on_boss_visibility_changed)
	if _caption_viewport != null:
		_caption_viewport.size_changed.connect(_update_caption_layout)
	_apply_caption_font_settings()
	_update_caption_layout()
	boss_panel.visible = false
	boss_health_bar.value = 0.0


func _apply_progression_cosmetics() -> void:
	var save_manager := get_node_or_null("/root/SaveManager")
	if save_manager == null: return
	var campaign := CampaignProgressRuntime.new(); add_child(campaign)
	if not campaign.configure(save_manager): campaign.queue_free(); return
	var selected: Dictionary = campaign.load_progress().get("selected_cosmetics", {})
	match String(selected.get("portrait_frame", "")):
		"portrait_gold_collar": portrait.ring_color = Color("ffe17a")
	match String(selected.get("hud_frame", "")):
		"hud_municipal_teal": _apply_hud_accent(Color("75d7d0"))
		"hud_salmon_field": _apply_hud_accent(Color("94b85f"))
		"hud_rain_city": _apply_hud_accent(Color("70aab8"))
	campaign.queue_free()


func _apply_hud_accent(color: Color) -> void:
	health_label.add_theme_color_override("font_color", color)
	armor_label.add_theme_color_override("font_color", color.lightened(0.15))
	weapon_label.add_theme_color_override("font_color", color)

func bind_player(player: Node) -> void:
	if player.has_signal("weapon_changed"):
		player.weapon_changed.connect(_on_weapon_changed)
	if player.has_signal("weapon_ammo_state_changed"):
		player.weapon_ammo_state_changed.connect(_on_weapon_ammo_state_changed)
	if player is CobiePlayer and not player.weapons.is_empty():
		_bound_player = player
		for weapon in player.weapons:
			weapon.reload_started.connect(_on_weapon_reload_started)
			weapon.reload_finished.connect(_on_weapon_reload_finished)
			weapon.reload_cancelled.connect(_on_weapon_reload_cancelled)
		var current: WeaponBase = player.weapons[player.current_weapon_index]
		_on_weapon_ammo_state_changed(current.definition.display_name, current.ammo, current.definition.magazine_size, current.reserve_ammo, current.definition.infinite_reserve)
	if player.has_signal("interaction_available"):
		player.interaction_available.connect(_on_interaction_available)
	if player.has_signal("pickup_message"):
		player.pickup_message.connect(show_notification)
	if player.has_signal("shot_resolved"):
		player.shot_resolved.connect(func(kind: StringName, _position: Vector3) -> void: crosshair.show_shot_result(kind))
	if player.has_signal("combat_feedback"):
		player.combat_feedback.connect(func(event: CombatFeedbackEvent) -> void: crosshair.show_shot_feedback(event))
	if player.has_signal("access_item_changed"):
		player.access_item_changed.connect(set_access_item)
	var pointer_capture := player.get_node_or_null("PointerCapture") as PointerCaptureController
	if pointer_capture != null:
		pointer_capture.capture_required_changed.connect(set_pointer_capture_required)
		set_pointer_capture_required(pointer_capture.capture_required)
	set_access_item("ACCESS COLLAR" if player.is_in_group(&"has_access_collar") else "NO ACCESS COLLAR")
	var health_component := player.get_node_or_null("HealthArmor")
	if health_component != null:
		health_component.health_changed.connect(_on_health_changed)
		health_component.armor_changed.connect(_on_armor_changed)
		health_component.damaged.connect(func(_a: float, _h: float, _r: float, source: Node) -> void:
			%DamageDirection.show_damage(player, source)
		)
		_on_health_changed(health_component.health, health_component.max_health)
		_on_armor_changed(health_component.armor, health_component.max_armor)
	var aim := player.get_node_or_null("AutoAim")
	if aim != null and aim.has_signal("target_changed"):
		aim.target_changed.connect(func(target: Node3D) -> void: crosshair.target_locked = target != null)

func _process(delta: float) -> void:
	_clock += delta

func show_notification(message: String, cue: int = ProceduralAudio.Cue.PICKUP) -> void:
	if not _objective_text.is_empty() and message.to_upper() == "OBJECTIVE: " + _objective_text:
		if cue >= 0: sounds.play(cue as ProceduralAudio.Cue)
		return
	notification_label.text = message
	if not message.is_empty() and message.begins_with("MINI BALL FOUND"):
		portrait.react(CobiePortrait.PRIZE, 0.72)
	notification_label.modulate.a = 1.0
	if cue >= 0: sounds.play(cue as ProceduralAudio.Cue)
	if _notification_tween != null:
		_notification_tween.kill()
	_notification_tween = create_tween()
	_notification_tween.tween_interval(1.5)
	_notification_tween.tween_property(notification_label, "modulate:a", 0.0, 0.45)

func clear_captions() -> void:
	if _caption_tween != null:
		_caption_tween.kill()
	_caption_tween = null
	_active_caption.clear()
	_caption_queue.clear()
	_caption_visible = false
	%CaptionLabel.visible = false

func show_caption(message: String, category: int = CaptionCategory.NARRATIVE, seconds: float = CAPTION_DEFAULT_SECONDS, dedupe_key: String = "", valid_for_seconds: float = 0.0) -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null and not bool(settings.get_value(&"accessibility", &"subtitles", true)):
		clear_captions()
		return
	var cleaned := message.strip_edges().to_upper()
	if cleaned.is_empty():
		return
	var chosen_category := CaptionQueuePolicy.sanitize_category(category, cleaned)
	var payload := {
		"message": cleaned,
		"deadline": _clock + clampf(seconds, 0.85, 2.3),
		"category": chosen_category,
		"priority": CATEGORY_PRIORITY[chosen_category],
		"seconds": clampf(seconds, 0.05, 3.0),
		"key": dedupe_key if not dedupe_key.is_empty() else CaptionQueuePolicy.dedupe_key(cleaned),
	}
	# Counts describe current inventory, even when a warning interrupts them.
	const BALLS := "MINI BALL FOUND //"
	if cleaned.begins_with(BALLS):
		for index in range(_caption_queue.size() - 1, -1, -1):
			if str(_caption_queue[index]["message"]).begins_with(BALLS):
				_caption_queue.remove_at(index)
		if _caption_visible and str(_active_caption.get("message", "")).begins_with(BALLS):
			_display_caption_payload(payload)
			return
	if chosen_category == CaptionCategory.ENEMY_WARNING:
		payload["expires_at_ms"] = Time.get_ticks_msec() + roundi(maxf(0.05, valid_for_seconds if valid_for_seconds > 0.0 else seconds) * 1000.0)
	CaptionQueuePolicy.drop_expired(_caption_queue, _clock)
	if CaptionQueuePolicy.matches(payload, _active_caption):
		if CaptionQueuePolicy.expired(_active_caption):
			_display_caption_payload(payload)
		return
	for queued in _caption_queue:
		if CaptionQueuePolicy.matches(payload, queued):
			return
	if _caption_visible and payload["priority"] > get_active_caption_priority():
		if int(_active_caption.get("category", -1)) != CaptionCategory.NARRATIVE:
			CaptionQueuePolicy.enqueue(_caption_queue, _active_caption, CAPTION_QUEUE_LIMIT)
		_active_caption = {}
		_caption_visible = false
		_display_caption_payload(payload)
		return
	CaptionQueuePolicy.enqueue(_caption_queue, payload, CAPTION_QUEUE_LIMIT)
	_display_next_caption()

func show_objective_caption(message: String, seconds: float = CAPTION_DEFAULT_SECONDS) -> void:
	if not _objective_text.is_empty() and message.strip_edges().to_upper() == _objective_text:
		return
	show_caption(message, CaptionCategory.OBJECTIVE, seconds)

func show_enemy_warning_caption(message: String, seconds: float = CAPTION_DEFAULT_SECONDS) -> void:
	show_caption(message, CaptionCategory.ENEMY_WARNING, seconds)

func show_boss_phase_caption(message: String, seconds: float = CAPTION_DEFAULT_SECONDS) -> void:
	var cleaned := message.strip_edges().to_upper()
	if cleaned.is_empty():
		return
	# Phase captions describe live state. Leave other queued cues eligible
	# while replacing earlier phase information anywhere in the queue.
	for queued_index in range(_caption_queue.size() - 1, -1, -1):
		if _caption_queue[queued_index].get("category") == CaptionCategory.BOSS_PHASE:
			_caption_queue.remove_at(queued_index)
	if _active_caption.get("category") == CaptionCategory.BOSS_PHASE:
		if _active_caption.get("message") == cleaned:
			return
		_active_caption = {}
		_caption_visible = false
	show_caption(cleaned, CaptionCategory.BOSS_PHASE, seconds)


func set_boss_state(display_name: String, state: StringName, fraction: float) -> void:
	var safe_fraction := _sanitize_fraction(fraction)
	if safe_fraction < 0.0:
		_hide_boss_panel()
		return
	if _boss_hide_tween != null:
		_boss_hide_tween.kill()
		_boss_hide_tween = null
	var title_text := display_name.strip_edges()
	if title_text.is_empty():
		title_text = "BOSS"
	var readable_state := _readable_state_text(state)
	var percentage := roundi(safe_fraction * 100.0)
	boss_name_label.text = title_text.to_upper()
	boss_state_label.text = "STATE // %s" % readable_state
	boss_health_label.text = "%d%% HEALTH" % percentage
	boss_health_bar.value = safe_fraction
	boss_panel.visible = true
	if safe_fraction <= 0.0 or state.to_lower() == "defeated":
		# Hold a truthful zero for the authored boss explosion instead of making the
		# panel disappear on the same frame as the killing hit.
		boss_state_label.text = "STATE // DESTROYED"
		boss_health_label.text = "0% HEALTH"
		boss_health_bar.value = 0.0
		_boss_hide_tween = create_tween()
		_boss_hide_tween.tween_interval(1.35)
		_boss_hide_tween.tween_callback(_hide_boss_panel)

func show_checkpoint_caption(message: String, seconds: float = CAPTION_DEFAULT_SECONDS) -> void:
	show_caption(message, CaptionCategory.CHECKPOINT, seconds)

func show_pa_cue_caption(message: String, seconds: float = CAPTION_DEFAULT_SECONDS) -> void:
	show_caption(message, CaptionCategory.PA_CUE, seconds)

func show_secret(message := "SECRET FOUND. GOOD SNIFFING.") -> void:
	show_notification(message, ProceduralAudio.Cue.SECRET)

func show_objective(message: String) -> void:
	_objective_text = message.strip_edges().to_upper()
	%ObjectiveLabel.text = _objective_text
	%ObjectiveLabel.visible = not _objective_text.is_empty()

func _display_next_caption() -> void:
	if _caption_visible:
		return
	CaptionQueuePolicy.drop_expired(_caption_queue, _clock)
	if _caption_queue.is_empty():
		return
	var next: Dictionary = _caption_queue.pop_front()
	_display_caption_payload(next)

func _display_caption_payload(next: Dictionary) -> void:
	_active_caption = next
	_caption_visible = true
	%CaptionLabel.text = next["message"]
	%CaptionLabel.visible = true
	if _caption_tween != null:
		_caption_tween.kill()
	_caption_tween = create_tween()
	_caption_tween.tween_interval(minf(float(next.get("seconds", CAPTION_DEFAULT_SECONDS)), maxf(0.35, float(next.deadline) - _clock)))
	_caption_tween.tween_callback(func() -> void:
		_caption_visible = false
		%CaptionLabel.visible = false
		_active_caption = {}
		_display_next_caption()
	)

func _apply_caption_font_settings() -> void:
	var caption := %CaptionLabel
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD
	caption.clip_text = true

func _apply_high_contrast(enabled: bool) -> void:
	for label in $Root.find_children("*", "Label", true, false):
		var path: NodePath = label.get_path()
		var base_color: Color = _base_label_colors.get(path, Color.WHITE)
		label.add_theme_color_override("font_color", Color.WHITE if enabled else base_color)
	if enabled:
		notification_label.add_theme_color_override("font_color", Color("ffff00"))
	%CaptionLabel.add_theme_color_override("font_outline_color", Color.BLACK)
	crosshair.high_contrast = enabled

func _update_caption_layout() -> void:
	var viewport_size := _caption_viewport.get_visible_rect().size if _caption_viewport != null else get_viewport().get_visible_rect().size
	HUDLayout.apply_boss(boss_panel, viewport_size, _touch_layout)
	if _touch_layout:
		HUDLayout.apply_touch(self, viewport_size, boss_panel.visible)
		set_access_item(%AccessLabel.text)
	else:
		HUDLayout.apply_desktop_banners(self, viewport_size)
		_apply_bottom_bar_layout(viewport_size)


func _on_boss_visibility_changed() -> void:
	if is_inside_tree():
		_update_caption_layout()


func _bottom_bar_layout_for(viewport_size: Vector2) -> Dictionary[StringName, Rect2]:
	return HUDLayout.bottom_bar_layout_for(viewport_size)


func _apply_bottom_bar_layout(viewport_size: Vector2) -> void:
	HUDLayout.apply_caption(self, viewport_size)
	HUDLayout.apply_bottom_bar(self, viewport_size)
	if is_instance_valid(_touch_ammo_layout):
		_touch_ammo_layout.call(&"apply", viewport_size)


func bind_mobile_controls(controls: MobileControls) -> void:
	_touch_ammo_layout = preload("res://scripts/ui/touch_ammo_layout.gd").bind_to_hud(self, _touch_ammo_layout, controls)


func _boss_layout_for(viewport_size: Vector2) -> Rect2:
	return HUDLayout.boss_layout_for(viewport_size)


func _sanitize_fraction(value: float) -> float:
	if not is_finite(value):
		return -1.0
	return clampf(value, 0.0, 1.0)

func _readable_state_text(state: StringName) -> String:
	var normalized := String(state).strip_edges().to_upper().replace("_", " ")
	if normalized.is_empty():
		return "ACTIVE"
	return normalized

func _hide_boss_panel() -> void:
	boss_panel.visible = false
	_boss_hide_tween = null

func set_access_item(label: String) -> void:
	if _touch_layout:
		match label:
			"ACCESS COLLAR": label = "COLLAR"
			"NO ACCESS COLLAR": label = "NO COLLAR"
	%AccessLabel.text = label
	%AccessLabel.visible = _touch_layout or not label.begins_with("NO ")
	if is_instance_valid(_rail): _rail.queue_redraw()


func set_pointer_capture_required(required: bool) -> void:
	%PointerCapturePrompt.visible = required

func _on_health_changed(current: float, maximum: float) -> void:
	health_label.text = "%03d" % int(ceil(current))
	portrait.health_ratio = current / maxf(maximum, 1.0)
	_rail.health = portrait.health_ratio
	_rail.queue_redraw()

func _on_armor_changed(current: float, _maximum: float) -> void:
	armor_label.text = "%03d" % int(ceil(current))
	_rail.armor = current / maxf(_maximum, 1.0)
	_rail.queue_redraw()

func _on_weapon_changed(display_name: String, ammo: int, maximum_ammo: int) -> void:
	weapon_label.text = display_name.to_upper()
	ammo_label.text = "∞" if maximum_ammo <= 0 else "%02d" % ammo

func _on_weapon_ammo_state_changed(display_name: String, loaded: int, capacity: int, reserve: int, infinite_reserve: bool) -> void:
	weapon_label.text = display_name.to_upper()
	ammo_label.text = "%02d / %s" % [loaded, "∞" if infinite_reserve else "%02d" % reserve]
	_reload_available = capacity > 0 and loaded < capacity and (infinite_reserve or reserve > 0)
	_rail.ammo(loaded, capacity)
	_update_reload_hint()


func _on_weapon_reload_started(weapon: WeaponBase, _duration: float) -> void:
	if _is_active_weapon(weapon):
		_reload_active = true
		_update_reload_hint()


func _on_weapon_reload_finished(weapon: WeaponBase) -> void:
	if _is_active_weapon(weapon):
		_reload_active = false
		_update_reload_hint()


func _on_weapon_reload_cancelled(weapon: WeaponBase) -> void:
	_on_weapon_reload_finished(weapon)


func _is_active_weapon(weapon: WeaponBase) -> bool:
	return _bound_player != null and not _bound_player.weapons.is_empty() and weapon == _bound_player.weapons[_bound_player.current_weapon_index]


func _update_reload_hint() -> void:
	reload_hint.visible = _reload_active or _reload_available
	if _reload_active:
		reload_hint.text = "RELOADING..."
	elif _touch_layout:
		reload_hint.text = "TAP " + MobileControls.RELOAD_LABEL
	else:
		reload_hint.text = Binding.hint(self, &"reload") + "RELOAD"

func _on_interaction_available(label: String) -> void:
	interaction_label.visible = not label.is_empty()
	var binding := "[USE] " if _touch_layout else Binding.hint(self, &"use")
	interaction_label.text = binding + label.to_upper()

func get_caption_queue_size() -> int:
	return _caption_queue.size()

func get_caption_text() -> String:
	return %CaptionLabel.text

func is_caption_visible() -> bool:
	return %CaptionLabel.visible

func get_active_caption_priority() -> int:
	return _active_caption.get("priority", -1)

func _on_setting_changed(section: StringName, key: StringName, value: Variant) -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings == null:
		return
	match section:
		&"accessibility":
			match key:
				&"text_scale":
					var text_scale = clampf(float(value), 0.75, 1.5)
					for label in $Root.find_children("*", "Label", true, false):
						var base_size = int(_base_label_font_sizes.get(label.get_path(), label.get_theme_font_size("font_size")))
						label.add_theme_font_size_override("font_size", maxi(7, roundi(base_size * text_scale)))
					_update_caption_layout()
				&"high_contrast":
					_apply_high_contrast(bool(value))
				&"subtitles":
					if not bool(value):
						clear_captions()
				_:
					pass
		_:
			pass

func _exit_tree() -> void:
	if is_instance_valid(_touch_ammo_layout):
		_touch_ammo_layout.call(&"shutdown")
	if _caption_viewport != null and _caption_viewport.size_changed.is_connected(_update_caption_layout):
		_caption_viewport.size_changed.disconnect(_update_caption_layout)
