extends RefCounted
## Auxiliary scenery sits alongside the mission builders. Only authored
## graphics may move. The navigation source and all static bodies stay fixed.
const Landmarks := preload("res://scripts/level/bluehour_landmarks.gd")
const Trim := preload("res://scripts/level/afterlight.gd")
const Pines := preload("res://scripts/level/afterlight_forest.gd")
const Port := preload("res://assets/models/environment/afterlight_port.glb")
const Coast := preload("res://assets/models/environment/afterlight_coast.glb")
const Summit := preload("res://assets/models/environment/afterlight_highland.glb")
const Crater := preload("res://assets/models/environment/afterlight_orbit.glb")
const CLAD := [&"AlleyFacade", &"AlleyWindow", &"Awning", &"StreetLamp", &"LifeguardTower",
	&"Surfboard", &"Dock", &"Boat", &"MarinaOffice", &"MarinaOfficeWindow",
	&"PierKiosk", &"PierKioskWindow", &"PlatformControl", &"PlatformWindow",
	&"CraneBoom", &"LanderBody", &"LanderPanel", &"HabitatWindow", &"Airlock"]


static func atmosphere(region: int) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://assets/materials/salmon_creek/travel.gdshader")
	var plate: String = ["burrard", "palmer", "channel"][region]
	paint.set_shader_parameter("mountains",load("res://assets/textures/blue_hour/"+plate+".png"))
	paint.set_shader_parameter("region", region)
	return paint


static func harbour(parent: Node3D, warm: bool) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(520,480)
	var sea := MeshInstance3D.new()
	sea.name = "TidalBasin"
	sea.position = Vector3(0,-0.595,-111)
	sea.mesh = plane
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var water := ShaderMaterial.new()
	water.shader = preload("res://assets/materials/salmon_creek/estuary.gdshader")
	water.set_shader_parameter("waves", preload("res://assets/textures/materials/afterlight/culvert_surface.png"))
	water.set_shader_parameter("coast", 1.0 if warm else 0.0)
	var preferences := parent.get_node_or_null("/root/SettingsManager")
	if preferences != null:
		water.set_shader_parameter("speed", 0.0 if preferences.get_value(&"accessibility", &"reduced_motion", false) else 1.0)
		var follow := func(section: StringName, key: StringName, value: Variant) -> void:
			if section == &"accessibility" and key == &"reduced_motion":
				water.set_shader_parameter("speed", 0.0 if bool(value) else 1.0)
		preferences.setting_changed.connect(follow)
		sea.tree_exiting.connect(func() -> void:
			if is_instance_valid(preferences) and preferences.setting_changed.is_connected(follow):
				preferences.setting_changed.disconnect(follow)
		, CONNECT_ONE_SHOT)
	sea.material_override = water
	parent.add_child(sea)
	var district := Trim.fit(parent, Coast if warm else Port, 275.0)
	if warm:
		var midway := Trim.fit(district, preload("res://assets/models/environment/afterlight_midway.glb"), 64.)
		midway.name = "BoardwalkArcade"
	preload("res://scripts/level/blue_hour_shopfronts.gd").install(parent,district,warm)
	Landmarks.install(parent, Landmarks.PIER if warm else Landmarks.VANCOUVER)


static func lodge(parent: Node3D) -> void:
	var range_root := Trim.fit(parent, Summit, 350.0)
	range_root.name = "PersistentMountHood"
	for side in [-1.0,1.0]:
		Pines.plant(parent, [
			[Vector3(15.5*side,0,14),Vector3(0,0,-4.4),16,7.5,14.5],
			[Vector3(19.6*side,0,-56),Vector3(0,0,-4.0),21,9,16],
			[Vector3(22.8*side,0,-134),Vector3(0,0,-4.8),12,8,15.0],
			[Vector3(24*side,0,16),Vector3(0,0,-5.8),35,11,19],
		],true)
	Landmarks.install(parent, Landmarks.HOOD)


