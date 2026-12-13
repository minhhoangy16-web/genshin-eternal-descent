extends Node
## Opens / closes the pause menu with Esc. Runs while the tree is paused.

const OverlayScript := preload("res://scripts/ui/overlay_menu.gd")

var arena = null
var _overlay = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if arena != null and arena.is_finished():
		return
	get_viewport().set_input_as_handled()
	if _overlay == null:
		open()
	else:
		resume()


func open() -> void:
	GameState.reset_time()
	get_tree().paused = true
	_overlay = OverlayScript.new()
	add_child(_overlay)
	var title: String = arena.get_title_text() if arena != null else ""
	if arena != null and arena.get("run") != null:
		_overlay.setup("Paused", title, [
			["Resume", resume],
			["Abandon Descent", _abandon],
			["Quit to Desktop", _quit],
		])
	else:
		_overlay.setup("Paused", title, [
			["Resume", resume],
			["Restart", _restart],
			["Main Menu", _menu],
			["Quit to Desktop", _quit],
		])


func resume() -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null
	get_tree().paused = false


func _restart() -> void:
	GameState.goto_scene(GameState.ARENA_SCENE)


## Abandoning keeps the Starglitter earned so far (like falling) and
## returns to Mondstadt.
func _abandon() -> void:
	if is_instance_valid(arena) and arena.has_method("abandon"):
		resume()
		arena.abandon()
		return
	GameState.end_run("abandoned")
	GameState.goto_scene(GameState.MAIN_MENU_SCENE)


func _menu() -> void:
	GameState.goto_scene(GameState.MAIN_MENU_SCENE)


func _quit() -> void:
	get_tree().quit()
