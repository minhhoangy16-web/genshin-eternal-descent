extends CanvasLayer
## Hub purchase screen, two modes:
##   "upgrades"  Statue of the Seven — ranked permanent upgrades
##   "archives"  Lisa's archives — one-time unlocks (givers, artifacts, Geo)
## Buying needs two clicks (Buy → Confirm). Esc / E closes.

signal closed

var mode := "upgrades"
var items: Array = []  # catalogue entries
var _pending := -1
var _rows: Array = []  # per item: {"button": Button, "status": Label}
var _sg: Label
var _info: Label


func setup(new_mode: String) -> void:
	mode = new_mode
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	items = MetaDB.UPGRADES if mode == "upgrades" else MetaDB.UNLOCKS

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := Panel.new()
	panel.position = Vector2(240, 60)
	panel.size = Vector2(1440, 960)
	panel.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, UiStyle.GOLD, 2, 10))
	add_child(panel)
	var title_text: String = "STATUE OF THE SEVEN" if mode == "upgrades" else "KNIGHTS' ARCHIVES"
	var sub_text: String = "Offer Starglitter for lasting blessings of the wind." if mode == "upgrades" else "Lisa lends you knowledge — new givers, artifacts and elements."
	var title := UiStyle.label(title_text, 44, UiStyle.GOLD, 6)
	title.position = Vector2(280, 84)
	add_child(title)
	var sub := UiStyle.label(sub_text, 22, UiStyle.TEXT, 3)
	sub.position = Vector2(282, 140)
	add_child(sub)
	_sg = UiStyle.label("", 28, Color(0.75, 0.85, 1.0), 4)
	_sg.position = Vector2(1300, 92)
	add_child(_sg)

	var list := VBoxContainer.new()
	list.position = Vector2(280, 190)
	list.add_theme_constant_override("separation", 6)
	add_child(list)
	for i in items.size():
		var it: Dictionary = items[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		list.add_child(row)
		var text := VBoxContainer.new()
		text.custom_minimum_size = Vector2(900, 0)
		text.add_theme_constant_override("separation", 0)
		row.add_child(text)
		text.add_child(UiStyle.label(str(it["name"]), 22, UiStyle.TEXT, 3))
		var d := UiStyle.label(str(it["desc"]), 16, Color(0.72, 0.78, 0.86), 2)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(900, 0)
		text.add_child(d)
		var status := UiStyle.label("", 20, UiStyle.GOLD, 3)
		status.custom_minimum_size = Vector2(150, 0)
		status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(status)
		var b := UiStyle.button("", try_buy.bind(i), Vector2(190, 46))
		b.add_theme_font_size_override("font_size", 20)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		_rows.append({"button": b, "status": status})
	_info = UiStyle.label("", 22, Color(0.75, 0.85, 1.0), 3)
	_info.position = Vector2(280, 945)
	add_child(_info)
	var close := UiStyle.button("Close", _close, Vector2(220, 52))
	close.position = Vector2(1420, 940)
	add_child(close)
	_refresh()


func _cost(i: int) -> int:
	var it: Dictionary = items[i]
	if mode == "upgrades":
		return MetaDB.next_cost(str(it["id"]), GameState.upgrade_rank(str(it["id"])))
	return -1 if is_owned(i) else int(it["cost"])


func is_owned(i: int) -> bool:
	var it: Dictionary = items[i]
	if mode == "upgrades":
		return MetaDB.next_cost(str(it["id"]), GameState.upgrade_rank(str(it["id"]))) < 0
	return GameState.has_unlock(str(it["id"]))


func _refresh() -> void:
	_sg.text = "Starglitter  %d" % GameState.starglitter()
	for i in items.size():
		var it: Dictionary = items[i]
		var row: Dictionary = _rows[i]
		var b: Button = row["button"]
		var status: Label = row["status"]
		if mode == "upgrades":
			var r := GameState.upgrade_rank(str(it["id"]))
			var mx := MetaDB.max_rank(str(it["id"]))
			status.text = "Rank %d / %d" % [r, mx]
		else:
			status.text = "Unlocked" if is_owned(i) else ""
		var cost := _cost(i)
		if cost < 0:
			b.text = "Maxed" if mode == "upgrades" else "Owned"
			b.disabled = true
		elif _pending == i:
			b.text = "Confirm %d" % cost
			b.disabled = false
		else:
			b.text = "Buy  %d" % cost
			b.disabled = GameState.starglitter() < cost


## First call selects (asks to confirm), second call buys. Returns true
## when a purchase happened.
func try_buy(i: int) -> bool:
	if i < 0 or i >= items.size() or _cost(i) < 0:
		return false
	if GameState.starglitter() < _cost(i):
		_info.text = "Not enough Starglitter — every descent earns more, win or lose."
		Audio.play("hurt", -14.0)
		return false
	if _pending != i:
		_pending = i
		_info.text = "Click again to confirm."
		_refresh()
		return false
	_pending = -1
	var it: Dictionary = items[i]
	var ok: bool = GameState.buy_upgrade(str(it["id"])) if mode == "upgrades" else GameState.buy_unlock(str(it["id"]))
	if ok:
		_info.text = "%s — done!" % str(it["name"])
		Audio.play("victory", -8.0)
	_refresh()
	return ok


func _close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_close()
