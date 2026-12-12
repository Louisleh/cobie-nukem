extends RefCounted
## Presentation fittings. A gate owns the visibility and transform of every
## part. No duplicate physics, camera, per-frame search, or switch timer.
const Gate := preload("res://assets/models/environment/afterlight_pressure.glb")
const Terminal := preload("res://assets/models/environment/afterlight_contact.glb")
const Notice := preload("res://assets/models/environment/afterlight_notice.glb")
const Park := preload("res://assets/models/environment/afterlight_park.glb")
const Hearing := preload("res://assets/models/environment/afterlight_hearing.glb")


static func fit(parent: Node3D, model: PackedScene, reach := 60.0) -> Node3D:
	var root := model.instantiate() as Node3D
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end = reach
		part.visibility_range_end_margin = 3.0
		var original := part.get_active_material(0) as StandardMaterial3D
		if original != null and not original.emission_enabled:
			var paint := original.duplicate() as StandardMaterial3D
			paint.vertex_color_use_as_albedo = true
			paint.vertex_color_is_srgb = false
			paint.emission_enabled = true
			paint.emission = Color.WHITE
			paint.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			paint.emission_energy_multiplier = 0.30
			part.material_override = paint
		elif original != null and model in [preload("res://assets/models/environment/afterlight_port.glb"), preload("res://assets/models/environment/afterlight_highland.glb")]:
			var lamp := original.duplicate() as StandardMaterial3D
			lamp.emission_energy_multiplier = 0.18
			lamp.albedo_color = lamp.albedo_color.darkened(0.28)
			part.material_override = lamp
	parent.add_child(root)
	return root


static func stop(parent: StaticBody3D) -> void:
	var old := parent.get_child(0) as MeshInstance3D
	var slab := old.mesh as BoxMesh
	var gate := fit(parent, Gate)
	gate.name = "PressureSeal"
	gate.scale = slab.size / Vector3(8,4,0.6)
	old.hide()


static func fixture(parent: Node3D, at: Vector3, size: Vector3, color: Color, lit := false) -> MeshInstance3D:
	var plate := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	plate.mesh = cube
	plate.position = at
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	if lit:
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plate.material_override = paint
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(plate)
	return plate


static func contact(parent: StaticBody3D) -> StandardMaterial3D:
	var terminal := fit(parent, Terminal, 46.0)
	var height := maxf(0.12, parent.position.y - 0.46)
	fixture(terminal, Vector3(0,-0.46-height*0.5,0), Vector3(0.27,height,0.2), Color("415458"))
	fixture(terminal, Vector3(0,0.076-parent.position.y,0), Vector3(0.59,0.15,0.41), Color("bd823e"))
	var lamp := fixture(terminal, Vector3(0,0.445,0), Vector3(0.37,0.065,0.31), Color.WHITE, true)
	lamp.name = "StateLamp"
	return lamp.material_override as StandardMaterial3D


static func trophy(model: Node3D) -> void:
	BlueHourLaurels.decorate(model)


static func park(parent: Node3D) -> void:
	fit(parent, Park, 74.0)
	fit(parent, Hearing, 74.0)
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1, 1]:
		_pool(batch, Vector3(s*10.7, 9.31, -17.05), Vector2(4.2, 2.88), Color("ffdf9c80"))
		_pool(batch, Vector3(s*11.4, 8.03, 12.95), Vector2(3.7, 2.76), Color("ffdf9c80"))
		for z in [-137, -157]:
			for face in [-1, 1]:
				_pool(batch, Vector3(s*14.68, 10.3, z + face*0.27), Vector2(4.8, 3.1), Color("86edff65"))
		for z in [-42, -36, -30, -24]:
			_pool(batch, Vector3(s*2.86, 3.65, z), Vector2(1.62, 1.27), Color("ffa33338"))
	for z in range(-80, -47, 5):
		_pool(batch, Vector3(0, 3.54, z+0.5), Vector2(2.34, 1.21), Color("b6ffde47"))
	for z in [-116, -106, -96, -88]:
		_pool(batch, Vector3(0, 4.48, z), Vector2(4.45, 1.68), Color("befff952"))
	var halos := MeshInstance3D.new()
	halos.name = "LampHaze"
	halos.mesh = batch.commit()
	halos.extra_cull_margin = 5.0
	halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://assets/materials/salmon_creek/practical.gdshader")
	halos.material_override = finish
	parent.add_child(halos)


static func _pool(batch: SurfaceTool, at: Vector3, size: Vector2, tone: Color) -> void:
	for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
		batch.set_color(tone)
		batch.set_uv(corner)
		batch.set_uv2((corner*2.0 - Vector2.ONE) * size)
		batch.add_vertex(at)


static func notice(parent: Node3D, span: Vector2) -> void:
	var surround := fit(parent, Notice, 41.0)
	surround.scale = Vector3(span.x/4.0, span.y/1.8, 1)
	var caption := Label3D.new()
	caption.text = "S A L M O N    C R E E K      /      P A R K S"
	caption.position = Vector3(0,0.643,0.102)
	caption.font_size = 28
	caption.pixel_size = 0.0035
	caption.outline_size = 0
	caption.modulate = Color("ffefb7")
	caption.double_sided = false
	caption.visibility_range_end = 18.0
	surround.add_child(caption)