static func biome(parent: Node3D, kit: Node, on_moon: bool) -> void:
	if on_moon:
		Landmarks.install(parent, Landmarks.MOON)
		Trim.fit(parent, Crater, 232.0)
		Trim.fit(parent, preload("res://assets/models/environment/afterlight_bulkhead.glb"), 88.0)
	else:
		harbour(parent,true)
		Trim.fit(parent, preload("res://assets/models/environment/afterlight_oceanfront.glb"), 161.0)
	# The original two kits recorded placements as game coordinates inside
	# Blender. Resolve the exporters' (x,z,-y) permutation once. The cylinder
	# axes were already vertical. Bevelled prisms need the same axis repair.
	for obj: MeshInstance3D in kit.find_children("*", "MeshInstance3D", true, false):
		var tag := String(obj.name).get_slice("__",1)
		if tag.is_empty():
			continue
		var role := StringName(tag.get_slice("_",0))
		var p := obj.position
		p = Vector3(p.x,-p.z,p.y)
		if role in CLAD:
			obj.rotate_x(PI*0.5)
		if role in [&"LandingRing", &"BossCraterRim"]:
			obj.rotation = Vector3.ZERO
		if role in [&"HabitatModule", &"HabitatWindow"]:
			if absf(p.x)<1.0:
				p.y += 6.95
			else:
				p.x = signf(p.x)*11.36
		if role in [&"CraterRock", &"CoreSpire", &"CoreLamp"]:
			p.x = signf(p.x + 0.04)*maxf(absf(p.x),10.4)
		if role in [&"RelayMast",&"RelayHalo"]:
			p.x = 9.15
		if role in [&"PierKiosk", &"PierKioskWindow"]:
			p.x -= 4.2
		if role in [&"Boat",&"Mast",&"Dock"]:
			p.x += 9.1*signf(p.x)
		if role in [&"MarinaOffice",&"MarinaOfficeWindow",&"PlatformWindow",&"PlatformControl"]:
			p.x -= 3.4
		if role in [&"LanderBody", &"LanderPanel",&"LanderLeg"]:
			p.x -= 1.5
		if role in [&"LandingPad", &"Earth", &"Palm", &"Dish", &"DishMast", &"ArrayPanel", &"SunsetLandmark",
				&"VenturaPierDeck",&"PacificHorizon",&"OffshoreDeck",&"PierRail"]:
			# Existing sky, rigged dishes, deck, sea and balustrade own these.
			obj.hide()
		obj.position = p
		obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		obj.visibility_range_end = 84
		obj.visibility_range_end_margin = 4
		if obj.material_override is StandardMaterial3D:
			var finish := obj.material_override.duplicate() as StandardMaterial3D
			finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			finish.uv1_world_triplanar = true
			finish.uv1_triplanar = true
			finish.uv1_scale = Vector3.ONE * 0.37
			finish.metallic = 0.25 if on_moon else 0.11
			if "Window" in tag or "Beacon" in tag or "Lamp" in tag:
				finish.emission_enabled = true
				finish.emission = Color("e68a42") if "Window" in tag else Color("6cbfe1")
				finish.emission_energy_multiplier = 0.65
			obj.material_override = finish

	if not on_moon:
		preload("res://scripts/level/blue_hour_shopfronts.gd").kiosks(kit)


static func deck(family: String, bounce: Color, metal: float) -> ShaderMaterial:
	var coat := ShaderMaterial.new()
	coat.shader = preload("res://assets/materials/salmon_creek/afterlight.gdshader")
	var path := "res://assets/textures/materials/afterlight/" + family
	coat.set_shader_parameter("paint", load(path + ".png"))
	coat.set_shader_parameter("relief", load(path + "_surface.png"))
	coat.set_shader_parameter("tiling", 0.18)
	coat.set_shader_parameter("metal", metal)
	coat.set_shader_parameter("bounce", bounce)
	coat.set_shader_parameter("width", 12.0)
	coat.set_shader_parameter("level", 0.64)
	coat.set_shader_parameter("section", 3.0 if family != "parquet" else 2.0)
	coat.set_shader_parameter("lamp_length", 1.55)
	coat.set_shader_parameter("spacing", 8.0)
	return coat


static func furniture(item: StaticBody3D, role: String, size: Vector3) -> void:
	match role:
		"SeawallBench", "CargoMachine", "GlassCanopyPost", "GlassCanopy", "PierBollard", "TowmasterDepartureControl":
			_public_works(item, role)
			if role == "GlassCanopy":
				return # Keep the transparent glazing between the new beams.
		"DeliveryScooter":
			Trim.fit(item, preload("res://assets/models/environment/afterlight_cycle.glb")).position.y = -0.55
		"ComplianceCrate":
			Trim.fit(item, preload("res://assets/models/environment/afterlight_parcel.glb")).scale = size
		_:
			return
	item.get_child(0).hide()


static func _public_works(item: StaticBody3D, role: String) -> void:
	var family := preload("res://assets/models/environment/blue_hour_quay.glb").instantiate()
	var fitting := family.get_node(NodePath(role + "Enamel")) as MeshInstance3D
	family.remove_child(fitting)
	family.free()
	fitting.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fitting.visibility_range_end = 72.0
	fitting.visibility_range_end_margin = 4.0
	var coat := preload("res://scripts/level/blue_hour_shopfronts.gd").paint(false)
	fitting.material_override = coat
	item.add_child(fitting)
