extends RefCounted
## Terrain recipes use metre coordinates so adjoining floor pieces share the
## same stone, snow, water and markings regardless of the length of a box.
const BIOMES := [&"regolith", &"crater_basalt", &"packed_snow", &"powder", &"ice",
		&"asphalt", &"wet_sand", &"promenade_concrete"]
const ROOMS := ["downtown","slice","seawall","terminal","harbour"]
const CENTRES := [-3.,-36.,-73.,-111.,-153.]
const EXTENTS := [Vector3(5.21,10,17), Vector3(7.33,8,16), Vector3(15.81,13,21),
		Vector3(11.5,11,17), Vector3(17.9,17,25)]
const GRAIN := preload("res://assets/textures/blue_hour/aggregate.png")


static func terrain(family: StringName, cache: Dictionary) -> Material:
	var key := "terrain_" + String(family)
	if not cache.has(key):
		var coat := ShaderMaterial.new()
		coat.shader = preload("res://assets/materials/salmon_creek/terrain.gdshader")
		coat.set_shader_parameter("grain", GRAIN)
		coat.set_shader_parameter("family", BIOMES.find(family))
		cache[key] = coat
	return cache[key]


static func avenue(site_z: float, cache: Dictionary, owner: Node) -> Material:
	var site := 0
	for i in range(1,5):
		if absf(site_z-CENTRES[i]) < absf(site_z-CENTRES[site]):
			site = i
	if cache.has(site):
		return cache[site]
	var coat := ShaderMaterial.new()
	coat.shader = preload("res://assets/materials/salmon_creek/avenue.gdshader")
	coat.set_shader_parameter("site",site)
	coat.set_shader_parameter("grain",GRAIN)
	var stem := "vitreous" if site <= 2 else "culvert"
	var atlas := "res://assets/textures/materials/afterlight/" + stem
	coat.set_shader_parameter("pavers",load(atlas+".png"))
	coat.set_shader_parameter("detail",load(atlas+"_surface.png"))
	var probe := "res://assets/textures/blue_hour/%s_probe.webp" % ROOMS[site]
	if ResourceLoader.exists(probe):
		coat.set_shader_parameter("gallery",load(probe))
	coat.set_shader_parameter("centre",Vector3(0.,.19,CENTRES[site]))
	coat.set_shader_parameter("half_extent",EXTENTS[site])
	var prefs := owner.get_node_or_null("/root/SettingsManager")
	if prefs != null:
		var respond := func(section: StringName, setting: StringName, value: Variant) -> void:
			if section == &"accessibility" and setting == &"reduced_motion":
				coat.set_shader_parameter("still_water",1.0 if bool(value) else 0.0)
		prefs.setting_changed.connect(respond)
		respond.call(&"accessibility",&"reduced_motion",prefs.get_value(&"accessibility",&"reduced_motion",false))
		owner.tree_exiting.connect(func() -> void:
			if is_instance_valid(prefs) and prefs.setting_changed.is_connected(respond):
				prefs.setting_changed.disconnect(respond)
		,CONNECT_ONE_SHOT)
	cache[site] = coat
	return coat


const SURFACE_MATERIALS := {
	&"asphalt": preload("res://assets/materials/rain_city/wet_asphalt.tres"),
	&"concrete": preload("res://assets/materials/rain_city/seawall_concrete.tres"),
	&"metal": preload("res://assets/materials/rain_city/terminal_floor.tres"),
	&"steel": preload("res://assets/materials/rain_city/harbour_steel.tres"),
}

static func light_floor(surface_id: StringName, cache: Dictionary) -> StandardMaterial3D:
	if cache.has(surface_id):
		return cache[surface_id] as StandardMaterial3D
	var source := SURFACE_MATERIALS.get(surface_id) as StandardMaterial3D
	if source == null:
		return null
	var lightweight := source.duplicate() as StandardMaterial3D
	# Large route floors keep the distinctive albedo but avoid three extra texture
	# samples over most of the screen. Full normal/ORM families remain on the
	# authored presentation batches where they materially affect the silhouette.
	lightweight.normal_enabled = false
	lightweight.ao_enabled = false
	lightweight.orm_texture = null
	lightweight.metallic = 0.0
	lightweight.uv1_triplanar = true
	lightweight.uv1_world_triplanar = true
	lightweight.uv1_scale = Vector3.ONE * 0.238
	lightweight.albedo_color = Color("8595a2")
	# Rain City keeps a single filtered color texture per route floor.
	if surface_id in [&"steel", &"metal", &"concrete"]:
		lightweight.albedo_texture = preload("res://assets/textures/materials/afterlight/vitreous.png") if surface_id == &"concrete" else preload("res://assets/textures/materials/afterlight/culvert.png")
		lightweight.albedo_color = Color("b5ceda")
		lightweight.roughness = 0.54
		lightweight.uv1_scale = Vector3.ONE * 0.18
	lightweight.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	cache[surface_id] = lightweight
	return lightweight

static func bind(plate: MeshInstance3D, site_z: float, surface: StringName, cache: Dictionary, builder: Node) -> void:
	var manager := builder.get_node_or_null("/root/QualityManager")
	var apply := func(profile: QualityProfile) -> void:
		if profile != null and profile.id == &"web":
			plate.material_override = light_floor(surface,cache)
		else:
			plate.material_override = avenue(site_z,cache,builder)
	if manager == null:
		apply.call(null)
		return
	apply.call(manager.current)
	manager.profile_changed.connect(apply)
	plate.tree_exiting.connect(func() -> void:
		if is_instance_valid(manager) and manager.profile_changed.is_connected(apply):
			manager.profile_changed.disconnect(apply)
	,CONNECT_ONE_SHOT)
