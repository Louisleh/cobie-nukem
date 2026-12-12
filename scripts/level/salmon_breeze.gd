extends Node3D
## Rain-soaked grass and scattered windfalls. One tile of bent opaque blades,
## repeated across an eleven by eleven tile window centred on the player.
const GRASS := preload("res://assets/materials/salmon_creek/marsh.gdshader")
const RELIEF := preload("res://assets/textures/materials/afterlight/pitch_surface.png")
var _meadow: MultiMeshInstance3D
var _cut := ShaderMaterial.new()
var _mirrors: Array[ShaderMaterial] = []


func install(park: Node3D) -> void:
	name = "SalmonBreeze"
	park.add_child(self)
	_meadow = MultiMeshInstance3D.new()
	_meadow.name = "Fescue"
	add_child(_meadow)
	var seedling := RandomNumberGenerator.new()
	seedling.seed = 652004
	var grid := MultiMesh.new()
	grid.transform_format = MultiMesh.TRANSFORM_3D
	grid.mesh = _tile(seedling)
	grid.instance_count = 121
	for z in range(-5,6):
		for x in range(-5,6):
			var shift := Vector3(2*x+1,0,2*z+1)
			var turn := Basis(Vector3.UP, seedling.randi_range(0,3)*PI*0.5)
			grid.set_instance_transform((z+5)*11+x+5,Transform3D(turn,shift))
	_cut.shader = GRASS
	_cut.set_shader_parameter("relief",RELIEF)
	_meadow.multimesh = grid
	_meadow.material_override = _cut
	_meadow.custom_aabb = AABB(Vector3(-13,-0.05,-18),Vector3(26,0.38,36))
	_meadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ground := park.get_parent()
	for plate: CSGBox3D in ground.find_children("*","CSGBox3D",false,false):
		if plate.name in [&"WetSportsField",&"ArenaFloor"] and plate.material is ShaderMaterial:
			if plate.name == &"WetSportsField":
				plate.material = plate.material.duplicate()
			_mirrors.append(plate.material)
	if is_node_ready():
		_bind_settings()


func _ready() -> void:
	if _meadow != null:
		_bind_settings()


func _bind_settings() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null and not settings.setting_changed.is_connected(_preference):
		settings.setting_changed.connect(_preference)
		_preference(&"accessibility",&"reduced_motion",settings.get_value(&"accessibility",&"reduced_motion",false))


func _preference(section: StringName, option: StringName, value: Variant) -> void:
	if section == &"accessibility" and option == &"reduced_motion":
		_cut.set_shader_parameter("wind",0.0 if value else 1.0)
		for mat in _mirrors:
			mat.set_shader_parameter("still_water",1.0 if value else 0.0)


static func _tile(rng: RandomNumberGenerator) -> ArrayMesh:
	var blades := SurfaceTool.new()
	blades.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in 102:
		var clump := Vector3(rng.randf_range(-0.98,0.98),0,rng.randf_range(-0.98,0.98))
		var breadth := rng.randf_range(0.006,0.018)
		var length := rng.randf_range(0.06,0.172)
		for j in 3:
			var theta := TAU*j/3.0 + rng.randf_range(-0.75,0.75)
			var span := Vector3(cos(theta),0,sin(theta))*breadth
			var base := clump + Vector3(rng.randf_range(-0.03,0.03),0,rng.randf_range(-0.03,0.03))
			var tip := base + Vector3(-sin(theta),0,cos(theta))*length*0.54
			tip.y = length*rng.randf_range(0.63,1.35)
			blades.set_color(Color(rng.randf(),rng.randf(),rng.randf()))
			blades.set_uv(Vector2.ZERO)
			blades.add_vertex(base-span)
			blades.add_vertex(base+span)
			blades.set_uv(Vector2.ONE)
			blades.add_vertex(tip)
	return blades.commit()
