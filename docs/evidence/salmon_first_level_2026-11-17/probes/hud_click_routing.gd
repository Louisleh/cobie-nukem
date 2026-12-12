extends SceneTree
## Find which GUI element consumes a click in the real, normally sized HUD.
## A SubViewport isolates local click coordinates and observes unhandled delivery.
class InputSink extends Node:
	var presses := 0
	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			presses += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640, 360)
	viewport.handle_input_locally = true
	root.add_child(viewport)
	var sink := InputSink.new()
	viewport.add_child(sink)
	var hud := preload("res://scenes/ui/hud.tscn").instantiate()
	viewport.add_child(hud)
	await process_frame
	await process_frame
	var bar := hud.get_node("Root/BottomBar") as Panel
	_click(viewport, sink, Vector2(594, 348.5), "launch coordinate")
	_click(viewport, sink, Vector2(320, 175), "recapture coordinate")
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_click(viewport, sink, Vector2(594, 348.5), "launch coordinate with passive bar")
	viewport.queue_free()
	await process_frame
	await process_frame
	quit()

func _click(viewport: SubViewport, sink: InputSink, pos: Vector2, label: String) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	viewport.push_input(move, true)
	var previous := sink.presses
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.position = pos
	button.global_position = pos
	button.pressed = true
	viewport.push_input(button, true)
	var hit := viewport.gui_get_hovered_control()
	var path := str(hit.get_path()) if hit != null else ""
	print("ASSESS_GUI ", JSON.stringify({"condition": label, "hover": path, "unhandled": sink.presses - previous, "handled": viewport.is_input_handled()}))
	button.pressed = false
	viewport.push_input(button, true)
