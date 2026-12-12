extends SceneTree
## The warmup, all twelve pickup scenes and the short-lived reward token
## must agree on the same inexpensive material and cached geometry.

const SUPPLIES := [
	"treat", "premium_treat", "water_bowl", "squeaker", "zoomies",
	"access_collar", "golden_tag", "leather_padding", "tennis_balls",
	"barkshot_weapon", "fetch_launcher_weapon", "shells",
]
var _failures: Array[String] = []
var _meshes: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for id in SUPPLIES:
		var pickup := (load("res://scenes/pickups/%s.tscn" % id) as PackedScene).instantiate() as CombatPickup
		root.add_child(pickup)
		var radius := (pickup.get_node("CollisionShape3D").shape as SphereShape3D).radius
		_surface(pickup.get_node("Mesh"), id, radius)
		pickup.free()
	var token := ComplianceTagToken.new()
	token.configure(3, null)
	root.add_child(token)
	_surface(token.get_child(0), "compliance_token", 0.17)
	token.free()
	_expect(_meshes.size() == SUPPLIES.size() + 1, "Every pickup has a distinct silhouette")
	_mini_balls()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("BLUE HOUR SUPPLIES: PASS (12 pickups, 1 token, 50 shared minis)")
	quit(int(not _failures.is_empty()))


func _surface(model: MeshInstance3D, id: String, radius: float) -> void:
	var mesh := model.mesh as ArrayMesh
	if mesh == null or mesh.get_surface_count() != 1:
		_failures.append(id + " requires a single imported surface")
		return
	_meshes[mesh] = true
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var finish: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	_expect(colors.size() == vertices.size() and finish.size() == vertices.size(),
			id + " requires the painted corners and finish coefficients")
	for vertex in vertices:
		if vertex.length() > radius:
			_failures.append(id + " exceeds its pickup envelope")
			break
	var preview := MeshInstance3D.new()
	CombatPickup.dress(preview, id)
	_expect(preview.mesh == mesh, id + " shares cached geometry with warmup")
	_expect(preview.material_override == model.material_override and model.material_override == CombatPickup.ENAMEL
			and CombatPickup.ENAMEL.next_pass == null, id + " shares one material pass")
	_expect(model.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, id + " skips shadow passes")
	preview.free()


func _mini_balls() -> void:
	var felt := MiniBallCollectible.FELT_BALL
	_expect(felt.get_surface_count() == 1 and felt.material != null and felt.material.next_pass == null,
			"Mini-ball felt, stitch and paw share one pass")
	_expect(is_equal_approx(felt.radius, 0.13) and is_equal_approx(felt.height, 0.26)
			and felt.radial_segments <= 16 and felt.rings <= 9, "Mini-ball silhouette stays in budget")
	var group := Node3D.new()
	root.add_child(group)
	for i in 50:
		var mini := MiniBallCollectible.new()
		mini.configure(StringName("mini_%d" % i))
		group.add_child(mini)
		var visuals := mini.find_children("*", "MeshInstance3D", true, false)
		_expect(visuals.size() == 1 and visuals[0].mesh == felt and visuals[0].material_override == null
				and visuals[0].cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
				"Mini %d must use the warmed shared mesh" % i)
	group.free()


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
