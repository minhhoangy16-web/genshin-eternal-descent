extends CanvasLayer
## Hades-inspired route map (Tab / M). Shows every chamber of the descent:
## visited path, where you are, the exits you can take next, reward icons,
## shops, healing statues, elite chambers and the Guardian.

var run = null
var _canvas: Control
var _t := 0.0
var _was_paused := false


func open(run_state) -> void:
	run = run_state
	layer = 28
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.9)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_canvas.draw.connect(_draw_map)


func close() -> void:
	get_tree().paused = _was_paused
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func node_pos(d: int, i: int) -> Vector2:
	var n: int = run.map[d].size()
	var depths: int = run.map.size()
	var y := 960.0 - float(d) * (800.0 / float(maxi(depths - 1, 1)))
	var x := 800.0 + (float(i) - float(n - 1) * 0.5) * 230.0
	return Vector2(x, y)


func _on_path(d: int, i: int) -> bool:
	for step in run.path:
		if int(step[0]) == d and int(step[1]) == i:
			return true
	return false


func _draw_map() -> void:
	var ci := _canvas
	var font := ThemeDB.fallback_font
	ci.draw_string(font, Vector2(560, 70), "PATH OF THE DOMAIN", HORIZONTAL_ALIGNMENT_CENTER, 480, 34, UiStyle.GOLD)
	ci.draw_string(font, Vector2(560, 100), "Tab / M  —  close", HORIZONTAL_ALIGNMENT_CENTER, 480, 18, Color(0.7, 0.75, 0.8))
	var next_ids: Array = run.current().get("links", [])
	# Edges
	for d in run.map.size() - 1:
		for i in run.map[d].size():
			var a := node_pos(d, i)
			for j in run.map[d][i].get("links", []):
				var b := node_pos(d + 1, int(j))
				var walked: bool = _on_path(d, i) and _on_path(d + 1, int(j))
				var available: bool = d == run.depth and i == run.node_index
				var col: Color = UiStyle.GOLD if walked else (UiStyle.TEAL if available else Color(0.35, 0.4, 0.48, 0.6))
				ci.draw_line(a, b, col, 4.0 if (walked or available) else 2.0)
	# Nodes
	for d in run.map.size():
		for i in run.map[d].size():
			var node: Dictionary = run.map[d][i]
			var p := node_pos(d, i)
			var current: bool = d == run.depth and i == run.node_index
			var visited := _on_path(d, i) and not current
			var reachable: bool = d == run.depth + 1 and next_ids.has(i)
			RewardIcons.draw_node_icon(ci, p, node, 26.0)
			var t := str(node.get("type", ""))
			if node.has("element") and (t == "combat" or t == "elite"):
				# small gem: the chamber's elemental theme (slimes, mages, hazards)
				var ec := Element.color_of(Element.from_name(str(node["element"])))
				var gp := p + Vector2(-22, 20)
				ci.draw_circle(gp, 8.0, Color(0, 0, 0, 0.7))
				ci.draw_circle(gp, 5.5, ec)
			if visited or d < run.depth:
				ci.draw_circle(p, 29.0, Color(0, 0, 0, 0.55))
			if visited:
				ci.draw_arc(p, 31.0, 0.0, TAU, 32, UiStyle.GOLD, 3.0)
			if current:
				var pulse := 0.5 + 0.5 * sin(_t * 5.0)
				ci.draw_arc(p, 36.0 + pulse * 4.0, 0.0, TAU, 40, Color(1, 1, 1, 0.9), 3.0)
				ci.draw_string(font, p + Vector2(40, 8), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1))
			if reachable:
				var pulse2 := 0.5 + 0.5 * sin(_t * 4.0)
				ci.draw_arc(p, 34.0, 0.0, TAU, 40, Color(UiStyle.TEAL, 0.5 + 0.5 * pulse2), 3.0)
	# Depth labels
	for d in run.map.size():
		var y := node_pos(d, 0).y
		ci.draw_string(font, Vector2(330, y + 8), "Chamber %d" % (d + 1), HORIZONTAL_ALIGNMENT_RIGHT, 120, 18, Color(0.65, 0.7, 0.78))
	# Legend
	var lx := 1380.0
	var ly := 170.0
	ci.draw_string(font, Vector2(lx - 30, ly - 40), "LEGEND", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UiStyle.GOLD)
	var legend := [
		[{"type": "combat", "reward": "blessing", "provider": "venti"}, "Blessing (from its giver)"],
		[{"type": "combat", "reward": "refinement"}, "Weapon Refinement"],
		[{"type": "combat", "reward": "artifact"}, "Artifact"],
		[{"type": "combat", "reward": "mora"}, "Mora"],
		[{"type": "combat", "reward": "max_hp"}, "Max HP"],
		[{"type": "elite", "reward": "blessing", "provider": "zhongli"}, "Elite chamber (better reward)"],
		[{"type": "healing"}, "Statue of the Seven (heal)"],
		[{"type": "shop"}, "Marjorie's shop"],
		[{"type": "treasure"}, "Treasure vault"],
		[{"type": "event", "npc": "bennett"}, "Encounter (a friend, a choice)"],
		[{"type": "boss"}, "Maguu Kenki (boss)"],
	]
	for k in legend.size():
		var pos := Vector2(lx, ly + float(k) * 62.0)
		RewardIcons.draw_node_icon(ci, pos, legend[k][0], 20.0)
		ci.draw_string(font, pos + Vector2(36, 7), str(legend[k][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UiStyle.TEXT)
	ci.draw_string(font, Vector2(lx - 30, ly + float(legend.size()) * 62.0 + 20.0), "Mora: %d     Blessings: %d" % [int(run.mora), run.boons.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, RewardIcons.MORA)
	var gy := ly + float(legend.size()) * 62.0 + 56.0
	var gx := lx - 22.0
	var els := ["pyro", "hydro", "electro", "cryo", "dendro"]
	for j in els.size():
		ci.draw_circle(Vector2(gx + float(j) * 16.0, gy - 6.0), 5.5, Element.color_of(Element.from_name(str(els[j]))))
	ci.draw_string(font, Vector2(gx + 86.0, gy), "Gem = chamber's element", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UiStyle.TEXT)
