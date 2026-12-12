class_name RainCityCompletionFlow
extends RefCounted


static func begin(mission: Node) -> void:
	if bool(mission.get("_completion_started")):
		return
	mission.set("_completion_started", true)
	var save_manager: Node = mission.call("_get_save_manager")
	if save_manager == null:
		rollback(mission, ERR_UNCONFIGURED)
		return
	# The summary doubles as the receipt for a completed campaign write.
	# Retrying a failed removal cannot award currency or a clear twice.
	var committed: Dictionary = mission.get("_completion_summary")
	if committed.is_empty():
		var summary: Dictionary = mission.call("get_level_summary")
		var difficulty_id: StringName = mission.call("_completion_difficulty_id")
		var campaign_error: Error = mission.call("_persist_campaign_completion", summary, save_manager, difficulty_id)
		if campaign_error != OK:
			rollback(mission, campaign_error)
			return
		mission.set("_completion_summary", summary.duplicate(true))
	var delete_error: Error = CheckpointPayload.retire(save_manager)
	if delete_error != OK:
		rollback(mission, delete_error, "completed checkpoint cleanup")
		return
	mission.emit_signal("narrative_message", "RAIN CITY: CITATION DISPUTED SUCCESSFULLY.", 4.0)
	mission.call("_start_completion_transition")


static func rollback(mission: Node, save_error: Error, context := "campaign completion") -> void:
	mission.set("_completion_started", false)
	var runtime: MissionRuntime = mission.get("_mission_runtime")
	if runtime != null and runtime.objectives != null:
		runtime.objectives.completed.erase(&"complete_harbour_pier")
		runtime.objectives.progress.erase(&"complete_harbour_pier")
	var world_builder: VancouverWaterfrontWorldBuilder = mission.get("_world_builder")
	if world_builder != null and world_builder.departure_switch != null:
		world_builder.departure_switch.is_active = false
		world_builder.departure_switch.set_enabled(true)
	mission.call("_report_persistence_failure", context, save_error)
	var receipt: Dictionary = mission.get("_completion_summary")
	var status := "CAMPAIGN SAVE FAILED" if receipt.is_empty() else "SAVED // CHECKPOINT STILL ACTIVE"
	mission.emit_signal("narrative_message", status + " // USE DEPARTURE CONTROL TO RETRY", 4.0)
