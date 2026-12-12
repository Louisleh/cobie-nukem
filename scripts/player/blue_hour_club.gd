extends RefCounted
## The props' original coordinate frame looks down +Z. Their jacket
## counterpart is camera-authored, with the wrist running toward the viewer.
## Keep the wrist independent, including in the menu's preview viewport.
const Hands := preload("res://scripts/player/blue_hour_hands.gd")
const PINS := preload("res://assets/models/environment/blue_hour_badges.glb")
const TONE := preload("res://assets/materials/salmon_creek/club.gdshader")
const FABRIC := preload("res://assets/textures/blue_hour/aggregate.png")
const COLOURS := {
	"CN_Gunmetal": Color("142843"), "CN_HazardGold": Color("ff9b13"),
	"CN_BrushedSteel": Color("406783"), "CN_Leather": Color("991d17"),
	"CN_ChargeCyan": Color("5bf9df"), "CN_Rubber": Color("1a2333"),
	"CN_TennisBall": Color("e5fa23"),
}


static func fit(pose: Node3D, style: StringName) -> void:
	var batch := PINS.instantiate()
	var tag := "Orbit" if style == &"FetchLauncher" else ("Rally" if style == &"Barkshot" else "Dash")
	var pin := batch.get_node(tag+"Enamel") as MeshInstance3D
	batch.remove_child(pin)
	batch.free()
	pin.material_override = _finish(Color.WHITE,true)
	pose.add_child(pin)
	var shared := {}
	for detail: MeshInstance3D in pose.find_children("*","MeshInstance3D",true,false):
		detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if String(detail.name).begins_with("Cobie"):
			detail.hide()
		elif detail.mesh != null and detail != pin:
			var base := detail.get_active_material(0)
			if base == null: continue
			var key := base.resource_name
			if key in COLOURS:
				if not shared.has(key):
					var dye: Color = COLOURS[key]
					if key=="CN_HazardGold" and tag=="Orbit": dye=Color("09d5d8")
					if key=="CN_BrushedSteel" and tag=="Rally": dye=Color("ca381d")
					shared[key]=_finish(dye,false)
				detail.material_override = shared[key]
	var wrist := Hands.dress(pose)
	wrist.rotation.y = -pose.rotation.y


static func _finish(dye: Color, marked: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=TONE
	mat.set_shader_parameter("noise_map",FABRIC)
	mat.set_shader_parameter("painted",marked)
	mat.set_shader_parameter("dye",dye)
	mat.set_shader_parameter("polish",.53 if marked else .91)
	return mat
