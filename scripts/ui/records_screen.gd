extends CanvasLayer
## Katheryne's records board: lifetime statistics and the last descents.

signal closed

var lines: Array = []  # [label, value] (also read by QA)


static func fmt_time(t: float) -> String:
	if t <= 0.0:
		return "—"
	return "%d:%02d" % [floori(t / 60.0), int(t) % 60]


func setup() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	var p: Dictionary = GameState.progress
	lines = [
		["Descents started", str(int(p.get("runs_started", 0)))],
		["Descents completed", str(int(p.get("runs_completed", 0)))],
		["Times fallen", str(int(p.get("deaths", 0)))],
		["Chambers cleared", str(int(p.get("chambers_cleared", 0)))],
		["Enemies defeated", str(int(p.get("total_kills", 0)))],
		["Maguu Kenki defeated", str(int(p.get("bosses_defeated", 0)))],
		["Best clear time", fmt_time(float(p.get("best_clear_time", 0.0)))],
		["Best boss fight", fmt_time(float(p.get("best_boss_time", 0.0)))],
		["Starglitter (spent)", "%d  (%d)" % [int(p.get("starglitter", 0)), int(p.get("starglitter_spent", 0))]],
		["Swirls triggered", str(int(p.get("swirls_triggered", 0)))],
	]
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := Panel.new()
	panel.position = Vector2(200, 70)
	panel.size = Vector2(1520, 940)
	panel.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, UiStyle.GOLD, 2, 10))
	add_child(panel)
	var title := UiStyle.label("ADVENTURERS' GUILD — RECORDS", 42, UiStyle.GOLD, 6)
	title.position = Vector2(240, 94)
	add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(244, 170)
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 8)
	add_child(grid)
	for pair in lines:
		grid.add_child(UiStyle.label(str(pair[0]), 22, Color(0.75, 0.8, 0.88), 3))
		grid.add_child(UiStyle.label(str(pair[1]), 22, UiStyle.TEXT, 3))
	var hist_title := UiStyle.label("RECENT DESCENTS", 28, UiStyle.GOLD, 4)
	hist_title.position = Vector2(860, 170)
	add_child(hist_title)
	var hist := VBoxContainer.new()
	hist.position = Vector2(860, 220)
	hist.add_theme_constant_override("separation", 8)
	add_child(hist)
	var runs: Array = p.get("run_history", [])
	if runs.is_empty():
		hist.add_child(UiStyle.label("No descents recorded yet.", 20, Color(0.7, 0.75, 0.8), 3))
	for r in runs:
		var won := str(r.get("outcome", "")) == "victory"
		var txt := "%s  ·  %s / %s  ·  %d chambers  ·  %s  ·  %d kills" % [
			"VICTORY" if won else "Fallen", str(r.get("weapon", "?")), str(r.get("element", "?")),
			int(r.get("chambers", 0)), fmt_time(float(r.get("time", 0.0))), int(r.get("kills", 0))]
		hist.add_child(UiStyle.label(txt, 19, Color(0.97, 0.85, 0.5) if won else UiStyle.TEXT, 3))
	var close := UiStyle.button("Close", _close, Vector2(220, 52))
	close.position = Vector2(1460, 930)
	add_child(close)


func _close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_close()
