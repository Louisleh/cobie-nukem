extends RefCounted
## Practical lights, reflected colours and enamel blade signs. Each district
## uses one static array of light blooms, depth-tested behind the balconies.
const Trim := preload("res://scripts/level/afterlight.gd")
const MARQUEE := preload("res://assets/ui/blue_hour/brass.ttf")
const AURORA := preload("res://assets/materials/salmon_creek/night_market.gdshader")
const GRAIN := preload("res://assets/textures/blue_hour/aggregate.png")


static func paint(warm: bool, family := 0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = AURORA
	mat.set_shader_parameter("relief",GRAIN)
	mat.set_shader_parameter("pacific",warm)
	mat.set_shader_parameter("finish",family)
	return mat


static func kiosks(parent: Node3D) -> void:
	var plaster := paint(true)
	plaster.set_shader_parameter("enamel",true)
	var windows := paint(true)
	windows.set_shader_parameter("shutters",true)
	for display: MeshInstance3D in parent.find_children("*","MeshInstance3D",true,false):
		var tag := String(display.name)
		if "__AlleyWindow" in tag:
			display.material_override = windows
		if "__AlleyFacade" in tag:
			display.material_override = plaster


static func install(parent: Node3D, district: Node3D, warm: bool) -> void:
	var buckets := [paint(warm),paint(warm,1),paint(warm,2)]
	for mesh: MeshInstance3D in district.find_children("*","MeshInstance3D",true,false):
		var tag := String(mesh.name)
		mesh.material_override = buckets[1 if tag.ends_with("Amber") else (2 if tag.ends_with("Mint") else 0)]
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	if warm:
		strip(parent,batch)
	else:
		market(parent,batch)
	var haze := MeshInstance3D.new()
	haze.name = "BeachArcade" if warm else "FerryLanterns"
	haze.mesh = batch.commit()
	haze.extra_cull_margin = 6.0
	haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var practical := ShaderMaterial.new()
	practical.shader = preload("res://assets/materials/salmon_creek/practical.gdshader")
	haze.material_override = practical
	parent.add_child(haze)


static func market(parent: Node3D, batch: SurfaceTool) -> void:
	for side in [-1,1]:
		for centre in [8.,1.,-6.,-13.]:
			for offset in [-2.71,2.71]:
				var z: float = centre+offset-(1.5 if side>0 else 0.)
				Trim._pool(batch, Vector3(side*4.19,2.62,z), Vector2(1.36,1.46), Color("ff823bb7"))
		for z in [-65,-74,-83,-93,-110]:
			var x := 13.11 if z>-100 else 9.38
			Trim._pool(batch,Vector3(x*side,4.93,z+0.09),Vector2(1.88,2.72),Color("ffdf8db5"))
	for i in range(5):
		var z: float=[6.,-3.,-12.,-30.,-44.][i]
		var a := Vector3(-5.2,6.19+(i%3)*.47,z)
		var b := Vector3(5.2 if i<3 else 9.2,6.97-(i%3)*.61,z-3.)
		for j in range(1,14):
			var u := j/14.
			var point := a.lerp(b,u)-Vector3.UP*(.228+.87*4.*u*(1.-u))
			Trim._pool(batch,point,Vector2(.59,.62), Color("ffa859c4") if j%4 else Color("52edffa0"))
	blade(parent,batch,Vector3(-4.08,4.21,1.06),"WAG",Color("ffa333"),Color("d14e24"),1.)
	blade(parent,batch,Vector3(3.93,5.28,-3.1),"K9",Color("59fff1"),Color("008c97"),.94)
	blade(parent,batch,Vector3(-4.02,4.36,-12.33),"INN",Color("ffe093"),Color("c73945"),.96)
	blade(parent,batch,Vector3(7.38,4.05,-30.34),"PUPS",Color("65faf3"),Color("0b8782"),1.28)


static func strip(parent: Node3D,batch: SurfaceTool) -> void:
	blade(parent,batch,Vector3(-5.26,4.37,3.25),"SURF",Color("ffefbb"),Color("dd5425"),1.18)
	blade(parent,batch,Vector3(5.17,4.99,5.38),"SODA",Color("d8fffe"),Color("007a86"),1.24)
	blade(parent,batch,Vector3(-4.86,5.50,-3.47),"ICE",Color("fff8df"),Color("cc3156"),1.13)
	for side in [-1,1]:
		for i in 7:
			Trim._pool(batch,Vector3(side*6.23,2.73,21-i*4.65),Vector2(2.14,1.08),Color("ffab5a6f"))
		for z in [-19,-28,-42,-57,-86,-99,-109]:
			Trim._pool(batch,Vector3(side*(9.37 if z>-57 else 10.52),3.4,z),
					Vector2(1.21,.74),Color("ffbc6a67"))


static func blade(parent: Node3D, batch: SurfaceTool, at: Vector3, copy: String,
		light: Color, accent: Color, scale: float) -> void:
	var cabinet := Node3D.new()
	cabinet.position = at
	cabinet.scale = Vector3.ONE*scale
	cabinet.name = copy+"Neon"
	parent.add_child(cabinet)
	var side := signf(at.x)
	var dark := Color("091527")
	Trim.fixture(cabinet,Vector3.ZERO,Vector3(2.02,1.09,.26),dark,true)
	for face in [1,-1]:
		var panel := Trim.fixture(cabinet,Vector3(0.,0.,face*.135),Vector3(1.94,1.01,.036),accent,true)
		Trim.fixture(panel,Vector3(0.,0.,face*.021),Vector3(1.837,.916,.024),dark,true)
		Trim.fixture(cabinet,Vector3(side*1.05,face*.332,0),Vector3(1.59,.108,.14),Color("233044"))
		var sign_text := Label3D.new()
		sign_text.text = copy
		sign_text.font = MARQUEE
		sign_text.pixel_size = .0084 if copy.length()<4 else .0073
		sign_text.font_size = 96
		sign_text.position = Vector3(0,.03,face*.186)
		if face<0: sign_text.rotation.y=PI
		sign_text.double_sided = false
		sign_text.outline_size = 0
		sign_text.modulate = light
		sign_text.visibility_range_end = 45.
		sign_text.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cabinet.add_child(sign_text)
		Trim._pool(batch,at+Vector3(0,-.5*scale,face*.2),Vector2(2.,1.14),Color(accent,.63))
	for part: GeometryInstance3D in cabinet.find_children("*","GeometryInstance3D",true,false):
		part.visibility_range_end = 47.
		part.visibility_range_end_margin = 3.
