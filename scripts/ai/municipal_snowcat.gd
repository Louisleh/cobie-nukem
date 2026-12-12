class_name MunicipalSnowcat
extends AnimalControlWalker

signal weather_core_exposed


func _ready() -> void:
	super._ready()
	var skin: PackedScene
	match definition.id:
		&"lunar_leashmaster": skin = preload("res://assets/models/environment/afterlight_lunar.glb")
		&"ventura_tidebreaker": skin = preload("res://assets/models/environment/afterlight_tug.glb")
		&"municipal_snowcat": skin = preload("res://assets/models/environment/afterlight_powdercat.glb")
	if skin != null:
		var visual := get_node("Visual") as Node3D
		for item in ["LeftTrack","RightTrack","PlowBlade","Body","WeatherMast"]:
			visual.get_node(item).hide()
		var shell := preload("res://scripts/level/afterlight.gd").fit(visual, skin, 87.0)
		shell.name = "Coachwork"
		for side in [-1, 1]:
			var leaf := visual.get_node("PanelLeft" if side < 0 else "PanelRight") as MeshInstance3D
			leaf.mesh = null
			leaf.position = Vector3(side * 1.263, 1.96, -2.079)
			preload("res://scripts/level/afterlight.gd").fit(leaf, preload("res://assets/models/environment/afterlight_cowl.glb"), 87.0)
	boss_phase_changed.connect(_on_snowcat_phase_changed)


func _on_snowcat_phase_changed(_previous: BossPhase, current: BossPhase) -> void:
	if current == BossPhase.FINAL_VULNERABILITY:
		weather_core_exposed.emit()
