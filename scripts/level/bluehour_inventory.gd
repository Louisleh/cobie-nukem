extends RefCounted
## Municipal inventory. A single mesh on the interaction follows the host's
## visibility and transform. There are no timers, areas or gameplay events.

const Kind := WorldInteractionDefinition.Kind
const STOCK := preload("res://assets/models/environment/bluehour_inventory.glb")
# These two authored envelopes meet the front of a machine and a crate.
# Their rear halves fit inside those housings.
const RECESSED := [
	&"placement_terminal_explosive_rigged_cargo_01",
	&"walker_arena_explosive_carton_1",
]
const SECRETS := {
	&"secret_downtown_alley": &"Bell",
	&"secret_ruse_block": &"Roost",
	&"secret_waterfront_seawall": &"Return",
	&"secret_terminal_service": &"Gauge",
}

static var _models: Dictionary[StringName, Mesh] = {}
static var _finish: ShaderMaterial


static func fit(
		parent: Node3D, definition: WorldInteractionDefinition, casing: MeshInstance3D = null
) -> bool:
	var model: StringName
	match definition.kind:
		Kind.EXPLOSIVE_PROP:
			model = &"Dispenser" if definition.id in RECESSED else &"Pop"
		Kind.SECRET_TRIGGER:
			# The placement ID changes when loading from a catalog. The
			# secret ID is the stable part of the authoring contract.
			model = SECRETS.get(definition.secret_id, &"Hatch")
		Kind.HAZARD_ZONE:
			model = &"Slick"
		_:
			return false
	if _models.is_empty():
		_load_stock()
	var preferences := parent.get_node_or_null("/root/SettingsManager")
	if preferences != null and not preferences.setting_changed.is_connected(_setting):
		_setting(&"accessibility", &"reduced_motion", preferences.get_value(&"accessibility", &"reduced_motion", false))
		preferences.setting_changed.connect(_setting)
	if casing == null:
		casing = MeshInstance3D.new()
		casing.name = &"BlueHourInventory"
		casing.scale = definition.visual_size
		parent.add_child(casing)
	casing.mesh = _models[model]
	casing.material_override = _finish
	casing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	casing.visibility_range_end = 55.0
	casing.visibility_range_end_margin = 4.0
	return true


static func _load_stock() -> void:
	var shelf := STOCK.instantiate()
	for item: MeshInstance3D in shelf.find_children("*", "MeshInstance3D", true, false):
		_models[item.name] = item.mesh
	shelf.free()
	_finish = ShaderMaterial.new()
	_finish.shader = preload("res://assets/materials/salmon_creek/bluehour_inventory.gdshader")
	_finish.set_shader_parameter(&"labels", preload("res://assets/textures/bluehour_venue/bluehour_inventory.png"))
	_finish.set_shader_parameter(&"relief", preload("res://assets/textures/bluehour_venue/bluehour_relief.png"))


static func _setting(section: StringName, key: StringName, value: Variant) -> void:
	if section == &"accessibility" and key == &"reduced_motion":
		_finish.set_shader_parameter(&"still", bool(value))
