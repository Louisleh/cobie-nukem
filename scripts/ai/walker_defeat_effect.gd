extends RefCounted

## Bounded, deterministic Walker finale spectacle. The complete effect is one
## quality-budget entry and owns its lights, fragments, shockwaves, and cleanup.

const FRAGMENT_COUNT := 16
const REDUCED_FRAGMENT_COUNT := 8
const EFFECT_LIFETIME := 1.65


static func spawn(walker: Node3D) -> Node3D:
	if walker == null or not is_instance_valid(walker) or walker.get_tree() == null:
		return null
	var parent := walker.get_tree().current_scene
	if parent == null:
		parent = walker.get_tree().root
	var effect := Node3D.new()
	effect.name = "WalkerDefeatExplosion"
	effect.add_to_group(&"temporary_combat_effects")
	parent.add_child(effect)
	effect.global_position = walker.get_auto_aim_position()
	var quality := walker.get_node_or_null("/root/QualityManager")
	if quality != null:
		quality.claim_temporary_effect(effect)
	var reduced_flashes := _reduced_flashes(walker)
	_build_core(effect, reduced_flashes)
	var floor_offset := walker.global_position.y - effect.global_position.y + 0.05
	_build_shockwaves(effect, floor_offset, reduced_flashes)
	_build_fragments(effect, floor_offset, reduced_flashes)
	var cleanup := Timer.new()
	cleanup.name = "WalkerExplosionCleanup"
	cleanup.one_shot = true
	cleanup.wait_time = EFFECT_LIFETIME
	cleanup.timeout.connect(effect.queue_free)
	effect.add_child(cleanup)
	cleanup.start()
	return effect


static func _build_core(effect: Node3D, reduced_flashes: bool) -> void:
	var core := _burst(reduced_flashes)
	effect.add_child(core)
	var core_tween := core.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	core_tween.tween_property(core, "scale", Vector3.ONE * (1.2 if reduced_flashes else 2.0), 0.23)
	core_tween.set_ease(Tween.EASE_IN)
	core_tween.tween_property(core, "scale", Vector3.ZERO, 0.38)
	if not reduced_flashes:
		var light := OmniLight3D.new()
		light.name = "ExplosionKeyLight"
		light.light_color = Color("ff8a2d")
		light.light_energy = 2.0
		light.omni_range = 8.0
		light.shadow_enabled = false
		effect.add_child(light)
		var light_tween := light.create_tween()
		light_tween.tween_property(light, "light_energy", 0.0, 0.62)


static func _build_shockwaves(effect: Node3D, floor_offset: float, reduced_flashes: bool) -> void:
	var ring_count := 1 if reduced_flashes else 2
	for index in ring_count:
		var ring := MeshInstance3D.new()
		ring.name = "Shockwave%02d" % index
		var torus := TorusMesh.new()
		torus.inner_radius = 0.97
		torus.outer_radius = 1.0
		torus.rings = 32
		torus.ring_segments = 6
		ring.mesh = torus
		var material := _emissive_material(Color("ff9f35"), 0.0 if reduced_flashes else 0.5, 0.40)
		ring.material_override = material
		ring.position.y = floor_offset
		ring.scale = Vector3.ZERO
		effect.add_child(ring)
		var tween := ring.create_tween()
		tween.tween_interval(0.10 + index * 0.14)
		tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(ring, "scale", Vector3(7.0 + index * 2.2, 1.0, 7.0 + index * 2.2), 0.46)
		tween.parallel().tween_property(material, "albedo_color:a", 0.0, 0.46)


static func _build_fragments(effect: Node3D, floor_offset: float, reduced_flashes: bool) -> void:
	var count := REDUCED_FRAGMENT_COUNT if reduced_flashes else FRAGMENT_COUNT
	var sample := _ticket()
	var paper := sample.mesh
	var print_ink := sample.material_override
	sample.free()
	for index in count:
		var fragment := MeshInstance3D.new()
		fragment.name = "Fragment%02d" % index
		fragment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fragment.mesh = paper
		fragment.material_override = print_ink
		fragment.scale = Vector3.ONE * (0.78 + float(index % 5) * 0.15)
		effect.add_child(fragment)
		var angle := TAU * float(index) / float(count)
		var ring := 2.4 + float(index % 4) * 0.8
		var peak := Vector3(cos(angle) * ring * 0.36, 0.35 + float(index % 7) * 0.18, sin(angle) * ring * 0.36)
		var landing := Vector3(cos(angle) * ring, floor_offset, sin(angle) * ring)
		var duration := 0.72 + float(index % 5) * 0.07
		var tween := fragment.create_tween().set_trans(Tween.TRANS_QUAD)
		tween.tween_property(fragment, "position", peak, duration * 0.34).set_ease(Tween.EASE_OUT)
		tween.tween_property(fragment, "position", landing, duration * 0.66).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(fragment, "rotation", Vector3(angle * 1.7, angle * 2.3, angle), duration * 0.66)
		tween.tween_property(fragment, "scale", Vector3.ZERO, 0.22)


static func _emissive_material(color: Color, energy: float, alpha: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color.r, color.g, color.b, alpha)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


static func _reduced_flashes(owner: Node) -> bool:
	var settings := owner.get_node_or_null("/root/SettingsManager")
	return settings != null and bool(settings.get_value(&"video", &"reduced_flashes", false))


# Compile the two first-use material variants in the title's covered frame.
# Reuse the same meshes and material factories without lights, animation,
# particle allocation, combat registration or an active effect.
static func warm_materials(parent: Node3D) -> void:
	var ticket := _ticket()
	ticket.position = Vector3(-1.55, -0.42, 0.55)
	parent.add_child(ticket)
	var core := _burst(false)
	core.position = Vector3(-0.95, 0.29, 0.30)
	core.scale = Vector3.ONE * 0.43
	parent.add_child(core)


static func _burst(reduced_flashes: bool) -> MeshInstance3D:
	var core := MeshInstance3D.new()
	core.name = "CoreBurst"
	var sphere := SphereMesh.new()
	sphere.radius = 0.7
	sphere.height = 1.4
	core.mesh = sphere
	core.material_override = _emissive_material(Color("ffb458"), 0.0 if reduced_flashes else 0.8, 0.16 if reduced_flashes else 0.36)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return core


static func _ticket() -> MeshInstance3D:
	var slip := preload("res://assets/models/environment/afterlight_docket.glb").instantiate()
	var docket := slip.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var print_ink := docket.get_active_material(0).duplicate() as StandardMaterial3D
	print_ink.vertex_color_use_as_albedo = true
	print_ink.vertex_color_is_srgb = false
	print_ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	print_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	docket.material_override = print_ink
	docket.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	docket.get_parent().remove_child(docket)
	slip.free()
	return docket
