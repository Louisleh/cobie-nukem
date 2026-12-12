class_name PlayerRuntimeSettings
extends RefCounted


static func apply(player: Node, settings: Node) -> void:
	if player == null or settings == null or not settings.has_method("get_value"):
		return
	player.mouse_sensitivity = player._base_mouse_sensitivity * clampf(float(settings.get_value(&"gameplay", &"mouse_sensitivity", 1.0)), 0.25, 3.0)
	player.camera.fov = clampf(float(settings.get_value(&"video", &"fov", 90.0)), 70.0, 110.0)
	player.head_bob_amount = player._base_head_bob_amount * clampf(float(settings.get_value(&"accessibility", &"head_bob", 1.0)), 0.0, 1.0)
	if bool(settings.get_value(&"accessibility", &"reduced_motion", false)):
		player.head_bob_amount = 0.0
	var touch_fallback := float(settings.get_value(&"gameplay", &"touch_sensitivity", 1.0))
	player._touch_horizontal_sensitivity = clampf(float(settings.get_value(&"gameplay", &"touch_horizontal_sensitivity", touch_fallback)), 0.25, 3.0)
	player._touch_vertical_sensitivity = clampf(float(settings.get_value(&"gameplay", &"touch_vertical_sensitivity", touch_fallback)), 0.25, 3.0)
	player._touch_invert_y = bool(settings.get_value(&"gameplay", &"touch_invert_y", false))
	player._touch_aim.select_profile(String(settings.get_value(&"gameplay", &"touch_aim_preset", "balanced")))
	player.touch_aim_profile = player._touch_aim.profile
	player._touch_turn_boost = bool(settings.get_value(&"gameplay", &"touch_turn_boost", true))
	player._touch_aim.turn_boost = player._touch_turn_boost
	player._touch_aim_friction = TouchAimProfile.friction_strength(String(settings.get_value(&"gameplay", &"touch_aim_friction", "standard")))
	player._surface_movement_mode = String(settings.get_value(&"gameplay", &"surface_movement", "full"))
	player._movement_environment_mode = String(settings.get_value(&"gameplay", &"movement_environment", "full"))


static func apply_feel(player: Node, feel_profile: PlayerFeelProfile) -> void:
	if feel_profile == null: return
	player.walk_speed = feel_profile.walk_speed
	player.run_speed = feel_profile.run_speed
	player.ground_acceleration = feel_profile.ground_acceleration
	player.ground_deceleration = feel_profile.ground_deceleration
	player.air_acceleration = feel_profile.air_acceleration
	player.jump_velocity = feel_profile.jump_velocity
	player.mouse_sensitivity = feel_profile.mouse_sensitivity
	player._touch_look_scale = feel_profile.touch_sensitivity_scale
	player.max_look_degrees = feel_profile.max_look_degrees
	player.head_bob_amount = feel_profile.head_bob_amount
	player.head_bob_speed = feel_profile.head_bob_speed
	player.floor_snap_length = feel_profile.floor_snap
	player.floor_constant_speed = feel_profile.constant_slope_speed
