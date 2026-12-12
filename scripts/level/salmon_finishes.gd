extends RefCounted
## Materials belong to this level instance. Adjacent surfaces share each finish.
const WetField := preload("res://assets/materials/salmon_creek/field_rain.tres")
const UtilityConcreteTexture = preload("res://assets/textures/salmon_creek/utility_concrete.png")
const LabPanelTexture = preload("res://assets/textures/salmon_creek/lab_panels.png")
const ArenaPlatingTexture = preload("res://assets/textures/salmon_creek/arena_plating.png")
const GALLERY := [
	preload("res://assets/textures/blue_hour/lockers_probe.webp"), null,
	preload("res://assets/textures/blue_hour/registry_probe.webp"),
	preload("res://assets/textures/blue_hour/court_probe.webp")
]
const ROOM_DEPTHS := [Vector2(-32,12.6), Vector2(-64,19.5), Vector2(-103,19.3), Vector2(-147,19.5)]
var _surface_materials: Dictionary = {}
const Finish := preload("res://assets/materials/salmon_creek/afterlight.gdshader")
# Decorative finish only. Preserve the collider, slopes and sound response.
const ROOMS := [
	[7.5, "ffc580", 6.0, 0.0, 1.15, 4.0],
	[5.0, "8bd6e7", 5.0, 0.50, 1.05, 3.62],
	[12.0, "9defee", 10.0, 4.0, 2.85, 4.58],
	[18.0, "ffb35e", 12.0, -4.0, 1.6, 8.0],
]


func architecture(label: String, at: Vector3, kind: StringName, color: Color) -> Material:
	if kind == &"soil":
		return WetField
	if at.z > -18.1 and label != "Boundary":
		return coat(kind, color)
	var index := 0 if at.z > -45 else (1 if at.z > -84 else (2 if at.z > -122 else 3))
	var wall := label.contains("Boundary") or label.contains("Guard") or label.ends_with("Roof") or label.ends_with("Ceiling")
	var data: Array = ROOMS[index]
	var family: String = ["parquet", "culvert", "vitreous", "casework"][index]
	if wall or label == "ArenaCover":
		family = "casework" if index >= 2 else "dugout"
	var key := "grain_%s_%d_%s" % [family, index, wall]
	if _surface_materials.has(key):
		return _surface_materials[key]
	var surface := ShaderMaterial.new()
	surface.shader = Finish
	if GALLERY[index] != null:
		surface.set_shader_parameter("gallery",GALLERY[index])
		surface.set_shader_parameter("centre",Vector3(0,0.19,ROOM_DEPTHS[index].x))
		surface.set_shader_parameter("half_extent",Vector3(data[0], 75.0 if index == 3 else data[5],ROOM_DEPTHS[index].y))
	var path := "res://assets/textures/materials/afterlight/" + family
	surface.set_shader_parameter("paint", load(path + ".png"))
	surface.set_shader_parameter("relief", load(path + "_surface.png"))
	surface.set_shader_parameter("width", data[0])
	surface.set_shader_parameter("bounce", Color(data[1]))
	surface.set_shader_parameter("spacing", data[2])
	surface.set_shader_parameter("offset", data[3])
	surface.set_shader_parameter("lamp_length", data[4])
	surface.set_shader_parameter("deck_height", data[5])
	surface.set_shader_parameter("section", float(index + 1))
	surface.set_shader_parameter("level", 0.80 if wall else [0.74, 0.78, 0.57, 0.65][index])
	surface.set_shader_parameter("metal", [0.055, 0.28, 0.26, 0.48][index])
	_surface_materials[key] = surface
	return surface


func coat(surface_type: StringName, color: Color) -> StandardMaterial3D:
	var texture: Texture2D
	match surface_type:
		&"tunnel", &"concrete": texture = UtilityConcreteTexture
		&"lab": texture = LabPanelTexture
		&"arena": texture = ArenaPlatingTexture
		_: texture = null
	var key := "%s:%s" % [surface_type, color.to_html()]
	if _surface_materials.has(key):
		return _surface_materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	if texture != null:
		material.albedo_texture = texture
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		material.texture_repeat = true
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3(0.22, 0.22, 0.22)
	if surface_type in [&"lab", &"arena"]:
		material.metallic = 0.42
		material.roughness = 0.48
	_surface_materials[key] = material
	return material
