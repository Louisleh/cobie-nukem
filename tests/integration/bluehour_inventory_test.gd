extends SceneTree
## Stock silhouettes use the collider's local cube at all placement scales.

const Kind := WorldInteractionDefinition.Kind
var failures: Array[String] = []
var meshes := {}
var finish: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)


func _run() -> void:
	var prefs := root.get_node("SettingsManager")
	var old: bool = prefs.get_value(&"accessibility", &"reduced_motion", false)
	prefs.set_value(&"accessibility", &"reduced_motion", true, false)
	for catalog: InteractionCatalog in [
		preload("res://resources/interactions/salmon_creek_interactions.tres"),
		preload("res://resources/interactions/vancouver_waterfront_interactions.tres"),
	]:
		var manifest := ContentManifest.new()
		manifest.level_id = catalog.level_id
		manifest.interaction_catalog = catalog
		var host := Node3D.new()
		var registry := MissionInteractionRuntime.new()
		root.add_child(host)
		host.add_child(registry)
		_check(registry.configure(manifest, host), "Catalog failed")
		for item in registry.interaction_nodes():
			if item.definition.kind in [Kind.SECRET_TRIGGER, Kind.EXPLOSIVE_PROP]:
				_inspect(item)
				_check(item.get_interaction_label() == item.definition.prompt, "Prompt changed")
		host.free()
	# No current catalog places this fallback.
	var drain := WorldInteraction.new()
	drain.definition = WorldInteractionDefinition.new()
	drain.definition.kind = Kind.HAZARD_ZONE
	root.add_child(drain)
	_inspect(drain)
	_check(drain.get_interaction_label().is_empty(), "Hazard prompt")
	drain.free()
	_check(meshes.size() == 8, "Expected eight shared meshes")
	if finish != null:
		_check(finish.get_shader_parameter(&"still") == true, "Initial motion preference")
		prefs.set_value(&"accessibility", &"reduced_motion", false, false)
		_check(finish.get_shader_parameter(&"still") == false, "Live motion preference")
	prefs.set_value(&"accessibility", &"reduced_motion", old, false)
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("PASS Blue Hour inventory | eight animated shells")
	quit(0 if failures.is_empty() else 1)


func _inspect(item: WorldInteraction) -> void:
	var children := item.find_children("*", "MeshInstance3D", false, false)
	_check(children.size() == 1, "One mesh per item")
	if children.size() != 1:
		return
	var skin := children[0] as MeshInstance3D
	var box := item._root_collision_shape().shape as BoxShape3D
	var bounds := skin.transform * skin.get_aabb()
	_check(bounds.size.is_equal_approx(box.size) and bounds.get_center().is_zero_approx(), item.name)
	_check(skin.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Added shadow")
	_check(skin.mesh.get_surface_count() == 1, "Extra draw")
	_check(skin.mesh.surface_get_array_index_len(0) <= 7200, "Oversize shell")
	if finish == null:
		finish = skin.material_override as ShaderMaterial
	_check(finish != null and skin.material_override == finish, "Expected shared paint")
	meshes[skin.mesh] = true
