extends CanvasLayer
## End-of-descent screen (Victory or Game Over) with the run statistics,
## the blessings collected, and the Starglitter earned.
## Usage: add_child(s); s.setup(run, victory, info, on_return_to_hub, on_menu)
## info: starglitter, starglitter_total, unlocks (Array), new_best (bool), weapon

var victory := false
var stat_lines: Array = []  # [label, value] pairs (also read by QA)
var title_text := ""
var subtitle_text := ""


func setup(run, won: bool, info: Dictionary, on_new: Callable, on_menu: Callable) -> void:
	victory = won
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_texts(run, info)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var title_col: Color = Color(0.97, 0.85, 0.5) if won else Color(1.0, 0.45, 0.45)
	var title := UiStyle.label(title_text, 78, title_col, 10)
	title.position = Vector2(0, 40)
	title.size = Vector2(1920, 100)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var sub := UiStyle.label(subtitle_text, 26, UiStyle.TEXT, 5)
	sub.position = Vector2(0, 140)
	sub.size = Vector2(1920, 40)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)

	# Left: statistics
	var left := _panel(Vector2(190, 205), Vector2(760, 600))
	var lbox := VBoxContainer.new()
	lbox.add_theme_constant_override("separation", 8)
	left.add_child(lbox)
	lbox.add_child(UiStyle.label("RUN STATISTICS", 30, UiStyle.GOLD, 5))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 6)
	lbox.add_child(grid)
	for pair in stat_lines:
		grid.add_child(UiStyle.label(str(pair[0]), 22, Color(0.75, 0.8, 0.88), 3))
		grid.add_child(UiStyle.label(str(pair[1]), 22, UiStyle.TEXT, 3))

	# Right: build
	var right := _panel(Vector2(990, 205), Vector2(740, 600))
	var rbox := VBoxContainer.new()
	rbox.add_theme_constant_override("separation", 4)
	right.add_child(rbox)
	rbox.add_child(UiStyle.label("YOUR BUILD  (%d)" % run.boons.size(), 30, UiStyle.GOLD, 5))
	if run.boons.is_empty():
		rbox.add_child(UiStyle.label("No blessings this time.", 22, Color(0.7, 0.75, 0.8), 3))
	var shown := 0
	for b in run.boons:
		if shown >= 15:
			rbox.add_child(UiStyle.label("+%d more" % (run.boons.size() - shown), 20, Color(0.7, 0.75, 0.8), 3))
			break
		var e := BoonDB.find(str(b["id"]))
		var rarity := int(b.get("rarity", 0))
		var prov := str(e.get("provider", ""))
		var fallback := "Weapon"
		if prov == "artifact":
			fallback = "Artifact"
		elif prov == "duo":
			fallback = "Duo"
		var giver := str(BoonDB.provider(prov).get("name", fallback))
		var line := UiStyle.label("%s  ·  %s  ·  %s" % [str(e.get("name", b["id"])), BoonDB.rarity_label(e, rarity), giver], 20, BoonDB.rarity_color(e, rarity), 3)
		rbox.add_child(line)
		shown += 1

	# Rewards + buttons
	var reward := "+%d Starglitter   (total %d — offer it at the Statue of the Seven in Mondstadt)" % [int(info.get("starglitter", 0)), int(info.get("starglitter_total", 0))]
	var extras: Array = []
	if bool(info.get("new_best", false)):
		extras.append("NEW BEST TIME!")
	var unlocks: Array = info.get("unlocks", [])
	if not unlocks.is_empty():
		extras.append("New weapon unlocked: " + ", ".join(PackedStringArray(unlocks)))
	var rl := UiStyle.label(reward, 24, Color(0.75, 0.85, 1.0), 4)
	rl.position = Vector2(0, 830)
	rl.size = Vector2(1920, 34)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(rl)
	if not extras.is_empty():
		var el := UiStyle.label("   ·   ".join(PackedStringArray(extras)), 24, UiStyle.GOLD, 4)
		el.position = Vector2(0, 866)
		el.size = Vector2(1920, 34)
		el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(el)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 30)
	buttons.position = Vector2(560, 925)
	add_child(buttons)
	buttons.add_child(UiStyle.button("Return to Mondstadt", on_new))
	buttons.add_child(UiStyle.button("Main Menu", on_menu))


func _panel(pos: Vector2, size_px: Vector2) -> MarginContainer:
	var bg := Panel.new()
	bg.position = pos
	bg.size = size_px
	bg.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, Color(UiStyle.GOLD, 0.5), 2, 8))
	add_child(bg)
	var m := MarginContainer.new()
	m.position = pos
	m.size = size_px
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 26)
	add_child(m)
	return m


static func fmt_time(t: float) -> String:
	return "%d:%02d" % [floori(t / 60.0), int(t) % 60]


func _build_texts(run, info: Dictionary) -> void:
	var where := "Chamber %d" % (run.depth + 1)
	if victory:
		title_text = "DESCENT COMPLETE"
		subtitle_text = "Maguu Kenki has fallen — the domain releases you."
	else:
		title_text = "FALLEN"
		var killer := "the domain"
		if str(run.last_hit_by) != "":
			killer = str(run.last_hit_by)
		subtitle_text = "Slain by %s in %s. The domain rebuilds itself... and so will you." % [killer, where]
	stat_lines = [
		["Weapon", str(info.get("weapon", run.weapon_id))],
		["Time", fmt_time(run.run_time)],
		["Chambers cleared", "%d / %d" % [run.rooms_cleared, run.total_depths()]],
		["Enemies defeated", str(run.kills)],
		["Damage dealt", str(roundi(run.damage_dealt))],
		["Damage taken", str(roundi(run.damage_taken))],
		["Highest hit", str(roundi(run.best_hit))],
		["Mora earned", str(run.mora_earned)],
	]
	var total := 0
	var pairs: Array = []
	for k in run.reactions:
		total += int(run.reactions[k])
		pairs.append([str(k), int(run.reactions[k])])
	pairs.sort_custom(func(a, b): return int(a[1]) > int(b[1]))
	stat_lines.append(["Reactions triggered", str(total)])
	if not pairs.is_empty():
		var top: Array = []
		for i in mini(3, pairs.size()):
			top.append("%s ×%d" % [pairs[i][0], pairs[i][1]])
		stat_lines.append(["Favourite reactions", ", ".join(PackedStringArray(top))])
	if victory:
		stat_lines.append(["Boss fight", fmt_time(run.boss_time)])


func all_text() -> String:
	var parts: Array = [title_text, subtitle_text]
	for pair in stat_lines:
		parts.append("%s: %s" % [pair[0], pair[1]])
	return "\n".join(PackedStringArray(parts))
