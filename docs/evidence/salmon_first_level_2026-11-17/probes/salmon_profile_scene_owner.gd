extends "res://tests/smoke/zone_performance_profile.gd"
## Match the mission ownership of ordinary change_scene_to_file entry.
## This control varies only SceneTree.current_scene during staged Salmon samples.

func _stage_level(level: EpisodeOneLevel, position_value: Vector3, zone_id: StringName, label: String) -> void:
	current_scene = level
	super._stage_level(level, position_value, zone_id, label)
