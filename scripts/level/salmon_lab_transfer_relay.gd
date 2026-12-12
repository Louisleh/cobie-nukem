extends Node3D
## The lab's visible disconnect. Progression and interaction stay with LevelSwitch.

const OPEN_ANGLE := deg_to_rad(36.0)
const LINKED_COLOR := Color("91e9c3")
const OPEN_COLOR := Color("d9a15f")
const LATCH_SECONDS := 0.28

var _arm: Node3D
var _strip: StandardMaterial3D
var _latched := false


func _ready() -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("263b3f")
	steel.metallic = 0.55
	steel.roughness = 0.48
	# The riser overlaps the terminal backplate and puts the disconnect above
	# the existing incident sign on the center approach.
	_mount_box(self, Vector3(0.88, -0.38, -0.55), Vector3(0.19, 0.92, 0.25), steel)
	_mount_box(self, Vector3(0.88, 0.05, -0.31), Vector3(0.19, 0.15, 0.47), steel)
	_mount_box(self, Vector3(0.44, 0.02, -0.12), Vector3(1.15, 0.4, 0.17), steel)
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = Color("c7ccba")
	enamel.roughness = 0.65
	_mount_box(self, Vector3.ZERO, Vector3(0.22, 0.3, 0.3), enamel)
	_mount_box(self, Vector3(0.88, 0, 0), Vector3(0.22, 0.3, 0.3), enamel)
	_arm = Node3D.new()
	_arm.name = "TransferBridge"
	_arm.position.z = 0.12
	_arm.rotation.z = OPEN_ANGLE
	add_child(_arm)
	_mount_box(_arm, Vector3(0.44, 0, 0), Vector3(0.94, 0.17, 0.15), steel)
	_strip = StandardMaterial3D.new()
	_strip.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_strip.albedo_color = OPEN_COLOR
	_mount_box(_arm, Vector3(0.44, 0, 0.084), Vector3(0.73, 0.08, 0.035), _strip)


func engage() -> void:
	if _latched:
		return
	_latched = true
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null and bool(settings.get_value(&"accessibility", &"reduced_motion", false)):
		_arm.rotation.z = 0.0
		_strip.albedo_color = LINKED_COLOR
		return
	var latch := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	latch.tween_property(_arm, "rotation:z", 0.0, LATCH_SECONDS)
	latch.tween_callback(func() -> void: _strip.albedo_color = LINKED_COLOR)


func _mount_box(parent: Node3D, at: Vector3, size: Vector3, material: StandardMaterial3D) -> void:
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = box
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = 44.0
	instance.visibility_range_end_margin = 3.0
	instance.position = at
	parent.add_child(instance)
