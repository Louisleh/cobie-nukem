extends RefCounted
## Sparse little groves in real world coordinates. Each group shares one
## crossed-card surface. It receives fog but never casts a flat shadow.
const Canopy := preload("res://assets/materials/salmon_creek/evergreen.gdshader")
const Needles := preload("res://assets/textures/materials/afterlight/douglas.png")


static func plant(parent: Node3D, rows: Array, snowy := false) -> void:
	var crowns := SurfaceTool.new()
	crowns.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 784256
	for row: Array in rows:
		var base: Vector3 = row[0]
		var direction: Vector3 = row[1]
		for i in int(row[2]):
			var center := base + direction * i + Vector3(rng.randf_range(-1.8,1.8), -0.18, rng.randf_range(-1.6,1.6))
			var tall := rng.randf_range(float(row[3]),float(row[4]))
			var span := tall * rng.randf_range(0.37,0.71)
			var angle := rng.randf_range(-0.73,0.73)
			var color := Color(rng.randf_range(0.2,1.0), 0.0, rng.randf(), 1)
			for layer in 2:
				var arm := Vector3.RIGHT.rotated(Vector3.UP, angle + layer * PI / 2.0)
				var tile := (i + layer) % 2
				for q: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
					crowns.set_color(color)
					crowns.set_uv(Vector2((tile + 0.005 + q.x * 0.99) * 0.5, q.y))
					crowns.add_vertex(center + Vector3.UP * (1.0-q.y)*tall + arm * (q.x-0.5)*span)
	var finish := ShaderMaterial.new()
	finish.shader = Canopy
	finish.set_shader_parameter("needles", Needles)
	finish.set_shader_parameter("snow_line", 0.92 if snowy else 0.0)
	var grove := MeshInstance3D.new()
	grove.name = "DouglasGrove"
	grove.mesh = crowns.commit()
	grove.material_override = finish
	grove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(grove)


static func creek(parent: Node3D) -> void:
	plant(parent, [
		[Vector3(-25,0,16),Vector3(0,0,-3.7),14,7,13.5],
		[Vector3(25,0,16),Vector3(0,0,-4),12,8,16],
		# Keep branches clear of the intake even with maximum jitter and span.
		[Vector3(-39,0,-44),Vector3(3.5,0,0),8,8,14],
		[Vector3(14.5,0,-44),Vector3(3.5,0,0),8,8,14],
		[Vector3(-38,0,26),Vector3(3.2,0,0),25,8,15],
	])
	plant(parent, [
		[Vector3(-28,0,-119),Vector3(0,0,-4.3),15,11,19],
		[Vector3(31,0,-127),Vector3(0,0,-3.9),14,10,20],
		[Vector3(-31,0,-192),Vector3(3.2,0,0),20,10,19],
	])
