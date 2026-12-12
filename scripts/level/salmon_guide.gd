extends Node
## Short, local directions for the path to the hearing. The objective tracker
## still owns progression, persistence and every boss objective.
var _zone: StringName
var _hud: GameHUD
var _player: CobiePlayer
var _power: LevelSwitch
var _lab_gate: LevelDoor
var _grabbed := false
var _released := false
var _finished := false


func follow(level: Node, kit: SalmonCreekWorldBuilder, player: CobiePlayer, hud: GameHUD) -> void:
	name = "SalmonGuide"
	level.add_child(self)
	_hud = hud
	_player = player
	_power = kit._shed_switch
	_lab_gate = kit.interactables.get_node("LabGate")
	_grabbed = kit.lab_checkpoint.used
	level.zone_entered.connect(_room)
	level.objective_changed.connect(_next)
	kit.facility_sound.connect(_cue)
	_power.activated.connect(_power_on)
	_lab_gate.opened.connect(_open)
	_player.access_item_changed.connect(_access)


func _next(instruction: String) -> void:
	if instruction == "DEFEAT THE ANIMAL CONTROL WALKER" or instruction == "RECOVER THE GOLDEN TENNIS BALL":
		_released = true
		return
	_refresh()


func _cue(id: StringName, _at: Vector3) -> void:
	if id == &"salmon_ball_grab":
		_grabbed = true
		_refresh()


func _room(id: StringName, _title: String) -> void:
	_zone = id
	_refresh()


func _power_on(_id: StringName, _actor: Node) -> void:
	_refresh()


func _open(_door: LevelDoor, _actor: Node) -> void:
	_refresh()


func _access(_label: String) -> void:
	_refresh()


func _refresh() -> void:
	if _finished or _released or _hud == null:
		return
	match _zone:
		&"forbidden_field":
			_hud.show_objective("CHASE THE DRONE TO THE SHED" if _grabbed else "FETCH YOUR GOLDEN BALL")
		&"equipment_shed":
			_hud.show_objective("ENTER THE TUNNELS" if _power.is_active else "POWER SWITCH AT BACK LEFT")
		&"maintenance_tunnels":
			if _lab_gate.is_open:
				_hud.show_objective("ENTER THE LAB")
			elif _player.is_in_group(&"has_access_collar"):
				_hud.show_objective("USE THE COLLAR AT THE LAB GATE")
			else:
				_hud.show_objective("FIND THE ACCESS COLLAR")
		&"compliance_lab", &"secret_dog_park":
			_hud.show_objective("OVERRIDE AT THE FAR RIGHT")


func celebrate() -> void:
	_finished = true
	# Retain the last line, removing interaction prompts and the visual crosshair
	# while the player and the world continue to respond.
	for item in _hud.get_node("Root").get_children():
		if item is Control and item.name != &"NotificationLabel":
			item.hide()
	var bar := _hud.notification_label
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.offset_top = -51
	bar.offset_bottom = -10
	bar.offset_left = 24
	bar.offset_right = -24
	bar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_theme_font_size_override("font_size",15)
