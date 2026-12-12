class_name CaptionQueuePolicy
extends RefCounted

# Warning validity is the attack telegraph lifetime, not its readable hold time.
static func expired(payload: Dictionary) -> bool:
	return payload.has("expires_at_ms") and Time.get_ticks_msec() >= int(payload["expires_at_ms"])

static func matches(payload: Dictionary, target: Dictionary) -> bool:
	if target.is_empty():
		return false
	return target["key"] == payload["key"] or target["message"] == payload["message"]

static func drop_expired(queue: Array[Dictionary], clock: float) -> void:
	for index in range(queue.size() - 1, -1, -1):
		if expired(queue[index]) or float(queue[index].get("deadline", INF)) <= clock:
			queue.remove_at(index)

static func enqueue(queue: Array[Dictionary], payload: Dictionary, limit: int) -> void:
	if expired(payload):
		return
	var insertion_index := queue.size()
	for index in range(queue.size()):
		if queue[index]["priority"] < payload["priority"]:
			insertion_index = index
			break
	queue.insert(insertion_index, payload)
	if queue.size() > limit:
		queue.resize(limit)


static func sanitize_category(category: int, message: String) -> int:
	var normalized := category
	if normalized < 0 or normalized > int(GameHUD.CaptionCategory.PA_CUE):
		normalized = GameHUD.CaptionCategory.NARRATIVE
	if normalized == GameHUD.CaptionCategory.NARRATIVE:
		var check := message.to_lower()
		if check.contains("warning"):
			normalized = GameHUD.CaptionCategory.ENEMY_WARNING
		elif check.contains("checkpoint"):
			normalized = GameHUD.CaptionCategory.CHECKPOINT
		elif check.contains("boss") or check.contains("phase"):
			normalized = GameHUD.CaptionCategory.BOSS_PHASE
		elif check.begins_with("pa ") or check.begins_with("PA "):
			normalized = GameHUD.CaptionCategory.PA_CUE
	return normalized

static func dedupe_key(message: String) -> String:
	return "caption:%s" % [message.to_lower()]
